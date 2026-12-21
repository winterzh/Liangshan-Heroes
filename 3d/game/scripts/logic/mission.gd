extends RefCounted
## A self-contained episode of act eight. All timers use simulation ticks.
const Map=preload("res://maps/liangshan.gd")
const Unit=preload("res://scripts/logic/force.gd")
const T:=Unit.TICK_RATE
enum Stage {WIND, BOARD, APPROACH, WITHDRAW, RETURN, WON, LOST}
# Contact is measured centre-to-centre. Keep the withdrawal perimeter independent.
const IGNITION_RADIUS:=2.*Map.TILE
const WITHDRAW_CLEARANCE:=230.
const RANGE_ESCORT:=240.
const SAFE_GROUP:=120.
const SPREAD:=180.
const BURN:=7*T
const STAGES:=["祭风","备火","火攻","撤离","归港","功成","失守"]
const OBJECTIVES:=["引公孙胜登坛祭风","护送刘唐登船备火","借东风，破连船","接应船撤往南泽","送刘唐回主码头","风起梁山泊","战事失利"]
# 让将要接走刘唐的阮小二稍离前哨，阮小五从南侧接应，火船单独穿过中间的水道。
const SUPPORT:=[Vector2i(37,41),Vector2i(37,47)]
const WITHDRAW:=[Vector2i(31,49),Vector2i(32,51)]
var stage:=Stage.WIND
var requested:=false
var channel_start:=-1
var channel_ticks:=0
var wind_tick:=-1
var boarded_tick:=-1
var fire_tick:=-1
var safe_tick:=-1
var ended_at:=-1
var sent_waves:=0
var burned:Array[int]=[]
var first_burns:=0
var next_burns:=0
var burn_center:=Vector2.ZERO
var reason:=""
var direct_win:=false
var next_status:=0
var matches:=0

func ended() -> bool:
	return stage>=Stage.WON

func progress(now:int) -> float:
	if channel_start<0:
		return 0.
	return clampf(float(now-channel_start)/maxi(1,channel_ticks),0.,1.)

func spot(b=null) -> Vector2:
	if stage==Stage.APPROACH and b!=null:
		var first:=Map.N
		for target:Unit in b.units:
			if target.side==1 and target.ship and target.active():
				first=mini(first,Map.grid(target.pos).x)
		return Map.fire_station(first)
	var c:Vector2i=[Map.WIND,Map.LANDING,Map.FRONT,Map.SAFE,Vector2i(20,52),Map.LANDING,Map.HALL][stage]
	return Map.at(c)

func who(b) -> Unit:
	var key:String=["gongsun","liutang","fireboat","escort2","escort2","liutang","hall"][stage]
	return b.get_kind(key)

func hint(b) -> String:
	match stage:
		Stage.WIND: return "公孙胜至坛上作法两秒，林冲留守东门。"
		Stage.BOARD: return "码头备火需两秒，消耗 60 木。"
		Stage.APPROACH:
			var escorts:=escorting(b)
			var count:=targets(b).size()
			return "近船 %d 艘  ·  接应船 %d / 2"%[count,escorts]
		Stage.WITHDRAW: return "阮氏双船入南泽，周围不可有官军。"
		Stage.RETURN: return "阮小二载刘唐归港，返岸即告功成。"
	return reason

func label(b) -> String:
	if ended():
		return "重新挑战"
	if channel_start>=0:
		return ["祭风中","备火中","","集结中","登岸中"][stage]
	if stage==Stage.APPROACH:
		if can_ignite(b):
			return "立即点燃"
		return "火船出港" if not requested else "调整船阵"
	return ["登坛祭风","码头备火","驶近官船","双船撤离","刘唐返港"][stage]

