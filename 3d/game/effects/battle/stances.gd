extends Node3D
## Buff durations are sampled from combat data; rebuilding a scene must not reset them.
const Media=preload("res://effects/battle/media.gd")
const Unit=preload("res://scripts/logic/force.gd")
const State=preload("res://scripts/logic/battle_state.gd")
const Map=preload("res://maps/liangshan.gd")
const Proxy=preload("res://scripts/field_unit.gd")
const STANCES=preload("res://effects/battle/stances.gdshader")
const T:=Unit.TICK_RATE
const MAX_STATES:=36
enum Mode { GUARD, COURAGE, SWEEP, SLOW, STUN, COUNTER }
var game
var streaks:MultiMesh
var azure:OmniLight3D
var amber:OmniLight3D
var total:=0
var parry_at:=-1.

func setup(host,media:Media) -> void:
	game=host
	var cloth:=PlaneMesh.new()
	cloth.subdivide_width=59
	cloth.subdivide_depth=3
	var mat:=Media.paint(STANCES,{"eddies":media.noise})
	var field:=Media.batch(cloth,mat,MAX_STATES)
	field.extra_cull_margin=2.8
	add_child(field)
	streaks=field.multimesh
	azure=Media.lamp(Color("68c9ca"),2.38)
	amber=Media.lamp(Color("ff853e"),2.46)
	for lamp in [azure,amber]:
		add_child(lamp)
		lamp.visible=false

func on_event(event:Dictionary) -> void:
	if event.type=="counter":
		parry_at=event.tick/float(T)

func _mark(kind:int,loc:Vector3,turn:float,age:float,power:float) -> void:
	if power<=.0 or total>=MAX_STATES:
		return
	streaks.set_instance_transform(total,Transform3D(Basis(Vector3.UP,turn),loc))
	streaks.set_instance_custom_data(total,Color(kind,age,power,fposmod(loc.x+loc.z,13.)))
	total+=1

func advance(t:float) -> void:
	total=0
	var b:State=game.b
	var gold:=.0
	var blue:=.0
	for u:Unit in b.units:
		if u.ship or u.building:
			continue
		if not u.hero and u.slow_until<=b.tick and u.stun_until<=b.tick:
			continue
		var proxy:Proxy=game.proxy(u.uid)
		if not proxy or not proxy.visible or not u.active() or not b.sight.visible(u.pos):
			continue
		var p:=proxy.position
		var yaw:=proxy.turn_angle
		if u.stun_until>b.tick:
			_mark(Mode.STUN,p,yaw,t-u.hit_at/float(T),.74)
		if u.slow_until>b.tick:
			var left:=u.slow_until/float(T)-t
			_mark(Mode.SLOW,p,yaw,2.5-left,smoothstep(.0,.35,left)*.73)
		if u.kind=="linchong":
			if u.guard_until>b.tick:
				var left:=u.guard_until/float(T)-t
				blue=smoothstep(.0,.3,left)*(.38+.43*smoothstep(1.3,1.91,left))
				_mark(Mode.GUARD,p,yaw,2.-left,blue)
			var age:=t-parry_at
			if parry_at>=.0 and age>=.0 and age<.417:
				var tilt:=smoothstep(.0,.091,age)*(1.-smoothstep(.203,.417,age))
				blue=maxf(blue,tilt)
				_mark(Mode.COUNTER,p,yaw,age,tilt)
			azure.position=p+Vector3.UP*.783
		elif u.kind=="liutang":
			if u.courage_until>b.tick:
				var left:=u.courage_until/float(T)-t
				gold=smoothstep(.0,.56,left)*(.314+.61*smoothstep(8.1,8.91,left))
				_mark(Mode.COURAGE,p,yaw,9.-left,gold)
			var age:=t-float(u.skill_start)/T
			if u.skill_name==Unit.SKILLS.liutang[1][0] and age>=.0 and age<.52:
				var tilt:=smoothstep(.0,.11,age)*(1.-smoothstep(.287,.52,age))
				gold=maxf(gold,tilt)
				var origin:=b.terrain.world(u.skill_target) if Map.valid(Map.grid(u.skill_target)) else p
				_mark(Mode.SWEEP,origin,yaw,age,tilt)
			amber.position=p+Vector3.UP*.693
	azure.visible=blue>.0 and game.quality>0
	amber.visible=gold>.0 and game.quality>0
	azure.light_energy=blue*1.17
	amber.light_energy=gold*1.31
	streaks.visible_instance_count=total
