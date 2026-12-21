extends RefCounted

## 孟州醉拳。只改表演节点上的步法和骨骼，所有命中、打断、范围与存档归战役。
## 原有两招都是以自身为圆心的范围技。跨步向圈内可见的主敌接触，允许空挥。
const Pose := preload("res://chronicle/ensemble/mengzhou_pose79.gd")
const PUNCH := "mengzhou_punch"
const KICK := "mengzhou_kick"
const HEAVY := "heavy"
const PX := 16.
# 技能的中心间距含实际拳/靴伸展长度和对手胸腹迎击面的厚度。
const TORSO := .153
const CHEST := .180
const FLOOR_REACH := .929
const RIGHT_SHOULDER := .387
const EXTEND_LEG := 1.105

var _model:WeakRef
var _actor:SagaUnit
var _pose:=Pose.new()
var _origin:=Vector3.ZERO
var _placed:=false
var _foe:SagaUnit
var _radius:=.0
var _lock:=Vector2.ZERO
var _armed:=""
var _armed_serial:=-1
var _pending:={}
var _step_from:=Vector2.ZERO
var _shift:=Vector2.ZERO
var _return_from:=Vector2.ZERO
var _angle:=.0
var _rise:=.0
var _return_rise:=.0
var _progress:=.0
var _recover:=-1.
var _release_age:=-1.
var _contacting:=false
var _latched:=false
var _blocked:=false
var _smash:=false
var _bridge:=false
var _rendered:=Vector2.ZERO
var _last_frame:=-1.

# 当前镜头和实际拳脚关节，供快活林专用分镜与实机验收读取。
var action:=""
var serial:=-1
var contact:=false
var point:=Vector3.ZERO
var target:=Vector3.ZERO
var planted:=Vector3.ZERO
var impact:={}

static func install(f):
	var actor:SagaUnit=f.u
	if not is_instance_valid(actor) or actor.key not in ["wu_song","jiang_menshen"]:return null
	if not is_instance_valid(actor.battle) or not is_instance_valid(actor.battle.level) or actor.battle.level.id()!="level7":return null
	var role:=new()
	role._model=weakref(f)
	role._actor=actor
	actor.battle.play_effect.connect(role._notice)
	return role

func _notice(key:String,_at:Vector2,data:Dictionary)->void:
	if data.get("caster")!=_actor:return
	var id:=String(data.get("id",""))
	if key=="heavy":
		_pending={"action":HEAVY,"serial":_actor.battle.level.special_index,"at":data.target,"time":_actor.battle.effect_clock}
	elif id in [PUNCH,KICK]:
		var index:=int(data.get("serial",_actor._cast_serial))
		if key=="windup":
			_armed=id
			_armed_serial=index
		elif key=="duel_hit" or key=="ability":
			# 同一物理步可能还收到下一招的 windup。先展示上一招命中帧。
			if key=="ability" and _pending.get("serial",-1)==index:return
			_pending={"action":id,"serial":index,"at":data.target if key=="duel_hit" else null,"time":_actor.battle.effect_clock}

func restore()->void:
	_pose.restore()
	if _placed:
		var f=_model.get_ref()
		if is_instance_valid(f):f.position=_origin
		_placed=false

func _eligible(f,u:SagaUnit)->bool:
	if not is_instance_valid(u) or u.faction==_actor.faction or u.hp<=.0 or u.garrisoned:return false
	if u.is_resource or u.is_building or u.is_captive or not u.story_outcome.is_empty():return false
	if _actor.position.distance_squared_to(u.position)>_radius*_radius:return false
	return f.stage.in_sight(u,true) and _actor.map._segment_open(_actor.position,u.position,"land")

func _primary(f)->SagaUnit:
	var b=_actor.battle
	if b.level.st==b.level.SHOWDOWN and _eligible(f,b.level.menshen):return b.level.menshen
	var best:SagaUnit
	var dist:=INF
	for u:SagaUnit in b.units:
		if not _eligible(f,u):continue
		var delta:=_actor.position.distance_squared_to(u.position)
		if delta<dist:
			dist=delta
			best=u
	return best

func _begin(f,id:String,index:int)->void:
	if serial==index and action==id:return
	var b=_actor.battle
	_bridge=not action.is_empty() and _release_age>=.0 and _recover<.39
	action=id
	serial=index
	_step_from=_shift
	_recover=-1.
	_release_age=-1.
	_progress=.0
	_angle=f.heading
	_blocked=false
	_foe=null
	_latched=false
	_smash=id==HEAVY
	_lock=b.level.fist_at if _smash else _actor.position
	if not _smash:
		var spec:Dictionary=b._scaled_ability(b.ability_def(id),b._hero_rb(_actor),b._hero_db(_actor))
		_radius=float(spec.get("radius",.0))
		_foe=_primary(f)
		if is_instance_valid(_foe):_lock=_foe.position

