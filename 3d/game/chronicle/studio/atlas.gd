extends RefCounted
## 编辑里的坐标只以格为单位。打开时用正式关卡解释器计算地块。
## 笔画单独记录为一次事务，光标移动不复制整个关卡。
const Schema=preload("res://chronicle/scenarios/schema.gd")
const Scenery=preload("res://chronicle/scenarios/scenery80.gd")
const Check=preload("res://chronicle/scenarios/checks.gd")
const Scenario=preload("res://chronicle/core/levels/scenario.gd")
const Shelf=preload("res://chronicle/studio/shelf.gd")
const LIMIT:=80
const TILE_NAMES:=["深水","浅滩","沼泽","芦苇","草地","道路","林地","殿基","土丘","峭壁","街巷","广场","田垄","平原","栈桥"]
const THEMES:={"marsh":"水泊","plain":"平野","hills":"山地","town":"城镇"}
static var PROPS:Dictionary=Scenery.titles()
const KINDS:={"deploy":"开场","reinforce":"增援","decor":"景物","gate":"出兵口","camera_start":"开局镜头","target":"进攻目标"}
var cfg:Dictionary
var grid:PackedInt32Array
var shape:Vector2i
var base:int
var original:Array
var painted:bool
var undo:Array=[]
var redo:Array=[]
var revision:=0
var _next:=0
var _saved:=0
var _checked_revision:=-1
var _playable:=false
var file:=""
var stamp:=""
var issue:=""
var _before:={}
var _changed:=false
var _last:=Vector2i(-1,-1)
var _tile:=GameMap.T.GRASS
var _radius:=0

static func blank()->Dictionary:
	return {"id":"my_scenario","title":"我的关卡","subtitle":"","map":{"w":48,"h":48,"theme":"marsh","base":"GRASS"},
		"camera_start":[24,24],"start_age":3,"hero_cap":0,"economy":false,
		"start_gold":0,"start_wood":0,"pop_cap":0,"terrain":[],"decor":[],"intro":[],"deploy":[],
		"gates":{},"wave_faction":"GUAN","wave_gap":9.0,"start_msg":"","wave_gap_msg":"","waves":[]}

static func coords(a:Array)->Vector2i:
	return Vector2i(int(a[0]),int(a[1]))

static func pair(p:Vector2i)->Array:
	return [p.x,p.y]

static func _normalize(data:Dictionary)->void:
	for k in ["deploy","waves","decor"]:
		if not data.has(k):data[k]=[]
	if not data.has("gates"):data["gates"]={}
	if not data.has("map"):data["map"]={}
	data.map.merge({"w":60,"h":60,"theme":"marsh","base":"GRASS"})

func open(source:Dictionary,filename:="",opened_stamp:="",imported:=false)->bool:
	var valid:=Schema.draft(source)
	if valid.is_empty():
		issue="这份关卡不符合本地场景格式。"
		return false
	_normalize(valid)
	var stage:=Scenario.new()
	stage.data=valid
	var board:=GameMap.new()
	shape=Vector2i(stage.map_w(),stage.map_h())
	base=stage.map_base()
	board.init_map(shape.x,shape.y,stage.map_theme(),base)
	stage.paint_map(board)
	grid=board.grid
	board.free()
	original=valid.get("terrain",[])
	valid.erase("terrain")
	cfg=valid
	file=filename
	stamp=opened_stamp
	issue=""
	revision=0
	_next=0
	_saved=-1 if imported else 0
	_checked_revision=-1
	_playable=false
	painted=false
	_before={}
	_changed=false
	undo.clear()
	redo.clear()
	return true

func contains(p:Vector2i)->bool:
	return p.x>=0 and p.y>=0 and p.x<shape.x and p.y<shape.y

func terrain(p:Vector2i)->int:
	return grid[p.y*shape.x+p.x] if contains(p) else -1

