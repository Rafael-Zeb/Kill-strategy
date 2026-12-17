"""Rebuild eight original rigged fighters. Run in project root: blender -b -P tools/comic_crew.py.
One render surface per unit; flat colour, consciously large shapes and held props.
Artists: open a .blend, select 'Illustration', Tab; select by component vertex group.
Rotate named bones in Pose Mode. Workers and leaders are deliberately not outputs.
"""
from pathlib import Path
import bpy, math, sys, os
from mathutils import Vector, Matrix
from math import sin,cos,pi
P=Path.cwd()
INK='202032'; NIGHT='303143'; SILVER='c1ccc4'; CREAM='f8eaca'; GOLD='efbe54'; BLACK='332d34'; WHITE='fff4d8'
# hero id, title, shoulder radius, hip half-width, height ratio, face, underlayer, jacket, trousers, boothue, hair
S=[
 ('01','Riot Jack',.232,.155,1.02,'e4a77d','3b3647','333540','46485c','3b3440','f54945'),
 ('02','Aerosol',.197,.168,.96,'ac6855','27253c','edba36','267c80','62477d','8c42bd'),
 ('03','Deckhand',.320,.217,1.08,'bc785c','ae4f47','4f83ad','464e68','453b40','42372f'),
 ('04','Feedback',.215,.137,1.05,'e4a286','eee8d7','763847','372e48','38313c','2e2738'),
 ('11','Corner',.235,.150,.97,'c78965','faf0cd','493f43','50788c','743d36','503a36'),
 ('12','Skip',.205,.150,1.02,'885540','d2cdb2','738054','89918a','4a403a','3a3532'),
 ('13','Anchor',.295,.222,.98,'d0a08a','7b577e','3a5065','534b59','833e43','66605b'),
 ('14','Switch',.221,.151,1.07,'975d44','347771','79543d','ccb998','4f453e','362d2b')]
def srgb(h):
 return tuple((v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4) for v in [int(h[i:i+2],16)/255 for i in [0,2,4]])
def tint(h,f):return tuple(min(1,v*f) for v in srgb(h))+(1,)
def V(p):return Vector(p)
def pose(p):
 # Bake class-specific weight shift into the authored rest pose AND bind rig.
 x,y,z=V(p); f=max(0,min(1,(z-.36)/.64)); top=max(0,min(1,(z-.82)/.62))
 lean,hip_shift,twist,tilt,forward,leg_ratio={
  '01':(-.044,.020,-.10,.035,-.028,1.02),'02':(.073,-.067,.14,-.095,-.014,1.03),
  '03':(-.052,-.014,.055,.034,-.049,.97),'04':(.112,-.050,.24,-.12,-.043,1.10),
  '11':(-.054,.020,-.28,.105,-.077,.96),'12':(.043,-.021,.17,-.056,-.030,1.04),
  '13':(.012,.009,-.13,.052,-.078,.88),'14':(-.047,.042,.11,-.045,-.032,1.09)}[id]
 angle=twist*top
 x,y=x*cos(angle)-y*sin(angle),x*sin(angle)+y*cos(angle)
 sho=sw+.03
 return V((x+f*hip_shift+lean*max(0,(z-.84)/.88),y+top*forward,
           z+min(z,.84)*(leg_ratio-1)+x*tilt*top))
def bent_loft(centres,widths,c,weights,n=12):
 # One tube across each joint with a blending band; no ball/socket seam.
 planes=[]
 for j,pt in enumerate(centres):
  tang=(centres[min(j+1,len(centres)-1)]-centres[max(0,j-1)]).normalized()
  u=V((1,0,0));u-=tang*u.dot(tang);u.normalize();v=tang.cross(u)
  rx,ry=widths[j]
  planes.append([pt+u*(rx*cos(2*pi*i/n))+v*(ry*sin(2*pi*i/n)) for i in range(n)])
 start=len(vs);add_rings(planes,c)
 for j,(b1,b2,mix) in enumerate(weights):
  for i in range(n):joints[start+j*n+i]=(b1,b2,mix)
def add_rings(r,c):
 """r is a sequence of planar polygons; seam must use equal winding."""
 off=len(vs); L=len(r[0]); n=len(r)
 for j,row in enumerate(r):
  for i,p in enumerate(row):
   v=pose(p);vs.append(tuple(v*scale)); cs.append(tint(c,.86+.14*j/max(1,n-1)))
   joints.append(active);parts.setdefault(part,[]).append(len(vs)-1)
 faces.append([off+i for i in range(L-1,-1,-1)])
 for j in range(1,n):
  l=off+(j-1)*L
  for i in range(L):
   k=(i+1)%L;faces.append((l+i,l+k,l+k+L,l+i+L))
 faces.append([off+(n-1)*L+i for i in range(L)])
def rings(zxy,c,n=12):
 r=[]
 for z,x,y,rx,ry in zxy:
  r.append([ (x+rx*cos(i*2*pi/n),y+ry*sin(i*2*pi/n),z) for i in range(n)])
 add_rings(r,c)
def ell(p,d,c,n=10):
 x,y,z=p;rx,ry,rz=d
 rings([(z+sin(a)*rz,x,y,max(.035,cos(a))*rx,max(.035,cos(a))*ry) for a in [-pi/2,-1,-.46,.08,.54,1.02,pi/2]],c,n)
