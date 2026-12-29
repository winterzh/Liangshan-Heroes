extends RefCounted
const Peril=preload("res://chronicle/trials/peril.gd")
## 房间编排只发指令。单位位置、技能状态、战斗判定和死亡均来自当前 SagaBattle。
const Army=preload("res://chronicle/trials/army.gd")
const Rooms=preload("res://chronicle/trials/rooms.gd")
const Arts=preload("res://chronicle/trials/arts.gd")
const Boss=preload("res://chronicle/trials/expedition_boss.gd")
const Story=preload("res://chronicle/trials/voyage.gd")
const Board=preload("res://chronicle/trials/level.gd")
const Glyphs=preload("res://chronicle/trials/runes.gd")
const LAST:=15
enum Phase { READY, FIGHT, WON, LOST }
var phase:=Phase.READY
var run_seed:int
var challenge:=1
var floor_no:=0
var route:=0
var room
var boss
var army
var arena
var battle
var arts:=Arts.new()
var growth=arts.growth
var glyphs:=Glyphs.new()
var heroes:=[]
var enemies:=[]
var summons:=[]
var leader:Dictionary
# 点名和行军是下令那位好汉的意图。换将只切换当前选区。
class Directive:
	var focus:Dictionary={}
	var resume:Dictionary={}
	var point:=Vector2.INF
	var marching:=false
	var borrowed_lock:=false
	var flank_until:=-1
	var flank_side:=1.
	var flank_heading:=Vector2.ZERO

var focus:Dictionary:
	get:return leader.directive.focus if leader.has("directive") else {}
	set(value):leader.directive.focus=value
var point:Vector2:
	get:return leader.directive.point if leader.has("directive") else Vector2.INF
	set(value):leader.directive.point=value
var orders:=[]
var events:=[]
var kills:=0
var bosses:=0
var elapsed:=0
var care:=preload("res://chronicle/trials/recovery.gd").new()
var salve:bool:
	get:return care.bottles>0 and care.remaining(elapsed)==0 and not (army and army.sealed_medicine)
var _step:=0
var outcomes:={}
var trail:={}
var last_result:=""
var last_hit:=""
# 只汇报战场实际扣除的气血。格挡、闪避和护盾吸收不计。
signal harm(hero_id:int,cause:String,lost:float,maximum:float)
## 敌方血条的实扣明细。记录的是扣盾、过量截断以后的数值，不能用于回写伤害。
signal impact(victim_id:int,actor_id:int,cause:String,lost:float,basic:bool)
var fell_to_salvo:=false
var flags:=0
var routed:=0
var volleys:=0
var outplayed:=0
var diverted:=0
var drums:=0
var dodged:=0
var _by_id:={}

func setup(value:int,team:Array,difficulty:=1)->void:
	challenge=clampi(difficulty,0,2)
	run_seed=value
	care.tier=challenge
	arts.setup(value,team,challenge)
	for key in team:
		var info:Dictionary=arts.hero(key)
		var h:=_row(key,heroes.size()+1,0)
		h.label=info.name
		h.merge({"key":key,"info":info,"cd":[0,0,0,0],"dash":0,"immune":0,
			"reach":info.reach,"damage":info.damage,"state":{},"rate":1.})
		heroes.append(h)
	leader=heroes[0]
	enter(next_room(0),0)

func _row(model:String,id:int,team:int)->Dictionary:
	return {"id":id,"model":model,"team":team,"unit":null,"label":Defs.UNITS[model].name,
		"hp":1.,"max_hp":1.,"p":Vector2.ZERO,"boss":false,"selected":false,
		"face":Vector2.RIGHT if team==0 else Vector2.LEFT,"stun":0,"rider":false}

func _route_for(number:int,branch:int)->int:
	if number%3==0:return outcomes.get(number-1,-1) if outcomes.get(number-1,-1)>=0 else 2
	return clampi(branch,0,1) if number in Story.BRANCHES else 0

func next_room(branch:int):
	var n:=floor_no+1
	var result:=Rooms.new()
	result.setup(run_seed,n,n%3==0,_route_for(n,branch))
	return result

func enter(next,branch:int)->void:
	floor_no+=1
	last_hit=""
	fell_to_salvo=false
	room=next
	route=_route_for(floor_no,branch)
	if floor_no in Story.BRANCHES:trail[floor_no]=route
	phase=Phase.READY
	_step=0
	_by_id.clear()
	summons.clear()
	enemies.clear()
	orders.clear()
	events.clear()
	arts.reset()
	for h in heroes:
		var rate:float=h.hp/h.max_hp
		h.rate=minf(1.,rate+(.40 if floor_no%3==0 else .28)*[1.,.88,.60][challenge]) if rate>0 else .50
		h.state={}
		h.directive=Directive.new()
		h.p=Vector2(-17.5,Rooms.SEAM+(0. if heroes.size()==1 else (-1. if h.id==1 else 1.)))
		h.selected=h.id==leader.id
		h.dash=0
		h.immune=0
		h.unit=null
		h.cd.fill(0)
	boss=null
	if floor_no%3==0:
		boss=Boss.new()
		boss.setup(floor_no/3-1,run_seed)
		var chief:=_row(boss.model,10000,1)
		chief.boss=true
		chief.waiting=true
		chief.p=Vector2(14.,Rooms.SEAM)
		chief.hp=0.
		chief.scale=boss.stature()
		enemies.append(chief)
	army=Army.new()

