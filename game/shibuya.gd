extends "res://game/kit.gd"

const RED="ca3626"
const OCHRE="f3ae26"
const JADE="167968"
const TAR="262631"
const BONE="e5d6ad"
const PAINT=["c73925","ffb82b","197868","d45f32","386e77","ddbd85","7f4540"]
const CORNICE=["965842","ccad82","534855","627668","858275","775241"]

func point(x,z,lift=0.0):
	return Vector3(x,R.altitude(z)+lift,z)

func paint(p:Vector2,w,h,angle,c,depth=0.043):
	st.set_uv(Vector2(3.1,0))
	st.set_color(Color(c).srgb_to_linear())
	for v in [Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
		var q=p+(v*Vector2(w,h)*0.5).rotated(angle)
		st.add_vertex(point(q.x,q.y,depth))

func road():
	# Sidewalk edge, street bed and the actual ramps share the same height profile.
	for x in range(-4,68,6):
		var joints=[-2.5,3.5,9.5,15.5,21.5,26.5,31.0,35.5,41.0,46.5,51.0,55.5,60.5,66.5,72.5,78.5,84.5]
		for row in joints.size()-1:
			var z=joints[row]
			var span=joints[row+1]-z
			var sidewalk=(x==20 or x==32 or x==14 or x==38) and (z>=60.5 or z<21.5)
			var p=point(x,z+span)
			patch(p,Vector3.RIGHT*6,point(x,z)-p,33 if sidewalk else 32,"d3cfb8" if sidewalk else "ffffff")
	for x in [26.78,33.22]:
		for z in range(5,R.CITY_END+1):
			paint(Vector2(x,z),0.18,0.98,0,"e9d4a0")
			if z%5==1:
				paint(Vector2(x,z),0.68,1.3,0,TAR,0.066)
				for k in 6:
					paint(Vector2(x,z-0.47+0.19*k),0.54,0.052,0,"998b7f",0.087)
	for x in [19,30,41]:
		for i in range(3,R.SIZE.y-2,2):
			if abs(i-R.MID)<6 or (x!=30 and abs(i-R.MID)>14): continue
			paint(Vector2(x,i),0.116,1.09,0,"ffd561")
		for z in [28.5,53.5]:
			if x==19:
				# Additional open asphalt between the market bank and the block.
				paint(Vector2(22.28,z+2.9*signf(R.MID-z)),0.12,5.6,0,"f4c96b")
			for i in 8: paint(Vector2(x-2.46+0.7*i,z),0.435,1.13,0,"ebe1c7")
			paint(Vector2(x,z+signf(z-R.MID)*1.13),5.41,0.18,0,BONE)
	# Scramble crossing with two diagonal bands and striped outer stops.
	for a in [PI/4,-PI/4]:
		for i in range(-5,6):
			paint(R.GATE+Vector2(i*0.82,0).rotated(a),0.44,1.74,a,"ffecd6",0.061)
	for z in [37,45]:
		for i in 10: paint(Vector2(27.29+i*0.6,z),0.37,1.27,0,"e9e2c7",0.072)
		for x in [20,40]:
			for j in 4: paint(Vector2(x-2+j*1.6,z),0.95,0.12,0,"f7bd4c")
	for z in [8,74]:
		for x in [23,37]:
			paint(Vector2(x,z),5.6,0.13,0,"daccaa")
			for j in [-1,0,1]:
				paint(Vector2(x+2.7*j,z),0.12,3,0,"daccaa")
		for j in [-1,1]:
			var p=point(30+5.25*j,z+1.3,0.048)
			patch(p,Vector3(1.92,0,0.23),Vector3(0.23,0,-1.92),31 if j==1 else 25,"ccaf9a")
	for i in 500:
		var x=rng.randf_range(14.5,45.5)
		var z=rng.randf_range(4.5,77.5)
		var d=rng.randf_range(0.06,0.27)
		var a=rng.randf()*PI
		paint(Vector2(x,z),d,d*0.72,a,["d7b797","817270","b59e85","926551"][i%4],0.07)
		paint(Vector2(x+0.1,z-0.21),0.08,d*0.25,a,TAR,0.07)
	for i in 135:
		var p=Vector2(rng.randf_range(15,45),rng.randf_range(5,R.CITY_END))
		for j in 4:
			var a=rng.randf_range(-1.3,1.3)
			var d=rng.randf_range(0.16,0.74)
			paint(p,0.027,d,a,TAR,0.056)
			p+=Vector2(0,d*0.68).rotated(a)
	for z in [5,R.CITY_END]:
		for i in range(20,41):
			box(i,0.045,z,0.29,0.112,1.79,"573331")
		for j in [-1,1]: box(30,0.164,z+0.68*j,21,0.13,0.11,IRON)
	return mesh()

func placard(center,right,tall,tile):
	var h=Vector3.UP*tall
	var n=right.normalized().cross(Vector3.UP)
	var p=center-(right+h)*0.5
	patch(p,right,h,tile)
	for off in [Vector3.ZERO,right]: beam(p+off,p+off+h,0.073,TAR)
	for off in [Vector3.ZERO,h]: beam(p+off,p+off+right,0.082,TAR)
	patch(p+right-n*0.07,-right,h,35,"777677")

func facade(p,right,stories,shop,upper,paint_col,details):
	var side=right.normalized()
	var out=side.cross(Vector3.UP)
	for i in stories:
		var base=p+Vector3.UP*(3.25*i)
		patch(base,right,Vector3.UP*3.25,shop if not i else upper)
		beam(base,base+right,0.12,TAR)
	beam(p,p+Vector3.UP*3.25*stories,0.18,TAR)
	if not details: return
	if shop not in [3,4,39] and rng.randf()<0.73:
		var corner=p+Vector3.UP*2.52
		for i in 8:
			var a=corner+right*i/8.0
			var b=a+right/8.0
			var ridge=out*0.67-Vector3.UP*0.23
			var col=BONE if i%2 else paint_col
			beam(a+ridge,b+ridge,0.19,col)
			st.set_color(Color(col).srgb_to_linear())
			st.set_uv(Vector2(-1,0))
			tri(a,b,b+ridge)
			tri(a,b+ridge,a+ridge)
	if shop in [0,5]:
		for i in 3:
			var q=p+right*(0.21+0.29*i)+out*0.48
			tower(q.x,q.y+1.88,q.z,0.39,0.51,"eb3921",0.82)
			for j in [-1,1]: tower(q.x,q.y+1.88+0.28*j,q.z,0.21,0.091,TAR)
	if stories>=2 and rng.randf()<0.67:
		var q=p+Vector3.UP*4.25+right*0.84
		for k in [-0.86,0.86]:
			var a=q+Vector3.UP*k
			beam(a,a+out*1.03,0.067,TAR)
		placard(q+out*0.69,out*1.04,1.61,16+rng.randi_range(0,15))

func rooftop(x,z,y,w,d):
	var col="8a867c"
	box(x-w*0.23,y+0.31,z-d*0.21,1.25,0.57,0.92,col)
	tower(x-w*0.23,y+0.632,z-d*0.21,0.63,0.081,TAR)
	for j in 4: box(x-w*0.23,y+0.686,z-d*0.21-0.23+j*0.15,0.62,0.042,0.053,col)
	if rng.randf()<0.42:
		for i in [-1,1]:
			for j in [-1,1]:
				box(x+w*0.22+0.44*i,y+0.58,z+0.44*j,0.086,1.16,0.086,TAR)
		tower(x+w*0.22,y+1.56,z,1.42,1.48,BONE)
		for j in [-1,0,1]: tower(x+w*0.22,y+1.56+0.61*j,z,1.46,0.09,TAR)
		tower(x+w*0.22,y+2.46,z,1.64,0.35,"6e4937",0.36)
	else:
		var p=Vector3(x+w*0.29,y,z-d*0.17)
		beam(p,p+Vector3.UP*2.22,0.062,TAR)
		for i in 3:
			var q=p+Vector3.UP*(1.53+0.31*i)
			beam(q-Vector3.RIGHT*0.63,q+Vector3.RIGHT*0.63,0.041,TAR)

func building(x,z,w,d,stories,poster=-1,detailed=true):
	st.set_uv2(Vector2(x,z))
	var base=R.altitude(z)
	var col=CORNICE[rng.randi()%CORNICE.size()]
	var c=PAINT[rng.randi()%PAINT.size()]
	var y=base+3.25*stories
	var origin=Vector3(x-w/2,base,z+d/2)
	var across=Vector3.RIGHT*w
	var deep=Vector3.FORWARD*d
	# Solid plinth on the slope, inked cornices, shop fronts on all street faces.
	box(x,base*0.5-0.56,z,w,base+1.12,d,col)
	var shop=rng.randi_range(0,7)
	if shop==3 and detailed: shop=39
	var upper=rng.randi_range(8,15)
	facade(origin,across,stories,shop,upper,c,detailed)
	facade(origin+across,deep,stories,(shop+1)%8,upper,c,detailed)
	facade(origin+deep,-deep,stories,(shop+3)%8,upper,c,detailed)
	facade(origin+deep+across,-across,stories,(shop+2)%8,upper,c,false)
	box(x,y,z,w+0.2,0.21,d+0.18,TAR)
	patch(Vector3(x-w/2,y+0.12,z+d/2),across,deep,35 if rng.randf()<0.45 else 34,"dcceba")
	for j in [-1,1]:
		box(x+j*w/2,y+0.22,z,0.12,0.21,d,col)
		box(x,y+0.22,z+j*d/2,w,0.21,0.12,col)
	if detailed: rooftop(x,z,y+0.12,w,d)
	if poster>=0:
		var sz=minf(w*0.89,4.61)
		var front=Vector3(x,y+sz*0.34,z+d/2+0.15)
		for j in [-1,1]:
			var p=front+Vector3.RIGHT*j*sz*0.37
			beam(p+Vector3.UP*sz*0.29,p+Vector3.FORWARD*1.7-Vector3.UP*sz*0.31,0.072,TAR)
		placard(front,Vector3.RIGHT*sz,sz*0.92,16+poster)
	elif detailed and stories>=2 and rng.randf()<0.48:
		var side=1 if x<30 else -1
		placard(Vector3(x+side*(w/2+0.12),base+4.96,z),Vector3.FORWARD*side*d*0.81,3.06,16+rng.randi_range(0,15))
	if detailed and rng.randf()<0.47:
		var side=1 if x<30 else -1
		var face=x+side*(w*0.5+0.12)
		for j in range(1,stories):
			var deck=base+3.25*j
			box(face,deck,z,0.62,0.14,d*0.88,IRON)
			box(face+side*0.28,deck+0.73,z,0.07,0.08,d*0.88,TAR)
			for k in 9: box(face+side*0.28,deck+0.39,z+(k-4)*d/9.3,0.039,0.78,0.04,TAR)

func cable(a,b,sag):
	var prev=a
	for i in range(1,11):
		var r=i*0.1
		var q=a.lerp(b,r)-Vector3.UP*4*sag*r*(1-r)
		beam(prev,q,0.024,TAR)
		prev=q

func pole(x,z):
	var a=point(x,z)
	var y=a.y
	tower(x,y+2.86,z,0.155,5.72,"58413b",0.74)
	for j in 5: tower(x,y+0.22+j*0.24,z,0.184,0.23,TAR if j%2 else OCHRE)
	for j in [4.67,5.49]:
		box(x,y+j,z,1.39,0.078,0.108,TAR)
		for i in [-1,1]: tower(x+i*0.56,y+j+0.141,z,0.111,0.26,BONE)
	var side=1 if x<30 else -1
	box(x+side*0.67,y+3.9,z,1.5,0.087,0.103,TAR)
	box(x+side*1.12,y+3.72,z,1.02,0.38,0.31,TAR)
	for j in 3:
		shape(Vector3(x+side*1.12+(j-1)*0.305,y+3.72,z+0.164),0.216,0.09,0.216,[RED,OCHRE,"23dd9c"][j],8,1,Vector3(PI/2,0,0),-6-j)

func city():
	# Inner faces of the peripheral blocks. The next rows rise into the skyline.
	for side in [-1,1]:
		for j in range(-1,15):
			var z=2.5+6*j
			building(30+side*18.5,z,5.92,5.87,rng.randi_range(2,4),rng.randi()%16 if j%3!=1 else -1)
			building(30+side*25,z,6.87,5.96,rng.randi_range(4,7),-1,false)
			building(30+side*33,z,8.96,5.98,rng.randi_range(5,9),-1,false)
	for j in range(-1,8):
		var x=17+(j*5)
		building(x,1.86,4.9,4.78,rng.randi_range(2,4),rng.randi()%16)
		building(x,-4,4.9,6.3,rng.randi_range(3,6),-1,false)
		building(x,83.4,4.9,5.5,rng.randi_range(1,3),-1,false)
	for i in range(4,R.TERRAIN.size()):
		var rect=R.TERRAIN[i]
		var count=2 if rect.size.x>9 else 1
		var span=float(rect.size.x)/count
		for j in count:
			var x=rect.position.x-0.5+span*(j+0.5)
			var z=rect.position.y-0.5+rect.size.y*0.5
			var height=[3,2,2,1,2,2,2,2,1,1,1,1,1,1][i-4]
			var billboard=[13,12,2,6,11,0,8,1,3,4,10,7,9,15][i-4]
			if i in [4,5]:
				height=2+j if i==4 else 3-j
				billboard=[3,2,12,1][(i-4)*2+j]
			building(x,z,span-0.24,rect.size.y-0.32,height,billboard)
	st.set_uv2(Vector2.ZERO)
	for x in [22.27,38.73]:
		var last
		for z in [8,21,28,35,47,54,61,74]:
			pole(x,z)
			var p=point(x,z,5.62)
			if last:
				for i in [-1,0,1]:
					var shift=Vector3(i*0.54,-abs(i)*0.15,0)
					cable(last+shift,p+shift,0.71+0.23*i)
			last=p
	for z in [21,35,47,61]:
		for j in [0,1]: cable(point(22.27,z,5.55-j*0.77),point(38.73,z,5.55-j*0.77),1.25+j*0.23)
	for x in [26.49,33.51]:
		for z in [38.5,43.5]: pole(x,z)
	return mesh()
