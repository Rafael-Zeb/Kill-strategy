extends "res://tests/controls.gd"
# Eight actual imported fighter scenes exercised through the production world and camera.
func run():
	g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process_input(false)
	g.set_process(false)
	var total_triangles=0
	var old_surfaces=0
	var draw_surfaces=0
	var stamp={}
	for side in 2:
		g.faction=side
		g.match_seed=12014
		g.start_match()
		var s=g.s
		var w=g.world
		var team=s.teams[0]
		var crew=[]
		s.brains[1].level=-1
		var pc=Vector2(30,g.R.FRONT[0]-3)
		for k in range(1,5):
			var u=s.recruit(team.hq,k)
			u.p=pc+Vector2((k-2.5)*1.25,0.2*sin(k))
			u.angle=0.15 if k%2 else -0.15
			crew.append(u)
		s.refresh_sight()
		g.center_on(pc)
		w.zoom=17
		w.distance_frame=w.zoom
		w.camera_update()
		w.sync(s,.5)
		for u in crew:
			var v=w.views[u.id]
			var key=str(side)+str(u.k)
			check(v.has("rig") and v.rig.get_bone_count()==9,key+": rig")
			var geo=v.model.find_children("*","MeshInstance3D",true,false)
			check(geo.size()==1 and geo[0].mesh.get_surface_count()==1 and geo[0].skin!=null,key+": one skinned draw surface")
			var ar=geo[0].mesh.surface_get_arrays(0)
			var ntri=ar[Mesh.ARRAY_INDEX].size()/3
			total_triangles+=ntri
			draw_surfaces+=1
			old_surfaces+=5
			print("UNIT ",key," tris=",ntri," presented=",v.root.visible," skin binds=",geo[0].skin.get_bind_count())
			var rests={}
			for joint in ["LegL","LegR","ShinL","ShinR","ArmL","ArmR","ForeL","ForeR"]:
				var index=v.rig.find_bone(joint)
				check(index>=0,key+" joint "+joint)
				rests[joint]=v.rig.get_bone_pose_rotation(index)
			var moving={}
			# One complete stride; record motion in both knees on opposite halves of the cycle.
			for i in 12:
				u.walk+=.18
				u.moving=true
				w.animate(v,u,s,.16)
				for joint in rests:
					var d=rests[joint].angle_to(v.rig.get_bone_pose_rotation(v.rig.find_bone(joint)))
					if d>.02: moving[joint]=true
			check(moving.size()==8,key+" independent gait on all eight pivots")
			u.moving=false
			u.strike=s.time
			u.hits=2
			w.animate(v,u,s,.4)
			var elbow=v.rig.get_bone_pose_rotation(v.rig.find_bone("ForeL"))
			check(elbow.is_finite() and v.model.scale.is_finite(),key+" attack pose")
			check(w.camera.is_position_in_frustum(w.xyz(u.p,1)),key+" visible in ordinary game camera")
		s.raise_level(team.hq)
		team.cash=500
		s.hire_captain(0)
		w.sync(s,.5)
		var cap=w.views[team.captain.id]
		check(cap.has("insignia") and not cap.has("rig") and cap.limbs.size()==4,"Leader preserved")
		check(not w.views[s.units(0,0)[0].id].has("rig"),"Worker preserved")
		if "--dump-geometry" in OS.get_cmdline_user_args():
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.build/assault"))
			for shot in ["game","street"]:
				if shot=="street":
					w.zoom=7.6
					w.distance_frame=w.zoom
					w.street_yaw=.19
					w.camera_update()
					w.sync(s,.1)
				var live=w.find_children("*","MeshInstance3D",true,false).filter(func(m):return m.mesh and m.is_visible_in_tree())
				load("res://tests/geometry.gd").new().capture(g,live,"res://.build/assault/cast%d_%s"%[side,shot])
	print("Eight units: ",total_triangles," triangles in highest LOD; surfaces ",old_surfaces," => ",draw_surfaces)
	g.sound.silence(true);g.sound.stop()
	await create_timer(.55).timeout
	print("CHECKS ",checks," FAILURES ",failures)
	quit(mini(255,failures))
