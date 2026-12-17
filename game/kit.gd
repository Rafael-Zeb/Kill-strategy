extends RefCounted
# Small palette mesh builder. All the static pieces of a prop share one draw call.
const R=preload("res://game/rules.gd")
const TEAM=["ae46f6","ff6922"]
const LIGHT=["fb96ff","ffcb44"]
const DARK=["482955","5f3530"]
const INK="262335"
const IRON="514859"
const CONCRETE="908083"
const CREAM="f8dca0"
const YELLOW="ffc62d"
var st=SurfaceTool.new()
var rng=RandomNumberGenerator.new()

func _init():
	rng.seed=177
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)

func mesh():
	st.generate_normals()
	var m=st.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=0.97
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0,mat)
	return m

func tri(a,b,c):
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

func shape(p,w,h,d,c,n=4,taper=1.0,rot=Vector3.ZERO,mark=-1):
	st.set_uv(Vector2(mark,0))
	st.set_color(Color(c).srgb_to_linear())
	var axis=Basis.from_euler(rot)
	var a=axis.y*h*0.5
	var rad=PI/n
	var start=axis.x*w*0.5+axis.z*d*0.5*tan(rad)
	var prev=start
	for i in range(1,n+1):
		var angle=rad*(i*2+1)
		var q=(axis.x*cos(angle)*w+axis.z*sin(angle)*d)*0.5/cos(rad)
		var b1=p+prev-a
		var b2=p+q-a
		var t1=p+prev*taper+a
		var t2=p+q*taper+a
		tri(b1,b2,t2)
		tri(b1,t2,t1)
		if i>1 and i<n:
			tri(p+start*taper+a,t1,t2)
			tri(p+start-a,b2,b1)
		prev=q

# Tiles 0-15 are facades, 16-31 posters, 32-35 asphalt, pavers, roof and steel.
# NEKO uses three large tiles and three smaller flyers in the lower right.
const NEKO_ROOF=40
const NEKO_WALL=41
const NEKO_FLAG=42
const NEKO_FLYER=43

func patch(origin,right,up,tile:int,tint="ffffff"):
	var cells=4 if tile<32 else 2
	var base=0 if tile<16 else (1 if tile<32 else 2)
	var index=tile%16
	if tile>=NEKO_ROOF:
		base=5
		index=tile-NEKO_ROOF
		if tile>=NEKO_FLYER:
			cells=4
			index=[10,11,14][tile-NEKO_FLYER]
	elif tile>=36:
		base=4
		index=tile-36
	var corner=Vector2(index%cells,int(index/cells))/cells+Vector2(base,0)
	var pad=8.0/1024 if base==5 else 0.0045
	st.set_color(Color(tint).srgb_to_linear())
	for uv in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
		st.set_uv(corner+Vector2(pad,pad)+Vector2(uv.x,1-uv.y)*(1.0/cells-2*pad))
		st.add_vertex(origin+right*uv.x+up*uv.y)

func beam(a,b,w,c):
	var delta=b-a
	var normal=delta.normalized()
	var basis=Basis(Quaternion(Vector3.UP,normal))
	shape((a+b)*0.5,w,delta.length()+w*0.15,w,c,4,1,basis.get_euler())

func box(x,y,z,w,h,d,c,roll=0.0):
	shape(Vector3(x,y,z),w,h,d,c,4,1,Vector3(0,0,roll))

func tower(x,y,z,w,h,c,taper=1.0):
	shape(Vector3(x,y,z),w,h,w,c,8,taper)

func stripe(x,y,z,w,h,c):
	box(x,y,z,w,h,0.065,c)
	for j in range(1,int(w/0.36)):
		box(x-w*0.5+j*0.36,y,z+0.04,0.16,h,0.04,INK,-0.47)

func bolt(x,y,z,c):
	box(x+0.06,y+0.18,z,0.21,0.55,0.07,c,-0.6)
	box(x,y,z,0.46,0.17,0.07,c,0.18)
	box(x-0.09,y-0.18,z,0.2,0.55,0.07,c,-0.56)

func speaker(x,y,z):
	box(x,y,z,0.69,1.42,0.65,INK)
	for j in [-0.32,0.32]:
		shape(Vector3(x,y+j,z+0.34),0.51,0.05,0.51,CONCRETE,10,1,Vector3(PI/2,0,0))
		shape(Vector3(x,y+j,z+0.39),0.4,0.06,0.4,INK,10,0.67,Vector3(PI/2,0,0))

