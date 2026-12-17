extends Node3D
const Kit=preload("res://game/kit.gd")
const R=preload("res://game/rules.gd")
var camera=Camera3D.new()
var center=R.BASE[0]
var zoom=20.0
var views={}
var meshes={}
var scenes={}
const Claim=preload("res://game/claim.gd")
var markers=[]
var owners=[-2,-2,-2]
var train
var tablet=OS.get_name()=="iOS" or "--tablet" in OS.get_cmdline_user_args()
var vision
var memory
var last_tick=-1
var smog
var elapsed=0.0
var render_time=0.0
var accents=[]
var impact_count=0
var lit_point=Vector2.ZERO
var flash_strength=0.0
const District=preload("res://game/shibuya.gd")
const PRINT=preload("res://game/print.gdshader")
const SHOPS=preload("res://assets/shops.png")
const SIGNS=preload("res://assets/signs.png")
const SURFACES=preload("res://assets/surfaces.png")
var distance_frame=20.0
var layer
var focus=Vector3.ZERO
var streets
var cloth
var scaffolding
var fences=[[],[]]
var fence_level=[1,1]
var masonry
var stone
var filming=false
var siege_shot=false
var yaw=0.0
var street_yaw=0.07
var contact=PlaneMesh.new()
var mat_fx=StandardMaterial3D.new()
var flashes=[]

func xyz(p,h=0.0):
	return Vector3(p.x,h+R.altitude(p.y),p.y)

func project(p,h=0.0):
	return camera.unproject_position(xyz(p,h))

func ground(q):
	var origin=camera.project_ray_origin(q)
	var ray=camera.project_ray_normal(q)
	# Intersect the actual five road segments. Picking also works looking up the hill.
	var closest=INF
	var result=center
	var edges=[-90.0,R.MID-14.5,R.MID-5.5,R.MID+5.5,R.MID+14.5,172.0]
	for i in 5:
		var low=edges[i]
		var high=edges[i+1]
		var slope=(R.altitude(high)-R.altitude(low))/(high-low)
		var denom=ray.y-ray.z*slope
		if absf(denom)<0.0001: continue
		var t=(R.altitude(low)+(origin.z-low)*slope-origin.y)/denom
		if t<=0 or t>=closest: continue
		var p=origin+ray*t
		if p.z>=low-0.001 and p.z<=high+0.001:
			closest=t
			result=Vector2(p.x,p.z)
	return result

func camera_update():
	center=center.clamp(Vector2(15,5),Vector2(45,R.CITY_END))
	var close=1.0-smoothstep(5.2,15.5,distance_frame)
	var pitch=deg_to_rad(lerpf(43.0,16.0 if filming and siege_shot else 3.5,close))
	yaw=street_yaw if filming else lerpf(0.315,wrapf(street_yaw,-PI,PI),close)
	camera.fov=lerpf(32,55,close)
	var distance=distance_frame*0.5/tan(deg_to_rad(camera.fov)*0.5)
	focus=xyz(center,0.14+close*1.15)
	var dir=Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
	camera.position=focus+dir*distance
	camera.position.y=maxf(camera.position.y,R.altitude(camera.position.z)+1.08)
	camera.look_at(focus)
	camera.size=distance_frame
	streets.set_shader_parameter("focus",focus)
	camera.far=distance+102.0
	camera.near=maxf(0.13,distance*0.012)

func mesh_node(m,parent=self):
	var n=MeshInstance3D.new()
	n.mesh=m
	n.material_override=masonry
	parent.add_child(n)
	return n

func material(district=false,ground_plane=false,wardrobe=false):
	var mat=ShaderMaterial.new()
	mat.shader=PRINT
	mat.set_shader_parameter("map_extent",Vector2(R.SIZE))
	mat.set_shader_parameter("middle",float(R.MID))
	mat.set_shader_parameter("shops",SHOPS)
	mat.set_shader_parameter("crew",preload("res://assets/crew.png"))
	mat.set_shader_parameter("lot",preload("res://assets/lot.png"))
	mat.set_shader_parameter("signs",SIGNS)
	mat.set_shader_parameter("neko",preload("res://assets/neko.png"))
	mat.set_shader_parameter("surfaces",SURFACES)
	mat.set_shader_parameter("sight_map",vision)
	mat.set_shader_parameter("explored_map",memory)
	mat.set_shader_parameter("city",district)
	mat.set_shader_parameter("ground",ground_plane)
	mat.set_shader_parameter("wardrobe",wardrobe)
	return mat