func attach(stage)->void:
	arena=stage
	arena.expedition=self
	battle=stage.battle
	glyphs.setup(self)
	for h in heroes:
		var u=battle.spawn_unit(h.key,0,Board.logic(h.p))
		_bind(h,u)
		growth.apply(h)
		glyphs.equip(h)
		u.hp=u.max_hp*h.rate
		_read(h)
	battle._set_selection([leader.unit])
	battle.play_effect.connect(_effect)
	battle.release_model.connect(_fallen)
	army.setup(self)
	room.arm(stage)
	care.enter(self)
	battle._grid_build()

func _bind(row:Dictionary,u:SagaUnit)->void:
	row.unit=u
	row.rider=u.is_cavalry
	u.encounter=self
	_by_id[u.entity_id]=row

func ground(p:Vector2)->Vector2:
	var clipped:Vector2=room.clamp_point(p)
	var logic:=Board.logic(clipped)
	var grid:GameMap=battle.map
	if grid.is_open_world(logic):return clipped
	var cell:=grid.nearest_open(grid.world_to_cell(logic))
	return Board.meters(grid.cell_to_world(cell))

func soldier(model:String,p:Vector2,hp:float,attack:float,officer:bool=false)->Dictionary:
	var u:SagaUnit=battle.spawn_unit(model,1,Board.logic(ground(p)))
	var row:=_row(model,u.entity_id+100,1)
	_bind(row,u)
	u.max_hp=hp
	u.hp=hp
	u.atk=attack
	u.aggro_range=280.
	if officer:
		u.is_hero=true
		u.display_name="令官" if floor_no in Story.BRANCHES else "先锋"
		row.label=u.display_name
		row.officer=true
	_read(row)
	enemies.append(row)
	return row

func awaken()->void:
	var chief:Dictionary=enemies[0]
	# 首领离玩家太远时沿中线靠近，避免开场蓄力落在镜头之外。
	var point_of_entry:Vector2=leader.p
	var inward:=point_of_entry.direction_to(Vector2(12.,7.5))
	if inward.is_zero_approx():inward=Vector2.RIGHT
	var gap:float=chief.p.distance_to(point_of_entry)
	if gap<9. or gap>18.:chief.p=point_of_entry+inward*13.
	chief.p=ground(chief.p)
	var u:SagaUnit=battle.spawn_unit(chief.model,1,Board.logic(chief.p))
	chief.waiting=false
	_bind(chief,u)
	boss.arrive(self,u)
	_read(chief)
	care.arrival(self)
	for h in living(heroes):
		_read(h)
		h.dash=0
	events.append(["sound","horn"])
	events.append(["note",boss.title+" · "+boss.hint])

func _vitals(row:Dictionary)->bool:
	var u:SagaUnit=row.unit
	if not is_instance_valid(u) or u.hp<=0.:
		row.hp=0.
		return false
	row.max_hp=u.max_hp
	row.hp=u.hp
	row.stun=ceili(u._stun_t*30.)
	return true

func cooldown_ticks(u:SagaUnit,i:int)->int:
	var seconds:float=u.slot_recharge_left(i) if u.slot_max_charges(i)>0 and u.slot_charges(i)==0 else u.ability_slots[i].cd_t
	return ceili(seconds*30.-.00001)

func _read(row:Dictionary)->void:
	if not _vitals(row):return
	var u:SagaUnit=row.unit
	var p:=Board.meters(u.position)
	var v:Vector2=p-row.p
	if v.length_squared()>.0001:row.face=v.normalized()
	row.p=p
	if row.team==0 and row.has("cd"):
		row.damage=u.basic_attack_power()
		row.reach=u.atk_range/Board.SCALE
		for i in 4:
			row.cd[i]=cooldown_ticks(u,i)

func _fallen(u:SagaUnit)->void:
	for rule in glyphs.verses.values():
		if glyphs._living(rule.u):rule.fallen(u)
	var row:Dictionary=_by_id.get(u.entity_id,{})
	if not row:return
	row.hp=0.
	row.unit=null
	_by_id.erase(u.entity_id)
	if row.team==1:
		kills+=1
		if kills%care.EVERY==0:care.drop(self,Board.meters(u.position))
		growth.collect(row)
		if row.get("officer",false):glyphs.banner_down(self)
		if not row.boss:army.fallen(self,row)
		for h in heroes:
			var intent:Directive=h.directive
			if intent.focus==row:
				intent.focus={}
				intent.resume={}

func _effect(key:String,_at:Vector2,data:Dictionary)->void:
	var source=data.get("caster")
	if key!="ability" and is_instance_valid(source) and source is SagaUnit and glyphs.echo_depth==0:
		var watcher=glyphs.verses.get(source.key)
		if watcher and watcher.u==source:watcher.event(key,data)
	if key=="windup":
		var actor=data.get("caster")
		if not is_instance_valid(actor):return
		var owner:Dictionary=_by_id.get(actor.entity_id,{})
		if not owner.has("directive"):return
		var intent:Directive=owner.directive
		# 点将与定身神箭会切换主攻对象，尊重新的点名。其他招式延续施法前的命令。
		var mark=data.get("target_unit")
		if data.get("id","") in ["lin_chrono","hua_pin"] and is_instance_valid(mark) and mark.faction==1:
			intent.borrowed_lock=data.id=="hua_pin"
			intent.focus=_by_id.get(mark.entity_id,{})
			intent.point=Vector2.INF
			intent.marching=false
		intent.resume=intent.focus
		return
	if key not in ["ability","bash"] or data.get("repeat",false):return
	var u=data.get("caster")
	if not is_instance_valid(u):return
	var h:Dictionary=_by_id.get(u.entity_id,{})
	if not h.has("key"):return
	if key=="bash":glyphs.bash(self,h,data)
	else:
		arts.talents.cast(self,h,data)
		glyphs.cast(self,h,data)

