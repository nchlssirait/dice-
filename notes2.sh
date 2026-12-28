mkdir -p notes/src/common notes/src/pages/index
cd notes
cat > icon.js <<'E'
const fs=require('fs'),zlib=require('zlib'),S=96
const box=(x,y,l,t,w,h,r)=>Math.hypot(x-Math.max(l+r,Math.min(l+w-r,x)),y-Math.max(t+r,Math.min(t+h-r,y)))<=r
const raw=Buffer.alloc((S*4+1)*S)
for(let y=0;y<S;y++)for(let x=0;x<S;x++){
  let c=[0,0,0,0]
  if(box(x,y,2,2,92,92,22)){
    c=y<28?[255,204,0,255]:[250,248,240,255]
    if(y>=28&&[44,58,72].some(l=>Math.abs(y-l)<2)&&x>16&&x<80)c=[190,188,180,255]
    if(y<28&&[24,40,56,72].some(d=>Math.hypot(x-d,y-15)<4))c=[120,90,0,255]
  }
  c.forEach((v,i)=>raw[y*(S*4+1)+1+x*4+i]=v)
}
const crc=b=>{let c=~0;for(const v of b){c^=v;for(let i=0;i<8;i++)c=(c>>>1)^(0xedb88320&-(c&1))}return ~c>>>0}
const u=n=>{const b=Buffer.alloc(4);b.writeUInt32BE(n);return b}
const chunk=(t,d)=>{const b=Buffer.concat([Buffer.from(t),d]);return Buffer.concat([u(d.length),b,u(crc(b))])}
fs.writeFileSync('src/common/note.png',Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',Buffer.concat([u(S),u(S),Buffer.from([8,6,0,0,0])])),chunk('IDAT',zlib.deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]))
E
node icon.js
cat > package.json <<'E'
{"name":"notes","version":"2.0.0","private":true,"scripts":{"build":"aiot build"},"devDependencies":{"aiot-toolkit":"2.0.5"}}
E
cat > src/manifest.json <<'E'
{"package":"com.example.notes","name":"Notes","versionName":"2.0.0","versionCode":2,"minPlatformVersion":1000,"icon":"/common/note.png","deviceTypeList":["watch"],"features":[{"name":"system.app"},{"name":"system.storage"}],"config":{"designWidth":212},"router":{"entry":"pages/index","pages":{"pages/index":{"component":"index"}}}}
E
echo '<script>export default {}</script>' > src/app.ux
cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page">
    <div class="view" if="{{!editing}}" onswipe="swipe">
      <text class="title">Notes</text>
      <text class="count">{{cards.length}} saved</text>
      <scroll class="list" scroll-y="true">
        <div class="card" for="{{cards}}" onclick="open($idx)">
          <text class="head">{{$item.head}}</text>
          <text class="sub">{{$item.sub}}</text>
        </div>
      </scroll>
      <text class="add" onclick="create">+</text>
    </div>
    <div class="view" else>
      <div class="bar">
        <text class="link" onclick="done">‹ Notes</text>
        <text class="link red" onclick="remove">{{sure ? 'Sure?' : 'Delete'}}</text>
      </div>
      <scroll class="paper" scroll-y="true">
        <text class="note">{{text || 'Start typing...'}}</text>
      </scroll>
      <scroll class="board" scroll-x="true">
        <div class="keyboard">
          <div class="row">
            <text class="key" for="{{row1}}" onclick="type($item)">{{$item}}</text>
          </div>
          <div class="row second">
            <text class="key" for="{{row2}}" onclick="type($item)">{{$item}}</text>
          </div>
          <div class="row">
            <text class="key wide" onclick="shift">{{mode}}</text>
            <text class="key" for="{{row3}}" onclick="type($item)">{{$item}}</text>
            <text class="key wide" onclick="back">⌫</text>
          </div>
        </div>
      </scroll>
      <div class="bar">
        <text class="space" onclick="type(' ')">space</text>
        <text class="enter" onclick="type('\n')">⏎</text>
      </div>
    </div>
  </div>
</template>
<script>
import app from '@system.app'
import storage from '@system.storage'

const SETS = {
  abc: ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'],
  ABC: ['QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM'],
  123: ['1234567890', '-/:;()&@+', '.,?!\'"=']
}

export default {
  private: { editing: false, cards: [], text: '', mode: 'abc', sure: false, row1: [], row2: [], row3: [] },
  onInit() {
    this.notes = []
    this.layout()
    storage.get({ key: 'notes', success: v => {
      if (v) {
        this.notes = JSON.parse(v)
        this.refresh()
      } else {
        storage.get({ key: 'note', success: old => {
          if (old) this.notes = [old]
          this.save()
          this.refresh()
        } })
      }
    } })
  },
  refresh() {
    this.cards = this.notes.map(n => {
      const lines = n.trim().split('\n')
      return { head: lines[0].slice(0, 14) || 'New note', sub: lines.slice(1).join(' ').slice(0, 20) || n.length + ' characters' }
    })
  },
  create() {
    this.notes.unshift('')
    this.open(0)
  },
  open(i) {
    this.current = i
    this.text = this.notes[i]
    this.sure = false
    this.editing = true
  },
  done() {
    if (!this.text.trim()) this.notes.splice(this.current, 1)
    this.save()
    this.refresh()
    this.editing = false
  },
  remove() {
    if (!this.sure) { this.sure = true; return }
    this.text = ''
    this.done()
  },
  layout() {
    const s = SETS[this.mode]
    this.row1 = s[0].split('')
    this.row2 = s[1].split('')
    this.row3 = s[2].split('')
  },
  shift() {
    this.mode = this.mode === 'abc' ? 'ABC' : this.mode === 'ABC' ? '123' : 'abc'
    this.layout()
  },
  type(k) {
    if (this.text.length < 500) this.update(this.text + k)
  },
  back() { this.update(this.text.slice(0, -1)) },
  update(t) {
    this.text = t
    this.sure = false
    this.notes[this.current] = t
    this.save()
  },
  save() {
    storage.set({ key: 'notes', value: JSON.stringify(this.notes) })
  },
  swipe(e) { if (e.direction === 'right') app.terminate() }
}
</script>
<style>
.page, .view { width: 212px; height: 520px; flex-direction: column; align-items: center; background-color: #000000; }
.title { width: 188px; margin-top: 34px; color: #ffffff; font-size: 38px; font-weight: bold; }
.count { width: 188px; color: #8e8e93; font-size: 17px; margin-bottom: 10px; }
.list { width: 196px; height: 340px; flex-direction: column; }
.card { width: 196px; height: 76px; margin-bottom: 8px; padding-left: 16px; border-radius: 22px; background-color: #1c1c1e; flex-direction: column; justify-content: center; }
.head { color: #ffffff; font-size: 23px; font-weight: bold; }
.sub { color: #8e8e93; font-size: 17px; }
.add { width: 56px; height: 56px; margin-top: 6px; border-radius: 28px; background-color: #ffcc00; color: #000000; font-size: 36px; text-align: center; }
.bar { width: 188px; margin-top: 24px; justify-content: space-between; }
.link { width: 90px; height: 40px; color: #ffcc00; font-size: 21px; text-align: center; }
.red { color: #ff453a; }
.paper { width: 196px; height: 200px; margin-top: 6px; margin-bottom: 8px; padding: 12px; border-radius: 24px; background-color: #1c1c1e; flex-direction: column; }
.note { width: 172px; color: #ffffff; font-size: 22px; }
.board { width: 212px; height: 168px; flex-direction: row; }
.keyboard { width: 440px; height: 168px; flex-direction: column; }
.row { width: 440px; height: 56px; padding-left: 2px; }
.second { padding-left: 24px; }
.key { width: 40px; height: 50px; margin: 2px; border-radius: 10px; background-color: #48484a; color: #ffffff; font-size: 26px; text-align: center; }
.wide { width: 62px; font-size: 18px; background-color: #2c2c2e; }
.space { width: 120px; height: 42px; border-radius: 14px; background-color: #48484a; color: #ffffff; font-size: 20px; text-align: center; }
.enter { width: 58px; height: 42px; border-radius: 14px; background-color: #ffcc00; color: #000000; font-size: 24px; text-align: center; }
</style>
E
npm install && npm run build && ls dist
