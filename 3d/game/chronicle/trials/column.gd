extends RefCounted
## 闯关援军只在临时路网上绕开同伴，不把友军写入战场封路表。
const Board=preload("res://chronicle/trials/level.gd")
const SAMPLE:=9
var _lanes:=AStarGrid2D.new()
var _revision:=-1
var _sampled:=-100
var _used:={}
var _posted:={}
var _muster:={}

func reserve(run)->void:
	_muster.clear()
	for v:SagaUnit in run.battle.units:
		if is_instance_valid(v) and v.hp>0. and not v.garrisoned:
			_occupy(v.position,v.radius)

func _occupy(p:Vector2,radius:float)->void:
	var cell:=Vector2i((p/GameMap.CELL).floor())
	if not _muster.has(cell):_muster[cell]=[]
	_muster[cell].append(Vector3(p.x,p.y,radius))

func _fits(p:Vector2,radius:float)->bool:
	var cell:=Vector2i((p/GameMap.CELL).floor())
	for y in range(cell.y-1,cell.y+2):
		for x in range(cell.x-1,cell.x+2):
			var neighbors=_muster.get(Vector2i(x,y))
			if neighbors==null:continue
			for body:Vector3 in neighbors:
				var gap:=body.z+radius+1.
				if p.distance_squared_to(Vector2(body.x,body.y))<gap*gap:return false
	return true

# 同一批在出生前排好队。被墙或营界挤到同一点时，往两肩和后排找空位，不消耗阵图随机数。
func slot(run,model:String,spot:Vector2,heading:Vector2,fixed_post:bool)->Vector2:
	var radius:=float(Defs.UNITS[model].get("radius",11.))
	var goal:Vector2=run.ground(spot)
	var at:=Board.logic(goal)
	if fixed_post or _fits(at,radius):
		_occupy(at,radius)
		return goal
	var grid:GameMap=run.battle.map
	var side:=heading.orthogonal()
	for ring in range(1,10):
		for i in 6*ring:
			var point:=at+side.rotated(PI*i/(3.*ring))*ring*27.
			if not grid.is_open_world(point) or not _fits(point,radius):continue
			var p:=Board.meters(point)
			if not p.is_equal_approx(run.room.clamp_point(p)):continue
			_occupy(point,radius)
			return p
	_occupy(at,radius)
	return goal

# 只在确实受阻时标记前排。正在射击的远程兵与架阵的旗官比行军中的同伴更值得绕开。
func _costs(run,grid:GameMap,step:int)->void:
	if _revision!=grid.navigation_revision():
		_posted.clear()
		_revision=grid.navigation_revision()
		_lanes.region=grid.astar_guan.region
		_lanes.cell_size=grid.astar_guan.cell_size
		_lanes.offset=grid.astar_guan.offset
		_lanes.diagonal_mode=grid.astar_guan.diagonal_mode
		_lanes.update()
		for y in grid.h:
			for x in grid.w:
				var c:=Vector2i(x,y)
				_lanes.set_point_solid(c,not grid.is_open_cell(c))
	elif step-_sampled<SAMPLE:return
	_sampled=step
	for tile:Vector2i in _posted:_lanes.set_point_solid(tile,false)
	_posted.clear()
	for c:Vector2i in _used:_lanes.set_point_weight_scale(c,1.)
	_used.clear()
	for e in run.enemies:
		if e.boss or not is_instance_valid(e.unit) or e.unit.hp<=0.:continue
		var v:SagaUnit=e.unit
		var p:=v.position
		var tile:=grid.world_to_cell(p)
		var steady:=v.protects_position()
		if steady and v.is_ranged and grid.is_open_cell(tile):
			_posted[tile]=true
			_lanes.set_point_solid(tile,true)
		for y in range(maxi(0,tile.y-1),mini(grid.h,tile.y+2)):
			for x in range(maxi(0,tile.x-1),mini(grid.w,tile.x+2)):
				var c:=Vector2i(x,y)
				var d:=grid.cell_to_world(c).distance_squared_to(p)
				if d>30.*30.:continue
				var cost:float=(7. if steady else .85)*(1. if d<22.*22. else .43)
				_used[c]=_used.get(c,1.)+cost
	for c:Vector2i in _used:_lanes.set_point_weight_scale(c,_used[c])

