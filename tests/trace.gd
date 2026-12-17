extends SceneTree
const Battle=preload("res://game/battle.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	var n=int(args[0]) if args else 2
	var pair=int(n/2)
	var side=n%2
	var s=Battle.new(side,1,1,int(pair/25)%3,72301+pair*17)
	for t in 2:
		var idx=t^side
		s.brains[t].configure([int(pair/5)%5,pair%5][idx],72301+pair*17+idx)
	var perf=Time.get_ticks_msec()
	for i in 15000:
		s.step()
		s.events.clear()
		if s.tick%1500==0 or s.winner>=0:
			print("AT ",s.time," outcome ",s.winner," ",s.victory," flags ",s.zones.map(func(z):return z.owner)," ctrl ",s.control_ticks," breaches ",s.breaches)
			for t in 2:
				var team=s.teams[t]
				print(t," cash ",team.cash," scrap ",team.scrap," hq ",team.hq.hp," army ",s.army(t).size()," cap ",s.population(t)," crew ",s.units(t,0).size()," reserve ",s.brains[t].next_wave)
				if s.time>=900:
					for u in s.army(t):
						print("  #",u.id," ",u.p.snapped(Vector2.ONE*0.1)," ",u.order," -> ",u.dest.snapped(Vector2.ONE*0.1)," ",u.focus," path ",u.path.size()," retry ",u.retry," moving ",u.moving)
		if s.winner>=0: break
	print("WALL_MS ",Time.get_ticks_msec()-perf)
	quit()
