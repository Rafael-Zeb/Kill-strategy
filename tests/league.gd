extends SceneTree
# Arguments: shard, number of shards, total games, optional cash, optional worker price.
const Battle=preload("res://game/battle.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	var start=Time.get_ticks_msec()
	for n in range(int(args[0])+(int(args[5]) if args.size()>5 else 0),int(args[2]),int(args[1])):
		var pair=int(n/2)
		var side=n%2
		var difficulty=int(args[6]) if args.size()>6 else 1
		var condition=int(args[7]) if args.size()>7 else int(pair/25)%3
		var seed_value=72301+pair*17
		var s=Battle.new(side,difficulty,difficulty,condition,seed_value)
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
		var breach_elapsed=-1.0
		if s.breaches:
			var first=s.breaches.front()
			breach_elapsed=snappedf(first[0]-s.forts[first[1]].formed,0.1)
		var detail=[n,condition,difficulty,seed_value,s.brains[side].first_route,s.brains[1-side].first_route,
			maxi(0,s.brains[side].change_log.size()-1),maxi(0,s.brains[1-side].change_log.size()-1),
			p.captains,o.captains,p.calls,o.calls,s.breaches.size(),breach_elapsed,
			s.restored.size(),snappedf(s.restored.front(),0.1) if s.restored else -1,
			s.turning[0] if s.turning else -1,
			snappedf(s.breaches.front()[0]-s.breaches.front()[3],0.1) if s.breaches else -1]
		print("DETAIL ",",".join(detail))
		print("END ",n," ",s.victory if s.victory else "timeout")
		print("GAME ",",".join(row)," ",Time.get_ticks_msec()-start)
	quit()
