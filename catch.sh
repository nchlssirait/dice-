mkdir -p tilt3/src/common tilt3/src/pages/index
L=tilt2.sh; [ -f $L ] || L=setup.sh
(cd tilt3 && grep 'base64 -d >' ../$L | bash)
cd tilt3
cat > package.json <<'E'
{"name":"tilt3","version":"3.0.0","private":true,"scripts":{"build":"aiot build"},"devDependencies":{"aiot-toolkit":"2.0.5"}}
E
cat > src/manifest.json <<'E'
{"package":"com.example.tilt","name":"Tilt Catch","versionName":"3.0.0","versionCode":3,"minPlatformVersion":1000,"icon":"/common/logo.png","deviceTypeList":["watch"],"features":[{"name":"system.app"},{"name":"system.vibrator"},{"name":"system.sensor"},{"name":"system.brightness"}],"config":{"designWidth":212},"router":{"entry":"pages/index","pages":{"pages/index":{"component":"index"}}}}
E
echo '<script>export default {}</script>' > src/app.ux
cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page" style="background-color: {{t.bg}};" onswipe="swipe">
    <text class="info">{{info}}</text>
    <div class="menu" if="{{mode === 'menu'}}">
      <text class="theme" for="{{themes}}" style="background-color: {{$item.btn}};" onclick="start($idx)">{{$item.name}}</text>
      <text class="hint">Swipe right to exit</text>
    </div>
    <div class="field" else>
      <div class="o" style="left: {{rx - ring / 2}}px; top: {{ry - ring / 2}}px; width: {{ring}}px; height: {{ring}}px; border: 3px solid {{ring ? t.goal : t.bg}};"></div>
      <div class="o" style="left: {{gx - g / 2}}px; top: {{gy - g / 2}}px; width: {{g}}px; height: {{g}}px; background-color: {{t.goal}};"></div>
      <div class="o" style="left: {{tx}}px; top: {{ty}}px; width: 14px; height: 14px; background-color: {{t.trail}};"></div>
      <div class="o" style="left: {{x - w / 2}}px; top: {{y - h / 2}}px; width: {{w}}px; height: {{h}}px; background-color: {{t.ball}};">
        <div class="o" style="left: {{w * 0.18}}px; top: {{h * 0.18}}px; width: 9px; height: 9px; background-color: {{t.spot}};"></div>
        <div class="o" style="left: {{w * 0.55}}px; top: {{h * 0.35}}px; width: 8px; height: 8px; background-color: {{t.spot2}};"></div>
        <div class="o" style="left: {{w * 0.3}}px; top: {{h * 0.62}}px; width: 8px; height: 8px; background-color: {{t.spot2}};"></div>
      </div>
    </div>
  </div>
</template>
<script>
import app from '@system.app'
import sensor from '@system.sensor'
import vibrator from '@system.vibrator'
import brightness from '@system.brightness'

const FLIP_X = -1
const FLIP_Y = 1
const THEMES = [
  { name: 'Soccer', btn: '#1b7f3a', bg: '#0d4f24', ball: '#ffffff', spot: '#111111', spot2: '#111111', goal: '#ffe63c', trail: '#7fbf8f' },
  { name: 'Grapes', btn: '#6a1b9a', bg: '#1d0a2e', ball: '#8e24aa', spot: '#e1bee7', spot2: '#6a1b9a', goal: '#8bc34a', trail: '#5e2a75' },
  { name: 'Marble', btn: '#1565c0', bg: '#06192f', ball: '#29b6f6', spot: '#ffffff', spot2: '#81d4fa', goal: '#ff8a65', trail: '#1c5f8a' },
  { name: 'Candy', btn: '#d81b60', bg: '#2e0a1c', ball: '#ff4081', spot: '#ffffff', spot2: '#ffd1e3', goal: '#40e0d0', trail: '#8a2450' }
]

