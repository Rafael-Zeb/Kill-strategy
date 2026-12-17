extends SceneTree
const Battle=preload("res://game/battle.gd")
const R=preload("res://game/rules.gd")
var failures=0
func check(ok,label):
	if not ok:
		printerr("FAIL ",label)
		failures+=1
func _initialize():
	var s=Battle.new(0,-1)
	for e in s.all.values():
		for rect in R.TERRAIN:
			check(not Rect2(rect).grow(e.r-0.5).has_point(e.p),"footprint "+str(e.p))
	check(not s.clear_street(Vector2(21,33),Vector2(27,33)),"wall")
	check(s.clear_street(Vector2(30,37),Vector2(30,46)),"center")
	for lane in 3:
		s=Battle.new(0,-1)
		for other in 3:
			if lane==other: continue
			s.grid.fill_solid_region(Rect2i(int(R.DISTRICTS[other].x)-4,R.MID,9,1),true)
		var path=s.grid.get_id_path(Vector2i(30,65),Vector2i(30,17))
		check(path.any(func(cell):return cell.y==R.MID and abs(cell.x-R.DISTRICTS[lane].x)<=4),"independent route "+str(lane))
		s.grid.fill_solid_region(Rect2i(int(R.DISTRICTS[lane].x)-4,R.MID,9,1),true)
		check(s.grid.get_id_path(Vector2i(30,65),Vector2i(30,17)).is_empty(),"no route through buildings")
	for a in 3:
		for b in 3:
			s=Battle.new(0,-1)
			var left=s.recruit(s.teams[0].hq,1)
			var right=s.recruit(s.teams[1].hq,1)
			left.p=Vector2(30,66)
			right.p=Vector2(30,16)
			s.lane([left],a)
			s.lane([right],b)
			for i in 360:
				s.step()
				if a==b and (left.hit>0 or right.hit>0): break
				if a!=b and s.zones[a].owner==0 and s.zones[b].owner==1: break
			if a==b:
				check((left.hit>0 or right.hit>0) and left.p.distance_to(right.p)<2.5,"contact %d-%d"%[a,b])
			else:
				check(s.zones[a].owner==0 and s.zones[b].owner==1,"capture %d-%d"%[a,b])
				for i in 40: s.step()
				check(left.p.y<R.MID and right.p.y>R.MID,"continue past flags %d-%d"%[a,b])
	print("Failures: ",failures)
	quit(failures)
