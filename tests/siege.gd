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

func protected_sites(t):
	var s=Battle.new(t,-1)
	var h=s.teams[t].hq
	var team=s.teams[t]
	var enemy=s.teams[1-t].hq
	var u=s.recruit(enemy,1)
	var dir=1 if t==0 else -1
	s.reset(u,"hold")
	for k in range(1,6):
		var site=s.house(t,k,Vector2(18+k*4,h.p.y-6*dir),false)
		u.p=site.p+Vector2(0,-2.5*dir)
		s.refresh_sight()
		for ready in [false,true]:
			if ready:
				site.built=1
				site.hp=site.maxhp
			var hp=site.hp
			check(not s.attack(u,site) and u.order=="hold","Can't manually target site %d"%k)
			check(s.targets(u,3)!=site,"Skip site in automatic search")
			s.damage(site,9999,u)
			s.damage(site,9999,enemy)
			s.fire(u,site)
			check(s.all.has(site.id) and site.hp==hp and site.hit<0 and not u.hits,"No damage or wasted attack")
	check(not s.events and s.teams[1-t].razed==0,"No alarm, impact or destruction credit")
	var b=s.building(t,4)
	team.cash=500
	team.scrap=300
	check(s.enqueue(b,"train",1) and s.enqueue(b,"up"),"Queue and upgrade live")
	for i in 150:
		s.damage(b,500,u)
		s.production(b)
	check(b.level==2 and team.made==1 and s.army(t).size()==1,"Both orders finish under attack")
	check(s.population(t)==[3,14],"Housing survives")

func splash():
	var s=Battle.new(0,-1)
	var rocker=s.recruit(s.teams[0].hq,4)
	var h=s.teams[1].hq
	var b=s.house(1,4,Vector2(30,18),true)
	var victim=s.recruit(h,1)
	victim.p=Vector2(30,20)
	var friends=[]
	for dx in [-2.25,2.25]:
		var neighbor=s.recruit(h,1)
		neighbor.p=victim.p+Vector2(dx,0)
		friends.append(neighbor)
	s.fire(rocker,victim)
	check(b.hp==b.maxhp and b.hit<0,"Splash immunity")
	check(friends.all(func(u):return u.hp<u.maxhp),"Immune barracks doesn't take up a splash slot")

func objective(t):
	var s=Battle.new(0,-1)
	var h=s.teams[t].hq
	s.raise_level(h)
	s.raise_level(h)
	var tower=s.building(t,6)
	var dir=1 if t==0 else -1
	var u=s.recruit(s.teams[1-t].hq,1)
	u.p=tower.p+Vector2(0,-1.7*dir)
	s.refresh_sight()
	check(s.targets(u,15)==tower,"Closest structure is the tower")
	s.attack(u,h)
	s.combat(u)
	check(u.focus==tower.id and tower.hp<tower.maxhp and h.hp==h.maxhp,"Engage tower on HQ approach")
	var ally=s.recruit(s.teams[1-t].hq,2)
	ally.p=u.p+Vector2.RIGHT
	s.attack(ally,tower)
	s.damage(tower,10000,u)
	check(not s.teams[t].tower and s.teams[1-t].razed==1,"Tower destroyed")
	s.combat(u)
	s.unit_step(ally)
	check(u.dest==h.p and ally.dest==h.p and ally.order=="advance","Both assault orders continue to HQ")
	for i in 65: s.step()
	check(h.hp<h.maxhp and u.focus==h.id,"Reacquire HQ once in sight after tower falls")
	var later=s.house(t,6,R.TOWER_SITE[t],true)
	u.p=h.p+Vector2(0,-3*dir)
	s.refresh_sight()
	s.attack(u,h)
	s.combat(u)
	check(u.focus==h.id and s.targets(u,15)==h,"Rear approach stays on closer HQ")
	u.p=later.p+Vector2(0,-1.7*dir)
	s.refresh_sight()
	s.sight[1-t].set_pixelv(Vector2i(later.p),Color.BLACK)
	check(s.siege_target(u,h)==h,"Hidden tower is not revealed by targeting")
	s.damage(h,10000,u)
	check(s.winner==1-t and s.victory=="hq","HQ remains destructible")

