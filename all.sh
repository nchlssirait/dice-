for f in setup.sh react.sh wheel.sh metro.sh; do
  [ -f $f ] || { echo "Missing $f"; exit 1; }
done
T=tilt2.sh; [ -f $T ] || T=ball.sh; [ -f $T ] || T=tilt.sh
[ -f $T ] || { echo "Missing tilt script"; exit 1; }

mkdir -p all/src/common
for p in index dice react tilt wheel metro calc; do mkdir -p all/src/pages/$p; done

get() { sed -n "/index.ux <<'E'/,/^E\$/p" $1 | sed '1d;$d' > all/src/pages/$2/index.ux; }
get setup.sh dice
get react.sh react
get $T tilt
get wheel.sh wheel
get metro.sh metro

L=tilt2.sh; [ -f $L ] || L=setup.sh
(cd all && grep 'base64 -d >' ../$L | bash)
cd all

cat > package.json <<'E'
{"name":"allinone","version":"1.0.0","private":true,"scripts":{"build":"aiot build"},"devDependencies":{"aiot-toolkit":"2.0.5"}}
E
cat > src/manifest.json <<'E'
{"package":"com.example.allinone","name":"All in One","versionName":"1.0.0","versionCode":1,"minPlatformVersion":1000,"icon":"/common/logo.png","deviceTypeList":["watch"],"features":[{"name":"system.router"},{"name":"system.vibrator"},{"name":"system.sensor"},{"name":"system.brightness"},{"name":"system.storage"}],"config":{"designWidth":212},"router":{"entry":"pages/index","pages":{"pages/index":{"component":"index"},"pages/dice":{"component":"index"},"pages/react":{"component":"index"},"pages/tilt":{"component":"index"},"pages/wheel":{"component":"index"},"pages/metro":{"component":"index"},"pages/calc":{"component":"index"}}}}
E
echo '<script>export default {}</script>' > src/app.ux

cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page">
    <text class="item" for="{{apps}}" style="background-color: {{$item.c}};" onclick="open($item.p)">{{$item.n}}</text>
  </div>
</template>
<script>
import router from '@system.router'
export default {
  private: { apps: [
    { n: 'Calculator', p: 'calc', c: '#2962ff' },
    { n: 'Wheel', p: 'wheel', c: '#d81b60' },
    { n: 'Metronome', p: 'metro', c: '#7b1fa2' },
    { n: 'Dice', p: 'dice', c: '#e65100' },
    { n: 'Reaction', p: 'react', c: '#00843d' },
    { n: 'Tilt Catch', p: 'tilt', c: '#00838f' }
  ] },
  open(p) { router.push({ uri: '/pages/' + p }) }
}
</script>
<style>
.page { width: 212px; height: 520px; flex-direction: column; justify-content: center; align-items: center; background-color: #000000; }
.item { width: 180px; height: 62px; border-radius: 31px; margin: 5px; color: #ffffff; font-size: 26px; font-weight: bold; text-align: center; }
</style>
E

cat > src/pages/calc/index.ux <<'E'
<template>
  <div class="page">
    <text class="screen">{{show}}</text>
    <div class="keys">
      <text class="key" for="{{keys}}" onclick="press($item)">{{$item}}</text>
    </div>
    <text class="equal" onclick="equal">=</text>
  </div>
</template>
<script>
export default {
  private: { show: '0', keys: ['7','8','9','÷','4','5','6','×','1','2','3','−','C','0','.','+'] },
  onInit() { this.reset() },
  reset() {
    this.total = null
    this.op = ''
    this.fresh = true
    this.show = '0'
  },
  press(k) {
    if (k === 'C') return this.reset()
    if ('÷×−+'.indexOf(k) >= 0) {
      if (!this.fresh || this.total === null) this.solve()
      this.op = k
      this.fresh = true
      return
    }
    if (this.fresh) {
      this.show = k === '.' ? '0.' : k
      this.fresh = false
    } else if (this.show.length < 10 && !(k === '.' && this.show.indexOf('.') >= 0)) {
      this.show = this.show === '0' && k !== '.' ? k : this.show + k
    }
  },
  solve() {
    const b = Number(this.show)
    let r = b
    if (this.op === '+') r = this.total + b
    if (this.op === '−') r = this.total - b
    if (this.op === '×') r = this.total * b
    if (this.op === '÷') r = this.total / b
    this.total = r
    this.show = isFinite(r) ? String(Number(r.toPrecision(9))) : 'Error'
  },
  equal() {
    if (!this.op) return
    this.solve()
    this.op = ''
    this.total = null
    this.fresh = true
  }
}
</script>
<style>
.page { width: 212px; height: 520px; flex-direction: column; justify-content: center; align-items: center; background-color: #000000; }
.screen { width: 190px; height: 70px; color: #ffffff; font-size: 34px; text-align: right; }
.keys { width: 200px; flex-wrap: wrap; }
.key { width: 46px; height: 58px; margin: 2px; border-radius: 16px; background-color: #262626; color: #ffffff; font-size: 30px; text-align: center; }
.equal { width: 180px; height: 56px; margin-top: 8px; border-radius: 28px; background-color: #2962ff; color: #ffffff; font-size: 34px; text-align: center; }
</style>
E
npm install && npm run build && ls dist
