extends RefCounted
## 玩家地图的指定地物。只产出渲染实例，不注册资源、占地、寻路或采伐对象。
## 树种按图纸指定，林地自生树仍由原地图的种子和气候选择。
const Scenery=preload("res://chronicle/scenarios/scenery80.gd")
const Land=preload("res://chronicle/terrain/landform.gd")
const Landscape=preload("res://scripts/landscape.gd")
const Floor=preload("res://chronicle/terrain/understory.gd")
const Kit=preload("res://chronicle/terrain/atelier.gd")
const Banks=preload("res://chronicle/terrain/banks.gd")
const Thicket=preload("res://chronicle/terrain/thicket79.gd")
const Plots=preload("res://chronicle/terrain/plots.gd")
const Harvest=preload("res://chronicle/terrain/harvest80.gd")
const T=Land.T
# 变体沿用同一组风动、树皮和透光参数。缺少配对网格时回到该组的原始树。
const FAMILY:={
	"WindPine":"Pine","OldPine":"PineInk","ShoreWillow":"Willow",
	"FieldElm":"Maple","BlushMaple":"Maple","CourtMaple":"Maple"
}
const CROWNS:={
	"Pine":1.78,"PineInk":2.267,"Maple":2.17,"MapleInk":2.28,
	"Willow":2.21,"WillowInk":2.31,"Bamboo":1.31,"CourtMaple":2.91
}
const LOW:={"Sedge":.33,"Bulrush":.53,"BankSedge":.31,"Grass":.31,
	"Orchard":.36,"Releaf":.29,"Millet":1.03,"Lotus":.737,"Reeds":.59}
const LIFT:={"Lotus":.006,"Reeds":-.055,"Releaf":.008,"Sedge":-.018,"Bulrush":-.022,
	"Orchard":-.006,"Millet":-.031,"Grass":-.026,"BankSedge":.0}
const UNDER_RADIUS:=[.58,.52,.34,.27,.24,.593]
const UNDER_BACKUP:=["Orchard","Sedge","Grass","Releaf","Grass","Releaf"]
var _groups:Dictionary={}
var _sources:Dictionary={}
var _under:Thicket
var _supports:Dictionary={}

func place(host,key:String,c:Vector2i,p:Vector3,k:float,yaw:float,jitter:float)->float:
	var record:Dictionary=Scenery.entry(key)
	if not record.get("natural",false):return -1.
	var kind:String=record["mesh"]
	var land:Land=host.land
	var geo:Landscape=host.geo
	var tile:=land.terrain(c)
	var level_surface:=tile==T.WATER or tile==T.DOCK
	if tile==T.WATER:p.y=.0
	elif tile==T.DOCK:p.y=Land.BOARD
	# 老图的松与石群保留原始尺寸、落点与伴石。新增单件不继承缩放。
	k*=float(record["base"])
	if key=="rocks":
		geo.place("Crag",p-Vector3.UP*.117*k,k,yaw)
		for j in 3:
			var a:=yaw+j*2.135
			var q:=p+Vector3(sin(a),.0,cos(a))*k*(1.087+.136*sin(4.513*j))
			q.y=maxf(.0,land.ground(Vector2(q.x,q.z)))-.063*k
			geo.place("Stone",q,k*(.641+.211*cos(a)),a)
		return 1.585*k
	if key=="cliff" or key=="gravel":
		return _outcrop(land,geo,p,yaw,k,key=="cliff")
	if kind=="Stone" or kind=="Crag":
		var large:=kind=="Crag"
		geo.place(kind,p-Vector3.UP*(.117 if large else .063)*k,k,yaw)
		return (1.575 if large else .756)*k
	var family:String=FAMILY.get(kind,kind)
	if CROWNS.has(family):
		p.y-=(.046 if kind=="CourtMaple" else .096)*k
		_queue(geo,kind,p,k,yaw,7.75)
		return float(CROWNS.get(kind,CROWNS[family]))*k
	var index:=Thicket.KINDS.find(kind)
	if index>=0:
		if ResourceLoader.exists(Thicket.LIBRARY):
			_underplant(land,index,p,k,yaw,jitter,level_surface)
			return float(UNDER_RADIUS[index])*k
		kind=UNDER_BACKUP[index]
	if not LOW.has(kind):return -1.
	p.y+=float(LIFT[kind])*k
	# 草甸与莲、苇走地形原有的分块、风和远近材质。驻守战以外的蒲草等
	# 没有自动的林下层，在此按相同的植株着色器单独合批，避免套用木料。
	if geo.canopy.meadow.edges.has(kind):
		if level_surface:
			_queue(geo,kind,p,k,yaw,13.)
		else:
			geo.library[kind]=geo.canopy.meadow.edges[kind]
			geo.place(kind,p,k,yaw)
	elif kind in ["Lotus","Reeds","Grass"]:
		geo.place(kind,p,k,yaw)
	else:
		_queue(geo,kind,p,k,yaw,13.)
	return float(LOW[kind])*k

