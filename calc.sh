mkdir -p calc/src/common calc/src/pages/index
[ -f setup.sh ] && (cd calc && grep 'base64 -d >' ../setup.sh | bash)
cd calc
cat > bg.js <<'E'
const fs=require('fs'),zlib=require('zlib')
const W=212,H=520,blobs=[[10,60,110,40,120,255],[210,210,100,200,60,230],[20,370,105,0,200,200],[190,500,110,255,100,130]]
const raw=Buffer.alloc((W*3+1)*H)
for(let y=0;y<H;y++)for(let x=0;x<W;x++){
  const c=[10,12,36]
  for(const [bx,by,r,...k] of blobs){const a=Math.exp(-((x-bx)**2+(y-by)**2)/(r*r*0.7));k.forEach((v,i)=>c[i]+=(v-c[i])*a)}
  c.forEach((v,i)=>raw[y*(W*3+1)+1+x*3+i]=Math.round(v*0.75))
}
const crc=b=>{let c=~0;for(const v of b){c^=v;for(let i=0;i<8;i++)c=(c>>>1)^(0xedb88320&-(c&1))}return ~c>>>0}
const u=n=>{const b=Buffer.alloc(4);b.writeUInt32BE(n);return b}
const chunk=(t,d)=>{const b=Buffer.concat([Buffer.from(t),d]);return Buffer.concat([u(d.length),b,u(crc(b))])}
const head=Buffer.concat([u(W),u(H),Buffer.from([8,2,0,0,0])])
fs.writeFileSync('src/common/bg.png',Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),chunk('IHDR',head),chunk('IDAT',zlib.deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]))
E
node bg.js
cat > package.json <<'E'
{"name":"calc","version":"1.0.0","private":true,"scripts":{"build":"aiot build"},"devDependencies":{"aiot-toolkit":"2.0.5"}}
E
cat > src/manifest.json <<'E'
{"package":"com.example.glasscalc","name":"Glass Calc","versionName":"1.0.0","versionCode":1,"minPlatformVersion":1000,"icon":"/common/logo.png","deviceTypeList":["watch"],"features":[],"config":{"designWidth":212},"router":{"entry":"pages/index","pages":{"pages/index":{"component":"index"}}}}
E
echo '<script>export default {}</script>' > src/app.ux
cat > src/pages/index/index.ux <<'E'
<template>
  <div class="page">
    <image class="bg" src="/common/bg.png"></image>
    <div class="body">
      <text class="mode" onclick="swap">{{sci ? 'Basic' : 'Scientific'}}</text>
      <text class="screen">{{show}}</text>
      <div class="keys" if="{{sci}}">
        <text class="fn" for="{{funcs}}" onclick="func($item)">{{$item === 'DEG' && rad ? 'RAD' : $item}}</text>
      </div>
      <div class="keys" else>
        <text class="key" for="{{keys}}" onclick="press($item)">{{$item}}</text>
      </div>
      <text class="equal" onclick="equal">=</text>
    </div>
  </div>
</template>
<script>
export default {
  private: { show: '0', sci: false, rad: false,
    keys: ['7','8','9','÷','4','5','6','×','1','2','3','−','0','.','C','+'],
    funcs: ['sin','cos','tan','log','ln','√','x²','xʸ','1/x','π','e','±','DEG','⌫','C'] },
  onInit() { this.reset() },
  swap() { this.sci = !this.sci },
  reset() {
    this.total = null
    this.op = ''
    this.fresh = true
    this.typed = false
    this.show = '0'
  },
  set(v) {
    this.show = isFinite(v) ? String(Number(v.toPrecision(9))) : 'Error'
    this.fresh = true
    this.typed = true
  },
  press(k) {
    if (k === 'C') return this.reset()
    if ('÷×−+^'.indexOf(k) >= 0) {
      if (this.typed || this.total === null) this.solve()
      this.op = k
      this.fresh = true
      this.typed = false
      return
    }
    if (this.fresh) {
      this.show = k === '.' ? '0.' : k
      this.fresh = false
    } else if (this.show.length < 10 && !(k === '.' && this.show.indexOf('.') >= 0)) {
      this.show = this.show === '0' && k !== '.' ? k : this.show + k
    }
    this.typed = true
  },
  func(f) {
    const v = Number(this.show)
    const a = this.rad ? v : v * Math.PI / 180
    const clean = n => Math.abs(n) < 1e-10 ? 0 : n
    if (f === 'C') return this.reset()
    if (f === 'DEG') { this.rad = !this.rad; return }
    if (f === 'xʸ') return this.press('^')
    if (f === '⌫') {
      if (!this.fresh) this.show = this.show.slice(0, -1) || '0'
      return
    }
    if (f === 'sin') this.set(clean(Math.sin(a)))
    if (f === 'cos') this.set(clean(Math.cos(a)))
    if (f === 'tan') this.set(Math.abs(Math.cos(a)) < 1e-10 ? NaN : clean(Math.tan(a)))
    if (f === 'log') this.set(Math.log(v) / Math.LN10)
    if (f === 'ln') this.set(Math.log(v))
    if (f === '√') this.set(Math.sqrt(v))
    if (f === 'x²') this.set(v * v)
    if (f === '1/x') this.set(1 / v)
    if (f === 'π') this.set(Math.PI)
    if (f === 'e') this.set(Math.E)
    if (f === '±') this.set(-v)
  },
  solve() {
    const b = Number(this.show)
    let r = b
    if (this.op === '+') r = this.total + b
    if (this.op === '−') r = this.total - b
    if (this.op === '×') r = this.total * b
    if (this.op === '÷') r = this.total / b
    if (this.op === '^') r = Math.pow(this.total, b)
    this.total = r
    this.set(r)
  },
  equal() {
    if (!this.op) return
    this.solve()
    this.op = ''
    this.total = null
  }
}
</script>
<style>
.page { width: 212px; height: 520px; }
.bg { position: absolute; left: 0px; top: 0px; width: 212px; height: 520px; }
.body { position: absolute; left: 0px; top: 0px; width: 212px; height: 520px; flex-direction: column; align-items: center; }
.mode { width: 130px; height: 36px; margin-top: 30px; border-radius: 18px; background-color: rgba(255,255,255,0.14); color: #ffffff; font-size: 18px; text-align: center; }
.screen { width: 188px; height: 66px; margin: 8px; padding-right: 10px; border-radius: 22px; border: 1px solid rgba(255,255,255,0.4); background-color: rgba(255,255,255,0.12); color: #ffffff; font-size: 30px; text-align: right; }
.keys { width: 200px; height: 290px; flex-wrap: wrap; align-content: flex-start; }
.key, .fn { margin: 2px; border: 1px solid rgba(255,255,255,0.3); background-color: rgba(255,255,255,0.14); color: #ffffff; text-align: center; }
.key { width: 46px; height: 66px; border-radius: 20px; font-size: 28px; }
.fn { width: 62px; height: 52px; border-radius: 18px; font-size: 20px; }
.equal { width: 140px; height: 48px; border-radius: 24px; background-color: rgba(80,160,255,0.6); color: #ffffff; font-size: 30px; text-align: center; }
</style>
E
npm install && npm run build && ls dist
