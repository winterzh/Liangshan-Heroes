extends RefCounted
## 符文只监听正常战场的施放、受创、命中事件。追击重用原技能结算，永不再触发一次施法奖励。
const Seals=preload("res://chronicle/trials/seals.gd")
const Board=preload("res://chronicle/trials/level.gd")
const Warning=preload("res://chronicle/trials/telegraph.gd")
const Baggage=preload("res://chronicle/terrain/baggage.gd")
# 宋江旗阵按正整数从一编号。符文在全队内各自只有一个有效来源。
const LOTUS_GUARD:=-730001
const BOND_GUARD:=-730002
const LURE_STEPS:=36
const LURE_COOLDOWN:=60
const QUAKE_COOLDOWN:=60
const QUAKE_HITS:=5
const CROSS_STEPS:=90
const CROSS_INTERVAL:=15
const CROSS_HALF_WIDTH:=19.
const LURE_CORE:=38.4
const SHELL_RADIUS:=87.
const Library=preload("res://chronicle/trials/scrolls/library.gd")
const Stars=preload("res://chronicle/trials/stars/index.gd")
var verses:={}
var chapters:={}
var b:SagaBattle
var scene
var markers:=[]
var arts
var jobs:Array=[]
var time:=0
var bond_ready:=0
var echo_depth:=0

func clear_pending()->void:
	jobs.clear()
	if is_instance_valid(scene):
		for art in [scene.bell_art,scene.storm_art,scene.silk_art,scene.kinetic_art,scene.star_art]:
			if is_instance_valid(art) and art.has_method("clear"):art.clear()
	for mark in markers:
		mark.ring.retire()
		if is_instance_valid(mark.prop):mark.prop.queue_free()
	markers.clear()

func setup(run)->void:
	chapters.clear()
	verses.clear()
	b=run.battle
	b.art_event.connect(_observe_guard)
	scene=run.arena if DisplayServer.get_name()!="headless" and is_instance_valid(run.arena) and run.arena.has_method("manifest") else null
	arts=run.arts
	jobs.clear()
	markers.clear()
	time=0
	bond_ready=0
	echo_depth=0

func stats(u:SagaUnit)->void:
	var mods:Dictionary=arts.stats(u.key)
	var ratio:=clampf(u.hp/maxf(1.,u.max_hp),.0,1.)
	# 普通成长在单位层统一取整。只有气血祝福需要按提高后的值再次取整。
	if mods.hp!=1.:u.max_hp=roundf(roundf(u.max_hp)*mods.hp)
	# 基础攻击与固定加攻已由单位结算一次。祝福按比例生效，行装固定加值在后面结算。
	u.atk*=mods.attack
	u.base_speed*=mods.speed
	u.atkspeed_mult*=mods.haste
	arts.gear.stats(u)
	u.hp=u.max_hp*ratio

func equip(h:Dictionary)->void:
	var u:SagaUnit=h.unit
	h.state=arts._state[h.key]
	h.state.merge({"steps":0.,"prev":u.position,"hits":0,"taken":0,"target":-1,"streak":0,
		"last":-1,"last_at":-100,"ember":{},"marks":{},"wind":0,"charge":0,"after":0})
	learn(h)
	if Seals.BLOOD in arts.seals.chosen:
		var ad:Dictionary=b._abilities[u.ability_slots[h.info.blood].id]
		ad.hp_cost_ratio=.12
		ad.cd=.7
		if ad.has("cd_ranks"):ad.cd_ranks=[.7,.7,.7]
		if ad.has("max_charges"):ad.charge_recovery=.7

func learn(h:Dictionary)->void:
	if Stars.RULES.has(h.key):
		var verse=Stars.RULES[h.key].new()
		verses[h.key]=verse
		verse.bind_hero(h,arts._runes[h.key])
	if Library.CHAPTERS.has(h.key) and arts._runes[h.key].any(func(i):return i>=4 and i<8):
		chapters[h.key]=Library.CHAPTERS[h.key].new()
	else:chapters.erase(h.key)
	if h.key=="wu_song" and _has(h,0):b._abilities.wu_tigers.effect.count=4
	if h.key=="lu_zhishen":
		b._abilities.lu_zhishen_r.effect.echo_limit=6
		if _has(h,0):
			b._abilities.lu_zhishen_q.effect.merge({"rays":8,"passable":true,"wall_dur":1.18,
				"flank_length":.56,"flank_damage":.4,"flank_control":.36},true)

func before_skill(u:SagaUnit,slot:int,at:Vector2,tgt,r:float,eff:Dictionary)->Dictionary:
	var v=verses.get(u.key)
	if v and v.u==u:return v.prepare(slot,at,tgt,r,eff)
	return {}

func missed(target:SagaUnit,attacker:SagaUnit,reason:String)->void:
	if attacker.faction!=1:return
	for v in verses.values():
		if _living(v.u):v.miss(target,attacker,reason)

func intercept(shot:SagaProjectile,to:Vector2)->bool:
	for v in verses.values():
		if _living(v.u) and v.block(shot,to):
			if scene:b.spawn_impact(shot.position,false,null)
			return true
	return false

func _observe_guard(event:String,_at:Vector2,detail:Dictionary)->void:
	if event!="guard_hit":return
	var unit=detail.unit
	if not is_instance_valid(unit) or unit.faction!=0:return
	var verse=verses.get(unit.key)
	if verse and verse.u==unit:verse.guard(detail.source,detail.amount,detail.broken,detail.id)

func _has(h:Dictionary,i:int)->bool:return i in arts._runes[h.key]
func _living(u)->bool:return is_instance_valid(u) and u.hp>0. and not u.is_queued_for_deletion()

func _after(frames:int,h:Dictionary,callback:Callable)->void:
	jobs.append([time+frames,h,callback])

