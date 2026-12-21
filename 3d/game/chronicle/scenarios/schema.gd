extends RefCounted
## 校验的是玩家可玩的纯数据。关卡仍由 core/levels/scenario.gd 按原顺序解释。
const Check=preload("res://chronicle/scenarios/checks.gd")
const Scenery=preload("res://chronicle/scenarios/scenery80.gd")
const Overrides=preload("res://chronicle/scenarios/overrides.gd")
const SpawnSites=preload("res://chronicle/scenarios/spawn_sites.gd")
const MAX_AXIS:=128
const MAX_TERRAIN_WORK:=8000000
const MAX_GROUP:=200
const MAX_WAVE:=512
const MAX_ROSTER:=10000
const FIELDS:=[
	"id","title","subtitle","map","camera_start","deploy_hint","intro","economy","start_gold","start_wood",
	"pop_cap","hero_cap","fog","start_age","terrain","decor","deploy","gates","target","wave_faction","wave_gap",
	"wave_mode","waves","start_msg","wave_gap_msg","top_status","win_msg","lose_msg","win","lose",
	"units","abilities","sprite_alias"
]
const RESERVED:=[
	"level1","level2","level3","level4","level5","level6","level7","level8","arena","skirmish","skirmish_ai",
	"custom_defense","twin_shoals_trial","wind_exercise"
]
const OPERATIONS:={
	"fill_ellipse":["op","c","rx","ry","t","only"],
	"fill_rect":["op","x","y","w","h","t","only"],
	"paint_path":["op","pts","brush","t","only"],
	"scatter":["op","of","into","density","seed","only"],
	"set_cell":["op","c","t","only"]
}
var _size:Vector2i
var _work:=0
var _total:=0
var _custom:Dictionary={}
var _gates:Dictionary={}
var _refs:Dictionary={}
var _editing:=false

## report is optional. Keep presentation text and per-request diagnostics
## out of the returned scenario, the draft path and persistent state.
static func prepare(value:Variant,report:Dictionary={})->Dictionary:
	report.clear()
	if not Check.object(value,FIELDS) or not Check.items(value.get("deploy"),MAX_WAVE) or value.deploy.is_empty():return {}
	var data:Dictionary=value.duplicate(true)
	var validator:=new()
	if not validator._validate(data):return {}
	if not SpawnSites.new().validate(data,report):return {}
	return data

static func explain(report:Dictionary)->String:
	var message:String
	match report.get("code",""):
		"no_land":message=Localize.text("没有可落脚的陆地，请画出草地或道路。")
		"no_water":message=Localize.text("没有可用的深水，请画出水道。")
		"land_full":message=Localize.text("陆地已占满，请移开建筑或林木。")
		"water_full":message=Localize.text("水道已占满，请移开障碍或拓宽水道。")
		_:return Localize.text("关卡数据校验失败，请检查兵力、坐标和规则。")
	var ordinal:int=report.index+1
	var phase:String
	match report.source:
		"group":phase=Localize.text("第 %d 波第 %d 组")%[report.wave+1,ordinal]
		"reinforce":phase=Localize.text("第 %d 波援军第 %d 项")%[report.wave+1,ordinal]
		_:phase=Localize.text("开场第 %d 项")%ordinal
	var who:String=report.name if report.custom_name else Localize.text(report.name)
	who=who.replace("\n"," ").replace("\r"," ").replace("\t"," ").strip_edges()
	if who.is_empty():who=report.key
	return "%s · %s (%d, %d) · %s"%[phase,who.left(24),report.cell.x,report.cell.y,message]

## A work in progress may have no army or a reference whose gate or hero
## is still to be placed. It is never launched without strict prepare().
static func draft(value:Variant)->Dictionary:
	if not Check.object(value,FIELDS) or not Check.items(value.get("deploy",[]),MAX_WAVE):return {}
	var data:Dictionary=value.duplicate(true)
	if not data.has("deploy"):data["deploy"]=[]
	var validator:=new()
	validator._editing=true
	if not validator._validate(data):return {}
	return data

static func _tile(v:Variant)->bool:
	return (v is String and GameMap.T.has(v)) or Check.number(v,0.,GameMap.T.size()-1,true)

