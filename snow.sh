mkdir -p snow/src/common snow/src/pages/index
L=tilt2.sh; [ -f $L ] || L=setup.sh
(cd snow && grep 'base64 -d >' ../$L | bash)
cd snow
cat > globe.js <<'E'
const fs=require('fs'),zlib=require('zlib')
const W=212,H=520
const cl=v=>Math.max(0,Math.min(1,v))
const mix=(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*cl(t))
const light=(c,d)=>c.map(v=>v*(0.3+0.85*cl(d)))
function ball(x,y,cx,cy,r,col,c){
  const nx=(x-cx)/r,ny=(y-cy)/r,q=nx*nx+ny*ny
  if(q>1)return c
  return light(col,-0.5*nx-0.6*ny+0.62*Math.sqrt(1-q))
}
function pixel(x,y){
  let c=mix([8,10,24],[22,18,44],y/H)
  c=mix(c,[0,0,0],Math.hypot((x-106)/95,(y-418)/20)<1?0.6:0)
  const u=(x-106)/84
  if(y>300&&y<404+14*Math.sqrt(cl(1-u*u))&&Math.abs(u)<1){
    const n=Math.sqrt(1-u*u)
    c=light([150,82,44],n*0.8-u*0.45).map(v=>v+7*Math.sin(y*1.3+3*Math.sin(x/17)))
    if(y>352&&y<372)c=light([235,188,80],n*0.8-u*0.5).map(v=>v+90*Math.exp(-((u+0.4)**2)*30))
  }
  const dx=(x-106)/100,dy=(y-220)/100,q=dx*dx+dy*dy
  if(q<=1){
    const z=Math.sqrt(1-q)
    c=mix([14,30,78],[90,140,200],(y-130)/190)
    const g=272+22*((x-106)/100)**2
    if(y>g)c=light([228,238,255],1.05-(y-g)/110-dx*0.25)
    c=mix(c,[60,80,130],Math.hypot((x-84)/38,(y-282)/8)<1?0.45:0)
    if(Math.abs(x-80)<6&&y>260&&y<283)c=light([120,74,40],0.8-(x-80)/9)
    for(const [top,bot,half] of [[206,266,38],[180,234,30],[156,204,22]]){
      const w=half*(y-top)/(bot-top),s=(x-80)/w
      if(y>top&&y<bot+6*(1-s*s)&&Math.abs(s)<1){
        c=light([34,128,86],Math.sqrt(1-s*s)*0.8-s*0.45)
        if(y>bot-5+4*Math.sin(x/3))c=mix(c,[220,235,255],0.75)
      }
    }
    c=ball(x,y,142,268,22,[245,248,255],c)
    c=ball(x,y,142,237,15,[245,248,255],c)
    for(const [ex,ey] of [[137,233],[147,233],[142,256],[142,266]])if(Math.hypot(x-ex,y-ey)<2.2)c=[20,20,30]
    if(x>142&&x<156&&Math.abs(y-240)<(156-x)/5)c=[255,140,40]
    if(y>248&&y<255&&Math.abs(x-142)<13)c=light([220,40,60],0.9-(x-142)/30)
    c=mix(c,[190,220,255],(1-z)**2.2*0.85)
    const h=Math.hypot((x-68)/17+(y-176)/60,(y-166)/28)
    c=mix(c,[255,255,255],(1-h)*0.9)
    c=mix(c,[255,255,255],(1-Math.hypot(x-148,y-290)/14)*0.5)
  }
  return c
}
const raw=Buffer.alloc((W*3+1)*H)
for(let y=0;y<H;y++)for(let x=0;x<W;x++){
  const s=[0,0,0]
  for(const [a,b] of [[.25,.25],[.75,.25],[.25,.75],[.75,.75]])pixel(x+a,y+b).forEach((v,i)=>s[i]+=Math.max(0,Math.min(255,v))/4)
  s.forEach((v,i)=>raw[y*(W*3+1)+1+x*3+i]=Math.round(v))
}
const crc=b=>{let c=~0;for(const v of b){c^=v;for(let i=0;i<8;i++)c=(c>>>1)^(0xedb88320&-(c&1))}return ~c>>>0}
const u32=n=>{const b=Buffer.alloc(4);b.writeUInt32BE(n);return b}
const chunk=(t,d)=>{const b=Buffer.concat([Buffer.from(t),d]);return Buffer.concat([u32(d.length),b,u32(crc(b))])}
fs.writeFileSync('src/common/globe.png',Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',Buffer.concat([u32(W),u32(H),Buffer.from([8,2,0,0,0])])),chunk('IDAT',zlib.deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]))
E
node globe.js
cat > package.json <<'E'
{"name":"snow","version":"1.0.0","private":true,"scripts":{"build":"aiot build"},"devDependencies":{"aiot-toolkit":"2.0.5"}}
E
cat > src/manifest.json <<'E'
{"package":"com.example.snowglobe","name":"Snow Globe","versionName":"1.0.0","versionCode":1,"minPlatformVersion":1000,"icon":"/common/logo.png","deviceTypeList":["watch"],"features":[{"name":"system.app"},{"name":"system.sensor"},{"name":"system.brightness"}],"config":{"designWidth":212},"router":{"entry":"pages/index","pages":{"pages/index":{"component":"index"}}}}
E
echo '<script>export default {}</script>' > src/app.ux
cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page" onswipe="swipe" onclick="shake">
    <image class="bg" src="/common/globe.png"></image>
    <div class="flake" for="{{flakes}}" style="left: {{$item.x}}px; top: {{$item.y}}px; width: {{$item.s}}px; height: {{$item.s}}px; background-color: {{$item.c}};"></div>
    <text class="hint">Shake me</text>
  </div>
</template>
<script>
import app from '@system.app'
import sensor from '@system.sensor'
import brightness from '@system.brightness'

export default {
  private: { flakes: [] },
  onInit() {
    this.parts = []
    for (let i = 0; i < 32; i++) {
      const s = 2 + i % 4
      this.parts.push({ x: 40 + Math.random() * 130, y: 140 + Math.random() * 130, vx: 0, vy: 0, s, c: ['#8fa8d0', '#b8cbe8', '#dde8ff', '#ffffff'][i % 4] })
    }
  },
  onShow() {
    brightness.setKeepScreenOn({ keepScreenOn: true })
    let last = null
    sensor.subscribeAccelerometer({ interval: 'game', callback: d => {
      if (last) {
        const force = Math.abs(d.x - last.x) + Math.abs(d.y - last.y) + Math.abs(d.z - last.z)
        if (force > 6) this.shake()
      }
      last = { x: d.x, y: d.y, z: d.z }
    } })
    this.t = 0
    this.loop = setInterval(() => this.step(), 60)
  },
  shake() {
    for (const p of this.parts) {
      p.vx = (Math.random() - 0.5) * 16
      p.vy = -Math.random() * 12
    }
  },
  step() {
    this.t += 1
    this.flakes = this.parts.map((p, i) => {
      p.vx = p.vx * 0.92 + Math.sin((this.t + i * 7) / 9) * 0.08
      p.vy = p.vy * 0.92 + 0.05 * p.s
      p.x += p.vx
      p.y += p.vy
      const dx = p.x - 106
      const dy = p.y - 220
      const r = Math.hypot(dx, dy)
      if (r > 92) {
        p.x = 106 + dx / r * 92
        p.y = 220 + dy / r * 92
        p.vx *= -0.4
        p.vy *= 0.4
      }
      const floor = 272 + i % 6 * 4
      if (p.y > floor) {
        p.y = floor
        p.vx *= 0.5
        p.vy = 0
      }
      return { x: Math.round(p.x), y: Math.round(p.y), s: p.s, c: p.c }
    })
  },
  swipe(e) { if (e.direction === 'right') app.terminate() },
  stop() {
    clearInterval(this.loop)
    sensor.unsubscribeAccelerometer()
    brightness.setKeepScreenOn({ keepScreenOn: false })
  },
  onHide() { this.stop() },
  onDestroy() { this.stop() }
}
</script>
<style>
.page { width: 212px; height: 520px; }
.bg { position: absolute; left: 0px; top: 0px; width: 212px; height: 520px; }
.flake { position: absolute; border-radius: 3px; }
.hint { position: absolute; left: 0px; top: 450px; width: 212px; color: #aab8d8; font-size: 18px; text-align: center; }
</style>
E
npm install && npm run build && ls dist