func _near(p:Vector2,r:float,exclude=null)->Array:
	var foes:=[]
	for u in b.units:
		if u!=exclude and _living(u) and u.faction==1 and p.distance_squared_to(u.position)<=r*r:foes.append(u)
	foes.sort_custom(func(a,c):return p.distance_squared_to(a.position)<p.distance_squared_to(c.position))
	return foes

func _bolt(u:SagaUnit,p:Vector2,power:float,skin:="bolt")->void:
	var contacts:=[]
	b._do_chain_nuke(u,{"dmg":power,"jumps":3,"jump":155.,"_ability_id":"rune","_art_replaced":scene!=null},1.,p,1,b.units.duplicate(),b._abilities.qin_ming_q,contacts)
	if scene and not contacts.is_empty():scene.manifest("bolt" if skin=="stars" else skin,p,{"caster":u,"contacts":contacts,"stars":skin=="stars"})

func _present(kind:String,phase:String,u:SagaUnit,p:Vector2,r:float,delay:=.0,t=null)->void:
	if scene:scene.manifest(kind,p,{"caster":u,"phase":phase,"radius":r,"delay":delay,"target":t})

func _echo(u:SagaUnit,p:Vector2,r:float,power:float,stun:=.0,skin:="",t=null)->void:
	if scene and not skin.is_empty() and skin!="jar":
		_present(skin,"spill" if skin=="wine" else "burst",u,p,r,.0,t)
	b._do_echo(u,{"dmg":power,"stun":stun,"echo":0.,"_ability_id":"rune",
		"_art_replaced":scene!=null and not skin.is_empty()},1.,p,r,1,b.units.duplicate())

func _flame(u:SagaUnit,p:Vector2,r:float,dur:float)->void:
	b._spawn_ground_fire_quiet(p,r,11.*dur,dur,u,1,"rune")

func _reduce(u:SagaUnit,slot:int,seconds:=100.)->void:
	var s:Dictionary=u.ability_slots[slot]
	s.cd_t=maxf(0.,s.cd_t-seconds)
	if u.slot_max_charges(slot)>0 and s.charges<u.slot_max_charges(slot):
		s.recharge_t=maxf(.001,s.recharge_t-seconds)
		if seconds>=100.:
			s.charges=u.slot_max_charges(slot)
			s.recharge_t=0.

# 同一技能的数个火场可同时存在。只给曾经施放的实例标记续伤，保留其伤害来源和符文联动。
func old_attacks(u:SagaUnit)->void:
	for row in [b._ground_dots,b._hua_snipe_dots,b._orbit_zones]:
		for effect in row:
			if effect.caster==u:effect.lingering=true

func _repeat(u:SagaUnit,slot:int,p:Vector2,t=null,origin:=Vector2.INF,banner_offset:=0,line_hits=null)->void:
	if not _living(u) or u.ability_slots[slot].rank<=0:return
	var start:=[b._ground_dots.size(),b._hua_snipe_dots.size(),b._orbit_zones.size()]
	echo_depth+=1
	b._do_ability(u,slot,p,t if _living(t) else null,true,origin,banner_offset,line_hits)
	echo_depth-=1
	var rows:=[b._ground_dots,b._hua_snipe_dots,b._orbit_zones]
	for i in rows.size():
		for j in range(start[i],rows[i].size()):rows[i][j].lingering=true

func _repeat_here(u:SagaUnit,slot:int,origin:=Vector2.INF)->void:
	if _living(u):_repeat(u,slot,u.position,null,origin)

func _followup(u:SagaUnit,slot:int,p:Vector2,mark=null)->void:
	# 点将两枪各自追踪当时的对手。对手已倒下或原本是地面招式时才搜寻附近目标。
	if _living(mark):
		p=mark.position
	else:
		var nearby:=_near(p,260.)
		if not nearby.is_empty():p=nearby[0].position
	_repeat(u,slot,p)

func _volley_arrow(u:SagaUnit,at:=Vector2.INF,reach:=320.)->void:
	# 两种连射共用正常普攻。发箭时避开已被在途箭覆盖的残敌，不改已经在飞的箭。
	var relay:=at.is_finite()
	if not relay:at=u.position
	var foes:=_near(at,reach).filter(func(v):return not v.garrisoned and v.story_outcome.is_empty() \
			and not v.is_resource and not v.is_building and v._invis_t<=0. and not v.hidden_in_reeds)
	if foes.is_empty():return
	var coming:={}
	for arrow in b.fx_root.get_children():
		if arrow is SagaProjectile and arrow.shooter==u and not arrow.is_queued_for_deletion() and _living(arrow.target):
			var id:int=arrow.target.entity_id
			coming[id]=coming.get(id,.0)+arrow.dmg
	for foe in foes:
		if relay and (not b.map.body_open(at,foe.position,"land",0.) or not b.map.body_open(u.position,foe.position,"land",0.)):continue
		if coming.get(foe.entity_id,.0)>=foe.hp+foe._shield:continue
		u.fire_skill_attack(foe)
		return
	# 凌空连珠即使只剩一个目标也保留五次出手。断弦续雁仅转射尚有余血的目标。
	if not relay:u.fire_skill_attack(foes[0])

func _shot(u:SagaUnit,t=null)->void:
	if not _living(t):
		var foes:=_near(u.position,320.)
		if foes.is_empty():return
		t=foes[0]
	if u.is_ranged:
		u.fire_followup(t,u.position+Vector2(0.,-4.),.85)
	else:
		b.spawn_projectile(u,t,u.atk*.85,false,0.,1.,0.,0,"rune")

