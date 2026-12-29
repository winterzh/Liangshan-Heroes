extends Node3D
## One skinned person. Render positions lag the deterministic tick by at most one interval.
const Actor=preload("res://scripts/actor.gd")
const Cast=preload("res://chronicle/ensemble/cast.gd")
const Casting=preload("res://chronicle/ensemble/casting78.gd")
var u:SagaUnit
var stage
var body:Actor
var _casting:Casting
var _handoff:Casting.Handoff
const Cut=preload("res://chronicle/ensemble/cut79.gd")
var _cut:Cut
var mounted_strike
var unseat:RefCounted
const Boxing=preload("res://chronicle/ensemble/boxing79.gd")
var _boxing:Boxing
const Pike=preload("res://chronicle/ensemble/pike79.gd")
const Mengzhou=preload("res://chronicle/ensemble/mengzhou79.gd")
var _duel:Mengzhou
const Stampede:=preload("res://chronicle/effects/stampede94.gd")
const Brace:=preload("res://chronicle/ensemble/brace94.gd")
var _slide:Stampede.Slide
var _brace:Brace
const Fury=preload("res://chronicle/ensemble/fury84.gd")
var _fury:Fury
var _pike:Pike
var _contact_shown:=false
var _approach_seen:=false
var _recovery_lag:=.0
var _impact_release:Actor.BladeReturn
const Response=preload("res://chronicle/ensemble/strike_response.gd")
var response:Response
var _contact_stop:=.0
const Soles=preload("res://chronicle/ensemble/footing77.gd")
var _feet:Soles
var _bow_draw:=false
var _skip_feet:=false
var previous:=Vector2.ZERO
var newest:=Vector2.ZERO
var speed:=.0
var _stride_last:=Vector2.ZERO
var _stride_prev:=Vector2.ZERO
var _stride_order:=-1
var _stride_target:=-1
var _queue_order:=-1
var _queue_delta:=Vector2.ZERO
var _queue_point:=Vector2.ZERO
var _queue_count:=0
var pursuing:=.0
var _half_step:=false
var _was_pursuing:=false
var _regroup_left:=.0
var _planted_left:=.0
var _mount_offset:=Vector3.ZERO
var _mount_mark:=-1
var eased_stop:=false
var covered_swing:=false
var _resume_march:=false
var heading:=.0
var _turn_velocity:=.0
var _view_order:=-1
var _preview_heading:=false
var _brake_left:=.0
var _brake_dir:=Vector2.ZERO
var _resume_left:=.0
var desired:=.0
var hurt:=.0
var hp:=.0
var cast_clock:=.0
var last_swing:=.0
var last_cast:=0
const FORMS:={
	"lu_zhishen_q":"Earthstrike", "lu_zhishen_w":"ZenCharge", "lu_zhishen_r":"MountainSlam",
	"lin_thrust":"SpearRush", "lin_sweep":"SpearGuard", "lin_chrono":"Challenge",
	"lin_counter":"SpearCounter", "lin_finish":"SpearFinish",
	"mengzhou_punch":"Attack", "mengzhou_step":"Run", "mengzhou_kick":"Attack"
}
const CONTACT:=10./30.
const ShotClock=preload("res://chronicle/ensemble/shot_clock.gd")
var special:=""
var _quick_shot:=false
var pose_time:=.0
var pose_rate:=1.
var pose_span:=.0
var pose_serial:=-1
var released:=false
var _cast_hold:=.0
var cast_face:=.0
var need_strike:=false
var skill_key:=""
var farshot_target:SagaUnit
var draw_pause:=.0
var rush_start:=Vector2.ZERO
var rush_left:=.0
var rush_length:=.0
var phase:=.0
var rest_time:=.0
var rest_phase:=.0
var elapsed:=.0
var delay:=.0
var fallen:=-1.
var _fall_start:=.0
var _fall_twist:=.0
var label:=""
var skin:=""
var _bound_key:=""
var _bound_skin:=""
var _reflect_parts:Array[MeshInstance3D]=[]
var _reflection:=true
var _coast_at:=Vector2.INF
var _shore_distance:=.0
var lod:=-1
var pulse:=false
# Presentation follows real attack starts. A flinch, a direction change,
# an equipment proc and a new LOD must never advance the sequence.
var alternate155:=false
var _next_stroke155:=false
const Appearance=preload("res://chronicle/scenarios/appearance.gd")
var _costume:=""
var aboard:=false
var previous_clip:=""
var mounted:=false
var riding_time:=0.
var vessel:Node3D

func setup(actor:SagaUnit,host) -> void:
	u=actor
	_view_order=u._order_serial
	stage=host
	_duel=Mengzhou.install(self)
	name="Actor_"+str(u.entity_id)+"_"+u.key
	previous=u.position
	newest=previous
	aboard=u.movement_profile=="water"
	mounted=u.is_cavalry
	phase=fposmod(u.entity_id*.73205,1.)
	rest_phase=phase
	hp=u.hp
	heading=(PI if u.faction else 0.)+lerpf(-.65,.65,phase)
	if mounted:
		var axis:=u.resting_mount_axis()
		heading=atan2(axis.x,axis.y)
	if u.art_variant.contains("escort") or u.art_variant=="lin_chong_prisoner":heading=-1.48
	desired=heading
	position=stage.region.world(newest,aboard)
	if u._cast_t>0.:
		for pc in stage.battle._pending_casts:
			if pc.caster==u and pc.serial==u._cast_serial:
				prepare({"id":u.ability_slots[pc.slot].id,"target":pc.lp,"duration":u._cast_dur,"target_unit":pc.get("tgt")})
				pose_time=(u._cast_dur-u._cast_t)*pose_rate
				heading=desired
				break
	elif not aboard:
		# A save contains the live strike and path but no presentation clock.
		# Start facing the saved action instead of replaying a spawn rotation.
		var facing:=Vector2.ZERO
		if u._charge_t>.0 or u.dashing():
			facing=u._charge_dir
		elif u._lunge>.0:
			facing=u._lunge_dir
			last_swing=u._lunge
			_next_stroke155=u.is_hero and not u.is_ranged and is_instance_valid(u._pending_target)
		elif u._state==SagaUnit.ST_CHASE and is_instance_valid(u._target):
			facing=u._target.position-newest
		elif u._move_blend>.4 and u._stun_t<=.0 and u._path_i>=0 and u._path_i<u._path.size():
			facing=u._path[u._path_i]-newest
			if u._state in [SagaUnit.ST_MOVE,SagaUnit.ST_AMOVE,SagaUnit.ST_FOLLOW] and facing.length_squared()>1.:
				speed=minf(185.,u.current_move_speed())
				if u._group_cap>.0:speed=minf(speed,u._group_cap)
		elif u.encounter and stage.has_method("deployment_direction"):
			facing=stage.deployment_direction(u)
		if facing.length_squared()>.01:
			heading=atan2(facing.x,facing.y)
			desired=heading
	hide()

func _notification(what:int)->void:
	# The engine fraction can wrap while this subtree is paused. Keep the
	# first resumed frame from jumping to a different substep of the same move.
	if what==NOTIFICATION_UNPAUSED and visible and not aboard:
		_resume_left=.11
	# 化兽会从场景层直接隐藏并移除人形，不再进入这个人的 step。
	elif what==NOTIFICATION_VISIBILITY_CHANGED and not visible and (_casting or _handoff):
		_clear_hands()

func _form(id:String)->String:
	return Actor.DEFENSE_FORMS.get(id,FORMS.get(id,"Cast"))

