"""Rebuild the archived segmented cast into .build/legacy-crew (never overwrite the live eight fighters)."""
import bpy, math, os
from mathutils import Vector, Matrix
from math import sin, cos, pi
ARCHIVE=os.path.abspath(".build/legacy-crew")
os.makedirs(ARCHIVE,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
mat=bpy.data.materials.new('Street ink')
mat.use_nodes=True
nodes=mat.node_tree.nodes
bs=nodes.get('Principled BSDF')
col=nodes.new('ShaderNodeVertexColor')
col.layer_name='Ink'
mat.node_tree.links.new(col.outputs['Color'],bs.inputs['Base Color'])
bs.inputs['Roughness'].default_value=.82

def color(h):
    return [((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in [0,2,4]]+[1.]

def start():
    global vertices,faces,colors,mapping
    vertices,faces,colors,mapping=[],[],[],{}

def solid(x,y,z,w,d,h,c,sides=4,top=1,tilt=0,roll=0):
    base=len(vertices)
    rot=Matrix.Rotation(tilt,3,'Y') @ Matrix.Rotation(roll,3,'X')
    for j in [0,1]:
        for i in range(sides):
            a=2*pi*(i+.5)/sides
            scale=(top if j else 1)/cos(pi/sides)
            vertices.append(rot@Vector((scale*w*.5*cos(a),scale*d*.5*sin(a),h*(j-.5)))+Vector((x,y,z)))
            colors.append(color(c))
    faces.append([base+i for i in reversed(range(sides))])
    faces.append([base+sides+i for i in range(sides)])
    for i in range(sides):
        n=(i+1)%sides
        faces.append([base+i,base+n,base+n+sides,base+i+sides])

def profile(rings,c,tile=-1,back=-1):
    """Sculpt twelve-sided rings with front/back patches and separate unwrapped seams."""
    base=len(vertices)
    for j,(z,x,y,w,d) in enumerate(rings):
        for i in range(12):
            a=pi*(i-2)/6
            vertices.append(Vector((x+w*sin(a)*.5,y-d*cos(a)*.5,z)))
            inked=color(c)
            for k in range(3): inked[k]*=(.66+.34*j/(len(rings)-1))
            colors.append(inked)
        if not j: continue
        def v(level): return (rings[level][0]-rings[0][0])/(rings[-1][0]-rings[0][0])
        for i in range(12):
            l=base+(j-1)*12
            a=l+i
            b=l+(i+1)%12
            patch=tile if i<4 else (back if 6<=i<10 else -1)
            if patch>=0:
                u=(i if i<4 else i-6)/4
                mapping[len(faces)]=(patch,[(u,v(j-1)),(u+.25,v(j-1)),(u+.25,v(j)),(u,v(j))])
            faces.append([a,b,b+12,a+12])
    faces.append([base+i for i in reversed(range(12))])
    faces.append([len(vertices)-12+i for i in range(12)])

def finish(name,offset):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([v-Vector(offset) for v in vertices],[],faces)
    mesh.update()
    attr=mesh.color_attributes.new(name='Ink',type='BYTE_COLOR',domain='POINT')
    for i,c in enumerate(colors): attr.data[i].color=c
    uv=mesh.uv_layers.new(name="Wardrobe")
    for point in uv.data:
        point.uv=(0,0)
    for poly in mesh.polygons:
        if poly.index in mapping:
            tile,points=mapping[poly.index]
            for li,(u,v) in zip(poly.loop_indices,points):
                uv.data[li].uv=((tile%4+.018+u*.964)/4,1-(tile//4+.018+(1-v)*.964)/4)
    mesh.materials.append(mat)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.location=offset
    obj.select_set(True)

ink='191828'; steel='8d96a0'; white='fff4cc'; gold='ffd32e'
for side in range(2):
 for k in range(5):
    bpy.ops.object.select_all(action='DESELECT')
    face=[3,0,2,1,3][k]
    skin=['cc864f','ebaf80','9c5130','cf8756'][face]
    accent=['bd39f4','f55e19'][side]
    shade=['652995','983221'][side]
    w=[.46,.5,.44,.735,.55][k]
    start()
    # Broad shoulders, folded lapels and a high cinched waist.
    profile([(.65,0,0,w*.71,.28),(.75,0,0,w*.83,.33),(.99,0,-.013,w,.38),
             (1.14,0,-.03,w*1.14,.36),(1.205,0,-.036,w*.76,.29)],shade,4+4*side+(k+1)%4,14 if side else 15)
    solid(0,-.029,1.235,.255,.24,.21,skin,8)
    solid(0,-.03,1.201,.43,.38,.085,ink,8,1.06)
    solid(0,0,.68,w*.85,.336,.064,ink,8)
    solid(0,-.18,.68,.095,.03,.067,steel,4)
    # Separate chin and temples keep the painted eyes off the silhouette.
    profile([(1.247,0,-.129,.163,.269),(1.312,0,-.102,.326,.353),
             (1.451,0,-.072,.409,.436),(1.557,0,-.058,.427,.43),
             (1.636,0,-.044,.399,.399)],skin,face)
    profile([(1.63,0,-.044,.399,.399),(1.696,0,-.032,.295,.316),
             (1.723,0,-.036,.14,.167)],skin if side else ink)
    for a in [-1,1]:
        solid(.209*a,-.048,1.433,.062,.106,.129,skin,7,.93,roll=-.25)
        solid(.215*a,-.071,1.374,.041,.045,.06,gold if not side else steel,7)
        solid(.203*a,-.072,1.027,.058,.17,.27,accent,6,.83,tilt=a*.16)
    if k==0:
        profile([(1.57,0,-.031,.54,.56),(1.667,0,-.025,.503,.513),
                 (1.753,0,-.02,.37,.402),(1.77,0,-.02,.17,.23)],gold)
        solid(0,-.101,1.581,.565,.699,.038,'f6a31c',10)
        solid(0,-.06,1.743,.074,.369,.09,white,6,.77)
        solid(0,.204,.91,.411,.167,.41,accent,8,.95)
    elif not side:
        for i in range(-3,4):
            a=i*.285
            length=[0,.47,.36,.25,.395][k]*(1-.055*abs(i))
            y=-.046+.32*sin(a)
            z=1.48+(.178+length*.39)*cos(a)
            solid(0,y,z,.135,.134,length,accent,5,.052,tilt=.105*cos(i),roll=-a)
            solid(.057,y,z-.013,.054,.072,length*.86,'ed60e9',4,.13,roll=-a)
    elif k==1:
        solid(0,-.01,1.232,.52,.45,.11,shade,8,1.11)
    if k==2:
        solid(0,.25,.949,.317,.237,.62,accent,8,.98)
        solid(0,.25,1.242,.288,.217,.078,steel,8)
    if k==3:
        solid(0,-.07,1.26,.462,.488,.144,ink,8,1)
        for i in range(-2,3): solid(.052*i,-.313,1.26,.026,.015,.083,steel,5)
    if k==4:
        for a in [-1,1]:
            solid(a*.23,-.047,1.444,.118,.218,.221,accent,8)
            solid(a*.28,-.056,1.453,.049,.156,.162,ink,8)
            solid(a*.227,.277,1.078,.412,.322,.873,ink)
            for z in [.87,1.28]:
                solid(a*.227,.46,z,.318,.318,.067,accent,10,roll=pi/2)
                solid(a*.227,.5,z,.197,.197,.05,ink,10,roll=pi/2)
    finish('Body',(0,0,0))
    for a,label in [(-1,'L'),(1,'R')]:
        start()
        x=.124*a
        profile([(.171,x*1.5,0,.184,.198),(.313,x*1.35,-.021,.209,.238),
                 (.401,x*1.3,-.05,.212,.244),(.566,x*1.12,-.01,.259,.297),
                 (.682,x*.94,0,.245,.29)],'3c3942',12,12)
        foot=x*1.52
        profile([(.044,foot,-.071,.241,.414),(.139,foot,-.079,.226,.398),
                 (.211,foot,-.024,.217,.263),(.312,foot,-.017,.204,.241)],ink,13)
        solid(foot,-.079,.044,.246,.419,.072,'241f23',8)
        solid(foot,-.025,.29,.221,.246,.048,shade,8)
        finish('Leg'+label,(x,0,.672))
        start()
        x=a*(w*.48+.063)
        width=.315 if k==3 else .20
        profile([(.869,x*1.13,-.014,width*.84,.209),(1.043,x*1.099,-.005,width*1.16,.27),
                 (1.129,x,-.016,width*1.2,.283),(1.194,x*.936,-.02,width*.915,.203)],
                 accent,14 if not side else -1)
        solid(x*1.08,-.013,1.066,width*1.2,.29,.071,accent,8)
        for j in range(3):
            solid(x*1.05+a*.057,j*.066-.079,1.203,.053,.054,.095,steel,5,.3)
        profile([(.676,x*1.21,-.19,width*.78,.16),(.835,x*1.17,-.084,width,.195),
                 (.94,x*1.13,-.014,width*.94,.201)],skin if k!=3 else ink)
        solid(x*1.21,-.171,.709,width*.93,.198,.111,ink,8,roll=-.36)
        solid(x*1.22,-.212,.612,width,.207,.19,skin,8,.9,roll=-.18)
        solid(x*1.22,-.255,.628,width*1.03,.169,.108,ink,8)
        solid(x*1.22-.092*a,-.23,.636,.074,.095,.104,skin,7)
        if k==3:
            solid(x*1.19,-.177,.703,.337,.326,.343,ink,8,1.05)
            solid(x*1.19,-.323,.711,.289,.096,.194,steel,6)
            solid(x*1.19,-.189,.789,.354,.342,.071,accent,8)
        if k==2 and a==1:
            solid(x,-.351,.727,.133,.141,.327,gold,8)
            solid(x,-.358,.919,.077,.081,.061,ink)
        if k==4 and a==-1:
            solid(x,-.371,.836,.24,.24,.412,accent,8,1.71,roll=1.35)
        finish('Arm'+label,(x,0,1.137))
    bpy.ops.export_scene.gltf(filepath=os.path.join(ARCHIVE,f'crew{side}{k}.glb'),export_format='GLB',use_selection=True,export_yup=True)
    for obj in bpy.context.selected_objects:
        obj.location+=Vector((2*k,3*side,0))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ARCHIVE,'Crew.blend'))