func _pull(p:Vector2,area:float,distance:float,source:SagaUnit,skin:String)->void:
	var contacts:=[]
	var landed:Array[Vector3]=[]
	var center:=source.position.distance_to(p)<18.
	for u in _near(p,area):
		if u.is_hero or u.uninterruptible:continue
		var start:Vector2=u.position
		# 按离中心由近到远收束。沿来向留出内圈和肩宽，不把几十副骨架压到同一落点。
		# 只缩短本次拉动，不能额外推人、穿墙，或改变原本的选敌半径。
		var range_in:=start.distance_to(p)
		var limit:=maxf(range_in-distance,source.radius+u.radius if center else u.radius*1.25)
		var ray:=p.direction_to(start)
		for other in landed:
			if limit>=range_in:break
			var delta:=Vector2(other.x,other.y)-p
			var gap:float=(u.radius+other.z)*.84
			var side:=absf(ray.cross(delta))
			if side>=gap:continue
			var along:=ray.dot(delta)
			var touch:=sqrt(maxf(.0,gap*gap-side*side))
			if limit>=along-touch:limit=maxf(limit,along+touch)
		var dest:=start.move_toward(p,maxf(.0,range_in-limit))
		u.position=u.map.limit_displacement(start,dest,u.movement_profile,u.radius)
		landed.append(Vector3(u.position.x,u.position.y,u.radius))
		if scene and start.distance_squared_to(u.position)>.01:contacts.append({"unit":u,"origin":start,"at":u.position})
	if scene:scene.manifest(skin,p,{"caster":source,"contacts":contacts})

func _surge(u:SagaUnit,p:Vector2)->void:
	var eff:Dictionary=b._abilities.gong_slow.effect.duplicate(true)
	eff._ability_id="gong_slow"
	eff.len=210.
	eff.push_ranks=[78.,78.,78.]
	eff.dmg_ranks=[15.,20.,25.]
	for i in 4:
		b._do_beast_stampede(u,eff,1.,2,p,1,p+Vector2.from_angle(i*PI*.5)*210.)

func _rain(h:Dictionary)->void:
	if not h.state.has("rain"):return
	var cloud:Dictionary=h.state.rain
	var dot:Dictionary=cloud.dot
	if dot.t<=0. or not _living(h.unit):
		h.state.erase("rain")
		return
	if not _has(h,0):return
	if dot.get("follow_herd",0)>time or dot.has("strip_a"):return
	if _living(dot.follow):return
	dot.follow=null
	if is_instance_valid(cloud.art):cloud.art.follow=null
	var pos:Vector2=dot.pos
	if cloud.bound:
		_bolt(h.unit,pos,18.)
		cloud.bound=false
	var near:=_near(pos,300.)
	if near.is_empty():return
	dot.follow=near[0]
	dot.pos=dot.follow.position
	cloud.bound=true
	if is_instance_valid(cloud.art):
		cloud.art.position=dot.pos
		cloud.art.follow=dot.follow

func _quake(u:SagaUnit,origin:Vector2,dir:Vector2,eff:Dictionary,rank:int)->void:
	var snap:=b.units.duplicate()
	var contacts:=[]
	for enemy in snap:
		if not _living(enemy) or enemy.faction!=1:continue
		for i in int(eff.rays):
			var reach:float=eff.len*(1. if i==0 else eff.flank_length)
			if b._in_capsule(origin,dir.rotated(TAU*i/eff.rays),reach,eff.width*.5+enemy.radius,enemy.position):
				if scene:contacts.append({"unit":enemy,"at":enemy.position})
				enemy.take_damage(eff.dmg*(.6+.4*rank)*.12,u,false,false,"rune")
				b.spawn_impact(enemy.position,true,enemy)
				break
	if scene:
		var rays:=[]
		for i in int(eff.rays):
			var reach:float=eff.len*(1. if i==0 else eff.flank_length)
			rays.append({"start":origin,"end":origin+dir.rotated(TAU*i/eff.rays)*reach,"width":eff.width})
		scene.manifest("quake",origin,{"caster":u,"dir":dir,"rays":rays,"contacts":contacts})
	b._spawn_ability_fx(origin,90.,b._abilities.lu_zhishen_q.color)
	b.shake(3.,origin)

func bash(run,h:Dictionary,data:Dictionary)->void:
	if h.key=="lu_zhishen" and chapters.has(h.key) and data.get("applied",false):
		chapters[h.key].bash(self,run,h)
	if h.key!="lu_zhishen" or not _has(h,2) or not data.get("applied",false):return
	for ally in run.living(run.heroes):
		if h.unit.position.distance_to(ally.unit.position)<=180.:ally.unit.apply_damage_reduction(.65,2.,LOTUS_GUARD)
	if _once(h.state,"quake_heal",90):h.unit.heal(h.max_hp*.06,h.unit,"lu_zhishen_e")

