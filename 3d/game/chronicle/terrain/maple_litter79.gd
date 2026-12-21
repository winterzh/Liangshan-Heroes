extends RefCounted
## 主堂西边的老枫。五片掌裂共用一枚曲柄，整片落叶只占一个合批。
const INK=preload("res://chronicle/terrain/maple_litter79.gdshader")
const KEY:="HallMapleLitter79"
const WEST:="zhongyi_hall_standard_west"
const PALETTE:=[
	Color("89452d"),Color("a04e2b"),Color("99562d"),Color("835333"),
	Color("663e28"),Color("70502f"),Color("89633a"),Color("b67942")
]


class Blade:
	# 掌心往外的五条主脉、裂谷和齿尖。右半略偏，叶缘收卷。
	const AXIS:=[-1.97,-.96,.013,.986,1.918]
	const RAY:=[.62,.902,1.,.866,.684]
	const GAPS:=[-2.55,-1.434,-.489,.525,1.445,2.48]
	const THROAT:=[.135,.361,.421,.409,.336,.149]
	const TEETH:=[-1.,-.77,-.62,-.46,.0,.41,.59,.76,1.]
	const LENGTH:=[.0,.644,.601,.78,1.,.795,.621,.676,.0]
	var points:=PackedVector3Array()
	var normal:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()

	func _node(p:Vector3,st:Vector2,n:=Vector3.ZERO)->int:
		points.append(p)
		normal.append(n)
		uv.append(st)
		return points.size()-1

	func _blade(a:float,r:float,w:float,t:float,crease:float)->int:
		var q:=Vector2(sin(a),-cos(a))*r
		var height:=.0007+.0147*q.x*q.x+.0091*q.y*q.y+.0048*q.x*q.y
		height+=.0028*maxf(.0,sin(5.71*q.y+2.82*q.x))+.0021*crease
		return _node(Vector3(q.x*.095,height,.018+q.y*.092),Vector2(w,t))

	func _face(a:int,b:int,c:int)->void:
		var n:=(points[c]-points[a]).cross(points[b]-points[a])
		indices.append(a)
		indices.append(b if n.y>=.0 else c)
		indices.append(c if n.y>=.0 else b)
		if n.y<.0:n=-n
		normal[a]+=n
		normal[b]+=n
		normal[c]+=n

	func _palm()->void:
		var heart:=_blade(.0,.0,.0,.0,1.)
		for j in 5:
			var axis:float=AXIS[j]
			var ray:float=RAY[j]
			var ridge:=_blade(axis,ray*.307,.0,.307,1.41)
			var last:=heart
			for k in TEETH.size():
				var side:float=TEETH[k]
				var edge:=j if side<.0 else j+1
				var a:=lerpf(axis,GAPS[edge],absf(side))
				var r:float=THROAT[edge] if absf(side)==1. else ray*LENGTH[k]
				var tip:=_blade(a,r,side*r/ray,r/ray,.76 if k==4 else .0)
				_face(ridge,last,tip)
				last=tip
			_face(ridge,last,heart)

	func _petiole()->void:
		# 弯曲三棱细梗，粗端没入掌心。
		var first:=points.size()
		for j in 4:
			var t:=j/3.
			var stem:=Vector3(.0083*t*t,.0028-.0014*sin(t*PI)+.004*t*t,.017+.054*t)
			for i in 3:
				var a:=TAU*i/3.
				var n:=Vector3(sin(a),cos(a),.0)
				_node(stem+n*lerpf(.00139,.00067,t),Vector2(2.,t),n)
				if j>0:
					var x:=first+j*3+i
					var y:=first+j*3+(i+1)%3
					indices.append_array(PackedInt32Array([x-3,y-3,y,x-3,y,x]))
		indices.append_array(PackedInt32Array([first+9,first+10,first+11]))

	func mesh()->ArrayMesh:
		_palm()
		_petiole()
		for i in normal.size():normal[i]=normal[i].normalized()
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=points
		arrays[Mesh.ARRAY_NORMAL]=normal
		arrays[Mesh.ARRAY_TEX_UV]=uv
		arrays[Mesh.ARRAY_INDEX]=indices
		var shape:=ArrayMesh.new()
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return shape


