extends Node3D
## 可旋转的寨舍、舟船与车械。直接复用战场造型和材质，零地图实例、零物理体。
const Region = preload("res://chronicle/terrain/region.gd")
const Estate = preload("res://chronicle/terrain/estate.gd")
const Draft = preload("res://chronicle/terrain/defense_plan.gd")
const Goods = preload("res://chronicle/terrain/baggage.gd")
const Standards = preload("res://chronicle/terrain/standards.gd")
const Props = preload("res://chronicle/terrain/props.gd")
const CARTS := ["siege_ram","siege_cata","treasure_cart"]
const LANDMARKS := ["scaffold","zhu_gate","stockade_gate","jiangtai","tavern","signboard","dongchang_yamen","gold_mine","tree"]
const NAVY := ["guan_zhanchuan","imperial_warship","gao_flagship","official_vanguard"]
var region: Region
var item: Estate
var key: String
var vessel:=false
var bounds:=AABB()
var shot:Array=[]
var wheels:Array[MeshInstance3D]=[]
var motion:=.0
var base_y:=.0

static func supports(id:String,data:Dictionary)->bool:
	return Draft.ROOTS.has(id) or id in ["hall","shipyard","guan_zhanchuan"] or id in CARTS or id in LANDMARKS or data.get("movement_profile","")=="water"

func setup(id:String,data:Dictionary,cache:Dictionary)->void:
	key=id
	region=Region.new()
	add_child(region)
	region.extent=Vector2.ONE*128.
	region.geo=Region.Landscape.new()
	region.add_child(region.geo)
	region.geo.library=cache
	if not cache.has("Hall"):
		region.geo.load_library("village")
		region.geo.load_library("harbour")
	region.geo.joinery.showroom(cache,Settings.quality)
	if key=="tree" and not cache.has("PineInk"):
		region.geo.load_library("nature")
	region.settlement=Region.Settlements.new()
	region.settlement.geo=region.geo
	region.add_child(region.settlement)
	var paper:=Image.create(2,2,false,Image.FORMAT_L8)
	paper.fill(Color.WHITE)
	var sight:=ImageTexture.create_from_image(paper)
	region.wood=region._material(Region.WOOD,sight)
	region.hull=region._material(Region.WOOD,sight)
	region.hull.set_shader_parameter("hull",true)
	for hue:Color in [Color("a1432d"),Color("236864"),Color("ac8245")]:
		var banner:=region._material(Region.FLAG,sight)
		banner.set_shader_parameter("dye",hue)
		region.cloth.append(banner)
	item=Estate.new()
	item.key=key
	item.chart=region
	region.add_child(item)
	var plaque:String=data.get("name","")
	vessel=data.get("movement_profile","")=="water" or key=="guan_zhanchuan"
	if key in Draft.ROOTS:
		item._raise_fort(.0,plaque)
	elif key=="hall":
		item._main("Hall",.883)
		item._notice(plaque,Vector3(.0,3.232,3.526),minf(.443,2.025/maxi(1,plaque.length())))
	elif key=="shipyard":
		item._main("Barracks",.729)
		item._part("Jetty",item.house,Vector3(.0,-.068,4.741),Vector3(.893,.846,.884))
		item._notice(plaque,Vector3(.0,2.374,3.099),.315)
	elif vessel:
		_ship()
	elif key in CARTS:
		_cart()
	elif key in LANDMARKS:
		_landmark(plaque)
	for mesh:MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
		if not mesh.mesh or not mesh.visible:
			continue
		var extent: AABB = global_transform.affine_inverse()*mesh.global_transform*mesh.mesh.get_aabb()
		bounds=extent if not bounds.has_volume() else bounds.merge(extent)
	var middle:=bounds.get_center()
	base_y=-bounds.position.y
	item.position=Vector3(-middle.x,base_y,-middle.z)
	var diameter:=Vector2(bounds.size.x,bounds.size.z).length()
	# 斜看飞檐和旋转底座也留一点边距。
	var span:=maxf(bounds.size.y+.24*diameter,diameter*.77)
	shot=[maxf(3.1,span*2.27),bounds.size.y*.45,diameter*.52]

