extends RefCounted
## Read-only watcher for automated sorties. Starts AFTER entering the fight.
## Wall-clock input latency is measured separately on the packed client.
var _fight: WeakRef
var _known := {}
var _commands := {}
var _seen := {}
var _start_tick := 0
var _report := {}


func begin(b) -> void:
	_fight=weakref(b)
	_start_tick=b._run_clock._next_tick
	_report={"physics_ticks_per_second":Engine.physics_ticks_per_second,"time_scale":Engine.time_scale,
		"event_seconds":{},"first_changed_order":-1,
		"event_ticks":{}, "goal_ticks":{}, "lost_units":{}, "lost_buildings":{},
		"opening_roster":{}, "leaving_roster":{}}
	_sample()
	for u in b.units:
		if u.faction==0 and u.hp>0 and not u.is_resource:
			_report.opening_roster[u.key]=int(_report.opening_roster.get(u.key,0))+1
			_commands[u.entity_id]=u._order_serial
	b.get_tree().physics_frame.connect(_sample)


func _loss(u) -> void:
	if u.faction!=0 or u.is_summon or u.is_resource:return
	var total:Dictionary=_report.lost_buildings if u.is_building else _report.lost_units
	total[u.key]=int(total.get(u.key,0))+1


func _sample() -> void:
	var b=_fight.get_ref()
	if not is_instance_valid(b):return
	var tick:int=b._run_clock._next_tick-_start_tick
	for u in b.units:
		if u.faction!=0:continue
		if not _known.has(u.entity_id):
			_known[u.entity_id]=true
			u.died.connect(_loss)
		if _report.first_changed_order<0 and _commands.has(u.entity_id) and _commands[u.entity_id]!=u._order_serial:
			_report.first_changed_order=tick
			_report.first_changed_actor=u.key
	for key in b.mission.events:
		if not _report.event_ticks.has(key):
			_report.event_ticks[key]=tick
			_report.event_seconds[key]=b.mission.total_game_seconds
	for key in b.mission.story_goals:
		var state:String=b.mission.story_goals[key].state
		if state!=_seen.get(key,""):
			_seen[key]=state
			if not _report.goal_ticks.has(key):_report.goal_ticks[key]=[]
			_report.goal_ticks[key].append([tick,state])


func finish(b) -> Dictionary:
	b.get_tree().physics_frame.disconnect(_sample)
	_sample()
	for u in b.units:
		if u.died.is_connected(_loss):u.died.disconnect(_loss)
		if u.faction==0 and u.hp>0 and not u.is_resource and u.story_outcome=="":
			_report.leaving_roster[u.key]=int(_report.leaving_roster.get(u.key,0))+1
	_report.final_tick=b._run_clock._next_tick-_start_tick
	_report.final_seconds=b.mission.total_game_seconds
	return _report
