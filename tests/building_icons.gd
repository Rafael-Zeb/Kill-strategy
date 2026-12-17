# Bake an atlas directly from the meshes and materials used in battle.
extends SceneTree
const World=preload("res://game/world.gd")
const Battle=preload("res://game/battle.gd")
const TILE=192

func _initialize():
	bake.call_deferred()

func bake():
	var w=World.new()
	root.add_child(w)
	w.setup(Battle.new())
	var vp=SubViewport.new()
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size=Vector2i(TILE*8,TILE*2)
	vp.transparent_bg=true
	vp.msaa_3d=Viewport.MSAA_4X
	root.add_child(vp)
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=2
	cam.position.z=5
	cam.environment=w.camera.environment.duplicate()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.fog_enabled=false
	cam.environment.ambient_light_energy=1.65
	vp.add_child(cam)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-32,-26,0)
	sun.light_energy=2.1
	sun.light_color=Color("fff0c8")
	vp.add_child(sun)
	for side in 2:
		for k in World.R.BUILD.size():
			var view=w.make({"kind":"house","id":8*side+k,"k":k,"level":1,"side":side,"team":1})
			var model=view.root
			model.reparent(vp,false)
			model.rotation_degrees=Vector3(23,-29,0)
			var bounds=view.shell.get_aabb()
			if k==6: bounds=bounds.expand(Vector3(0,5.95,0))
			var box=model.transform*bounds
			var scale_factor=0.98/maxf(box.size.x,box.size.y)
			model.scale=Vector3.ONE*scale_factor
			model.position=Vector3(k-3.5,0.5-side,0)-box.get_center()*scale_factor
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	var pic=vp.get_texture().get_image()
	print(pic.save_png("res://assets/blocks.png"))
	quit()
