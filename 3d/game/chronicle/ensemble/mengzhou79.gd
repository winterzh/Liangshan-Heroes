extends RefCounted

## 孟州醉拳。只改表演节点上的步法和骨骼，所有命中、打断、范围与存档归战役。
## 原有两招都是以自身为圆心的范围技。跨步向圈内可见的主敌接触，允许空挥。
const Pose := preload("res://chronicle/ensemble/mengzhou_pose79.gd")
const Step := preload("res://chronicle/ensemble/step90.gd")
const Sip := preload("res://chronicle/ensemble/drink94.gd")
const Drive := preload("res://chronicle/ensemble/shoulder91.gd")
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
var step:Step
var drive:Drive
var sip:Sip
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
var _received:={}
var _falter_t:=-1.
# 绝招只有一次战斗结算。下压是同一招的后半段，不能拦住下一条指令。
var _double:=false
var _after_age:=-1.
var _after_step:={}

# 当前镜头和实际拳脚关节，供快活林专用分镜与实机验收读取。
var action:=""
var serial:=-1
var contact:=false
var point:=Vector3.ZERO
var target:=Vector3.ZERO
var planted:=Vector3.ZERO
var impact:={}
# 实拍轨迹只记本招靴尖，按世界距离采样，帧率变化不改变拖尾长度。
var toe_path:=PackedVector3Array()

static func install(f):
	var actor:SagaUnit=f.u
	if not is_instance_valid(actor) or actor.key not in ["wu_song","jiang_menshen"]:return null
	if not is_instance_valid(actor.battle) or not is_instance_valid(actor.battle.level) or actor.battle.level.id()!="level7":return null
	var role:=new()
	role._model=weakref(f)
	role._actor=actor
	if actor.key=="wu_song":
		role.step=Step.new()
		role.sip=Sip.new()
	elif "charge_running" in actor.battle.level:role.drive=Drive.new()
	actor.battle.play_effect.connect(role._notice)
	return role

func _notice(key:String,at:Vector2,data:Dictionary)->void:
	if data.get("caster")!=_actor:
		if is_instance_valid(_actor) and key in ["heavy","duel_hit"]:
			var level=_actor.battle.level
			# heavy 在命中判定前发出，不能让已经躲开的武松也跟着踉跄。
			if is_instance_valid(level) and ((key=="duel_hit" and _actor==level.menshen) or
					(key=="heavy" and _actor==level.wu)):
				_received={"id":data.get("id",key),"at":at,"time":_actor.battle.effect_clock,
					"hp":_actor.hp,"counter":bool(data.get("counter",false))}
				_falter_t=-1.
		return
	var id:=String(data.get("id",""))
	if step and key=="footwork":
		step.landed(at,data.target,_actor._cast_serial)
		var model=_model.get_ref()
		if is_instance_valid(model):model.rush(at,Step.SLIDE)
		return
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
			_pending={"action":id,"serial":index,"at":data.target if key=="duel_hit" else null,
					"linked":bool(data.get("signature",false)),"time":_actor.battle.effect_clock}

func restore()->void:
	if sip:sip.restore()
	if drive:drive.restore()
	if step:step.restore()
	_pose.restore()
	if _placed:
		var f=_model.get_ref()
		if is_instance_valid(f):f.position=_origin
		_placed=false

