"""Pack only the eight fighter tiles; retain every original worker pixel."""
from PIL import Image, ImageDraw, ImageFilter
from pathlib import Path
from math import sin,cos,pi
P=Path.cwd();f=P/'assets'/'portraits.png';im=Image.open(f).convert('RGBA')
for t in range(2):
 for k in range(1,5):
  x=round(k*im.width/5); y=round(t*im.height/2); w=round((k+1)*im.width/5)-x;h=round((t+1)*im.height/2)-y
  fg=Image.open(P/'.build'/('face-%d%d.png'%(t,k))).convert('RGBA').resize((w,h),Image.Resampling.LANCZOS)
  palette=[('#693d86','#9455a1','#b774ae'),('#a35c38','#cc7845','#e3a258')][t]
  bg=Image.new('RGBA',(w,h),palette[0]);draw=ImageDraw.Draw(bg)
  ox,oy=w*.49,h*.46
  for j in range(13):
   a=j*2*pi/13;draw.polygon([(ox,oy),(ox+2*w*cos(a),oy+2*h*sin(a)),(ox+2*w*cos(a+.146),oy+2*h*sin(a+.146))],fill=palette[1])
  for yy in range(5,h,11):
   for xx in range((yy%3)*3,w,11):draw.ellipse((xx,yy,xx+2,yy+2),fill=palette[2])
  ink=Image.new('RGBA',(w,h),'#292536');ink.putalpha(fg.getchannel('A').filter(ImageFilter.MaxFilter(9)))
  bg.alpha_composite(ink);bg.alpha_composite(fg);im.paste(bg,(x,y))
im.save(f,optimize=True)
