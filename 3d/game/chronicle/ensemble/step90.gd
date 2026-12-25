extends "mengzhou_pose79.gd"

## 玉环步。预备时不猜测落点，先合肘沉胯，再按关卡实际放行的方向蹬开。
## 只给快活林的武松使用。逻辑坐标、结算和打断全部留在原战役里。
const KEY:="mengzhou_step"
const SLIDE:=.226
var load_phase:=.0
var age:=-1.
var effort:=.0
var _end:=Vector2.ZERO
var _launch:=Vector2.ZERO
var _brake:=.0
var _front:=.0
var _index:=-1
var _last_clock:=-1.


func landed(at:Vector2,to:Vector2,index:int)->void:
	_launch=at
	_end=to
	_index=index
	load_phase=1.
	effort=1.
	age=.0
	_brake=.0
	_front=.0


func course(f,walking:Vector2)->Vector2:
	# 实际脚步沿本次放行的线段。将随后发出的指令按原本的插值位置接上，
	# 避免追上未插值的逻辑点后在落脚处空等一拍。
	var t:float=1.-f.rush_left/SLIDE
	var p:float=smoothstep(.0,1.,t)+2.26*t*t*(1.-t)*(1.-t)
	var aim:=_end if t<.19 else walking
	if _end.distance_squared_to(aim)<.0001 or f.u.map.body_open(_launch,aim,"land",f.u.radius):
		return _launch.lerp(aim,p)
	var corner:=_launch.lerp(_end,smoothstep(.0,.82,t))
	if f.u.map.body_open(corner,aim,"land",f.u.radius):
		return corner.lerp(aim,smoothstep(.47,1.,t))
	var via:Vector2=f.u.map.strike_pivot(_end,aim,f.u.radius)
	if t<.82 or not via.is_finite():return corner
	if t<.91:return _end.lerp(via,smoothstep(.82,.91,t))
	return via.lerp(aim,smoothstep(.91,1.,t))


func _clock(f,dt:float,alpha:float)->void:
	var u:SagaUnit=f.u
	var now:=float(u.battle.effect_clock)
	if _last_clock>=.0 and now-_last_clock>.24 and f.rush_left<=.0:
		effort=.0
		age=-1.
	_last_clock=now
	var preparing:bool=f.skill_key==KEY and f.pose_serial==u._cast_serial and not f.released and (
			u._cast_t>.0 or u.battle.is_cast_pending(u,-1))
	if preparing:
		var interval:=maxf(.001,f.get_physics_process_delta_time())
		var t:=1.-(ceilf(u._cast_t/interval)+1.-(alpha if dt>.0 else .0))/(ceilf(u._cast_dur/interval)+1.)
		if _index!=u._cast_serial:
			load_phase=.0
			_brake=.0
			_front=.0
			_index=u._cast_serial
			age=-1.
		load_phase=maxf(load_phase,clampf(t,.0,1.))
		effort=smoothstep(.0,.49,load_phase)
	elif age>=.0:
		# 进度跟随真实位移。排队的新命令可以立即开始自己的前摇。
		age=SLIDE-f.rush_left if f.rush_left>.0 else maxf(SLIDE,age+dt)
		_brake=smoothstep(.88*SLIDE,SLIDE+.146,age)
		effort=1.-smoothstep(SLIDE+.014,SLIDE+.21,age)
		if effort<.0001:age=-1.
	elif effort>.0:
		# 原地无路、长章仅加速，或在前摇中按 S/H，不虚构一次滑移。
		effort=maxf(.0,effort-7.7*dt)


func apply(f,dt:float,alpha:float)->void:
	_clock(f,dt,alpha)
	if effort<=.0001:return
	_use(f.body.rig)
	_ground=f.stage.region
	if is_instance_valid(f._feet):f._feet.active=false
	_mix=effort
	_air=.0
	_stride=.0
	var c:=smoothstep(.04,.88,load_phase)
	var t:=clampf(age/SLIDE,.0,1.)
	var damp:=1.-_brake
	var diagonal:=_end-_launch if age>=.0 else Vector2.ZERO
	var axis:=_rig.global_basis.inverse()*Vector3(diagonal.x,.0,diagonal.y)
	axis=axis.normalized()*smoothstep(.0,32.,diagonal.length())
	var drive:=sin(PI*t)
	var wind:=maxf(.0,sin(load_phase*PI))
	var pivot:=.23*wind-.29*c*damp
	var recoil:=smoothstep(.33,.93,t)*damp
	# 蓄力的上体稍迟于髋。发力时先送肩，支撑腿最后接住重心。
	var hips:=Vector3(-.039*wind+.042*c*damp,.86-.139*c*damp+.123*drive,.012+.039*c*damp)
	hips+=axis*(.069*drive-.048*recoil)
	_trunk(hips,pivot+.45*axis.x*drive,.142+.187*c*damp-.058*drive,
			.071*wind-.266*axis.x*drive+.12*axis.x*recoil,-.151*wind-.218*axis.x*drive)
	if _front==.0 and age>=.0:
		_front=1. if (axis.x if absf(axis.x)>.39 else axis.z)>=.0 else -1.
	for sign_x:float in [-1.,1.]:
		var side:="L" if sign_x>.0 else "R"
		var front:=sign_x==_front
		var carry:=sin(PI*smoothstep(.0,.85,t)) if front else sin(PI*smoothstep(.14,1.,t))
		var reach:=(.134 if front else -.138)*drive
		var x:=sign_x*(.182+.056*c*damp)+axis.x*reach
		var z:=sign_x*(.16-.061*c*damp)+axis.z*reach-.112*carry
		var ankle:=_plant(x,z)+Y*((.14 if front else .164)*carry+.061*drive)
		var yaw:=sign_x*(.18+.255*c*damp)+.114*axis.x*drive
		_leg(side,ankle,Vector3(sign_x*(.39+.226*c),.0,1.),(.09 if front else .47)*carry,yaw)
		# 手腕不走穿胸的直线。上臂外开，肘比拳头晚半拍收回。
		var guard:=.5+.5*sign_x
		var sweep:=sin(PI*smoothstep(.025,1.,t))
		var hand:=Vector3(sign_x*(.174+.099*wind+.057*c*damp),1.26+.105*guard,.292+.083*guard)
		hand.y-=.143*c*damp-.083*wind
		hand.z+=sign_x*.065*c*damp
		hand+=Vector3(sign_x*(.263 if front else .119),.073 if front else .162,-.097 if front else .128)*sweep
		_hand(side,hand,Vector3(sign_x*(.57+.19*sweep),-1.,-.12-.239*recoil))
		var skirt:="Skirt."+side
		_bend_joint(skirt,Basis(Z,sign_x*(.183*c*damp+.134*drive))*Basis(X,-.291*c*damp-.325*carry)*_rest(skirt).basis)
	_bend_joint("RobeFront",Basis(X,-.174*c*damp-.19*drive)*Basis(Z,.179*axis.x*drive)*_rest("RobeFront").basis)
	plant()
