extends RefCounted
const R=preload("res://game/rules.gd")
const STYLES=["Натиск","Экономика","Баланс","Танки","Контратака"]
const WEIGHTS=[25,25,25,15,10]
# First wave, workers before first barracks, preferred crew, HQ II and III targets.
const PLAN=[[56,2,6,150,380],[80,4,7,130,376],[64,3,7,146,390],[70,3,7,104,372],[76,3,7,125,375]]
const MIXED_HEAVY=[69,3,7,124,390]
var t
var level
var wave=0
var objective_at=0
var next_wave
var pressure=[0.0,0.0,0.0]
var ranged=0
var cycle=0
var style=0
var mixed_heavy=false
var rng=RandomNumberGenerator.new()
var first_wave=-1
var first_route=-1
var last_route=-1
var change_log=[]
var field_worker=0
var scout=0
var tier_times=[-1,-1]
var first_unit=-1

func _init(team,difficulty,faction):
	t=team
	level=difficulty
	mixed_heavy=faction==1
	rng.randomize()
	var roll=rng.randi_range(0,99)
	for i in WEIGHTS.size():
		if roll<WEIGHTS[i]:
			style=i
			break
		roll-=WEIGHTS[i]
	configure(style,rng.randi())

func configure(opening,seed_value):
	style=opening
	rng.seed=seed_value
	next_wave=opening_plan()[0]+[18,0,-8][maxi(0,level)]+rng.randi_range(-7,7)

func opening_plan():
	return MIXED_HEAVY if style==2 and mixed_heavy else PLAN[style]

func plan(s,k,worker):
	if k==6: return s.build(t,6,R.TOWER_SITE[t],[worker])!=null
	var origin=R.BASE[t]
	var dir=1 if t==0 else -1
	var sites=[
		[],[Vector2(4,5),Vector2(-4,5),Vector2(0,6),Vector2(8,5)],
		[Vector2(6,-3),Vector2(6,4)],[Vector2(-6,-4),Vector2(-6,4)],
		[Vector2(-2,-6),Vector2(2,-5),Vector2(-7,-6)],
		[Vector2(0,5),Vector2(6,4),Vector2(-6,4)],
		[]]
	for off in sites[k]:
		var p=origin+Vector2(off.x,off.y*dir)
		if not s.site(t,k,p): return s.build(t,k,p,[worker])!=null
	for d in [5,8,11]:
		for i in 16:
			var p=(origin+Vector2.from_angle((i+k)*PI/8)*d).round()
			if not s.site(t,k,p): return s.build(t,k,p,[worker])!=null
	return false

func scout_street(s,u,goods):
	# Send one empty courier to a public lane, never to an unseen node.
	# Another source is selected only after the courier has revealed it.
	if scout and s.all.has(scout) and s.all[scout].order=="move": return false
	var lanes=[0] if not goods else [1 if s.condition==2 else 2]
	if not goods and s.condition: lanes.append(s.condition)
	for lane in lanes:
		var point=R.LANES[lane]
		if t: point.y=R.SIZE.y-point.y
		if s.explored(t,point): continue
		s.move(u,point)
		scout=u.id
		return true
	return false

func labor(s,crew,team,cash_first=false):
	var free=[]
	var scrap_count=0
	for u in crew:
		if u.order=="build": continue
		free.append(u)
		if u.order=="gather" and u.goods==1: scrap_count+=1
	var goal=1 if crew.size()<5 else 2
	if team.scrap<80 and crew.size()>=7: goal=3
	if team.scrap>245: goal=1
	if team.scrap>350 or cash_first: goal=0
	goal=mini(goal,maxi(0,free.size()-1))
	for u in free:
		if u.load: continue
		var k=1 if scrap_count<goal else 0
		if u.order=="gather":
			if u.goods==k or (u.goods==1 and scrap_count==goal): continue
		elif u.order!="idle": continue
		var node=s.supply(u,k)
		if not node:
			if u.order=="idle" and scout_street(s,u,k): continue
			node=s.supply(u,1-k)
		if node and (u.order=="idle" or u.target!=node.id):
			if u.order=="gather" and u.goods==1: scrap_count-=1
			s.assign(u,node)
			if node.k==1: scrap_count+=1
	return free

