extends Node3D
## One visual proxy per unit. The logical unit holds no scene or rendering handles.
const Unit=preload("res://scripts/logic/force.gd")
const State=preload("res://scripts/logic/battle_state.gd")
const Actor=preload("res://scripts/actor.gd")
const Map=preload("res://maps/liangshan.gd")
const World=preload("res://scripts/field_world.gd")
const FOOT=preload("res://shaders/footprint.gdshader")
const SHIPS:={"fireboat":"Skiff","escort2":"Escort","escort5":"Escort","warship":"Craft","fleet":"ImperialBoat"}
const MAST:={"fireboat":Vector3(0.,2.035,-1.04),"fleet":Vector3(0.,2.54,-2.05),"escort2":Vector3(0.,2.59,-1.96),"escort5":Vector3(0.,2.59,-1.96),"warship":Vector3(0.,2.895,.318)}
const DETAIL:=["","_field","_far"]
var unit:Unit
var world:World
var body:Actor
var hull:Node3D
var flag:MeshInstance3D
var footprint:MeshInstance3D
var foot_material:ShaderMaterial
var previous_pick:=-1
var current_lod:=-1
var last_key:=""
var quiet_since:=-1.
var motion_start:=0.
var last_time:=-1.
var frame_offset:=0.
var height:=1.89
var ferry:Node3D
var turn_angle:=0.
var offscreen:=true
var waiting:=false
var is_hero:=false
var marker_pos:=Vector3.ZERO
var move_active:=false
var old_phase:=0.
var base_size:=.94
var fire_visual_time:=-1.
var was_ashore:=true
var single_actor:=true

func setup(u:Unit,scene:World) -> void:
	unit=u
	world=scene
	is_hero=u.hero
	name=u.kind+str(u.uid)
	frame_offset=fmod(3.5817*u.uid,1.)
	turn_angle=atan2(u.heading.x,u.heading.y)
	position=world.map.world(u.pos,u.ship)
	if u.building:
		height=7.63 if u.kind=="hall" else 5.08
		base_size=5.78 if u.kind=="hall" else 4.56
	elif u.ship:
		height=2.44 if u.kind=="fireboat" else 4.21
		base_size=2.41 if u.kind=="fireboat" else 3.12
		hull=world.piece(SHIPS[u.kind],self,Vector3.ZERO,0.,world.hull)
		flag=world.banner(hull,MAST[u.kind],0 if u.side else (2 if u.kind=="fireboat" else 1),.689 if u.kind=="fireboat" else .866)
	else:
		base_size=1.04 if is_hero else .751
		height=2.146 if is_hero else 1.86
	footprint=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE*base_size*2.
	footprint.mesh=plane
	foot_material=ShaderMaterial.new()
	foot_material.shader=FOOT
	foot_material.set_shader_parameter("sea",u.ship)
	foot_material.set_shader_parameter("tint",Color("ff5d40") if u.side else (Color("ffce62") if is_hero else Color("50f3b1")))
	footprint.material_override=foot_material
	footprint.layers=2
	footprint.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	footprint.position.y=.078 if not u.ship else .11
	add_child(footprint)

func visual_lod(distance:float,quality:int,picked:bool) -> int:
	# Separate exit distance suppresses oscillation at boundaries.
	var close:float=([8.,12.5,16.2] if is_hero else [3.3,5.3,7.2])[quality]
	var middle:float=([32.,43.,64.] if is_hero else [10.,16.1,22.])[quality]
	if picked and is_hero:
		close+=3.
	if current_lod==0:
		close*=1.165
	if current_lod<=1:
		middle*=1.084
	return 0 if distance<close else (1 if distance<middle else 2)

