extends Control
# The symbol paths share a 24-unit stencil. They are drawn at native canvas resolution.
const FACES=preload("res://assets/portraits.png")
const BLOCKS=preload("res://assets/blocks.png")
const CUT=Color("121119")
const STAMPS={
	"build":[[1,8,7,2,12,2,20,10,22,10,24,12,17,19,15,17,15,15,7,7],[1,20,10,11,14,15,5,24]],
	"base":[[0,11,12,1,24,11,21,14,12,7,3,14],[4,14,12,9,20,14,20,23,15,23,15,17,9,17,9,23,4,23]],
	"worker":[[1,13,3,12,4,7,8,4,9,10,10,10,10,2,14,2,14,10,15,10,16,4,20,7,21,12,23,13,23,15,1,15],[5,17,19,17,16,22,8,22]],
	"army":[[8,23,8,14,12,12,16,14,16,23],[0,20,0,13,4,11,6,13,6,20],[18,20,18,13,20,11,24,13,24,20]],
	"move":[[2,3,23,10,14,14,10,23]],
	"hold":[[2,5,12,1,22,5,20,16,12,23,4,16]],
	"retreat":[[1,11,12,1,12,7,21,7,23,10,23,22,18,22,18,13,12,13,12,19]],
	"stop":[[4,4,20,4,20,20,4,20]],
	"rally":[[3,1,6,1,6,23,3,23],[8,2,23,2,19,7,23,13,8,13]],
	"up":[[1,12,12,1,23,12,16,12,16,23,8,23,8,12]],
	"pause":[[4,3,10,3,10,21,4,21],[14,3,20,3,20,21,14,21]],
	"speed":[[1,4,12,12,1,20],[12,4,23,12,12,20]],
	"view":[[1,6,6,6,8,3,16,3,18,6,23,6,23,21,1,21]],
	"lock":[[3,10,21,10,21,23,3,23]],
	"patrol":[[0,8,7,1,7,5,21,5,21,10,7,10,7,14],[24,16,17,23,17,19,3,19,3,14,17,14,17,10]],
	"population":[[1,22,2,15,8,12,16,12,22,15,23,22]],
	"bolt":[[11,1,20,1,14,10,21,10,5,24,9,14,3,14]]
}

func glyph(p,key,d,c,cut=CUT):
	draw_set_transform(p-Vector2.ONE*d*0.5,0,Vector2.ONE*d/24.0)
	for path in STAMPS.get(key,[]):
		var points=PackedVector2Array()
		for i in range(0,path.size(),2): points.append(Vector2(path[i],path[i+1]))
		draw_colored_polygon(points,c)
	var mid=Vector2(12,12)
	match key:
		"radio":
			draw_circle(mid,2.4,c)
			for r in [6,10]:
				for a in [0,PI]: draw_arc(mid,r,a-0.84,a+0.84,12,c,2.3,true)
		"note":
			draw_line(Vector2(7,18),Vector2(7,6),c,3)
			draw_line(Vector2(7,6),Vector2(19,3),c,4)
			draw_line(Vector2(19,3),Vector2(19,16),c,3)
			draw_circle(Vector2(5,18),4,c)
			draw_circle(Vector2(17,16),4,c)
		"army":
			for q in [Vector2(4,7),Vector2(20,7),Vector2(12,6)]:
				draw_circle(q,4 if q.x==12 else 3,c,true,-1,true)
		"population": draw_circle(Vector2(12,6),5,c,true,-1,true)
		"view":
			draw_circle(Vector2(12,13),6,cut)
			draw_circle(Vector2(12,13),3.7,c)
		"attack":
			draw_arc(mid,8,0,TAU,32,c,2.7,true)
			for i in 4:
				var dir=Vector2.from_angle(PI*i/2)
				draw_line(mid+dir*4.5,mid+dir*12,c,3)
			draw_circle(mid,2,c)
		"hold":
			draw_line(Vector2(12,6),Vector2(12,18),cut,3)
		"settings":
			for i in 8:
				var v=Vector2.from_angle(i*PI/4)
				draw_line(mid+v*7,mid+v*12,c,4,true)
			draw_circle(mid,9,c,true,-1,true)
			draw_circle(mid,4,cut,true,-1,true)
		"clock":
			draw_arc(mid,10,0,TAU,32,c,2.5,true)
			draw_polyline([Vector2(12,5),mid,Vector2(17,15)],c,2.5,true)
		"lock":
			draw_arc(Vector2(12,9),6,PI,TAU,18,c,3.8,true)
			draw_line(Vector2(12,14),Vector2(12,19),cut,3)
		"back","clear":
			draw_line(Vector2(4,4),Vector2(20,20),c,3.5,true)
			draw_line(Vector2(4,20),Vector2(20,4),c,3.5,true)
		"cash":
			draw_rect(Rect2(1,7,22,14),Color("26724f"))
			draw_rect(Rect2(1,4,22,14),Color("85ed9d"))
			draw_rect(Rect2(3,6,18,10),Color("337950"),false,1.3)
			draw_circle(mid-Vector2(0,1),6,Color("224737"))
			draw_string(ThemeDB.fallback_font,Vector2(8,15),"$",HORIZONTAL_ALIGNMENT_CENTER,8,11,Color("afffb7"))
		"scrap":
			for j in 3:
				var pos=Vector2(5+3*j,16+(j%2)*4-j*5)
				var end=pos+Vector2(10,-6)
				draw_line(pos,end,Color("7996ab"),7,true)
				draw_line(pos+Vector2(0,-2),end+Vector2(0,-2),Color("c8e7f2"),2,true)
				draw_circle(pos,4,Color("dedee0"),true,-1,true)
				draw_circle(pos,2.1,Color("314058"),true,-1,true)
		"confirm": draw_polyline([Vector2(2,12),Vector2(9,19),Vector2(22,4)],c,4,true)
	draw_set_transform(Vector2.ZERO)

func stamp(r,building,side,k,tint=Color.WHITE):
	var atlas=BLOCKS if building else FACES
	var tile=atlas.get_size()/Vector2(8 if building else 5,2)
	var src=Rect2(Vector2(k,side)*tile,tile)
	if not building: src=src.grow(-5)
	draw_texture_rect_region(atlas,r,src,tint)
