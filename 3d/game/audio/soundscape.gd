extends Node
## A private stereo mix. It reads the simulation, never advances it or uses its RNG.
## Install under Main, call bind_screen after add_child and cue for dispatched events.

const Map=preload("res://maps/liangshan.gd")
const State=preload("res://scripts/logic/battle_state.gd")
const Mission=preload("res://scripts/logic/mission.gd")
const Unit=preload("res://scripts/logic/force.gd")
const RATE:=float(Unit.TICK_RATE)
const BEDS:=["mountain","signal","reed","waves","downpour","embers","crickets"]
const ONCE:=["touch","order","advance","ready","alarm","chime","vow","wind","thunder","rain",
	"flare","board","wake","breach","fall","charge","guard","swing","swing_b","rush","miss",
	"arrow","magic","wood","steel","steel_b","steel_c","step","step_b","oar","win","loss"]
const PANS:=[-.69,-.35,0.,.35,.69]
const POLYPHONY:=14
const SILENT:=-80.

class Voice:
	var player:AudioStreamPlayer
	var priority:=-1
	var key:=""
	var started:=0

var clips:={}
var beds:={}
var pool:Array[Voice]=[]
var route:StringName
var lanes:Array[StringName]=[]
var muted:=false
var frozen:=false
var viewer:=false
var host:Node
var b:State
var gallery_clock:=0.
var pending:=false
var played:=false
var last_ms:={}
var last_clip:=""
var last_hero:=""
var last_time:=-1.
var last_menu:=-1
var last_note:=""
var last_pick:=-1
var next_steps:=0
var step_actor:=0
var step_clip:=""
var step_foot:=-1
var count:=0
var rng:=RandomNumberGenerator.new()

func _ready() -> void:
	process_priority=40
	# The engine routes from later buses to earlier ones. Leave Master untouched.
	route=StringName("Liangshan_"+str(get_instance_id()))
	var target:=_add_bus(route,&"Master")
	var limiter:=AudioEffectHardLimiter.new()
	limiter.ceiling_db=-2.1
	limiter.release=.117
	AudioServer.add_bus_effect(target,limiter)
	for i in PANS.size():
		if PANS[i]==0.:
			lanes.append(route)
			continue
		var lane:=StringName(str(route)+"_"+str(i))
		var pan:=AudioEffectPanner.new()
		pan.pan=PANS[i]
		AudioServer.add_bus_effect(_add_bus(lane,route),pan)
		lanes.append(lane)
	for key in BEDS+ONCE:
		var clip:=load("res://audio/%s.wav"%key) as AudioStreamWAV
		assert(clip!=null and clip.get_length()>.0,"Invalid sound: "+key)
		clips[key]=clip
		if key in BEDS:
			var player:=_new_player()
			player.name=key
			player.stream=clip
			beds[key]=player
	for i in POLYPHONY:
		var v:=Voice.new()
		v.player=_new_player()
		pool.append(v)

func _new_player() -> AudioStreamPlayer:
	var p:=AudioStreamPlayer.new()
	p.bus=route
	p.volume_db=SILENT
	add_child(p)
	return p

func _add_bus(key:StringName,to:StringName) -> int:
	var index:=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(index,key)
	AudioServer.set_bus_send(index,to)
	return index

func _exit_tree() -> void:
	unbind_screen()
	for lane in lanes:
		if lane!=route:
			_drop_bus(lane)
	_drop_bus(route)

func _drop_bus(key:StringName) -> void:
	var index:=AudioServer.get_bus_index(key)
	if index>0:
		AudioServer.remove_bus(index)

func bind_screen(screen:Node,which:String,silent:bool) -> void:
	unbind_screen()
	host=screen
	viewer=which=="viewer"
	rng.seed=7363
	last_ms.clear()
	last_clip=""
	last_hero=""
	last_time=-1.
	last_pick=-1
	last_menu=-1
	last_note=""
	next_steps=0
	step_actor=0
	step_clip=""
	step_foot=-1
	gallery_clock=0.
	if not viewer:
		host.audio=self
		b=host.b
		next_steps=b.tick
	set_muted(silent)
	_process(0.)

func _start_beds() -> void:
	if not pending:
		return
	pending=false
	played=true
	var progress:=gallery_clock if viewer else float(b.tick)/RATE
	for key in BEDS:
		var p:AudioStreamPlayer=beds[key]
		p.volume_db=SILENT
		p.play(fmod(progress,p.stream.get_length()))
	if not viewer and b.tick>0:
		_restore_cue()

