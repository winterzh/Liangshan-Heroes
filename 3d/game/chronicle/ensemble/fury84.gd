extends RefCounted
## 只在人物表现层消费三碗不过岗、嗜血暴走的真实倒计时。
## 每帧先还原底片再叠加，不积累转角，不改碰撞位置、寻路或伤害结算。
const Iron=preload("res://chronicle/effects/quenched84.gd")
const Soles=preload("res://chronicle/ensemble/footing77.gd")
const JOINTS:=[
	&"Hips",&"Spine",&"Chest",&"Neck",&"Head",&"Hilt",
	&"Clavicle.L",&"UpperArm.L",&"Forearm.L",&"Clavicle.R",&"UpperArm.R",&"Forearm.R",
	&"Thigh.L",&"Calf.L",&"Foot.L",&"Thigh.R",&"Calf.R",&"Foot.R",
	&"Hand.L",&"Hand.R"
]
const BRACE:=[&"UpperArm.L",&"Forearm.L",&"Hand.L",&"UpperArm.R",&"Forearm.R",&"Hand.R"]
var axes:Iron
var _rig:Skeleton3D
var _duration:=.0
var _indices:=PackedInt32Array()
var _base:Array[Transform3D]=[]
var _legs:Array[Soles.Leg]=[]
var _applied:=false
var _balance:=-1.
var _step:=.0
var _phase:=.0

static func bind(f,prior):
	var u:SagaUnit=f.u
	if u.key not in ["wu_song","li_kui"] or not f.body.rig:return null
	var role:String=f.body.key.get_file().trim_suffix("_field").trim_suffix("_far")
	var axe:=u.key=="li_kui"
	if (axe and role not in ["li_kui","li_kui_jiangzhou"]) or (not axe and role not in ["wu_song","wu_song_mengzhou"]):
		return null
	var kit=new()
	var id:="li_fury" if axe else "wu_wine"
	var ability:Dictionary=f.stage.battle.ability_def(id)
	kit._duration=float(ability.get("effect",{}).get("dur",Defs.ABILITIES[id].effect.dur))
	kit._rig=f.body.rig
	if axe:
		kit.axes=Iron.new()
		if not kit.axes.bind(kit._rig,role=="li_kui_jiangzhou",f.lod):return null
		for name in BRACE:
			var index:int=kit._rig.find_bone(name)
			if index<0:return null
			kit._indices.append(index)
		kit._base.resize(BRACE.size())
	else:
		kit._phase=fposmod(float(u.entity_id)*2.39996,TAU)
		for name in JOINTS:
			var index:int=kit._rig.find_bone(name)
			if index<0:return null
			kit._indices.append(index)
		kit._base.resize(JOINTS.size())
		for suffix in [".L",".R"]:
			var leg:=Soles.Leg.new()
			if not leg.bind(kit._rig,suffix):return null
			kit._legs.append(leg)
		if prior and not prior.axes:
			kit._balance=prior._balance
			kit._step=prior._step
	return kit

func restore()->void:
	if not _applied:return
	_applied=false
	if not is_instance_valid(_rig):return
	for i in _indices.size():_rig.set_bone_pose(_indices[i],_base[i])

func fall()->void:
	restore()
	if axes:
		axes.retrieve()
		axes.cool()

func _heat(u:SagaUnit)->float:
	var attack:=u._temp_atk_add_t>.0 and u.temp_atk_add>.0
	var steal:=u._temp_lifesteal_t>.0 and u.temp_lifesteal>.0
	if attack and u._temp_atk_add_source=="li_fury":return u._temp_atk_add_t
	if steal and u._lifesteal_source=="li_fury":
		return u._temp_lifesteal_t
	# 旧存档可能没有写入状态来源。仅匹配已学的暴走、同时生效且同一时长的加攻和吸血。
	if attack and steal and u._lifesteal_source=="" and u._temp_atk_add_source=="" \
			and is_equal_approx(u._temp_atk_add_t,u._temp_lifesteal_t):
		for slot in u.ability_slots:
			if slot.id=="li_fury" and slot.rank>0:return u._temp_atk_add_t
	return .0

