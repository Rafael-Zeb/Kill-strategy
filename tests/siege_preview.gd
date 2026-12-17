extends SceneTree
# Exercise real hit testing for shielded buildings and show the siege HUD.
var game
var failures=0

func _initialize():
	run.call_deferred()

func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL  ",label)

func shot(label):
	game.queue_redraw()
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/"+label+".png")

func run():
	game=load("res://game/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	game.sound.silence(true)
	game.act("play")
	game.set_process(false)
	var s=game.s
	var w=game.world
	s.brains[1].level=-1
	var h=s.teams[1].hq
	s.tick=6120
	s.time=612.0
	s.raise_level(h)
	var b=s.house(1,4,Vector2(28,18),true)
	s.house(1,1,Vector2(34,7),true)
	s.house(1,5,Vector2(30,7),true)
	s.house(1,2,Vector2(36,15),true)
	s.house(1,3,Vector2(24,16),true)
	var squad=[]
	for i in 2:
		var u=s.recruit(s.teams[0].hq,2)
		u.p=Vector2(30+i,19)
		squad.append(u)
	s.zones[0].owner=0
	s.zones[1].owner=0
	s.zones[2].owner=1
	s.refresh_sight()
	game.zoom_target=17
	w.zoom=17
	w.distance_frame=17
	game.center_on(Vector2(30,14))
	w.sync(s,0)
	game.choose(squad)
	await process_frame
	var q=w.project(b.p,1.2)
	check(game.pick(q)==b,"Pick protected building")
	check(game.pick(game.building_label_rect(b).position+Vector2(4,12))==b,"Shield included in label hitbox")
	game.command(q,true)
	check(game.message.contains("защищено") and squad[0].order=="idle","Right-click rejects protected target")
	game.touch_ui=true
	game.command(q,false)
	check(squad[0].order=="idle","Touch rejects protected target")
	game.tool="attack"
	game.command(q,false)
	check(not game.tool and squad[1].order=="idle","Attack button rejects protected target")
	game.touch_ui=false
	game.command(q,false)
	check(game.selected==[b],"Enemy barracks remains inspectable")
	await shot("siege-shield")
	game.choose([squad[0]])
	s.raise_level(h)
	var tower=s.building(1,6)
	squad[0].p=Vector2(33,19)
	squad[1].p=Vector2(34,18)
	s.refresh_sight()
	w.sync(s,0.5)
	game.command(w.project(h.p,1.2),true)
	for i in 14: game._process(0.05)
	check(squad[0].focus==tower.id and tower.hp<tower.maxhp,"Nearer tower takes the hit")
	await shot("siege-assault")
	game.act("menu")
	game.queue_free()
	await create_timer(0.55).timeout
	print("Siege input failures ",failures)
	quit(failures)
