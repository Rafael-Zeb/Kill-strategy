extends RefCounted
const R=preload("res://game/rules.gd")
var saved={}
var subject=0
var next_cut=0.0
var angle=0.0
var start=0.0
var shot=0
var wide=false
var focal=Vector2.ZERO

func enter(g):
	var w=g.world
	saved={"zoom":g.zoom_target,"center":w.center,"yaw":w.street_yaw,"follow":g.follow_id}
	g.reporting=true
	w.filming=true
	subject=0
	g.tool=""
	g.follow_id=0
	w.hide_site()
	next_cut=0
	shot=0
	update(g,0.0)

func leave(g):
	if not g.reporting: return
	g.reporting=false
	g.world.filming=false
	g.world.street_yaw=saved.yaw
	g.world.zoom=saved.zoom
	g.zoom_target=saved.zoom
	g.world.distance_frame=saved.zoom
	g.center_on(saved.center)
	g.follow_id=saved.follow

func choose_shot(s):
	var best=-INF
	var focus=null
	for u in s.all.values():
		if u.team!=0 or u.kind!="man": continue
		var score=0.0
		if u.focus and s.all.has(u.focus) and s.visible(0,s.all[u.focus].p): score+=16
		if u.k and u.strike>=s.time-1.6: score+=12
		if u.hit>=s.time-1.5: score+=14
		if u.defending: score+=9
		if u.captain and u.buff>s.time: score+=90
		if u.id==subject: score-=4
		if u.moving: score+=2
		if u.k: score+=5
		for z in s.zones:
			if (z.claim>=0 or z.contested) and z.p.distance_to(u.p)<4.0: score+=14
		if score>best:
			best=score
			focus=u
	return focus

func update(g,dt):
	var s=g.s
	var w=g.world
	var u=s.all.get(subject)
	var cut=s.time>=next_cut or (u==null and subject!=0)
	if cut:
		u=choose_shot(s)
		subject=u.id if u else 0
		start=s.time
		shot+=1
		wide=shot%3==0 or not u
		next_cut=start+(4.0 if wide else 5.6)
		angle=0.35 if not u else u.angle+PI+(-0.74 if shot%2 else 0.79)
		focal=u.p if u else R.BASE[0]
		if not wide and u and u.focus==0 and not u.k: next_cut=start+3.0
	var aim=u.p if u else R.BASE[0]
	var other=s.target(u.focus) if u else null
	var title="ШТАБ"
	if u:
		title=R.title(u).to_upper()+"   /   "+("ОБОРОНА" if u.defending else ("МАРШ" if u.k else "СНАБЖЕНИЕ"))
		if other and s.visible(0,other.p):
			aim=u.p.lerp(other.p,0.45)
			title=R.title(u).to_upper()+"   /   "+R.title(other).to_upper()
		for i in 3:
			if u.p.distance_to(s.zones[i].p)<3.5:
				title=R.LOCATIONS[i].to_upper()+"   /   "+("БОЙ ЗА ТОЧКУ" if s.zones[i].contested else R.title(u).to_upper())
		if u.captain and u.buff>s.time: title=R.CAPTAINS[u.side]+"  /  "+R.CALLS[u.side]+"  ·  "+str(ceili(u.buff-s.time))+" с"
	# Check the entire camera arc from the fight midpoint, including the
	# far end of the pan, so a nearby corner won't cut off the close-up.
	var pan=0.052*(1 if shot%2 else -1)
	if cut and not wide:
		wide=true
		for offset in [0.0,PI,PI/2,-PI/2,PI/4,-PI/4,3*PI/4,-3*PI/4]:
			var clear=true
			for turn in [0.0,pan*2.8,pan*5.6]:
				var theta=angle+offset+turn
				var p=aim+Vector2(sin(theta),cos(theta))*6.2
				if not s.clear_street(aim,p):
					clear=false
					break
			if clear:
				wide=false
				angle+=offset
				break
	var yaw=angle+pan*(s.time-start)
	if not wide and not s.clear_street(aim,aim+Vector2(sin(yaw),cos(yaw))*5.5):
		wide=true
	g.broadcast_title=title
	focal=aim if cut else focal.lerp(aim,1.0-exp(-dt*6.5))
	w.center=focal
	w.street_yaw=yaw
	g.zoom_target=12.8 if wide else (6.6 if shot%3==1 else 8.0)
	w.siege_shot=other!=null and other.kind=="wall"
	w.zoom=g.zoom_target
	if cut: w.distance_frame=w.zoom
	w.camera_update()