func setup(s):
	if tablet:
		# Keep canvas text and targeting at native resolution.
		get_viewport().scaling_3d_scale=0.70
		get_viewport().msaa_3d=Viewport.MSAA_DISABLED
	vision=ImageTexture.create_from_image(s.sight[0])
	memory=ImageTexture.create_from_image(s.seen[0])
	streets=material(true)
	stone=material(true,true)
	cloth=material(false,false,true)
	masonry=material()
	scaffolding=material()
	scaffolding.set_shader_parameter("construction",true)
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	camera_update()
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-56,35,0)
	sun.light_energy=1.49
	sun.light_color=Color("ffe0b0")
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=54 if tablet else 94
	if tablet: sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_bias=0.054
	sun.shadow_normal_bias=0.74
	add_child(sun)
	var env=Environment.new()
	var atmosphere=Sky.new()
	atmosphere.sky_material=ShaderMaterial.new()
	atmosphere.sky_material.shader=preload("res://game/sky.gdshader")
	env.sky=atmosphere
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c9d6f1")
	env.ambient_light_energy=0.71
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled=true
	env.fog_light_color=Color("f9d6ad")
	env.fog_density=0.002
	env.fog_sky_affect=0.04
	camera.environment=env
	mesh_node(District.new().city()).material_override=streets
	var asphalt=mesh_node(District.new().road())
	asphalt.material_override=stone
	asphalt.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	train=mesh_node(Kit.new().metro())
	for side in 2:
		for k in 5: scenes[side*10+k]=load("res://assets/crew%d%d.glb"%[side,k])
	scenes[20]=load("res://assets/echo_legacy.glb")
	scenes[21]=load("res://assets/bastion_legacy.glb")
	ripple.inner_radius=0.48
	ripple.outer_radius=0.515
	ripple.rings=18
	ripple.ring_segments=5
	contact.size=Vector2(1.34,0.96)
	var blob=ShaderMaterial.new()
	blob.shader=Shader.new()
	blob.shader.code="""shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
	ALBEDO=vec3(0.022,0.009,0.03);
	ALPHA=(1.-smoothstep(0.12,0.5,length(UV-0.5)))*0.62;
}"""
	contact.material=blob
	smog=BoxMesh.new()
	smog.size=Vector3.ONE
	mat_fx.albedo_color=Color("a88a86")
	smog.material=mat_fx
	for hue in [Color("ea86ff"),Color("ff9b35")]:
		var color=StandardMaterial3D.new()
		color.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		color.albedo_color=hue
		flashes.append(color)
	for hue in ["ffe89d","53e6ff","ff5798","ff742d","60ffb0","fffef3"]:
		var m=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color=Color(hue)
		accents.append(m)
	# Render the film pass under the native-resolution canvas interface.
	layer=CanvasLayer.new()
	layer.layer=-1
	add_child(layer)
	var film=ColorRect.new()
	film.mouse_filter=Control.MOUSE_FILTER_IGNORE
	film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	film.material=ShaderMaterial.new()
	film.material.shader=preload("res://game/film.gdshader")
	layer.add_child(film)

func prop(e):
	var name_key=[e.kind,e.side,e.k,e.level]
	if not meshes.has(name_key):
		meshes[name_key]=Kit.new().deposit(e.k) if e.kind=="node" else Kit.new().structure(e.k,e.side,e.level)
	return meshes[name_key]

const CrewPerformance=preload("res://game/crew_performance.gd")