# One mesh per span. Post centres and gaps follow the navigation cells.
func fence(side,level,length,damage=0,gate=false):
	var h=1.28 if level==2 else 1.86
	var w=float(length)
	if damage==3:
		for j in [-1,1]:
			box(j*(w/2-0.18),0.23,0,0.27,0.58,0.4,IRON,j*0.4)
			for i in 3: box(j*(w/2-0.32-i*0.24),0.08,-0.36+0.29*i,0.36,0.15,0.23,TEAM[side] if i==1 else CONCRETE,j*0.23)
		return mesh()
	if gate:
		for j in [-1,1]:
			box(j*w*0.21,0.76,0,0.18,1.18,0.51,YELLOW,j*0.7)
			box(0,1.92,j*0.15,w,0.17,0.07,LIGHT[side])
	if damage:
		for j in [-1,1]:
			for i in damage:
				var x=i*0.58-0.13
				var a=Vector3(x,1.68,j*0.24)
				var b=a+Vector3(-0.36,-0.55,0)
				var c=b+Vector3(0.24,-0.35,0)
				beam(a,b,0.115,INK)
				beam(b,c,0.11,YELLOW)
				beam(c,c+Vector3(-0.29,-0.59,0),0.12,INK)
	box(0,0.17,0,w,0.34,0.52,CONCRETE)
	box(0,h-0.14,0,w,0.12,0.28,TEAM[side])
	box(0,h*0.52,0,w,0.09,0.17,INK)
	for i in length:
		var x=i-(w-1)*0.5
		if level==3:
			box(x,0.68,0,0.95,0.86,0.29,IRON)
			box(x,0.84,0,0.88,0.12,0.31,TEAM[side])
		for j in [-1,0,1]:
			box(x+0.32*j,h/2,0,0.083,h,0.12,INK)
	for j in [-1,1]:
		var x=j*(w/2-0.12)
		box(x,h*0.51,0,0.26,h+0.18,0.46,IRON)
		box(x,h+0.1,0,0.28,0.17,0.48,LIGHT[side])
		for i in 3: box(x,0.46+i*0.22,0,0.23,0.10,0.48,YELLOW,-0.36)
	return mesh()

# Worn above the crowd: a slung twin speaker and a tall comb for Echo;
# a squared shield with a gold chevron and a broad shoulder yoke for Bastion.
func insignia(side):
	if not side:
		box(-0.38,1.63,-0.28,0.065,1.78,0.065,INK)
		box(-0.69,2.28,-0.26,0.69,0.45,0.09,TEAM[0],0.13)
		bolt(-0.67,2.3,-0.18,YELLOW)
		speaker(0.0,1.00,-0.41)
		for j in 5: box(0.0,1.87+0.12*sin(j*0.78),-0.18+j*0.09,0.14,0.35,0.09,LIGHT[0],0.09)
	else:
		box(0,1.36,-0.02,1.06,0.16,0.43,TEAM[1])
		box(0.42,0.89,0.36,0.63,1.22,0.12,INK)
		box(0.42,0.89,0.44,0.54,1.09,0.07,TEAM[1])
		for j in [-1,1]: box(0.42+0.12*j,1.03,0.49,0.095,0.35,0.06,YELLOW,j*0.75)
		box(0,1.76,0,0.54,0.12,0.55,YELLOW)
	return mesh()