def tube(p,q,ra,rb,c,n=8,bulge=0):
 p,q=V(p),V(q);delta=q-p; w=delta.normalized(); u=V((1,0,0));u-=u.dot(w)*w
 if u.length<.05: u=V((0,1,0));u-=u.dot(w)*w
 u.normalize(); v=w.cross(u)
 def rq(x):return (x,x) if isinstance(x,(float,int)) else x
 ra,rb=rq(ra),rq(rb)
 rings2=[]
 for f,extra in ([(0,1),(.48,1+bulge),(1,1)] if bulge else [(0,1),(1,1)]):
  a,b=[(ra[i]+f*(rb[i]-ra[i]))*extra for i in (0,1)]
  rings2.append([p+f*delta+a*cos(2*pi*j/n)*u+b*sin(2*pi*j/n)*v for j in range(n)])
 add_rings(rings2,c)
def link(p,q,w,c):tube(p,q,w,w,c,5)
def box(p,d,c,rot=(0,0,0),bevel=.13):
 from mathutils import Euler
 M=Euler(rot).to_matrix();x,y,z=[v/2 for v in d]
 uv=[(-1+bevel,-1),(1-bevel,-1),(1,-1+bevel),(1,1-bevel),(1-bevel,1),(-1+bevel,1),(-1,1-bevel),(-1,-1+bevel)]
 add_rings([[V(p)+M@V((x*a*f,y*b*f,h*z)) for a,b in uv] for h,f in [(-1,.91),(-.78,1),(.78,1),(1,.91)]],c)
def plate(coords,c,thick=.009):
 # Front-facing applique; based on artist laid polygon in X/Z, extrusion along Y.
 # Correct normals regardless of authored winding.
 if sum((a[0]*b[2]-b[0]*a[2]) for a,b in zip(coords,coords[1:]+coords[:1]))<0:coords=list(reversed(coords))
 add_rings([[(x,y+thick,z) for x,y,z in coords],coords],c)
def stroke(points,thick,c):
 for a,b in zip(points,points[1:]):link(a,b,thick,c)
def locate(b,p):
 global active,part
 active=b;part=p
def beardline(x,y,z):
 for j in range(5):link((x-.035+.016*j,y,z),(x-.043+.016*j,y+.004,z-.021),.004,INK)
def cap_head():
 global part
 cx= -.018 if id in ['04','12'] else 0
 z=1.575; wide={'03':.157,'13':.153,'02':.119,'04':.119,'12':.122,'14':.126}.get(id,.134);chin={'13':.124,'03':.121,'02':.060,'04':.052,'11':.093,'12':.074,'14':.081}.get(id,.084); part='Face and ears'
 rings([(z-.12,cx,-.055,chin*.72,.076),(z-.085,cx,-.054,chin,.102),(z-.025,cx,-.044,wide*.92,.122),(z+.045,cx,-.036,wide,.126),(z+.105,cx,-.020,wide*1.01,.128),(z+.160,cx,-.015,wide*.88,.119),(z+.187,cx,0,wide*.54,.081)],skin,14)
 for sign in (-1,1):
  x=cx+sign*wide*.97;ell((x,-.013,z+.020),(.023,.037,.048),skin)
  ell((x+sign*.012,-.037,z+.022),(.008,.015,.021),'a96558',7)
  if id.startswith('0'):tube((x,-.031,z-.004),(x,-.035,z-.033),.009,.013,GOLD)
 part='Inked expression'
 for sign in (-1,1):
  x=cx+sign*.055;y=-.160+abs(x-cx)*.16
  # graphic eyelid; brow tilt and pupil side make the expression readable
  ell((x,y,z+.043),(.034,.008,.012),INK,8)
  ell((x,y-.006,z+.044),(.025,.005,.008),WHITE,8)
  ell((x+(.005 if id in ['02','04','12'] else -.005),y-.010,z+.046),(.009,.004,.008),INK,8)
  brow={'11':(.058,.080,.080),'02':(.070,.083,.073),'03':(.062,.074,.072),'04':(.072,.081,.087),'12':(.071,.077,.064),'13':(.069,.076,.064),'14':(.068,.073,.072)}.get(id,(.060,.080,.079))
  lift=.009 if sign<0 and id in ['02','04','12'] else 0
  stroke([(cx+sign*.021,y-.004,z+brow[0]+lift),(cx+sign*.065,y+.001,z+brow[1]+lift),(cx+sign*.092,y+.015,z+brow[2]+lift)],.007 if id in ['02','04'] else .009, ('665856' if id in ['13','12'] else INK))
  if id in ['12','13','03']:stroke([(cx+sign*.083,y+.011,z+.018),(cx+sign*.104,y+.017,z+.004)],.004,'8a6158')
 ell((cx,-.161,z+.006),(.023,.024,.044),skin,8)
 ell((cx,-.179,z-.013),(.033,.021,.017),skin,8)
 stroke([(cx-.038,-.153,z-.055),(cx+.008,-.166,z-.061),(cx+.039,-.153,z-.055+(0.012 if id in ['01','12'] else 0))],.006,'824e49')
 if id in ['01','04']:link((cx-.08,-.13,z+.085),(cx-.04,-.16,z+.060),.005,CREAM)
 if id in ['12','03']:beardline(cx-.042,-.13,z-.071)
 part='Hair and headwear'
 if id=='01':
  for j in range(9):
   t=(j-4)/4
   p=(cx,.012+t*.145,1.75-.10*t*t);q=(cx+.025*sin(j),p[1]+.067*t,p[2]+.146+.046*cos(t*1.6))
   tube(p,q,(.039,.042),(.003,.004),'fa5342' if j%3 else 'cc2e42',5)
 elif id=='02':
  for side in (-1,1):
   ell((cx+side*.085,-.005,1.73),(.088,.122,.069),hair)
   for j in range(7):
    q=(cx+side*(.137+.031*sin(j*.64)),.014+j*.014,1.697-j*.059)
    ell(q,(.053-j*.003,.059-j*.003,.055),hair if j%2==0 else '673f99',8)
   ell((cx+side*.122,.098,1.334),(.027,.031,.021),GOLD)
 elif id=='04':
  # Asymmetric curtain falls below the ear on one side, with a bright edge streak.
  for j in range(4):
   p=(cx-.078-j*.012,-.049+.010*j,1.739);q=(cx-.139-j*.006,-.104+.021*j,1.518-j*.028)
   tube(p,q,(.064,.061),(.013,.014),'443448' if j in [0,2] else hair,8)
  tube((cx-.117,-.109,1.699),(cx-.148,-.104,1.53),(.014,.019),(.007,.006),'74536c',7)
  ell((cx,-.014,1.721),(.141,.138,.093),hair)
  for j in range(6):
   t=j/5
   tube((cx+.107-.024*j,-.090,1.747+.018*sin(j)),(cx-.010-.095*t,-.156+.024*t,1.694-.100*t),(.055,.041),(.009,.010),'42344b' if j%2 else hair,6)
  for j in [-1,0,1]:tube((cx+.106,.026,1.708),(cx+.142+j*.021,.053,1.558+j*.028),(.052,.050),.009,hair,7)
 elif id=='12':
  rings([(1.68,cx,-.011,.145,.143),(1.72,cx,-.008,.149,.153),(1.792,cx+.015,.010,.123,.123),(1.816,cx+.025,.020,.071,.074)],'666e4c',14)
  rings([(1.673,cx,-.014,.145,.147),(1.712,cx,-.013,.151,.152)],'84916a',14)
  for j in range(-4,5):link((cx+j*.025,-.161+abs(j)*.007,1.677),(cx+j*.025,-.157+abs(j)*.007,1.704),.003,'515a45')
 else:
  h=.06 if id=='14' else .035
  rows=[]
  for j,(zz,rx,ry) in enumerate([(1.666,wide*1.014,.144),(1.716,wide*1.04,.144),(1.750+h,wide*.77,.115),(1.763+h,wide*.31,.055)]):
   ring=[]
   for ix in range(14):
    a=2*pi*ix/14; front=max(0,-sin(a));e=max(0,1-j)
    ring.append((cx+rx*cos(a),-.021+ry*sin(a),zz+e*(.039*front-.026*max(0,sin(a)))))
   rows.append(ring)
  add_rings(rows,hair)
  if id=='03':
   rings([(1.456,cx,-.058,.074,.074),(1.485,cx,-.055,.111,.101),(1.515,cx,-.041,.127,.106)],'725147',12)
   for j in range(5):ell((cx-.08+j*.04,-.05,1.763),(.041,.062,.047),'5c4539',8)
  if id=='14':
   rings([(1.681,cx,-.007,.143,.143),(1.707,cx,-.005,.148,.150)],INK)
   for a in [-1,1]:
    ell((cx+a*.061,-.133,1.703),(.056,.026,.045),INK)
    ell((cx+a*.061,-.155,1.705),(.038,.013,.030),'69bfc2')
    link((cx+a*.045,-.166,1.712),(cx+a*.061,-.169,1.724),.005,WHITE)
