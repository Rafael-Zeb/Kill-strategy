extends SceneTree
# Staged gameplay fixtures for inspecting the overlay and live camera.
var game
func _initialize():
	run.call_deferred()

func shot(label):
	game.queue_redraw()
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.build/"+label+".png")

func run():
	game=load("res://game/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	var movie="--clip" in OS.get_cmdline_user_args()
	game.sound.silence(not movie)
	game.act("play")
	game.set_process(false)
	var s=game.s
	var w=game.world
	s.brains[1].level=-1
	s.tick=2620
	s.time=262
	for team in 2:
		var h=s.teams[team].hq
		s.house(team,1,h.p+Vector2(4,5 if not team else -5),true)
		s.house(team,4,h.p+Vector2(-2,-6 if not team else 6),true)
		s.raise_level(h)
		for i in 7:
			var u=s.recruit(h,[1,3,1,2,4,2,1][i])
			u.p=Vector2(28.3+i%3*1.6,36+(1 if not team else -1)*(1.08+int(i/3)*1.46))
			s.move(u,Vector2(30,36),"advance")
	s.zones[0].owner=0
	s.zones[2].owner=1
	s.refresh_sight()
	game.choose([])
	game.zoom_target=24
	w.zoom=24
	w.distance_frame=24
	game.center_on(Vector2(30,36))
	if movie:
		# Use --write-movie at 30 fps. Avoid changing the battle between shots.
		for frame in 532:
			if frame==45 or (game.reporting and (frame>=326 or not s.army(0))): game.act("report")
			if frame==515: game.sound.stop()
			game._process(1.0/30)
			game.queue_redraw()
			await process_frame
		game.queue_free()
		await process_frame
		quit()
		return
	for i in 16: game._process(0.05)
	await shot("influence")
	game.act("report")
	for i in 5: game._process(0.04)
	await shot("reporter")
	for i in 154: game._process(0.04)
	await shot("reporter2")
	game.act("report")
	game.act("army")
	s.zones[1].owner=0
	s.zones[2].owner=0
	s.leader=0
	s.control_ticks=495
	w.sync(s,0)
	await shot("district-hold")
	game.act("menu")
	game.queue_free()
	await create_timer(0.65).timeout
	quit()
