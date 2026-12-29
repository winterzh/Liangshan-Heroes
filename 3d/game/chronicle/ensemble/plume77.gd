extends SkeletonModifier3D
## Marked lances and the temporary field-rest grip. The late joint follows the held shaft,
## including the hand-off between two animations, mounts and camera detail.
## The source Hilt and Ritual animation tracks stay intact.
const MODELS := {
	"linchong": 1, "linchong_field": 1, "linchong_far": 1,
	"ensemble/lu_junyi": 2, "ensemble/lu_junyi_field": 2, "ensemble/lu_junyi_far": 2,
	"ensemble/shi_wengong": 3, "ensemble/shi_wengong_field": 3, "ensemble/shi_wengong_far": 3,
}
# Local bind axis and collar, 1.094 metres from the right-hand grip.
const AXIS := Vector3(-0.10589389453, -0.61138739106, 0.78421421892)
const KNOT := Vector3(-0.48284792062, 0.17614219418, 1.00593035550)
const SPRING := 17.0
var _actor: Node
var _role := 0
var rest_only := false
var _held := -1
var _silk := -1
var _shaft_bind: Transform3D
var _silk_rest: Transform3D
var _elapsed := -1.0
var _track := ""
var _last := Vector3.ZERO
var _speed := Vector3.ZERO
var _swing := Vector3.ZERO
var _aim := Vector3.DOWN
var _fall := Vector3.DOWN
var _radial := Vector3.RIGHT

static func supports(model: String, skeleton: Skeleton3D) -> bool:
	if not MODELS.has(model) or not skeleton:
		return false
	# GLTFDocument keeps extras on the original MeshInstance3D. Never read
	# back an entire mesh or rely on the order of imported surfaces.
	for i in skeleton.get_child_count():
		var part := skeleton.get_child(i)
		if not (part is MeshInstance3D and part.has_meta(&"extras")):
			continue
		var data: Variant = part.get_meta(&"extras")
		if data is Dictionary and data.get("plume77") == 1:
			return skeleton.find_bone(&"Hilt") >= 0 and skeleton.find_bone(&"Ritual") >= 0
	return false

func attach(actor: Node, skeleton: Skeleton3D, model: String, temporary := false) -> void:
	_actor = actor
	rest_only = temporary
	_role = 4 if temporary else MODELS[model]
	_held = skeleton.find_bone(&"Ritual")
	_silk = skeleton.find_bone(&"Hilt")
	_shaft_bind = skeleton.get_bone_global_rest(_held).affine_inverse()
	_silk_rest = skeleton.get_bone_global_rest(_silk)
	skeleton.add_child(self)

func show_silk(shown: bool) -> void:
	if not rest_only or active == shown:
		return
	_elapsed = -1.
	active = shown

func inherit(prior) -> void:
	# The new rig can be on a different skeleton instance. Copy the state,
	# never the reference to another actor or any of its local bone indices.
	if not prior or _role != prior._role or (rest_only and not prior.active):
		return
	_elapsed = prior._elapsed
	_track = prior._track
	_last = prior._last
	_speed = prior._speed
	_swing = prior._swing
	_aim = prior._aim
	_fall = prior._fall
	_radial = prior._radial

func _process_modification_with_delta(delta: float) -> void:
	var rig := get_skeleton()
	if not rig or _held < 0:
		return
	var skin := rig.get_bone_global_pose(_held) * _shaft_bind
	var grip := skin * KNOT
	var scale_x := skin.basis.x.length()
	var axis := skin.basis * AXIS
	var time := float(_actor.get(&"elapsed"))
	var clip: String = _actor.get(&"clip")
	# The practice staff has no tassel. Retract its knot and silk into the
	# wooden core on both the gallery routine and the baked Field/Rest track.
	if scale_x < .014 or axis.length_squared() < .0002 or (_role == 2 and (
			clip == "Rest" or (clip == "Idle" and _actor.get(&"presence") != null))):
		var small := Basis.IDENTITY.scaled(Vector3.ONE * maxf(.0001, .005 * scale_x))
		rig.set_bone_global_pose(_silk, Transform3D(small, grip - small * KNOT) * _silk_rest)
		_elapsed = -1.
		return
	# The actor runs a manual animation clock. Paused scenes, view culling and
	# frozen actors must never keep integrating from wall-clock time.
	var dt := time - _elapsed
	var fresh := _elapsed < .0
	if clip != _track:
		dt = maxf(.0, delta) * float(_actor.get(&"tempo"))
	elif dt < .0 and (clip == "Idle" or clip == "Run" or clip == "Walk" or clip == "Rest"):
		var duration := float(_actor.get(&"duration"))
		if _elapsed > duration * .78 and time < duration * .22:
			dt += duration
	if bool(_actor.get(&"paused")):
		dt = .0
	if fresh or dt > .19 or dt < -.0001 or grip.distance_squared_to(_last) > .79:
		fresh = true
	var basis := rig.global_basis
	var gravity := Vector3.DOWN
	if absf(basis.determinant()) > 1.e-9:
		gravity = (basis.inverse() * Vector3.DOWN).normalized()
	if fresh or dt > .00001:
		_settle(grip, axis.normalized(), gravity, dt, fresh)
	elif grip.distance_squared_to(_last) > .00000025:
		# An explicit seek can change the shaft without advancing the clock.
		_settle(grip, axis.normalized(), gravity, .0, true)
	_elapsed = time
	_track = clip
	_last = grip
	# The root is a hidden round knot. Use a minimum rotation to the falling
	# tangent. The shaft's own roll cannot wind the rigid tip into a spike.
	var rotation := Basis(Quaternion(Vector3.DOWN, _fall)).scaled(Vector3.ONE * scale_x)
	rig.set_bone_global_pose(_silk, Transform3D(rotation, grip - rotation * KNOT) * _silk_rest)

func _settle(grip: Vector3, axis: Vector3, gravity: Vector3, dt: float, fresh: bool) -> void:
	if fresh:
		_speed = Vector3.ZERO
		_swing = Vector3.ZERO
		_aim = gravity
	else:
		var sample := ((grip - _last) / dt).limit_length(10.)
		var change := (sample - _speed) * (1. - exp(-20. * dt))
		_speed += change
		var drag := (-.138 * _speed - .011 * change / dt).slide(gravity).limit_length(.91)
		var goal := (gravity + drag).normalized()
		# Analytic critically damped step, stable at the distant update rate.
		var displacement := _aim - goal
		var tangent := _swing + SPRING * displacement
		var decay := exp(-SPRING * dt)
		_aim = (goal + (displacement + tangent * dt) * decay).normalized()
		_swing = (_swing - SPRING * tangent * dt) * decay
	# Keep the soft bunch clear of the cutting end, including the forked ji.
	var projection := clampf(_aim.dot(axis), -.78, .43)
	var radial := _aim.slide(axis)
	var prior := _radial.slide(axis)
	if radial.length_squared() < .001:
		radial = prior if prior.length_squared() > .001 else Vector3.RIGHT.slide(axis)
	radial = radial.normalized()
	if not fresh and prior.length_squared() > .001:
		prior = prior.normalized()
		var angle := atan2(axis.dot(prior.cross(radial)), prior.dot(radial))
		radial = prior.rotated(axis, clampf(angle, -15. * dt, 15. * dt))
	_radial = radial
	_fall = axis * projection + radial * sqrt(1. - projection * projection)