def torso():
 locate('Chest','Shirt / jacket volume')
 deep=.142+(.050 if id in ['03','13'] else 0)
 shape=[(.785,.90,.76),(.886,1,.91),(.983,.87,1.00),(1.105,.82,.99),(1.246,1.025,1.13),(1.349,.99,.99),(1.402,.66,.75)]
 if id=='13': shape=[(.802,.94,.82),(.877,1.05,.94),(.991,1.18,1.06),(1.109,1.04,1.13),(1.235,1.12,1.16),(1.326,1.065,1.07),(1.393,.77,.83)]
 if id=='02': shape=[(.785,1.02,.79),(.886,1.12,.87),(.98,.77,.83),(1.107,.77,.93),(1.245,.97,1.06),(1.335,1.09,1.02),(1.388,.69,.70)]
 # The pelvis belongs to the trousers; the coat ends above the hip joints.
 locate('Trunk','Trouser rising yoke')
 rings([(.775,0,.001,hip*.69,.103),(.819,0,.002,hip*.97,.128),(.871,0,0,hip*1.04,.138),(.923,0,0,hip*.88,.119)],pants,16)
 locate('Chest','Shirt / jacket volume')
 shape[0]=(.895,shape[0][1],shape[0][2]);shape[1]=(.925,shape[1][1],shape[1][2])
 shells=[(z,0,-.015 if i>3 else 0,(hip if i<3 else sw)*w,deep*d) for i,(z,w,d) in enumerate(shape)]
 rings(shells,shirt if id=='11' else jacket,16)
 def cp(x,z,boost=.007):
  j=next((i for i in range(len(shells)-1) if shells[i+1][0]>=z),len(shells)-2)
  u=shells[j];v=shells[j+1];f=max(0,min(1,(z-u[0])/(v[0]-u[0])))
  cy=u[2]+f*(v[2]-u[2]);rx=u[3]+f*(v[3]-u[3]);ry=u[4]+f*(v[4]-u[4])
  return (x,cy-ry*max(.015,1-(x/rx)**2)**.5-boost,z)
 def insert(points,c,boost=.012):plate([cp(x,z,boost) for x,z in points],c,.005)
 def seam(points,thick,c,boost=.016):stroke([cp(x,z,boost) for x,z in points],thick,c)
 # Insets on front have depth and a collar notch rather than printed rectangles.
 front=-deep
 rings([(1.32,0,-.018,.080,.072),(1.405,0,-.023,.091,.086),(1.493,0,-.026,.080,.081)],skin,10)
 if id in ['11','13','12','14']:
  rings([(1.356,0,-.024,.118,.098),(1.394,0,-.022,.109,.092),(1.408,0,-.021,.096,.083)],('e7dbb8' if id=='11' else jacket),12)
 for a in [-1,1]:
  if id in ['11','14']:
   plate([(a*.089,-.088,1.404),(a*.128,-.115,1.374),(a*.081,-.159,1.300),(a*.016,-.148,1.371)],'f8ebce' if id=='11' else '499087')
 if id=='11':
  for a in [-1,1]:
   stroke([(a*sw*.66,-.095,1.373),(a*sw*.61,-.158,1.301),(a*sw*.52,-.168,1.188),(a*sw*.46,-.146,1.02),(a*.091,-.118,.9)],.017,INK)
   box((a*.105,-.145,1.028),(.040,.012,.026),SILVER)
   stroke([(a*sw*.65,.081,1.361),(0,.159,1.206),(-a*.105,.107,.913)],.015,INK)
  for z in [1.32,1.28,1.24]:ell((.012,-.181,z),(.006,.006,.006),INK,6)
 elif id=='02':
  rings([(.898,0,-.004,.145,.122),(.982,0,.004,.152,.135),(1.025,0,0,.147,.133)],'b4775b',12)
  rings([(1.008,0,-.002,.154,.14),(1.039,0,-.004,.157,.142)],INK)
  for a in [-1,1]:
   box((a*.11,-.154,1.236),(.066,.022,.035),'f4dec0',(0,a*.12,0))
   ell((a*.065,-.124,1.383),(.042,.036,.034),'6e7591')
  ell((0,-.150,1.368),(.076,.045,.045),INK)
  stroke([(-.096,-.10,1.395),(-.065,-.138,1.368),(.058,-.139,1.368),(.10,-.1,1.395)],.010,'adabb1')
 elif id in ['12','04']:
  if id=='04':
   # Split pointed tails visibly behind the legs, not a solid skirt.
   for a in (-1,1):
    plate([(a*.028,.114,.99),(a*.154,.062,1.016),(a*.204,.089,.605),(a*.080,.167,.485)],jacket,.024)
   stroke([(-.136,-.105,1.344),(-.067,-.178,1.248),(.065,-.174,1.063),(.125,-.124,.935)],.022,'382d3a')
 elif id=='03':
  for a in [-1,1]:box((a*.205,-.178,1.238),(.089,.021,.054),'688da5',(0,a*.06,0))
 elif id=='13':
  stroke([(0,-.139,.91),(0,-.172,1.074),(0,-.209,1.23),(0,-.149,1.373)],.012,'a2aab0')
  for a in [-1,1]:
   stroke([(a*.22,-.112,1.070),(a*.145,-.169,1.018)],.012,'536979')
   box((a*.155,-.189,1.267),(.079,.014,.028),'96829a')
  rings([(.878,0,-.007,hip*1.03,.142),(.927,0,-.002,hip*1.05,.150)],'263744')
 elif id=='14':
  for a in [-1,1]:
   for j in range(2):
    box((a*(.129+j*.024),-.137-j*.003,1.061+j*.137),(.089,.04,.070),'926748')
    box((a*(.129+j*.024),-.160-j*.003,1.073+j*.137),(.097,.018,.023),'b28961')
  stroke([(-.143,-.103,1.372),(-.082,-.182,1.274),(.043,-.178,1.142),(.156,-.119,.913)],.025,'302d35')
 elif id=='01':
  for a in [-1,1]:
   for j in range(3):ell((a*(.124+j*.016),-.148+j*.013,1.320),(.009,.009,.008),SILVER,6)
  stroke([(-.131,-.139,1.175),(-.043,-.176,1.231),(.06,-.178,1.267)],.009,SILVER)
  box((.129,-.150,1.222),(.055,.014,.052),'c44d50',(0,.11,0))
 # Tailoring lines are projected to each individual's curved garment, never
 # through the fabric. The patterns are geometry, not atlas-dependent faces.
 locate('Chest','Inked tailoring')
 if id in ['01','03','04','12','14']:
  widths={'01':.063,'03':.104,'04':.063,'12':.074,'14':.06};u=widths[id]
  # Fit fabric over the chest rather than bridging the curved body with a floating bib.
  rows=[(.944,.63),(1.010,.73),(1.085,.84),(1.155,.96),(1.246,1.10),(1.287,1.17),(1.332,1.27),(1.355,1.32)]
  for (za,wa),(zb,wb) in zip(rows,rows[1:]):
   for j in range(4):
    a=-1+j*.5;b=a+.5
    insert([(u*wa*a,za),(u*wa*b,za),(u*wb*b,zb),(u*wb*a,zb)],shirt,.006)
  for a in [-1,1]:
   seam([(a*u*.63,.956),(a*u*.86,1.095),(a*u*1.18,1.285),(a*u*1.34,1.352)],.006,'ad947f' if id=='14' else '555163',.023)
   if id=='03':
    insert([(a*.135,1.285),(a*.214,1.275),(a*.208,1.227),(a*.168,1.211),(a*.134,1.233)],'6799b3',.024)
    seam([(a*.139,1.270),(a*.205,1.257)],.005,'bdd0c2',.032)
   if id=='14':
    insert([(a*.118,1.269),(a*.173,1.26),(a*.170,1.208),(a*.112,1.211)],'9a7452',.023)
    seam([(a*.117,1.258),(a*.170,1.247)],.006,'bb9872',.031)
  if id=='03':
   insert([(-.047,1.241),(.028,1.267),(-.003,1.206),(.062,1.225),(-.035,1.123),(-.012,1.184),(-.062,1.174)],CREAM,.031)
  if id=='12':
   for j in range(5):insert([(-u*.74,1.06+j*.047),(u*.74,1.06+j*.047),(u*.74,1.081+j*.047),(-u*.74,1.081+j*.047)],INK,.025)
  if id=='01':
   for a in [-1,1]:
    seam([(a*.154,1.117),(a*.098,1.081)],.007,SILVER,.025)
    for n in range(3):ell(cp(a*(.136+.018*n),1.296,.035),(.009,.010,.009),SILVER,7)
  if id=='04':
   for row in range(5):
    for col in range(3):
     if (row+col)%2==0:
      x=(col-1.5)*.032;z=1.050+row*.039
      insert([(x,z),(x+.032,z),(x+.032,z+.039),(x,z+.039)],INK,.031)
 elif id=='13':
  seam([(0,.907),(0,1.01),(0,1.109),(0,1.235),(0,1.326),(0,1.371)],.011,'a0a1a1',.018)
  for a in [-1,1]:
   seam([(a*.192,1.065),(a*.139,1.012)],.011,'81909a',.023)
   seam([(a*.193,1.251),(a*.144,1.257)],.007,'a08a9c',.022)
   for j in range(4):seam([(a*(.036+j*.033),.903),(a*(.038+j*.035),.928)],.003,'68788a',.019)
 elif id=='11':
  for a in [-1,1]:seam([(a*.073,.906),(a*.080,.981),(a*.094,1.1),(a*.110,1.228),(a*.123,1.326),(a*.138,1.363)],.014,'332e38',.024)
 rings([(.864,0,0,hip*1.055,.140),(.900,0,-.001,hip*1.055,.141)],INK)
 box((0,-.146,.88),(.054,.017,.032),SILVER)