func _release(f,event:Dictionary)->void:
	_begin(f,event.action,event.serial)
	if event.at!=null:
		_lock=event.at
		_latched=true
	elif is_instance_valid(_foe) and _actor.position.distance_to(_foe.position)<=_radius:
		_lock=_foe.position
		_latched=true
	_progress=1.
	_release_age=.0
	_contacting=true

func _recover_from_pose()->void:
	_return_from=_shift
	_return_rise=_rise
	_recover=.0

func _advance(f,dt:float,alpha:float)->void:
	var b=_actor.battle
	var level=b.level
	var clock:=float(b.effect_clock)
	var sub:float=alpha*f.get_physics_process_delta_time() if dt>.0 else .0
	_contacting=false
	if _last_frame>=.0 and clock-_last_frame>.24:
		# 出画后重返时，从本次技能或预警的实时时钟恢复，不倒放旧收势。
		_shift=Vector2.ZERO
		_rise=.0
		action=""
		impact={}
	_last_frame=clock
	if not _pending.is_empty():
		var event:=_pending
		_pending={}
		if clock-float(event.time)<.16:
			_release(f,event)
			return
	if _actor.key=="jiang_menshen":
		if level.fist_windup>.0 and level.special_kind==HEAVY:
			_begin(f,HEAVY,level.special_index)
			var duration:float=level.WINDUP_HEAVY if "charge_running" in level else 1.6
			_progress=maxf(_progress,clampf(1.-(float(level.fist_windup)-sub)/duration,.0,.974))
			return
		# 长章在脚本内直接结算，无短章的 heavy 信号。只接正常结束的预警。
		if action==HEAVY and _recover<.0 and _release_age<.0 and not ("charge_running" in level) \
				and level.st==level.SHOWDOWN and serial==level.special_index and _progress>.79:
			_release(f,{"action":HEAVY,"serial":serial,"at":level.fist_at})
			return
	elif _actor._cast_t>.0 or (not action.is_empty() and b.is_cast_pending(_actor,-1)):
		var id:String=_armed if _armed_serial==_actor._cast_serial else f.skill_key
		if id in [PUNCH,KICK] and (_armed_serial==_actor._cast_serial or f.pose_serial==_actor._cast_serial):
			_begin(f,id,_actor._cast_serial)
			_progress=maxf(_progress,clampf(1.-(_actor._cast_t-sub)/maxf(.001,_actor._cast_dur),.0,.975))
			return
	if action.is_empty():return
	if _release_age>=.0:
		_release_age+=dt
		if _release_age<(.067 if _smash else .04):return
	if _recover<.0:_recover_from_pose()
	var span:=maxf(.48 if _smash else (.42 if action==KICK else .34),.14+_return_from.length()*.082)
	_recover+=dt/span
	if _recover>=1.:
		action=""
		_shift=Vector2.ZERO
		_rise=.0

# 从逻辑落脚处往返，每次验证身宽、边界和地表连续性，禁止沿墙角抄近路。
func _open(f,base:Vector2,move:Vector2)->bool:
	if move.length_squared()<.000001:return true
	if not _actor.map.body_open(base*PX,(base+move)*PX,"land",_actor.radius):return false
	var count:=maxi(1,ceili(move.length()/.42))
	var y:float=f.stage.region.ground(base)
	for i in range(1,count+1):
		var next:float=f.stage.region.ground(base+move*(float(i)/count))
		if not is_finite(next) or absf(next-y)>.20:return false
		y=next
	return true

