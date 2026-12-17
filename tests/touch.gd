extends SceneTree
var g
var failures=0
func _initialize():
	run.call_deferred()

func check(ok,note):
	if ok: print("OK   ",note)
	else:
		failures+=1
		printerr("FAIL ",note)

func touch(p,pressed,index=0):
	var e=InputEventScreenTouch.new()
	e.position=p
	e.pressed=pressed
	e.index=index
	g._input(e)

func drag(p,index=0):
	var e=InputEventScreenDrag.new()
	e.index=index
	e.position=p
	g._input(e)

func tap(p):
	touch(p,true)
	touch(p,false)

func btn(a):
	await process_frame
	await process_frame
	for b in g.buttons:
		if b[1]==a:
			tap(b[0].get_center())
			return
	check(false,"Missing UI action "+a)

func run():
	g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	await btn("f1")
	await btn("d2")
	await btn("play")
	check(g.mode=="battle" and g.faction==1 and g.difficulty==2,"Faction & difficulty")
	await btn("build")
	await btn("site4")
	tap(g.world.project(Vector2(24,64)))
	var s=g.s
	var b=s.building(0,4,false)
	check(b!=null and s.teams[0].cash==70 and s.teams[0].scrap==20,"Touch placement & cost")
	for i in 480: s.step()
	check(b.built==1 and b.hp<=b.maxhp and s.teams[0].earned[0]>0 and s.teams[0].earned[1]>0,"Gather & complete")
	await btn("train1")
	await btn("train2")
	await btn("cancel_%d"%b.jobs[1].id)
	check(b.jobs.size()==1,"Training & refund")
	await btn("rally")
	await btn("lane1")
	check(b.lane==1,"Reinforcements")
	for i in 135: s.step()
	await btn("army")
	check(g.selected.size()==1 and g.selected[0].k==1,"Select army")
	await btn("patrol")
	tap(g.world.project(Vector2(29,67)))
	check(g.selected[0].order=="patrol","Patrol")
	await btn("hold")
	check(g.selected[0].order=="hold","Hold")
	await btn("retreat")
	check(g.selected[0].order=="retreat","Retreat")
	await btn("lane0")
	check(g.selected[0].route.has(g.R.BASE[1]) and g.selected[0].route.size()>=4,"Flank")
	await btn("view")
	check(g.follow_id==g.selected[0].id and g.zoom_target<9,"Street follow")
	await process_frame
	await process_frame
	touch(Vector2(400,350),true)
	drag(Vector2(600,350))
	touch(Vector2(600,350),false)
	check(g.world.street_yaw<0,"Street orbit")
	await btn("view")
	check(g.follow_id==0 and g.zoom_target==20,"Return to overview")
	g.center_on(Vector2(30,70))
	g.world.distance_frame=20
	g.world.camera_update()
	for z in [24.0,32.0,45.0,52.0]:
		var aim=Vector2(30,z)
		g.center_on(aim)
		check(g.world.ground(g.world.project(aim)).distance_to(aim)<0.02,"Hill picking "+str(z))
	g.center_on(Vector2(30,70))
	var p=Vector2(470,350)
	touch(p,true)
	drag(p+Vector2(60,0))
	touch(p,false)
	check(g.world.center!=Vector2(30,70),"Pan")
	touch(p,true)
	touch(p+Vector2(80,0),true,1)
	drag(p+Vector2(170,0),1)
	touch(p,false)
	touch(p,false,1)
	check(g.world.zoom<20,"Pinch")
	await btn("map")
	check(g.world.center.distance_to(Vector2(30,41))<1,"Minimap")
	await btn("base")
	await btn("pause")
	check(g.paused,"Pause")
	await btn("pause")
	s.damage(s.teams[1].hq,10000,s.teams[0].hq)
	await btn("play")
	check(g.mode=="battle" and g.s.winner==-1,"Victory & rematch")
	for e in g.s.all.values():
		if e.kind=="node" and e.k==0: g.s.all.erase(e.id)
	for team in g.s.teams: team.cash=0
	g.s.tick=99
	g.s.step()
	check(g.s.winner==2,"Economy exhausted")
	await btn("play")
	check(g.mode=="battle" and g.s.winner==-1 and g.s.teams[0].cash==130,"Draw & rematch")
	g.s.damage(g.s.teams[0].hq,10000,g.s.teams[1].hq)
	await btn("menu")
	check(g.mode=="menu","Defeat & exit")
	g.sound.silence(true)
	await create_timer(0.15).timeout
	quit(failures)