def limbs(a):
 suffix='L' if a==-1 else 'R'
 leg,calf='Leg'+suffix,'Shin'+suffix
 arm,fore='Arm'+suffix,'Fore'+suffix
 bag=id in ['02','03','13','14']; beef=id in ['03','13']
 # Per-role stance and asymmetric shoulder/hand heights.
 stance={'01':.167,'02':.174,'03':.225,'04':.184,'11':.176,'12':.162,'13':.233,'14':.171}[id]
 heel,spread,kbend={
  '01':(.123,.025,.089),'02':(-.116,.056,.091),'03':(.100,.043,.074),'04':(.148,.050,.072),
  '11':(.181,.059,.136),'12':(-.111,.012,.063),'13':(.131,.085,.116),'14':(-.115,.031,.068)}[id]
 hx=hip*.62*a
 ankle=V((a*(stance+(spread if a==-1 else 0)),a*heel,.174))
 knee=V((a*stance*.86,a*heel*.50-kbend*(1 if a==-1 else .76),.475 if id=='13' else .492))
 pel=V((hx,0,.856));off=sw*.93+.029
 sh=V((a*off,-.010,1.302+(a*.025 if id in ['01','02','04','12'] else 0)))
 bend={'01':(-.077,.998,-.202,1.063),'02':(-.039,1.025,-.155,.905),'03':(-.064,1.024,-.204,.954),'04':(-.07,1.051,-.224,1.114),'11':(-.123,1.049,-.229,1.193),'12':(-.077,1.022,-.159,1.071),'13':(-.09,1.044,-.19,1.076),'14':(-.059,1.035,-.173,.964)}[id]
 ey,ez,wy,wz=bend
 if id=='12' and a==1:ey,ez,wy,wz=-.040,1.171,-.168,1.386
 if id=='02' and a==1:wy,wz=-.19,1.042
 if id=='04' and a==-1:wy,wz=-.227,1.185
 if id=='01' and a==-1:wy,wz=-.154,.898
 el=V((a*(off+.042+(0.027 if bag else 0)),ey,ez))
 wr=V((a*(off-.018 if id in ['04','11'] else off+.033),wy,wz))
 # Fists do not point at the lens in the same pose for every role.
 if id=='11':
  el.x=a*(off+.050);wr=V((a*(.113 if a==-1 else .164),-.269 if a==-1 else -.157,1.251 if a==-1 else 1.295))
 if id=='12' and a==-1:wr=V((-.301,-.077,.803))
 if id=='13':el.x=a*(off+.062);wr.x=a*.255;wr.z=.998;wr.y=-.198 if a==-1 else -.143
 if id=='02' and a==-1:el.x=-.312;wr=V((-.224,-.032,.998))
 if id=='04':
  wr=V((.237,-.246,1.266)) if a==1 else V((-.090,-.267,.973))
  el.x=a*(off+.046)
 if id=='14' and a==1:wr=V((.204,-.120,.970))
 bones[leg]=('Trunk',pel,knee);bones[calf]=(leg,knee,ankle)
 bones[arm]=('Chest',sh,el);bones[fore]=(arm,el,wr)
 bones['Foot'+suffix]=(calf,ankle,V((ankle.x,ankle.y-.16,.085)));bones['Hand'+suffix]=(fore,wr,wr+(wr-el).normalized()*.088)
 locate(leg,'Trouser upper '+suffix)
 lw=.118 if bag else .091
 if id=='13':lw=.137
 if id=='02':lw=.130
 centres=[pel+V((0,0,.019)),pel.lerp(knee,.28),pel.lerp(knee,.70),pel.lerp(knee,.93),knee,knee.lerp(ankle,.17),knee.lerp(ankle,.49),knee.lerp(ankle,.84),ankle]
 radii=[(1.09,1.16),(1.18,1.19),(.99,1.05),(.76,.87),(.74,.82),(.76,.81),(.78,.87),(.69,.74),(.63,.65)]
 if bag:radii=[(1.02,1.12),(1.11,1.16),(1.03,1.05),(.89,.94),(.82,.92),(.96,.95),(.94,.99),(.88,.87),(.72,.76)]
 bent_loft(centres,[(lw*x,lw*y) for x,y in radii],pants,[(leg,calf,f) for f in [0,0,0,.26,.56,.84,1,1,1]])
 if id=='01' and a==-1:
  mid=pel.lerp(knee,.67);tube(mid,mid.lerp(knee,.88),.104,.094,'aa434a',10)
  for f in [.22,.54,.75]:q=mid.lerp(knee,f);tube(q,q+V((0,0,-.012)),.105-f*.010,.105-f*.010,'3c3540',10)
  for x in [-.034,.038]:link((mid.x+x,mid.y-.104,mid.z),(knee.x+x,knee.y-.085,knee.z+.027),.005,'e7ae65')
 if id=='02' or id=='14':box((a*(abs(pel.x)*.5+abs(knee.x)*.5+lw*.8),-.014,.650),(.036,.122,.123),('2d6d73' if id=='02' else 'b29e88'),(0,a*.11,0))
 locate(calf,'Trouser lower / boots '+suffix)
 if id in ['11','12','14','02']:
  q=knee.lerp(ankle,.68);tube(q,q+V((0,0,-.056)),(lw*.9,lw*.92),(lw*.84,lw*.86),'b2c0b9' if id!='02' else '509790',10)
 locate('Foot'+suffix,'Foot and ankle '+suffix)
 foot=ankle.x
 rings([(.036,foot,ankle.y-.066,.091,.155),(.083,foot,ankle.y-.071,.093,.162),(.115,foot,ankle.y-.082,.090,.145),(.145,foot,ankle.y-.052,.081,.106),(.195,foot,ankle.y-.011,.078,.084),(.251,foot,ankle.y,.077,.081)],boot,10)
 box((foot,ankle.y-.073,.038),(.185,.319,.048),INK,bevel=.29)
 for j in range(3):
  z=.123+j*.027;y=ankle.y-.118+j*.011
  link((foot-.035,y,z+.004),(foot+.036,y,z),.005,'cabf9f')
 locate(arm,'Sleeve / upper arm '+suffix)
 ar=(.107 if beef else .074); covered=id not in ['01','03']
 sleeve=(shirt if id in ['11','14'] else jacket)
 # The shoulder cap starts inside the clavicle. Sleeve, elbow and forearm
 # share a continuous contour instead of stacked cylinders.
 inner=sh+V((-a*.091,.012,.032));top=sh+V((-a*.044,.005,.033))
 loc=[inner,top,sh,sh.lerp(el,.27),sh.lerp(el,.62),sh.lerp(el,.90),el,el.lerp(wr,.16),el.lerp(wr,.42),el.lerp(wr,.77),wr]
 widths=[(.57,.74),(.86,1.01),(1.04,1.12),(1.01,1.10),(.91,1.01),(.69,.76),(.66,.72),(.72,.77),(.76,.79),(.57,.60),(.48,.52)]
 if id=='13':widths=[(.66,.89),(1.03,1.18),(1.16,1.28),(1.14,1.20),(.96,1.07),(.84,.9),(.80,.88),(.86,.95),(.89,.92),(.69,.71),(.56,.59)]
 fabric=id in ['02','04','12','13']
 # Full sleeve or continuous exposed arm. Short sleeves overlay the continuous skin.
 bent_loft(loc,[(x*ar,y*ar) for x,y in widths],sleeve if fabric else skin,[(arm,fore,f) for f in [0,0,0,0,0,.18,.5,.84,1,1,1]])
 if not fabric:
  end=.51 if id=='11' else (.57 if id=='14' else .19)
  loc2=[inner+V((-a*.025,0,0)),top,sh,sh.lerp(el,.16),sh.lerp(el,end)]
  col=shirt if id in ['11','14'] else jacket
  bent_loft(loc2,[(x*ar,y*ar) for x,y in [(.69,.78),(.97,1.08),(1.13,1.18),(1.10,1.18),(1.03,1.10)]],col,[(arm,fore,0)]*5)
  if id in ['11','14']:
   tube(sh.lerp(el,end-.045),sh.lerp(el,end+.05),ar*1.09,ar*1.04,'e5d7af' if id=='11' else '68a693',12)
 if id=='01' and a==-1:
  for j in range(4):
   x=sh.x+(j-2)*.027;tube((x,-.014,sh.z+.047),(x-.013,-.012,sh.z+.088+.012*(j%2)),.013,.002,SILVER,6)
 if id=='13' and a==1: box((sh.x+.090,-.013,1.232),(.022,.086,.106),'506477')
 locate(fore,'Forearm / fingers '+suffix)
 cuff=wr.lerp(el,.20)
 tube(cuff,wr,ar*.68,ar*.62,('e27a36' if id=='11' else ('e4c157' if id=='02' else ('805d78' if id=='13' else INK))),10)
 # Sculpt knuckles and thumbs; separated forearm swivel keeps punches articulated.
 locate('Hand'+suffix,'Hands and grip '+suffix)
 t=(wr-el).normalized();hand=wr+t*.044
 # Tangent-aligned palm, four knuckle pads, and an opposed thumb with a
 # separate tip. Fingers lengthen for the guitarist and relaxed hand.
 fist='e78239' if id=='11' else (('4a4145' if a==-1 else skin) if id=='03' else (('594853' if id=='13' else skin) if id!='04' else '4e3b4c'))
 palm=.064 if beef else .051
 tube(wr-t*.008,wr+t*.063,(palm*.68,palm*.46),(palm,palm*.61),fist,10,.08)
 openhand=(id in ['02','04','12','14'] and (a==-1 or id=='04'))
 for j in range(4):
  side=(j-1.5)*palm*.39
  base=wr+t*.046+V((side,0,0)); mid=base+t*(.054 if openhand else .040);tip=mid+V((-.008*a,-.009,.003))-(V((0,-.008,0)) if openhand else t*.017)
  tube(base,mid,(palm*.225,palm*.28),(palm*.22,palm*.235),fist,7)
  ell(tip,(palm*.21,palm*.24,palm*.24),fist,7)
 thumb=wr+t*.031+V((-a*palm*.63,-.007,0));knuckle=thumb+V((-a*.022,-.025,.001));end=knuckle+t*.031+V((a*.004,-.009,.006))
 tube(thumb,knuckle,.024,.021,fist,8);tube(knuckle,end,.021,.015,fist,8)
 if id=='11':
  for j in range(3):link(hand+V((-.045,-.045,.014-j*.024)),hand+V((.042,-.045,.014-j*.024)),.005,'ffd065')
 if id=='02' and a==1:
  tube(hand+V((0,-.015,-.069)),hand+V((0,-.015,.084)),.04,.04,'41d7c7',12);tube(hand+V((0,-.015,.084)),hand+V((0,-.015,.098)),.04,.030,SILVER);box(hand+V((0,-.015,.104)),(.027,.025,.02),INK)
 if id=='12' and a==1:
  ell(hand+V((0,-.022,.065)),(.082,.083,.080),'ef8a45',12)
  stroke([hand+V((-.067,-.063,.040)),hand+V((0,-.106,.051)),hand+V((.072,-.057,.086))],.006,'84503c')
 if id=='03' and a==-1:
  # battered upturned skateboard, held by the truck like a shield
  gx=hand.x-.058; gz=1.04
  plate([(gx-.075,-.217,gz-.314),(gx-.108,-.212,gz-.243),(gx-.107,-.217,gz+.236),(gx-.058,-.229,gz+.329),(gx+.052,-.229,gz+.333),(gx+.099,-.217,gz+.25),(gx+.098,-.215,gz-.24),(gx+.060,-.219,gz-.307)],'e4bf70',.036)
  plate([(gx-.087,-.232,gz-.231),(gx-.089,-.232,gz+.192),(gx+.077,-.232,gz+.249),(gx+.082,-.232,gz-.159)],'4c959b')
  plate([(gx-.071,-.242,gz+.03),(gx+.062,-.242,gz+.184),(gx+.015,-.242,gz+.044),(gx+.074,-.242,gz+.065),(gx-.052,-.242,gz-.117)],'ef7851')
  for sign in [-1,1]:
   zz=gz+.218*sign;link((gx-.101,-.247,zz),(gx+.101,-.247,zz),.017,INK)
   for xx in [-.09,.09]:ell((gx+xx,-.248,zz),(.029,.031,.034),CREAM,8)
 boot_style(a,ankle,leg,knee,pel);cuff_style(a,sh,el,wr,ar)
