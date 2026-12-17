extends SceneTree
# Same inputs on both revisions. 'retreat' disables combat, not physics/steering.
const Battle=preload("res://game/battle.gd")
const R=preload("res://game/rules.gd")
var failures=0

func measure(s,t):
	var narrow=100
	var total=100
	var row=-1
	var sign_y=1 if t else -1
	for d in range(14):
		var z=R.MID+sign_y*d
		var longest=0
		var run=0
		var count=0
		for x in range(15,27):
			if s.grid.is_point_solid(Vector2i(x,z)): run=0
			else:
				run+=1
				count+=1
				longest=maxi(longest,run)
		if longest<narrow:
			narrow=longest
			row=z
		total=mini(total,count)
	print("WIDTH team=",t," y=",row," contiguous=",narrow," free=",total)
	if narrow<4: failures+=1

func trial(t,both):
	var s=Battle.new(0,-1)
	var convoy=[]
	for a in [t,1-t] if both else [t]:
		var sign_y=1 if a else -1
		var h=s.teams[a].hq
		for i in 12:
			var u=s.recruit(h,[0,3,1,2][i%4])
			var x=19+i%3
			u.p=Vector2(x,R.MID-sign_y*int(i/3))
			s.move(u,Vector2(x,R.MID+sign_y*(13-int(i/3))),"retreat")
			convoy.append([u,sign_y])
	var arrival=[]
	for n in range(1,501):
		s.step()
		s.events.clear()
		for i in range(convoy.size()-1,-1,-1):
			var pair=convoy[i]
			if (pair[0].p.y-R.MID)*pair[1]>=9:
				arrival.append(n*0.1)
				convoy.remove_at(i)
		if not convoy: break
	print("FLOW team=",t," both=",both," n=",arrival.size()," p50=",arrival[arrival.size()/2] if arrival else -1," max=",arrival.back() if arrival else -1," stuck=",convoy.size())
	if convoy: failures+=1

func _initialize():
	for team in 2:
		measure(Battle.new(0,-1),team)
		trial(team,false)
		trial(team,true)
	quit(failures)
