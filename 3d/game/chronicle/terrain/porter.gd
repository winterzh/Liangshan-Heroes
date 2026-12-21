extends RefCounted
## Two-bone contact layered over the animated stride. Resolve in skeleton coordinates so
## the cast can have different heights, ground offsets and facing. No gameplay writes.
const PALM:=.077

static func bone(person,which:String) -> Transform3D:
	var rig:Skeleton3D=person.body.rig
	var index:=rig.find_bone(which)
	return rig.global_transform*rig.get_bone_global_pose(index) if index>=0 else person.body.global_transform

static func shoulder(person) -> Vector3:
	var base:=bone(person,"UpperArm.L").origin
	var neck:=bone(person,"Neck").origin
	return neck.lerp(base,.77)+Vector3.UP*.079

static func _point(rig:Skeleton3D,index:int,aim:Vector3,weight:float) -> void:
	var initial:=rig.get_bone_global_rest(index).basis.orthonormalized()
	var next:=Quaternion(initial.y,aim.normalized())*initial.get_rotation_quaternion()
	var parent:=rig.get_bone_parent(index)
	if parent>=0:
		next=rig.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion().inverse()*next
	var rot:=rig.get_bone_pose_rotation(index)
	rig.set_bone_pose_rotation(index,rot.slerp(next,weight).normalized())

static func place(person,side:float,grip:Vector3,shouldering:bool,weight:=1.) -> float:
	if not person or not person.visible or not person.body or not person.body.rig:
		return -1.
	var actor=person.body
	if actor.clip not in ["Walk","Run","Idle","Rest"]:
		return -1.
	var rig:Skeleton3D=actor.rig
	var tail:=".L" if side>.0 else ".R"
	var upper:=rig.find_bone("UpperArm"+tail)
	var lower:=rig.find_bone("Forearm"+tail)
	var hand:=rig.find_bone("Hand"+tail)
	if mini(upper,mini(lower,hand))<0:
		return -1.
	var base:=rig.get_bone_global_pose(upper).origin
	var elbow:=rig.get_bone_global_pose(lower).origin
	var wrist:=rig.get_bone_global_pose(hand).origin
	var a:=base.distance_to(elbow)
	var b:=elbow.distance_to(wrist)
	if minf(a,b)<.06:
		return -1.
	var reach:=Vector3(-.172*side,.764,.624) if shouldering else Vector3(-.066*side,-.456,.889)
	reach=reach.normalized()
	var target:=rig.to_local(grip)-reach*PALM
	var dir:=target-base
	var d:=clampf(dir.length(),absf(a-b)+.015,a+b-.002)
	dir=dir.normalized()
	var pole:=Vector3(.576*side,-1.,-.147) if shouldering else Vector3(.523*side,-.746,-.735)
	# Flexion changes with the shoulder lift. The elbow follows its own arc, away from
	# the torso, while the wrist is held at the handle or at the flexible carrying pole.
	var across:=(pole-dir*dir.dot(pole)).normalized()
	var along:=(a*a+d*d-b*b)/(2.*d)
	elbow=base+along*dir+across*sqrt(maxf(.00001,a*a-along*along))
	wrist=base+dir*d
	_point(rig,upper,elbow-base,weight)
	_point(rig,lower,wrist-elbow,weight)
	_point(rig,hand,reach,weight)
	var fingers:=rig.find_bone("Fingers"+tail)
	if fingers>=0:
		_point(rig,fingers,Vector3(-.933*side,-.24,-.13),weight)
	var palm:=rig.global_transform*rig.get_bone_global_pose(hand)*(Vector3.UP*PALM)
	return palm.distance_to(grip)