func _outcrop(land:Land,geo:Landscape,p:Vector3,yaw:float,k:float,cliff:bool)->float:
	# 横向拼接三片不同厚度和倾角的岩床。每片都单独采样真实地面，
	# 避免斜坡下端露出石底。朝向只取图纸，不重新掷骰子。
	var frame:=Basis(Vector3.UP,yaw)
	if cliff:
		for i in 3:
			var shift:=Vector3([-1.46,.0,1.37][i],.0,[.104,.0,-.076][i])
			var width:float=[.749,.984,.891][i]
			var height:float=[1.071,1.62,1.191][i]
			var turn:float=[-.17,.0,.136][i]
			var anchor:=p+frame*shift*k
			anchor.y=maxf(.0,land.ground(Vector2(anchor.x,anchor.z)))-.123*k
			geo.place("Crag",anchor,k,yaw+turn,Vector3(width,height,.816))
	for i in (5 if cliff else 7):
		var a:=i*2.39996
		var spread:=.211+.109*i
		var shift:=Vector3(.96*(i-2),.0,.76+.071*cos(a)) if cliff else Vector3(cos(a)*spread,.0,sin(a)*spread*.72)
		var anchor:=p+frame*shift*k
		var size:=k*((.492 if cliff else .272)+.119*cos(i*4.372))
		anchor.y=maxf(.0,land.ground(Vector2(anchor.x,anchor.z)))-.051*size
		geo.place("Stone",anchor,size,yaw+a,Vector3(1.,.663+.171*sin(a),.797))
	return (2.61 if cliff else 1.11)*k

func _underplant(land:Land,index:int,p:Vector3,k:float,yaw:float,age:float,level_surface:bool)->void:
	if not _under:
		_under=Thicket.new()
		_under.land=land
	var point:=Vector2(p.x,p.z)
	if level_surface:_supports[Vector2i(point)]=p.y
	var normal:=Vector3.UP if level_surface else land.normal_at(point)
	var slope:=-Vector2(normal.x,normal.z)/maxf(.01,normal.y)
	var moisture:=1.-smoothstep(1.,9.,land.near_water(point))
	var color:=Color(.11+.78*age,.12+.47*moisture,.5+.333*slope.x,.5+.333*slope.y)
	var bin:=Vector3i(floori(p.x/Thicket.CHUNK),floori(p.z/Thicket.CHUNK),index)
	if not _under.patches.has(bin):_under.patches[bin]=[[],[]]
	_under.patches[bin][0].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*k),p))
	_under.patches[bin][1].append(color)
	_under.counts[index]+=1

func _queue(geo:Landscape,kind:String,p:Vector3,k:float,yaw:float,width:float)->void:
	# 图纸预览与应用共读地形的待绘制变换。加独立分组名，禁止与随后
	# 随机生成的松、枫、柳合在一个可替换的批次中。
	var zone:=Vector2i(floori(p.x/width),floori(p.z/width))
	var group:="%s_Planted_%d_%d"%[kind,zone.x,zone.y]
	if not geo.batches.has(group):
		geo.batches[group]=[kind,[]]
		if not _groups.has(kind):_groups[kind]=[]
		_groups[kind].append(group)
	geo.batches[group][1].append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*k),p))

