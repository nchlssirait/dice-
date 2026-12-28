cd cal || exit 1
npm install -D opentype.js@1.3.4 @resvg/resvg-js@2.6.2 @fontsource/playfair-display@5 @fontsource/manrope@5 @fontsource/dm-sans@5 || exit 1
cat > text.js <<'E'
const fs=require('fs'),ot=require('opentype.js'),{Resvg}=require('@resvg/resvg-js')
const load=(n,w)=>{const b=fs.readFileSync(`node_modules/@fontsource/${n}/files/${n}-latin-${w}-normal.woff`);return ot.parse(b.buffer.slice(b.byteOffset,b.byteOffset+b.byteLength))}
const play=load('playfair-display',700),man=load('manrope',600),dm=load('dm-sans',500)
const path=(f,t,x,y,s,c)=>`<path fill="${c}" d="${f.getPath(t,x,y,s).toPathData(2)}"/>`
const mid=(f,t,cx,y,s,c)=>path(f,t,cx-f.getAdvanceWidth(t,s)/2,y,s,c)
const save=(n,w,h,body)=>fs.writeFileSync(`src/common/${n}.png`,new Resvg(`<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}">${body}</svg>`).render().asPng())
'January February March April May June July August September October November December'.split(' ').forEach((m,i)=>save('m'+i,184,48,path(play,m,0,36,34,'#fff')))
'Sunday Monday Tuesday Wednesday Thursday Friday Saturday'.split(' ').forEach((d,i)=>save('n'+i,184,24,path(dm,d,0,18,19,'#ff6961')))
for(let d=1;d<=31;d++){
  const t=String(d),n=c=>mid(man,t,14,20,16,c)
  save('d'+d,28,28,n('#fff'))
  save('s'+d,28,28,n('#ff8a80'))
  save('t'+d,28,28,'<circle cx="14" cy="14" r="14" fill="#ff453a"/>'+n('#fff'))
}
save('week',196,20,['S','M','T','W','T','F','S'].map((d,i)=>mid(dm,d,14+i*28,15,13,'#98989f')).join(''))
E
node text.js || exit 1
sed -i 's/"versionCode":1/"versionCode":2/' src/manifest.json
cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page" onswipe="swipe">
    <div class="view" if="{{!open}}">
      <text class="year">{{year}}</text>
      <image class="month" src="{{monthImg}}"></image>
      <div class="panel">
        <image class="week" src="/common/week.png"></image>
        <div class="grid">
          <div class="cell" for="{{cells}}" onclick="pickDay($item.d)">
            <image class="num" if="{{$item.d}}" src="{{$item.img}}"></image>
            <div class="dot" style="background-color: {{$item.dot}};"></div>
          </div>
        </div>
      </div>
      <div class="nav">
        <text class="btn small" onclick="move(-1)">‹</text>
        <text class="btn" onclick="goToday">Today</text>
        <text class="btn small" onclick="move(1)">›</text>
      </div>
      <text class="next">{{next}}</text>
      <text class="btn exit" onclick="exit">Exit</text>
    </div>
    <div class="view" else>
      <image class="dayname" src="{{dayImg}}"></image>
      <div class="date">
        <image class="num" src="{{numImg}}"></image>
        <image class="small-month" src="{{monthImg}}"></image>
      </div>
      <text class="event" for="{{events}}" onclick="remove($idx)">{{$item}}  ×</text>
      <text class="next">{{events.length ? 'Tap an event to delete' : 'No events yet'}}</text>
      <div class="chips">
        <text class="chip" for="{{types}}" onclick="add($item)">+ {{$item}}</text>
      </div>
      <text class="btn" onclick="close">Done</text>
    </div>
  </div>
</template>
<script>
import app from '@system.app'
import storage from '@system.storage'
import vibrator from '@system.vibrator'

const pad = n => (n < 10 ? '0' : '') + n
const key = (y, m, d) => y + '-' + pad(m + 1) + '-' + pad(d)
const img = n => '/common/' + n + '.png'

