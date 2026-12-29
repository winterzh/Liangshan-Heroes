extends Node3D
## Projection layer for campaign mounts and summons. Gameplay and all positions remain
## owned by SagaBattle. Called after Figure.step so the saddle can pose the live rider.
const Animal=preload("res://chronicle/fauna/body.gd")
const Appearance=preload("res://chronicle/scenarios/appearance.gd")
var _aliases:Dictionary={}
const Seat=preload("res://chronicle/fauna/seat.gd")
const Canter=preload("res://chronicle/fauna/canter154.gd")
const MountedStrike=preload("res://chronicle/fauna/mounted_strike79.gd")
const Tethers=preload("res://chronicle/fauna/tethers.gd")
const STRIDE:={"horse":Vector2(2.095,3.898),"camel":Vector2(2.418,4.353),
	"elephant":Vector2(2.394,3.434),"tiger":Vector2(1.587,3.44),
	"monkey":Vector2(1.188,1.831),"serpent":Vector2(1.249,2.128),
	"dragon":Vector2(2.19,3.958),"familiar":Vector2(1.831,3.222)}
const SIZE:={"horse":Vector2(.783,2.721),"camel":Vector2(.921,3.009),
	"elephant":Vector2(1.185,3.419),"tiger":Vector2(.697,1.21),
	"monkey":Vector2(.473,1.134),"dragon":Vector2(.958,2.547),
	"serpent":Vector2(.471,.676),"familiar":Vector2(.735,1.963)}
const PLATED:=["lian_huan_ma","guan_jingqi","hu_yanzhuo","hook_training_dummy"]
const SUMMON:={"monkey":"monkey","tiger":"tiger","beast":"tiger","spirit":"tiger",
	"serpent":"serpent","dragon":"dragon","familiar":"familiar"}
const HERO_FORMS:={"yan_shun":"tiger","zhu_tong":"dragon"}
const FORM_SCALE:={"tiger":1.47,"dragon":1.28}
var footfalls
const MOUNTS:={"war_elephant":"elephant","camel_rider":"camel"}

class Entry:
	var u
	var model:Animal
	var rider
	var balance:Canter
	var previous:=Vector2.ZERO
	var newest:=Vector2.ZERO
	var speed:=.0
	var heading:=.0
	var desired:=.0
	var up:=Vector3.UP
	var hp:=.0
	var hurt:=.0
	var lunge:=.0
	var phase:=.0
	var delay:=.0
	var elapsed:=.0
	var fallen:=-1.
	var broken:=false
	var stumble:=.0
	var stagger:=.0
	var gap:=-1.
	var sight:=false
	var last_live:=0
	func _init(unit) -> void:
		u=unit
		newest=u.position
		previous=newest
		hp=u.hp
		phase=fposmod(u.entity_id*.73205,1.)
		heading=(PI if u.faction else .0)+lerpf(-.68,.68,phase)
		desired=heading
	func observe(dt:float) -> void:
		previous=newest
		newest=u.position
		var step:Vector2=u.motion_step
		if newest.distance_squared_to(previous)>24.*24.:previous=newest
		speed=lerpf(speed,minf(184.,step.length()/maxf(.001,dt)),.61)
		if u._lunge>.0:
			desired=atan2(u._lunge_dir.x,u._lunge_dir.y)
		elif step.length_squared()>.04:
			desired=atan2(step.x,step.y)
		elif is_instance_valid(u._target):
			var aim:Vector2=u._target.position-u.position
			if aim.length_squared()>1.:desired=atan2(aim.x,aim.y)

var stage
var battle
var herd:={}
var changed:Array[Entry]=[]
var arrival:={}
var warming:={}
var fallen:Array[Entry]=[]
var library:={}
var materials:={}
var factory:Callable
var tack:=Tethers.new()
var tick:=0
var wet:=-1.
var wet_count:=0

func setup(host) -> void:
	stage=host
	battle=host.battle
	_aliases=Appearance.table(battle)
	add_child(tack)
	battle.release_model.connect(_retire)

func shape(u) -> bool:
	return u._form_t>0. and HERO_FORMS.has(u.key)

# Remember orientation only for the one frame shared by two bodies.
func to_beast(u,person) -> void:
	arrival[u.entity_id]=Vector2(person.heading,person.speed)
	person.hide()

