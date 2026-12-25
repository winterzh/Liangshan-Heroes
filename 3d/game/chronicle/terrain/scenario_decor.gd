extends RefCounted
## 玩家场景中的景物。装饰只参与渲染、植被留白和接触阴影，行走仍服从原格子。
## 旧三元组自动择向。第四项若存在则为绕 Y 轴的度数，0 是模型原始方向。
const Scenario=preload("res://chronicle/core/levels/scenario.gd")
const Catalog=preload("res://chronicle/scenarios/scenery80.gd")
const Land=preload("res://chronicle/terrain/landform.gd")
const Joinery=preload("res://chronicle/terrain/scenario_joinery.gd")
const Plant=preload("res://chronicle/terrain/scenario_plant80.gd")
const Lanterns=preload("res://chronicle/terrain/lanterns80.gd")
const Works=preload("res://chronicle/terrain/works.gd")
const Kit=preload("res://chronicle/terrain/atelier.gd")
const Draft=preload("res://chronicle/terrain/defense_plan.gd")
const T=Land.T
const STANDARD:=Catalog.STANDARD
const SHADE:={
	"tower":2.947,"banner":.54,"tent":2.929,"boat":1.616,"bridge":3.715,
	"town_house":3.96,"scaffold":3.136,"treasure_cart":.992,"gold_mine":2.689,"palisade":1.888
}
# 本地图私有的地标库不能覆盖村寨的 Gate、Leaf、CityWall 或通用的祭坛、法场。
const LANDMARK:={
	"Sanctum":"river","Stage":"river","Yamen":"river",
	"DamingGate":"daming","DamingLeaf":"daming","DamingCityWall":"daming",
	"Cuiyun":"daming","Gaol":"daming","GaolGate":"daming","GaolWall":"daming","GaolLeaf":"daming",
	"SilkBooth":"daming","RiverBooth":"daming","LotusLamp":"daming","PearLamp":"daming",
	"CourtHome":"shops","StoreWing":"shops","SilkHouse":"shops","TeaHouse":"shops"
}
# 实际铺板的半长、半宽，排除栏杆和桅灯。
const PLANKS:={
	"Bridge":Vector2(7.045,2.985),"Jetty":Vector2(3.085,2.135),
	"Quay":Vector2(1.012,1.018),"Boardwalk":Vector2(.997,1.)
}
const AXIAL:=["Arch","DeckArch","Bridge"]
const LEAVES:={"Leaf":.489,"DamingLeaf":.4875,"GaolLeaf":.5935,"GateIron":2.082}
const RIGGING:={
	"Craft":Vector3(.0,2.895,.318),"Escort":Vector3(.0,2.59,-1.96),
	"ImperialBoat":Vector3(.0,2.54,-2.05),"Skiff":Vector3(.0,2.035,-1.04)
}
var deck_markers:Dictionary={}
var _deck_cover:Dictionary={}
var _overlays:Dictionary={}
var _sources:Dictionary={}
var _batches:Dictionary={}
var _covered:Dictionary={}
var _stamps:Dictionary={}
var _plant:=Plant.new()
var _lanterns:=Lanterns.new()
var _craft:Array=[]
var _embers:ShaderMaterial
var _clock:=-1.
var _wind:=-1.

static var SCALE:Dictionary=_scales()

static func _scales()->Dictionary:
	# 保留旧版查询入口，不再另维护一份模型缩放表。
	var result:={}
	for item:Dictionary in Catalog.records():result[item.key]=item.base
	result.make_read_only()
	return result

static func requested(chart)->bool:
	# 关卡可自行命名。只识别本作数据关卡，训练、战役、据守等照常走原美术。
	if not chart is Node or not chart.get_parent():return false
	var battle:Node=chart.get_parent().get_parent()
	return battle is SagaBattle and battle.level is Scenario