func _operations()->Array:
	# 地形未改变时，完整保留椭圆、散布种子、路径等原始指令。
	if not painted:return original.duplicate(true)
	var ops:=[]
	var last:={}
	for y in shape.y:
		var x:=0
		var spans:={}
		while x<shape.x:
			var t:=grid[y*shape.x+x]
			var start:=x
			x+=1
			while x<shape.x and grid[y*shape.x+x]==t:x+=1
			if t==base:continue
			var key:=Vector3i(start,x-start,t)
			if last.has(key):
				var i:int=last[key]
				ops[i].h+=1
				spans[key]=i
			else:
				spans[key]=ops.size()
				ops.append({"op":"fill_rect","x":start,"y":y,"w":x-start,"h":1,"t":str(GameMap.T.find_key(t))})
		last=spans
	for i in ops.size():
		var rect:Dictionary=ops[i]
		if rect.w==1 and rect.h==1:ops[i]={"op":"set_cell","c":[rect.x,rect.y],"t":rect.t}
	return ops

func serialize()->Dictionary:
	var data:=cfg.duplicate(true)
	data["terrain"]=_operations()
	return data

func change_details(data:Dictionary,action:String)->bool:
	# 对话框拥有副本，只能修改非地图数据。地形的快照仍由此对象维护。
	var next:=data.duplicate(true)
	next.erase("terrain")
	if next.get("map")!=cfg.map:return fail("请在地图尺寸中调整地形。")
	_normalize(next)
	return _commit_data(next,action)

func save(copy:=false)->bool:
	end_stroke()
	var fresh:=copy or file.is_empty()
	var dest:=Shelf.next_file(str(cfg.get("title","")),copy) if fresh else file
	var result:=Shelf.store(serialize(),dest,"" if fresh else stamp)
	if not result.ok:return fail(result.message)
	file=result.file
	stamp=result.stamp
	_saved=revision
	_checked_revision=revision
	_playable=result.playable
	issue=""
	return true

func dirty()->bool:
	return _saved!=revision or _changed

func fail(text:String)->bool:
	issue=text
	return false

func _take()->Dictionary:
	return {"cfg":cfg,"shape":shape,"base":base,"painted":painted,"grid":grid,"revision":revision}

func _restore(snapshot:Dictionary)->void:
	cfg=snapshot.cfg
	shape=snapshot.shape
	base=snapshot.base
	painted=snapshot.painted
	grid=snapshot.grid
	revision=snapshot.revision

func _push(snapshot:Dictionary,action:String)->void:
	undo.append([snapshot,action])
	if undo.size()>LIMIT:undo.pop_front()
	redo.clear()
	_next+=1
	revision=_next
	issue=""

func _commit_data(next:Dictionary,action:String)->bool:
	end_stroke()
	issue=""
	if next==cfg:return true
	var valid:=Schema.draft(next)
	if valid.is_empty():return fail("无法应用，请检查单位代号、兵力和地图边界。")
	_push(_take(),action)
	cfg=valid
	return true

func step(forward:=false)->String:
	end_stroke()
	var src:=redo if forward else undo
	if src.is_empty():return ""
	var item:Array=src.pop_back()
	var dst:=undo if forward else redo
	dst.append([_take(),item[1]])
	_restore(item[0])
	issue=""
	return item[1]

func begin_stroke(tile:int,radius:int)->void:
	end_stroke()
	if tile<0 or tile>=GameMap.T.size():return
	_before=_take()
	_changed=false
	_tile=tile
	_radius=clampi(radius,0,3)
	_last=Vector2i(-1,-1)

func _stamp(p:Vector2i)->void:
	for y in range(maxi(0,p.y-_radius),mini(shape.y,p.y+_radius+1)):
		for x in range(maxi(0,p.x-_radius),mini(shape.x,p.x+_radius+1)):
			var i:=y*shape.x+x
			if grid[i]!=_tile:
				# Packed arrays are shared by reference. Preserve the snapshots
				# used by cancel, undo and redo. Empty strokes need no copy.
				if not _changed:grid=grid.duplicate()
				grid[i]=_tile
				_changed=true
				painted=true

func stroke(p:Vector2i)->void:
	if _before.is_empty():return
	if not contains(p):
		_last=Vector2i(-1,-1)
		return
	if _last.x<0:
		_stamp(p)
	else:
		var count:=maxi(absi(p.x-_last.x),absi(p.y-_last.y))
		for i in range(1,count+1):
			_stamp(Vector2i(Vector2(_last).lerp(Vector2(p),float(i)/count).round()))
	_last=p

func end_stroke(cancel:=false)->void:
	if _before.is_empty():return
	if cancel:_restore(_before)
	elif _changed:_push(_before,"绘制"+TILE_NAMES[_tile])
	_before={}
	_changed=false

