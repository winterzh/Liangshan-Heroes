extends LevelBase
## 风火梁山泊。只把旧演示的航程和剧情移到本作战斗层，角色、技能与交互全部走正式系统。
const Board=preload("res://maps/liangshan.gd")
const Route=preload("res://scripts/logic/mission.gd")
const Cast=preload("res://chronicle/exercise/roster.gd")
const Coach=preload("res://chronicle/exercise/coaching.gd")
const Sparring=preload("res://chronicle/exercise/sparring.gd")
const Fleet=preload("res://chronicle/core/levels/level5_liangshan.gd")
const Phase=Route.Stage
const T=GameMap.T
const BOARD_PRICE:=60
const STATIONS:=[Board.WIND,Board.LANDING,Board.FRONT,Board.SAFE,Vector2i(20,52),Board.LANDING,Board.HALL]
const STAGES_SHORT:=Route.STAGES
const ORDERS:=["登坛祭风","码头备火","火船出港","双船撤离","刘唐返港","功成","失守"]
const WAVE_TIME:=[12.,55.,102.,151.]
const WAVE_SIZE:=[9,14,17,20]
const MAX_FOES:=Sparring.MAX_FOES
const WAVE_TROOPS:=Sparring.WAVE_TROOPS
const GUEST_CELL:=Vector2i(24,35)
var guest_id:="lin_chong"
var guest:SagaUnit
var zero_cooldown:=false
var hero_count:=2
var rival_cursor:=0
var master:SagaUnit
var liu:SagaUnit
var hall:SagaUnit
var boat:SagaUnit
var escort:SagaUnit
var partner:SagaUnit
var ships:Array=[]
var burn_targets:Array=[]
var burn_left:=.0
var burn_count:=0
var spread:=0
var done_spread:=false
var ignite_point:=Vector2.ZERO
var step:int=Phase.WIND
var sent:=0
var elapsed:=.0
var requested:=false
var watch_order:=-1
var watch_other:=-1
var channel:=-1.
var wind_at:=-1.
var fire_at:=-1.
var last_notice:=-20.
var completed:=false
var defeated:=""
var training_enemy:SagaUnit

func id()->String:return "wind_exercise"
func title()->String:return "风火梁山泊"
func subtitle()->String:return "英雄演武"
func camera_start_cell()->Vector2i:return GUEST_CELL
func auto_start_after_intro()->bool:return true
func economy_enabled()->bool:return true
func start_gold()->int:return 360
func start_wood()->int:return 240
func base_pop_cap()->int:return 68
func hero_start_rank()->int:return 0
func ignores_defense_scale()->bool:return true
func uses_campaign_difficulty()->bool:return false
func fog_enabled()->bool:return true
func deploy_hint()->String:return "先引公孙胜登坛，再命刘唐备火。"
func top_status(_b)->String:return Route.OBJECTIVES[step]

func setup(model:String)->void:
	guest_id=Cast.guest(model)

func paint_map(chart:GameMap)->void:
	var shore:=Board.new()
	chart.set_meta("exercise_shore",shore)
	for y in Board.N:
		for x in Board.N:
			var cell:=Vector2i(x,y)
			var i:=x+y*Board.N
			var slot:=(x*2+1)+(y*2+1)*Board.STRIDE
			var tile:=T.GRASS
			if not shore.block_sea[i]:tile=T.WATER
			elif Board.BRIDGE.has_point(cell) or Board.JETTY.has_point(cell):tile=T.DOCK
			elif shore.block_land[i]:tile=T.CLIFF
			elif shore.roads[slot]<=.0:tile=T.ROAD
			elif shore.shore[slot]<2.1:tile=T.SHORE
			chart.set_cell_t(x,y,tile)
	# 把寨内原林带交给正式资源系统。树木被采尽后原占地可通行。
	var timber:Array[Vector2i]=[]
	for cell in shore.woods:
		if Rect2i(13,33,3,5).has_point(cell) or Rect2i(7,23,3,5).has_point(cell):
			timber.append(cell)
			chart.set_cell_t(cell.x,cell.y,T.GRASS)
	shore.set_meta("timber",timber)
	# 可摧毁的建筑由战斗层登记和注销占地。山石、村舍、塔墙留在地形导航中。
	for index in 2:
		var r:Rect2i=Board.ROOMS[index][0]
		for z in range(r.position.y,r.end.y):
			for x in range(r.position.x,r.end.x):
				chart.set_cell_t(x,z,T.PLAZA)

