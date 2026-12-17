extends SceneTree
var game
func _initialize():
	run.call_deferred()

func shot(label):
	for i in 11: await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.build/"+label+".png")
	print(label)

func camera(p,zoom):
	game.center_on(p)
	game.world.zoom=zoom
	game.zoom_target=zoom
	game.world.distance_frame=zoom
	game.world.camera_update()
	game.world.sync(game.s,0.0)
	game.queue_redraw()

func run():
	game=load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.act("play")
	await shot("start")
	var s=game.s
	var w=game.world
	for t in 2:
		s.house(t,1,Vector2(34,65 if t==0 else 7),true)
		for i in 6:
			var u=s.recruit(s.teams[t].hq,1+i%4)
			u.p=Vector2(28+2*(i%3)+0.4*int(i/3),35+3.1*t+(2*t-1)*1.6*int(i/3))
			u.angle=PI*t
			s.reset(u,"hold")
	s.refresh_sight()
	game.choose([])
	s.time=25
	s.tick=250
	game.set_process(false)
	w.sync(s,0.12)
	camera(Vector2(30,36),18)
	await shot("cross")
	camera(Vector2(30,34.8),5.1)
	await shot("close")
	camera(Vector2(30,36),37)
	await shot("overview")
	camera(Vector2(30,64),5.1)
	await shot("baseclose")
	camera(Vector2(30,43),5.1)
	await shot("street")
	w.street_yaw=PI-0.18
	camera(Vector2(30,38.5),5.2)
	await shot("reverse")
	w.street_yaw=0.07
	camera(Vector2(30,36),17)
	game.set_process(true)
	for u in s.army(0)+s.army(1): s.reset(u,"idle")
	for i in 12:
		s.step()
		await process_frame
	await shot("fight_real")
	game.sound.silence(true)
	game.sound.stop()
	await create_timer(0.18).timeout
	quit()