func start(b) -> void:
	var g:Unit=b.spawn("gongsun",0,Map.at(Vector2i(23,34)))
	g.heading=Vector2(.77,.64)
	var l:Unit=b.spawn("linchong",0,Map.at(Vector2i(29,32)))
	l.heading=Vector2.RIGHT
	var t:Unit=b.spawn("liutang",0,Map.at(Vector2i(21,36)))
	t.heading=Vector2(.46,.88)
	b.spawn("hall",0,Map.at(Map.HALL))
	b.spawn("barracks",0,Map.center(Map.ROOMS[1][0])*Map.SCALE)
	for i in 10:
		var p:=Map.at(Vector2i(28,32))+Vector2(28.*(i%2),28.*(floori(i/2.)-2.))
		b.spawn("guard",0,p)
	for i in 4:
		b.spawn("guard",0,Map.at(Vector2i(17+i,42)))
	b.spawn("fireboat",0,Map.at(Map.SKIFF))
	for i in 2:
		var boat:Unit=b.spawn(["escort2","escort5"][i],0,Map.at(WITHDRAW[i]))
		boat.heading=Vector2(.81,-.59)
	# The second flotilla is already at the front in this standalone episode.
	for c in Map.CHAIN:
		var u:Unit=b.spawn("fleet",1,Map.at(c))
		u.heading=Vector2(-.9,.436)
		u.locked=true
	b.sight.update(b.units)
	b.note("公孙胜已至寨中，先令他往东南祭风台。",5.)

func _send_wave(b, count:int) -> void:
	sent_waves+=1
	var place:=Map.at(Vector2i(49,32))
	for i in count:
		var shift:=Vector2(floori(i/4.)*25.,(i%4-1.5)*26.)
		var u:Unit=b.spawn("imperial",1,place+shift)
		b.issue(u,"engage",Map.at(Vector2i(18,33))+shift*.47)
	b.note("第%d队官军已至东岸，林冲可在寨门迎敌。"%sent_waves,5.)
	b.emit("alarm",place)

func escorting(b) -> int:
	var actor:Unit=b.get_kind("fireboat")
	if not actor or not actor.active():
		return 0
	var n:=0
	for k in ["escort2","escort5"]:
		var u:Unit=b.get_kind(k)
		if u and u.active() and u.pos.distance_squared_to(actor.pos)<=RANGE_ESCORT*RANGE_ESCORT:
			n+=1
	return n

func targets(b) -> Array[Unit]:
	var list:Array[Unit]=[]
	var actor:Unit=b.get_kind("fireboat")
	if actor and actor.active():
		for ship:Unit in b.units:
			if ship.side==1 and ship.ship and ship.active() and ship.pos.distance_squared_to(actor.pos)<=IGNITION_RADIUS*IGNITION_RADIUS and b.sight.visible(ship.pos):
				list.append(ship)
	return list

func can_ignite(b) -> bool:
	return stage==Stage.APPROACH and escorting(b)==2 and not targets(b).is_empty()

static func support_stations(shore:Map,target:Vector2)->Array:
	# 随存活船列前移。最后一列北侧有浅滩，命令本身就应指向可航行的格子。
	var shift:=Vector2i(maxi(0,Map.grid(target).x-Map.FRONT.x),0)
	var stations:Array=[]
	for cell:Vector2i in SUPPORT:
		stations.append(shore.nearby(Map.at(cell+shift),true))
	return stations

func issue_primary(b) -> bool:
	if ended() or channel_start>=0:
		return false
	var actor:=who(b)
	if not actor or not actor.active():
		return false
	if stage==Stage.APPROACH and can_ignite(b):
		return ignite(b)
	requested=true
	var point:=spot(b)
	if stage==Stage.APPROACH or stage==Stage.WITHDRAW:
		var positions:Array=support_stations(b.terrain,point) if stage==Stage.APPROACH else WITHDRAW
		if stage==Stage.APPROACH:
			b.issue(actor,"move",point)
		for i in 2:
			var ship:Unit=b.get_kind(["escort2","escort5"][i])
			b.issue(ship,"move",Map.at(positions[i]))
		if stage==Stage.APPROACH:
			b.note("三船同进。贴近官船，待船身进入火圈再举火。",4.2)
		else:
			b.note("阮小二已接到刘唐，双船撤向南泽。",4.)
	else:
		b.issue(actor,"move",point)
	b.emit("order",point,actor.uid)
	return true

func assigned(uid:int,b) -> bool:
	if ended() or not requested:
		return false
	var u:=who(b)
	return (u!=null and uid==u.uid) or (stage==Stage.WITHDRAW and b.get_unit(uid).kind=="escort5")

