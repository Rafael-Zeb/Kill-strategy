extends RefCounted
# Optional geometry snapshot of the real scene tree for software inspection.
# This is not a GPU framebuffer and deliberately omits the canvas and post FX.
func block(f,array):
	var data=array.to_byte_array() if array else PackedByteArray()
	f.store_32(data.size())
	f.store_buffer(data)

func transform(f,t):
	for vector in [t.basis.x,t.basis.y,t.basis.z,t.origin]:
		for c in [vector.x,vector.y,vector.z]: f.store_float(c)

func capture(g,live,prefix):
	var w=g.world
	var camera=w.camera
	var f=FileAccess.open(prefix+".scene",FileAccess.WRITE)
	f.store_float(camera.fov)
	transform(f,camera.global_transform)
	f.store_float(w.focus.x)
	f.store_float(w.focus.z)
	f.store_32(live.size())
	for m in live:
		var mat=m.material_override
		var type=1 if mat==w.cloth else (2 if mat==w.streets else (3 if mat==w.stone else 0))
		if m.mesh==w.contact: type=5
		if mat is StandardMaterial3D: type=4
		var tint=mat.albedo_color if type==4 else Color.WHITE
		f.store_32(type)
		f.store_float(tint.r)
		f.store_float(tint.g)
		f.store_float(tint.b)
		transform(f,m.global_transform)
		f.store_32(m.mesh.get_surface_count())
		for j in m.mesh.get_surface_count():
			var a=m.mesh.surface_get_arrays(j)
			for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_INDEX]:
				block(f,a[k])
	f.close()
