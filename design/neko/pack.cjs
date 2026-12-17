// Run from the project root. Pack the game texture with 8 px edge bleed.
const {createCanvas,loadImage}=require('@napi-rs/canvas')
const fs=require('fs')
async function pack(){
 const canvas=createCanvas(1024,1024),ctx=canvas.getContext('2d')
 ctx.fillStyle='#201624'
 ctx.fillRect(0,0,1024,1024)
 const names=['00_live','05_wall','04_flag','01_hiss','02_loud','03_purr']
 for(const [i,name] of names.entries()){
  const pic=await loadImage(__dirname+'/prints/'+name+'.png')
  const size=i<3?512:256
  const x=i<3?i%2*512:512+(i-3)%2*256
  const y=i<3?Math.floor(i/2)*512:512+Math.floor((i-3)/2)*256
  const spans=n=>[[0,1,0,8],[0,n,8,size-16],[n-1,1,size-8,8]]
  for(const [sx,sw,dx,dw] of spans(pic.width))
   for(const [sy,sh,dy,dh] of spans(pic.height))
    ctx.drawImage(pic,sx,sy,sw,sh,x+dx,y+dy,dw,dh)
 }
 fs.writeFileSync('assets/neko.png',canvas.toBuffer('image/png'))
}
pack()
