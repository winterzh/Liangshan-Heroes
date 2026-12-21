extends RefCounted
## 仅在 Schema 完成类型、尺寸、地形工作量和总人数校验后运行。
## 重放自定义场景的占格顺序，不创建战局，不推进随机流或加载场景指定的资源。
const Scenario=preload("res://chronicle/core/levels/scenario.gd")

# GameMap.nearest_open clamps the request then searches the entire board by
# increasing Chebyshev radius, breaking ties in row-major order. A mobile unit
# never reserves its landing cell. Only a tree needs the actual nearest point.
class Sites:
	var rows:Array[Array]=[]
	var remaining:=0
	var initial:=0
	var _trees:Array[Vector2i]=[]

	func build(tiles:PackedInt32Array,w:int,h:int,allowed:PackedByteArray)->void:
		rows.clear()
		_trees.clear()
		remaining=0
		for y in h:
			var row:=[]
			for x in w:
				if allowed[tiles[y*w+x]]:row.append(x)
			rows.append(row)
			remaining+=row.size()
		initial=remaining

	# 一棵树恰好占一格。只有后续建筑会覆盖树的实际位置。
	# 暂存先后顺序，连续林木或最后一座建筑之后只需核对余量。
	func available()->bool:
		return remaining>_trees.size()

	func plant(at:Vector2i)->void:
		_trees.append(at)

	func cover(at:Vector2i,half:int)->void:
		for tree in _trees:take_nearest(tree)
		_trees.clear()
		for y in range(maxi(0,at.y-half),mini(rows.size(),at.y+half+1)):
			var row:=rows[y]
			var x:=row.bsearch(at.x-half)
			while x<row.size() and row[x]<=at.x+half:
				row.remove_at(x)
				remaining-=1

	func take_nearest(at:Vector2i)->Vector2i:
		if not remaining:return Vector2i(-1,-1)
		var home:=rows[at.y].bsearch(at.x)
		if home<rows[at.y].size() and rows[at.y][home]==at.x:
			rows[at.y].remove_at(home)
			remaining-=1
			return at
		# Each row is sorted. The two neighbours of x determine the first
		# reachable ring in that row. A tie keeps the smaller y, then x.
		var best:=2147483647
		var first:=-1
		for y in rows.size():
			var dy:=absi(y-at.y)
			var row:=rows[y]
			if dy>=best or row.is_empty():continue
			var i:=row.bsearch(at.x)
			var dx:int=row[i]-at.x if i<row.size() else best
			if i>0:dx=mini(dx,at.x-row[i-1])
			var ring:=maxi(dx,dy)
			if ring<best:
				first=y
				best=ring
		var index:=rows[first].bsearch(at.x-best)
		var found:=Vector2i(rows[first][index],first)
		rows[first].remove_at(index)
		remaining-=1
		return found

var _level:=Scenario.new()
var _land:=Sites.new()
var _water:=Sites.new()
var _defs:Dictionary={}

func _build(data:Dictionary)->void:
	_level.data=data
	var board:=GameMap.new()
	board.init_map(_level.map_w(),_level.map_h(),_level.map_theme(),_level.map_base())
	_level.paint_map(board)
	# A scenario has no campaign terrain patch or defense clearance. Use the
	# same two solidity tests as GameMap.bake without building five A* grids.
	var land:=PackedByteArray()
	var water:=PackedByteArray()
	for t in GameMap.T.size():
		land.append(int(not GameMap.INFO[t].solid))
		water.append(int(t==GameMap.T.WATER))
	_land.build(board.grid,board.w,board.h,land)
	_water.build(board.grid,board.w,board.h,water)
	board.free()
	# Per-field merge like Defs.merge_into. Only read the resulting rows.
	_defs=Defs.UNITS.duplicate()
	var overrides:Dictionary=data.get("units",{})
	for key in overrides:
		_defs[key]=_defs.get(key,{}).merged(overrides[key],true)

func _check(list:Array,source:String,wave:int,report:Dictionary)->bool:
	var group:=source=="group"
	for i in list.size():
		var row:Dictionary=list[i]
		var definition:Dictionary=_defs[row.key]
		var resource:=definition.has("res_kind")
		if not group and definition.get("building",false) and not resource:
			# spawn_at pins buildings even to solid terrain. Captives don't
			# register a footprint. A clipped/overlapping footprint is legal.
			if not definition.get("captive",false):
				var center:=_level._cell(row.cell)
				var half:=GameMap.footprint_half_for(float(definition.get("radius",24)))
				_land.cover(center,half)
				_water.cover(center,half)
			continue
		var by_water:bool=definition.get("movement_profile","land")=="water"
		var sites:=_water if by_water else _land
		if not sites.available():
			var origin:=_level._resolve_gate(row.get("gate"),_level.data.get("gates",{})) if group else _level._cell(row.cell)
			var profile:="water" if by_water else "land"
			report.merge({"code":profile+"_full" if sites.initial else "no_"+profile,
				"profile":profile,"source":source,"wave":wave,"index":i,"key":row.key,"cell":origin,
				"name":definition.get("name",row.key),"custom_name":_level.data.get("units",{}).get(row.key,{}).has("name")})
			return false
		# spawn_group always calls nearest_open(gate + jitter), even for
		# buildings. None of its members reserve cells in a scenario.
		# spawn_at calls nearest_open for both resources. Only wood blocks.
		if not group and definition.get("res_kind","")=="wood":
			sites.plant(_level._cell(row.cell))
	return true

func validate(data:Dictionary,report:Dictionary)->bool:
	report.clear()
	_build(data)
	if not _check(data.deploy,"deploy",-1,report):return false
	var waves:Array=data.get("waves",[])
	for i in waves.size():
		var wave:Dictionary=waves[i]
		if not _check(wave.get("groups",[]),"group",i,report):return false
		var support:Variant=wave.get("reinforce")
		if support!=null and not _check(support.get("units",[]),"reinforce",i,report):return false
	return true