func _restore_cue() -> void:
	# Restore a sustained channel from its own phase, never replay the original impact.
	var m:=b.mission
	if m.channel_start>=0:
		var phase:=(b.tick-m.channel_start)/RATE
		if m.stage==Mission.Stage.WIND:
			_play("vow",-13.5,4,0.,0.,phase)
		elif m.stage==Mission.Stage.BOARD:
			_play("board",-15.,3,0.,0.,phase)
	elif m.wind_tick>=0 and not m.ended():
		_play("wind",-10.,4,0.,0.,(b.tick-m.wind_tick)/RATE)

func unbind_screen() -> void:
	if is_instance_valid(host) and not viewer and host.audio==self:
		host.audio=null
	host=null
	b=null
	frozen=false
	pending=false
	_stop_players()

func _stop_players() -> void:
	for v in pool:
		v.player.stop()
		v.player.stream_paused=false
		v.key=""
	for p:AudioStreamPlayer in beds.values():
		p.stop()
		p.stream_paused=false

func shutdown() -> void:
	# stop() enqueues a fade. Render frames can be shorter than one audio
	# block (Dummy uses ~93 ms at 44.1 kHz). Never block the main thread.
	unbind_screen()
	if not played:
		return
	played=false
	var start:=Time.get_ticks_usec()
	while Time.get_ticks_usec()-start<240000:
		await get_tree().process_frame
		var elapsed:=(Time.get_ticks_usec()-start)/1000000.
		if AudioServer.get_time_since_last_mix()+.001<elapsed:
			break

func set_muted(value:bool) -> void:
	muted=value
	AudioServer.set_bus_mute(AudioServer.get_bus_index(route),value)
	pending=not value
	if value:
		_stop_players()

func _unhandled_input(event:InputEvent) -> void:
	if viewer and is_instance_valid(host) and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_M:
		set_muted(not muted)
		if muted:
			host.args.mute="1"
		else:
			host.args.erase("mute")
			_play("touch",-17.,3)
		get_viewport().set_input_as_handled()

func _freeze(value:bool) -> void:
	if frozen==value:
		return
	frozen=value
	for p:AudioStreamPlayer in beds.values():
		p.stream_paused=value
	for v in pool:
		if v.player.playing or v.player.stream_paused:
			v.player.stream_paused=value

func _stop(key:String) -> void:
	for v in pool:
		if v.key==key:
			v.player.stop()
			v.key=""

func _play(key:String,db:float,priority:=1,pan:=.0,wobble:=.0,offset:=.0) -> void:
	if muted or frozen or db< -53. or offset>=clips[key].get_length():
		return
	var voice:Voice
	for v in pool:
		if not v.player.playing:
			voice=v
			break
		if v.priority>=priority:
			continue
		if voice==null or v.priority<voice.priority or (v.priority==voice.priority and v.started<voice.started):
			voice=v
	if not voice:
		return
	voice.key=key
	voice.started=Time.get_ticks_msec()
	voice.priority=priority
	var p:=voice.player
	p.stop()
	p.stream_paused=false
	p.bus=lanes[clampi(roundi(2.+2.*pan),0,4)]
	p.stream=clips[key]
	p.volume_db=db+rng.randf_range(-1.6,.48) if wobble>0. else db
	p.pitch_scale=1.+rng.randf_range(-wobble,wobble) if wobble>0. else 1.
	played=true
	p.play(maxf(offset,0.))
	count+=1

func _allow(group:String,interval:int) -> bool:
	# Real time, so that several catch-up ticks never produce one giant transient.
	var now:=Time.get_ticks_msec()
	if now-int(last_ms.get(group,-100000))<interval:
		return false
	last_ms[group]=now
	return true

func _near(key:String,p:Vector2,db:float,priority:int,group:String,gap:int,wobble:=.08) -> void:
	var offset:Vector2=p/Map.SCALE-host.cam.point
	var span:=maxf(6.,host.cam.distance*.52)
	var distance:=offset.length()
	if distance>span*2.32+5. or not b.sight.visible(p) or not _allow(group,gap):
		return
	var yaw:float=host.cam.yaw
	var pan:=offset.dot(Vector2(cos(yaw),-sin(yaw)))/(span*.98)
	var loss:=smoothstep(span*.18,span*2.32+5.,distance)*26.+smoothstep(20.,94.,host.cam.distance)*11.
	_play(key,db-loss,priority,pan,wobble)

