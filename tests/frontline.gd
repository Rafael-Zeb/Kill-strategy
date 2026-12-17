extends SceneTree
# Deterministic production, capture and siege regression scenarios.
const Battle=preload("res://game/battle.gd")
const R=preload("res://game/rules.gd")
var failures=0
var checks=0

func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL  ",label)

func advance(s,n):
	for j in n:
		s.step()
		s.events.clear()

func clocks(side):
	for k in range(1,5):
		for level in [1,2,3]:
			var s=Battle.new(side,-1)
			var team=s.teams[0]
			team.cash=10000
			team.scrap=10000
			s.raise_level(team.hq)
			s.raise_level(team.hq)
			var b=s.house(0,4,Vector2(27,54),true)
			b.level=level
			var seconds=R.MEN[side][k][5]/1.3*[0,1.0,0.8,0.65][level]
			s.enqueue(b,"train",k)
			check(is_equal_approx(b.jobs[0].total,seconds),"Training duration")
			for i in ceili(10*seconds-0.00001)-1: s.production(b)
			check(not s.army(0),"Too early")
			s.production(b)
			check(s.army(0).size()==1,"Exact fighter")
	var s=Battle.new(side,-1)
	var h=s.teams[0].hq
	s.teams[0].cash=10000
	s.teams[0].scrap=10000
	var a=s.house(0,4,Vector2(28,54),true)
	var b=s.house(0,4,Vector2(33,54),true)
	s.house(0,1,Vector2(26,65),true)
	s.house(0,1,Vector2(34,65),true)
	for barracks in [a,b]:
		for i in 5: check(s.enqueue(barracks,"train",1),"Five jobs")
	check(not s.enqueue(a,"train",1),"Sixth denied")
	for i in 20:
		s.production(a)
		s.production(b)
	s.zones[2].owner=0
	for i in 30:
		s.production(a)
		s.production(b)
	s.zones[2].owner=-1
	var before=a.jobs.front().total
	s.raise_level(a)
	check(is_equal_approx(a.jobs.front().left,(before-5.6)*0.8),"Fractions, mid-queue club and upgrade")
	check(is_equal_approx(b.jobs.front().left,before-5.6),"Separate queues")
	check(is_equal_approx(a.jobs.back().left,before*0.8),"Queued work")
	check(R.training(side,0,3)==10,"Workers unchanged")
	for i in ceili((before*5-5.6)*10):
		s.production(a)
		s.production(b)
	check(s.army(0).size()==10,"Both queues drain")

func flags(t,index):
	var s=Battle.new(t,-1)
	var z=s.zones[index]
	var other=1-t
	for zone in s.zones: zone.owner=other
	for i in 3:
		var u=s.recruit(s.teams[t].hq,1)
		u.p=z.p+Vector2.RIGHT*(i-1)
		s.reset(u,"hold")
	advance(s,149)
	check(z.owner==other and s.leader==other,"Flag still up at 14.9")
	advance(s,1)
	check(z.owner<0 and s.leader<0 and not s.control_ticks,"Exact neutralization")
	advance(s,149)
	check(z.owner<0 and z.claim==t,"Still neutral at 29.9")
	advance(s,1)
	check(z.owner==t,"Captured at 30.0")
	for zone in s.zones: zone.owner=t
	advance(s,1200)
	check(s.winner<0,"119.9 not a victory")
	advance(s,1)
	check(s.winner==t and s.victory=="control","120 seconds")

func setup(t):
	var s=Battle.new(0,-1)
	var h=s.teams[t].hq
	s.raise_level(h)
	h.hp-=11
	s.raise_level(h)
	check(h.maxhp==170 and h.hp==159,"Preserve HQ damage")
	return s

