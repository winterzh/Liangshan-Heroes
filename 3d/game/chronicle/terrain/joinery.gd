extends RefCounted
## 近景木石构件与主体共用原点、材质、雾和遮挡。主体保留全部中远景与阴影。
const LIBRARY := "res://models/village_detail.glb"
const LIMIT := {
	"Hall":Vector2(15,25), "Gate":Vector2(14,23), "DamingGate":Vector2(14,23),
	"House":Vector2(10,17), "Tavern":Vector2(12,20), "Barracks":Vector2(12,20),
	"Tower":Vector2(11,18), "Wall":Vector2(9,16), "CityWall":Vector2(10,17),
	"GaolGate":Vector2(10,18), "GaolWall":Vector2(9,16)
}
# 三路战局的起始镜头离指挥点 46 米。保留决定屋面明暗的实瓦和斗拱，
# 镂花、铜件和瓦上积尘仍按原近景距离绘制，不让整片营寨都承担特写成本。
const COMMAND_ROOF := {
	"Hall":Vector2(64.,72.), "Barracks":Vector2(57.,66.),
	"House":Vector2(54.,62.), "Tower":Vector2(50.,58.)
}
const Craft=preload("res://chronicle/terrain/craft80.gd")
var craft:=Craft.new()
var _meshes := {}
var _mounted := {}
var _level := 1
var northern := false
var command_roofs := false
var _showroom := false
var _altar:Mesh
var _working_gate:=false

func showroom(cache:Dictionary,level:int) -> void:
	# 图鉴每次翻页都会新建展台，重用与主体同寿命的网格。镜头后退也保留细节。
	_showroom = true
	if not cache.has("_craft80"):cache["_craft80"]={}
	craft.cache=cache["_craft80"]
	_level = level
	if cache.has("NearHall"):
		for key:String in LIMIT: _meshes[key] = cache["Near"+key]
	else:
		setup()
		for key:String in LIMIT: cache["Near"+key] = _meshes[key]

func setup() -> void:
	if not _meshes.is_empty(): return
	var group := (load(LIBRARY) as PackedScene).instantiate()
	for model:MeshInstance3D in group.find_children("*","MeshInstance3D",true,false):
		var key := String(model.name).trim_prefix("Near")
		if LIMIT.has(key): _meshes[key] = model.mesh
	group.free()
	assert(_meshes.size()==LIMIT.size(), "Incomplete village close-ups")

func defense_gate(library:Dictionary)->void:
	if _working_gate:return
	setup()
	# 只换本战场的门楼和云纹托木。正反门匾、静态灯光和转轴必须取同一份烘焙。
	var group:Node=(load("res://models/gate84.glb") as PackedScene).instantiate()
	library["Gate"]=(group.get_node("Gate") as MeshInstance3D).mesh
	_meshes["Gate"]=(group.get_node("NearGate") as MeshInstance3D).mesh
	group.free()
	_working_gate=true

func _apply(item:GeometryInstance3D,kind:String) -> void:
	# 低档不参与剔除后的提交。主体遮挡恢复时会重置子节点 visible，不能靠 hide() 禁用。
	var parent := item.get_parent() as GeometryInstance3D
	var mask:=parent.layers if _level>0 else 0
	if mask!=item.layers:
		# 4.6.3 的灯光解除关联时仍按旧层匹配，先把可见构件从索引中取下。
		var submit:=item.is_inside_tree() and item.is_visible_in_tree()
		if submit:item.hide()
		item.layers=mask
		if submit:item.show()
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.lod_bias = .91 if _level==2 else .52
	var age:=kind.begins_with("Age")
	var reach:Vector2 = Craft.reach(kind.trim_prefix("Age")) if age else LIMIT.get(kind,Vector2(10,17))
	if command_roofs and _level>0 and kind in COMMAND_ROOF and item is MeshInstance3D and item.mesh==_meshes[kind]:
		reach=COMMAND_ROOF[kind]
	item.visibility_range_end = 0.0 if _showroom else (reach.y if _level==2 else reach.x)
	item.visibility_range_end_margin = 0.0 if _showroom else 1.25
	# 场景笔刷和墙段可以跨多格。引擎按整批中心剔除，用距离余量保护近侧，
	# 在着色器中再逐栋退去瓦口和小件，避免旋转时一整排同时跳变。
	var end:float=-1. if _showroom else item.visibility_range_end-item.visibility_range_end_margin
	var anchor:=Vector3.ZERO
	if item is MultiMeshInstance3D:
		anchor=item.multimesh.mesh.get_aabb().get_center()
		if not _showroom:item.visibility_range_end+=float(item.get_meta("reach_margin80",0.))
	else:
		anchor=item.get_aabb().get_center()
	item.set_instance_shader_parameter(&"joinery_range",Vector4(anchor.x,anchor.y,anchor.z,end))

