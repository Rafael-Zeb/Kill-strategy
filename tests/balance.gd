extends SceneTree
const Battle=preload("res://game/battle.gd")
const R=preload("res://game/rules.gd")
var failures=0
var checks=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL  ",label)

func near(x,y):
	return absf(x-y)<0.0001

func economy():
	var s=Battle.new(0,-1)
	for t in 2:
		var team=s.teams[t]
		check(s.population(t)==[2,8] and team.cash==130 and team.scrap==80,"Start")
		check(s.units(t,0).map(func(u):return u.goods)==[0,1],"Initial assignment")
		check(s.nearest(team.hq,"node",0).hp==1800 and s.nearest(team.hq,"node",1).hp==1400,"Reserves")
	for i in 600: s.step()
	for t in 2:
		print("Minute 1 team ",t," cash and scrap ",s.teams[t].earned)
		check(s.teams[t].earned==[60,48],"Income per minute")
	var a=s.teams[0]
	var workers=s.units(0,0)
	var bank=s.nearest(a.hq,"node",0)
	for i in 4: workers.append(s.recruit(a.hq,0))
	for u in workers: s.assign(u,bank)
	for i in 6: check(R.YIELD_PCT[mini(5,s.gather_slot(workers[i]))]==[100,100,100,75,50,25][i],"Worker slot "+str(i))
	var amount=a.cash
	for i in 1250: s.step()
	print("Six cash workers, 125 seconds ",a.cash-amount)
	check(a.cash-amount>435 and a.cash-amount<=585,"Congestion and throughput")
	var worker=workers[0]
	var exchange=s.house(0,3,Vector2(24,66),true)
	s.raise_level(exchange)
	amount=a.cash
	for i in 2:
		worker.load=10
		worker.goods=0
		worker.yield_pct=100
		s.deliver(worker,exchange)
	check(a.cash-amount==27,"Two 35% loads, fractional carry")
	worker.load=10
	s.deliver(worker,a.hq)
	check(a.cash-amount==40,"Exchange also improves HQ deposits")
	var yard=s.house(0,2,Vector2(36,66),true)
	amount=a.scrap
	for i in 5:
		worker.load=8
		worker.goods=1
		s.deliver(worker,yard)
	check(a.scrap-amount==48,"Scrap bonus")
	var old=s.nearest(worker,"node",0)
	old.hp=4
	s.assign(worker,old)
	worker.p=old.p+Vector2(2,0)
	worker.work=7.1
	s.labor(worker)
	check(not s.all.has(old.id) and worker.load==4,"Last partial load and source exhausted")

func production(side):
	var s=Battle.new(side,-1)
	var h=s.teams[0].hq
	var a=s.teams[0]
	a.cash=5000
	a.scrap=5000
	var worker=s.units(0,0)[0]
	var b=s.build(0,4,Vector2(24,64),[worker])
	check(a.cash==4940 and a.scrap==4940 and b.built==0,"First barracks")
	check(s.build_cost(0,4)==[90,90] and s.build_cost(1,4)==[60,60],"New quote while first unfinished")
	var b2=s.build(0,4,Vector2(32,64),[s.units(0,0)[1]])
	check(b2 and a.cash==4850 and a.scrap==4850,"Second barracks")
	b.built=1
	b.hp=b.maxhp
	check(s.cost(b,"up")==[60,50,15] and s.enqueue(b,"up"),"Barracks II at HQ I")
	check(s.enqueue(b,"train",1) and near(b.jobs[0].total,R.MEN[side][1][5]/1.3),"Parallel training uses current tier")
	s.cancel(b,b.upgrade.id)
	check(near(b.jobs[0].total,R.MEN[side][1][5]/1.3),"Cancelled upgrade restores training time")
	s.cancel(b)
	check(a.cash==4850 and a.scrap==4850,"Full refund")
	s.enqueue(b,"up")
	for i in 150: s.production(b)
	check(b.level==2 and b.maxhp==80 and not s.enqueue(b,"up"),"Tier III locked")
	check(s.enqueue(h,"up") and s.enqueue(h,"train",0),"Independent HQ queues")
	for i in 300: s.production(h)
	check(h.maxhp==130 and not h.jobs and s.units(0,0).size()==3 and s.population(0)==[3,10],"HQ II and recruitment complete")
	check(s.enqueue(b,"train",3) and not s.enqueue(b,"train",4),"Tank unlock")
	check(s.population(0)==[5,10],"Two occupied slots")
	s.cancel(b)
	s.enqueue(h,"up")
	for i in 500: s.production(h)
	check(h.maxhp==170 and s.population(0)==[3,12],"HQ III")
	s.enqueue(b,"up")
	for i in 250: s.production(b)
	check(b.level==3 and b.maxhp==95,"Barracks III")
	for k in range(1,5):
		check(near(s.cost(b,"train",k)[2],R.MEN[side][k][5]*0.65/1.3),"Tier III times")
		var u=s.recruit(b,k)
		check(u.speed==R.MEN[side][k][4] and u.hp==R.MEN[side][k][1],"Exact stats")
		s.raise_level(u)
		check(u.hp==roundi(R.MEN[side][k][1]*1.15),"HP II")
		s.raise_level(u)
		check(u.hp==roundi(R.MEN[side][k][1]*1.3),"HP III")
	for i in 2: s.recruit(b,1)
	check(s.population(0)==[11,12] and not s.enqueue(b,"train",4),"No overbooking")
	for i in 7: s.house(0,1,Vector2(22,62),true)
	check(s.population(0)[1]==48,"Cap at 48")
	for i in 8: s.recruit(h,0)
	check(s.enqueue(h,"train",0) and not s.enqueue(h,"train",0),"Worker cap counts pending orders")