func apply_overrides(defs:Dictionary,abilities:Dictionary)->void:
	Fleet.new().apply_overrides(defs,abilities)
	defs.hall.name="忠义堂"
	defs.hall.produces=["lou_luo"]
	defs.barracks.produces=["liang_dao","liang_qiang","liang_gong"]
	defs.liu_tang_fireboat.name="待装火具小船"
	defs.liu_tang_fireboat.atk=0.
	for key in Cast.candidates():
		defs[key].hero=true
	for key in ["liu_tang_fireboat","ruan_xiaoer_boat","ruan_xiaowu_boat","imperial_warship"]:
		defs[key].pop=0
		defs[key].radius=17.
	defs.imperial_warship.atk=17
	defs.imperial_warship.range=164.
	# 只在此地图中使用，用于试放指定敌将的技能。
	defs["exercise_officer"]=defs.shi_wengong.duplicate(true)
	defs.exercise_officer.merge({"name":"试招教头","hero":true,"hp":1800,"atk":0,"ability":"","abilities":[],"art_variant":"shi_wengong","pop":0},true)

func _place(b,key:String,cell:Vector2i,team:=0)->SagaUnit:
	var soldier:SagaUnit=b.spawn_at(key,team,cell)
	if soldier:
		soldier.set_stance(SagaUnit.STANCE_DEFEND)
		if soldier.is_hero and team==0:Coach.prepare(soldier)
	return soldier

func deploy(b)->void:
	guest=_place(b,guest_id,GUEST_CELL)
	master=_place(b,"gongsun_sheng",Vector2i(23,34))
	liu=_place(b,"liu_tang",Vector2i(21,36))
	_fix_roster(b)
	hall=_place(b,"hall",Board.HALL)
	_place(b,"barracks",Board.ROOMS[1][0].get_center())
	# 西寨良田旁留一座矿口，初始喽啰静候派遣，不改变开局金木。
	b.spawn_at("gold_mine",0,Vector2i(12,29))
	var shore:Board=b.map.get_meta("exercise_shore")
	for cell in shore.get_meta("timber"):b.spawn_at("tree",0,cell)
	_place(b,"lou_luo",Vector2i(16,34))
	for i in 10:
		var pos:=Board.at(Vector2i(28,32))+Vector2(29.*(i%2),29.*(floori(i/2.)-2.))
		var guard:SagaUnit=b.spawn_unit("liang_dao",0,pos)
		guard.set_stance(SagaUnit.STANCE_DEFEND)
	for i in 4:_place(b,"liang_dao",Vector2i(17+i,42))
	boat=_place(b,"liu_tang_fireboat",Board.SKIFF)
	escort=_place(b,"ruan_xiaoer_boat",Route.WITHDRAW[0])
	partner=_place(b,"ruan_xiaowu_boat",Route.WITHDRAW[1])
	for ship in [boat,escort,partner]:
		ship.passive=true
		ship.set_stance(SagaUnit.STANCE_PASSIVE)
	for cell in Board.CHAIN:
		var ship:=_place(b,"imperial_warship",cell,1)
		ship.order_hold_position()
		ships.append(ship)

func on_start(b)->void:
	b._set_selection([guest])
	b.msg("公孙胜已至寨中。护住东门，先引他登坛祭风。")

func _alive(unit)->bool:
	return is_instance_valid(unit) and unit.hp>.0 and unit.story_outcome==""

func _fix_roster(b)->void:
	b.options.model=guest_id
	b._hero_roster_keys.assign([guest_id,"gongsun_sheng","liu_tang"])