func _init(field:Land,records:Array)->void:
	if field.counts.size()>T.DOCK and field.counts[T.DOCK]==0:return
	for item:Array in records:
		if item.size()<3:continue
		var spec:=Catalog.entry(String(item[0]))
		if not spec.get("deck",false):continue
		var c:=Vector2i(item[1])
		var kind:=String(spec.mesh)
		if not PLANKS.has(kind):
			if field.terrain(c)==T.DOCK:deck_markers[c]=true
			continue
		var k:=float(item[2])/STANDARD*float(SCALE[spec.key])
		var yaw:=_deck_yaw(field,c,kind)
		if item.size()>3 and (item[3] is float or item[3] is int) and float(item[3])>=.0:
			yaw=deg_to_rad(float(item[3]))
		if _mark_deck(field,c,PLANKS[kind]*k,yaw):
			if not _overlays.has(kind):_overlays[kind]={}
			_overlays[kind][Vector4(c.x,c.y,k,yaw)]=true

func _mark_deck(field:Land,c:Vector2i,half:Vector2,yaw:float)->bool:
	# 仅在新木板盖住整格时省略自动栈道。斜交的格子保留底板，避免水面漏缝。
	var axis:=Vector2.RIGHT.rotated(-yaw)
	var side:=axis.orthogonal()
	var bounds:=axis.abs()*half.x+side.abs()*half.y
	var radius:=Vector2i(((bounds+Vector2.ONE)*.5).floor())
	var corner:=absf(axis.x)+absf(axis.y)
	var partial:=false
	for y in range(maxi(-radius.y,-c.y),mini(radius.y+1,field.h-c.y)):
		for x in range(maxi(-radius.x,-c.x),mini(radius.x+1,field.w-c.x)):
			var tile:=c+Vector2i(x,y)
			if field.terrain(tile)!=T.DOCK:continue
			var delta:=Vector2(x*2.,y*2.)
			var d:=Vector2(absf(axis.dot(delta)),absf(side.dot(delta)))
			# 纵横相邻的两块 2m 板之间有约 1cm 的木边压缝，不应拆散旁边整座自动桥。
			if d.x>half.x+corner-.016 or d.y>half.y+corner-.016:continue
			deck_markers[tile]=true
			if d.x+corner<=half.x+.016 and d.y+corner<=half.y+.016:
				_deck_cover[tile]=true
			else:
				partial=true
	return partial

func covers_deck(c:Vector2i)->bool:
	return _deck_cover.has(c)

func deck_in(area:Rect2i)->bool:
	if deck_markers.is_empty():return false
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			if deck_markers.has(Vector2i(x,y)):return true
	return false

func _axis_score(field:Land,cell:Vector2i,step:Vector2i)->int:
	var score:=0
	var crossing:=field.terrain(cell)==T.DOCK
	for signum in [-1,1]:
		for distance in range(1,6):
			var tile:=field.terrain(cell+step*distance*signum)
			if tile<0:break
			if tile==T.DOCK:
				score+=8
			elif tile in [T.ROAD,T.PLAZA]:
				score+=10-distance
				break
			elif tile!=T.WATER:
				score+=6-distance
				break
			elif crossing:break
	return score

func _deck_yaw(field:Land,cell:Vector2i,kind:String)->float:
	if kind not in AXIAL:return .0
	var across:=_axis_score(field,cell,Vector2i.RIGHT)
	var along:=_axis_score(field,cell,Vector2i.DOWN)
	return PI*.5 if along>across else .0

func _bridge_height(field:Land,c:Vector2i,yaw:float,k:float,kind:String)->float:
	match field.terrain(c):
		T.DOCK,T.WATER:return Land.BOARD
	# 放在泥滩边界时只采中心会使远侧栏杆埋进草坡。沿桥的两缘取可见的最低承台。
	var center:=field.center(c)
	var base:=field.ground(center)
	var support:=base
	var axis:=Vector2.RIGHT.rotated(-yaw)
	var half:Vector2=PLANKS.get(kind,Vector2(Joinery.HALF,Joinery.POST))
	for i in range(-4,5):
		var u:=float(i)*.25
		for side:float in [-1.,1.]:
			var p:=center+(axis*u*half.x+axis.orthogonal()*side*half.y)*k
			var rise:=Joinery.RISE*(1.-u*u)*k if kind=="Arch" else .0
			support=maxf(support,field.ground(p)-rise)
	return minf(support,base+.654*k)

