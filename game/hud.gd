extends "res://game/icons.gd"
const R=preload("res://game/rules.gd")
const BG=Color("15131e")
const PANEL=Color("272332")
const INK=Color("101017")
const PAPER=Color("fff3db")
const MUTED=Color("c2b9c9")
const GOLD=Color("ffda35")
const BAD=Color("ff5c54")
const GOOD=Color("95e692")
const COLORS=[Color("c36aff"),Color("ff812f")]
const DIFF=["Лёгкий","Средний","Сложный"]
const COVER=preload("res://assets/cover.png")
var title_font=SystemFont.new()
var font=SystemFont.new()
var buttons=[]
var mode="menu"
var faction=0
var difficulty=1
var condition=0
var match_seed=0
var s
var world
var selected=[]
var groups={}
var tool=""
var kind=0
var pointer=Vector2(-1,-1)
var box_start=Vector2.ZERO
var boxing=false
var paused=false
var settings_open=false
var together=true
var message=""
var msg_until=0.0
var alarm=Vector2.ZERO
var alarm_until=0.0
var pin=Vector2.ZERO
var pin_until=0.0
var muted=false
var map_rect=Rect2()
var speed=1
var ui_time=0.0
var zoom_target=20.0
var follow_id=0
var reporting=false
var broadcast_title=""
var capture_notice=""
var notice_end=0.0
const TOP=52
const BOTTOM=122
const START=550
const STEEL=Color("34333e")
const TIN=Color("524e5b")
const ROMAN=["","I","II","III"]
const TUNE=["Мышь","Трекпад","Масштаб"]
const DEFAULTS=[1.0,0.5,1.0]
const PREFS="user://controls.cfg"
var sensitivity=DEFAULTS.duplicate()
var sliders=[]
var tips={}
var held=""
var held_since=0.0
var hovered=""
var hover_since=0.0
var flash=""
var flash_end=0.0
var touch_ui=false
var roster_page=0
var cell=Vector2.ZERO
var site_reason=""
var menu_regions=[]
var preview_lane=-1
var route_key=[]
var route_cells=PackedVector2Array()

func action_at(p):
	for item in buttons:
		if item[0].has_point(p): return item[1]
	for r in menu_regions:
		if r.has_point(p): return "skip"
	return ""

func over_board(p):
	return Rect2(Vector2.ZERO,size).has_point(p) and action_at(p)==""

func save_controls():
	var cfg=ConfigFile.new()
	for i in 3: cfg.set_value("input",str(i),sensitivity[i])
	cfg.save(PREFS)


func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var cfg=ConfigFile.new()
	if cfg.load(PREFS)==OK:
		for i in 3: sensitivity[i]=clampf(cfg.get_value("input",str(i),DEFAULTS[i]),0.25,2.0)
	title_font.font_names=["Impact","DIN Condensed","Arial Narrow","Helvetica Neue"]
	title_font.font_weight=900
	font.font_names=["Arial","Helvetica Neue"]
	font.font_weight=700

func text_at(x,y,value,sz=18,c=PAPER,w=-1,center=false,heading=false):
	var f=title_font if heading else font
	var align=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(f,Vector2(x,y),str(value),align,w,sz,c)

func slab(rect,c,skew=0):
	var p=rect.position
	var a=Vector2(rect.size.x,0)
	var b=Vector2(0,rect.size.y)
	var d=Vector2(skew,0)
	draw_colored_polygon(PackedVector2Array([p+d,p+a+d,p+a+b-d,p+b-d]),c)

func button(rect,action,value,sub="",c=PANEL,fg=PAPER,sz=18,skew=0):
	buttons.append([rect,action])
	if rect.has_point(pointer): c=c.lightened(0.13)
	slab(rect,c,skew)
	var y=rect.get_center().y
	text_at(rect.position.x,y+(sz*0.34 if sub=="" else -2),value,sz,fg,rect.size.x,true)
	if sub!="": text_at(rect.position.x,y+19,sub,14,fg.darkened(0.14) if fg==PAPER else fg,rect.size.x,true)

func _draw():
	var hot=action_at(pointer) if not touch_ui else held
	preview_lane=int(hot.right(1)) if hot.begins_with("lane") and not paused else -1
	buttons.clear()
	tips.clear()
	menu_regions.clear()
	sliders.clear()
	if mode=="menu":
		menu()
		return
	if mode=="end":
		results()
		return
	if reporting:
		draw_rect(Rect2(0,0,size.x,67),Color("110f1be9"))
		draw_rect(Rect2(0,size.y-64,size.x,64),Color("110f1be9"))
		slab(Rect2(23,13,139,41),BAD,5)
		draw_circle(Vector2(43,34),6,PAPER if fmod(ui_time,1.3)<1.0 else BAD)
		text_at(59,40,"В ЭФИРЕ",18,INK)
		text_at(187,40,R.clock(s.time),20,PAPER)
		zone_strip(size.x/2-180,11,120,false)
		button(Rect2(size.x-276,11,180,45),"report","К игре   ·   R","",GOLD,INK,17,3)
		button(Rect2(size.x-80,11,58,45),"pause","II","",STEEL,PAPER,19,3)
		draw_rect(Rect2(29,size.y-47,5,30),COLORS[faction])
		text_at(48,size.y-25,broadcast_title,22,PAPER,size.x-420)
		text_at(size.x-280,size.y-25,"РАЙОН 07   /   РЕПОРТЁР",17,MUTED,250)
		if s.leader>=0: control_banner(78)
	elif zoom_target<9:
		for e in s.all.values():
			if e.kind=="house" and (e.built<1 or e.upgrade) and world.in_front(e) and (e.team==0 or s.visible(0,e.p)):
				work_bar(e)
		slab(Rect2(24,22,226,45),Color("17151eea"),3)
		text_at(42,52,R.clock(s.time),20,PAPER)
		text_at(121,51,"СЛЕЖЕНИЕ" if follow_id else "УЛИЦА",16,GOLD)
		if s.leader>=0: control_banner(80)
		button(Rect2(size.x-399,22,157,48),"report","Репортёр","",INK,PAPER,18,3)
		button(Rect2(size.x-229,22,133,48),"view","↑ Обзор","",GOLD,INK,18,3)
		button(Rect2(size.x-85,22,60,48),"pause","II","",BG,PAPER,20,3)
		if alarm_until>ui_time: button(Rect2(24,size.y-84,191,51),"alarm","Под атакой  →","",BAD,INK,17,3)
		if msg_until>ui_time:
			slab(Rect2(size.x/2-302,size.y-81,604,43),Color("13121ddd"),3)
			text_at(size.x/2-302,size.y-53,message,17,PAPER,604,true)
	else:
		overlay()
		top()
		dock()
		minimap()
	if paused: pause_panel()
	elif tool=="upgrade": confirm_upgrade(selected.front())
	else: draw_hint()

