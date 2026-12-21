extends RefCounted
## Short-range direct light for the strongest hot emitters. One flash per
## occurrence, no shadow atlas updates. Keep slots bound to the same event
## across frames so that overlapping casts do not move a light between units.
const SLOTS := 3
var now: Dictionary = {}
var bound := [0, 0, 0]
var lamps: Array[OmniLight3D] = []
var peak := 0

func setup(root: Node3D) -> void:
	for i in SLOTS:
		var lamp := OmniLight3D.new()
		lamp.hide()
		lamp.name = "ContactLamp" + str(i)
		lamp.shadow_enabled = false
		lamp.light_bake_mode = Light3D.BAKE_DISABLED
		lamp.light_indirect_energy = .0
		lamp.light_volumetric_fog_energy = .11
		lamp.light_specular = .7
		lamp.omni_attenuation = 1.42
		root.add_child(lamp)
		lamps.append(lamp)

func begin() -> void:
	now.clear()

func offer(e, brush) -> void:
	var age: float = e.age
	var gain := clampf(brush.lamp_power, 0., 1.6) * (1. - smoothstep(.23, .66, age))
	if gain < .19:
		return
	var p: Vector3 = brush.lamp_point
	var extent: float = brush.lamp_range
	var tint: Color = brush.lamp_hue
	if maxf(tint.r, maxf(tint.g, tint.b)) < .44:
		return
	var at := Vector2(p.x, p.z) * 16.
	p.y += .29
	var foot := p - Vector3.UP * extent
	if not brush.art.host.seen(at) or not brush.art.stage.eye.contains_effect(foot, foot, extent, .0, extent * 2.):
		return
	now[e.get_instance_id()] = [p, tint.lerp(Color.WHITE, .135), extent, gain]

func commit(art) -> void:
	var budget := clampi([1, 2, 3][art.host.quality] - maxi(0, art.lights - 1), 0, SLOTS)
	var n := 0
	for i in SLOTS:
		var lamp := lamps[i]
		var id: int = bound[i]
		var retain := now.has(id)
		if i < budget and not retain:
			var best := .0
			id = 0
			for k in now:
				if k in bound or now[k][3] <= best:
					continue
				best = now[k][3]
				id = k
		if i >= budget or not now.has(id):
			bound[i] = 0
			lamp.hide()
			continue
		var hint: Array = now[id]
		bound[i] = id
		lamp.position = hint[0]
		lamp.light_color = hint[1]
		lamp.omni_range = hint[2]
		lamp.light_energy = .98 * hint[3]
		lamp.show()
		n += 1
	peak = maxi(n, peak)