func to_human(u,person) -> void:
	var prior:Entry=herd.get(u.entity_id)
	if prior and prior.u==u and prior.model.kind==HERO_FORMS[u.key]:
		person.heading=prior.heading
		person.desired=prior.desired
		person.speed=prior.speed
		prior.model.hide()
	# Decode when the hero first appears, before the first transformation.
	_warm(HERO_FORMS[u.key])

# 只提前解码可见的召唤，不创建场内实体，也不决定召唤数量。
func warm_summon(id:String) -> void:
	match id:
		"lei_heng_w":
			_warm("leopard")
			_warm("tiger")
		"gong_wang_r":_warm("sentinel")
		"wu_tigers","huangfu_duan_w","yan_shun_q","gong_slow":_warm("tiger")
		"gong_dragon":_warm("dragon")

func _warm(species:String) -> void:
	if not factory.is_valid() and not library.has(species) and not warming.has(species):
		var path:="res://models/fauna/"+species+".glb"
		if ResourceLoader.load_threaded_request(path,"PackedScene")==OK:
			warming[species]=path

var _prime_wind:=false

# Decode one shared mesh per species during the loading card, including
# cavalry outside the first frustum. No unit is revealed, instantiated as a
# combatant, assigned a rider or added to herd by the staging viewport.
func prime_roster()->Array[String]:
	var species:Array[String]=[]
	if factory.is_valid() or DisplayServer.get_name()=="headless":return species
	_prime_wind=false
	for u in battle.units:
		if not is_instance_valid(u) or u.is_queued_for_deletion() or u._dying:continue
		if u.key=="gongsun_sheng":
			_prime_wind=true
			if "tiger" not in species:
				species.append("tiger")
				_warm("tiger")
		if not u.is_cavalry and not animal(u):continue
		var kind:=_kind(u)
		if kind.is_empty() or kind in species:continue
		species.append(kind)
		_warm(kind)
	return species


func prime_skins(species:Array[String],room:SubViewport,loading:bool)->void:
	if not is_instance_valid(room) or factory.is_valid():return
	for kind in species:
		# The synchronous fixture has no load gate. In an actual load keep
		# the card responsive while the GLB is still on the loader thread.
		if loading and warming.has(kind):
			var path:String=warming[kind]
			while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await get_tree().process_frame
		var mannequin:=Animal.new()
		room.add_child(mannequin)
		mannequin.position=stage.eye.focus
		mannequin.setup(_model(kind),kind,1,3,kind=="horse",.0,materials)
		mannequin.detail(2)
		mannequin.sample("Run",.37)
		if kind=="tiger" and _prime_wind:
			var first:=Animal.new()
			room.add_child(first)
			first.position=stage.eye.focus
			first.summon_style("gong_slow",0)
			first.setup(_model(kind),kind,0,0,false,.41,materials)
			first.detail(1)
			first.gust(.37)
			first.sample("Run",.11)


func _size(u) -> float:
	var factor:float=FORM_SCALE[HERO_FORMS[u.key]] if shape(u) else 1.
	return clampf(u.visual_scale*factor,.25,3.)

func animal(u) -> bool:
	if shape(u):return true
	var source:String=u.key if _aliases.is_empty() else Appearance.model(u,_aliases)
	if source!="tiger_summon" and source!="dragon_summon":return false
	return u.summon_kind=="" or SUMMON.has(u.summon_kind)

func mounted(u) -> bool:
	# tiger_summon carries the legacy cavalry combat flag even for humanoid ghosts.
	return u.is_cavalry and not shape(u) and Appearance.model(u,_aliases) not in ["tiger_summon","dragon_summon"] and not u.is_captive and u.movement_profile!="water" and not u.is_building and not u.is_resource

func _kind(u) -> String:
	if shape(u):return HERO_FORMS[u.key]
	if animal(u):
		return SUMMON.get(u.summon_kind,"dragon" if Appearance.model(u,_aliases)=="dragon_summon" else "tiger")
	return MOUNTS.get(Appearance.model(u,_aliases),"horse") if mounted(u) else ""

func dimensions(u) -> Vector2:
	var size:Vector2=SIZE.get(_kind(u),Vector2.ZERO)
	if u.is_hero:size.y+=.114
	if animal(u):size*=_size(u)
	return size

func _physics_process(dt:float) -> void:
	for entry:Entry in herd.values():
		if is_instance_valid(entry.u) and entry.sight and not is_instance_valid(entry.rider):
			entry.observe(dt)

