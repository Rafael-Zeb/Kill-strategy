"""Wardrobe pass: large shaped colour breaks first, then construction and wear.
Executed in the character builder's context. All geometry remains one skinned surface.
"""
def ribbon(points,widths,col):
 for i in range(len(points)-1):
  x,y,z=points[i]; X,Y,Z=points[i+1]; a,b=widths[i:i+2]
  plate([(x-a,y,z),(x+a,y,z),(X+b,Y,Z),(X-b,Y,Z)],col,.006)

def collar(rad,deep,low,high,col,opening=0.58):
 # Two curved stand-collar wings with asymmetric heights, rolled at the rim.
 for s in (-1,1):
  rr=[]
  for i in range(6):
   a=opening+(pi-opening)*i/5
   x=s*rad*sin(a); y=-deep*cos(a)-.017
   cap=high+.041*sin(a)-.038*(i==0)
   rr.append([(x*1.13,y*1.13,low-.017*cos(a)),(x*1.19,y*1.18,cap),(x*1.12,y*1.12,cap+.007),(x*.98,y*.96,low)])
  add_rings(rr,col)
def scarf(cx,cy,z,c,tail):
 rings([(z-.053,cx,cy,.114,.103),(z-.018,cx,cy,.14,.124),(z+.026,cx,cy,.125,.105)],c,14)
 ell((cx+.107,cy+.055,z-.015),(.053,.045,.052),c,9)
 plate([(cx+.110,cy+.055,z-.003),(cx+.100,cy+.063,z-.054),(cx+tail*.81,cy+.083,z-.119),(cx+tail*1.08,cy+.087,z-.091)],c,.019)
 plate([(cx+.095,cy+.060,z-.035),(cx+.123,cy+.055,z-.027),(cx+tail*.83,cy+.040,z-.174),(cx+tail*.66,cy+.048,z-.151)],c,.016)
def ink_disc(c,centre,r):
 x,y,z=centre;tube((x,y+.004,z),(x,y-.004,z),r,r,c,12)
def badges(a,yy,z,c):
 for i,(dx,dz,rad) in enumerate([(0,0,.023),(.042,-.021,.015),(.012,-.047,.011)]):
  loc=(a*(sw*.51+dx),yy+.012*i,z+dz)
  ink_disc(INK,loc,rad);ink_disc(c if i!=1 else CREAM,(loc[0],loc[1]-.007,loc[2]),rad*.73)
def back_patch():
 # The camera is often behind the moving crew. Make the back a designed view, too.
 d=.142+(.050 if id in ('03','13') else 0); y=d*1.06
 pal={'01':('a63a47','ffd9a8'),'02':('57385d','7cf2ce'),'03':('a94c49','fff0c0'),'04':('453346','ff96ba'),'11':('334953','f6dfad'),'12':('666144','e5c581'),'13':('344655','d8ba92'),'14':('584939','efa753')}
 c,light=pal[id]
 if id=='11':return
 if id=='13':
  for a in [-1,1]:stroke([(0,y+.015,1.263),(a*.127,y+.008,1.277),(a*.202,y-.052,1.31)],.012,c)
  return
 w=.125 if id in ('03','01','14') else .10
 rr=[(-w,.94),(w*.81,.964),(w*1.03,1.235),(w*.77,1.28),(-w*.93,1.265)]
 def back(x,z,b):return (x,(y-.038*abs(x/w)**2.3-.052*max(0,(1.12-z)/.22) +b),z)
 plate([back(x,z,0) for x,z in rr],c,.005)
 # A separate cut shape to read from above: shark-tooth / record / arrow / lightning.
 model={'01':[(-.72,.62),(.42,.84),(-.12,.32),(.69,.38),(-.54,-.72),(-.13,-.09),(-.73,-.12)],
 '02':[(-.75,.49),(-.43,.77),(.72,.54),(.54,-.04),(.16,.15),(.03,-.73),(-.18,-.66),(-.25,-.04),(-.58,-.17)],
 '03':[(-.85,.19),(-.31,.43),(-.66,.81),(.20,.58),(.83,.17),(.24,-.36),(.10,-.05),(-.40,-.58),(-.31,-.17)],
 '04':[(-.83,.2),(-.57,.19),(-.29,.72),(-.09,-.52),(.12,.61),(.30,-.12),(.62,.12),(.88,.11),(.53,-.22),(.30,-.39),(.12,-.16),(-.15,-.87),(-.37,.02),(-.55,-.16)],
 '12':[(-.56,.50),(.55,.67),(.81,.41),(-.18,.12),(.56,-.25),(-.63,-.54),(-.78,-.29),(-.15,-.13),(-.81,.14)],
 '14':[(-.84,.39),(-.44,.39),(.33,.77),(.33,-.31),(-.48,.02),(-.78,-.15)]}[id]
 plate([back(w*x,1.117+.113*z,.01) for x,z in model],light,.004)
 for a in [-1,1]:stroke([back(a*w*.91,1.226,.009),back(a*w*.79,.975,.009)],.0035,light)
