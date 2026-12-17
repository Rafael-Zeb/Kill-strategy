extends SceneTree
# Dispatch real Godot event classes at HUD hit boxes, with a frozen battle clock.
var g
var failures=0
var checks=0
func _initialize():
	run.call_deferred()

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL  ",label)
	else: print("OK  ",label)

func redraw():
	g.queue_redraw()
	await process_frame
	if DisplayServer.get_name()!="headless": await RenderingServer.frame_post_draw
	await process_frame

func hit(a):
	for item in g.buttons:
		if item[1]==a: return item[0].get_center()
	check(false,"Missing "+a+" in "+str(g.buttons.map(func(it):return it[1]))+" mode "+g.mode+" tool "+g.tool)
	return Vector2(-1,-1)

func mouse(p,pressed,b=1,shift=false,twice=false):
	var e=InputEventMouseButton.new()
	e.position=p
	e.button_index=b
	e.pressed=pressed
	e.shift_pressed=shift
	e.double_click=twice
	g._input(e)

func hover(p):
	var e=InputEventMouseMotion.new()
	e.position=p
	g._input(e)

func click(p,b=1,twice=false):
	mouse(p,true,b,false,twice)
	mouse(p,false,b)

func drag(p,q,shift=false):
	mouse(p,true,1,shift)
	hover(p.lerp(q,0.5))
	hover(q)
	mouse(q,false)

func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	g._input(e)

func finger(p,on):
	var e=InputEventScreenTouch.new()
	e.position=p
	e.pressed=on
	g._input(e)

func swipe(p):
	var e=InputEventScreenDrag.new()
	e.position=p
	g._input(e)

func button(a):
	await redraw()
	click(hit(a))

