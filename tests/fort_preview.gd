extends SceneTree
# Reproducible overview and stress scene. Add -- --tablet for iPad rendering settings.
var game
func _initialize():
	run.call_deferred()
func shot(label,center,zoom):
	game.zoom_target=zoom
	game.world.zoom=zoom
	game.world.distance_frame=zoom
	game.center_on(center)
	game.world.sync(game.s,0.12)
	game.queue_redraw()
	for i in 6: await process_frame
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
	var t=s.teams[0]
	t.cash=5000
	t.scrap=5000
	var b=s.house(0,4,Vector2(26,64),true)
	var other=s.house(0,1,Vector2(32,66),false)
	other.built=0.46
	other.hp=20
	s.raise_level(t.hq)
	s.enqueue(b,"up")
	s.enqueue(b,"train",1)
	s.enqueue(b,"train",2)
	for i in 65: s.production(b)
	game.choose([b])
	await shot("district-work",Vector2(29,63),17)
	s.raise_level(t.hq)
	for i in 85: s.production(b)
	other.built=1
	other.hp=other.maxhp
	game.choose([])
	await shot("district-fort",Vector2(30,65),25)
	await shot("district-tower",Vector2(35,60),13)
	game.act("build")
	await shot("district-build",Vector2(30,66),23)
	game.choose([])
	for team in 2:
		for i in 46:
			var u=s.recruit(s.teams[team].hq,1+(i%2))
			u.p=Vector2(27+i%7,36+(1 if team==0 else -1)*(1+int(i/7)))
			s.reset(u,"hold")
	s.refresh_sight()
	await shot("district-stress",Vector2(30,41),21)
	var total=0
	var peak=0
	for i in 120:
		var start=Time.get_ticks_usec()
		game._process(1.0/60)
		total+=Time.get_ticks_usec()-start
		await process_frame
		peak=maxi(peak,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	print("Stress: frame CPU script avg us ",total/120," draws peak ",peak," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," fps on Mac ",Engine.get_frames_per_second()," graphics MB ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576)
	game.act("menu")
	game.queue_free()
	await create_timer(0.25).timeout
	quit()
