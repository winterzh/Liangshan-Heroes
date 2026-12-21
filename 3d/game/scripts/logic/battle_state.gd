extends RefCounted
## Deterministic fixed-rate simulation. No Node, rendering, file IO or frame timing dependencies.
const Map=preload("res://maps/liangshan.gd")
const Unit=preload("res://scripts/logic/force.gd")
const Mission=preload("res://scripts/logic/mission.gd")
const Sight=preload("res://scripts/logic/sight.gd")
const Formation=preload("res://scripts/logic/formation.gd")
const T:=Unit.TICK_RATE
const DT:=1./T
const DIST:=128.
const CELLS:=15
const CAP:=48
const SAVE_VERSION:=3
var terrain:Map
var sight:=Sight.new()
var mission:=Mission.new()
var tick:=0
var units:Array[Unit]=[]
var cast:Dictionary={}
var bins:Array=[]
var rng:=RandomNumberGenerator.new()
var projectiles:Array=[]
var conditions:Array=[]
var events:Array=[]
var gold:=380
var wood:=280
var recruits:Array=[]
var peak:=0
var damage_events:=0
var total_kills:=0
var replenished:=0
var benchmark:=0
var last_note:=""
var note_until:=0
var supplied:=0
var selected_ids:Array[int]=[]
var groups:={}
var formation:=0
var queue_version:=0
var max_fighting:=0
var last_fighting:=0
var sight_checks:=0

func setup(map:Map,stress:int=0) -> void:
	terrain=map
	rng.seed=794321
	bins.resize(CELLS*CELLS)
	for i in bins.size():
		bins[i]=[]
	benchmark=stress
	if stress:
		sight.reveal=true
		_stress(stress)
	else:
		mission.start(self)
		selected_ids=[get_kind("gongsun").uid]
		groups={1:[get_kind("gongsun").uid],2:[get_kind("linchong").uid],3:[get_kind("liutang").uid],4:[get_kind("escort2").uid,get_kind("escort5").uid]}
	_rebuild_bins()
	sight.update(units)

func spawn(kind:String,team:int,p:Vector2) -> Unit:
	var u:=Unit.new()
	u.configure(units.size()+1,kind,team,p)
	if not u.building and not terrain.can(Map.grid(p),u.ship):
		var snapped:=terrain.nearby(p,u.ship)
		assert(Map.valid(snapped))
		u.pos=Map.at(snapped)
		u.previous=u.pos
		u.home=u.pos
		u.goal=u.pos
	units.append(u)
	if kind not in cast:
		cast[kind]=u
	peak=maxi(peak,units.size())
	return u

func get_unit(id:int) -> Unit:
	return units[id-1] if id>0 and id<=units.size() else null

func get_kind(key:String) -> Unit:
	return cast.get(key)

func emit(kind:String,p:Vector2,uid:=0,other:=0,extra:Variant=null) -> void:
	events.append({"type":kind,"p":p,"uid":uid,"other":other,"extra":extra,"tick":tick})

func note(s:String,sec:=3.5) -> void:
	last_note=s
	note_until=tick+roundi(sec*T)

func available(u:Unit) -> bool:
	return u and u.side==0 and u.active() and (u.kind!="fireboat" or mission.stage==Mission.Stage.APPROACH)

func resolve(ids:Array, commandable:=false) -> Array[Unit]:
	var found:Array[Unit]=[]
	for id in ids:
		var u:=get_unit(id)
		if u and u.active() and (not commandable or available(u)):
			found.append(u)
	return found

func select(ids:Array,additive:=false) -> void:
	if not additive:
		selected_ids.clear()
	for u in resolve(ids):
		if u.side!=0 and (not sight.visible(u.pos) or not selected_ids.is_empty()):
			continue
		if u.uid in selected_ids:
			if additive:
				selected_ids.erase(u.uid)
			continue
		if u.side==0 and not selected_ids.is_empty() and get_unit(selected_ids[0]).side!=0:
			selected_ids.clear()
		selected_ids.append(u.uid)

func group(key:int,save:bool) -> void:
	if save:
		var ids:Array[int]=[]
		for u in resolve(selected_ids,true):
			ids.append(u.uid)
		groups[key]=ids
		note("编队 %d 已记录，共 %d 名。"%[key,ids.size()],1.7)
	else:
		select(groups.get(key,[]))