func incoming(victim:SagaUnit,attacker:SagaUnit,damage:float,source:String,basic:=false,crit:=false)->float:
	if phase!=Phase.FIGHT:return 0.
	var row:Dictionary=_by_id.get(victim.entity_id,{})
	if row.get("immune",0)>0:
		glyphs.parry(self,row)
		return 0.
	if victim.is_summon and victim.faction==0:
		for verse in glyphs.verses.values():
			if verse.u.entity_id==victim.summoner_entity and glyphs._living(verse.u):
				damage=verse.pet_defend(victim,attacker,damage,source,basic)
				if damage<=0.:return 0.
	if row.has("key") and glyphs.verses.has(row.key):
		glyphs.verses[row.key].incoming_basic=basic
		damage=glyphs.verses[row.key].defend(attacker,damage,source)
		if damage<=0.:return 0.
	if is_instance_valid(attacker) and attacker.faction==0 and victim.faction==1:
		var rule=glyphs.verses.get(attacker.key)
		if rule and rule.u==attacker and glyphs.echo_depth==0 and source!=SagaProjectile.FOLLOWUP and (basic or source in rule.skills):
			damage=rule.outgoing(victim,damage,source,basic,crit)
			if damage<=0.:return 0.
		if source not in arts.gear.SOURCES:damage*=glyphs.factor(self,attacker,"" if source==SagaProjectile.FOLLOWUP else source)
	if row.get("boss",false):
		if is_instance_valid(attacker) and not attacker.summon_kind.is_empty() and (boss.left>0 or boss.rush>0):
			damage*=.5
		damage=boss.damage(self,damage)
	elif row.has("key") and _heavy(source):
		if row.state.get("spores",0)>glyphs.time:
			damage+=victim.max_hp*spore_penalty()
		if challenge>0:damage=minf(damage,victim.max_hp*Peril.giant_limit(challenge))
	return damage

func _heavy(source:String)->bool:
	return source.begins_with("giant_") and source!="giant_fire"

func spore_penalty()->float:
	return .14 if challenge==2 else .10

func stats(u:SagaUnit)->void:
	if u.faction==0 and _by_id.get(u.entity_id,{}).has("key"):glyphs.stats(u)

func recovery(unit:SagaUnit,amount:float,source:String)->float:
	var h:Dictionary=_by_id.get(unit.entity_id,{})
	if not h.has("key") or source in ["health_potion","giant_respite","victory"]:return amount
	if source=="song_banner":
		if h.state.get("banner_pulse",0)>glyphs.time:return 0.
		h.state.banner_pulse=glyphs.time+30
	return amount*.35 if h.state.get("spores",0)>glyphs.time else amount

func dealt(victim:SagaUnit,attacker:SagaUnit,damage:float,source:String,basic:=false,lingering:=false,crit:=false)->void:
	if victim.faction==1 and impact.has_connections():
		impact.emit(victim.entity_id,attacker.entity_id if is_instance_valid(attacker) else -1,source,damage,basic)
	var row:Dictionary=_by_id.get(victim.entity_id,{})
	if row.has("key"):
		if damage>0.:row.state.engaged=_step
		# 普攻没有技能编号。无论有没有监听伤害的回放，结算都要取真正的致命一击。
		var report:=harm.has_connections()
		if damage>0. and (report or victim.hp<=0.):
			var reason:=source
			if reason.is_empty() and is_instance_valid(attacker):
				reason="chief" if arena and attacker==arena.giant else ("arrows" if attacker.is_ranged else "blade")
			if victim.hp<=0.:
				last_hit=reason
				fell_to_salvo=source=="trial_formation" and army.formation.salvo
			if report:harm.emit(row.id,reason,damage,victim.max_hp)
		if damage>0. and is_instance_valid(attacker) and boss and attacker==boss._giant:
			if not lingering:boss.hero_contact(self,victim,basic,source)
			if arena and arena.generals_art:arena.generals_art.contact(victim,source,basic)
		if _heavy(source) and damage>0.:
			var clear_before:bool=row.state.get("spores",0)<=glyphs.time
			row.state.spores=glyphs.time+210
			glyphs.old_attacks(victim)
			if clear_before and row==leader:events.append(["note","中了菇毒！趁破绽用招式命中，或饮药解毒"])
		glyphs.wounded(self,row,attacker)
		if glyphs.verses.has(row.key):glyphs.verses[row.key].hurt(attacker,damage,source,basic)
		for ally in glyphs.verses.values():
			if ally.u!=victim and glyphs._living(ally.u) and ally.has_method("assist"):ally.assist(victim,attacker)
		if basic and not lingering:arts.gear.struck(self,victim,attacker,damage)
	elif is_instance_valid(attacker) and attacker.faction==0:
		var h:Dictionary=_by_id.get(attacker.entity_id,{})
		if h.has("key"):
			if damage>0.:h.state.engaged=_step
			# 水刀旁伤记入战报。只有主击触发普攻、吸血、符文计数与反击。
			if source=="guan_sheng_w" and not basic:return
			# 副箭可以按实损吸血。与主击共用 basic_landed 掷雷，但不重入发箭和连击回调。
			if source==SagaProjectile.FOLLOWUP:
				if basic:arts.gear.drain(h,row,damage,source,true)
				return
			arts.talents.hit(self,h,row,victim,damage,source,basic)
			if source in arts.gear.SOURCES:
				arts.gear.record(h.key,source,damage)
				return
			if row.get("boss",false) and boss._exposed>0 and damage>0. and not lingering and glyphs.echo_depth==0 and attacker.hp>0.:
				var skill:bool=not basic and source in Defs.UNITS[h.key].abilities
				if skill and h.state.get("spores",0)>glyphs.time:
					h.state.spores=0
					events.append(["note",h.label+"反击得手，菇毒已解"])
				if basic or skill:boss.reply(self)
			arts.gear.drain(h,row,damage,source,basic)
			glyphs.hit(self,h,victim,damage,source,basic,crit)
		elif attacker.summon_kind=="tiger":glyphs.tiger(self,attacker,victim,damage)
		if glyphs.echo_depth==0 and (basic or source in battle._abilities):
			for verse in glyphs.verses.values():
				if verse.u!=attacker and glyphs._living(verse.u):verse.ally_hit(attacker,victim,source,basic)