# Crouched rooftop spotter, batched as one prop rather than an extra unit.
# Dark limbs frame the bare face and high-contrast marks at the game camera.
func spotter(side):
	var punk=side==0
	var coat="493047" if punk else "704937"
	var fabric="704367" if punk else "aa654b"
	var trim=LIGHT[side]
	var trouser="302a3a" if punk else "3f3635"
	var denim="4e465e" if punk else "695243"
	var skin="d39a73" if punk else "e6b081"
	var glint="f0bc90" if punk else "ffcf96"
	var shade="925842" if punk else "ad6748"
	for j in [-1,1]:
		var knee=Vector3(j*0.26,0.44,0.34 if j>0 else -0.05)
		var ankle=Vector3(j*0.26,0.18,0.21 if j>0 else -0.22)
		beam(Vector3(j*0.15,0.65,-0.12),knee,0.23,trouser)
		beam(knee,ankle,0.17,denim)
		shape(knee+Vector3(0,0.025,0.04),0.21,0.17,0.13,coat,6,0.91,Vector3(0.6,0,j*0.12))
		var z=ankle.z+0.06
		box(ankle.x,0.065,z,0.26,0.075,0.40,INK)
		shape(Vector3(ankle.x,0.136,z),0.25,0.13,0.38,"50445b" if punk else "4f3330",8,0.82)
		box(ankle.x,0.10,z+0.17,0.18,0.09,0.075,IRON)
		for l in 3:
			box(ankle.x,0.204,z-0.02+l*0.04,0.10,0.013,0.015,trim if punk and l==0 else "a6968a")
	# Uneven hem, broad shoulders and a raised collar around the face.
	shape(Vector3(0,0.85,-0.11),0.57,0.53,0.43,coat,8,1.28,Vector3(0.25,0,-0.11))
	shape(Vector3(-0.02,1.02,-0.17),0.69,0.24,0.43,fabric,8,0.79,Vector3(0.25,0,-0.09))
	box(0,0.68,-0.13,0.58,0.086,0.43,INK,-0.08)
	box(0.06,0.69,0.091,0.13,0.086,0.065,"b8a394",-0.08)
	shape(Vector3(-0.025,1.13,-0.012),0.44,0.16,0.35,INK,8,0.83,Vector3(0.14,0,-0.14))
	for j in [-1,1]:
		beam(Vector3(j*0.17,1.12,0.13),Vector3(j*0.067,0.95,0.16),0.081,fabric)
		var shoulder=Vector3(j*0.28,1.04,-0.12)
		var elbow=Vector3(j*0.35,0.87,0.15 if j>0 else 0.01)
		var cuff=Vector3(j*0.11,1.075,0.36 if j>0 else 0.12)
		beam(shoulder,elbow,0.213,fabric if j>0 else coat)
		beam(elbow,cuff,0.16,coat if j>0 else fabric)
		beam(cuff.lerp(elbow,0.18),cuff,0.168,INK)
		shape(cuff+Vector3(-j*0.042,0.025,0.043),0.11,0.102,0.135,glint,6,0.91)
	# A diagonal strap and a sun-faded faction patch interrupt the jacket.
	beam(Vector3(-0.29,1.12,-0.23),Vector3(0.24,0.69,-0.26),0.064,INK)
	beam(Vector3(-0.09,1.12,0.11),Vector3(0.22,0.72,0.12),0.055,INK)
	box(0.089,0.876,0.164,0.12,0.081,0.039,"9c8a85",0.63)
	box(-0.299,0.97,0.011,0.085,0.11,0.097,trim,0.18)
	box(-0.296,0.97,0.07,0.060,0.037,0.031,INK,-0.16)
	shape(Vector3(0.01,1.26,0.026),0.292,0.21,0.30,shade,8,1.13,Vector3(0.14,0,0))
	shape(Vector3(0.01,1.376,0.023),0.36,0.26,0.329,skin,10,0.83,Vector3(0.12,0,0))
	for j in [-1,1]:
		shape(Vector3(0.01+j*0.166,1.354,0.047),0.073,0.106,0.094,skin,6,0.9)
		shape(Vector3(0.01+j*0.09,1.334,0.161),0.108,0.069,0.058,glint,6,0.92)
		box(0.01+j*0.078,1.384,0.180,0.065,0.028,0.038,INK,-j*0.19)
		box(0.01+j*0.075,1.378,0.201,0.024,0.014,0.007,"f5e1c6")
		box(0.01+j*0.078,1.417,0.166,0.077,0.019,0.024,"533934",-j*0.16)
	shape(Vector3(0.012,1.345,0.198),0.068,0.074,0.107,glint,6,0.68,Vector3(-0.14,0,0))
	box(0.013,1.281,0.171,0.080,0.021,0.035,"633c44",-0.10)
	if punk:
		# Off-centre shock of dyed hair and a low band instead of a square cap.
		shape(Vector3(-0.024,1.477,0.017),0.375,0.12,0.35,INK,8,0.82)
		for i in 5:
			shape(Vector3(-0.052,1.53+sin(i*0.8)*0.072,-0.11+i*0.07),0.12,0.14,0.11,trim if i%2 else "d64bce",5,0.18,Vector3(0.2,0,-0.44))
		shape(Vector3(-0.182,1.303,0.077),0.045,0.059,0.045,"ffd27f",8,0.94)
	else:
		# Ribbed knit cap and a warm turned-up edge, with the face unobscured.
		shape(Vector3(0.007,1.495,-0.008),0.39,0.17,0.36,"3a3538",10,0.69,Vector3(0.08,0,0))
		shape(Vector3(0.007,1.438,-0.011),0.396,0.068,0.378,"665346",10,0.92,Vector3(0.07,0,0))
		for i in 9:
			var a=i*TAU/9
			beam(Vector3(0.006+sin(a)*0.163,1.467,cos(a)*0.15),Vector3(0.006+sin(a)*0.141,1.548,cos(a)*0.13),0.019,"81705f")
		box(-0.070,1.443,0.177,0.092,0.056,0.028,trim)
	# Keep the oversized comic silhouette and shared visual-effect anchor fixed.
	var tip=R.LOOKOUT_TIP
	beam(Vector3(0,tip.y,-0.07),tip-Vector3(0,0,0.07),0.13,INK)
	box(tip.x,tip.y,tip.z-0.045,0.145,0.145,0.09,trim)
	box(0,tip.y+0.12,0.30,0.14,0.12,0.31,IRON)
	box(0,tip.y+0.12,0.463,0.105,0.09,0.025,"9cfaff")
	return mesh()

