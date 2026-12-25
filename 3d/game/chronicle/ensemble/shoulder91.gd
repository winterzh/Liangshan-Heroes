extends "mengzhou_pose79.gd"

## 短章蒋门神的俯身靠。只读取本次预警和实际通过的路段，不能借表演穿过店门。
## 风压扫到两侧也能命中。立足点和肩线始终沿预告方向，不追已经横移的目标。
var effort:=.0
var prepare:=.0
var thrust:=-1.
var brake:=-1.
var _from:=Vector2.ZERO
var _heading:=Vector2.ZERO
var _face:=.0
var _length:=.0
var _played:=.0
var _pushed:=.0
var _serial:=-1
var _clock:=-1.
var _lead:=.0


func _readying(f,level)->void:
	_serial=level.special_index
	_from=level.rush_from/16.
	var reach:Vector2=level.rush_end/16.-_from
	_length=reach.length()
	_heading=reach.normalized() if _length>.001 else (level.fist_at-level.rush_from).normalized()
	_face=f.heading
	_played=.0
	_pushed=.0
	_lead=.0
	prepare=.0
	thrust=-1.
	brake=-1.
	effort=.0


func _tick(f,dt:float,alpha:float)->bool:
	var u:SagaUnit=f.u
	var level=u.battle.level
	var now:=float(u.battle.effect_clock)
	var wind:bool=level.special_kind=="rush" and level.fist_windup>.0
	var run:bool=level.charge_running
	var resume:=_clock<.0 or now-_clock>.226 or now<_clock
	_clock=now
	if not wind and not run and (resume or effort<=.0001):
		effort=.0
		return false
	if wind or run:
		if _serial!=level.special_index or resume:
			_readying(f,level)
			if run:effort=1.
			if run and level.menshen.position.distance_to(level.rush_from)>24.:
				thrust=maxf(.0,level.menshen.position.distance_to(level.rush_from)/SagaUnit.CHARGE_SPEED)
				_played=_from.distance_to(Vector2(f.position.x,f.position.z))
		effort=move_toward(effort,1.,7.1*dt)
		var tail:=maxf(.0,float(level.fist_windup)-alpha*f.get_physics_process_delta_time()) if dt>.0 else float(level.fist_windup)
		prepare=maxf(prepare,clampf(1.-tail/float(level.WINDUP_RUSH),.0,1.))
		# 起手时只有髋关节先行。肩靠的冲程从真实放行的第一个战斗步开始。
		if run:thrust=maxf(.0,thrust+dt)
		brake=-1.
	elif level.special_kind=="rush" and _serial==level.special_index:
		if thrust>=.0:thrust+=dt
		brake=maxf(.0,brake+dt)
		effort=1.-smoothstep(.103,.351,brake)
	else:
		effort=.0
	if effort<=.0001:return false
	if not _heading.is_zero_approx() and brake<.064:
		_face=rotate_toward(_face,atan2(_heading.x,_heading.y),dt*9.42)
		f.desired=_face
		f.heading=_face
		f.body.rotation.y=_face
		f._turn_velocity=.0
	_lead=smoothstep(.84,1.,prepare)*minf(.244,_length*.157)
	if thrust<.0:
		_played=_lead
		return _lead>.0001
	# 贴墙短冲只有一两个物理步。让鞋尖从蓄势接到蹬地，身体再追上真实停点。
	# 长路段仍跟随物理插值。非本招的击退、转身、追击一律交还角色本身。
	var raw:Vector2=Vector2(f.position.x,f.position.z)-_from
	var actual:Vector2=u.position/16.-_from
	var now_at:=actual.dot(_heading)
	var rendered:=raw.dot(_heading)
	if brake>.165 or absf(actual.cross(_heading))>.09 or now_at<-.004:return false
	if brake<.0:_pushed=maxf(_pushed,now_at)
	var speed:=lerpf(9.8,38.,smoothstep(1.94,3.253,_length))
	var towards:=minf(now_at,maxf(rendered+.477,_lead))
	if brake>=.0:towards=rendered
	_played=move_toward(_played,towards,dt*speed)
	return absf(_played-rendered)>.0001


