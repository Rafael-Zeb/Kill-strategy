extends RefCounted

const R = preload("res://game/rules.gd")
const STEP = 0.1
var all = {}
var teams = []
var grid = AStarGrid2D.new()
const Perimeter=preload("res://game/perimeter.gd")
var forts=[null,null]
var walls={}
var breaches=[]
var rebuilds=[]
var turning=[]
var condition=0
var map_seed=0
var fallen_towers=[-1.0,-1.0]
var restored=[]
var fort_revision=0
var street_rects=[]

func nav(t):
	return forts[1-t].nav if forts[1-t] else grid

func target(id):
	return walls.get(id) if id<0 else all.get(id)

func blocked(a,b,sniper=-1):
	for t in 2:
		if forts[t] and t!=sniper and forts[t].blocks(a,b): return true
	return false

func can_hit(e,victim):
	if victim.kind=="wall":
		if not victim.street and forts[victim.team].outside(e.p): return false
		return clear_street(e.p,victim.p) if victim.street else true
	if blocked(e.p,victim.p,e.team if e.kind=="house" and e.k==6 else -1): return false
	return clear_street(e.p,victim.p)

var tick = 0
var time = 0.0
var winner = -1
var victory=""
var zones=[]
var leader=-1
var control_ticks=0
var market_ticks=0
var serial = 0
var job_serial = 0
var revision = 0
var plan_revision=-1
var plans=[]
var site_cache={}
var events = []
var history = []
var seen = []
var sight = []
var sight_positions=[]
var masks={}
var brains = []
var buckets = {}
var intruders=[[],[]]
var reason = ""
var worker_cost=R.WORKER[0]
var contact=-1
var first_loss=-1
var early_loser=-1

