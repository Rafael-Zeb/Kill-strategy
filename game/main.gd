extends "res://game/hud.gd"
const World=preload("res://game/world.gd")
const Battle=preload("res://game/battle.gd")
var accumulator=0.0
var touches={}
var down=false
var down_at=0.0
var start=Vector2.ZERO
var last=Vector2.ZERO
var dragged=false
var mouse_button=0
var down_action=""
var last_tap=-1.0
var tapped=0
var pinch=0.0
var placing_drag=false
var drag_anchor=Vector2.ZERO
var shift_down=false
var double_down=false
var adjust=-1
var preview_point=Vector2.ZERO
var long_info=false
var upgrade_from=0
var sound
var director=preload("res://game/reporter.gd").new()

func _ready():
	super()
	sound=preload("res://game/sound.gd").new()
	add_child(sound)

func start_match():
	reporting=false
	notice_end=0
	if world: world.queue_free()
	world=World.new()
	add_child(world)
	if not match_seed: match_seed=randi_range(1,999999)
	s=Battle.new(faction,difficulty,-1,condition,match_seed)
	world.setup(s)
	world.sync(s,0)
	mode="battle"
	speed=1
	zoom_target=20
	follow_id=0
	paused=false
	settings_open=false
	alarm_until=0
	msg_until=0
	pin_until=0
	groups.clear()
	route_key.clear()
	held=""
	hovered=""
	choose([s.teams[0].hq])
	sound.music(faction)
	accumulator=0.0

func _process(dt):
	ui_time+=dt
	if down and touch_ui and held and tips.has(held) and ui_time-down_at>=0.44:
		long_info=true
	if mode=="battle" and not paused:
		var arrows=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		if arrows!=Vector2.ZERO and tool!="upgrade":
			if reporting: director.leave(self)
			if zoom_target<9:
				center_on(world.center+arrows.rotated(-world.street_yaw)*minf(dt,0.1)*6.0)
			else: center_on(world.center+world.ground(size/2+arrows*dt*510)-world.ground(size/2))
		accumulator+=minf(dt,0.3)*speed
		while accumulator>=Battle.STEP and s.winner<0:
			s.step()
			accumulator-=Battle.STEP
		for ev in s.events:
			if ev[0]=="alarm" and ev[2]==0:
				alarm=ev[1]
				alarm_until=ui_time+7
				sound.play_fx("alarm")
			elif ev[0]=="call" and (ev[2]==0 or s.visible(0,ev[1])):
				if reporting and not ev[2]: director.next_cut=0
				var answer=R.COUNTERS[ev[3]] if ev[2] else "В группе: %d"%ev[4]
				toast(R.CAPTAINS[ev[3]]+" · "+R.CALLS[ev[3]]+" · "+answer)
				sound.play_fx("claim" if ev[2]==0 else "alarm")
			elif ev[0]=="fallen_leader" and ev[2]==0:
				toast(R.CAPTAINS[ev[3]]+" выбыл · новый найм через %d с"%R.REJOIN)
			elif ev[0]=="flag":
				capture_notice=R.LOCATIONS[ev[3]]+"   /   "+("Свободно" if ev[2]<0 else ("Наш район" if not ev[2] else "Район противника"))
				notice_end=ui_time+2.25
				sound.play_fx("claim" if ev[2]==0 else "lost")
			elif ev[0]=="control":
				if ev[2]>=0: sound.play_fx("claim" if ev[2]==0 else "lost")
			elif ev[0]=="blocked":
				if msg_until<=ui_time: toast("Путь закрыт. Отряд ждёт прохода")
			elif ev[0]=="ready" and ev[2]==0: sound.play_fx("ready")
			elif s.visible(0,ev[6] if ev[0]=="ray" and ev.size()>6 else ev[1]):
				if ev[0]=="ray":
					world.pulse(ev)
					sound.spatial("shot",world.xyz(ev[1],ev[5] if ev.size()>5 else 1.3))
				elif ev[0]=="impact":
					world.impact(ev)
					if ev[5] in [1,3]: sound.spatial("heavy" if ev[5]==3 else "smack",world.xyz(ev[1],1.15))
				elif ev[0]=="fall":
					world.effect(ev)
					sound.spatial("yell",world.xyz(ev[1],1.1))
				else:
					world.effect(ev)
					if ev[0]=="ruin" and ev[3]<0:
						toast("Пролом! Направьте защитников к бреши" if ev[2]==0 else "Пролом! Отряд штурмует базу")
		s.events.clear()
		selected=selected.filter(func(e):return s.all.has(e.id) and (e.team!=1 or s.visible(0,e.p)))
		if not selected and tool!="": tool=""
		if tool=="upgrade" and selected.front().level!=upgrade_from:
			tool=""
			toast("Улучшение завершено")
		if tool!="" and zoom_target<9:
			zoom_target=12
			world.zoom=zoom_target
			follow_id=0
		if s.tick>0 and s.tick%40==0 and s.teams[0].cash<R.WORKER[0] and not s.units(0,0):
			toast("Рабочих нет. Первый новый рабочий в штабе бесплатно")
		if follow_id:
			if s.all.has(follow_id):
				var u=s.all[follow_id]
				world.center=world.center.lerp(u.p,minf(1,dt*9*speed))
				world.camera_update()
			else: follow_id=0
		if reporting: director.update(self,dt*speed)
		world.sync(s,dt*speed,accumulator)
		sound.mix_city(s,world.center,dt)
		if down and dragged and not boxing and not placing_drag and not down_action and mouse_button!=MOUSE_BUTTON_RIGHT and zoom_target>=9:
			world.drag_to(drag_anchor,start+(pointer-start)*(1.0 if touch_ui else sensitivity[0]))
		if tool=="place": update_site()
		else: world.hide_site()
		if s.winner>=0:
			mode="end"
			sound.play_fx("ready" if s.winner==0 else "alarm")
	queue_redraw()

