extends "res://game/kit.gd"
# All painted parts of one street share a single surface. The two outer
# signs face the approach. The centre antenna sits against the west wall.
func marker(i,side):
	st.set_uv2(Vector2.ZERO)
	var c=TEAM[side] if side>=0 else "ffcc3e"
	var lit=LIGHT[side] if side>=0 else CREAM
	var x=[2.6,-3.48,-2.62][i]
	var sign_dir=1 if i==0 else -1
	var radius=R.ZONE_RADIUS
	for j in 48:
		var a=TAU*j/48
		var b=a+TAU/48*0.91
		var p=Vector3(cos(a),0,sin(a))
		var q=Vector3(cos(b),0,sin(b))
		var f=Vector3.UP*0.108
		st.set_uv(Vector2(-9,0))
		st.set_color(Color(lit if j%12==0 else c).srgb_to_linear())
		var inside=radius-(0.37 if j%4==0 else 0.13)
		tri(f+p*radius,f+p*inside,f+q*inside)
		tri(f+p*radius,f+q*inside,f+q*radius)
	# Screen-printed emblem on the road, clear of the pedestrian stripes.
	tower(0,0.101,0,3.57,0.022,INK)
	tower(0,0.12,0,3.28,0.018,c)
	tower(0,0.132,0,3.04,0.018,INK)
	if i==0:
		box(0,0.16,0,0.14,0.03,2.1,lit)
		for j in [-1,0,1]: box(0,0.18,j*0.74,1.29,0.025,0.22,lit)
		for j in [-1,1]: box(0.55*j,0.18,0.37*j,0.2,0.025,0.74,lit)
	elif i==1:
		for j in 7: box((j-3)*0.32,0.16,0,0.16,0.032,[0.44,1.34,0.9,2.06,1.18,1.56,0.44][j],lit)
	else:
		for j in [-1,1]:
			box(0.54*j,0.16,-0.05,0.18,0.026,1.48,lit)
			tower(0.54*j-0.21,0.17,0.61,0.61,0.032,lit)
		box(0,0.17,-0.73,1.19,0.04,0.33,lit)
	var z=-0.52
	if i==0:
		box(x,0.5,z,0.83,1,2.5,"644345")
		for n in 8:
			box(x,2.13,z-1.05+n*0.3,1.53,0.19,0.30,c if n%2 else CREAM,0.16)
			box(x-0.7,1.94,z-1.05+n*0.3,0.11,0.36,0.30,c if n%2 else CREAM)
			tower(x-0.19,1.08,z-1.04+n*0.3,0.29,0.19,["f98531","ee3046","76b550"][n%3])
		for j in [-1,1]: box(x,1.5,z+j*1.1,0.1,1.3,0.1,INK)
	elif i==1:
		for j in [-1,1]:
			beam(Vector3(x+0.4*j,0,z),Vector3(x,4.35,z),0.103,IRON)
		for n in 7:
			var size=0.82-n*0.095
			box(x,0.45+0.55*n,z,size,0.12,size,c if n%2 else INK)
		tower(x,4.52,z,0.28,0.22,lit)
	else:
		for j in 2:
			speaker(x,0.76+j*1.45,z)
			for k in 3: box(x+0.44,0.29+j*1.45+k*0.37,z,0.12,0.19,0.6,c if k!=1 else lit)
	# Flag and faction poster. The pole stays clear of the painted emblem.
	var pole_x=x+sign_dir*0.18
	tower(pole_x,2.17,z,0.11,4.34,INK)
	tower(pole_x,4.39,z,0.18,0.17,lit)
	flag(i,side,pole_x,z,sign_dir,c)
	if side>=0:
		graffiti(side)
		for j in [-1,1]:
			box(x,1.11,z+j*1.42,0.19,2.22,0.19,c)
			tower(x,2.26,z+j*1.42,0.26,0.23,lit)
	return mesh()

# One vertex attribute stores distance from the pole for the fabric shader.
func flag(i,side,x,z,dir,c):
	var tile=[26,19,22][i] if side<0 else [25,31][side]
	var corner=Vector2(tile%4,int((tile-16)/4))*0.25+Vector2.RIGHT
	for j in 12:
		for uv in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
			var u=(j+uv.x)/12.0
			var loose=1.0-u if dir>0 else u
			st.set_uv2(Vector2(-1,loose))
			st.set_color(Color.WHITE)
			st.set_uv(corner+Vector2(0.005,0.005)+Vector2(u,1.0-uv.y)*0.24)
			st.add_vertex(Vector3(x-dir*1.86*loose,3.04+uv.y*1.12,z))
	st.set_uv2(Vector2.ZERO)
	box(x,3.61,z,0.14,1.17,0.14,c)

# Broad marker strokes with an ink outline, a dry edge and paint drips.
const LETTERS={
	"P":[[0,8,1,0,6,0,5,4,0,5]],
	"U":[[0,0,0,7,3,8,5,6,6,0]],
	"N":[[0,8,0,0,5,8,6,0]],
	"X":[[0,0,5,8],[6,0,0,8]],
	"O":[[1,0,5,0,6,6,4,8,0,7,1,0]],
	"I":[[0,1,5,0],[3,0,2,8],[0,8,5,7]],
	"S":[[6,0,1,1,0,4,5,4,6,7,0,8]],
	"E":[[6,0,0,1,0,8,6,7],[0,4,5,4]]
}

func stroke(a,b,width,h,c):
	var d=(b-a).normalized()
	var p=a-d*width*0.52
	var q=b+d*width*0.38
	var edge=d.orthogonal()*width
	var l=Vector3(p.x,h,p.y)
	var r=Vector3(q.x,h,q.y)
	var v=Vector3(edge.x,0,edge.y)
	st.set_color(Color(c).srgb_to_linear())
	st.set_uv(Vector2(-1,0))
	tri(l-v,l+v,r+v*0.79)
	tri(l-v,r+v*0.79,r-v*0.79)

func graffiti(side):
	var word=["PUNX","NOISE"][side]
	var tint=TEAM[side]
	var offset=Vector2(-1.76,3.34)
	var pen=Vector2(3.43/(word.length()*8),0.127)
	for layer in 3:
		var col=[INK,tint,LIGHT[side]][layer]
		var width=[0.185,0.121,0.063][layer]
		for index in word.length():
			for line in LETTERS[word[index]]:
				var last=Vector2.ZERO
				for j in range(0,line.size(),2):
					var p=Vector2(line[j]+index*8,line[j+1])*pen
					p=offset+Vector2(p.x-0.31*p.y,p.y-0.12*p.x+0.07*(index%2))
					if j: stroke(last,p,width,0.114+0.007*layer,col)
					last=p
	stroke(Vector2(-2,4.63),Vector2(1.86,4.08),0.065,0.132,tint)
	for j in 11:
		var x=rng.randf_range(-1.84,1.49)
		var point=Vector2(x,4.35-x*0.142)
		stroke(point,point+Vector2(-0.02,rng.randf_range(0.07,0.46)),0.019,0.13,tint)