static func _faction(v:Variant)->bool:
	return v is String and v.to_upper() in ["LIANG","GUAN"]

func _cell(v:Variant)->bool:
	return v is Array and v.size()==2 and Check.number(v[0],0.,_size.x-1,true) and Check.number(v[1],0.,_size.y-1,true)

func _terrain(op:Variant)->bool:
	if not op is Dictionary or not op.get("op") is String or not OPERATIONS.has(op.op):return false
	if not Check.object(op,OPERATIONS[op.op]) or not Check.items(op.get("only",[]),GameMap.T.size()):return false
	for value in op.get("only",[]):
		if not _tile(value):return false
	for field in ["t","of","into"]:
		if op.has(field) and not _tile(op[field]):return false
	match op.op:
		"fill_ellipse":
			if not _cell(op.get("c")):return false
			for k in ["rx","ry"]:
				if not Check.number(op.get(k,1),0.,MAX_AXIS):return false
			_work+=(2*ceili(op.get("rx",1))+1)*(2*ceili(op.get("ry",1))+1)
		"fill_rect":
			for k in ["x","y"]:
				if not Check.number(op.get(k,0),-MAX_AXIS,MAX_AXIS,true):return false
			for k in ["w","h"]:
				if not Check.number(op.get(k,1),1.,MAX_AXIS*2,true):return false
			_work+=int(op.get("w",1))*int(op.get("h",1))
		"paint_path":
			if not Check.items(op.get("pts"),2048) or op.pts.size()<2 or not Check.number(op.get("brush",1),0.,MAX_AXIS,true):return false
			var diameter:int=2*int(op.get("brush",1))+1
			var last:Vector2
			for i in op.pts.size():
				if not _cell(op.pts[i]):return false
				var point:=Vector2(op.pts[i][0],op.pts[i][1])
				if i>0:_work+=(int(last.distance_to(point)*2.)+2)*diameter*diameter
				last=point
		"scatter":
			if not Check.number(op.get("density",4),0.,19.,true) or not Check.number(op.get("seed",0),-2147483648.,2147483647.,true):return false
			_work+=_size.x*_size.y
		"set_cell":
			if not _cell(op.get("c")):return false
			_work+=1
	return _work<=MAX_TERRAIN_WORK

func _map(data:Dictionary)->bool:
	var board:Variant=data.get("map",{})
	if not Check.object(board,["w","h","theme","base"]):return false
	for k in ["w","h"]:
		if not Check.number(board.get(k,60),8.,MAX_AXIS,true):return false
	_size=Vector2i(int(board.get("w",60)),int(board.get("h",60)))
	if not _tile(board.get("base","GRASS")) or not Check.name_key(board.get("theme","marsh")):return false
	for field in ["camera_start","target"]:
		if data.has(field) and not _cell(data[field]):return false
	if not data.get("gates",{}) is Dictionary or data.get("gates",{}).size()>256:return false
	_gates=data.get("gates",{})
	for gate in _gates:
		if not Check.name_key(gate) or not _cell(_gates[gate]):return false
	if not Check.items(data.get("decor",[]),2048) or not Check.items(data.get("terrain",[]),16384):return false
	for item in data.get("decor",[]):
		if not item is Array or item.size() not in [3,4,5]:return false
		if not Check.name_key(item[0]) or not _cell(item[1]) or not Check.number(item[2],.01,1024.):return false
		# 旧三项记录还包括战役的 forest、story_sign 等名称，由村寨的历史分支解释。
		# 新增的数值角度只适用于目录景物，不接受任意载入路径或在地图内拼装节点。
		if item.size()>=4:
			if not Scenery.known(item[0]):return false
			var inscribed:bool=item.size()==5
			if inscribed and (not Scenery.valid_caption(item[0],item[4]) or Scenery.caption_blank(item[4])):return false
			# -1 是有字路牌保留自动朝向的占位值，不能放宽成 -1 到 0 间的任意角度。
			if not Check.number(item[3],0.,Scenery.MAX_ANGLE):
				if not inscribed or not Check.number(item[3],Scenery.AUTO,Scenery.AUTO):return false
	for op in data.get("terrain",[]):
		if not _terrain(op):return false
	return true

