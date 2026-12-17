"""Render transparent model busts for the existing two-by-five selection atlas."""
import bpy, math
from pathlib import Path
from mathutils import Vector
from math import radians
root=Path.cwd()
for p in sorted((root/'tools'/'characters').glob('*.blend')):
 bpy.ops.wm.open_mainfile(filepath=str(p))
 scene=bpy.context.scene
 def obj(n,data,loc):
  ob=bpy.data.objects.new(n,data);bpy.context.collection.objects.link(ob);ob.location=loc;return ob
 def face(ob,pt):ob.rotation_euler=(Vector(pt)-ob.location).to_track_quat('-Z','Y').to_euler()
 bounds=[bpy.data.objects['Illustration'].matrix_world@v.co for v in bpy.data.objects['Illustration'].data.vertices]
 z=max(v.z for v in bounds);tag=p.name[:2];cx=sum(v.x for v in bounds if v.z>z-.20)/len([v for v in bounds if v.z>z-.20]);pt=(cx,-.04,z-.348)
 cam=obj('Bust proof',bpy.data.cameras.new('lens'),(cx+(.41 if tag in ['01','03','11','14'] else -.38),-4.1,z+.20));face(cam,pt);cam.data.type='ORTHO';cam.data.ortho_scale=.81;scene.camera=cam
 scene.world=bpy.data.worlds.new('Studio');scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.51,.59,.65,1);scene.world.node_tree.nodes.get('Background').inputs[1].default_value=.68
 for i,(loc,energy,size) in enumerate([((-2.5,-4,5),430,3),((2.3,-1.7,3.8),175,3),((.3,1.9,4.7),280,2)]):
  light=bpy.data.lights.new('Softbox'+str(i),'AREA');light.energy=energy;light.shape='DISK';light.size=size;ob=obj(light.name,light,loc);face(ob,pt)
 scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=6;scene.cycles.use_denoising=False;scene.render.film_transparent=True
 scene.view_settings.view_transform='Standard';scene.render.resolution_x=416;scene.render.resolution_y=416;scene.render.resolution_percentage=100
 scene.render.image_settings.file_format='PNG';scene.render.image_settings.color_mode='RGBA';scene.render.filepath=str(root/'.build'/('face-'+tag+'.png'));bpy.ops.render.render(write_still=True)
