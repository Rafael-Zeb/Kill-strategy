extends Node
var track=AudioStreamPlayer.new()
var layer=AudioStreamPlayer.new()
var fx={}
var voices=[]
var last={}
var quiet=false
var mix_level=0.0

func _ready():
	add_child(track)
	add_child(layer)
	track.volume_db=-14
	layer.volume_db=-70
	for key in ["ready","click","alarm","shot","claim","lost","heavy","smack","yell"]:
		var p=AudioStreamPlayer.new()
		p.stream=load("res://assets/%s.wav"%key)
		p.volume_db=-15
		add_child(p)
		fx[key]=p
	for i in 10:
		var p=AudioStreamPlayer3D.new()
		p.unit_size=8.0
		p.max_distance=68
		p.max_db=-7
		add_child(p)
		voices.append(p)

func music(side):
	mix_level=0
	layer.volume_db=-70
	for p in [track,layer]:
		var stream=load("res://assets/district%s%d.wav"%["" if p==track else "_layer",side])
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_end=int(stream.get_length()*stream.mix_rate)
		p.stream=stream
		p.play()
		p.stream_paused=quiet

func mix_city(s,center,dt):
	var energy=0.0
	for z in s.zones:
		if z.owner==0: energy+=0.19
		if z.owner>=0: energy+=maxf(0,1.0-center.distance_to(z.p)/12.0)*0.37
		if z.contested: energy+=0.18
	mix_level=lerpf(mix_level,minf(energy,1.0),minf(1,dt*2))
	layer.volume_db=linear_to_db(maxf(0.0001,0.17*mix_level))

func silence(on):
	quiet=on
	track.stream_paused=on
	layer.stream_paused=on
	for p in fx.values()+voices: p.stop()

func stop():
	track.stop()
	layer.stop()
	for p in voices: p.stop()

func play_fx(key):
	if not quiet: fx[key].play()

func spatial(key,at):
	if quiet: return
	var now=Time.get_ticks_msec()
	if now-last.get(key,-1000)<(510 if key=="yell" else 115): return
	for p in voices:
		if p.playing: continue
		last[key]=now
		p.position=at
		p.stream=fx[key].stream
		p.volume_db=-13 if key=="yell" else -10
		p.pitch_scale=randf_range(0.86,1.09)
		p.play()
		break