func _eligible(f,u:SagaUnit)->bool:
	if not is_instance_valid(u) or u.faction==_actor.faction or u.hp<=.0 or u.garrisoned:return false
	if u.is_resource or u.is_building or u.is_captive or not u.story_outcome.is_empty():return false
	if _actor.position.distance_squared_to(u.position)>_radius*_radius:return false
	return f.stage.in_sight(u,true) and _actor.map.strike_open(_actor.position,u.position,_actor.radius)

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
	if id==PUNCH and _after_age>=.0 and _after_age<.139 and not _after_step.is_empty():
		_after_step["link"]=true
	action=id
	serial=index
	toe_path=PackedVector3Array()
	_step_from=_shift
	_recover=-1.
	_release_age=-1.
	_progress=.0
	_angle=f.heading
	_blocked=false
	_foe=null
	_latched=false
	_smash=id==HEAVY
	_double=false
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
	elif _eligible(f,_foe):
		_lock=_foe.position
		_latched=true
	_double=event.action==KICK and event.get("linked",false)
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
	if _after_age>=.0:
		_after_age+=dt
		if _after_age>.394 or clock-_last_frame>.24:
			_after_step={}
			_after_age=-1.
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
			var duration:float=level.WINDUP_HEAVY if "charge_running" in level else 1.6 / Defs.CIRCLE_SPEED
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
			# 单位在自己的物理步里扣完前摇，下一个 battle 步才发命中信号。
			# 把最后一拍也留给出拳，不能让靴尖在离胸口几毫米处等两帧。
			var interval:=maxf(.001,f.get_physics_process_delta_time())
			var due:=ceilf(_actor._cast_t/interval)+1.
			var total:=ceilf(_actor._cast_dur/interval)+1.
			var shown:=1.-(due-sub/interval)/total
			_progress=maxf(_progress,clampf(shown,.0,.996))
			return
	if action.is_empty():return
	if _release_age>=.0:
		_release_age+=dt
		if _release_age<(.158 if _double else .067 if _smash else .04):return
	if _recover<.0:_recover_from_pose()
	var span:=maxf(.48 if _smash else (.42 if action==KICK else .34),.166+_return_from.length()*.111)
	_recover+=dt/span
	if _recover>=1.:
		action=""
		_shift=Vector2.ZERO
		_rise=.0

# 从逻辑落脚处往返，每次验证身宽、边界和地表连续性，禁止沿墙角抄近路。
# 收腿、再出拳、后撤共用相同的外角。按路径长度取样，折点两侧用一小段
# 二次曲线转肩，检查弦线余量以后才混合，避免直接从檐柱另一边弹回原位。
func _glide(base:Vector2,begin:Vector2,to:Vector2,t:float)->Vector2:
	var pivot:Vector2=_actor.map.strike_pivot((base+begin)*PX,(base+to)*PX,_actor.radius)
	if not pivot.is_finite():return begin
	var via:=pivot/PX-base
	var inbound:=begin.distance_to(via)
	var outbound:=via.distance_to(to)
	if minf(inbound,outbound)<.0001:return begin.lerp(to,t)
	var span:=minf(.28,.9*minf(inbound,outbound))
	var s:=(inbound+outbound)*t-inbound
	if s<=-span:return via.move_toward(begin,-s)
	if s>=span:return via.move_toward(to,s)
	var a:=via.move_toward(begin,span)
	var b:=via.move_toward(to,span)
	if not _actor.map.body_open((base+a)*PX,(base+b)*PX,"land",_actor.radius):
		return via.move_toward(begin if s<.0 else to,absf(s))
	var u:=.5+.5*s/span
	return a.lerp(via,u).lerp(via.lerp(b,u),u)

func _open(f,base:Vector2,move:Vector2)->bool:
	if move.length_squared()<.000001:return true
	var pivot:Vector2=_actor.map.strike_pivot(base*PX,(base+move)*PX,_actor.radius)
	if not pivot.is_finite():return false
	var via:=pivot/PX
	return _level(f,base,via-base) and _level(f,via,base+move-via)