func toast(value):
	message=value
	msg_until=ui_time+2.7

func choose(list):
	selected=list
	roster_page=0
	if world: world.hide_site()
	tool=""
	msg_until=0

func center_on(p):
	follow_id=0
	world.center=p
	world.camera_update()

func worker():
	var best=null
	var score=INF
	for u in s.units(0,0):
		if u.order=="build": continue
		var d=u.p.distance_to(world.center)+{"idle":0,"gather":200}.get(u.order,100)+(30 if u.order=="gather" and u.goods==0 else 0)
		if d<score:
			score=d
			best=u
	if not best: toast("Все рабочие строят" if s.units(0,0) else "Нужен рабочий из штаба")
	return best

func builders():
	return selected.filter(func(u):return u.team==0 and u.kind=="man" and u.k==0)

func troops():
	return selected.filter(func(u):return u.team==0 and u.kind=="man" and u.k>0)

func act(a):
	sound.play_fx("click")
	flash=a
	flash_end=ui_time+0.14
	var e=selected.front() if selected else null
	var k=int(a.right(1)) if a.right(1).is_valid_int() else 0
	match a:
		"sound":
			muted=not muted
			sound.silence(muted)
		"f0","f1": faction=k
		"d0","d1","d2": difficulty=k
		"captain_focus":
			var u=s.teams[0].captain
			if u:
				choose([u])
				center_on(u.p)
		"captain":
			var u=s.teams[0].captain
			if u:
				if not s.call_squad(0): toast("Способность ещё не готова")
			else:
				u=s.hire_captain(0)
				if u:
					choose([u])
					center_on(u.p)
					toast(R.CAPTAINS[faction]+" в строю · способность справа вверху")
				else: toast(s.reason)
		"map_choice0","map_choice1","map_choice2": condition=k
		"remix":
			condition=(condition+1)%3
			match_seed=0
			start_match()
		"play":
			if mode=="menu": match_seed=0
			start_match()
		"menu":
			mode="menu"
			selected.clear()
			world.queue_free()
			world=null
			s=null
			paused=false
			sound.stop()
		"pause":
			settings_open=false
			paused=not paused
		"settings","help":
			settings_open=true
			paused=true
		"defaults":
			sensitivity=DEFAULTS.duplicate()
			save_controls()
		"prev","next":
			roster_page=posmod(roster_page+(1 if a=="next" else -1),ceili(selected.size()/5.0))
		"upgrade":
			upgrade_from=e.level
			tool="upgrade"
		"confirm": place_at(cell)
		"blocked": toast(site_reason)
		"report":
			if reporting: director.leave(self)
			else: director.enter(self)
		"zone0","zone1","zone2":
			var group=troops()
			if group and tool!="rally":
				s.occupy(group,k,together)
				toast("Занять и удерживать   /   "+R.LOCATIONS[k])
				tool=""
			else:
				center_on(R.DISTRICTS[k])
				toast(R.LOCATIONS[k]+"   /   "+R.BENEFITS[k])
		"view":
			world.hide_site()
			tool=""
			if zoom_target<9:
				world.street_yaw=0.07
				follow_id=0
				zoom_target=20
			else:
				var unit=selected.front() if selected else null
				world.street_yaw=0.07
				if unit and unit.kind=="man" and unit.team==0:
					center_on(unit.p)
					follow_id=unit.id
				elif unit and unit.kind=="house": center_on(unit.p+Vector2(0,unit.r+1.6))
				zoom_target=5.1
				toast("Стрелки — движение   /   Сдвиг в сторону — поворот")
			world.zoom=zoom_target
		"pace":
			together=not together
			for u in troops(): u.pace=u.speed
			if together: s.match_pace(troops())
			toast("Общий темп до контакта" if together else "Каждый движется со своей скоростью")
		"speed": speed=3-speed
		"base":
			choose([s.teams[0].hq])
			center_on(R.BASE[0])
		"army":
			if s.army(0): choose(s.army(0))
			else: toast("Нанимайте бойцов в казарме")
		"worker":
			var u=worker()
			if u:
				choose([u])
				center_on(u.p)
		"alarm": center_on(alarm)
		"build":
			if not builders() or (builders().size()==1 and builders()[0].order=="build"):
				var u=worker()
				if not u: return
				choose([u])
			else: choose(builders())
			tool="build"
		"back":
			if tool=="build": choose([])
			tool=""
			msg_until=0
			world.hide_site()
		"clear": choose([])
		"cash","scrap":
			tool=""
			world.hide_site()
			for u in builders():
				var n=s.supply(u,0 if a=="cash" else 1)
				if n:
					s.assign(u,n)
					toast("Рабочий отправлен в банк" if a=="cash" else "Рабочий отправлен на свалку")
				else: toast("Нет доступного источника на своей стороне")
		"send","assist":
			var u=worker()
			if u:
				s.assign(u,e)
				choose([u])
		"stop","hold":
			tool=""
			world.hide_site()
			for u in selected: s.reset(u,"idle" if a=="stop" else "hold")
			toast("Удержание позиции" if a=="hold" else "Приказ снят")
		"move","attack","patrol","rally":
			msg_until=0
			tool=a
		"retreat":
			for u in selected: s.move(u,R.BASE[0]+Vector2(0,-4),"retreat")
			if together: s.match_pace(selected)
		"lane0","lane1","lane2":
			if tool=="rally":
				e.lane=k
				e.rally=R.LANES[k]
			else: s.lane(troops(),k,together)
			tool=""
			toast(R.LOCATIONS[k]+"   /   Захватить район и идти к штабу")
		_:
			if a.begins_with("cancel_"):
				s.cancel(e,int(a.get_slice("_",1)))
			elif a.begins_with("unit_"):
				var u=s.all.get(int(a.get_slice("_",1)))
				if u and u in selected: choose([u])
			elif a.begins_with("site"):
				var reason=s.build_lock(0,k)
				if not reason: reason=missing(s.build_cost(0,k))
				if reason:
					toast(reason)
					return
				if k==6:
					place_at(R.TOWER_SITE[0])
					if selected and selected.front().kind=="house": center_on(R.TOWER_SITE[0])
					return
				tool="place"
				kind=k
				msg_until=0
				preview_point=size*0.5
				# Begin with a free lot in view, even when the HQ occupies the center.
				for offset in [Vector2.ZERO,Vector2(-6,-6),Vector2(0,-6),Vector2(5,-5),Vector2(-6,0)]:
					var candidate=(world.center+offset).round()
					var q=world.project(candidate)
					if over_board(q) and not s.site(0,kind,candidate):
						preview_point=q
						break
				update_site()
			elif a.begins_with("train") or a=="up0" or a.begins_with("tech"):
				if a=="up0" and (tool!="upgrade" or e.level!=upgrade_from): return
				if not s.enqueue(e,a.left(-1),k): toast(s.reason)
				else:
					tool=""
					msg_until=0