func menu():
	var w=size.x
	var h=size.y
	draw_texture_rect(COVER,Rect2(0,0,w,h),false)
	draw_rect(Rect2(0,0,w*0.29,h),Color(0.045,0.036,0.06,0.89))
	draw_colored_polygon([Vector2(w*0.29,0),Vector2(w*0.443,0),Vector2(w*0.363,h),Vector2(w*0.29,h)],Color(0.045,0.036,0.06,0.89))
	var x=55
	var y=(h-800)*0.5
	draw_set_transform(Vector2(x,y+47),-0.058,Vector2(minf(1.09,405.0/title_font.get_string_size("STREET",HORIZONTAL_ALIGNMENT_LEFT,-1,138).x),1))
	for i in 2:
		var word=["STREET","WARS"][i]
		var by=[122,246][i]
		var sz=[138,151][i]
		text_at(6,by+7,word,sz,Color("7927a1"),-1,false,true)
		text_at(0,by,word,sz,PAPER if not i else GOLD,-1,false,true)
	var rng=RandomNumberGenerator.new()
	rng.seed=341
	for i in 370:
		var p=Vector2(rng.randf_range(0,304),rng.randf_range(17,248))
		draw_line(p,p+Vector2(rng.randf_range(0,4),-0.8),Color(0.03,0.02,0.07,0.68),rng.randf_range(0.5,2.4))
	slab(Rect2(1,263,259,34),Color("9140d5"),6)
	text_at(15,288,"В О Й Н А   Р А Й О Н О В",18,PAPER)
	draw_set_transform(Vector2.ZERO)
	text_at(x,y+390,"ВЫБЕРИ СТОРОНУ",16,MUTED)
	for i in 2:
		var r=Rect2(x+i*183,y+407,174,60)
		button(r,["f0","f1"][i],R.SIDE[i].to_upper(),"",COLORS[i] if faction==i else PANEL,INK if faction==i else PAPER,20,3)
		if faction!=i: draw_line(r.position+Vector2(-2,59),r.end, COLORS[i],3)
	text_at(x,y+497,["Быстрые бойцы и ранние атаки","Крепкая оборона и бой в группе"][faction],18,PAPER)
	text_at(x,y+556,"СЛОЖНОСТЬ ИИ",16,MUTED)
	for i in 3:
		button(Rect2(x+122*i,y+572,114,49),"d"+str(i),DIFF[i],"",PAPER if difficulty==i else PANEL,INK if difficulty==i else PAPER,17,3)
	for i in 3:
		button(Rect2(x+122*i,y+638,114,45),"map_choice"+str(i),R.CONDITIONS[i],"",GOLD if i==condition else PANEL,INK if i==condition else PAPER,16,3)
	text_at(x,y+705,R.PREVIEW[condition],14,PAPER,390)
	button(Rect2(x,y+720,357,57),"play","НАЧАТЬ БОЙ    →","",GOLD,INK,23,5)
	button(Rect2(w-162,29,131,48),"sound","Звук  "+("выкл" if muted else "вкл"),"",INK,PAPER,16,3)

func label_height(e):
	if e.k==6: return 6.15+0.44*(e.level-1)
	return R.BUILD[e.k][5]*1.7+1.15

func building_label_rect(e):
	var pos=world.project(e.p,label_height(e))
	var width=144 if R.protected_building(e) else 122
	return Rect2(pos.x-width/2,pos.y-25,width,24)

func work_bar(e):
	var progress=e.built if e.built<1 else 1.0-e.upgrade.left/e.upgrade.total
	var anchor=world.project(e.p,maxf(0.35,e.built*R.BUILD[e.k][5]))
	var width=clampf(1900.0/world.distance_frame,112,144)
	var left=anchor.x-width/2
	draw_rect(Rect2(left-3,anchor.y-21,width+6,34),INK)
	text_at(left,anchor.y-5,("Стройка" if e.built<1 else "Улучшение")+" %d%%"%int(progress*100),13,PAPER,width,true)
	draw_rect(Rect2(left,anchor.y,width,9),TIN)
	draw_rect(Rect2(left,anchor.y,width*progress,9),GOLD)

func zone_color(team):
	return COLORS[s.teams[team].side] if team>=0 else Color("c9beab")

func zone_strip(x,y,width,interactive=true):
	for i in 3:
		var z=s.zones[i]
		var col=zone_color(z.owner)
		var r=Rect2(x+i*width,y,width-5,44)
		var label="zone"+str(i)
		var active=interactive and (r.has_point(pointer) or held==label)
		slab(r,col.darkened(0.52 if active else 0.74),3)
		if interactive:
			buttons.append([r,label])
			var action="Занять и удерживать" if selected and selected[0].kind=="man" and selected[0].k and selected[0].team==0 else "Перейти к точке"
			tips[label]=R.LOCATIONS[i]+"   /   "+R.BENEFITS[i]+"\n"+action+"\nУдерживайте три района 2 минуты для победы"
		var c=GOLD if z.contested else col
		glyph(r.position+Vector2(17,21),["cash","radio","note"][i],20,c)
		text_at(r.position.x+31,y+27,R.LOCATIONS[i],16,PAPER,width-34)
		draw_rect(Rect2(r.position.x,r.end.y-4,r.size.x,4),col)
		if z.contested: draw_rect(Rect2(r.position.x,r.end.y-4,r.size.x,4),GOLD)
		elif z.claim>=0: meter(r.position.x,r.end.y-6,r.size.x,z.progress,zone_color(z.claim),6)

func control_banner(y):
	var left=ceili(R.CONTROL_TIME-s.control_ticks*0.1)
	var col=zone_color(s.leader)
	var x=size.x/2-210
	slab(Rect2(x,y,420,39),INK,6)
	text_at(x,y+24,("Удержите районы" if s.leader==0 else "Прервите контроль врага")+"   ·   "+R.clock(left),17,PAPER,420,true)
	meter(x,y+34,420,s.control_ticks*0.1/R.CONTROL_TIME,col,5)

func district_status(i):
	var z=s.zones[i]
	var label=R.LOCATIONS[i].to_upper()
	if z.claim<0: return label
	var phase="Снять флаг" if z.owner>=0 else "Захват"
	if z.decay: phase="Откат"
	var seconds=ceili(R.CAPTURE*(z.progress if z.decay else 1.0-z.progress)-0.00001)
	return label+"  ·  %s  %d с"%[phase,seconds]

func district_labels():
	for i in 3:
		var z=s.zones[i]
		if world.camera.is_position_behind(world.xyz(z.p)): continue
		var point=world.project(z.p+Vector2(0,-3.35),2.45 if z.contested or z.claim>=0 else 0.38)
		if point.y<TOP+25 or point.y>size.y: continue
		var c=zone_color(z.owner)
		var label=district_status(i)
		var w=204 if z.claim>=0 else 96
		var x=point.x-w/2
		if z.contested:
			slab(Rect2(point.x-46,point.y-46,92,22),INK,3)
			text_at(point.x-46,point.y-30,"Идёт бой",14,GOLD,92,true)
		slab(Rect2(x,point.y-23,w,24),INK,4)
		text_at(x,point.y-6,label,14,GOLD if z.contested else PAPER,w,true)
		draw_rect(Rect2(x,point.y,w,4),c)
		if z.claim>=0: meter(x,point.y,w,z.progress,zone_color(z.claim),5)