func make(e):
	var v={"root":Node3D.new(),"level":e.level,"limbs":{}}
	add_child(v.root)
	if e.kind=="man":
		var shadow=mesh_node(contact,v.root)
		shadow.material_override=null
		shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shadow.position.y=0.088
		v.shadow=shadow
		var model=scenes[20+e.side if e.captain else e.side*10+e.k].instantiate()
		v.root.add_child(model)
		v.model=model
		v.stride=e.walk
		var rigs=model.find_children("*","Skeleton3D",true,false)
		if rigs:
			v.rig=rigs[0]
			CrewPerformance.prepare(model,v)
			v.joints={}
			for j in v.rig.get_bone_count():
				var joint=String(v.rig.get_bone_name(j))
				var axis=v.rig.get_bone_global_rest(j).basis.get_rotation_quaternion()
				var rest=v.rig.get_bone_rest(j).basis.get_rotation_quaternion()
				v.joints[joint]=[j,rest*axis.inverse(),axis]
				if joint.begins_with("Arm") or joint.begins_with("Leg"): v.limbs[joint]=true
		for m in model.find_children("*","MeshInstance3D",true,false):
			m.material_override=cloth
			if tablet: m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for part in ["LegL","LegR","ArmL","ArmR"]:
				if m.name.begins_with(part): v.limbs[part]=m
		for k in range(2 if e.k==0 else 0):
			var kit=Kit.new()
			if k==0:
				kit.tower(0,0.94,-0.36,0.61,0.55,"43bb79",0.65)
				kit.tower(0,1.22,-0.36,0.34,0.1,Kit.INK)
				kit.tower(0,1.29,-0.36,0.36,0.14,"b6e297",1.24)
			else:
				for i in 3:
					kit.tower((i-1)*0.19,1.02,-0.38,0.2,0.75-0.09*i,"9dbcca")
				kit.box(0,0.97,-0.36,0.6,0.15,0.32,Kit.INK)
			v["pack%d"%k]=mesh_node(kit.mesh(),v.root)
		if e.captain: v.insignia=mesh_node(Kit.new().insignia(e.side),model)
		if e.k:
			v.aura=mesh_node(ripple,v.root)
			v.aura.material_override=flashes[e.side]
			v.aura.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			v.aura.position.y=0.13
			v.aura.visible=false
		var badge=Kit.new()
		for j in e.level-1: badge.box(0,1.76+j*0.17,0,0.54,0.086,0.25,"ffe451")
		if e.level>1: mesh_node(badge.mesh(),v.root)
	else:
		v.shell=mesh_node(prop(e),v.root)
		if e.kind=="house" and R.staffed_roof(e.k,e.level):
			var key=["spotter",e.side]
			if not meshes.has(key): meshes[key]=Kit.new().spotter(e.side)
			v.lookout=mesh_node(meshes[key],v.root)
			v.lookout.name="RoofSpotter"
			v.lookout.position=R.lookout_anchor(e.k,e.level)
			v.lookout.rotation.y=PI if e.team==0 else 0.0
	views[e.id]=v
	return v

func bend(v,key,angles,blend):
	var bind=v.joints[key]
	var rot=bind[1]*Quaternion.from_euler(angles)*bind[2]
	var prev=v.rig.get_bone_pose_rotation(bind[0])
	v.rig.set_bone_pose_rotation(bind[0],prev.slerp(rot,blend).normalized())

