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
