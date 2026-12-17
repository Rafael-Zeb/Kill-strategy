"""Render the real editable rigs in their authored actions, CPU only. Optional PERF_SIDE=0|1|motion."""
import os,math,bpy
from pathlib import Path
from mathutils import Vector
P=Path.cwd(); B=P/'.build';B.mkdir(exist_ok=True)
boards={'0':[('01','Accent',.40),('02','Accent',.34),('03','Accent',.64),('04','Accent',.30)],
        '1':[('11','Answer',.60),('12','Accent',.39),('13','Accent',.40),('14','Accent',.64)],
        'motion':[('11','Accent',f) for f in (.0,.40,.57,.86)],
        'motion2':[('04','Accent',f) for f in (.0,.40,.57,.86)]}
name=os.environ.get('PERF_SIDE','0');rows=boards[name];is_punk=name in ('0','motion2')
bpy.ops.wm.read_factory_settings(use_empty=True)
for j,(tag,clip,u) in enumerate(rows):
 p=next((P/'tools/characters').glob(tag+'*.blend'))
 with bpy.data.libraries.load(str(p)) as (src,dst):dst.objects=src.objects[:]
 for ob in dst.objects:
  if ob:bpy.context.collection.objects.link(ob)
 rig=next(o for o in dst.objects if o and o.type=='ARMATURE')
 act=next(t.strips[0].action for t in rig.animation_data.nla_tracks if t.name.startswith(clip))
 for t in rig.animation_data.nla_tracks:t.mute=True
 # Freeze an actual presentation keyframe, not an independently re-posed mockup.
 rig.animation_data.action=act;scene=bpy.context.scene
 scene.frame_set(round(1+u*(act.frame_range[1]-act.frame_range[0])));bpy.context.view_layer.update()
 snapshot={pb.name:pb.matrix_basis.copy() for pb in rig.pose.bones}
 rig.animation_data_clear()
 for bn,m in snapshot.items():rig.pose.bones[bn].matrix_basis=m
 rig.location=(1.34*(j-1.5),0,0)
 rig.rotation_euler.z=math.radians((-15,8,-8,9)[j] if name in ('0','1') else -18)
 # Ground the posed sole on the stage, including asymmetric contact poses.
 bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
 mesh=next(o for o in dst.objects if o and o.type=='MESH').evaluated_get(dg)
 rig.location.z-=min((mesh.matrix_world@v.co).z for v in mesh.data.vertices)+.028
def obj(n,data,loc):
 o=bpy.data.objects.new(n,data);bpy.context.collection.objects.link(o);o.location=loc;return o
def face(o,pt):o.rotation_euler=(Vector(pt)-o.location).to_track_quat('-Z','Y').to_euler()
scene=bpy.context.scene
cam=obj('Performance lens',bpy.data.cameras.new('Frame'),(0,-8.7,2.71));face(cam,(0,0,.96))
cam.data.type='ORTHO';cam.data.ortho_scale=5.37;scene.camera=cam
scene.world=bpy.data.worlds.new('Bounce');scene.world.use_nodes=True
bg=scene.world.node_tree.nodes.get('Background');bg.inputs[0].default_value=(.39,.43,.52,1);bg.inputs[1].default_value=.43
for i,(pos,power,size,c) in enumerate([((-3.3,-5.,5.9),510,3.5,(1,.94,.87)),((2.4,-3,3),230,3.3,(.84,.91,1)),((1.5,2.2,4),650,2.8,(1,.80,.72) if not is_punk else (.93,.68,.87))]):
 l=bpy.data.lights.new('Light'+str(i),'AREA');l.energy=power;l.color=c;l.shape='DISK';l.size=size;o=obj(l.name,l,pos);face(o,(0,0,1.))
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.03));floor=bpy.context.object;mat=bpy.data.materials.new('Backdrop');mat.diffuse_color=(.15,.20,.23,1) if not is_punk else (.19,.16,.23,1);floor.data.materials.append(mat)
scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=14;scene.cycles.use_denoising=False
scene.view_settings.view_transform='AgX';scene.render.resolution_x=1440;scene.render.resolution_y=650;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.filepath=str(B/('cast-'+name+'.png'))
bpy.ops.render.render(write_still=True)