func run():
	g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	# Physical mouse/keyboard events must not interleave with the simulated device.
	g.set_process_input(false)
	await redraw()
	click(hit("play"))
	g.set_process(false)
	g.sensitivity=g.DEFAULTS.duplicate()
	g.pointer=Vector2(-1,-1)
	await redraw()
	var s=g.s
	var w=g.world
	var t=s.teams[0]
	var old_time=s.time
	s.time=24.0
	w.sync(s,0.0,0.01)
	var x0=w.train.position.x
	w.sync(s,0.0,0.06)
	check(is_equal_approx(w.train.position.x-x0,0.3),"Train interpolates inside a tick")
	s.time+=0.1
	w.sync(s,0.0,0.01)
	check(is_equal_approx(w.train.position.x-x0,0.6),"Train crosses tick without jumping")
	s.time=old_time
	w.sync(s,0.0)
	check(g.TOP+g.BOTTOM==174 and g.selected[0]==t.hq,"HUD heights and initial HQ")
	for i in g.buttons:
		check(i[0].size.y>=44 and i[0].size.x>=44,"Target >=44 "+i[1])
	await button("train0")
	check(t.hq.jobs.size()==1 and t.cash==80,"Hire worker from HQ")
	await button("cancel_%d"%t.hq.jobs[0].id)
	check(t.cash==130 and t.hq.jobs.is_empty(),"Cancel active job")
	await button("worker")
	await button("cash")
	check(g.selected[0].order=="gather" and s.all[g.selected[0].target].k==0,"Assign cash")
	await button("scrap")
	check(g.selected[0].order=="gather" and s.all[g.selected[0].target].k==1,"Assign scrap")
	await button("base")
	var idle=s.units(0,0)[0]
	idle.p=Vector2(20,50)
	s.reset(idle,"idle")
	await button("build")
	check(g.selected==[idle],"Global build picks idle worker first")
	await button("site4")
	var lot=Vector2(24,64)
	hover(w.project(t.hq.p))
	check(w.preview.visible and g.site_reason!="","Blocked lot ghost")
	click(w.project(t.hq.p))
	check(t.cash==130 and g.tool=="place","No charge on invalid site")
	hover(w.project(lot))
	check(g.cell==lot and g.site_reason=="","Free lot ghost")
	drag(Vector2(400,340),Vector2(520,360))
	check(t.cash==130 and g.tool=="place","Drag during placement cannot buy")
	key(KEY_ESCAPE)
	check(not w.preview.visible and not g.tool,"Cancel ghost")
	await button("site4")
	g.center_on(g.R.BASE[0])
	click(w.project(lot))
	var b=s.building(0,4,false)
	check(b and b.built==0 and t.cash==70 and t.scrap==20,"Click to construct")
	t.cash=10000
	t.scrap=10000
	b.built=1
	b.hp=b.maxhp
	var second=s.house(0,4,Vector2(32,64),true)
	await redraw()
	click(w.project(b.p,1.2))
	check(g.selected==[b],"Pick specific barracks")
	await button("train3")
	check(b.jobs.is_empty(),"Locked class")
	await redraw()
	var train=hit("train1")
	finger(train,true)
	g.ui_time+=0.6
	await redraw()
	check(g.tips.has(g.held),"Long press info")
	finger(train,false)
	check(b.jobs.is_empty(),"Release after info does not recruit")
	await button("train1")
	await button("train2")
	await button("train1")
	var ids=b.jobs.map(func(j): return j.id)
	check(ids.size()==3 and t.cash==9865,"Queued three portraits")
	await button("cancel_%d"%ids[1])
	check(t.cash==9920 and b.jobs.map(func(j):return j.id)==[ids[0],ids[2]],"Exact middle refund")
	s.cancel(b,ids[1])
	check(t.cash==9920 and b.jobs.size()==2,"Stale order cannot cancel another")
	await button("rally")
	await button("lane0")
	click(w.project(second.p,1.2))
	await button("train2")
	await button("rally")
	await button("lane2")
	check(second.jobs.size()==1 and b.jobs.size()==2 and b.lane==0 and second.lane==2,"Separate queues and rally points")
	await button("upgrade")
	await redraw()
	check(g.tool=="upgrade" and second.jobs.size()==1 and g.effect(second).contains("−20%"),"Upgrade preview before spending")
	await button("up0")
	w.sync(s,0)
	check(w.views[second.id].shell.material_override==w.scaffolding,"Upgrade darkens only the active building")
	check(second.jobs.size()==1 and second.upgrade.type=="up" and t.cash==9805,"Pay once for selected building")
	for i in 302: s.production(second)
	w.sync(s,0)
	check(w.views[second.id].shell.material_override==w.masonry,"Restore normal material")
	s.raise_level(t.hq)
	check(second.level==2 and b.level==1,"Independent building levels")
	for k in [0,1,2,3,5,6]:
		var h=t.hq if not k else s.house(0,k,Vector2(17,10+k*4),true)
		g.choose([h])
		await button("upgrade")
		await redraw()
		check(g.tool=="upgrade" and g.effect(h)!="","Upgrade detail "+str(k))
		await button("up0")
		check(h.jobs.is_empty() and h.upgrade.type=="up","Queue upgrade "+str(k))
		if h.upgrade: await button("cancel_%d"%h.upgrade.id)
		check(not h.upgrade,"Cancel upgrade independently")
		if k==5:
			await button("tech1")
			check(h.jobs[0].type=="tech","Workshop research")
	var u=s.recruit(t.hq,1)
	var v=s.recruit(t.hq,1)
	var z=s.recruit(t.hq,3)
	u.p=Vector2(28,41)
	v.p=Vector2(30,41)
	z.p=Vector2(32,41)
	var enemy=s.recruit(s.teams[1].hq,2)
	enemy.p=Vector2(29,37)
	s.refresh_sight()
	w.sync(s,0)
	g.center_on(Vector2(30,41))
	await redraw()
	var p=w.project(u.p,0.88)
	click(p)
	check(g.selected==[u],"Left click selects unit")
	click(p,1,true)
	check(g.selected==[u,v],"Double click visible class")
	for height in [23,29,36,41,48,54,70]:
		g.center_on(Vector2(30,height))
		var from=Vector2(450,360)
		var dest=from+Vector2(137,82)
		var anchor=w.ground(from)
		drag(from,dest)
		check(w.project(anchor).distance_to(dest)<0.2,"Anchored pan z=%d error=%.4f"%[height,w.project(anchor).distance_to(dest)])
		var stopped=w.center
		g._process(0.01)
		check(w.center==stopped and g.selected==[u,v] and u.order=="idle","No inertia, selection loss or order")
	g.center_on(Vector2(30,41))
	var middle=g.size/2
	var pan=InputEventPanGesture.new()
	pan.position=middle
	pan.delta=Vector2(5,-2)
	var pivot=w.ground(middle)
	g._input(pan)
	check(w.project(pivot).distance_to(middle-pan.delta*3)<0.2,"Trackpad half sensitivity")
	g.center_on(Vector2(30,41))
	var left=p-Vector2(30,70)
	var right=w.project(z.p)+Vector2(30,70)
	drag(left,right,true)
	check(g.selected.size()==3,"Shift box")
	await button("pace")
	check(not g.together and u.pace==u.speed,"Individual speeds")
	await button("pace")
	check(g.together and u.pace==z.speed,"Group pace")
	click(w.project(enemy.p,0.88),2)
	check(u.order=="attack" and u.target==enemy.id,"Right click attack")
	click(w.project(Vector2(30,47)),2)
	check(u.order=="move","Right click move")
	await button("move")
	click(w.project(Vector2(30,46)))
	check(u.order=="move" and u.dest==Vector2(30,46),"Move command")
	await button("attack")
	click(w.project(enemy.p,0.88))
	check(u.order=="attack","Attack command")
	await button("stop")
	check(u.order=="idle","Stop command")
	await redraw()
	hover(hit("lane1"))
	await redraw()
	await redraw()
	check(g.preview_lane==1 and not g.route_cells.is_empty() and g.route_cells.size()>10,"Route preview")
	var open_cells=true
	for q in g.route_cells:
		if s.grid.is_point_solid(Vector2i(q)): open_cells=false
	check(open_cells,"Route respects terrain and buildings")
	click(hit("lane1"))
	check(u.order=="advance" and u.station==1,"Route command")
	await button("zone0")
	check(g.selected.all(func(unit):return unit.order=="occupy" and unit.station==0),"Top strip occupies a district")
	var saved=w.center
	var zoom=g.zoom_target
	key(KEY_R)
	await redraw()
	check(g.reporting and g.director.subject>0 and w.center!=saved,"Reporter picks own subject")
	key(KEY_ESCAPE)
	check(not g.reporting and g.zoom_target==zoom and w.center==saved,"Esc restores the view")
	await button("report")
	await redraw()
	finger(middle,true)
	finger(middle,false)
	check(not g.reporting and w.center==saved and g.selected.size()==3 and u.order=="occupy","Tap exits without giving an order")
	g.choose([])
	await button("zone2")
	check(w.center==g.R.DISTRICTS[2] and u.station==0,"Navigate to a flag without issuing orders")
	g.center_on(saved)
	var spare=[]
	for i in 4: spare.append(s.recruit(t.hq,2))
	await button("army")
	await button("next")
	await redraw()
	check(g.roster_page==1,"Roster pages")
	await button("unit_%d"%spare[3].id)
	check(g.selected==[spare[3]],"Individual roster portrait")
	g.choose([])
	await redraw()
	check(g.action_at(Vector2(710,g.size.y-18))=="","Compact idle HUD")
	finger(left,true)
	g.ui_time+=0.5
	swipe(right)
	finger(right,false)
	check(g.selected.size()==3,"Touch box")
	finger(p,true)
	finger(p,false)
	finger(p,true)
	finger(p,false)
	check(g.selected==[u,v],"Double tap class")
	click(middle,5)
	check(g.zoom_target>20 and w.distance_frame==20,"Smooth wheel zoom")
	var pinch=InputEventMagnifyGesture.new()
	pinch.factor=1.5
	g._input(pinch)
	check(g.zoom_target<20,"Trackpad pinch")
	g.act("view")
	w.street_yaw=PI/2
	var origin=w.center
	Input.action_press("ui_up")
	g._process(0.05)
	Input.action_release("ui_up")
	check(w.center.distance_to(origin+Vector2(-0.3,0))<0.001 and g.follow_id==0,"Street arrow follows view and releases tracking")
	g.act("view")
	key(KEY_SPACE)
	check(g.paused,"Space pauses")
	key(KEY_SPACE)
	await button("settings")
	await redraw()
	check(g.sliders.size()==3,"Three sensitivity sliders")
	for i in 3:
		g.adjust=i
		g.set_slider(g.sliders[i].end)
		check(is_equal_approx(g.sensitivity[i],2),"Sensitivity "+str(i))
	g.adjust=-1
	g.sensitivity=g.DEFAULTS.duplicate()
	key(KEY_ESCAPE)
	check(not g.paused,"Esc closes settings")
	g.sound.silence(true)
	g.sound.stop()
	await create_timer(0.15).timeout
	print("CHECKS ",checks," FAILURES ",failures)
	quit(failures)