func user_order(b, u:Unit, p:Vector2, verb:String) -> void:
	if not requested and not ended() and who(b)==u and verb=="move" and p.distance_squared_to(spot())<32.*32.:
		requested=true
		return
	if not assigned(u.uid,b) or stage==Stage.APPROACH:
		return
	if verb!="move" or p.distance_squared_to(spot())>64.*64.:
		cancel(b)

func cancel(b) -> void:
	if ended():
		return
	if channel_start>=0:
		var actor:=who(b)
		if actor:
			actor.channel_end=0
		b.note("行动已中断，可重新下令。",2.7)
	channel_start=-1
	requested=false

func _next(b, kind:int, message:String) -> void:
	var u:=who(b)
	if u:
		u.channel_end=0
		if u.active() and u.order=="move":
			u.reset_command("hold" if u.ship else "watch")
	channel_start=-1
	requested=false
	stage=kind
	b.note(message,5.1)
	b.emit("chapter",spot(),0,stage)

func _begin(b, u:Unit, duration:int) -> void:
	channel_start=b.tick
	channel_ticks=duration
	u.channel_end=b.tick+duration
	u.reset_command("hold")
	u.strike_tick=-1
	if stage==Stage.WIND:
		u.heading=Vector2(.71,.704)
		b.emit("wind",u.pos,u.uid)
		b.note("公孙胜踏罡步斗，风起水泊。",2.2)
	elif stage==Stage.BOARD:
		u.heading=Vector2(.56,.83)
		b.emit("load",u.pos,u.uid)

func _check_channel(b, u:Unit) -> void:
	var near:=u.pos.distance_to(spot())
	var allowed:=64. if stage==Stage.WIND else 48.
	if stage==Stage.WITHDRAW:
		var other:Unit=b.get_kind("escort5")
		if not other or other.pos.distance_to(spot())>SAFE_GROUP or near>SAFE_GROUP:
			channel_start=-1
			u.channel_end=0
			return
		for foe:Unit in b.units:
			if foe.active() and foe.side==1 and not foe.building and foe.pos.distance_squared_to(spot())<WITHDRAW_CLEARANCE*WITHDRAW_CLEARANCE:
				if b.tick>next_status:
					b.note("南泽仍有官军，击退后再撤。",3.)
					next_status=b.tick+3*T
				channel_start=-1
				u.channel_end=0
				return
		allowed=SAFE_GROUP
	if stage==Stage.RETURN:
		allowed=68.
	if near>allowed or u.stun_until>b.tick:
		if channel_start>=0:
			channel_start=-1
			u.channel_end=0
		return
	# The hero can begin within the original trigger if blocked. Prefer a centred stance on arrival.
	if not u.stopped() and (stage!=Stage.WITHDRAW or near>51.) and near>7.:
		return
	if stage==Stage.BOARD:
		var small:Unit=b.get_kind("fireboat")
		if small.pos.distance_to(Map.at(Map.SKIFF))>80. or b.wood<60:
			cancel(b)
			b.note("小船须停靠主码头，并留足 60 木。",4.)
			return
	if channel_start<0:
		_begin(b,u,(2 if stage<=Stage.BOARD else 1)*T)
		return
	if b.tick-channel_start<channel_ticks:
		return
	match stage:
		Stage.WIND:
			wind_tick=b.tick
			b.emit("wind_done",u.pos,u.uid)
			_next(b,Stage.BOARD,"风向已转。命刘唐去主码头登船备火。")
		Stage.BOARD:
			boarded_tick=b.tick
			b.wood-=60
			u.embarked=true
			b.get_kind("fireboat").title="刘唐 · 火船"
			_next(b,Stage.APPROACH,"刘唐已登船。令火船与两艘接应船一同出港。")
		Stage.WITHDRAW:
			safe_tick=b.tick
			_next(b,Stage.RETURN,"双船抵达南泽。请阮小二送刘唐平安返岸。")
		Stage.RETURN:
			var hero:Unit=b.get_kind("liutang")
			hero.embarked=false
			hero.pos=Map.at(Map.LANDING)
			hero.previous=hero.pos
			hero.reset_command()
			u.title="阮小二"
			finish(b,true,"官船尽破，刘唐平安返岸。" if direct_win else "火起连船，双舟俱还。刘唐已平安返岸。")