def wardrobe():
 locate('Chest','Hand-cut coat, pockets and inlays')
 if id=='01':
  collar(.143,.108,1.316,1.445,'a83a4c')
  # Asymmetric leather biker lapel, slash pocket and enamel badges.
  plate([(-.175,-.114,1.39),(-.140,-.151,1.44),(-.091,-.19,1.387),(.022,-.193,1.175),(-.101,-.171,1.248),(-.076,-.187,1.286)],'be4654')
  stroke([(-.125,-.172,1.389),(-.078,-.195,1.314),(.022,-.193,1.175)],.006,'f0bf92')
  badges(1,-.164,1.288,'e57f63')
  ribbon([(.149,-.127,1.174),(.06,-.170,1.097),(-.075,-.153,.966)], [.008,.008,.008],SILVER)
 elif id=='02':
  scarf(0,-.011,1.39,'624072',.235)
  for a in [-1,1]:
   x=a*.082;y=-.154
   tube((x,y,1.346),(x*1.18,y-.035,1.338),.049,.052,'434354',12)
   tube((x*1.18,y-.036,1.338),(x*1.22,y-.046,1.337),.041,.040,'a6c7b8',12)
   for n in (-1,0,1):link((x*1.22-.017,-.202,1.337+n*.009),(x*1.22+.017,-.202,1.337+n*.009),.0028,INK)
  ribbon([(-.139,-.122,1.344),(-.08,-.172,1.25),(.014,-.192,1.156),(.134,-.142,1.039)], [.017,.018,.019,.019],'704060')
  for dx,dz,r in [(-.13,1.14,.016),(-.155,1.15,.010),(.128,1.284,.011),(.154,1.266,.017),(.154,1.237,.007)]:ink_disc('ee70ae',(dx,-.154,dz),r)
 elif id=='03':
  scarf(.005,-.014,1.398,'c64a4b',.211)
  for a in [-1,1]:
   plate([(a*.094,-.178,1.393),(a*.203,-.154,1.385),(a*.220,-.155,1.317),(a*.156,-.194,1.334)],'80aab8')
   stroke([(a*.095,-.184,1.390),(a*.154,-.205,1.343),(a*.216,-.163,1.318)],.005,'d3b58c')
   for j in range(3):ink_disc('d7ac6a',(a*.128,-.205+.014*j,1.245-.074*j),.009)
 elif id=='04':
  collar(.145,.108,1.312,1.47,'a44b66')
  scarf(-.002,-.02,1.376,'442e47',-.18)
  for a in [-1,1]:
   plate([(a*.123,.139,.964),(a*.162,.092,.926),(a*.194,.121,.607),(a*.095,.175,.508)],'b84a67',.009)
  # Glossy dark pickguard and bridge create an actual guitar, not a pink slab.
  x=-.134; y=-.246; z=.937
  plate([(x-.09,y,z-.016),(x-.061,y,z+.047),(x-.015,y,z+.057),(x+.064,y,z+.061),(x+.031,y,z-.009),(x-.049,y,z-.067)],'51445c',.008)
  for j in [0,1]:
   box((x-.015+j*.042,y-.01,z-.001+j*.033),(.050,.012,.019),'f1dfb0',(0,-.72,0))
  for j in range(4):
   u=j/3;p=(.262+u*.049,-.240,1.318+u*.053);q=(p[0]+.026,-.24,p[2]-.012)
   tube(p,q,.007,.007,SILVER,6);ell(q,(.010,.009,.008),CREAM,7)
  for off in (-.006,.006):link((x-.075+off,y-.022,z-.057),(.290+off,-.258,1.345),.0025,SILVER)
 elif id=='11':
  # Double tipped polo and worn wrap contrast with the dark braces.
  for a in [-1,1]:
   plate([(a*.015,-.145,1.375),(a*.074,-.12,1.412),(a*.123,-.118,1.377),(a*.080,-.162,1.310)],'ded4b0')
   stroke([(a*.082,-.164,1.318),(a*.116,-.132,1.368)],.005,'475967')
   box((a*.098,-.155,1.015),(.032,.016,.055),'e2bea1')
   box((a*.098,-.166,1.016),(.019,.009,.033),INK)
  ribbon([(0,-.132,1.376),(0,-.170,1.326),(0,-.178,1.255)], [.010,.012,.011],'cab58d')
 elif id=='12':
  # Peaked flat cap with cloth crown darts: instantly different from close crops.
  locate('Neck','Flat cap and soft peak')
  plate([(-.132,-.108,1.709),(-.098,-.21,1.682),(.02,-.224,1.676),(.139,-.175,1.685),(.148,-.091,1.708)],'4f5544',.013)
  for a in [-1,1]:
   stroke([(.016,.003,1.808),(a*.071,-.07,1.78),(a*.085,-.129,1.713)],.005,'a69f79')
  locate('Chest','Canvas sling')
  ribbon([(-.117,-.109,1.362),(-.055,-.171,1.269),(.07,-.174,1.108),(.171,-.111,.966)],[.023,.024,.026,.026],'855649')
  box((.185,-.033,.912),(.158,.154,.166),'74473c',(0,-.16,-.10))
  box((.190,-.117,.941),(.167,.027,.095),'a77559',(0,-.16,-.10))
  box((.194,-.133,.921),(.026,.015,.036),GOLD)
 elif id=='13':
  scarf(-.01,-.017,1.408,'ba756a',-.229)
  collar(.190,.159,1.316,1.407,'c6b49d')
  for a in [-1,1]:
   ribbon([(a*.219,-.141,1.291),(a*.185,-.185,1.259),(a*.11,-.217,1.251)], [.010,.010,.008],'678293')
   ribbon([(a*.213,-.121,1.101),(a*.147,-.177,1.056)], [.012,.012],'c0a28f')
  ell((-.155,-.199,1.277),(.027,.009,.029),'ba8160',9)
 elif id=='14':
  # Broad maintenance apron and shoulder reinforcement; original speaker stays playable.
  for a in [-1,1]:
   plate([(a*.09,-.126,1.369),(a*.179,-.096,1.388),(a*.217,-.078,1.321),(a*.152,-.157,1.298)],'b68652')
  for a in [-1,1]:
   tube((a*.12,-.133,1.270),(a*.143,-.146,1.179),.009,.008,'dccbab',7)
  stroke([(.137,-.187,1.017),(.283,-.145,.980),(.313,-.131,.843),(.317,-.019,.770),(.277,-.061,.735),(.215,-.123,.801)],.010,INK)
  for j in range(5):link((.13,-.215,.812+j*.015),(.249,-.215,.812+j*.015),.0033,'a98966')
 locate('Chest','Painted back emblem');back_patch()