func basic_landed(victim:SagaUnit,attacker:SagaUnit)->void:
	if victim.faction!=1 or not is_instance_valid(attacker) or attacker.faction!=0:return
	if _by_id.get(attacker.entity_id,{}).has("key"):arts.gear.hit(self,attacker,victim)

func living(rows:Array)->Array:
	return rows.filter(func(h):return h.hp>0. and is_instance_valid(h.unit) and h.unit.hp>0.)

func ensure_leader()->bool:
	if leader.hp>0. and is_instance_valid(leader.unit) and leader.unit.hp>0.:return true
	orders.clear()
	var team:=living(heroes)
	if team.is_empty():return false
	_switch(team[0])
	return true

func remaining()->int:
	return army.remaining()+int(boss!=null and (enemies[0].waiting or enemies[0].hp>0))

func action(name:String,arg=null)->void:
	if name=="start":
		if phase==Phase.READY:phase=Phase.FIGHT
		return
	if phase<Phase.WON:orders.append([name,arg])

func _switch(h:Dictionary)->void:
	if h==leader or not is_instance_valid(h.unit) or h.unit.hp<=0.:return
	leader.selected=false
	# 接管正在追赶队长的同伴时解除旧跟随链，防止两人互相追赶。
	if h.unit._state==SagaUnit.ST_FOLLOW and h.unit._follow_target==leader.unit:h.unit.order_stop()
	leader=h
	leader.selected=true
	battle.cancel_armed()
	battle._set_selection([h.unit])

# 玩家明确朝安全地带撤出后，走到终点仍能攻击射程内的敌人；不会为了
# 自动索敌自行走回本次红区。不改姿态和攻击计时，新的进攻命令立即覆盖。
func waiting_out_strike(unit:SagaUnit)->bool:
	var row:Dictionary=_by_id.get(unit.entity_id,{})
	if not row.has("key"):return false
	var s:Dictionary=row.state
	if boss and not boss.warnings.is_empty() and s.get("evade_wave",-1)==boss._counter:return true
	if s.get("reserve_until",0)>_step or (army.formation.left>0 and s.get("flag_until",0)>_step):return true
	if s.has("trap_cover"):
		for i in s.trap_cover:
			var period:Vector2i=s.trap_cover[i]
			if _step>=period.y:continue
			# 上一个周期的命中名单要到触发当步才清空。出圈失败、中招后无需继续等火熄灭。
			if _step<=period.x or not room.traps[i].caught.has(row.id):return true
	return false

# 避让提示只读结算用的底面。护盾不把红区标成安全，过了伤害拍的刀刃和已吃过的火坑不再告警。
func threatens(h:Dictionary,point_at:Vector2=Vector2.INF)->bool:
	var p:Vector2=point_at if point_at.is_finite() else h.p
	for mark in glyphs.markers:
		if mark.danger and mark.owner==h and mark.ring.contains(p):return true
	for zone in army.formation.zones:
		if zone.contains(p):return true
	for trap in room.traps:
		if not trap.area.contains(p):continue
		if trap.area.mesh.visible:return true
		if trap.caught.has(h.id):continue
		if trap.type==Rooms.FIRE and trap.flame.visible:return true
		if trap.type==Rooms.SPEARS:
			var cycle:int=room.trap_step(trap)
			if room._ticks>=cycle and cycle<Rooms.Iron.STRIKE:return true
	if not boss:return false
	for zone in boss.warnings:
		if zone.contains(p):return true
	for fire in boss._fires:
		if fire[0].contains(p):return true
	return false

