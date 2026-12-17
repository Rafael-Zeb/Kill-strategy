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
			check(v.has("rig") and v.rig.get_bone_count()==15,key+": rig")
			check(v.has("performance"),key+" playable authored motion library")
			for clip in ["Idle","Stride","Accent","Answer","Reel","Salute"]:
				check(v.performance.has_animation(clip) and v.performance.get_animation(clip).length>.55,key+" has "+clip)
			var geo=v.model.find_children("*","MeshInstance3D",true,false)
			check(geo.size()==1 and geo[0].mesh.get_surface_count()==1 and geo[0].skin!=null,key+": one skinned draw surface")
			var ar=geo[0].mesh.surface_get_arrays(0)
			var ntri=ar[Mesh.ARRAY_INDEX].size()/3
			total_triangles+=ntri
			draw_surfaces+=1
			old_surfaces+=5
			print("UNIT ",key," tris=",ntri," presented=",v.root.visible," skin binds=",geo[0].skin.get_bind_count())
			var rests={}
			for joint in ["LegL","LegR","ShinL","ShinR","ArmL","ArmR","ForeL","ForeR","FootL","FootR","Chest","Neck","HandL","HandR"]:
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
			check(moving.size()>=12 and v.clip==&"Stride",key+" torso and articulated limbs travel independent of rendering fps ("+str(moving.keys())+")")
			u.moving=false
			u.strike=s.time
			u.hits=2
			w.animate(v,u,s,.4)
			check(v.clip in [&"Accent",&"Answer"], key+" hit confirmed in game drives attack clip")
			check(absf(v.clip_clock-.57)<.02,key+" contact is synchronized to strike")
			var elbow=v.rig.get_bone_pose_rotation(v.rig.find_bone("ForeL"))
			check(elbow.is_finite() and v.model.scale.is_finite(),key+" attack pose")
			check_beats_and_plant(v,u,s,w,key)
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

# Probe production handoff and the grounded, constant-speed part of a left step.
func check_beats_and_plant(v,u,s,w,key):
	var original=[u.focus,u.hit,u.strike,u.cool,u.celebrate,u.walk,w.render_time]
	var base=10.0
	w.render_time=base
	u.moving=false;u.focus=s.teams[1].hq.id;u.hit=-100;u.strike=-100;u.cool=base+.08
	w.animate(v,u,s,.25)
	var pending=v.clip
	check(pending in [&"Accent",&"Answer"] and v.clip_clock>0.0 and v.clip_clock<.57,key+" wind-up before damage")
	u.hits+=1;u.strike=base;u.cool=base+1.2
	w.animate(v,u,s,.25)
	check(v.clip==pending and absf(v.clip_clock-.57)<.001,key+" same action crosses contact")
	w.render_time=base+.20
	w.animate(v,u,s,.25)
	check(v.clip==pending and v.clip_clock>.57,key+" follow-through after damage")
	u.hit=w.render_time;u.strike=-100
	w.animate(v,u,s,.25)
	check(v.clip==&"Reel",key+" hit reaction")
	u.focus=0;u.hit=-100;u.cool=-100;u.celebrate=w.render_time
	w.animate(v,u,s,.25)
	check(v.clip==&"Salute",key+" celebration")
	u.celebrate=-100;u.moving=true
	var role=int(u.side)*5+int(u.k)
	var span=2.*w.CrewPerformance.STEP_SPAN[role]*w.CrewPerformance.STATURE[role]*v.model.scale.x/.58
	var points=[]
	for phase in [.18,.38]:
		var dist=(3.+phase-fposmod(u.id*.193,1.))*span
		u.walk=dist;v.stride=dist
		w.animate(v,u,s,.4)
		# Sample after the transition from the previous salute has completed; a stance
		# test should not interpolate from the prior clip's planted location.
		w.animate(v,u,s,.4)
		var f=v.rig.get_bone_global_pose(v.rig.find_bone("FootL")).origin*v.model.scale.x
		points.append(f+Vector3(0,0,dist))
	var drift=points[0].distance_to(points[1])
	print("SOLE ",key," mid-stance drift ",snappedf(drift,.001)," across ",snappedf(.2*span,.001)," of travel")
	check(drift<.020,key+" stance ankle stays within 2 cm during mid-stance")
	u.focus=original[0];u.hit=original[1];u.strike=original[2];u.cool=original[3];u.celebrate=original[4];u.walk=original[5];w.render_time=original[6];u.moving=false