func overlay():
	# One small tag per section under fire, not a row of permanent bars.
	for w in s.walls.values():
		if s.time-w.hit>2.8 or not s.visible(0,w.p) or not world.in_front(w): continue
		var point=world.project(w.p,2.38)
		slab(Rect2(point.x-42,point.y-18,84,24),INK,2)
		text_at(point.x-42,point.y-3,("ПРОБИТЬ" if w.team else "ЗАЩИТИТЬ"),12,GOLD,84,true)
		meter(point.x-40,point.y,80,w.hp/w.maxhp,BAD if not w.team else GOLD,4)
	for e in s.all.values():
		if e.team!=0 and not (s.explored(0,e.p) if e.team==-1 else s.visible(0,e.p)): continue
		var active=e in selected
		if not world.in_front(e): continue
		var p=world.project(e.p)
		if active and world.distance_frame>8:
			var ring=PackedVector2Array()
			for i in 33: ring.append(world.project(e.p+Vector2.from_angle(i*PI/16)*(e.r+0.35),0.08))
			draw_polyline(ring,GOLD,3,true)
			if e.kind=="house" and e.rally!=Vector2.ZERO:
				var rp=world.project(e.rally)
				draw_dashed_line(p,rp,GOLD,2,7)
				draw_circle(rp,7,GOLD)
			if e.kind=="man" and e.order in ["advance","patrol","move","retreat","occupy"]:
				draw_dashed_line(p,world.project(e.dest),Color(1,0.9,0.4,0.57),1.5,8)
		if e.kind=="node":
			if world.distance_frame>8 and e.p.distance_to(world.center)<18:
				var q=world.project(e.p,3.35*world.views[e.id].root.scale.y if e.k==0 and world.views.has(e.id) else 2.4)
				draw_circle(q,12,INK)
				glyph(q,["cash","scrap"][e.k],17,GOLD)
			continue
		var house=e.kind=="house"
		if house and (e.built<1 or e.upgrade):
			work_bar(e)
		if not house and e.buff>s.time and not e.captain:
			var mark=world.project(e.p,2.52)
			var chevron=PackedVector2Array([mark+Vector2(-5,-4),mark,mark+Vector2(5,-4)])
			draw_polyline(chevron,INK,7,true)
			draw_polyline(chevron,COLORS[e.side],3,true)
		if not house and e.captain:
			var tag=world.project(e.p,3.20)
			var caption=R.CAPTAINS[e.side]
			var width=92
			if e.buff>s.time:
				width=142
				caption+="  ·  %d с"%ceili(e.buff-s.time)
			slab(Rect2(tag.x-width/2,tag.y-21,width,21),INK,3)
			text_at(tag.x-width/2,tag.y-5,caption,15,COLORS[e.side],width,true)
		if not active and not house and e.team==0 and e.hp>=e.maxhp: continue
		if world.distance_frame<=8 and e.hp>=e.maxhp: continue
		var ht=label_height(e) if house else 2.12
		var pos=world.project(e.p,ht)
		var protected_site=R.protected_building(e)
		if not protected_site:
			var bar=78 if house else 33
			draw_rect(Rect2(pos.x-bar/2-2,pos.y-2,bar+4,10),INK)
			draw_rect(Rect2(pos.x-bar/2,pos.y,bar*e.hp/e.maxhp,6),COLORS[e.side] if e.team==0 else BAD)
		if house:
			var label=building_label_rect(e)
			draw_rect(label,Color("17141fea"))
			if protected_site: glyph(label.position+Vector2(14,12),"hold",15,COLORS[e.side])
			text_at(label.end.x-122,pos.y-7,R.title(e)+" "+ROMAN[e.level],15,PAPER,122,true)
	district_labels()
	if preview_lane>=0 and selected and (tool=="rally" or (selected.front().kind=="man" and selected.front().k>0)):
		show_route(preview_lane,selected.front().p)
	if boxing:
		var rect=Rect2(box_start,pointer-box_start).abs()
		draw_rect(rect,Color(1,0.84,0.2,0.15))
		draw_rect(rect,GOLD,false,2)
	if tool=="place":
		if s.teams[0].hq.level<3:
			for span in R.fence_runs(3):
				var z=R.FRONT[0]
				draw_dashed_line(world.project(Vector2(span.x-0.5,z)),world.project(Vector2(span.y+0.5,z)),Color(GOLD,0.72),3,7)
			var pad=world.project(R.TOWER_SITE[0])
			draw_circle(pad,14,INK)
			stamp(Rect2(pad-Vector2(13,13),Vector2(26,26)),true,faction,6)
		var p=cell
		var col=GOOD if site_reason=="" else BAD
		var points=PackedVector2Array()
		for q in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
			points.append(world.project(p+q*R.BUILD[kind][5]))
		draw_colored_polygon(points,Color(col,0.28))
		draw_polyline(points,col,3)
	if pin_until>ui_time:
		draw_arc(world.project(pin),9+23*(pin_until-ui_time),0,TAU,30,GOLD,3,true)

func show_route(lane,from):
	# A representative line through the same walkable grid as the units.
	var key=[lane,from.round(),s.revision,selected.front().id]
	if key!=route_key:
		route_key=key
		route_cells.clear()
		var start_cell=s.free_cell(from)
		for dest in R.route(lane,0):
			if dest!=R.BASE[1] and dest.y>from.y+0.5: continue
			var map=s.nav(0)
			var end=s.free_cell(dest,map)
			if dest==R.BASE[1] and s.forts[1] and not s.forts[1].breaches:
				end=Vector2i(R.GATES[lane],R.FRONT[1]+1)
			var segment=map.get_point_path(start_cell,end,false)
			if segment.is_empty():
				route_cells.clear()
				break
			if not route_cells.is_empty(): segment.remove_at(0)
			route_cells.append_array(segment)
			if not route_cells.is_empty(): start_cell=Vector2i(route_cells[-1])
	var points=PackedVector2Array()
	for q in route_cells:
		if not world.camera.is_position_behind(world.xyz(q)):
			points.append(world.project(q,0.16))
	if points.size()<2: return
	draw_polyline(points,Color("14101daa"),10,true)
	draw_polyline(points,GOLD,4,true)
	for j in range(1,points.size(),3):
		var dir=(points[j]-points[j-1]).normalized()
		var wing=dir.orthogonal()*7
		draw_colored_polygon([points[j]+dir*10,points[j]-dir*6+wing,points[j]-dir*6-wing],GOLD)

func metal(r):
	draw_rect(r,Color("17161ef9"))
	draw_rect(Rect2(r.position,Vector2(r.size.x,r.size.y*0.42)),Color("48455422"))
	var rng=RandomNumberGenerator.new()
	rng.seed=1234
	for i in int(r.size.x*0.12):
		var p=r.position+Vector2(rng.randf()*r.size.x,rng.randf()*r.size.y)
		draw_line(p,p+Vector2(rng.randf_range(1,10),-1),Color("eadff014"),1)

func tile(r,action,hint,hot=false,locked=false):
	buttons.append([r,action])
	tips[action]=hint
	var lit=(not touch_ui and r.has_point(pointer)) or held==action
	var c=GOLD if hot else (Color("25242d") if locked else STEEL)
	if lit: c=c.lightened(0.13)
	var press_depth=1.0 if held==action else (clampf((flash_end-ui_time)*7,0,1) if flash==action else 0.0)
	var panel=r.grow(-press_depth*2)
	slab(panel,c,1.5)
	draw_line(panel.position+Vector2(2,0),Vector2(panel.end.x,panel.position.y),Color("ffffff24"),1)
	if lit or press_depth>0:
		draw_rect(panel.grow(-1),PAPER if hot else GOLD,false,1.5)
	return INK if hot else (MUTED if locked else PAPER)

func icon_key(r,a,icon,caption,hint,hot=false):
	var c=tile(r,a,hint,hot)
	var q=r.get_center()
	glyph(q-Vector2(0,8 if caption else 0),icon,24,c)
	if caption: text_at(r.position.x,r.end.y-5,caption,13,c,r.size.x,true)