func command(ids:Array,verb:String,p:Vector2,foe:=0,queue:=false,angle:=Vector2.ZERO) -> bool:
	var teams:=[[],[]]
	var marked:=get_unit(foe)
	if verb=="attack" and (not marked or not marked.active() or marked.side==0 or not sight.visible(marked.pos)):
		note("此处没有可见的敌军。",2.)
		return false
	for u in resolve(ids,true):
		if u.building or u.locked:
			continue
		if verb=="attack" and (u.power<=0. or u.ship!=marked.ship and u.reach<100.):
			continue
		teams[int(u.ship)].append(u)
	var issued:=0
	for team in teams:
		if team.is_empty():
			continue
		var members:Array[Unit]=[]
		members.assign(team)
		var slots:=Formation.slots(members,p,formation,angle)
		for u in members:
			var point:Vector2=slots[u.uid] if verb in ["move","engage"] else p
			if queue and (u.order in ["move","engage","attack"] or not u.next_orders.is_empty()):
				if u.next_orders.size()<12:
					u.next_orders.append([verb,point,foe])
					issued+=1
				continue
			if not benchmark:
				mission.user_order(self,u,point,verb)
			if issue(u,verb,point,foe):
				issued+=1
	if issued:
		emit("order_attack" if verb in ["attack","engage"] else "order",p,0,foe)
		return true
	note("请选择可执行该命令的我方部队。",2.)
	return false

func issue(u:Unit,verb:String,p:Vector2,foe:=0,keep_queue:=false) -> bool:
	if not u or not u.active() or u.building or u.locked:
		return false
	if not keep_queue:
		u.next_orders.clear()
	u.strike_target=0
	u.strike_tick=-1
	u.start_attack=-300
	u.reset_command(verb)
	if verb=="attack":
		var victim:=get_unit(foe)
		if not victim or not victim.active():
			u.reset_command()
			return false
		u.target=foe
		u.goal=victim.pos
	elif verb in ["move","engage"]:
		u.goal=Map.bound(p)
		u.path=terrain.route(u.pos,u.goal,u.ship)
		if u.path.is_empty():
			u.reset_command("hold" if u.ship else "watch")
			return false
		u.goal=u.path[-1]
	return true

func _arrived(u:Unit) -> void:
	if not u.next_orders.is_empty():
		var item:Array=u.next_orders.pop_front()
		issue(u,item[0],item[1],item[2],true)
	else:
		u.reset_command("hold" if u.ship else "watch")

func primary() -> bool:
	if benchmark or mission.ended():
		return false
	var actor:=mission.who(self)
	if mission.stage in [Mission.Stage.APPROACH,Mission.Stage.WITHDRAW]:
		var escorts:=[get_kind("escort2").uid,get_kind("escort5").uid]
		if mission.stage==Mission.Stage.APPROACH and not mission.can_ignite(self):
			escorts.push_front(actor.uid)
		select(escorts)
	else:
		select([actor.uid])
	return mission.issue_primary(self)

func population(reserved:=false) -> int:
	var count:=0
	for u in units:
		if u.side==0 and u.hp>0 and not u.removed:
			count+=u.pop
	if reserved:
		for x in recruits:
			count+=Unit.UNITS[x.kind][9]
	return count

func train(key:String) -> bool:
	if key not in Unit.COST or benchmark or mission.ended():
		return false
	if key=="guard" and not get_kind("barracks").active():
		note("步军营已被摧毁。")
		return false
	var c:Array=Unit.COST[key]
	if gold<c[0] or wood<c[1]:
		note("金木不足，稍候山寨补给。")
		return false
	if mission.stage<=Mission.Stage.BOARD and wood-c[1]<60:
		note("码头备火须预留 60 木。")
		return false
	if population(true)+int(Unit.UNITS[key][9])>CAP:
		note("人口已满。")
		return false
	if recruits.size()>=6:
		note("队列已满。")
		return false
	gold-=c[0]
	wood-=c[1]
	recruits.append({"kind":key,"total":c[2]*T,"left":c[2]*T})
	queue_version+=1
	emit("train",Map.at(Map.HALL))
	note("已安排招募%s。"%Unit.UNITS[key][0])
	return true

func refund(index:int) -> void:
	if index<0 or index>=recruits.size():
		return
	var c:Array=Unit.COST[recruits[index].kind]
	gold+=c[0]
	wood+=c[1]
	recruits.remove_at(index)
	queue_version+=1
	note("招募取消，金木已返还。",2.3)