func animate(v,e,s,dt):
	var n=v.root
	n.rotation.y=lerp_angle(n.rotation.y,e.angle,minf(1,dt*13))
	v.shadow.global_rotation=Vector3(-atan(R.altitude(e.p.y+0.5)-R.altitude(e.p.y-0.5)),0,0)
	# Follow the model between simulation ticks. Keep the two feet in phase
	# with the interpolated distance and ease out when coming to rest.
	v.stride=lerpf(v.stride,e.walk,1.0-exp(-dt*14))
	var phase=v.stride*[3.7,3.55,3.25,2.77,3.0][e.k]+e.id
	var gait=sin(phase)*[0.55,0.74,0.59,0.42,0.49][e.k] if e.moving else 0.0
	var breath=sin(elapsed*3.1+e.id*1.72)
	var hit=maxf(0.0,1.0-(render_time-e.hit)*4.0)
	var age=render_time-e.strike
	var duration=[0.35,0.37,0.42,0.57,0.38][e.k]
	var punch=1.0-smoothstep(0.05,duration,age)
	var wind=0.0
	if e.focus and not e.moving and e.cool>render_time:
		wind=1.0-smoothstep(0.0,0.23,e.cool-render_time)
	var variant=(e.hits+e.id+(1 if wind>punch else 0))%3
	var handed=-1.0 if variant==1 else 1.0
	if e.k==0 and age<0.24: punch=0.55+0.45*sin(elapsed*13)
	var cheer=0.0
	if not e.moving and e.k and (not e.focus or not s.all.has(e.focus)):
		cheer=sin(PI*clampf((render_time-e.celebrate)/0.88,0,1))
	var duck=hit*(1.0 if e.id%3==0 else 0.2)
	var twist=handed*(punch*0.36-wind*0.29)
	var body=v.model
	body.position=Vector3(handed*hit*0.105,0.055-absf(gait)*0.082+breath*0.014-duck*0.105+cheer*0.08,punch*0.11-hit*0.17)
	body.rotation=Vector3(punch*0.17-wind*0.09-hit*0.27+absf(gait)*0.14+duck*0.36,
		twist+breath*0.045+gait*0.12,gait*0.07+handed*hit*0.23)
	body.scale=Vector3.ONE*((1.17 if e.k==3 else 0.96)+0.05*(e.level-1))
	var call_pose=0.0
	if e.k:
		v.aura.visible=e.buff>s.time
		if v.aura.visible:
			# The old 0.33-unit ring disappeared under boots in a crowd.
			v.aura.scale=Vector3(1.33,1.1,1.33)*(1.0+0.08*sin(elapsed*8))
			v.aura.position.y=0.25
	if e.captain:
		call_pose=sin(PI*clampf((render_time-e.cast)/1.15,0,1))
		body.scale*=1.13
		if not e.side:
			body.position.y+=call_pose*0.31
			body.rotation.z+=call_pose*0.32
		else:
			body.position.y-=call_pose*0.18
			body.rotation.x-=call_pose*0.21
	# Never spend eight skeletal interpolations on a distant off-screen fighter;
	# world movement and all gameplay state still update at their normal rate.
	if v.has("rig") and not camera.is_position_in_frustum(xyz(e.p,1.05)):
		v.rig_sleeping=true
		return
	if v.has("performance"):
		# Pelvis, chest, neck, feet and hands are keyed in the authored clips.
		# Do not double-apply the old whole-model bounce, lean or hit reaction.
		body.position=Vector3(0,-.010,0)
		body.rotation=Vector3.ZERO
		CrewPerformance.update(v,e,s,render_time,elapsed,dt)
		return
	var woke_up=v.get("rig_sleeping",false)
	if woke_up: v.rig_sleeping=false
	for key in v.limbs:
		var arm=key.begins_with("Arm")
		var sign_x=1 if key.ends_with("R") else -1
		var forward=gait*sign_x*(-1 if arm else 1)
		var out=0.0
		var across=0.0
		if arm:
			out=sign_x*(0.13+0.05*breath)
			var lead=sign_x==handed or variant==2
			match e.k:
				0: forward-=punch*1.44
				1: # Left jab, right cross or two-handed shove.
					forward-=0.28+punch*(1.18 if lead else 0.32)-wind*(0.62 if lead else -0.22)
					across=-sign_x*punch*0.28
				2: # Three throwing arcs.
					forward-=(1.15+variant*0.23)*punch+(2.2-variant*0.3)*wind if sign_x==1 else punch*0.7
					out+=sign_x*wind*(0.3+0.24*variant)
				3: # Heavy overhead action with a longer recovery.
					forward-=0.36+(1.96*wind+0.85*punch)*(1 if lead else 0.42)
					out+=sign_x*(0.3*punch+0.2*wind)
				4:
					forward-=0.47+0.93*punch+wind*(0.65 if lead else 0.15)
					out+=sign_x*punch*(0.28+0.22*variant)
			forward-=cheer*(2.45 if sign_x>0 else 1.46)+hit*0.33
			out+=sign_x*(cheer*0.52+hit*0.24)
		elif not e.moving:
			forward+=sign_x*(0.07+wind*0.25+punch*0.14)
		if arm and call_pose:
			forward-=call_pose*(2.5 if not e.side else 1.15)
			out+=call_pose*sign_x*(0.62 if not e.side else -0.15)
		var blend=1.0 if woke_up else minf(1.0,dt*21)
		if v.has("rig"):
			# Neutral model poses already carry the shoulders and elbows in
			# character. Hips/shoulders drive the arc; knees/forearms follow.
			var level=forward*(0.75 if arm else 0.92)
			bend(v,key,Vector3(level,across,out*(0.70 if arm else 1.0)),blend)
			var suffix="R" if sign_x==1 else "L"
			if arm:
				var recover=maxf(0.0,-gait*sign_x)*0.45
				var extend=(0.55 if e.k==1 else 0.27)*punch if sign_x==handed or variant==2 else 0.0
				bend(v,"Fore"+suffix,Vector3(-recover-wind*0.36+extend,0,-sign_x*hit*0.16),blend)
			else:
				var swing=maxf(0.0,-sign_x*gait)
				bend(v,"Shin"+suffix,Vector3(swing*0.98+duck*0.35,0,0),blend)
		else:
			var limb=v.limbs[key]
			limb.rotation=limb.rotation.lerp(Vector3(forward,across,out),blend)
	if e.k==0:
		v.pack0.visible=e.load>0 and e.goods==0
		v.pack1.visible=e.load>0 and e.goods==1

