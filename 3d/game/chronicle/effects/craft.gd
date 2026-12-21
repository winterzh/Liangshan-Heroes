extends RefCounted
## Shared geometry for the ward standards, ice rail and crescent strokes.
const TRIS:=[0,1,2,2,1,3]

static func _quad(st:SurfaceTool,points:Array,uvs:Array,section:=.0)->void:
	for i in TRIS:
		st.set_uv2(Vector2(section,0))
		st.set_uv(uvs[i])
		st.add_vertex(points[i])

static func _revolve(st:SurfaceTool,rings:Array,part:int,n:=12,offset:=.0,span:=1.)->void:
	st.set_smooth_group(part)
	for j in n:
		var a:=Vector2.from_angle(TAU*j/n)
		var b:=Vector2.from_angle(TAU*((j+1)%n)/n)
		a.x*=span
		b.x*=span
		for i in range(1,rings.size()):
			var down:Vector2=rings[i-1]
			var up:Vector2=rings[i]
			var points:=[Vector3(offset+a.x*down.x,down.y,a.y*down.x),Vector3(offset+b.x*down.x,down.y,b.y*down.x),
				Vector3(offset+a.x*up.x,up.y,a.y*up.x),Vector3(offset+b.x*up.x,up.y,b.y*up.x)]
			_quad(st,points,[Vector2(float(j)/n,down.y),Vector2(float(j+1)/n,down.y),
				Vector2(float(j)/n,up.y),Vector2(float(j+1)/n,up.y)],part)

static func _silk(st:SurfaceTool,part:int,at:Vector3,size:Vector2,cols:int,rows:int)->void:
	# UV2 supplies the physical span to the wind solver. The two narrow ties
	# are independent strips, anchored to the same socket as the main cloth.
	st.set_smooth_group(part)
	for j in rows:
		for i in cols:
			for k:int in TRIS:
				var uv:=Vector2(float(i+k%2)/cols,float(j+(k>>1))/rows)
				st.set_uv(uv)
				st.set_uv2(Vector2(float(part)+size.y*.1,size.x))
				st.add_vertex(at+Vector3(uv.x*size.x,-uv.y*size.y,0.))

static func standard()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Tapered staff, bronze shoe and a cord grip between two ferrules.
	_revolve(st,[Vector2(.061,-.21),Vector2(.063,.19),Vector2(.043,3.37)],2)
	_revolve(st,[Vector2(.091,-.16),Vector2(.115,.046),Vector2(.113,.088),
		Vector2(.078,.143),Vector2(.081,.216),Vector2(.059,.236)],1,10)
	_revolve(st,[Vector2(.065,.56),Vector2(.068,.85)],4)
	for y:float in [.551,.855,1.545,3.243]:
		_revolve(st,[Vector2(.042,y-.04),Vector2(.077,y-.022),Vector2(.077,y+.016),Vector2(.042,y+.03)],1)
	# Four oval bindings pass round both the shaft and the reinforced hoist.
	_revolve(st,[Vector2(.014,1.648),Vector2(.024,1.66),Vector2(.024,3.18),Vector2(.014,3.194)],0,8,.093)
	for y:float in [1.695,2.17,2.67,3.148]:
		_revolve(st,[Vector2(.057,y-.029),Vector2(.071,y-.019),Vector2(.071,y+.019),Vector2(.057,y+.029)],4,12,.047,1.67)
	# Lacquer bead between brass petals, a fluted socket and a spear point.
	_revolve(st,[Vector2(.052,3.258),Vector2(.1,3.288),Vector2(.087,3.355),
		Vector2(.126,3.384),Vector2(.091,3.417)],1)
	_revolve(st,[Vector2(.075,3.38),Vector2(.114,3.431),Vector2(.119,3.476),Vector2(.073,3.535)],0)
	_revolve(st,[Vector2(.094,3.503),Vector2(.117,3.534),Vector2(.064,3.568),Vector2(.057,3.605)],1)
	_revolve(st,[Vector2(.043,3.57),Vector2(.107,3.664),Vector2(.074,3.736),Vector2(.003,3.914)],1,6,.0,1.24)
	_silk(st,3,Vector3(.093,3.19,0.),Vector2(1.91,1.54),36,22)
	_silk(st,5,Vector3(.045,3.354,.035),Vector2(1.38,.084),25,3)
	_silk(st,6,Vector3(.039,3.365,-.041),Vector2(.94,.061),18,2)
	st.generate_normals()
	st.index()
	return st.commit()

