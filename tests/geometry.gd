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

# The headless rendering driver does not bake skinned vertex buffers. Bake the
# current nine-bone pose for this diagnostic only, never in the gameplay loop.
func posed(m,a):
	if not m.skin or not a[Mesh.ARRAY_BONES] or not a[Mesh.ARRAY_WEIGHTS]: return a
	var rig=m.get_node_or_null(m.skeleton)
	if not rig is Skeleton3D: return a
	var poses=[]
	var frame=m.global_transform.affine_inverse()*rig.global_transform
	for i in m.skin.get_bind_count():
		var j=rig.find_bone(m.skin.get_bind_name(i))
		if j<0: j=m.skin.get_bind_bone(i)
		if j<0: poses.append(Transform3D.IDENTITY); continue
		poses.append(frame*rig.get_bone_global_pose(j)*rig.get_bone_global_rest(j).affine_inverse()*frame.affine_inverse())
	var vert=a[Mesh.ARRAY_VERTEX].duplicate()
	var norm=a[Mesh.ARRAY_NORMAL].duplicate()
	var bone=a[Mesh.ARRAY_BONES]
	var weights=a[Mesh.ARRAY_WEIGHTS]
	var stride=weights.size()/vert.size()
	for i in vert.size():
		var q=Vector3.ZERO
		var n=Vector3.ZERO
		for k in stride:
			var at=i*stride+k
			var weight=weights[at]
			if weight<=0: continue
			var pose=poses[bone[at]]
			q+=(pose*vert[i])*weight
			n+=(pose.basis*norm[i])*weight
		vert[i]=q
		norm[i]=n.normalized()
	a[Mesh.ARRAY_VERTEX]=vert
	a[Mesh.ARRAY_NORMAL]=norm
	return a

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
			var a=posed(m,m.mesh.surface_get_arrays(j))
			for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_INDEX]:
				block(f,a[k])
	f.close()
