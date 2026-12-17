extends RefCounted
# The motion clock is presentation-only: it reads timestamps from the completed
# simulation tick. Damage, attacks, rate of travel and unit tests live elsewhere.
const STEP_SPAN=[0.,.215,.220,.185,.223,0.,.208,.220,.177,.218]
const STATURE=[0.,1.02,.96,1.08,1.05,0.,.97,1.02,.98,1.07]
const RELEASE=[0.,.32,.39,.53,.41]
const PREP=[0.,.18,.24,.27,.21]

static func prepare(model,view):
	var candidates=model.find_children("*","AnimationPlayer",true,false)
	if not candidates: return
	var player:AnimationPlayer=candidates[0]
	for clip in ["Idle","Stride","Accent","Answer","Reel","Salute"]:
		if not player.has_animation(clip): return
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	view.performance=player
	view.clip=&""
	view.clip_clock=0.0

static func update(view,e,sim,render_time,elapsed,dt):
	var p:AnimationPlayer=view.performance
	var role=int(e.side)*5+int(e.k)
	var clip:StringName=&"Idle"
	var progress=fposmod(elapsed*.50+e.id*.239,1.0)
	var attack_age=render_time-e.strike
	var hit_age=render_time-e.hit
	var cast_age=render_time-e.celebrate
	var till=e.cool-render_time
	var pre=PREP[e.k]
	var post=RELEASE[e.k]
	var incident=0
	# Prioritize a newly confirmed impact over crouching; a fighter that has
	# just hit its opponent should still visibly finish its own release.
	if attack_age>=-.0001 and attack_age<post and (attack_age<=hit_age+.055 or hit_age>.23):
		clip=&"Accent" if (e.hits+e.id)%2 else &"Answer"
		progress=.57+.43*clampf(attack_age/post,0,1);incident=1
	elif hit_age>=0 and hit_age<.32:
		clip=&"Reel";progress=hit_age/.32;incident=2
	elif e.focus and not e.moving and till>0 and till<=pre:
		clip=&"Accent" if (e.hits+e.id+1)%2 else &"Answer"
		progress=.57*(1.0-till/pre);incident=3
	elif e.moving:
		clip=&"Stride"
		var stride=2.*STEP_SPAN[role]*STATURE[role]*view.model.scale.x/.58
		progress=fposmod(view.stride/stride+e.id*.193,1.)
	elif cast_age>=0 and cast_age<.83 and (not e.focus or not sim.all.has(e.focus)):
		clip=&"Salute";progress=cast_age/.83
	var length=p.get_animation(clip).length
	# Select, blend the outgoing pose for a few frames, then sample the action
	# at the real distance / combat beat instead of free-running a visual clock.
	var woke=view.get("rig_sleeping",false)
	if woke: view.rig_sleeping=false
	if view.clip!=clip or woke:
		var blend=0.0 if woke or view.clip==&"" else (.045 if incident==1 else .085)
		p.play(clip,blend,0.0);view.clip=clip
	p.seek(clampf(progress,0,1)*length,false)
	p.advance(maxf(0,dt))
	view.clip_clock=progress