func _library(path:String)->Dictionary:
	# 仅有明确指定的造型才加载额外源文件。只留下网格引用。
	if not _sources.has(path):
		var meshes:Dictionary={}
		if ResourceLoader.exists(path):
			var packed:=load(path) as PackedScene
			if packed:
				var source:=packed.instantiate()
				for child:MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
					meshes[String(child.name)]=child.mesh
				source.free()
		_sources[path]=meshes
	return _sources[path]

func _pair(geo:Landscape,kind:String,family:String)->Array:
	if geo.canopy.meadow.edges.has(kind):
		return [geo.canopy.meadow.edges[kind],geo.canopy.library[kind]]
	if kind=="CourtMaple":
		var court:Mesh=geo.library.get(kind)
		if not court:court=_library("res://models/court_maple79.glb").get(kind)
		if court:return [court,court]
	elif family!=kind:
		# PC 林冠已有这对网格。手机仅在地图明确点名该品种时读取。
		if geo.canopy._forms.has(kind):return geo.canopy._forms[kind]
		var extra:=_library("res://models/crown80.glb")
		if extra.has(kind):return [extra[kind],extra.get(kind+"Near",extra[kind])]
	var basic:Mesh=geo.canopy.base_meshes.get(family,geo.library.get(family))
	if not basic:
		if family==Banks.KIND:basic=Banks.new()._fan()
		elif family in Floor.LAYERS:basic=Floor.new().tuft(family)
		elif family=="Millet":basic=Kit.new().millet()
		else:basic=geo.canopy.library.get(family)
	return [basic,geo.canopy.library.get(family,basic)]

func _material(geo:Landscape,family:String,tree:bool)->ShaderMaterial:
	# 放入原有材质表，复用全局的天气、战争迷雾、建筑让位与镜头更新。
	var key:=family if tree or family==Banks.KIND else "ScenarioHerbs80"
	if geo.canopy.meadow.edges.has(family):
		# 水面与桥面不贴到河床。普通草甸仍由 match_land 绑定真实坡面；
		# 这里按物种复用一份副本，沿用原有风动、配色和近景收拢。
		key="ScenarioSurface80"+family
		if not geo.materials.has(key):
			var grass:=geo.canopy.meadow.material(family,geo.sight,geo.map_rect).duplicate() as ShaderMaterial
			grass.set_shader_parameter("use_soil",false)
			geo.materials[key]=grass
		return geo.materials[key]
	if not geo.materials.has(key):
		if tree:
			var shade:=ShaderMaterial.new()
			shade.shader=Landscape.LEAVES
			shade.set_shader_parameter("bark",preload("res://materials/heartwood.png"))
			shade.set_shader_parameter("rock",preload("res://materials/granite.png"))
			if family in ["Pine","PineInk"]:
				shade.set_shader_parameter("periderm",preload("res://materials/bark77.png"))
			shade.set_shader_parameter("softness",Landscape.SOFT[family])
			shade.set_shader_parameter("region",geo.map_rect)
			if geo.sight:
				shade.set_shader_parameter("sight",geo.sight)
				shade.set_shader_parameter("fog_map",true)
			geo.materials[key]=shade
		else:
			geo.materials[key]=Floor.material(geo.sight,Vector2(geo.map_rect.z,geo.map_rect.w))
	return geo.materials[key]