func _brace(f,dt:float)->void:
	if axes.rebound<=.0 and not axes.airborne:return
	var u:SagaUnit=f.u
	# The arm layer is purely additive. A real melee pose owns the wrists
	# before the weapon can touch an opponent.
	if u.hp<=.0 or u._stun_t>.0 or u._lunge>.0 or u._cast_t>.0 or u.dashing() \
			or u.is_captive or u._charge_t>.0 or f.body.clip not in ["Idle","Walk","Run","Rest","AxeOrbit"] \
			or (f._duel and not f._duel.action.is_empty()):
		axes.rebound=.0
		return
	if axes.airborne:
		axes.flight+=dt
	else:
		axes.rebound=maxf(.0,axes.rebound-dt)
	var time:=Iron.CATCH_TIME-axes.rebound
	for i in _indices.size():_base[i]=_rig.get_bone_pose(_indices[i])
	_applied=true
	for hand in 2:
		var side:=1. if hand==0 else -1.
		var j:=hand*3
		if axes.airborne:
			var out:=smoothstep(.0,.135,axes.flight)
			var reach:=.76+.24*cos(axes.flight*7.1+.76*side)
			_turn(j,Vector3(-4.8*reach,1.8*side,7.1*side)*out)
			_turn(j+1,Vector3(-8.5*reach,-4.*side,3.*side)*out)
			_turn(j+2,Vector3(-3.6*reach,5.1*side,1.8*side)*out)
		else:
			# Stagger the elbow and wrist by a few hundredths. The weight of
			# the head first drops the hand, then the elbow damps the bounce.
			var phase:=maxf(.0,time-.019*hand)
			var compression:=smoothstep(.0,.084,phase)*(1.-smoothstep(.084,.198,phase))
			var settle:=compression-.29*smoothstep(.143,.208,phase)*(1.-smoothstep(.208,.298,phase))
			var grip:=smoothstep(.0,.104,phase)*(1.-smoothstep(.104,.247,phase))
			var fading:=1.-smoothstep(.0,.095,phase)
			_turn(j,Vector3(5.6*settle-4.1*fading,2.9*side*settle,side*(7.1*fading-2.3*settle)))
			_turn(j+1,Vector3(8.2*settle-7.*fading,-4.*side*fading,side*(3.*fading+2.*settle)))
			_turn(j+2,Vector3(9.2*grip-2.9*fading,side*(5.*fading-4.1*grip),2.*side*fading))

func apply(f,dt:float,alpha:float)->void:
	var u:SagaUnit=f.u
	if axes:_brace(f,dt)
	var left:=_heat(u) if axes else u._drunk_t
	if left<=.0 or u.hp<=.0 or f.body.clip=="Fall" or u.is_captive:
		_balance=-1.
		if axes and not axes.blades.is_empty():axes.cool()
		return
	var ahead:=alpha*Engine.time_scale/Engine.physics_ticks_per_second
	var age:=maxf(.0,_duration-left+ahead)
	if axes:
		axes.forge(f,age,left-ahead)
		return
	# 真正接触的那段把身体交回刀尖/拳脚校正。收刀、赶路时仍有醉步。
	var clip:String=f.body.clip
	var target:=1.
	var gate:=1.
	match clip:
		"Walk":target=.84
		"Run":target=.67
		"Attack","BasicStrike","Attack2":
			target=.56
			gate=smoothstep(.09,.295,absf(f.body.elapsed/f.body.duration-f._contact_phase()))
		"WineBowl":
			# 练习场可以在上一轮醉态未结束时再次举壶。起手先收回偏重，
			# 在酒壶离腰、靠近嘴唇以前把动作完全交还给原生片段。
			target=.0
			gate=1.-smoothstep(.0,.13,f.body.elapsed) if u._cast_t>.0 else .0
		"Idle","Rest":pass
		_:target=.0
	if u._stun_t>.0 or u._cast_t>.0 or not f.special.is_empty():target=.0
	if _balance<.0:_balance=target
	_balance=move_toward(_balance,target,dt*(9. if target==.0 else 4.2))
	_step=move_toward(_step,1. if clip in ["Walk","Run"] else .0,dt*5.)
	if f._duel and not f._duel.action.is_empty():return
	var gain:=_balance*gate*smoothstep(.16,.93,age)*smoothstep(.01,.82,left-ahead)
	if gain<=.0001:return
	# 步速/攻速每 1.4 秒重掷。将差值包进两端速度为零的包络，重掷时不跳姿。
	var roll:=1.-clampf((u._drunk_reroll-ahead)/1.4,.0,1.)
	var surge:=sin(roll*PI)
	var reach:=surge*surge*(u._drunk_atk-u._drunk_move)
	_sway(age,gain,reach)