func impact(ev):
	if impact_count>=(3 if tablet else 6) or center.distance_to(ev[1])>distance_frame: return
	impact_count+=1
	var kind=ev[3]
	if (kind>0 or ev[5]==3) and flash_strength<0.24:
		lit_point=ev[1]
		flash_strength=0.84
		var tint=accents[kind].albedo_color.srgb_to_linear()
		for surface in [streets,stone]:
			surface.set_shader_parameter("flash_color",Vector3(tint.r,tint.g,tint.b))
	var point=xyz(ev[1],1.18)
	if kind in [1,4]:
		point=xyz(ev[4] if kind==4 else ev[1],1.9 if kind==4 else 0.24)
		var ring=mesh_node(ripple)
		ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.material_override=accents[kind]
		ring.position=point
		ring.scale=Vector3.ONE*0.45
		var tw=create_tween().set_parallel()
		tw.tween_property(ring,"scale",Vector3(1.7,0.1,1.7),0.38)
		tw.tween_property(ring,"position:y",point.y+0.85,0.38)
		tw.chain().tween_callback(ring.queue_free)
	var count=3 if not kind else 6
	for i in count:
		var shard=mesh_node(smog)
		shard.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shard.material_override=accents[kind]
		var a=TAU*i/count+ev[6]*0.55
		var d=(camera.basis.x*cos(a)+camera.basis.y*sin(a)).normalized()
		shard.position=point+d*0.12
		shard.quaternion=Quaternion(Vector3.UP,d)
		shard.scale=Vector3(0.055,0.24 if not kind else 0.39,0.05)
		var tw=create_tween().set_parallel()
		tw.tween_property(shard,"position",point+d*(0.68 if not kind else 0.95),0.21).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(shard,"scale",Vector3.ONE*0.005,0.23)
		tw.chain().tween_callback(shard.queue_free)

func pulse(ev):
	# A depth-tested stroke, so a fight behind a rooftop stays behind it.
	var a=xyz(ev[1],ev[5] if ev.size()>5 else 1.15)
	var b=xyz(ev[3],1)
	var delta=b-a
	if delta.length_squared()<0.01: return
	var stroke=mesh_node(smog)
	stroke.material_override=flashes[ev[2]]
	stroke.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stroke.position=(a+b)*0.5
	stroke.quaternion=Quaternion(Vector3.UP,delta.normalized())
	var width=0.102 if ev[4]==4 else 0.044
	stroke.scale=Vector3(width,delta.length(),width)
	var tw=create_tween()
	tw.tween_property(stroke,"scale",Vector3(0.003,delta.length(),0.003),0.154)
	tw.tween_callback(stroke.queue_free)
	if ev[4]==4:
		var wave=mesh_node(ripple)
		wave.material_override=flashes[ev[2]]
		wave.position=b
		wave.quaternion=Quaternion(Vector3.UP,delta.normalized())
		wave.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wave.scale=Vector3.ONE*0.21
		var grow=create_tween()
		grow.tween_property(wave,"scale",Vector3.ONE*1.14,0.19)
		grow.tween_callback(wave.queue_free)

var ripple=TorusMesh.new()

func effect(ev):
	if ev[0] not in ["fall","ruin"]: return
	if ev[0]=="fall" and views.has(ev[3]):
		var v=views[ev[3]]
		var root=v.root
		views.erase(ev[3])
		v.shadow.hide()
		var body=v.model
		var direction=1.0 if ev[3]%2 else -1.0
		var tw=create_tween().set_parallel()
		tw.tween_property(body,"rotation:x",-1.45,0.39).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(body,"rotation:z",0.31*direction,0.39)
		tw.tween_property(body,"position",Vector3(direction*0.19,0.21,-0.28),0.4)
		tw.chain().tween_property(root,"position:y",root.position.y-0.8,0.44).set_delay(0.42)
		tw.chain().tween_callback(root.queue_free)
	for i in (12 if ev[0]=="ruin" else 3):
		puff(ev[1],0.5,1.8 if ev[0]=="ruin" else 0.5)