func top():
	var t=s.teams[0]
	var pop=s.population(0)
	var bar=Rect2(0,0,size.x,TOP)
	menu_regions.append(bar)
	metal(bar)
	draw_rect(Rect2(0,TOP-2,size.x,2),COLORS[faction])
	for i in 3:
		var x=29+120*i
		glyph(Vector2(x,25),["cash","scrap","population"][i],24,GOOD)
		text_at(x+20,33,["$"+str(t.cash),str(t.scrap),"%d/%d"%pop][i],21,GOLD if i==2 and pop[0]>=pop[1] else PAPER)
		if i<2: draw_line(Vector2(x+91,13),Vector2(x+91,37),TIN,1)
	var mid=size.x/2
	var zone_w=minf(122.0,(size.x-792.0)/3)
	zone_strip(351,3,zone_w)
	var clock_x=size.x-453
	glyph(Vector2(clock_x,25),"clock",17,MUTED)
	text_at(clock_x+14,32,R.clock(s.time),17)
	var live=Rect2(size.x-369,3,102,44)
	var live_c=tile(live,"report","Репортёр   /   R\nКамера сама выбирает видимые бои и захваты")
	draw_circle(live.position+Vector2(12,22),4,BAD)
	text_at(live.position.x+21,31,"Репортёр",15,live_c)
	var x=size.x-258
	icon_key(Rect2(x,3,56,44),"view","view","","Уличная камера  /  Следить за выбранным бойцом")
	var r=Rect2(x+62,3,69,44)
	var c=tile(r,"speed","Сменить скорость игры",speed==2)
	glyph(r.position+Vector2(19,22),"speed",20,c)
	text_at(x+94,31,"×%d"%speed,17,c)
	icon_key(Rect2(x+137,3,50,44),"pause","pause","","Пауза  /  Пробел")
	icon_key(Rect2(x+193,3,50,44),"settings","settings","","Настройки управления и звука")
	var prompt=""
	if msg_until>ui_time: prompt=message
	elif notice_end>ui_time: prompt=capture_notice
	elif tool=="place": prompt=site_reason if site_reason else "Нажмите на свободное место"
	elif tool=="rally": prompt="Выберите точку на карте или маршрут подкреплений"
	elif tool=="patrol": prompt="Укажите вторую точку патруля"
	elif tool=="move": prompt="Куда переместить отряд?"
	elif tool=="attack": prompt="Выберите противника, вышку, штаб или направление атаки"
	elif not s.building(0,4,false) and s.time<22:
		prompt="Постройте казарму. Захватите три района на 2 минуты или уничтожьте штаб"
	if s.leader>=0: control_banner(TOP+9)
	if prompt:
		var offset=48 if s.leader>=0 else 0
		var w=font.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+42
		slab(Rect2(mid-w/2,TOP+12+offset,w,35),Color("13121de6"),3)
		text_at(mid-w/2,TOP+35+offset,prompt,16,BAD if tool=="place" and site_reason!="" else GOLD,w,true)
	if alarm_until>ui_time: button(Rect2(17,TOP+14,186,46),"alarm","Под атакой  →","",BAD,INK,17,3)

	if t.hq.level>=2:
		var u=t.captain
		var wait_left=ceili(maxf(0,(u.cast+R.RECAST if u else t.rejoin)-s.time))
		var title=R.CALLS[faction] if u else R.CAPTAINS[faction]
		var sub=("%d с"%wait_left) if wait_left else ("Применить" if u else "Нанять · $%d"%R.CAPTAIN_PRICE)
		var x0=size.x-181
		button(Rect2(x0,TOP+11,164,54),"captain",title,sub,PANEL if wait_left else COLORS[faction],PAPER if wait_left else INK,16,3)
		tips["captain"]=R.CAPTAINS[faction]+"  /  "+R.CALLS[faction]+"\nДо 5 бойцов рядом · 6 с · перезарядка 42 с\n"+("Скорость +%d%%"%roundi((R.CHORUS_SPEED-1)*100) if not faction else "Получаемый урон −%d%%"%roundi((1-R.BRACE_DAMAGE)*100))
		if u: icon_key(Rect2(x0-56,TOP+11,49,54),"captain_focus","army","","Показать лидера")

func draw_hint():
	var a=action_at(pointer)
	if a!=hovered:
		hovered=a
		hover_since=ui_time
	if not tips.has(a) or not tips[a]: return
	if touch_ui:
		if held!=a or ui_time-held_since<0.44: return
	elif ui_time-hover_since<0.38: return
	var rows=tips[a].split("\n")
	var w=0.0
	for line in rows: w=maxf(w,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+38)
	var x=clampf(pointer.x-w*0.5,12,size.x-w-12)
	var h=22+rows.size()*22
	var y=TOP+14 if pointer.y<TOP else size.y-BOTTOM-h-14
	slab(Rect2(x,y,w,h),Color("14121bf9"),3)
	draw_rect(Rect2(x,y,4,h),GOLD)
	for i in rows.size(): text_at(x+17,y+27+i*22,rows[i],16,GOLD if i==0 else PAPER)

func quick(y):
	var x=129
	for i in 4:
		var a=["base","worker","army","build"][i]
		var tip=["Штаб  /  H\nВернуться на базу и выбрать штаб","Рабочий  /  Сначала свободный\nВыберите добычу или здание для стройки","Вся армия  /  A\nВыберите направление атаки","Строить  /  B\nВыбрать рабочего и открыть чертежи"][i]
		icon_key(Rect2(x+(i%2)*72,y+8+int(i/2)*55,66,50),a,a,["Штаб","Рабочий","Армия","Строить"][i],tip,i==3)

func dock():
	var y=size.y-BOTTOM
	var e=selected.front() if selected else null
	var r=Rect2(0,y,size.x if e else 280,BOTTOM)
	menu_regions.append(r)
	metal(r)
	draw_rect(Rect2(r.position,Vector2(r.size.x,2)),TIN)
	quick(y)
	if not e: return
	draw_line(Vector2(277,y+11),Vector2(277,size.y-10),TIN)
	var work=e.kind=="man" and e.team==0 and e.k==0
	if selected.size()>1 and not work: roster(y)
	else: identity(e,y)
	var w=size.x-START-14
	if tool=="build" or (work and tool==""):
		build_menu(y,w)
	elif tool not in ["","upgrade"]:
		if tool=="rally":
			lanes(y,w)
			row_key(Rect2(START,y+8,177,49),"back","back","Отмена","Отменить выбор точки")
			text_at(START+195,y+39,"Точка сбора  /  Выберите улицу или маршрут",17)
		elif tool=="place":
			stamp(Rect2(START,y+14,88,88),true,faction,kind)
			text_at(START+103,y+43,R.BUILD[kind][0],20)
			prices(START+113,y+70,s.build_cost(0,kind))
			var confirm=Rect2(size.x-338,y+31,171,60)
			if not site_reason: row_key(confirm,"confirm","confirm","Построить","Построить на отмеченной площадке",true)
			else:
				tile(confirm,"blocked",site_reason,false,true)
				glyph(confirm.position+Vector2(23,30),"lock",22,MUTED)
				text_at(confirm.position.x+43,confirm.position.y+36,"Построить",16,MUTED)
			row_key(Rect2(size.x-159,y+31,145,60),"back","back","Отмена","Отменить размещение")
		else:
			text_at(START,y+67,{"attack":"Атака","move":"Перемещение","patrol":"Патруль"}[tool]+"  /  Укажите цель",19)
			row_key(Rect2(size.x-184,y+31,170,60),"back","back","Отмена","Отменить команду")
	elif e.team!=0:
		if e.kind=="node":
			row_key(Rect2(START,y+29,241,60),"send","worker","Назначить рабочего","Отправить рабочего на добычу",true)
		else: text_at(START,y+67,"Противник  /  "+R.SIDE[e.side],18,BAD)
		row_key(Rect2(size.x-174,y+29,158,60),"clear","clear","Закрыть","Снять выбор")
	elif e.kind=="man": commands(y,w)
	elif e.built<1:
		row_key(Rect2(START,y+29,232,60),"assist","worker","+ Рабочий","Ускорить строительство ещё одним рабочим",true)
		text_at(START+260,y+67,"Строится   %d%%"%int(e.built*100),19)
	else: production_panel(e,y,w)

func row_key(r,a,icon,caption,hint,hot=false):
	var c=tile(r,a,hint,hot)
	glyph(r.position+Vector2(23,r.size.y/2),icon,24,c)
	text_at(r.position.x+43,r.get_center().y+6,caption,16,c,r.size.x-47)

