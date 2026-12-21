extends RefCounted
## Concentric foothills and a mountain divide. The walkable sheet stays inside
## the innermost ring. Continuous crests and tree roots share the same vertices.
const Landscape=preload("res://scripts/landscape.gd")
const N:=464
const PROFILE:=[86.,89.,92.,94.,96.,98.,100.,102.,104.,107.,111.,115.,119.,124.,128.,133.,137.,141.,146.,151.,158.,166.]
const RIDGE:=[-3.,-.6,2.1,3.4,4.7,5.2,6.9,7.6,7.1,5.6,4.3,6.4,10.4,14.,16.3,19.7,23.4,24.5,23.3,17.1,10.,-4.]
const PINES:=[2,3,4,5,6,7,8,9,10,12,13,14,15]

static func build(geo:Landscape,center:Vector3,scale_factor:float=1.,shape:Callable=Callable()) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=461
	var land:=FastNoiseLite.new()
	land.seed=87358
	land.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	land.frequency=.0495
	land.fractal_octaves=4
	var pos:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var color:=PackedColorArray()
	var index:=PackedInt32Array()
	var count:=N*PROFILE.size()
	normals.resize(count)
	for j in PROFILE.size():
		var r:float=PROFILE[j]
		for i in N:
			var angle:=TAU*float(i)/N
			var h:=Vector2(cos(angle),sin(angle))
			var bend:=3.45*sin(9.*angle+2.)+1.33*cos(13.*angle+.7)
			var q:=h*(r+bend*smoothstep(86.,97.,r))
			var a:=land.get_noise_2dv(q)
			var broad:=land.get_noise_2dv(q*.37)
			var grain:=land.get_noise_2dv(q*3.61)
			var opening:=clampf(.642+.35*cos(3.*angle+1.9)+.21*sin(7.*angle)+.326*broad,.035,1.)
			var mass:=lerpf(opening,1.,smoothstep(107.,127.,r))
			var z:float=RIDGE[j]*(1.+.94*a+.657*broad+.213*grain)*mass
			z+=smoothstep(87.,96.,r)*(grain*1.3+sin(31.*angle)*.62+a)
			z=lerpf(z,-3.,1.-smoothstep(86.,90.,r))
			if scale_factor<.5:
				z*=.468
			var at:=center+Vector3(q.x,z,q.y)*scale_factor
			pos.append(at)
			color.append(Color(.9+.42*grain,.96+.2*broad,.93+.21*a,1.))
			if j<PROFILE.size()-1:
				var p:=j*N+i
				var next:=j*N+(i+1)%N
				index.append_array(PackedInt32Array([p,p+N,next,next,p+N,next+N]))
	var rounded:=geo.has_meta("shore_hills")
	if rounded:
		preload("res://chronicle/terrain/shore_hills.gd").round_peaks(pos,color,N,PROFILE.size(),center.y,scale_factor)
	if shape.is_valid():shape.call(pos,N,PROFILE.size(),center.y,scale_factor)
	for j in PROFILE.size():
		for i in N:
			var id:=j*N+i
			var across:=pos[j*N+(i+1)%N]-pos[j*N+(i+N-1)%N]
			var along:=pos[mini(j+1,PROFILE.size()-1)*N+i]-pos[maxi(j-1,0)*N+i]
			var n:=across.cross(along).normalized()
			normals[id]=n
			if not j in PINES or n.y<.61 or pos[id].y<center.y+.44*scale_factor or rng.randf()>.068:
				continue
			geo.place("Pine",pos[id]-Vector3.UP*.34*scale_factor,rng.randf_range(.49,1.06)*scale_factor,rng.randf()*TAU)
			if rounded:color[id]*=Color(.63,.65,.67)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=color
	arrays[Mesh.ARRAY_INDEX]=index
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node:=MeshInstance3D.new()
	node.name="稜线"
	node.mesh=mesh
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var stone:=ShaderMaterial.new()
	stone.shader=preload("res://shaders/ranges.gdshader")
	stone.set_shader_parameter("ink",preload("res://materials/granite.png"))
	stone.set_shader_parameter("scale_factor",scale_factor)
	node.material_override=stone
	geo.add_child(node)