func cast(run,h:Dictionary,data:Dictionary)->void:
	var u:SagaUnit=h.unit
	var s:Dictionary=h.state
	var slot:int=Defs.UNITS[h.key].abilities.find(data.id)
	if slot<0:return
	var p:Vector2=data.target
	var origin:Vector2=data.origin
	var dir:=origin.direction_to(p)
	if dir.is_zero_approx():dir=Vector2.LEFT if u.face_left else Vector2.RIGHT
	var a:=_has(h,0)
	var c:=_has(h,1)
	var d:=_has(h,2)
	var e:=_has(h,3)
	match data.id:
		"lu_zhishen_q":
			if a:
				_after(21,h,_quake.bind(u,origin,dir,data.effect,data.rank))
		"lu_zhishen_r":
			if c:
				for at in s.get("bells",[]):
					_present("bell","plant",u,at,54.,.5)
					_after(15,h,_echo.bind(u,at,54.,22.,.22,"bell"))
				s.bells=[]
		"lin_chrono":
			if a:
				for t in [9,19]:_after(t,h,_followup.bind(u,0,p,data.target_unit))
		"lin_thrust":
			if c:
				var struck:={}
				for contact in data.contacts:
					if is_instance_valid(contact.unit):struck[contact.unit.entity_id]=true
				for i in range(1,4):_repeat(u,0,origin+dir.rotated(PI*.5*i)*260.,null,origin,0,struck)
		"lin_sweep":
			if d:s.wind=time+120
		"hua_blink":
			if a:
				for i in 5:_after(5+5*i,h,_volley_arrow.bind(u))
		"hua_rain":
			if c:
				for t in [21,42]:_after(t,h,_followup.bind(u,1,p))
		"hua_pin","hua_blade":
			if d:_reduce(u,0)
		"hu_sanniang_w":
			if a:
				for foe in _near(p,192.,data.target_unit).slice(0,4):_repeat(u,1,foe.position,foe)
				_after(15,h,_repeat_here.bind(u,0))
		"hu_sanniang_r":
			if c and data.contacts:
				var end:Vector2=data.contacts[0].at if data.contacts[0].get("anchored",false) else u.position
				_after(30,h,_repeat.bind(u,0,origin))
				_after(30,h,_repeat.bind(u,0,end))
		"hu_sanniang_q":
			if d:
				for ally in run.living(run.heroes):
					if ally.unit.position.distance_to(u.position)<220.:
						ally.unit.heal(ally.max_hp*.03*mini(8,data.contacts.size()),u,data.id)
		"gong_blackrain":
			if not b._ground_dots.is_empty():
				var visual
				for child in b.fx_root.get_children():
					if child.has_method("effect_name") and child.effect_name()=="BlackRainFx":visual=child
				s.rain={"dot":b._ground_dots.back(),"art":visual,"bound":false}
				_rain(h)
		"gong_slow":
			if c:
				var center:Vector2=s.rain.dot.pos if s.has("rain") else p
				_surge(u,center)
				_after(15,h,_pull.bind(center,192.,96.,u,"gust"))
		"song_rally","song_lead":
			if c:
				var offset:=0
				for ally in run.living(run.heroes):
					# 双将各得一色，主招的充能和下一面旗不跟着消耗。
					_repeat(u,1,ally.unit.position,null,Vector2.INF,offset)
					offset+=1
					if e:
						_flame(u,ally.unit.position,92.,2.)
						_reduce(u,2,2.)
		"song_banner":
			if e:
				_flame(u,p,92.,2.)
				_reduce(u,2,2.)
		"wu_yong_q":
			if e:s.ambush=time+180
			if a:
				for angle in [-.37,.37]:_repeat(u,0,origin+dir.rotated(angle)*275.)
				_after(8,h,_pull.bind(p,120.,76.,u,"stone"))
			if c:
				if verses.has(h.key) and verses[h.key].has("折扇回珠"):_after(15,h,verses[h.key].recall.bind(p))
				else:_after(15,h,_repeat_here.bind(u,0,p))
		"wu_yong_r":
			if d:
				for target in _near(p,data.radius):
					s.marks[target.entity_id]=time+90
					_present("registry","plant",u,target.position,.0,3.,target)
		"wu_wine":
			if c:_reduce(u,2)
			if d:
				s.spill=time+180
				_present("wine","lift",u,u.position,69.)
		"wu_blades":
			if c and u._drunk_t>0.:
				for t in [12,23]:_after(t,h,_repeat_here.bind(u,2))
		"li_axes":
			if a or e:s.axes=time+CROSS_STEPS
			if a:s.cross_targets={}
		"li_charge":
			if c:s.storm=time+90
		"qin_ming_q":
			if a and data.contacts:
				for t in [8,20]:_after(t,h,_repeat.bind(u,1,data.contacts[0].at))
			if d:
				for target in data.contacts:
					_present("thunderpin","plant",u,target.at,60.,.5)
					_after(15,h,_echo.bind(u,target.at,60.,20.,.0,"thunderpin"))
		"qin_ming_w":
			if c:
				for t in [14,28,42,56]:_after(t,h,_repeat_here.bind(u,1))
			if e:s.charge=3
	if slot==h.info.blood and Seals.BLOOD in arts.seals.chosen:_pay(h,u.hp-u.max_hp*.12,"blood")
	_after(1,h,_boon.bind(h,slot,p))
	if arts.Boon.ARROW in arts._team:s.arrow_until=time+120
	if s.get("thunder_until",0)>time:
		s.thunder_until=0
		var marked=run._by_id.get(s.thunder_target,{}).get("unit")
		var where:Vector2=marked.position if _living(marked) else s.thunder_at
		_after(1,h,_thunder.bind(u,where))
	if arts.Boon.RHYTHM in arts._team:
		if s.get("beat_until",0)>time and s.beat_slot!=slot:
			h.dash=maxi(0,h.dash-45)
			s.beat_until=0
		else:
			s.beat_slot=slot
			s.beat_until=time+60
	if slot==h.info.finish and arts.Boon.TOAST in arts._team:_wine(run,h)
	if arts.Boon.BOND in arts._team and time>=bond_ready:
		bond_ready=time+90
		for ally in run.living(run.heroes):ally.unit.apply_damage_reduction(.45,1.,BOND_GUARD)
	if verses.has(h.key):verses[h.key].launch(slot,data)
	if chapters.has(h.key):chapters[h.key].cast(self,run,h,data)

# 战印献血直接消耗自身气血，不走受伤路径，也不触发反伤、余震、护盾或镜头反馈。
func _pay(h:Dictionary,remaining:float,source:String)->void:
	var u:SagaUnit=h.unit
	var was:=u.hp
	if was<=0.:return
	u.hp=maxf(1.,remaining)
	if u.encounter and was>u.hp and u.encounter.harm.has_connections():
		u.encounter.harm.emit(h.id,"seal_"+source,was-u.hp,u.max_hp)

func _wine(run,h:Dictionary)->void:
	h.state.toast_until=time+60
	_place(h,h.unit.position,75.,60,true,true)
	_after(60,h,_toast.bind(run,h.unit,h.unit.position))

