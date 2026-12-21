extends Node
## Only UI cards use raster art. All world actors are rendered by the 3D presenter.
# 船上主将沿用本作图鉴头像。不要给通用战舰分配虚构的人物。
const SKIPPERS := {
	"ruan_xiaoer_boat": "hn_ruan_xiaoer",
	"ruan_xiaowu_boat": "ruan_xiaowu",
	"ruan_xiaoqi_boat": "ruan_xiaoqi",
	"zhang_shun_boat": "zhang_shun",
}
var routes:Dictionary={}
var aliases:Dictionary={}
var icons:Dictionary={}
const Receipt=preload("res://chronicle/defense/load_receipt.gd")
var _queued:Array[String]=[]
var _loading:Dictionary={}

func _ready()->void:
	set_process(false)
	if FileAccess.file_exists("res://chronicle/icons.json"):
		var content:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://chronicle/icons.json"))
		if content is Dictionary:routes=content

func set_runtime_alias(table:Dictionary)->void:
	aliases=table.duplicate()

func lookup(kind:String,key:String)->Texture2D:
	var route:Variant=routes.get(kind,{}).get(key,"")
	if route is String:return load_icon(route)
	if not route is Array or route.size() not in [4,5]:return null
	var tag:=kind+"/"+key
	if not icons.has(tag):
		var sheet:=load_icon(route[0])
		if not sheet:return null
		var frame:=AtlasTexture.new()
		frame.atlas=sheet
		frame.filter_clip=true
		if route.size()==4:
			var cell:=sheet.get_size()/float(route[1])
			frame.region=Rect2(cell*Vector2(float(route[2]),float(route[3])),cell)
		else:
			frame.region=Rect2(float(route[1]),float(route[2]),float(route[3]),float(route[4]))
		if not Rect2(Vector2.ZERO,sheet.get_size()).encloses(frame.region):return null
		icons[tag]=frame
	return icons[tag]

func load_icon(path:String)->Texture2D:
	if path=="" or not path.begins_with("res://"):return null
	if not icons.has(path):
		if not ResourceLoader.exists(path):return null
		icons[path]=load(path)
	return icons[path]

func ui_portrait_texture(key:String,skin:="")->Texture2D:
	var pic:=lookup("portraits",skin) if skin!="" else null
	if not pic and SKIPPERS.has(key):pic=lookup("portraits", SKIPPERS[key])
	if not pic:pic=lookup("portraits",aliases.get(key,key))
	if not pic:pic=building_texture(key)
	return pic

func portrait_texture(key:String)->Texture2D:
	return ui_portrait_texture(key)
func building_texture(key:String)->Texture2D:
	var pic:=lookup("buildings",key)
	if not pic:pic=lookup("terrain",key)
	if not pic:
		var related:={"gold_mine":"rocks","tree":"forest","arrow_tower":"tower","shipyard":"boat","hall":"hall","stockade_gate":"palisade","village_gate":"palisade","zhu_gate":"palisade","watchtower":"tower","scaffold":"tower","liangshan_warship":"boat","guan_zhanchuan":"boat","official_vanguard":"boat","imperial_warship":"boat","gao_flagship":"boat","liu_tang_fireboat":"boat","boat":"boat"}
		if related.has(key):pic=lookup("terrain",related[key])
	return pic
func terrain_texture(key:String)->Texture2D:
	return lookup("terrain",key)
func trap_texture(key:String)->Texture2D:
	return lookup("traps",key)
func item_texture(key:String)->Texture2D:
	var texture:=lookup("items",key)
	if not texture and key=="health_potion":return load_icon("res://assets/ui/items/health_potion.svg")
	return texture
func ability_icon_path(key:String)->String:
	return routes.get("skills",{}).get(key,"")
func ability_icon_texture(path:String)->Texture2D:
	return load_icon(path)
func ability_projectile_texture(key:String)->Texture2D:
	return lookup("skills",key)
func ability_impact_texture(key:String)->Texture2D:
	return lookup("skills",key)

# Resolve through the live routes exactly as the report does. One asynchronous
# decode at a time, with no registered per-frame callback after the queue drains.
func prime_report(key:String,abilities:Array)->void:
	_queue_texture(routes.get("portraits",{}).get(aliases.get(key,key),""))
	for slot in abilities:_queue_texture(ability_icon_path(slot.id))

func _queue_texture(source:Variant)->void:
	if source is Array and not source.is_empty():source=source[0]
	if not source is String or not source.begins_with("res://") or icons.has(source):return
	if _loading.has(source) or _queued.has(source):return
	_queued.append(source)
	set_process(true)

func _process(_dt:float)->void:
	if not _loading.is_empty():
		var current:String=_loading.keys()[0]
		var state:=Receipt.poll(_loading,current)
		if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
		if state==ResourceLoader.THREAD_LOAD_LOADED:
			var resource:=ResourceLoader.load_threaded_get(current)
			if resource is Texture2D:icons[current]=resource
		_loading.clear()
	while not _queued.is_empty():
		var path:String=_queued.pop_front()
		if icons.has(path) or not ResourceLoader.exists(path):continue
		if ResourceLoader.load_threaded_request(path,"Texture2D")==OK:
			_loading[path]=true
			return
	set_process(false)

func _exit_tree()->void:
	_queued.clear()
	for path in _loading:
		if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:
			ResourceLoader.load_threaded_get(path)
	_loading.clear()