func puff(p,h,spread):
	var q=mesh_node(smog)
	q.material_override=mat_fx
	q.position=xyz(p,h)
	q.scale=Vector3.ONE*randf_range(0.22,0.56)*spread
	q.rotation=Vector3(randf(),randf(),randf())
	var t=create_tween().set_parallel()
	t.tween_property(q,"position",q.position+Vector3(randf_range(-1,1),1.6,randf_range(-1,1))*spread,0.85)
	t.tween_property(q,"scale",Vector3.ONE*0.012,0.88)
	t.chain().tween_callback(q.queue_free)

func in_front(e):
	var diff=xyz(e.p,0.93)-camera.position
	var depth=-diff.dot(camera.basis.z)
	if distance_frame>=10.0: return depth>0.0
	# Keep the focus clear in crowded alleys and when crossing tree canopies.
	if e.kind=="man": return depth>2.65
	# A sniper tower just behind the camera can cover the entire gate
	# with the edge of its roof when the reporter swings around a leader.
	if filming and siege_shot and depth<3.25: return false
	var sideways=absf(diff.dot(camera.basis.x))
	return depth>0 and (depth>camera.position.distance_to(focus)-0.25 or sideways>e.r+0.48)

func update_claims(s):
	for i in 3:
		var z=s.zones[i]
		if owners[i]==z.owner: continue
		owners[i]=z.owner
		var side=s.teams[z.owner].side if z.owner>=0 else -1
		var key=["claim",i,side]
		if not meshes.has(key): meshes[key]=Claim.new().marker(i,side)
		if markers.size()<=i:
			var node=mesh_node(meshes[key])
			node.position=xyz(z.p)
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			markers.append(node)
		else: markers[i].mesh=meshes[key]
		var col=Vector3.ZERO if side<0 else [Vector3(0.66,0.035,1),Vector3(1,0.22,0.015)][side]
		for mat in [streets,stone]:
			mat.set_shader_parameter(["west_light","centre_light","east_light"][i],col)

func update_fences(s):
	for t in 2:
		var level=s.teams[t].hq.level
		if level!=fence_level[t]:
			for part in fences[t]: part.queue_free()
			fences[t].clear()
			fence_level[t]=level
			if level==3:
				for w in s.forts[t].sections:
					var part=mesh_node(null)
					part.set_meta("panel",w)
					part.set_meta("stage",-1)
					part.position=xyz(w.p)
					if w.a.x==w.b.x: part.rotation.y=PI/2
					fences[t].append(part)
			for span in R.fence_runs(level) if level==2 else []:
				var mesh=Kit.new().fence(s.teams[t].side,level,span.y-span.x+1)
				var part=mesh_node(mesh)
				part.position=xyz(Vector2((span.x+span.y)*0.5,R.FRONT[t]))
				fences[t].append(part)
		for part in fences[t]:
			var p=Vector2(part.position.x,part.position.z)
			if level==3:
				var w=part.get_meta("panel")
				var stage=3 if w.hp<=0 else (2 if w.hp<w.maxhp*0.4 else (1 if w.hp<w.maxhp else 0))
				if stage!=part.get_meta("stage"):
					var key=["panel",w.side,w.length,stage,w.gate]
					if not meshes.has(key):
						meshes[key]=Kit.new().fence(w.side,3,w.length,stage,w.gate)
					part.mesh=meshes[key]
					part.set_meta("stage",stage)
				part.position.y=R.altitude(p.y)+maxf(0,0.1-(s.time-w.hit)*0.45)
			part.visible=(t==0 or s.visible(0,p)) and (distance_frame>=9 or camera.position.distance_to(part.position)>2.0)

func bank_height(e,active):
	# A foreground bank in Air can cover the entire gate in the default
	# view. Fold it like the foreground city, without changing collision.
	if distance_frame<9.0: return 1.0
	var bank=xyz(e.p,1.9)
	for p in active:
		var delta=bank-p
		if delta.length_squared()>64 or delta.dot(camera.basis.z)<=0: continue
		if absf(delta.dot(camera.basis.x))<2.1 and absf(delta.dot(camera.basis.y))<2.2:
			return 0.16
	return 1.0