func _turn(i:int,degrees:Vector3)->void:
	var j:=_indices[i]
	var axis:=_rig.get_bone_global_pose(j).basis.get_rotation_quaternion()
	var delta:=Quaternion.from_euler(degrees*(PI/180.))
	var q:=_rig.get_bone_pose_rotation(j)
	_rig.set_bone_pose_rotation(j,(q*axis.inverse()*delta*axis).normalized())

func _weight_shift(shift:Vector3)->void:
	# 以正播放的步法为准保留两只脚的轨迹。先解偏髋，再由可见近景的
	# Footing 修正地表坡度，两次都不改变大腿和小腿的长度。
	for leg in _legs:
		leg.start=_rig.get_bone_global_pose(leg.thigh)
		leg.hinge=_rig.get_bone_global_pose(leg.calf)
		leg.ankle=_rig.get_bone_global_pose(leg.foot)
		leg.upper=leg.start.origin.distance_to(leg.hinge.origin)
		leg.lower=leg.hinge.origin.distance_to(leg.ankle.origin)
		leg.normal_local=Vector3.UP
		leg.tilt=Basis.IDENTITY
		leg.stop=leg.ankle.origin
	var pelvis:=_rig.get_bone_global_pose(_indices[0])
	pelvis.origin+=shift
	_rig.set_bone_global_pose(_indices[0],pelvis)
	for leg in _legs:
		leg.start.origin+=shift
		leg.hinge.origin+=shift
		leg.ankle.origin+=shift
		leg.solve(_rig,.0)

func _sway(t:float,gain:float,reach:float)->void:
	for i in _indices.size():_base[i]=_rig.get_bone_pose(_indices[i])
	_applied=true
	# 醉步的拍子有长有短。先移胯，随后胸口侧倾、点头，肘腕迟半拍找平衡。
	# Occasional checks of balance interrupt the regular side-to-side rhythm.
	# Each hero lags the torso with the head and lets one hand hang free.
	var drift:=t*1.37+_phase
	var stagger:=pow(maxf(.0,cos(drift)),8.)
	var check:=pow(maxf(.0,cos(drift-.39)),11.)
	var save:=float(stagger)-.62*float(check)
	var side_weight:=sin(t*.79+_phase)
	var stagger_lean:=save*side_weight
	var beat:=t*2.69+.53*sin(t*1.25)+.24*cos(t*2.13)-.41*save
	var bob:=.5-.5*cos(2.*beat-.67)
	var weight:=sin(beat+.53)+.25*stagger_lean
	var lean:=.82*sin(beat)+.18*sin(4.3*t-.74)+.23*stagger_lean
	var swing:=sin(beat-.48)
	var slack:=sin(beat-.97)
	var dip:=.83*bob+.17*(.5+.5*sin(t*3.83))
	var yaw:=6.3*sin(beat-.88)+2.6*sin(t*1.8)-4.*stagger_lean
	var balance:=gain*(1.-.56*_step)
	_weight_shift(Vector3(.042*weight,-.015-.021*dip-.009*float(stagger),.009*slack+.013*save)*balance)
	var hip_flask:=_rig.get_bone_global_pose(_indices[5])
	_turn(1,Vector3(4.*dip-1.3+1.7*reach,yaw*.49,-10.8*lean)*gain)
	_turn(2,Vector3(5.2*dip-2.1,yaw*.51,-8.*swing)*gain)
	_turn(3,Vector3(1.8*slack+2.1*save,-yaw*.32,3.2*lean-1.6*stagger_lean)*gain)
	_turn(4,Vector3(-3.8*cos(beat-.68)+2.6*reach+4.2*save,-yaw*.43-3.*stagger_lean,5.5*lean-3.9*slack)*gain)
	# Hilt 是胸骨子节点，但收好的酒葫芦应跟着腰带，不能跟头部飞出。
	_rig.set_bone_global_pose(_indices[5],hip_flask)
	for hand in 2:
		var side:=1. if hand==0 else -1.
		var base:=6+3*hand
		var catch:=maxf(.0,side*swing)+maxf(.0,side*stagger_lean)*.5
		_turn(base,Vector3(1.4*slack,-3.5*side*catch,side*(2.1+3.*catch))*gain)
		_turn(base+1,Vector3(-5.4*side*swing-3.3*reach,1.7*lean,
				side*(5.6+8.8*catch)+8.3*lean)*gain)
		_turn(base+2,Vector3(-5.1-6.2*catch-3.8*side*slack,2.5*slack,3.4*slack)*gain)
		var drag:=sin(beat-1.38+.27*side)
		_turn(18+hand,Vector3(3.8*drag-3.1*catch,side*(4.*drag+2.9*save),-3.3*side*slack)*gain)
