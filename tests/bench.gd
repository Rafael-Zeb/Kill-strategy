extends SceneTree
const Battle=preload("res://game/battle.gd")
func _initialize():
	for index in 4:
		var s=Battle.new(0,-1)
		for t in 2:
			for i in 12:
				var u=s.recruit(s.teams[t].hq,1+i%4)
				u.p=Vector2(28+i%5,35+t*3-i%2)
				s.reset(u,"hold")
				u.hp=100000
				u.maxhp=u.hp
		s.refresh_sight()
		var start=Time.get_ticks_usec()
		for i in 600:
			s.step()
			s.events.clear()
		print("BENCH n=24 ticks=600 elapsed_us=",Time.get_ticks_usec()-start," units=",s.army(0).size()+s.army(1).size())
	quit()
