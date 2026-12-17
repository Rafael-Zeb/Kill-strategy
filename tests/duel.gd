extends SceneTree
const Battle=preload("res://game/battle.gd")
func _initialize():
	for level in [0,1,2]:
		var s=Battle.new(level%2,level,1)
		for i in 12000:
			s.step()
			s.events.clear()
			if s.winner>=0: break
		print("Medium vs ",level," winner ",s.winner," at ",s.time)
	quit()