func _finish_art(h:Dictionary)->void:
	if h.state.get("finale",0)==1:
		_reduce(h.unit,h.info.first)
		if h.info.second!=h.info.finish:_reduce(h.unit,h.info.second)
	elif h.state.get("finale",0)==2:
		for ally in b.units:
			if ally.faction==0 and ally.is_hero:ally.apply_shield(ally.max_hp*.5,6.,"song_lead")

func _boon(h:Dictionary,slot:int,p:Vector2)->void:
	var u:SagaUnit=h.unit
	var s:Dictionary=h.state
	if slot==h.info.first:
		if s.get("form",0)==1:_flame(u,p,105.,4.)
		if s.get("form",0)==2:s.after=time+90
	if slot==h.info.second:
		if s.get("study",0)==1:
			u.apply_atkspeed(1.6,4.)
			u.apply_move_boost(1.45,4.)
		if s.get("study",0)==2 and _once(s,"renew",180):
			u.heal((u.max_hp-u.hp)*.25,u,"rune")
			u.clear_slow()
		if Seals.BRAND in arts.seals.chosen:_flame(u,u.position,60.,3.)
	if slot==h.info.finish:_finish_art(h)
	if Seals.FURY in arts.seals.chosen:_pay(h,u.hp*.9,"fury")
	if slot in [h.info.first,h.info.second]:
		if Seals.COMBO in arts.seals.chosen and s.last>=0 and s.last!=slot and time-s.last_at<=60:_reduce(u,s.last,2.)
		s.last=slot
		s.last_at=time

func factor(_run,u:SagaUnit,source:String)->float:
	var mult:float=arts._total.skill if not source.is_empty() else 1.
	if Seals.FURY in arts.seals.chosen:mult*=2.-u.hp/u.max_hp
	if arts.Boon.BACKWATER in arts._team and u.hp<u.max_hp*.4:mult*=1.35
	return mult

func banner_down(run)->void:
	if arts.Boon.BANNER not in arts._team:return
	for ally in run.living(run.heroes):
		ally.dash=0
		if ally.info.finish>=0:_reduce(ally.unit,ally.info.finish,2.)
		else:ally.state.crit_gate=maxi(time,ally.state.get("crit_gate",0)-60)

func _once(s:Dictionary,tag:String,cooldown:int)->bool:
	if time<s.get(tag,0):return false
	s[tag]=time+cooldown
	return true

func tiger(run,attacker:SagaUnit,foe:SagaUnit,damage:float)->void:
	for hero in run.living(run.heroes):
		if hero.key!="wu_song" or attacker.stat_owner_key!=hero.key:continue
		if foe.hp<=0.:arts.talents.wine(hero)
		if _has(hero,0) and hero.unit.position.distance_to(foe.position)<=5.*Board.SCALE:
			hero.unit.heal(damage*.06,hero.unit,"wu_tigers")

func _leech(u:SagaUnit,s:Dictionary,damage:float)->void:
	# 逐命中计算，刨去过去一秒已回的血。密集持续伤害不能趁整秒边界连回两次。
	if not s.has("leech_log"):s.leech_log=[]
	var history:Array=s.leech_log
	while not history.is_empty() and history[0][0]<=time-30:history.pop_front()
	var available:=u.max_hp*.02
	for entry in history:available-=entry[1]
	if available<=.001:return
	var gain:=u.heal(minf(available,damage*arts._total.leech),u,"rune")
	if gain<=0.:return
	if history and history[-1][0]==time:history[-1][1]+=gain
	else:history.append([time,gain])

