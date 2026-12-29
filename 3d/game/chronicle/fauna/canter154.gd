extends RefCounted
## The regular locomotion blend has never seen the placed wrists or the
## saddle. Carry the last shown local rotations into the next preparation.
## MountedStrike and the casting handoff keep sole ownership of contact.
## Nothing here writes a clock, an attack target or a mount transform.
const TRAVEL:=["Idle","Walk","Run","Rest"]
const PREP:=["BasicStrike","Attack","Hurt","Cast"]
const LINKS:=["Spine","Chest","Neck","Head",
	"Clavicle.L","UpperArm.L","Forearm.L","Hand.L","Fingers.L","Thumb.L",
	"Clavicle.R","UpperArm.R","Forearm.R","Hand.R","Fingers.R","Thumb.R"]
var last:=""
var pace:=.0
var gallop:=.0
var _elapsed:=.0
var _blend:=.0
var _span:=.0
var _rig:Skeleton3D
var _bones:=PackedInt32Array()
var _shown:Array[Quaternion]=[]
var _exit:Array[Quaternion]=[]

func update(dt:float,speed:float,running:bool,initial:bool)->void:
	_elapsed+=dt
	var gain:=1. if initial else 1.-exp(-17.*dt)
	pace=lerpf(pace,speed,gain)
	gallop=lerpf(gallop,float(running),gain)
	if initial:
		last=""
		_span=.0

func finish(actor)->void:
	var body=actor.body
	var clip:String=body.clip
	var dt:=_elapsed
	_elapsed=.0
	if (clip not in TRAVEL and clip not in PREP) or actor.get("_handoff") or actor.get("_casting"):
		last=""
		_span=.0
		return
	var rig:Skeleton3D=body.rig
	if not is_instance_valid(_rig) or _rig!=rig:
		_rig=rig
		_bones.clear()
		for key:String in LINKS:
			_bones.append(rig.find_bone(key))
		_shown.resize(_bones.size())
	if not last.is_empty() and last!=clip:
		if last=="Rest" and clip in ["BasicStrike","Hurt"]:
			# Both poses use the player's own arms here. A second fade would
			# delay the wind-up and squeeze it into the last few frames.
			_span=.0
		elif clip in PREP:
			_span=.162 if clip=="Cast" else .125
		elif last in PREP:
			_span=.175
		else:
			_span=.246 if last=="Rest" or clip=="Rest" else .133
		_blend=.0
		_exit.assign(_shown)
	last=clip
	_blend+=dt
	# End any residual blend before the strike arc starts. This also covers
	# consecutive attacks with higher attack speed and entering mid-swing.
	if _blend<_span and clip in ["BasicStrike","Attack"]:
		var cursor:=float(body.elapsed)/maxf(.00001,body.duration)
		var contact:=1.-float(actor.u._hit_at)
		_blend=maxf(_blend,_span*cursor/maxf(.09,contact-.127))
	var fade:=_blend<_span
	var ratio:=smoothstep(.0,_span,_blend) if fade else 1.
	for i in _bones.size():
		var id:=_bones[i]
		var q:=rig.get_bone_pose_rotation(id)
		if fade:
			q=_exit[i].slerp(q,ratio).normalized()
			rig.set_bone_pose_rotation(id,q)
		_shown[i]=q