func fill(start:Vector2i,tile:int)->void:
	if not contains(start) or terrain(start)==tile:return
	begin_stroke(tile,0)
	if _before.is_empty():return
	var source:=terrain(start)
	var queue:Array[Vector2i]=[start]
	_stamp(start)
	while not queue.is_empty():
		var q:Vector2i=queue.pop_back()
		for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var p:Vector2i=q+dir
			if terrain(p)==source:
				_stamp(p)
				queue.append(p)
	end_stroke()

func rectangle(a:Vector2i,b:Vector2i,tile:int)->void:
	if not contains(a) or not contains(b):return
	begin_stroke(tile,0)
	if _before.is_empty():return
	for y in range(mini(a.y,b.y),maxi(a.y,b.y)+1):
		for x in range(mini(a.x,b.x),maxi(a.x,b.x)+1):_stamp(Vector2i(x,y))
	end_stroke()

func dimensions(size:Vector2i,theme:String,tile:int,title:="")->bool:
	end_stroke()
	if size.x<8 or size.y<8 or size.x>128 or size.y>128 or tile<0 or tile>=GameMap.T.size():
		return fail("边长应为 8 到 128 格。")
	var next:=cfg.duplicate()
	# One confirmation creates one undo entry, including a simultaneous rename.
	if title!="":
		if not Check.prose(title,128) or title.strip_edges().is_empty():return fail("请填写有效的地图名称，不含链接和路径。")
		next["title"]=title.strip_edges()
	next["map"]={"w":size.x,"h":size.y,"theme":theme,"base":str(GameMap.T.find_key(tile))}
	if Schema.draft(next).is_empty():
		return fail("新边界会裁掉物件、镜头或波次坐标，请先将它们移回图内。")
	if shape==size and base==tile:
		return _commit_data(next,"地图名称与风貌")
	var larger:=PackedInt32Array()
	larger.resize(size.x*size.y)
	larger.fill(tile)
	for y in mini(shape.y,size.y):
		for x in mini(shape.x,size.x):
			var value:=grid[y*shape.x+x]
			if value!=base:larger[y*size.x+x]=value
	_push(_take(),"调整地图")
	cfg=next
	grid=larger
	shape=size
	base=tile
	painted=true
	return true

static func _reinforcements(wave:Dictionary)->Array:
	var group:Variant=wave.get("reinforce")
	return group.get("units",[]) if group is Dictionary else []

static func _unit_index(rows:Array,who:String,wave:int,out:Array)->void:
	for i in rows.size():
		var row:Dictionary=rows[i]
		out.append({"kind":who,"wave":wave,"index":i,"cell":coords(row.cell),"key":row.key,
			"ref":row.get("ref",""),"faction":str(row.get("faction","LIANG")).to_upper()})

func markers()->Array:
	var out:=[]
	for k in ["camera_start","target"]:
		if cfg.has(k):out.append({"kind":k,"cell":coords(cfg[k]),"key":""})
	for k in cfg.gates:
		out.append({"kind":"gate","cell":coords(cfg.gates[k]),"key":k})
	for i in cfg.decor.size():
		var elem:Array=cfg.decor[i]
		var marker:={"kind":"decor","cell":coords(elem[1]),"index":i,"key":elem[0],"scale":float(elem[2]),
			"angle":float(elem[3]) if elem.size()>=4 else Scenery.AUTO}
		if Scenery.caption_limit(elem[0])>0:marker["caption"]=elem[4] if elem.size()==5 else ""
		out.append(marker)
	for i in cfg.waves.size():
		_unit_index(_reinforcements(cfg.waves[i]),"reinforce",i,out)
	_unit_index(cfg.deploy,"deploy",-1,out)
	return out

func references()->Dictionary:
	var refs:={}
	var groups:=[cfg.deploy]
	for wave in cfg.waves:
		groups.append(wave.get("groups",[]))
		groups.append(_reinforcements(wave))
	for group in groups:
		for u in group:
			if u.get("ref","")!="":refs[u.ref]=u.key
	return refs

func required_gates()->Array:
	var gates:=[]
	for wave in cfg.waves:
		for g in wave.get("groups",[]):
			if g.get("gate") is String and g.gate not in gates:gates.append(g.gate)
	return gates