func _landmark(kind:String)->Mesh:
	var library:String=LANDMARK[kind]
	if not _sources.has(library):
		var scene:=load("res://models/landmarks/%s.glb"%library) as PackedScene
		var root:=scene.instantiate()
		var found:Dictionary={}
		for piece:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
			found[String(piece.name)]=piece.mesh
		root.free()
		_sources[library]=found
	return _sources[library][kind.trim_prefix("Daming")]

func _lamp_stand()->ArrayMesh:
	# 灯笼原点在吊钩。独立摆放时也要有石座、立柱、挑梁和斜撑。
	var kit:=Kit.new()
	var foot:=Vector3(-.554,.0,.0)
	kit.turn(foot,[[-.257,.186],[.096,.186],[.142,.153],[.234,.112]],Color("80776b"),Kit.STONE,8)
	kit.turn(foot,[[.172,.091],[2.344,.067],[2.389,.035]],Kit.TEA,Kit.WOOD,10)
	kit.block(Vector3(-.261,2.243,.0),Vector3(.954,.097,.107),Kit.ELM)
	kit.beam(foot+Vector3.UP*1.894,Vector3(-.203,2.244,.0),.061,.055,Kit.ASH)
	kit.turn(Vector3.ZERO,[[2.055,.019],[2.214,.019]],Kit.DARK,Kit.METAL,6)
	return kit.finish()

func _mesh(host,kind:String)->Mesh:
	if LANDMARK.has(kind):return _landmark(kind)
	if kind=="Altar":
		if not _sources.has(kind):_sources[kind]=Works.new().temple()
		return _sources[kind]
	if not host.geo.library.has(kind):
		match kind:
			"Dais":host.geo.library[kind]=Joinery.new().dais()
			"PackedCart":host.geo.library[kind]=Joinery.new().cart()
			"Arch":host.geo.library[kind]=Joinery.new().bridge(false)
			"DeckArch":host.geo.library[kind]=Joinery.new().bridge(true)
			"Cradle":host.geo.library[kind]=Joinery.new().cradle()
			"LanternStand":host.geo.library[kind]=_lamp_stand()
			_:return host._shape(kind)
	return host.geo.library[kind]

static func _pose(p:Vector3,yaw:float,k:float)->Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*k),p)

func _queue(kind:String,pose:Transform3D,skin:ShaderMaterial,role:="",variant:="",motion:Array=[])->void:
	# 保持同一兵营的三种职能、不同染色和干湿船体分批，防止近景构件或帆布串用。
	var width:=8. if not role.is_empty() or kind in ["Tower","House","Gate","DamingGate","Hall"] else 20.
	var zone:=Vector2i(floori(pose.origin.x/width),floori(pose.origin.z/width))
	var suffix:String=variant if role.is_empty() else variant+"_"+role
	var group:="%s%s_%d_%d"%[kind,suffix,zone.x,zone.y]
	if not _batches.has(group):_batches[group]=[kind,skin,[],[],role]
	var row:Array=_batches[group]
	row[2].append(pose)
	if not motion.is_empty():row[3].append(motion)

func _shade(c:Vector2i,r:float)->void:
	_covered[c]=maxf(_covered.get(c,.0),minf(8.,r))

func _mast(host,base:Transform3D,dye:int,tip:=3.29,twist:=.0)->void:
	_queue("Standard",base,host.wood)
	_queue("Pennant",base*_pose(Vector3.UP*tip,twist,1.),host.cloth[dye],"",str(dye))