export default {
  private: { mode: 'menu', info: 'Pick a theme', themes: THEMES, t: THEMES[2], best: 0, x: 106, y: 260, w: 32, h: 32, tx: 99, ty: 253, gx: 106, gy: 150, g: 26, rx: 0, ry: 0, ring: 0 },
  start(i) {
    this.halt()
    this.t = THEMES[i]
    this.mode = 'play'
    this.frame = 0
    this.score = 0
    this.vx = this.vy = 0
    this.zero = null
    this.last = { x: 0, y: 0 }
    this.x = 106
    this.y = 260
    this.gy = 150
    this.ring = 0
    this.info = 'Hold still 3'
    brightness.setKeepScreenOn({ keepScreenOn: true })
    sensor.subscribeAccelerometer({ interval: 'game', callback: d => { this.last = d } })
    this.loop = setInterval(() => this.step(), 33)
  },
  step() {
    const f = ++this.frame
    this.g = 26 + Math.round(4 * Math.sin(f / 5))
    if (f < 90) {
      this.info = 'Hold still ' + (3 - Math.floor(f / 30))
      return
    }
    if (!this.zero) this.zero = { x: this.last.x, y: this.last.y }
    this.vx = this.vx * 0.86 + (this.last.x - this.zero.x) * FLIP_X * 0.35
    this.vy = this.vy * 0.86 + (this.last.y - this.zero.y) * FLIP_Y * 0.35
    this.tx = this.x - 7
    this.ty = this.y - 7
    let x = this.x + this.vx
    let y = this.y + this.vy
    if (x < 24 || x > 188) { this.vx *= -0.6; x = Math.max(24, Math.min(188, x)) }
    if (y < 90 || y > 450) { this.vy *= -0.6; y = Math.max(90, Math.min(450, y)) }
    this.x = x
    this.y = y
    const ax = Math.min(10, Math.abs(this.vx))
    const ay = Math.min(10, Math.abs(this.vy))
    this.w = 32 + Math.round((ax - ay) / 2)
    this.h = 32 + Math.round((ay - ax) / 2)
    if (this.ring) this.ring = this.ring > 80 ? 0 : this.ring + 8
    if (Math.hypot(x - this.gx, y - this.gy) < 28) this.collect()
    const left = 30 - Math.floor((f - 90) / 30)
    if (left <= 0) return this.finish()
    this.info = left + 's  ' + this.score
  },
  collect() {
    this.score += 1
    this.rx = this.gx
    this.ry = this.gy
    this.ring = 24
    this.gx = 30 + Math.floor(Math.random() * 152)
    this.gy = 110 + Math.floor(Math.random() * 320)
    vibrator.vibrate({ mode: 'short' })
  },
  finish() {
    this.halt()
    if (this.score > this.best) this.best = this.score
    this.mode = 'menu'
    this.info = 'Got ' + this.score + ', best ' + this.best
  },
  halt() {
    clearInterval(this.loop)
    sensor.unsubscribeAccelerometer()
    brightness.setKeepScreenOn({ keepScreenOn: false })
  },
  swipe(e) {
    if (e.direction !== 'right') return
    if (this.mode === 'menu') return app.terminate()
    this.halt()
    this.mode = 'menu'
    this.info = 'Pick a theme'
  },
  onHide() { if (this.mode === 'play') this.finish() },
  onDestroy() { this.halt() }
}
</script>
<style>
.page { width: 212px; height: 520px; }
.info { position: absolute; left: 0px; top: 40px; width: 212px; color: #ffffff; font-size: 22px; text-align: center; }
.menu { position: absolute; left: 0px; top: 90px; width: 212px; height: 390px; flex-direction: column; align-items: center; }
.theme { width: 172px; height: 70px; border-radius: 35px; margin: 7px; color: #ffffff; font-size: 26px; text-align: center; }
.hint { color: #aaaaaa; font-size: 16px; margin-top: 8px; }
.field { position: absolute; left: 0px; top: 0px; width: 212px; height: 520px; }
.o { position: absolute; border-radius: 50px; }
</style>
E
npm install && npm run build && ls dist