func prepare(payload:Dictionary)->void:
	if fallen>=.0:return
	_preview_heading=false
	_brake_left=.0
	var dir:Vector2=payload.target-u.position
	if dir.length_squared()<.05 and is_instance_valid(u._target):dir=u._target.position-u.position
	if dir.length_squared()>.05:desired=atan2(dir.x,dir.y)
	cast_face=float(payload.duration)+.27
	pose_serial=u._cast_serial
	last_cast=pose_serial
	cast_clock=.0
	skill_key=str(payload.id)
	special=_form(skill_key)
	_quick_shot=special=="ArrowRain" or special=="PinShot"
	farshot_target=payload.get("target_unit") if special=="FarShot" else null
	if special in ["AxeCharge","WildRush"]:draw_pause=.0
	pose_time=.0
	var contact:=CONTACT if special!="Cast" else Casting.CONTACT
	pose_rate=clampf(contact/maxf(.035,float(payload.duration)),.3,2.6)
	pose_span=1.1 if special!="Cast" else maxf(.68,float(payload.duration)+.27)
	released=false
	_cast_hold=.0
	need_strike=skill_key!="mengzhou_step"
	elapsed=.0
	delay=.0

func impact(id:String)->void:
	if pose_serial!=u._cast_serial:return
	if special!=_form(id):return
	# 通用手势在实际结算前停在离手姿势。只从手势时钟扣除等候时间，
	# 让收势从此刻继续，保留原生 Cast 片段、打断条件和混合进度。
	if special=="Cast" and not released:_cast_hold=maxf(.0,pose_time-Casting.CONTACT)
	released=true
	if id=="mengzhou_step":
		# 腿脚完整交给玉环步。底层从护手待机过渡至下一条真实的行走或攻击。
		special=""
		cast_face=.0
		return
	if special!="Cast":
		# The drawn arrow already flew during the closing part of the aim.
		# Continue the recovery instead of snapping the hands back to full draw.
		pose_time=CONTACT+ShotClock.RECOVERY if special=="FarShot" else CONTACT
		if _quick_shot:pose_time=CONTACT+ShotClock.QUICK_RECOVERY
		pose_rate=1.
		var correction:=.057 if special=="FarShot" or _quick_shot else .018
		if body and body.clip==special and absf(body.elapsed-pose_time)>correction:
			if _casting:_casting.restore()
			body.seek(pose_time)
		if special=="SpearGuard":pose_span=maxf(.9,u._lin_guard_t+CONTACT)
		elif special in ["AxeCharge","WildRush"]:
			draw_pause=maxf(.01,u._charge_t)
			pose_rate=(7./30.)/draw_pause
			pose_span=17./30.+.01
			cast_face=draw_pause+u._charge_dash
		else:pose_span=float(body.clip_lengths.get(special,.82)) if body else .82

func counter(id:String,aim:Vector2)->void:
	if fallen>=0. or u._cast_t>0.:return
	prepare({"id":id,"duration":.16,"target":aim})
	pose_time=.135
	pose_span=.8
	pose_rate=1.55
	released=true

func shoved(slide:Stampede.Slide)->void:
	if slide.victim!=u:return
	_slide=slide
	rush_left=.0
	_brake_left=.0
	_resume_left=.0
	_planted_left=.0
	_preview_heading=false

func rush(from:Vector2,seconds:float)->void:
	_slide=null
	_preview_heading=false
	_brake_left=.0
	rush_start=from
	rush_left=seconds
	rush_length=seconds

func joint(key:String)->Vector3:
	if not body or not body.rig:return global_position+Vector3.UP
	var idx:=body.rig.find_bone(key)
	if idx<0:return global_position+Vector3.UP
	return body.rig.to_global(body.rig.get_bone_global_pose(idx).origin)

# Walking along a blocked edge alternates axial and diagonal substeps. Average
# up to three actual velocities for gait and yaw, never for world position.
# Reset on a new order, target, stop or deliberate bend of at least 50 degrees.
func _walking_velocity(step:Vector2,dt:float)->Vector2:
	var v:=step/maxf(dt,.001)
	var toward:=v
	var target:=u._target.entity_id if is_instance_valid(u._target) else 0
	if _stride_order==u._order_serial and target==_stride_target and not _stride_last.is_zero_approx() and v.normalized().dot(_stride_last.normalized())>.643:
		toward=(v+_stride_last+_stride_prev)/(2. if _stride_prev.is_zero_approx() else 3.)
		_stride_prev=_stride_last
	else:
		_stride_prev=Vector2.ZERO
	_stride_order=u._order_serial
	_stride_target=target
	_stride_last=v
	return toward

# The battle has already resolved the wall and all friendly body contacts.
# Keep those coordinates for simulation. When two or more short corrections
# cancel by a wall, let the model plant its feet until there is room to move.
func _queue_at_wall() -> bool:
	if u._march_id<=0 or (u._state!=SagaUnit.ST_MOVE and u._state!=SagaUnit.ST_AMOVE) \
			or u.movement_profile!="land" or not u.map or not u.map.clearance \
			or not u.walking_route() or u._lunge>0. or rush_left>0. \
			or not u.near_march_wall(u._path[u._path_i]):
		_queue_order=-1
		return false
	if _queue_order!=u._order_serial:
		_queue_order=u._order_serial
		_queue_point=newest
		_queue_delta=Vector2.ZERO
		_queue_count=0
		return false
	var offset:=newest-_queue_point
	_queue_point=newest
	if _queue_count>=2:
		if newest.distance_squared_to(previous)<=2.2*2.2 and not u.map.is_dynamic_blocked(u.map.world_to_cell(previous)):
			newest=previous
			return true
		_queue_count=0
		_queue_delta=Vector2.ZERO
		return false
	var shift:=offset.length_squared()
	var rocking:=shift<3.24 and _queue_delta.dot(offset)<-.09 and (_queue_delta+offset).length_squared()<.81
	_queue_count=_queue_count+1 if rocking or (shift<.018 and offset.dot(_queue_delta)<=.001) else 0
	_queue_delta=offset
	if _queue_count<2:return false
	newest=previous.lerp(newest,.5)
	if u.map.is_dynamic_blocked(u.map.world_to_cell(newest)):
		newest=_queue_point
		_queue_count=0
		return false
	newest=u.map.clearance.fit(newest,u.radius)
	return true

# 保留转身与主动迈步的原时刻。只在同队行军时消化队友分离带来的
# 小幅额外位移，不对停令、施法、冲刺、击退或传送套用缓动。
func _ease_march_contact(dt: float) -> void:
	if u._march_id <= 0 or (u._state != SagaUnit.ST_MOVE and u._state != SagaUnit.ST_AMOVE) \
			or u.movement_profile != "land" or u._lunge > 0.0 or rush_left > 0.0 \
			or u._fixed_position() or not u.walking_route() or not u.map:
		return
	var pressure := previous + u.motion_step - newest
	var distance2 := pressure.length_squared()
	if distance2 < 0.0025 or distance2 > u.radius * u.radius:
		return
	var show := newest + (pressure * exp(-dt / 0.06)).limit_length(minf(2.2, u.radius * 0.2))
	if u.map.body_open(previous, show, u.movement_profile, u.radius) \
			and u.map.body_open(newest, show, u.movement_profile, u.radius):
		newest = show

