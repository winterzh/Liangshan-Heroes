extends RefCounted
## Additive correction for native field crossfades only. Sample the mixer first.
## Each invocation starts from the newly evaluated pose. No cached bones, animation
## edits or timing changes are needed.

const Anchor155 := preload("res://chronicle/ensemble/anchor155.gd")

static func supports(role: String, prior: String, target: String) -> bool:
	if role == "lu_zhishen":
		return prior in ["Attack", "Attack2"] and target in ["Earthstrike", "MountainSlam"]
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


static func _roll_grip(rig: Skeleton3D, joint: StringName, hand: StringName, grip: Vector3, degrees: float) -> void:
	var arm := rig.find_bone(joint)
	var wrist := rig.find_bone(hand)
	if arm < 0 or wrist < 0 or is_zero_approx(degrees):
		return
	var palm := rig.get_bone_global_pose(wrist) * (rig.get_bone_global_rest(wrist).affine_inverse() * grip)
	var axle := (palm - rig.get_bone_global_pose(arm).origin).normalized()
	_turn(rig, joint, axle, degrees)


static func _lift_grip(rig: Skeleton3D, right: bool, line: Vector3, weight: float, reach: float, sweep: bool) -> void:
	# Undo the sideways twist from the elbow lift around the wrist-to-palm
	# axis. This preserves both endpoints, the sleeve and the weapon plane.
	var hand := &"Hand.R" if right else &"Hand.L"
	var joint := rig.find_bone(hand)
	var rest := rig.get_bone_global_rest(joint)
	var frame := rig.get_bone_global_pose(joint) * rest.affine_inverse()
	var pivot := Anchor155.R if right else Anchor155.L
	var mirror := Vector3(1. if right else -1., 1., 1.)
	var reference := Anchor155.POLE.normalized() * mirror
	var axis := (pivot - rest.origin).normalized()
	var local := (frame.basis.inverse() * line).normalized()
	if local.slide(axis).length_squared() < .0001:
		return
	var roll := reference.slide(axis).signed_angle_to(local.slide(axis), axis)
	var ease := smoothstep(.0, .08, weight) * (1. - smoothstep(.95, 1., weight)) * reach
	# A newly caught staff can still face across a resting wrist. Bound
	# that initial turn by blend progress, independent of render cadence.
	var limit_roll := 220. * weight
	_turn(rig, hand, frame.basis * axis, clampf(rad_to_deg(roll) * ease, -limit_roll, limit_roll))
	# The two authoring meshes weight the four fingers differently. Read
	# the current grip rather than inferring it from the attack clock.
	var inv := rest.basis.inverse()
	var tilt := local.angle_to(axis) - reference.angle_to(axis)
	var delta := .0
	for bone: StringName in ([&"Fingers.R", &"Thumb.R"] if right else [&"Fingers.L", &"Thumb.L"]):
		var ix := rig.find_bone(bone)
		if ix < 0:
			continue
		var bind := rig.get_bone_global_rest(ix).basis
		var local_basis := rest.basis * Basis(rig.get_bone_pose_rotation(ix)) * bind.inverse()
		var q := local_basis.orthonormalized().get_rotation_quaternion()
		var spin := q.get_axis() * q.get_angle()
		var adjustment: Vector3
		if bone == &"Fingers.R" or bone == &"Fingers.L":
			var captured := -spin.x / 2.9 if right else (deg_to_rad(16.8) - spin.x) / .72
			var limit := deg_to_rad(31.5 if right else 20.5)
			# The reverse sweep crosses the bind angle in the opposite
			# direction. Let the front hand slide under the shaft here.
			var low := deg_to_rad(-14.) if sweep else .0
			delta = (clampf(tilt, low, limit) - clampf(captured, .0, limit)) * ease
			if is_zero_approx(delta):
				return
			adjustment = Vector3(-2.43, .78, -.41) if right else Vector3(-.75, -.45, -.08)
			var travel := Vector3.ZERO
			if right:
				# Only a third of the rear fingertips follow the finger bone.
				travel = Vector3(.0, -.0264, .0367) if sweep else Vector3(.0093, -.0387, .0289)
			elif sweep:
				adjustment = Vector3(-.54, -.32, -.057)
				travel = Vector3(.0123, .0103, .0086)
			if right or sweep:
				rig.set_bone_pose_position(ix, rig.get_bone_pose_position(ix) + inv * travel * delta)
		else:
			adjustment = Vector3(-.39, .25, -.136) if right else Vector3(-.35, -.95, -.18)
		spin += adjustment * delta
		var turn := Basis(spin.normalized(), spin.length()) if spin.length_squared() > 1e-12 else Basis.IDENTITY
		var result := inv * turn * bind
		rig.set_bone_pose_rotation(ix, result.orthonormalized().get_rotation_quaternion())


