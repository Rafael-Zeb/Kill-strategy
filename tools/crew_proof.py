"""Render modelling proofs from editable fighter blends using Cycles CPU, not concept art."""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
from math import radians
root=Path.cwd()
for side in ('0','1'):
 bpy.ops.wm.read_factory_settings(use_empty=True)
 for j,p in enumerate(sorted((root/'tools'/'characters').glob(side+'*.blend'))):
  with bpy.data.libraries.load(str(p),link=False) as (src,dst):
   dst.objects=src.objects[:]
  for ob in dst.objects:
   if ob:bpy.context.collection.objects.link(ob)
  rig=next(ob for ob in dst.objects if ob and ob.type=='ARMATURE')
  rig.location=(1.34*(j-1.5),0,0);rig.rotation_euler.z=radians(-12)
 scene=bpy.context.scene
 def obj(n,data,loc):
  ob=bpy.data.objects.new(n,data);bpy.context.collection.objects.link(ob);ob.location=loc;return ob
 def face(ob,pt):ob.rotation_euler=(Vector(pt)-ob.location).to_track_quat('-Z','Y').to_euler()
 cam=obj('Orthographic proof',bpy.data.cameras.new('lens'),(0,-7.7,2.52));face(cam,(0,0,.98));cam.data.type='ORTHO';cam.data.ortho_scale=5.28;scene.camera=cam
 scene.world=bpy.data.worlds.new('Paper');scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.51,.59,.65,1);scene.world.node_tree.nodes.get('Background').inputs[1].default_value=.61
 for i,(pt,power,size) in enumerate([((-2.5,-4,5),390,4),((3,-2,3.5),190,3),((.3,2,4.7),280,3)]):
  light=bpy.data.lights.new('Softbox'+str(i),'AREA');light.energy=power;light.shape='DISK';light.size=size;ob=obj(light.name,light,pt);face(ob,(0,0,1))
 bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,.012));floor=bpy.context.object
 mat=bpy.data.materials.new('Paper floor');mat.diffuse_color=(.31,.39,.42,1);floor.data.materials.append(mat)
 scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=12;scene.cycles.use_denoising=False
 scene.view_settings.view_transform='Standard';scene.render.resolution_x=1440;scene.render.resolution_y=635;scene.render.resolution_percentage=100
 scene.render.image_settings.file_format='PNG';scene.render.filepath=str(root/'.build'/('cast-'+side+'.png'));bpy.ops.render.render(write_still=True)
