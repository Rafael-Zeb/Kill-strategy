extends SceneTree
const Battle=preload("res://game/battle.gd")
const R=preload("res://game/rules.gd")
var failures=0
var checks=0

func check(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func defense(t):
	var s=Battle.new(0,-1)
	var team=s.teams[t]
	var h=team.hq
	var crew=s.units(t,0)
	var dir=1 if t==0 else -1
	team.cash=5000
	team.scrap=5000
	check(not s.build(t,7,h.p,crew),"No barricade")
	check(not s.build(t,6,R.TOWER_SITE[t],crew),"No early tower")
	check(s.site(t,1,R.TOWER_SITE[t])!="" and s.site(t,1,Vector2(30,R.FRONT[t]))!="","Reserve wall and tower")
	# Place the production and economy buildings in a mirrored, populated yard.
	for slot in [[4,-2,-6],[3,-6,-4],[2,6,-3],[1,-4,5],[1,4,5]]:
		var p=h.p+Vector2(slot[1],dir*slot[2])
		check(s.site(t,slot[0],p)=="","Lot %s %s"%[p,s.site(t,slot[0],p)])
		s.house(t,slot[0],p,true)
	var at_wall=Vector2(26,R.FRONT[t])
	var u=s.recruit(h,1)
	u.p=at_wall
	s.raise_level(h)
	check(s.grid.is_point_solid(Vector2i(at_wall)) and u.p!=at_wall and not s.building(t,6),"First fence displaces units")
	check(not s.grid.is_point_solid(Vector2i(22,R.FRONT[t])),"Wide side entrance")
	var garage=h.p+Vector2(0,5*dir)
	check(s.site(t,5,garage)=="","Garage lot")
	s.house(t,5,garage,true)
	s.raise_level(h)
	check(s.grid.is_point_solid(Vector2i(22,R.FRONT[t])),"Reinforced side")
	var tower=s.building(t,6)
	check(tower and tower.p==R.TOWER_SITE[t],"One fixed lookout")
	for x in R.GATES:
		var exit=Vector2i(x,R.FRONT[t]-dir)
		var home=Vector2i(h.p)-Vector2i(0,3*dir)
		check(not s.grid.get_id_path(home,exit).is_empty(),"Gate "+str(exit))
	for k in 2:
		var source=s.supply(crew[k],k)
		check(source!=null,"Local source")
		s.block(source,false)
		s.all.erase(source.id)
		check(not s.supply(crew[k],k),"Do not select a hidden deposit")
		var scout=s.recruit(h,1)
		scout.p=Vector2(19 if not k else 41,R.MID+9*dir)
		s.refresh_sight()
		s.all.erase(scout.id)
		s.refresh_sight()
		s.reset(crew[k],"gather")
		crew[k].goods=k
		s.labor(crew[k])
		var public_lot=s.all.get(crew[k].target)
		check(public_lot and public_lot.p.y==R.MID+8*dir,"Nearest neutral source")
		s.block(public_lot,false)
		s.all.erase(public_lot.id)
		s.labor(crew[k])
		check(crew[k].order=="idle" and not s.supply(crew[k],k),"Idle instead of invading")
	var target=s.recruit(s.teams[1-t].hq,1)
	target.p=tower.p+Vector2(0,-4*dir)
	var hp=target.hp
	s.fire(tower,target)
	s.fire(tower,target)
	check(hp-target.hp==1 and tower.cool==s.time+2.5,"Single low-damage hit")
	var before=team.cash
	check(not s.build(t,6,tower.p,crew) and before==team.cash,"No duplicate")
	target.p=tower.p+Vector2(0,3*dir)
	s.damage(tower,10000,target)
	check(not s.build(t,6,h.p,crew),"No free placement")
	check(s.build(t,6,R.TOWER_SITE[t],crew) and not s.build(t,6,tower.p,crew),"One replacement under construction")

func guards(t):
	var s=Battle.new(1,-1)
	var base=s.teams[t].hq
	var foe=s.teams[1-t].hq
	var dir=1 if t==0 else -1
	var guard=s.recruit(base,1)
	var post=base.p+Vector2(-6,-4*dir)
	guard.p=post
	var intruder=s.recruit(foe,1)
	intruder.p=base.p+Vector2(6,-4*dir)
	s.reset(intruder,"hold")
	var near=s.recruit(foe,2)
	near.p=base.p+Vector2(2,-4*dir)
	s.reset(near,"hold")
	for i in 4: s.step()
	intruder.strike=s.time
	s.step()
	check(guard.focus==intruder.id and guard.guard_post==post,"Attacker takes priority")
	for i in 12: s.step()
	check(guard.p.distance_to(post)>1.5,"Respond across base")
	s.damage(intruder,1000,base)
	s.step()
	check(guard.focus==near.id,"Pick next intruder")
	s.damage(near,1000,base)
	for i in 45: s.step()
	check(guard.p.distance_to(post)<0.6 and guard.guard_post==Vector2.ZERO,"Return to post")

func parallel_jobs():
	var s=Battle.new(0,-1)
	var t=s.teams[0]
	t.cash=5000
	t.scrap=5000
	var b=s.house(0,4,Vector2(24,64),true)
	for i in 5: check(s.enqueue(b,"train",2),"Queue fighter")
	check(s.enqueue(b,"up") and not s.enqueue(b,"up"),"Upgrade despite full queue")
	for i in 50: s.production(b)
	check(is_equal_approx(b.jobs[0].left,15.0/1.3-5.0) and is_equal_approx(b.upgrade.left,10),"Two clocks")
	var id=b.upgrade.id
	s.cancel(b,id)
	s.cancel(b,id)
	check(not b.upgrade and b.jobs.size()==5 and is_equal_approx(b.jobs[0].left,15.0/1.3-5.0) and t.cash==4725,"Idempotent refund")
	s.enqueue(b,"up")
	for i in 150: s.production(b)
	check(b.level==2 and s.army(0).size()==1 and b.jobs.size()==4 and absf(b.jobs[0].left-(30.0/1.3-20.0)*0.8)<0.03,"Preserve training fraction")
	var exchange=s.house(0,3,Vector2(24,66),true)
	s.house(0,3,Vector2(24,74),true)
	s.raise_level(exchange)
	var worker=s.units(0,0)[0]
	var before=t.cash
	worker.load=10
	s.deliver(worker,t.hq)
	check(t.cash-before==13,"Only highest exchange bonus reaches HQ")
	var garage=s.house(0,5,Vector2(30,75),true)
	s.raise_level(t.hq)
	check(s.enqueue(garage,"tech",1) and s.enqueue(garage,"up"),"Workshop queues")
	for i in 250: s.production(garage)
	check(t.levels[1]==2 and garage.level==2,"Parallel research")

func _initialize():
	for t in 2:
		defense(t)
		guards(t)
	parallel_jobs()
	print("CHECKS ",checks," FAILURES ",failures)
	quit(failures)
