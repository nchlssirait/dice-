mkdir -p src/common src/pages/index
cat > package.json <<'E'
{"name":"dice","version":"1.0.0","private":true,"scripts":{"build":"aiot build"},"devDependencies":{"aiot-toolkit":"2.0.5"}}
E
cat > src/manifest.json <<'E'
{"package":"com.example.dice","name":"Dice","versionName":"1.0.0","versionCode":1,"minPlatformVersion":1000,"icon":"/common/logo.png","deviceTypeList":["watch"],"features":[{"name":"system.vibrator"}],"config":{"designWidth":212},"router":{"entry":"pages/index","pages":{"pages/index":{"component":"index"}}}}
E
echo '<script>export default {}</script>' > src/app.ux
cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page">
    <text class="type" onclick="changeType">d{{sides}}</text>
    <div class="die" onclick="roll"><text class="num">{{value}}</text></div>
    <text class="hint">Tap die to roll</text>
    <text class="hint">Tap d{{sides}} to switch</text>
  </div>
</template>
<script>
import vibrator from '@system.vibrator'
export default {
  private: { types: [6, 8, 10, 12, 20], index: 0, sides: 6, value: '?' },
  changeType() {
    this.index = (this.index + 1) % this.types.length
    this.sides = this.types[this.index]
    this.value = '?'
  },
  roll() {
    this.value = Math.floor(Math.random() * this.sides) + 1
    vibrator.vibrate({ mode: 'short' })
  }
}
</script>
<style>
.page { width: 100%; height: 100%; flex-direction: column; justify-content: center; align-items: center; background-color: #000000; }
.type { width: 120px; height: 56px; border-radius: 28px; background-color: #262626; color: #ffffff; font-size: 32px; text-align: center; margin-bottom: 36px; }
.die { width: 160px; height: 160px; border-radius: 32px; background-color: #ffffff; justify-content: center; align-items: center; margin-bottom: 36px; }
.num { color: #000000; font-size: 88px; font-weight: bold; }
.hint { color: #999999; font-size: 20px; }
</style>
E
echo 'iVBORw0KGgoAAAANSUhEUgAAAEAAAABAAQAAAACCEkxzAAAA3UlEQVR42nWSwW3DMAxFXxgB1S069laPkA3sUbxJM0pH6AgaRSMI6IUoFLMHiXHqorzwgfj8Er4Ef+tiZlaAdzOzjRMGwEnOXZDFpRJ6nyR2SJI6xF0DN9iAuV3M6qxCU6glCNqgVKQLlL6VGbDwayKwRIQITCCEACkhyCvEFWYzM7P2fPoOlgd8rwO0Dqjq4nbcKg7TwzAMSD6JcUC4Djjno4/DCtsN4f4JXxlPg//SAITqIaRHLAI8p1FCgHRtI40F3noa6j4q1Q219yrtcMOP/blZAO7Ai3+JY/0AuGZYdwFquPsAAAAASUVORK5CYII=' | base64 -d > src/common/logo.png
npm install && npm run build && ls dist
