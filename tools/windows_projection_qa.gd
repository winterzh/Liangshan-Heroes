extends SceneTree
## Compare culling and slope shortcuts to full projections at fractional positions,
## exact rectangle edges, height seams and the four borders of a restored grid.
var comparisons := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var battle = load("res://scripts/battle.gd").new()
	var field = load("res://scripts/liangshan_height.gd").new()
	var level = load("res://scripts/game_map.gd").new()
	battle.map = level
	var rng := RandomNumberGenerator.new()
	rng.seed = 280051
	for style in ["no_height", "level", "seam", "rolling"]:
		field.width = 23
		field.height = 17
		var values := PackedFloat32Array()
		for y in field.height:
			for x in field.width:
				var elevation := 0.0
				if style == "level": elevation = 96.0
				if style == "seam" and x > 6 and y < 10: elevation = 7.325
				if style == "rolling": elevation = rng.randf_range(0.0, 96.0)
				values.append(elevation)
		field.samples = values
		level.height_field = null if style == "no_height" else field
		for i in 4096:
			var p := Vector2(rng.randf_range(-64.0, 800.0), rng.randf_range(-64.0, 590.0))
			if i < 1024:
				p = Vector2((i % 32) * 32, floori(i / 32.0) * 32) + Vector2((i % 3 - 1) * 8.0, 0.0)
			var dx: float = (level.height_at(p + Vector2(8, 0)) - level.height_at(p - Vector2(8, 0))) / 16.0
			var dy: float = (level.height_at(p + Vector2(0, 8)) - level.height_at(p - Vector2(0, 8))) / 16.0
			var expected := Transform2D(Vector2(1.0 - dx, -dx), Vector2(-dy, 1.0 - dy), Vector2.ZERO)
			if level.ground_basis(p) != expected:
				push_error("Ground basis mismatch: %s %s" % [style, p])
				quit(1)
				return
			comparisons += 1
			var screen: Vector2 = level.project(p)
			var size := Vector2(650.0, 500.0)
			var anchor := screen - size * 0.5
			for point in [anchor, screen, screen - size, screen - Vector2(0, size.y),
					screen - Vector2(size.x, 0), screen + Vector2(0.0, 0.01), Vector2(-100, 50)]:
				battle._unit_draw_rect = Rect2(point, size)
				for lite in [false, true]:
					battle._lite_fx = lite
					var full: bool = not lite or battle._unit_draw_rect.has_point(screen)
					if battle.unit_visual_active(p) != full:
						push_error("Culling mismatch: %s %s" % [style, p])
						quit(1)
						return
					comparisons += 1
	battle.free()
	level.free()
	print("PROJECTION_MATCH ", comparisons)
	quit(0)