func set_quality(level:int) -> void:
	if _level==level:return
	_level = level
	for item:GeometryInstance3D in _mounted:
		_apply(item,_mounted[item])

func _remove(item:GeometryInstance3D) -> void:
	_mounted.erase(item)

func _mount(parent:GeometryInstance3D,item:GeometryInstance3D,kind:String) -> void:
	item.name = kind if kind.begins_with("Age") else "Near"+kind
	item.material_override = parent.material_override
	item.layers=parent.layers if _level>0 else 0
	parent.add_child(item)
	_apply(item,kind)
	_mounted[item] = kind
	item.tree_exiting.connect(_remove.bind(item),CONNECT_ONE_SHOT)

func _tint(host:GeometryInstance3D,key:String,near:GeometryInstance3D=null)->void:
	if not craft.paths.has(key):return
	var tone:=craft.finish_for(key)
	host.set_instance_shader_parameter(Craft.TINT,tone)
	if near:near.set_instance_shader_parameter(Craft.TINT,tone)

func attach(node:MeshInstance3D,kind:String,role:="",extras:Array=[]) -> MeshInstance3D:
	var key:=craft.key_for(kind,node.mesh,northern)
	if northern and kind=="Gate":kind="DamingGate"
	var mesh:Mesh=_meshes.get(kind)
	if key=="Altar":
		if not _altar:_altar=preload("res://chronicle/terrain/altar_detail.gd").new().make()
		mesh=_altar
	var near:MeshInstance3D
	if mesh:
		near=MeshInstance3D.new()
		near.mesh=mesh
		_mount(node,near,kind)
	# 牌匾、屋顶、门扇在演武、图鉴与实际关卡中用同一份细部和受损材质。
	if kind=="Hall" and near:
		node.set_instance_shader_parameter(&"hall_age79",1.)
		near.set_instance_shader_parameter(&"hall_age79",1.)
		var ornaments:Array[MeshInstance3D]=[]
		preload("res://chronicle/terrain/hall79.gd").mount(near,self,ornaments)
		extras.append_array(ornaments)
		return near
	if not craft.paths.has(key):return near
	_tint(node,key,near)
	var pieces:=craft.pieces(key,role)
	for label:String in pieces:
		var layer:=MeshInstance3D.new()
		layer.mesh=pieces[label]
		layer.set_instance_shader_parameter(Craft.TINT,-craft.finish_for(key))
		_mount(node,layer,"Age"+label)
		extras.append(layer)
	return near

func _layer(node:MultiMeshInstance3D,shape:Mesh,kind:String,transforms:Array)->MultiMeshInstance3D:
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=shape
	multi.instance_count=transforms.size()
	var bounds:=shape.get_aabb()
	var span: AABB=transforms[0]*bounds
	for i in transforms.size():
		var tf:Transform3D=transforms[i]
		multi.set_instance_transform(i,tf)
		span=span.merge(tf*bounds)
	var item:=MultiMeshInstance3D.new()
	item.multimesh=multi
	item.extra_cull_margin=node.extra_cull_margin
	var drift:=.0
	for tf:Transform3D in transforms:
		drift=maxf(drift,(tf*bounds.get_center()).distance_to(span.get_center()))
	item.set_meta("reach_margin80",drift+1.25)
	_mount(node,item,kind)
	return item

func batch(node:MultiMeshInstance3D,kind:String,transforms:Array,role:="")->Array[MultiMesh]:
	var links:Array[MultiMesh]=[]
	if transforms.is_empty():return links
	var key:=craft.key_for(kind,node.multimesh.mesh,northern)
	if northern and kind=="Gate":kind="DamingGate"
	var shape:Mesh=_meshes.get(kind)
	if key=="Altar":
		if not _altar:_altar=preload("res://chronicle/terrain/altar_detail.gd").new().make()
		shape=_altar
	var near:MultiMeshInstance3D
	if shape:
		near=_layer(node,shape,kind,transforms)
		links.append(near.multimesh)
	if kind=="Hall" and near:
		var patina:=_layer(node,preload("res://chronicle/terrain/hall79.gd").mesh_for_hall(),"Hall",transforms)
		patina.name="HallPatina"
		for piece in [node,near,patina]:piece.set_instance_shader_parameter(&"hall_age79",1.)
		links.append(patina.multimesh)
	elif craft.paths.has(key):
		_tint(node,key,near)
		var pieces:=craft.pieces(key,role)
		for label:String in pieces:
			var trim:=_layer(node,pieces[label],"Age"+label,transforms)
			trim.set_instance_shader_parameter(Craft.TINT,-craft.finish_for(key))
			links.append(trim.multimesh)
	if not links.is_empty():node.multimesh.set_meta(Craft.LINK,links)
	return links
