"""Pose-space choreography. Blender and glTF keep the same editable 24 fps actions.
Kinematics use sole-plant targets per step, then solve actual thigh/shin lengths.
All rotations are radians in model-space before conversion to the local bind axes.
"""
from mathutils import Quaternion,Euler
def author_actions(rig):
 T=rig.pose.bones
 scales={'01':(1.02,.215,.12,1),'02':(.93,.22,.15,-1),'03':(.86,.185,.09,-1),'04':(1.08,.223,.107,-1),'11':(.96,.208,.13,-1),'12':(1.05,.22,.125,1),'13':(.83,.177,.081,1),'14':(.98,.218,.10,-1)}
 energy,stride,rise,lead=scales[id]
 rest={b.name:b.matrix_local.to_quaternion() for b in rig.data.bones}
 p={b.name:b.head_local.copy() for b in rig.data.bones}
 parent={b.name:(b.parent.name if b.parent else '') for b in rig.data.bones}
 def relpose(n,desired):
  rel=world[parent[n]].inverted()@desired if parent[n] else desired
  T[n].rotation_quaternion=rest[n].inverted()@rel@rest[n]
  world[n]=desired.normalized()
 def rot(n,x=0,y=0,z=0,relative=True):
  q=Euler((x,y,z),'XYZ').to_quaternion()
  if relative and parent[n]:q=q@world[parent[n]]
  relpose(n,q)
 def rot2(v):return math.atan2(v.z,v.y)
 def leg(s,step,alt,roll,off,kick,braced):
  suf='L' if s==-1 else 'R';I,J,K='Leg'+suf,'Shin'+suf,'Foot'+suf
  h,k,an=p[I],p[J],p[K];r1=k-h;r2=an-k
  origin=p['Trunk'];hp=origin+world['Trunk']@(h-origin)+off
  target=an+V((s*braced,step,alt))
  # Triangle in the sagittal plane; knee flex points forward (-Y).
  vec=target-hp
  a=math.hypot(r1.y,r1.z);b=math.hypot(r2.y,r2.z);d=max(abs(a-b)+.001,min(a+b-.001, math.hypot(vec.y,vec.z)))
  phi=rot2(vec)
  theta=phi-math.acos(max(-1,min(1,(a*a+d*d-b*b)/(2*a*d))))
  kz=a*sin(theta); ky=a*cos(theta)
  theta2=math.atan2(d*sin(phi)-kz,d*cos(phi)-ky)
  lateral=max(-.19,min(.19,(hp.x-target.x)*1.28))
  relpose(I,Euler((theta-rot2(r1),lateral,s*kick*.035),'XYZ').to_quaternion())
  relpose(J,Euler((theta2-rot2(r2),lateral*.65,0),'XYZ').to_quaternion())
  rot(K,roll,0,-s*.015,False)
 def each(action,fr,t,total):
  nonlocal world
  world={}
  ph=t*2*pi; thr=sin(ph); cs=cos(ph); half=sin(ph*2); cyc=0; step=0; alt=0
  wind=strike=recover=hit=cheer=0.; sx=sy=sz=0.; cx=cy=cz=nx=ny=nz=0.
  # Posed keys are art-directed by beat (not a single sinusoid shared by every unit).
  def sample(keys,num):
   if num<=keys[0][0]:return keys[0][1]
   for (a,l),(b,r) in zip(keys,keys[1:]):
    if num<=b:
     u=(num-a)/(b-a);return l+(r-l)*u*u*(3-2*u)
   return keys[-1][1]
  if action=='Stride':
   cyc=1.;sz=-.020-.031*(1-cos(2*ph+.5))*.5; sx=-.026*thr;sy=.011*cs
   cx=-.056+energy*.015*half;cy=.043*thr;cz=.112*thr; nx=.035; nz=-.065*thr
  elif action in ('Accent','Answer'):
   wind=sample([(0,0),(.26,.78),(.42,1),(.57,0),(.76,0),(1,0)],t)
   strike=sample([(0,0),(.39,0),(.57,1),(.67,.91),(.79,.36),(1,0)],t)
   recover=sample([(0,0),(.58,0),(.72,.72),(.84,1),(1,0)],t)
   if action=='Answer' and id in ('01','11','13'):sgn=-lead
   else:sgn=lead
   sx=sgn*(.035*wind-.052*strike-.018*recover)
   sy=.031*wind-.058*strike-.011*recover;sz=-.05*wind+.009*strike-.023*recover
   cx=.09*wind-.21*strike-.035*recover;cy=sgn*(-.10*wind+.125*strike)
   cz=sgn*(-.36*wind+.44*strike+.13*recover);nx=-cx*.45;nz=-cz*.51
   if id=='04':cz*=.47;sy*=.5
   if id=='13':sz*=1.43;cx*=1.13
   if action=='Answer' and id in ('02','03','04','12','14'):
    # Same prop hand, different line of action: switch the shoulder plane and
    # carry momentum lower on the follow-through instead of mirroring the prop.
    cz+=lead*(.19*wind-.28*strike);cy-=lead*.13*strike;sz-=.028*wind

  elif action=='Reel':
   hit=sample([(0,0),(.15,.77),(.34,1),(.62,.39),(.84,.10),(1,0)],t)
   sx=lead*.05*hit;sy=.075*hit;sz=-.07*hit;cx=.27*hit;cy=-lead*.18*hit;cz=.18*lead*hit;nx=.14*hit
  elif action=='Salute':
   cheer=sample([(0,0),(.16,-.14),(.44,1),(.67,.89),(.85,.25),(1,0)],t)
   sz=.028*cheer;cx=.14*cheer;cz=.17*lead*cheer;nx=.11*cheer
  else:
   sx=.007*thr;sz=.006*cs;cx=.023*thr;cy=.015*cs
   nz=(.025 if id in ('03','13') else .065)*sin(ph-.32);nx=.018*cs
  off=V((sx,sy,sz))*scale
  T['Trunk'].location=rest['Trunk'].inverted()@off
  rot('Trunk',cx*.31,cy*.51,-cz*.48)
  rot('Chest',cx,cy,cz);rot('Neck',nx,ny,nz)
  for s in [-1,1]:
   suf='L' if s<0 else 'R';phi=(t+(.5 if s==1 else 0))%1
   step=alt=roll=0
   if cyc:
    if phi<.58:
     u=phi/.58;step=stride*(-1+2*u);roll=.13*max(0,(u-.74)/.26)-.06*max(0,1-u/.23)
    else:
     u=(phi-.58)/.42;step=stride*cos(pi*u);alt=rise*sin(pi*u)**1.25;roll=.14*cos(pi*u)-.24*sin(pi*u)
   leg(s,step*scale,alt*scale,roll,off,0,0)
   # Follow through hand and wrist separately. Profiles are asymmetric and reflected
   # only for the unarmed jabs (guitar and board must remain in their actual hands).
   swing=sin(phi*2*pi+.33)
   ax=.25*energy*swing*cyc;ay=.038*s*cyc;az=s*.043*cyc
   fx=-.13*max(0,-swing)*cyc;fy=0;fz=0;wx=.07*sin(phi*2*pi-.55)*cyc;wy=wz=0
   if action=='Idle':
    ax=.034*thr*(.65 if s<0 else 1);az=s*.023*cs;fx=-.040*cos(ph-.46)
   aSign=(-lead if action=='Answer' and id in ('01','11','13') else lead)
   primary=s==aSign
   if id=='01':
    ax+=((.51*wind-1.04*strike-.24*recover) if primary else -.20*wind-.32*strike)
    az+=(-s*.24*wind+s*.31*strike) if primary else -.04*s*strike
    fx+=(-.44*wind+.75*strike) if primary else -.16*strike
   elif id=='11':
    ax+=(.62*wind-.84*strike) if primary else -.23*wind-.18*strike
    ay+=(s*.15*wind-s*.26*strike) if primary else .03*strike
    fx+=(-.59*wind+1.12*strike+.31*recover) if primary else -.16*strike
    wx+=-.13*strike
   elif id in ('02','12'):
    if s==1:
     ax+=(-1.02 if id=='12' else -.52)*wind-.56*strike+.15*recover
     az+=s*(-.55*wind+.44*strike+.24*recover);ay+=.24*wind-.40*strike
     fx+=-.65*wind+.55*strike;wx+=.43*wind-.49*strike+.16*recover
    else:ax+=.38*wind-.57*strike;az-=.29*wind
   elif id=='03':
    if s==-1:ax+=.36*wind-.73*strike;az+=.25*wind-.36*strike;fx+=-.40*wind+.46*strike
    else:ax+=-.57*wind-.34*strike;az+=.3*strike;fx+=-.2*wind
   elif id=='13':
    ax+=(-.91*wind-.83*strike)*(.97 if primary else .60);az+=s*(-.34*wind+.42*strike);fx+=-.47*wind+.53*strike+.2*recover
   elif id=='04':
    ax*=.27;az*=.20;fx*=.23
    if s<0:ax+=-.18*wind+.19*strike;az+=.33*wind-.48*strike+.13*recover;fx+=-.4*wind+.52*strike;wx+=-.36*wind+.55*strike
    else:az+=-.11*wind+.12*strike;fx+=-.08*wind+.10*strike
   elif id=='14':
    if s<0:ax+=-.53*wind-.78*strike;az+=.43*wind-.64*strike;fx+=-.65*wind+.39*strike
    else:ax*=.49;fx+=-.10*wind+.16*strike
   if action=='Answer':
    if id in ('02','12') and s>0:
     ay+=.44*wind-.49*strike;ax+=.27*wind+.13*strike;az-=.38*strike;wx+=.33*recover
    elif id=='03' and s<0:
     ax+=.43*wind-.25*strike;az+=.42*wind-.47*strike;fy-=.30*strike
    elif id=='04' and s<0:
     az-=.56*wind-.75*strike;fx+=.30*wind-.70*strike;wx+=.53*wind-.62*strike
    elif id=='14' and s<0:
     ax+=.45*wind+.15*strike;az-=.57*wind-.38*strike
   ax+=-.30*hit-(1.48 if s==lead else .45)*cheer;az+=s*(.27*hit+.33*cheer);fx-=.22*hit+.19*cheer
   rot('Arm'+suf,ax,ay,az);rot('Fore'+suf,fx,fy,fz);rot('Hand'+suf,wx,wy,wz)
  for bone in rig.pose.bones:
   bone.keyframe_insert('rotation_quaternion',frame=fr,group=bone.name)
  T['Trunk'].keyframe_insert('location',frame=fr,group='Trunk')
 rig.animation_data_create()
 for name,total,steps in [('Idle',48,12),('Stride',24,24),('Accent',24,24),('Answer',24,24),('Reel',16,16),('Salute',30,15)]:
  act=bpy.data.actions.new(name);act.use_fake_user=True;rig.animation_data.action=act;world={}
  for j in range(steps+1):
   fr=1+round(j*total/steps);each(name,fr,(fr-1)/total,total)
  # Canonicalize antipodal quaternion keys to keep the interpolation on the short arc.
  for group in act.groups:
   channels=[c for c in group.channels if c.data_path.endswith('rotation_quaternion')]
   if len(channels)!=4:continue
   channels.sort(key=lambda c:c.array_index);prev=None
   for pts in zip(*[c.keyframe_points for c in channels]):
    vals=[k.co.y for k in pts]
    if prev and sum(a*b for a,b in zip(prev,vals))<0:
     vals=[-v for v in vals]
     for k,val in zip(pts,vals):k.co.y=val
    for k in pts:k.interpolation='LINEAR'
    prev=vals
  # Same-named NLA tracks become stable glTF clips, one action per track.
  rig.animation_data.action=None;tr=rig.animation_data.nla_tracks.new();tr.name=name
  tr.strips.new(name,1,act);tr.mute=True
 for b in T:b.matrix_basis=Matrix.Identity(4)
 bpy.context.scene.render.fps=24
 rig['Motion library']='Idle, Stride, Accent, Answer, Reel, Salute (24 fps, bone-level keyframes).'