func hit(run,h:Dictionary,foe:SagaUnit,damage:float,id:String,basic:bool,crit:=false)->void:
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	if not _living(u):return
	if echo_depth==0 and verses.has(h.key):
		if basic:verses[h.key].land(foe,damage,crit)
		elif id in Defs.UNITS[h.key].abilities:verses[h.key].contact(Defs.UNITS[h.key].abilities.find(id),foe,damage)
	if echo_depth==0 and chapters.has(h.key) and (basic or id in Defs.UNITS[h.key].abilities):
		chapters[h.key].hit(self,run,h,foe,damage,id,basic)
	if arts._total.leech>0.:_leech(u,s,damage)
	if foe.hp<=0. and time<s.after:_reduce(u,h.info.first,1.)
	if basic and crit and h.info.finish<0 and (s.has("finale") or arts.Boon.TOAST in arts._team) and _once(s,"crit_gate",360):
		_finish_art(h)
		if arts.Boon.TOAST in arts._team:_wine(run,h)
	var p:=foe.position
	if foe.hp<=0. and arts.Boon.FULMINATE in arts._team and (basic or id in Defs.UNITS[h.key].abilities):
		s.six=(s.get("six",0)+1)%6
		if s.six==0:_fuse(h,p)
	# 秦明的电芒等附伤也可能没有技能编号，按战场的主击标志计数。
	if not basic:
		match id:
			"lin_thrust":
				if s.get("snow",0)>time:
					s.snow=0
					for ally in run.living(run.heroes):
						if ally.unit.position.distance_to(u.position)<=165.:ally.unit.heal(ally.max_hp*.06,u,"rune")
			"lu_zhishen_r":
				if not s.has("bells"):s.bells=[]
				s.bells.append(p)
			"song_fire":
				if _has(h,0) and not s.ember.has(foe.entity_id):
					s.ember[foe.entity_id]=true
					_after(3,h,_flame.bind(u,p,46.,2.))
			"hu_sanniang_w":
				if _has(h,3):
					s.marks[foe.entity_id]=time+120
					if foe.hp>0.:_present("silkmark","plant",u,p,83.,4.,foe)
		return
	s.hits+=1
	s.streak=s.streak+1 if s.target==foe.entity_id else 1
	s.target=foe.entity_id
	# 只有普攻主击到这里。记住两次命中的坐标，上一击致命时仍能划过原处。
	if arts.Boon.THREAD in arts._team:
		if s.get("thread_until",0)>time and s.streak==1:
			_after(1,h,_cut_between.bind(u,s.thread_at,p,false))
		s.thread_at=p
		s.thread_until=time+arts.THREAD_STEPS
	if arts.Boon.THUNDER in arts._team and s.streak%2==0:
		s.thunder_target=foe.entity_id
		s.thunder_at=p
		s.thunder_until=time+arts.THUNDER_STEPS
	if arts.Boon.RESERVE in arts._team:
		if time>=s.get("reserve_at",arts.RESERVE_STEPS):
			_after(1,h,_echo.bind(u,p,72.,u.atk,.0,"crush"))
		s.reserve_at=time+arts.RESERVE_STEPS
	if arts.Boon.CHASE in arts._team and s.get("mileage",.0)>=192.:
		s.mileage=.0
		_after(1,h,_pike.bind(u,p))
	if arts.Boon.REPLY in arts._team and foe.is_hero:
		var enemy:Dictionary=run._by_id.get(foe.entity_id,{})
		var trigger:=false
		if enemy.get("boss",false) and run.boss._exposed>0 and s.get("reply_move",-1)!=run.boss._counter:
			s.reply_move=run.boss._counter
			trigger=true
		elif enemy.get("officer",false):
			if not s.has("met"):s.met={}
			if not s.met.has(foe.entity_id):
				s.met[foe.entity_id]=true
				trigger=true
		if trigger:_after(1,h,_bolt.bind(u,p,u.atk*1.4,"stars"))
	match h.key:
		"lin_chong":
			if _has(h,3) and s.hits%3==0:
				_reduce(u,0)
				s.snow=time+90
		"hua_rong":
			if _has(h,3):
				for t in _near(p,165.,foe).slice(0,2):_after(1,h,_shot.bind(u,t))
		"hu_sanniang":
			if time<s.marks.get(foe.entity_id,0):
				if scene:scene.manifest("summons",p,{"caster":u,"id":foe.entity_id})
				s.marks.erase(foe.entity_id)
				_after(1,h,_echo.bind(u,p,83.,40.,.4,"silkmark",foe))
		"gongsun_sheng":
			if _has(h,2) and s.has("rain") and s.hits%3==0:_after(1,h,_bolt.bind(u,s.rain.dot.pos,32.,"dragon"))
		"wu_yong":
			if time<s.marks.get(foe.entity_id,0):
				for t in _near(p,420.,foe):
					if time<s.marks.get(t.entity_id,0):_after(1,h,_shot.bind(u,t))
		"li_kui":
			if _has(h,2) and s.hits%3==0:_after(1,h,_repeat.bind(u,0,u.position))
		"qin_ming":
			if s.charge>0:
				s.charge-=1
				_after(1,h,_repeat.bind(u,0,p))
	if arts.Boon.BREAK in arts._team and s.hits%3==0:
		if foe.has_meta(&"trial_giant"):_after(1,h,_echo.bind(u,p,48.,u.atk*1.5,.0,"crush"))
		elif foe.hp>0.:foe.apply_stun(.65)
	if arts.Boon.BREATH in arts._team and s.hits%5==0:
		u.heal(u.max_hp*.06,u,"rune")
		_reduce(u,h.info.first,1.)
		_reduce(u,h.info.second,1.)
	if Seals.PIKE in arts.seals.chosen and s.streak%3==0:_after(1,h,_pike.bind(u,p))
	if Seals.SHELL in arts.seals.chosen and s.hits%4==0:_fuse(h,p)
	if Seals.STRIDE in arts.seals.chosen and s.steps>=96.:
		s.steps=0.
		_after(1,h,_echo.bind(u,p,88.,34.,.0,"stride"))

	# 仅已选的祝福触发。这两次派生攻击都不计入主击次数。
	if arts.Boon.STARS in arts._team and s.hits%7==0:
		_after(1,h,_bolt.bind(u,p,u.atk*.8,"stars"))
	if s.get("arrow_until",0)>time:
		s.arrow_until=0
		_after(1,h,_shot.bind(u,foe))

func _thunder(u:SagaUnit,p:Vector2)->void:
	# 蓄雷目标已被这次出招击败时，只向原地附近续跳。
	if not _near(p,155.).is_empty():_bolt(u,p,u.atk*1.2,"stars")

func _cut_between(u:SagaUnit,start:Vector2,end:Vector2,wake:bool)->void:
	var still:=start.is_equal_approx(end)
	if still and wake:return
	var width:=18. if wake else 12.
	var power:=u.atk*(.90 if wake else .55)
	if scene:scene.manifest("wake" if wake else "thread",start,{"caster":u,"end":end})
	for target:SagaUnit in b.units.duplicate():
		if not _living(target) or target.faction!=1:continue
		var point:=start if still else Geometry2D.get_closest_point_to_segment(target.position,start,end)
		if point.distance_to(target.position)>width+target.radius:continue
		if wake:target.apply_slow(.60,2.,"wu_blades")
		target.take_damage(power,u,false,false,"rune")
		b.spawn_impact(target.position,true,target)

func _pike(u:SagaUnit,p:Vector2)->void:
	var dir:=u.position.direction_to(p)
	var lance:=SagaBattle.AbilityBeamFx.new()
	lance.start_w=u.position
	lance.end_w=u.position+dir*270.
	lance.position=u.position
	lance.col=Color("f2d696")
	if scene:
		lance.set_meta(&"_art_concealed",true)
		scene.manifest("halberd",u.position,{"caster":u,"end":lance.end_w})
	b.fx_root.add_child(lance)
	for foe in _near(u.position,300.):
		if b._in_capsule(u.position,dir,270.,28.+foe.radius,foe.position):
			foe.take_damage(45.,u,false,false,"rune")
			b.spawn_impact(foe.position,true,foe)