def face_planes():
 locate('Neck','Facial planes and profile')
 cx=-.018 if id in ('04','12') else 0.; z=1.575
 # Broken eyebrow, cheek plane, Cupid's bow and asymmetric lip. Different profiles.
 specs={'01':(.041,.020,.012,'c58a68','9d5b51'),'02':(.031,.012,.016,'985b52','a25866'),'03':(.048,.023,.014,'aa7158','814f46'),'04':(.032,.012,.019,'ca927c','8f5264'),'11':(.049,.019,.013,'b77b58','8b5546'),'12':(.034,.013,.011,'7c503e','6e4840'),'13':(.048,.021,.014,'b88a78','90645e'),'14':(.039,.017,.012,'8a5543','754b44')}
 width,prof,lip,hue,mouth=specs[id]
 for a in [-1,1]:
  plate([(cx+a*.074,-.149,z+.017),(cx+a*.107,-.123,z+.022),(cx+a*.102,-.133,z+.002),(cx+a*.069,-.148,z-.012)],hue,.004)
  ell((cx+a*width*.51,-.178,z-.015),(width*.42,.015,prof*.72),skin,8)
 if id=='13':
  for a in [-1,1]:plate([(cx+a*.019,-.173,z-.037),(cx+a*.049,-.159,z-.036),(cx+a*.067,-.145,z-.058),(cx+a*.021,-.173,z-.05)],'6c5754',.006)
 else:
  plate([(cx-.030,-.16,z-.054),(cx-.01,-.169,z-.056),(cx+.009,-.169,z-.054),(cx+.032,-.159,z-.051),(cx+.008,-.169,z-.056-lip),(cx-.015,-.166,z-.057-lip)],mouth,.005)
 if id=='02':
  for a in [-1,1]:
   link((cx+a*.083,-.147,z+.041),(cx+a*.099,-.139,z+.055),.0055,'503448')
 elif id=='01':
  for j in [0,1]:link((cx+.052+j*.018,-.148+j*.007,z+.081),(cx+.054+j*.019,-.15+j*.008,z+.096),.005,SILVER)
 elif id=='03':
  for j in range(7):
   x=(j-3)*.025
   tube((cx+x,-.139+abs(x)*.20,z-.06),(cx+x*.87,-.123+abs(x)*.28,z-.125+.028*abs(j-3)),(.024,.022),(.014,.011),'6b4b43' if j%2 else '64453c',7)