func _economy() -> void:
	if tick%(12*T)==0 and get_kind("hall").active():
		gold+=16
		wood+=9
		supplied+=1
	if recruits.is_empty():
		return
	var q:Dictionary=recruits[0]
	if q.kind=="guard" and not get_kind("barracks").active():
		refund(0)
		return
	q.left-=1
	if q.left<=0:
		var loc:=Map.at(Vector2i(25,31) if q.kind=="guard" else Vector2i(18,53))
		var u:=spawn(q.kind,0,loc)
		issue(u,"move",Map.at(Vector2i(29,32) if not u.ship else Vector2i(26,53)))
		recruits.remove_at(0)
		queue_version+=1
		note("%s 已就绪。"%u.title)
		emit("ready",loc,u.uid)

func _rebuild_bins() -> void:
	for b in bins:
		b.clear()
	for u in units:
		if u.active():
			bins[int(u.pos.y/DIST)*CELLS+int(u.pos.x/DIST)].append(u)

func _nearest(u:Unit,r:float) -> int:
	var best:=0
	var closest:=r*r
	var low:=(u.pos-Vector2.ONE*r)/DIST
	var high:=(u.pos+Vector2.ONE*r)/DIST
	for j in range(maxi(0,int(low.y)),mini(CELLS,int(high.y)+1)):
		for k in range(maxi(0,int(low.x)),mini(CELLS,int(high.x)+1)):
			for foe:Unit in bins[j*CELLS+k]:
				if foe.side==u.side or not foe.active() or (u.ship!=foe.ship and u.reach<100.):
					continue
				var distance:=u.pos.distance_squared_to(foe.pos)
				if distance>closest or (u.side==0 and not sight.visible(foe.pos)):
					continue
				if u.order=="hold" and not _in_range(u,foe):
					continue
				if not u.ship and u.reach<100. and not foe.building and not terrain.line_free(u.pos,foe.pos,false):
					continue
				best=foe.uid
				closest=distance
	return best

func _in_range(u:Unit,foe:Unit) -> bool:
	var r:=u.reach+foe.radius
	return u.pos.distance_squared_to(foe.pos)<=r*r

func _lose(u:Unit) -> void:
	u.target=0
	u.clear_march()
	if u.order=="attack":
		_arrived(u)
	elif u.order=="engage":
		u.path=terrain.route(u.pos,u.goal,u.ship)
	elif u.order=="watch" and u.pos.distance_squared_to(u.home)>80.*80.:
		u.path=terrain.route(u.pos,u.home,u.ship)
	u.next_scan=tick

func _step_unit(u:Unit) -> void:
	u.previous=u.pos
	u.gait=0.
	if u.building or u.channel_end>tick or u.stun_until>tick or u.skill_until>tick:
		return
	if u.strike_tick>=0:
		if tick>=u.strike_tick:
			_strike(u)
		return
	if u.order=="move":
		_walk(u)
		if u.stopped():
			_arrived(u)
		return
	var target:=get_unit(u.target)
	if target and (not target.active() or (u.side==0 and not sight.visible(target.pos)) or (u.order=="watch" and u.home.distance_squared_to(target.pos)>minf(323.,u.vision+40.)**2) or (u.order=="hold" and not _in_range(u,target))):
		_lose(u)
		target=null
	if not target and tick>=u.next_scan and u.power>0.:
		var r:=u.reach+65. if u.order=="hold" else maxf(u.reach+20.,137. if not u.ship else 223.)
		u.target=_nearest(u,r)
		u.next_scan=tick+5+(u.uid%3)
		target=get_unit(u.target)
	if target:
		var d:=target.pos-u.pos
		if d.length_squared()>.0001:
			u.heading=d.normalized()
		if _in_range(u,target):
			u.clear_march()
			if tick>=u.next_attack:
				var speed:=(1.5 if u.courage_until>tick else 1.)*(.85 if u.soaked_until>tick else 1.)
				u.start_attack=tick
				u.next_attack=tick+roundi(u.period*T/speed)
				u.strike_tick=tick+(5 if u.ship else 10)
				u.strike_target=target.uid
				emit("swing",u.pos,u.uid,target.uid)
			return
		if u.order=="hold" or u.locked:
			return
		if u.reach<100. and not target.building and d.length_squared()<82.*82. and terrain.line_free(u.pos,target.pos,u.ship):
			var scalar:=minf(d.length(),_speed(u)*DT)
			u.pos+=u.heading*scalar
			u.gait=scalar*T
			return
		if tick>=u.next_path and (u.stopped() or u.path[-1].distance_squared_to(target.pos)>32.*32.):
			u.path=terrain.route(u.pos,target.pos,u.ship)
			u.path_i=0
			u.next_path=tick+10+u.uid%6
		_walk(u)
		return
	if not u.stopped():
		_walk(u)
	elif u.order=="engage":
		_arrived(u)