func _attach(geo:Landscape,kind:String,groups:Array)->void:
	var family:String=FAMILY.get(kind,kind)
	var tree:=CROWNS.has(family)
	var pair:=_pair(geo,kind,family)
	var surface:=_material(geo,family,tree)
	for group:String in groups:
		var poses:Array=geo.batches[group][1]
		geo.batches.erase(group)
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=pair[0]
		multi.instance_count=poses.size()
		for i in poses.size():multi.set_instance_transform(i,poses[i])
		var node:=MultiMeshInstance3D.new()
		node.name=group
		if tree and Engine.get_main_loop().has_meta(&"bake_valley80"):
			node.set_meta(&"bake_poses80",poses)
			node.set_meta(&"bake_kind80",family)
		node.multimesh=multi
		node.material_override=surface
		node.extra_cull_margin=1.4
		node.lod_bias=.54 if tree else .72
		if not tree:
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		geo.add_child(node)
		geo.patches.append(node)
		if pair[0]!=pair[1]:
			geo.canopy.register(node,family,poses,INF,pair[1])
		geo.draw_stats[kind]=geo.draw_stats.get(kind,0)+poses.size()

func bake(host,gate=null)->void:
	var geo:Landscape=host.geo
	Harvest.dress(host,self)
	if gate:await gate.checkpoint(57,"铺设村镇与渡口")
	if not _groups.is_empty():
		geo.canopy.setup()
		var start:=Time.get_ticks_usec()
		for kind:String in _groups:
			_attach(geo,kind,_groups[kind])
			if gate and Time.get_ticks_usec()-start>=28500:
				await gate.checkpoint(57,"铺设村镇与渡口")
				start=Time.get_ticks_usec()
		_groups.clear()
		_sources.clear()
	if _under:
		# 只抬升指定水格或栈桥格的九个采样点。不给地形和原水深写回。
		if not _supports.is_empty():
			var copy:=Land.new()
			copy.size=_under.land.size
			copy.extent=_under.land.extent
			copy.heights=_under.land.heights.duplicate()
			for center:Vector2i in _supports:
				for y in range(maxi(center.y-1,0),mini(center.y+2,copy.size.y)):
					for x in range(maxi(center.x-1,0),mini(center.x+2,copy.size.x)):
						var index:=x+y*copy.size.x
						copy.heights[index]=maxf(_supports[center],copy.heights[index])
			_under.land=copy
			_supports.clear()
		_under._bind(geo,Plots.new(),"ScenarioUnder80")
		for i in Thicket.KINDS.size():
			if _under.counts[i]>0:
				var kind:String=Thicket.KINDS[i]
				geo.draw_stats[kind]=geo.draw_stats.get(kind,0)+_under.counts[i]
		_under=null
	set_quality(geo,1)

static func set_quality(geo:Landscape,level:int)->void:
	# 普通草甸走 meadow.reset()。桥面副本没有地表投影，另同步同一张距离表。
	# 剔除以批中心为准，着色器淡出以单株为准；留足半对角线与地势起伏。
	var q:=clampi(level,0,2)
	var span:Dictionary={}
	var close:=7.6*geo.canopy.distance_factor-.79
	for family:String in geo.canopy.meadow.FADE:
		var key:="ScenarioSurface80"+family
		if not geo.materials.has(key):continue
		var grass:ShaderMaterial=geo.materials[key]
		grass.set_shader_parameter("close_at",close)
		span[grass]=geo.canopy.meadow.FADE[family][q]
	if geo.materials.has(Harvest.GRAIN):
		var crops:ShaderMaterial=geo.materials[Harvest.GRAIN]
		crops.set_shader_parameter("close_at",close)
		span[crops]=Harvest.FADES[q]
	if geo.materials.has("ScenarioHerbs80"):
		span[geo.materials["ScenarioHerbs80"]]=[22.,37.,57.][q]
	if geo.materials.has(Banks.KIND):
		span[geo.materials[Banks.KIND]]=Banks.FADE[q]
	if span.is_empty():return
	for surface:ShaderMaterial in span:surface.set_shader_parameter("fade_at",span[surface])
	for node:MultiMeshInstance3D in geo.patches:
		if span.has(node.material_override):
			node.visibility_range_end=float(span[node.material_override])+17.
