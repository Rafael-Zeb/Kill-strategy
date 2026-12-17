extends "res://tests/controls.gd"
# Production scene: real HUD reassignment, paid upgrades, scene visibility,
# and alignment of a roof effect with the tip of the visible mesh.
const Rules=preload("res://game/rules.gd")

func test_roof():
	var s=g.s
	var w=g.world
	var h=s.teams[0].hq
	var intruder=s.recruit(s.teams[1].hq,3)
	intruder.p=h.p+Vector2(-4,-3)
	s.reset(intruder,"hold")
	s.refresh_sight()
	g.center_on(h.p)
	w.sync(s,0.2)
	var hp=intruder.hp
	check(not w.views[h.id].has("lookout"),"HQ I has no spotter mesh")
	# No ranged garrison is present; a completed command, not an imagined click.
	s.teams[0].cash=2000
	s.teams[0].scrap=2000
	check(s.enqueue(h,"up"),"Paid I→II upgrade")
	for i in 299:
		s.step()
		s.events.clear()
	w.sync(s,0.1)
	check(h.level==1 and intruder.hp==hp and h.strike<0 and not w.views[h.id].has("lookout"),"No fire during all 29.9 seconds of HQ I upgrade")
	s.step()
	check(h.level==2,"Completed at 30 seconds")
	for i in 5: s.step()
	w.sync(s,0.2)
	var v=w.views[h.id]
	check(v.has("lookout") and v.lookout.is_visible_in_tree() and v.lookout.mesh.get_surface_count()==1,"A visible single-surface HQ II spotter")
	check(w.camera.is_position_in_frustum(v.lookout.global_position+Vector3.UP),"Roof spotter in normal game camera")
	var rays=s.events.filter(func(event): return event[0]=="ray" and event.size()>5)
	check(rays.size()==1 and intruder.hp<hp,"HQ II damages intruder and emits one traced attack")
	if rays:
		var ray=rays[0]
		check(ray.size()==7 and ray[6]==h.p,"Effect fog test uses the visible building, not its offset muzzle")
		var on_mesh=v.lookout.to_global(Rules.LOOKOUT_TIP)
		check(w.xyz(ray[1],ray[5]).distance_to(on_mesh)<0.001,"Actual effect starts exactly at the visible spotter")
	s.events.clear()
	check(s.enqueue(h,"up"),"Paid II→III upgrade")
	for i in 20: s.step()
	w.sync(s,0.2)
	check(v.lookout.is_visible_in_tree() and s.events.any(func(ev):return ev[0]=="ray"),"HQ II spotter remains staffed and active while III is in progress")
	for i in 480: s.step()
	w.sync(s,0.2)
	var tower=s.teams[0].tower
	check(h.level==3 and w.views[h.id].has("lookout") and tower!=null,"III keeps the HQ guard and the separate tower")
	if tower:
		check(w.views[tower.id].lookout.is_visible_in_tree() and w.views[tower.id].lookout.get_parent()==w.views[tower.id].root,"Independent tier-III tower is physically staffed")
		tower.built=0.75
		w.sync(s,0.1)
		tower.cool=-1
		hp=intruder.hp
		s.fire(tower,intruder)
		check(intruder.hp==hp and not w.views[tower.id].lookout.visible,"Unfinished rebuilt tower is neither staffed nor firing")

func test_jobs():
	var s=g.s
	var h=s.teams[0].hq
	var u=s.units(0,0)[1]
	var other=s.units(0,0)[0]
	s.reset(other,"hold")
	var bank=s.supply(u,0)
	var scrap=s.supply(u,1)
	u.p=scrap.p+Vector2.LEFT*2.10
	s.assign(u,scrap)
	for i in 12: s.unit_step(u)
	var work=u.work
	s.assign(u,scrap)
	check(work>0 and u.work==work and u.transfer_target==0,"Repeated identical order preserves work and does not grant a bonus")
	g.choose([u])
	await button("cash")
	check(u.target==bank.id and u.transfer_target==bank.id,"HUD bank button switches working collector")
	var base_step=u.speed*s.STEP
	var peak=0.0
	for i in 180:
		var before=u.p
		s.unit_step(u)
		peak=maxf(peak,u.p.distance_to(before)/base_step)
		if u.work>0: break
	check(is_equal_approx(peak,1.15) and u.work>0 and u.transfer_target==0,"15% outbound speed ends at first work tick")
	var ticks=1
	while not u.load and ticks<100:
		s.unit_step(u)
		ticks+=1
	check(ticks==71 and u.load==Rules.CARGO[0],"Unchanged 7.1s collection, unchanged load")
	# Change their task while laden; preserve and deliver the old cargo.
	g.choose([u])
	await button("scrap")
	check(u.target==scrap.id and u.transfer_target==scrap.id and u.returning and u.goods==0,"Laden reassignment remembers both original cargo and new target")
	var earned=s.teams[0].earned[0]
	peak=0.0
	for i in 150:
		var before=u.p
		s.unit_step(u)
		peak=maxf(peak,u.p.distance_to(before)/base_step)
		if not u.load: break
	check(is_equal_approx(peak,1.0) and s.teams[0].earned[0]-earned==Rules.CARGO[0],"Old cargo goes to depot at ordinary speed and yield")
	peak=0.0
	for i in 200:
		var before=u.p
		s.unit_step(u)
		peak=maxf(peak,u.p.distance_to(before)/base_step)
		if u.work>0: break
	check(is_equal_approx(peak,1.15) and u.work>0 and not u.transfer_target,"New journey after deposit gets +15%, once")
	g.choose([u])
	await button("cash")
	s.reset(u,"idle")
	check(u.transfer_target==0,"Stopping a reassigned worker cancels boost")
	s.assign(u,scrap)
	check(u.transfer_target==0,"First assignment from idle stays ordinary")
	var site=s.house(0,1,Vector2(34,63),false)
	s.assign(u,site)
	check(u.transfer_target==site.id,"Gather→construction is a new job")
	for i in 180:
		s.unit_step(u)
		if site.built>0: break
	check(not u.transfer_target and is_equal_approx(site.built,s.STEP/Rules.BUILD[1][4]),"First construction work tick consumes boost without speeding construction")
	for i in 150: s.unit_step(u)
	check(site.built==1 and u.order=="gather" and u.target==scrap.id and not u.transfer_target,"Automatic resume after construction is not a new reassignment")

func run():
	g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	g.set_process_input(false)
	g.set_process(false)
	for side in 2:
		g.faction=side
		g.start_match()
		g.s.brains[1].level=-1
		test_roof()
		g.start_match()
		g.s.brains[1].level=-1
		await test_jobs()
	g.sound.silence(true)
	g.sound.stop()
	await create_timer(0.55).timeout
	print("WORK_POSTS ",checks," failures ",failures)
	quit(mini(failures,255))
