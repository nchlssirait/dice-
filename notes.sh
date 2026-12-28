mkdir -p notes/src/common notes/src/pages/index
L=tilt2.sh; [ -f $L ] || L=setup.sh
(cd notes && grep 'base64 -d >' ../$L | bash)
cd notes
cat > package.json <<'E'
{"name":"notes","version":"1.0.0","private":true,"scripts":{"build":"aiot build"},"devDependencies":{"aiot-toolkit":"2.0.5"}}
E
cat > src/manifest.json <<'E'
{"package":"com.example.notes","name":"Notes","versionName":"1.0.0","versionCode":1,"minPlatformVersion":1000,"icon":"/common/logo.png","deviceTypeList":["watch"],"features":[{"name":"system.app"},{"name":"system.storage"}],"config":{"designWidth":212},"router":{"entry":"pages/index","pages":{"pages/index":{"component":"index"}}}}
E
echo '<script>export default {}</script>' > src/app.ux
cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page">
    <div class="top">
      <text class="small" onclick="exit">Exit</text>
      <text class="small" onclick="clear">{{sure ? 'Sure?' : 'Clear'}}</text>
    </div>
    <scroll class="paper" scroll-y="true">
      <text class="note">{{note || 'Start typing...'}}</text>
    </scroll>
    <scroll class="board" scroll-x="true">
      <div class="keyboard">
        <div class="row">
          <text class="key" for="{{row1}}" onclick="type($item)">{{$item}}</text>
        </div>
        <div class="row second">
          <text class="key" for="{{row2}}" onclick="type($item)">{{$item}}</text>
        </div>
        <div class="row">
          <text class="key wide" onclick="shift">{{mode}}</text>
          <text class="key" for="{{row3}}" onclick="type($item)">{{$item}}</text>
          <text class="key wide" onclick="back">⌫</text>
        </div>
      </div>
    </scroll>
    <div class="top">
      <text class="space" onclick="type(' ')">space</text>
      <text class="small" onclick="type('\n')">⏎</text>
    </div>
  </div>
</template>
<script>
import app from '@system.app'
import storage from '@system.storage'

const SETS = {
  abc: ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'],
  ABC: ['QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM'],
  123: ['1234567890', '-/:;()&@+', '.,?!\'"=']
}

export default {
  private: { note: '', mode: 'abc', sure: false, row1: [], row2: [], row3: [] },
  onInit() {
    this.layout()
    storage.get({ key: 'note', success: v => { if (v) this.note = v } })
  },
  layout() {
    const s = SETS[this.mode]
    this.row1 = s[0].split('')
    this.row2 = s[1].split('')
    this.row3 = s[2].split('')
  },
  shift() {
    this.mode = this.mode === 'abc' ? 'ABC' : this.mode === 'ABC' ? '123' : 'abc'
    this.layout()
  },
  type(k) {
    if (this.note.length >= 500) return
    this.note += k
    this.save()
  },
  back() {
    this.note = this.note.slice(0, -1)
    this.save()
  },
  clear() {
    if (!this.sure) { this.sure = true; return }
    this.note = ''
    this.sure = false
    this.save()
  },
  save() {
    if (this.note) this.sure = false
    storage.set({ key: 'note', value: this.note })
  },
  exit() { app.terminate() }
}
</script>
<style>
.page { width: 212px; height: 520px; flex-direction: column; align-items: center; background-color: #000000; }
.top { width: 196px; margin-top: 24px; justify-content: space-between; }
.small { width: 80px; height: 40px; border-radius: 20px; background-color: #262626; color: #ffffff; font-size: 20px; text-align: center; }
.paper { width: 196px; height: 200px; margin-top: 8px; margin-bottom: 8px; padding: 10px; border-radius: 20px; background-color: #1c1c2e; flex-direction: column; }
.note { width: 176px; color: #ffffff; font-size: 22px; }
.board { width: 212px; height: 168px; flex-direction: row; }
.keyboard { width: 440px; height: 168px; flex-direction: column; }
.row { width: 440px; height: 56px; padding-left: 2px; }
.second { padding-left: 24px; }
.key { width: 40px; height: 50px; margin: 2px; border-radius: 9px; background-color: #3a3a3c; color: #ffffff; font-size: 26px; text-align: center; }
.wide { width: 62px; font-size: 18px; background-color: #555558; }
.space { width: 108px; height: 40px; border-radius: 20px; background-color: #3a3a3c; color: #ffffff; font-size: 20px; text-align: center; }
</style>
E
npm install && npm run build && ls dist
