extends Node3D
## 人物志只在预览招式时创建此节点。所有坐标均在演武台本地空间，
## 由外层 Study 驱动骨架时间和整体缩放，往回拖动也只绘制指定的一帧。
const Brushes = preload("res://chronicle/effects/arts/brushes.gd")
const Craft = preload("res://chronicle/effects/craft.gd")
const Willow = preload("res://chronicle/effects/willow.gdshader")
const Halo = preload("res://chronicle/effects/arts/halo.gdshader")

var v := Brushes.new()
var stage: Dictionary
var host: Dictionary
var orbs: Craft.Pool
var ribbons: Craft.Pool
var _painting := false
var _shown := 0


# 浪长、浪宽、峰高已随实例基向量缩放。排浪的后弯量则由 INSTANCE_CUSTOM
# 单独传入世界米数，须沿行进轴换算。涡线共用这个通道传弧度，不改变角度。
class StudioTides:
	extends "res://chronicle/effects/arts/tides.gd"

	func breaker(at: Vector3, forward: Vector3, span: float, width: float, height: float,
			bow: float, age: float, seed: float, tint: Color, alpha: float) -> void:
		var meters := (_pool.group.global_basis * forward.normalized()).length()
		super.breaker(at, forward, span, width, height, bow * meters, age, seed, tint, alpha)


func _ready() -> void:
	hide()
	# Tides 复用实战地表插值。平台顶面为零，四个高度样本即可覆盖整张平面。
	# 这里用演武台自身提供地表元数据，不创建 Battle、地图或第二套灯光。
	var floor_map := Image.create(2, 2, false, Image.FORMAT_RF)
	floor_map.fill(Color.BLACK)
	stage = {"cues":{"heights":ImageTexture.create_from_image(floor_map)},
		"battle":{"map":self, "outposts":false}}
	var viewer := get_parent().get_parent()
	var lighting = viewer.get("lighting") if viewer else null
	if lighting == null:
		lighting = {"solar":Vector3(-.609, .574, .548).normalized()}
	host = {"region":{"lighting":lighting}}
	# Craft.Pool 和 Brushes.Tray 统一用第 2 层，避开人物志水面倒影通道。
	# 实体由 Brushes 在首次使用各自器型时创建批次，后续技能和重播复用。
	v.tides = StudioTides.new()
	v.setup(self)
	orbs = Craft.Pool.new(self, Craft.bead(), Halo, 160)
	ribbons = Craft.Pool.new(self, Craft.crescent(), Willow, 24)


func reset() -> void:
	hide()
	_shown = 0
	_painting = false
	if not orbs:
		return
	# 也处理提交前中止的笔触。空批次会撤下旧实例、清除绸带端点和激活列表。
	for tray in v.active:
		tray.n = 0
	v.silk._pool.count = 0
	v.begin()
	v.new_stroke(false)
	v.commit()
	for pool: Craft.Pool in [orbs, ribbons]:
		pool.count = 0
		pool.commit()


func begin() -> void:
	if _painting:
		reset()
	v.begin()
	v.new_stroke(false)
	_painting = true


func commit() -> int:
	if not _painting:
		return _shown
	_painting = false
	v.commit()
	orbs.commit()
	ribbons.commit()
	# v.used 含线弧与被裁掉的笔触，v.submitted 只数器型批次。按实际可见实例计数。
	_shown = orbs.shown + ribbons.shown + v.silk._pool.shown + v.tides._pool.shown
	for tray in v.active:
		_shown += tray.shown
	visible = _shown > 0
	return _shown


func _at(p: Vector2, lift := .0) -> Vector3:
	return Vector3(p.x / 16., .018 + lift, p.y / 16.)


# 人物志镜头很近，保留低亮度下的色相，只把过亮的交叠高光逐渐压低。
func _heat(value: float) -> float:
	var peak := maxf(.0, value - .82)
	return clampf(value, .0, .82) + peak / (1. + .47 * peak)


func _orb(p: Vector3, tint: Color, size: float, heat := 1., alpha := 1.) -> void:
	if size < .008 or alpha < .005:
		return
	orbs.put(p, Basis.from_scale(Vector3.ONE * size), Color(tint, alpha / (1. + .48 * size)), 2., _heat(heat))


func _line(a: Vector3, b: Vector3, width: float, tint: Color, heat := 1., alpha := 1.) -> void:
	var diff := b - a
	var span := diff.length()
	if span < .01 or width < .002 or alpha < .005:
		return
	# 七棱锥适合远处的小火星。近看时按真实线宽取细锋，叠色随厚度收敛，
	# 相接的短线交由 Silks 连成一条，保留兵器转向又不会出现成排白柱。
	var stroke := (.009 + 1.62 * width) / (1. + 6.5 * width)
	var ink := Color(tint * (.48 + .32 * _heat(heat)), 1.)
	v.silk.ribbon(a, b, stroke, ink, .83 * alpha, 0, .37)


func _curve(center: Vector3, angle: float, r: float, tint: Color, tilt: float, alpha := 1., heat := 1.) -> void:
	if r < .08 or alpha < .005:
		return
	var pose := Basis(Vector3.UP, -angle) * Basis(Vector3.RIGHT, tilt) * Basis.from_scale(Vector3.ONE * r)
	ribbons.put(center, pose, Color(tint, alpha), .0, _heat(heat))
