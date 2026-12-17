"""Mount Blender studio renders on labelled proof sheets; leave artwork untouched."""
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
p=Path.cwd()/'.build'
font='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf';bold='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
for side,names,group,acc in [(0,['ДЕБОШИР','ГРАФФИТЧИК','АМБАЛ','РОКЕР'],'ПАНКИ','#e98db9'),(1,['БОЕЦ','МЕТАТЕЛЬ','ТЯЖЕЛОВЕС','ИНДУСТРИАЛ'],'СКИНХЕДЫ','#edaa6e')]:
 im=Image.open(p/('cast-%d.png'%side)).convert('RGB');w,h=im.size
 out=Image.new('RGB',(w,h+148),'#21252f');out.paste(im,(0,73))
 d=ImageDraw.Draw(out);d.rectangle((0,0,9,73),fill=acc)
 d.text((34,19),'STREET WARS   /   '+group,font=ImageFont.truetype(bold,31),fill='#f5ecd9')
 d.text((w-30,30),'BLENDER  /  3D',font=ImageFont.truetype(font,18),fill=acc,anchor='ra')
 for j,name in enumerate(names):
  x=round(w*(.5+((j-1.5)*1.34)/5.28));y=h+109
  d.text((x,y),name,font=ImageFont.truetype(bold,24),fill='#f3eadc',anchor='mm')
 out.save(p/('Street-Wars-'+('Punks' if not side else 'Skinheads')+'-3D.png'),optimize=True)