func _physics_process(dt:float) -> void:
	if not is_instance_valid(u) or fallen>=0.:return
	if _preview_heading:
		_check_pivot()
		_preview_heading=false
	# 换令立即起步。攻移中刚失去目标、或刚被推停，先让脚跟落地。
	_regroup_left=maxf(.0,_regroup_left-dt)
	_planted_left=maxf(.0,_planted_left-dt)
	if _view_order!=u._order_serial:
		_view_order=u._order_serial
		_brake_left=.0
		_regroup_left=.0
		_planted_left=.0
	elif u._state==SagaUnit.ST_AMOVE and _was_pursuing:
		_regroup_left=.13
	_was_pursuing=u._state==SagaUnit.ST_CHASE
	if not _was_pursuing and u._state!=SagaUnit.ST_AMOVE:
		_regroup_left=.0
	previous=newest
	newest=u.position
	# At 1.5x a real charge advances 28 pixels per tick. Only an unaccounted
	# displacement is a teleport; the unit reports the actual traversed segment.
	if newest.distance_squared_to(previous)>24.*24. and (newest-previous-u.motion_step).length_squared()>24.*24.:
		previous=newest
	# 位移插值跟随完整坐标，但友军推挤不能驱动步态或覆盖瞄准。
	var waiting:=_queue_at_wall() if u._march_id>0 or _queue_order>=0 else false
	if not waiting and u._march_id > 0:
		_ease_march_contact(dt)
	var step:=Vector2.ZERO if waiting else u.motion_step
	var walked:=step.length_squared()>.04
	var close:=false
	var chase:=false
	var following:=false
	_half_step=false
	var pressed:=false
	var sidestep:=false
	if u._state==SagaUnit.ST_CHASE and is_instance_valid(u._target):
		var reach:=u.strike_reach(u._target)+4.
		var gap:=u._target.position-newest
		close=gap.length_squared()<=reach*reach
		chase=not u.is_ranged and not aboard and u.movement_profile=="land"
		following=chase and close and u._target.motion_step.length_squared()>.04 and gap.dot(u._target.motion_step)>.0
		if following and u._chase_intent==SagaUnit.CHASE_EXPLICIT:_planted_left=.0
		# 近身受阻时，小幅横挪仍朝向对手。仅受分离推挤、没有自主步幅时落脚。
		var edge:=reach+u.radius*2.
		if chase and not following and (gap.length_squared()<=edge*edge or step.length_squared()<=.09):
			# 与人墙相撞时速度会被裁掉一个轴，继续看向交战者。
			var blocked:=(step-(newest-previous)).length_squared()>.04
			sidestep=walked and (blocked or step.length_squared()<=maxf(.09,dt*dt*24.*24.)) \
					and step.normalized().dot(gap.normalized())<.5
		pressed=chase and not walked and (not following and close or (_stride_target==u._target.entity_id and newest.distance_squared_to(previous)>.04))
		pursuing=minf(.14,pursuing+dt) if step.length_squared()>.09 else .0
		# 追击转为另一个近身目标时，攻移残留的速度不能触发一两帧的步行动画。
		_half_step=chase and not following and (close and pursuing<.09 or gap.length_squared()<=edge*edge and pursuing<=dt*1.05)
		# 只过滤站定后的孤立补步。已经迈开的近战步伐跨进射程时继续走完。
		var settling:=close or (chase and gap.length_squared()<=edge*edge and pursuing<=dt*1.05)
		if settling and not following and pursuing<(.09 if chase else .14) and (not chase or _stride_last.is_zero_approx()) and (speed<=7.5 or not chase):
			step=Vector2.ZERO
	else:
		pursuing=.0
	# 寻路、重选目标时偶尔会空一拍。保持一次朝向和步频，避免跑、走、跑。
	var glide:=not pressed and not walked and not eased_stop and (not close or following) and speed>7.5 \
			and u._lunge<=.0 and u._stun_t<=.0 and u._state in [SagaUnit.ST_CHASE,SagaUnit.ST_AMOVE,SagaUnit.ST_IDLE,SagaUnit.ST_MOVE]
	eased_stop=not walked
	var stride:=Vector2.ZERO
	if step.length_squared()>.04:
		stride=_walking_velocity(step,dt)
	elif not (glide and chase):
		_stride_last=Vector2.ZERO
	if pressed:
		if speed>7.5 and newest.distance_squared_to(previous)>.04:_planted_left=.12
		speed=.0
	elif not glide:
		var pace:=minf(185.,stride.length())
		# 咬住慢一些的对手时，追兵会隔几步停一拍。只在自己迈步时按跟随速度限幅。
		if following and pace>.0:pace=minf(pace,u._target.motion_step.length()/maxf(.001,dt))
		if pace>49. and speed<=7.5 and (chase or u._state in [SagaUnit.ST_AMOVE,SagaUnit.ST_MOVE,SagaUnit.ST_FOLLOW]):
			speed=pace
		else:
			speed=lerpf(speed,pace,.61)
	if cast_face>0.:
		cast_face-=dt
		if special=="FarShot" and not released and is_instance_valid(farshot_target) and stage.in_sight(farshot_target):
			# Follow visible movement only while the gesture is held. The logical
			# target and hit are still evaluated by the fixed-step battle.
			var delta:=farshot_target.position-u.position
			if delta.length_squared()>1.:desired=atan2(delta.x,delta.y)
		elif farshot_target!=null:farshot_target=null
	elif not u._charge_dir.is_zero_approx() and (u._charge_t>0. or u.dashing()):
		desired=atan2(u._charge_dir.x,u._charge_dir.y)
	elif u._lunge>.0 and not covered_swing:
		desired=atan2(u._lunge_dir.x,u._lunge_dir.y)
	# A blocked final sidestep can be orthogonal to the actual target. Keep
	# progress and gait, but face the opponent when already within one step.
	elif not close and not sidestep and not stride.is_zero_approx():
		desired=atan2(stride.x,stride.y)
	elif u.is_worker and u._state in [SagaUnit.ST_GATHER,SagaUnit.ST_BUILD,SagaUnit.ST_REPAIR]:
		var task:=u._gather_node if u._state==SagaUnit.ST_GATHER else u._build_site
		if is_instance_valid(task):
			var toward:=task.position-u.position
			if toward.length_squared()>1.:desired=atan2(toward.x,toward.y)
	elif (not glide or close) and is_instance_valid(u._target):
		var aim:Vector2=u._target.position-u.position
		if aim.length_squared()>1.:desired=atan2(aim.x,aim.y)
	# 接战时保留完整的起手、命中和收势。普通掉血只给闪光、火星与飘字，
	# 不把攻击间隙剪成反复后仰。硬控和剧情击飞仍走自己的动作。
	if u.in_attack_motion():
		hurt=.0
	elif hp>u.hp+.05 and hurt<=.0:hurt=.24
	hp=u.hp
	if u._cast_serial!=last_cast:
		last_cast=u._cast_serial
		if u._cast_serial!=pose_serial:
			special=""
			cast_face=.0
			need_strike=false
			cast_clock=maxf(u._cast_dur,.58) if u._cast_t>0. else .0
	# 攻移中的目标被消灭后，重接路径的这一个物理步可能还没有位移。
	_resume_march=last_swing>.0 and u._lunge<=.0 and visible and not covered_swing and not walked and u._state==SagaUnit.ST_AMOVE
	if u._lunge>last_swing+.06:
		pulse=true
		alternate155=false
		if u.is_hero and not u.is_ranged and u._swing_kind!=SagaUnit.WK.BOW and is_instance_valid(u._pending_target):
			alternate155=_next_stroke155
			_next_stroke155=not _next_stroke155
		covered_swing=false
	elif u._lunge<=.0:
		covered_swing=false
	elif u._cast_t>.0 or u._channel_t>.0 or (special!="" and u._pending_done and body and body.clip==special):
		# 施法时逻辑暂停普攻。保留其既有伤害结算，收招后不重播已经遮住的挥击。
		covered_swing=true
	last_swing=u._lunge

const HERO_HIGH:=[7.5,12.5,17.]
const SOLDIER_HIGH:=[4.6,6.7,9.]
const HERO_MID:=[30.,45.,68.]
const SOLDIER_MID:=[15.,23.,35.]

func wanted_lod(distance:float) -> int:
	var quality:int=stage.quality
	var high:float=(HERO_HIGH if u.is_hero else SOLDIER_HIGH)[quality]
	var mid:float=(HERO_MID if u.is_hero else SOLDIER_MID)[quality]
	# 闯关至多两名主将和一名守将。近景保留武器、面部和手部细节。
	if u.has_meta(&"trial_giant"):
		high=maxf(high,24.)
	elif u.encounter!=null and u.faction==0 and u.is_hero and quality>0:
		high=maxf(high,34.)
	if u.selected:high+=1.9;mid+=5.
	if lod==0:high*=1.12
	if lod==1:mid*=1.12
	return 0 if distance<high else (1 if distance<mid else 2)

