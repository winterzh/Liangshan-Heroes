extends RefCounted
## Only instantiated when a visible rider separates from its mount. Keep
## the final riding pose, even when the next clip is a standing Fall. All
## trajectories are evaluated from absolute presentation time.
const Limb=preload("res://chronicle/terrain/porter.gd")
const FLANK:={"horse":.952,"camel":1.063,"elephant":1.237}
const LIFT:={"horse":.097,"camel":.137,"elephant":.188}
const LAND:={"horse":.951,"camel":.986,"elephant":1.029}
var start:Vector3
var hip_height:float
var position:=PackedVector3Array()
var rotation:Array[Quaternion]=[]
var hip:int
var spine:int
var left:Vector2i
var right:Vector2i
var seated:PackedVector3Array=[]

func _init(body:Node3D)->void:
	var sk:Skeleton3D=body.rig
	start=body.position
	hip=sk.find_bone("Hips")
	spine=sk.find_bone("Spine")
	left=Vector2i(sk.find_bone("Thigh.L"),sk.find_bone("Calf.L"))
	right=Vector2i(sk.find_bone("Thigh.R"),sk.find_bone("Calf.R"))
	hip_height=start.y+_height(body,sk)
	for i in [left.x,left.y,right.x,right.y]:seated.append(sk.get_bone_global_pose(i).basis.y.normalized())
	for i in sk.get_bone_count():
		rotation.append(sk.get_bone_pose_rotation(i))
		position.append(sk.get_bone_pose_position(i))

func _height(body:Node3D,sk:Skeleton3D)->float:
	var p:=sk.to_global(sk.get_bone_global_pose(hip).origin)
	return body.get_parent_node_3d().to_local(p).y-body.position.y

static func _tilt(sk:Skeleton3D,id:int,bend:Quaternion)->void:
	var parent:=sk.get_bone_parent(id)
	var axes:=sk.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion()
	var spin:=axes.inverse()*bend*axes
	sk.set_bone_pose_rotation(id,(spin*sk.get_bone_pose_rotation(id)).normalized())

func _pose(sk:Skeleton3D,t:float)->void:
	if t<.316:
		var fade:=smoothstep(.0,.316,t)
		for i in rotation.size():
			sk.set_bone_pose_rotation(i,rotation[i].slerp(sk.get_bone_pose_rotation(i),fade).normalized())
			sk.set_bone_pose_position(i,position[i].lerp(sk.get_bone_pose_position(i),fade))
	var roll:=smoothstep(.0,.415,t)*(1.-smoothstep(.43,.948,t))
	if roll>.0:
		_tilt(sk,spine,Quaternion(Vector3.BACK,-.379*roll)*Quaternion(Vector3.UP,.163*roll))
	# The near knee goes out first. Tuck the opposite shin behind the
	# rider, clear the cantle, then relax both legs into the landing clip.
	var open:=1.-smoothstep(.402,.799,t)
	if open>.0:
		var step:=smoothstep(.0,.233,t)
		var extend:=smoothstep(.202,.525,t)
		var reach:=Vector3(.791,-.198,.594).lerp(Vector3(.514,-.518,.783),extend)
		var kick:=Vector3(.519,-.755,-.375).lerp(Vector3(.256,-.907,-.338),extend)
		Limb._point(sk,left.x,seated[0].lerp(reach,step),open)
		Limb._point(sk,left.y,seated[1].lerp(kick,step),open)
	var swing:=1.-smoothstep(.624,.976,t)
	if swing>.0:
		var rise:=smoothstep(.0,.248,t)
		var clear:=smoothstep(.365,.714,t)
		var knee:=Vector3(-.791,.414,.493).lerp(Vector3(-.12,.372,.936),clear)
		var boot:=Vector3(-.579,-.362,-.76).lerp(Vector3(-.065,-.889,-.332),clear)
		Limb._point(sk,right.x,seated[2].lerp(knee,rise),swing)
		Limb._point(sk,right.y,seated[3].lerp(boot,rise),swing)

func place(body:Node3D,mount:Node3D,t:float)->void:
	var kind:String=mount.kind
	var root:=body.get_parent_node_3d()
	var out:=root.global_basis.inverse()*mount.global_basis.x
	out.y=.0
	out=out.normalized()*float(FLANK.get(kind,.95))
	out.y=-smoothstep(2.48,4.,t)*.93
	var land:float=LAND.get(kind,.951)
	var end:=land+.057
	if t>=end:
		body.position=out
		return
	var sk:Skeleton3D=body.rig
	_pose(sk,t)
	var side:=start.lerp(out,smoothstep(.038,.831,t))
	var apex:=.292
	var peak:=hip_height+float(LIFT.get(kind,.14))*smoothstep(.024,apex,t)
	# Accelerate through the drop. Round just the last 114 ms of ground
	# contact into the rebound that is already in the native animation.
	var u:=maxf(.0,(t-apex)/(land-apex))
	if t>land-.057:
		var left_over:=end-t
		u=1.-left_over*left_over/(.228*(land-apex))
	var native:=_height(body,sk)
	var floor_height:=lerpf(.202*body.scale.y,native,smoothstep(.794,.956,t))
	side.y=lerpf(peak,floor_height,u*u)-native
	body.position=side