func _ship(host,kind:String,root:Transform3D,water:bool,phase:float)->void:
	var variant:="Water" if water else "Dry"
	if not water:
		_queue("Cradle",root,host.wood)
		root=root.translated_local(Vector3.UP*.462)
	var motion:=[root,Transform3D.IDENTITY,phase] if water else []
	_queue(kind,root,host.hull,"",variant,motion)
	if not RIGGING.has(kind):return
	var dye:=2 if kind=="Skiff" else 0
	var socket:=_pose(RIGGING[kind],.0,.669 if kind=="Skiff" else .829)
	var attached:=[root,socket,phase] if water else []
	_queue("Pennant",root*socket,host.cloth[dye],"",variant+str(dye),attached)

func _gate(host,key:String,kind:String,root:Transform3D)->void:
	# 门扇原点在铰链。左右扇分别使用正向、背向本地坐标，与战役门洞同宽。
	var stockade:=key=="stockade_gate"
	var jail:=kind=="GaolGate"
	var leaf:="GateIron" if stockade else ("GaolLeaf" if jail else ("DamingLeaf" if kind=="DamingGate" else "Leaf"))
	var hinge:=1.194 if jail else 4.174
	var stretch:=Vector3.ONE if stockade or jail else Vector3(4.277,1.282,1.913)
	if stockade:_queue("GateSeat",root,host.wood)
	for side:float in [-1.,1.]:
		var basis:=Basis(Vector3.UP,PI if side>0. else .0).scaled_local(stretch)
		_queue(leaf,root*Transform3D(basis,Vector3.RIGHT*(side*hinge)),host.wood)

func _annexes(host,role:String,root:Transform3D)->void:
	# 采用同一套驻守战插槽。军鼓、绞盘、雷冠和码头都随所属建筑一起旋转、缩放。
	if role=="shipyard":
		var dock:=Transform3D(Basis.IDENTITY.scaled(Vector3(.893,.846,.884)),Vector3(.0,-.068,4.741))
		_queue("Jetty",root*dock,host.wood)
		return
	for attachment:Array in Draft.PARTS.get(role,[]):
		var piece:String=attachment[0]
		var offset:Vector3=attachment[1]
		var local:=_pose(offset,float(attachment[3]),float(attachment[2]))
		if piece=="RigWheel":
			local.basis=local.basis*Basis(Vector3.BACK,.083 if offset.x<0. else -.135)
		elif piece=="Cartouche":
			var words:="箭\n楼" if role=="arrow_tower" else "霹\n雳"
			_sign(host,root*local,words,Vector3.BACK*.042,.241)
		_queue(piece,root*local,host.wood)
	if Draft.MASTS.has(role):
		var mark:Array=Draft.MASTS[role]
		_mast(host,root*_pose(mark[0],.0,float(mark[2])),int(mark[1]))

func _sign(host,root:Transform3D,text:String,at:Vector3,height:float,turn:=.0,ink:=Color("ead6a2"))->void:
	var angle:=atan2(root.basis.z.x,root.basis.z.z)
	host._inscribe(host,text,root*at,height*root.basis.y.length(),ink,angle+turn)

