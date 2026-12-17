extends RefCounted
# Per-player collision: cities and buildings are common. Only the owner can
# pass a live gate. The sides and back meet the impassable city boundary.
const R=preload("res://game/rules.gd")
var team:int
var sections=[]
var front=[]
var edges={}
var breaches=[]
var nav=AStarGrid2D.new()
var formed=0.0
var first_break=-1.0

func _init(t,side,source,now):
	team=t
	formed=now
	nav.region=source.region
	nav.diagonal_mode=source.diagonal_mode
	nav.default_compute_heuristic=source.default_compute_heuristic
	nav.default_estimate_heuristic=source.default_estimate_heuristic
	nav.update()
	for y in R.SIZE.y:
		for x in R.SIZE.x:
			var cell=Vector2i(x,y)
			if source.is_point_solid(cell): nav.set_point_solid(cell)
	var y=R.FRONT[t]
	var rear=R.SIZE.y-4 if not t else 4
	for span in R.PANELS:
		var w=panel(side,Vector2(span.x,y),Vector2(span.y,y),true)
		front.append(w)
		for x in range(span.x,span.y+1):
			edges[x]=w
			nav.set_point_solid(Vector2i(x,y))
		panel(side,Vector2(span.x,rear),Vector2(span.y,rear),false)
	for x in [14,46]:
		for z in range(mini(y,rear),maxi(y,rear),5):
			panel(side,Vector2(x,z),Vector2(x,mini(z+4,maxi(y,rear)-1)),false)

func panel(side,a,b,street):
	var w={"id":-(1+team*100+sections.size()),"team":team,"side":side,"kind":"wall","k":0,"p":a.lerp(b,0.5),
		"a":a,"b":b,"r":0.45,"hp":R.PANEL_HP,"maxhp":R.PANEL_HP,"hit":-10.0,"first_hit":-1.0,"street":street,
		"gate":street and int((a.x+b.x)*0.5) in R.GATES,"length":roundi(a.distance_to(b))+1}
	sections.append(w)
	return w

func intact_at(x):
	var w=edges.get(roundi(x))
	return w and w.hp>0

# Treat a line skimming a surviving post as blocked. Only the front
# intersects accessible ground: the other three edges back onto city blocks.
func blocks(a,b):
	var z=R.FRONT[team]
	if (a.y<z-0.5 and b.y<z-0.5) or (a.y>z+0.5 and b.y>z+0.5): return false
	var dy=b.y-a.y
	var lo=0.0
	var hi=1.0
	if absf(dy)>0.00001:
		var f=(z-0.5-a.y)/dy
		var g=(z+0.5-a.y)/dy
		lo=clampf(minf(f,g),0,1)
		hi=clampf(maxf(f,g),0,1)
	var x1=lerpf(a.x,b.x,lo)
	var x2=lerpf(a.x,b.x,hi)
	for x in range(roundi(minf(x1,x2)),roundi(maxf(x1,x2))+1):
		if intact_at(x): return true
	return false

func outside(p):
	return (p.y-R.FRONT[team])*(1 if team else -1)>0.499

func open(w,now):
	if not w.street: return
	if first_break<0: first_break=now
	breaches.append(w)
	for x in range(int(w.a.x),int(w.b.x)+1): nav.set_point_solid(Vector2i(x,R.FRONT[team]),false)
