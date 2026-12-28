[ -f cal.sh ] || { echo "Run this in the folder that has cal.sh"; exit 1; }
mkdir -p cal3/src/common cal3/src/pages/index
cd cal3
sed -n "/^cat > art.js <<'E'/,/^E\$/p" ../cal.sh | sed '1d;$d' > art.js && node art.js || exit 1
cat > package.json <<'E'
{"name":"cal3","version":"3.0.0","private":true,"scripts":{"build":"aiot build"},"devDependencies":{"aiot-toolkit":"2.0.5"}}
E
npm install || exit 1
npm install -D opentype.js@1.3.4 @resvg/resvg-js@2.6.2 @fontsource/playfair-display@5 @fontsource/manrope@5 @fontsource/dm-sans@5 || exit 1
cat > text.js <<'E'
const fs=require('fs'),ot=require('opentype.js'),{Resvg}=require('@resvg/resvg-js')
const load=(n,w,s='normal')=>{const b=fs.readFileSync(`node_modules/@fontsource/${n}/files/${n}-latin-${w}-${s}.woff`);return ot.parse(b.buffer.slice(b.byteOffset,b.byteOffset+b.byteLength))}
const big=load('playfair-display',700,'italic'),yr=load('playfair-display',400,'italic'),man=load('manrope',500),dm=load('dm-sans',400)
const C='#f3e2cb'
const path=(f,t,x,y,s,c)=>`<path fill="${c}" d="${f.getPath(t,x,y,s).toPathData(2)}"/>`
const mid=(f,t,cx,y,s,c)=>path(f,t,cx-f.getAdvanceWidth(t,s)/2,y,s,c)
const save=(n,w,h,body)=>fs.writeFileSync(`src/common/${n}.png`,new Resvg(`<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}">${body}</svg>`).render().asPng())
'Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec'.split(' ').forEach((m,i)=>save('m'+i,180,72,path(big,m,4,56,68,C)))
for(let y=2026;y<=2032;y++)save('y'+y,180,30,path(yr,String(y),6,23,25,C))
for(let d=1;d<=31;d++){
  save('d'+d,28,28,mid(man,String(d),14,19.5,15,'#fff'))
  save('t'+d,28,28,`<circle cx="14" cy="14" r="14" fill="${C}"/>`+mid(man,String(d),14,19.5,15,'#111'))
}
save('week',196,32,'<rect width="196" height="32" rx="16" fill="#1a1819"/>'+'Mon Tue Wed Thu Fri Sat Sun'.split(' ').map((d,i)=>mid(dm,d,14+i*28,20,11.5,'#d0d0d0')).join(''))
save('icon',26,26,`<g fill="none" stroke="${C}" stroke-width="2"><rect x="2" y="4" width="22" height="20" rx="5"/><path d="M8 1v5M18 1v5M2 10h22"/></g><g fill="${C}">`+[[8,15],[13,15],[18,15],[8,19],[13,19]].map(([x,y])=>`<circle cx="${x}" cy="${y}" r="1.4"/>`).join('')+'</g>')
E
node text.js || exit 1
cat > src/manifest.json <<'E'
{"package":"com.example.calendar","name":"Calendar","versionName":"3.0.0","versionCode":3,"minPlatformVersion":1000,"icon":"/common/cal.png","deviceTypeList":["watch"],"features":[{"name":"system.app"},{"name":"system.storage"}],"config":{"designWidth":212},"router":{"entry":"pages/index","pages":{"pages/index":{"component":"index"}}}}
E
echo '<script>export default {}</script>' > src/app.ux
cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page" onswipe="swipe">
    <div class="view" if="{{!open}}">
      <text class="time">{{time}}</text>
      <image class="month" src="{{monthImg}}" onclick="goToday"></image>
      <image class="year" src="{{yearImg}}"></image>
      <image class="week" src="/common/week.png"></image>
      <div class="grid">
        <div class="cell" for="{{cells}}" onclick="pick($item.d)">
          <image class="num" if="{{$item.d}}" src="{{$item.img}}"></image>
          <div class="dot" style="background-color: {{$item.dot}};"></div>
        </div>
      </div>
      <div class="card" onclick="pick(todayDay)">
        <image class="icon" src="/common/icon.png"></image>
        <div class="line"></div>
        <div class="words">
          <text class="today">Today</text>
          <text class="sub">{{summary}}</text>
        </div>
      </div>
      <text class="exit" onclick="exit">×</text>
    </div>
    <div class="view" else>
      <text class="title">{{title}}</text>
      <text class="event" for="{{events}}" onclick="remove($idx)">{{$item}}  ×</text>
      <text class="sub">{{events.length ? 'Tap to delete' : 'No events'}}</text>
      <div class="chips">
        <text class="chip" for="{{types}}" onclick="add($item)">+ {{$item}}</text>
      </div>
      <text class="chip" onclick="close">Done</text>
    </div>
  </div>