func _swap(new_lod:int,t:float) -> void:
	var current:=""
	var progress:=0.
	if body:
		progress=body.elapsed
		current=body.clip
		remove_child(body)
		body.queue_free()
	body=Actor.new()
	add_child(body)
	body.setup(unit.kind+DETAIL[new_lod],unit.hero,true)
	var scale_factor:=1.105 if unit.hero else (.985 if unit.side else 1.)
	body.scale=Vector3.ONE*scale_factor
	if current!="":
		body.play(current,true,true)
		body.seek(progress)
	for mesh:MeshInstance3D in body.avatar.find_children("*","MeshInstance3D",true,false):
		mesh.layers=5
		mesh.lod_bias=1.28 if new_lod==0 else .93
		mesh.extra_cull_margin=1.2
	current_lod=new_lod
	last_time=t

func _pick(id:int) -> void:
	if id==previous_pick:
		return
	previous_pick=id
	foot_material.set_shader_parameter("show",[0.,1.,.61][id])

func sync(state:State,alpha:float,t:float,dt:float,picked:int,permit_lod:bool) -> int:
	var u:=unit
	var camera:=world.camera
	var elapsed:=state.tick-u.died_at if u.died_at>=0 else 0
	var boat_gone:=u.removed and u.kind=="fireboat" and state.mission.fire_tick>=0 and state.tick-state.mission.fire_tick<=101
	if u.embarked:
		var carrier:=state.get_kind("fireboat" if state.mission.stage==state.mission.Stage.APPROACH else "escort2")
		visible=carrier and carrier.active() and world.vision.visible(carrier.pos)
		if not visible:
			return 0
		var transported:=world.map.world(carrier.pos,true)
		var angle:=atan2(carrier.heading.x,carrier.heading.y)
		var small:=carrier.kind=="fireboat"
		position=transported+Vector3(sin(angle),0.,cos(angle))*(1.298 if small else 1.49)+Vector3.UP*(.496 if small else .596)
		if current_lod!=1:
			_swap(1,t)
		body.scale=Vector3.ONE*.68
		body.rotation.y=angle-.29
		var aboard_clip:="Idle" if body.rest_role.is_empty() else "Rest"
		if body.clip!=aboard_clip:
			body.play(aboard_clip,true,true)
			body.seek(body.duration*frame_offset)
		body.advance(dt)
		footprint.visible=false
		last_key=""
		was_ashore=false
		return 0
	if not was_ashore:
		was_ashore=true
		current_lod=-1
		footprint.visible=true
	if u.removed and not boat_gone or elapsed>121 or (u.side and not world.vision.visible(u.pos)):
		hide()
		return 0
	var p:=u.previous.lerp(u.pos,alpha) if u.active() else u.pos
	position=world.map.world(p,u.ship)
	var shifted:=position-camera.position
	var distance:=shifted.length()
	var depth:float=-shifted.dot(camera.global_basis.z)
	var forward:=depth>-.8 and depth>distance*.53
	if not forward or not camera.is_position_in_frustum(position+Vector3.UP*height*.55) and distance>11. and (absf(shifted.dot(camera.global_basis.x))>depth*.832+4.5 or absf(shifted.dot(camera.global_basis.y))>depth*.423+5.):
		offscreen=true
		hide()
		return 0
	show()
	offscreen=false
	_pick(picked)
	footprint.visible=u.active() and (not u.building or picked>0) and (picked>0 or distance<42.) and (not u.ship or picked>0)
	if u.building:
		if u.hp<=0 and world.buildings.has(u.kind):
			var house:MeshInstance3D=world.buildings[u.kind]
			house.scale.y=1.-.88*smoothstep(.0,2.46,float(elapsed)/30.)
			house.rotation.z=.14*smoothstep(.0,2.21,float(elapsed)/30.)
		marker_pos=position+Vector3.UP*height
		return 0
	if u.heading.length_squared()>.01:
		turn_angle=lerp_angle(turn_angle,atan2(u.heading.x,u.heading.y),1.-exp(-dt*(4.8 if u.ship else 17.)))
	if u.ship:
		var strength:=world.wind
		var time:=t*2.45+u.uid*.93
		var dy:=sin(time)*(.021+.041*strength)
		var sinking:=smoothstep(.0,2.84,(state.tick-state.mission.fire_tick)/30. if boat_gone else float(elapsed)/30.)
		hull.position.y=dy-sinking*2.84
		hull.rotation=Vector3(.012*sin(time*.747)+.26*sinking,turn_angle,cos(time)*(.017+.057*strength)+.71*sinking)
		flag.rotation.y=-.19-turn_angle
		marker_pos=position+Vector3.UP*(height+dy)
		return 0
	var lod:=visual_lod(distance,world.shading,picked>0)
	var swapped:=0
	if current_lod==-1 or (current_lod!=lod and permit_lod):
		_swap(lod,t)
		swapped=1
	body.rotation.y=turn_angle
	marker_pos=position+Vector3.UP*height
	if is_hero or distance<25.:
		var n:=world.map.normal_at(p/Map.SCALE)
		if world.map.BRIDGE.has_point(Map.grid(p)) or world.map.JETTY.has_point(Map.grid(p)):
			n=Vector3.UP
		footprint.rotation=Vector3(atan2(n.z,n.y),0,-atan2(n.x,n.y))
		footprint.position.y=.109 if is_hero else .052
	_motion(state,distance,t)
	return swapped

