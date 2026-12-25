mkdir -p src/common
grep 'base64 -d' setup.sh | bash
mkdir -p metro/src/common metro/src/pages/index
cp src/common/logo.png metro/src/common/
cd metro
cat > package.json <<'E'
{"name":"metro","version":"1.0.0","private":true,"scripts":{"build":"aiot build"},"devDependencies":{"aiot-toolkit":"2.0.5"}}
E
cat > src/manifest.json <<'E'
{"package":"com.example.metro","name":"Metronome","versionName":"1.0.0","versionCode":1,"minPlatformVersion":1000,"icon":"/common/logo.png","deviceTypeList":["watch"],"features":[{"name":"system.vibrator"},{"name":"system.brightness"}],"config":{"designWidth":212},"router":{"entry":"pages/index","pages":{"pages/index":{"component":"index"}}}}
E
echo '<script>export default {}</script>' > src/app.ux
cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page">
    <text class="btn" onclick="faster">+</text>
    <div class="beat" style="background-color: {{color}};" onclick="toggle"><text class="bpm">{{bpm}}</text></div>
    <text class="btn" onclick="slower">−</text>
  </div>
</template>
<script>
import vibrator from '@system.vibrator'
import brightness from '@system.brightness'

export default {
  private: { bpm: 90, color: '#333333', on: false },
  toggle() {
    if (this.on) return this.stop()
    this.on = true
    brightness.setKeepScreenOn({ keepScreenOn: true })
    this.run()
  },
  run() {
    clearInterval(this.timer)
    this.beat()
    this.timer = setInterval(() => this.beat(), 60000 / this.bpm)
  },
  beat() {
    vibrator.vibrate({ mode: 'short' })
    this.color = '#ff3c82'
    setTimeout(() => { this.color = '#333333' }, 100)
  },
  faster() { this.change(5) },
  slower() { this.change(-5) },
  change(n) {
    this.bpm = Math.max(40, Math.min(180, this.bpm + n))
    if (this.on) this.run()
  },
  stop() {
    this.on = false
    clearInterval(this.timer)
    brightness.setKeepScreenOn({ keepScreenOn: false })
  },
  onHide() { this.stop() },
  onDestroy() { this.stop() }
}
</script>
<style>
.page { width: 100%; height: 100%; flex-direction: column; justify-content: center; align-items: center; background-color: #000000; }
.btn { width: 140px; height: 80px; border-radius: 40px; background-color: #262626; color: #ffffff; font-size: 48px; text-align: center; }
.beat { width: 180px; height: 180px; border-radius: 90px; justify-content: center; align-items: center; margin-top: 32px; margin-bottom: 32px; }
.bpm { color: #ffffff; font-size: 64px; font-weight: bold; }
</style>
E
npm install && npm run build && ls dist