func _init(faction=0, difficulty=1, sparring=-1, variant=0, seed_value=0):
	condition=variant
	map_seed=seed_value
	for p in R.DISTRICTS:
		zones.append({"p":p,"owner":-1,"claim":-1,"progress":0.0,"ticks":0,"decay":false,"contested":false,"changed":-10.0})
	grid.region = Rect2i(Vector2i.ZERO,R.SIZE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for rect in R.TERRAIN:
		grid.fill_solid_region(rect,true)
		street_rects.append(AABB(Vector3(rect.position.x-0.5,0,rect.position.y-0.5),Vector3(rect.size.x,1,rect.size.y)))
	for i in 2:
		teams.append(dict_team(faction if i==0 else 1-faction))
		seen.append(Image.create_empty(R.SIZE.x,R.SIZE.y,false,Image.FORMAT_R8))
		sight.append(Image.create_empty(R.SIZE.x,R.SIZE.y,false,Image.FORMAT_R8))
		# Mirrored bank and scrapyard deposits on each side of the three districts.
		var z=R.BASE[i].y
		resource(0,Vector2(22,z),1800)
		resource(1,Vector2(38,z),1400)
		resource(0,Vector2(17,R.MID+(8 if i==0 else -8)),1200)
		var dz=1 if i==0 else -1
		var distance=8 if not condition else 7+posmod(map_seed,2)
		resource(1,Vector2(32 if condition==2 else 43,R.MID+distance*dz),900)
		if condition: resource(0,Vector2(32 if condition==1 else 43,R.MID+distance*dz),650)
	for i in 2:
		var b = house(i,0,R.BASE[i],true)
		teams[i].hq = b
		for j in 2:
			var u = recruit(b,0)
			u.p=b.p+Vector2(-3.4 if j==0 else 3.4,0)
			assign(u,nearest(u,"node",j))
		brains.append(preload("res://game/brain.gd").new(i,sparring if i==0 else difficulty,teams[i].side))
		if map_seed:
			var opening_rng=RandomNumberGenerator.new()
			opening_rng.seed=map_seed*31+teams[i].side
			var roll=opening_rng.randi_range(0,99)
			for index in brains[i].WEIGHTS.size():
				roll-=brains[i].WEIGHTS[index]
				if roll<0:
					brains[i].configure(index,map_seed*17+teams[i].side)
					break
	refresh_sight()
	sample()

func dict_team(side):
	return {"side":side,"cash":R.START_CASH,"scrap":R.START_SCRAP,"remainder":[0,0],"levels":[1,1,1,1,1],
		"spawns":0,"hq":null,"tower":null,"earned":[0,0],"made":0,"lost":0,"razed":0,"peak":0,"warning":-100,"captain":null,"rejoin":0.0,"calls":0,"captains":0}

func entity(t,kind,k,p,radius,hp):
	serial += 1
	var e = {"id":serial,"team":t,"side":teams[t].side if t>=0 else -1,"kind":kind,
		"k":k,"p":p,"r":radius,"hp":hp,"maxhp":hp,"level":1,"hit":-2.0,"strike":-2.0,
		"celebrate":-3.0,"angle":0.0,"cool":0.0,"focus":0,"charge":0.0,"last_seen":-100}
	all[serial] = e
	return e

func resource(k,p,n):
	var e = entity(-1,"node",k,p,1.35,n)
	block(e,true)

func block(e,value):
	footprint(grid,e.p,e.r,value)
	for fort in forts:
		if fort: footprint(fort.nav,e.p,e.r,value)
	revision+=1

func footprint(map,p,r,value):
	var d = ceili(r)
	for x in range(-d,d+1):
		for y in range(-d,d+1):
			if Vector2(x,y).length() < r+0.25:
				var q = Vector2i(p)+Vector2i(x,y)
				if map.is_in_boundsv(q): map.set_point_solid(q,value)

func house(t,k,p,ready):
	var a = R.BUILD[k]
	var e = entity(t,"house",k,p,a[5],a[3])
	e.built = 1.0 if ready else 0.0
	if not ready: e.hp *= 0.2
	e.jobs = []
	e.upgrade = null
	e.rally = Vector2.ZERO
	e.lane = -1
	if k==6: teams[t].tower=e
	block(e,true)
	return e

func free_cell(p,map=grid,front=-1,side_sign=0):
	var cell = Vector2i(p.round()).clamp(Vector2i.ONE,R.SIZE-Vector2i.ONE)
	if not map.is_point_solid(cell) and (not side_sign or (cell.y-front)*side_sign>0): return cell
	var best = cell
	var distance = INF
	for d in range(1,10):
		for x in range(-d,d+1):
			for y in range(-d,d+1):
				var q = cell+Vector2i(x,y)
				if side_sign and (q.y-front)*side_sign<=0: continue
				if map.is_in_boundsv(q) and not map.is_point_solid(q):
					var cost = Vector2(q).distance_squared_to(p)
					if cost<distance:
						best = q
						distance = cost
		if distance<INF: break
	return best

func recruit(b,k):
	var t = b.team
	var team = teams[t]
	var a = R.MEN[b.side][k]
	var lvl = team.levels[k]
	var hp = R.health(b.side,k,lvl)
	var dir=Vector2.from_angle(team.spawns*2.39)
	dir.y*=1 if t==0 else -1
	team.spawns+=1
	var spawn=b.p+(dir*(b.r+1.25) if k else Vector2(-3.4,0))
	# A forward barracks must never spawn a soldier inside a hostile gate,
	# even if the nearest unoccupied square lies on the other side.
	var fort=forts[1-t]
	var front=R.FRONT[1-t]
	var side_sign=signi(roundi(b.p.y)-front) if fort else 0
	var cell=free_cell(spawn,nav(t),front,side_sign)
	var u = entity(t,"man",k,Vector2(cell),0.54 if k==3 else 0.37,roundi(hp))
	u.merge({"level":lvl,"speed":a[4],"pace":a[4],"hits":0,"last_victim":0,"yield_pct":100,
		"order":"idle","target":0,"work":0.0,"slow":0.0,"load":0,"goods":0,
		"route":[],"path":PackedVector2Array(),"goal":Vector2i(-1,-1),"rev":-1,
		"leaving":false,"captain":false,"buff":-1.0,"cast":-100.0,"entry":null,"entry_rev":-1,"egress":null,"station":-1,"retry":0,"warned":-100,"defending":false,"guard_post":Vector2.ZERO,"moving":false,"patrol":Vector2.ZERO,"walk":0.0,"dest":u.p,"returning":false,"resume":0,"transfer_target":0},true)
	if k:
		team.made += 1
		team.peak = maxi(team.peak,army(t).size())
	if b.lane>=0: lane([u],b.lane)
	elif b.rally!=Vector2.ZERO: move(u,b.rally)
	return u

func captain_lock(t):
	var team=teams[t]
	if team.captain: return "Лидер уже в бою"
	if team.hq.level<2: return "Нужен штаб II"
	if time<team.rejoin: return "Возвращение через %d с"%ceili(team.rejoin-time)
	var pop=population(t)
	if pop[0]>=pop[1]: return "Нужна ещё одна койка"
	if team.cash<R.CAPTAIN_PRICE: return "Нужно $%d"%R.CAPTAIN_PRICE
	return ""

func hire_captain(t):
	reason=captain_lock(t)
	if reason or not pay(t,R.CAPTAIN_PRICE,0): return null
	var team=teams[t]
	# Same infantry upgrades and collision as a line fighter; the extra
	# cost buys a tactical call, not a secretly stronger attack.
	var u=recruit(team.hq,1)
	u.captain=true
	team.captain=u
	team.captains+=1
	return u

func chorus_members(t):
	var u=teams[t].captain
	if not u: return []
	var group=army(t).filter(func(v):return v.p.distance_to(u.p)<=R.SQUAD_RADIUS and not blocked(u.p,v.p) and clear_street(u.p,v.p))
	group.sort_custom(func(a,b):return a.p.distance_squared_to(u.p)<b.p.distance_squared_to(u.p))
	return group.slice(0,R.SQUAD_LIMIT)

func call_squad(t):
	var u=teams[t].captain
	if not u or time<u.cast+R.RECAST: return false
	var group=chorus_members(t)
	if not group: return false
	for member in group: member.buff=time+R.DURATION
	u.cast=time
	teams[t].calls+=1
	events.append(["call",u.p,t,u.side,group.size()])
	return true

func units(t,k=-1):
	var out = []
	for e in all.values():
		if e.team==t and e.kind=="man" and (k<0 or e.k==k): out.append(e)
	return out

func army(t):
	return units(t).filter(func(e): return e.k!=0)

func building(t,k,ready=true):
	for e in all.values():
		if e.team==t and e.kind=="house" and e.k==k and (not ready or e.built>=1): return e
	return null

func population(t):
	var n = 0
	var cap = R.BASE_CAP[teams[t].hq.level]
	for e in all.values():
		if e.team!=t: continue
		if e.kind=="man": n+=R.POP[e.k]
		else:
			if e.k==1 and e.built>=1: cap+=R.SQUAT[e.level]
			for j in e.jobs:
				if j.type=="train": n+=R.POP[j.k]
	return [n,mini(cap,R.LIMIT)]

# Only explicit orders on a resource may send a worker across the crossing.
func supply(u,k,known_only=true):
	var best=null
	var distance=INF
	var start=free_cell(u.p)
	for e in all.values():
		if e.kind!="node" or e.k!=k: continue
		if known_only and not explored(u.team,e.p): continue
		if e.hp<=0: continue
		if (e.p.y-R.MID)*(1 if u.team==0 else -1)<=0: continue
		var d=u.p.distance_squared_to(e.p)
		if d>=distance: continue
		var end=free_cell(e.p.move_toward(u.p,e.r+0.6))
		if nav(u.team).get_id_path(start,end).is_empty(): continue
		best=e
		distance=d
	return best

func nearest(u,kind,k,visible_only=false):
	var best = null
	var distance = INF
	for e in all.values():
		if e.kind!=kind or e.k!=k or e.hp<=0: continue
		if kind=="house" and (e.team!=u.team or e.built<1): continue
		if visible_only and not explored(u.team,e.p): continue
		var d = u.p.distance_squared_to(e.p)
		if d<distance:
			distance = d
			best = e
	return best

func pay(t,g,w):
	if teams[t].cash<g or teams[t].scrap<w:
		reason = "Не хватает ресурсов"
		return false
	teams[t].cash -= g
	teams[t].scrap -= w
	return true

func build_lock(t,k):
	if k<1 or k>=R.BUILD.size(): return "Недоступно"
	if k==6:
		if teams[t].hq.level<3: return "Вышка появится со штабом III"
		if building(t,6,false): return "Уже есть вышка"
	if teams[t].hq.level<R.BUILD[k][6]: return "Нужен штаб II"
	return ""

func plan_yard(t):
	# A private grid keeps placement previews from changing live paths. Test
	# against the final gates and tower even before the first HQ upgrade.
	var yard=AStarGrid2D.new()
	yard.region=Rect2i(15,R.FRONT[0] if t==0 else 5,31,18)
	yard.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	yard.update()
	for y in range(yard.region.position.y,yard.region.end.y):
		for x in range(15,46):
			if grid.is_point_solid(Vector2i(x,y)): yard.set_point_solid(Vector2i(x,y))
	for span in R.fence_runs(3):
		yard.fill_solid_region(Rect2i(span.x,R.FRONT[t],span.y-span.x+1,1),true)
	footprint(yard,R.TOWER_SITE[t],R.BUILD[6][5],true)
	return yard

func entries_open(t,k,p):
	if plan_revision!=revision:
		plans=[plan_yard(0),plan_yard(1)]
		site_cache.clear()
		plan_revision=revision
	var key=Vector3i(int(p.x),int(p.y),k)
	if site_cache.has(key): return site_cache[key]
	var yard=plans[t]
	var approach=Vector2i(30,R.BASE[t].y+(-3 if t==0 else 3))
	var radius=R.BUILD[k][5]
	footprint(yard,p,radius,true)
	var ok=not yard.is_point_solid(approach)
	for x in R.GATES:
		if not ok or yard.get_id_path(approach,Vector2i(x,R.FRONT[t])).is_empty():
			ok=false
			break
	footprint(yard,p,radius,false)
	site_cache[key]=ok
	return ok

func site(t,k,p):
	var lock=build_lock(t,k)
	if lock: return lock
	var a = R.BUILD[k]
	if k==6 and p!=R.TOWER_SITE[t]: return "У вышки постоянное место"
	for side in 2:
		if k==6 and side==t: continue
		if absf(p.y-R.FRONT[side])<a[5]+0.6: return "Здесь пройдёт ограждение"
		if p.distance_to(R.TOWER_SITE[side])<a[5]+R.BUILD[6][5]+0.65: return "Площадка вышки"
	if not visible(t,p): return "Разведайте территорию"
	if absf(p.y-R.MID)<5+a[5]:
		return "Оставьте проезд на перекрёстке"
	if free_cell(p)!=Vector2i(p) or p.x<a[5]+1 or p.y<a[5]+1 or p.x>R.SIZE.x-a[5]-1 or p.y>R.SIZE.y-a[5]-1: return "Здесь нельзя строить"
	for rect in R.TERRAIN:
		if Rect2(rect).grow(a[5]+0.6).has_point(p+Vector2(0.5,0.5)): return "Мешает застройка"
	for e in all.values():
		if e.kind!="man" and p.distance_to(e.p)<a[5]+e.r+0.65: return "Место занято"
		if e.kind=="man" and e.team!=t and p.distance_to(e.p)<a[5]+e.r: return "Место занято"
	if k!=6 and (p.y>R.FRONT[0] or p.y<R.FRONT[1]):
		if not entries_open(0 if p.y>R.MID else 1,k,p): return "Оставьте проход от штаба к воротам"
	return ""

func build_cost(t,k):
	if k==4 and building(t,4,false): return R.SECOND_BARRACKS
	return R.BUILD[k].slice(1,3)

func build(t,k,p,workers):
	p = p.round()
	reason = site(t,k,p)
	if reason!="" or k==0: return null
	workers=workers.filter(func(u):return u.team==t and u.k==0 and u.kind=="man" and all.has(u.id))
	if workers.is_empty():
		reason = "Нужен рабочий"
		return null
	var quote=build_cost(t,k)
	if not pay(t,quote[0],quote[1]): return null
	var b = house(t,k,p,false)
	for u in workers:
		if u.team==t and u.k==0 and u.kind=="man": assign(u,b)
	return b

func cost(b,type,k=0):
	if type=="train":
		var a = R.MEN[b.side][k]
		var lvl=b.level
		var cash=a[0] if k else worker_cost
		if not k and units(b.team,0).is_empty() and b.jobs.is_empty(): cash=0
		return [cash,0,R.training(b.side,k,lvl)]
	if type=="tech": return R.TECH[mini(1,teams[b.team].levels[k]-1)]
	return R.UPGRADES[b.k][mini(1,b.level-1)]

func allowed(b,type,k):
	var team = teams[b.team]
	if b.built<1: return "Идёт строительство"
	if type!="up" and b.jobs.size()>=5: return "Очередь заполнена"
	if type=="train":
		if b.k!=(0 if k==0 else 4): return "Нужно другое здание"
		if team.hq.level<R.MEN[b.side][k][6]: return "Нужен штаб %d"%R.MEN[b.side][k][6]
		var pop = population(b.team)
		if k==0:
			var workers=units(b.team,0).size()+b.jobs.filter(func(j):return j.type=="train").size()
			if workers>=R.CREW_LIMIT: return "Лимит рабочих"
			if workers==0: return ""
		if pop[0]+R.POP[k]>pop[1]: return "Постройте сквот" if pop[1]<R.LIMIT else "Лимит района"
	elif type=="tech":
		if b.k!=5 or team.levels[k]>=3: return "Максимум"
		if team.hq.level<=team.levels[k]: return "Нужен штаб III"
		for e in all.values():
			if e.team==b.team and e.kind=="house" and e.k==5:
				for job in e.jobs:
					if job.type=="tech" and job.k==k: return "Уже изучается"
	else:
		if b.level>=3: return "Максимум"
		if b.k!=0 and not (b.k==4 and b.level==1) and team.hq.level<=b.level: return "Улучшите штаб"
		if b.upgrade: return "Уже улучшается"
	return ""

func enqueue(b,type,k=0):
	reason = allowed(b,type,k)
	if reason!="": return false
	var c = cost(b,type,k)
	if not pay(b.team,c[0],c[1]): return false
	job_serial += 1
	var job={"id":job_serial,"type":type,"k":k,"left":c[2],"total":c[2],"price":c}
	if type=="up": b.upgrade=job
	else: b.jobs.append(job)
	return true

func cancel(b,job_id=-1):
	var j
	if job_id<0:
		if b.jobs: job_id=b.jobs.back().id
		if b.upgrade: job_id=maxi(job_id,b.upgrade.id)
	if b.upgrade and b.upgrade.id==job_id:
		j=b.upgrade
		b.upgrade=null
	else:
		var index=b.jobs.find_custom(func(job): return job.id==job_id)
		if index<0: return
		j=b.jobs.pop_at(index)
	teams[b.team].cash += j.price[0]
	teams[b.team].scrap += j.price[1]

func fortify(h):
	var t=h.team
	for span in R.fence_runs(h.level):
		var rect=Rect2i(span.x,R.FRONT[t],span.y-span.x+1,1)
		grid.fill_solid_region(rect,true)
		if forts[1-t]: forts[1-t].nav.fill_solid_region(rect,true)
	revision+=1
	if h.level==3 and not forts[t]:
		if not building(t,6,false): house(t,6,R.TOWER_SITE[t],true)
		forts[t]=Perimeter.new(t,h.side,grid,time)
		for w in forts[t].sections: walls[w.id]=w
		fort_revision+=1
	# Units already inside stay inside. Only a new footprint under a unit
	# needs an escape; never snap it to the other side of a closing gate.
	for u in all.values():
		if u.kind!="man": continue
		var map=nav(u.team)
		if not map.is_point_solid(Vector2i(u.p.round())): continue
		if h.level==2:
			u.p=Vector2(free_cell(u.p,map))
		else:
			var dest=u.p
			if absf(u.p.y-R.FRONT[t])<=0.5:
				var inward=(1 if t==0 else -1)
				dest.y=R.FRONT[t]+(inward if (u.p.y-R.FRONT[t])*inward>0 else -inward)
			var side_sign=signi(roundi(dest.y)-R.FRONT[t]) if u.team!=t else 0
			u.egress=Vector2(free_cell(dest,map,R.FRONT[t],side_sign))

func break_wall(w,attacker):
	var t=w.team
	forts[t].open(w,time)
	if w.street:
		for x in range(int(w.a.x),int(w.b.x)+1):
			var cell=Vector2i(x,R.FRONT[t])
			grid.set_point_solid(cell,false)
			if forts[1-t]: forts[1-t].nav.set_point_solid(cell,false)
		breaches.append([time,t,w.id,w.first_hit])
		turning=[time,"%s: пролом в обороне — путь к штабу открыт"%R.SIDE[w.side]]
	walls.erase(w.id)
	revision+=1
	fort_revision+=1
	events.append(["ruin",w.p,t,w.id])

func raise_level(e):
	e.level+=1
	var hp=R.BUILD_HP[e.k][e.level-1] if e.kind=="house" else R.health(e.side,e.k,e.level)
	e.hp+=hp-e.maxhp
	e.maxhp=hp
	if e.kind=="house":
		if e.k==0: fortify(e)
		if e.k==4:
			# Preserve the completed fraction, including the active recruit.
			for j in e.jobs:
				var duration=R.training(e.side,j.k,e.level)
				j.left*=duration/j.total
				j.total=duration

func production(b):
	if b.upgrade:
		b.upgrade.left-=STEP
		if b.upgrade.left<=0.0001:
			b.upgrade=null
			raise_level(b)
			events.append(["ready",b.p,b.team])
	if b.jobs.is_empty(): return
	var j = b.jobs[0]
	var rate=R.job_rate(b,j.type,zones[2].owner)
	j.left -= STEP*rate
	if j.left>0.0001: return
	b.jobs.pop_front()
	# Keep sub-tick work across a continuous queue, never across idle time.
	if b.jobs and j.type=="train": b.jobs[0].left+=minf(0,j.left)
	match j.type:
		"train":
			var u=recruit(b,j.k)
			if not j.k and b.rally==Vector2.ZERO:
				var resource=supply(u,0)
				if resource: assign(u,resource)
		"tech":
			teams[b.team].levels[j.k]+=1
			for u in units(b.team,j.k): raise_level(u)
	events.append(["ready",b.p,b.team])

func reset(u,order):
	u.transfer_target=0
	u.pace=u.speed
	u.order=order
	u.station=-1
	u.entry=null
	u.entry_rev=-1
	u.retry=0
	u.guard_post=Vector2.ZERO
	u.defending=false
	u.target=0
	u.focus=0
	u.charge=0
	u.work=0
	u.route=[]
	u.goal=Vector2i(-1,-1)
	u.returning=false

func assign(u,e):
	var job="gather" if e.kind=="node" else "build"
	if u.order==job and u.target==e.id: return
	var switching=u.k==0 and u.order in ["gather","build"] and u.target!=e.id
	if e.kind=="house" and u.order=="gather": u.resume=u.target
	elif e.kind=="node": u.resume=0
	reset(u,job)
	u.target=e.id
	u.transfer_target=e.id if switching else 0
	u.returning=u.load>0
	if not u.returning and e.kind=="node": u.goods=e.k

func move(u,p,order="move"):
	reset(u,order)
	u.patrol=u.p
	u.dest=p

func occupy(group,index,together=false):
	for u in group:
		if not u.k: continue
		move(u,R.DISTRICTS[index]+Vector2.from_angle(2.4*u.id)*1.25,"occupy")
		u.station=index
	if together: match_pace(group)

func match_pace(group):
	var pace=INF
	for u in group: pace=minf(pace,u.speed)
	for u in group: u.pace=pace

func lane(group,index,together=false):
	for u in group:
		var path=R.route(index,u.team)
		var heading=1 if u.team==0 else -1
		var lateral=sin(2.4*u.id)*1.0
		var route_points=[]
		for p in path:
			if p!=R.BASE[1-u.team] and (u.p.y-p.y)*heading < -0.5: continue
			if p==R.BASE[1-u.team]: route_points.append(p)
			else: route_points.append(p+Vector2(lateral,0))
		move(u,route_points.pop_front(),"advance")
		u.route=route_points
		u.station=index
	if together: match_pace(group)

func attack(u,e):
	if e.team!=1-u.team or e.hp<=0 or R.protected_building(e): return false
	# Keep the HQ as the march destination if the tower falls en route.
	move(u,R.BASE[e.team] if e.kind in ["house","wall"] else e.p,"attack")
	u.target=e.id
	return true

func siege_target(u,hq):
	var tower=teams[hq.team].tower
	if tower and visible(u.team,tower.p) and can_hit(u,tower):
		if u.p.distance_to(tower.p)-tower.r<=u.p.distance_to(hq.p)-hq.r:
			return tower
	return hq

func walk_to(u,p,reach,leg_rate=1.0):
	if u.p.distance_to(p)<=reach: return true
	# Aim at the near edge of a solid destination, not its blocked center.
	var aim = p.move_toward(u.p,maxf(0,reach-0.65))
	var enemy_fort=forts[1-u.team]
	# One-way egress: a unit already behind an enemy wall can take a
	# friendly-gate path OUT. No grid mutation other units could follow.
	var outward=enemy_fort and not enemy_fort.outside(u.p) and enemy_fort.outside(p)
	if outward!=u.leaving:
		u.rev=-1
		u.leaving=outward
	var map=grid if outward else nav(u.team)
	var end = free_cell(aim,map)
	if u.retry>tick and u.rev==revision and end==u.goal: return false
	if end!=u.goal or u.rev!=revision or u.path.is_empty():
		u.goal=end
		u.rev=revision
		u.retry=0
		var start=free_cell(u.p,map)
		u.path=map.get_point_path(start,end,false)
		if u.path.is_empty():
			# A solid target can be accessible from another face.
			for axis in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
				var option=free_cell(p+axis*reach,map)
				if option==end or Vector2(option).distance_to(p)>reach+0.25: continue
				u.path=map.get_point_path(start,option,false)
				if not u.path.is_empty(): break
		if u.path.is_empty():
			u.retry=tick+10
			if u.team==0 and tick-u.warned>=100 and u.order in ["move","patrol","advance","retreat","occupy"]:
				u.warned=tick
				events.append(["blocked",u.p,u.team])
			return false
		if u.path.size()>1: u.path.remove_at(0)
	var step = (u.speed if u.focus else u.pace)*leg_rate*STEP*(0.8 if u.slow>time else 1.0)
	var next = u.path[0]
	if u.path.size()==1 and next==Vector2(end) and Vector2(end).distance_to(aim)<0.7 and map.is_in_boundsv(Vector2i(aim.round())) and not map.is_point_solid(Vector2i(aim.round())):
		next=aim
	if not u.side and u.buff>time: step*=R.CHORUS_SPEED
	u.angle=atan2(next.x-u.p.x,next.y-u.p.y)
	var next_p=u.p.move_toward(next,step)
	if not outward and enemy_fort and enemy_fort.blocks(u.p,next_p):
		# A path can turn diagonally from a fractional cell near a post.
		next_p=u.p.move_toward(u.p.round(),step)
		u.rev=-1
	u.p=next_p
	u.moving=true
	u.walk+=step
	if u.p.distance_to(next)<0.02:
		if u.path.size()>1: u.path.remove_at(0)
		else:
			return u.p.distance_to(p)<=reach+0.05 or (reach<0.7 and map.is_point_solid(Vector2i(p.round())) and next==Vector2(end))
	return false

func finish_job(u):
	var old=all.get(u.resume)
	u.resume=0
	reset(u,"idle")
	if old: assign(u,old)

func gather_slot(u):
	var rank=0
	for other in all.values():
		if other.id==u.id: break
		if other.kind=="man" and other.order=="gather" and other.target==u.target: rank+=1
	return rank

func deliver(u,depot):
	var team=teams[u.team]
	var bonus=R.DEPOT_PCT[depot.level] if depot.k==2 and u.goods==1 else 0
	if u.goods==0:
		for h in all.values():
			if h.team==u.team and h.kind=="house" and h.k==3 and h.built>=1:
				bonus=maxi(bonus,R.DEPOT_PCT[h.level])
	# Carry fractional percentages between deliveries, never discard small bonuses.
	var scaled=u.load*u.yield_pct*(100+bonus)+team.remainder[u.goods]
	var amount=int(scaled/10000)
	team.remainder[u.goods]=scaled%10000
	team.earned[u.goods]+=amount
	if u.goods==0: team.cash+=amount
	else: team.scrap+=amount
	u.load=0
	u.returning=false

func labor(u):
	var e = all.get(u.target)
	# Only the first outbound leg to an explicitly changed worksite is sped up.
	# A laden worker first deposits the old cargo at the ordinary hauling pace.
	var transit=R.WORK_TRANSFER_SPEED if e and u.transfer_target==e.id else 1.0
	if u.order=="build":
		if e==null or e.built>=1:
			finish_job(u)
			return
		# An axial approach can finish at a free cell centre 3.0 away
		# from a barracks whose work radius is 2.8. Move the final fraction
		# INSIDE THE SAME FREE CELL. This cannot cross a wall or extend
		# the build/hit radius and does not change ordinary troop routing.
		var reach=e.r+1.0
		var distance=u.p.distance_to(e.p)
		if distance>reach and distance<=reach+0.38:
			var edge=e.p.move_toward(u.p,reach-0.01)
			var map=nav(u.team)
			var cell=Vector2i(u.p.round())
			if Vector2i(edge.round())==cell and map.is_in_boundsv(cell) and not map.is_point_solid(cell):
				var to=u.p.move_toward(edge,u.pace*STEP*transit)
				u.walk+=u.p.distance_to(to)
				u.angle=atan2(to.x-u.p.x,to.y-u.p.y)
				u.p=to
				u.moving=true
				if u.p.distance_to(e.p)>reach: return
		if walk_to(u,e.p,reach,transit):
			u.transfer_target=0
			u.strike=time
			var add = minf(1-e.built,STEP/R.BUILD[e.k][4])
			e.built+=add
			if e.built>0.999999: e.built=1.0
			e.hp=minf(e.maxhp,e.hp+e.maxhp*0.8*add)
			if e.built>=1:
				if e.hit<0: e.hp=e.maxhp
				if e.k==6:
					rebuilds.append([time,e.team])
					if fallen_towers[e.team]>=0: restored.append(time-fallen_towers[e.team])
				events.append(["ready",e.p,u.team])
				finish_job(u)
		return
	if u.returning:
		var base=teams[u.team].hq
		var depot=nearest(u,"house",3-u.goods)
		if depot and u.p.distance_to(depot.p)-depot.r<=u.p.distance_to(base.p)-base.r: base=depot
		if walk_to(u,base.p,base.r+1):
			deliver(u,base)
			if e and e.kind=="node": u.goods=e.k
		return
	if not e or e.hp<=0:
		u.transfer_target=0
		transit=1.0
		e=supply(u,u.goods)
		if not e:
			reset(u,"idle")
			return
		u.target=e.id
		u.work=0
	# Spread workers along the frontage; the inner walking distance stays the same.
	var slot=gather_slot(u)
	var dy=[0.0,-0.83,0.83,-1.56,1.56][slot%5]
	var pickup=e.p+Vector2(0,dy if u.team==0 else -dy)
	if walk_to(u,pickup,e.r+0.95,transit):
		u.transfer_target=0
		u.strike=time
		u.work+=STEP
		if u.work>=7.0999:
			u.work=0
			u.load=mini(e.hp,R.CARGO[e.k])
			u.yield_pct=R.YIELD_PCT[mini(slot,5)]
			e.hp-=u.load
			u.goods=e.k
			u.returning=true
			if e.hp<=0:
				block(e,false)
				all.erase(e.id)

func explored(t,p):
	var q = Vector2i(p.round())
	return grid.is_in_boundsv(q) and seen[t].get_pixelv(q).r>0

func visible(t,p):
	var q = Vector2i(p.round())
	return grid.is_in_boundsv(q) and sight[t].get_pixelv(q).r>0

func refresh_sight():
	var positions=[]
	for e in all.values():
		if e.team<0: continue
		var radius=13 if e.kind=="house" and e.k==0 else (10 if e.kind=="house" else R.VISION)
		if e.p.x<22 and absf(e.p.y-R.MID)<14: radius=8 if e.kind=="man" else 5
		if e.kind=="man" and zones[1].owner==e.team: radius+=3
		positions.append(Vector4i(roundi(e.p.x),roundi(e.p.y),e.team,radius))
	for zone in zones:
		if zone.owner>=0: positions.append(Vector4i(int(zone.p.x),int(zone.p.y),zone.owner,5))
	if positions==sight_positions: return
	sight_positions=positions
	for im in sight: im.fill(Color.BLACK)
	for q in positions:
		var r=q.w
		if not masks.has(r):
			var disk=Image.create_empty(r*2+1,r*2+1,false,Image.FORMAT_R8)
			disk.fill(Color.WHITE)
			var alpha=Image.create_empty(r*2+1,r*2+1,false,Image.FORMAT_LA8)
			for xy in range(-r,r+1):
				var span=int(sqrt(r*r-xy*xy))
				alpha.fill_rect(Rect2i(r-span,r+xy,span*2+1,1),Color.WHITE)
			masks[r]=[disk,alpha]
		var circle=masks[r]
		var rect=Rect2i(0,0,r*2+1,r*2+1)
		var dest=Vector2i(q.x-r,q.y-r)
		sight[q.z].blit_rect_mask(circle[0],circle[1],rect,dest)
		seen[q.z].blit_rect_mask(circle[0],circle[1],rect,dest)

func clear_street(a:Vector2,b:Vector2) -> bool:
	var start=Vector3(a.x,0.5,a.y)
	var finish=Vector3(b.x,0.5,b.y)
	for wall:AABB in street_rects:
		if wall.intersects_segment(start,finish)!=null: return false
	return true

func targets(e,dist):
	var best=null
	var cost=INF
	var worker=null
	var worker_distance=INF
	for other in all.values():
		if other.team!=1-e.team or other.hp<=0 or R.protected_building(other): continue
		var d=e.p.distance_to(other.p)-other.r
		if d>dist or not visible(e.team,other.p) or not can_hit(e,other): continue
		# Do not follow a courier away from an armed enemy or a siege target.
		if other.kind=="man" and not other.k:
			if d<worker_distance:
				worker_distance=d
				worker=other
			continue
		if d<cost or (d==cost and other.kind=="house" and other.k==6):
			cost=d
			best=other
	return best if best else worker

func damage(e,amt,attacker):
	if e.hp<=0 or R.protected_building(e): return
	if e.kind!="wall" and blocked(attacker.p,e.p,attacker.team if attacker.kind=="house" and attacker.k==6 else -1): return
	if e.kind in ["house","wall"] and attacker.kind=="man":
		amt*=R.STRUCTURE_DAMAGE
	elif e.kind=="man" and e.k==3:
		var ranged=attacker.kind=="house" or attacker.k in [2,4]
		if not e.side and ranged: amt*=0.8
		elif e.side and not ranged: amt*=0.85
	if e.kind=="man" and e.side==1 and e.buff>time: amt*=R.BRACE_DAMAGE
	if contact<0 and e.kind=="man" and e.k>0 and attacker.kind=="man": contact=roundi(time)
	if e.kind=="wall" and e.first_hit<0: e.first_hit=time
	e.hp-=amt
	e.hit=time
	if attacker.kind=="man":
		var skill=0
		if attacker.k==2 and not attacker.side and e.kind=="man": skill=1
		elif attacker.k==4: skill=2 if attacker.side==0 else 3
		elif attacker.k==1 and attacker.side and attacker.hits%3==0: skill=4
		elif attacker.k==2 and attacker.side and attacker.hits%4==0: skill=5
		elif attacker.k==1 and not attacker.side and e.hp+amt<e.maxhp*0.3: skill=5
		events.append(["impact",e.p,attacker.side,skill,attacker.p,attacker.k,attacker.id])
	if time-teams[e.team].warning>8:
		teams[e.team].warning=time
		events.append(["alarm",e.p,e.team])
	if e.hp>0: return
	if attacker.kind=="man": attacker.celebrate=time
	if e.kind=="wall":
		break_wall(e,attacker)
		return
	events.append(["fall" if e.kind=="man" else "ruin",e.p,e.team,e.id])
	if e.kind=="house":
		block(e,false)
		if e.k==6:
			teams[e.team].tower=null
			fallen_towers[e.team]=time
			turning=[time,"%s потеряли вышку · снайпер больше не прикрывает штаб"%R.SIDE[e.side]]
		teams[attacker.team].razed+=1
		if e.k==0:
			winner=attacker.team
			victory="hq"
			if not turning: turning=[time,"%s пробились к штабу и закончили матч"%R.SIDE[attacker.side]]
	elif e.k>0:
		if e.captain:
			teams[e.team].captain=null
			teams[e.team].rejoin=time+R.REJOIN
			events.append(["fallen_leader",e.p,e.team,e.side])
		teams[e.team].lost+=1
		if first_loss<0: first_loss=e.side
	all.erase(e.id)

func roof_bearing(e,p):
	var anchor=R.lookout_anchor(e.k,e.level)
	var roof=e.p+Vector2(anchor.x,anchor.z)
	return atan2(p.x-roof.x,p.y-roof.y)

func fire(e,victim):
	if e.kind=="house" and (e.built<1 or not R.staffed_roof(e.k,e.level)): return
	if e.cool>time+0.00001 or victim.hp<=0 or R.protected_building(victim): return
	if not can_hit(e,victim): return
	if e.kind=="house":
		e.strike=time
		e.cool=time+(R.TOWER_INTERVAL if e.k==6 else 1.5)
		damage(victim,R.TOWER_DMG[e.level] if e.k==6 else 2+e.level,e)
		var anchor=R.lookout_anchor(e.k,e.level)
		e.angle=roof_bearing(e,victim.p)
		var tip=anchor+R.LOOKOUT_TIP.rotated(Vector3.UP,e.angle)
		var origin=e.p+Vector2(tip.x,tip.z)
		events.append(["ray",origin,e.side,victim.p,6,tip.y+R.altitude(e.p.y)-R.altitude(origin.y),e.p])
		return
	var interval=R.MEN[e.side][e.k][7]
	var amount=R.power(e.side,e.k,e.level)
	e.hits+=1
	if e.k==1:
		if e.side and e.hits%3==0: e.hp=minf(e.maxhp,e.hp+1)
		elif not e.side and victim.hp<0.3*victim.maxhp: amount*=1.25
	elif e.k==2:
		if e.side and e.hits%4==0: amount+=2
		elif not e.side and victim.kind=="man": victim.slow=time+1.2
	elif e.k==4:
		if e.side:
			if e.last_victim!=victim.id or time-e.strike>interval+0.001: e.charge=0
			amount*=1+0.75*minf(1,e.charge/4)
			e.charge+=interval
		else:
			var splash=[]
			for other in all.values():
				if other.id!=victim.id and other.team==victim.team and not R.protected_building(other) and other.p.distance_to(victim.p)<=2.4 and can_hit(e,other) and clear_street(victim.p,other.p) and not blocked(victim.p,other.p):
					splash.append(other)
			splash.sort_custom(func(a,b):return a.p.distance_squared_to(victim.p)<b.p.distance_squared_to(victim.p))
			for i in mini(2,splash.size()): damage(splash[i],amount*0.4,e)
	e.strike=time
	e.last_victim=victim.id
	e.cool=time+interval
	if e.k in [2,4]: events.append(["ray",e.p,e.side,victim.p,e.k])
	damage(victim,amount,e)

func scan_base():
	for group in intruders: group.clear()
	for u in all.values():
		if u.kind!="man" or not u.k: continue
		var t=1-u.team
		if u.p.distance_squared_to(R.BASE[t])<=R.BASE_RADIUS*R.BASE_RADIUS and visible(t,u.p):
			intruders[t].append(u)

func defend(u):
	var best=null
	var score=INF
	for v in intruders[u.team]:
		if v.hp<=0 or v.p.distance_to(R.BASE[u.team])>R.BASE_RADIUS or not visible(u.team,v.p): continue
		var d=u.p.distance_to(v.p)
		if v.strike>=time-2.0: d-=6.0
		if v.id==u.focus: d-=1.0
		if d<score:
			score=d
			best=v
	return best

# Commit to one accessible face until the map changes. Test an existing
# opening first: path length, not just the straight-line distance, is decisive.
func choose_entry(u,fort):
	if u.entry_rev==revision and u.entry: return u.entry
	var map=fort.nav
	var start=free_cell(u.p,map)
	var inward=Vector2i.DOWN if fort.team==0 else Vector2i.UP
	var goal=Vector2i(R.BASE[fort.team])-inward*3
	var best=null
	var cost=INF
	for w in fort.breaches:
		for x in range(int(w.a.x),int(w.b.x)+1):
			var q=Vector2i(x,R.FRONT[fort.team])
			var path=map.get_id_path(start,q)
			if not path or path.size()>=cost: continue
			var inside=map.get_id_path(q,goal)
			if not inside: continue
			if path.size()+inside.size()<cost:
				cost=path.size()+inside.size()
				best=Vector2(q+inward)
	if best==null or cost>u.p.distance_to(Vector2(goal))+15:
		var panel_cost=INF
		for w in fort.front:
			if w.hp<=0: continue
			var face=Vector2i(w.p.round())-inward
			if Vector2(face).distance_to(u.p)>panel_cost: continue
			var path=map.get_id_path(start,face)
			if path and path.size()<panel_cost and map.get_id_path(face+inward*2,goal):
				panel_cost=path.size()
				best=w
	u.entry=best
	u.entry_rev=revision
	return best

func combat(e):
	var tower = e.kind=="house"
	if tower and (e.built<1 or not R.staffed_roof(e.k,e.level)): return false
	var reach = (6.0 if e.k==0 else 8.0) if tower else float(R.MEN[e.side][e.k][3])
	var fixed = tower or e.order=="hold"
	if not tower and e.order=="retreat": return false
	var enemy = target(e.focus)
	var fort=forts[1-e.team]
	var assail=false
	if not tower and fort and not fixed:
		var direct=target(e.target) if e.order=="attack" else null
		assail=(e.order=="advance" and e.dest==R.BASE[1-e.team]) or (e.order=="attack" and (not direct or direct.kind in ["house","wall"]))
		if direct and direct.kind=="wall" and can_hit(e,direct):
			enemy=direct
		elif assail and fort.outside(e.p):
			var entry=choose_entry(e,fort)
			# Outside defenders can interrupt a breach. Don't chase a worker.
			if not enemy or enemy.kind!="man" or not enemy.k or not can_hit(e,enemy) or e.p.distance_to(enemy.p)>R.ALERT:
				enemy=null
			if (tick+e.id)%4==0:
				var close=targets(e,reach+0.6)
				if close and close.kind=="man" and close.k: enemy=close
			if not enemy:
				if entry is Vector2:
					e.focus=0
					walk_to(e,entry,0.12)
					return true
				enemy=entry
		elif assail:
			# Do not leave a hole toward the closest edge of another panel.
			enemy=targets(e,R.VISION)
			if not enemy or (enemy.kind=="man" and not enemy.k):
				enemy=siege_target(e,teams[1-e.team].hq)
	if assail and e.order=="attack" and not target(e.target):
		e.order="advance"
		e.target=0
	if not assail and not tower and e.order=="attack":
		enemy=target(e.target)
		if enemy and enemy.kind=="house" and enemy.k==0:
			enemy=siege_target(e,enemy)
		if not enemy or not visible(e.team,enemy.p):
			e.order="advance"
			e.target=0
			enemy=null
		elif enemy.kind=="man": e.dest=enemy.p
	elif not assail and enemy and not fixed and enemy.kind=="house" and enemy.k==0:
		enemy=siege_target(e,enemy)
	if enemy and R.protected_building(enemy): enemy=null
	if enemy and not assail and (not can_hit(e,enemy) or not visible(e.team,enemy.p) or (not tower and e.order!="attack" and e.p.distance_to(enemy.p)>R.VISION)): enemy=null
	var guard=not fixed and e.order in ["idle","patrol","advance"] and (
		e.defending or e.p.distance_to(R.BASE[e.team])<=R.BASE_RADIUS)
	if guard:
		var threat=defend(e)
		if threat:
			if e.guard_post==Vector2.ZERO: e.guard_post=e.p
			e.defending=true
			enemy=threat
		elif e.defending:
			enemy=null
	if enemy==null and (tick+e.id)%4==0 and (tower or not e.defending):
		enemy=targets(e,reach if fixed else R.ALERT)
	if not enemy:
		e.focus=0
		e.charge=0
		return false
	if not tower and e.order=="idle" and e.guard_post==Vector2.ZERO:
		e.guard_post=e.p
	if not tower and e.order=="occupy" and enemy.p.distance_to(R.DISTRICTS[e.station])>maxf(reach+1,4.0):
		e.focus=0
		return false
	if enemy.id!=e.focus: e.charge=0
	e.focus=enemy.id
	e.angle=roof_bearing(e,enemy.p) if tower else atan2(enemy.p.x-e.p.x,enemy.p.y-e.p.y)
	var gap = reach+enemy.r
	if e.p.distance_to(enemy.p)<=gap+0.001 and can_hit(e,enemy) and visible(e.team,enemy.p): fire(e,enemy)
	elif fixed:
		e.focus=0
		return false
	else:
		e.charge=0
		# A defender called from around a corner must also walk into view.
		var stop=gap if can_hit(e,enemy) else 0.6
		if walk_to(e,enemy.p,stop) and e.p.distance_to(enemy.p)<=gap+0.001 and can_hit(e,enemy) and visible(e.team,enemy.p): fire(e,enemy)
	return true

func unit_step(u):
	u.moving=false
	if u.egress!=null:
		u.p=u.p.move_toward(u.egress,u.speed*STEP)
		u.moving=true
		if u.p==u.egress: u.egress=null
		return
	if u.order in ["build","gather"]:
		labor(u)
		return
	if u.k and combat(u): return
	if u.guard_post!=Vector2.ZERO:
		if walk_to(u,u.guard_post,0.5):
			u.guard_post=Vector2.ZERO
			u.defending=false
		return
	if u.order in ["idle","hold"]: return
	if u.station>=0 and u.dest.distance_to(zones[u.station].p)<2 and u.p.distance_to(zones[u.station].p)<=R.ZONE_RADIUS-0.1:
		if u.order=="advance" and zones[u.station].owner!=u.team: return
	if u.order=="occupy":
		walk_to(u,u.dest,0.65)
		return
	if walk_to(u,u.dest,0.85 if u.order=="retreat" else 0.65):
		if u.order=="patrol":
			var swap=u.dest
			u.dest=u.patrol
			u.patrol=swap
		elif not u.route.is_empty():
			u.dest=u.route.pop_front()
		else: reset(u,"idle")

func separate(u):
	# A return trip and the next outbound worker share a narrow bank entrance.
	# Avoid pushing a carrier backwards farther than its entire movement step.
	if u.order in ["gather","build"] or u.egress!=null: return
	var push=Vector2.ZERO
	var cell=Vector2i(u.p/5)
	for x in [-1,0,1]:
		for y in [-1,0,1]:
			for v in buckets.get(cell+Vector2i(x,y),[]):
				if u.id==v.id: continue
				var diff = u.p-v.p
				var gap = u.r+v.r+0.11
				if diff.length_squared()<gap*gap:
					push+=(diff.normalized() if diff!=Vector2.ZERO else Vector2.from_angle(u.id))*(gap-diff.length())*0.48
	var p = (u.p+push.limit_length(0.07 if u.moving else 0.13)).clamp(Vector2.ONE,Vector2(R.SIZE)-Vector2.ONE)
	var fort=forts[1-u.team]
	var map=grid if u.leaving and fort and not fort.outside(u.p) else nav(u.team)
	if not map.is_point_solid(Vector2i(p.round())): u.p=p
	elif map.is_point_solid(Vector2i(u.p.round())):
		var y=R.FRONT[1-u.team]
		var side_sign=signi(roundi(u.p.y)-y) if fort else 0
		if fort and not side_sign: side_sign=1 if fort.team else -1
		u.egress=Vector2(free_cell(u.p,map,y,side_sign))

func influence():
	# One tick of presence per faction, independent of the number of fighters.
	var duration=roundi(R.CAPTURE/STEP)
	var counts=[Vector2i.ZERO,Vector2i.ZERO,Vector2i.ZERO]
	for u in all.values():
		if u.kind!="man" or u.k==0 or absf(u.p.y-R.MID)>R.ZONE_RADIUS: continue
		var i=clampi(roundi((u.p.x-19)/11.0),0,2)
		if u.p.distance_squared_to(zones[i].p)<=R.ZONE_RADIUS*R.ZONE_RADIUS:
			counts[i][u.team]+=1
	for i in 3:
		var z=zones[i]
		var count=counts[i]
		z.contested=count.x>0 and count.y>0
		z.decay=false
		if z.contested: continue
		var team=0 if count.x else (1 if count.y else -1)
		if team<0 or team==z.owner:
			if z.ticks:
				z.ticks-=1
				z.decay=z.ticks>0
				z.progress=float(z.ticks)/duration
				if not z.ticks: z.claim=-1
			continue
		if z.claim!=team:
			z.ticks=0
			z.claim=team
		z.ticks+=1
		z.progress=float(z.ticks)/duration
		if z.ticks<duration: continue
		z.ticks=0
		if z.owner>=0 and not breaches and not fallen_towers.any(func(v):return v>=0):
			var consequence=["доход с улицы остановлен","обзор отрядов уменьшился","бонус найма снят"][i]
			turning=[time,"%s потеряли %s · %s"%[R.SIDE[teams[z.owner].side],R.LOCATIONS[i],consequence]]
		z.owner=team if z.owner<0 else -1
		z.progress=0
		z.claim=-1
		z.changed=time
		events.append(["flag",z.p,z.owner,i])
		if z.owner>=0:
			for u in all.values():
				if u.team==z.owner and u.kind=="man" and u.k and u.p.distance_to(z.p)<=R.ZONE_RADIUS:
					u.celebrate=time
		if i==0: market_ticks=0
		refresh_sight()
	var market=zones[0].owner
	if market>=0 and zones[0].changed<time:
		market_ticks+=1
		if market_ticks>=30:
			teams[market].cash+=1
			teams[market].earned[0]+=1
			market_ticks-=30
	var holder=zones[0].owner
	if zones[1].owner!=holder or zones[2].owner!=holder: holder=-1
	if holder!=leader:
		leader=holder
		control_ticks=0
		events.append(["control",R.GATE,leader])
	elif leader>=0:
		control_ticks+=1
		if control_ticks>=roundi(R.CONTROL_TIME/STEP):
			winner=leader
			victory="control"
			turning=[time-R.CONTROL_TIME,"%s взяли третий флаг · удержали все районы 120 с"%R.SIDE[teams[leader].side]]

func sample():
	history.append([teams[0].earned[0]+teams[0].earned[1],teams[1].earned[0]+teams[1].earned[1],army(0).size(),army(1).size()])

func step():
	if winner>=0: return
	tick+=1
	time=tick*STEP
	if tick%4==0:
		refresh_sight()
		scan_base()
	if tick%10==0:
		for ai in brains:
			if ai.level>=0: ai.think(self)
	buckets.clear()
	for e in all.values():
		if e.kind=="man" and e.order not in ["gather","build"]:
			var key = Vector2i(e.p/5)
			if not buckets.has(key): buckets[key]=[]
			buckets[key].append(e)
	var actors=all.values()
	if tick%2: actors.reverse()
	for e in actors:
		if e.hp<=0 or e.team<0: continue
		if e.kind=="man":
			unit_step(e)
			separate(e)
		elif e.built>=1:
			production(e)
			if R.staffed_roof(e.k,e.level): combat(e)
		if winner>=0: break
	if winner<0: influence()
	if early_loser<0 and contact>=0 and time>=contact+25:
		var net=teams[0].lost-teams[1].lost
		early_loser=teams[0 if net>0 else 1].side if net else 2
	if tick%100==0 and winner<0 and exhausted():
		winner=2
		victory="empty"
		if not turning: turning=[time,"У обеих сторон закончились средства на бойцов · ничья"]
	if tick%100==0 or winner>=0: sample()

# Only the neutral referee checks all remaining deposits. A still-hidden
# bank can be scouted, so the two sides are not stranded yet.
func exhausted():
	if leader>=0: return false
	for e in all.values():
		if e.kind=="man" and (e.k or (e.load and e.goods==0)): return false
		if e.kind=="house" and (e.jobs or e.upgrade): return false
	for t in 2:
		var h=teams[t].hq
		var minimum=R.MEN[h.side][1][0]
		var scrap=0
		if not building(t,4,false):
			minimum+=R.BUILD[4][1]
			scrap=R.BUILD[4][2]
		if teams[t].scrap<scrap and not supply(h,1,false) and not units(t,0).any(func(u): return u.load and u.goods==1): continue
		if teams[t].cash>=minimum or zones[0].owner==t or supply(h,0,false): return false
	return true