def boot_style(s,ankle,leg,knee,pel):
 suf='L' if s==-1 else 'R';locate('Foot'+suf,'Stitched footwear '+suf)
 x,y=ankle.x,ankle.y
 # Foot length, vamp / tongue, mudguard, eyelets and individual crossed laces.
 toe={'01':'785656','02':'9174a9','03':'bcaa94','04':'624052','11':'a56553','12':'78664f','13':'b25d58','14':'8a7764'}[id]
 plate([(x-.069,y-.162,.093),(x-.052,y-.219,.080),(x+.046,y-.222,.081),(x+.068,y-.161,.100),(x+.046,y-.151,.114),(x-.05,y-.151,.112)],toe)
 for a in [-1,1]:stroke([(x+a*.080,y-.178,.080),(x+a*.087,y-.119,.109),(x+a*.074,y-.047,.166),(x+a*.075,y,.217)],.004,'bca685')
 for j in range(4):
  ya=y-.137+j*.015; z=.119+j*.022
  for a in [-1,1]:
   ell((x+a*.039,ya,z),(.008,.007,.008),SILVER,6)
   link((x+a*.037,ya-.004,z),(x-a*.038,ya+.012,z+.020),.0048,'ae9d86')
 loc=knee.lerp(ankle,.67);loc2=knee.lerp(ankle,.82)
 locate('Shin'+suf,'Canvas turn-up '+suf)
 if id in ('11','12','14','03'):
  col={'11':'98aeb1','12':'b0ac91','14':'dbbf93','03':'69778d'}[id]
  r=.116 if id in ('03','14') else .083
  tube(loc,loc2,(r,r),(r*.95,r*.95),col,12)
  tube(loc2,loc2+V((0,0,-.012)),(r*.96,r*.96),(r*.95,r*.95),'586270',12)
 # Fold wedges follow the contour of the shin: alternating compression at the
 # knee and the outer ankle instead of a rigid pipe of uniform thickness.
 fabric_hi={'01':'595263','02':'3f8b88','03':'606b80','04':'534051','11':'628293','12':'979888','13':'68606c','14':'c0aa89'}[id]
 fabric_lo={'01':'3e3b49','02':'297171','03':'454d63','04':'382e40','11':'4e677d','12':'798176','13':'4d4855','14':'a9977d'}[id]
 radius=(.102 if id in ('03','13','14','02') else .073)
 for j,(along,height) in enumerate([(.18,.038),(.50,.029),(.64,.022)]):
  q=knee.lerp(ankle,along); r=radius*(1.08-.30*along); sc=-s if j==0 else s
  def fold(X,Y,Z):return (q.x+sc*X*r,q.y+Y*r,q.z+Z)
  corners=[fold(-.59,-.80,.004),fold(.15,-1.00,-.004),fold(.83,-.42,height),fold(.33,-.84,.009)]
  plate(corners,fabric_hi if j!=1 else fabric_lo,.004)
 locate(leg,'Denim knee, thigh and seam '+suf)
 if (id in ('01','04','14') and s==1) or (id in ('02','03','13') and s==-1):
  c={'01':'885358','02':'7c5292','03':'7b7773','04':'965272','13':'686272','14':'9d805e'}[id];k=knee.lerp(pel,.23);yy=k.y-(.109 if id in ('02','03','13','14') else .088)
  plate([(k.x-.053,yy,k.z-.039),(k.x+.039,yy-.006,k.z-.052),(k.x+.055,yy,k.z+.038),(k.x-.035,yy,k.z+.060)],c)
  for j in range(3):link((k.x-.033+j*.025,yy-.01,k.z+.043),(k.x-.026+j*.025,yy-.01,k.z+.053),.0035,'d7ba91')
def cuff_style(a,sh,el,wr,ar):
 suf='L' if a<0 else 'R';locate('Arm'+suf,'Rolled sleeves and textile folds')
 if id in ('01','03','11','14'):
  start=.13 if id in ('01','03') else .48
  w=ar*1.115
  tube(sh.lerp(el,start),sh.lerp(el,start+.12),w,w*.99,{'01':'564857','03':'7198aa','11':'dfcdaa','14':'7fa894'}[id],12)
  if id in ('03','11'):tube(sh.lerp(el,start+.075),sh.lerp(el,start+.10),w*1.009,w*1.01,('9c5650' if id=='03' else '536676'),12)
 if id=='13':
  for f in [.23,.40,.60]:
   q=sh.lerp(el,f);tube(q,q.lerp(el,.095),(.113-f*.014,.120-f*.018),(.116-f*.015,.122-f*.015),'425b70',12)
 if id=='02':
  q=sh.lerp(el,.47);tube(q,q.lerp(el,.10),ar*.99,ar*.99,'56a6a1',11)
 if id=='11':
  locate('Fore'+suf,'Cloth hand wraps')
  for j in range(4):
   f=.48+j*.098;tube(el.lerp(wr,f),el.lerp(wr,f+.042),ar*(.765-.10*j),ar*(.755-.10*j),'d69b65' if j%2==0 else 'c97e55',10)