func after_restore(b)->void:
	# 旧版从公孙胜进入时林冲已在场，从刘唐进入时仅有两人。
	if guest_id in Cast.STORY_HEROES:
		guest_id=Cast.guest(guest_id)
		guest=null
		for unit:SagaUnit in b.units:
			if unit.key==guest_id and unit.faction==SagaUnit.FACTION_LIANG and _alive(unit):
				guest=unit
				break
		if not guest and not b.hero_progress.has(guest_id):
			guest=_join(b,guest_id,Coach.INITIAL)
	if is_instance_valid(liu) and liu.story_outcome=="embarked":liu.hide()
	_fix_roster(b)

func _can_train(b)->bool:
	return b.level==self and b.is_inside_tree() and b.phase==b.Phase.FIGHT and not b.get_tree().paused \
		and not b.sealed and b.gameplay_rng_fault().is_empty() and step<Phase.WON

func _join(b,key:String,rank:int)->SagaUnit:
	if not b.entity_ids_available():return null
	var point:=Board.at(GUEST_CELL)
	if _alive(guest) and b.map.is_open_world(guest.position):
		point=guest.position
	else:
		point=Sparring.guest_point(b,point)
		if not point.is_finite():return null
	var next:SagaUnit=b.spawn_unit(key,SagaUnit.FACTION_LIANG,point)
	if next:
		next.set_stance(SagaUnit.STANCE_DEFEND)
		Coach.prepare(next,rank)
	return next

func _dismiss(b,unit:SagaUnit)->void:
	# 沿用剧情退场清理锁定、追击、引导和瞄准。不发阵亡事件或发放击杀奖励。
	if b._inspect_unit==unit:b._set_inspect(null)
	unit.resolve_story("retreated")
	b.units.erase(unit)
	unit.hp=.0
	unit.queue_free()

func change_guest(b,model:String)->bool:
	if not _can_train(b):return false
	var key:=Cast.identity(model)
	if key not in Cast.candidates():
		b.msg("公孙胜、刘唐固定出战，请另选一位英雄。")
		return false
	var current:=_alive(guest)
	if current and guest.garrisoned:
		b.msg("请先让客将离开驻守建筑。")
		return false
	if current and key==guest_id:
		b._set_selection([guest])
		b._center_on([guest])
		return true
	if current and (guest._cast_t>.0 or guest._charge_t>.0 or guest._charge_dash>.0 or guest._channel_t>.0 or b.unit_action_queue_busy(guest)):
		b.msg("待当前招式结束后再调整。")
		return false
	# 保留试招等级，按新人自己的技能组与门槛分配点数。先确认新人就位才让旧人退场。
	var rank:int=guest.hero_level if current else int(b.hero_progress.get(guest_id,{}).get("level",Coach.INITIAL))
	var next:=_join(b,key,clampi(rank,1,SagaUnit.HERO_MAX_LEVEL))
	if not next:
		b.msg("暂时无法换将，请稍后再试。")
		return false
	if current:
		if guest.inventory:b.hero_item_progress[guest.key]=guest.inventory.snapshot()
		for group:Array in b._groups.values():
			var slot:=group.find(guest)
			if slot>=0:group[slot]=next
		_dismiss(b,guest)
	b.hero_progress.erase(guest_id)
	guest=next
	guest_id=key
	_fix_roster(b)
	b._grid_build()
	b._refresh_group_badges()
	b._set_selection([guest])
	b._center_on([guest])
	b.msg(Localize.format_text("%s 已登场。",[Localize.text(guest.display_name)]))
	return true

func set_zero_cooldown(b,enabled:bool)->bool:
	if not _can_train(b):return false
	zero_cooldown=enabled
	if enabled:
		for unit:SagaUnit in b.units:
			if not is_instance_valid(unit) or not unit.is_hero or unit.faction!=SagaUnit.FACTION_LIANG:continue
			for i in unit.slot_count():
				if not unit.training_ready(i):continue
				var slot:Dictionary=unit.ability_slots[i]
				slot.cd_t=.0
				slot.charges=unit.slot_max_charges(i)
				slot.recharge_t=.0
	b.hud.refresh_command()
	return true