func pick(q):
	var best=null
	var score=INF
	for e in s.all.values():
		if e.team!=0 and not (s.explored(0,e.p) if e.team==-1 else s.visible(0,e.p)): continue
		if not world.in_front(e): continue
		var h=0.88 if e.kind=="man" else 1.2
		var middle=world.xyz(e.p,h)
		# A behind-camera worker can project onto the opposite gate. Never
		# grow a hit disc from two points on different sides of the eye plane.
		if not world.camera.is_position_in_frustum(middle): continue
		var p=world.camera.unproject_position(middle)
		var rim=middle+world.camera.global_basis.x*(e.r+0.25)
		var radius=maxf(22,world.camera.unproject_position(rim).distance_to(p))
		var d=p.distance_to(q)
		if e.kind=="house" and zoom_target>=9:
			var label=building_label_rect(e)
			if label.grow_individual(0,1,0,11).has_point(q): return e
		if d<=radius and d/radius+(0.0 if e.kind=="man" else 0.6)<score:
			score=d/radius+(0.0 if e.kind=="man" else 0.6)
			best=e
	return best

func update_site():
	cell=world.ground(preview_point).round()
	site_reason=s.site(0,kind,cell)
	if not site_reason:
		site_reason=missing(s.build_cost(0,kind))
		if not site_reason: msg_until=0
	world.show_site(kind,faction,cell,site_reason=="")