func _speed(u:Unit) -> float:
	var v:=u.speed*u.boost
	if u.haste_until>tick:
		v*=1.28
	if u.slow_until>tick:
		v*=u.slow_factor
	return v

func _walk(u:Unit) -> void:
	var step:=_speed(u)*DT
	var old:=u.pos
	while step>.00001 and not u.stopped():
		var p:=u.path[u.path_i]
		var d:=p-u.pos
		var length:=d.length()
		if length>.01:
			u.heading=d/length
		var next:=p if length<=step else u.pos+u.heading*step
		if Map.grid(u.pos)!=Map.grid(next) and not terrain.line_free(u.pos,next,u.ship):
			# A neighbouring unit displaced this one towards a wall. Replan before crossing.
			if tick>=u.next_path:
				u.path=terrain.route(u.pos,u.path[-1],u.ship)
				u.path_i=0
				u.next_path=tick+7
			break
		u.pos=next
		if length<=step:
			u.path_i+=1
		step-=length
	u.gait=old.distance_to(u.pos)*T

func _push(u:Unit,dist:Vector2) -> void:
	if u.building or u.locked or u.channel_end>tick:
		return
	var dest:=Map.bound(u.pos+dist)
	if Map.grid(u.pos)==Map.grid(dest) or terrain.line_free(u.pos,dest,u.ship):
		u.pos=dest

func _crowd() -> void:
	# Symmetric displacement, once per unordered pair. Adjacent cells only.
	for u in units:
		if not u.active() or u.building or u.locked:
			continue
		var reach:=53. if u.ship else 28.
		var low:=(u.pos-Vector2.ONE*reach)/DIST
		var high:=(u.pos+Vector2.ONE*reach)/DIST
		for j in range(maxi(0,int(low.y)),mini(CELLS,int(high.y)+1)):
			for k in range(maxi(0,int(low.x)),mini(CELLS,int(high.x)+1)):
				for v:Unit in bins[j*CELLS+k]:
					if v.uid<=u.uid or u.ship!=v.ship or v.building or not v.active():
						continue
					var gap:=(u.radius+v.radius)*(.96 if u.ship else .93)
					var delta:=u.pos-v.pos
					var d2:=delta.length_squared()
					if d2>=gap*gap:
						continue
					var length:=sqrt(d2)
					var vector:=(delta/length if length>.001 else Vector2.from_angle(u.uid+v.uid))*(gap-length)
					var bias:=.5
					if u.stopped() and not v.stopped():
						bias=.23
					elif v.stopped() and not u.stopped():
						bias=.77
					_push(u,vector*bias)
					_push(v,-vector*(1.-bias))

func _aura() -> void:
	var hero:=get_kind("gongsun")
	for u in units:
		u.boost=1.15 if hero and hero.active() and not u.ship and u.side==0 and hero.pos.distance_squared_to(u.pos)<=175.*175. else 1.

func _strike(u:Unit) -> void:
	var victim:=get_unit(u.strike_target)
	u.strike_tick=-1
	u.strike_target=0
	if not victim or not victim.active() or not u.active():
		return
	if u.soaked_until>tick and rng.randf()<.2:
		emit("miss",victim.pos,victim.uid)
		return
	var value:=u.power*(1.3 if u.courage_until>tick else 1.)
	if u.reach>100.:
		var flight:=maxi(3,ceili(u.pos.distance_to(victim.pos)*T/(320. if u.kind=="gongsun" else 247.)))
		var bolt:={"p":u.pos,"attacker":u.uid,"to":victim.uid,"start":tick,"finish":tick+flight,"damage":value,"gold":u.kind=="gongsun"}
		projectiles.append(bolt)
		emit("bolt",u.pos,u.uid,victim.uid,bolt)
	elif u.pos.distance_squared_to(victim.pos)<pow(u.reach+victim.radius+9.,2.) and (victim.building or terrain.line_free(u.pos,victim.pos,u.ship)):
		deal(u,victim,value,false,"melee")

