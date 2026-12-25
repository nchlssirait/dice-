mkdir -p tilt2/src/common tilt2/src/pages/index
cd tilt2
echo 'iVBORw0KGgoAAAANSUhEUgAAAGAAAABgBAMAAAAQtmoLAAAAElBMVEX/////5jwA5qr/lr7/PII8FHgpNJLRAAABrElEQVR42u1W0Y3DIAx9kAyQbBBlgkhdoB+3wm3bjy5QKRNU2aAM0MJ9tEecgI2ja6We1EolxPB4zxg7mG9s+1l8AP8SUMvDtxHATg843dtqUEo6UR4F4LRUVgTcsn0r+5uy8YAx/2o1guj78yI9MgarVBQthaOBC2AajaQxzkdw1CQ7HUgrMzwEO/q4lRnC6lkEuKTDAkbWaBWKFpo+heyvAJPpcYCBNYqSmqRTAJhUEQeoFis3xMak6KUH/PRY2hR3KVwAwPZAizmnB5bhN4nRn9Fq4jCnS5e6ZaU0WIwOLIDk44KCAzBFpWIBDrgeDgnFwAECgCNwXI3vWEkOuOL+JxSVuK3H2EQHBhYQcrtCv9O1Isk23ASS6akkJ8aRcXofG2URqCWp2XzY8wT5leqv96l8/rwN4KdtDH7KBa7hAdOrnfbZ422eyDBlj2tTYgiyonyZEQhKhcxottVJBBTQpRRGyAdy7BrHE0QGT0zxGtkKcVicI9POLSPJr74JbSnShKDfcFptV5y/qhq2f3UR0AM65pvJAqyazZLN77YArNadWhmvz834zQA/eXNd3LJTBigAAAAASUVORK5CYII=' | base64 -d > src/common/logo.png
cat > package.json <<'E'
{"name":"tilt","version":"2.0.0","private":true,"scripts":{"build":"aiot build"},"devDependencies":{"aiot-toolkit":"2.0.5"}}
E
cat > src/manifest.json <<'E'
{"package":"com.example.tilt","name":"Tilt Catch","versionName":"2.0.0","versionCode":2,"minPlatformVersion":1000,"icon":"/common/logo.png","deviceTypeList":["watch"],"features":[{"name":"system.vibrator"},{"name":"system.sensor"},{"name":"system.brightness"}],"config":{"designWidth":212},"router":{"entry":"pages/index","pages":{"pages/index":{"component":"index"}}}}
E
echo '<script>export default {}</script>' > src/app.ux
cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page" style="background-color: {{bg}};" onclick="start">
    <text class="info" style="color: {{color}};">{{info}}</text>
    <text class="pop" style="left: {{px}}px; top: {{py}}px; color: {{color}};">{{pop}}</text>
    <div class="round" style="left: {{dx + 12 - size / 2}}px; top: {{dy + 12 - size / 2}}px; width: {{size}}px; height: {{size}}px; background-color: {{color}};"></div>
    <div class="round" style="left: {{bx + 9}}px; top: {{by + 9}}px; width: 10px; height: 10px; background-color: #7a2cbf;"></div>
    <div class="round" style="left: {{ax + 6}}px; top: {{ay + 6}}px; width: 16px; height: 16px; background-color: #c9379d;"></div>
    <div class="round" style="left: {{x}}px; top: {{y}}px; width: 28px; height: 28px; background-color: #ff3c82;"></div>
  </div>
</template>
<script>
import sensor from '@system.sensor'
import vibrator from '@system.vibrator'
import brightness from '@system.brightness'

const FLIP_X = -1
const FLIP_Y = 1
const COLORS = ['#00e6aa', '#ffe63c', '#3cc8ff', '#ff963c', '#b478ff']

export default {
  private: { info: 'Tap to play', bg: '#000000', color: '#00e6aa', pop: '', px: 0, py: 0, size: 24, x: 92, y: 250, ax: 92, ay: 250, bx: 92, by: 250, dx: 92, dy: 150, score: 0, best: 0, left: 30, playing: false },
  start() {
    if (this.playing) return
    this.playing = true
    this.score = 0
    this.left = 30
    this.ticks = 0
    this.x = this.ax = this.bx = 92
    this.y = this.ay = this.by = 250
    this.info = '30s  0'
    brightness.setKeepScreenOn({ keepScreenOn: true })
    sensor.subscribeAccelerometer({ interval: 'game', callback: d => this.move(d) })
    this.anim = setInterval(() => this.animate(), 100)
  },
  animate() {
    this.ticks += 1
    this.size = [20, 24, 28, 32, 28, 24][this.ticks % 6]
    if (this.pop) this.py -= 6
    if (this.ticks - this.caught > 2) this.bg = '#000000'
    if (this.ticks - this.caught > 5) this.pop = ''
    if (this.ticks % 10 === 0) {
      this.left -= 1
      if (this.left <= 0) return this.stop()
    }
    this.info = this.left + 's  ' + this.score
  },
  move(d) {
    this.bx = this.ax
    this.by = this.ay
    this.ax = this.x
    this.ay = this.y
    this.x = Math.max(20, Math.min(164, this.x + d.x * FLIP_X))
    this.y = Math.max(90, Math.min(420, this.y + d.y * FLIP_Y))
    if (Math.abs(this.x - this.dx) < 24 && Math.abs(this.y - this.dy) < 24) this.collect()
  },
  collect() {
    this.score += 1
    this.caught = this.ticks
    this.pop = '+1'
    this.px = this.dx
    this.py = this.dy
    this.bg = '#2a1458'
    this.color = COLORS[this.score % COLORS.length]
    this.dx = 24 + Math.floor(Math.random() * 136)
    this.dy = 100 + Math.floor(Math.random() * 300)
    vibrator.vibrate({ mode: 'short' })
  },
  halt() {
    clearInterval(this.anim)
    sensor.unsubscribeAccelerometer()
    brightness.setKeepScreenOn({ keepScreenOn: false })
    this.playing = false
  },
  stop() {
    this.halt()
    this.pop = ''
    this.bg = '#000000'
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
.page { width: 212px; height: 520px; }
.info { position: absolute; left: 0px; top: 40px; width: 212px; font-size: 24px; font-weight: bold; text-align: center; }
.pop { position: absolute; width: 50px; font-size: 26px; font-weight: bold; }
.round { position: absolute; border-radius: 16px; }
</style>
E
npm install && npm run build && ls dist
