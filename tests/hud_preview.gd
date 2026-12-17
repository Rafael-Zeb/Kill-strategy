extends SceneTree
var game
func _initialize():
	run.call_deferred()

func shot(label):
	game.ui_time+=0.18
	game.queue_redraw()
	for i in 6: await process_frame
	RenderingServer.force_draw()
	var filename="res://builds/Economy/%s-%s-%s.png"%[OS.get_cmdline_user_args()[0],root.size.y,label]
	root.get_texture().get_image().save_png(filename)
	print(filename)

func run():
	game=load("res://game/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	game.sound.silence(true)
	await process_frame
	game.act("play")
	game.set_process(false)
	game.pointer=Vector2(-30,-30)
	var s=game.s
	var w=game.world
	for i in 38: s.step()
	w.sync(s,0.1)
	await shot("hq")
	game.act("build")
	await shot("build")
	game.act("site4")
	var cursor=w.project(Vector2(24,64))
	game.motion(cursor)
	game._process(0.0)
	await shot("place")
	game.motion(w.project(Vector2(33,68)))
	await shot("blocked")
	game.motion(cursor)
	game.command(cursor,false)
	for i in 480: s.step()
	game.act("train1")
	game.act("train2")
	for i in 19: s.step()
	w.sync(s,0.1)
	await shot("hire")
	for btn in game.buttons:
		if btn[1]=="train2": game.motion(btn[0].get_center())
	game.queue_redraw()
	await process_frame
	RenderingServer.force_draw()
	game.ui_time+=0.5
	await shot("stats")
	game.motion(Vector2(-30,-30))
	game.act("rally")
	await shot("rally")
	s.house(0,1,Vector2(35,73),true)
	for t in 2:
		for i in 6:
			var u=s.recruit(s.teams[t].hq,1+i%4)
			u.p=Vector2(28+2*(i%3)+0.4*int(i/3),35+3.1*t+(2*t-1)*1.6*int(i/3))
			u.angle=PI*t
			s.reset(u,"hold")
	s.refresh_sight()
	game.center_on(Vector2(30,41))
	w.sync(s,0.12)
	game.choose([])
	await shot("idle")
	game.act("army")
	await shot("army")
	for item in game.buttons:
		if item[1]=="lane0": game.motion(item[0].get_center())
	await shot("route")
	game.motion(Vector2(-1,-1))
	game.choose([s.army(0)[0]])
	await shot("single")
	game.act("pause")
	await shot("pause")
	game.act("settings")
	await shot("settings")
	game.act("pause")
	game.center_on(Vector2(30,67))
	s.teams[0].cash=820
	s.teams[0].scrap=540
	s.raise_level(s.teams[0].hq)
	var shop=s.house(0,5,Vector2(30,62),true)
	game.choose([shop])
	w.sync(s,0)
	await shot("tech")
	game.choose([s.building(0,4)])
	game.act("upgrade")
	await shot("upgrade")
	game.act("back")
	var squad=s.army(0)
	for i in squad.size():
		squad[i].p=Vector2(25+(i%3)*1.3,49+int(i/3)*1.4)
	game.center_on(Vector2(26,51))
	s.refresh_sight()
	w.last_tick=-1
	w.sync(s,0.12)
	game.act("army")
	await process_frame
	game.queue_redraw()
	await process_frame
	await process_frame
	for b in game.buttons:
		if b[1]=="lane0": game.motion(b[0].get_center())
	await shot("flank")
	game.act("f1")
	game.act("play")
	game.motion(Vector2(-10,-10))
	s=game.s
	var bar=s.house(0,4,Vector2(24,64),true)
	s.raise_level(s.teams[0].hq)
	s.raise_level(s.teams[0].hq)
	s.raise_level(bar)
	s.teams[0].cash=870
	s.time=65
	game.choose([bar])
	game.world.sync(s,0.1)
	await shot("orange")
	s.winner=2
	game.mode="end"
	await shot("draw")
	game.sound.stop()
	game.queue_free()
	await create_timer(0.4).timeout
	quit()