func gates(t):
	var s=setup(t)
	var h=s.teams[t].hq
	var sign_y=1 if t else -1
	var inward=Vector2(0,-sign_y)
	var f=s.forts[t]
	var tower=s.teams[t].tower
	var u=s.recruit(s.teams[1-t].hq,4)
	u.p=tower.p-inward*4
	s.refresh_sight()
	var hp=h.hp
	for b in [tower,h]:
		s.damage(b,500,u)
		s.fire(u,b)
		check(b.hit<0,"Direct and area protection")
	var victim=s.recruit(h,1)
	victim.p=Vector2(35,R.FRONT[t]+sign_y*0.7)
	s.fire(u,victim)
	check(tower.hp==tower.maxhp and h.hp==hp,"No splash past wall")
	var original=u.hp
	s.fire(tower,u)
	check(u.hp<original,"Sniper covers approaches")
	for x in R.GATES:
		var gate=Vector2i(x,R.FRONT[t])
		var start=gate+Vector2i(0,sign_y)
		var dest=Vector2i(h.p)+Vector2i(0,sign_y*3)
		check(not s.nav(t).get_id_path(start,dest).is_empty(),"Friendly gate")
		check(not s.nav(1-t).get_id_path(start,dest),"Closed to tailgating")
	var w=f.edges[30]
	u.p=Vector2(30,R.FRONT[t]+sign_y*1.5)
	s.damage(w,500,u)
	check(f.breaches.size()==1 and f.first_break>=0,"Open breach")
	check(s.choose_entry(u,f) is Vector2,"Reuse open breach")
	check(s.blocked(Vector2(35,u.p.y),tower.p),"Surviving neighbour still blocks shots")
	s.teams[t].cash=1000
	s.teams[t].scrap=1000
	u.p=tower.p+inward*3
	s.damage(tower,1000,u)
	u.p=h.p+Vector2(5,0)
	var new_tower=s.build(t,6,R.TOWER_SITE[t],s.units(t,0).slice(0,1))
	check(new_tower and f.breaches.size()==1 and not f.intact_at(30),"Rebuild does not reset breach")
	var fresh=Battle.new(0,-1)
	h=fresh.teams[t].hq
	fresh.raise_level(h)
	var intruders=[]
	for pos in [h.p+inward*3,Vector2(30,R.FRONT[t]),R.TOWER_SITE[t]]:
		var v=fresh.recruit(fresh.teams[1-t].hq,1)
		v.p=pos
		fresh.reset(v,"hold")
		intruders.append([v,pos])
	fresh.raise_level(h)
	for pair in intruders: check(pair[0].p==pair[1],"No upgrade teleport")
	advance(fresh,1)
	for pair in intruders: check(pair[0].p.distance_to(pair[1])<0.44,"Bounded egress step")
	advance(fresh,20)
	for pair in intruders:
		check(not fresh.nav(1-t).is_point_solid(Vector2i(pair[0].p.round())),"No trapped enemy")

func one_way(t):
	var s=Battle.new(0,-1)
	var h=s.teams[t].hq
	var y=R.FRONT[t]
	var dy=1 if t else -1
	s.raise_level(h)
	var enemy=1-t
	var u=s.recruit(s.teams[enemy].hq,3)
	u.p=Vector2(30,y-3*dy)
	s.move(u,Vector2(30,y+2*dy),"retreat")
	advance(s,1)
	s.raise_level(h)
	var tail=s.recruit(s.teams[enemy].hq,3)
	tail.p=Vector2(30,y+2*dy)
	s.move(tail,Vector2(30,y-2*dy),"retreat")
	for i in 75:
		advance(s,1)
		check(s.forts[t].outside(tail.p),"No following in through a gate")
	check(s.forts[t].outside(u.p) and s.forts[t].intact_at(30),"Leave a hostile enclosure")
	var b=Battle.new(0,-1)
	var home=b.teams[t].hq
	b.raise_level(home)
	b.raise_level(home)
	b.units(enemy,0)[0].p=Vector2(30,y+4*dy)
	b.refresh_sight()
	var pos=Vector2(20,y+3*dy)
	check(b.site(enemy,4,pos)=="","Legal forward barracks")
	var barracks=b.house(enemy,4,pos,true)
	for j in 35:
		b.teams[enemy].spawns=j
		var man=b.recruit(barracks,1)
		check(b.forts[t].outside(man.p) and not b.nav(enemy).is_point_solid(Vector2i(man.p)),"No spawn through closed gate")
		b.all.erase(man.id)

func assault(t,lane):
	var s=setup(t)
	var h=s.teams[t].hq
	var squad=[]
	var sign_y=1 if t else -1
	for i in 9:
		var u=s.recruit(s.teams[1-t].hq,[1,2,3,4][i%4])
		var q=Vector2(R.GATES[lane]+i%3-1,R.FRONT[t]+sign_y*(2+int(i/3)))
		u.p=Vector2(s.free_cell(q))
		s.attack(u,h)
		squad.append(u)
	var crossed=false
	var first=-1.0
	for i in 1200:
		s.step()
		s.events.clear()
		if s.forts[t].first_break<0: check(h.hp==159 and s.teams[t].tower.hp==55,"No pre-break damage")
		elif first<0: first=s.time
		if not crossed:
			crossed=squad.any(func(u):return (u.p.y-R.FRONT[t])*sign_y< -0.5)
		if s.winner>=0: break
	print("SIEGE target=",t," lane=",lane," breach=",first," finish=",s.time," crossed=",crossed," win=",s.winner," gaps=",s.forts[t].breaches.size())
	check(first>0 and crossed and s.winner==1-t,"Three approaches, both factions")

func _initialize():
	for team in 2:
		clocks(team)
		gates(team)
		one_way(team)
		for i in 3:
			flags(team,i)
			assault(team,i)
	print("CHECKS ",checks," FAILURES ",failures)
	quit(mini(failures,255))