func set_hero_count(b,n:int)->bool:
	if not _can_train(b) or n<1 or n>MAX_FOES:return false
	hero_count=n
	return true

func summon_wave(b,troops:bool,heroes:int)->bool:
	if not _can_train(b):return false
	return Sparring.summon(b,troops,heroes)

func withdraw_wave(b)->int:
	if not _can_train(b):return 0
	var number:=Sparring.withdraw(b)
	if number>0:
		b.hud.show_order_hint(Localize.format_text("已清退演武增援 %d 人",number),1.35)
	return number

func actors()->Array:
	return [master,liu,boat,escort,escort]

func actor()->SagaUnit:
	return actors()[step] if step<Phase.WON else null

func spot()->Vector2:
	if step==Phase.APPROACH:
		var first:=Board.N
		for ship in ships:
			if _alive(ship):first=mini(first,Board.grid(ship.position).x)
		return Board.fire_station(first)
	return Board.at(STATIONS[step])

func reach()->float:
	return [64.,48.,Route.IGNITION_RADIUS,Route.SAFE_GROUP,68.,0.,0.][step]

func progress()->float:
	return maxf(0.,channel)/(2. if step<=Phase.BOARD else 1.)

func wind_power()->float:
	if wind_at>=.0:return 1.
	return smoothstep(.12,.86,progress()) if step==Phase.WIND else .0

func _targets()->Array:
	var near:=[]
	if not _alive(boat):return near
	for ship in ships:
		if _alive(ship) and ship.fog_visible and ship.position.distance_squared_to(boat.position)<=Route.IGNITION_RADIUS*Route.IGNITION_RADIUS:near.append(ship)
	return near

func escorts()->int:
	var n:=0
	if _alive(boat):
		for ship in [escort,partner]:
			if _alive(ship) and ship.position.distance_to(boat.position)<=Route.RANGE_ESCORT:n+=1
	return n

func can_ignite()->bool:
	return step==Phase.APPROACH and escorts()==2 and not _targets().is_empty()

func action_name()->String:
	if channel>=.0:return ["祭风中","备火中","","集结中","登岸中"][step]
	if can_ignite():return "点燃连船"
	if requested and step==Phase.APPROACH:return "调整船阵"
	return ORDERS[step]

func hint()->String:
	match step:
		Phase.WIND:return "引公孙胜登坛，行法两秒"
		Phase.BOARD:return "护送刘唐登船，备火需 60 木"
		Phase.APPROACH:
			var n:=_targets().size()
			var tip:="贴近官船" if n==0 else "近船 %d 艘"%n
			return "%s    接应 %d / 2"%[tip,escorts()]
		Phase.WITHDRAW:return "护送两艘接应船撤到南泽"
		Phase.RETURN:return "阮小二载刘唐返回主码头"
	return defeated

func issue(b)->bool:
	if b.phase!=b.Phase.FIGHT or b.get_tree().paused or step>=Phase.WON or channel>=.0:return false
	var chosen:=actor()
	if not _alive(chosen):return false
	if step==Phase.BOARD and b.wood<BOARD_PRICE:
		b.msg("备火需要 60 木。可由喽啰采木补足。")
		return false
	if can_ignite():
		_ignite(b)
		return true
	b.cancel_armed()
	requested=true
	var squad:Array=[chosen]
	if step==Phase.APPROACH or step==Phase.WITHDRAW:
		squad=[escort,partner]
		var stations:Array=Route.WITHDRAW
		if step==Phase.APPROACH:
			var point:=spot()
			stations=Route.support_stations(b.map.get_meta("exercise_shore"),point)
			boat.order_move(point)
			squad.push_front(boat)
		escort.order_move(Board.at(stations[0]))
		partner.order_move(Board.at(stations[1]))
		watch_other=partner._order_serial
	else:
		if step==Phase.BOARD and boat.position.distance_to(Board.at(Board.SKIFF))>72.:
			boat.order_move(Board.at(Board.SKIFF))
		chosen.order_move(spot())
	watch_order=chosen._order_serial
	b._set_selection(squad)
	b._center_on(squad)
	return true

