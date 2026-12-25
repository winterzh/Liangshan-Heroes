extends Node3D
## 任务平面以逻辑像素为单位。每个可用地点只在首次入镜时沿地形采样，
## 两侧各宽八厘米的网带供像素着色器描边。视角和时钟均不会重建网格。
const Surface = preload("res://chronicle/terrain/landform.gd")
const GILT = preload("res://chronicle/interface/doorstep90.gdshader")
const SECTIONS := 288
const EDGE := 0.08

var _items := {}
var _stamp := 0


func _conform(region, center: Vector2, reach: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	for j in SECTIONS+1:
		var fraction := float(j) / SECTIONS
		var outward := Vector2.from_angle(fraction*TAU)
		for k in 2:
			var p := (center + outward*reach)/Surface.SCALE + outward*((2*k-1)*EDGE)
			vertices.append(Vector3(p.x,region.ground(p)+.038,p.y))
			uv.append(Vector2(fraction,k))
	var source := []
	source.resize(Mesh.ARRAY_MAX)
	source[Mesh.ARRAY_VERTEX] = vertices
	source[Mesh.ARRAY_TEX_UV] = uv
	var ribbon := ArrayMesh.new()
	ribbon.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, source)
	return ribbon


func bind(pen) -> void:
	name = "酒望门前"
	pen.eye.region.add_child(self)
	pen.visibility_changed.connect(_hud.bind(pen))
	_hud(pen)


func _hud(pen) -> void:
	visible = pen.is_visible_in_tree()


func mark(key: String, center: Vector2, reach: float, ink: Color, hovered: bool) -> void:
	if not _items.has(key):
		var shape := MeshInstance3D.new()
		var pigment := ShaderMaterial.new()
		pigment.shader = GILT
		shape.name = key
		shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shape.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		shape.material_override = pigment
		shape.mesh = _conform(get_parent(), center, reach)
		add_child(shape)
		_items[key] = {"surface":shape, "pigment":pigment, "tint":Color.TRANSPARENT, "hot":false}
	var entry: Dictionary = _items[key]
	if entry.tint != ink or entry.hot != hovered:
		entry.hot = hovered
		entry.tint = ink
		entry.pigment.set_shader_parameter("attention", 1. if hovered else 0.)
		entry.pigment.set_shader_parameter("ink", ink)
	entry.stamp = _stamp


func finish() -> void:
	for entry: Dictionary in _items.values():
		entry.surface.visible = entry.stamp == _stamp
	_stamp += 1
