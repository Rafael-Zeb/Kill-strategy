extends SceneTree
# Arguments: shard, number of shards, total games, optional cash, optional worker price.
const Battle=preload("res://game/battle.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	var start=Time.get_ticks_msec()
	for n in range(int(args[0])+(int(args[5]) if args.size()>5 else 0),int(args[2]),int(args[1])):
		var pair=int(n/2)
		var side=n%2
		var s=Battle.new(side,1,1)
		var a=int(pair/5)%5
		var b=pair%5
		for t in 2:
			var idx=t^side
			s.brains[t].configure([a,b][idx],72301+pair*17+idx)
			if args.size()>3: s.teams[t].cash=int(args[3])
		if args.size()>4: s.worker_cost=int(args[4])
		for i in 15000:
			s.step()
			s.events.clear()
			if s.winner>=0: break
		var p=s.teams[side]
		var o=s.teams[1-side]
		var row=[n,a,b,side,s.teams[s.winner].side if s.winner in [0,1] else (2 if s.winner==2 else -1),roundi(s.time),p.made,o.made,p.earned[0],o.earned[0],p.hq.level,o.hq.level,p.peak,o.peak,s.contact,s.first_loss,s.early_loser]
		for t in [side,1-side]:
			var ai=s.brains[t]
			row.append_array([ai.first_unit,ai.first_wave,ai.tier_times[0],ai.tier_times[1]])
		print("END ",n," ",s.victory if s.victory else "timeout")
		print("GAME ",",".join(row)," ",Time.get_ticks_msec()-start)
	quit()
