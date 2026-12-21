extends RefCounted

## 驻守战只允许从建筑的四条外沿到达地面。地图最近空格可能恰好在另一侧
## 城墙、沟渠或冰墙后面。位置合法时沿用原有出口与一次偏移抽取。
const NONE := Vector2i(-1,-1)
const SIDES := [Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP]

static func _edges(board, center:Vector2i, half:int) -> Array[Vector2i]:
	var cells:Array[Vector2i]=[]
	for direction:Vector2i in SIDES:
		var face:=center+direction*(half+1)
		var along:=Vector2i(-direction.y,direction.x)
		for i in range(-half,half+1):
			var c:=face+along*i
			if board.is_open_cell(c):cells.append(c)
	return cells

static func sealed(fort) -> bool:
	# 主动拆除通常仍按楼在时的出口落位。仅四面都封死才需要先释放地基。
	var board=fort.map
	return _edges(board,board.world_to_cell(fort.position),int(fort.get_meta("fhalf",1))).is_empty()

static func _cleared(board, center:Vector2i, half:int) -> Array[Vector2i]:
	# 拆除与倒塌均先释放本座地基。四面被封死时，人员仍能回到原地基，
	# 不因门外没有路而跟着已消失的建筑留在隐藏状态。
	var cells:Array[Vector2i]=[]
	for y in range(center.y-half,center.y+half+1):
		for x in range(center.x-half,center.x+half+1):
			var c:=Vector2i(x,y)
			if board.is_open_cell(c):cells.append(c)
	return cells

static func _reachable(board, from:Array[Vector2i], to:Vector2i) -> bool:
	if to.x<0:return false
	if to in from:return true
	var goal:Vector2=board.cell_to_world(to)
	for c:Vector2i in from:
		if board._segment_open(board.cell_to_world(c),goal):return true
	return false

static func _fallback(actor, cells:Array[Vector2i], target:Vector2i) -> Vector2i:
	# 只在旧落点无效或倒塌后完全被围住时分散。单格出口依旧允许整组通过，
	# 后续避让归原移动逻辑。相同分数按固定顺序取格，不再次抽随机数。
	var board=actor.map
	var occupied:={}
	for u in actor.battle.units:
		if not is_instance_valid(u) or u==actor or u.garrisoned or u.is_building or u.is_resource or u.hp<=0.:
			continue
		if u.movement_profile!="land" or u.story_outcome!="":continue
		var at:Vector2i=board.world_to_cell(u.position)
		occupied[at]=int(occupied.get(at,0))+1
	var best:=NONE
	var cost:=INF
	for c:Vector2i in cells:
		var score:=Vector2(c-target).length_squared()+1024.*int(occupied.get(c,0))
		if score<cost:
			cost=score
			best=c
	return best

static func choose(actor, fort, forced:bool) -> Vector2i:
	var board=actor.map
	var center:Vector2i=board.world_to_cell(fort.position)
	var half:=int(fort.get_meta("fhalf",1))
	var faces:=_edges(board,center,half)
	var ground:Array[Vector2i]=[]
	if forced:ground=_cleared(board,center,half)
	if faces.is_empty() and ground.is_empty():return NONE
	var draw:Dictionary=actor._gameplay_randi_range_checked(-2,2)
	if not draw.ok:return NONE
	return landing(actor,center,half,faces,ground,int(draw.value))

static func landing(actor, center:Vector2i, half:int, faces:Array[Vector2i], ground:Array[Vector2i], dx:int) -> Vector2i:
	var target:=center+Vector2i(dx,half+1)
	if faces.is_empty():return _fallback(actor,ground,target)
	var board=actor.map
	var original:Vector2i=board.nearest_open(target)
	if _reachable(board,faces,original) or _reachable(board,ground,original):return original
	return _fallback(actor,faces,target)

# The ordinary separation solver ignores a pair with identical centers:
# its normalized direction has zero length. Seed only a duplicate landing
# with a subpixel direction inside the same cell. The usual march and wall
# tests then resolve the pair, including in the packed crowd solver.
static func origin(actor, cell:Vector2i) -> Vector2:
	var center:Vector2=actor.map.cell_to_world(cell)
	var close:Array[Vector2]=[]
	for u in actor.battle.units:
		if u==actor or not is_instance_valid(u) or u.hp<=0. or u.garrisoned or u.is_building:continue
		if u.movement_profile==actor.movement_profile and center.distance_squared_to(u.position)<.16:
			close.append(u.position)
	if not close.has(center):return center
	for i in 16:
		var at:=center+Vector2.RIGHT.rotated(i*2.39996323)*.2
		var available:=true
		for other in close:
			if at.distance_squared_to(other)<.0004:
				available=false
				break
		if available and actor.map._segment_open(center,at,actor.movement_profile):return at
	return center
