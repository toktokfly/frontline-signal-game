const {chromium}=require('playwright'),assert=require('node:assert/strict')
;(async()=>{
const browser=await chromium.launch({channel:'chrome'})
try{
let p=await browser.newPage({viewport:{width:1280,height:760}})
let errors=[]
p.on('pageerror',e=>errors.push(String(e)))
await p.goto('file://'+process.cwd()+'/index.html')
await p.waitForTimeout(250);await p.getByRole('button',{name:'Single Player'}).click()
await p.screenshot({path:'test-preview.png'})
await p.mouse.click(180,514)
assert(await p.evaluate(()=>skip[0]))
await p.mouse.click(180,514)
await p.mouse.click(720,620)
assert(await p.evaluate(()=>units.some(u=>u.k===4)))
await p.mouse.click(226,480)
assert(await p.evaluate(()=>units.every(u=>u.side||u.stop<0)))
await p.keyboard.press('5');await p.mouse.click(1100,365)
assert(await p.evaluate(()=>shots.length===5))
await p.keyboard.press('6');await p.mouse.click(500,375)
assert(await p.evaluate(()=>clouds.length===1))
await p.evaluate(()=>{next=0;points=99})
await p.keyboard.press('8')
assert(await p.evaluate(()=>units.some(u=>u.k===5)))
await p.keyboard.press('Space')
assert(await p.evaluate(()=>mode==='pause'))
await p.evaluate(()=>finish(true))
await p.reload()
await p.waitForTimeout(200);await p.getByRole('button',{name:'Single Player'}).click()
assert(await p.evaluate(()=>mode==='won'))
await p.screenshot({path:'upgrade.png'})
await p.mouse.click(620,413)
await p.reload()
await p.waitForTimeout(200);await p.getByRole('button',{name:'Single Player'}).click()
assert(await p.evaluate(()=>ranks[1]===1&&level===1))
console.log(await p.evaluate(()=>[0,1,2,3,4,5].map(i=>{
 level=i;ranks=[Math.ceil(i/2),Math.floor(i/2),0];init();deploy(2)
 for(let j=0;j<6000&&mode==='play';j++){
 if(j%100===0){for(let n=0;n<4;n++)if(!(n===2&&(i===1||i===4)))push(n,0);if(points>=25)deploy(points>=45?2:0)}
 if(!cd[0]){
 let u=units.filter(v=>v.side).sort((a,b)=>a.x-b.x)[0]
 if(u&&units.every(v=>v.side||v.x<u.x-135)){for(let n=-2;n<=2;n++)shots.push({x:u.x+n*38,time:1+(n+2)*.38});cd[0]=34}
 }
 tick(.05)
 }
 draw()
 return [mode,Math.round(t),morale]
})))
await p.evaluate(()=>{home();window.webkit={};role='host';remote={points:100,next:0,cd:[0,0],skip:[]};menu('waiting');exchange({orders:[]});morale[0]=3;units[0].hp=0;tick(.02)})
assert(await p.evaluate(()=>screenName==='result'&&outcome==='Defeat'&&JSON.parse(exchange({orders:[]})).mode==='lost'))
await p.mouse.click(640,443)
assert(await p.evaluate(()=>screenName==='home'&&role===''))
assert.deepEqual(errors,[])
}finally{await browser.close()}
})()
