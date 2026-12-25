extends MeshInstance3D
## 一块与地形共享对角线的预警区域。圆拳、直冲和反击均以战斗给出的有效半径为界。
## 不采相机深度纹理，硬件深度测试让实体挡住地面。无投影、无光照或伤害回调。
const Land = preload("res://chronicle/terrain/landform.gd")
const PRESSURE = preload("res://chronicle/effects/duel_zone90.gdshader")
const PAD := 3
enum Mode { BLOW, CHARGE, COUNTER }
var _page := Rect2i()
var _surface: ShaderMaterial
var _hud: WeakRef
var _active := false


func bind(marks) -> void:
	name = "孟州近身预警"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_surface = ShaderMaterial.new()
	_surface.shader = PRESSURE
	material_override = _surface
	_hud = weakref(marks)
	marks.eye.region.add_child(self)
	marks.visibility_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var marks = _hud.get_ref()
	visible = _active and marks != null and marks.is_visible_in_tree()


func clear() -> void:
	if _active:
		_active = false
		hide()


func _terrain(span: Rect2i) -> void:
	if _page.encloses(span):
		return
	_page = span.grow(PAD)
	var region = get_parent()
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	var stride := _page.size.x + 1
	for j in _page.size.y + 1:
		for i in stride:
			var p := Vector2(_page.position.x+i, _page.position.y+j)
			verts.append(Vector3(p.x,region.ground(p) + .036,p.y))
			if j > 0 and i > 0:
				var d := j*stride+i
				indices.append_array(PackedInt32Array([d-stride-1,d-1,d-stride,d-stride,d-1,d]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = indices
	var patch := ArrayMesh.new()
	patch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh = patch


func reveal(start: Vector2, end: Vector2, radius: float, phase: float, tint: Color, style: Mode) -> void:
	var a := start/Land.SCALE
	var b := end/Land.SCALE
	var spread := radius/Land.SCALE
	var edge := Vector2.ONE*(spread+.56)
	var lo := Vector2i((a.min(b)-edge).floor())
	var hi := Vector2i((a.max(b)+edge).ceil())
	_terrain(Rect2i(lo,hi-lo))
	_surface.set_shader_parameter("ends",Vector4(a.x,a.y,b.x,b.y))
	_surface.set_shader_parameter("zone",Vector3(spread,clampf(phase,0.,1.),float(style)))
	_surface.set_shader_parameter("tint",tint)
	if not _active:
		_active = true
		_refresh()
