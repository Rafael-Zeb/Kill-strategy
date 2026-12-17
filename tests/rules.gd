extends SceneTree
const Battle=preload("res://game/battle.gd")
var failures=0
func check(value,label):
	if not value:
		printerr("FAIL ",label)
		failures+=1

func advance(s,n):
	for i in n:
		s.step()
		s.events.clear()

func tech_tree(side):
	var s=Battle.new(side,-1)
	var t=s.teams[0]
	check(t.cash==130 and t.scrap==80 and s.units(0,0).size()==2,"start")
	check(not s.visible(0,s.teams[1].hq.p),"fog")
	var workers=s.units(0,0)
	check(not s.build(0,4,t.hq.p,workers),"overlap")
	check(not s.build(0,5,Vector2(23,54),workers),"lock workshop")
	var b=s.build(0,4,Vector2(23,54),[workers[0]])
	check(b!=null and not s.enqueue(b,"train",1),"lock unfinished")
	advance(s,265)
	check(b.built==1 and workers[0].order=="gather","resume")
	check(not s.enqueue(b,"train",3),"lock tank")
	t.cash=20000
	t.scrap=20000
	for i in 3: check(s.enqueue(t.hq,"train",0),"extra worker")
	advance(s,300)
	workers=s.units(0,0)
	for i in [1,2,3]:
		var site=[Vector2(34,65),Vector2(26,65),Vector2(18,60)][[1,2,3].find(i)]
		check(s.build(0,i,site,[workers[[1,2,3].find(i)]])!=null,"build %d"%i)
	check(s.enqueue(t.hq,"up"),"HQ II")
	advance(s,350)
	for i in [1,2,3]: check(s.building(0,i)!=null,"finished %d"%i)
	check(s.population(0)[1]==16,"housing")
	check(s.enqueue(b,"train",3) and not s.enqueue(b,"train",4),"tier II")
	var shop=s.build(0,5,Vector2(30,54),workers)
	check(shop!=null,"workshop")
	check(s.enqueue(t.hq,"up"),"HQ III")
	advance(s,660)
	check(t.hq.level==3 and s.building(0,6)!=null,"unlock and lookout")
	for k in [1,2,4]: check(s.enqueue(b,"train",k),"recruit")
	for lv in 2:
		for k in range(1,5):
			check(s.enqueue(shop,"tech",k),"research")
			check(not s.enqueue(shop,"tech",k),"no duplicate")
		advance(s,1800)
	check(s.army(0).size()==4,"all classes")
	for u in s.army(0): check(u.level==3 and u.hp>0,"unit improvement")
	for k in range(1,7):
		var h=s.building(0,k)
		for j in 2:
			check(s.enqueue(h,"up"),"upgrade building")
			advance(s,530)
		check(h.level==3 and not s.enqueue(h,"up"),"max level")
	print("Tech tree complete, faction ",side)

func victory(side,flank):
	var s=Battle.new(side,-1)
	var b=s.build(0,4,Vector2(25,54),s.units(0,0).slice(0,2))
	advance(s,800)
	check(s.build(0,1,Vector2(34,65),[s.units(0,0)[1]])!=null,"build house")
	for i in 10:
		if i%2==0: advance(s,900)
		check(s.enqueue(b,"train",1),"paid training")
	advance(s,380)
	s.lane(s.army(0),flank)
	advance(s,1800)
	check(s.winner==0 and s.teams[1].hq.hp<=0,"lane victory %d"%flank)
	print("Match faction ",side," lane ",flank," winner ",s.winner," at ",s.time)

func _initialize():
	for side in 2:
		tech_tree(side)
		for flank in 3: victory(side,flank)
	print("Failures: ",failures)
	quit(failures)