func _model(kind:String) -> Node3D:
	if factory.is_valid():return factory.call(kind)
	if warming.has(kind):
		var packed=ResourceLoader.load_threaded_get(warming[kind])
		if packed:library[kind]=packed
		warming.erase(kind)
	if not library.has(kind):
		library[kind]=load("res://models/fauna/"+kind+".glb") as PackedScene
	return library[kind].instantiate()

func _make(u,kind:String) -> Entry:
	var entry:=Entry.new(u)
	if arrival.has(u.entity_id):
		var facing:Vector2=arrival[u.entity_id]
		entry.heading=facing.x
		entry.desired=facing.x
		entry.speed=facing.y
	elif shape(u):
		entry.observe(1./30.)
		entry.heading=entry.desired
	var model:=Animal.new()
	entry.model=model
	herd[u.entity_id]=entry
	model.name="Fauna_"+str(u.entity_id)+"_"+kind
	add_child(model)
	var hue:=posmod(u.entity_id*17+int(u.faction),6) if kind=="horse" else 0
	var source:=Appearance.model(u,_aliases)
	if source=="hu_yanzhuo":hue=1
	var aura:=.83 if u.summon_kind in ["spirit","phantom","image","rider","copy","clone","double"] else .0
	model.hero_shape=shape(u)
	if kind=="tiger" and u.is_summon and not model.hero_shape:
		var skill:String=u.stat_ability_id
		if skill.is_empty():
			# 旧的召唤记录可能只有主人和兽类。自然动物和武松的虎均不套用。
			match u.stat_owner_key:
				"huangfu_duan":
					if u.summon_kind=="tiger":skill="huangfu_duan_w"
				"yan_shun":
					if u.summon_kind=="tiger":skill="yan_shun_q"
				"lei_heng":
					if u.summon_kind=="beast":skill="lei_heng_w"
				"gong_wang":
					if u.summon_kind=="spirit":skill="gong_wang_r"
		# 同批两兽连续生成。以存档中的实体编号选定虎豹模型，不受进出视野或阵亡顺序影响。
		model.summon_style(skill,u.entity_id)
	model.setup(_model(model.mesh_key(kind)),kind,u.faction,hue,source in PLATED,aura,materials)
	return entry

func _retire(u) -> void:
	var entry:Entry=herd.get(u.entity_id)
	if not entry:return
	herd.erase(u.entity_id)
	if not entry.model.visible or not entry.sight:
		entry.model.queue_free()
		return
	entry.fallen=.0
	entry.model.move("Fall",.0,1.,.0)
	fallen.append(entry)

func _forget(entry:Entry) -> void:
	if is_instance_valid(entry.rider) and is_instance_valid(entry.rider.body):
		entry.rider.body.position=Vector3.ZERO
	entry.model.hide()
	entry.model.queue_free()

func _settle(dt:float) -> void:
	for j in range(fallen.size()-1,-1,-1):
		var entry:=fallen[j]
		entry.fallen+=dt
		if entry.fallen>=4.:
			entry.model.queue_free()
			fallen.remove_at(j)
			continue
		var age:=entry.fallen
		entry.model.move("Fall",dt,1.,.0)
		entry.model.position.y-=2.64*(smoothstep(2.51,4.,age)-smoothstep(2.51,4.,age-dt))
		Seat.drop(entry.rider,entry.model,age)

