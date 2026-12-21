extends RefCounted
## Custom defense only. A berth owns its entire approach, turning room and
## return route, not just the destination. Each straight channel is wide enough
## for the imported hull at the waterline. It backs out stern first to avoid
## swinging the bow into an adjacent boat. All cells are in the logic plane.
const ROUTES:=[
	[
		[Vector2i(37,15),Vector2i(37,18),Vector2i(37,21)],
		[Vector2i(39,14),Vector2i(39,18),Vector2i(39,22)],
		[Vector2i(41,13),Vector2i(41,18),Vector2i(41,22)],
		[Vector2i(38,15),Vector2i(38,18),Vector2i(38,21)],
		[Vector2i(40,13),Vector2i(40,18),Vector2i(40,23)],
		[Vector2i(36,16),Vector2i(36,18),Vector2i(36,20)],
		[Vector2i(35,4),Vector2i(35,8),Vector2i(35,12)],
		[Vector2i(36,3),Vector2i(36,7),Vector2i(36,10)],
		[Vector2i(40,3),Vector2i(40,6),Vector2i(40,10)],
		[Vector2i(41,4),Vector2i(41,7),Vector2i(41,10)]
	],
	[
		[Vector2i(40,39),Vector2i(40,35),Vector2i(40,32)],
		[Vector2i(42,26),Vector2i(42,28),Vector2i(42,31)],
		[Vector2i(39,42),Vector2i(39,38),Vector2i(39,35)],
		[Vector2i(41,42),Vector2i(41,38),Vector2i(41,34)],
		[Vector2i(40,26),Vector2i(40,27),Vector2i(40,29)],
		[Vector2i(42,44),Vector2i(42,40),Vector2i(42,36)],
		[Vector2i(41,26),Vector2i(41,28),Vector2i(41,30)],
		[Vector2i(38,45),Vector2i(38,42),Vector2i(38,39)],
		[Vector2i(37,46),Vector2i(37,43),Vector2i(37,41)],
		[Vector2i(43,47),Vector2i(43,44),Vector2i(43,41)]
	],
	[
		[Vector2i(30,48),Vector2i(26,48),Vector2i(22,48)],
		[Vector2i(4,48),Vector2i(7,48),Vector2i(10,48)],
		[Vector2i(13,53),Vector2i(15,53),Vector2i(17,53)],
		[Vector2i(32,47),Vector2i(27,47),Vector2i(23,47)],
		[Vector2i(4,47),Vector2i(7,47),Vector2i(9,47)],
		[Vector2i(32,46),Vector2i(29,46),Vector2i(26,46)],
		[Vector2i(4,46),Vector2i(6,46),Vector2i(8,46)],
		[Vector2i(4,49),Vector2i(7,49),Vector2i(10,49)],
		[Vector2i(5,50),Vector2i(7,50),Vector2i(9,50)],
		[Vector2i(11,52),Vector2i(14,52),Vector2i(16,52)]
	]
]
const LEG_IN:=0
const STATION:=1
const LEG_BACK:=2
const CAPACITY:=10
const FULL:=(1<<CAPACITY)-1
const FRONT:=["山前大路","鸭嘴滩","金沙滩"]

static func _occupied(ships:Array,lane:int)->int:
	var used:=0
	for state:Dictionary in ships:
		if not state.has("lane"):
			# Save made before the channel allocator. Do not teleport an
			# existing ship. Let its saved waypoints and timers run out first.
			var old=state.get("unit")
			if is_instance_valid(old) and str(old.get_meta("defense_lane",""))==FRONT[lane]:return FULL
		elif state.lane==lane and state.slot>=0:
			used|=1<<int(state.slot)
			if used==FULL:break
	return used

static func _choose(used:int,ordinal:int)->int:
	if ordinal>=CAPACITY or used==FULL:return -1
	for j in CAPACITY:
		if (used&(1<<j))==0:
			if ordinal==0:return j
			ordinal-=1
	return -1

static func route(lane:int,serial:int,ships:Array=[],ordinal:=0)->Array:
	# spawn_group asks before _any_ member of this group joins the fleet.
	# The zero-based ordinal therefore counts free slots, not entity IDs.
	# The overflow anchor is invisible below decks until it gets a channel.
	var slot:=_choose(_occupied(ships,lane),ordinal) if ordinal<CAPACITY else -1
	return ROUTES[lane][slot if slot>=0 else serial%CAPACITY]