class Ground:
	# 只记录西枫树根与每片静止叶的贴地足迹。每帧不读回世界，也不投射飘叶阴影贴片。
	const PIXELS:=32
	const SIZE:=Vector2i(384,256)
	var corner:Vector2
	var data:=PackedByteArray()

	func _init(centre:Vector2)->void:
		corner=centre-Vector2(8.,-2.)
		data.resize(SIZE.x*SIZE.y)
		data.fill(0)

	func _stamp(where:Vector2,axis:Vector2,across:float,along:float,power:float)->void:
		var pc:=(where-corner)*PIXELS-Vector2(.5,.5)
		var radial:=Vector2.ONE*maxf(across,along)*PIXELS
		var lo:=Vector2i((pc-radial).floor()).max(Vector2i.ZERO)
		var hi:=Vector2i((pc+radial).ceil()).min(SIZE)
		var u:=axis/(across*PIXELS)
		var v:=axis.orthogonal()/(along*PIXELS)
		for y in range(lo.y,hi.y):
			for x in range(lo.x,hi.x):
				var d:=Vector2(x,y)-pc
				var a:=d.dot(u)
				var b:=d.dot(v)
				var w:=1.-a*a-b*b
				if w<=.0:continue
				var i:=x+y*SIZE.x
				data[i]=mini(255,data[i]+roundi(power*w*w))

	func imprint(pose:Transform3D)->void:
		var x:=Vector2(pose.basis.x.x,pose.basis.x.z)
		var z:=Vector2(pose.basis.z.x,pose.basis.z.z)
		var centre:=Vector2(pose.origin.x,pose.origin.z)-z*.013
		_stamp(centre,x.normalized(),x.length()*.092,z.length()*.097,173.)

	func attach(instance:MultiMeshInstance3D,surface:ShaderMaterial,tree:Vector3)->void:
		var centre:=Vector2(tree.x,tree.z)
		_stamp(centre,Vector2(.97,-.243),.896,.682,239.)
		var mask:=Image.create_from_data(SIZE.x,SIZE.y,false,Image.FORMAT_R8,data)
		mask.generate_mipmaps()
		var atlas:=ImageTexture.create_from_image(mask)
		var chart_uv:=Vector4(corner.x,corner.y,float(PIXELS)/SIZE.x,float(PIXELS)/SIZE.y)
		surface.set_shader_parameter("litter79",atlas)
		surface.set_shader_parameter("litter_rect79",chart_uv)
		surface.set_shader_parameter("maple_root79",centre)
		instance.tree_exiting.connect(clear.bind(surface,atlas),CONNECT_ONE_SHOT)

	static func clear(surface:ShaderMaterial,atlas:ImageTexture)->void:
		if surface.get_shader_parameter("litter79")==atlas:
			surface.set_shader_parameter("litter_rect79",Vector4.ZERO)
			surface.set_shader_parameter("litter79",null)


static func _material(chart)->ShaderMaterial:
	if chart.geo.materials.has(KEY):return chart.geo.materials[KEY]
	var dye:=ShaderMaterial.new()
	dye.shader=INK
	dye.set_shader_parameter("sight",chart.geo.sight)
	dye.set_shader_parameter("extent",chart.extent)
	dye.set_shader_parameter("grain",preload("res://materials/hill_grain.png"))
	# 气象系统分发暂停兼容的 air_time、风和雨。与旗帜共用同一张云影图。
	chart.geo.materials[KEY]=dye
	chart.sightlines.apply(dye)
	if chart.clouds.field:chart.clouds._link(dye)
	return dye


static func _arc(spots:PackedVector2Array,rng:RandomNumberGenerator,p:Vector2,count:int,
		a:float,b:float,radial:float,spread:float)->void:
	for i in count:
		var angle:=rng.randf_range(a,b)
		var r:=radial+spread*pow(rng.randf(),1.6)+.051*sin(5.*angle)
		spots.append(p+Vector2.from_angle(angle)*r)


static func _pocket(spots:PackedVector2Array,rng:RandomNumberGenerator,p:Vector2,count:int,
		angle:float,along:float,across:float)->void:
	for i in count:
		var drift:=Vector2(rng.randfn(.0,along),rng.randfn(.0,across))
		spots.append(p+drift.rotated(angle))


