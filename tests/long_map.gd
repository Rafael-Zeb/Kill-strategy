extends SceneTree
# Structural regression: no rescale of actors, buildings, collision or central blocks.
const B=preload("res://game/battle.gd")
const R=preload("res://game/rules.gd")
var failures=0
var checks=0
func check(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1
func _initialize():
	print("HQ separation ",R.BASE[0].distance_to(R.BASE[1])," (+20.83% vs 48); half ",absf(R.BASE[0].y-R.MID))
	check(R.BASE[0].distance_to(R.BASE[1])==58.0 and R.BASE[1].y+29==R.MID and R.BASE[0].y-29==R.MID,"axis length")
	for mode in 3:
		for seed_value in [2480,2481]:
			var s=B.new(0,-1,-1,mode,seed_value)
			for t in 2:
				var sign_y=-1 if not t else 1
				var h=s.teams[t].hq
				check(h.p==R.BASE[t] and R.FRONT[t]-h.p.y==10*sign_y,"yard dimensions")
				check(R.TOWER_SITE[t]==h.p+Vector2(5,8*sign_y),"unchanged tower site")
				check(s.sight[t].get_size()==R.SIZE and s.seen[t].get_size()==R.SIZE,"fog extent")
				for k in 2:
					var src=s.nearest(s.units(t,0)[k],"node",k)
					check(src.p-h.p==Vector2(8 if k else -8,0),"local delivery geometry")
				for d in R.DISTRICTS:
					var cell=Vector2i(h.p+Vector2(0,4*sign_y))
					var path=s.grid.get_id_path(cell,Vector2i(d))
					check(path.size()>0 and path[-1]==Vector2i(d),"approach to "+str(d))
				for lane in 3:
					check(R.route(lane,t).has(R.DISTRICTS[lane]) and R.route(lane,t)[-1]==R.BASE[1-t],"route destinations")
				s.raise_level(h)
				s.raise_level(h)
				for x in R.GATES:
					var cell=Vector2i(x,R.FRONT[t])
					check(not s.nav(t).is_point_solid(cell) and s.nav(1-t).is_point_solid(cell),"one-way gate")
			for x in [19,30,41]:
				for y in [23,24,25,26,27,55,56,57,58,59]: check(not s.grid.is_point_solid(Vector2i(x,y)),"five clear approach cells × two ends")
			for y in range(R.MID-13,R.MID+14):
				check(absf(R.altitude(y)-clampf(14.5-absf(y-R.MID),0,9)*0.32)<0.001,"central slope")
	print("CHECKS ",checks," FAILURES ",failures)
	quit(failures)