static func _release(weight: float, start: float) -> float:
	# Ease out of the hold, then keep following the moving attack rather
	# than braking to a stop on the last frame of the crossfade.
	var t := clampf((weight - start) / (1. - start), .0, 1.)
	return 1. - t * t * (2. - t)


static func _staff_lift(rig: Skeleton3D, weight: float, sweep: bool, anchor: Anchor155) -> void:
	# Draw the rear elbow past the butt first. The guiding wrist then
	# rolls around its own grip. Both palms stay on the shaft.
	var tool := rig.find_bone(&"Ritual")
	if tool < 0:
		return
	var r := rig.find_bone(&"Hand.R")
	var l := rig.find_bone(&"Hand.L")
	if r < 0 or l < 0:
		return
	var pole := rig.get_bone_global_pose(tool)
	var first := rig.get_bone_global_pose(r) * (rig.get_bone_global_rest(r).affine_inverse() * Anchor155.R)
	var last := rig.get_bone_global_pose(l) * (rig.get_bone_global_rest(l).affine_inverse() * Anchor155.L)
	var span := last - first
	var line := span.normalized()
	# A command can interrupt Rest -> attack before the left hand closes.
	# In that case the pole follows the rear grip until the hands converge.
	var free := .0
	if anchor:
		var shaft := (pole.basis * anchor.direction).normalized()
		anchor.staff_regrip = Vector3.ZERO
		# The palms may already be close together while one is still on
		# the wrong side of the weapon. Use alignment to measure reach.
		free = (1. - smoothstep(.50, .85, shaft.dot(line))) * (1. - smoothstep(.0, .85, weight))
		if free > .0:
			line = shaft.slerp(line, 1. - free).normalized()
			anchor.staff_regrip = line
	if sweep:
		# The back elbow only needs to lift as the angle closes. The
		# front cuff grazes the shaft later, when the hands come level.
		var elbow := rig.find_bone(&"Forearm.R")
		if elbow >= 0:
			var bend := (first - rig.get_bone_global_pose(elbow).origin).angle_to(line)
			var close := 1. - smoothstep(deg_to_rad(22.), deg_to_rad(48.), bend)
			var reach := smoothstep(.0, .35, weight) * (1. - smoothstep(.55, .95, weight))
			_roll_grip(rig, &"UpperArm.R", &"Hand.R", Anchor155.R, 36. * close * reach)
		var lead := smoothstep(.04, .48, weight) * (1. - smoothstep(.78, 1., weight))
		_roll_grip(rig, &"UpperArm.L", &"Hand.L", Anchor155.L, 7. * lead)
	else:
		var rear := smoothstep(.0, .32, weight) * (1. - smoothstep(.53, 1., weight))
		var front := smoothstep(.10, .46, weight) * (1. - smoothstep(.57, 1., weight))
		_roll_grip(rig, &"UpperArm.R", &"Hand.R", Anchor155.R, 41. * rear)
		_roll_grip(rig, &"Forearm.L", &"Hand.L", Anchor155.L, -26. * front)
		# At a shallow wrist angle the flat faces on the low-detail cuffs
		# meet the shaft. Hold the elbow up a little longer in that pose.
		var rear_angle := (first - rig.get_bone_global_pose(r).origin).angle_to(line)
		var clear := smoothstep(.0, .385, weight) * _release(weight, .615)
		clear = (52. * clear - 41. * rear) * (1. - smoothstep(deg_to_rad(51.), deg_to_rad(67.), rear_angle))
		_roll_grip(rig, &"UpperArm.R", &"Hand.R", Anchor155.R, clear)
	_lift_grip(rig, true, line, weight, 1., sweep)
	if free < 1.:
		_lift_grip(rig, false, line, weight, 1. - free, sweep)
	# Ritual is parented to Hand.R. Keep the edge in its original plane.
	rig.set_bone_global_pose(tool, pole)


static func apply(rig: Skeleton3D, role: String, prior: String, target: String, weight: float, anchor: Anchor155 = null) -> void:
	if not rig or weight <= .0 or weight >= 1. or not supports(role, prior, target):
		return
	if role == "lu_zhishen":
		_staff_lift(rig, weight, prior == "Attack2", anchor)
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
