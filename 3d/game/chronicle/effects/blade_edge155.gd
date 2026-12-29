extends RefCounted
## 刃光、格挡和命中火星共用刀刃外弧。所有位置都在蒙皮的绑定空间。
## 刀尖朝 +E 回弯，开锋在 -E 一侧，不能沿握把延长线或内弧画到刀尖。
const March = preload("res://chronicle/ensemble/motion74.gd")
const Grasp = preload("res://chronicle/ensemble/presence/grasp.gd")

# 由 shape77_arms.Workshop.dao、equipment.sidearm 和 props.paired 的刃口采样。
# 各列为沿刀身的长度比例、沿 E 的偏移（毫米），柄和护手不算在刀身内。
const STATIONS := [.03, .20, .48, .72, .84, .92, .965, 1.]
const OFFSET_MM := {
	"wu_song": [-32.42, -32.72, -27.89, -12.10, 12.08, 41.01, 63.85, 85.],
	"hu_sanniang": [-26.46, -26.70, -15.76, 6.67, 28.75, 50.91, 68.54, 85.],
	"twin": [-33.49, -35.62, -31.52, -13.15, 10.23, 50.54, 72.76, 85.],
	"dai_zong": [-24.45, -20.21, .84, 33.84, 58.01, 85.40, 103.88, 120.],
	"chao_gai": [-37.57, -40.41, -37.43, -14.23, 5.60, 42.22, 81.61, 120.],
	"yang_zhi": [-25.85, -28.37, -18.53, 10.69, 39.01, 71.18, 96.46, 120.],
	"jiang_menshen": [-39.33, -41.55, -44.02, -31.43, -13.67, 24.05, 70.93, 120.],
	"liu_tang": [-29.29, -34.90, -26.55, 1.16, 29.44, 64.41, 92.99, 120.],
	"blade": [-27.44, -31.70, -27.98, -3.82, 22.34, 72.50, 102.82, 120.],
}
static var _profiles: Dictionary = {}

static func reduced_guard(role: String, model: String) -> bool:
	return role in ["guard", "imperial"] and (model.ends_with("_field") or model.ends_with("_far"))

static func _guard() -> PackedVector3Array:
	# 旧军士两档简模以长兵器的握轴为准。取 river155_standard.army_section
	# 四个菱形截面的外角，按护手前 15 cm、两处弯折和刀尖分段。
	if _profiles.has("army"): return _profiles.army
	var center: Vector3 = Grasp.POLE[0]
	var along: Vector3 = Grasp.POLE[1].normalized()
	var across := along.cross(Vector3.RIGHT).normalized()
	var root := center + along * .19 - across * .036
	var mid := center + along * .66 - across * .016
	var bend := center + along * .842 + across * .034
	var tip := center + along * .92 + across * .1186
	_profiles.army = PackedVector3Array([root, root.lerp(mid, .31), mid, bend, tip])
	return _profiles.army

static func blade_frame(twin: bool, left := false, long_hilt := false) -> Transform3D:
	var grip: Array = Grasp.HANDLE if twin else Grasp.HILT
	var side := Vector3(-1., 1., 1.) if left else Vector3.ONE
	var center: Vector3 = grip[0] * side
	var along: Vector3 = (grip[1] * side).normalized()
	var across := along.cross(Vector3.RIGHT).normalized()
	var socket := .141 if twin else (.36 if long_hilt else .19)
	var length := (.643 * (.9 if left else 1.)) if twin else .73
	return Transform3D(Basis(along * length, across, along.cross(across)), center + along * socket)

static func points(role: String, twin: bool, left := false, reduced := false) -> PackedVector3Array:
	if reduced: return _guard()
	var chart := role if OFFSET_MM.has(role) else ("twin" if twin else "blade")
	var long_hilt := not twin and March.leader(role) in ["liu_tang", "li_jun", "guan_zhanzi"]
	var key := chart + ("_long" if long_hilt else ("_left" if left else ""))
	if _profiles.has(key): return _profiles[key]
	var frame := blade_frame(twin, left, long_hilt)
	var profile := PackedVector3Array()
	for i in STATIONS.size():
		var depth: float = OFFSET_MM[chart][i] * .001
		profile.append(frame * Vector3(STATIONS[i], depth, .0))
	_profiles[key] = profile
	return profile

# 攻速增益的短光只沿刃腹拉开。保留原来沿刀柄量出的长度。
static func from_grip(role: String, twin: bool, reach: float, reduced := false) -> Vector3:
	var profile := points(role, twin, false, reduced)
	var grip: Array = Grasp.POLE if reduced else (Grasp.HANDLE if twin else Grasp.HILT)
	var along: Vector3 = grip[1].normalized()
	var at := along.dot(grip[0]) + reach
	for i in range(1, profile.size()):
		var end := along.dot(profile[i])
		if at <= end:
			var begin := along.dot(profile[i - 1])
			return profile[i - 1].lerp(profile[i], clampf((at - begin) / (end - begin), .0, 1.))
	return profile[-1]