func _landmark(plaque:String)->void:
	# 与场景共用造型和材质。展台没有地图，地基、岗哨、火光由场景管理。
	match key:
		"scaffold":
			item._main("Stage")
			item._notice("江州府",Vector3(0.,2.737,-1.479),.274)
		"stockade_gate","zhu_gate":
			var stronghold:=key=="stockade_gate"
			item._main("Gate",1. if stronghold else .734)
			item.house.scale.y=.948
			for sign_side:float in [-1.,1.]:
				var yaw:=PI if sign_side>0. else 0.
				item._notice("山前关" if stronghold else "祝家庄",Vector3(0.,2.761,1.299*sign_side),.466,PI-yaw)
				item._part("GateIron" if stronghold else "Leaf",item.house,Vector3(4.174*sign_side,0.,0.),
					Vector3.ONE if stronghold else Vector3(4.277,1.282,1.913),yaw)
			if stronghold:item._part("GateSeatDisplay",item.house)
		"jiangtai":
			item._main("Pavilion",1.121)
			item._mast(item.house,Vector3(-.354,.0,1.682),1,1.368)
		"tavern":
			item._main("Tavern",.796)
			item._notice("酒肆",Vector3(.0,2.729,2.342),.332)
			item._notice("酒",Vector3(3.007,2.89,2.272),.503,.0,Color("622f24"))
			item._part("Supplies",item.house,Vector3(-1.764,.128,2.687),Vector3.ONE*.67)
		"signboard":
			item._main("Placard",1.24)
			item._notice(plaque,Vector3(0.,1.316,.183),.29)
			item._part("Supplies",item.house,Vector3(.383,.031,-.632),Vector3.ONE*.73)
		"dongchang_yamen":
			item._main("Hall",.754)
			item._notice(plaque,Vector3(.0,3.232,3.526),.44)
			item._mast(item.house,Vector3(-4.671,.194,3.046),1,.974)
		"gold_mine":
			item._main("Lode",.947)
		"tree":
			var plant:=ShaderMaterial.new()
			plant.shader=Region.Landscape.LEAVES
			plant.set_shader_parameter("rock",preload("res://materials/granite.png"))
			plant.set_shader_parameter("bark",preload("res://materials/heartwood.png"))
			plant.set_shader_parameter("softness",Region.Landscape.SOFT.PineInk)
			item._main("PineInk",.79,.0,plant)
			item._part("Timber",item,Vector3(.136,.043,.491),Vector3.ONE*.787,-.71)

func _ship()->void:
	var kind:String=Estate.SHIP_CLASS.get(key,"Craft")
	var side:=0 if key in NAVY else 2 if kind=="Skiff" else 1
	item._main(kind,1.,.0,region.hull)
	item._banner(item.house,Estate.RIGGING[kind],side,.669 if kind=="Skiff" else .829)
	if key=="gao_flagship":
		item._banner(item.house,Vector3(0.,3.972,.318),2,.576)

func _mesh(model:Mesh,parent:Node3D,point:Vector3,scale_by:=1.)->MeshInstance3D:
	var mesh:=MeshInstance3D.new()
	mesh.mesh=model
	mesh.material_override=region.wood
	mesh.position=point
	mesh.scale=Vector3.ONE*scale_by
	parent.add_child(mesh)
	return mesh

func _cart()->void:
	var wheel:=Goods.new().wheel()
	if key=="treasure_cart":
		item.house=_mesh(Goods.new().carriage(),item,Vector3.UP*Goods.WHEEL)
		_mesh(Goods.new().packed(true),item.house,Vector3.ZERO)
		_mesh(Goods.new().rest(),item.house,Vector3.ZERO)
		for flank:float in Goods.SIDES:
			wheels.append(_mesh(wheel,item,Vector3(flank*Goods.TRACK,Goods.WHEEL,.0)))
		return
	var radius:=Props.WAGON_WHEEL
	item.house=_mesh(Standards.new().wagon(key=="siege_cata",0),item,Vector3.ZERO)
	for flank:float in Goods.SIDES:
		for axle:float in Goods.SIDES:
			wheels.append(_mesh(wheel,item,Vector3(flank*.838,radius,axle*.781),radius/Goods.WHEEL))
		item._notice("石" if key=="siege_cata" else "冲",Vector3(.0,.877,1.221*flank),.232,PI if flank<0. else .0)
	item._banner(item.house,Vector3(-.519,2.59,-.981),1,.628)

func advance(dt:float)->void:
	motion+=dt
	for wheel in wheels:
		wheel.rotation.x=motion*1.3
	if vessel:
		item.position.y=base_y+.022*sin(1.43*motion)
		item.rotation.z=.013*sin(1.6*motion)
		item.rotation.x=.007*cos(.97*motion)
	if is_instance_valid(item.drive):
		item.drive.rotate_object_local(Vector3.RIGHT,dt*.49)
