mkdir -p src/common
grep 'base64 -d' setup.sh | bash
mkdir -p tilt/src/common tilt/src/pages/index
cp src/common/logo.png tilt/src/common/
cd tilt
cat > package.json <<'E'
{"name":"tilt","version":"1.0.0","private":true,"scripts":{"build":"aiot build"},"devDependencies":{"aiot-toolkit":"2.0.5"}}
E
cat > src/manifest.json <<'E'
{"package":"com.example.tilt","name":"Tilt Catch","versionName":"1.0.0","versionCode":1,"minPlatformVersion":1000,"icon":"/common/logo.png","deviceTypeList":["watch"],"features":[{"name":"system.vibrator"},{"name":"system.sensor"},{"name":"system.brightness"}],"config":{"designWidth":212},"router":{"entry":"pages/index","pages":{"pages/index":{"component":"index"}}}}
E
echo '<script>export default {}</script>' > src/app.ux
cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page" onclick="start">
    <text class="info">{{info}}</text>
    <div class="dot" style="left: {{dx}}px; top: {{dy}}px;"></div>
    <div class="ball" style="left: {{x}}px; top: {{y}}px;"></div>
  </div>
</template>
<script>
import sensor from '@system.sensor'
import vibrator from '@system.vibrator'
import brightness from '@system.brightness'

const FLIP_X = -1
const FLIP_Y = 1

export default {
  private: { info: 'Tap to play', x: 92, y: 250, dx: 92, dy: 150, score: 0, best: 0, left: 30, playing: false },
  start() {
    if (this.playing) return
    this.playing = true
    this.score = 0
    this.left = 30
    this.x = 92
    this.y = 250
    this.info = '30s  0'
    brightness.setKeepScreenOn({ keepScreenOn: true })
    sensor.subscribeAccelerometer({ interval: 'game', callback: d => this.move(d) })
    this.clock = setInterval(() => {
      this.left -= 1
      if (this.left <= 0) this.stop()
      else this.info = this.left + 's  ' + this.score
    }, 1000)
  },
  move(d) {
    this.x = Math.max(20, Math.min(164, this.x + d.x * FLIP_X))
    this.y = Math.max(90, Math.min(420, this.y + d.y * FLIP_Y))
    if (Math.abs(this.x - this.dx) < 24 && Math.abs(this.y - this.dy) < 24) {
      this.score += 1
      this.dx = 24 + Math.floor(Math.random() * 136)
      this.dy = 100 + Math.floor(Math.random() * 300)
      vibrator.vibrate({ mode: 'short' })
    }
  },
  halt() {
    clearInterval(this.clock)
    sensor.unsubscribeAccelerometer()
    brightness.setKeepScreenOn({ keepScreenOn: false })
    this.playing = false
  },
  stop() {
    this.halt()
    if (this.score > this.best) this.best = this.score
    this.info = 'Got ' + this.score + ', best ' + this.best
  },
  onHide() {
    if (this.playing) this.stop()
  },
  onDestroy() { this.halt() }
}
</script>
<style>
.page { width: 212px; height: 520px; background-color: #000000; }
.info { position: absolute; left: 0px; top: 40px; width: 212px; color: #ffffff; font-size: 22px; text-align: center; }
.ball { position: absolute; width: 28px; height: 28px; border-radius: 14px; background-color: #ffffff; }
.dot { position: absolute; width: 24px; height: 24px; border-radius: 12px; background-color: #00d26a; }
</style>
E
npm install && npm run build && ls dist
