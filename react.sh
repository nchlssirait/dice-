mkdir -p src/common
grep 'base64 -d' setup.sh | bash
mkdir -p react/src/common react/src/pages/index
cp src/common/logo.png react/src/common/
cd react
cat > package.json <<'E'
{"name":"react","version":"1.0.0","private":true,"scripts":{"build":"aiot build"},"devDependencies":{"aiot-toolkit":"2.0.5"}}
E
cat > src/manifest.json <<'E'
{"package":"com.example.react","name":"Reaction","versionName":"1.0.0","versionCode":1,"minPlatformVersion":1000,"icon":"/common/logo.png","deviceTypeList":["watch"],"features":[{"name":"system.vibrator"}],"config":{"designWidth":212},"router":{"entry":"pages/index","pages":{"pages/index":{"component":"index"}}}}
E
echo '<script>export default {}</script>' > src/app.ux
cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page {{mode}}" onclick="tap">
    <text class="big">{{title}}</text>
    <text class="small">{{sub}}</text>
  </div>
</template>
<script>
import vibrator from '@system.vibrator'
export default {
  private: { mode: 'idle', title: 'Ready?', sub: 'Tap to start', best: 0 },
  tap() {
    if (this.mode === 'wait') {
      clearTimeout(this.timer)
      this.show('idle', 'Too soon', 'Tap to retry')
    } else if (this.mode === 'go') {
      const ms = Date.now() - this.start
      if (!this.best || ms < this.best) this.best = ms
      this.show('idle', ms + ' ms', 'Best ' + this.best + ' ms')
    } else {
      this.show('wait', 'Wait', 'for green')
      this.timer = setTimeout(() => {
        this.show('go', 'TAP!', '')
        this.start = Date.now()
        vibrator.vibrate({ mode: 'short' })
      }, 1500 + Math.random() * 3500)
    }
  },
  show(mode, title, sub) {
    this.mode = mode
    this.title = title
    this.sub = sub
  },
  onDestroy() { clearTimeout(this.timer) }
}
</script>
<style>
.page { width: 100%; height: 100%; flex-direction: column; justify-content: center; align-items: center; }
.idle { background-color: #000000; }
.wait { background-color: #b00020; }
.go { background-color: #00a344; }
.big { color: #ffffff; font-size: 48px; font-weight: bold; }
.small { color: #ffffff; font-size: 24px; margin-top: 16px; }
</style>
E
npm install && npm run build && ls dist