func prices(x,y,c,seconds=0.0,sz=14):
	var t=s.teams[0]
	var dx=0.0
	for i in 3:
		if i==1 and not c[1]: continue
		if i==2 and not seconds: continue
		var text="%d с"%ceili(seconds) if i==2 else str(c[i])
		var col=PAPER
		if i<2 and c[i]>[t.cash,t.scrap][i]: col=Color("ff9387")
		glyph(Vector2(x+dx,y),["cash","scrap","clock"][i],sz+2,MUTED)
		text_at(x+dx+11,y+sz*0.35,text,sz,col)
		dx+=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x+31

func meter(x,y,w,ratio,c,h=5):
	draw_rect(Rect2(x-1,y-1,w+2,h+2),INK)
	draw_rect(Rect2(x,y,w*clampf(ratio,0,1),h),c)

func number(value):
	return String.num(value,3).replace(".",",")

func identity(e,y):
	var x=289
	var name_text=R.title(e)
	var is_house=e.kind=="house"
	if e.kind=="node":
		glyph(Vector2(x+35,y+60),["cash","scrap"][e.k],50,PAPER)
		text_at(x+75,y+50,name_text,19)
		text_at(x+75,y+75,"Осталось  %d"%e.hp,16,MUTED)
		var count=s.units(0,0).filter(func(u):return u.order=="gather" and u.target==e.id).size()
		text_at(x+75,y+99,"Рабочих  %d  ·  до 3 без потерь"%count,12,GOLD)
		return
	var work=e.kind=="man" and not e.k and e.team==0
	var small=is_house or work
	var d=56 if small else 91
	var img=Rect2(x,y+7 if small else y+15,d,d)
	draw_rect(img,COLORS[e.side].darkened(0.65))
	stamp(img,is_house,e.side,e.k)
	draw_rect(Rect2(x,img.end.y-2,d,3),COLORS[e.side])
	var left=x+d+11
	var width=START-left-12
	var title=name_text+"  "+ROMAN[e.level]
	if work and selected.size()>1: title="Рабочие × %d"%selected.size()
	text_at(left,y+26,title,19 if small else 17,PAPER,width)
	if R.protected_building(e):
		glyph(Vector2(left+8,y+48),"hold",17,COLORS[e.side])
		text_at(left+23,y+53,"Защищено от атак",14,MUTED,width-23)
	else:
		meter(left,y+34,width,e.hp/float(e.maxhp),GOOD if e.team==0 else BAD)
		text_at(left,y+57,"%d / %d HP"%[ceili(e.hp),e.maxhp],14,MUTED,width)
	if work:
		for i in 3:
			var a=["cash","scrap","stop"][i]
			var desc=["Баксы","Лом","Стоп"][i]
			var info=["Забирать наличные в банке","Собирать металлолом на свалке","Остановить рабочего"][i]
			var r=Rect2(x+i*84,y+69,80,45)
			var c=tile(r,a,info)
			if (e.order=="gather" and e.goods==i) or (e.order=="idle" and i==2):
				draw_rect(Rect2(r.position.x,r.end.y-3,r.size.x,3),GOLD)
			glyph(r.position+Vector2(15,22),a,18,c)
			text_at(r.position.x+29,r.position.y+27,desc,13,c)
	elif is_house:
		if e.team==0 and e.jobs:
			if e.jobs.size()<=2:
				text_at(x+116,y+87,"Очередь  %d / 5"%e.jobs.size(),14,PAPER)
				text_at(x+116,y+107,"Нажать для отмены",13,MUTED)
			for i in e.jobs.size():
				var j=e.jobs[i]
				var r=Rect2(x+50*i,y+69,46,46)
				var label=R.NAMES[e.side][j.k]
				tile(r,"cancel_%d"%j.id,"Отменить  /  "+label+"\nВернётся $%d и %d лома"%[j.price[0],j.price[1]])
				stamp(r.grow(-2),false,e.side,j.k)
				if j.type!="train": glyph(r.position+Vector2(9,12),"up",16,GOLD)
				if i==0:
					draw_rect(Rect2(x,y+91,46,17),Color("111018ef"))
					text_at(x,y+105,"%d с"%ceili(job_time(e,j.type,j.left)),13,GOLD,46,true)
					meter(x,y+109,46,1-j.left/j.total,GOLD)
				draw_circle(r.position+Vector2(40,6),8,INK)
				glyph(r.position+Vector2(40,6),"back",12,PAPER)
		else:
			text_at(x,y+87,R.BUILD[e.k][7],15,PAPER,251)
			if e.built<1: meter(x,y+100,242,e.built,GOLD,7)
			elif e.team==0 and e.k in [0,4,5]: text_at(x,y+109,"Исследовать класс  →" if e.k==5 else "Нанять  →  нажмите на портрет",14,GOLD)
			elif e.team==0: text_at(x,y+109,building_stats(e),14,GOLD)
	else:
		var a=R.MEN[e.side][e.k]
		var stats="Урон %s   Рад. %s"%[number(R.power(e.side,e.k,e.level)),number(a[3])]
		text_at(left,y+79,stats,13,PAPER,width)
		var status=R.ROLES[e.k]
		if e.k:
			draw_rect(Rect2(img.position.x,img.end.y-18,d,16),Color("10101bdc"))
			text_at(img.position.x,img.end.y-6,"Удар / %s с"%number(a[7]),12,PAPER,d,true)
		if e.team==0:
			if e.retry>s.tick: status="Путь закрыт"
			elif e.defending: status="Оборона базы"
			elif s.all.has(e.focus) and s.all[e.focus].kind=="house":
				status="Цель · "+R.title(s.all[e.focus])
			elif e.station>=0:
				var zone=s.zones[e.station]
				var action="Удержание" if e.order=="occupy" else "Марш"
				if zone.owner!=e.team and e.p.distance_to(zone.p)<=R.ZONE_RADIUS:
					action="Бой" if zone.contested else "Захват"
				status=R.LOCATIONS[e.station]+" · "+action
		text_at(left,y+101,status,12 if status.length()>17 else 14,GOLD,width)

func building_stats(e):
	match e.k:
		1: return "Мест  +%d"%R.SQUAT[e.level]
		2: return "Бонус к грузу  +%d%%"%R.DEPOT_PCT[e.level]
		3: return "+%d%% · без отдельного рабочего"%R.DEPOT_PCT[e.level]
		6: return "Урон  %d"%R.TOWER_DMG[e.level]
		_: return "Прочность  %d"%e.maxhp

func roster(y):
	var x=289
	var counts=[0,0,0,0,0]
	for u in selected: counts[u.k]+=1
	var pages=ceili(selected.size()/5.0)
	roster_page=clampi(roster_page,0,pages-1)
	if pages>1:
		button(Rect2(x+143,y+7,49,44),"prev","‹","",STEEL,PAPER,25)
		button(Rect2(x+199,y+7,49,44),"next","›","",STEEL,PAPER,25)
	text_at(x,y+24,"Отряд × %d"%selected.size(),17)
	if pages>1: text_at(x+95,y+24,"%d/%d"%[roster_page+1,pages],13,MUTED)
	var left=x
	for k in 5:
		if counts[k]:
			var d=16 if counts[k]>9 and pages>1 else 20
			stamp(Rect2(left,y+29,d,d),false,faction,k)
			text_at(left+d+1,y+45,counts[k],13,GOLD)
			left+=35 if pages>1 else 46
	for i in 5:
		var n=roster_page*5+i
		if n>=selected.size(): break
		var u=selected[n]
		var r=Rect2(x+i*50,y+57,46,55)
		tile(r,"unit_%d"%u.id,"Выбрать  /  "+R.title(u)+"   "+ROMAN[u.level]+"\n%d / %d HP"%[ceili(u.hp),u.maxhp])
		stamp(Rect2(r.position,Vector2(46,46)),false,u.side,u.k)
		meter(r.position.x,y+105,46,u.hp/float(u.maxhp),GOOD if u.hp>0.3*u.maxhp else BAD,6)