func think(s):
	var sec=int(s.time)
	if sec%[4,2,1][level]!=0: return
	var team=s.teams[t]
	var h=team.hq
	var men=s.army(t)
	var crew=s.units(t,0)
	var attackers=0
	if men and first_unit<0: first_unit=sec
	for i in h.level-1:
		if tier_times[i]<0: tier_times[i]=sec
	for i in 3: pressure[i]*=0.93
	for e in s.all.values():
		if e.team!=1-t or not s.visible(t,e.p): continue
		if e.kind=="man" and e.k:
			pressure[clampi(roundi((e.p.x-19)/11.0),0,2)]+=1
		if e.kind=="man" and e.k in [2,4]: ranged=sec+50
		if e.kind=="man" and e.k and e.p.distance_to(h.p)<14: attackers+=1
	var threat=attackers>0
	var urgent=false
	if level>=1 and threat:
		var home=men.filter(func(u):return u.p.distance_to(h.p)<=R.BASE_RADIUS and u.order!="retreat")
		urgent=home.size()<=attackers
	if s.condition and not threat and not field_worker and crew.size()>=4 and sec>65:
		for node in s.all.values():
			if node.kind!="node" or node.k or node.p.x<30 or absf(node.p.y-R.MID)>10: continue
			if (node.p.y-R.MID)*(1 if not t else -1)<=0 or not s.visible(t,node.p): continue
			for courier in crew:
				if courier.goods==0 and courier.order=="gather" and not courier.load:
					s.assign(courier,node)
					field_worker=courier.id
					break
	manage_base(s,team,men,crew,threat,urgent,sec)
	dispatch(s,team,men,threat,urgent,sec)
	lead(s,team,men,threat,urgent)

func lead(s,team,men,threat,urgent):
	var u=team.captain
	if not u:
		if not urgent and team.hq.level>=2 and men.size()>=3 and team.cash>=R.CAPTAIN_PRICE+20 and s.time>=team.rejoin:
			s.hire_captain(t)
		return
	if s.time<u.cast+R.RECAST: return
	var group=s.chorus_members(t)
	if group.size()<2: return
	var contact=group.any(func(v):return v.hit>s.time-2 or v.focus!=0)
	var running=group.filter(func(v):return v.moving).size()>=2
	if team.side==0 and running and (contact or threat or absf(u.p.y-R.MID)<14):
		s.call_squad(t)
	if team.side==1 and contact: s.call_squad(t)

func manage_base(s,team,men,crew,threat,urgent,sec):
	var h=team.hq
	var b=s.building(t,4,false)
	# Finance defenders from actual deposits before any optional purchases.
	if urgent and b:
		for barracks in s.all.values():
			if barracks.team!=t or barracks.kind!="house" or barracks.k!=4: continue
			if barracks.built>=1 and not barracks.jobs and s.enqueue(barracks,"train",1):
				cycle+=1
	var cap=s.population(t)
	var cash_first=urgent and b and b.built>=1 and cap[0]<cap[1]
	var free=labor(s,crew,team,cash_first)
	var plan_row=opening_plan()
	var goal=plan_row[2] if sec>260 else mini(5,plan_row[2])
	if level==0: goal=mini(5,goal)
	if h.jobs.is_empty() and (not urgent or not crew) and ((crew.size()<plan_row[1] and sec<130) or crew.size()<2):
		s.enqueue(h,"train",0)
	if free:
		var worker=free.back()
		for u in free:
			if u.goods==1: worker=u
		for e in s.all.values():
			if urgent and (e.k not in [1,4] or (e.k==1 and cap[0]<cap[1])): continue
			if e.team==t and e.kind=="house" and e.built<1 and not crew.any(func(w): return w.order=="build" and w.target==e.id):
				s.assign(worker,e)
				free=[]
				break
		var need=-1
		if not b and (urgent or style!=1 or crew.size()>=3 or sec>45): need=4
		elif cap[0]>=cap[1]-(0 if urgent else 1) and cap[1]<R.LIMIT and not s.all.values().any(func(e):return e.team==t and e.kind=="house" and e.k==1 and e.built<1): need=1
		elif urgent: need=-1
		elif style==4 and h.level==3 and sec>175 and not s.building(t,6,false): need=6
		elif sec>235 and not s.building(t,3,false): need=3
		elif sec>300 and h.level>=2 and not s.building(t,5,false): need=5
		elif sec>350 and team.scrap<80 and not s.building(t,2,false): need=2
		elif level and h.level==3 and sec>450 and threat and not s.building(t,6,false): need=6
		if free and need>=0 and (need in [1,4] or team.cash>=R.BUILD[need][1]+30): plan(s,need,worker)
	if urgent: return
	var saving=b and h.level<3 and sec>=plan_row[2+h.level] and not h.upgrade and (not threat or men.size()>=3)
	if saving and s.enqueue(h,"up"): saving=false
	# The pricier mixed pair gets its ranged support before the fourth worker.
	var reinvest=(style==3 or (style==2 and not mixed_heavy)) and team.made>=1 and crew.size()==3
	if b and h.jobs.is_empty() and crew.size()<goal and not saving and (reinvest or team.made>=2 or sec>=88) and (team.made>=3 or crew.size()<4 or sec>=125):
		if (not threat or not men.is_empty()) and (sec<600 or crew.size()<4): s.enqueue(h,"train",0)
	if b and b.built>=1:
		if b.level==1 and team.made>=4 and team.cash>=100 and not saving and crew.size()>=5: s.enqueue(b,"up")
		elif b.level==2 and h.level==3 and team.cash>=190: s.enqueue(b,"up")
		if not b.jobs and (not saving or team.scrap<65 or men.is_empty()):
			var k=[1,2,1,3,2,4,1][cycle%7]
			if style==0: k=[1,1,2,1,3,4][cycle%6]
			if team.side==0 and cycle>1 and cycle%4==0: k=1
			if style==4: k=[1,2,2,3,4][cycle%5]
			if style==2 and not mixed_heavy: k=[1,1,2,2,3,1,4][cycle%7]
			if style==3:
				k=[1,1,2][cycle%3] if h.level==1 else [3,2,1,3,4,1][cycle%6]
				if h.level>=2 and not men.any(func(u):return u.k==3): k=3
			if level==2 and ranged>sec and cycle%4==0: k=3
			# Avoid replacing cheap frontline units with expensive support when outnumbered.
			if k in [3,4] and men.size()<2 and style!=3: k=1
			if R.MEN[h.side][k][6]>h.level: k=1
			if s.enqueue(b,"train",k): cycle+=1
			elif k>1 and (threat or cap[1]-cap[0]==1 or sec>760) and s.enqueue(b,"train",1): cycle+=1
	var shop=s.building(t,5)
	if shop and not shop.jobs and not saving and team.cash>=110:
		for k in [1,2,3,4]:
			if s.enqueue(shop,"tech",k): break

