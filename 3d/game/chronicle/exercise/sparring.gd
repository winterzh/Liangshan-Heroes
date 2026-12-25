extends RefCounted
## 演武增援只使用正式单位、战斗技能和官军 AI，不占剧情波次或随机数流。
const Roster=preload("res://chronicle/exercise/roster.gd")
const Coach=preload("res://chronicle/exercise/coaching.gd")
const MAX_FOES:=6
const WAVE_TROOPS:=10
const LIVE_LIMIT:=48
const HERO_LIMIT:=12
const MARK:="exercise_wave"
const DIRECTIONS:=[Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT]

const Board=preload("res://maps/liangshan.gd")
const EAST_BANK:=Vector2i(49,32)
const COURT:=Vector2i(18,33)

# 剧情与手动增援共用东岸四列队形和进攻终点。保持原波次的间距与方向。
static func _offset(i:int)->Vector2:
	return Vector2(floori(i/4.)*25.,(i%4-1.5)*26.)

static func entry(i:int)->Vector2:
	return Board.at(EAST_BANK)+_offset(i)

static func advance(unit:SagaUnit,i:int)->void:
	unit.order_amove(Board.at(COURT)+_offset(i)*.47)

static func _vacant(b,point:Vector2,radius:float)->bool:
	if not b.map.is_open_world(point) or not b.map.body_open(point,point,"land",radius):return false
	for other:SagaUnit in b.units:
		if not is_instance_valid(other) or other.hp<=.0 or other.garrisoned or other.story_outcome!="":continue
		var gap:=other.radius+radius
		if point.distance_squared_to(other.position)<gap*gap:return false
	return true

# 只沿连通陆地找空位。东岸的候补位不能向西溢到桥面，更不能退回我方英雄身边。
static func _nearby(chart:GameMap,center:Vector2i,east:bool)->Array[Vector2i]:
	var base:=chart.nearest_open(center)
	if base.x<0 or (east and base.x<=Board.BRIDGE.end.x):return []
	var cells:Array[Vector2i]=[base]
	var seen:={base:true}
	var cursor:=0
	while cursor<cells.size():
		var cell:=cells[cursor]
		cursor+=1
		for direction:Vector2i in DIRECTIONS:
			var next:=cell+direction
			if seen.has(next) or not chart.is_open_cell(next):continue
			if east and next.x<=Board.BRIDGE.end.x:continue
			if next.distance_squared_to(center)>(64 if east else 144):continue
			seen[next]=true
			cells.append(next)
	cells.sort_custom(func(a:Vector2i,c:Vector2i)->bool:
		var x:=a.distance_squared_to(center)
		var y:=c.distance_squared_to(center)
		return a<c if x==y else x<y)
	return cells

static func guest_point(b,origin:Vector2)->Vector2:
	for cell in _nearby(b.map,b.map.world_to_cell(origin),false):
		var point:Vector2=b.map.cell_to_world(cell)
		if _vacant(b,point,16.):return point
	return Vector2.INF

static func wave_positions(b,names:Array)->Array[Vector2]:
	var spots:Array[Vector2]=[]
	var radii:Array[float]=[]
	var candidates:Array[Vector2]=[]
	for i in 20:candidates.append(entry(i))
	# 连续点唤敌、或与剧情同拍时，先补原队列中的空位，再沿东岸道路散开。
	for pass_index in 2:
		if pass_index==1:
			candidates.clear()
			for cell in _nearby(b.map,EAST_BANK,true):
				candidates.append(b.map.cell_to_world(cell))
		for point in candidates:
			var info:Dictionary=b._defs[names[spots.size()]]
			var radius:=float(info.get("radius",13. if info.get("hero",false) else 11.))
			if not _vacant(b,point,radius):continue
			var free:=true
			for j in spots.size():
				var gap:=radii[j]+radius
				if point.distance_squared_to(spots[j])<gap*gap:
					free=false
					break
			if not free:continue
			spots.append(point)
			radii.append(radius)
			if spots.size()==names.size():return spots
	return spots

# Story raiders and escort boats never carry this mark. Live summons
# belonging to a marked rival withdraw alongside it without a kill event.
static func live(b) -> Array[SagaUnit]:
	var result: Array[SagaUnit] = []
	for u: SagaUnit in b.units:
		if not is_instance_valid(u) or u.is_queued_for_deletion() or u.hp <= .0 or u.story_outcome != "" \
				or u.faction != SagaUnit.FACTION_GUAN or not u.get_meta(MARK,false):
			continue
		result.append(u)
	return result

static func withdraw(b) -> int:
	var party := live(b)
	var count := party.size()
	if count == 0:
		return 0
	var ids := {}
	for unit in party:
		ids[unit.entity_id] = true
	for u: SagaUnit in b.units:
		if not is_instance_valid(u) or not u.is_summon or u.hp <= .0 or u.faction != SagaUnit.FACTION_GUAN \
				or u.story_outcome != "" or u.is_queued_for_deletion():
			continue
		if ids.has(u.summoner_entity) and not ids.has(u.entity_id):
			party.append(u)
			ids[u.entity_id] = true
	for enemy in party:
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			b.level._dismiss(b,enemy)
	b._grid_build()
	b.hud.refresh_command()
	return count

static func summon(b,troops:bool,heroes:int)->bool:
	if heroes<0 or heroes>MAX_FOES or (not troops and heroes==0):return false
	var amount:=(WAVE_TROOPS if troops else 0)+heroes
	var active:=0
	var rivals:=0
	var course=b.level
	var taken:={course.guest_id:true}
	for u in live(b):
		active+=1
		if u.is_hero:
			rivals+=1
			taken[u.key]=true
	if active+amount>LIVE_LIMIT or rivals+heroes>HERO_LIMIT:
		b.msg(Localize.format_text("演武场上最多 %d 名增援，含 %d 名敌将。请先清退一些敌军。",[LIVE_LIMIT,HERO_LIMIT]))
		return false
	if not b.entity_ids_available(amount):return false
	# 在可用英雄中依次轮换，游标随专属存档保存。
	var names:Array[String]=[]
	var cursor:int=course.rival_cursor
	if heroes>0:
		var choices:=Roster.candidates()
		cursor=posmod(cursor,choices.size())
		for i in choices.size():
			var key:=choices[cursor]
			cursor=(cursor+1)%choices.size()
			if taken.has(key):continue
			if not Roster.skills(key).any(func(s):return not s.passive or s.data.get("effect",{}).has("active_kind")):continue
			names.append(key)
			if names.size()==heroes:break
		if names.size()!=heroes:return false
	if troops:
		for i in WAVE_TROOPS-3:names.push_front("guan_dao")
		for i in 3:names.append("guan_gong")
	var positions_ready:=wave_positions(b,names)
	if positions_ready.size()<amount:
		b.msg("东岸集结处已满，请稍后再唤敌。")
		return false
	# 落点、安全上限和编号均已核准，整队同时入场。
	var incoming:Array[SagaUnit]=[]
	for i in names.size():
		var unit:SagaUnit=b.spawn_unit(names[i],SagaUnit.FACTION_GUAN,positions_ready[i])
		if not unit:
			for member in incoming:
				b.units.erase(member)
				member.queue_free()
			return false
		unit.set_meta(MARK,true)
		if unit.is_hero:Coach.prepare(unit)
		incoming.append(unit)
	for i in incoming.size():advance(incoming[i],i)
	course.rival_cursor=cursor
	b._grid_build()
	b.msg(Localize.format_text("东岸敌军已出发，敌兵 %d 人，敌将 %d 人。",[amount-heroes,heroes]))
	return true