func abilities():
	var s=Battle.new(0,-1)
	var p=s.teams[0].hq
	var o=s.teams[1].hq
	var b=s.recruit(p,1)
	var v=s.recruit(o,1)
	var g=s.recruit(p,2)
	var m=s.recruit(o,2)
	var a=s.recruit(p,3)
	var tank=s.recruit(o,3)
	var rocker=s.recruit(p,4)
	var industrial=s.recruit(o,4)
	v.hp=10
	s.fire(b,v)
	check(near(v.hp,3.75),"Punk finisher")
	s.fire(b,v)
	check(near(v.hp,3.75),"Cooldown")
	for i in 3:
		s.time+=1.2
		s.fire(v,b)
	check(near(v.hp,4.75) and b.hp==R.health(0,1,1)-18,"Every third hit")
	s.fire(g,tank)
	check(near(tank.slow-s.time,1.2) and tank.hp==92,"Slow")
	for i in 4:
		s.time+=1.5
		s.fire(m,a)
	check(near(a.hp,80-26*0.8),"Fourth hit and ranged tank resistance")
	s.fire(b,tank)
	check(near(tank.hp,92-5*0.85),"Melee resistance")
	for i in 9:
		s.time+=0.5
		s.fire(industrial,a)
	check(near(a.hp,80-26*0.8-9*2.75*0.8),"Four second ramp")
	s.time+=0.5
	s.fire(industrial,g)
	check(near(g.hp,19),"Ramp reset on retarget")
	industrial.p=Vector2(30,41)
	var others=[tank,v,m]
	for i in 3: others[i].p=industrial.p+Vector2(1+i*0.5,0)
	var before=others.map(func(e):return e.hp)
	s.fire(rocker,industrial)
	check(near(tank.hp,before[0]-0.8) and near(v.hp,before[1]-0.8) and m.hp==before[2],"Splash hits nearest two")
	s.time+=2
	s.fire(b,o)
	check(near(o.hp,95-1.05),"21% structure damage")
	s.fire(p,tank)
	check(near(tank.hp,before[0]-0.8-3) and near(p.cool-s.time,1.5),"HQ damage and interval")
	s.match_pace([b,a])
	check(b.pace==a.speed and b.speed==2.875,"March keeps intrinsic speed")
	s.move(b,Vector2(30,50))
	check(b.pace==b.speed,"Individual order resets pace")

func depleted():
	var s=Battle.new(0,-1)
	var h=s.teams[0].hq
	var u=s.units(0,0)[0]
	var pile=s.nearest(u,"node",1)
	u.goods=0
	u.load=10
	s.assign(u,pile)
	check(u.returning and u.goods==0,"Keep cargo until delivered")
	u.p=h.p+Vector2(-3,0)
	s.labor(u)
	check(u.goods==1 and not u.returning and s.teams[0].cash==140 and s.teams[0].scrap==80,"Switch resource after delivery")
	for team in s.teams: team.cash=0
	check(not s.exhausted(),"Available bank prevents draw")
	for e in s.all.values():
		if e.kind=="node" and e.k==0: s.all.erase(e.id)
	u.goods=0
	u.load=10
	check(not s.exhausted(),"Last incoming delivery prevents draw")
	u.load=0
	s.teams[0].cash=100
	check(not s.exhausted(),"Can still afford barracks plus fighter")
	var b=s.house(0,4,Vector2(24,64),true)
	s.teams[0].cash=40
	check(not s.exhausted() and s.enqueue(b,"train",1) and not s.exhausted(),"Funds and training both prevent draw")
	for i in 120: s.production(b)
	check(not s.exhausted(),"Last soldier prevents draw")
	s.damage(s.army(0)[0],1000,s.teams[1].hq)
	check(s.exhausted(),"No source, cargo, cash, soldier or queue")
	for i in 100: s.step()
	check(s.winner==2,"Terminal result")

func _initialize():
	economy()
	production(0)
	production(1)
	abilities()
	depleted()
	print("CHECKS ",checks," FAILURES ",failures)
	quit(failures)