def specials():
 locate('Chest','Silhouette accessory')
 if id=='04':
  # Angular double-cut electric guitar, strapped across the torso; open neck and pick guard.
  bx=-.134;bz=.937;y=-.215
  xy=[(-.128,-.093),(-.132,-.010),(-.076,.066),(-.070,.147),(-.003,.097),(.076,.124),(.059,.051),(.117,.010),(.101,-.063),(.005,-.121),(-.067,-.133)]
  plate([(bx+x,y,bz+z) for x,z in xy],'e05499',.032)
  start=(bx+.016,y-.008,bz+.037); end=(.281,y-.026,1.337)
  tube(start,end,(.026,.018),(.021,.014),'d6ab72',8)
  tube((.244,y-.027,1.303),(.318,y-.030,1.377),(.032,.023),(.027,.018),'e05499',8)
  plate([(bx-.066,y-.012,bz-.04),(bx+.054,y-.012,bz+.046),(bx+.063,y-.012,bz+.005),(bx-.021,y-.012,bz-.058)],CREAM)
  for off in [-.008,0,.008]:
   link((bx-.053+off,y-.022,bz-.036),(end[0]+off,end[1]-.017,end[2]),.0028,SILVER)
 elif id=='14':
  # Orange carried speaker extends beyond the hip silhouette, grille and corner ribs modelled.
  box((.185,-.092,.881),(.246,.179,.264),INK,(0,-.11,0))
  box((.185,-.181,.881),(.235,.024,.250),'da7841',(0,-.11,0))
  for z,d in [(.841,.066),(.952,.034)]:
   tube((.187,-.202,z),(.187,-.210,z),d,d,'4f443f',14)
   tube((.187,-.211,z),(.187,-.217,z),d*.68,d*.68,'957057',12)
   tube((.187,-.219,z),(.187,-.222,z),d*.35,d*.35,INK,10)
  for a in [-1,1]:
   for b in [-1,1]:box((.185+a*.103,-.2,.881+b*.101),(.028,.026,.032),CREAM)
 elif id=='02':
  for j in [-1,0,1]:
   x=-.145+j*.038;z=.94-.014*abs(j);y=-.085
   tube((x,y,z-.045),(x,y,z+.04),.019,.02,['e26faf','54bdb5','b97ee5'][j+1])
   tube((x,y,z+.041),(x,y,z+.053),.019,.018,SILVER)
 elif id=='13':
  # Chunky ribbed cuffs and deep back yoke differentiate the round bomber from the large denim vest.
  plate([(-.208,.115,1.314),(.208,.115,1.314),(.137,.177,1.239),(-.129,.177,1.239)],'596b7d')
 elif id=='01':
  for j in range(5):ell((-.116+.012*j,-.132,.878-.026*sin(j*pi/4)),(.010,.009,.012),SILVER,6)