func apply(f,dt:float,alpha:float)->bool:
	var rebase:=_tick(f,dt,alpha)
	if effort<=.0001:return false
	var placed:=false
	if rebase:
		var next:=_from+_heading*_played
		var at:=Vector2(f.position.x,f.position.z)
		if f.u.map.body_open(at*16.,next*16.,"land",f.u.radius):
			f.position=Vector3(next.x,f.stage.region.ground(next),next.y)
			placed=true
	_use(f.body.rig)
	_ground=f.stage.region
	if is_instance_valid(f._feet):f._feet.active=false
	_mix=effort
	_air=.0
	_stride=.0
	var load:=smoothstep(.013,.72,prepare)
	var push:=smoothstep(.798,1.,prepare)
	var stop:=smoothstep(.021,.197,brake)
	var drop:=sin(PI*smoothstep(.035,.24,brake))
	var release:=1.-stop
	var launch:=push*release
	var flex:=load*(1.-.704*stop)
	var back:=smoothstep(.036,.44,prepare)*(1.-smoothstep(.596,.924,prepare))
	var fly:=sin(PI*clampf(maxf(.0,thrust)/.139,.0,1.))
	var pace:=(maxf(.0,thrust)-.032)*20.14
	var stride:=sin(pace)*smoothstep(.084,.167,thrust)*release
	# 右肩送出时，肘先下沉保护肋骨。左肘由外向内收，前臂托住下颌。
	var hips:=Vector3(.041*back-.047*launch,.851-.147*flex-.06*drop+.054*fly,
			-.086*back+.091*launch+.057*drop)
	_trunk(hips,.08+.217*flex+.168*launch+.046*stride,
			.094+.184*flex+.405*launch+.276*drop,.034*flex+.076*launch,
			.16*flex+.155*launch-.196*stop)
	var brace:=Vector3(-.237-.079*back+.103*launch,1.313-.169*flex-.137*launch-.127*drop,
			.33+.103*flex+.211*launch+.164*drop)
	_hand("R",brace,Vector3(-.535,-.92,-.197),.46+launch*.54)
	var guard:=Vector3(.217+.157*back-.176*launch+.185*drop,
			1.371-.129*flex-.207*launch-.221*drop,.374-.166*back+.157*launch+.176*drop)
	_hand("L",guard,Vector3(.736,-.81,-.313),.22+push*.37)
	for side:String in ["R","L"]:
		var lead:=side=="R"
		var sign_x:=-1. if lead else 1.
		var step:=maxf(.0,-stride*sign_x)
		var lift:=(.115 if lead else .196)*fly+.071*step
		var z:=-sign_x*(.149+.148*flex-.097*fly-.326*step)+.16*sign_x*stop
		# 蓄势后脚蹬地时脚尖留在原地。其后脚背伸直、抬膝换步。
		z-=_lead*(1.-fly)*release*(1.-smoothstep(.0,.043,thrust))
		var x:=sign_x*(.181+.063*flex-.014*launch)
		var roll:=(.154 if lead else .596)*fly+(.0 if lead else .222*launch)
		var angle:=sign_x*(.118+.267*flex-.218*launch)
		_leg(side,_plant(x,z)+Y*(lift+.044*fly),Vector3(.48*sign_x,.0,1.),roll,angle)
		var cloth:="Skirt."+side
		_bend_joint(cloth,Basis(Z,sign_x*(.201*flex+.063*fly))*Basis(X,-.14*flex-.341*step)*_rest(cloth).basis)
	_bend_joint("RobeFront",Basis(X,-.34*flex-.237*fly)*Basis(Z,-.165*launch)*_rest("RobeFront").basis)
	plant()
	return placed