func _missiles() -> void:
	for i in range(projectiles.size()-1,-1,-1):
		var bolt:Dictionary=projectiles[i]
		if tick<bolt.finish:
			continue
		var victim:=get_unit(bolt.to)
		if victim and victim.active():
			deal(get_unit(bolt.attacker),victim,bolt.damage,false,"gold" if bolt.gold else "arrow")
		projectiles.remove_at(i)

func deal(source:Unit,u:Unit,amount:float,ignore_armor:=false,kind:="test") -> float:
	if not u or not u.active() or amount<=0.:
		return 0.
	var damage:=amount if ignore_armor else amount/(1.+u.armor*.05)
	if u.guard_until>tick:
		damage*=.65
	damage=minf(u.hp,damage)
	u.hp-=damage
	if source:
		source.damage_done+=damage
	damage_events+=1
	if kind!="dot" or tick%15==0:
		u.hit_at=tick
		emit("hit",u.pos,u.uid,source.uid if source else 0,{"value":damage,"kind":kind})
	if u.hp<=.000001:
		u.hp=0.
		if benchmark:
			u.hp=u.max_hp
			replenished+=1
			return damage
		u.died_at=tick
		u.clear_march()
		u.strike_tick=-1
		if source:
			source.kills+=1
			if source.side==0:
				total_kills+=1
		emit("death",u.pos,u.uid)
		if u.kind=="barracks":
			note("步军营失守，无法再招募朴刀手。")
	elif u.riposte and u.guard_until>tick and kind=="melee" and source and source.active() and u.pos.distance_to(source.pos)<=120.:
		u.riposte=false
		emit("counter",u.pos,u.uid,source.uid)
		u.start_attack=tick
		deal(u,source,55.,true,"counter")
		if source.active():
			var backward:=u.pos.direction_to(source.pos)
			for j in 10:
				_push(source,backward*7.)
			source.stun_until=tick+T
			source.strike_tick=-1
	return damage

func skill(u:Unit,index:int,point:=Vector2.ZERO) -> bool:
	if not u or not available(u) or not u.hero or u.channel_end>tick or u.stun_until>tick or u.skill_until>tick:
		note("主将正在行动，暂不能施展。",2.)
		return false
	if index<0 or index>=Unit.SKILLS[u.kind].size() or u.cds[index]>tick:
		note("招式尚未就绪。",2.)
		return false
	var rec:Array=Unit.SKILLS[u.kind][index]
	var reach:float=rec[3]
	if reach>0.:
		if not sight.visible(point) or point.distance_squared_to(u.pos)>reach*reach:
			note("请在主将施法范围内选择已探明的目标。",2.7)
			return false
		u.heading=u.pos.direction_to(point)
	else:
		point=u.pos
	u.cds[index]=tick+int(rec[1])*T
	u.skill_until=tick+(14 if u.kind=="gongsun" else 7)
	u.skill_start=tick
	u.skill_name=rec[0]
	u.skill_target=point
	u.strike_tick=-1
	u.start_attack=-300
	if u.kind=="gongsun":
		if index==0:
			emit("thunder",point,u.uid,0,rec[2])
			for foe in units:
				if foe.side==1 and foe.active() and foe.pos.distance_squared_to(point)<=95.*95.:
					deal(u,foe,40.,true,"thunder")
					foe.slow_until=tick+75
					foe.slow_factor=.5
		else:
			conditions.append({"type":"rain","p":point,"radius":100.,"end":tick+6*T,"start":tick,"uid":u.uid})
			emit("rain",point,u.uid)
	elif u.kind=="linchong":
		u.guard_until=tick+2*T
		u.riposte=true
		emit("guard",point,u.uid)
	elif index==0:
		u.courage_until=tick+9*T
		emit("courage",point,u.uid)
	else:
		for foe in units:
			if foe.side==1 and foe.active() and foe.pos.distance_squared_to(point)<=38.*38.:
				deal(u,foe,50.,true,"sweep")
		emit("sweep",point,u.uid)
	note("%s · %s"%[u.title,rec[0]],1.6)
	return true