func cue(event:Dictionary) -> void:
	if not b or muted or frozen:
		return
	match event.type:
		"order","order_attack","train":
			if _allow("order",91):
				if event.type=="order_attack":
					_play("advance",-16.,3,0.,.043)
				else:
					_play("order",-12.,3,0.,.046)
		"ready": _play("ready",-20.,3)
		"alarm": _play("alarm",-15.,3)
		"wind": _play("vow",-13.5,4)
		"wind_done":
			_stop("vow")
			_play("wind",-10.,4)
		"load": _play("board",-15.,3)
		"chapter":
			if event.other==Mission.Stage.APPROACH:
				_stop("board")
				_play("wake",-15.,3)
			elif event.other==Mission.Stage.RETURN:
				_play("chime",-16.,3)
		"flare": _play("flare",-9.5,4)
		"thunder": _play("thunder",-8.,4)
		"rain": _play("rain",-14.,3)
		"guard": _play("guard",-10.,3)
		"counter": _play("steel_c",-12.,3)
		"courage": _play("charge",-14.,3)
		"sweep": _play("rush",-12.,3)
		"win","loss":
			_stop("vow")
			_stop("board")
			_play(event.type,-10.,5)
		"miss": _near("miss",event.p,-22.,1,"swish",102)
		"swing":
			var unit:=b.get_unit(event.uid)
			if unit and unit.reach<=100.:
				_near("swing" if event.uid%2 else "swing_b",event.p,-22.,1,"swish",107,.13)
		"bolt": _near("magic" if event.extra.gold else "arrow",event.p,-19.,1,"bolt",128)
		"hit":
			if event.extra.kind in ["dot","flame","thunder","counter","sweep"]:
				return
			var unit:=b.get_unit(event.uid)
			var clip:="wood"
			if unit and not (unit.ship or unit.building):
				clip=["steel","steel_b","steel_c"][(event.uid+event.tick)%3]
			_near(clip,event.p,-16.,2,"impact",94,.105)
		"death":
			var unit:=b.get_unit(event.uid)
			_near("breach" if unit and unit.ship else "fall",event.p,-15.,2,"death",212)

func _bed(key:String,amplitude:float,dt:float) -> void:
	var p:AudioStreamPlayer=beds[key]
	var gain:=lerpf(p.volume_linear,maxf(0.,amplitude),1.-exp(-dt*4.9))
	p.volume_linear=maxf(.0001,gain)

func _process(dt:float) -> void:
	if not is_instance_valid(host):
		return
	if viewer:
		_gallery(dt)
	else:
		_battle(dt)

func _gallery(dt:float) -> void:
	var actor:Node=host.actor
	_freeze(actor.paused)
	if not frozen:
		gallery_clock+=dt
	if muted:
		return
	if not frozen:
		_start_beds()
	var changed:bool=last_clip!=actor.clip or last_hero!=host.hero
	var t:float=actor.elapsed
	var looped:=t<last_time
	if changed:
		_stop("vow")
		if last_clip!="":
			_play("touch",-19.,3,0.,.07)
	if not frozen:
		if changed or looped:
			_play_gallery(actor.clip,host.hero,t,changed)
		var old:float=-1. if changed or looped else last_time
		_footsteps(actor)
		var when:float=actor.contact155*actor.duration if actor.contact155>.0 else .33
		if actor.clip in ["Attack","BasicStrike","Attack2"] and old<when and t>=when:
			_play("steel" if host.hero=="linchong" else "wood",-24.,1,0.,.12)
	last_clip=actor.clip
	last_hero=host.hero
	last_time=t
	if frozen:
		return
	_bed("mountain",.207-host.wind*.093,dt)
	_bed("reed",.037+host.wind*.08,dt)
	_bed("waves",.043+host.wind*.029,dt)

func _play_gallery(clip:String,hero:String,t:float,changed:bool) -> void:
	match clip:
		"Cast":
			if hero=="gongsun":
				if changed or _allow("preview",3870):
					_play("vow",-18.,2,0.,0.,t)
					last_ms.preview=Time.get_ticks_msec()
			elif changed:
				_play("guard" if hero=="linchong" else "charge",-19.,2)
		"Attack","BasicStrike","Attack2": _play("swing" if hero=="linchong" else "swing_b",-20.,1,0.,.063)
		"Hurt": _play("wood",-24.,1,0.,.063)
		"Fall": _play("fall",-23.,1,0.,.073)