func _motion(state:State,distance:float,t:float) -> void:
	var u:=unit
	var now:=state.tick
	var factor:=1.
	var action:="Idle"
	var started_at:=-1
	if not u.active():
		action="Fall"
		started_at=u.died_at
		body.position.y=-smoothstep(2.4,3.93,(now-u.died_at)/30.)*.82
	elif u.channel_end>now and u.kind=="gongsun":
		action="Cast"
		started_at=state.mission.channel_start
	elif u.skill_start>u.start_attack and now-u.skill_start<27:
		action="Cast" if u.kind!="liutang" or u.skill_name=="振奋抢攻" else "Attack"
		started_at=u.skill_start
		factor=1.64 if action=="Cast" else 1.
	elif u.stun_until>now:
		action="Hurt"
		started_at=u.hit_at
	elif now-u.start_attack<21 and now-u.start_attack>=0:
		action="Attack"
		started_at=u.start_attack
		factor=1.213 if u.courage_until>now else 1.
	elif now-u.hit_at<9 and u.gait<1.:
		action="Hurt"
		started_at=u.hit_at
	elif u.gait>2.:
		action="Run" if u.gait>55. else "Walk"
		# Baked flat support paths in metres per cycle. Tempo follows travel in logic space.
		var stride:=1.44 if action=="Walk" else (3.04*.912 if u.kind=="gongsun" else 3.04)
		var step_time:=1. if action=="Walk" else 22./30.
		factor=clampf(u.gait*step_time/(Map.SCALE*body.scale.x*stride),.57,1.46)
	if action=="Idle" and u.target==0 and u.order in ["hold","watch"] and not body.rest_role.is_empty():
		if quiet_since<.0:quiet_since=t
		if t-quiet_since>=.48:action="Rest"
	else:quiet_since=-1.
	var motion:=action+str(started_at)
	if last_key!=motion:
		var immediate:=last_key=="" or current_lod==2
		body.play(action,true,immediate)
		if started_at>=0 and (immediate or now-started_at>5):
			body.seek(minf(body.duration,(now-started_at)/30.*factor))
		elif action=="Rest":
			body.enter_at(frame_offset*body.duration)
		elif immediate and action in ["Idle","Walk","Run"]:
			body.seek(frame_offset*body.duration)
		last_key=motion
		last_time=t
		body.tempo=factor
		return
	body.tempo=factor
	if t<=last_time:
		return
	var fps:=60 if is_hero or current_lod==0 else (28 if current_lod==1 else (16 if distance<38. else 10))
	if not is_hero and action in ["Idle","Rest"]:
		fps=10
	if (floori((t+frame_offset)*fps)!=floori((last_time+frame_offset)*fps)) or current_lod==0:
		var step:=t-last_time
		if step>.26 and started_at>=0:
			body.seek(minf((now-started_at)/30.*factor,body.duration))
		else:
			body.advance(minf(step,.25))
		last_time=t