func _change_model(detail:int,role:String) -> void:
	var model:=Cast.model_id(role,skin,detail)
	if not ResourceLoader.exists("res://models/"+model+".glb"):
		model=("guard" if u.faction==0 else "imperial")+["","_field","_far"][detail]
	var clip:="Idle"
	var progress:=phase*1.6
	var prior:=body
	_feet=null
	_skip_feet=DesktopHost.mobile
	if body:
		clip=body.clip
		progress=body.elapsed
	body=Actor.new()
	add_child(body)
	body.setup(model,u.is_hero or detail==0,true,mounted and not aboard)
	Cast.dress(body,role,skin,u.faction,detail)
	const March=preload("res://chronicle/ensemble/motion74.gd")
	var kit:Array=March.GROUPS.get(March.leader(role),[])
	_bow_draw=not kit.is_empty() and kit[0]=="bow"
	body.scale=Vector3.ONE*(1.07 if u.is_hero else 1.)
	_reflect_parts.clear()
	_reflection=true
	for part:MeshInstance3D in body.avatar.find_children("*","MeshInstance3D",true,false):
		stage.region.clouds.clothe(part)
		if stage.region.field.defense and not aboard:_reflect_parts.append(part)
		part.layers=5
		part.extra_cull_margin=1.3
		part.lod_bias=1.27 if detail==0 else .93
	if not body.clip_lengths.has(clip):
		clip="Idle"
		progress=.0
	body.play(clip,true,true)
	body.seek(progress)
	if prior:
		if _casting or _handoff:
			var same:=prior.key.trim_suffix("_field").trim_suffix("_far")==model.trim_suffix("_field").trim_suffix("_far")
			if same and _bound_key==u.key and _bound_skin==skin:
				if _casting:_casting.rebind(body.rig)
				if _handoff:
					_handoff.restore()
					_handoff.rebind(body.rig)
			else:_clear_hands()
		if is_visible_in_tree() and _bound_key==u.key and _bound_skin==skin:body.inherit_mix(prior)
		prior.queue_free()
		remove_child(prior)
	lod=detail
	_bound_key=u.key
	_bound_skin=skin
	label=u.key+"/"+skin
	_pike=Pike.bind(self) if not mounted and not aboard else null
	_boxing=Boxing.bind(self) if not mounted and not aboard else null
	_cut=Cut.bind(self) if not mounted and not aboard and not _pike and not _boxing else null
	_fury=Fury.bind(self,_fury) if u.key in ["li_kui","wu_song"] and not mounted and not aboard else null

func _waterline(p:Vector2,distance:float)->void:
	# Mirrored rays hit y=0 first. Only remove the mirror layer when even
	# projecting the head and overhanging costume beyond the bank falls on dry
	# ground. The normal camera, sun and close-up character light still use 4.
	if _coast_at.distance_squared_to(p)>64.:
		_coast_at=p
		_shore_distance=stage.region.field.near_water(p/16.)
	var height:=position.y+(4.6 if mounted else 3.3)
	var reflect:=_shore_distance<=3.7+height*distance/maxf(1.,height+stage.eye.global_position.y)
	if reflect==_reflection:return
	_reflection=reflect
	for part in _reflect_parts:part.layers=5 if reflect else 4

func _foot_contact(distance:float)->void:
	var near:=distance<16. and lod<2 and not mounted and not aboard and not u.is_captive \
			and u.movement_profile=="land" and fallen<.0 and body.clip!="Fall"
	if near and not _feet and not _skip_feet:
		_feet=Soles.new()
		if not _feet.attach(body.rig,stage.region):
			_feet.free()
			_feet=null
			_skip_feet=true
	if _feet:
		_feet.gain=1.-smoothstep(9.,16.,distance) if near else .0
		if _feet.active!=near:_feet.active=near

func fall() -> void:
	if mounted and body and visible and fallen<.0:
		unseat=preload("res://chronicle/fauna/unseat154.gd").new(body)
	if response:response.restore()
	if _brace:_brace.restore()
	if _slide:_slide.dead=true
	if _duel:_duel.restore()
	if _fury:_fury.fall()
	if _pike:_pike.restore()
	if _boxing:_boxing.restore()
	if _cut:_cut.restore()
	if mounted_strike:mounted_strike.restore()
	if fallen>=0.:return
	fallen=0.
	_clear_hands()
	if _feet:_feet.active=false
	if body:
		body.play("Fall",true)
		body.tempo=.97
		# 连片倒阵保留击杀首帧和回收时刻。由脚下位置与编号固定侧倒方向，
		# 不消耗战斗随机数，也不转动坐骑、剧情对象和首领的表演。
		if u.encounter and not mounted and not aboard and not u.is_hero and not u.is_building:
			var seed_value:=hash(Vector3i(u.entity_id,roundi(newest.x),roundi(newest.y)))
			_fall_start=body.rotation.y
			_fall_twist=lerpf(-.47,.47,float(seed_value&1023)/1023.)
			body.tempo=lerpf(.82,1.17,float((seed_value>>10)&1023)/1023.)

func settle(dt:float) -> bool:
	fallen+=dt
	if not body or not visible or fallen>4.:return true
	if response:response.update(self,dt,true)
	if _slide:
		if stage.stampede.tracks.get(_slide.id)!=_slide:_slide=null
		else:
			if stage.battle.fog and not stage.battle.is_visible_world(_slide.spot):return true
			position=stage.region.world(_slide.spot,aboard)
	body.advance(dt)
	if _fall_twist!=.0:
		body.rotation.y=_fall_start+_fall_twist*smoothstep(.045,.44,body.elapsed)
	body.position.y=-smoothstep(2.48,4.,fallen)*.93
	return false

# S, a disable or a replacement can land before the first simulated step.
# Keep the orientation the player saw, never complete an abandoned turn.
func _check_pivot() -> void:
	if _view_order==u._order_serial and u.walking_route():return
	_preview_heading=false
	_brake_left=.0
	desired=heading
	_turn_velocity=.0

# Orders can arrive between fixed ticks. Face the first real waypoint on
# receipt, even if interpolation is still showing the incoming stride.
# Only a near reversal may plant that stride. Never project a future footfall.
func _read_march() -> void:
	_view_order=u._order_serial
	_brake_left=.0
	if not visible or aboard or not u.manual_order_active or u.movement_profile!="land" \
			or (u._state!=SagaUnit.ST_MOVE and u._state!=SagaUnit.ST_AMOVE) \
			or u._lunge>.0 or rush_left>.0 or cast_face>.0 or not u.walking_route() \
			or not u.map or not stage.in_sight(u) or not u.story_outcome.is_empty():
		return
	var path:=u._path[u._path_i]-u.position
	if path.length_squared()<9.:return
	_preview_heading=true
	desired=atan2(path.x,path.y)
	var stride:=newest-previous
	if stride.length_squared()>.04 and stride.normalized().dot(path.normalized())<-.868:
		_brake_left=.092
		_brake_dir=path.normalized()

func _plant(p:Vector2,dt:float)->Vector2:
	_brake_left-=dt
	var here:=Vector2(position.x,position.z)*16.
	var slip:=(p-here).dot(_brake_dir)
	if slip>=.0 or not u.walking_route() or rush_left>.0 or u._lunge>.0 \
			or u._state not in [SagaUnit.ST_MOVE,SagaUnit.ST_AMOVE] \
			or slip < -minf(4.,u.radius*.42):
		_brake_left=.0
		return p
	# Conserve lateral movement. The corrected point never crosses a wall.
	var planted:=p-_brake_dir*slip
	if u.map.body_open(here,planted,u.movement_profile,u.radius) \
			and u.map.body_open(planted,newest,u.movement_profile,u.radius):
		return planted
	_brake_left=.0
	return p