static func _scatter(rng:RandomNumberGenerator,tree:Vector2,post:Vector2)->PackedVector2Array:
	var sites:=PackedVector2Array()
	# 前三片落点分别在树梢正下、旗后和远离台阶的路边。
	sites.append_array(PackedVector2Array([tree+Vector2(.684,.861),post+Vector2(.953,-.377),tree+Vector2(1.317,1.586)]))
	_arc(sites,rng,tree,26,-.306,1.86,.381,.757)
	_arc(sites,rng,tree,15,1.94,3.42,.443,.816)
	_pocket(sites,rng,tree+Vector2(-.47,.19),27,.456,.182,.123)
	_pocket(sites,rng,tree+Vector2(.149,.545),39,-.19,.219,.112)
	_pocket(sites,rng,tree+Vector2(-.832,-.273),15,.327,.186,.079)
	# 旗座半径 .65 m 内的草丛归 Courtyard79。这里只取背风弧段。
	_arc(sites,rng,post,13,-.36,1.97,.742,.674)
	_pocket(sites,rng,post+Vector2(.754,.26),37,.931,.156,.091)
	_pocket(sites,rng,post+Vector2(-.789,-.258),17,1.34,.205,.119)
	_pocket(sites,rng,post+Vector2(-.243,.944),27,-.254,.228,.151)
	_pocket(sites,rng,post+Vector2(.254,1.923),17,.522,.206,.116)
	# 仅几片被吹过官道，压在远侧边沟。中间的石板留给行人与车马。
	_pocket(sites,rng,Vector2(2.613,6.31),6,-.917,.426,.175)
	for i in 41:
		sites.append(Vector2(rng.randf_range(-7.171,-2.446),rng.randf_range(4.731,9.213)))
	var kept:=PackedVector2Array()
	for p in sites:
		if p.distance_squared_to(post)<.709*.709 or p.distance_squared_to(tree)<.324*.324:continue
		if absf(p.x)<2.26 or (p.x>-4.36 and p.y<4.623) or (p.x>-5.13 and p.y<3.653):continue
		kept.append(p)
	return kept


static func _seat(chart,p:Vector2,rng:RandomNumberGenerator,lift:float)->Transform3D:
	# 在一片叶的实际跨度上量坡度，跨三角形接缝时取两边的平均。
	var dx:=Vector2(.052,.0)
	var dz:=Vector2(.0,.052)
	var n:=Vector3(chart.ground(p-dx)-chart.ground(p+dx),.104,chart.ground(p-dz)-chart.ground(p+dz)).normalized()
	var yaw:=rng.randf_range(.0,TAU)
	var x:=Vector3(cos(yaw),.0,sin(yaw)).slide(n).normalized()
	var k:=rng.randf_range(.598,1.146)
	var scale_by:=Vector3(rng.randf_range(.774,1.186),rng.randf_range(.466,1.917),1.)*k
	var frame:=Basis(x,n,x.cross(n)).scaled_local(scale_by)
	return Transform3D(frame,Vector3(p.x,chart.ground(p)+lift,p.y))


static func lay(house:MeshInstance3D,chart,root:Vector3)->void:
	if not chart.field.defense or chart.field.level!="skirmish":return
	if not chart.settlement.defense or house.has_node(KEY):return
	var flags=chart.settlement.defense.standards
	if not flags or not flags.anchors.has(WEST):return
	var origin:=house.global_position
	var at:=Vector2(origin.x,origin.z)
	if at.distance_squared_to(chart.field.center(flags.hall))>2.01:return
	var trunk:=house.to_global(root)
	var pole:Vector3=flags.anchors[WEST].world
	var rng:=RandomNumberGenerator.new()
	rng.seed=797153
	var sites:=_scatter(rng,Vector2(trunk.x,trunk.z)-at,Vector2(pole.x,pole.z)-at)
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.use_custom_data=true
	batch.mesh=Blade.new().mesh()
	batch.instance_count=sites.size()
	var local:=house.global_transform.affine_inverse()
	var layers:={}
	var contact:=Ground.new(at)
	var bounds:=AABB(local*trunk,Vector3.ZERO)
	for i in sites.size():
		var p:=sites[i]
		var cell:=Vector2i((p*14.).floor())
		var tier:=mini(3,int(layers.get(cell,0)))
		layers[cell]=tier+1
		var world:=_seat(chart,at+p,rng,.0011+.0059*tier)
		if i>=3:contact.imprint(world)
		var pose:=local*world
		batch.set_instance_transform(i,pose)
		bounds=bounds.expand(pose.origin)
		var tone:Color=PALETTE[rng.randi_range(0,PALETTE.size()-1)]
		batch.set_instance_color(i,tone.srgb_to_linear())
		var travel:=float(i+1)/4. if i<3 else .0
		batch.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),tier/3.,travel))
	var leaves:=MultiMeshInstance3D.new()
	leaves.name=KEY
	leaves.multimesh=batch
	leaves.material_override=_material(chart)
	leaves.layers=house.layers
	leaves.visibility_range_end=43.
	leaves.custom_aabb=bounds.grow(.32).merge(AABB(root-Vector3(3.,.2,2.),Vector3(6.,6.,5.)))
	house.add_child(leaves)
	contact.attach(leaves,chart.field.material,trunk)