func _take_cover(dest:Vector2)->void:
	var s:Dictionary=leader.state
	# 闪出后右键微调仍然是在撤离。只保留原有的这一发炮和这轮机关，
	# 点回危险区即取消该处的保护，不能把一次闪避延长到下轮预警。
	var dodging:bool=int(s.get("reserve_until",0))>_step
	s.erase("reserve_until")
	if s.has("trap_cover"):
		for i in s.trap_cover.keys():
			var end:int=s.trap_cover[i].y
			if _step>=end or room.traps[i].area.contains(dest):s.trap_cover.erase(i)
		if s.trap_cover.is_empty():s.erase("trap_cover")
	for mark in glyphs.markers:
		if mark.danger and mark.owner==leader and (dodging or mark.ring.contains(leader.p)) and not mark.ring.contains(dest):
			s.reserve_until=maxi(s.get("reserve_until",0),_step+maxi(0,mark.at+mark.span-glyphs.time))
	if boss and not boss.warnings.is_empty():
		if boss.warnings.any(func(zone):return zone.contains(dest)):return
		s.evade_wave=boss._counter
		for h in living(heroes):
			if h==leader:continue
			# 点名仍在跟人移动，副将上一次撤离的终点可能已经变成新的圈心。
			var old:Vector2=h.state.get("shelter",Vector2.INF)
			var following:bool=old.is_finite() and h.state.get("evade_wave",-1)==boss._counter and (h.state.has("rally_at") or _same_retreat(h.unit,Board.logic(old)))
			if not boss.warnings.any(func(zone):return zone.contains(h.p) or (following and zone.contains(old))):continue
			# 只在主将主动带队撤离并且同伴也在红区时跟出。保留其抬手和出刀。
			if h.unit._hold_order_active or h.unit.stance==SagaUnit.STANCE_HOLD:continue
			var route:Directive=h.directive
			if route.marching and route.point.is_finite() and not boss.warnings.any(func(zone):return zone.contains(route.point)):continue
			h.state.evade_wave=boss._counter
			h.state.shelter=dest
			h.state.rally_at=dest
			_follow_out(h)
		return
	var formation=army.formation
	var safe_from_flag:bool=formation.left>0 and not formation.zones.any(func(zone):return zone.contains(dest))
	if safe_from_flag:s.flag_until=_step+formation.left
	_leave_trap(leader,dest)
	# 双将只有在玩家向安全区发出撤离指令时才一起走。副将单独设的驻守和安全行军优先。
	if heroes.size()<2:return
	for h in living(heroes):
		if h==leader or h.unit._hold_order_active or h.unit.stance==SagaUnit.STANCE_HOLD:continue
		if threatens(h,dest):continue
		var route:Directive=h.directive
		if route.marching and route.point.is_finite() and not threatens(h,route.point):continue
		var retreat:=_leave_trap(h,dest)
		var archery:bool=safe_from_flag and formation.zones.any(func(zone):return zone.contains(h.p))
		if not archery and not retreat:continue
		if archery:h.state.flag_until=_step+formation.left
		h.state.rally_at=dest
		_follow_out(h)

func _leave_trap(h:Dictionary,dest:Vector2)->bool:
	var retreat:=false
	for i in room.traps.size():
		var trap:Dictionary=room.traps[i]
		if not trap.area.contains(h.p) or trap.area.contains(dest):continue
		var cycle:int=room.trap_step(trap)
		var tail:int=Rooms.BURN if trap.type==Rooms.FIRE else (Rooms.Iron.STRIKE if trap.type==Rooms.SPEARS else 1)
		# 指令执行后，本逻辑步的末尾还会推进一次机关时钟。
		var first:=_step-1-cycle
		if cycle>=Rooms.PERIOD-Rooms.windup_steps(trap.type):first+=Rooms.PERIOD
		elif cycle>=tail or room._ticks<cycle or trap.caught.has(h.id):continue
		if not h.state.has("trap_cover"):h.state.trap_cover={}
		h.state.trap_cover[i]=Vector2i(first,first+tail)
		retreat=true
	return retreat

func _follow_out(h:Dictionary)->void:
	var unit:SagaUnit=h.unit
	if not h.state.has("rally_at") or not unit._pending_done or unit._action_queue_busy():return
	if unit._charge_t>0. or unit._charge_dash>0. or unit._stun_t>0. or unit._taunt_t>0.:return
	if not unit._queue.is_empty() or unit._hold_order_active or unit.stance==SagaUnit.STANCE_HOLD:return
	if not waiting_out_strike(unit) or threatens(h,h.state.rally_at):
		h.state.erase("rally_at")
		return
	var dest:=Board.logic(h.state.rally_at)
	if not _same_retreat(unit,dest):unit.order_move(dest)
	h.directive.focus={}
	h.directive.resume={}
	h.directive.borrowed_lock=false
	h.directive.marching=false
	h.directive.point=Vector2.INF
	h.state.erase("rally_at")

func _same_retreat(u:SagaUnit,dest:Vector2)->bool:
	return u._state==SagaUnit.ST_MOVE and u._home.distance_squared_to(dest)<16.

func _passable(u:SagaUnit,p:Vector2,safe:bool)->bool:
	if not u.map.body_open(u.position,p,u.movement_profile,u.radius):return false
	if not battle.can_unit_step(u,p):return false
	return not safe or not threatens(leader,Board.meters(p))