func _level(f,base:Vector2,move:Vector2)->bool:
	if move.length_squared()<.000001:return true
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
		_shift=_glide(base,_return_from,Vector2.ZERO,back)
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
	var step:=smoothstep(.21 if _smash else .08,.985 if _smash else .925,_progress)
	var reach:=FLOOR_REACH if _smash else (EXTEND_LEG+CHEST if action==KICK else .92+TORSO)
	var end:=Vector2.ZERO
	if engage and gap.length()>.02:
		var face:=atan2(gap.x,gap.y)
		_angle=rotate_toward(_angle,face,dt*18.)
		var forward:=gap.normalized()
		end=forward*maxf(-.21,gap.length()-reach)
		# 拳头在右肩正下方，头颈和躯干随左脚跨到对手侧面。
		if _smash:end+=Vector2(forward.y,-forward.x)*RIGHT_SHOULDER
		_blocked=not _actor.map.strike_open(_actor.position,_lock,_actor.radius) or not _open(f,base,end)
	# 只允许连续行进。敌人在最后一拍转身、离开或新进入范围，不能闪现追人。
	var dest:=_glide(base,_step_from,end if not _blocked else Vector2.ZERO,step)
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
	if not _actor.story_outcome.is_empty():return
	if not _received.is_empty():
		var elapsed:=_last_frame-float(_received.time)
		if elapsed>.51 or elapsed<-.0001 or not action.is_empty():
			_received={}
		elif _falter_t<.0:
			if _actor.hp<float(_received.hp) or (_received.id!=HEAVY and _actor._stun_t>0.):
				_falter_t=.0
			else:
				_received={}
		else:
			_falter_t+=dt
			var axis:Vector2=_actor.position.direction_to(_received.at)
			_pose.recoil(f.body.rig,String(_received.id),Vector3(axis.x,0.,axis.y),_falter_t,bool(_received.counter))
	if step:step.apply(f,dt,alpha)
	if sip:
		if action.is_empty() and _received.is_empty() and step.effort<=.0001:sip.apply(f,dt,alpha)
		else:sip.end()
	if action.is_empty():
		if drive:
			_origin=f.position
			_placed=drive.apply(f,dt,alpha)
		return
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
	# 跑动切入的第零帧也要重新贴地，避免双脚求解器都把这一拍交给对方。
	if is_instance_valid(f._feet):f._feet.active=false
	var rig:Skeleton3D=f.body.rig
	_pose.draw(rig,f.stage.region,action,_progress,_recover,weight,target,_rise,_double)
	if _bridge:_pose.carry(maxf(_progress,_recover))
	if _after_age>.0 and not _after_step.is_empty() and not _contacting:
		# 只接管这一条腿。若已接迎面直拳，躯干和双手照常起手。
		_pose.finish_kick(_after_step.high,_after_step.goal,_after_age,_after_step.get("link",false))
		if not _after_step.has("tip") and _after_age<.234:
			var toe:=_pose.endpoint(KICK)
			var path:PackedVector3Array=_after_step.path
			var stride:=toe.distance_to(path[-1])
			var contact_low:=_after_age>=.147 and toe.distance_to(_after_step.goal)<.154
			# 压腿的青弧从上一踢真实接触点起笔，收腿不倒画。
			if stride<=.716 and (stride>.041 or contact_low):
				path.append(toe)
				_after_step.path=path
			if contact_low:
				_after_step["tip"]=toe
				_after_step["time"]=_after_age
	_pose.plant()
	# 接招来自上一帧真实姿势。玩家迟几帧按下一招时，不能倒回刚才的伸腿极点。
	if _release_age>=.0 and _recover<.39:_pose.capture(action==KICK)
	point=_pose.endpoint(action)
	planted=_pose.sole()
	if action==KICK and _progress>.26 and (_release_age<.0 or _contacting):
		_trace_boot()
	contact=_contacting and engaged
	if _contacting:
		impact={"id":action,"serial":serial,"tip":point,"sole":planted,"wrist":f.joint("Hand.R"),"path":toe_path,
				"dir":Vector3(face.x,0,face.y),"touch":contact,"time":_last_frame}
		if _double and contact:
			_after_age=.0
			_after_step={"high":point,"path":PackedVector3Array([point]),"goal":point-Vector3.UP*.547-Vector3(face.x,.0,face.y)*.021}
			impact["second"]=_after_step


func _trace_boot()->void:
	var n:=toe_path.size()
	if n>0:
		var span:=toe_path[n-1].distance_to(point)
		if span>1.32:toe_path.clear()
		elif not _contacting and span<.072:return
	toe_path.append(point)
	var length:=.0
	for i in range(toe_path.size()-2,-1,-1):
		var ds:=toe_path[i].distance_to(toe_path[i+1])
		if length+ds>1.31 and ds>.00001:
			toe_path[i]=toe_path[i+1].lerp(toe_path[i],(1.31-length)/ds)
			if i>0:toe_path=toe_path.slice(i)
			break
		length+=ds
