extends RefCounted
## 近看时显露的做法。每个系列按首次出现加载，作用域限于一张地图或一个图鉴缓存。
## 表的键为实装网格名，非单位编号。程序祭坛和江州庙、城内门墙分别有各自的基准。
const GROUPS:={
	"dwell80":["House","Tavern"],
	"garrison80":["Barracks","Garrison","Siege","Shipyard"],
	"redoubt80":["Tower","Arrow","Thunder","Barrier"],
	"bazaar80":["FineShop","Granary","Festival","SilkBooth","RiverBooth"],
	"rampart80":["Wall","CityWall","DamingCityWall","Gate","DamingGate","Leaf","DamingLeaf",
			"Gaol","GaolGate","GaolLeaf","GaolWall","GateIron","GateSeat"],
	"shrine80":["Altar","Sanctum","Stage","Pavilion","Yamen"],
	"landing80":["Jetty","Quay","Bridge","Boardwalk","Moorage","Arch","DeckArch","Cradle","Rig"],
	"fleet80":["ImperialBoat","Craft","Escort","Ferry","Skiff"],
	"gallery91":["Lode","Outcrop"],
	"quarry80":["StoneTask","WoodTask","JoinersTask","MendingTask",
			"Timber","Foundation","Worksite","StonePad","Supplies"],
	"cityhomes80":["CourtHome","StoreWing"],
	"cuiyun80":["Cuiyun"],
	"citytrade80":["TeaHouse","SilkHouse"],
	"utensils80":["GuardDrum","Wheelwright","RigWheel","DryingRack","SmokePots","SpiritTable","Placard","NoticePost"],
	"lamps80":["LotusLamp","PearLamp","LanternStand"],
}
const FIT:={"barracks":"Garrison","siege_workshop":"Siege","shipyard":"Shipyard",
		"arrow_tower":"Arrow","thunder_tower":"Thunder"}
const SHORT:={"Shop":"FineShop","GateSeatDisplay":"GateSeat"}
const MATCH:={"Barracks":"garrison80","Tower":"redoubt80"}
const DISTANT:=["Gate","DamingGate","Cuiyun","ImperialBoat","Sanctum","Yamen","Bridge"]
const SMALL:=["Timber","Supplies","StonePad","Rig","Moorage","Boardwalk","Quay",
		"StoneTask","WoodTask","JoinersTask","MendingTask","GateIron","GateSeat","Leaf","DamingLeaf","GaolLeaf",
		"Placard","NoticePost","LotusLamp","PearLamp","LanternStand"]
const LARGE:=["Barracks","Garrison","Siege","Shipyard","Tavern","Thunder","Tower","Arrow","SilkHouse",
		"TeaHouse","CourtHome","Gaol","Granary","GaolGate","Altar","Craft","Escort","Ferry","Skiff"]
const TINT:=&"craft80"
const LINK:=&"craft80_parts"
var paths:Dictionary={}
var cache:Dictionary={}

func _init()->void:
	for file:String in GROUPS:
		for part:String in GROUPS[file]:
			assert(not paths.has(part))
			paths[part]=file

func key_for(kind:String,mesh:Mesh,north:bool)->String:
	if north and kind in ["Gate","Leaf","CityWall"]:return "Daming"+kind
	if kind=="Sanctum" and mesh.resource_path.is_empty():return "Altar"
	if kind=="Stage" and mesh.resource_path.is_empty():return ""
	return SHORT.get(kind,kind)

func _load(file:String)->Dictionary:
	if cache.has(file):return cache[file]
	var parts:={}
	cache[file]=parts
	var path:="res://models/"+file+".glb"
	if not ResourceLoader.exists(path):
		push_error("未找到近景构件 "+path)
		return parts
	var pack:=load(path) as PackedScene
	if not pack:return parts
	var source:=pack.instantiate()
	var nodes:Array=source.find_children("*","MeshInstance3D",true,false)
	if source is MeshInstance3D:nodes.append(source)
	for item:MeshInstance3D in nodes:
		var key:=String(item.name).trim_prefix("Age")
		if paths.get(key,"")==file:parts[key]=item.mesh
		elif key.begins_with("Body") and paths.get(key.trim_prefix("Body"),"")==file:
			parts[key]=item.mesh
	source.free()
	return parts

# 主体从同一份库按需读取，近景接缝与主体共享局部原点和材质编号。
func body(part:String)->Mesh:
	return _load(paths[part])["Body"+part]


func pieces(part:String,role:String="")->Dictionary:
	if not paths.has(part):return {}
	var file:String=paths[part]
	var library:=_load(file)
	var result:={}
	if library.has(part):result[part]=library[part]
	if FIT.has(role) and MATCH.get(part,"")==file:
		var extra:String=FIT[role]
		if library.has(extra):result[extra]=library[extra]
	return result

func finish_for(part:String)->float:
	if part=="Pavilion":return 8.
	match paths.get(part,""):
		"rampart80":return 2.
		"landing80":return 3.
		"fleet80":return 4.
		"quarry80","gallery91":return 5.
		"bazaar80":return 6.
		_:return 1.

static func reach(part:String)->Vector2:
	if part=="Pavilion":return Vector2(21.,38.)
	if part in ["Lode","Outcrop"]:return Vector2(14.5,22.5)
	if part in DISTANT:return Vector2(15.,25.)
	if part in SMALL:return Vector2(8.5,14.5)
	if part in LARGE:return Vector2(12.,19.)
	return Vector2(10.,17.)

static func reskin(node:GeometryInstance3D,skin:Material)->void:
	node.material_override=skin
	for child in node.get_children():
		if child is GeometryInstance3D and (String(child.name).begins_with("Age") or String(child.name).begins_with("Near")):
			child.material_override=skin