func ai_assault():
	var s=Battle.new(0,1)
	var h=s.teams[0].hq
	s.raise_level(h)
	s.raise_level(h)
	var tower=s.building(0,6)
	for i in 2:
		var u=s.recruit(s.teams[1].hq,2)
		u.p=tower.p+Vector2(i-2,-1.0)
	s.refresh_sight()
	s.brains[1].think(s)
	check(s.army(1).all(func(u):return u.order=="attack"),"Two troops launch the coordinated assault")
	for u in s.army(1):
		s.combat(u)
		check(u.focus==tower.id,"Medium AI assault respects tower")

func raid(starting_cash,workers):
	# A tier II base, two invading ranged units, and a nearly empty treasury.
	var s=Battle.new(0,1)
	var ai=s.brains[1]
	ai.configure(2,3401)
	var t=s.teams[1]
	var h=t.hq
	s.raise_level(h)
	s.tick=6000
	s.time=600.0
	var b=s.house(1,4,Vector2(28,18),true)
	s.house(1,1,Vector2(34,7),true)
	s.house(1,5,Vector2(30,7),true)
	for i in 2-workers: s.all.erase(s.units(1,0).back().id)
	t.cash=starting_cash
	for j in 2:
		var u=s.recruit(s.teams[0].hq,2)
		u.p=Vector2(30+j,19)
		s.attack(u,h)
	s.refresh_sight()
	ai.think(s)
	if starting_cash>=45:
		check(b.jobs.size()==1 and b.jobs[0].k==1 and t.cash==starting_cash-45,"Pay for defender before second worker")
	else:
		check(b.jobs.is_empty(),"No unearned soldier")
	if workers==0: check(h.jobs.size()==1 and h.jobs[0].price[0]==0,"Free worker still available")
	var first=-1
	var paid=0 if b.jobs else -1
	for i in 1000:
		s.step()
		s.events.clear()
		if paid<0 and b.jobs:
			paid=i+1
			check(starting_cash+t.earned[0]>=45,"Real income covers order")
		if first<0 and t.made: first=i+1
		if s.winner>=0: break
	print("Medium raid cash=",starting_cash," workers=",workers," paid=",paid*0.1," ready=",first*0.1," HQ=",snappedf(h.hp,0.1)," attackers=",s.army(0).size())
	check(first>=0 and first<=[765,650,460][workers],"Recruitment recovers after losses")
	check(s.winner==-1 and h.hp>0 and s.army(0).is_empty(),"Repelled pair of ranged attackers")

func reserves(t):
	# A large expedition must not suppress recruitment on the home front.
	var s=Battle.new(0,1,1)
	var team=s.teams[t]
	var h=team.hq
	var dir=1 if t==0 else -1
	s.raise_level(h)
	var b=s.house(t,4,h.p+Vector2(-2,-6*dir),true)
	var second=s.house(t,4,h.p+Vector2(3,-5*dir),true)
	s.house(t,1,h.p+Vector2(4,5*dir),true)
	var ai=s.brains[t]
	ai.configure(3,74532)
	s.time=600
	s.tick=6000
	for j in 4:
		var u=s.recruit(h,1)
		u.p=R.GATE+Vector2(j-2,0)
		s.move(u,R.BASE[1-t],"advance")
	var enemy=s.recruit(s.teams[1-t].hq,1)
	enemy.p=h.p+Vector2(0,-4*dir)
	team.cash=500
	team.scrap=300
	s.refresh_sight()
	ai.think(s)
	check(b.jobs.size()==1 and second.jobs.size()==1 and b.jobs.front().k==1,"Use both available barracks")
	check(team.cash==500-2*R.MEN[t][1][0] and not h.upgrade and not b.upgrade,"Prioritize local defense over technology")
	ai.think(s)
	check(b.jobs.size()==1 and second.jobs.size()==1,"No duplicate orders while recruiting")
	check(s.army(t).all(func(u):return u.order=="advance" and u.dest==R.BASE[1-t]),"Distant force continues its mission")

func _initialize():
	for team in 2:
		protected_sites(team)
		objective(team)
		reserves(team)
	splash()
	ai_assault()
	raid(50,1)
	for workers in 3: raid(0,workers)
	print("CHECKS ",checks," FAILURES ",failures)
	quit(failures)