func _place(h:Dictionary,p:Vector2,r:float,span:int,beneficial:bool,jar:=false)->void:
	var stage=h.unit.encounter.arena
	var ring:=Warning.new()
	var at:=Board.meters(p)
	ring.setup(stage,at,at,r/Board.SCALE)
	ring.shader.set_shader_parameter("friendly",beneficial)
	var prop:MeshInstance3D
	if jar:
		prop=MeshInstance3D.new()
		prop.mesh=Baggage.new().wine(false)
		prop.material_override=stage.get_parent().field._shades.Wine
		prop.scale=Vector3.ONE*1.72
		prop.position=stage.region.world(p)+Vector3.UP*.07
		stage.add_child(prop)
	markers.append({"owner":h,"at":time,"span":span,"ring":ring,"prop":prop,"danger":not beneficial})

func _fuse(h:Dictionary,p:Vector2,danger:=false)->void:
	var span:=LURE_STEPS if danger else 15
	# 红圈只标出会伤到施放者的部分。外沿仍能轰到正在追赶的敌兵。
	if danger:_place(h,p,LURE_CORE,span,false)
	_place(h,p,SHELL_RADIUS,span,true)
	if danger:markers.back().ring.shader.set_shader_parameter("friendly_exclusion",LURE_CORE/Board.SCALE)
	var shot:=SagaBattle.MeteorFx.new()
	shot.start_w=h.unit.position+Vector2(-42.,-165.)
	shot.end_w=p
	shot.rad=SHELL_RADIUS
	shot.life=span/30.
	if scene:
		shot.set_meta(&"_art_concealed",true)
		scene.manifest("powder",p,{"caster":h.unit,"start":shot.start_w,"delay":shot.life})
	b.fx_root.add_child(shot)
	markers.back().prop=shot
	_after(span,h,_echo.bind(h.unit,p,SHELL_RADIUS,45.,.0,"fuse"))

func wounded(run,h:Dictionary,attacker)->void:
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	if u.hp<=0. and Seals.PHOENIX in arts.seals.chosen and not s.has("phoenix"):
		s.phoenix=true
		u.hp=u.max_hp*.2
		run.army.sealed_medicine=true
		_after(1,h,_flame.bind(u,u.position,95.,3.))
		_after(1,h,_repel.bind(u,true))
	if u.hp<=0.:return
	if u.hp<u.max_hp*.5 and arts.Boon.LAST_STAND in arts._team and not s.has("last_stand"):
		s.last_stand=true
		u.heal(u.max_hp*.2,u,"rune")
		_reduce(u,h.info.first)
		_reduce(u,h.info.second)
	if Seals.LURE in arts.seals.chosen and _once(s,"lure",LURE_COOLDOWN):
		_fuse(h,u.position,true)
		_after(LURE_STEPS,h,_burn_self.bind(u,u.position))
	s.taken+=1
	match h.key:
		"lin_chong":
			if time<s.wind and _living(attacker) and _once(s,"parry",15):_after(1,h,_repeat.bind(u,0,attacker.position))
		"lu_zhishen":
			if _has(h,3) and s.taken>=QUAKE_HITS and _once(s,"quake",QUAKE_COOLDOWN):
				s.taken=0
				_after(1,h,_echo.bind(u,u.position,115.,28.,.8,"stomp"))
		"gongsun_sheng":
			if _has(h,3) and _once(s,"repel",60):
				_reduce(u,0,1.)
				_after(1,h,_repel.bind(u))
		"wu_yong":
			if _has(h,3) and s.get("ambush",0)>time and _once(s,"fog",120):
				s.ambush=0
				_reduce(u,0)
				_after(1,h,_repeat.bind(u,1,u.position))
		"wu_song":
			if _has(h,3) and u._drunk_t>0. and _once(s,"claw",60):
				u.heal(u.max_hp*.04,u,"rune")
				_after(1,h,_echo.bind(u,u.position,82.,23.,.65,"counter"))
	if chapters.has(h.key):chapters[h.key].wounded(self,run,h,attacker)

func _repel(u:SagaUnit,fire:=false,troops_only:=false)->void:
	var contacts:=[]
	var targets:=b.units.filter(func(v):return _living(v) and not v.is_hero) if troops_only else b.units.duplicate()
	b._do_knockback(u,{"dmg":18.,"push":54.,"_ability_id":"rune"},1.,u.position,108.,1,targets,contacts)
	if scene:scene.manifest("phoenix" if fire else "retreat",u.position,{"caster":u,"contacts":contacts})
	else:b._spawn_ability_fx(u.position,108.,Color("8ccbe3"))

func _burn_self(u:SagaUnit,p:Vector2)->void:
	if u.position.distance_to(p)<=LURE_CORE:u.take_damage(u.max_hp*.04,null,false,false,"lure")

func evade(run,h:Dictionary,p:Vector2)->void:
	var u:SagaUnit=h.unit
	h.state.counter=false
	if arts.Boon.WAKE in arts._team:_cut_between(u,p,u.position,true)
	if arts.Boon.CINDER in arts._team and run.threatens(h,Board.meters(p)) and not run.threatens(h,Board.meters(u.position)):
		_flame(u,p,72.,3.)
	if arts.Boon.GEESE in arts._team:
		u.apply_atkspeed(1.35,2.)
		u.apply_move_boost(1.25,2.)
	if Seals.STOMP in arts.seals.chosen:
		h.dash+=15
		_echo(u,u.position,85.,26.,1.,"stomp")
	if Seals.WINE in arts.seals.chosen:
		h.state.wine=p
		h.state.collect=time+60
		_place(h,p,75.,60,true,true)
	if verses.has(h.key):verses[h.key].evade(p)
	if chapters.has(h.key):chapters[h.key].evade(self,run,h,p)

func used_medicine(run)->void:
	if arts.Boon.ESCAPE not in arts._team:return
	for h in run.living(run.heroes):
		h.dash=0
		_repel(h.unit,false,true)

