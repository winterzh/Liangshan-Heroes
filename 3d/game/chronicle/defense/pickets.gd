extends RefCounted
## Defense-specific field geometry. Never modify the walkable map just to
## preview a building. Distinct from formation placement on ordinary maps.
const Layout=preload("res://chronicle/core/liangshan_layout.gd")
const GUARDS:=[Vector2i(26,29),Vector2i(26,34),Vector2i(18,40)]
const ENTRIES:=[Vector2i(34,27),Vector2i(35,32),Vector2i(18,48)]
const INNER:=[Vector2i(26,32),Vector2i(27,40),Vector2i(18,40)]
const OUTER:=[Vector2i(35,32),Vector2i(27,48),Vector2i(18,48)]
const MARCH:=Vector2i(21,35)
const INVALID:=Vector2i(-1,-1)
var m:GameMap
var revision:=-1
var lanes:Array=[]
var reach:Dictionary={}
var home:=INVALID

func sync(board:GameMap)->void:
	if board==m and board.navigation_revision()==revision:return
	m=board
	revision=m.navigation_revision()
	lanes.clear()
	reach.clear()
	home=INVALID

func connected(a:Vector2i,z:Vector2i)->bool:
	if not m.is_open_cell(z) or not m.is_open_cell(a):return false
	if a==z:return true
	if m.roads:return m.roads.same(m,a,z)
	var k:=Vector4i(a.x,a.y,z.x,z.y)
	if not reach.has(k):
		if reach.size()>384:reach.clear()
		reach[k]=not m.astar.get_id_path(a,z).is_empty()
	return reach[k]

func workers(board:GameMap,selection:Array,cell:Vector2i)->Array:
	sync(board)
	var agents:=[]
	for u in selection:
		if not is_instance_valid(u) or u.hp<=0.0 or not u.is_worker or u.garrisoned:continue
		var origin:=m.world_to_cell(u.position)
		if not m.is_open_cell(origin):origin=m.nearest_open(origin)
		if connected(origin,cell):agents.append(u)
	return agents

func _home(b)->Vector2i:
	sync(b.map)
	if home.x>=0:return home
	var headquarters:Vector2i=b.level.HALL
	home=m.nearest_open_from(headquarters,MARCH)
	return home

func _adjacent(target:Vector2i,from:Vector2i)->Vector2i:
	# Restrict a position search to the interior. A closed gate occupies five
	# squares. Taking nearest_open across that rectangle could put a hero outside.
	for radius in range(9):
		var best:=INVALID
		var best_score:=INF
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if absi(y)!=radius and absi(x)!=radius:continue
				var c:=target+Vector2i(x,y)
				if not Layout.RTS_COURT.has_point(c) or not connected(from,c):continue
				var score:=Vector2(c-target).length_squared()+Vector2(c-from).length_squared()*.015
				if score<best_score:
					best=c
					best_score=score
		if best.x>=0:return best
	return from

func positions(b)->Array:
	var from:=_home(b)
	if from.x<0:return []
	if lanes.is_empty():
		for desired:Vector2i in (INNER if m.has_meta("three_roads") else GUARDS):
			lanes.append(m.cell_to_world(_adjacent(desired,from)))
	return lanes

func standby(b,pressure:Array)->Vector2:
	var from:=_home(b)
	if from.x<0:return b.map.cell_to_world(b.level.HALL)
	var places:=positions(b)
	var weak:=-1
	var weight:=.0
	for i in mini(places.size(),pressure.size()):
		if float(pressure[i])>weight:
			weight=float(pressure[i])
			weak=i
	if weak>=0:return places[weak]
	return m.cell_to_world(_adjacent(MARCH,from))

func route_index(b,u)->int:
	if not u.has_meta("defense_lane"):return -1
	var cell:Vector2i=b.map.world_to_cell(u.position)
	if Layout.RTS_COURT.has_point(cell):return -1
	if b.map.has_meta("three_roads"):return b.level.LANE_NAMES.find(u.get_meta("defense_lane",""))
	# The winding northern road meets the eastern beach before entering.
	if cell.y>=Layout.RTS_GATE.y-1:return 2
	if cell.x>=Layout.RTS_EAST_GATE.x and cell.y>=Layout.RTS_EAST_GATE.y-3:return 1
	return b.level.LANE_NAMES.find(u.get_meta("defense_lane",""))

