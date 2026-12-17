extends SceneTree
# Missing fractional last step previously left a paid barracks permanently at 0%.
const B=preload("res://game/battle.gd")
const R=preload("res://game/rules.gd")
func _initialize():
	var bad=0
	for t in 2:
		var s=B.new(0,-1)
		var dy=1 if t else -1
		var y=R.FRONT[t]
		s.raise_level(s.teams[t].hq)
		s.raise_level(s.teams[t].hq)
		var u=s.units(1-t,0)[0]
		u.p=Vector2(20,y+6*dy)
		s.refresh_sight()
		var b=s.build(1-t,4,Vector2(20,y+3*dy),[u])
		if not b: bad+=1; continue
		var entered=false
		for i in 650:
			s.step(); s.events.clear()
			if u.p.distance_to(b.p)<=b.r+1.0: entered=true
			if b.built==1: break
		print("team ",1-t," build=",b.built," t=",s.time," position=",u.p)
		if b.built!=1 or not entered or not s.enqueue(b,"train",1): bad+=1; continue
		for i in 200:
			s.step(); s.events.clear()
			if s.army(1-t): break
		if not s.army(1-t) or not s.forts[t].outside(s.army(1-t)[0].p): bad+=1
	print("FAILURES ",bad)
	quit(bad)
