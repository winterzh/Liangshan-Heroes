extends RefCounted
## 两个横轴记截面半径，两组颜色记相邻切线和取样时刻。酒股、绦尾共用一条弯管。
const Craft = preload("res://chronicle/effects/craft.gd")
const STREAM = preload("res://chronicle/trials/artifacts/wine_stream126.gdshader")

static func batch(host: Node3D, limit: int, links := 0) -> Craft.Pool:
	var channel := CylinderMesh.new()
	channel.top_radius = 1.
	channel.bottom_radius = 1.
	channel.height = 1.
	channel.radial_segments = 10
	channel.rings = 2
	channel.cap_top = false
	channel.cap_bottom = false
	var pool := Craft.Pool.new(host, channel, STREAM, limit)
	pool.group.name = "BrocadeTails" if links > 0 else "WineArcs"
	pool.group.extra_cull_margin = .35
	pool.group.material_override.render_priority = 2
	if links > 0:
		pool.group.material_override.set_shader_parameter("silk_step", 1. / links)
	return pool

static func lay(pool: Craft.Pool, path: PackedVector3Array, radii: PackedFloat32Array, phase: float, cloth := false) -> void:
	for i in range(1, path.size()):
		var a := path[i - 1]
		var b := path[i]
		var step := b - a
		if step.length_squared() < .00009:
			continue
		var axis := step.normalized()
		var x := axis.cross(Vector3.UP if absf(axis.y) < .98 else Vector3.RIGHT).normalized()
		var frame := Basis(x * radii[i - 1], step, x.cross(axis) * radii[i])
		var left := path[maxi(i - 2, 0)].direction_to(b)
		var right := a.direction_to(path[mini(i + 1, path.size() - 1)])
		left = ((axis if left.is_zero_approx() else left) + Vector3.ONE) * .5
		right = ((axis if right.is_zero_approx() else right) + Vector3.ONE) * .5
		var idx := pool.count
		if idx >= pool.maximum:
			pool.overflow += 1
			return
		var lead := phase if cloth else phase + (i - 1) * .077
		var tail := float(i - 1) / (path.size() - 1) if cloth else phase + i * .077
		pool.mesh.set_instance_transform(idx, Transform3D(frame, (a + b) * .5))
		# 这里传递的是编码后的切线，不使用 Pool.put 的颜色空间换算。
		pool.mesh.set_instance_color(idx, Color(left.x, left.y, left.z, lead))
		pool.mesh.set_instance_custom_data(idx, Color(right.x, right.y, right.z, tail))
		pool.count += 1