func _label(host,key:String,kind:String,root:Transform3D,role:String)->void:
	# 身份题字沿用实物牌匾插槽。由聚落统一处理远距隐藏与战争迷雾。
	match kind:
		"Hall":_sign(host,root,"忠 义 堂",Vector3(.0,3.232,3.526),.439)
		"Cuiyun":_sign(host,root,"翠 云 楼",Vector3(.0,2.683,2.734),.409)
		"Tavern":
			_sign(host,root,"客 舍",Vector3(.0,2.729,2.342),.329)
			_sign(host,root,"酒",Vector3(3.007,2.89,2.272),.503,.0,Color("622f24"))
		"Yamen":_sign(host,root,"江 州",Vector3(.0,2.788,2.219),.373)
		"SilkHouse","TeaHouse":
			_sign(host,root,"绸" if kind=="SilkHouse" else "茶",Vector3(1.646,2.321,2.789),.304)
		"Sanctum":_sign(host,root,"白龙庙",Vector3(.0,2.222,1.168),.256)
		"Altar","SpiritTable":_sign(host,root,"五雷坛" if kind=="Altar" else "五雷法坛",Vector3(.0,2.222,1.099),.239)
		"Stage":_sign(host,root,"江州府",Vector3(.0,2.737,-1.479),.274)
		"Barracks":
			var title:="造船营" if role=="shipyard" else ("器械营" if role=="siege_workshop" else "军 营")
			_sign(host,root,title,Vector3(.0,2.374,3.099),.31)
		"Gate","DamingGate","GaolGate":
			var title:="寨 门" if key=="stockade_gate" else ("大名府" if kind=="DamingGate" else "城 门")
			for side:float in [-1.,1.]:
				var angle:=.0 if side>0. else PI
				if kind=="GaolGate":_sign(host,root,"牢 城",Vector3(.0,2.477,1.003*side),.299,angle)
				else:_sign(host,root,title,Vector3(.0,2.761,1.299*side),.45,angle)
		"Granary","Stockyard":
			_sign(host,root,"粮",Vector3(-.89,1.154,.59),.229,.0,Color("493425"))
			_sign(host,root,"草",Vector3(.89,1.154,.681),.229,.0,Color("493425"))
		"Shop","FineShop","Barter","Festival":
			var glyph:="灯" if kind=="Festival" else ("易" if kind=="Barter" else "市")
			_sign(host,root,glyph,Vector3(.0,2.154,1.067),.247)
		"SilkBooth","RiverBooth":_sign(host,root,"绸" if kind=="SilkBooth" else "鱼",Vector3(.0,2.366,1.259),.259)

func _compound(host,key:String,kind:String,role:String,root:Transform3D)->void:
	# 独立的单扇门按中点放置。门洞组合仍用原本的铰链原点。
	if LEAVES.has(kind):root=root.translated_local(Vector3.LEFT*float(LEAVES[kind]))
	match kind:
		"Gate","DamingGate","GaolGate":_gate(host,key,kind,root)
		"Barracks","Tower":
			if not role.is_empty():_annexes(host,role,root)
		"Pavilion":
			if key=="pavilion":_mast(host,root*_pose(Vector3(-.354,.0,1.682),.0,1.368),1)
		"StonePad":root=root.translated_local(Vector3.UP*.714)
		"RigWheel":root=root.translated_local(Vector3.UP*Joinery.Goods.WHEEL)
		"Wheelwright":root=root.translated_local(Vector3.FORWARD*3.502)
		"LotusLamp","PearLamp":
			_queue("LanternStand",root,host.wood)
			root=root.translated_local(Vector3.UP*2.068)
		# 货担、线轴和吊钟的锚点分别在仓库、摊案和祭坛内部，不能只画悬空的附件。
		"Stockyard":_queue("Granary",root,host.wood)
		"Barter":_queue("FineShop",root,host.wood)
		"SpiritTable":_queue("Altar",root,host.wood)
	_queue(kind,root,host.wood,role)
	_label(host,key,kind,root,role)

func _letter(host,key:String,root:Transform3D,words:String)->void:
	# The placard has one painted face. The standing post has two recesses.
	if key=="placard":
		_sign(host,root,words,Vector3(0,1.316,.183),minf(.341,1.55/words.length()))
	elif key=="notice_post":
		var rows:=PackedStringArray()
		for glyph in words:rows.append(glyph)
		var size:=minf(.273,.801/words.length())
		for side:float in [-1.,1.]:
			_sign(host,root,"\n".join(rows),Vector3(.0,1.271,.113*side),size,.0 if side>0. else PI,Color("ebce97"))

