mkdir -p cal/src/common cal/src/pages/index
cd cal
cat > art.js <<'E'
const fs=require('fs'),zlib=require('zlib')
const rr=(x,y,l,t,w,h,r)=>Math.hypot(x-Math.max(l+r,Math.min(l+w-r,x)),y-Math.max(t+r,Math.min(t+h-r,y)))<=r
const crc=b=>{let c=~0;for(const v of b){c^=v;for(let i=0;i<8;i++)c=(c>>>1)^(0xedb88320&-(c&1))}return ~c>>>0}
const u=n=>{const b=Buffer.alloc(4);b.writeUInt32BE(n);return b}
const chunk=(t,d)=>{const b=Buffer.concat([Buffer.from(t),d]);return Buffer.concat([u(d.length),b,u(crc(b))])}
function png(name,W,H,f){
  const raw=Buffer.alloc((W*4+1)*H)
  for(let y=0;y<H;y++)for(let x=0;x<W;x++){
    const s=[0,0,0];let n=0
    for(let i=0;i<4;i++)for(let j=0;j<4;j++){const c=f(x+(i+.5)/4,y+(j+.5)/4);if(c){n++;c.forEach((v,k)=>s[k]+=v)}}
    const p=y*(W*4+1)+1+x*4
    s.forEach((v,k)=>raw[p+k]=n?Math.round(v/n):0)
    raw[p+3]=Math.round(n*255/16)
  }
  fs.writeFileSync('src/common/'+name,Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',Buffer.concat([u(W),u(H),Buffer.from([8,6,0,0,0])])),chunk('IDAT',zlib.deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]))
}
png('cal.png',120,120,(x,y)=>{
  if(!rr(x,y,2,2,116,116,30))return null
  if(y<38)return [255,95-y,88-y/2]
  for(let r=0;r<3;r++)for(let c=0;c<4;c++)if(rr(x,y,18+c*23,50+r*21,15,13,5))return r==1&&c==2?[255,59,48]:[174,174,184]
  const g=252-(y-38)*0.2
  return [g,g,g+2]
})
const blobs=[[10,40,120,70,90,255],[215,170,110,190,70,210],[0,420,130,20,150,190],[200,520,110,255,90,110]]
png('bg.png',212,520,(x,y)=>{
  const c=[8,8,18]
  for(const [bx,by,r,...k] of blobs){const a=Math.exp(-((x-bx)**2+(y-by)**2)/(r*r*0.6))*0.7;k.forEach((v,i)=>c[i]+=(v-c[i])*a)}
  return c
})
E
node art.js
cat > package.json <<'E'
{"name":"cal","version":"1.0.0","private":true,"scripts":{"build":"aiot build"},"devDependencies":{"aiot-toolkit":"2.0.5"}}
E
cat > src/manifest.json <<'E'
{"package":"com.example.calendar","name":"Calendar","versionName":"1.0.0","versionCode":1,"minPlatformVersion":1000,"icon":"/common/cal.png","deviceTypeList":["watch"],"features":[{"name":"system.app"},{"name":"system.storage"},{"name":"system.vibrator"}],"config":{"designWidth":212},"router":{"entry":"pages/index","pages":{"pages/index":{"component":"index"}}}}
E
echo '<script>export default {}</script>' > src/app.ux
cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page" onswipe="swipe">
    <image class="full" src="/common/bg.png"></image>
    <div class="glow g1"></div>
    <div class="glow g2"></div>
    <div class="full col" if="{{!open}}">
      <text class="year">{{year}}</text>
      <text class="month">{{monthName}}</text>
      <div class="glass">
        <div class="week">
          <text class="wd" for="{{heads}}">{{$item}}</text>
        </div>
        <div class="grid">
          <div class="cell" for="{{cells}}" onclick="pickDay($item.d)">
            <text class="num" style="background-color: {{$item.bg}}; color: {{$item.fg}};">{{$item.d || ''}}</text>
            <div class="dot" style="background-color: {{$item.dot}};"></div>
          </div>
        </div>
      </div>
      <div class="nav">
        <text class="round" onclick="move(-1)">‹</text>
        <text class="today" onclick="goToday">Today</text>
        <text class="round" onclick="move(1)">›</text>
      </div>
      <text class="next">{{next}}</text>
    </div>
    <div class="full col sheet" else>
      <text class="year">{{when}}</text>
      <text class="month">{{title}}</text>
      <text class="event" for="{{events}}" onclick="remove($idx)">{{$item}}  ×</text>
      <text class="next">{{events.length ? 'Tap an event to delete' : 'No events yet'}}</text>
      <div class="chips">
        <text class="chip" for="{{types}}" onclick="add($item)">+ {{$item}}</text>
      </div>
      <text class="today" onclick="close">Done</text>
    </div>
  </div>
</template>
<script>
import app from '@system.app'
import storage from '@system.storage'
import vibrator from '@system.vibrator'

const MONTHS = ['January','February','March','April','May','June','July','August','September','October','November','December']
const DAYS = ['Sunday','Monday','Tuesday','Wednesday','Thursday','Friday','Saturday']
const pad = n => (n < 10 ? '0' : '') + n
const key = (y, m, d) => y + '-' + pad(m + 1) + '-' + pad(d)

export default {
  private: { year: 2027, month: 0, monthName: '', cells: [], next: '', open: false, title: '', when: '', events: [], heads: ['S','M','T','W','T','F','S'], types: ['Class','Work','Exam','Gym','Meet','Birthday'] },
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
        bg: k === today ? '#ff453a' : 'rgba(0,0,0,0)',
        fg: i % 7 === 0 && k !== today ? '#ff8a80' : '#ffffff',
        dot: this.data[k] ? '#64d2ff' : 'rgba(0,0,0,0)'
      })
    }
    this.cells = cells
    this.monthName = MONTHS[m]
    const soon = Object.keys(this.data).filter(k => k >= today).sort()[0]
    if (!soon) { this.next = 'Nothing coming up'; return }
    const p = soon.split('-').map(Number)
    const days = Math.round((new Date(p[0], p[1] - 1, p[2]) - new Date(now.getFullYear(), now.getMonth(), now.getDate())) / 86400000)
    this.next = this.data[soon][0] + (days === 0 ? ' today' : days === 1 ? ' tomorrow' : ' in ' + days + ' days')
  },
  pickDay(d) {
    if (!d) return
    this.picked = key(this.year, this.month, d)
    this.when = DAYS[new Date(this.year, this.month, d).getDay()]
    this.title = d + ' ' + MONTHS[this.month].slice(0, 3)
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
  swipe(e) {
    if (e.direction !== 'right') return
    if (this.open) this.close()
    else app.terminate()
  }
}
</script>
<style>
.page { width: 212px; height: 520px; }
.full { position: absolute; left: 0px; top: 0px; width: 212px; height: 520px; }
.col { flex-direction: column; align-items: center; animation-name: rise; animation-duration: 450ms; animation-timing-function: ease-out; }
.year { width: 184px; margin-top: 36px; color: #ff6961; font-size: 19px; font-weight: bold; }
.month { width: 184px; margin-bottom: 10px; color: #ffffff; font-size: 34px; font-weight: bold; }
.glass { width: 204px; padding: 6px 3px; border-radius: 28px; border: 1px solid rgba(255,255,255,0.3); background-color: rgba(255,255,255,0.11); flex-direction: column; }
.week { width: 196px; }
.wd { width: 28px; color: #b0b0be; font-size: 14px; text-align: center; }
.grid { width: 196px; height: 240px; flex-wrap: wrap; }
.cell { width: 28px; height: 40px; flex-direction: column; align-items: center; }
.num { width: 28px; height: 28px; border-radius: 14px; font-size: 16px; text-align: center; }
.dot { width: 6px; height: 6px; border-radius: 3px; margin-top: 2px; }
.nav { width: 196px; margin-top: 14px; justify-content: space-between; }
.round, .today { height: 46px; border-radius: 23px; border: 1px solid rgba(255,255,255,0.3); background-color: rgba(255,255,255,0.14); color: #ffffff; text-align: center; }
.round { width: 46px; font-size: 30px; }
.today { width: 88px; font-size: 20px; }
.next { width: 190px; margin-top: 10px; margin-bottom: 8px; color: #c7c7d1; font-size: 16px; text-align: center; }
.event { width: 188px; height: 40px; margin-bottom: 5px; border-radius: 16px; background-color: rgba(100,210,255,0.28); color: #ffffff; font-size: 20px; text-align: center; }
.chips { width: 196px; flex-wrap: wrap; justify-content: center; margin-bottom: 10px; }
.chip { width: 92px; height: 40px; margin: 3px; border-radius: 20px; background-color: rgba(255,255,255,0.14); color: #ffffff; font-size: 17px; text-align: center; }
.glow { position: absolute; background-color: rgba(255,255,255,0.07); animation-name: float; animation-iteration-count: infinite; animation-timing-function: ease-in-out; }
.g1 { left: -40px; top: 100px; width: 130px; height: 130px; border-radius: 65px; animation-duration: 8000ms; }
.g2 { left: 130px; top: 350px; width: 110px; height: 110px; border-radius: 55px; animation-duration: 6000ms; }
@keyframes rise { from { opacity: 0; transform: translateY(24px); } to { opacity: 1; transform: translateY(0px); } }
@keyframes float { 0% { transform: translateY(0px); } 50% { transform: translateY(45px); } 100% { transform: translateY(0px); } }
</style>
E
npm install && npm run build && ls dist
