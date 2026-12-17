extends SceneTree
const Battle=preload("res://game/battle.gd")
const R=preload("res://game/rules.gd")
# Short field trials, with no economic decisions or base fire.
func trial(rosters,side,level,offset):
	var s=Battle.new(side,-1)
	var line=[[],[]]
	for t in 2:
		var team=s.teams[t]
		var list=rosters[team.side]
		for k in range(1,5): team.levels[k]=level
		for i in list.size():
			var u=s.recruit(team.hq,list[i])
			var x=(i%5)-2+offset
			u.p=Vector2(30+x,36+(1 if t==0 else -1)*(5.0+1.15*int(i/5)))
			s.move(u,Vector2(30+x,36),"advance")
			line[t].append(u)
	s.refresh_sight()
	for i in 800:
		s.step()
		if i%10==0:
			for t in 2:
				if not line[t].any(func(u):return u.hp>0): return s.teams[1-t].side
	return 2

func _initialize():
	for test in [
		["Frontline 360", [1,1,1,1,1,1,1,1,1],[1,1,1,1,1,1,1,1]],
		["Same count 6", [1,1,1,1,1,1],[1,1,1,1,1,1]],
		["Ranged 5", [2,2,2,2,2],[2,2,2,2,2]],
		["Mixed", [1,1,1,1,2,2,2,2,1,1],[1,1,1,2,2,2,2,1,1]],
		["Full roster", [3,1,1,1,3,2,2,4,2,2],[3,1,1,1,3,2,2,4,2,2]],
		["Punks melee vs ranged", [1,1,1,1,1,1],[2,2,2,2]],
		["Punks ranged vs melee", [2,2,2,2,2],[1,1,1,1,1,1]]
	]:
		var costs=[0,0]
		for side in 2:
			for k in test[side+1]: costs[side]+=R.MEN[side][k][0]
		for level in [1,3]:
			var result=[0,0,0]
			for offset in [-0.5,0.0,0.5]:
				for side in 2: result[trial([test[1],test[2]],side,level,offset)]+=1
			print(test[0]," ",costs," lvl ",level," ",result)
	quit()