static func join(ships:Array,boat,lane:int)->void:
	var slot:=_choose(_occupied(ships,lane),0)
	var state:={"unit":boat,"phase":LEG_IN,"age":0.,"station":0.,
		"lane":lane,"slot":slot,"pending":slot<0,"delay":.0,
		"mid":boat.position,"home":boat.position,"at":boat.position}
	ships.append(state)
	if slot>=0:
		_launch(state)
		return
	# Already counted as part of this wave, with its original ID, attributes
	# and four spawn draws. No duplicate hull or damageable off-map target.
	# Use the same hidden, noninteractive condition as a unit below deck.
	boat.garrisoned=true
	boat.hide()
	boat.set_meta("fleet_pending",true)
	boat.set_meta("fleet",LEG_IN)

static func _launch(state:Dictionary)->void:
	var u=state.unit
	var cells:Array=ROUTES[state.lane][state.slot]
	state.home=u.map.cell_to_world(cells[0])
	state.mid=u.map.cell_to_world(cells[1])
	state.at=u.map.cell_to_world(cells[2])
	var along:Vector2=state.at-state.home
	u.set_meta("fleet_heading",atan2(along.x,along.y))
	if state.pending:
		u.position=state.home
		u.garrisoned=false
		u.remove_meta("fleet_pending")
		u.fog_visible=not u.battle.fog or u.battle.is_visible_world(u.position)
		u.visible=u.fog_visible
		state.pending=false
	_sail(state,false)

static func _sail(state:Dictionary,returning:bool)->void:
	var u=state.unit
	state.phase=LEG_BACK if returning else LEG_IN
	state.age=0.
	u.set_meta("fleet",state.phase)
	u.set_stance(SagaUnit.STANCE_PASSIVE)
	u.order_move(state.mid)
	u.order_move(state.home if returning else state.at,true)

static func _withdraw(level,state:Dictionary)->void:
	var u=state.unit
	if not u.resolve_story("retreated"):return
	level.tally("recalled_ships")
	# Retreat is not a kill. Do not pay bounty or trigger hero/item procs.
	var lane:=str(u.get_meta("defense_lane",""))
	if level.tally_by_lane.has(lane):
		var row:Dictionary=level.tally_by_lane[lane]
		row.retreated=int(row.get("retreated",0))+1

static func _dispatch(ships:Array,delta:float)->void:
	# The array is the stable arrival order, also after a checkpoint.
	# Reserve before waiting so a second wave never jumps the queue.
	var empty:=[_occupied(ships,0),_occupied(ships,1),_occupied(ships,2)]
	for row:Dictionary in ships:
		if not row.get("pending",false):continue
		var side:int=row.lane
		if row.slot<0:
			var slot:=_choose(empty[side],0)
			if slot<0:continue
			row.slot=slot
			row.delay=.769+.117*float(slot%3)
			empty[side]|=1<<slot
		row.delay-=delta
		if row.delay<=.0:_launch(row)

static func advance(b,level,ships:Array,delta:float)->void:
	if ships.is_empty():return
	var covering:=false
	for u in b.units:
		if is_instance_valid(u) and u.faction==SagaUnit.FACTION_GUAN and not u.is_building and u.hp>0. and u.story_outcome=="" and u.movement_profile!="water":
			covering=true
			break
	var waiting:=false
	for i in range(ships.size()-1,-1,-1):
		var state:Dictionary=ships[i]
		var u=state.unit
		if not is_instance_valid(u) or u.hp<=0. or u.story_outcome!="":
			ships.remove_at(i)
			continue
		if state.get("pending",false):
			waiting=true
			continue
		state.age+=delta
		match int(state.phase):
			LEG_IN:
				if u.position.distance_to(state.at)<10. or u._state==SagaUnit.ST_IDLE or state.age>=18.:
					u.order_stop()
					u.set_stance(SagaUnit.STANCE_HOLD)
					state.phase=STATION
					u.set_meta("fleet",STATION)
			STATION:
				state.station+=delta
				if (not covering and state.station>=6.) or state.station>=42.:
					_sail(state,true)
			LEG_BACK:
				if u.position.distance_to(state.home)<13. or state.age>18.:
					_withdraw(level,state)
					ships.remove_at(i)
	if waiting:_dispatch(ships,delta)