func _pose(entry:Entry,dt:float,force:bool,distance:float,fresh:bool) -> void:
	var u=entry.u
	var model:=entry.model
	var pace:=.0
	var legged:=is_instance_valid(entry.rider)
	var clip:="Idle"
	var rate:=1.
	var restart:bool=u._lunge>entry.lunge+.061
	var broken:bool=u.key=="lian_huan_ma" and u.get_meta("formation_broken",false)
	if u.in_attack_motion() and not broken:
		entry.hurt=.0
	elif u.hp<entry.hp-.02 or (broken and not entry.broken):
		if entry.hurt<=.0:entry.hurt=.397
	if broken and not entry.broken and u._stun_t>.1:
		entry.stumble=u._stun_t
	entry.hp=u.hp
	entry.broken=broken
	entry.lunge=u._lunge
	if legged and entry.rider.body.clip=="Fall":
		clip="Fall"
	elif entry.stumble>.0 and u._stun_t>.0:
		var progress:=1.-clampf(u._stun_t/entry.stumble,.0,1.)
		entry.stagger=smoothstep(.0,.349,progress)*(1.-smoothstep(.494,1.,progress))
		clip="Kneel"
	elif u._lunge>.0 or restart:
		clip="Attack"
		rate=clampf(model.player.get_animation("Attack").length*u._swing_speed,.72,2.3)
	elif u._channel_t>.0 or u._cast_t>.0:
		clip="Cast"
		rate=clampf(model.player.get_animation("Cast").length/maxf(u._cast_dur,.735),.74,1.61)
	elif u._stun_t>.0 or (entry.hurt>.0 and entry.speed<8.):
		clip="Hurt"
		rate=1.218
	elif entry.speed>7.5:
		var run:=entry.speed>(39. if model.last_action=="Run" else 47.)
		clip="Run" if run else "Walk"
		var span:Vector2=STRIDE[model.kind]
		var stride:=span.y if run else span.x
		rate=clampf(entry.speed*model.player.get_animation(clip).length/(16.*stride*model.scale.y),.343,1.703)
		pace=clampf(entry.speed/89.,.0,1.)
	entry.hurt-=dt
	entry.elapsed+=dt
	entry.delay-=dt
	var update:=force or restart or entry.delay<=.0 or (model.last_action!=clip and clip!="Kneel")
	if update:
		if clip=="Kneel":
			# Stunned by the story event. Fold the forelegs, roll the shoulder,
			# then recover as control returns. Only the actual death cue retires it.
			model.sample("Fall",model.player.get_animation("Fall").length*entry.stagger*.596)
			entry.phase=.0
		else:
			entry.stumble=.0
			entry.stagger=.0
			entry.phase=model.move(clip,minf(.15,entry.elapsed),rate,entry.phase,restart)
		entry.elapsed=.0
		# The rider samples this saddle immediately after advancing its own pose.
		entry.delay=.0 if stage.quality>=1 or model.lod==0 or u.selected or distance<20. else (1./29. if model.lod==1 else 1./16.)
	if not legged:return
	var rider=entry.rider
	if clip=="Fall":
		Seat.drop(rider,model,model.shown_at)
		return
	var stroke=rider.mounted_strike if "mounted_strike" in rider else null
	var initial:=fresh or entry.balance==null
	if not entry.balance:entry.balance=Canter.new()
	entry.balance.update(dt,pace,clip=="Run",initial)
	if update or rider.elapsed<=.0001:
		entry.gap=Seat.sit(rider,model,entry.phase,entry.balance.pace,entry.balance.gallop)
		entry.balance.finish(rider)
		if stroke:stroke.apply()
	if model.lod<2 and distance<24.:
		var palm:=Seat.palm(rider)
		if stroke:palm=stroke.rein_anchor(model,palm,dt)
		tack.bridle(model,palm)

func _show(entry:Entry,dt:float,alpha:float) -> void:
	var model:=entry.model
	var u=entry.u
	# A mesh change forces a sample, but keeps the current gait and slope.
	var fresh:=not entry.sight
	var force:=fresh
	entry.sight=true
	model.visible=true
	var rider=entry.rider
	if is_instance_valid(rider):
		model.position=rider.position
		entry.heading=rider.heading
		entry.speed=rider.speed
	else:
		var p:=entry.previous.lerp(entry.newest,alpha)
		if force or entry.newest.distance_squared_to(u.position)>24.*24.:
			entry.previous=u.position
			entry.newest=u.position
			p=u.position
		model.position=stage.region.world(stage.stampede.position(u,p))
		var slide=stage.stampede.active(u)
		var steering:float=slide.steer() if slide and u._lunge<=.0 else 1.
		entry.heading=lerp_angle(entry.heading,entry.desired,1.-exp(-dt*13.*steering))
	var distance:float=stage.eye.global_position.distance_to(model.position)
	var quality:int=stage.quality
	var near:float=[6.8,10.5,13.9][quality]
	var mid:float=[19.,30.,43.][quality]
	if u.selected or u.is_hero:near+=2.5;mid+=6.
	if model.lod==0:near*=1.131
	if model.lod==1:mid*=1.119
	var detail:=0 if distance<near else (1 if distance<mid else 2)
	if detail!=model.lod:
		model.detail(detail)
		force=true
	if model.kind not in ["dragon","familiar"]:
		var n:Vector3=stage.region.normal_at(Vector2(model.position.x,model.position.z))
		var normal:=Vector3.UP.lerp(n,clampf(.378/maxf(n.distance_to(Vector3.UP),.04),.0,.944)).normalized()
		entry.up=entry.up.lerp(normal,1. if fresh else 1.-exp(-dt*14.75)).normalized()
	model.basis=Basis(Quaternion(Vector3.UP,entry.up))*Basis(Vector3.UP,entry.heading)
	if animal(u):
		model.scale=Vector3.ONE*_size(u)
	elif is_instance_valid(rider) and "mounted_strike" in rider:
		if not rider.mounted_strike and MountedStrike.should_prepare(u):
			rider.mounted_strike=MountedStrike.new()
		if rider.mounted_strike:
			rider.mounted_strike.prepare(rider,model,dt,alpha,"alternate155" in rider and rider.alternate155)
	_pose(entry,dt,force,distance,fresh)
	if footfalls:footfalls.mount(entry)