func _turn_toward(dt:float,alpha:float,melee:bool)->float:
	if aboard:
		_turn_velocity=.0
		return lerp_angle(heading,desired,1.-exp(-dt*(26. if cast_face>0. else (8. if mounted else 17.))))
	if dt<=.0 or (heading==desired and _turn_velocity==.0):return heading
	# Brake the visible rotation before reversing it. Only an actual windup
	# can accelerate the turn beyond the normal marching limit.
	var casting:=cast_face>.0
	var striking:=casting or (u._lunge>.0 and not covered_swing and not u._pending_done)
	var offset:=angle_difference(heading,desired)
	var gain:=26. if casting else (38. if striking else (8. if mounted else 17.))
	var cap:=TAU*2.
	var acceleration:=TAU*(140. if striking else (48. if _turn_velocity*offset<.0 else 88.))
	if casting:cap=clampf(absf(offset)*1.25/maxf(.12,cast_face-.27),cap,TAU*4.)
	elif melee:
		# The first attack tick has already advanced the weapon. Spread the
		# remaining angle over the draws through the actual contact tick.
		var tick:=maxf(.0001,Engine.time_scale/Engine.physics_ticks_per_second)
		var until:=(u._lunge-u._hit_at)/maxf(.01,u._swing_speed)
		if until > -tick:
			var left:=maxf(dt,dt+(ceilf(until/tick)-alpha)*tick)
			cap=clampf(absf(offset)*1.08/left,cap,TAU*6.)
			cap=minf(cap,PI/(3.*dt))
			gain=maxf(gain,2.4/left)
			acceleration=maxf(TAU*140.,cap/.018)
	if _slide and not striking and not melee and special.is_empty() and _slide.amount<1.:
		cap=lerpf(.47,cap,_slide.steer())
	var target_rate:=clampf(offset*(1.-exp(-dt*gain))/dt,-cap,cap)
	_turn_velocity=move_toward(_turn_velocity,target_rate,dt*acceleration)
	var shift:=dt*_turn_velocity
	if absf(offset)<.00001 or (offset*shift>=.0 and absf(shift)>=absf(offset)):
		_turn_velocity=.0
		return desired
	return wrapf(heading+shift,-PI,PI)

func _cast_hands() -> void:
	# 专用片段只分配关节余劲，通用手势仍由原来的施法时钟驱动。
	# 动作缺片时的兜底、物品、剧情和持续引导沿用原动画。
	var generic:=special=="Cast"
	if not u.is_hero or u.is_captive or body.clip!=special or pose_serial!=u._cast_serial \
			or (generic and skill_key not in Casting.SKILLS) \
			or (not generic and (mounted or aboard or skill_key not in Casting.Settle.CUES)) \
			or (not released and u._cast_t<=.0 and not stage.battle.is_cast_pending(u,-1)):
		_casting=null
		return
	if not _casting:_casting=Casting.new(body.rig,body.key,mounted,aboard)
	if generic:
		var time:=pose_time-_cast_hold
		_casting.sample(skill_key,pose_serial,time,released,body.blending,body.elapsed,pose_span-pose_time)
		if skill_key in Casting.Settle.CUES:
			var shown:=maxf(Casting.CONTACT,time) if released else minf(Casting.CONTACT,time)
			_casting.settle(skill_key,special,shown,Casting.CONTACT,minf(.665,pose_span-_cast_hold),body.blending)
	else:
		_casting.settle(skill_key,special,body.elapsed,CONTACT,minf(pose_span,body.duration),body.blending)

func _clear_hands() -> void:
	if _casting:
		_casting.restore()
		_casting=null
	if _handoff:
		_handoff.restore()
		_handoff=null

func _leave_cast(clip:String) -> void:
	# 留下玩家刚看到的姿势，再还原播放器要混合的真实姿势。
	# 不延伸到普攻、专用动作。骑乘仅缓冲施法后重新落回鞍侧的右臂。
	var next:Casting.Handoff
	var charging:bool=skill_key==u._charge_ability_id and skill_key in Casting.SKILLS and Casting.SKILLS[skill_key].size()>2
	var exit_cast:bool=_casting and _casting._rig and body.clip=="Cast" and (clip in ["Hurt","Idle"]
			or (clip=="Attack" and charging and u._charge_t>.0))
	var dash:bool=charging and body.clip=="Attack" and clip=="Run" and u.dashing()
	var remount:bool=_handoff and mounted and body.clip=="Hurt" and clip=="Idle"
	if (exit_cast or dash or remount) and u.is_hero and not u.is_captive:
		# hurt 已扣除当前帧，按显示帧中点估计尚可用于受击收势的时间。
		var recoil:=maxf(hurt,u._stun_t)+.5*minf(.14,elapsed)
		next=Casting.Handoff.new(body.rig,clip,mounted,_bow_draw,lod<2,recoil)
	if _casting:
		_casting.restore()
		if clip!="Cast" or special!="Cast" or pose_serial!=u._cast_serial:_casting=null
	if _handoff:_handoff.restore()
	_handoff=next


## 伤害仍只来自物理步。把前摇、接触和回收分段采样，命中步的第一张可见画面
## 保留锋面位置，避免 30 Hz 一次跨过刀刃正对目标的窄区间。
func _contact_phase()->float:
	# The pose has its own contact key. Physics still uses the original
	# strike clock. At the existing hit step sample that exact key.
	if body.contact155>.0:return body.contact155
	if _pike:return 1.-u._hit_at
	if skin=="wu_song_mengzhou":return .52
	if skin=="jiang_menshen_fists":return .54
	match _costume:
		"wu_song":return .48
		"jiao_ting":return .48
		"shi_qian","shi_xiu","gu_dasao","yan_qing","sun_erniang","ma_lin":return .705
		"shi_jin","shi_yong","tao_zongwang","xue_yong","zou_run":return .56
		"zhang_heng","ruan_xiaoqi","tong_meng":return .585
		"liang_dao","yu_hou","zhu_keke":return .493
		"guan_dao","song_jiang","liu_tang":return .52
		"yang_zhi","chao_gai","jiang_menshen":return .55
		"li_kui":return .64
		"lu_zhishen":return .625
	return 1.-u._hit_at


func lands(force:float,focused:bool)->void:
	# 只卡住出手者的兵器。按本次挥动的剩余时间限幅，快攻不会丢掉收势。
	var seconds:=(.018+.046*force) if focused else (.013+.019*force)
	_contact_stop=minf(.39*u._hit_at,seconds*u._swing_speed)

func struck(direction:Vector2,force:float,focused:bool,guarded:bool)->void:
	if not response:response=Response.new()
	response.contact(direction,force,focused,guarded,u.is_hero and u.faction==SagaUnit.FACTION_LIANG)

func _strike_phase(alpha:float,contact:float)->float:
	var step:=maxf(.00001,Engine.time_scale*u._swing_speed/Engine.physics_ticks_per_second)
	var crossing:=minf(1.,maxf(step,ceilf((1.-u._hit_at)/step-.00001)*step))
	var time:=1.-u._lunge
	if not u._pending_done:
		_contact_stop=.0
		_contact_shown=false
		_approach_seen=true
		_recovery_lag=.0
		var prep:=clampf((time+alpha*step)/crossing,.0,.994)
		if _costume=="wu_song" and skin.is_empty():
			# 双刀的右刃在原片中很早就伸到盾边。先蓄肩再加速落刃，保持接触步与收刀时长。
			prep*=.46+.54*prep*prep
		return contact*prep
	# 从画外或存档中途进入已经收势的挥击，绝不倒放到接触点。
	if not _contact_shown:
		_contact_shown=true
		# 低帧率时同一画面可能跨过两个甚至三个物理步。只给一直可见的前摇
		# 补一次交锋姿势，下一帧回到真实挥击进度，读档与离屏重入不补播。
		if time<=crossing+maxf(.0001,step*.5) or (_approach_seen and time-crossing<.12*u._swing_speed):
			# 一帧越过伤害点时，把越过的那段时间均摊到剩余收招里。
			# 原样追加到下一帧会使手臂在一帧内走过两帧的弧长。
			_recovery_lag=clampf(time-crossing+alpha*step+_contact_stop,.0,maxf(.0,(1.-crossing)*.54))
			return contact
	return lerpf(contact,1.,clampf((time-crossing+alpha*step-_recovery_lag)/maxf(.0001,1.-crossing-_recovery_lag),.0,1.))