## 正横、正纵移动时，沿坐标轴滑动没有第二条路。短暂停滞后，沿挡路者的肩侧试走一步。
## 只有玩家的普通移动令走这里。完全合围时仍需自行脱身，不能退着走、穿兵或代按闪避。
func passage_step(u:SagaUnit,wp:Vector2,step:float)->Vector2:
	if u!=leader.unit or u._action_queue_busy() or u._taunt_t>0. or step<=0.:return Vector2.INF
	var intent:Directive=leader.directive
	if not intent.marching or not intent.point.is_finite():return Vector2.INF
	var heading:=u.position.direction_to(wp)
	var same:=_step<=intent.flank_until and heading.dot(intent.flank_heading)>.8
	if not same and (u._stuck_t<.18 or _step%3!=1):return Vector2.INF
	var safe:=not threatens(leader,Board.meters(u.position))
	for angle in [15.,30.,45.,60.,75.,90.]:
		for sign_index in (1 if same else 2):
			var side:=intent.flank_side if same else (1. if sign_index==0 else -1.)
			var next:=u.position+heading.rotated(deg_to_rad(angle*side))*step
			if not _passable(u,next,safe):continue
			# 收到接触圆的切线附近，避免每走两步就在直行和大角度侧移之间摆动。
			var high:float=angle
			var low:=high-15.
			for i in 3:
				var mid:=(high+low)*.5
				var closer:=u.position+heading.rotated(deg_to_rad(mid*side))*step
				if _passable(u,closer,safe):
					high=mid
					next=closer
				else:low=mid
			intent.flank_until=_step+9
			intent.flank_heading=heading
			intent.flank_side=side
			return next
	return Vector2.INF

## 玩家重复点名同一人时，不要用追击令撤销刚刚交给前排的开路刀。
## 只认本模式自己的单条续追队列。敌人脱离挡路位置或原目标已可直接交手时照常接管。
func _keep_lock_contact(u:SagaUnit,goal:SagaUnit)->bool:
	if u.is_ranged or u._state!=SagaUnit.ST_CHASE or u._chase_intent!=SagaUnit.CHASE_EXPLICIT:return false
	var current:SagaUnit=u._target
	if not is_instance_valid(current) or current.hp<=0. or current.garrisoned or current._invis_t>0.:return false
	var swinging:bool=not u._pending_done and u._pending_target==current
	if current==goal:return u._queue.is_empty() and (swinging or u._at_attack_position())
	if u._queue.size()!=1 or not u._queue[0].get("trial_clear",false) or u._queue[0].get("target")!=goal:return false
	if swinging:return true
	if u._melee_target_in_range(goal):return false
	var guard:=_lane_guard(u,goal,true)
	return guard==current or (guard!=null and u._at_attack_position())

func _order(name:String,arg)->void:
	# 按住右键调整目标沿用首次落点的回令，与常规模式的 HoldMove 一致。
	var steering:=name=="steer"
	if steering:name="move"
	var u:SagaUnit=leader.unit
	if name in ["stop","hold","lock","move","amove"]:
		if glyphs.verses.has(leader.key):glyphs.verses[leader.key].order(name,arg)
		leader.directive.resume={}
		leader.directive.borrowed_lock=false
		leader.directive.marching=name in ["move","amove"]
		if name!="move":leader.directive.flank_until=-1
		leader.state.erase("evade_wave")
		if name!="move":
			leader.state.erase("reserve_until")
			leader.state.erase("trap_cover")
		leader.state.erase("flag_until")
		leader.state.erase("rally_at")
		leader.state.erase("shelter")
	match name:
		"again":
			var v=glyphs.verses.get(leader.key)
			if v and u.ability_slots[arg[0]].rank>0 and u._stun_t<=0. and u._silence_t<=0. and not v.again(arg[0]).is_empty():
				v.recast(arg[0],arg[1])
		"select":
			if arg>=0 and arg<heroes.size():_switch(heroes[arg])
		"switch":
			for other in living(heroes):
				if other!=leader:
					_switch(other)
					break
		"stance":
			battle._cycle_stance()
			events.append(["note",leader.label+" · "+["进攻","守备","据守","避战"][u.stance]])
		"stop","hold":
			if name=="hold":battle._order_hold_position()
			else:battle._order_stop()
			focus={}
			point=Vector2.INF
		"lock":
			if not is_instance_valid(arg.unit) or arg.unit.hp<=0.:return
			var keep:bool=focus==arg and _keep_lock_contact(u,arg.unit)
			focus=arg
			point=Vector2.INF
			var aim:Vector2=battle.to_screen(arg.unit.position)
			if keep:
				battle._stamp_manual([u],false)
				battle._order_sound(false,"attack_order")
				battle._mark_order(aim,"attack",arg.unit)
			else:battle._issue_context_order(aim,false,false,null,false,Vector2.INF,true,arg.unit)
		"amove","move":
			focus={}
			point=ground(arg)
			var dest:=Board.logic(point)
			if name=="amove":battle._order_amove_at(battle.to_screen(dest),false,true,null)
			else:
				battle._stamp_manual([u],false)
				battle._mark_order(battle.to_screen(dest))
				if not steering:battle._order_sound(false)
				u.order_move(dest)
				_take_cover(point)
		"dash":
			if leader.dash>0 or u._stun_t>0. or u._root_t>0.:return
			var dir:Vector2=leader.p.direction_to(arg) if arg is Vector2 and arg.is_finite() else (leader.p.direction_to(point) if point.is_finite() else leader.face)
			if dir.is_zero_approx():dir=leader.face
			var start:Vector2=u.position
			var end:=start
			for i in 25:
				var p:=end+dir*3.2
				if not battle.map.is_open_world(p,u.movement_profile):break
				end=p
			battle._order_stop()
			battle._do_blink(u,{"dist":80.,"clear_path":true},1.,end,0.,1,[],{})
			leader.dash=81
			leader.immune=13
			glyphs.evade(self,leader,start)
			_take_cover(Board.meters(u.position))
			point=Vector2.INF
			focus={}
			leader.directive.resume={}
			leader.directive.marching=false
		"salve":
			care.drink(self)

