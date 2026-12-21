extends MeshInstance3D
## A curved wave on sampled ground, or a standing spiral around a moving unit.
const MaterialShader=preload("res://chronicle/effects/halo.gdshader")
const Land=preload("res://chronicle/terrain/landform.gd")

# One vertex per polar coordinate, including distinct UVs on the seam and
# centre. The two triangles per quad keep their original diagonal and order.
class Lattice:
	var mesh:ArrayMesh
	var uv:=PackedVector2Array()
	var normal:=PackedVector3Array()
	var indices:=PackedInt32Array()
	var directions:=PackedVector2Array()

	func _init(span:int,bands:int,rising:bool,cpu:bool)->void:
		var width:=span+1
		var total:=width*(bands+1)
		var unit:=PackedVector3Array()
		unit.resize(total)
		uv.resize(total)
		normal.resize(total)
		normal.fill(Vector3.UP)
		indices.resize(span*bands*6)
		for i in width:directions.append(Vector2.from_angle(TAU*i/span))
		var offset:=0
		for j in range(bands+1):
			var ratio:=float(j)/bands
			for i in width:
				var at:=j*width+i
				var d:=directions[i]
				uv[at]=Vector2(float(i)/span,ratio)
				unit[at]=Vector3(d.x,2.4*ratio if rising else 0.,d.y)
				if i==span or j==bands:continue
				indices[offset]=at
				indices[offset+1]=at+1
				indices[offset+2]=at+1+width
				indices[offset+3]=at+1+width
				indices[offset+4]=at+width
				indices[offset+5]=at
				offset+=6
		if not cpu:
			mesh=surface(unit)
			uv.clear()
			normal.clear()
			indices.clear()
			directions.clear()

	func surface(points:PackedVector3Array)->ArrayMesh:
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=points
		arrays[Mesh.ARRAY_NORMAL]=normal
		arrays[Mesh.ARRAY_TEX_UV]=uv
		arrays[Mesh.ARRAY_INDEX]=indices
		var out:=ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return out

	# The exercise has analytic altar steps, a bridge and a jetty. Let the
	# original region resolve those, including its special outer-edge clamp.
	func conform(region,p:Vector2,r:float,origin:Vector3)->ArrayMesh:
		var points:=PackedVector3Array()
		points.resize(uv.size())
		for i in points.size():
			var offset:=directions[i%directions.size()]*r*uv[i].y*Land.SCALE
			var q:Vector3=region.world(p+offset)
			points[i]=q-origin+Vector3.UP*.093
		return surface(points)

# Lifetime matches one Signals instance. Keys are integer tessellation levels,
# never continuous radii or world positions. No references to a previous map.
class Surfaces:
	var shapes:Dictionary={}
	var cpu:=false
	var defense:=false
	var bottom:=.0
	var top:=Land.BOARD

	func prepare(field:Land)->ImageTexture:
		shapes.clear()
		cpu=field.exercise_shore!=null
		defense=field.defense
		bottom=.0
		top=Land.BOARD
		var data:=PackedFloat32Array()
		data.resize(field.heights.size()*2)
		for i in field.heights.size():
			var y:=field.heights[i]
			data[2*i]=y
			bottom=minf(bottom,y)
			top=maxf(top,y)
		# R is unchanged for other effects. G is the dock under the unit square
		# whose upper-left vertex is sampled. Out-of-map points are never docks.
		for i in field.grid.size():
			if field.grid[i]!=Land.T.DOCK:continue
			@warning_ignore("integer_division")
			var row:=i/field.w
			var k:=4*(row*field.size.x+i%field.w)+1
			data[k]=1.
			data[k+2]=1.
			data[k+field.size.x*2]=1.
			data[k+field.size.x*2+2]=1.
		var image:=Image.create_from_data(field.size.x,field.size.y,false,Image.FORMAT_RGF,data.to_byte_array())
		return ImageTexture.create_from_image(image)

	func shape(r:float,rising:bool)->Lattice:
		var span:=clampi(ceili(r*7.),44,148)
		var bands:=1 if rising else clampi(ceili(r*.88),2,20)
		var key:=Vector2i(span,bands)
		if not shapes.has(key):shapes[key]=Lattice.new(span,bands,rising,cpu and not rising)
		return shapes[key]

var material:ShaderMaterial
var elapsed:=.0
var length:=.0
var target
var presenter
var radius:=.0

func setup(host,p:Vector2,r:float,col:Color,life:=.85,count:=1,strength:=1.,follow:Variant=null) -> void:
	presenter=host
	target=follow
	var rising:=is_instance_valid(target)
	radius=clampf(r,.43,30.)
	var origin:Vector3=host.region.world(p)
	var pool:Surfaces=host.halo_surfaces
	var shape:=pool.shape(radius,rising)
	var mapped:=not rising and not pool.cpu
	length=life
	mesh=shape.mesh if shape.mesh else shape.conform(host.region,p,radius,origin)
	# Vertex deformation must not let the 1 m source strip disappear at a
	# screen edge. Bound the entire sampled terrain, not just its centre.
	if mapped or rising:
		var lo:=.0 if rising else pool.bottom-origin.y+.093
		var hi:=2.4 if rising else pool.top-origin.y+.093
		custom_aabb=AABB(Vector3(-radius,lo,-radius),Vector3(2.*radius,hi-lo,2.*radius)).grow(.01)
	material=ShaderMaterial.new()
	material.shader=MaterialShader
	material.set_shader_parameter("slopes",host.heights)
	material.set_shader_parameter("ground_wave",mapped)
	material.set_shader_parameter("origin",origin)
	material.set_shader_parameter("range_m",radius)
	material.set_shader_parameter("waterline",pool.defense)
	material.set_shader_parameter("board_y",Land.BOARD)
	material.set_shader_parameter("life",life)
	material.set_shader_parameter("tint",col)
	material.set_shader_parameter("rise",rising)
	material.set_shader_parameter("spin",1.38)
	material.set_shader_parameter("rings",float(count))
	material.set_shader_parameter("heat",strength)
	material_override=material
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers=2
	position=origin

func _process(dt:float)->void:
	if not is_instance_valid(presenter) or presenter.stage.released:return
	elapsed+=dt
	if elapsed>=length:
		queue_free()
		return
	if is_instance_valid(target):
		visible=presenter.in_sight(target)
		position=presenter.region.world(target.position)
	material.set_shader_parameter("age",elapsed)
