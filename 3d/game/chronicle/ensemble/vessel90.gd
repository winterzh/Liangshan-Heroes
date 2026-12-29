extends SkeletonModifier3D
## 武松在孟州的酒葫芦。Hilt 只牵动酒器和绳网，腰带固定扣仍在 Hips。
## The bound flask follows a 219 mm sling at the rear of the left hip.
## Read the actual blended pose, including a truncated kick or a held guard.
const BELT := Vector3(.094,1.123,-.15)
const REACH := .219
const REST := Vector3(.055,-.208173,-.04)
const SUPPORT := Vector3(.135,.792,.0)
const PALM := Vector3(.373,.870,.089)
const FREQUENCY := 19.
var _actor:Node
var _hips := -1
var _hand := -1
var _leg := -1
var _flask := -1
var _home:Transform3D
var _hand_bind:Transform3D
var _leg_bind:Transform3D
var _hip_bind:Transform3D
var _last_time := -1.
var _last_clip := ""
var _offset := Vector2.ZERO
var _velocity := Vector2.ZERO
var _previous := Vector2.ZERO
var applied := Transform3D.IDENTITY


func attach(actor:Node, rig:Skeleton3D)->void:
	_actor=actor
	_hips=rig.find_bone(&"Hips")
	_leg=rig.find_bone(&"Thigh.L")
	_hand=rig.find_bone(&"Hand.L")
	_flask=rig.find_bone(&"Hilt")
	_home=rig.get_bone_global_rest(_flask)
	_hip_bind=rig.get_bone_global_rest(_hips).affine_inverse()
	_leg_bind=rig.get_bone_global_rest(_leg).affine_inverse()
	_hand_bind=rig.get_bone_global_rest(_hand).affine_inverse()
	rig.add_child(self)


func inherit(prior)->void:
	_last_time=prior._last_time
	_last_clip=prior._last_clip
	_offset=prior._offset
	_velocity=prior._velocity
	_previous=prior._previous


func _process_modification_with_delta(delta:float)->void:
	var rig:=get_skeleton()
	if not rig or _flask<0:return
	var hips:=rig.get_bone_global_pose(_hips)*_hip_bind
	var local:=hips.affine_inverse()
	var thigh:=local*rig.get_bone_global_pose(_leg)*_leg_bind*SUPPORT
	var wrist:=local*rig.get_bone_global_pose(_hand)*_hand_bind*PALM
	var t:=float(_actor.get(&"elapsed"))
	var clip:String=_actor.get(&"clip")
	var dt:=t-_last_time
	if clip!=_last_clip:
		dt=maxf(.0,delta)*float(_actor.get(&"tempo"))
	elif dt<.0 and clip in ["Walk","Run","Rest","Idle"]:
		dt+=float(_actor.get(&"duration"))
	var fresh:=_last_time<.0 or dt>.18 or dt<-.0001
	# Distinct clearances for the thigh swinging back and the hand coming
	# down on the same side. The lower bulb can swing along the belt arc.
	var press:=smoothstep(-.046,.093,-thigh.z)
	var pass_hand:=smoothstep(.018,.182,-wrist.z)*smoothstep(-.296,-.201,-wrist.x)
	var lift:=Vector2(.055-.061*pass_hand+.006*press,.04+.073*press+.037*pass_hand)
	var impulse:=Vector2(.32*(thigh.x-.135),-.086*thigh.z)
	var target:=lift+impulse.limit_length(.012)
	if fresh:
		_offset=target
		_velocity=Vector2.ZERO
	elif dt>.00001:
		var displacement:=_offset-target
		var slope:=_velocity+FREQUENCY*displacement
		var fall:=exp(-FREQUENCY*dt)
		_offset=target+(displacement+slope*dt)*fall
		_velocity=(_velocity-FREQUENCY*slope*dt)*fall
	elif _previous.distance_squared_to(target)>.000004:
		# Seeking or stepping through a paused animation.
		_offset=target
		_velocity=Vector2.ZERO
	_previous=target
	_last_time=t
	_last_clip=clip
	# Push out on contact. Let gravity and damping control the return.
	_offset.x=clampf(_offset.x,lift.x-.031,lift.x+.008)
	_offset.y=clampf(_offset.y,lift.y-.004,lift.y+.039)
	var down:=Vector3(_offset.x,-sqrt(maxf(.0001,REACH*REACH-_offset.length_squared())),-_offset.y)
	var swing:=Basis(Quaternion(REST.normalized(),down.normalized()))
	applied=hips*Transform3D(swing,BELT-swing*BELT)
	if clip=="Fall":
		# Roll the vessel off the flank without detaching the belt knot.
		var settle:=smoothstep(.24,.381,t/maxf(.001,float(_actor.get(&"duration"))))
		var pivot:=applied*BELT
		var tilt:=Basis(Vector3.UP,.67*settle)*Basis(Vector3.RIGHT,-.43*settle)
		applied=Transform3D(tilt,pivot-tilt*pivot)*applied
	rig.set_bone_global_pose(_flask,applied*_home)