func _sync()->void:
	for h in heroes:
		if is_instance_valid(h.unit):_read(h)
	for i in range(enemies.size()-1,-1,-1):
		var e:Dictionary=enemies[i]
		if e.get("waiting",false):continue
		if is_instance_valid(e.unit):_read(e)
		if e.hp<=0. and not e.boss:enemies.remove_at(i)
	summons.clear()
	for u in battle.units:
		if not is_instance_valid(u) or u.faction!=0 or u.hp<=0. or _by_id.has(u.entity_id):continue
		summons.append({"p":Board.meters(u.position),"hp":u.hp,"unit":u,"model":u.key})
	for h in heroes:
		var intent:Directive=h.directive
		if intent.point.is_finite() and h.p.distance_to(intent.point)<.65:
			intent.point=Vector2.INF
			intent.marching=false

func _blocker(u:SagaUnit,dest:Vector2,probe:=Vector2.INF,pursuit:SagaUnit=null)->SagaUnit:
	var near:SagaUnit
	var best:=INF
	var march:=u.position.direction_to(dest)
	for e in enemies:
		if e.hp<=0. or not is_instance_valid(e.unit) or e.unit.hp<=0.:continue
		var foe:SagaUnit=e.unit
		var offset:=foe.position-u.position
		if offset.length_squared()>44.*44. or foe._invis_t>0. or foe.garrisoned:continue
		if offset.dot(march)<=0. or absf(offset.cross(march))>u.radius+foe.radius+2.:continue
		if probe.is_finite():
			# 拐角处两侧都可能贴着兵。只清会挡下这一步、且与自己之间没有实墙的那一个。
			if foe.movement_profile!=u.movement_profile or not foe.story_outcome.is_empty():continue
			if not u.map._segment_open(u.position,foe.position,u.movement_profile):continue
			var after:=probe-foe.position
			if not SagaBattle._blocks_contact_step(u,foe,after,after.length_squared(),u.radius+foe.radius+2.,pursuit):continue
		var score:=offset.length()-.26*offset.dot(march)
		if offset.length()>u.strike_reach(foe):score+=20.
		if score<best:
			best=score
			near=foe
	return near

func _after_cast(h:Dictionary)->void:
	var intent:Directive=h.directive
	var target:Dictionary=intent.focus
	if not target:return
	if target.hp<=0. or not is_instance_valid(target.unit):
		intent.focus={}
		intent.resume={}
		return
	var u:SagaUnit=h.unit
	# 定身神箭由普通战斗的五箭锁定维护。临时点将不能跨过第五箭，令下一次施法折返回旧目标。
	if intent.borrowed_lock:
		if not u.hua_lock_active() and not battle.is_cast_pending(u,2) and u._cast_t<=.0:
			intent.focus={}
			intent.resume={}
			intent.borrowed_lock=false
		return
	if u._giveup_id==target.unit.get_instance_id() and u._giveup_t>0. and u._target!=target.unit:
		intent.focus={}
		intent.resume={}
		return
	if not intent.resume:return
	# 与普通攻击移动分开。只恢复施法前明确点名的目标，尊重新命令和开路队列。
	if intent.resume!=target or not u._queue.is_empty():
		intent.resume={}
		return
	if not u._pending_done or u._action_queue_busy() or u._charge_dash>0. or u._charge_t>0.:return
	if u._stun_t>0. or u._taunt_t>0.:return
	intent.resume={}
	if u._target!=target.unit or u._state!=SagaUnit.ST_CHASE:u.order_attack(target.unit,false,true)

func _lane_guard(u:SagaUnit,goal:SagaUnit,clearing:bool)->SagaUnit:
	# 墙后的目标可能在右方，实际第一段路却向左。补点同一人时，当前路径已指向刀兵，
	# 只在绕路开刀期间复查原目标的路径，以便敌人一让开就能重新追击。
	var turn:=Vector2.INF
	if clearing:
		if u._queue[0].get("trial_bend",false):
			var route:=u.map.find_path(u.position,goal.position,u.faction,u.movement_profile)
			if route.size()<2:return null
			turn=route[0]
	elif u._path_i+1<u._path.size():
		turn=u._path[u._path_i]
	if not turn.is_finite():return _blocker(u,goal.position)
	var probe:=u.position.move_toward(turn,u.current_move_speed(u.position)/Engine.physics_ticks_per_second)
	if not u.map.body_open(u.position,probe,u.movement_profile,u.radius):return null
	return _blocker(u,turn,probe,goal)

