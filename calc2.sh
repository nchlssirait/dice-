bash calc.sh
cd calc
cat > patch.js <<'E'
const fs=require('fs'),f='src/pages/index/index.ux'
let s=fs.readFileSync(f,'utf8')
const swap=(a,b)=>{if(!s.includes(a))throw new Error('Not found: '+a);s=s.replace(a,()=>b)}
swap('<div class="body">','<div class="bubble b1"></div>\n    <div class="bubble b2"></div>\n    <div class="bubble b3"></div>\n    <div class="body">')
swap('<text class="equal" onclick="equal">=</text>','<div class="bottom">\n        <text class="back" onclick="back">⌫</text>\n        <text class="equal" onclick="equal">=</text>\n      </div>')
swap('  solve() {','  back() {\n    if (this.fresh) return\n    this.show = this.show.slice(0, -1) || "0"\n  },\n  solve() {')
swap('</style>',`.screen { font-size: 36px; font-weight: lighter; }
.key { font-size: 28px; font-weight: lighter; border-radius: 23px; }
.fn { border-radius: 26px; font-weight: lighter; }
.mode { letter-spacing: 1px; }
.key:active, .fn:active, .mode:active, .back:active, .equal:active { background-color: rgba(255,255,255,0.45); }
.keys { animation-name: fade; animation-duration: 350ms; animation-timing-function: ease-out; }
@keyframes fade { from { opacity: 0; } to { opacity: 1; } }
.bottom { width: 196px; justify-content: space-between; }
.back { width: 62px; height: 48px; border-radius: 24px; background-color: rgba(255,255,255,0.18); color: #ffffff; font-size: 24px; text-align: center; }
.equal { width: 128px; }
.bubble { position: absolute; background-color: rgba(255,255,255,0.09); animation-iteration-count: infinite; animation-timing-function: ease-in-out; }
.b1 { left: -30px; top: 80px; width: 120px; height: 120px; border-radius: 60px; animation-name: down; animation-duration: 7000ms; }
.b2 { left: 120px; top: 260px; width: 140px; height: 140px; border-radius: 70px; animation-name: up; animation-duration: 9000ms; }
.b3 { left: 20px; top: 400px; width: 90px; height: 90px; border-radius: 45px; animation-name: up; animation-duration: 6000ms; }
@keyframes down { 0% { transform: translateY(0px); } 50% { transform: translateY(60px); } 100% { transform: translateY(0px); } }
@keyframes up { 0% { transform: translateY(0px); } 50% { transform: translateY(-60px); } 100% { transform: translateY(0px); } }
</style>`)
fs.writeFileSync(f,s)
E
node patch.js && sed -i 's/"versionCode":1/"versionCode":2/' src/manifest.json && npm run build && ls dist