func dispatch(s,team,men,threat,urgent,sec):
	var h=team.hq
	var guard=[]
	var enemy=s.teams[1-t].hq
	var can_finish=level and s.visible(t,enemy.p) and men.filter(func(u):return u.p.distance_to(enemy.p)<13).size()>=2
	for u in men:
		if u.order=="occupy" and s.zones[u.station].owner==t and not u.focus and sec-s.zones[u.station].changed>8:
			s.reset(u,"idle")
		if can_finish and u.p.distance_to(enemy.p)<13 and u.target!=enemy.id:
			s.attack(u,enemy)
		elif u.order=="idle" and not u.focus and u.guard_post==Vector2.ZERO: guard.append(u)
	# Keep a home reserve and break a takeover before attempting a siege.
	var reserve=1 if men.size()>=4 and wave>0 else 0
	if threat: reserve=maxi(reserve,2)
	if s.leader==1-t: reserve=1 if urgent else 0
	if guard.size()<=reserve: return
	guard.sort_custom(func(a,b):return a.p.distance_squared_to(h.p)<b.p.distance_squared_to(h.p))
	guard=guard.slice(reserve)
	var open=[]
	for i in 3:
		if s.zones[i].owner!=t: open.append(i)
	if not open.is_empty() and sec>=objective_at and (wave>0 or s.leader==1-t):
		var target=open[rng.randi_range(0,open.size()-1)]
		if 0 in open and (style==1 or team.cash<60): target=0
		# When income dries up, take the last flag or reopen the market
		# with the available fighter instead of waiting for a full wave.
		var late_claim=sec>=780 and not threat and (open.size()==1 or (0 in open and team.cash<R.MEN[h.side][1][0]))
		if late_claim or s.leader==1-t or (wave and sec+18<next_wave and guard.size()>=2):
			var count=mini(guard.size(),4 if s.leader==1-t else 2)
			s.occupy(guard.slice(0,count),target,true)
			objective_at=sec+[33,23,16][level]
			return
	var size=2 if not wave else mini(7,3+wave)
	if sec>620: size=3 if sec<900 else 2
	if sec<next_wave or not guard or (guard.size()<size and sec<next_wave+(25 if not wave else 45)): return
	# The first destination is a commitment. Adapt only to public flags,
	# our own funds and contacts the team has actually seen.
	var route=[0,2,1,1,2][style]
	if s.condition and style in [1,3]: route=s.condition
	var why="Старт: "+STYLES[style]
	if wave:
		route=last_route
		if open.size()==1:
			route=open[0]
			why="Остался один чужой или нейтральный флаг"
		elif 0 in open and team.cash<45:
			route=0
			why="Не хватает денег, Рынок свободен для захвата"
		elif pressure[last_route]>2.5:
			route=pressure.find(pressure.min())
			why="На прошлом маршруте замечен отряд"
		elif style==2 and s.zones[1].owner==t:
			route=0 if pressure[0]<pressure[2] else 2
			why="Радио наше, идём по менее занятому флангу"
		elif open and (last_route not in open or rng.randf()<0.45):
			route=open[rng.randi_range(0,open.size()-1)]
			why="Перенос атаки на неподконтрольный район"
	else:
		first_wave=sec
		first_route=route
	if last_route!=route:
		change_log.append([sec,route,why])
		last_route=route
	s.lane(guard,route,true)
	wave+=1
	next_wave=sec+[94,72,61][level]+rng.randi_range(-12,12)-(16 if sec>=780 else 0)