func caught_orb(h:Dictionary,drop:Vector2)->void:
	if arts.Boon.WHIRL not in arts._team:return
	var u:SagaUnit=h.unit
	var center:=Board.logic(drop)
	_pull(center,116.,66.,u,"gust")
	_present("whirl","plant",u,center,86.,.5)
	_after(15,h,_echo.bind(u,center,86.,u.atk*1.5,.0,"undertow"))

func siphon(unit:SagaUnit,restored:float,source:String,potential:=.0,enemy=null)->void:
	var rule=verses.get(unit.key)
	if rule and rule.u==unit:
		rule.siphon(restored,source)
		if enemy!=null:rule.drain(enemy,restored,maxf(.0,potential-restored) if unit.hp>=unit.max_hp else .0)

func fired(shot:SagaProjectile)->void:
	var shooter:=shot.shooter
	if not is_instance_valid(shooter):return
	for rule in verses.values():
		if _living(rule.u) and (rule.u==shooter or shooter.summoner_entity==rule.u.entity_id):
			rule.fired(shot)

func parry(_run,h:Dictionary)->void:
	if h.state.get("counter",false):return
	h.state.counter=true
	if arts.Boon.SHELL in arts._team:h.unit.apply_shield(h.max_hp*.12,3.,"lin_sweep")
	if Seals.PARRY not in arts.seals.chosen:return
	_reduce(h.unit,h.info.first)
	_after(1,h,_echo.bind(h.unit,h.unit.position,90.,27.,.0,"guard"))

func _toast(run,u:SagaUnit,at:Vector2)->void:
	_open_jar(u,at,run.living(run.heroes))

func _open_jar(u:SagaUnit,at:Vector2,party:Array)->void:
	var before:={}
	var struck:=[]
	var healed:=[]
	if scene:
		for foe in _near(at,75.):before[foe]=foe.hp+foe._shield
	_echo(u,at,75.,16.,.0,"jar")
	for ally in party:
		if ally.unit.position.distance_to(at)>75.:continue
		var health:float=ally.unit.hp
		ally.unit.heal(ally.max_hp*.12,u,"rune")
		if scene and ally.unit.hp>health:healed.append(ally.unit)
	if scene:
		for foe in before:
			if is_instance_valid(foe) and foe.hp+foe._shield<before[foe]:struck.append(foe)
		scene.manifest("jar",at,{"caster":u,"phase":"burst","radius":75.,"delay":.0,"target":null,"healed":healed,"struck":struck})

func _cross_target(foe:SagaUnit,u:SagaUnit,axis:Vector2,seen:Dictionary)->bool:
	if seen.has(foe.entity_id):return false
	var delta:=foe.position-u.position
	return minf(absf(delta.dot(axis)),absf(delta.cross(axis)))<=CROSS_HALF_WIDTH+minf(13.,foe.radius)

func _cross_axes(u:SagaUnit,s:Dictionary)->void:
	# 从主动出手那刻计时。每半秒旋转十五度，六次扫完一个直角。
	# 角色能带着斧路迎下一队，同一人只在首次被扫到时吃一斧。
	var age:int=time-s.axes+CROSS_STEPS
	if age<=0 or age%CROSS_INTERVAL!=0 or not s.has("cross_targets"):return
	var axis:=Vector2.from_angle((age/CROSS_INTERVAL-1)*PI/12.)
	var volley=b.spawn_li_brawn_axes(u,arts.CROSS_RADIUS,"axe",_cross_target.bind(u,axis,s.cross_targets))
	if volley:
		for shot in volley.hits:s.cross_targets[shot.target.entity_id]=true

func tick(run)->void:
	time+=1
	for i in range(markers.size()-1,-1,-1):
		var mark:Dictionary=markers[i]
		var age:int=time-mark.at
		var tail:int=mark.get("linger",0)
		if age>=mark.span+tail or not _living(mark.owner.unit):
			mark.ring.retire()
			if is_instance_valid(mark.prop):mark.prop.queue_free()
			markers.remove_at(i)
		elif age>=mark.span:
			# 花瓣随原位回春收拢。尾光仅用于画面，不改触发步或治疗半径。
			mark.ring.progress(age,mark.span)
			mark.ring.shader.set_shader_parameter("afterglow",float(age-mark.span)/tail)
		else:mark.ring.progress(age,mark.span)
	var ready:=[]
	for job in jobs:
		if time>=job[0]:ready.append(job)
	if ready:
		jobs=jobs.filter(func(job):return job[0]>time)
		for job in ready:
			if _living(job[1].unit):job[2].call()
	var party:Array=run.living(run.heroes)
	for h in party:
		var s:Dictionary=h.state
		var u:SagaUnit=h.unit
		var moved:=u.position.distance_to(s.prev)
		s.steps+=moved
		if arts.Boon.CHASE in arts._team:s.mileage=minf(192.,s.get("mileage",.0)+moved)
		s.prev=u.position
		if s.get("collect",0)==time:_open_jar(u,s.wine,party)
		arts.talents.tick(run,h)
		match h.key:
			"gongsun_sheng":_rain(h)
			"song_jiang":
				if _has(h,2) and not s.has("relief"):
					for ally in party:
						if ally.unit.hp<ally.max_hp*.3:
							s.relief=true
							_repeat(u,3,u.position)
							break
			"wu_song":
				if time<s.get("spill",0) and time%15==0:_echo(u,u.position,69.,18.,.0,"wine")
			"li_kui":
				if time<s.get("storm",0) and time%9==0 and u._charge_t<=0.:b.spawn_li_brawn_axes(u,128.)
				if time<=s.get("axes",0):
					if _has(h,0):_cross_axes(u,s)
					if _has(h,3) and time%15==0:_pull(u.position,160.,34.,u,"chains")
					if time==s.axes and _has(h,3):_echo(u,u.position,130.,40.,.0,"hatchets")
		if verses.has(h.key) and _living(u):verses[h.key].step()
		if chapters.has(h.key) and _living(u):chapters[h.key].tick(self,run,h)
