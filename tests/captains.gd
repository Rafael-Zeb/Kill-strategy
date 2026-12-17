extends SceneTree
# Economic, effect, visibility and replay invariants of the two tactical calls.
const Battle=preload("res://game/battle.gd")
const R=preload("res://game/rules.gd")
var checks=0
var failures=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL  ",label)

func leaders(side):
	var s=Battle.new(side,-1)
	var team=s.teams[0]
	check(not s.hire_captain(0),"HQ I locked")
	s.raise_level(team.hq)
	var before=s.population(0)[0]
	team.cash=R.CAPTAIN_PRICE-1
	check(not s.hire_captain(0),"Insufficient funds")
	team.cash=2*R.CAPTAIN_PRICE
	var u=s.hire_captain(0)
	check(u and team.cash==R.CAPTAIN_PRICE and s.population(0)[0]==before+1,"Pay once, one place")
	check(not s.hire_captain(0) and team.cash==R.CAPTAIN_PRICE,"One leader only")
	u.p=Vector2(30,36)
	var crew=s.units(0,0)[0]
	crew.p=u.p
	var rivals=s.recruit(s.teams[1].hq,1)
	rivals.p=u.p+Vector2.RIGHT
	for i in 6:
		var mate=s.recruit(team.hq,1)
		mate.p=u.p+Vector2.DOWN*(0.5+i*0.4)
	s.time=1
	s.tick=10
	s.events.clear()
	check(s.call_squad(0) and not s.call_squad(0),"Cast once")
	check(s.army(0).filter(func(v):return v.buff>s.time).size()==R.SQUAD_LIMIT,"Nearest five")
	check(crew.buff<0 and rivals.buff<0,"Neither worker nor enemy included")
	check(team.calls==1 and s.events.back()[4]==R.SQUAD_LIMIT,"One measured call")
	var hp=u.hp
	s.damage(u,10,rivals)
	check(is_equal_approx(hp-u.hp,10*(R.BRACE_DAMAGE if side else 1.0)),"Incoming damage")
	var p=u.p
	s.walk_to(u,p+Vector2.DOWN*3,0.1)
	check(is_equal_approx(u.p.distance_to(p),u.speed*Battle.STEP*(1 if side else R.CHORUS_SPEED)),"Travel speed")
	s.time=u.buff
	hp=u.hp
	s.damage(u,5,rivals)
	check(is_equal_approx(hp-u.hp,5.0),"Buff has expired")
	s.time=u.cast+R.RECAST-Battle.STEP
	check(not s.call_squad(0),"Last tick of cooldown")
	s.time+=Battle.STEP
	check(s.call_squad(0),"Recast")
	s.damage(u,500,rivals)
	s.time=team.rejoin-Battle.STEP
	check(not s.hire_captain(0),"Death lock")
	s.time+=Battle.STEP
	var replacement=s.hire_captain(0)
	check(replacement and replacement.id!=u.id and team.cash==0,"Real repurchase")
	var f=s.teams[1].hq
	s.raise_level(f)
	s.raise_level(f)
	var friend=s.army(0)[0]
	friend.p=Vector2(30,21)
	replacement.p=Vector2(30,23)
	check(friend not in s.chorus_members(0),"A wall blocks the call")
	var ai=s.brains[0]
	var mate=s.army(0)[1]
	mate.p=Vector2(30,24)
	mate.focus=0
	ai.lead(s,team,[mate,replacement],false,false)
	check(team.calls==2,"AI does not spend call at rest")
	mate.hit=s.time
	mate.moving=true
	replacement.moving=true
	ai.lead(s,team,[mate,replacement],true,true)
	check(team.calls==3,"AI responds under pressure")

func variants(mode):
	var a=Battle.new(0,1,1,mode,713)
	var b=Battle.new(0,1,1,mode,713)
	var nodes=a.all.values().filter(func(e):return e.kind=="node")
	check(nodes.size()==(10 if mode else 8),"One mirrored pair of banks on variants")
	for node in nodes:
		check(nodes.any(func(e): return e.k==node.k and e.hp==node.hp and e.p==Vector2(node.p.x,72-node.p.y)),"Symmetric deposits")
	for i in 1800:
		a.step()
		b.step()
		a.events.clear()
		b.events.clear()
	for t in 2:
		check(a.brains[t].first_wave>0 and a.brains[t].first_wave<180,"Distinct first three minutes")
		check(a.brains[t].change_log==b.brains[t].change_log and a.history==b.history and a.teams[t].cash==b.teams[t].cash,"Replay with same seed")
		for entry in a.brains[t].change_log:
			check(entry.size()==3 and not entry[2].is_empty(),"Plan change has a reason")
		for u in a.units(t): check(b.all.has(u.id) and b.all[u.id].p==u.p,"Exact unit positions")

func _initialize():
	for side in 2: leaders(side)
	for mode in 3: variants(mode)
	print("CHECKS ",checks," FAILURES ",failures)
	quit(mini(255,failures))