def assemble(row):
 global id,skin,shirt,jacket,pants,boot,hair,sw,hip,scale,vs,cs,joints,faces,parts,bones,active,part
 id,nick,sw,hip,scale,skin,shirt,jacket,pants,boot,hair=row
 bpy.ops.wm.read_factory_settings(use_empty=True)
 vs=[];cs=[];joints=[];faces=[];parts={};bones={'Trunk':(None,V((0,0,.84)),V((0,0,.985))),'Chest':('Trunk',V((0,0,.985)),V((0,-.012,1.39))),'Neck':('Chest',V((0,-.022,1.402)),V((0,-.024,1.71)))}
 torso();locate('Neck','Face');cap_head();face_planes()
 for a in [-1,1]: limbs(a)
 specials();wardrobe()
 mesh=bpy.data.meshes.new('Painted silhouette');mesh.from_pydata(vs,[],faces);mesh.update()
 # Skin and fabric use continuous surface normals; jewellery, shoulder studs
 # and accessories retain their hard editorial edges.
 smooth_ids=set()
 for key,ids in parts.items():
  if any(k in key for k in ['Face and ears','Trouser','upper arm','Forearm','Shirt / jacket','Hair and headwear']):smooth_ids.update(ids)
 for poly in mesh.polygons:
  if poly.vertices[0] in smooth_ids and len(poly.vertices)==4:poly.use_smooth=True
 attr=mesh.color_attributes.new(name='Ink',type='BYTE_COLOR',domain='POINT')
 for i,val in enumerate(cs):
  n=mesh.vertices[i].normal;f=n.x*(-.60)+n.y*(-.30)+n.z*.73
  # Sculpt a second ink value under turned planes. Baked vertex colour travels
  # with fabric; neither game lighting nor distant paper grain erases the cut.
  shade=.76 if f<-.48 else (.89 if f<-.05 else (1.065 if f>.55 else .99))
  attr.data[i].color=(min(1,val[0]*shade),min(1,val[1]*shade),min(1,val[2]*(shade+.035 if f<-.48 else shade)),1)
 uv=mesh.uv_layers.new(name='Solid ink')
 # This project's material treats UV>0 as the legacy atlas; use vertex colours throughout.
 for uvp in uv.data:uvp.uv=(0,0)
 mat=bpy.data.materials.new('Comic inks');mat.use_nodes=True;nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');attrn=nt.nodes.new('ShaderNodeVertexColor');attrn.layer_name='Ink';nt.links.new(attrn.outputs['Color'],bs.inputs['Base Color']);bs.inputs['Roughness'].default_value=.9;mesh.materials.append(mat)
 obj=bpy.data.objects.new('Illustration',mesh);bpy.context.collection.objects.link(obj)
 rig=bpy.data.armatures.new(nick+' joints'); ob=bpy.data.objects.new('Rig',rig);bpy.context.collection.objects.link(ob)
 bpy.context.view_layer.objects.active=ob;ob.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 for name,(parent,head,tail) in bones.items():
  b=rig.edit_bones.new(name);b.head=pose(head)*scale;b.tail=pose(tail)*scale
  if parent:b.parent=rig.edit_bones[parent]
 bpy.ops.object.mode_set(mode='OBJECT');mod=obj.modifiers.new('Articulated joints','ARMATURE');mod.object=ob;obj.parent=ob
 for name in bones:
  g=obj.vertex_groups.new(name=name)
  ids=[i for i,v in enumerate(joints) if v==name]
  if ids:g.add(ids,1.0,'REPLACE')
  for i,v in enumerate(joints):
   if isinstance(v,tuple):
    b1,b2,f=v;w=(1-f if name==b1 else (f if name==b2 else 0))
    if w>0:g.add([i],w,'REPLACE')
 for name,ids in parts.items():obj.vertex_groups.new(name='Select: '+name).add(ids,1,'REPLACE')
 author_actions(ob)
 ob.show_in_front=False;ob.data.display_type='STICK';ob['Character']=nick;ob['Units']='metres; normalised RTS silhouette';obj['Edit tips']='Use Select: groups for individual wardrobe and face parts. One render surface.'
 obj.select_set(True);ob.select_set(True)
 bpy.context.view_layer.objects.active=obj
 from mathutils import Quaternion
 for sc in bpy.data.screens:
  for ar in sc.areas:
   if ar.type=='VIEW_3D':
    sp=ar.spaces.active;sp.shading.color_type='VERTEX';sp.shading.light='STUDIO';sp.overlay.show_overlays=False;sp.region_3d.view_distance=3.45;sp.region_3d.view_location=(0,0,.95);sp.region_3d.view_rotation=Quaternion((1,0,0),math.radians(80));sp.region_3d.view_perspective='ORTHO'
 bpy.context.preferences.filepaths.save_version=0
 bpy.ops.wm.save_as_mainfile(filepath=str(P/'tools'/'characters'/(id+'-'+nick.replace(' ','-')+'.blend')),compress=True)
 bpy.ops.export_scene.gltf(filepath=str(P/'assets'/('crew'+id+'.glb')),export_format='GLB',use_selection=True,export_yup=True,export_animations=True,export_animation_mode='ACTIONS',export_optimize_animation_size=True,export_all_influences=False)
 print('CHARACTER',id,nick,len(vs),'v',sum(len(f)-2 for f in faces),'triangles',len(bones),'joints')
for helper in ['crew_couture.py','crew_motion.py']:
 exec(compile((P/'tools'/helper).read_text(),helper,'exec'),globals())
for row in S:
 if not os.environ.get('CREW_ID') or row[0]==os.environ['CREW_ID']:assemble(row)