func missing()->String:
	if cfg.deploy.is_empty():return "请先放置至少一个开场单位。"
	for i in cfg.waves.size():
		for group in cfg.waves[i].get("groups",[]):
			if group.get("gate") is String and not cfg.gates.has(group.gate):
				return Localize.text("第 %d 波缺少出兵口「%s」，请在图上指定位置。") % [i+1,group.gate]
	var refs:=references()
	for side in ["win","lose"]:
		for rule in cfg.get(side,[]):
			if rule.has("ref") and not refs.has(rule.ref):
				return Localize.text("%s条件引用的代号「%s」尚未分配给单位。") % [Localize.text("获胜" if side=="win" else "失败"),rule.ref]
	return ""

func readiness()->String:
	# The expensive placement check belongs to play/save. A closed set of
	# references alone does not guarantee that a group has a place to spawn.
	if not _changed and revision==_checked_revision:return "可试玩" if _playable else "草稿"
	return "待试玩" if missing().is_empty() else "草稿"

func preview()->Dictionary:
	end_stroke()
	_checked_revision=revision
	_playable=false
	issue=missing()
	if not issue.is_empty():return {}
	var report:={}
	var data:=Schema.prepare(serialize(),report)
	_playable=not data.is_empty()
	if not _playable:issue=Schema.explain(report)
	return data

func place(kind:String,key:String,p:Vector2i,faction:="LIANG",wave:=0,amount:=64.,angle:=Scenery.AUTO,caption:="")->bool:
	if not contains(p):return fail("请在地图内落点。")
	var next:=cfg.duplicate(true)
	match kind:
		"deploy","reinforce":
			var list:Array=next.deploy
			if kind=="reinforce":
				if wave<0 or wave>=next.waves.size():return fail("请选择要增援的波次。")
				var w:Dictionary=next.waves[wave]
				if not w.get("reinforce") is Dictionary:w["reinforce"]={}
				if not w.reinforce.has("units"):w.reinforce["units"]=[]
				list=w.reinforce.units
			for u in list:
				if coords(u.cell)==p:return fail("该批次的此格已有单位，可用选取工具拖动。")
			var item:={"key":key,"faction":faction,"cell":pair(p)}
			var spec:Dictionary=Defs.UNITS.get(key,{}).merged(cfg.get("units",{}).get(key,{}),true)
			if kind=="deploy" and faction=="LIANG" and (spec.get("is_main_base",false) or (spec.get("building",false) and not spec.get("produces",[]).is_empty())) and not references().has("hall"):
				item["ref"]="hall"
			list.append(item)
		"decor":
			if not Scenery.known(key):return fail("请先选择景物。")
			var record:=[key,pair(p),amount]
			if not _apply_details(record,angle,caption):return false
			next.decor.append(record)
		"gate":
			if not Check.name_key(key):return fail("出兵口名称限中英文、数字、短线和下划线。")
			next.gates[key]=pair(p)
		"camera_start","target":next[kind]=pair(p)
		_:return fail("请先选择工具。")
	return _commit_data(next,"放置"+str(KINDS[kind]))

func _has(m:Dictionary)->bool:
	return not m.is_empty() and markers().has(m)

func _list(next:Dictionary,m:Dictionary)->Array:
	match m.kind:
		"decor":return next.decor
		"deploy":return next.deploy
		"reinforce":return _reinforcements(next.waves[m.wave])
	return []

func move(m:Dictionary,p:Vector2i)->bool:
	if not contains(p) or not _has(m):return fail("请重新选择图内物件。")
	if p==m.cell:return true
	var next:=cfg.duplicate(true)
	match m.kind:
		"camera_start","target":next[m.kind]=pair(p)
		"gate":next.gates[m.key]=pair(p)
		"deploy","reinforce":
			var list:=_list(next,m)
			for u in list:
				if coords(u.cell)==p:return fail("这格已有同批次单位。")
			list[m.index]["cell"]=pair(p)
		"decor":next.decor[m.index][1]=pair(p)
	return _commit_data(next,"移动"+str(KINDS[m.kind]))

