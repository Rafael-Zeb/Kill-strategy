extends SceneTree
const Battle=preload("res://game/battle.gd")
func _initialize():
	var bad=0
	for level in [0,1,2]:
		var s=Battle.new(level%2,level)
		for i in 12000:
			s.step()
			s.events.clear()
			if s.winner>=0: break
		print("Difficulty ",level," winner ",s.winner," at ",s.time)
		if s.winner!=1: bad+=1
	quit(bad)
