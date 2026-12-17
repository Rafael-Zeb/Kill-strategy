extends SceneTree
# Remove only the local bank. Before the fix a hidden market deposit became
# the worker's target even when it had never been seen.
const Battle=preload("res://game/battle.gd")
const R=preload("res://game/rules.gd")
var failures=0
var checks=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL  ",label)

func fog(team,mode):
	var s=Battle.new(0,-1,-1,mode,72301)
	s.brains[team].level=1
	s.teams[team].cash=0
	var courier=s.units(team,0)[0]
	var bank=s.supply(courier,0)
	s.block(bank,false)
	s.all.erase(bank.id)
	s.reset(courier,"idle")
	check(not s.supply(courier,0),"No invisible order before scouting")
	for other in s.teams: other.cash=0
	check(not s.exhausted(),"Referee allows teams to scout")
	s.brains[team].think(s)
	check(courier.order=="move" and not courier.target,"First move to a public lane")
	var discovered=false
	for i in 550:
		s.step()
		s.events.clear()
		for w in s.units(team,0):
			var node=s.all.get(w.target)
			if not node or node.kind!="node": continue
			if not s.explored(team,node.p):
				check(false,"Hidden assignment at "+str(s.time))
				return
			if node.k==0:
				discovered=true
				break
		if discovered: break
	check(discovered,"Visited a lane and discovered a real deposit")

func _initialize():
	for team in 2:
		for mode in 3: fog(team,mode)
	print("CHECKS ",checks," FAILURES ",failures)
	quit(mini(255,failures))