func _advance(b,next:int,message:String)->void:
	step=next
	requested=false
	channel=-1.
	watch_order=-1
	watch_other=-1
	b.msg(message)

func _ignite(b)->void:
	var near:=_targets()
	if near.is_empty() or escorts()<2:return
	fire_at=elapsed
	ignite_point=boat.position
	burn_left=7.
	boat.set_meta("ship_state","disabled")
	boat.resolve_story("retreated")
	escort.set_meta("carried_story_person","liu_tang")
	escort.display_name="阮小二 · 刘唐"
	for friend in [escort,partner]:friend.apply_slow(1.28,9.)
	for ship in near:_light(ship,.14)
	burn_count=burn_targets.size()
	b._set_selection([escort,partner])
	b._center_on([boat,near[0]])
	_advance(b,Phase.WITHDRAW,"风助火势，连船已燃！速令阮氏双船撤至南泽。")

func _light(ship:SagaUnit,fraction:float)->void:
	if not _alive(ship) or ship in burn_targets:return
	burn_targets.append(ship)
	ship.apply_slow(.35,burn_left)
	ship.take_damage(ship.max_hp*fraction,escort,false,true)

func _smoke(b,delta:float)->void:
	if burn_left<=.0:return
	var dt:=minf(delta,burn_left)
	burn_left=maxf(.0,burn_left-delta)
	if not done_spread and burn_left<=6.:
		done_spread=true
		var initial:=burn_targets.duplicate()
		for ship in ships:
			if spread>=4:break
			if ship in initial or not _alive(ship):continue
			for other in initial:
				if _alive(other) and other.position.distance_to(ship.position)<=Route.SPREAD:
					_light(ship,.08)
					spread+=1
					break
		if spread:b.msg("又有 %d 艘官船起火！"%spread)
	for ship in burn_targets:
		if _alive(ship):ship.take_damage(ship.max_hp*.25*dt/7.,escort,false,true)

func _loss()->String:
	if not _alive(hall):return "忠义堂已失。"
	if step==Phase.WIND and not _alive(master):return "公孙胜未能完成祭风。"
	if not is_instance_valid(liu) or liu.hp<=.0:return "刘唐未能平安归来。"
	if not _alive(escort) or (step<Phase.RETURN and not _alive(partner)):return "接应船沉没，无法护送刘唐。"
	if step<=Phase.APPROACH and not _alive(boat):return "举火小船沉没。"
	return ""

func summon_teacher(b,h:SagaUnit)->bool:
	if not _can_train(b):return false
	if _alive(training_enemy):
		_dismiss(b,training_enemy)
		training_enemy=null
		b._grid_build()
		return true
	if not _alive(h) or h.garrisoned or h.faction!=0:return false
	var base:Vector2i=b.map.world_to_cell(h.position)
	for offset in [Vector2i(4,1),Vector2i(3,-2),Vector2i(0,-4),Vector2i(-3,-3),Vector2i(0,4),Vector2i(-4,0)]:
		var cell:Vector2i=base+offset
		if not b.map.is_open_cell(cell):continue
		var point:Vector2=b.map.cell_to_world(cell)
		if b.units.any(func(member):return _alive(member) and member.position.distance_to(point)<member.radius+24.):continue
		training_enemy=_place(b,"exercise_officer",cell,1)
		if not training_enemy:continue
		training_enemy.passive=true
		training_enemy.set_stance(SagaUnit.STANCE_PASSIVE)
		training_enemy._hero_leveled=false
		b._grid_build()
		b.msg("试招教头只守不攻。选中英雄，按技能键试招。")
		return true
	b.msg("附近空地不足，请先移到开阔处。")
	return false

