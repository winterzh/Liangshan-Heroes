extends RefCounted
## 三路地图的寨外渔埠。只取实测水格放木栈，既不把水格改成码头，
## 也不生成可选单位、阻挡、资源或新的登陆点。沿用村镇的材质、云影和视野。
const Land=preload("res://chronicle/terrain/landform.gd")
const WEST:=Rect2i(2,32,3,4)
const SHED:=Rect2i(3,36,2,2)
const SOUTH:=Rect2i(8,45,4,3)

static func _water(land:Land,rect:Rect2i) -> bool:
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			if not land.river(Vector2i(x,y)):return false
	return true

static func _deck(host,rect:Rect2i,planks:bool) -> void:
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var cell:=Vector2i(x,y)
			host.village._reserve(cell,0)
			if planks:
				var p:Vector2=host.land.center(cell)
				host.geo.place("Boardwalk",Vector3(p.x,Land.BOARD,p.y),1.,PI if (x+y)%2 else .0)

static func _part(host,parent:Node3D,kind:String,x:float,z:float,yaw:=.0,k:=1.) -> MeshInstance3D:
	return host.village._part(kind,Vector3(x,Land.BOARD,z),yaw,Vector3.ONE*k,false,parent)

static func _ferry(host,cleat:Vector3,p:Vector2,yaw:float,k:float) -> void:
	# 额外留出风吹转艏的余量。泊位不合适就只留栈桥，不跨上主路。
	if not host._valid_hull(p,yaw,k*1.14):return
	var boat:MeshInstance3D=host.village._part("Ferry",Vector3(p.x,.0,p.y),yaw,Vector3.ONE*k,false,host)
	var phase:=p.x*1.39+p.y*.474
	host.village.fleet.append([boat,phase])
	host._moor(boat,cleat,phase)
	host.village._reserve(Vector2i((p*.5).floor()),1)

static func dress(host) -> void:
	var land:Land=host.land
	if _water(land,WEST) and _water(land,SHED):
		var west:=Node3D.new()
		west.name="西墙渔埠"
		host.add_child(west)
		host.village._shape("Boardwalk")
		_deck(host,WEST,true)
		_deck(host,SHED,true)
		# 渔家正屋坐北朝南，朝向晒衣架和收鱼的棚子。16 块栈板按区块合批。
		var home:=_part(host,west,"House",7.08,66.85,.0,.78)
		host.village._lamp(home,Vector3(.0,1.91,2.39),1.86)
		_part(host,west,"DryingRack",5.53,69.24,-.12,.83)
		_part(host,west,"SmokePots",8.63,69.15,.15,.92)
		_part(host,west,"Rig",4.24,71.13,PI*.5,.83)
		_part(host,west,"Supplies",5.14,71.11,.18,.72)
		_part(host,west,"Festival",8.13,73.49,-.21,.97)
		_part(host,west,"Timber",9.47,75.18,PI*.5,.86)
		var post:=_part(host,west,"Moorage",4.14,65.32,-PI*.5)
		_ferry(host,post.transform*Vector3(.0,.922,.0),Vector2(2.27,66.71),-.121,.834)
	if _water(land,SOUTH):
		_deck(host,SOUTH,false)
		var pier:=_part(host,host,"Jetty",20.3,92.18)
		pier.name="南岸货栈"
		# 木栈两侧已有系桩、麻绳和吊灯。中间留出卸货口。
		host.village._lamp(pier,Vector3(2.547,1.973,-1.88),2.16)
		host.village._part("Booth",Vector3(-.12,.0,-.88),.057,Vector3.ONE*1.13,false,pier)
		host.village._part("Supplies",Vector3(1.25,.0,1.17),-.143,Vector3.ONE*.72,false,pier)
		_ferry(host,pier.transform*Vector3(-2.883,.411,.661),Vector2(15.35,94.27),-.234,.878)