func _approach(f,base:Vector2,dt:float)->void:
	if _recover>=.0:
		var back:=smoothstep(.02,.95,_recover)
		_shift=_return_from*(1.-back)
		_rise=_return_rise*(1.-back)+sin(PI*back)*minf(.31,_return_from.length()*.069)
		return
	if _release_age>.0:return
	if _release_age<.0 and not _smash:
		if not _eligible(f,_foe) and _progress<.44:_foe=_primary(f)
		if _eligible(f,_foe):_lock=_foe.position
	_rendered=_lock/PX
	var engage:=_smash or _latched or _eligible(f,_foe)
	if not _smash and engage and is_instance_valid(_foe) and _release_age<=.0:
		var rival=f.stage.people.get(_foe.entity_id)
		if is_instance_valid(rival) and rival.visible and rival._duel and rival._duel.action==HEAVY:
			var rendered:=Vector2(rival.position.x,rival.position.z)
			if rendered.distance_squared_to(_foe.position/PX)<.81:_rendered=rendered
	var gap:=_rendered-base
	var step:=smoothstep(.21 if _smash else .08,.985,_progress)
	var reach:=FLOOR_REACH if _smash else (EXTEND_LEG+CHEST if action==KICK else .92+TORSO)
	var end:=Vector2.ZERO
	if engage and gap.length()>.02:
		var face:=atan2(gap.x,gap.y)
		_angle=rotate_toward(_angle,face,dt*18.)
		var forward:=gap.normalized()
		end=forward*maxf(-.21,gap.length()-reach)
		# 拳头在右肩正下方，头颈和躯干随左脚跨到对手侧面。
		if _smash:end+=Vector2(forward.y,-forward.x)*RIGHT_SHOULDER
		if not _actor.map._segment_open(_actor.position,_lock,"land") or not _open(f,base,end):
			_blocked=true
	# 只允许连续行进。敌人在最后一拍转身、离开或新进入范围，不能闪现追人。
	var dest:=_step_from.lerp(end if not _blocked else Vector2.ZERO,step)
	_shift=_shift.move_toward(dest,dt*(23. if _smash else 27.))
	var stride:=_step_from.distance_to(end)
	_rise=sin(PI*step)*minf(.53 if _smash else .28,stride*.098) if not _blocked else .0
	if engage and not _blocked:
		f.desired=_angle
		f.heading=_angle
		f.body.rotation.y=_angle

func apply(f,dt:float,alpha:float)->void:
	contact=false
	point=Vector3.ZERO
	if not is_instance_valid(_actor) or _actor.hp<=.0 or not is_instance_valid(f.body) or not is_instance_valid(f.body.rig):return
	if not is_instance_valid(_actor.battle.level) or _actor.battle.level.id()!="level7":return
	_advance(f,dt,alpha)
	if action.is_empty() or not _actor.story_outcome.is_empty():return
	_origin=f.position
	var base:=Vector2(_origin.x,_origin.z)
	_approach(f,base,dt)
	if not _open(f,base,_shift):
		_shift=Vector2.ZERO
		_rise=.0
		_blocked=true
	var here:=base+_shift
	var y:float=f.stage.region.ground(here)
	f.position=Vector3(here.x,y+_rise,here.y)
	_placed=true
	var face:=Vector2(sin(f.heading),cos(f.heading))
	var strike:=_rendered
	var engaged:=not _blocked and (_smash or _latched or _eligible(f,_foe))
	if not engaged:strike=here+face*(FLOOR_REACH if _smash else (EXTEND_LEG+CHEST if action==KICK else 1.1))
	var surface:=.0 if _smash else (CHEST if action==KICK else TORSO)
	var hit:=strike-face*surface
	# 以实机拳面最低点对齐路面，给弯指关节留几毫米余量。
	var height:=.005 if _smash else (1.56 if action==KICK else 1.45)
	target=Vector3(hit.x,f.stage.region.ground(strike)+height,hit.y)
	# 普通追击可处在任一迈步相位。留足约四帧让领先脚接住重心，
	# 出拳/抬腿到达发力点之前已完全接管骨骼。
	var enter:=.42 if action==PUNCH else (.39 if action==KICK else .3)
	var weight:=smoothstep(.0,enter,_progress)*(1.-smoothstep(.46,1.,_recover))
	if weight<=.0001 and not _bridge:return
	if is_instance_valid(f._feet):f._feet.active=false
	var rig:Skeleton3D=f.body.rig
	_pose.draw(rig,f.stage.region,action,_progress,_recover,weight,target,_rise)
	if _bridge:_pose.carry(maxf(_progress,_recover))
	_pose.plant()
	# 接招来自上一帧真实姿势。玩家迟几帧按下一招时，不能倒回刚才的伸腿极点。
	if _release_age>=.0 and _recover<.39:_pose.capture(action==KICK)
	point=_pose.endpoint(action)
	planted=_pose.sole()
	contact=_contacting and engaged
	if _contacting:
		impact={"id":action,"serial":serial,"tip":point,"sole":planted,"wrist":f.joint("Hand.R"),
				"dir":Vector3(face.x,0,face.y),"touch":contact,"time":_last_frame}
