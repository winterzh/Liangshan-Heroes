extends RefCounted
## The interpolated terrain and raised walkable surfaces are shared by command
## markers and contact shading. Vessel decks intentionally use separate rules.
static func _bounds(cells:Rect2i)->Vector4:
	return Vector4(cells.position.x,cells.position.y,cells.end.x,cells.end.y)*2.

static func bind_surface(paint:ShaderMaterial,stage)->void:
	paint.set_shader_parameter("slopes",stage.cues.heights)
	var board=stage.battle.map
	var shore=board.get_meta("exercise_shore") if board.has_meta("exercise_shore") else null
	paint.set_shader_parameter("waterline",stage.battle.outposts or shore!=null)
	if shore:
		# These raised surfaces are not part of the sampled shore heightfield.
		var center:Vector2=shore.meters(shore.WIND)
		var radii:Array=shore.DAIS_RADII
		paint.set_shader_parameter("dais",Vector4(center.x,center.y,shore.DAIS_TOP,shore.RISER))
		paint.set_shader_parameter("radii",Vector3(radii[0],radii[1],radii[2]))
		paint.set_shader_parameter("bridge",_bounds(shore.BRIDGE))
		paint.set_shader_parameter("jetty",_bounds(shore.JETTY))
		paint.set_shader_parameter("deck_y",Vector2(shore.GROUND_BRIDGE,shore.DOCK_Y))
