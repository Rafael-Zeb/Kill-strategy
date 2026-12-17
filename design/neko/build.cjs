// Run from this directory with Node, @napi-rs/canvas and Impact installed.
const {createCanvas,loadImage}=require('@napi-rs/canvas'),fs=require('fs')
const ids=['1514888286974-6c03e2ca1dba','1529778873920-4da4926a72c2','1533738363-b7f9aef128ce','1573865526739-10659fec78a5']
const ink='#201624',pink='#ff418b',cream='#ffedcd',gold='#ffd133',rose='#ff96bd'
let c,g,photos,seed=54,tiles=[]
function rand(){seed=seed*16807%2147483647;return seed/2147483647}
function rect(x,y,w,h,col){g.fillStyle=col;g.fillRect(x,y,w,h)}
function start(w=1024,h=w,bg=ink){c=createCanvas(w,h);g=c.getContext('2d');rect(0,0,w,h,bg)}
function save(name){fs.writeFileSync(name+'.png',c.toBuffer('image/png'))}
function poly(p,col){g.beginPath();for(let i=0;i<p.length;i+=2)g.lineTo(p[i],p[i+1]);g.closePath();if(col){g.fillStyle=col;g.fill()}}
function disc(x,y,r,col){g.fillStyle=col;g.beginPath();g.arc(x,y,r,0,7);g.fill()}
function label(s,x,y,w,h,col,font='Impact'){
 g.save();g.font='200px "'+font+'"';let m=g.measureText(s);g.translate(x,y);g.scale(w/m.width,h/m.actualBoundingBoxAscent);g.fillStyle=col;g.fillText(s,0,m.actualBoundingBoxAscent);g.restore()
}
function bolt(x,y,k,col){g.save();g.translate(x,y);g.scale(k,k);poly([-8,-52,39,-52,6,-9,34,-9,-41,58,-13,9,-38,9],col);g.restore()}
function star(x,y,r,col){let p=[];for(let i=0;i<8;i++){let a=i*Math.PI/4,b=i%2?r*.23:r;p.push(x+b*Math.cos(a),y+b*Math.sin(a))}poly(p,col)}
function burst(x,y,n,col){for(let i=0;i<n;i++){let a=i*6.283/n,b=a+2.6/n;poly([x,y,x+2000*Math.cos(a),y+2000*Math.sin(a),x+2000*Math.cos(b),y+2000*Math.sin(b)],col)}}
function photo(i,x,y,size,colors,lo,hi){
 let a=photos[i],t=createCanvas(size,Math.round(size*a.height/a.width)),ctx=t.getContext('2d');ctx.drawImage(a,0,0,t.width,t.height)
 const im=ctx.getImageData(0,0,t.width,t.height),d=im.data
 let pal=colors.map(col=>col.slice(1).match(/../g).map(s=>parseInt(s,16)))
 for(let j=0;j<d.length;j+=4){
 let l=(d[j]*.3+d[j+1]*.6+d[j+2]*.1-lo)/(hi-lo),v=Math.min(2.999,Math.max(0,l*3)),m=Math.floor(v)
 for(let k=0;k<3;k++)d[j+k]=pal[m][k]+(v-m)*(pal[m+1][k]-pal[m][k])
 }
 ctx.putImageData(im,0,0);g.drawImage(t,x,y)
}
function print(name){
 let w=c.width,h=c.height
 for(let y=2;y<h;y+=8)for(let x=y%16;x<w;x+=8)disc(x,y,1.8,'#1b0b2540')
 for(let i=0;i<2600;i++){let x=rand()*w,y=rand()*h;if(i%2)y=rand()**3*40+(i%4===1?h-40:0)
 rect(x,y,1+rand()**4*21,rand()*4,rand()<.52?'#ffe9c563':'#25152468')}
 let im=g.getImageData(0,0,w,h),d=im.data
 for(let j=0;j<d.length;j+=4){let n=(rand()-.5)*26;for(let k=0;k<3;k++)d[j+k]+=n}
 g.putImageData(im,0,0);tiles.push(c);save('prints/'+name)
}
function artwork(){
 start();burst(510,450,17,'#502039');disc(510,456,390,pink)
 g.save();g.translate(510,430);g.scale(3.9,3.9);g.translate(-150,-81)
 let shape=[98,18,102,17,133,43,173,44,199,22,203,22,194,71,196,90,189,111,163,129,143,131,110,117,99,96,105,66]
 poly(shape);g.strokeStyle=cream;g.lineWidth=6;g.stroke();g.clip();g.scale(.25,.25);photo(0,0,0,1200,[ink,'#40213c',rose,cream],19,180);g.restore()
 // Earpieces
 for(let s of [-1,1]){
 g.save();g.translate(510+s*235,457);g.rotate(-s*.22)
 for(let [r,col] of [[109,ink],[96,pink],[69,ink],[57,'#ac255e']])disc(0,0,r,col)
 bolt(0,0,.8,cream);g.restore()
 star(510+s*395,214,78,cream);bolt(510+s*421,579,1.35,pink)
 }
 g.save();g.transform(1,-.045,-.175,1,135,24);rect(80,709,774,290,ink);label('LIVE',114,731,704,235,cream);g.restore()
 print('00_live')
 for(let i=1;i<=3;i++){
 start();let [x,y,w,lo,hi]=[[0],[-215,-290,1420,14,191],[-134,-180,1200,12,212],[-5,-440,1430,9,225]][i]
 photo(i,x,y,w,[ink,'#832952',pink,cream],lo,hi)
 g.save();g.translate(0,794);g.rotate(-.048);rect(-10,0,1070,280,ink);label(['','HISS','LOUD','PURR'][i],54,31,694,187,i===2?pink:cream);bolt(883,120,1.8,gold);g.restore()
 star(122,140,83,i===1?pink:cream);star(204,70,37,cream)
 print(['','01_hiss','02_loud','03_purr'][i])
 }
 start(1024,700,'#783099');burst(510,350,14,'#dc418d')
 for(let s of [-1,1])star(512+s*358,350-s*120,81,cream)
 bolt(517,350,6.1,ink);bolt(502,342,5.25,gold);print('04_flag')
 start(1600,960,'#392b39')
 for(let i=0;i<1600;i+=80){rect(i,0,7,960,ink);rect(i+8,0,6,960,'#574254')}
 for(let j=0;j<2;j++){g.save();g.translate(j?1242:334,490);g.rotate(j?.068:-.08);rect(-265,-334,530,668,ink);g.drawImage(tiles[j?1:3],-252,-315,504,504);label(j?'SIDE B    09':'SIDE A    09',-234,214,467,79,rose);g.restore()}
 print('05_wall')
}
async function main(){
 photos=await Promise.all(ids.map(async id=>{
 let file='../../.build/neko/'+id+'.jpg'
 if(!fs.existsSync(file)){fs.mkdirSync('../../.build/neko',{recursive:true});require('child_process').execFileSync('curl',['-fsSL','https://images.unsplash.com/photo-'+id+'?w=1200&q=90','-o',file])}
 return loadImage(file)
 }))
 artwork();preview();atlas()
}
main()
function model(X,Y,s){
 // Coordinates in 1/100 Godot units. Positive depth recedes.
 function plane(type,x,y,z,w,h,paint){
 let a=.91,b=.416,t=.56,u=.828
 g.save();g.transform(s*(type===1?b:a),s*t*(type===1?-a:b),type===2?-s*b:0,type===2?s*t*a:s*u,X+s*(x*a+z*b),Y+s*(t*(x*b-z*a)-u*y))
 g.scale(w/1000,h/1000)
 if(typeof paint==='string')rect(0,0,1000,1000,paint)
 else if(typeof paint==='function')paint()
 else g.drawImage(paint,0,0,1000,1000)
 g.restore()
 }
 function box(x,y,z,w,h,d,f,e,l){
 plane(1,x+w,y,z,d,h,e);plane(0,x,y,z,w,h,f);plane(2,x,y,z+d,w,d,l)
 }
 const violet='#b041ec',iron='#574855',black='#281f30'
 plane(2,-189,0,168,383,396,'#170f1c')
 box(-170,26,-170,340,26,340,iron,black,'#88717c')
 box(-160,210,-160,320,186,320,black,'#443440',iron)
 plane(1,161,209,-160,320,192,tiles[5])
 plane(0,-160,209,-161,320,192,()=>{
 rect(0,0,1000,1000,'#40313b')
 for(let x=0;x<1000;x+=32){rect(x,0,6,1000,black);rect(x+7,0,3,1000,iron)}
 rect(44,37,912,174,ink)
 })
 for(let z of [-160,151])box(152,206,z,17,197,17,iron,black,iron)
 box(161,53,-160,6,22,320,violet,'#8e35bb',rose)
 for(let i=0;i<3;i++)plane(1,174,101+i*42,-52,48,49,tiles[1+i])
 box(-86,154,-170,172,149,18,ink,black,iron)
 for(let j=0;j<6;j++)box(-77,47+j*18,-173,154,14,7,iron,black,'#776377')
 plane(0,-77,157,-179,154,20,()=>{rect(0,0,1000,1000,gold);for(let i=0;i<4;i++)poly([i*245,0,i*245+113,0,i*245+182,1000,i*245+69,1000],ink)})
 for(let x of [-112,112]){
 box(x-34,171,-205,69,142,65,black,'#382c39',iron)
 plane(0,x-34,171,-206,69,142,()=>{g.scale(1,69/142);for(let y of [564,1490]){disc(500,y,393,'#99808a');disc(500,y,313,ink);disc(500,y,182,'#342937');disc(500,y,102,black)}})
 }
 box(-176,225,-176,352,29,352,violet,'#902eba','#e875ff')
 box(-169,234,-169,338,13,338,iron,black,iron)
 plane(2,-160,235,160,320,320,()=>{
 for(let x=0;x<1000;x+=40){rect(x,0,40,1000,'#59494a');rect(x,0,9,1000,'#382d36');rect(x+9,0,5,1000,'#897065')}
 g.transform(.6625,-.072,.072,.6625,35,212);g.drawImage(tiles[0],0,0,1000,1000)
 })
 for(let x of [-160,151])box(x,249,-160,9,18,320,black,ink,'#443341')
 for(let z of [-160,151])box(-160,249,z,320,18,9,black,ink,'#443341')
 plane(0,-31,213,-186,62,70,()=>bolt(500,475,8,'#ff93ee'))
 box(-53,375,82,9,139,9,black,ink,iron)
 box(-48,372,78,146,88,7,violet,black,'#f392f4')
 plane(0,-38,369,76,124,82,tiles[4])
}
function preview(){
 start(1800,1140,'#302535')
 for(let i=0;i<48000;i++)rect(rand()*1800,rand()*1140,1.5,1.5,'#ffdfce17')
 label('NEKO',70,60,203,68,rose);label('LIVE',289,60,157,68,cream)
 label('КАЗАРМА   /   I',76,161,241,24,cream,'Arial Black')
 model(494,770,1.72)
 rect(992,64,2,1004,'#64475d')
 const names=['00   /   LIVE','01   /   HISS','02   /   LOUD','03   /   PURR','04   /   FLAG','05   /   WALL']
 tiles.forEach((a,i)=>{let x=1056+i%2*350,y=64+Math.floor(i/2)*365
 g.drawImage(a,x,y,318,318*a.height/a.width);label(names[i],x,y+318*a.height/a.width+12,106,16,cream)})
 rect(70,976,845,2,'#64475d')
 ;[ink,pink,rose,cream,gold,'#ae46f6'].forEach((col,i)=>{rect(70+i*145,1007,120,31,col);label(col.toUpperCase(),70+i*145,1050,91,16,cream)})
 save('NEKO')
 start(320,280,'#75645a');model(150,194,.484);save('scale')
}
function atlas(){
 start(2048)
 tiles.slice(0,4).forEach((a,i)=>{
 let x=i%2*1024,y=Math.floor(i/2)*1024
 for(let [sx,sw,dx,dw] of [[0,1,0,10],[0,1024,10,1004],[1023,1,1014,10]])
 for(let [sy,sh,dy,dh] of [[0,1,0,10],[0,1024,10,1004],[1023,1,1014,10]])
 g.drawImage(a,sx,sy,sw,sh,x+dx,y+dy,dw,dh)
 })
 save('atlas')
}
