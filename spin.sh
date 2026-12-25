mkdir -p src/common
grep 'base64 -d' setup.sh | bash
mkdir -p wheel/src/common wheel/src/pages/index
cp src/common/logo.png wheel/src/common/
cd wheel
cat > package.json <<'E'
{"name":"wheel","version":"1.0.0","private":true,"scripts":{"build":"aiot build"},"devDependencies":{"aiot-toolkit":"2.0.5"}}
E
cat > src/manifest.json <<'E'
{"package":"com.example.wheel","name":"Spin Wheel","versionName":"1.0.0","versionCode":1,"minPlatformVersion":1000,"icon":"/common/logo.png","deviceTypeList":["watch"],"features":[{"name":"system.vibrator"},{"name":"system.storage"}],"config":{"designWidth":212},"router":{"entry":"pages/index","pages":{"pages/index":{"component":"index"}}}}
E
echo '<script>export default {}</script>' > src/app.ux
cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page">
    <div class="screen" if="{{typing}}">
      <text class="word">{{word || 'Type...'}}</text>
      <text class="note">{{options.length}} of 8 added</text>
      <div class="keys">
        <text class="key" for="{{keys}}" onclick="press($item)">{{$item}}</text>
      </div>
      <text class="btn green" onclick="add">Add</text>
      <text class="btn" onclick="openWheel">Wheel</text>
    </div>
    <div class="screen" else>
      <text class="word">{{message}}</text>
      <div class="wheel">
        <div class="dot" for="{{dots}}" style="left: {{$item.x}}px; top: {{$item.y}}px; width: {{$idx === pick ? 40 : 24}}px; height: {{$idx === pick ? 40 : 24}}px; background-color: {{$item.c}};"></div>
        <text class="center" onclick="spin">{{shown}}</text>
      </div>
      <text class="btn" onclick="edit">Edit</text>
      <text class="btn red" onclick="clear">Clear</text>
    </div>
  </div>
</template>
<script>
import vibrator from '@system.vibrator'
import storage from '@system.storage'

const COLORS = ['#ff3c82', '#ff963c', '#ffe63c', '#00e6aa', '#3cc8ff', '#5a78ff', '#b478ff', '#ff5050']

export default {
  private: { typing: true, word: '', options: [], keys: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('').concat(['_', '<']), dots: [], pick: -1, shown: 'SPIN', message: 'Tap circle', busy: false },
  onInit() {
    storage.get({ key: 'options', success: v => { if (v) this.options = JSON.parse(v) } })
  },
  press(k) {
    if (k === '<') this.word = this.word.slice(0, -1)
    else if (this.word.length < 8) this.word += k === '_' ? ' ' : k
  },
  add() {
    const w = this.word.trim()
    if (!w || this.options.length >= 8) return
    this.options = this.options.concat([w])
    this.word = ''
    this.save()
    vibrator.vibrate({ mode: 'short' })
  },
  save() {
    storage.set({ key: 'options', value: JSON.stringify(this.options) })
  },
  openWheel() {
    const n = this.options.length
    if (n < 2) { this.word = ''; return vibrator.vibrate({ mode: 'long' }) }
    this.dots = this.options.map((o, i) => {
      const a = i / n * Math.PI * 2 - Math.PI / 2
      return { x: Math.round(80 + 78 * Math.cos(a)), y: Math.round(80 + 78 * Math.sin(a)), c: COLORS[i] }
    })
    this.pick = -1
    this.shown = 'SPIN'
    this.message = 'Tap circle'
    this.typing = false
  },
  spin() {
    if (this.busy) return
    this.busy = true
    this.message = 'Spinning'
    const n = this.options.length
    let steps = 3 * n + Math.floor(Math.random() * n)
    let delay = 60
    const tick = () => {
      this.pick = (this.pick + 1) % n
      this.shown = this.options[this.pick]
      steps -= 1
      if (steps > 0) {
        if (steps < 10) delay += 35
        this.timer = setTimeout(tick, delay)
      } else {
        this.busy = false
        this.message = 'Winner!'
        vibrator.vibrate({ mode: 'long' })
      }
    }
    tick()
  },
  edit() {
    clearTimeout(this.timer)
    this.busy = false
    this.typing = true
  },
  clear() {
    this.edit()
    this.options = []
    this.save()
  },
  onDestroy() { clearTimeout(this.timer) }
}
</script>
<style>
.page { width: 212px; height: 520px; background-color: #000000; }
.screen { width: 212px; height: 520px; flex-direction: column; align-items: center; }
.word { margin-top: 30px; width: 200px; height: 34px; color: #ffffff; font-size: 26px; text-align: center; }
.note { color: #999999; font-size: 18px; margin-bottom: 6px; }
.keys { width: 192px; flex-wrap: wrap; margin-bottom: 8px; }
.key { width: 44px; height: 40px; margin: 2px; border-radius: 10px; background-color: #262626; color: #ffffff; font-size: 24px; text-align: center; }
.btn { width: 130px; height: 44px; border-radius: 22px; margin-top: 4px; background-color: #3a3a5a; color: #ffffff; font-size: 22px; text-align: center; }
.green { background-color: #008c50; }
.red { background-color: #a0203c; }
.wheel { position: relative; width: 200px; height: 200px; margin-top: 50px; margin-bottom: 60px; }
.dot { position: absolute; border-radius: 20px; }
.center { position: absolute; left: 40px; top: 40px; width: 120px; height: 120px; border-radius: 60px; background-color: #2a1458; color: #ffffff; font-size: 22px; text-align: center; }
</style>
E
npm install && npm run build && ls dist