func sync(s,dt,subtick=0.0):
	elapsed+=dt
	render_time=s.time+subtick
	impact_count=0
	if flash_strength>0.0:
		flash_strength=maxf(0,flash_strength-dt*3.1)
		for surface in [streets,stone]:
			surface.set_shader_parameter("flash_point",Vector3(lit_point.x,lit_point.y,flash_strength))
	if absf(distance_frame-zoom)>0.001:
		distance_frame=lerpf(distance_frame,zoom,minf(1,dt*9))
		camera_update()
	if last_tick!=s.tick/4:
		last_tick=s.tick/4
		vision.update(s.sight[0])
		memory.update(s.seen[0])
	# Keep the entire consist off-screen at both ends of the loop.
	var train_x=fmod(s.time+subtick+42,60)*6.0-21.0
	train.visible=train_x<65 and (distance_frame>10 or absf(camera.position.z-R.CITY_END)>1.65)
	train.position=Vector3(train_x,0,R.CITY_END)
	update_fences(s)
	update_claims(s)
	for id in views.keys():
		if not s.all.has(id):
			views[id].root.queue_free()
			views.erase(id)
	var active=PackedVector3Array()
	if distance_frame>=9.0:
		for u in s.all.values():
			if u.team==0 and u.kind=="man" and u.k and (u.focus or u.buff>s.time or u.hit>s.time-1.0):
				active.append(xyz(u.p,1.25))
	for e in s.all.values():
		var known=e.team==0 or (s.explored(0,e.p) if e.team==-1 else s.visible(0,e.p))
		if not known:
			if views.has(e.id): views[e.id].root.visible=false
			continue
		var v=views.get(e.id)
		if v and v.level!=e.level:
			v.root.queue_free()
			v=null
		if not v:
			v=make(e)
			v.root.position=xyz(e.p)
		v.root.visible=in_front(e)
		if e.kind=="man":
			v.root.position=v.root.position.lerp(xyz(e.p),1.0-exp(-dt*14))
			animate(v,e,s,dt)
		elif e.kind=="node" and not e.k:
			v.root.scale.y=lerpf(v.root.scale.y,bank_height(e,active),minf(1,dt*9))
		elif e.kind=="node" and e.k==1:
			var fill=float(e.hp)/e.maxhp
			v.root.scale=Vector3(0.46+0.54*fill,0.21+0.79*fill,0.46+0.54*fill)
		elif e.kind=="house":
			v.root.scale.y=maxf(0.11,e.built)
			var busy=e.built<1 or e.upgrade!=null
			var desired=scaffolding if busy else masonry
			if v.shell.material_override!=desired: v.shell.material_override=desired
			if v.has("lookout"):
				v.lookout.visible=e.built>=1
				# Match this tick's tracer (also while an operational roof upgrades).
				v.lookout.rotation.y=e.angle if e.focus or s.time-e.strike<0.25 else (PI if e.team==0 else 0.0)
			if e.hp<e.maxhp*0.44 and e.built>=1 and randf()<dt*2: puff(e.p,2,1.1)

# The placement ghost has no simulation entity, collision, vision or shadow.
var preview:MeshInstance3D
var ghost_ink:StandardMaterial3D

func show_site(k,side,cell,valid):
	if not preview:
		ghost_ink=StandardMaterial3D.new()
		ghost_ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		ghost_ink.roughness=1
		ghost_ink.vertex_color_use_as_albedo=true
		ghost_ink.vertex_color_is_srgb=true
		ghost_ink.emission_enabled=true
		preview=MeshInstance3D.new()
		preview.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		preview.material_override=ghost_ink
		add_child(preview)
	var color=Color("50ff97") if valid else Color("ff453e")
	ghost_ink.albedo_color=Color(color,0.6)
	ghost_ink.emission=color*0.19
	preview.mesh=prop({"kind":"house","k":k,"level":1,"side":side})
	preview.position=xyz(cell,0.07)
	preview.show()

func hide_site():
	if preview: preview.hide()

# Hold a point on the sloping road under the pointer. Account for the change in
# camera height as the center crosses a ramp, keeping the original projection.
func drag_to(anchor:Vector2,screen:Vector2):
	var point=xyz(anchor)
	var ray=camera.project_ray_normal(screen)
	if ray.y>=-0.045: return
	for i in 7:
		var origin=camera.project_ray_origin(screen)
		var offset=point-(origin+ray*((point.y-origin.y)/ray.y))
		var next=(center+Vector2(offset.x,offset.z)).clamp(Vector2(15,5),Vector2(45,R.CITY_END))
		if next.distance_squared_to(center)<0.00000001: break
		center=next
		camera_update()