func sync(dt:float) -> void:
	tick+=1
	changed.clear()
	if not warming.is_empty():
		for species in warming.keys():
			if ResourceLoader.load_threaded_get_status(warming[species])!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				var packed=ResourceLoader.load_threaded_get(warming[species])
				if packed:library[species]=packed
				warming.erase(species)
	var alpha:=Engine.get_physics_interpolation_fraction()
	var linked:=[]
	tack.begin()
	for u in battle.units:
		if not is_instance_valid(u) or u.is_queued_for_deletion() or u._dying:continue
		if not u.is_cavalry and not animal(u):continue
		var kind:=_kind(u)
		if kind=="":continue
		var rider=stage.people.get(u.entity_id)
		var seen:bool=stage.in_sight(u)
		var entry:Entry=herd.get(u.entity_id)
		if entry and (entry.u!=u or entry.model.kind!=kind or entry.model.team!=u.faction):
			_forget(entry)
			herd.erase(u.entity_id)
			entry=null
		if seen and not animal(u):
			# 骑手已按整匹坐骑和骑乘高度裁过一次。二次裁脚点会先丢掉马身和马影。
			seen=is_instance_valid(rider) and rider.visible and is_instance_valid(rider.body)
		elif seen:
			var foot:Vector2=u.position
			if entry and entry.sight and entry.newest.distance_squared_to(foot)<=24.*24.:
				foot=entry.previous.lerp(entry.newest,alpha)
			foot=stage.stampede.position(u,foot)
			seen=stage.eye.contains_actor(stage.region.world(foot),u,true) if stage.eye is Camera3D else stage.eye.contains(foot,120.)
		if not seen:
			if entry:
				entry.model.visible=false
				entry.sight=false
			continue
		if not entry:entry=_make(u,kind)
		entry.rider=rider
		entry.last_live=tick
		_show(entry,dt,alpha)
		if shape(u):
			var p:=entry.model.global_position
			if u.faction==SagaUnit.FACTION_GUAN and battle.fog and not battle.is_visible_world(Vector2(p.x,p.z)*16.):
				entry.sight=false
				entry.model.hide()
			else:
				changed.append(entry)
		if u.key=="lian_huan_ma":
			linked.append(entry)
	for key in herd.keys():
		var entry:Entry=herd[key]
		if entry.last_live==tick:continue
		if is_instance_valid(entry.u) and not entry.u._dying and _kind(entry.u)==entry.model.kind and tick-entry.last_live<160:
			entry.model.visible=false
			entry.sight=false
			continue
		_forget(entry)
		herd.erase(key)
	arrival.clear()
	if linked.size()>1:tack.connect_lanes(linked)
	tack.finish()
	_settle(dt)
	var rain:float=stage.rain
	if absf(wet-rain)>.015 or materials.size()>wet_count:
		wet=rain
		wet_count=materials.size()
		for mat:ShaderMaterial in materials.values():
			mat.set_shader_parameter("rain",wet)

func release() -> void:
	set_physics_process(false)
	if is_instance_valid(battle) and battle.release_model.is_connected(_retire):
		battle.release_model.disconnect(_retire)
	for entry:Entry in herd.values():_forget(entry)
	for entry:Entry in fallen:entry.model.queue_free()
	herd.clear()
	changed.clear()
	arrival.clear()
	for path in warming.values():
		ResourceLoader.load_threaded_get(path)
	warming.clear()
	fallen.clear()
	library.clear()
	materials.clear()
	tack.begin()
	tack.finish()