</template>
<script>
import app from '@system.app'
import storage from '@system.storage'

const pad = n => (n < 10 ? '0' : '') + n
const key = (y, m, d) => y + '-' + pad(m + 1) + '-' + pad(d)
const img = n => '/common/' + n + '.png'

export default {
  private: { time: '', monthImg: '', yearImg: '', cells: [], summary: 'No events', todayDay: 1, open: false, title: '', events: [], types: ['Class','Work','Exam','Gym','Meet','Birthday'] },
  onInit() {
    this.data = {}
    this.tick()
    this.timer = setInterval(() => this.tick(), 10000)
    this.goToday()
    storage.get({ key: 'events', success: v => {
      if (v) this.data = JSON.parse(v)
      this.draw()
    } })
  },
  tick() {
    const n = new Date()
    this.time = pad(n.getHours()) + ':' + pad(n.getMinutes())
  },
  goToday() {
    const n = new Date()
    this.y = n.getFullYear()
    this.m = n.getMonth()
    this.todayDay = n.getDate()
    this.draw()
  },
  draw() {
    const y = this.y
    const m = this.m
    const first = (new Date(y, m, 1).getDay() + 6) % 7
    const total = new Date(y, m + 1, 0).getDate()
    const n = new Date()
    const today = key(n.getFullYear(), n.getMonth(), n.getDate())
    const cells = []
    for (let i = 0; i < Math.ceil((first + total) / 7) * 7; i++) {
      const d = i - first + 1
      const ok = d > 0 && d <= total
      const k = ok ? key(y, m, d) : ''
      cells.push({ d: ok ? d : 0, img: ok ? img((k === today ? 't' : 'd') + d) : '', dot: this.data[k] ? '#f3e2cb' : '#000000' })
    }
    this.cells = cells
    this.monthImg = img('m' + m)
    this.yearImg = img('y' + y)
    const list = this.data[today]
    this.summary = list ? list.join(', ').slice(0, 16) : 'No events'
  },
  pick(d) {
    if (!d) return
    const now = new Date()
    this.picked = key(this.y, this.m, d)
    if (d === this.todayDay && (this.m !== now.getMonth() || this.y !== now.getFullYear())) this.picked = key(this.y, this.m, d)
    this.title = d + '/' + (this.m + 1) + '/' + this.y
    this.events = (this.data[this.picked] || []).slice()
    this.open = true
  },
  add(t) {
    if (this.events.length < 3) this.update(this.events.concat([t]))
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
    if (e.direction === 'right') return this.open ? this.close() : this.exit()
    if (this.open || e.direction === 'left') return
    const d = new Date(this.y, this.m + (e.direction === 'up' ? 1 : -1), 1)
    if (d.getFullYear() < 2026 || d.getFullYear() > 2032) return
    this.y = d.getFullYear()
    this.m = d.getMonth()
    this.draw()
  },
  onDestroy() { clearInterval(this.timer) }
}
</script>
<style>
.page, .view { width: 212px; height: 520px; flex-direction: column; align-items: center; background-color: #000000; }
.time { margin-top: 14px; height: 28px; color: #ffffff; font-size: 22px; }
.month { width: 180px; height: 72px; margin-top: 10px; }
.year { width: 180px; height: 30px; }
.week { width: 196px; height: 32px; margin-top: 8px; }
.grid { width: 196px; height: 198px; margin-top: 6px; flex-wrap: wrap; align-content: flex-start; }
.cell { width: 28px; height: 33px; flex-direction: column; align-items: center; }
.num { width: 28px; height: 28px; }
.dot { width: 4px; height: 4px; border-radius: 2px; }
.card { width: 180px; height: 56px; margin-top: 6px; border-radius: 28px; background-color: #1a1819; align-items: center; }
.icon { width: 26px; height: 26px; margin-left: 20px; }
.line { width: 1px; height: 30px; margin: 0px 14px; background-color: #555555; }
.words { flex-direction: column; }
.today { color: #f3e2cb; font-size: 17px; font-weight: bold; }
.sub { color: #a8a8a8; font-size: 14px; }
.exit { width: 44px; height: 28px; margin-top: 6px; border-radius: 14px; background-color: #1a1819; color: #a8a8a8; font-size: 20px; text-align: center; }
.title { margin-top: 50px; margin-bottom: 12px; color: #f3e2cb; font-size: 28px; }
.event { width: 184px; height: 40px; margin-bottom: 5px; border-radius: 20px; background-color: #f3e2cb; color: #111111; font-size: 19px; text-align: center; }
.chips { width: 196px; flex-wrap: wrap; justify-content: center; margin: 8px 0px; }
.chip { width: 92px; height: 40px; margin: 3px; border-radius: 20px; background-color: #1a1819; color: #ffffff; font-size: 16px; text-align: center; }
</style>
E
npm run build && ls dist