export default {
  private: { year: 2027, month: 0, monthImg: '', dayImg: '', numImg: '', cells: [], next: '', open: false, events: [], types: ['Class','Work','Exam','Gym','Meet','Birthday'] },
  onInit() {
    this.data = {}
    this.goToday()
    storage.get({ key: 'events', success: v => {
      if (v) this.data = JSON.parse(v)
      this.draw()
    } })
  },
  goToday() {
    const now = new Date()
    this.year = now.getFullYear()
    this.month = now.getMonth()
    this.draw()
  },
  move(n) {
    const d = new Date(this.year, this.month + n, 1)
    this.year = d.getFullYear()
    this.month = d.getMonth()
    this.draw()
  },
  draw() {
    const y = this.year
    const m = this.month
    const first = new Date(y, m, 1).getDay()
    const total = new Date(y, m + 1, 0).getDate()
    const now = new Date()
    const today = key(now.getFullYear(), now.getMonth(), now.getDate())
    const cells = []
    for (let i = 0; i < 42; i++) {
      const d = i - first + 1
      const ok = d > 0 && d <= total
      const k = ok ? key(y, m, d) : ''
      cells.push({
        d: ok ? d : 0,
        img: ok ? img((k === today ? 't' : i % 7 === 0 ? 's' : 'd') + d) : '',
        dot: this.data[k] ? '#64d2ff' : '#1c1c1e'
      })
    }
    this.cells = cells
    this.monthImg = img('m' + m)
    const soon = Object.keys(this.data).filter(k => k >= today).sort()[0]
    if (!soon) { this.next = 'Nothing coming up'; return }
    const p = soon.split('-').map(Number)
    const days = Math.round((new Date(p[0], p[1] - 1, p[2]) - new Date(now.getFullYear(), now.getMonth(), now.getDate())) / 86400000)
    this.next = this.data[soon][0] + (days === 0 ? ' today' : days === 1 ? ' tomorrow' : ' in ' + days + ' days')
  },
  pickDay(d) {
    if (!d) return
    this.picked = key(this.year, this.month, d)
    this.dayImg = img('n' + new Date(this.year, this.month, d).getDay())
    this.numImg = img('t' + d)
    this.events = (this.data[this.picked] || []).slice()
    this.open = true
  },
  add(t) {
    if (this.events.length >= 3) return
    this.update(this.events.concat([t]))
    vibrator.vibrate({ mode: 'short' })
  },
  remove(i) { this.update(this.events.filter((e, n) => n !== i)) },
  update(list) {
    this.events = list
    if (list.length) this.data[this.picked] = list
    else delete this.data[this.picked]
    storage.set({ key: 'events', value: JSON.stringify(this.data) })
  },
  close() {
    this.open = false
    this.draw()
  },
  exit() { app.terminate() },
  swipe(e) {
    if (e.direction !== 'right') return
    if (this.open) this.close()
    else this.exit()
  }
}
</script>
<style>
.page, .view { width: 212px; height: 520px; flex-direction: column; align-items: center; background-color: #000000; }
.year { width: 184px; margin-top: 30px; color: #ff6961; font-size: 18px; }
.month { width: 184px; height: 48px; }
.panel { width: 204px; padding: 6px 3px; border-radius: 28px; background-color: #1c1c1e; flex-direction: column; }
.week { width: 196px; height: 20px; }
.grid { width: 196px; height: 228px; flex-wrap: wrap; }
.cell { width: 28px; height: 38px; flex-direction: column; align-items: center; }
.num { width: 28px; height: 28px; }
.dot { width: 6px; height: 6px; border-radius: 3px; margin-top: 2px; }
.nav { width: 196px; margin-top: 8px; justify-content: space-between; }
.btn { width: 92px; height: 40px; border-radius: 20px; background-color: #2c2c2e; color: #ffffff; font-size: 19px; text-align: center; }
.small { width: 44px; font-size: 28px; }
.exit { height: 36px; color: #ff453a; font-size: 17px; }
.next { width: 190px; margin-top: 6px; margin-bottom: 6px; color: #c7c7cc; font-size: 15px; text-align: center; }
.dayname { width: 184px; height: 24px; margin-top: 40px; }
.date { width: 184px; height: 56px; align-items: center; }
.small-month { width: 138px; height: 36px; margin-left: 8px; }
.event { width: 188px; height: 40px; margin-bottom: 5px; border-radius: 16px; background-color: #0a3d5c; color: #ffffff; font-size: 20px; text-align: center; }
.chips { width: 196px; flex-wrap: wrap; justify-content: center; margin-bottom: 10px; }
.chip { width: 92px; height: 40px; margin: 3px; border-radius: 20px; background-color: #2c2c2e; color: #ffffff; font-size: 17px; text-align: center; }
</style>
E
npm run build && ls dist
