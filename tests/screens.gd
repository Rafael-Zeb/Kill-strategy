extends SceneTree
var game
func _initialize():
	run.call_deferred()

func shot(label):
	for i in 12: await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.build/"+label+".png")
	print(label)

func run():
	game=load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await shot("menu")
	game.act("play")
	await shot("battle")
	game.act("build")
	await shot("site")
	game.act("site4")
	game.command(game.world.project(Vector2(28,54)),false)
	print("Barracks ",game.s.building(0,4,false)!=null)
	for i in 480: game.s.step()
	game.act("train1")
	game.act("train2")
	for i in 130: game.s.step()
	print("Troops ",game.s.army(0).size())
	await shot("training")
	game.act("army")
	game.act("lane1")
	for i in 680: game.s.step()
	game.center_on(Vector2(30,12))
	await shot("fight")
	game.center_on(Vector2(30,52))
	var s=game.s
	var bar=s.building(0,4)
	for side in 2:
		for i in 8:
			var u=s.recruit(s.teams[side].hq,1+i%4)
			u.p=Vector2(23+(i%4)*2+int(i/4)*1.1,49+5*side+int(i/4)*1.05)
			u.angle=PI*side
	s.refresh_sight()
	game.act("army")
	await shot("roster")
	game.act("help")
	await shot("help")
	game.act("pause")
	game.s.winner=0
	await shot("end")
	game.act("play")
	await process_frame
	game.act("menu")
	game.sound.silence(true)
	await create_timer(0.2).timeout
	quit()
