extends SceneTree
const Battle=preload("res://game/battle.gd")
const R=preload("res://game/rules.gd")
var failures=0
var checks=0

func check(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL  ",label)
		failures+=1

# Advance the district clock in isolation to test the boundaries without combat.
func advance(s,cycles):
	for i in cycles:
		s.tick+=1
		s.time=s.tick*s.STEP
		s.influence()

func capture(t):
	var s=Battle.new(0,-1)
	var z=s.zones[0]
	var h=s.teams[t].hq
	var worker=s.units(t,0)[0]
	worker.p=z.p
	advance(s,150)
	check(z.claim<0 and z.owner<0,"No capture by workers")
	var a=s.recruit(h,1)
	a.p=z.p
	s.occupy([a],0)
	advance(s,30)
	check(z.claim==t and is_equal_approx(z.progress,0.2),"Partial capture")
	var b=s.recruit(s.teams[1-t].hq,2)
	b.p=z.p
	advance(s,15)
	check(z.contested and is_equal_approx(z.progress,0.2),"Contested flag stops")
	b.p=R.BASE[1-t]
	advance(s,119)
	check(z.owner==-1 and z.progress>0.95,"No early capture")
	advance(s,1)
	check(z.owner==t and z.claim==-1 and not z.contested,"Fifteen seconds")
	s.unit_step(a)
	check(a.order=="occupy" and a.station==0,"Occupation stays after taking flag")
	var before=s.teams[t].cash
	a.p=h.p
	advance(s,29)
	check(s.teams[t].cash==before,"No payment before three seconds")
	advance(s,571)
	check(s.teams[t].cash==before+20 and s.teams[t].earned[0]==20,"Exact passive income")
	b.p=z.p
	advance(s,149)
	check(z.owner==t,"Still held before fifteen seconds")
	advance(s,1)
	check(z.owner==-1 and not s.market_ticks,"Neutralized, discard partial payment")
	advance(s,150)
	check(z.owner==1-t,"Reclaim after fifteen seconds")
	var c=s.recruit(h,1)
	var d=s.recruit(h,2)
	for u in [a,c,d]: u.p=R.DISTRICTS[2]
	advance(s,30)
	check(is_equal_approx(s.zones[2].progress,0.2),"No capture speed multiplier")
	for u in [a,c,d]: u.p=h.p
	advance(s,31)
	check(s.zones[2].claim<0,"Abandoned progress decays")

func bonuses(t):
	var s=Battle.new(1,-1)
	var h=s.teams[t].hq
	var u=s.recruit(h,1)
	u.p=Vector2(30,41)
	var dest=u.p+Vector2(0,-13 if t==0 else 13)
	s.refresh_sight()
	check(not s.visible(t,dest),"Outside normal vision")
	s.zones[1].owner=t
	s.refresh_sight()
	check(s.visible(t,dest),"Radio extends vision")
	s.zones[1].owner=-1
	s.refresh_sight()
	check(not s.visible(t,dest) and s.explored(t,dest),"Radio lost, memory preserved")
	var b=s.house(t,4,h.p+Vector2(-2,6 if t else -6),true)
	s.enqueue(b,"train",1)
	s.enqueue(h,"train",0)
	s.zones[2].owner=t
	for j in 10:
		s.production(h)
		s.production(b)
	check(is_equal_approx(h.jobs[0].left,9.0),"Club does not affect workers")
	check(is_equal_approx(b.jobs[0].left,b.jobs[0].total-1.2),"Club speeds up active training")
	s.zones[2].owner=1-t
	for j in 10: s.production(b)
	check(is_equal_approx(b.jobs[0].left,b.jobs[0].total-2.2),"Lose club mid-order")

func victory(t):
	var s=Battle.new(0,-1)
	for z in s.zones: z.owner=t
	advance(s,400)
	check(s.leader==t and s.winner==-1,"No early victory")
	s.zones[1].owner=-1
	advance(s,1)
	check(s.leader==-1 and s.control_ticks==0,"Reset countdown on flag loss")
	s.zones[1].owner=t
	advance(s,1200)
	check(s.winner==-1 and s.control_ticks==1199,"Countdown restarts")
	advance(s,1)
	check(s.winner==t and s.victory=="control" and s.teams[1-t].hq.hp>0,"Victory after 120 seconds")

func navigation():
	var s=Battle.new(0,-1)
	var u=s.recruit(s.teams[0].hq,1)
	u.p=Vector2(30,48)
	s.grid.fill_solid_region(Rect2i(15,R.MID,31,1),true)
	s.move(u,Vector2(30,36))
	s.unit_step(u)
	check(u.order=="move" and u.retry>0 and u.p==Vector2(30,48),"Blocked route stays pending")
	check(s.events.any(func(ev):return ev[0]=="blocked"),"Tell player about blocked path")
	s.grid.set_point_solid(Vector2i(30,41),false)
	s.revision+=1
	s.unit_step(u)
	check(u.moving and u.retry==0,"Replan immediately after opening")
	for i in 100: s.step()
	check(u.order=="idle" and u.p.distance_to(Vector2(30,36))<0.7,"Finish at requested point")
	var foe=s.recruit(s.teams[1].hq,1)
	foe.p=Vector2(30,63)
	s.refresh_sight()
	s.scan_base()
	s.unit_step(u)
	check(not u.defending and u.focus==0,"No recalling a distant squad")

func reserve_and_economy():
	var s=Battle.new(0,-1)
	var ai=s.brains[0]
	ai.level=1
	ai.wave=1
	ai.next_wave=0
	for j in 5: s.recruit(s.teams[0].hq,1)
	ai.think(s)
	check(s.army(0).filter(func(u):return u.order=="idle").size()==1,"Reserve behind second wave")
	s=Battle.new(0,-1)
	for e in s.all.values():
		if e.kind=="node": s.all.erase(e.id)
	for team in s.teams:
		team.cash=500
		team.scrap=0
	check(s.exhausted(),"Cash without scrap or barracks cannot fund a fighter")
	s.teams[0].scrap=60
	s.teams[0].cash=0
	s.zones[0].owner=0
	check(not s.exhausted(),"Market can fund a return")

func _initialize():
	for team in 2:
		capture(team)
		bonuses(team)
		victory(team)
	navigation()
	reserve_and_economy()
	print("CHECKS ",checks," FAILURES ",failures)
	quit(failures)