func _wave(b)->void:
	var names:Array[String]=[]
	names.resize(WAVE_SIZE[sent])
	names.fill("guan_dao")
	var spots:=Sparring.wave_positions(b,names)
	for i in names.size():
		# 剧情按时出兵，即使东岸挤满也不能吞掉既定波次。
		var point:=spots[i] if i<spots.size() else Sparring.entry(i)
		var foe:SagaUnit=b.spawn_unit(names[i],SagaUnit.FACTION_GUAN,point)
		if foe:Sparring.advance(foe,i)
	sent+=1
	b.msg("第%d队官军已至东岸，请在寨门迎敌。"%sent)

func _check(b,delta:float)->void:
	var pawn:=actor()
	if not _alive(pawn):return
	if pawn._order_serial!=watch_order or (step==Phase.WITHDRAW and partner._order_serial!=watch_other):
		channel=-1.
		requested=false
		b.msg("军令已改，可随时重新下令。")
		return
	if pawn.position.distance_to(spot())>reach() or pawn._stun_t>.0 or pawn._cast_t>.0:
		channel=-1.
		return
	if step==Phase.WITHDRAW:
		if partner.position.distance_to(spot())>Route.SAFE_GROUP:
			channel=-1.
			return
		for foe:SagaUnit in b.units:
			if not _alive(foe) or foe.is_building or foe.faction!=1:continue
			if foe.position.distance_to(spot())<Route.WITHDRAW_CLEARANCE:
				if elapsed-last_notice>3.:
					last_notice=elapsed
					b.msg("南泽仍有官军，清退后方能接应。")
				channel=-1.
				return
	if step!=Phase.WITHDRAW and pawn._state==SagaUnit.ST_MOVE and pawn.position.distance_to(spot())>9.:return
	if step==Phase.BOARD and (b.wood<BOARD_PRICE or boat.position.distance_to(Board.at(Board.SKIFF))>80.):
		channel=-1.
		if elapsed-last_notice>3.:
			last_notice=elapsed
			b.msg("小船须停在主码头，并留足 60 木。")
		return
	if channel<.0:channel=.0
	channel+=delta
	if progress()<1.:return
	match step:
		Phase.WIND:
			wind_at=elapsed
			_advance(b,Phase.BOARD,"东风已起。令刘唐去主码头登船备火。")
		Phase.BOARD:
			b.wood-=BOARD_PRICE
			liu.resolve_story("embarked")
			boat.display_name="刘唐 · 火船"
			boat.set_meta("carried_story_person","liu_tang")
			b._set_selection([boat,escort,partner])
			_advance(b,Phase.APPROACH,"刘唐已登船。火船与两艘接应船一同出港。")
		Phase.WITHDRAW:
			_advance(b,Phase.RETURN,"已渡南泽。请阮小二载刘唐平安回港。")
		Phase.RETURN:
			liu.story_outcome=""
			liu.position=b.map.cell_to_world(b.map.nearest_open(Board.LANDING))
			liu.order_stop()
			liu.passive=false
			liu.set_stance(SagaUnit.STANCE_DEFEND)
			liu.show()
			escort.display_name="阮小二 · 战船"
			escort.remove_meta("carried_story_person")
			_finish(b,"火起连船，双舟俱还。刘唐已平安返岸。")

func _finish(b,message:String)->void:
	completed=true
	step=Phase.WON
	requested=false
	channel=-1.
	b.win(message)

func process(b,delta:float)->void:
	if step>=Phase.WON:return
	elapsed+=delta
	defeated=_loss()
	if defeated!="":
		step=Phase.LOST
		requested=false
		channel=-1.
		b.lose(defeated)
		return
	_smoke(b,delta)
	if sent<WAVE_TIME.size() and elapsed>=WAVE_TIME[sent]:_wave(b)
	if step<=Phase.APPROACH and not ships.any(_alive):
		if step<Phase.APPROACH:
			_finish(b,"梁山水军已全歼来犯官船。")
		else:
			boat.resolve_story("retreated")
			escort.set_meta("carried_story_person","liu_tang")
			escort.display_name="阮小二 · 刘唐"
			_advance(b,Phase.WITHDRAW,"官船已尽破。令双船护送刘唐撤往南泽。")
		return
	if requested and step!=Phase.APPROACH:_check(b,delta)
