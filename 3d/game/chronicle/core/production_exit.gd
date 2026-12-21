extends RefCounted
## 只在训练完成时检查活动单位。寻路网格继续只存地形与静态占地。
## 一次完成多批时检查最新 units，不能借用上个物理帧的邻域缓存。
const INVALID:=Vector2i(-1,-1)

static func _free(b,c:Vector2i,radius:float)->bool:
	var pos:Vector2=b.map.cell_to_world(c)
	for u:SagaUnit in b.units:
		if not is_instance_valid(u) or u.hp<=0. or u.is_building or u.is_resource or u.garrisoned or u.story_outcome!="" or u.movement_profile!="land":continue
		var separation:=minf(u.radius,16.)+radius
		if u.position.distance_squared_to(pos)<separation*separation-.001:return false
	return true

static func land(b,building:SagaUnit,key:String,half:int)->Vector2i:
	var m:GameMap=b.map
	var center:Vector2i=building.get_meta("fcell",m.world_to_cell(building.position))
	var offset:=half+1
	var preferred:=center+Vector2i.ONE*offset
	if b.outposts:
		preferred=b.outposts.exit_cell(b,building,half)
		if preferred==INVALID:return INVALID
	var radius:=clampf(float(b._defs.get(key,{}).get("radius",12)),1.,16.)
	var dest:=preferred
	if not b.outposts and building.has_rally:
		dest=m.nearest_open_from(m.world_to_cell(building.rally),center)
	var best:=INVALID
	var score:=INF
	for y in range(-offset,offset+1):
		for x in range(-offset,offset+1):
			if absi(x)<offset and absi(y)<offset:continue
			var cell:=center+Vector2i(x,y)
			if not m.is_open_cell(cell):continue
			if absi(x)==offset and absi(y)==offset:
				if not m.is_open_cell(cell-Vector2i(signi(x),0)) or not m.is_open_cell(cell-Vector2i(0,signi(y))):continue
			var cost:=Vector2(cell-preferred).length_squared()
			if cost>=score or not _free(b,cell,radius):continue
			# 内河、寨墙会把出口分在两个区域。优先与原出口或集结点相通的一侧。
			if b.outposts:
				if cell!=preferred and not b.outposts.connected(cell,preferred):cost+=400.
			elif m.is_open_cell(dest) and dest!=cell and m.astar.get_id_path(cell,dest).is_empty():cost+=400.
			if cost<score:
				score=cost
				best=cell
				if score==0.:return best
	return best