func place_at(p):
	var b=s.build(0,kind,p,builders())
	if b:
		choose([b])
		sound.play_fx("click")
	else: toast(s.reason)

func march(p,order):
	for i in selected.size():
		var offset=Vector2.from_angle(i*2.4)*sqrt(i)*0.72
		s.move(selected[i],Vector2(s.free_cell(p+offset)),order)
	if together: s.match_pace(selected)
	pin=p
	pin_until=ui_time+0.55

func attack_selection(target):
	if R.protected_building(target):
		toast("Здание защищено. Атакуйте вышку или штаб")
		return
	for u in troops(): s.attack(u,target)

func command(q,right):
	if reporting:
		director.leave(self)
		return
	var p=world.ground(q)
	var e=pick(q)
	if zoom_target<9:
		if e and e.team==0 and e.kind=="man":
			choose([e])
			follow_id=e.id
		else: follow_id=0
		return
	if tool=="place":
		if right: act("back")
		else: place_at(p)
		return
	if tool=="upgrade": return
	p=p.clamp(Vector2.ONE,Vector2(R.SIZE)-Vector2.ONE)
	if (right or touch_ui or tool=="attack") and not e and troops() and s.forts[1]:
		for w in s.forts[1].sections:
			if w.hp<=0 or not s.visible(0,w.p) or not world.in_front(w): continue
			var a=world.project(w.a,1.0)
			var b=world.project(w.b,1.0)
			if q.distance_to(Geometry2D.get_closest_point_to_segment(q,a,b))<19:
				attack_selection(w)
				toast("Пробить ограду и штурмовать штаб")
				tool=""
				return
	if tool in ["move","attack","patrol"]:
		if tool=="attack" and e and e.team==1:
			attack_selection(e)
		else: march(p,"advance" if tool=="attack" else tool)
		tool=""
		return
	if tool=="rally" or (right and selected and selected[0].kind=="house" and selected[0].team==0 and selected[0].k in [0,4]):
		selected[0].rally=p
		selected[0].lane=-1
		tool=""
		toast("Точка сбора назначена")
		return
	var give_order=right or touch_ui
	if give_order and e and e.team==0 and e.kind=="house" and e.built<1 and builders():
		for u in builders(): s.assign(u,e)
		choose([e])
	elif e and e.team==0 and not right:
		if e.kind=="man" and (double_down or (tapped==e.id and ui_time-last_tap<0.39)):
			choose(s.units(0,e.k).filter(func(u):return world.in_front(u) and over_board(world.project(u.p,0.8))))
		elif shift_down and e.kind=="man" and selected and selected[0].kind=="man" and selected[0].team==0 and (e.k==0)==(selected[0].k==0):
			if e in selected: selected.erase(e)
			else: selected.append(e)
		else: choose([e])
		last_tap=ui_time
		tapped=e.id
	elif give_order and e and e.kind=="node" and builders():
		for u in builders(): s.assign(u,e)
	elif give_order and e and e.team==1 and troops():
		attack_selection(e)
	elif e and not right: choose([e])
	elif give_order and selected and selected[0].kind=="man" and selected[0].team==0:
		march(p,"move")
	elif not right: choose([])