static func shard()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	const N:=7
	var v:=[]
	for j in N+1:
		var a:=float(j%N)/N*TAU
		var axis:=Vector3(cos(a),.0,sin(a))
		v.append([axis*(1.+.084*sin(a*4.71))-Vector3.UP*.11,
			axis*.839+Vector3(.018,.52+.127*sin(3.*a+1.),.059),
			axis*.53+Vector3(.082,.799+.14*sin(a*3.),.076),
			axis*.007+Vector3(.19,1.,-.14)])
	for j in N:
		for i in 3:
			_quad(st,[v[j][i],v[j+1][i],v[j][i+1],v[j+1][i+1]],
				[Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE])
	st.generate_normals()
	return st.commit()

static func crescent()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 30:
		var points:=[]
		var uvs:=[]
		for k in 4:
			var t:=float(j+k%2)/30.
			var side:=float(k>>1)
			var a:=lerpf(-2.4,.0,t)
			var width:=.013+.33*pow(sin(PI*t),.72)*t
			var v:=Vector2.from_angle(a)*(1.-width*side)
			points.append(Vector3(v.x,.076*sin(t*TAU)+width*(side-.5)*.53,v.y))
			uvs.append(Vector2(t,side))
		_quad(st,points,uvs)
	st.generate_normals()
	st.index()
	return st.commit()

static func streak()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 7:
		var points:=[]
		var uvs:=[]
		for k in 4:
			var t:=float(k%2)
			var a:=float(j+(k>>1))/7.
			var axis:=Vector2.from_angle(TAU*a)
			points.append(Vector3(axis.x*(.24+t*.76),axis.y*(.24+t*.76),t))
			uvs.append(Vector2(t,a))
		_quad(st,points,uvs)
	st.generate_normals()
	st.index()
	return st.commit()

static func bead()->SphereMesh:
	var ball:=SphereMesh.new()
	ball.radius=.5
	ball.height=1.
	ball.radial_segments=8
	ball.rings=4
	return ball

static func sheet()->PlaneMesh:
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE*2.
	plane.subdivide_width=39
	plane.subdivide_depth=39
	return plane

class Pool:
	var mesh:MultiMesh
	var count:=0
	var maximum:int
	var shown:=0
	# Keep the last submitted batch readable by the diagnostics.
	var dropped:=0
	var overflow:=0
	var group:MultiMeshInstance3D

	func _init(host:Node,form:Mesh,shade:Shader,limit:int)->void:
		maximum=limit
		mesh=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.use_colors=true
		mesh.use_custom_data=true
		mesh.mesh=form
		mesh.instance_count=limit
		mesh.visible_instance_count=0
		group=MultiMeshInstance3D.new()
		group.hide()
		group.layers=2
		group.multimesh=mesh
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		var mat:=ShaderMaterial.new()
		mat.shader=shade
		group.material_override=mat
		host.add_child(group)

	func put(at:Vector3,axis:Basis,tint:Color,kind:float,heat:float)->void:
		if count>=maximum:
			overflow+=1
			return
		mesh.set_instance_transform(count,Transform3D(axis,at))
		mesh.set_instance_color(count,tint.srgb_to_linear())
		mesh.set_instance_custom_data(count,Color(kind,heat,0.,0.))
		count+=1

	func commit()->void:
		# Empty visible MultiMeshes can still submit a zero-instance pass.
		if shown!=count:
			mesh.visible_instance_count=count
			if count==0 or shown==0:group.visible=count>0
		shown=count
		count=0
		dropped=overflow
		overflow=0
