extends RefCounted
## Additive correction for native field crossfades only. Sample the mixer first.
## Each invocation starts from the newly evaluated pose. No cached bones, animation
## edits, weapon transforms or timing changes are needed.

static func supports(role: String, prior: String, target: String) -> bool:
	if role == "zhu_tong":
		return prior == "Rest" and target in ["Walk", "Run"]
	if role == "li_ying":
		return target == "Attack" and prior in ["Walk", "Run"]
	return false


static func _turn(rig: Skeleton3D, bone: StringName, axis: Vector3, degrees: float) -> void:
	var joint := rig.find_bone(bone)
	if joint < 0:
		return
	var parent := rig.get_bone_parent(joint)
	if parent < 0:
		return
	var local_axis := (rig.get_bone_global_pose(parent).basis.inverse() * axis).normalized()
	var correction := Quaternion(local_axis, deg_to_rad(degrees))
	rig.set_bone_pose_rotation(joint, (correction * rig.get_bone_pose_rotation(joint)).normalized())


static func apply(rig: Skeleton3D, role: String, prior: String, target: String, weight: float) -> void:
	if not rig or weight <= .0 or weight >= 1. or not supports(role, prior, target):
		return
	var chest := rig.find_bone(&"Chest")
	if chest < 0:
		return
	var frame := rig.get_bone_global_pose(chest).basis * rig.get_bone_global_rest(chest).basis.inverse()
	var forward := frame.z.normalized()
	if role == "zhu_tong":
		# Roll the lower end of the resting spear past the outside of the
		# right boot, then clear the rising hem before returning to stride.
		var w := smoothstep(.0, .208, weight) * (1. - smoothstep(.67, 1., weight))
		var sweep := 8.6 if target == "Run" else 7.4
		_turn(rig, &"UpperArm.R", forward, -sweep * w)
		_turn(rig, &"Forearm.R", forward, -4.4 * w)
		_turn(rig, &"Hand.R", forward, -5. * w)
	elif role == "li_ying":
		# The lower limb of the bow has to pass the advancing knee before
		# the draw. Keep wrist position, string driver and arrow untouched.
		var w := smoothstep(.20, .416, weight) * (1. - smoothstep(.49, .70, weight))
		if w > .0:
			_turn(rig, &"Hand.L", forward, 5.6 * w)