func _show_stride()->bool:
	if _planted_left>.0 and body.clip=="Idle" and u._state==SagaUnit.ST_MOVE:return false
	if u._state!=SagaUnit.ST_CHASE and u._state!=SagaUnit.ST_AMOVE: return true
	if body.clip!="Idle" and body.clip!="Hurt": return true
	if _half_step or _regroup_left>.0 or _planted_left>.0 or speed<12.: return false
	if body.clip=="Hurt" and body.elapsed<.15: return false
	return u.motion_step.length_squared()>.09


func _aim_chest(alpha:float,shown:float)->Vector3:
	var target:=u._pending_target
	if "people" in stage:
		var other=stage.people.get(target.entity_id)
		if is_instance_valid(other) and other.visible and other.body and other.body.rig:
			if target.is_cavalry:
				var horse:Vector3=other.position
				var head:Vector3=other.body.basis.z.normalized()
				var toward:Vector3=position.direction_to(horse)
				var along:=-head.dot(toward)
				var breast:=smoothstep(.18,.96,along)
				var croup:=smoothstep(.18,.96,-along)
				# 马匹转头时颈部瞄点可能一拍从正面跳到侧面。只平滑鞍座上的
				# 偏移，位移仍逐帧跟随马匹，换目标和重新入镜时从当前姿势接手。
				var point:=.425 if _pike else .47
				var rump:=.485
				if _boxing:
					# 下坡迎头向上出拳时，马胸会随后仰的躯干略向后退。
					var slope:=(position.y-horse.y)/maxf(.5,(horse-position).slide(Vector3.UP).length())
					point-=.045*smoothstep(.12,.19,slope)
					# 驼颈根从胸前探出。正对时屈肘落在颈根两侧，留出面部净空。
					if target.key=="camel_rider":
						# 对冲时驼骑会侧过身子出枪。骑手刚采样完时，转鞍角还未
						# 写回 body，沿用最近一次已提交的实际偏转来判断是否正迎。
						var forward:=along
						if other.mounted_strike:
							var yaw:float=other.heading+other.mounted_strike._yaw
							forward=-Vector3(sin(yaw),.0,cos(yaw)).dot(toward)
						point+=.178*smoothstep(.949,.995,forward)
					# 正后方的马臀比胸廓向外凸，驼身还要更长。拳锋落在外沿，
					# 不把整只手送入躯干。斜后方过渡到胯侧与骑手小腿。
					rump+=(.157 if target.key=="camel_rider" else .089)*smoothstep(.61,.96,-along)
				var offset:=head*(point*breast-rump*croup)+Vector3.UP*(1.17+.028*breast-.03*croup)
				# 长柄朴刀的刀根比普通单刀多出一截。贴近迎马时，让刀腹擦过近侧
				# 胸廓，护手留在马颈外。侧击、追击和远距的原始落点保持不变。
				if _cut and _cut.long_hilt and target.key!="camel_rider":
					var range_m:=(horse-position).slide(Vector3.UP).length()
					var draw:=smoothstep(.63,.91,along)*(1.-smoothstep(1.9,2.17,range_m))
					offset+=(head*.226-toward.cross(Vector3.UP)*.081+Vector3.UP*.066)*draw
				if target.entity_id!=_mount_mark or shown>.1:
					_mount_offset=offset
					_mount_mark=target.entity_id
				else:
					_mount_offset=_mount_offset.move_toward(offset,shown*5.4)
				return body.to_local(horse+_mount_offset)
			var rig:Skeleton3D=other.body.rig
			var bone:=rig.find_bone(&"Chest")
			if bone>=0:
				var point:=rig.to_global(rig.get_bone_global_pose(bone).origin)
				# 出手者与防守者的绘制顺序不应造成整整一帧的前后差。
				var aim:Vector2=other.previous.lerp(other.newest,alpha)/16.
				point.x+=aim.x-other.position.x
				point.z+=aim.y-other.position.z
				return body.to_local(point)
	return body.to_local(stage.region.world(target.position,false)+Vector3.UP*(1.3 if target.is_hero else 1.21))


const Outskirts=preload("res://chronicle/defense/outskirts93.gd")


