extends RefCounted
## Chapter16 ground cargo after actual seizure; no additional save fields.
const Wheel = preload("res://chronicle/core/tribute_cart_wheel_visual.gd")
const BASE_BODY_SIZE := 48.1
static func receive_wheel_phase(cart, actor) -> bool:
	# The same cart keeps its visual wheel angle when loaded or relayed. The
	# receiver's previous vehicle must not supply this vehicle's spoke phase.
	if not is_instance_valid(cart) or not Wheel.enabled(actor) or cart.map != actor.map \
		or cart.battle != actor.battle or cart.key != "treasure_cart": return false
	var b = actor.battle
	if b == null or b.level == null or b.level.get_script().resource_path != "res://chronicle/core/levels/level1_huangnigang_short.gd": return false
	var index: Variant = actor.get_meta("carrying_tribute", -1)
	if not preload("res://chronicle/core/huangnigang_transport.gd").is_cart(index) or index >= b.level.bundles.size() \
		or b.level.bundles[index] != cart or b.level.cargo.get(index) != actor \
		or b.level._cargo_was_delivered(b, index): return false
	if cart.art_variant != "tribute_load_alpha_20260906" \
		or String(cart.setup_def.get("campaign_object", "")) != "tribute_load_alpha_20260906" \
		or cart.has_meta("campaign_environment_route") or not is_finite(cart._tribute_wheel_angle): return false
	actor._tribute_wheel_angle = fposmod(cart._tribute_wheel_angle, TAU)
	return true

static func place_from_carrier(cart, actor) -> bool:
	# A dying carrier also releases the same vehicle. Registration ownership
	# is separate from the live-body drawing gate; no terminal body is rendered.
	if not is_instance_valid(cart) or not Wheel.owns_registration(actor) \
		or not actor.has_meta("carrying_tribute") or cart.map != actor.map \
		or cart.battle != actor.battle or cart.key != "treasure_cart": return false
	var b = actor.battle
	if b == null or b.level == null or b.level.get_script().resource_path != "res://chronicle/core/levels/level1_huangnigang_short.gd": return false
	var raw_index: Variant = actor.get_meta("carrying_tribute", -1)
	if typeof(raw_index) != TYPE_INT: return false
	var index: int = raw_index
	if index < 0 or index >= b.level.bundles.size() or b.level.bundles[index] != cart \
		or b.level.cargo.get(index) != actor: return false
	var body_size: float = actor.radius * 3.7 * actor.visual_scale
	if not is_finite(body_size) or body_size <= 0.0: return false
	var delta:Vector2=Vector2(actor.velocity).normalized() if actor.get("velocity") is Vector2 else Vector2.ZERO
	if delta.length_squared()<.1:
		delta=Vector2(1.,0.) if not actor.face_left else Vector2(0.,1.)
	var contact:Vector2=actor.position+delta*11.5
	if not actor.map.is_open_world(actor.position, "land"): return false
	var position: Vector2 = actor.map.limit_displacement(actor.position, contact, "land")
	cart.position = position
	cart.z_index = clampi(1 + int(actor.map.project(position).y), 1, 3400)
	cart.animation_direction = actor.animation_direction
	cart.face_left = actor.face_left
	cart.visual_scale = body_size / BASE_BODY_SIZE
	cart._tribute_wheel_angle = actor._tribute_wheel_angle
	return true