func _clear_lane(h:Dictionary)->void:
	# 闯关点名保持原追击意图。只有完全挤住时，临时在队首插入正前方的阻挡者。
	# 走位、施法或重新点名照常覆盖队列，不为开路补伤害或重置攻击间隔。
	var target:Dictionary=h.directive.focus
	if not target or not is_instance_valid(target.unit) or target.unit.hp<=0.:return
	var u:SagaUnit=h.unit
	if u.is_ranged or u._state!=SagaUnit.ST_CHASE or not is_instance_valid(u._target):return
	# 前排被人潮挤开时，只替换自己插入的这一刀，绝不改写玩家排好的任务。
	var clearing:bool=u._queue.size()==1 and u._queue[0].get("trial_clear",false) and u._queue[0].get("target")==target.unit
	if clearing:
		if u._chase_t<.24:return
	elif not u._queue.is_empty() or u._target!=target.unit or u._chase_t<.75:return
	if not u._pending_done or u._stun_t>0. or u._taunt_t>0. or u._root_t>0.:return
	if u._action_queue_busy() or u._at_attack_position() or u.motion_step.length_squared()>.16:return
	var guard:=_lane_guard(u,target.unit,clearing)
	if guard and guard!=target.unit and guard!=u._target:
		if clearing and u.position.distance_to(guard.position)>u.strike_reach(guard):return
		var bend:bool=u._queue[0].get("trial_bend",false) if clearing else u._path_i+1<u._path.size()
		u.order_attack(guard,false,true)
		u.order_attack(target.unit,true,true)
		if u._queue.size()==1:
			u._queue[0].trial_clear=true
			if bend:u._queue[0].trial_bend=true

func _manual(h:Dictionary)->bool:
	var u:SagaUnit=h.unit
	if u._hold_order_active or u.stance==SagaUnit.STANCE_HOLD or u._action_queue_busy() or not u._queue.is_empty():return true
	var intent:Directive=h.directive
	if intent.focus and (intent.resume or u._state==SagaUnit.ST_CHASE and u._target==intent.focus.unit):return true
	if intent.marching:
		if u._state in [SagaUnit.ST_MOVE,SagaUnit.ST_AMOVE] or u._resume_amove:return true
		intent.marching=false
		intent.point=Vector2.INF
	return false

func _companion()->void:
	if heroes.size()<2:return
	for h in living(heroes):
		if h==leader:
			h.state.erase("rally_at")
			h.state.erase("follow_from")
			continue
		var u:SagaUnit=h.unit
		if h.state.has("rally_at"):_follow_out(h)
		if waiting_out_strike(u) or _manual(h):continue
		var from:Vector2=h.state.get("follow_from",Vector2.INF)
		h.state.follow_from=u.position
		if not u._pending_done:continue
		if u._cast_t>0. or u._channel_t>0. or u._charge_dash>0. or u._stun_t>0.:continue
		if battle.is_cast_pending(u,-1):continue
		# 自动跟随的同伴随队建立驻点。队伍越过旧警戒半径后不再向上一处驻点折返。
		if u._state in [SagaUnit.ST_FOLLOW,SagaUnit.ST_IDLE]:
			u._home=u.position
			u._has_home=true
		var gap:float=leader.p.distance_to(h.p)
		if gap>9.:
			# 只在自动跟随受阻时清开身旁的敌人。能走就继续追赶，不切断普攻前摇。
			if from.is_finite() and u.position.distance_squared_to(from)<7.*7.:
				var blocker:=_blocker(u,leader.unit.position)
				if blocker:
					if u._target!=blocker:u.order_attack(blocker)
					continue
			if u._state!=SagaUnit.ST_FOLLOW:u.order_follow(leader.unit)
		elif u._state in [SagaUnit.ST_IDLE,SagaUnit.ST_FOLLOW]:
			if focus and is_instance_valid(focus.unit) and focus.hp>0. and u.stance!=SagaUnit.STANCE_PASSIVE:u.order_attack(focus.unit)
			elif gap>3.:u.order_amove(leader.unit.position)
			elif u._state==SagaUnit.ST_FOLLOW:u.order_stop()

func tick()->void:
	if phase>=Phase.WON:return
	if phase==Phase.READY and orders.is_empty():return
	phase=Phase.FIGHT
	_step+=1
	elapsed+=1
	growth.settle(self)
	_sync()
	if not ensure_leader():
		phase=Phase.LOST
		return
	for cmd in orders:_order(cmd[0],cmd[1])
	orders.clear()
	for h in heroes:
		h.dash=maxi(0,h.dash-1)
		h.immune=maxi(0,h.immune-1)
	for h in heroes:
		if h.hp<=0. or not is_instance_valid(h.unit):continue
		# 施法或出刀结束的第一步就接上撤离，不等下次周期性随队决策，也不先恢复旧追击。
		if h!=leader and h.state.has("rally_at"):_follow_out(h)
		_after_cast(h)
		if _step%3==1:_clear_lane(h)
	if _step%12==1:_companion()
	glyphs.tick(self)
	army.tick(self)
	if boss and not enemies[0].waiting and enemies[0].hp>0.:boss.tick(self)
	room.tick(self)
	care.step(self)
	arts.gear.rest(self)
	# 本步的冲击、地火、伤药和回气都已结算。刷新血条，避免把上一步的血量留到下一帧。
	# 只读出战好汉与在场巨将，不再遍历兵潮、处理指令或推进技能时钟。
	for h in heroes:_vitals(h)
	if boss and not enemies.is_empty() and not enemies[0].waiting:_vitals(enemies[0])
	if not ensure_leader():phase=Phase.LOST
	elif remaining()<=0:
		# 最后一击也可能来自本步的符文追击。结算后再展示抽签时的等级。
		growth.settle(self)
		care.won(self)
		for h in living(heroes):_read(h)
		phase=Phase.WON
		if boss:
			boss.end_attack()
			bosses+=1
			if arts.talents.after_boss(floor_no):
				events.append(["note",arts.talents.notice(floor_no)])
			last_result=Story.AFTER_BOSS[bosses-1]
		else:last_result=army.result(self)
		events.append(["sound","win"])