func _person(row:Variant,group:bool)->bool:
	if not Check.object(row,["key","ref","gate","n"] if group else ["key","ref","faction","cell"]):return false
	if not Check.name_key(row.get("key")) or (row.key not in Defs.UNITS and row.key not in _custom):return false
	if group:
		if not Check.number(row.get("n",1),1.,MAX_GROUP,true):return false
		var gate:Variant=row.get("gate")
		if gate is String:
			if gate not in _gates and (not _editing or not Check.name_key(gate)):return false
		elif gate!=null and not _cell(gate):return false
	else:
		if not _faction(row.get("faction","LIANG")) or not _cell(row.get("cell")):return false
	var ref:Variant=row.get("ref","")
	if not ref is String:return false
	if ref!="":
		if not Check.name_key(ref) or ref in _refs:return false
		_refs[ref]=true
	_total+=int(row.get("n",1))
	return _total<=MAX_ROSTER

func _wave(row:Variant)->bool:
	if not Check.object(row,["groups","msg","delay","reinforce"]) or not Check.prose(row.get("msg","")):return false
	if not Check.number(row.get("delay",5),0.,86400.) or not Check.items(row.get("groups",[]),MAX_WAVE):return false
	var before:=_total
	for group in row.get("groups",[]):
		if not _person(group,true):return false
	var reinforcements:Variant=row.get("reinforce")
	if reinforcements!=null:
		if not Check.object(reinforcements,["msg","units"]) or not Check.prose(reinforcements.get("msg","")):return false
		if not Check.items(reinforcements.get("units",[]),MAX_WAVE):return false
		for unit in reinforcements.get("units",[]):
			if not _person(unit,false):return false
	return _total-before<=MAX_WAVE

func _conditions(rows:Variant)->bool:
	if not Check.items(rows,256):return false
	for row in rows:
		if not Check.object(row,["type","ref","t","msg"]) or not Check.prose(row.get("msg","")):return false
		if row.has("ref") and (not Check.name_key(row.ref) or (not _editing and row.ref not in _refs)):return false
		if row.has("t") and not Check.number(row.t,0.,86400.):return false
		match row.get("type"):
			"ref_dead","ref_alive":
				if not row.has("ref"):return false
			"kill_all","no_army","timer","survive_waves":continue
			_:return false
	return true

func _validate(data:Dictionary)->bool:
	var id:Variant=data.get("id","scenario")
	if not Check.name_key(id) or id in RESERVED:return false
	if not Check.prose(data.get("title",""),128) or not Check.prose(data.get("subtitle",""),512):return false
	for k in ["deploy_hint","start_msg","wave_gap_msg","top_status","win_msg","lose_msg"]:
		if data.has(k) and not Check.prose(data[k]):return false
	for k in ["economy","fog"]:
		if data.has(k) and not data[k] is bool:return false
	for k in ["start_gold","start_wood","pop_cap","hero_cap"]:
		if data.has(k) and not Check.number(data[k],0.,99999.,true):return false
	if not Check.number(data.get("start_age",3),1.,3.,true) or not Check.number(data.get("wave_gap",8),0.,86400.):return false
	if not _faction(data.get("wave_faction","GUAN")) or data.get("wave_mode","clear") not in ["clear","timed"]:return false
	if not Check.items(data.get("intro",[]),256) or not Check.items(data.get("waves",[]),1024):return false
	for line in data.get("intro",[]):
		if not Check.object(line,["who","key","text"]) or not Check.prose(line.get("text")) or not Check.prose(line.get("who",""),64):return false
		var key:Variant=line.get("key","")
		if not key is String or (key!="" and not Check.name_key(key)):return false
	if not _map(data) or not Overrides.validate(data):return false
	_custom=data.get("units",{})
	for unit in data.deploy:
		if not _person(unit,false):return false
	for wave in data.get("waves",[]):
		if not _wave(wave):return false
	return _conditions(data.get("win",[])) and _conditions(data.get("lose",[]))