func missing(c):
	if c[0]>s.teams[0].cash: return "Мало денег"
	if c[1]>s.teams[0].scrap: return "Мало лома"
	return ""

func build_menu(y,w):
	var dx=(w+6)/4
	for k in range(1,7):
		var a=R.BUILD[k]
		var cost=s.build_cost(0,k)
		var reason=s.build_lock(0,k)
		if not reason: reason=missing(cost)
		var r=Rect2(START+(k-1)%4*dx,y+8+55*int((k-1)/4),dx-6,50)
		var p=r.position
		var info=a[0]+"  ·  %d с\n"%a[4]+a[7]+("\n"+reason if reason else "")
		if k!=6: info+="\nЗдание защищено от атак"
		if k==4: info+="\nПервая стоит $%d и %d лома, следующие — $%d и %d лома"%[a[1],a[2],R.SECOND_BARRACKS[0],R.SECOND_BARRACKS[1]]
		if k==3: info+="\n+20% к деньгам даже в штабе. Бонусы не суммируются.\nНужны сборщики в банке. Штат обменнику не нужен."
		if k==6: info+="\nШтаб III даёт одну вышку. После потери можно восстановить на том же месте."
		if k==2: info+="\n+%d%% за доставку сюда. Стройте ближе к источнику, чем штаб."%R.DEPOT_PCT[1]
		if k==1: info+="\n+%d мест"%R.SQUAT[1]
		var c=tile(r,"site"+str(k),info,false,reason!="")
		stamp(Rect2(p+Vector2(2,1),Vector2(48,48)),true,faction,k,Color("85828d") if reason else Color.WHITE)
		text_at(p.x+52,p.y+20,"Вернуть" if k==6 and not s.build_lock(0,k) else a[0],16,c)
		if k==6 and (s.teams[0].hq.level<3 or s.building(0,6,false)):
			text_at(p.x+52,p.y+40,"Со штабом III" if s.teams[0].hq.level<3 else "Уже есть",13,MUTED)
		else: prices(p.x+60,p.y+36,cost)
		if reason:
			draw_circle(p+Vector2(14,14),11,INK)
			glyph(p+Vector2(14,14),"lock",15,GOLD)
	row_key(Rect2(START+3*dx,y+63,dx-6,50),"clear","clear","Закрыть","Снять выбор рабочего")

func job_time(e,kind_name,value):
	return maxf(0,value/R.job_rate(e,kind_name,s.zones[2].owner)-0.00001)

func effect(e):
	var n=e.level+1
	match e.k:
		0: return "Забор, танки и гараж" if n==2 else "Периметр, вышка и класс IV"
		1: return "Места  %d → %d"%[R.SQUAT[e.level],R.SQUAT[n]]
		2,3: return "Бонус  %d → %d%%"%[R.DEPOT_PCT[e.level],R.DEPOT_PCT[n]]
		4: return "Время найма −%d%%"%(100-R.TRAIN_PCT[n])
		5: return "Исследования  +%d%%"%(20*e.level)
		6: return "Урон  %d → %d"%[R.TOWER_DMG[e.level],R.TOWER_DMG[n]]
		_: return "Прочность  %d → %d"%[e.maxhp,R.BUILD_HP[e.k][e.level]]

func lock_text(reason):
	return {"Нужен штаб 2":"Штаб II","Нужен штаб 3":"Штаб III","Нужен штаб III":"Штаб III","Постройте сквот":"Нужен сквот","Очередь заполнена":"Нет места","Уже изучается":"Изучается"}.get(reason,reason)

func offer(e,r,k,job):
	var costs=s.cost(e,job,k)
	var why=s.allowed(e,job,k)
	var reason=why if why else missing(costs)
	var train=job=="train"
	var title=R.NAMES[e.side][k]
	var sec=job_time(e,job,costs[2])
	var text=("Нанять  /  " if train else "Исследовать  /  ")+title+"   ·   "+R.ROLES[k]
	if not train:
		var level=s.teams[e.team].levels[k]
		if level<3:
			text+="\n"+ROMAN[level]+" → "+ROMAN[level+1]+"   ·   Урон +%d%%, здоровье +%d%% от базовых"%[15*level,15*level]
	if k:
		text+="\n"+R.SKILL[e.side][k]
		var tier=s.teams[e.team].levels[k]
		var stats=R.MEN[e.side][k]
		text+="\nHP %d   ·   Урон %s   ·   Интервал %s с"%[R.health(e.side,k,tier),number(R.power(e.side,k,tier)),number(stats[7])]
		text+="\nДальность %s   ·   Скорость %s   ·   Мест %d"%[number(stats[3]),number(stats[4]),R.POP[k]]
	elif train:
		text+="\nДо 3 рабочих на источник без потерь. Всего до %d."%R.CREW_LIMIT
	text+="\n$%d"%costs[0]
	if costs[1]: text+="   %d лома"%costs[1]
	text+="   ·   %d с"%ceili(sec)
	if reason: text+="\n"+reason
	var c=tile(r,job+str(k),text,false,reason!="")
	var mid=r.get_center().x
	var pos=Rect2(mid-28,r.position.y+3,56,56)
	var ink=COLORS[e.side].darkened(0.58 if why else 0.19)
	var band=Rect2(mid-40,r.position.y+16,80,31)
	slab(band,ink,6)
	for j in 3:
		slab(Rect2(band.position.x+3+j*5,band.position.y,2,31),INK,6)
	draw_rect(pos.grow(2),INK)
	stamp(pos,false,e.side,k,Color("898495") if why else Color.WHITE)
	if why:
		draw_circle(pos.end-Vector2(6,7),11,INK)
		glyph(pos.end-Vector2(6,7),"lock",15,GOLD)
	elif not train:
		draw_rect(Rect2(pos.end.x-16,pos.end.y-15,37,17),INK)
		text_at(pos.end.x-13,pos.end.y-2,ROMAN[s.teams[0].levels[k]]+" ↑",13,GOLD)
	text_at(r.position.x,r.position.y+74,title,14 if r.size.x<110 else 15,c,r.size.x,true)
	if why: text_at(r.position.x,r.end.y-9,lock_text(why),14,GOLD,r.size.x,true)
	else:
		var y=r.end.y-15
		for i in 2:
			var x=mid+(-40 if i==0 else 5)
			var val=costs[i]
			var icon="cash" if not i else "scrap"
			var c_text=PAPER if val<=[s.teams[0].cash,s.teams[0].scrap][i] else Color("ff9387")
			var label=str(val)
			if i and train:
				icon="clock"
				label="%d с"%ceili(sec)
			glyph(Vector2(x,y),icon,14,MUTED)
			text_at(x+10,y+5,label,13,c_text)

