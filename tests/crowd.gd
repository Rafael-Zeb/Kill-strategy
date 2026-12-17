extends "res://tests/controls.gd"
# Run without --headless for real Godot viewport PNGs. In headless mode the
# same scenarios still exercise HUD hit boxes, cameras and live mesh states.
const OUT="res://.build/assault/"

func tap(action):
	await redraw()
	var p=hit(action)
	finger(p,true)
	finger(p,false)

func take(label):
	await redraw()
	var w=g.world
	var live=w.find_children("*","MeshInstance3D",true,false).filter(func(m):return m.mesh and m.is_visible_in_tree())
	print("SHOT ",label," live meshes=",live.size()," time=",g.s.time," camera=",w.camera.position," subject=",g.director.subject)
	check(live.size()>20,"Battle content in "+label)
	if DisplayServer.get_name()!="headless":
		var frame=root.get_texture().get_image()
		check(frame and frame.save_png(OUT+label+".png")==OK,"Save viewport "+label)
	if "--dump-geometry" in OS.get_cmdline_user_args():
		load("res://tests/geometry.gd").new().capture(g,live,OUT+label)

func advance(n):
	for i in n:
		g._process(0.10001)
		for tween in get_processed_tweens():
			if tween.is_valid(): tween.custom_step(0.10)
		if g.s.winner>=0: break

func stage(side):
	g.faction=side
	g.match_seed=72011
	g.start_match()
	g.set_process(false)
	var s=g.s
	var w=g.world
	var t=s.teams[0]
	var enemy=s.teams[1].hq
	s.brains[1].level=-1
	s.raise_level(t.hq)
	s.raise_level(enemy)
	s.raise_level(enemy)
	t.cash=500
	await tap("captain")
	var u=t.captain
	check(u and t.cash==500-g.R.CAPTAIN_PRICE,"One tap to hire")
	var crowd=[u]
	for i in 10: crowd.append(s.recruit(t.hq,1+i%4))
	for i in crowd.size():
		var v=crowd[i]
		v.p=Vector2(29+i%3,24+int(i/3)*1.02)
		if not i: v.p=Vector2(30,25.4)
		v.angle=PI
		s.reset(v,"hold")
	s.refresh_sight()
	g.choose(crowd)
	g.center_on(Vector2(30,22))
	w.sync(s,1.0)
	await redraw()
	var pan=InputEventPanGesture.new()
	pan.delta=Vector2(2,3)
	var before=w.center
	g._input(pan)
	check(before!=w.center,"Trackpad pans in a crowd")
	g.center_on(Vector2(30,22))
	var q=w.project(Vector2(30,22),1)
	check(g.over_board(q),"Wall in board hit area")
	check(not g.pick(q),"Offscreen home worker cannot intercept a gate pick")
	click(q,MOUSE_BUTTON_RIGHT)
	check(crowd.all(func(v):return v.order=="attack" and v.target<0),"Mouse attacks intact gate")
	for v in crowd: s.reset(v,"hold")
	finger(q,true)
	finger(q,false)
	check(crowd.all(func(v):return v.order=="attack" and v.target<0),"Touch attacks intact gate")
	await tap("captain")
	advance(5)
	check(t.calls==1 and u.buff>s.time,"One tap ability")
	check(w.views[u.id].has("insignia") and w.views[u.id].aura.visible,"Leader silhouette and activated group")
	check(crowd.filter(func(v):return w.views[v.id].aura.visible).size()==g.R.SQUAD_LIMIT,"Exactly five allies highlighted")
	var name="echo" if side==0 else "bastion"
	if s.condition==1:
		var bank=s.all.values().filter(func(node):return node.kind=="node" and node.k==0 and node.p.x==32 and node.p.y<g.R.MID).front()
		var behind=w.xyz(bank.p,1.9)-w.camera.basis.z*1.5
		check(w.bank_height(bank,[behind])<0.25 and s.grid.is_point_solid(Vector2i(bank.p)),"Bank cuts away without opening collision")
	await take(name+"_overview")
	g.act("report")
	w.sync(s,0)
	await redraw()
	check(g.reporting and g.director.subject==u.id and g.R.CALLS[side] in g.broadcast_title,"Reporter follows activated leader")
	if side==0:
		var tower=s.teams[1].tower
		var obstruction=w.xyz(tower.p,2.4)-w.focus
		# A roof behind the focus or away from its sight line may remain visible.
		var would_cover=obstruction.dot(w.camera.basis.z)>0 and absf(obstruction.dot(w.camera.basis.x))<tower.r+0.65
		check(not would_cover or not w.views[tower.id].root.visible,"No roof between camera and gate")
	await take(name+"_reporter")
	g.act("report")
	var pinch=InputEventMagnifyGesture.new()
	pinch.factor=3.0
	g._input(pinch)
	w.distance_frame=w.zoom
	w.street_yaw=0.36
	g.center_on(Vector2(30,23.5))
	w.sync(s,0)
	check(g.zoom_target<9,"Trackpad street camera")
	await take(name+"_street")
	g.act("view")
	w.distance_frame=w.zoom
	g.center_on(Vector2(30,22))
	advance(17)
	var gate=s.forts[1].edges[30]
	check(gate.hp<gate.maxhp,"Assault reaches closed gate")
	await take(name+"_cracks")
	for i in 120:
		if gate.hp<=0: break
		advance(1)
	check(gate.hp<=0 and s.breaches and s.turning,"Gate breached by a real assault")
	advance(15)
	await take(name+"_breach")
	var cross=crowd.filter(func(v):return s.all.has(v.id) and v.p.y<21.5)
	check(cross.size()>0,"Fighters through opening")
	var z=s.zones[1]
	z.contested=true
	z.owner=1
	z.claim=0
	z.ticks=40
	z.progress=40.0/150
	check(g.district_status(1).ends_with("Снять флаг  11 с"),"Contested phase and time remain visible")
	z.owner=-1
	check(g.district_status(1).ends_with("Захват  11 с"),"Neutral phase and time remain visible")
	var snap=s.turning.duplicate()
	for i in 700:
		if s.winner>=0: break
		s.step()
		s.events.clear()
	g._process(0.01)
	check(g.mode=="end" and s.winner==0 and s.turning[0]>=snap[0],"Measured result event")
	var seed_value=g.match_seed
	var condition=g.condition
	await tap("play")
	check(g.mode=="battle" and g.match_seed==seed_value and g.condition==condition,"Revenge keeps seed and rules")
	g.s.winner=1
	g.s.victory="hq"
	g._process(0)
	await tap("remix")
	check(g.mode=="battle" and g.condition==(condition+1)%3,"Remix switches conditions")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process_input(false)
	g.set_process(false)
	g.sensitivity=g.DEFAULTS.duplicate()
	await tap("map_choice1")
	check(g.condition==1,"Touch map choice")
	for side in 2: await stage(side)
	g.sound.silence(true)
	g.sound.stop()
	await create_timer(0.55).timeout
	print("CHECKS ",checks," FAILURES ",failures)
	quit(mini(255,failures))