# 追兵常被两个已经站定的射手夹在同一格内。先找一段身体真能迈出的路，允许侧退一步。
func _free_shoulder(u:SagaUnit,goal:Vector2)->Vector2:
	var start:=u.position
	var holders:Array[SagaUnit]=[]
	var crowded:=false
	for v:SagaUnit in u.battle.units_near(start,72.):
		if v==u or v.faction!=u.faction or not v.is_ranged or v.hp<=0. or not v.protects_position():continue
		holders.append(v)
		if start.distance_squared_to(v.position)<35.*35.:crowded=true
	if not crowded:return start
	var front:=start.direction_to(goal)
	for span:float in [44.,27.]:
		for i in 16:
			var angle:=PI/8.*ceilf(i*.5)*(1. if (u.entity_id+i)%2 else -1.)
			var point:=start+front.rotated(angle)*span
			if not u.map.body_open(start,point,u.movement_profile,u.radius):continue
			var tile:=u.map.world_to_cell(point)
			if _posted.has(tile):continue
			var free:=true
			for v in holders:
				var gap:=minf(start.distance_to(v.position),u.radius+v.radius+2.)
				if Geometry2D.get_closest_point_to_segment(v.position,start,point).distance_to(v.position)<gap-.05:
					free=false
					break
			if free:return point
	return start

func _detour(run,u:SagaUnit,goal:Vector2,step:int)->void:
	var grid:=u.map
	_costs(run,grid,step)
	var elbow:=_free_shoulder(u,goal)
	var start:=grid.world_to_cell(elbow)
	var end:=grid.world_to_cell(goal)
	if not grid.is_open_cell(start) or not grid.is_open_cell(end):return
	# 弓手抵住两侧时不能硬挤斜角。起终点同格仍允许向外迈步，找不到绕路则保留原路。
	if _posted.has(start):_lanes.set_point_solid(start,false)
	if _posted.has(end):_lanes.set_point_solid(end,false)
	var cells:=_lanes.get_id_path(start,end)
	if _posted.has(start):_lanes.set_point_solid(start,true)
	if _posted.has(end):_lanes.set_point_solid(end,true)
	if cells.size()<3:return
	# 只借道最前面的几格，此后接回普通寻路。每步仍由战场按正常速度、碰撞和控制状态执行。
	var lane:=PackedVector2Array()
	if elbow!=u.position:lane.append(elbow)
	var corner:=mini(cells.size()-2,4)
	for i in range(1,corner+1):
		if i<corner and cells[i]-cells[i-1]==cells[i+1]-cells[i]:continue
		lane.append(grid.cell_to_world(cells[i]))
	var rest:=grid.find_path(lane[-1],goal,u.faction,u.movement_profile)
	if rest.is_empty():return
	lane.append_array(rest)
	u._path=lane
	u._path_i=0
	if u._state==SagaUnit.ST_CHASE:
		u._repath=1.25
		u._chase_t=.0

# 两名弓手与墙角有时会夹出封闭小袋，单靠后排重寻无法脱身。只让刚射完、
# 能在下次开弓前到达新射位的自动射手让出一条缝。走位仍走正常移动令。
func _make_room(run,walker:SagaUnit,goal:Vector2,step:int)->bool:
	var bodies:Array=walker.battle.units_near(walker.position,78.)
	var best:SagaUnit
	var spot:=Vector2.ZERO
	var high:=-INF
	var forward:=walker.position.direction_to(goal)
	for v:SagaUnit in bodies:
		if v.faction!=walker.faction or not v.is_ranged or v.is_hero or v.hp<=0. or v.passive:continue
		if v._state!=SagaUnit.ST_CHASE or v._chase_intent!=SagaUnit.CHASE_AMOVE:continue
		if v.stance!=SagaUnit.STANCE_AGGRO or v._fixed_position() or not v._pending_done or v._action_queue_busy():continue
		var away:=v.position-walker.position
		if away.length_squared()>35.*35. or not is_instance_valid(v._target) or v._target.hp<=0. or not v._at_attack_position():continue
		var row:Dictionary=run._by_id.get(v.entity_id,{})
		if not row or step<int(row.get("give_way_after",0)):continue
		var span:=minf(31.,(v._cd-.48)*v.current_move_speed(v.position))
		if span<v.radius*1.6:continue
		var target:=v._target
		var reach:=v.strike_reach(target)
		var radial:=away.normalized()
		# 紧贴墙角时两人的脚下圆盘可能已经重合。能退出碰撞圈、再空出一步即可。
		var clearance:=v.radius+walker.radius*1.72
		for i in 24:
			var dir:=radial.rotated(TAU*i/24.)
			var p:=v.position+dir*span
			var gap:=p.distance_to(walker.position)
			if gap<clearance or p.distance_to(target.position)>reach-2.:continue
			if not v.map.body_open(v.position,p,v.movement_profile,v.radius):continue
			var score:=radial.dot(forward)*23.+gap+dir.dot(forward)*4.
			if score<=high:continue
			var free:=true
			for other:SagaUnit in bodies:
				if other==v or other==walker or other.hp<=0.:continue
				var distance:=minf(other.position.distance_to(v.position),v.radius+other.radius+1.)
				if Geometry2D.get_closest_point_to_segment(other.position,v.position,p).distance_to(other.position)<distance-.15:
					free=false
					break
			if free:
				high=score
				best=v
				spot=p
	if best==null:return false
	best.order_move(spot)
	var bow:Dictionary=run._by_id[best.entity_id]
	bow.give_way_after=step+150
	bow.rejoin=step+30
	return true