func upgrade(e,r):
	if e.upgrade:
		var j=e.upgrade
		var text="Отменить улучшение\nВернётся $%d и %d лома"%[j.price[0],j.price[1]]
		tile(r,"cancel_%d"%j.id,text)
		var center=r.get_center()
		glyph(Vector2(r.position.x+20,center.y-5),"back",20,GOLD)
		text_at(r.position.x+37,center.y,"Отменить ↑  ·  %d с"%ceili(j.left),15,PAPER,r.size.x-40)
		meter(r.position.x+12,center.y+9,r.size.x-24,1-j.left/j.total,GOLD,6)
		return
	if e.level==3:
		text_at(r.position.x,r.get_center().y+5,"Максимальный уровень",16,MUTED,r.size.x,true)
		return
	var costs=s.cost(e,"up")
	var why=s.allowed(e,"up",0)
	if why=="Улучшите штаб": why="Нужен штаб "+ROMAN[e.level+1]
	var reason=why if why else missing(costs)
	var label="Улучшить до "+ROMAN[e.level+1]
	var details=effect(e)
	var hp_text=protection_text(e)
	var hint=label+"  /  "+R.title(e)+"\n"+details+"\n"+hp_text+"\n$%d   %d лома   ·   %d с"%costs
	if e.k==4: hint+="\nСокращение времени указано от уровня I."
	var c=tile(r,"upgrade",hint+("\n"+reason if reason else ""),false,reason!="")
	var p=r.position
	var tall=r.size.y>70
	var d=70 if tall and r.size.x>250 else 43
	var center_y=p.y+31 if tall and d==43 else r.get_center().y
	stamp(Rect2(p.x+5,center_y-d/2,d,d),true,e.side,e.k)
	glyph(Vector2(p.x+d,center_y-4),"up",24,GOLD)
	var x=p.x+d+17
	text_at(x,p.y+24 if tall else p.y+20,label,16,c)
	if tall:
		prices(x+8,p.y+48,costs,costs[2],13)
		var left=p.x+11 if r.size.x<250 else x
		text_at(left,p.y+77 if left!=x else p.y+70,details,14,PAPER,r.end.x-left-4)
		text_at(left,p.y+96 if left!=x else p.y+91,reason if reason else hp_text,14,GOLD)
	else: text_at(x,p.y+39,reason if reason else details,14,GOLD)
	if reason: glyph(Vector2(r.end.x-17,p.y+15),"lock",17,MUTED)

func production_panel(e,y,w):
	var x=START
	if e.k in [4,5]:
		var a=(w-214)/4
		for k in range(1,5): offer(e,Rect2(x+(k-1)*a,y+8,a-6,105),k,"train" if e.k==4 else "tech")
		x+=4*a
	elif e.k==0:
		offer(e,Rect2(x,y+8,137,105),0,"train")
		x+=144
	var free=size.x-x-14
	if e.k==4:
		upgrade(e,Rect2(x,y+8,free,50))
		row_key(Rect2(x,y+63,free,50),"rally","rally","Точка сбора","Точка сбора  /  Куда отправлять новых бойцов")
	elif e.k==5: upgrade(e,Rect2(x,y+8,free,105))
	else:
		upgrade(e,Rect2(x,y+8,minf(free-185,351),105))
		if e.k==0: row_key(Rect2(x+free-177,y+8,177,105),"rally","rally","Точка сбора","Куда направлять новых рабочих")
		else: row_key(Rect2(x+free-177,y+8,177,105),"clear","clear","Закрыть","Снять выбор")

func commands(y,w):
	var names=["move","attack","hold","patrol","retreat","stop"]
	var labels=["Идти","Атака","Держать","Патруль","Отход","Стоп"]
	var tips_list=["Указать точку перемещения","Выбрать цель или атаковать по пути","Удерживать позицию","Патрулировать между двумя точками","Вернуться к штабу","Отменить приказ"]
	var group=selected.size()>1
	var dx=(w+6)/(7 if group else 6)
	if group:
		icon_key(Rect2(START+6*dx,y+8,dx-6,50),"pace","army","Вместе" if together else "Врозь","Общий темп  /  Идти со скоростью самого медленного бойца",together)
	for i in 6:
		icon_key(Rect2(START+i*dx,y+8,dx-6,50),names[i],names[i],labels[i],tips_list[i],i==1)
	lanes(y,w)

func lanes(y,w):
	var dx=(w+6)/3
	for i in 3:
		var r=Rect2(START+i*dx,y+63,dx-6,50)
		var c=tile(r,"lane"+str(i),"Наступление  /  "+R.LOCATIONS[i]+"\n"+["Левый фланг","Через перекрёсток","Правый фланг"][i]+"\nЗахватить и идти дальше к штабу",preview_lane==i)
		var p=r.position+Vector2(29,25)
		var side=14*(i-1)
		var path=PackedVector2Array([p+Vector2(0,16),p+Vector2(side,8),p+Vector2(side,-6),p+Vector2(0,-13)])
		draw_polyline(path,c,3,true)
		draw_circle(path[0],3,c)
		draw_colored_polygon([p+Vector2(0,-19),p+Vector2(-6,-9),p+Vector2(6,-9)],c)
		text_at(r.position.x+49,r.position.y+31,"Через "+R.LOCATIONS[i].to_lower(),17,c,r.size.x-50)

func minipos(p):
	return map_rect.position+p/Vector2(R.SIZE)*map_rect.size

func minimap():
	map_rect=Rect2(12,size.y-BOTTOM+9,104,104)
	draw_rect(map_rect,Color("30283c"))
	for j in range(0,R.SIZE.y,2):
		for i in range(0,R.SIZE.x,2):
			if s.sight[0].get_pixel(i,j).r>0: draw_rect(Rect2(minipos(Vector2(i,j)),map_rect.size/Vector2(R.SIZE)*2.02),Color("50455d"))
	if not s.visible(0,R.BASE[1]):
		var goal=minipos(R.BASE[1])
		draw_arc(goal,7,0,TAU,16,BAD,1.5)
		text_at(goal.x-3,goal.y+4,"?",11,BAD)
	for rect in R.TERRAIN:
		draw_rect(Rect2(minipos(Vector2(rect.position)),Vector2(rect.size)/Vector2(R.SIZE)*map_rect.size),IRON_COLOR)
	for t in 2:
		if s.forts[t]:
			for w in s.forts[t].sections:
				if t==1 and not s.visible(0,w.p): continue
				if w.hp>0: draw_line(minipos(w.a),minipos(w.b),COLORS[w.side],2)
				elif w.street: draw_circle(minipos(w.p),2.7,GOLD)
			continue
		for span in R.fence_runs(s.teams[t].hq.level):
			var a=Vector2(span.x,R.FRONT[t])
			var b=Vector2(span.y,R.FRONT[t])
			if t==0 or (s.visible(0,a) and s.visible(0,b)):
				draw_line(minipos(a),minipos(b),COLORS[s.teams[t].side],2)
	for i in 3:
		var line=PackedVector2Array([minipos(R.BASE[0])])
		for p in R.route(i,0): line.append(minipos(p))
		draw_polyline(line,GOLD if preview_lane==i else Color("96827b"),3.5 if preview_lane==i else 1.8,true)
	for z in s.zones:
		var m=minipos(z.p)
		draw_circle(m,6,INK)
		draw_circle(m,4,zone_color(z.owner))
		if z.claim>=0: draw_arc(m,6,0,TAU*z.progress,20,zone_color(z.claim),2)
	for e in s.all.values():
		if e.team==-1:
			if s.explored(0,e.p): draw_circle(minipos(e.p),2.6,GOOD if e.k==0 else Color("b9e3fa"))
		elif e.team==0 or s.visible(0,e.p):
			draw_circle(minipos(e.p),4 if e.kind=="house" else 2.5,BAD if e.team else COLORS[faction])
	if alarm_until>ui_time: draw_arc(minipos(alarm),6+4*absf(sin(ui_time*6)),0,TAU,24,BAD,2)
	var frame=PackedVector2Array()
	for q in [Vector2(0,TOP),Vector2(size.x,TOP),Vector2(size.x,size.y-BOTTOM if selected else size.y),Vector2(0,size.y-BOTTOM if selected else size.y),Vector2(0,TOP)]:
		frame.append(minipos(world.ground(q)).clamp(map_rect.position,map_rect.end))
	draw_polyline(frame,PAPER,1.6,true)
	draw_rect(map_rect,MUTED,false,1)
	buttons.append([map_rect,"map"])