func ignite(b) -> bool:
	if not can_ignite(b):
		return false
	var lit:=targets(b)
	var actor:Unit=b.get_kind("fireboat")
	fire_tick=b.tick
	burn_center=actor.pos
	actor.removed=true
	actor.clear_march()
	b.get_kind("escort2").title="阮小二 · 刘唐"
	for key in ["escort2","escort5"]:
		b.get_kind(key).haste_until=b.tick+9*T
	b.emit("flare",burn_center,actor.uid)
	for ship in lit:
		_light(b,ship,.14)
	first_burns=burned.size()
	_next(b,Stage.WITHDRAW,"连船已燃！速令阮氏双船撤至南泽。")
	return true

func _light(b, ship:Unit, fraction:float) -> void:
	burned.append(ship.uid)
	ship.fire_until=fire_tick+BURN
	ship.slow_factor=.35
	ship.slow_until=ship.fire_until
	b.deal(b.get_kind("escort2"),ship,fraction*ship.max_hp,true,"flame")
	b.emit("burn",ship.pos,ship.uid)

func _burn(b) -> void:
	var elapsed:int=b.tick-fire_tick
	if elapsed==T:
		var sources:=burned.duplicate()
		for ship:Unit in b.units:
			if not ship.ship or ship.side!=1 or not ship.active() or ship.uid in sources:
				continue
			for id in sources:
				var origin:Unit=b.get_unit(id)
				if origin.active() and origin.pos.distance_squared_to(ship.pos)<=SPREAD*SPREAD:
					_light(b,ship,.08)
					next_burns+=1
					break
			if next_burns==4:
				break
		if next_burns:
			b.note("风助火势，又有 %d 艘官船起火！"%next_burns,3.8)
	if elapsed>0 and elapsed<=BURN:
		for id in burned:
			var u:Unit=b.get_unit(id)
			if u and u.active():
				b.deal(b.get_kind("escort2"),u,u.max_hp*(.25/BURN),true,"dot")

func has_targets(b) -> bool:
	for u:Unit in b.units:
		if u.active() and u.side==1 and u.ship:
			return true
	return false

func advance(b) -> void:
	if ended():
		return
	if fire_tick>=0 and b.tick-fire_tick<=BURN:
		_burn(b)
	if sent_waves<4 and b.tick>=[12,55,102,151][sent_waves]*T:
		_send_wave(b,[9,14,17,20][sent_waves])
	if not b.get_kind("hall").active():
		finish(b,false,"忠义堂已失。")
		return
	if stage==Stage.WIND and not b.get_kind("gongsun").active():
		finish(b,false,"公孙胜未能完成祭风。")
		return
	if b.get_kind("liutang").hp<=0.:
		finish(b,false,"刘唐未能平安归来。")
		return
	if not b.get_kind("escort2").active() or (stage<Stage.RETURN and not b.get_kind("escort5").active()):
		finish(b,false,"接应船沉没，无法护送刘唐。")
		return
	if stage<=Stage.APPROACH and not b.get_kind("fireboat").active():
		finish(b,false,"举火小船沉没。")
		return
	if stage<=Stage.APPROACH and not has_targets(b):
		direct_win=true
		if stage==Stage.APPROACH:
			b.get_kind("fireboat").removed=true
			b.get_kind("escort2").title="阮小二 · 刘唐"
			_next(b,Stage.WITHDRAW,"官船已尽破。令双船护送刘唐撤往南泽。")
		else:
			finish(b,true,"梁山水军已全歼来犯官船。")
		return
	if requested and stage!=Stage.APPROACH:
		_check_channel(b,who(b))

func finish(b, success:bool, message:String) -> void:
	ended_at=b.tick
	reason=message
	stage=Stage.WON if success else Stage.LOST
	channel_start=-1
	requested=false
	b.emit("win" if success else "loss",Map.at(Map.LANDING))

func capture() -> Dictionary:
	var d:={}
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			d[p.name]=get(p.name)
	return d.duplicate(true)

func restore(d:Dictionary) -> void:
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and d.has(p.name):
			set(p.name,d[p.name])