# 近战连续六个采样间隔仍在同一小块地上才考虑动射手。近身排队、减速或控制不触发。
func _pin(run,e:Dictionary,goal:Vector2,step:int)->void:
	var v:SagaUnit=e.unit
	if v.is_ranged:return
	var start:Vector2=e.get("anchor",Vector2.INF)
	if v.position.distance_squared_to(goal)<96.*96. or v.temp_speed<1. or v.position.distance_squared_to(start)>23.*23.:
		e.anchor=v.position
		e.anchor_time=step
	elif step-int(e.anchor_time)>=SAMPLE*6:
		if _make_room(run,v,goal,step):
			e.anchor_time=step
			e.bypass_at=step+27
			var path:=v.map.find_path(v.position,goal,v.faction,v.movement_profile)
			if not path.is_empty():
				v._path=path
				v._path_i=0

# 冰墙和石墙有时把整间角落关死。不可达时只把路铺到墙外最近的可达格，
# 保留原追击目标。墙化后普通寻路会自己接上最后一段。
func _approach_wall(u:SagaUnit,goal:Vector2)->void:
	if u._path_i<u._path.size() or u.position.distance_squared_to(goal)<56.*56.:return
	var grid:=u.map
	var start:=grid.world_to_cell(u.position)
	var end:=grid.world_to_cell(goal)
	if not grid.is_open_cell(start) or not grid.is_open_cell(end):return
	var cells:=grid.astar_guan.get_id_path(start,end,true)
	if cells.size()<2 or cells[-1]==end:return
	var dest:=grid.cell_to_world(cells[-1])
	var path:=grid.find_path(u.position,dest,u.faction,u.movement_profile)
	if path.is_empty():return
	u._path=path
	u._path_i=0
	if u._state==SagaUnit.ST_CHASE:u._repath=.85

# 每人每九步测一次，按实体号错峰。只在正常移动不足预期一半且离交手圈较远时尝试借道。
func advance(run,e:Dictionary,step:int)->void:
	var u:SagaUnit=e.unit
	if (step+u.entity_id)%SAMPLE!=0:return
	var goal:Vector2=run.leader.unit.position
	var from:Vector2=e.get("march_from",Vector2.INF)
	e.march_from=u.position
	if u._fixed_position() or u.passive or u.stance in [SagaUnit.STANCE_HOLD,SagaUnit.STANCE_PASSIVE]:
		e.erase("anchor")
		return
	if e.has("rejoin"):
		if u._state==SagaUnit.ST_MOVE and step<int(e.rejoin) and u._cd>.38:return
		e.erase("rejoin")
		if u._state==SagaUnit.ST_MOVE:
			u.order_amove(goal)
			return
	if u._state==SagaUnit.ST_IDLE:
		u.order_amove(goal)
		if u._state==SagaUnit.ST_AMOVE and run.battle._ice_walls:_approach_wall(u,goal)
		return
	if u._state==SagaUnit.ST_CHASE:
		if not is_instance_valid(u._target) or u._target.hp<=0. or u._at_attack_position():
			e.erase("anchor")
			return
		if u._chase_intent not in [SagaUnit.CHASE_AMOVE,SagaUnit.CHASE_AUTO]:return
		goal=u._target.position
	elif u._state==SagaUnit.ST_AMOVE:
		if u._amove_dest.distance_squared_to(goal)>36.*36.:
			u.order_amove(goal)
			if run.battle._ice_walls:_approach_wall(u,goal)
			return
		# 刚才还够不到的目标已经贴身，不必等普通放弃追击的冷却结束。
		if u.chase_blocked(run.leader.unit) and u.position.distance_to(goal)<u.strike_reach(run.leader.unit)+6.:
			u._giveup_t=.0
			u._acq_t=.0
			return
	else:return
	if run.battle._ice_walls:_approach_wall(u,goal)
	_pin(run,e,goal,step)
	var pace:=u.current_move_speed(u.position)*SAMPLE/30.
	if not from.is_finite() or from.distance_to(u.position)>pace*.50 or u.position.distance_squared_to(goal)<56.*56.:return
	if step<int(e.get("bypass_at",0)):return
	e.bypass_at=step+SAMPLE*3
	_detour(run,u,goal,step)