func scroll_zoom(mult):
	if reporting and not paused: director.leave(self)
	if mode=="battle" and not paused and tool!="upgrade" and mult>0:
		zoom_target=clampf(zoom_target*pow(mult,sensitivity[2]),4.6 if not tool else 9.0,42)
		if zoom_target>=9:
			follow_id=0
			world.street_yaw=0.07
		world.zoom=zoom_target

func set_slider(p):
	var r=sliders[adjust]
	var f=clampf((p.x-r.position.x)/r.size.x,0,1)
	sensitivity[adjust]=snappedf(0.25+1.75*f,0.05)

func press(p,b,shift=false,twice=false):
	if down: return
	touch_ui=b==0
	shift_down=shift
	double_down=twice
	placing_drag=false
	start=p
	last=p
	pointer=p
	down=true
	mouse_button=b
	down_at=ui_time
	down_action=action_at(p)
	held=down_action
	held_since=ui_time
	dragged=false
	boxing=false
	long_info=false
	if paused and down_action.begins_with("tune"):
		adjust=int(down_action.right(1))
		set_slider(p)
		return
	if mode=="battle" and not paused:
		if reporting and not down_action:
			director.leave(self)
			down_action="skip"
		if down_action=="map":
			var dest=(p-map_rect.position)/map_rect.size*Vector2(R.SIZE)
			if b==MOUSE_BUTTON_RIGHT:
				for u in troops(): s.move(u,dest,"advance")
				if together: s.match_pace(troops())
			else: center_on(dest)
		elif not down_action and zoom_target>=9:
			drag_anchor=world.ground(p)
			if tool=="place":
				preview_point=p
				update_site()

func motion(p):
	pointer=p
	if mode=="battle" and not paused and tool=="place" and not down and over_board(p):
		preview_point=p
		update_site()
	if not down: return
	if adjust>=0:
		set_slider(p)
		return
	var first=not dragged
	if p.distance_to(start)>(9 if touch_ui else 6): dragged=true
	if mode=="battle" and not paused:
		if down_action=="map" and mouse_button!=MOUSE_BUTTON_RIGHT:
			center_on(((p-map_rect.position)/map_rect.size).clamp(Vector2.ZERO,Vector2.ONE)*Vector2(R.SIZE))
		elif dragged and not down_action and mouse_button!=MOUSE_BUTTON_RIGHT:
			if first:
				var long_touch=touch_ui and ui_time-down_at>=0.32
				placing_drag=tool=="place" and long_touch
				boxing=(long_touch and not placing_drag) or (shift_down and not touch_ui)
				box_start=start
			if zoom_target<9:
				boxing=false
				world.street_yaw=wrapf(world.street_yaw-(p.x-last.x)*0.0048,-PI,PI)
				if absf(p.y-last.y)>absf(p.x-last.x):
					center_on(world.center+Vector2(sin(world.street_yaw),cos(world.street_yaw))*(last.y-p.y)*0.019)
				else: world.camera_update()
			elif placing_drag:
				preview_point=p
				update_site()
			elif not boxing:
				follow_id=0
				var target=start+(p-start)*(1.0 if touch_ui else sensitivity[0])
				world.drag_to(drag_anchor,target)
	if dragged: last=p