func site_ok(b,cell:Vector2i,half:int)->bool:
	var from:=_home(b)
	if from.x<0:return false
	var square:=Rect2i(cell-Vector2i.ONE*half,Vector2i.ONE*(half*2+1))
	if not Layout.RTS_COURT.encloses(square):return false
	# The AI leaves a through lane to the two terraces and never covers the
	# arrival square in front of the hall. Human players can choose other sites.
	if square.intersects(Rect2i(17,33,3,10)) or square.intersects(Rect2i(21,31,9,3)):return false
	if m.has_meta("three_roads") and (square.intersects(Rect2i(26,39,3,5)) or square.intersects(Rect2i(20,35,6,3))):return false
	if not connected(from,cell):return false
	if b._building_overlap(cell,half):return false
	for trap in b._traps:
		if square.has_point(m.world_to_cell(trap.pos)):return false
	return true

func post(b,key:String)->Vector2i:
	var from:=_home(b)
	if from.x<0:return INVALID
	var count:=0
	for u in b.units:
		if is_instance_valid(u) and u.hp>0. and u.faction==SagaUnit.FACTION_LIANG and u.is_building and u.key.ends_with("_tower"):count+=1
	if key=="front":return (INNER if m.has_meta("three_roads") else GUARDS)[[1,2,0,2,1,0][count%6]]
	if key=="back":return Vector2i(15,25)
	return b.level.HALL

func snare(b,index:int,offset:Vector2)->Vector2:
	sync(b.map)
	# The random values that decide the spread are drawn by
	# the combat AI. We only choose an open point on the actual approach.
	var origin:Vector2i=ENTRIES[index]
	var forward:=Vector2i.UP if index==0 else (Vector2i.RIGHT if index==1 else Vector2i.DOWN)
	if m.has_meta("three_roads"):
		origin=OUTER[index]
		forward=Vector2i.RIGHT if index==0 else Vector2i.DOWN
	var across:=Vector2i(-forward.y,forward.x)
	var distance:=clampi(roundi(offset.x/38.),0,4)
	var side:=clampi(roundi(offset.y/36.),-1,1)
	for step in 5:
		var cell:=origin+forward*((distance+step)%5)
		for side_try in [side,0,1,-1]:
			var c:Vector2i=cell+across*int(side_try)
			if not m.is_open_cell(c):continue
			var p:=m.cell_to_world(c)
			var crowded:=false
			for trap in b._traps:
				if p.distance_squared_to(trap.pos)<6400.:
					crowded=true
					break
			if not crowded:return p
	return Vector2.INF

func exit_cell(b,building:SagaUnit,half:int)->Vector2i:
	# Only the first free ring is a real production exit. Do not spawn a
	# completed recruit across a wall, another player's footprint or an inlet.
	sync(b.map)
	var center:=m.world_to_cell(building.position)
	var step:=half+1
	var origin:=center+Vector2i(step,step)
	var dest:=m.world_to_cell(building.rally) if building.has_rally else _home(b)
	if not m.is_open_cell(dest):dest=m.nearest_open_from(dest,center)
	var best:=INVALID
	var score:=INF
	for y in range(-step,step+1):
		for x in range(-step,step+1):
			if absi(x)!=step and absi(y)!=step:continue
			var p:=center+Vector2i(x,y)
			if not m.is_open_cell(p):continue
			# 只在与建筑相连的两侧都畅通时才沿用角位出兵。侧边只开一格时，
			# 必须从那一格落地，不能直接投放在墙后或沟渠对岸的斜角。
			if absi(x)==step and absi(y)==step:
				if not m.is_open_cell(p-Vector2i(signi(x),0)) or not m.is_open_cell(p-Vector2i(0,signi(y))):
					continue
			var cost:=Vector2(p-origin).length_squared()
			if dest.x>=0 and not connected(p,dest):cost+=400.
			if cost<score:
				best=p
				score=cost
				if score<=0.:return best
	return best
