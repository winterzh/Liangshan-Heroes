extends "res://chronicle/terrain/understory.gd"
## 只在黄泥冈和野猪林的路肩生成低矮植被。和道路、战斗及采集相互独立。
const Land=preload("res://chronicle/terrain/landform.gd")
const Landscape=preload("res://scripts/landscape.gd")
const KIND:="TrailTuft"
const T=Land.T
const FADE:=62.
var coarse:=PackedInt32Array()
var bins:={}
var roots:={}
var rng:=RandomNumberGenerator.new()

func _awn()->void:
	# 向外披垂的焦黄长叶，间杂迎风弯曲的果穗。尖端和叶鞘各自收窄。
	for j in 4:
		var a:=2.39*j
		var radial:=Vector3(sin(a),.0,cos(a))
		var p:=radial*(.09+.023*j)-Vector3.UP*.06
		var h:=.327+.079*cos(4.11*j)
		var shape:=[]
		for row:Vector2 in [Vector2(0.,.012),Vector2(.55,.009),Vector2(.98,.006),
			Vector2(1.11,.031),Vector2(1.34,.002)]:
			var ring:=PackedVector3Array()
			var bend:=radial*.074+Vector3.RIGHT*.082
			var axis:=p+Vector3.UP*row.x*h+bend*row.x*row.x
			for k in 4:
				var angle:=TAU*k*.25
				ring.append(axis+Vector3(sin(angle),.0,cos(angle))*row.y)
			shape.append(ring)
		grid(shape.slice(0,3),Color("8c6b37"),CLOTH,true)
		grid(shape.slice(2),Color("ebc772") if j%2 else Color("be863a"),CLOTH,true)
		if j==1:coarse=faces.duplicate()
	var leaves:=faces.size()
	for i in 22:
		var a:=i*2.4+.41
		var k:=.5+.5*sin(i*1.57+.56)
		var base:=Vector3(sin(a),.0,cos(a))*(.063+.147*k)-Vector3.UP*.071
		var tone:=Color("7a6839").lerp(Color("d9b967"),.33+.594*k)
		if i%4==1:tone=Color("a5964d")
		_blade(base,a,.184+.179*(1.-k),.176+.169*k,.021+.02*k,tone,.101)
		if i==9:coarse.append_array(faces.slice(leaves))

func _woodland()->void:
	# 每片蕨叶沿弧形中脉翘起，再左右分出小羽片。林下保留枯叶的铜色。
	for j in 6:
		var a:=j*2.399+.5
		var f:=Vector3(sin(a),.0,cos(a))
		var right:=Vector3(f.z,.0,-f.x)
		var p:=f*.092-Vector3.UP*.063
		var h:=.267+.094*cos(a)
		var reach:=.341+.124*sin(a*3.11)
		var green:=Color("456941").lerp(Color("8f9e45"),.5+.479*cos(3.76*j))
		_blade(p,a,h,reach,.041,green,.167,true)
		for k in 3:
			var t:=.371+.229*k
			# 接在中脉的实际分段上，避免叶片悬空。
			var piece:=floorf(3.*t)
			var lift:=lerpf(sin(PI*piece/3.),sin(PI*(piece+1.)/3.),3.*t-piece)
			var along:=lerpf(pow(piece/3.,2.),pow((piece+1.)/3.,2.),3.*t-piece)
			var node:=p+f*reach*along+Vector3.UP*(h*t+lift*.167)
			for signum:float in [-1.,1.]:
				var wing:=right*signum*(.16-.026*k)
				var tip:=node+wing+f*.088+Vector3.UP*(.043-.021*k)
				var mid:=node.lerp(tip,.43)+Vector3.UP*.024
				panel(node,mid+f*.044,tip,mid-f*.04,green*(.86+.143*k),CLOTH)
		if j==3:coarse=faces.duplicate()
	for i in 6:
		var a:=i*2.37+.126
		var p:=Vector3(.211*sin(a),-.033,.221*cos(a))
		_blade(p,a,.092,.17,.027,Color("b47c49") if i%3==1 else Color("86603e"),.043,true)

func _mesh(dry:bool)->ArrayMesh:
	if dry:_awn()
	else:_woodland()
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_TEX_UV]=tags
	data[Mesh.ARRAY_INDEX]=faces
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{.018:coarse})
	return mesh

func _root(field:Land,p:Vector2,reserved:Dictionary,amount:float)->void:
	var c:=Vector2i((p*.5).floor())
	if reserved.has(c) or field.terrain(c) not in [T.GRASS,T.FOREST,T.DRYHILL]:return
	var gap:=field.sample(field.tracks,p)
	if gap<1.47 or field.normal_at(p).y<.946:return
	var nearby:=Vector2i((p*2.).floor())
	if roots.has(nearby):return
	roots[nearby]=true
	var k:=amount*lerpf(.82,1.,smoothstep(1.47,4.,gap))
	var yaw:=rng.randf()*TAU
	var basis:=Basis(Vector3.UP,yaw).scaled_local(Vector3(rng.randf_range(1.04,1.39),1.,rng.randf_range(.94,1.24))*k)
	var zone:=Vector2i((p/23.).floor())
	if not bins.has(zone):bins[zone]=[]
	bins[zone].append(Transform3D(basis,field.position(p)-Vector3.UP*.004))

func plant(field:Land,geo:Landscape,reserved:Dictionary)->void:
	var dry:=field.level=="level1"
	rng.seed=field.salt+43053
	for row in field.h:
		for col in field.w:
			var c:=Vector2i(col,row)
			if reserved.has(c) or field.terrain(c) not in [T.GRASS,T.FOREST,T.DRYHILL]:continue
			var p:=field.center(c)+Vector2(rng.randf_range(-.83,.83),rng.randf_range(-.89,.89))
			var shore:=field.sample(field.tracks,p)
			if shore<1.23 or shore>13.4:continue
			var wind:=field.noise.get_noise_2dv(p*.661)
			var bed:=field.noise.get_noise_2dv(p*1.37+Vector2(312.,-41.))
			var shade:=1.-field.sample(field.root_shade,p)
			var chance:=.31+.67*wind+.39*bed+shade*.74
			if not dry and field.terrain(c)==T.GRASS:chance-=.05
			if rng.randf()>chance:continue
			var k:=rng.randf_range(.99,1.13)
			_root(field,p,reserved,k)
			var dir:=Vector2.from_angle(.54+wind*1.8 if dry else rng.randf()*TAU)
			if rng.randf()<.78:
				_root(field,p+dir*rng.randf_range(.39,.86),reserved,k*.83)
			if wind>.01:
				_root(field,p-dir.rotated(.53)*rng.randf_range(.42,1.11),reserved,k*.69)
	if bins.is_empty():return
	var mesh:=_mesh(dry)
	var shader:=material(geo.sight,field.extent)
	shader.set_shader_parameter("fade_at",FADE)
	geo.materials[KIND]=shader
	geo.draw_stats[KIND]=roots.size()
	mesh.set_meta("distant_faces",coarse.size()/3)
	for zone:Vector2i in bins:
		var transforms:Array=bins[zone]
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=mesh
		batch.instance_count=transforms.size()
		for i in transforms.size():batch.set_instance_transform(i,transforms[i])
		var node:=MultiMeshInstance3D.new()
		node.name="%s_%d_%d"%[KIND,zone.x,zone.y]
		node.multimesh=batch
		node.material_override=shader
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end=FADE+15.
		node.lod_bias=.81
		node.extra_cull_margin=.51
		geo.add_child(node)
		geo.patches.append(node)