func drop_pointer():
	down=false
	held=""
	boxing=false
	placing_drag=false
	adjust=-1

func release(p):
	if not down: return
	if adjust>=0:
		set_slider(p)
		save_controls()
	elif down_action:
		var info=touch_ui and tips.has(down_action) and (long_info or ui_time-down_at>=0.44)
		if not info and down_action not in ["map","skip"] and p.distance_to(start)<32 and action_at(p)==down_action:
			act(down_action)
	elif mode=="battle" and not paused:
		if placing_drag:
			if over_board(p): command(p,false)
		elif boxing:
			var r=Rect2(start,p-start).abs()
			var list=s.units(0).filter(func(u):return world.in_front(u) and r.has_point(world.project(u.p,0.8)) and over_board(world.project(u.p,0.8)))
			var fighters=list.filter(func(u):return u.k!=0)
			choose(fighters if fighters else list)
		elif not dragged and p.distance_to(start)<=(9 if touch_ui else 6) and over_board(p):
			command(p,mouse_button==MOUSE_BUTTON_RIGHT)
	drop_pointer()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		touches.clear()
		drop_pointer()

func _input(ev):
	if ev is InputEventScreenTouch:
		if ev.pressed:
			touches[ev.index]=ev.position
			if touches.size()==1: press(ev.position,0,false,ev.double_tap)
			else:
				drop_pointer()
				pinch=touches.values()[0].distance_to(touches.values()[1])
		else:
			touches.erase(ev.index)
			if not touches: release(ev.position)
	elif ev is InputEventScreenDrag:
		touches[ev.index]=ev.position
		if touches.size()>=2:
			var d=touches.values()[0].distance_to(touches.values()[1])
			if d>1 and pinch>1: scroll_zoom(pinch/d)
			pinch=d
		elif down: motion(ev.position)
	elif ev is InputEventPanGesture and mode=="battle" and not paused and tool!="upgrade" and not down:
		if reporting: director.leave(self)
		if zoom_target<9:
			world.street_yaw=wrapf(world.street_yaw+ev.delta.x*0.013*sensitivity[1],-PI,PI)
			world.camera_update()
			return
		var focus=size*0.5
		world.drag_to(world.ground(focus),focus-ev.delta*6*sensitivity[1])
	elif ev is InputEventMagnifyGesture and ev.factor>0: scroll_zoom(1.0/ev.factor)
	elif ev is InputEventMouseButton and touches.is_empty():
		if ev.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			if ev.pressed: scroll_zoom(pow(1.13,ev.factor*(1 if ev.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)))
		elif ev.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			if ev.pressed: press(ev.position,ev.button_index,ev.shift_pressed,ev.double_click)
			elif mouse_button==ev.button_index: release(ev.position)
	elif ev is InputEventMouseMotion and touches.is_empty():
		touch_ui=false
		motion(ev.position)
	elif ev is InputEventKey and ev.pressed and not ev.echo and mode=="battle":
		if ev.keycode==KEY_SPACE:
			drop_pointer()
			act("pause")
			return
		if not paused and ev.keycode==KEY_R and tool!="upgrade":
			act("report")
			return
		if reporting and not paused:
			if ev.keycode==KEY_ESCAPE: director.leave(self)
			return
		if ev.keycode==KEY_ESCAPE:
			if down: drop_pointer()
			elif paused: act("pause")
			elif tool: act("back")
			elif selected: choose([])
			else: act("pause")
			return
		if paused or tool=="upgrade" or zoom_target<9: return
		if ev.keycode>=KEY_1 and ev.keycode<=KEY_9:
			if ev.ctrl_pressed or ev.meta_pressed:
				groups[ev.keycode]=selected.map(func(u):return u.id)
				toast("Группа %d сохранена"%(ev.keycode-KEY_0))
			elif groups.has(ev.keycode): choose(groups[ev.keycode].filter(func(id):return s.all.has(id) and s.all[id].team==0).map(func(id):return s.all[id]))
		if ev.keycode==KEY_A: act("army")
		if ev.keycode==KEY_H: act("base")
		if ev.keycode==KEY_B: act("build")