func structure(k,s,l):
	var neko=k==4 and s==0
	var r=R.BUILD[k][5]*0.89
	var c=TEAM[s]
	var alt=LIGHT[s]
	var wall=["473341","573735"][s]
	var h=[2.6,1.45,1.7,1.5,2.1,2.0,3.8][k]+(l-1)*0.44
	box(0,0.13,0,2*r+0.19,0.26,2*r+0.19,IRON)
	if k==6:
		for i in [-1,1]:
			for j in [-1,1]:
				box(0.58*i,h/2,0.58*j,0.23,h,0.23,IRON)
			box(0,h*0.42,0.58*i,0.17,h*0.74,0.18,c,0.47*i)
		box(0,h-0.58,0,2.05,1.16,2.05,wall)
		box(0,h-0.42,0,2.11,0.41,2.11,alt)
	else:
		box(0,h*0.5,0,2*r,h,2*r,wall)
		for j in [-1,1]:
			patch(Vector3(j*(r+0.025),0.17,j*r),Vector3(0,0,-j*2*r),Vector3.UP*(h-0.18),NEKO_WALL if neko else [4,12,10,9,3,7][k])
		patch(Vector3(-r,0.17,r+0.025),Vector3.RIGHT*r*2,Vector3.UP*(h-0.18),[3,5,8,11,4,2][k])
		patch(Vector3(r,0.17,-r-0.025),Vector3.LEFT*r*2,Vector3.UP*(h-0.18),39)
		for j in [-1,1]:
			box(r*j,h*0.48,r,0.17,h,0.21,IRON)
			box(r*j,h*0.48,-r,0.17,h,0.21,IRON)
			if not neko:
				for i in range(int(r*3.4)):
					box(r*j,h*0.6,-r+0.38+i*0.55,0.075,0.44,0.39,alt if i%2 else INK)
			box(r*j,h*0.2,0,0.09,0.22,r*2,c)
		var width=1.54 if k in [0,4] else 0.88
		box(0,0.79,r,width+0.19,1.49,0.17,INK)
		for i in 6:
			box(0,0.4+i*0.18,r+0.1,width,0.14,0.05,IRON)
		stripe(0,1.47,r+0.14,width,0.2,YELLOW)
		if k==0 or k==4:
			for j in [-1,1]:
				if s==0: speaker(j*(r-0.48),1,r+0.12)
				else: box(j*(r-0.42),1,r+0.1,0.58,1.89,0.22,c)
			bolt(0,h-0.33,r+0.21,alt)
	box(0,h,0,r*2+0.31,0.29,r*2+0.31,c)
	box(0,h+0.17,0,r*2+0.17,0.13,r*2+0.17,IRON)
	patch(Vector3(-r,h+0.25,r),Vector3.RIGHT*2*r,Vector3.FORWARD*2*r,35 if k in [4,2] else 34)
	for sign_x in [-1,1]:
		box(sign_x*r,h+0.3,0,0.095,0.18,2*r,INK)
		box(0,h+0.3,sign_x*r,2*r,0.18,0.095,INK)
	if k==0 or k==4:
		var poster=[18,31][s] if not k else [NEKO_ROOF,22][s]
		patch(Vector3(-1.26,h+0.29,1.44),Vector3(2.12,0,-0.23),Vector3(-0.23,0,-2.12),poster)
		for j in 3:
			patch(Vector3(r+0.14,0.52+j*0.42,0.52),Vector3.FORWARD*0.48,Vector3.UP*0.49,NEKO_FLYER+j if neko else 16+(j+k+3)*2%16)
		for j in 2:
			tower(-r+0.21,0.4,-r-0.3+j*0.48,0.39,0.8,"953727")
			tower(-r+0.21,0.41,-r-0.3+j*0.48,0.42,0.16,CREAM)
	if k==6:
		for i in [-1,1]:
			box(i*0.91,h+0.53,0,0.09,0.1,1.9,c)
			box(0,h+0.53,i*0.91,1.9,0.1,0.09,c)
			for j in [-1,1]: box(i*0.91,h+0.38,j*0.91,0.1,0.46,0.1,IRON)
	if k in [0,4]:
		var ht=2.3 if k==0 else 1.65
		var flag_z=-0.86 if neko else 0.0
		tower(-0.49,h+ht*0.5,flag_z,0.09,ht,INK)
		box(0.22,h+ht-0.48,flag_z,1.48,0.88,0.07,c,0.07)
		patch(Vector3(-0.37,h+ht-0.88,flag_z+0.12),Vector3.RIGHT*1.2,Vector3.UP*0.82,NEKO_FLAG if neko else (25 if s==0 else 31))
		if not neko:
			bolt(0.22,h+ht-0.48,0.06,CREAM)
	if k in [0,5]:
		for i in 2:
			tower(r*0.63,h+0.82,i-0.77,0.51,1.38,INK)
			tower(r*0.63,h+1.24,i-0.77,0.54,0.27,c)
		box(-r*0.72,h+0.59,-0.49,0.69,0.65,0.8,CONCRETE)
	if k==1:
		shape(Vector3(0,h+0.46,0),2.6,0.74,2.6,c,4,0.51)
	if k==2:
		for i in 4:
			shape(Vector3(-0.81+i*0.51,h+0.49,0),0.47,2.25,0.47,"92a7b5",8,1,Vector3(PI/2,0,0))
			shape(Vector3(-0.81+i*0.51,h+0.49,1.14),0.31,0.09,0.31,INK,8,1,Vector3(PI/2,0,0))
		stripe(0,h+0.43,1.25,2.31,0.18,YELLOW)
	if k==3:
		box(0,h+0.85,0,2.05,1.11,0.24,"245e46")
		box(0,h+0.85,0.14,1.86,0.89,0.12,"75e896")
		tower(0,h+0.84,0.23,0.44,0.8,"497755")
		box(0,h+0.85,0.48,0.14,1.06,0.05,CREAM)
		for j in [-1,1]: box(j*0.31,h+0.85,0.49,0.17,0.79,0.04,CREAM)
	for i in l-1:
		box(0,h-0.33-i*0.25,0,r*2+0.13,0.105,r*2+0.13,CREAM)
	return mesh()