func place(host,key:String,c:Vector2i,p:Vector3,raw:float,angle:=-1.,caption:="")->bool:
	var spec:=Catalog.entry(key)
	if spec.is_empty():return false
	var field:Land=host.land
	var kind:=String(spec.mesh)
	if spec.north and kind in ["Gate","CityWall","Leaf"]:kind="Daming"+kind
	var water:=field.terrain(c)==T.WATER
	if water:p.y=.0
	var jitter:=float(posmod(c.x*587+c.y*913,1009))/1009.
	var yaw:=deg_to_rad(angle)
	var boat:=kind=="Ferry" or RIGGING.has(kind)
	if angle<.0:
		if spec.natural:yaw=TAU*jitter
		elif spec.deck:yaw=_deck_yaw(field,c,kind)
		elif boat:yaw=.986+.869*jitter
		elif kind=="Standard":yaw=.0
		else:yaw=host._face(c)
	# 保留记录供选中与撤销。不同转角及尺寸的同格景物都是有效的独立构图。
	if not _stamps.has(key):_stamps[key]={}
	var stamp:=Vector4(c.x,c.y,raw,yaw)
	if _stamps[key].has(stamp):return true
	_stamps[key][stamp]=true
	var scale_factor:=raw/STANDARD
	if spec.natural:
		var radius:float=_plant.place(host,key,c,p,scale_factor,yaw,jitter)
		if radius<.0:return false
		_shade(c,radius)
		return true
	var k:=scale_factor*float(SCALE[key])
	if key in ["stall_keeper","town_pair","spectators"]:
		host.street_groups.append([key,_pose(p,yaw,k)])
		_shade(c,.0)
		return true
	var size:Vector2=spec["size"]
	var shade:=float(SHADE[key])*k if SHADE.has(key) else size.length()*scale_factor
	_shade(c,shade)
	if spec.deck:
		if key=="bridge":kind="DeckArch" if field.terrain(c)==T.DOCK else "Arch"
		p.y=_bridge_height(field,c,yaw,k,kind)
		# 自动底板与斜交的木板边格均会保留。略抬木面，避免两层木纹深度冲突。
		if _overlays.has(kind) and _overlays[kind].has(Vector4(c.x,c.y,k,yaw)):
			p.y+=.021
	var pose:=_pose(p,yaw,k)
	if boat:
		_ship(host,kind,pose,water,TAU*jitter)
	elif key=="banner":
		_mast(host,pose,0 if c.x>field.w/2 else 2,3.28,-.26)
	else:
		_compound(host,key,kind,String(spec.role),pose)
		if not caption.is_empty() and key in ["placard","notice_post"]:_letter(host,key,pose,caption)
	return true

func deck_lamps(deck:MeshInstance3D,kind:="")->void:
	# 自动拼出的栈桥以独立节点呈现，名称可能被 Godot 自动去重。
	if kind.is_empty():
		var host=deck.get_parent()
		kind="Jetty" if deck.mesh==host.geo.library.get("Jetty") else "Bridge"
	_lanterns.collect(kind,[deck.transform])

func _braziers(host,kind:String,poses:Array)->void:
	# Vent openings match the two meshes. Volumes sit in the iron cups and
	# follow a shared wind direction. Do not add a new light to each torch.
	var torch:=kind=="Torch"
	var fire_height:=1.639 if torch else .957
	var size:=.853 if torch else 1.364
	if not _embers:
		_embers=ShaderMaterial.new()
		_embers.shader=preload("res://effects/wind/cresset.gdshader")
		_embers.set_shader_parameter(&"eddy",preload("res://effects/wind/wind_field.png"))
		_embers.set_shader_parameter(&"street_fire",true)
		_embers.set_shader_parameter(&"visible_ground",host.geo.sight)
		_embers.set_shader_parameter(&"map_extent",host.land.extent)
		_embers.set_shader_parameter(&"sight",.0)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	var chamber:=BoxMesh.new()
	chamber.size=Vector3(.64,1.12,.64)
	mm.mesh=chamber
	mm.instance_count=poses.size()
	var margin:=1.6
	for i in poses.size():
		var base:Transform3D=poses[i]
		var at:=base*(Vector3.UP*fire_height)
		var k:=base.basis.y.length()*size
		var phase:=fposmod(1.736*at.x+.277*at.z,1.)
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*k),at))
		mm.set_instance_custom_data(i,Color(phase,0,0,1))
		margin=maxf(margin,1.31*k)
	var stream:=MultiMeshInstance3D.new()
	stream.name="Fire_"+kind
	stream.multimesh=mm
	stream.material_override=_embers
	stream.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stream.extra_cull_margin=margin
	stream.layers=2
	host.add_child(stream)