func step(dt:float,alpha:float,budget:bool,limits:Outskirts=null) -> bool:
	if response:response.restore()
	if _brace:_brace.restore()
	if _duel:_duel.restore()
	if _fury:_fury.restore()
	if _pike:_pike.restore()
	if _boxing:_boxing.restore()
	if _cut:_cut.restore()
	if mounted_strike:mounted_strike.restore()
	var p:=previous.lerp(newest,alpha)
	if _preview_heading:_check_pivot()
	if _view_order!=u._order_serial:
		_planted_left=.0
		_regroup_left=.0
		_read_march()
	if _brake_left>.0:p=_plant(p,dt)
	elapsed+=dt
	hurt-=dt
	cast_clock-=dt
	if _resume_left>.0:
		_resume_left-=dt/maxf(.01,Engine.time_scale)
		var travel:=newest-previous
		var here:=Vector2(position.x,position.z)*16.
		if rush_left>.0 or travel.is_zero_approx() or not visible or here.distance_squared_to(p)>travel.length_squared()*2.56:
			_resume_left=.0
		elif travel.dot(p-here)<.0:
			p=here
		else:
			var limit:=travel.length()*dt*Engine.physics_ticks_per_second*1.24/maxf(.01,Engine.time_scale)
			if p.distance_squared_to(here)>limit*limit:p=here.move_toward(p,limit)
			else:_resume_left=.0
	if rush_left>0.:
		rush_left=maxf(.0,rush_left-dt)
		if _duel and _duel.step and _duel.step.age>=.0:
			p=_duel.step.course(self,p)
		else:
			p=rush_start.lerp(u.position,1.-pow(rush_left/rush_length,2.))
	elif previous!=newest and u.movement_profile=="land" and u.map and u.map.clearance and u.map.clearance.close_to_wall(p):
		# The first stroke can seal a previously legal interpolation point.
		# Snap an interior point to the exit chosen by the simulation.
		# Outside the plot, slide the rendered body to the same safe edge.
		p=newest if u.map.is_dynamic_blocked(u.map.world_to_cell(p)) else u.map.clearance.fit(p,u.radius)
	if _slide:
		if stage.stampede.tracks.get(_slide.id)!=_slide:
			_slide=null
			_brace=null
		elif not aboard and _slide.amount<1.:
			p=_slide.sample(p)
	if special!="":
		pose_time+=dt*pose_rate
		if u.uninterruptible and not released and special!="Cast":
			# 守将沿用原骨骼手势。长读条里先提兵器、沉肩蓄力，再加速到第十帧，
			# 避免一秒多前就摆完动作、僵在半空等待落点。
			var remaining:=u._cast_t-alpha*get_physics_process_delta_time()
			var f:=clampf(1.-remaining/maxf(u._cast_dur,.001),.0,1.)
			pose_time=CONTACT*(.46*(1.-pow(1.-f,3.))+.24*f+.30*pow(f,5.))
		elif (_quick_shot or special=="FarShot") and not released:
			var step_s:=get_physics_process_delta_time()
			var progress:=ShotClock.bow(u._cast_t,u._cast_dur,step_s,alpha*step_s,_quick_shot)
			var recover:=ShotClock.QUICK_RECOVERY if _quick_shot else ShotClock.RECOVERY
			pose_time=CONTACT*progress.x+recover*progress.y
		if (pose_time>=pose_span or u._stun_t>.0
				or (special=="SkyRoar" and released and u._channel_t<=.0)
				or (released and pose_time>CONTACT+.15 and (speed>16. and rush_left<=.0 or u._lunge>.08 and pulse))):
			special=""
			cast_face=.0
			need_strike=false
		elif not released and special!="Cast" and pose_time>CONTACT:
			if special!="FarShot" and not _quick_shot:pose_time=CONTACT
			if u._cast_t<=0. and not stage.battle.is_cast_pending(u,-1):special=""
	var melee:=u._lunge>.0 and not u.is_ranged and not aboard and not covered_swing \
			and is_instance_valid(u._pending_target) and u._swing_kind!=SagaUnit.WK.BOW \
			and special.is_empty() and cast_face<=.0 and cast_clock<=.0 and u._cast_t<=.0 and u._channel_t<=.0 \
			and u._stun_t<=.0 and u._charge_t<=.0 and not u.dashing() and rush_left<=.0
	# This test never advances, slows or pauses the simulation. Wait for
	# the actual interpolated point, including a charge or a forced move.
	var distant:=limits!=null and not aboard and not u.is_cavalry and not u.is_captive and limits.outside(p)
	var seen:bool=not distant and stage.in_sight(u)
	var point:=Vector3.ZERO
	if seen:
		if aboard and is_instance_valid(stage.forts):
			vessel=stage.forts.hull(u)
			seen=is_instance_valid(vessel)
			if seen:point=vessel.to_global(stage.forts.berth(u))
		else:
			point=stage.region.world(p,aboard)
			if u.is_captive and Appearance.person(u) and is_instance_valid(stage.forts):point.y+=stage.forts.platform(u)
		if seen:
			seen=stage.eye.contains_actor(point,u) if stage.eye is Camera3D else stage.eye.contains(p,126.)
	if not seen:
		_contact_stop=.0
		if response:response.extinguish()
		# The next visible strike must not inherit an offscreen spawn angle.
		_approach_seen=false
		_impact_release=null
		_recovery_lag=.0
		_mount_mark=-1
		if melee:heading=_turn_toward(dt,alpha,true)
		else:_turn_velocity=.0
		if _feet:_feet.active=false
		hide()
		return false
	# A culled attack may already be over, or still be in the same clip as
	# before culling. Restore its current phase after a long gap, never replay it.
	if not visible and pulse and u._lunge<=.0 and not u.is_ranged and u._swing_kind!=SagaUnit.WK.BOW:
		pulse=false
	var resume_melee:=not visible and melee and elapsed>=.1
	if position!=point:position=point
	if aboard and is_instance_valid(vessel):heading=vessel.global_rotation.y
	var distance:float=stage.eye.global_position.distance_to(position)
	# 以画面上的相对大小选模型。
	var detail:=wanted_lod(distance/maxf(1.,float(u.get_meta(&"trial_giant",1.))))
	skin=u.visual_art_variant()
	if u.is_summon and u.summon_kind in ["eidolon","treant","skeleton"]:skin=u.summon_kind
	var changed:=lod<0 or (budget and (detail!=lod or _bound_key!=u.key or _bound_skin!=skin))
	var fresh:=changed and (lod<0 or _bound_key!=u.key or _bound_skin!=skin or not is_visible_in_tree())
	if changed:
		_costume=Appearance.of(u) if skin.is_empty() else u.key
		var role:=_costume if Cast.has_role(_costume,skin) else _costume.trim_suffix("_bound")
		if _costume=="war_elephant":role="man_rider"
		elif u.is_summon and skin in ["eidolon","treant","skeleton"]:role=skin
		if not Cast.has_role(role,skin):
			role="imperial" if u.faction else "guard"
		_change_model(detail,role)
	if not _reflect_parts.is_empty():_waterline(p,distance)
	var turn:=_turn_toward(dt,alpha,melee)
	if changed or aboard or turn!=heading or not visible:
		heading=turn
		body.rotation.y=heading
	if not visible:show()
	var clip:="Idle"
	var rate:=1.
	var wind:bool=stage.is_officiating(u)
	var tell:bool=u.key=="jiang_menshen" and u.get_meta("story_pose","") in ["windup","rush_windup"] and stage.battle.level.id()=="level7"
	var pull:bool=u._charge_t>.0 or tell
	var labor:=Cast.work_clip(u,speed) if _costume=="lou_luo" and not aboard else ""
	# 童贯的原始出招自带送肩，其通用劈砍在持笏时反而退肩。
	var basic:="BasicStrike" if body.clip_lengths.has("BasicStrike") and _costume!="tong_guan" else "Attack"
	if alternate155 and not mounted and not u.is_ranged and body.clip_lengths.has("Attack2"):
		basic="Attack2"
	# A move after contact cancels recovery immediately. Keep the last pose
	# through the preview turn, until the first real stride replaces it.
	var leaving_melee:=((_preview_heading and last_swing>.0) or (_resume_march and u._state==SagaUnit.ST_AMOVE and u.walking_route())) \
			and u._pending_done and body.clip==basic and not u.is_ranged and u._swing_kind!=SagaUnit.WK.BOW
	var brace:=_form(u._charge_ability_id) if pull else ""
	var barrage:bool=u._channel_t>.0 and _costume=="ling_zhen" and body.clip_lengths.has("SkyRoar")
	if not u.story_outcome.is_empty() and u.story_outcome!="subdued":
		clip="Fall"
	elif pull and brace in ["AxeCharge","WildRush"] and body.clip_lengths.has(brace):
		# 李逵和丁得孙第二段蓄势保持双臂动作。续档时重建当前蓄势进度。
		clip=brace
		if draw_pause<=.0:
			draw_pause=maxf(.01,float(u.battle.ability_def(u._charge_ability_id).get("effect",{}).get("windup",1.)))
			special=clip
			pose_time=CONTACT+clampf(1.-u._charge_t/draw_pause,0.,1.)*7./30.
			pose_span=17./30.+.01
			pose_rate=7./30./draw_pause
			released=true
		rate=pose_rate
	elif pull:
		clip="Attack"
		var remaining:float=stage.battle.level.fist_windup if tell else u._charge_t
		rate=clampf((body.clip_lengths.Attack*.38-body.elapsed)/maxf(.03,remaining),.07,1.75) if body.clip==clip else .47
	elif u.dashing():
		draw_pause=.0
		clip="Run"
		rate=1.82
	elif barrage:
		# 引导只循环中段，每一跳随实际引导进度结束。眩晕、沉默立刻退出。
		clip="SkyRoar"
		if body.clip==clip and body.elapsed>=21./30.:body.seek(CONTACT+fmod(body.elapsed-21./30.,11./30.))
		cast_face=u._channel_t
		rate=.73333
	elif special!="" and skill_key=="mengzhou_step" and _duel and _duel.step:
		clip="Idle"
	elif special!="" and (special!="SpearGuard" or u._lunge<=0.):
		clip=special if body.clip_lengths.has(special) else "Cast"
		rate=pose_rate
		if special=="SpearGuard" and released and pose_time>CONTACT+.068:
			rate=.115
		# A new gesture must advance on its first visible frame. An elapsed time
		# from idle or from the previous gesture says nothing about this wind-up.
		elif (_quick_shot or special=="FarShot" or u.uninterruptible and special!="Cast") and not released and body.clip==special and not need_strike:
			# 与飞行批次使用同一物理时钟。回到镜头或读档时从当前弓弦位置接起。
			var shown:=minf(.14,elapsed)
			if pose_time-body.elapsed>maxf(.08,shown*2.28):
				body.enter_at(maxf(.0,pose_time-shown*rate))
			else:
				rate=clampf((pose_time-body.elapsed)/maxf(.001,shown),.0,2.35)
		elif special!="Cast" and not released and not need_strike and body.clip==special and body.elapsed>=CONTACT:
			rate=.0
	elif wind or u._channel_t>0. or u._cast_t>0. or cast_clock>0.:
		clip="Cast"
		rate=1.0 if wind else clampf(body.clip_lengths.Cast/maxf(u._cast_dur,1.),1.,1.8)
	# A blow received mid-swing can leave one tick of hurt by the time the
	# strike finishes. Don't start a flinch too short to finish its own fade.
	elif (_slide and _slide.amount<.93 and u._lunge<=.0) or u._stun_t>.0 or (hurt>(.0 if body.clip=="Hurt" else .085) and speed<9. and (u._lunge<=0. or not labor.is_empty())):
		clip="Hurt"
		rate=1.34
	elif not labor.is_empty() and body.clip_lengths.has(labor):
		clip=labor
		rate=Cast.work_rate(labor,speed)
	elif (u._lunge>.0 and not covered_swing) or pulse or leaving_melee:
		clip=basic
		rate=clampf(body.clip_lengths[clip]*u._swing_speed,.12,6.5)
	elif speed>7.5 and not aboard and _show_stride():
		clip="Run" if speed>((26. if eased_stop else 39.) if body.clip=="Run" else 49.) else "Walk"
		var stride:=1.44 if clip=="Walk" else (2.77 if _costume=="gongsun_sheng" else 3.04)
		rate=clampf(speed*body.clip_lengths[clip]/(16.*body.scale.x*stride),.55,1.53)
	# 只在真正闲置后进入人物志。攻击冷却、劳动间隙与场景演出保持原战姿。
	var free:=clip=="Idle" and special.is_empty() and not is_instance_valid(u._target) and u._state in [SagaUnit.ST_IDLE,SagaUnit.ST_FOLLOW]
	rest_time=minf(.7,rest_time+dt) if free else .0
	if rest_time>=.48 and not body.rest_role.is_empty():
		clip="Rest"
	var restart_swing:=(pulse or resume_melee) and clip==basic
	if pulse or not melee:
		_contact_shown=false
		_approach_seen=false
	if pulse or not melee or resume_melee:
		_recovery_lag=.0
		_mount_mark=-1
	var follow:=melee and clip==basic and not u._pending_target.is_building
	var first_contact:=follow and not _contact_shown and u._pending_done
	var contact:=_contact_phase() if follow else .0
	var cursor:=float(body.clip_lengths[clip])*_strike_phase(alpha,contact) if follow else .0
	if clip!=body.clip or need_strike or restart_swing:
		if _casting or _handoff or (clip=="Run" and body.clip=="Attack" and u.dashing()):
			_leave_cast(clip)
		need_strike=false
		if clip=="Idle" and body.clip in ["Walk","Run","Hurt"] and not fresh and u._state in [SagaUnit.ST_MOVE,SagaUnit.ST_AMOVE,SagaUnit.ST_CHASE,SagaUnit.ST_IDLE]:
			_planted_left=.12
		if body.clip=="Rest":rest_phase=fposmod(body.elapsed/body.duration,1.)
		var stride_phase:=phase
		if not fresh and clip in ["Walk","Run"]:stride_phase=body.phase_from_stride(clip,phase)
		body.play(clip,true,fresh or (resume_melee and clip==basic))
		if clip=="Rest":body.enter_at(body.duration*rest_phase)
		elif clip in ["Walk","Run","CarryTimber","CarryOre"]:body.enter_at(body.duration*stride_phase)
		elif clip==basic and u._lunge>0.:
			# 远处剔除后重新入镜，进度与命中时刻一致。
			var where:=maxf(.0,(cursor if follow else body.duration*(1.-u._lunge))-dt*rate)
			# The simulation decrements the attack clock on its first tick. Keep
			# sub-frame entries too, so 60 and 120 Hz reach contact together.
			if where>.00001:body.enter_at(where)
			elapsed=dt
		elif barrage:body.seek(CONTACT)
		elif special==clip and (pose_time>.09 or changed):body.enter_at(maxf(0.,pose_time-dt*rate))
		delay=.0
	if clip=="Cast" and body.elapsed>=body.duration-.03 and (wind or u._channel_t>.0):
		body.play("Cast",true)
		body.enter_at(.33*body.duration)
	pulse=false
	delay-=dt
	if delay<=.0 or changed:
		var show_time:=minf(.14,elapsed)
		if _casting:_casting.restore()
		if _handoff:_handoff.restore()
		if _bow_draw and clip==basic and u._lunge>.0:
			# This 19-frame draw holds the shaft until frame 11. A fractional
			# display frame must not shrink it before the fixed-step release.
			if not u._pending_done and show_time>.0:
				rate=minf(rate,maxf(.0,body.duration*.57-body.elapsed)/show_time)
			elif u._pending_done and body.elapsed<body.duration*.632:
				body.enter_at(maxf(body.elapsed,body.duration*.632-show_time*rate))
		if follow:
			if cursor<body.elapsed-.0001 or show_time<=.0:
				body.enter_at(cursor)
			rate=maxf(.0,cursor-body.elapsed)/maxf(.00001,show_time)
		body.tempo=rate
		# 这一张才首次看见受击。上一张到扣血之间经过的时间不属于后仰，
		# 跨过几个物理步时也要先让兵器碰到身体。后续按当前帧间隔继续。
		var first_reaction:=clip=="Hurt" and body.elapsed<=.00001 and hurt>.0
		body.advance(minf(show_time,1./60.) if first_reaction else show_time)
		if follow and _pike:
			_pike.apply(self,body.elapsed/body.duration,contact,_aim_chest(alpha,show_time))
		elif follow and _boxing:
			_boxing.apply(self,body.elapsed/body.duration,contact,_aim_chest(alpha,show_time))
		elif follow and _cut and absf(body.elapsed/body.duration-contact)<.235:
			_cut.apply(self,body.elapsed/body.duration,contact,_aim_chest(alpha,show_time))
		# 受击动画的混合源是原始挥刀，未包含前一帧为接触目标调整过的持械手臂。
		# 只给刚离开的实击姿势保留短暂惯性，绝不延迟下一次命中或施法。
		if changed or resume_melee or not visible or special!="" or not u._pending_done:
			_impact_release=null
		if first_contact and not mounted and absf(body.elapsed/body.duration-contact)<.002:
			# 双手出叉的第一式由长兵解算器控制回收。此时上身仍在转动，
			# 再限局部肩角会把已收回的左手甩向外侧。
			_impact_release=null if _pike and _pike.guided_return(body.clip) else Actor.BladeReturn.new(body.rig)
		elif _impact_release and not _impact_release.release_impact(body.rig,show_time,follow):
			_impact_release=null
		if _casting or not special.is_empty():_cast_hands()
		if _handoff and not _handoff.follow(show_time,maxf(hurt,u._stun_t)):_handoff=null
		if mounted and not aboard:
			riding_time+=minf(.14,elapsed)
		elapsed=0.
		# Visible actors animate on the actual display cadence. Simulation remains fixed at 30 Hz.
		delay=.0 if stage.quality>=1 or special!="" or clip==basic or detail==0 or u.selected or distance<20. else (1./35. if detail==1 else 1./21.)
	if _feet or (distance<16. and not _skip_feet):_foot_contact(distance)
	if _fury:_fury.apply(self,dt,alpha)
	if _duel:_duel.apply(self,dt,alpha)
	if _slide:
		if not _brace:_brace=Brace.new()
		_brace.apply(self,_slide)
	if follow and not u._pending_done and (u.selected or u.is_hero) and body.duration>.0:
		if not response:response=Response.new()
		response.load_shoulder(self,body.elapsed/(body.duration*contact))
	if response:response.update(self,dt)
	# Contact steering and recoil can change one hand after the mixer.
	# Correct the rigid prop on affected frames, without changing either arm.
	if not mounted and not aboard and body.anchor155 and (follow or response or _impact_release or _handoff or _casting):
		body.anchor155.fit(body.clip)
	return changed