func remove(m:Dictionary)->bool:
	if not _has(m):return fail("请选择需要移除的物件。")
	var next:=cfg.duplicate(true)
	match m.kind:
		"camera_start","target":next.erase(m.kind)
		"gate":next.gates.erase(m.key)
		_:_list(next,m).remove_at(m.index)
	return _commit_data(next,"移除"+str(KINDS[m.kind]))

func update_unit(m:Dictionary,ref:String,side:String)->bool:
	if m.get("kind") not in ["deploy","reinforce"] or not _has(m):return fail("请重新选择要修改的单位。")
	if not ref.is_empty():
		if not Check.name_key(ref):return fail("代号限中英文、数字、短线和下划线。")
		if m.ref!=ref and references().has(ref):return fail("此代号已被另一名单位使用。")
	var next:=cfg.duplicate(true)
	var item:Dictionary=_list(next,m)[m.index]
	item["faction"]=side
	if ref.is_empty():
		item.erase("ref")
	else:
		item["ref"]=ref
		if not m.ref.is_empty() and m.ref!=ref:
			for section in ["win","lose"]:
				for rule in next.get(section,[]):
					if rule.get("ref")==m.ref:rule["ref"]=ref
	return _commit_data(next,"修改阵营和代号")

func rename_gate(m:Dictionary,key:String)->bool:
	if m.get("kind")!="gate" or not _has(m):return fail("请重新选择出兵口。")
	if not Check.name_key(key):return fail("名称限中英文、数字、短线和下划线。")
	if m.key==key:return true
	if cfg.gates.has(key):return fail("已有此名称的出兵口。")
	var next:=cfg.duplicate(true)
	next.gates[key]=next.gates[m.key]
	next.gates.erase(m.key)
	for wave in next.waves:
		for g in wave.get("groups",[]):
			if g.get("gate")==m.key:g["gate"]=key
	return _commit_data(next,"出兵口改名")

# 可选字段一起构造，避免旋转丢字、去字丢掉明确的 0°，也不把 -1 写进旧四项记录。
func _apply_details(record:Array,angle:float,caption:Variant=null)->bool:
	var key:String=record[0]
	if angle!=Scenery.AUTO:
		if not Check.number(angle,0.,Scenery.MAX_ANGLE):return fail("景物朝向应在 0° 到 359° 之间。")
		if not Scenery.known(key):return fail("旧场景的特殊景物仅支持自动朝向。")
	if caption==null:caption=record[4] if record.size()==5 else ""
	if not caption is String:return fail("题字应为单行纯文本。")
	if not caption.is_empty():
		var limit:=Scenery.caption_limit(key)
		if limit==0:return fail("仅木告示牌和告示柱支持题字。")
		if not Scenery.valid_caption(key,caption):return fail("题字限单行 %d 字以内，不能包含控制字符、标签或路径。"%limit)
		if Scenery.caption_blank(caption):caption=""
	record.resize(3)
	if angle!=Scenery.AUTO or not caption.is_empty():record.append(angle)
	if not caption.is_empty():record.append(caption)
	return true

func rotate_decor(m:Dictionary,angle:float)->bool:
	if m.get("kind")!="decor" or not _has(m):return fail("请重新选择景物。")
	var next:=cfg.duplicate(true)
	if not _apply_details(next.decor[m.index],angle):return false
	return _commit_data(next,"旋转景物")

func set_decor_caption(m:Dictionary,caption:String)->bool:
	if m.get("kind")!="decor" or not _has(m):return fail("请重新选择景物。")
	if Scenery.caption_limit(m.key)==0:return fail("仅木告示牌和告示柱支持题字。")
	var next:=cfg.duplicate(true)
	if not _apply_details(next.decor[m.index],m.angle,caption):return false
	return _commit_data(next,"修改题字")

# 旧调用只改大小。属性面板同时调整朝向和题字时，所有更改一起撤销。
func scale_decor(m:Dictionary,value:float,angle:=-2.,caption:Variant=null)->bool:
	if m.get("kind")!="decor" or not _has(m):return fail("请重新选择景物。")
	var next:=cfg.duplicate(true)
	next.decor[m.index][2]=value
	if not _apply_details(next.decor[m.index],m.angle if angle==-2. else angle,caption):return false
	if caption!=null:return _commit_data(next,"调整景物和题字")
	return _commit_data(next,"调整景物大小" if angle==-2. else "调整景物大小和朝向")