func illuminate(host,time:float,eye:Vector3,focus:Vector3,night:float,storm:float,wind:float)->void:
	_lanterns.sync(host,time,eye,focus,night,storm)
	if _embers:
		_embers.set_shader_parameter(&"seconds",time)
		_embers.set_shader_parameter(&"wind",clampf(wind,.0,1.))
		_embers.set_shader_parameter(&"quality",host.get_parent().quality)
		_embers.set_shader_parameter(&"sight",smoothstep(.077,.57,night+storm*.27)*(1.-storm*.247))

func bake(host,gate=null)->void:
	await _plant.bake(host,gate)
	for c:Vector2i in _covered:
		var reach:float=_covered[c]
		host._reserve(c,maxi(0,ceili((reach-1.)*.5)))
		if reach>0. and host.land.terrain(c)!=T.WATER:
			host.land.shadow(host.land.center(c),reach,.394)
	var slice_us:=Time.get_ticks_usec()
	for group:String in _batches:
		if gate and Time.get_ticks_usec()-slice_us>=28500:
			await gate.checkpoint(57,"铺设村镇与渡口")
			slice_us=Time.get_ticks_usec()
		var row:Array=_batches[group]
		var kind:String=row[0]
		var poses:Array=row[2]
		var role:String=row[4]
		var mesh:=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.mesh=_mesh(host,kind)
		_lanterns.collect(kind,poses)
		if kind in ["Torch","WatchFire"]:_braziers(host,kind,poses)
		mesh.instance_count=poses.size()
		for i in poses.size():mesh.set_instance_transform(i,poses[i])
		var node:=MultiMeshInstance3D.new()
		node.name="Scenery_"+group
		if Engine.get_main_loop().has_meta(&"bake_valley80") and row[3].is_empty():
			node.set_meta(&"bake_poses80",poses)
		node.set_meta(&"scenery_mesh",kind)
		node.set_meta(&"scenery_role",role)
		node.multimesh=mesh
		node.material_override=row[1]
		node.lod_bias=.706
		if kind=="Pennant":
			node.extra_cull_margin=1.32
			if group.begins_with("PennantWater") or group.begins_with("PennantDry"):
				node.set_instance_shader_parameter("ship91",1.)
		if not row[3].is_empty():node.extra_cull_margin=2.52
		host.add_child(node)
		# 与现有祭坛 API 保持一致，近景根据宿主的资源路径区分白龙庙和法坛。
		var mounted: Array[MultiMesh]=host.geo.joinery.batch(node,"Sanctum" if kind=="Altar" else kind,poses,role)
		if not row[3].is_empty():
			assert(row[3].size()==poses.size())
			_craft.append([mesh,row[3],mounted])
	_batches.clear()
	_stamps.clear()
	_covered.clear()
	_sources.clear()
	_deck_cover.clear()
	_overlays.clear()
	deck_markers.clear()

func sway(time:float,wind:float)->void:
	if _craft.is_empty() or (time==_clock and wind==_wind):return
	_clock=time
	_wind=wind
	for row:Array in _craft:
		var mesh:MultiMesh=row[0]
		var sockets:Array=row[1]
		for i in sockets.size():
			var anchor:Array=sockets[i]
			var pose:Transform3D=anchor[0]
			var phase:float=anchor[2]
			pose.origin.y+=(.021+wind*.068)*sin(time*1.771+phase)*minf(1.,pose.basis.x.length())
			pose.basis=pose.basis*Basis(Vector3.BACK,(.011+.046*wind)*sin(time*1.641+phase))
			var local:Transform3D=anchor[1]
			var transform:=pose*local
			mesh.set_instance_transform(i,transform)
			for detail:MultiMesh in row[2]:detail.set_instance_transform(i,transform)