func _footsteps(actor:Node,unit:Unit=null) -> void:
	# Contact phases follow blender/animations/gait.py, including slow playback.
	if actor.clip not in ["Walk","Run"]:
		step_clip=""
		return
	var phase:float=actor.elapsed/actor.duration
	var start:=.1 if actor.clip=="Run" else .0
	var foot:=posmod(floori((phase-start)*2.),2)
	var changed:bool=step_actor!=actor.get_instance_id() or actor.clip!=step_clip
	step_actor=actor.get_instance_id()
	step_clip=actor.clip
	if not changed and foot!=step_foot:
		var clip:="step" if foot==0 else "step_b"
		if unit:
			_near(clip,unit.pos,-26.,1,"travel",176,.13)
		else:
			_play(clip,-25.,1,0.,.09)
	step_foot=foot

func _battle(dt:float) -> void:
	if muted!=host.muted:
		set_muted(host.muted)
	var m:=b.mission
	var ended:=m.ended()
	_freeze((host.paused or host.menu) and not ended)
	if frozen or muted:
		return
	_start_beds()
	if m.channel_start<0:
		_stop("vow")
		_stop("board")
	var ui:int=host.quality+int(host.cinema)*4+int(host.cam.fly)*8+int(host.cam.edge_pan)*16
	var pick:=0 if b.selected_ids.is_empty() else b.selected_ids[0]
	var changed:bool=pick!=last_pick or ui!=last_menu or last_note!=host.menu_note
	if last_pick>=0 and changed and Time.get_ticks_msec()-int(last_ms.get("order",-100000))>162 and _allow("ui",122):
		_play("touch",-19.,3,0.,.06)
	last_pick=pick
	last_menu=ui
	last_note=host.menu_note
	var point:Vector2=host.cam.point
	var range_factor:=1.-smoothstep(38.,110.,host.cam.distance)*.63
	var water:=1.-smoothstep(-2.,19.,Map.coast(point.x,point.y))
	var wind:float=clampf(host.wind,0.,1.)
	var night:float=host.world.night
	var rain:=smoothstep(.36,.88,host.world.storm)*.57
	if host.world.style=="rain":
		rain=1.
	for patch in b.conditions:
		var proximity:=1.-smoothstep(4.,31.,point.distance_to(patch.p/Map.SCALE))
		rain=maxf(rain,proximity)
	var fire:=0.
	if m.fire_tick>=0 and b.tick-m.fire_tick<Mission.BURN:
		for uid in m.burned:
			var unit:=b.get_unit(uid)
			if unit and unit.active() and unit.fire_until>b.tick and b.sight.visible(unit.pos):
				fire=maxf(fire,1.-smoothstep(5.,43.,point.distance_to(unit.pos/Map.SCALE)))
	var tension:=smoothstep(0.,13.,b.last_fighting)
	var ceremony:=m.stage==Mission.Stage.WIND and m.channel_start>=0
	if m.stage in [Mission.Stage.APPROACH,Mission.Stage.WITHDRAW]:
		tension=maxf(.68,tension)
	var duck:=.47 if ceremony or fire>.12 else 1.
	var ending:=.16 if ended else 1.
	_bed("mountain",.185*duck*ending,dt)
	_bed("signal",.126*tension*duck*(0. if ended else 1.),dt)
	_bed("reed",(.032+.061*wind)*ending,dt)
	_bed("waves",(.006+.073*water)*range_factor*ending,dt)
	_bed("downpour",.136*rain*ending,dt)
	_bed("embers",.216*fire*range_factor*ending,dt)
	_bed("crickets",.026*night*(1.-rain)*range_factor*ending,dt)
	var selected:=b.get_unit(pick)
	if ended or not selected or not selected.active() or selected.gait<=4.:
		step_actor=0
	elif selected.ship:
		if b.tick>=next_steps:
			next_steps=b.tick+23
			_near("oar",selected.pos,-28.,1,"travel",462,.12)
	else:
		var model:Node=host.proxy(pick)
		if model and model.body and model.visible:
			_footsteps(model.body,selected)