func bank_sign(y,z,scale_factor=1.0):
	# A four-letter, five-row enamel shop sign, legible at street height.
	var letters=[[6,5,6,5,6],[2,5,7,5,5],[17,25,21,19,17],[5,6,4,6,5]]
	var dx=0.11*scale_factor
	box(0,y,z,2.52*scale_factor,0.82*scale_factor,0.15,"114637")
	var x=-8.0
	for i in 4:
		var w=5 if i==2 else 3
		for row in 5:
			for col in w:
				if letters[i][row] & (1<<(w-1-col)):
					box((x+col)*dx,y+(2-row)*dx,z+0.084,dx*1.04,dx*1.04,0.02,"f4ffd4")
		x+=w+1

func deposit(k):
	if not k:
		box(0,0.11,0,2.98,0.22,2.7,"605863")
		box(0,1.14,0,2.64,2.12,2.21,"b2ae9a")
		for sign_x in [-1,1]:
			box(sign_x*1.27,1.07,0.1,0.22,1.96,2.39,"567469")
			box(sign_x*1.29,1.75,0.02,0.26,0.29,2.61,"77cb91")
			patch(Vector3(sign_x*1.405,0.27,sign_x*0.94),Vector3.FORWARD*(1.9*sign_x),Vector3.UP*1.38,4)
		box(0,0.91,1.2,2.33,1.55,0.15,INK)
		for j in 9: box(-0.74,0.32+j*0.154,1.31,0.76,0.127,0.07,"827f80")
		box(0.06,0.9,1.3,0.65,1.32,0.03,"223638")
		box(0.31,0.87,1.33,0.042,0.31,0.06,CREAM)
		box(0.84,0.83,1.38,0.53,1.26,0.32,"43805f")
		box(0.84,1.12,1.55,0.39,0.34,0.04,INK)
		box(0.84,1.12,1.58,0.29,0.22,0.04,"96fdbe")
		box(0.84,0.8,1.58,0.32,0.07,0.06,INK)
		bank_sign(1.97,1.28)
		box(0,2.44,0,2.97,0.16,2.87,"4bc77e")
		box(0,2.53,0,2.67,0.05,2.52,"3f4a47")
		for i in [-1,1]:
			box(i*1.31,2.62,0,0.11,0.19,2.51,"73b997")
			box(i*0.66,2.69,-0.55,0.66,0.21,0.51,IRON)
			for j in 4: box(i*0.66,2.804,-0.72+j*0.12,0.58,0.03,0.054,INK)
		box(0,2.59,0.53,1.84,0.07,0.24,"9debab")
	else:
		# Flattened car, hubcaps, exhausts, appliances and loose steel.
		tower(0,0.09,0,2.65,0.19,"433637",0.9)
		for i in 17:
			var rot=Vector3(rng.randf_range(-0.4,0.45),i*2.39,rng.randf_range(-0.43,0.42))
			var v=Vector3(cos(i*2.39),0,sin(i*2.39))*(1-i*0.045)
			shape(v+Vector3.UP*(0.24+i*0.028),0.7,0.29,0.56,[IRON,"78564c","84503c","738483",CONCRETE][i%5],4,0.9,rot)
		box(0,0.69,0.27,2.41,0.49,1.24,"bd5134",-0.12)
		box(-0.14,1.09,0.27,1.28,0.38,1.09,"314352",-0.12)
		box(-0.14,1.32,0.27,1.4,0.12,1.12,"b35235",-0.12)
		box(-0.14,1.05,0.84,0.12,0.55,0.06,"b36250",-0.12)
		for j in [-1,1]:
			shape(Vector3(j*0.78,0.53-j*0.09,0.9),0.56,0.26,0.56,INK,9,1,Vector3(PI/2,0,0))
			shape(Vector3(j*0.78,0.53-j*0.09,1.05),0.31,0.08,0.31,"928e7d",8,1,Vector3(PI/2,0,0))
		box(-0.64,1.18,-0.71,0.84,1.21,0.65,"9aa39b",0.27)
		for i in 3:
			var a=Vector3(0.15+i*0.34,0.35,-1.03)
			var b=a+Vector3(0.26-i*0.15,1.43-i*0.19,0.29)
			beam(a,b,0.27,"b3c2c1")
			tower(b.x,b.y+0.1,b.z,0.2,0.08,INK)
		beam(Vector3(-0.95,0.35,1.17),Vector3(1.3,0.63,1.01),0.12,CONCRETE)
		beam(Vector3(-1.28,0.83,-0.27),Vector3(0.73,1.64,0.35),0.13,YELLOW)
	return mesh()

func metro():
	for i in 3:
		var x=8.3*i
		box(x,1.48,0,8,2.27,2.44,"377686")
		box(x,2.69,0,7.99,0.31,2.29,CONCRETE)
		box(x,1.18,0,8.05,0.18,2.49,CREAM)
		for j in 6:
			box(x-3.18+j*1.28,1.93,0,1,0.89,2.48,CREAM if j%3 else INK)
		for j in [-2,2]: box(x+j,0.42,0,1.6,0.65,2.13,INK)
	return mesh()