func _weather() -> void:
	for i in range(conditions.size()-1,-1,-1):
		var field:Dictionary=conditions[i]
		if tick%3==0:
			for u in units:
				if u.side==1 and u.active() and u.pos.distance_squared_to(field.p)<=10000.:
					u.soaked_until=tick+4
					deal(get_unit(field.uid),u,.2,true,"dot")
		if tick>=field.end:
			conditions.remove_at(i)

func advance() -> void:
	if not benchmark and mission.ended():
		return
	tick+=1
	_rebuild_bins()
	if not benchmark:
		_economy()
		if (tick-1)%5==0:
			_aura()
			sight.update(units)
		if not conditions.is_empty():
			_weather()
		_missiles()
	var engaged:=0
	for u in units:
		if not u.active():
			continue
		_step_unit(u)
		if u.target>0:
			engaged+=1
	max_fighting=maxi(max_fighting,engaged)
	last_fighting=engaged
	if tick%2==0:
		_crowd()
	if not benchmark:
		mission.advance(self)
		for i in range(selected_ids.size()-1,-1,-1):
			var u:=get_unit(selected_ids[i])
			if not u or not u.active() or u.side==1 and not sight.visible(u.pos):
				selected_ids.remove_at(i)

func _stress(n:int) -> void:
	# Parallel rows of opposing pairs. Revive on lethal hits to keep the specified load constant.
	var pairs:=ceili(n*.5)
	var columns:=ceili(sqrt(float(pairs)*3.86))
	var rows:=ceili(float(pairs)/columns)
	for i in pairs:
		var x:=(i%columns-(columns-1)*.5)*17.6
		var z:=(floori(float(i)/columns)-(rows-1)*.5)*38.4
		var p:=Vector2(41.5,70.3)*Map.SCALE+Vector2(x,z)
		var a:=spawn("guard",0,p+Vector2(0,10.))
		var b:=spawn("imperial",1,p-Vector2(0,10.))
		a.order="attack"
		b.order="attack"
		a.target=b.uid
		b.target=a.uid
		a.next_attack=i%26
		b.next_attack=(i*11)%27
		a.heading=Vector2.UP
		b.heading=Vector2.DOWN

func capture() -> Dictionary:
	var data:={"version":SAVE_VERSION,"tick":tick,"mission":mission.capture(),"explored":sight.data,
		"units":[],"gold":gold,"wood":wood,"recruits":recruits,"kills":total_kills,"damage_events":damage_events,
		"projectiles":projectiles,"conditions":conditions,"supplied":supplied,"selection":selected_ids,
		"groups":groups,"formation":formation,"rng":rng.state,"peak":peak}
	for u in units:
		data.units.append(u.capture())
	return data.duplicate(true)

func restore(map:Map,data:Dictionary) -> bool:
	if data.get("version",-1)!=SAVE_VERSION or not data.has_all(["mission","tick","units","explored","recruits","groups","selection","rng","conditions","projectiles","gold","wood","formation","kills","supplied","damage_events","peak"]):
		return false
	if not data.units is Array or not data.explored is PackedByteArray or data.explored.size()!=Map.SIDE*Map.SIDE:
		return false
	if data.units.size()<10 or data.units.size()>1000 or not data.mission is Dictionary or not data.mission.has("stage") or data.mission.stage<0 or data.mission.stage>Mission.Stage.LOST:
		return false
	terrain=map
	tick=data.tick
	bins.resize(CELLS*CELLS)
	for i in bins.size():
		bins[i]=[]
	for rec in data.units:
		if not rec is Dictionary or rec.get("kind","") not in Unit.UNITS or rec.get("uid",0)!=units.size()+1 or not rec.get("pos") is Vector2 or not Map.valid(Map.grid(rec.pos)):
			return false
		var u:=spawn(rec.kind,rec.side,rec.pos)
		u.restore(rec)
	for k in ["gongsun","linchong","liutang","escort2","escort5","fireboat","barracks","hall"]:
		if k not in cast:
			return false
	sight.data=data.explored
	sight.version+=1
	gold=data.gold
	wood=data.wood
	recruits=data.recruits
	total_kills=data.kills
	damage_events=data.damage_events
	projectiles=data.projectiles
	conditions=data.conditions
	supplied=data.supplied
	selected_ids.assign(data.selection)
	groups=data.groups
	formation=data.formation
	rng.state=data.rng
	peak=data.peak
	mission.restore(data.mission)
	_rebuild_bins()
	return true