const IRON_COLOR=Color("191622")

func plot(x,y,w,index,label):
	text_at(x,y,label,18,MUTED)
	var peak=1
	for row in s.history: peak=maxi(peak,maxi(row[index],row[index+1]))
	for i in 3:
		draw_line(Vector2(x,y+21+i*47),Vector2(x+w,y+21+i*47),PANEL,2)
	for t in 2:
		var curve=PackedVector2Array()
		for j in s.history.size():
			curve.append(Vector2(x+j*w/maxi(1,s.history.size()-1),y+115-s.history[j][index+t]*94.0/peak))
		if curve.size()>1: draw_polyline(curve,COLORS[s.teams[t].side],3,true)

func results():
	draw_rect(Rect2(Vector2.ZERO,size),BG)
	var x=size.x/2-480
	var y=size.y/2-350
	text_at(x,y+68,"ПОБЕДА" if s.winner==0 else ("НИЧЬЯ" if s.winner==2 else "ПОРАЖЕНИЕ"),58,GOLD if s.winner==0 else (PAPER if s.winner==2 else BAD))
	if s.winner==2: text_at(x,y+105,"Обе стороны остались без бойцов и возможности продолжить наём.",18,MUTED)
	else: text_at(x,y+105,"Три района под контролем  ·  02:00" if s.victory=="control" else "Штаб разрушен",18,MUTED)
	text_at(x+713,y+61,"РАЙОН 07   /   "+R.clock(s.time),21)
	var rows=["Баксы","Металлолом","Нанято бойцов","Потери бойцов","Разрушено зданий","Пик армии"]
	for i in rows.size():
		if i%2==0: draw_rect(Rect2(x,y+146+i*41,960,41),PANEL)
		text_at(x+17,y+174+i*41,rows[i],19)
	for t in 2:
		var team=s.teams[t]
		text_at(x+408+t*280,y+129,R.SIDE[team.side]+("   /   ИИ" if t else "   /   ВЫ"),21,COLORS[team.side],256,true)
		var data=[team.earned[0],team.earned[1],team.made,team.lost,team.razed,team.peak]
		for i in data.size(): text_at(x+408+t*280,y+174+i*41,data[i],19,PAPER,256,true)
	plot(x,y+443,436,0,"Суммарная добыча")
	plot(x+520,y+443,436,2,"Численность армии")
	if s.turning:
		var tip="Найдите брешь и верните подкрепления к штабу" if s.forts[0] and s.forts[0].breaches else "Держите отряд в резерве у штаба"
		if s.victory=="control":
			tip="Начните снимать чужой флаг раньше, чем останется 15 с на отсчёте"
		elif s.victory=="empty":
			tip="Верните Рынок, чтобы не остаться без денег"
		if s.winner==0: tip="В другой партии попробуйте сменить первый маршрут"
		text_at(x,y+581,R.clock(s.turning[0])+"   /   "+s.turning[1],17,GOLD,960)
		text_at(x,y+602,tip,15,MUTED,960)
	button(Rect2(x,y+611,209,65),"menu","В меню","",PANEL,PAPER,19,3)
	button(Rect2(x+226,y+611,345,65),"remix","Другие условия",R.CONDITIONS[(condition+1)%3],PANEL,PAPER,19,3)
	button(Rect2(x+587,y+611,373,65),"play","Реванш",R.CONDITIONS[condition]+"  ·  "+str(match_seed),GOLD,INK,20,3)

func modal(w,h):
	buttons.clear()
	menu_regions.clear()
	tips.clear()
	menu_regions.append(Rect2(Vector2.ZERO,size))
	draw_rect(Rect2(Vector2.ZERO,size),Color("0c0914ad"))
	var p=(size-Vector2(w,h))*0.5
	metal(Rect2(p,Vector2(w,h)))
	draw_rect(Rect2(p,Vector2(w,5)),COLORS[faction])
	return p

func protection_text(e):
	if R.protected_building(e): return "Защищено от атак"
	return "Прочность  %d → %d"%[e.maxhp,R.BUILD_HP[e.k][e.level]]

func confirm_upgrade(e):
	var p=modal(505,277)
	var costs=s.cost(e,"up")
	stamp(Rect2(p+Vector2(19,24),Vector2(106,106)),true,e.side,e.k)
	glyph(p+Vector2(111,62),"up",34,GOLD)
	text_at(p.x+145,p.y+52,R.title(e)+"   "+ROMAN[e.level]+"  →  "+ROMAN[e.level+1],24)
	text_at(p.x+145,p.y+85,effect(e)+(" от уровня I" if e.k==4 else ""),18,GOLD,352)
	var bonus=protection_text(e)
	if e.k==0: bonus+="  ·  Урон +1  ·  Места +2"
	text_at(p.x+145,p.y+113,bonus,16,MUTED)
	prices(p.x+40,p.y+165,costs,costs[2],18)
	var why=s.allowed(e,"up",0)
	if why=="Улучшите штаб": why="Нужен штаб "+ROMAN[e.level+1]
	if not why: why=missing(costs)
	text_at(p.x+272,p.y+171,why,16,BAD)
	button(Rect2(p.x+26,p.y+198,179,54),"back","Отмена")
	button(Rect2(p.x+213,p.y+198,264,54),"up0","Улучшить","",GOLD if not why else STEEL,INK if not why else MUTED)

func pause_panel():
	if not settings_open:
		var mid=modal(496,205)
		text_at(mid.x+29,mid.y+58,"ПАУЗА",30)
		button(Rect2(mid.x+278,mid.y+22,190,49),"settings","Настройки")
		button(Rect2(mid.x+28,mid.y+109,171,64),"menu","Выйти из боя")
		button(Rect2(mid.x+207,mid.y+109,261,64),"pause","Продолжить","",GOLD,INK,20,3)
		return
	var p=modal(676,564)
	var x=p.x+34
	var y=p.y
	text_at(x,y+57,"НАСТРОЙКИ",29)
	button(Rect2(x+459,y+21,149,47),"sound","Звук  "+("выкл" if muted else "вкл"))
	text_at(x,y+103,"ЧУВСТВИТЕЛЬНОСТЬ",16,GOLD)
	button(Rect2(x+460,y+77,148,44),"defaults","Сбросить","",PANEL,MUTED,15)
	for i in 3:
		var r=Rect2(x+168,y+134+i*57,353,50)
		var bar_y=r.get_center().y
		var amount=(sensitivity[i]-0.25)/1.75
		var end_x=r.position.x+r.size.x*amount
		sliders.append(r)
		buttons.append([r.grow(3),"tune"+str(i)])
		text_at(x,bar_y+6,TUNE[i],18)
		text_at(x+540,bar_y+6,"%d%%"%roundi(100*sensitivity[i]),18,PAPER,72,true)
		draw_line(Vector2(r.position.x,bar_y),Vector2(r.end.x,bar_y),TIN,6)
		draw_line(Vector2(r.position.x,bar_y),Vector2(end_x,bar_y),GOLD,6)
		draw_circle(Vector2(end_x,bar_y),11,PAPER,true,-1,true)
	draw_line(Vector2(x,y+320),Vector2(x+606,y+320),TIN,1)
	var lines=[
		"Выберите бойцов и нажмите район вверху, чтобы занять его.",
		"Маршрут внизу ведёт через захват дальше к штабу.",
		"Удерживайте три района 2 минуты или разрушьте штаб.",
		"Репортёр (R) сам переключает камеру между боями."
	]
	for i in lines.size(): text_at(x,y+353+i*28,lines[i],17,MUTED)
	button(Rect2(x,y+473,222,60),"menu","Выйти из боя")
	button(Rect2(x+234,y+473,374,60),"pause","Продолжить","",GOLD,INK,20,3)
