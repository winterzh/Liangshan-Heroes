extends RefCounted
## 暗器、机关与遁术。远处的单位只能从本次结算给出的可见落点取得。

const BOOK := {
	"bai_sheng_q": [.66, "青石弹换手抛起，玉色旋痕缠上弹身，出手后弧光与石屑逐跳减弱"],
	"bai_sheng_w": [1.02, "四角坠石扯开绳网，网心兜起又压下，蒙汗粉从绳眼腾起"],
	"bai_sheng_e": [.59, "习得时双足错步，闪避时滑脚急收，两步先后挑起足尘和翻滚的金叶"],
	"bai_sheng_r": [.86, "拉弓蓄石，重弹拖着短亮尾贯穿敌阵，沿途气旋逐段翻开卷起浮尘"],
	"bai_drug": [.93, "酒壶倾口泼出黄绿药酒，液珠迸开后化作贴地薄雾"],
	"zhu_gui_q": [.85, "火引沿酒痕分叉点燃，焦壳翘裂，飞炭从火舌里翻出"],
	"zhu_gui_w": [1.04, "两排岩牙自裂口翻起合拢，紫烟随碎石向坑心沉降"],
	"zhu_gui_e": [.91, "习得时青苇枯萎，出手时两股紫风携枯叶贴地扬起，回卷刀柄"],
	"zhu_gui_r": [1.42, "铜闩抽开，双折火门吐出流焰，门槛金光向前铺展，青焰推向外围"],
	"zhu_fu_q": [.74, "笔尖蘸墨，一笔顿挫贯穿，飞白随笔锋挑钩甩出墨滴"],
	"zhu_fu_w": [.92, "墨鬼睁眼浮起，两缕墨尾绞紧，封口纸横贴在鬼面上"],
	"zhu_fu_e": [1.04, "卷轴向两边铺开，墨浪翻成弧面，白纸顺浪脊立起护身"],
	"zhu_fu_r": [1.06, "朱印拽出交错铁环，墨链沿实际跳点逐段绷紧并扣上锁符"],
	"li_li_q": [.83, "判官晃铃引风，纸钱沿三股低空逆风打旋，被卷回铃前"],
	"li_li_w": [.94, "铜印翻底盖下，方折朱纹烙地，崩散甲片旋转落地"],
	"li_li_e": [.85, "习得时斗篷合肩，闪避时暗青披肩分层翻卷，碎灰沿衣边落下，回血时青光回扣"],
	"li_li_r": [1.17, "石壳沿红缝剥开，召唤处两翼舒展，石羽与余灰下坠"],
	"sun_xin_q": [.73, "雾凝箭身，斜钉落点的箭尾颤动，两股冷雾穿插散开"],
	"sun_xin_w": [.98, "双排幽蓝甲札错层扣拢，护甲余光沿四面贴地传开"],
	"sun_xin_e": [.58, "霜纹攀上钢鞭，减速触发时冰棱在脚边交错隆起，霜裂分叉外延"],
	"sun_xin_r": [1.44, "十二枚甲片绕盾逆转后停住，重盾随两次心跳回弹"],
	"gu_dasao_q": [1.07, "沿真实墙线绞起两股荆藤，交结处钻出尖刺与嫩叶"],
	"gu_dasao_w": [.75, "原处卷叶合身，落脚处压弯草丛，土屑随回弹溅开"],
	"gu_dasao_e": [.91, "双刀相叩发令，庄客现身处竖起竹旗，旗尾回甩"],
	"gu_dasao_r": [1.23, "木枝擎起虎爪叶冠，受击处落下三痕青芒"],
	"zhang_qing_cai_q": [.58, "淬毒时箭尖拉丝，附伤溅起毒珠，减速生效时紫雾沿腿沉到脚边"],
	"zhang_qing_cai_w": [.9, "药草逆卷入风，双股瘴气贴地贯穿，夹着毒叶上下翻滚"],
	"zhang_qing_cai_e": [.88, "竹桩震土立起，折弩与棘轮全程运作，按实际射击喷出毒针"],
	"zhang_qing_cai_r": [1.51, "毒荚涨裂掀开花瓣，种粒向外抛洒，分层瘴云落地沉降"],
	"sun_erniang_q": [.59, "双刀错锋结霜，细屑沿刃剥落，命中处窜起短促冰焰"],
	"sun_erniang_w": [.86, "寒镖旋入落点碎裂，长短冰片先溅起再贴地滑行"],
	"sun_erniang_e": [1.12, "双手抖开寒衾，经纬交叠成护面，边缘结晶后向外舒展"],
	"sun_erniang_r": [1.49, "双刀引出六道分叉霜骨，冰咒钉地时尖端撑起冰肋，碎晶悬停后隐入冻域"],
	"wang_dingliu_q": [.74, "两端铜扣放电，折线电索螺旋缩紧，余电在扣间跳动"],
	"wang_dingliu_w": [1.04, "双极转动激发弓形磁线，场内铁针先偏转再齐指前方"],
	"wang_dingliu_e": [.77, "电魅在落点跳动蓄势，放电时沿五股分叉电弧甩出残影"],
	"wang_dingliu_r": [1.09, "弓弦劈开镜缝，电光拉出第二张弓，在真实分身处合弦"],
	"yu_baosi_q": [.83, "大旗倒卷，旗绸与卷叶沿最远命中收束，脚下旋风沿实际位移贴地回旋"],
	"yu_baosi_w": [6.0, "两柄旗钩绕身错高飞旋，钩尖按灼烧节拍吐出紫焰"],
	"yu_baosi_e": [.89, "令旗顺风压低，脚下疾流向前铺出三列起伏的燕尾旗纹"],
	"yu_baosi_r": [1.34, "沿墙线升起对称盾枪，镜面逐扇翻正，中军旗带亮两翼"],
	"shi_qian_q": [.97, "短刃钉住暗径尽头，金色麻索贴地抖直，沿途绳套收紧"],
	"shi_qian_w": [.49, "短匕反握闪过窄锋，吸血生效时一缕赤色血气回收至刀柄"],
	"shi_qian_e": [.84, "披巾折入黑烟，只在消失处留下飘落的羽毛与空衣残影"],
	"shi_qian_r": [1.15, "鼓面振开蒙面刃影，受击敌将身侧掠过一道鬼刃"],
}

const Marks = preload("res://chronicle/effects/arts/strike_marks84.gd")
const UP := Vector3.UP
const INK := Color("302742")
const JADE := Color("92ebbd")
const GOLD := Color("ffc873")
const CHALK := Color("fff1cf")
const COPPER := Color("b57e52")
const MOSS := Color("749a45")
const VERMILION := Color("ff6348")
const MAUVE := Color("c49aff")
const HAZE := Color("7863a6")
const IRON := Color("7897b6")
const MIST := Color("a5ceef")
const FROST := Color("cff8ff")
const GLACIER := Color("5db9f4")
const SAP := Color("bde953")
const VOLT := Color("80daff")
# 人物志的演武台斜向。固定在场景里，环视时仍可观察帷幕背面与器物纵深。
const ACROSS := Vector3(.882948, 0.0, -.469472)
const NEAR := Vector3(.469472, 0.0, .882948)


# 人物志的落点小景。不经此处变换手部握点，绳结、晶枝、落石仍共用原来的端点和时序。
# 锚点、横向半径与高度按招式单独取值，不改 e.target，不会影响下一次拖动或实战。
class StageMark:
	var ink
	var origin:Vector3
	var foot:Vector3
	var radius:float
	var lift:float

	func _init(brush, source:Vector3, target:Vector3, spread:float, rise:float) -> void:
		ink = brush
		origin = source
		foot = target
		radius = spread
		lift = rise

	func point(p:Vector3) -> Vector3:
		return foot + (p - origin) * Vector3(radius, lift, radius)

	func axis(angle:float) -> Vector3:
		return ink.axis(angle)

	func ground(p:Vector3, h:float) -> Vector3:
		return ink.ground(p, h)

	func item(key:String, p:Vector3, dir:Vector3, size:float, c:Color, alpha:float, roll:float = .0) -> void:
		ink.item(key, point(p), dir, size * radius, c, alpha, roll)

	func prop(key:String, p:Vector3, frame:Basis, c:Color, alpha:float) -> void:
		ink.prop(key, point(p), frame.scaled(Vector3(radius, lift, radius)), c, alpha)

	func glow(p:Vector3, size:float, c:Color, alpha:float, heat:float = 1.0) -> void:
		ink.glow(point(p), size * radius, c, alpha, heat)

	func line(a:Vector3, b:Vector3, width:float, c:Color, alpha:float, heat:float = 1.0) -> void:
		ink.line(point(a), point(b), width * radius, c, alpha, heat)

	func ribbon(a:Vector3, b:Vector3, width:float, c:Color, alpha:float, mode:int, phase:float) -> void:
		ink.ribbon(point(a), point(b), width * radius, c, alpha, mode, phase)

	func puff(p:Vector3, size:float, c:Color, alpha:float, mode:int, phase:float) -> void:
		ink.puff(point(p), size * radius, c, alpha, mode, phase)


func draw(v, e, u:float) -> void:
	match e.id:
		"bai_sheng_q": _marble(v, e, u)
		"bai_sheng_w": _snare(v, e, u)
		"bai_sheng_e": _scurry(v, e, u)
		"bai_sheng_r": _sling(v, e, u)
		"bai_drug": _laced_wine(v, e, u)
		"zhu_gui_q": _kindling(v, e, u)
		"zhu_gui_w": _maw(v, e, u)
		"zhu_gui_e": _wither(v, e, u)
		"zhu_gui_r": _gate(v, e, u)
		"zhu_fu_q": _brush(v, e, u)
		"zhu_fu_w": _gag(v, e, u)
		"zhu_fu_e": _scroll(v, e, u)
		"zhu_fu_r": _shackle(v, e, u)
		"li_li_q": _death_knell(v, e, u)
		"li_li_w": _impression(v, e, u)
		"li_li_e": _mantle(v, e, u)
		"li_li_r": _gargoyle(v, e, u)
		"sun_xin_q": _mist_arrow(v, e, u)
		"sun_xin_w": _lamellar(v, e, u)
		"sun_xin_e": _hoarfrost(v, e, u)
		"sun_xin_r": _borrowed_life(v, e, u)
		"gu_dasao_q": _bramble(v, e, u)
		"gu_dasao_w": _grass_step(v, e, u)
		"gu_dasao_e": _retainers(v, e, u)
		"gu_dasao_r": _tiger_crown(v, e, u)
		"zhang_qing_cai_q": _venom(v, e, u)
		"zhang_qing_cai_w": _miasma(v, e, u)
		"zhang_qing_cai_e": _poison_post(v, e, u)
		"zhang_qing_cai_r": _seed_burst(v, e, u)
		"sun_erniang_q": _cold_flame(v, e, u)
		"sun_erniang_w": _ice_dart(v, e, u)
		"sun_erniang_e": _coverlet(v, e, u)
		"sun_erniang_r": _bone_freeze(v, e, u)
		"wang_dingliu_q": _electric_fetter(v, e, u)
		"wang_dingliu_w": _lodestone(v, e, u)
		"wang_dingliu_e": _sprite(v, e, u)
		"wang_dingliu_r": _split_bow(v, e, u)
		"yu_baosi_q": _vortex(v, e, u)
		"yu_baosi_w": _burning_hooks(v, e, u)
		"yu_baosi_e": _tailwind(v, e, u)
		"yu_baosi_r": _mirror_guard(v, e, u)
		"shi_qian_q": _tripwire(v, e, u)
		"shi_qian_w": _backhand(v, e, u)
		"shi_qian_e": _vanish(v, e, u)
		"shi_qian_r": _night_march(v, e, u)
	Marks.draw(v, e)


static func _out(t:float) -> float:
	var k := 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - k * k * k


static func _fade(t:float, start:float = .46) -> float:
	return 1.0 - smoothstep(start, 1.0, t)


static func _hop(a:Vector3, b:Vector3, t:float, height:float) -> Vector3:
	return a.lerp(b, t) + UP * (4.0 * height * t * (1.0 - t))


# 同样的木料做弓臂与门柱，用实际杆径，不随杆长同比缩细。
static func _timber(v, a:Vector3, b:Vector3, diameter:float, c:Color, alpha:float) -> void:
	var rod := b - a
	if rod.length_squared() < .0001: return
	var axis := rod.normalized()
	var x := (UP if absf(axis.y) < .999 else Vector3.FORWARD).cross(axis).normalized()
	var scale_xy := diameter / .032
	v.prop("club", a.lerp(b, .5), Basis(x * scale_xy, axis.cross(x) * scale_xy, rod), c, alpha)


# 白胜。弹射首个目标可能在选点以外，不能拿选点充作受击单位。
func _marble(v, e, u:float) -> void:
	if e.phase == "cast":
		if not e.studio:
			# 弹丸只有一颗。换手弧线由两掌定端点，旋痕在接住时向弹心收紧。
			var center:Vector3 = _hop(e.left, e.hand, u, .76) + e.dir * (.62 * sin(u * PI))
			var swell := sin(PI * u)
			v.item("stone", center, e.dir, .43, JADE, 1.0, u * 8.41)
			v.glow(center + UP * .13, .41, CHALK, .91)
			var start:float = maxf(.0, u - .44)
			var prev:Vector3 = _hop(e.left, e.hand, start, .76) + e.dir * (.62 * sin(start * PI))
			for j in 5:
				var x := lerpf(start, u, (j + 1) * .2)
				var p:Vector3 = _hop(e.left, e.hand, x, .76) + e.dir * (.62 * sin(x * PI))
				v.ribbon(prev, p, .12 + .043 * j, JADE, .46 + .11 * j, 0, u)
				prev = p
			var axis:Vector3 = (UP * .67 + e.side * .74).normalized()
			for i in 2:
				var phase := u * 5.69 + i * PI
				for j in 6:
					var a := phase + j * .41
					var ray:Vector3 = e.dir * cos(a) + axis * sin(a)
					var p := center + ray * (.26 + swell * (.48 - .054 * j))
					if j > 0: v.ribbon(prev, p, .063 + .033 * j, JADE if i else GOLD, .39 + .114 * j, 0, u)
					if j == 5: v.glow(p, .21, JADE if i else CHALK, .91)
					prev = p
			return
		var ball:Vector3 = _hop(e.left, e.hand, u, .48)
		v.item("stone", ball, e.dir, .29, JADE, 1.0, u * 6.2)
		v.glow(ball + UP * .1, .26, CHALK, .79)
		for i in 3:
			var t := maxf(0.0, u - .08 * i)
			v.line(_hop(e.left, e.hand, maxf(0.0, t - .08), .48), _hop(e.left, e.hand, t, .48), .056, JADE, 1.0 - .26 * i)
	elif e.phase == "release":
		var a:Vector3 = e.origin + UP * 1.16
		v.puff(a + e.dir * (.24 + u), .64 + u, JADE, .52 * _fade(u, .0), 1, u)
		if e.points.is_empty():
			v.item("stone", a + e.dir * _out(u) * 1.4 - UP * u * u, e.dir, .27, JADE, _fade(u, .0), 7.0 * u)
			return
		for i:int in e.points.size():
			var t := clampf((u - i * .137) / .132, 0.0, 1.0)
			if t <= 0.0 and i > 0: break
			var b:Vector3 = e.points[i] + UP * Marks.high(e, i, .91)
			if a.distance_to(b) > 24.0: a = b - e.dir * 1.7
			var power := Marks.strength(e, i)
			var h := .43 + power * .75
			var front := _hop(a, b, t, h)
			var alpha := power * _fade(u, .19 + i * .13)
			for j in 4:
				var x := t * j * .25
				v.ribbon(_hop(a, b, x, h), _hop(a, b, x + t * .25, h), .17 + j * .078, JADE, alpha * (.17 + j * .19), 0, u)
			if t < 1.0:
				var tangent := (b - a + UP * (4. * h * (1. - 2. * t))).normalized()
				v.item("stone", front, tangent, .45, JADE, 1.0, t * 8.0)
				v.glow(front, .49 + .32 * power, CHALK, .9)
				break
			var rebound := clampf((u - i * .137 - .132) * 3.1, .0, 1.0)
			if rebound < 1.0:
				v.glow(b, 1.21 * power, JADE, 1.0 - rebound)
				v.puff(b + UP * .28 * rebound, (1.04 + rebound) * power, CHALK, 1.0 - rebound, 0, rebound)
				for j in 2:
					var off:Vector3 = e.side * (j * 2.0 - 1.0) * rebound + UP * (rebound * (1.3 - 2.1 * rebound))
					v.item("chunk", b + off, UP + e.dir * j, .24, CHALK, alpha * (1.0 - rebound), 9.0 * rebound)
			a = b


func _snare(v, e, u:float) -> void:
	if e.studio and e.phase == "release":
		v = StageMark.new(v, e.target, e.pos - ACROSS * .87 + NEAR * .26, .49, .63)
	if e.phase == "cast":
		for i in 4:
			var end_knot:Vector3 = e.left.lerp(e.hand, i / 3.0)
			var weight:Vector3 = end_knot + e.dir * (.22 + u * .45) - UP * (.42 - u * u * .3 + .08 * (i % 2))
			v.line(end_knot, weight, .014 if e.studio else .047, GOLD, .77, .7)
			v.item("stone", weight, UP, .12 if e.studio else .21, COPPER, 1.0, i + u * 2.0)
	elif e.phase == "release":
		var reach:float = e.r * (.51 + .49 * _out(u * 4.8))
		var alpha := _fade(u, .62)
		var lift := 1.18 * sin(PI * minf(1.0, u * 1.78))
		# 共享绳结坐标，横纵绳在同一高度相交，四角共用坠石的真实落点。
		var knots := PackedVector3Array()
		for i in 4:
			for j in 4:
				var offset:Vector3 = (e.dir * (i - 1.5) + e.side * (j - 1.5)) * .471
				var d := offset.length_squared()
				var sway := sin(i * 2.3 + j * 1.28 + u * 5.7)
				offset *= 1.0 - (.11 - .069 * sway) * (1.0 - d)
				offset += (e.dir * sway + e.side * cos(j + 3.31 * u)) * (.067 * (1.0 - d))
				var h := .18 + (.19 + lift) * (1.0 - .86 * d) * (1.0 + .24 * sway)
				var knot:Vector3 = e.target + offset * reach + UP * h
				if d > .2: knot = v.ground(knot, h)
				var k := knots.size()
				if i > 0: v.ribbon(knots[k - 4], knot, .18, COPPER if j == 0 or j == 3 else GOLD, .89 * alpha, 6, u)
				if j > 0: v.ribbon(knots[k - 1], knot, .18, COPPER if i == 0 or i == 3 else GOLD, .89 * alpha, 6, u)
				if d > .9:
					v.item("stone", knot, offset, .53, COPPER, alpha, 5.4 * _out(u * 3.5))
					v.puff(knot, .72 + u, HAZE, alpha * .68, 1, u)
				elif d < .2:
					v.item("link", knot, offset, .45, GOLD, alpha, .39 * sway)
					var vapor := .52 if e.studio else 1.0
					v.puff(knot + UP * u * .71, (1.72 + u * 2.1 + .39 * sway) * vapor, MAUVE, alpha * .69, 1, u)
					v.ribbon(knot, e.target + UP * (.73 + .61 * lift), (.96 + u) * vapor, HAZE, alpha * .46, 1, u)
				knots.append(knot)


func _scurry(v, e, u:float) -> void:
	if e.phase != "passive": return
	if e.trigger == "evade" and not e.studio:
		# 先用脚跟蹭开一小撮尘，另一只脚晚半拍收住。尘和叶停留在闪避处。
		var flank:Vector3 = e.side if e.seed > .5 else -e.side
		for i in 2:
			var t := clampf((u - .255 * i) / (.74 - .03 * i), .0, 1.0)
			if t >= 1.0 or (i > 0 and t <= .0): continue
			var alpha := _fade(t, .49)
			var side := flank * (1.0 - 2.0 * i)
			var foot:Vector3 = v.ground(e.origin + side * .17 + e.dir * (.13 - .26 * i), .078)
			var drag:Vector3 = (side * (.73 - .21 * i) - e.dir * (.61 + .19 * i)).normalized()
			var crosswise := UP.cross(drag)
			var skid:Vector3 = v.ground(foot + drag * (.62 + .12 * i), .092)
			var kick := _out(t * 2.83)
			var heel := foot.lerp(skid, kick) + crosswise * (.083 * sin(PI * kick))
			v.ribbon(foot, heel, .39 + .13 * kick, COPPER, alpha * .85, 1, t)
			v.puff(heel + UP * (.056 + .21 * t), .53 + .52 * t, GOLD, .72 * alpha, 1, t)
			v.puff(heel + drag * (.23 * t) + crosswise * .12, .37 + .48 * kick, COPPER, .82 * alpha, 1, t)
			for j in (3 - i):
				var flight := clampf((t - .062 * j) * 1.14, .0, 1.0)
				var arc := 4.0 * flight * (1.0 - flight)
				var drift := (j - .94 + i * .54) * .37
				var landing:Vector3 = v.ground(skid + drag * (.26 + .17 * j) + crosswise * drift, .053)
				var p := foot.lerp(landing, flight * (1.66 - .66 * flight)) + UP * ((.36 + .17 * j + .14 * i) * arc)
				p += crosswise * (.097 * sin(flight * 7.8 + j) * arc)
				var blade := (drag + crosswise * (drift + .75 * sin(5.9 * flight + j)) + UP * (.72 - 1.41 * flight)).normalized()
				var vein := UP.cross(blade).normalized()
				var frame := Basis(vein * .81, blade.cross(vein) * .49, blade * (.34 + .061 * j))
				var roll := .87 * sin(8.37 * flight + j * 1.69 + i)
				var show := alpha * smoothstep(.0, .11, flight)
				v.prop("leaf", p, frame.rotated(blade, roll), Color("ffb533"), show)
				v.ribbon(p - frame.z * .42, p + frame.z * .42, .134, GOLD, .81 * show, 0, flight)
				v.glow(p + blade * .074, .24, GOLD, .87 * show * arc)
		return
	if e.trigger == "evade":
		var t := minf(1.0, u * 1.38)
		var side:Vector3 = e.side if e.seed > .5 else -e.side
		var toe:Vector3 = e.origin + UP * .12 + e.dir * .24
		var heel:Vector3 = toe - e.dir * .47 + side * .18
		var turn:Vector3 = heel + side * .87 - e.dir * .47 + UP * (.16 * sin(t * PI))
		var slip:Vector3 = turn + (side * .71 + e.dir * .82) * _out(t * 1.51)
		var fade := _fade(t, .36)
		v.line(toe, heel, .073, CHALK, fade)
		v.ribbon(heel, turn, .48, GOLD, .87 * fade, 0, t)
		v.ribbon(turn, slip, .39, CHALK, .71 * fade, 0, t)
		v.puff(turn + UP * t * .26, .89 + .62 * t, COPPER, .71 * fade, 1, t)
		v.puff(slip, .71 + .49 * t, GOLD, .67 * fade, 1, t)
		v.item("leaf", turn - e.dir * t * .49 + UP * (.43 * sin(t * PI)), -e.dir + UP * t, .46, GOLD, fade, -5.84 * t)
		v.item("leaf", slip + UP * (.21 + .59 * sin(t * PI)), side + UP * cos(t * PI), .61, GOLD, fade, 7.53 * t)
		return
	for i in 2:
		var t := clampf((u - i * .2) * 1.25, .0, 1.0)
		var foot:Vector3 = e.pos + e.side * (.2 - i * .4) + UP * .11
		var tail:Vector3 = foot - e.dir * (.2 + 1.15 * _out(t)) + e.side * (i - .5) * t
		var alpha := sin(PI * t)
		v.ribbon(foot, tail, .31 * alpha + .12, GOLD, alpha * .62, 1, t)
		v.item("leaf", tail + UP * (.35 * alpha), e.side + UP * cos(PI * t), .34, GOLD, alpha, TAU * t)
		v.line(foot + e.dir * .19, tail, .032, CHALK, alpha * .74)


func _sling(v, e, u:float) -> void:
	if e.phase == "cast":
		var pouch:Vector3 = e.hand - e.dir * (.12 + .74 * u)
		var grip:Vector3 = e.left + e.dir * .45
		for i:int in [-1, 1]:
			var prong:Vector3 = grip + e.side * (.33 * i) + UP * .4
			_timber(v, grip, prong, .077, COPPER, 1.0)
			v.line(prong, pouch, .053, CHALK, .88)
			v.ribbon(prong + e.dir * (1.5 - .92 * u), pouch, .29, MIST, u * .59, 1, u)
		v.item("stone", pouch, e.dir, .39, IRON, 1.0, u)
		v.glow(pouch, .38 + .32 * u, FROST, .91 * u)
	elif e.phase == "release":
		var t := minf(1.0, u * 7.6)
		var a:Vector3 = e.origin + UP * 1.27
		var b:Vector3 = e.end + UP * 1.27
		var tip := a.lerp(b, t)
		var flash := _fade(u * 1.9, .04)
		# 亮尾只跟随这一枚石弹，反光退到石背，留出迎风面的暗轮廓。
		var ray := (b - a).normalized()
		var gauge := .33 if e.studio else 1.0
		var size := .36 if e.studio else .68
		var reach := a.distance_to(tip)
		var heel := tip - ray * minf(reach, size * .39)
		var tail := tip - ray * minf(reach, gauge * (1.31 + 1.17 * flash))
		v.item("stone", tip, ray, size, IRON, _fade(u * 1.9, .47), 14.0 * u)
		v.glow(heel, size * 1.21, GOLD, flash * .84, 1.2)
		v.ribbon(tail, heel, gauge * .49, CHALK, flash, 0, u)
		v.ribbon(tail + UP * (.11 * gauge), heel, gauge * .82, MIST, flash * .61, 1, u)
		# 每一段只卷起弹石已经穿过的空气。细端靠前，宽端向后剥开，不连成封闭圆环。
		var count := 2 if e.studio else 4
		for i in count:
			var base := float(i) / count
			if t <= base: break
			var arrival := base / 7.6
			var vanish := lerpf(.71, 1.0, float(i) / (count - 1))
			var wave := clampf((u - arrival) / (vanish - arrival), .0, 1.0)
			if wave >= 1.0: continue
			var open := _out(wave * 1.29)
			# width 是全宽，给烟边再留出半个带宽。
			var radius:float = e.width * (.09 + .29 * open)
			var rear := a.lerp(b, base)
			var nose := a.lerp(b, minf(t, base + 1.0 / count))
			var air := (1.0 - wave) * smoothstep(.0, .034, wave)
			var turn := 1.94 * i + 2.17 * wave + .41
			var prev := nose
			for j in 7:
				var k := j / 6.0
				var angle := turn + k * (4.93 - .64 * wave)
				var radial:Vector3 = e.side * cos(angle) + UP * (.58 * sin(angle))
				var p := nose.lerp(rear, .06 + .17 * open + k * (.37 + .32 * k))
				p += radial * (radius * (.27 + .73 * _out(k)))
				if j > 0:
					var band := gauge * (.27 + .43 * k + .31 * wave)
					v.ribbon(prev, p, band, FROST if j < 4 else MIST, air * (1.0 - .36 * k), 1, wave)
				if j == 2:
					v.ribbon(p, nose, gauge * .22, FROST, air * .75, 0, wave)
				prev = p
			var lift:Vector3 = e.side * (.37 * cos(turn)) + UP * (.24 * sin(turn))
			v.ribbon(rear, nose.lerp(rear, .18) + lift * radius, .67 * gauge, MIST, air * .59, 4, wave)
			if not e.studio:
				v.puff(v.ground(rear.lerp(nose, .38), .18), .73 + 1.62 * open, COPPER, .56 * air, 1, wave)


func _laced_wine(v, e, u:float) -> void:
	if e.phase == "cast":
		# 先倾壶再脱手。落地前不画地面药雾，也不把瓶子瞬移到空地上。
		var flight := clampf((u - .27) / .73, .0, 1.) if not e.studio else .0
		var end:Vector3 = e.target + UP * .18
		var height := minf(3.17, .71 + e.origin.distance_to(e.target) * .16)
		var center := _hop(e.hand, end, flight, height)
		var tilt:Vector3 = UP * cos(1.91 * u) + e.dir * sin(1.91 * u)
		if not e.studio:
			tilt = (UP * cos(TAU * flight + u * 1.898) + e.side * sin(TAU * flight + u * 1.898)).normalized()
		var lip := center + tilt * .46
		v.item("bottle", center, tilt, .93 - .05 * flight, SAP, 1.0, .21 * (1. - flight))
		v.glow(lip, .28, SAP, u)
		v.ribbon(lip, lip - UP * (.08 + .44 * u * u) - e.dir * (.39 * flight), .13, GOLD, u, 2, u)
		if flight > .0:
			var drop := _hop(e.hand, end, maxf(.0, flight - .106), height)
			v.puff(drop - UP * .27, .32, SAP, .77, 2, u)
	elif e.phase == "release":
		var a:Vector3 = e.target + UP * .18
		var alpha := _fade(u, .22)
		var slide:Vector3 = v.ground(a + e.dir * (.74 * _out(u * 1.67)), .18) if not e.studio else a
		var bounce := .44 * absf(sin(u * 11.0)) * (1.0 - u) * (1. - u)
		v.item("bottle", slide + UP * bounce, e.side - UP * (.34 - .25 * u), .88, MOSS, alpha, u * 5.0)
		v.puff(a + e.side * .43, 1.03 + 1.47 * u, GOLD, alpha * .86, 2, u)
		for i in 7:
			var f:Vector3 = v.axis(TAU * i / 7.0 + e.seed + .24 * sin(2.41 * i))
			var b:Vector3 = v.ground(a + f * e.r * (.64 + .29 * sin(i * 4.0)), .1)
			var t := minf(1.0, u * (1.5 + .34 * (i % 3)))
			var lift := .84 + .71 * (i % 2)
			var bead := _hop(a, b, t, lift)
			v.ribbon(_hop(a, b, maxf(.0, t - .17), lift), bead, .41, GOLD, .84 * _fade(t, .71), 2, t)
			v.puff(bead, .39 + .46 * t * t, SAP, alpha * .76, 2, t)
			v.glow(bead, .32, SAP, alpha)
			var foam := a.lerp(b, _out(u * 1.44)) + UP * (.19 + u * .41)
			v.ribbon(a.lerp(foam, .19), foam, .95 + u * 1.57, MOSS, alpha * .54, 1, u)
			v.puff(foam, 1.19 + 2.12 * u + .29 * cos(i), SAP, alpha * .61, 1, u)


# 朱贵。火种与带齿的地裂都只画起势，持续地火由场景接手。
func _kindling(v, e, u:float) -> void:
	if e.studio and e.phase == "release":
		v = StageMark.new(v, e.target, e.pos - ACROSS * .95 - NEAR * .12, .39, .41)
	if e.phase == "cast":
		var size := .51 if e.studio else 1.0
		var neck:Vector3 = e.left + e.dir * (.29 * size)
		var spark:Vector3 = e.hand.lerp(neck, u)
		v.item("bottle", e.left, e.dir - UP * .26, .69 * size, COPPER, .96)
		v.item("reed", spark + UP * (.2 * size), UP + e.side * .3, .65 * size, MOSS)
		v.ribbon(spark, spark + UP * (.33 + .62 * u) * size, .35 * size, VERMILION, .91, 3, u)
		v.glow(spark, .52 * size, GOLD, .89)
	elif e.phase == "release":
		var alpha := _fade(u, .26)
		var p:Vector3 = e.target + UP * .12
		v.puff(p, 1.6 + 1.9 * u, GOLD, alpha * .81, 3, u)
		for i in 5:
			var a:float = TAU * i * .2 + e.seed + .31 * cos(3.72 * i)
			var f:Vector3 = v.axis(a)
			var knee:Vector3 = v.ground(p + f * e.r * (.41 + .16 * sin(i * 2.17)), .18)
			var tip:Vector3 = v.ground(p + v.axis(a + .48 * cos(i * 2.0)) * e.r * (.79 + .15 * sin(i * 4.54)), .14)
			var t := _out((u - .027 * i) * (2.7 + .27 * i))
			var arc:Vector3 = v.ground(knee.lerp(tip, t), .14)
			var fork:Vector3 = v.ground(knee + v.axis(a + .87) * e.r * .23 * t, .165)
			var flare := sin(PI * minf(1.0, u * (1.23 - .07 * i)))
			v.ribbon(p.lerp(knee, .34 * u), knee, 1.09, INK, .61 * alpha, 1, u)
			v.ribbon(knee, arc, .92, VERMILION, .89 * alpha, 3, u)
			v.ribbon(knee, fork, .63, COPPER, .81 * alpha, 3, u)
			var tongue:Vector3 = knee + UP * (.46 + flare * (1.97 + .53 * sin(i))) + e.dir * (.29 + u * .76)
			v.ribbon(knee, tongue, 1.31, VERMILION, alpha * .96, 3, u)
			v.puff(arc + UP * (.37 + .59 * flare), 1.16 + t, COPPER, alpha * .57, 1, u)
			v.puff(knee + UP * .24, 1.27, GOLD, alpha * .71, 3, u)
			var chip:Vector3 = knee.lerp(tip, .45 * u) + UP * (u * (1.0 - u) * (4.9 + i * .6))
			v.item("chunk", chip, f + UP * cos(5.6 * u), .51, COPPER, alpha, i + 7.1 * u)
			v.glow(chip + f * .14, .26, GOLD, alpha)


func _maw(v, e, u:float) -> void:
	if e.studio and e.phase == "release":
		v = StageMark.new(v, e.target, e.pos - ACROSS * .91 + NEAR * .17, .37, .41)
	if e.phase == "cast":
		for i in 2:
			var s:float = 2.0 * i - 1.0
			var fist:Vector3 = e.left if i else e.hand
			var gouge:Vector3 = e.target + e.side * s * e.r * (.65 - u * .22) + UP * .19
			var length := .49 if e.studio else 2.2
			if e.studio: gouge = e.pos - ACROSS * .91 + NEAR * .17 + e.side * s * (.26 - .09 * u) + UP * .09
			v.item("chunk", fist, e.dir - UP * u, .17 if e.studio else .45, HAZE, u, s * u)
			v.ribbon(gouge - e.dir * u * length, gouge + e.dir * u * length, .16 if e.studio else .55, INK, .64 * u, 4, u)
	elif e.phase == "release":
		var close := _out((u - .08) * 2.75)
		var depth := sin(PI * minf(1.0, .11 + u * 1.17))
		var alpha := _fade(u, .48)
		for i in 2:
			var s:float = 1.0 - 2.0 * i
			var prev:Vector3
			for j in 6:
				var x := (j - 2.5) * .325
				var width:float = sqrt(1.0 - x * x) * e.r * (.74 - close * .61)
				var gum:Vector3 = v.ground(e.target + e.side * width * s + e.dir * e.r * (x + s * .041), .1)
				var tooth:Vector3 = (UP * (.49 + .86 * depth) - e.side * s * (.36 + close * .7)).normalized()
				var h := (.96 - .38 * absf(x) + .09 * sin(2.9 * j + i)) * (.66 + 1.61 * depth)
				v.item("chunk", gum + tooth * (.23 * h), tooth, h, HAZE, alpha, j * .67)
				if j > 0: v.ribbon(prev, gum, 1.73 + .54 * cos(j), INK, alpha, 1, u)
				if j % 2 == i:
					v.glow(gum + tooth * (.61 * h), .69, MAUVE, alpha * depth)
					v.puff(gum + tooth * (.26 * h), 1.61 + 1.72 * u, HAZE, alpha * .85, 1, u)
				prev = gum
		v.ribbon(e.target - e.dir * e.r * .85 + UP * .28, e.target + e.dir * e.r * .85 + UP * .28, 3.67 - 1.79 * close, INK, .92 * alpha, 1, u)


# 枯叶先顺地风掠过身侧，接着被刀柄牵回。前端叶梗、后端叶片和风痕共走一条曲线。
static func _leaf_path(root:Vector3, grip:Vector3, side:Vector3, forward:Vector3, t:float) -> Vector3:
	var curl := sin(PI * t)
	return root.lerp(grip, t) + (forward * 1.07 + side * (.44 + .29 * cos(PI * t)) + UP * (.52 * t + .12)) * curl


func _wither(v, e, u:float) -> void:
	if e.phase != "passive": return
	var heart:Vector3 = e.pos + UP * 1.13
	var alpha := _fade(u, .51)
	if e.studio and e.trigger == "stance":
		var guard:Vector3 = e.hand - ACROSS * .095 + UP * .042
		for i in 2:
			var t := smoothstep(.1 * i, .59 + .1 * i, u)
			var start:Vector3 = e.pos + ACROSS * (.35 if i else -1.07) + UP * (.89 if i else .63)
			var rise := -.14 if i else .13
			var tip := _hop(start, guard, t, rise)
			var trail := _hop(start, guard, maxf(.0, t - .47), rise)
			var curl := trail.lerp(tip, .5) - UP * (.084 + .045 * sin(PI * t))
			v.item("leaf", tip, ACROSS + UP * (1.0 - t), .31 - .13 * t, GOLD, alpha * _fade(t, .56), i + 5.8 * t)
			v.ribbon(trail, curl, .17, HAZE, alpha * .89, 4, t)
			v.ribbon(curl, tip, .113, MAUVE, alpha * .86, 4, t)
			v.glow(tip, .14, COPPER, alpha * (1.0 - t))
		v.glow(guard, .16, MAUVE, alpha * .83 * _out(u * 1.9))
		return
	if e.trigger == "stance":
		for i in 2:
			var side:Vector3 = e.side * (i * 2.0 - 1.0)
			var root:Vector3 = v.ground(e.origin + side * (1.27 + .24 * i) - e.dir * (.78 - .53 * i), .17)
			var head := .18 + .82 * smoothstep(.05 * i, .73 + .1 * i, u)
			var tail := smoothstep(.28 + .06 * i, .93, u)
			var prev := _leaf_path(root, e.hand, side, e.dir, tail)
			for j in 6:
				var t := lerpf(tail, head, (j + 1) / 6.0)
				var p := _leaf_path(root, e.hand, side, e.dir, t)
				var width := .18 + .33 * sin(PI * (j + .5) / 6.0)
				v.ribbon(prev, p, width, HAZE if j < 2 else MAUVE, .91 * alpha, 4, u)
				if j == 2 or j == 5:
					var twist := 7.81 * u + i + j
					var stem := (p - prev).normalized() + UP * .31 + side * (.37 * sin(twist))
					v.item("leaf", p, stem, .62 - t * .29, SAP.lerp(COPPER, t), alpha * _fade(t, .69), twist)
					v.glow(p + side * .11, .29, GOLD, alpha * (1.0 - t))
				prev = p
			v.puff(root + UP * .09, .69 + .21 * head, HAZE, .69 * _fade(u, .12), 1, u)
		v.glow(e.hand, .47, MAUVE, alpha * .78 * _out(u * 1.9))
		return
	for i in 4:
		var f:Vector3 = v.axis(i * PI * .5 + e.seed)
		var root:Vector3 = e.pos + f * .89 + UP * .09
		if not e.studio: root = v.ground(e.origin + f * .89, .09)
		var stem:Vector3 = UP * (1.0 - u * .89) + f * (.09 + .84 * u * u)
		v.item("reed", root + stem * .46, stem, 1.02, MOSS.lerp(COPPER, _out(u)), alpha, i + u)
		var tip := root + stem * .89
		var t := smoothstep(.06, .81, u)
		var mote := _hop(tip, heart, t, .31)
		v.ribbon(tip, mote, .19, HAZE, .65 * alpha, 4, u)
		v.glow(mote, .21 + .22 * t, MAUVE, alpha)
	v.glow(heart, .81, GOLD, .56 * sin(PI * u))


# 门在台后升起。两道窄扇绕柱向外开，横闩回缩后地火沿门槛两端涌向前方。
func _studio_gate(v, e, u:float) -> void:
	var threshold:Vector3 = e.origin - NEAR * .71
	if e.phase == "cast":
		for i in 2:
			var hand:Vector3 = e.left if i else e.hand
			var foot := threshold + ACROSS * (i * 2.0 - 1.0) * 1.19
			v.item("tablet", hand + UP * .12, UP, .32, GOLD, .95, i * PI)
			v.ribbon(hand, foot + UP * .13, .071, VERMILION, .81 * u, 3, u)
			v.ribbon(foot, foot + UP * 1.81 * u, .16, GOLD, .74 * u, 3, u)
	elif e.phase == "release":
		var alpha := _fade(u, .72)
		var height := 1.81 + .48 * _out(u * 4.2)
		var open := smoothstep(.08, .48, u) * 1.18
		var lintel := threshold + UP * height
		_timber(v, lintel - ACROSS * 1.42, lintel + ACROSS * 1.42, .092, COPPER, alpha)
		v.prop("tablet", lintel + NEAR * .055, _front(NEAR, -ACROSS, .04, .38), GOLD, alpha)
		v.ribbon(lintel - ACROSS * 1.4, lintel + ACROSS * 1.4, .094, VERMILION, alpha, 3, u)
		for i in 2:
			var side := ACROSS * (i * 2.0 - 1.0)
			var hinge := threshold + side * 1.19
			var door := -side * cos(open) + NEAR * sin(open)
			var edge := hinge + door * .68
			_timber(v, hinge, hinge + UP * (height + .13), .098, COPPER, alpha)
			_timber(v, edge, edge + UP * (height - .07), .054, GOLD, alpha)
			var flag := (-side + NEAR * (.31 + .24 * sin(u * 8.3 + i))).normalized()
			v.prop("banner", hinge + UP * (height - .25), Basis(flag, UP.cross(flag), UP).scaled(Vector3.ONE * .47), VERMILION, alpha)
			for j in 3:
				var rail := UP * height * (.16 + j * .29)
				v.ribbon(hinge + rail, edge + rail, .34, VERMILION, .79 * alpha, 6, u)
				v.line(hinge + rail, edge + rail, .021, GOLD, alpha)
			var bolt := hinge + door * (.56 - .32 * _out(u * 6.0)) + UP * height * .45
			_timber(v, bolt - door * .22, bolt + door * .22, .049, GOLD, alpha)
			v.item("link", edge + UP * height * .39, UP, .23, GOLD, alpha, open * (2.0 * i - 1.0))
			for j in 4:
				var t := _out((u - .044 * j) * 1.45)
				var front := hinge + NEAR * (.39 + .37 * j) * t - side * (.23 + .047 * j * j) * t
				var foot := front + UP * .12
				var crest := foot + UP * (.19 + (.69 - .14 * j) * sin(PI * u)) + side * (.19 * cos(7.8 * u + i + j))
				v.ribbon(foot - NEAR * .29, foot, .14, GOLD, .79 * alpha * t, 3, u)
				v.ribbon(foot, crest, .34, JADE, .93 * alpha * t, 3, u)
				v.puff(foot + UP * .1, .45 + .14 * t, JADE, alpha * .66 * t, 1, u)


func _gate(v, e, u:float) -> void:
	if e.studio:
		_studio_gate(v, e, u)
		return
	# 两扇折门的中轴都在身后。内门柱沿门槛退向左右，铰链向前折，门闩不会扫过施法者。
	var threshold:Vector3 = e.origin - e.dir * .69
	var half_span := 2.42
	if e.phase == "cast":
		for i in 2:
			var hand:Vector3 = e.left if i else e.hand
			var side:Vector3 = e.side * (i * 2.0 - 1.0)
			var outpost:Vector3 = v.ground(threshold + side * half_span, .02)
			v.item("tablet", hand + UP * .17, UP, .53, GOLD, .95, i * PI)
			v.ribbon(hand, outpost + UP * .13, .14, VERMILION, .87 * u, 3, u)
			v.ribbon(outpost, outpost.lerp(threshold + side * half_span + UP * 2.75, u), .48, GOLD, .74 * u, 3, u)
	elif e.phase == "release":
		var alpha := _fade(u, .72)
		var height := 2.75 + .61 * _out(u * 4.2)
		var open := smoothstep(.08, .48, u)
		var angle := .14 + 1.03 * open
		var lintel := threshold + UP * height
		_timber(v, lintel - e.side * 2.85, lintel + e.side * 2.85, .24, COPPER, alpha)
		v.prop("tablet", lintel + e.dir * .18 - UP * .11, _front(e.dir, e.side, .09, .96), GOLD, alpha)
		v.ribbon(lintel - e.side * 2.8, lintel + e.side * 2.8, .32, VERMILION, alpha, 3, u)
		for i in 2:
			var s:float = i * 2.0 - 1.0
			var side:Vector3 = e.side * s
			var cap := lintel + side * half_span
			var hinge:Vector3 = v.ground(threshold + side * half_span, .02)
			var outer_leaf:Vector3 = -side * cos(angle) + e.dir * sin(angle)
			var inner_leaf:Vector3 = -side * cos(angle) - e.dir * sin(angle)
			var joint := hinge + outer_leaf * .65
			var edge := joint + inner_leaf * .65
			var gate_h := maxf(1.19, cap.y - hinge.y - .16)
			_timber(v, hinge, cap + UP * .21, .24, COPPER, alpha)
			_timber(v, joint + UP * .08, joint + UP * gate_h, .088, COPPER, alpha)
			_timber(v, edge + UP * .08, edge + UP * (gate_h - .11), .13, GOLD, alpha)
			var finial := cap + side * .29
			var flag:Vector3 = (side - e.dir * (.39 + .18 * sin(u * 8.3 + i))).normalized()
			v.prop("banner", finial - UP * .31, Basis(flag, UP.cross(flag), UP).scaled(Vector3.ONE * 1.23), VERMILION, alpha)
			# 每片折扇嵌独立铜边令牌，阴面作底，压住门骨间的透空。面板随铰轴转动。
			var facing:Vector3 = e.dir * cos(angle) + side * sin(angle)
			var normal:Vector3 = e.dir * cos(angle) - side * sin(angle)
			var mid := UP * gate_h * .49
			v.prop("tablet", hinge.lerp(joint, .5) + mid, Basis(facing.cross(UP) * 1.53, facing * .68, UP * gate_h * .94), COPPER, alpha)
			v.prop("tablet", joint.lerp(edge, .5) + mid, Basis(normal.cross(UP) * 1.53, normal * .68, UP * gate_h * .94), GOLD, alpha)
			for j in 3:
				var rail := UP * gate_h * (.17 + j * .32)
				var width := .25 if j == 1 else .37
				v.ribbon(hinge + rail, joint + rail, width, VERMILION, .88 * alpha, 6, u)
				v.ribbon(joint + rail, edge + rail, width, VERMILION, .84 * alpha, 6, u)
				v.line(hinge + rail + facing * .076, joint + rail + facing * .076, .046, GOLD, alpha)
				v.line(joint + rail + normal * .076, edge + rail + normal * .076, .046, GOLD, alpha)
			# 铜闩顺内扇滑回，门环在折门停稳后略有回摆。
			var bolt := joint + inner_leaf * (.47 - .26 * _out(u * 6.0)) + normal * .145 + mid
			_timber(v, bolt - inner_leaf * .28, bolt + inner_leaf * .28, .148, GOLD, alpha)
			v.prop("coin", bolt + normal * .093, _front(normal, normal.cross(UP), .0, .33), GOLD, alpha)
			var swing := .13 + .39 * sin(PI * open) + .12 * sin(21.0 * u) * open * (1.0 - u)
			var ring := _front(normal, normal.cross(UP), swing, .53)
			v.prop("link", edge + normal * .147 + mid - ring.z * .42, ring, GOLD, alpha)
			# 门扇自身持续燃烧，外围的青焰推远后，近处仍能看清双柱、流火和门槛投下的光。
			var flicker := sin(u * 16.3 + i * 2.7)
			var coal := hinge + side * .083 + UP * .19
			var waist := hinge + side * (.41 + .096 * flicker) + UP * gate_h * .42
			var crown := cap + side * (.09 + .18 * flicker) + UP * (.23 + .27 * sin(PI * u))
			v.ribbon(coal, waist, .89, VERMILION, alpha * .96, 3, u)
			v.ribbon(waist, crown, .72, GOLD, alpha * .93, 3, u)
			v.ribbon(joint + UP * .12, joint + UP * gate_h * (.85 + .12 * flicker), .43, VERMILION, alpha * .86, 3, u)
			v.puff(coal, 1.06, GOLD, alpha * .78, 3, u)
			for j in 3:
				var t := fposmod(u * 1.38 + j / 3.0 + .21 * i, 1.0)
				var spark := waist.lerp(crown, t) + side * (.19 + .27 * sin(t * PI + j)) + outer_leaf * (.17 * j)
				v.line(spark - UP * .16 - side * .049, spark, .046, GOLD, alpha * sin(t * PI), 1.4)
			var sill := threshold + UP * .124
			var toe := edge + UP * .108
			var spread := _out(u * 3.1)
			var bend:Vector3 = v.ground(e.origin + side * (1.14 + .41 * open) + e.dir * (.24 + .61 * spread), .134)
			var front:Vector3 = v.ground(e.origin + side * (1.07 + .92 * open) + e.dir * (1.01 + 2.08 * spread), .127)
			v.ribbon(sill, toe, .38, GOLD, alpha, 0, u)
			v.ribbon(toe, bend, .39, GOLD, alpha * .94, 0, u)
			v.ribbon(bend, front, .29, CHALK, alpha * .77 * spread, 0, u)
			v.ribbon(toe, bend, 1.21, GOLD, alpha * .65, 1, u)
			v.ribbon(bend, front, .91, GOLD, alpha * .61 * spread, 1, u)
			v.ribbon(toe, bend + UP * (.31 + .14 * flicker), .68, VERMILION, alpha * .94, 3, u)
			v.glow(toe, .83, GOLD, alpha * .78)
			for j in 4:
				var ang := .38 + .77 * j
				var f:Vector3 = e.dir * cos(ang) + e.side * s * sin(ang)
				var across:Vector3 = e.side * s * cos(ang) - e.dir * sin(ang)
				var t := _out((u - .044 * j) * 1.45)
				var radius:float = e.r * t
				var outer:Vector3 = v.ground(e.origin + f * radius, .31)
				var crest := outer + UP * (.66 + (1.12 + .44 * cos(ang * 4.0)) * sin(PI * u)) - f * .44 + across * .61
				var hem := outer - f * radius * .08
				v.ribbon(hem - across * radius * .35, outer, .79, GOLD, .59 * alpha * t, 1, u)
				v.ribbon(outer, hem + across * radius * .35, .79, GOLD, .59 * alpha * t, 1, u)
				v.ribbon(outer, crest, 1.36, JADE, .93 * alpha * t, 3, u)
				v.puff(outer + UP * .27, 1.31 + .62 * t, JADE, alpha * .76 * t, 1, u)


# 朱富。笔走、墨鬼、纸卷、铁链分用软硬不同的轮廓。
func _brush(v, e, u:float) -> void:
	if e.phase == "cast":
		var axis:Vector3 = (UP + e.side * (1.1 - 1.86 * u) - e.dir * u).normalized()
		var tip:Vector3 = e.hand - axis * .53
		v.item("club", e.hand, axis, .92, COPPER, 1.0, u)
		v.item("feather", tip, -axis, .36, INK, 1.0, .27)
		v.puff(tip, .38 + .49 * u, INK, .86, 4, u)
		v.ribbon(tip, tip + e.dir * .8 * u, .24, MAUVE, u, 4, u)
	elif e.phase == "release":
		var alpha := _fade(u, .37)
		var prev:Vector3 = e.origin + UP * .6
		for i in 13:
			var t := (i + 1) / 13.0
			var change := sin(t * TAU * 1.41)
			var p:Vector3 = v.ground(e.origin.lerp(e.end, t) + e.side * e.width * .21 * change, .64 + .21 * change)
			var weight := .31 + .93 * absf(cos(PI * t * 2.5)) * sin(PI * t)
			v.ribbon(prev, p, weight, INK, .96 * alpha, 4, u)
			var bristle:Vector3 = UP * .13 + e.side * (.16 * change)
			v.ribbon(prev + bristle, p + bristle, weight * .19, MAUVE, alpha * (.72 - .41 * u), 0, u)
			if i % 2 == 0:
				var spatter:Vector3 = p + e.side * change * u * 1.22 + UP * (u * (2.9 - 3.42 * u))
				v.puff(spatter, .47 + .16 * (i % 3), INK, alpha, 1, u)
				v.glow(spatter + UP * .16, .18, GOLD, alpha * _fade(u, .11))
			prev = p
		var hook:Vector3 = prev + (UP * 1.29 - e.dir * .52 - e.side * .54) * _out(u * 5.7)
		v.ribbon(prev, hook, .79, INK, alpha, 4, u)
		v.line(prev, hook, .09, CHALK, alpha * .88)


func _gag(v, e, u:float) -> void:
	if e.studio and e.phase == "release":
		v = StageMark.new(v, e.target, e.pos - ACROSS * .87, .43, .49)
	if e.phase == "cast":
		var strip:Vector3 = e.left.lerp(e.hand, u)
		v.item("paper", strip, e.side, .39 if e.studio else .81, CHALK, 1.0, PI * u)
		v.puff(e.left, (.94 - .49 * u) * (.41 if e.studio else 1.0), INK, .79, 4, u)
		v.line(e.hand, strip, .021 if e.studio else .085, MAUVE, .85)
	elif e.phase == "release":
		var close := _out(u * 2.76)
		var alpha := _fade(u, .65)
		var mask:Vector3 = e.target + UP * (1.22 + 1.39 * close - .39 * u * u)
		var brow:Vector3 = (e.dir - e.side * .49).normalized()
		var front:Vector3 = Vector3(-brow.z, .0, brow.x)
		v.puff(mask, 2.57, INK, alpha, 1, u)
		v.puff(mask + UP * .19, 1.62, INK, alpha, 1, 1.0 - u)
		for i in 2:
			var s:float = i * 2.0 - 1.0
			var eye:Vector3 = mask + brow * .24 * s + front * .32 + UP * .17
			v.line(eye, eye + brow * .33 * s + UP * .21, .14, MAUVE, alpha, 1.46)
			v.glow(eye + brow * .11 * s, .37, MAUVE, alpha)
			var prev:Vector3
			for j in 10:
				var t := j / 9.0
				var ang := t * 5.73 + close * 2.1
				var radius:float = (1.0 - t) * e.r * (.58 - close * .43) + .51
				var p:Vector3 = e.target.lerp(mask, t) + (e.side * cos(ang) + e.dir * sin(ang)) * radius * s + UP * .16
				if j > 0: v.ribbon(prev, p, .21 + .87 * t, INK, .96 * alpha, 4, u)
				if j % 3 == i: v.puff(p, .92 + .44 * t, HAZE, alpha * .69, 1, u)
				prev = p
		var seal_pos:Vector3 = mask + front * .46 - UP * .26 + brow * (1.0 - close) * 1.2
		v.item("paper", seal_pos, brow, 1.29, CHALK, alpha, -.39 - .28 * close)
		v.line(seal_pos - brow * .43 + UP * .07, seal_pos + brow * .43 + UP * .07, .11, VERMILION, alpha * close)


# 双卷一先一后铺开，纸面有弧度，金轴沿着卷边滚下；余墨从脚下抽回纸背。
func _studio_scroll(v, e, u:float) -> void:
	if e.phase == "cast":
		var edge:Vector3 = e.side * (.09 + .21 * u)
		var p:Vector3 = e.left.lerp(e.hand, .5) + e.dir * .12 - UP * .13
		v.item("club", p - edge, UP, .47, GOLD)
		v.item("club", p + edge, UP, .47, GOLD)
		v.ribbon(p - edge, p + edge, .34, CHALK, .84, 6, u)
		v.ribbon(p - edge, p + edge * u, .083, INK, .82, 4, u)
	elif e.phase == "release":
		var alpha := _fade(u, .49)
		for i in 2:
			var side := ACROSS * (i * 2.0 - 1.0)
			var t := _out((u - i * .051) * 2.43)
			var span := (side - NEAR * .27).normalized() * .27
			var top:Vector3 = e.pos + side * (.73 + .31 * t) - NEAR * .56 + UP * (1.32 + .59 * t)
			var prev := top
			_timber(v, top - span, top + span, .042, GOLD, alpha)
			for j in 3:
				var k := (j + 1) / 3.0
				var wave := sin(7.7 * u + 3.0 * k + i)
				var end := top - UP * k * (.29 + 1.11 * t) + NEAR * k * (.68 + .21 * wave) + side * k * (.078 * wave)
				var frame := _front((NEAR + .27 * side).normalized(), -span.normalized() * (i * 2.0 - 1.0), .26 + .23 * wave, .5)
				frame.z *= .29 + .71 * t
				v.ribbon(prev, end, .47, INK, .82 * alpha, 4, u)
				v.prop("paper", prev.lerp(end, .5) + NEAR * .032, frame, CHALK, alpha)
				v.line(prev + span * .85, end + span * .85, .009, GOLD, .86 * alpha)
				prev = end
			_timber(v, prev - span, prev + span, .053, GOLD, alpha)
			var tip:Vector3 = e.origin + side * .52 + NEAR * .64 + UP * .18
			var curl:Vector3 = e.origin + side * (1.11 + .12 * sin(PI * u)) + NEAR * .46 + UP * .25
			v.ribbon(tip, curl, .15, MIST, .74 * alpha, 4, u)
			v.ribbon(curl, prev, .21, INK, .89 * alpha, 4, u)
			v.puff(curl, .32, IRON, .58 * alpha, 1, u)


func _scroll(v, e, u:float) -> void:
	if e.studio:
		_studio_scroll(v, e, u)
		return
	if e.phase == "cast":
		var edge:Vector3 = e.side * (.22 + .43 * u)
		var p:Vector3 = e.left.lerp(e.hand, .5) + e.dir * .28
		v.item("club", p - edge, UP, 1.11, GOLD)
		v.item("club", p + edge, UP, 1.11, GOLD)
		v.ribbon(p - edge, p + edge, .81, CHALK, .81, 6, u)
		v.ribbon(p - edge, p + edge * u, .29, INK, .82, 4, u)
	elif e.phase == "release":
		var alpha := _fade(u, .49)
		var t := _out(u * 2.43)
		for i in 6:
			var ang := TAU * i / 6.0 + .45 * u
			var f:Vector3 = v.axis(ang)
			var across:Vector3 = v.axis(ang + PI * .5)
			var bottom:Vector3 = e.pos + f * (1.01 + .49 * t) + UP * .22
			var knee := bottom + UP * (1.02 + .36 * t) + f * .26
			var top:Vector3 = e.pos + UP * (1.62 + 1.15 * t) + f * .69
			var wave:Vector3 = v.ground(e.origin + f * e.r * _out(u * 1.31), .24)
			v.ribbon(bottom, knee, 1.19, INK, alpha * .83, 4, u)
			v.ribbon(knee, top, 1.07, IRON, alpha * .77, 4, u)
			v.item("paper", knee, (top - bottom).normalized(), 1.13, CHALK, alpha, ang + u * .61)
			_timber(v, top - across * .47, top + across * .47, .085, GOLD, alpha)
			v.ribbon(wave - across * 1.31 - f * .36, wave + UP * .42, .83, MIST, alpha * .69, 4, u)
			v.ribbon(wave + UP * .42, wave + across * 1.31 - f * .36, .67, MIST, alpha * .69, 4, u)


func _shackle(v, e, u:float) -> void:
	if e.phase == "cast":
		var stamp:Vector3 = e.hand + UP * .19
		v.item("seal", stamp, e.dir, .73, VERMILION, 1.0, u * .55)
		for i in 5:
			var t := (i + 1) * .167
			var p := _hop(e.left, stamp, t, -.36 * (1.0 - u))
			v.item("link", p, stamp - e.left + UP * (.02 + (2.0 * t - 1.0) * (1.0 - u)), .27, IRON, 1.0, i * PI * .5)
		v.puff(stamp, .61 + u * .5, INK, .77, 4, u)
	elif e.phase == "release":
		var alpha := _fade(u, .66)
		var a:Vector3 = e.origin + UP * 1.05
		v.item("seal", a + e.dir * .69, e.dir, .85, VERMILION, _fade(u, .27), u * 2.15)
		v.puff(a, .92 + 1.2 * u, INK, _fade(u, .16), 4, u)
		for i:int in e.points.size():
			var t := clampf((u - .094 * i) * 2.51, .0, 1.0)
			if t <= .0 and i > 0: break
			var b:Vector3 = e.points[i] + UP * Marks.high(e, i, .92)
			var power := Marks.strength(e, i)
			if a.distance_to(b) > 24.0: a = b - e.dir * 1.7
			var slack := (1.0 - _out(t * 1.37)) * -.69 + .14 * sin(t * 12.0) * (1.0 - t)
			var gap := a.distance_to(b)
			var count := clampi(ceili(gap / .75), 2, 10)
			var size := clampf(1.31 * gap / count, .22, 1.53)
			if gap > .07:
				var middle := _hop(a, b, .5, slack)
				v.ribbon(a, middle, .38, INK, .81 * alpha, 4, u)
				v.ribbon(middle, b, .38, INK, .81 * alpha, 4, u)
				v.line(a, b, .076, VERMILION, .72 * alpha * _out(t * 1.37) * power, 1.12)
				for j in count:
					var x := (j + .5) / count
					var p := _hop(a, b, x, slack)
					var axis := b - a + UP * (4.0 * slack * (1.0 - 2.0 * x))
					var pulse := 1. - smoothstep(.02, .36, absf(t * 2.6 - x))
					v.item("link", p, axis, size, IRON.lerp(VERMILION, pulse * power), alpha, j * PI * .5 + (1.0 - t) * 1.12)
			v.item("paper", b + UP * .23, UP + e.side * (.4 - .39 * t), .91, GOLD, alpha, i + .73 * t)
			v.glow(b, (1.26 - .57 * t) * power, VERMILION, alpha * (1.0 - .76 * t))
			v.item("link", b, e.side, 1.12 - .35 * _out(t), GOLD, alpha, .38 * t)
			a = b


# 李立。纸钱逆风回旋，飞散的甲片与石壳则保留重力。
func _death_knell(v, e, u:float) -> void:
	if e.studio and e.phase == "release":
		v = StageMark.new(v, e.target, e.pos - ACROSS * .63, .53, .66)
	if e.phase == "cast":
		var swing := .92 * sin(5.2 * u)
		var neck:Vector3 = UP * cos(swing) + e.dir * sin(swing)
		var lip:Vector3 = e.hand - neck * .58
		v.item("bell", e.hand - neck * .29, neck, .66, COPPER, 1.0, u)
		v.puff(lip, .41 + .45 * u, MAUVE, u, 4, u)
		for i in 2:
			v.item("coin", lip + e.side * (i - .5) * (.31 + u) - UP * .24, e.dir, .28, GOLD, u, u * 4.6 + i)
	elif e.phase == "release":
		var alpha := _fade(u, .45)
		var bell:Vector3 = e.origin + e.dir * .87 + UP * 1.39
		v.item("bell", bell, UP - e.dir * .4, .96, GOLD, alpha, u * 1.2)
		v.glow(bell - UP * .34, .73, GOLD, alpha * (.69 + .23 * sin(22.0 * u)))
		for i in 3:
			var s:float = i - 1.0
			var start:Vector3 = e.target + e.dir * e.r * (.67 - .21 * absf(s)) + e.side * s * e.r * .55 + UP * .21
			var end_pos:Vector3 = e.target - e.dir * e.r * .65 + UP * .62
			if end_pos.distance_to(bell) < 16.0: end_pos = bell
			var prev:Vector3 = start + e.side * sin(8.0 * u + i) * 1.73
			for j in 7:
				var x := (j + 1) / 7.0
				var p:Vector3 = _hop(start, end_pos, x, .44 + .37 * i) + e.side * sin(8.0 * (x + u) + i) * (1.0 - x) * 1.73
				v.ribbon(prev, p, .32 + .71 * sin(PI * x), HAZE if i != 1 else MIST, .75 * alpha, 4, u)
				if j == 1 or j == 4: v.puff(p, 1.11 + .68 * u, HAZE, alpha * .49, 1, u)
				prev = p
			for j in 2:
				var t := clampf((u - j * .19) * 1.31, .0, 1.0)
				var p:Vector3 = _hop(start, end_pos, t, .44 + .37 * i) + e.side * sin(8.0 * (t + u) + i) * (1.0 - t) * 1.73
				v.item("coin" if j else "paper", p, e.dir + e.side * sin(t * 7.8), .63 + j * .08, CHALK, alpha, t * 12.0 + i)


func _impression(v, e, u:float) -> void:
	if e.studio and e.phase == "release":
		v = StageMark.new(v, e.target, e.pos - ACROSS * .86 + NEAR * .09, .54, .54)
	if e.phase == "cast":
		var p:Vector3 = e.target + UP * (4.6 - 3.88 * u * u * u)
		var ratio := .54 if e.studio else 1.0
		if e.studio: p = e.pos - ACROSS * .86 + NEAR * .09 + UP * (2.01 - 1.62 * u * u * u)
		v.item("seal", p, e.dir, 1.82 * ratio, GOLD, .9 * _out(u * 2.0), PI * (1.0 - u))
		v.ribbon(p, p + UP * (.51 + 1.21 * u) * ratio, .98 * ratio, HAZE, .68 * u, 4, u)
		v.line(e.hand, e.left, .12 * ratio, VERMILION, u)
	elif e.phase == "release":
		var alpha := _fade(u, .52)
		var recoil := sin(PI * minf(1.0, u * 2.9)) * .53
		var base:Vector3 = e.target + UP * .12
		var size:float = e.r * (.23 + .19 * _out(u * 5.0))
		v.item("seal", base + UP * (.59 + recoil), e.dir, 1.82, GOLD, _fade(u * 1.6, .16), recoil * .22)
		v.puff(base, 2.3 + u, VERMILION, alpha * .72, 4, u)
		for i in 4:
			var f:Vector3 = v.axis(PI * i * .5 + e.seed)
			var s := Vector3(-f.z, .0, f.x)
			var p:Vector3 = v.ground(base + (f - s) * size, .16)
			var q:Vector3 = v.ground(base + (f + s) * size, .16)
			v.ribbon(p, q, .36, VERMILION, alpha, 4, u)
			var elbow:Vector3 = v.ground(base + (f - s) * size * .64, .27)
			var bar := elbow + s * size * .91
			v.ribbon(elbow - f * size * .42, elbow, .31, VERMILION, alpha, 6, u)
			v.ribbon(elbow, bar, .29, GOLD, alpha, 6, u)
			v.ribbon(bar, bar - f * size * .41, .27, VERMILION, alpha, 6, u)
			for j in 2:
				var t := minf(1.0, u * (1.31 + .21 * j))
				var landing := p.lerp(q, .22 + .39 * j) + f * (size * .26)
				var chip := _hop(base + f * .51, landing, t, .76 + .45 * j + .33 * sin(i))
				v.item("scale", chip, f + UP * (.25 * (1.0 - t)), .52 + .21 * j, IRON, alpha, TAU * t * (1 + j))


# 人物志的侧闪保留完整回摆。三道衣褶在肩后合拢，向外甩开时依次露出里衬和滚边。
func _studio_evade(v, e, u:float) -> void:
	var alpha := _fade(u, .76)
	var kick := _out(u * 3.71) * (1.0 - smoothstep(.45, .96, u))
	var shoulder:Vector3 = e.pos + ACROSS * .18 - NEAR * .16 + UP * 1.39
	var waist:Vector3 = e.pos + ACROSS * .19 - NEAR * .26 + UP * .87
	for i in 3:
		var lane := i * .5
		var billow := .074 * sin(9.21 * u - lane * 1.72)
		var pin := shoulder.lerp(waist, lane)
		var fold := pin + ACROSS * (.21 + .24 * kick) - NEAR * (.23 + billow) - UP * (.21 + .04 * lane)
		var sweep := fold + ACROSS * (.12 + .23 * kick) - NEAR * (.1 + .09 * lane) - UP * (.32 - kick * .17 - billow)
		var tail := sweep + ACROSS * (.21 * kick + billow) + NEAR * (.19 + .13 * lane) - UP * (.2 - .31 * kick + .09 * lane)
		tail.y = maxf(tail.y, waist.y - .49)
		var tint := INK if i != 1 else Color("615377")
		v.ribbon(pin, fold, .31, tint, .94 * alpha, 6, u)
		v.ribbon(fold, sweep, .32, tint, .93 * alpha, 6, u)
		v.ribbon(sweep, tail, .26, IRON if i == 2 else tint, .91 * alpha, 6, u)
		if i == 2:
			var hem := UP * .099
			v.ribbon(pin - hem, fold - hem, .044, GOLD, .91 * alpha, 0, u)
			v.ribbon(fold - hem, sweep - hem, .042, GOLD, .91 * alpha, 0, u)
			v.ribbon(sweep - hem, tail - hem, .038, MIST, .92 * alpha, 0, u)
		var feather := tail + ACROSS * (.055 + .081 * sin(PI * u)) - UP * (.12 + .13 * lane)
		v.item("feather", feather, ACROSS * (.37 + kick) - UP * (.47 + lane), .21 + .052 * lane, MIST, alpha, u * 5.6 + i)
		v.puff(feather - NEAR * .13, .29 + .13 * kick, HAZE, alpha * .56, 1, u)
		v.ribbon(sweep - UP * .19, feather, .109, MAUVE, alpha * .76 * kick, 4, u)


func _mantle(v, e, u:float) -> void:
	if e.phase != "passive": return
	var buckle:Vector3 = e.pos + UP * 1.21 + e.dir * .35
	if e.trigger == "evade":
		if e.studio:
			_studio_evade(v, e, u)
			return
		# 肩后固定三道衣褶。里层先转，外层随后翻起，最外侧的布边最后扣回腰后。
		var back:Vector3 = -e.dir
		var side:Vector3 = e.side if e.seed > .5 else -e.side
		var shoulder:Vector3 = e.pos + back * .115 + UP * 1.32
		var deep := Color("15353d")
		var lining := Color("36746f")
		for i in 3:
			var lane := i - 1.0
			var t := clampf((u - .058 * i) / (1.0 - .058 * i), .0, 1.0)
			var fade := _fade(t, .72)
			var kick := _out(t * 3.87) * (1.0 - smoothstep(.31, .82, t))
			var lag := smoothstep(.0, .34, t) * (1.0 - smoothstep(.39, .89, t))
			var pin := shoulder + side * (.132 * lane) - UP * (.052 * i)
			var pleat := pin + back * (.155 + .081 * kick) + side * (.071 * lane) - UP * .22
			var fold := pleat + back * (.114 + .27 * kick) + side * (.092 * lane + .049 * kick) - UP * (.29 - .173 * kick)
			var sweep := fold + back * (.056 + .27 * lag) + side * (.062 * lane + .25 * lag) - UP * (.247 - .194 * lag)
			var hem := sweep - back * (.069 + .123 * lag) + side * (.07 + .17 * lag) - UP * (.14 + .041 * lane)
			var tint := deep.lerp(lining, .55 if i == 1 else .11)
			v.ribbon(pin, pleat, .32, deep, .91 * fade, 6, t)
			v.ribbon(pleat, fold, .43, tint, .98 * fade, 6, t)
			v.ribbon(fold, sweep, .49, tint, .98 * fade, 6, t)
			v.ribbon(sweep, hem, .36, lining, .91 * fade, 6, t)
			if i == 2:
				var seam := side * .095 - UP * .038
				v.ribbon(fold + seam, sweep + seam, .079, COPPER, .89 * fade, 4, t)
				v.ribbon(sweep + seam, hem + seam, .073, GOLD, .78 * fade, 4, t)
			# 碎灰从下卷的边缘脱出，重的先落，余烟在后，始终不高过肩。
			var fall := smoothstep(.047 + .034 * i, .74 + .076 * i, t)
			var dust := hem.lerp(sweep, .24 + .21 * i)
			var drift := dust + (back * (.44 + .17 * i) + side * (.49 - .29 * i)) * fall
			var landing:Vector3 = v.ground(drift, .09)
			drift.y = lerpf(dust.y, landing.y, fall * fall)
			var fleck := fade * sin(PI * fall)
			v.puff(drift, .27 + .31 * fall, Color("778f8b"), .74 * fleck, 1, t)
			v.item("chunk", drift - UP * .052, back + side * lane, .178 - .021 * i, IRON, fleck, t * 9.73 + i)
		return
	if e.trigger == "regen":
		var pulse := sin(PI * smoothstep(.31, 1.0, u))
		for i in 2:
			var s:float = i * 2.0 - 1.0
			var hem:Vector3 = e.pos + e.side * .51 * s - e.dir * .29 + UP * .18
			var t := smoothstep(.13 * i, .72 + .13 * i, u)
			var head := _hop(hem, buckle, t, .28)
			var tail := _hop(hem, buckle, maxf(.0, t - .34), .28)
			v.ribbon(hem, buckle, .19, IRON, .43 * _fade(u, .49), 6, u)
			v.ribbon(tail, head, .18, JADE, .79 * sin(PI * t), 4, u)
			v.glow(head, .24, JADE, .84 * sin(PI * t))
		v.item("coin", buckle, UP, .31, COPPER, _fade(u, .59), .51)
		v.glow(buckle, .39 + pulse * .42, JADE, pulse * .81)
		return
	var alpha := _fade(u, .59)
	var spread := 1.0 - smoothstep(.12, .71, u)
	for i in 2:
		var s:float = i * 2.0 - 1.0
		var shoulder:Vector3 = buckle + e.side * s * .43 - e.dir * .36 + UP * .26
		var hem:Vector3 = e.pos + e.side * s * (.34 + .52 * spread) - e.dir * (.31 + .47 * spread) + UP * (.16 + .42 * spread)
		v.ribbon(shoulder, hem, .72, IRON, .72 * alpha, 6, u)
		v.ribbon(shoulder, hem + e.dir * .42, .35, INK, .77 * alpha, 6, u)
		v.line(shoulder, buckle, .062, GOLD, .71 * alpha)
		v.puff(hem, .69, HAZE, .49 * alpha, 1, u)
	v.item("coin", buckle, UP, .33, COPPER, alpha, .51)
	v.glow(buckle, .51, GOLD, sin(PI * u))


func _gargoyle(v, e, u:float) -> void:
	if e.studio:
		# 石像鬼由人物志的实体展翼。掌下石屑与地面破壳相接，空中不再叠一对石翼。
		if e.phase == "cast":
			for i in 2:
				var palm:Vector3 = e.left if i else e.hand
				var side := ACROSS * (i * 2.0 - 1.0)
				for j in 3:
					var t := clampf(u * 1.26 - .13 * j, .0, 1.)
					var chip := palm + side * (.06 + .07 * j + .12 * t) - UP * (.13 + .29 * t * t)
					v.item("chunk", chip, side - UP * t, .16 - .021 * j, IRON, _out(t * 3.) * _fade(t, .72), j + 2.1 * t)
					v.ribbon(chip, chip + UP * (.08 + .12 * t), .039, VERMILION, .79 * sin(PI * t), 0, t)
		elif e.phase == "release":
			for hit:Vector3 in e.points:
				var fissure := hit + UP * .021
				v.puff(fissure + UP * .079, .58, HAZE, .61 * _fade(u, .36), 1, u)
				v.glow(fissure, .41, VERMILION, .83 * _fade(u, .12))
				for j in 6:
					var t := clampf(1.17 * u - .031 * j, .0, 1.)
					var alpha := _out(t * 9.) * _fade(t, .53)
					var ray:Vector3 = v.axis(e.seed + j * TAU / 6. + hit.x)
					var bend := fissure + ray * .13 + ray.cross(UP) * (.046 if j % 2 else -.046)
					var end := fissure + ray * (.28 + .074 * sin(1.74 * j + hit.x))
					var lift := 4. * t * (1. - t) * (.11 + .025 * (j % 3))
					var chip := fissure.lerp(end, _out(t * 1.28)) + UP * (.044 + lift)
					v.ribbon(fissure, bend, .046, VERMILION, alpha, 0, t)
					v.ribbon(bend, end, .031, VERMILION, alpha, 0, t)
					v.item("chunk", chip, ray + UP * (.74 - t), .17 - .022 * (j % 3), IRON, alpha, j + 3.1 * t)
		return
	if e.phase == "cast":
		for i in 2:
			var hand:Vector3 = e.left if i else e.hand
			var wing:Vector3 = e.side * (i * 2.0 - 1.0)
			for j in 3:
				var p:Vector3 = hand + wing * (.18 + j * .23) + UP * (.18 + u * j * .31)
				v.item("chunk", p, wing + UP * u, .44, IRON, .94, -.45 + j * .41)
				v.line(p - UP * .17, p + UP * .16 + wing * .09, .057, VERMILION, u)
	elif e.phase == "release":
		var alpha := _fade(u, .51)
		var spread := _out(u * 3.2)
		var drop := smoothstep(.29, 1.0, u)
		v.puff(e.origin + UP * .22, 2.28, HAZE, .46 * alpha, 1, u)
		for k:int in e.points.size():
			var hit:Vector3 = e.points[k]
			var core:Vector3 = hit + UP * (.66 + spread * Marks.high(e, k, 1.01))
			v.puff(core, 1.76, VERMILION, .74 * (1.0 - spread), 3, u)
			v.ribbon(hit + UP * .14, core, 1.2, INK, alpha * .59, 1, u)
			for i in 2:
				var s:Vector3 = (e.side * .79 - e.dir * .61) * (i * 2.0 - 1.0)
				var elbow:Vector3 = core + s * (.21 + 1.27 * spread) + UP * (.79 - .56 * drop)
				v.ribbon(core, elbow, .89, IRON, alpha * .89, 4, u)
				v.ribbon(core + UP * .17, elbow + UP * .17, .28, VERMILION, alpha, 0, u)
				v.item("chunk", elbow, s + UP * .45, .92, IRON, alpha, .69 * spread)
				for j in 4:
					var unfurl := _out((u - j * .029) * 3.2)
					var tip:Vector3 = elbow + s * (.19 + .38 * j * unfurl + drop * .31) - e.dir * .24 * j
					tip.y = maxf(hit.y + .13, tip.y - .92 + j * .3 * unfurl - drop * drop * (2.22 + .41 * j))
					var tilt:Vector3 = s * (.17 + .29 * j) - UP * (.84 - .13 * j)
					v.item("chunk", tip, tilt, .94 - .09 * j, IRON, alpha, j * .42 + drop * 5.7)
					v.ribbon(elbow, tip, .71 - .08 * j, IRON if j % 2 else VERMILION, alpha * (.79 - .74 * drop), 4, u)
				v.puff(elbow - UP * (drop * 1.41), 1.06 + drop, IRON, alpha * .59, 1, u)


# 孙新。雾箭为即时点伤，箭在结算处振尾，不新增一条等待命中的飞行物。
# 雾从鞭柄下方凝成短箭。离手后钉住台面，双股雾沿箭杆交叉，不跟随收回的手漂移。
func _studio_mist_arrow(v, e, u:float) -> void:
	var hit:Vector3 = e.pos - ACROSS * 1.13 + NEAR * .17 + UP * .094
	if e.phase == "cast":
		var grip:Vector3 = e.hand
		var aim := (hit - grip).normalized()
		var tip := grip + aim * (.14 + .49 * u)
		v.item("arrow", tip - aim * .31, aim, .62, IRON, u, u * 2.0)
		for i in 2:
			var p := grip + ACROSS * (i * 2.0 - 1.0) * (.31 - .25 * u) - UP * .13
			v.ribbon(p, tip, .16, MIST, .79, 1, u)
		v.glow(tip, .17, FROST, u * .93)
	elif e.phase == "release":
		var alpha := _fade(u, .42)
		var tilt := (-ACROSS * .61 + NEAR * .19 - UP * (.73 + .17 * sin(31.0 * u) * (1.0 - u))).normalized()
		var tail := hit - tilt * .92
		v.item("arrow", hit.lerp(tail, .5), tilt, .92, IRON, alpha, .29)
		v.ribbon(e.hand, hit, .068, FROST, _fade(u * 2.87, .06), 0, u)
		v.glow(hit, .29, FROST, .91 * _fade(u, .11))
		for i in 2:
			var prev := hit
			for j in 8:
				var t := (j + 1) / 8.0
				var a := t * 5.69 + 2.0 * u + i * PI
				var curl := (ACROSS * cos(a) + NEAR * sin(a)) * (.16 + .22 * u) * sin(t * PI * .87)
				var p := hit.lerp(tail, t) + curl + UP * (.15 * t)
				v.ribbon(prev, p, .13 + .22 * sin(PI * t), MIST if i else IRON, alpha * .81, 1, u)
				prev = p
			v.puff(prev, .29 + .21 * u, MIST, .53 * alpha, 1, u)


func _mist_arrow(v, e, u:float) -> void:
	if e.studio:
		_studio_mist_arrow(v, e, u)
		return
	if e.phase == "cast":
		var flight := clampf((u - .37) / .63, .0, 1.)
		var start:Vector3 = e.hand + e.dir * (.28 + minf(.37, u) * .6)
		var end:Vector3 = e.target + UP * .31
		var rise := minf(1.79, .11 * start.distance_to(end))
		var tip := _hop(start, end, flight, rise)
		var aim := (end - start + UP * (4. * rise * (1. - 2. * flight))).normalized()
		var length := 1.08 + .53 * flight
		v.item("arrow", tip - aim * (.5 * length), aim, length, IRON, _out(u * 3.), .29 + (1. - u) * TAU)
		for i in 2:
			var p:Vector3 = e.hand + e.side * (i * 2.0 - 1.0) * (.9 - .67 * u)
			var tail:Vector3 = tip - aim * (1.48 + .33 * i) + e.side * (.16 * (i * 2. - 1.))
			v.ribbon(p.lerp(tail, _out(flight * 2.7)), tip, .43, MIST, .68, 1, u)
		v.glow(tip, .43, FROST, u * .93)
	elif e.phase == "release":
		var alpha := _fade(u, .42)
		var tip:Vector3 = e.target + UP * .31
		var start:Vector3 = e.origin + UP * 1.18
		var rise := minf(1.79, .11 * start.distance_to(tip))
		var tilt := (tip - start - UP * (4. * rise)).normalized()
		tilt = (tilt + UP * (.19 * sin(31. * u) * exp(-5.4 * u))).normalized()
		var tail := tip - tilt * 1.61
		v.item("arrow", tip.lerp(tail, .5), tilt, 1.61, IRON, alpha, .29)
		var last := _hop(start, tip, .68 + .31 * _out(u * 3.), rise)
		v.ribbon(last, tip, .23, FROST, _fade(u * 2.87, .06), 0, u)
		v.glow(tip, 1.18, FROST, .91 * _fade(u, .11))
		for i in 2:
			var s:float = i * 2.0 - 1.0
			var prev:Vector3
			for j in 8:
				var t := j / 7.0
				var p:Vector3 = tip + e.dir * ((t - .42) * e.r) + e.side * s * sin(t * 5.69 + u + i * .41) * (.54 + u * e.r * .59)
				p += UP * (.71 + .48 * cos(t * PI + i * PI + 2.0 * u))
				if j > 0: v.ribbon(prev, p, .61 + .59 * sin(PI * t) + .46 * u, MIST if i else IRON, alpha * .82, 1, u)
				prev = p
			v.puff(prev, .84 + 1.47 * u, MIST, .49 * alpha, 1, u)


# 护甲沿两翼错层扣合。下排在前，上排在后，峰线由外向内依次升起。
func _studio_lamellar(v, e, u:float) -> void:
	if e.phase == "cast":
		for i in 3:
			var t := (i + .5) / 3.0
			var p := _hop(e.hand, e.left, t, .19 - .26 * u)
			v.item("scale", p, UP + e.dir * (.45 - u), .23, IRON, 1.0, u * 2.3 + i)
			v.glow(p, .13, MIST, u * .64)
	elif e.phase == "release":
		var alpha := _fade(u, .61)
		for i in 2:
			var side := ACROSS * (i * 2.0 - 1.0)
			for j in 3:
				var x := (j - 1) * .31
				var face := (NEAR + side * (x * 1.9 + .27)).normalized()
				var span := Vector3(-face.z, .0, face.x)
				for k in 2:
					var t := _out((u - .07 * k - .026 * (2 - j)) * 2.87)
					var lift := .34 + (.19 + .46 * k + .18 * j) * t
					var body:Vector3 = e.pos + side * (.93 + x + .082 * k + .09 * (1.0 - t)) + UP * lift - NEAR * (x * 1.16 + .29 * k)
					v.prop("scale", body, _front(face, span, .53 - .37 * t, .57), IRON if k else MIST, alpha)
					var rim := body + UP * .21 - face * .036
					v.ribbon(rim - span * .16, rim + span * .16, .043, FROST, .79 * alpha, 0, u)
					v.glow(rim, .13, GLACIER, alpha * (.29 + .64 * sin(PI * t)))
			for j in 2:
				var edge:Vector3 = e.pos + side * (.76 + .33 * j) + UP * (.21 + .09 * sin(6.4 * u + j))
				v.ribbon(edge - NEAR * .67 + side * .12, edge, .19, GLACIER, alpha * .74, 1, u)
				v.ribbon(edge, edge + NEAR * .61 - side * .29, .14, MIST, alpha * .66, 1, u)


func _lamellar(v, e, u:float) -> void:
	if e.studio:
		_studio_lamellar(v, e, u)
		return
	if e.phase == "cast":
		for i in 3:
			var t := (i + .5) / 3.0
			var p := _hop(e.hand, e.left, t, .76 - .63 * u)
			v.item("scale", p, UP + e.dir * (.45 - u), .44, IRON, 1.0, u * 2.3 + i)
			v.glow(p, .31, MIST, u * .64)
	elif e.phase == "release":
		var alpha := _fade(u, .61)
		for i in 6:
			var ang := TAU * i / 6.0
			for j in 2:
				var t := _out((u - j * .07) * 2.87)
				var theta := ang + j * .45 + (1.0 - t) * .63
				var f:Vector3 = e.dir * cos(theta) + e.side * sin(theta)
				var offset:Vector3 = e.dir * 2.16 * cos(theta) + e.side * 1.32 * sin(theta)
				var p:Vector3 = e.pos + offset + f * (.79 - .79 * t + .08 * j) + UP * (.36 + (.86 + .69 * j) * t)
				v.prop("scale", p, _front(f, Vector3(-f.z, .0, f.x), .29 * t, 1.28), IRON if j else MIST, alpha)
				var rim:Vector3 = p + UP * .47 - f * .13
				var across := Vector3(-f.z, .0, f.x) * .43
				v.ribbon(rim - across, rim + across, .18, FROST, alpha * (.52 + .46 * sin(PI * t)), 0, u)
		for i in 4:
			var dir:Vector3 = v.axis(i * PI * .5 + e.seed)
			var edge:Vector3 = v.ground(e.origin + dir * e.r * _out(u * 1.37), .22)
			var across := Vector3(-dir.z, .0, dir.x) * 1.54
			v.ribbon(edge - across - dir * .36, edge + UP * .49, .81, GLACIER, alpha * .69, 1, u)
			v.ribbon(edge + UP * .49, edge + across - dir * .36, .81, GLACIER, alpha * .69, 1, u)


func _hoarfrost(v, e, u:float) -> void:
	if e.phase != "passive": return
	var alpha := _fade(u, .53)
	var f:Vector3 = (e.dir + UP * .52).normalized()
	var tip:Vector3 = e.hand + f * .94
	v.item("whip", e.hand + f * .42, f, 1.07, IRON, .87 * alpha, .32)
	v.ribbon(e.hand, e.hand.lerp(tip, _out(u * 1.7)), .21, FROST, alpha, 7, u)
	for i in 3:
		var t := clampf((u - i * .12) * 1.43, .0, 1.0)
		var p:Vector3 = e.hand.lerp(tip, .56 + i * .22) + e.side * (i - 1) * t * .35 - UP * .71 * t * t
		v.item("crystal", p, UP + e.dir * t, .28, GLACIER, sin(PI * t), i + t * 3.2)
		v.glow(p, .21, FROST, sin(PI * t))
	if e.trigger == "slow":
		if not e.studio:
			# 只在已结算减速的目标脚下结霜，长短冰纹错开，冰棱向外倾斜让出小腿。
			var heel:Vector3 = e.target + UP * .103
			var lock := _out(u * 4.3)
			var extent := clampf(e.aim_height / 1.14, .75, 1.21)
			v.puff(heel + UP * .15, 1.12 + .63 * lock, MIST, alpha * .78, 1, u)
			for i in 5:
				var angle:float = i * TAU / 5.0 + .37 + .11 * cos(3.17 * i + e.seed)
				var ray:Vector3 = e.dir * cos(angle) + e.side * sin(angle)
				var crosswise := Vector3(-ray.z, .0, ray.x)
				var growth := _out((u - .023 * i) * 4.91)
				var reach := (.83 + .19 * cos(i * 2.31)) * extent
				var root:Vector3 = v.ground(e.target + ray * reach, .093)
				var end_pos := heel.lerp(root, growth)
				var notch := heel.lerp(end_pos, .56) + crosswise * (.069 * growth)
				var split := notch + (ray * .18 - crosswise * .23) * growth
				v.ribbon(heel, notch, .21, GLACIER, alpha, 7, u)
				v.ribbon(notch, end_pos, .14, FROST, alpha, 0, u)
				v.ribbon(notch, split, .104, GLACIER, alpha, 0, u)
				var axis := (UP + ray * (.58 + .14 * sin(i)) - crosswise * .17).normalized()
				var length := growth * (.43 + .29 * (i % 2) + .11 * sin(PI * u))
				v.item("crystal", notch + axis * length * .39, axis, length, FROST if i % 2 else GLACIER, alpha, 1.21 * i)
				if i % 2 == 1:
					v.glow(notch + axis * length * .84, .19, FROST, alpha * growth)
			return
		var foot:Vector3 = e.target + UP * .19
		v.puff(foot + UP * .31, 1.34 + .72 * u, MIST, alpha * .72, 1, u)
		for i in 2:
			var shard:Vector3 = e.side * (i - .5)
			v.ribbon(foot + shard, foot - shard * .19 + UP * .31, .26, MIST, alpha * .83, 7, u)
			v.item("crystal", foot + shard, UP + shard, .44 * _out(u * 4.0), FROST, alpha, i)


# 盾面朝局部 +Y，局部 +Z 抬起为盾顶。
static func _front(f:Vector3, side:Vector3, pitch:float, size:float) -> Basis:
	return Basis(side * size, (f * cos(pitch) + UP * sin(pitch)) * size, (UP * cos(pitch) - f * sin(pitch)) * size)


# 右肩外生出十二刻的反拨盾盘，双层盾心在两次重击下各退半寸，再弹回原位。
func _studio_borrowed_life(v, e, u:float) -> void:
	var center:Vector3 = e.pos + ACROSS * .85 + UP * 1.07 - NEAR * .18
	var normal := (NEAR - ACROSS * .24).normalized()
	var right := UP.cross(normal)
	if e.phase == "cast":
		for i in 6:
			var angle := i * TAU / 6.0 - u * 1.09
			var axis := right * cos(angle) + UP * sin(angle)
			var p := center + axis * (.53 - .19 * u)
			v.item("scale", p, axis, .21, IRON, .88 * u, i + u)
			v.ribbon(p, center, .087, MIST, u * .69, 4, u)
		v.glow(center, .37 - .18 * u, VERMILION, u)
	elif e.phase == "release":
		var alpha := _fade(u, .76)
		var stop := _out(u * 2.14)
		var beat := maxf(.0, 1.0 - absf(u - .15) * 10.2) + maxf(.0, 1.0 - absf(u - .59) * 8.9)
		var face := center + normal * (.23 - .11 * stop - .09 * beat)
		var pitch := .61 - .49 * stop + .12 * beat
		var plate := _front(normal, -right, pitch, .93)
		v.prop("shield", face, plate, IRON, alpha)
		v.prop("shield", face + plate.y * .11, _front(normal, -right, pitch, .42 + beat * .13), GOLD, alpha)
		v.glow(face + plate.y * .24, .23 + beat * .25, VERMILION, alpha * (.46 + .48 * beat))
		var radius := .56 - .052 * stop + .03 * beat
		var axis := plate.z.normalized()
		var hub := face + plate.y * .058
		for i in 12:
			var angle := i * TAU / 12.0 - 2.8 * stop
			var arm := right * cos(angle) + axis * sin(angle)
			var mark := hub + arm * radius
			var major := i % 3 == 0
			var frame := _front(normal, -right, pitch, .19 if major else .124)
			v.prop("scale", mark, frame.rotated(plate.y.normalized(), PI * .5 - angle), GOLD if major else IRON, alpha)
			var next := angle + TAU / 12.0
			var to := hub + (right * cos(next) + axis * sin(next)) * radius
			v.ribbon(mark, to, .032, MIST, alpha * (.63 + .28 * beat), 0, u)
			if major:
				v.ribbon(mark - arm * .19, mark + arm * .13, .114, GLACIER, alpha * (.49 + .37 * beat), 4, u)
		var hand := right * sin(TAU * stop) + axis * cos(TAU * stop)
		var pin := face + plate.y * .23
		v.line(pin, pin + hand * .39, .016, GOLD, alpha * .89)
		v.glow(pin + hand * .39, .084, CHALK, alpha)


func _borrowed_life(v, e, u:float) -> void:
	if e.studio:
		_studio_borrowed_life(v, e, u)
		return
	if e.phase == "cast":
		var p:Vector3 = e.pos + UP * 1.44
		for i in 6:
			var f:Vector3 = v.axis(TAU * i / 6.0 - u * 1.09)
			v.item("scale", p + f * (1.89 - .54 * u), UP - f * u * .49, .63, IRON, .88 * u, i + u)
			v.ribbon(p + f * (1.89 - .54 * u), p, .28, MIST, u * .56, 4, u)
		v.glow(p, 1.61 - .71 * u, VERMILION, u)
	elif e.phase == "release":
		var alpha := _fade(u, .76)
		var stop := _out(u * 2.14)
		var beat := maxf(.0, 1.0 - absf(u - .15) * 10.2) + maxf(.0, 1.0 - absf(u - .59) * 8.9)
		# 此招只护本人。十二瓣与抬手的六片甲保持同一相位，向胸口合拢。
		var center:Vector3 = e.pos + UP * (1.44 - .14 * stop)
		var face:Vector3 = center + e.dir * (1.69 - .37 * stop + .14 * beat)
		var pitch := .85 - .63 * stop + .13 * beat
		var shield_yaw := .38 + .39 * (1.0 - stop)
		var normal:Vector3 = e.dir * cos(shield_yaw) + e.side * sin(shield_yaw)
		var across := Vector3(-normal.z, .0, normal.x)
		v.prop("shield", face, _front(normal, across, pitch, 2.04), IRON, alpha)
		v.prop("shield", face + normal * .18 + UP * .1, _front(normal, across, pitch, .93 + beat * .23), GOLD, alpha)
		v.glow(face + e.dir * .39, .73 + beat * .71, VERMILION, alpha * (.46 + .48 * beat))
		var radius := 1.35 - .33 * stop + .16 * beat
		for i in 12:
			var ang := i * TAU / 12.0 - 1.09 - 2.8 * stop
			var f:Vector3 = v.axis(ang)
			var lift := .33 * sin(ang) * stop
			var outer := center + f * radius + UP * lift
			var major := i % 3 == 0
			var flash := alpha if i % 2 == 0 else alpha * smoothstep(.0, .14, u)
			v.prop("scale", outer, _front(f, Vector3(-f.z, .0, f.x), .39 + .19 * beat, .77 if major else .57), GOLD if major else IRON, flash)
			var next_angle := ang + TAU / 12.0
			var next_mark:Vector3 = center + v.axis(next_angle) * radius + UP * (.33 * sin(next_angle) * stop)
			v.ribbon(outer, next_mark, .149, MIST, flash * (.53 + .28 * beat), 0, u)
			if major:
				v.ribbon(outer - UP * .81, outer + UP * .46, .34, GLACIER, flash * (.33 + .32 * beat), 4, u)
				v.item("link", outer - UP * .18, f, .29, COPPER, flash, .27 + .41 * beat)
		var hand:Vector3 = v.axis(PI * .5 - TAU * stop)
		v.line(center, center + hand * radius, .067, GOLD, alpha * .78)


# 顾大嫂。藤牢贴横向墙线，踏青遁的土屑只从实际落脚处溅出。
func _bramble(v, e, u:float) -> void:
	var twig := Color("62713d")
	var shoot := Color("a3af5c")
	# 台左斜列五丛荆棘，先让出双刀收势的位置。钩尖和两股藤蔓共用一条地线。
	var along:Vector3 = -ACROSS * .92 - NEAR * .392 if e.studio else e.side
	var front:Vector3 = NEAR * .92 - ACROSS * .392 if e.studio else e.dir
	var bed:Vector3 = e.pos - ACROSS * 1.08 - NEAR * .16 if e.studio else e.target
	var spread := .49 if e.studio else 1.0
	if e.phase == "cast":
		for i in 2:
			var hand:Vector3 = e.left if i else e.hand
			var hook:Vector3 = bed + (along * e.len * (i - .5) * u + UP * .12) * spread
			if not e.studio: hook = v.ground(hook, .12)
			v.ribbon(hand, hook, .18 * spread, twig, u * .68, 6, u)
			v.item("leaf", hook, along * (2 * i - 1) + UP * u, .55 * spread, shoot, u, 2.0 * u)
	elif e.phase == "release":
		if e.studio: v = StageMark.new(v, e.target, bed, spread, .51)
		var alpha := _fade(u, .67)
		var prev_a:Vector3
		var prev_b:Vector3
		for j in 9:
			var x := j / 8.0
			var growth := _out((u - .21 * absf(x - .5)) * 3.72)
			var base:Vector3 = v.ground(e.target + along * (x - .5) * e.len, .12)
			var top := base + UP * (.23 + growth * (.76 + .19 * sin(PI * x)))
			var angle := x * TAU * 1.29 - growth * .65
			var swell:Vector3 = (UP * cos(angle) + front * sin(angle)) * (.15 + .29 * growth)
			var a := top + swell
			var b := top - swell
			if j > 0:
				v.ribbon(prev_a, a, .205, twig, alpha * .74, 6, u)
				v.ribbon(prev_b, b, .148, shoot, alpha * .51, 6, u)
			if j % 2 == 0:
				var stalk:Vector3 = (UP + along * (.31 * sin(1.4 * j)) + front * (.2 * cos(j))).normalized()
				var h := .31 + growth * (1.84 + .32 * sin(j))
				v.item("briar", base + stalk * h * .5 - UP * .12, stalk, h, twig, alpha, j * .74)
			else:
				var thorn:Vector3 = UP * .56 + front * (1.0 if j % 4 == 1 else -1.0)
				v.item("needle", top + thorn * (.34 * growth), thorn, 1.07 * growth + .14, GOLD, alpha * growth)
				v.item("leaf", top + UP * (.63 * growth), thorn + along * .57, .76 * growth, shoot, alpha * growth, growth * j)
			prev_a = a
			prev_b = b


func _grass_step(v, e, u:float) -> void:
	if e.studio: v = StageMark.new(v, e.target, e.target, .62, .64)
	if e.phase == "cast":
		for i in 5:
			var ang := i * TAU * .2 + u * 1.92
			var f:Vector3 = v.axis(ang)
			var p:Vector3 = e.origin + f * (1.18 - .74 * u) + UP * (.24 + u * (1.12 + .17 * i))
			v.item("leaf", p, UP - f * u, .75, MOSS, u, ang)
			v.ribbon(p - f * .32 - UP * .62, p, .34, JADE, .68 * u, 4, u)
	elif e.phase == "release":
		var alpha := _fade(u, .42)
		var spring := 1.0 - _out(u * 1.69) + .14 * sin(PI * 4.0 * u) * (1.0 - u)
		var moved:bool = e.origin.distance_squared_to(e.target) > .12
		if moved: v.puff(e.origin + UP * (.74 + u), 1.92 + u, MOSS, alpha * .74, 1, u)
		v.puff(e.target + UP * .31, 1.23 + 2.31 * _out(u * 2.71), JADE, alpha * .61, 1, u)
		for i in 6:
			var f:Vector3 = v.axis(i * PI / 3.0 + e.seed)
			if moved:
				var curl:Vector3 = v.axis(i * PI / 3.0 + e.seed + 1.87 * u)
				var p:Vector3 = e.origin + curl * (.77 + u * .83) + UP * (1.69 - 1.33 * u * u + .42 * cos(i))
				var knee:Vector3 = e.origin + f * .92 + UP * .91
				v.item("leaf", p, curl + UP * cos(4.3 * u), .89, SAP, alpha, u * TAU + i)
				v.ribbon(e.origin + UP * .19, knee, .52, MOSS, .81 * alpha, 4, u)
				v.ribbon(knee, p, .41, JADE, .69 * alpha, 4, u)
			var root:Vector3 = v.ground(e.target + f * (.42 + .21 * e.r), .09)
			var grass := (UP * (1.11 - spring) + f * (.21 + .9 * spring)).normalized()
			v.item("reed", root + grass * .71, grass, 1.53, MOSS, alpha, i)
			v.ribbon(e.target + UP * .14, root + f * .36 + UP * .29, .52, JADE, alpha * .78, 0, u)
			var clod := root + f * u * .76 + UP * (u * (1.0 - u) * (1.53 + i * .23))
			v.item("chunk", clod, f, .23, COPPER, alpha, 9.0 * u)


# 庄客脚下起尘，竹竿立在各自外肩后方，旗面迎向来路，留出劈砍的净空。
func _studio_retainers(v, e, u:float) -> void:
	var crossing:Vector3 = e.hand.lerp(e.left, .5) + UP * .31 + e.dir * .24
	if e.phase == "cast":
		for i in 2:
			var grip:Vector3 = e.left if i else e.hand
			var tip:Vector3 = crossing + e.side * (i - .5) * (.79 - 1.05 * u)
			v.item("dao", grip.lerp(tip, .5), tip - grip, grip.distance_to(tip) + .07, IRON, 1.0, i * PI)
			v.line(grip, tip, .019, CHALK, .8 * u)
	elif e.phase == "release":
		var alpha := _fade(u, .55)
		v.glow(crossing, .28, GOLD, .81 * _fade(u * 2.19, .09))
		if u < .46: v.burst(crossing, UP, .29, GOLD, u / .46, 4, 0)
		for hit:Vector3 in e.points:
			var side:Vector3 = ACROSS if (hit - e.pos).dot(ACROSS) > .0 else -ACROSS
			var root := hit + side * .23 - NEAR * .18
			var height := .38 + 1.32 * _out(u * 3.5)
			var top := root + UP * height
			var flutter := sin(9.1 * u + side.x)
			var cloth := (-side + NEAR * (.36 + .16 * flutter)).normalized()
			var tail := top + cloth * (.18 + .42 * _out(u * 2.9)) - UP * (.19 + .07 * flutter)
			v.ribbon(crossing, crossing + side * .24 - UP * .22, .062, CHALK, .76 * _fade(u * 1.59, .0), 0, u)
			v.ribbon(crossing, hit + UP * .11, .083, JADE, .67 * _fade(u, .12), 4, u)
			v.prop("bamboo", root.lerp(top, .5), Basis(side * .43, UP.cross(side) * .51, UP * height), MOSS, alpha)
			v.prop("banner", top - UP * .19, Basis(cloth, UP.cross(cloth), UP).scaled(Vector3.ONE * .47), GOLD, alpha)
			v.ribbon(top - UP * .071, tail, .105, MOSS, alpha, 6, u)
			v.ribbon(top - UP * .11, tail - UP * .066, .038, GOLD, alpha, 6, u)
			v.puff(hit + UP * .11, .33 + .29 * u, COPPER, alpha * .63, 1, u)


func _retainers(v, e, u:float) -> void:
	if e.studio:
		_studio_retainers(v, e, u)
		return
	if e.phase == "cast":
		var crossing:Vector3 = e.hand.lerp(e.left, .5) + UP * .72 + e.dir * .48
		for i in 2:
			var grip:Vector3 = e.left if i else e.hand
			var tip:Vector3 = crossing + e.side * (i - .5) * (1.81 - 2.35 * u)
			v.item("dao", grip.lerp(tip, .5), tip - grip, grip.distance_to(tip) + .18, IRON, 1.0, i * PI)
			v.line(grip, tip, .072, CHALK, .8 * u)
	elif e.phase == "release":
		var crossing:Vector3 = e.origin + UP * 1.73 + e.dir * .48
		var alpha := _fade(u, .55)
		v.glow(crossing, .96, GOLD, .81 * _fade(u * 2.19, .09))
		for i in 2:
			var f:Vector3 = e.side * (i * 2.0 - 1.0) * (.51 + .69 * _out(u * 3.3)) - UP * .59
			v.ribbon(crossing, crossing + f, .23, CHALK, .76 * _fade(u * 1.59, .0), 0, u)
		if u < .46: v.burst(crossing, UP, .91, GOLD, u / .46, 4, 0)
		for k:int in e.points.size():
			var hit:Vector3 = e.points[k]
			var f:Vector3 = (hit - e.origin).slide(UP)
			f = f.normalized() if f.length_squared() > .01 else e.dir
			var root:Vector3 = v.ground(hit - f * .61, .025)
			var top := root + UP * (.59 + (.86 + Marks.high(e, k, 1.12)) * _out(u * 3.5))
			var tail:Vector3 = top + f * (.31 + 1.22 * _out(u * 2.9)) - UP * (.41 + .38 * sin(9.1 * u))
			v.ribbon(crossing, root + UP * .11, .32, JADE, .67 * _fade(u, .12), 4, u)
			v.item("bamboo", root.lerp(top, .5), UP, root.distance_to(top), MOSS, alpha, u)
			v.item("banner", top - UP * .58, UP, 1.64, GOLD, alpha, atan2(f.z, f.x) + u * .49)
			v.ribbon(top - UP * .24, tail, .56, MOSS, alpha, 6, u)
			v.ribbon(top - UP * .34, tail - UP * .21, .15, GOLD, alpha, 6, u)
			v.puff(root, .91 + 1.16 * u, COPPER, alpha * .49, 1, u)


func _tiger_crown(v, e, u:float) -> void:
	if e.studio: v = StageMark.new(v, e.origin, e.pos - NEAR * .62, .45, .47)
	if e.phase == "cast":
		for i in 3:
			var p:Vector3 = e.pos + e.side * (i - 1.0) * .46 + e.dir * .69 + UP * .27
			var tip := p + UP * (.44 + 1.81 * u)
			v.ribbon(p, tip, .28, MOSS, u, 4, u)
			v.item("leaf", tip, UP + e.side * (i - 1.0) * .44, .62, GOLD, u, i + u)
	elif e.phase == "release":
		var alpha := _fade(u, .54)
		if not e.remote:
			var open := _out(u * 3.91)
			var heart:Vector3 = e.origin + UP * (1.72 + 1.13 * open)
			v.ribbon(e.origin + UP * .11, heart, .91, MOSS, alpha * .75, 4, u)
			v.puff(heart, 1.94, GOLD, .81 * alpha, 1, u)
			var span:Vector3 = ACROSS if e.studio else e.side * .74 - e.dir * .67
			for i in 5:
				var s:float = (i - 2.0) * .5
				var branch:Vector3 = span * s * (1.24 + 1.63 * open) + UP * (1.81 - 1.37 * absf(s)) + e.dir * .47
				var knuckle := heart + branch
				var claw:Vector3 = e.dir + e.side * .21 * s - UP * (.29 + u * .92)
				v.item("bamboo", heart + branch * .5, branch, branch.length(), MOSS, alpha, i + u)
				v.item("leaf", knuckle, branch, 1.49, SAP, alpha, s * .76)
				v.ribbon(knuckle, knuckle + claw, .48, GOLD, alpha, 0, u)
				v.ribbon(knuckle + claw, knuckle + claw * 1.13 - UP * .74, .27, JADE, alpha, 0, u)
		# 全图受击逐点独立，不从本体牵线到视野边缘。
		for index:int in e.points.size():
			var hit:Vector3 = e.points[index]
			var h := Marks.high(e, index, 1.08)
			var sweep:Vector3 = v.axis(e.seed + .27 * hit.x + .39 * hit.z)
			var side := Vector3(-sweep.z, .0, sweep.x)
			for j in 3:
				var bottom:Vector3 = hit + side * .42 * (j - 1.0) + UP * .15 + sweep * .59
				var top:Vector3 = bottom + UP * (h + 1.53 - .24 * absf(j - 1.0)) - sweep * 1.42
				v.ribbon(top.lerp(bottom, u), bottom, .43, SAP if j == 1 else JADE, _fade(u * 1.49, .11), 0, u)
			v.puff(hit + UP * .41, 1.44 + u, SAP, _fade(u * 1.51, .21), 0, u)
			v.item("leaf", hit + UP * (.22 + 1.47 * (1.0 - u * u)) + side * u, sweep, .63, GOLD, alpha, 7.42 * u)


# 张青。箭上毒液、风中药草和落地毒荚各有不同重量。
func _venom(v, e, u:float) -> void:
	if e.phase != "passive": return
	var alpha := _fade(u, .53)
	if e.trigger == "slow":
		var hit:Vector3 = e.target + e.dir * .42 + UP * (1.13 if e.studio else e.aim_height)
		var heel:Vector3 = e.target + e.dir * .63 + UP * .23
		var drip := clampf(u * 1.59, .0, 1.)
		var bead := hit.lerp(heel, drip * drip)
		if not e.studio:
			var shaft:Vector3 = (e.dir - UP * (.161 + .11 * sin(24. * u) * (1. - u))).normalized()
			v.item("arrow", hit - shaft * .69, shaft, 1.23, MOSS, alpha, .23)
			v.line(hit - shaft * .37, hit, .06, SAP, alpha, 1.28)
		v.ribbon(hit, bead, .37, SAP, .87 * alpha, 2, u)
		v.glow(bead, .54, SAP, alpha)
		for i in 2:
			var prev := bead
			for j in 4:
				var t := (j + 1) * .25
				var ang := t * _out(u * 2.17) * (2.73 - .21 * i)
				var mist:Vector3 = heel + (e.dir * cos(ang) + e.side * (2.0 * i - 1.0) * sin(ang)) * .87 - e.dir * .63
				mist += UP * (.11 + .36 * t * (1.0 - u))
				v.ribbon(prev, mist, .61, MAUVE, .92 * alpha, 1, u)
				if j == 1:
					v.puff(mist, .83 + u * .73, HAZE, .88 * alpha, 1, u)
					v.glow(mist, .43, SAP, alpha)
				prev = mist
		return
	if e.trigger == "on_hit":
		var contact:Vector3 = e.target + UP * (.84 if e.studio else e.aim_height)
		v.puff(contact, .54 + .48 * u, HAZE, .64 * alpha, 2, u)
		for i in 3:
			var spray:Vector3 = e.dir * .58 + e.side * (i - 1.0) * .87
			var bead := contact + spray * _out(u) + UP * (u * (1.06 + i * .16 - 1.72 * u))
			v.ribbon(bead - spray * .41, bead, .21, SAP, alpha, 2, u)
			v.glow(bead, .32, SAP, alpha)
		return
	var f:Vector3 = (e.dir - UP * .25).normalized()
	var tip:Vector3 = e.hand + f * .82
	var drop := tip - UP * (.065 + .83 * u * u)
	v.item("arrow", tip - f * .5, f, 1.06, IRON, alpha, u * .47)
	v.ribbon(tip - f * .36, tip, .19, HAZE, alpha, 4, u)
	v.glow(tip, .38, SAP, .71 * alpha)
	v.ribbon(tip, drop, .093, SAP, _fade(u * 1.45, .42), 2, u)
	v.puff(drop, .21 + .09 * u, MAUVE, alpha, 2, u)
	v.glow(drop, .16, SAP, alpha)


func _miasma(v, e, u:float) -> void:
	if e.phase == "cast":
		for i in 4:
			var f:Vector3 = v.axis(i * PI * .5 + u * 2.8)
			var p:Vector3 = e.hand + f * (1.28 - 1.06 * u) + UP * (.42 * sin(i + u * 3.41))
			v.item("leaf", p, f + UP * u, .44, MOSS, u, i * 1.17 + u * 2.8)
			v.ribbon(p, e.hand, .31, MAUVE, .78 * u, 1, u)
	elif e.phase == "release":
		var alpha := _fade(u, .38)
		for i in 2:
			var s:float = i * 2.0 - 1.0
			var prev:Vector3 = e.origin + UP * .76
			for j in 10:
				var x := (j + 1) / 10.0
				var twist := x * 8.84 - u * 4.1
				var base:Vector3 = e.origin.lerp(e.end, x) + e.side * s * sin(twist) * e.width * .31
				if j % 2 == 0: base = v.ground(base)
				var p := base + UP * (.87 + s * .52 * cos(twist))
				v.ribbon(prev, p, 1.16 + .58 * u, HAZE if i else MOSS, .84 * alpha, 1, u)
				if j % 3 == i:
					var center := prev.lerp(p, _out(u))
					v.puff(center, 1.01 + 1.6 * u, MAUVE if i else SAP, .46 * alpha, 1, u)
					v.item("leaf", center + UP * (.19 + .37 * sin(PI * u)), e.dir + UP * sin(twist), .66, SAP, alpha, j + u * 9.2)
				prev = p


func _poison_post(v, e, u:float) -> void:
	if e.phase == "cast":
		var p:Vector3 = e.left.lerp(e.hand, .5)
		v.item("gear", p, e.dir, .61, COPPER, .95, u)
		v.item("bamboo", p + UP * .22, UP - e.dir * .72, .91, MOSS, .93, .7)
		v.item("needle", p + UP * .34, e.dir + UP * (.91 - u), .72, SAP, u)
		v.puff(p, .43 + .21 * u, HAZE, .8 * u, 1, u)
	elif e.phase == "release":
		# 桩的首发在 0.35 个脉冲后。首发前立稳，之后棘轮逐齿上弦。
		var age:float = e.age
		var pulse := maxf(.1, float(e.fx.get("pulse", .5)))
		var step := age / pulse + .65
		var tooth := floorf(step) + smoothstep(.62, 1.0, fmod(step, 1.0))
		var alpha := smoothstep(.0, .27, e.span - age)
		var unfold := _out(age / minf(.17, pulse * .35)) * alpha
		# 朝向只取已看见的射击。待机姿态由桩位决定，不能由桩反推出布设者。
		var last_fire := float(e.fx.get("_last_fire_age", -1.0))
		var recoil := _fade((age - last_fire) / .24, .02) if last_fire >= .0 else .0
		var base_angle:float = e.target.x * .81 + e.target.z * .32
		var mount:Vector3 = v.axis(base_angle)
		var gear:Vector3 = v.axis(.63 * tooth + base_angle)
		var f:Vector3 = e.dir if last_fire >= .0 else gear
		var s := Vector3(-f.z, .0, f.x)
		var foot:Vector3 = e.target + UP * .13
		var pivot := foot + UP * (.28 + 1.21 * unfold)
		var hub := pivot - f * .22 * recoil + UP * .08 * recoil
		v.item("stone", foot, mount, .97, COPPER, alpha)
		v.item("bamboo", foot.lerp(pivot, .5), UP, .43 + 1.32 * unfold, MOSS, alpha, .33)
		v.item("gear", pivot - UP * .16, gear, 1.12, COPPER, alpha)
		v.item("gear", foot + UP * .31, mount, .92, IRON, alpha)
		v.item("bottle", hub + UP * .51, UP - f * .21 * recoil, .88, e.color, alpha, .69)
		v.puff(hub + UP * .95, .43 + .21 * sin(age * 4.0), HAZE, .53 * alpha, 1, fmod(age * .71, 1.0))
		v.glow(hub + UP * .62, .69, SAP, alpha * (.51 + .14 * sin(age * 5.0)))
		for i in 2:
			var outward:Vector3 = s * (i * 2.0 - 1.0)
			var limb := outward * (.14 + 1.02 * unfold) - f * (.19 - .26 * recoil) - UP * (.72 * (1.0 - unfold))
			var bow_tip := hub + limb
			var nock := hub - f * (.31 + .24 * fmod(step, 1.0))
			_timber(v, hub, bow_tip, .093, COPPER, alpha)
			v.item("leaf", bow_tip, outward + UP * .38, .67, MOSS, alpha, age * .51 + i)
			v.line(bow_tip, nock, .043, JADE, alpha * .75, .61)
			v.item("needle", hub + outward * .38 + f * .26, f, 1.19, SAP, alpha * (1.0 - recoil))
			var brace:Vector3 = v.axis(base_angle + (i * 2.0 - 1.0) * 1.29)
			v.item("bamboo", foot + UP * .41 + brace * .32, UP - brace * .71, 1.21, MOSS, alpha, .14 + i)
		if age < .61:
			v.burst(foot, UP, 1.32, COPPER, age / .61, 5, 1)
	elif e.phase == "fire":
		# 按弩身后坐量对齐机匣；弹道取真实身高，命中处只保留一枚实针。
		var recoil := _fade(e.age / .24, .02)
		var hub:Vector3 = e.origin + UP * (1.62 + .08 * recoil) - e.dir * (.22 * recoil)
		var hit:Vector3 = e.target + UP * (.94 if e.studio else e.aim_height)
		var f := hub.direction_to(hit)
		if f.is_zero_approx(): f = e.dir
		var alpha := _fade(u, .29)
		v.puff(hub - f * .38 * u, .42 + .62 * u, HAZE, alpha, 1, u)
		v.line(hub, hit, .063, SAP, alpha, 1.31)
		v.ribbon(hub.lerp(hit, .67 * u), hit, .24, MAUVE, .71 * alpha, 2, u)
		var shaft:Vector3 = (f + e.side * (.18 * sin(21. * u) * exp(-5.1 * u))).normalized()
		v.item("needle", hit - shaft * .36, shaft, .91, IRON, alpha)
		v.puff(hit + f * u * .26, .62 + .55 * u, MOSS, .75 * alpha, 2, u)
		for i in 3:
			var bead:Vector3 = hit + f * u * .49 + e.side * (i - 1) * (.21 + u * .43) + UP * (u * (.91 + .23 * i - 1.55 * u))
			v.glow(bead, .24, SAP, alpha)


# 人物志。荚壳从两手之间绽开，前沿薄雾贴地，瘴气主峰随两翼的种子落下而回卷。
func _studio_seed_burst(v, e, u:float) -> void:
	var bud:Vector3 = e.hand.lerp(e.left, .5) + e.dir * .12 - UP * .12
	if e.phase == "cast":
		v.puff(bud, .23 + .21 * u, HAZE, .73, 2, u)
		for i in 6:
			var f:Vector3 = v.axis(TAU * i / 6.0 + .69 * u)
			var pod := bud + f * (.15 - .07 * u)
			v.item("leaf", pod, UP - f * (1.0 - u), .23 + .08 * u, MOSS, .96, i)
			v.glow(pod + UP * .09, .09 + .05 * u, SAP, .82)
	elif e.phase == "release":
		var alpha := _fade(u, .62)
		var blast := _out(u * 4.2)
		v.puff(bud, .28 + .23 * blast, HAZE, _fade(u * 1.46, .09) * .7, 1, u)
		v.glow(bud, .24, SAP, .88 * _fade(u * 3.5, .06))
		for i in 9:
			var a:float = TAU * i / 9.0 + .13 * sin(i * 4.49) + e.seed * .25
			var ray := ACROSS * cos(a) + NEAR * sin(a)
			var wing := absf(cos(a))
			var foot:Vector3 = e.origin + ACROSS * cos(a) * 1.14 + NEAR * (.78 * sin(a) - .15) + UP * .12
			var t := clampf(u * (1.77 + .33 * (i % 3)), .0, 1.0)
			var grain := _hop(bud, foot, t * (2.0 - t), .12 + .18 * wing)
			var curl := .17 * sin(u * 8.4 + i * 1.57)
			var swell := (.22 + .98 * wing * wing) * sin(PI * u) * (.88 - .31 * sin(a)) * t
			var mist := grain + UP * swell + ACROSS * curl
			var bend := grain.lerp(mist, .53) - ACROSS * curl + NEAR * .11
			var tint := HAZE if i % 2 == 0 else MOSS
			var light := SAP if i % 2 == 0 else MAUVE
			v.ribbon(grain, bend, .22 + .12 * blast, tint, alpha * .81, 1, u)
			v.ribbon(bend, mist, .29 + .16 * blast, tint, alpha * .72, 1, u)
			v.puff(mist, .29 + .39 * blast, tint, .66 * alpha, 1, u)
			v.puff(bend, .32 + .21 * blast, light, .49 * alpha, 1, u)
			v.item("petal", mist + ray * .08, ray + UP * cos(t * PI), .2 + .06 * wing, light, _fade(u, .33), i + u * 6.5)
			v.item("stone", grain, ray, .14, MOSS, alpha, u * 7.3 + i)
			v.glow(grain, .15, SAP, .89 * alpha * blast)


func _seed_burst(v, e, u:float) -> void:
	if e.studio:
		_studio_seed_burst(v, e, u)
		return
	if e.phase == "cast":
		var bud:Vector3 = e.hand.lerp(e.left, .5) + UP * (.31 + .42 * u)
		v.puff(bud, .63 + .88 * u, HAZE, .83, 2, u)
		for i in 6:
			var f:Vector3 = v.axis(TAU * i / 6.0 + .69 * u)
			var pod:Vector3 = bud + f * (.34 + .33 * u)
			v.item("leaf", pod, UP - f * (1.0 - u), .83 + .37 * u, MOSS, .96, i)
			v.glow(pod + UP * .26, .29 + .29 * u, SAP, .86)
	elif e.phase == "release":
		var bud:Vector3 = e.origin + UP * 1.72
		var alpha := _fade(u, .62)
		var blast := _out(u * 4.2)
		v.puff(bud, 1.28 + 3.42 * blast, HAZE, _fade(u * 1.46, .09) * .75, 1, u)
		v.glow(bud, 2.81, SAP, .88 * _fade(u * 3.5, .06))
		for i in 9:
			var a:float = i * TAU / 9.0 + e.seed + .16 * sin(i * 4.49)
			var f:Vector3 = v.axis(a)
			var reach:float = e.r * (.79 + .17 * cos(4.15 * i))
			var landing:Vector3 = v.ground(e.origin + f * reach, .22)
			var t := clampf(u * (1.77 + .33 * (i % 3)), .0, 1.0)
			var grain := bud.lerp(landing, t * (2.0 - t)) + UP * (4.0 * t * (1.0 - t) * (1.11 + .84 * (i % 3)))
			var pod:Vector3 = bud + f * (.46 + blast * (1.43 + .57 * sin(2.3 * i))) + UP * (u * (2.9 + 1.42 * cos(1.7 * i) - 4.72 * u))
			v.item("petal", pod, f + UP * (1.0 - 2.0 * blast), .84 + .16 * cos(i * 4.1), SAP if i % 2 else MOSS, _fade(u, .33), i + u * 6.5)
			var curl := Vector3(-f.z, .0, f.x) * (.93 + .41 * cos(i * 1.69))
			var wake := pod.lerp(grain, .51 + .27 * t) + curl + UP * (.31 + .66 * sin(t * PI))
			v.ribbon(wake, grain, 1.42 + .86 * u, HAZE if i % 2 else MOSS, .78 * alpha, 1, u)
			v.item("stone", grain, f, .49, MOSS, alpha, u * 7.3 + i)
			v.glow(grain, .69, SAP, .8 * alpha * blast)
			if u < .32: v.puff(landing, 1.17 + 1.16 * blast, SAP, .47 * _fade(u / .32, .12), 1, u)
			var cloud := bud.lerp(landing, .34 + .51 * blast) + curl * sin(PI * u) + UP * (.24 + sin(PI * u) * (1.07 + .39 * (i % 2)))
			v.puff(cloud, 1.31 + 3.34 * blast, HAZE if i % 2 == 0 else MOSS, .65 * alpha, 1, u)
			v.puff(wake.lerp(bud, .31) - UP * .42, 1.42 + 2.63 * blast, MAUVE if i % 2 else SAP, .44 * alpha, 1, u)


# 孙二娘。刀背走霜，刃口吐焰。碎冰会滑走，封冻时碎晶反而悬停。
func _cold_flame(v, e, u:float) -> void:
	if e.phase != "passive": return
	var alpha := _fade(u, .44)
	if e.trigger == "on_hit":
		var hit:Vector3 = e.target + UP * (.89 if e.studio else e.aim_height)
		var flank:Vector3 = (e.side * .74 - e.dir * .67)
		var rise := _out(u * 2.21)
		if not e.studio:
			var edge := (flank + UP * (.51 - .37 * rise)).normalized()
			v.item("dagger", hit - edge * (.39 - .26 * rise), edge, .82, IRON, alpha, 1.24)
			v.line(hit - edge * .47, hit + edge * .31, .048, FROST, alpha)
		v.ribbon(hit - flank * .97, hit + flank * .83 + UP * .44, .36, FROST, alpha, 0, u)
		for i in 2:
			var side := flank * (i * 2.0 - 1.0)
			var tip := hit + side * (.39 + .42 * rise) + UP * (.57 + (.94 - .27 * i) * rise)
			v.ribbon(hit + side * .42 - UP * .32, tip, .82, GLACIER, alpha, 3, u)
			var shard := hit + side * (.51 + .58 * rise) + UP * (u * (2.34 - 3.01 * u))
			v.item("crystal", shard, side + UP * u, .36, FROST, alpha, 5.2 * u)
			v.glow(shard, .46, GLACIER, alpha * .87)
		return
	for i in 2:
		var s:float = 1.0 - i * 2.0
		var grip:Vector3 = e.hand if i else e.left
		var f:Vector3 = (e.dir + e.side * s * (.91 - 1.33 * u) + UP * .31 * s).normalized()
		var tip := grip + f * .68
		v.item("dagger", grip + f * .27, f, .86, GLACIER, alpha, s * .46)
		v.ribbon(grip, tip, .19, FROST, alpha, 7, u)
		v.ribbon(tip, tip + UP * (.27 + .38 * sin(PI * u)) - e.dir * .32, .29, GLACIER, alpha, 3, u)
		v.glow(tip, .28, CHALK, alpha * .91)
		v.item("crystal", tip - UP * .48 * u * u + e.side * s * .31 * u, f, .19, FROST, alpha, u * 4.7)


func _ice_dart(v, e, u:float) -> void:
	if e.phase == "cast":
		var spin := 3.41 * u
		var f:Vector3 = e.dir * cos(spin) + e.side * sin(spin)
		var hub:Vector3 = e.hand + UP * .16
		if not e.studio:
			var flight := clampf((u - .43) / .57, .0, 1.)
			var landing:Vector3 = e.target + UP * .66
			hub = _hop(hub, landing, flight, minf(1.34, .09 * hub.distance_to(landing)))
			spin = u * TAU * 1.5 + PI * flight
			f = (e.dir * cos(spin) + e.side * sin(spin) - UP * .34 * flight).normalized()
			if flight > .0:
				v.ribbon(hub - e.dir * 1.26, hub, .22, GLACIER, .78, 7, u)
		v.item("dart", hub, f, .85, IRON, .97, spin)
		v.item("crystal", hub + f * .28, f, .53, GLACIER, u, spin)
		v.arc(hub, atan2(f.z, f.x), .47, FROST, .26, u * .83, .85)
	elif e.phase == "release":
		var p:Vector3 = e.target + UP * .66
		var alpha := _fade(u, .52)
		var flash := _fade(u * 2.8, .04)
		var trail:Vector3 = p + (e.origin + UP * 1.2 - p).limit_length(2.91)
		v.ribbon(trail, p, .26, FROST, .76 * flash, 7, u)
		v.item("dart", p, e.dir - UP * .34, .94, IRON, flash, u * 11.0)
		v.glow(p, 1.54, FROST, flash, 1.42)
		v.puff(p + UP * .19, 1.21 + 1.56 * _out(u * 2.31), MIST, .73 * _fade(u, .18), 1, u)
		for i in 8:
			var a:float = TAU * i / 8.0 + e.seed
			var f:Vector3 = v.axis(a)
			var t := minf(1.0, u * (1.74 + .19 * (i % 3)))
			var reach:float = e.r * (.66 + .21 * cos(4.72 * i))
			var skid := _out((u - 1.0 / (1.74 + .19 * (i % 3))) * 2.07)
			var landing:Vector3 = v.ground(e.target + f * reach * (.68 + skid * .32), .14)
			var shard := _hop(p, landing, t, .67 + .41 * (i % 3))
			var axis := (f + UP * (1.0 - t) * cos(t * 7.81)).normalized()
			var size := .54 + .42 * (i % 2)
			v.item("crystal", shard, axis, size, GLACIER if i % 2 else FROST, alpha, t * 6.0 + i)
			v.ribbon(shard - axis * (.64 + .41 * t), shard, .18 + size * .12, GLACIER, .76 * alpha, 7, u)
			if skid > 0.0:
				v.line(shard - f * skid * reach * .32, shard, .078, FROST, alpha)
			else:
				v.glow(shard, .29, FROST, alpha * _out(t * 2.68))


# 护衾向后抛起，内褶先收、外褶后垂，冰坠牵着两幅绸边回摆。
func _studio_coverlet(v, e, u:float) -> void:
	if e.phase == "cast":
		var a:Vector3 = e.left - e.side * .09 * u
		var b:Vector3 = e.hand + e.side * .09 * u
		for i in 3:
			var hem := -UP * (.055 + i * .069)
			var mid := a.lerp(b, .5) + hem - UP * (.24 - .19 * u)
			v.ribbon(a + hem, mid, .078, MIST, .91, 6, u)
			v.ribbon(mid, b + hem, .078, FROST, .91, 6, u)
		v.item("needle", b, e.dir + UP * u, .33, GOLD)
	elif e.phase == "release":
		var alpha := _fade(u, .58)
		var unfold := _out(u * 2.54)
		for i in 2:
			var side := ACROSS * (i * 2.0 - 1.0)
			var pivot:Vector3 = e.pos - NEAR * .64 + UP * (1.12 + .65 * unfold)
			for j in 3:
				var drift := sin(u * 8.2 + .54 * j + i * 1.9)
				var x := .15 * j
				var start := pivot + UP * x * .63
				var shoulder := start + side * (.39 + .28 * unfold) + UP * (.15 + .044 * drift)
				var elbow := pivot + side * (.44 + .45 * unfold + x) + NEAR * .17 - UP * (.18 + .09 * drift)
				var fold := elbow + side * (.16 + .06 * drift) + NEAR * .26 - UP * (.49 + x * .31)
				var hem := fold - side * (.17 + .09 * drift) + NEAR * .22 - UP * (.29 + .18 * unfold + .07 * drift)
				hem.y = maxf(hem.y, .29)
				var silk := GLACIER if j != 1 else FROST
				v.ribbon(start, shoulder, .18, silk, .71 * alpha, 6, u)
				v.ribbon(shoulder, elbow, .23, silk, .76 * alpha, 6, u)
				v.ribbon(elbow, fold, .2, silk, .76 * alpha, 6, u)
				v.ribbon(fold, hem, .16, silk, .79 * alpha, 6, u)
				var bead := hem - UP * .11 - side * (.036 * drift)
				v.line(hem, bead, .012, GOLD, alpha)
				v.item("crystal", bead, hem - bead, .16 + .04 * j, FROST, alpha * unfold, u + j)
				if j == 2:
					v.ribbon(shoulder + UP * .08, elbow + side * .09, .032, CHALK, alpha, 0, u)
					v.ribbon(elbow + side * .09, fold + side * .08, .029, FROST, alpha, 0, u)
					v.ribbon(fold + side * .08, hem + side * .07, .027, CHALK, alpha, 0, u)
					var rim:Vector3 = e.pos + side * (1.08 + .19 * sin(PI * u)) + UP * .24
					v.ribbon(rim - NEAR * .64 - side * .2, rim, .2, GLACIER, .74 * alpha, 7, u)
					v.ribbon(rim, rim + NEAR * .42 - side * .31, .17, MIST, .81 * alpha, 7, u)
					v.puff(rim, .41, GLACIER, alpha * .61, 1, u)


func _coverlet(v, e, u:float) -> void:
	if e.studio:
		_studio_coverlet(v, e, u)
		return
	if e.phase == "cast":
		var a:Vector3 = e.left - e.side * .38 * u
		var b:Vector3 = e.hand + e.side * .38 * u
		for i in 3:
			var hem := UP * (.13 - i * .17)
			var mid := a.lerp(b, .5) + hem - UP * (.47 - .39 * u)
			v.ribbon(a + hem, mid, .23, MIST, .91, 6, u)
			v.ribbon(mid, b + hem, .23, FROST, .91, 6, u)
		v.item("needle", b, e.dir + UP * u, .66, GOLD)
	elif e.phase == "release":
		var alpha := _fade(u, .58)
		var unfold := _out(u * 2.54)
		var center:Vector3 = e.pos + UP * (1.18 + 1.31 * unfold)
		# 两层绸在中央交织，四角依次结霜，边缘低垂为护面。
		for i in 2:
			var f:Vector3 = e.dir if i else e.side
			var s:Vector3 = e.side if i else -e.dir
			for j in 3:
				var lane:float = j - 1.0
				var crest := center + s * lane * (.24 + .61 * unfold) + UP * (.11 * (i - .5) - .17 * absf(lane))
				for k in 2:
					var sign_dir:float = k * 2.0 - 1.0
					var crown := crest + f * sign_dir * (.42 + .61 * unfold) - UP * (.14 + .13 * cos(8.4 * u + j))
					var fold := crown + f * sign_dir * .49 - UP * (.39 + .21 * sin(7.4 * u + j))
					var edge := fold + f * sign_dir * (.27 + .17 * sin(9.13 * u + k + j)) - UP * (.76 + .39 * unfold)
					var color := FROST if (i + j) % 2 else GLACIER
					v.ribbon(crest, crown, .71, color, .61 * alpha, 6, u)
					v.ribbon(crown, fold, .78, color, .62 * alpha, 6, u)
					v.ribbon(fold, edge, .66, color, .67 * alpha, 6, u)
					if j == 1:
						var tip:Vector3 = v.ground(e.origin + sign_dir * f * e.r * _out(u * 1.29), .43)
						v.item("crystal", edge, UP + f * sign_dir * .27, .68, FROST, alpha * unfold, u + k)
						var hem := s * 1.81
						v.ribbon(tip - hem - f * sign_dir * .43, tip + UP * .39, .93, MIST, .71 * alpha, 1, u)
						v.ribbon(tip + UP * .39, tip + hem - f * sign_dir * .43, .84, MIST, .71 * alpha, 1, u)


func _bone_freeze(v, e, u:float) -> void:
	if e.phase != "cast" and e.phase != "release": return
	if e.phase == "cast":
		for i in 2:
			var grip:Vector3 = e.left if i else e.hand
			var f:Vector3 = (e.dir + e.side * (i * 2.0 - 1.0) * (1.2 - 2.11 * u) + UP * .71).normalized()
			var size := .54 if e.studio else 1.0
			v.item("dagger", grip + f * (.34 * size), f, .99 * size, GLACIER, 1.0, i * PI)
			v.line(grip, grip + f * (.81 * size), .087 * size, FROST, .91 * u)
	# 刀仍握在双手。舞台只缩放脚下冰咒，蓄势与钉落共用同一组骨节。
	if e.studio:
		v = StageMark.new(v, e.target, e.pos - ACROSS * 1.05 - NEAR * .06, .41, .47)
	var casting:bool = e.phase == "cast"
	var center:Vector3 = e.target + UP * .19
	var alpha := smoothstep(.0, .42, u) if casting else _fade(u, .72)
	var freeze := _out(u * 3.18)
	var spine := .24 if e.studio else .94
	var barb := .18 if e.studio else .47
	if casting:
		v.puff(center, (.76 if e.studio else 2.48) * (.72 + .28 * u), FROST, .79 * alpha, 7, u)
	else:
		for i in 2:
			var f:Vector3 = (e.side * (i * 2.0 - 1.0) * .41 - UP).normalized()
			v.item("dagger", center - f * .64, f, 1.42, GLACIER, alpha, i * PI)
		v.puff(center + UP * .44, 2.03 + 1.77 * freeze, FROST, _fade(u * 1.53, .17) * .69, 7, u)
	for i in 6:
		var f:Vector3 = v.axis(i * TAU / 6.0 + e.seed)
		var s := Vector3(-f.z, .0, f.x)
		var joint:Vector3 = v.ground(e.target + (f * .57 + s * .071 * cos(i * 2.45)) * e.r, .17)
		var end_pos:Vector3 = v.ground(e.target + f * e.r * .96, .16)
		var spread := .32 + .68 * freeze
		if casting:
			# 外沿先结冰，霜脊向内爬，左右冰刺在双刀钉落前收拢。
			var chill := smoothstep(.025 * (i % 3), .74 + .04 * (i % 3), u)
			joint = end_pos.lerp(joint, .27 + .73 * chill)
			spread = .32 + .51 * chill * (1.0 - smoothstep(.8, 1.0, u))
			v.ribbon(joint, end_pos, spine * .77, Color("29659c"), .72 * alpha, 4, u)
			v.ribbon(joint + UP * .024, end_pos + UP * .024, spine, FROST, alpha, 7, u)
		else:
			var rib := (UP - f * (.29 + .43 * freeze) + s * .36 * sin(i * 1.79)).normalized()
			var height := .36 + (1.92 + .54 * sin(i * 2.59)) * _out((u - .021 * i) * 3.87)
			var splinter:Vector3 = v.ground(center.lerp(joint, .43) - s * (.36 + .23 * sin(i)), .19)
			v.ribbon(center, splinter, .31 if e.studio else .52, GLACIER, alpha * .73, 0, u)
			v.ribbon(splinter, joint, .27 if e.studio else .42, GLACIER, alpha * .89, 0, u)
			v.ribbon(joint, end_pos, spine, FROST, alpha, 7, u)
			var long_axis := rib * height
			var across := UP.cross(rib).normalized() * height * .61
			v.prop("crystal", end_pos + long_axis * .43, Basis(across, rib.cross(across), long_axis), GLACIER, alpha)
			v.item("crystal", end_pos - s * .37 + UP * .23, UP - s * .87, height * .46, FROST, alpha, i + freeze)
			v.puff(end_pos + UP * .41, 1.47 + 1.41 * freeze, MIST, alpha * .78, 1, u)
		for j in 2:
			var branch:Vector3 = f * .16 + s * (j * 2.0 - 1.0) * .25
			var point:Vector3 = joint + branch * e.r * spread
			if not e.studio: point = v.ground(point, .17)
			v.ribbon(joint, point, barb, FROST if j else VOLT, .89 * alpha, 0, u)
			if not casting:
				var shard := point + UP * (.13 + (1.21 + .61 * j + .47 * sin(i)) * freeze)
				v.item("crystal", shard, branch + UP * .41, .52 + .19 * j, FROST, alpha, freeze * 4.8 + i + j)


# 王定六。铜扣束缚、磁针排布、电魅分叉、对弦分身。
func _electric_fetter(v, e, u:float) -> void:
	if e.studio and e.phase == "release":
		v = StageMark.new(v, e.target, e.pos - ACROSS * .92 + NEAR * .08, .36, .59)
	if e.phase == "cast":
		var a:Vector3 = e.hand + UP * .11
		var b:Vector3 = e.left + UP * .11
		var bend := a.lerp(b, .51) + UP * (.21 + .09 * sin(23.0 * u))
		var size := .42 if e.studio else 1.0
		v.item("link", a, e.dir, .44 * size, GOLD, .94, u * 4.2)
		v.item("link", b, e.dir, .44 * size, GOLD, .94, -u * 4.2)
		v.ribbon(a, bend, .21 * size, VOLT, u, 5, u)
		v.ribbon(bend, b, .19 * size, FROST, u, 5, u)
	elif e.phase == "release":
		var alpha := _fade(u, .49)
		var close := _out(u * 2.87)
		var a:Vector3 = e.target + UP * .31
		var prev := a
		var bottom := a
		for i in 12:
			var x := i / 11.0
			var f:Vector3 = v.axis(x * 4.0 * PI + 2.72 * close)
			var p:Vector3 = a + f * (.93 + e.r * (.41 - .39 * close)) + UP * x * 1.71
			if i > 0:
				v.ribbon(prev, p, .42, VOLT, alpha, 5, u)
				if i % 3 == 1: v.glow(p, .53, GLACIER, alpha * .81)
			else:
				bottom = p
			prev = p
		v.item("link", bottom, e.side, .91, COPPER, alpha, .37 + close)
		v.glow(bottom, .81, GOLD, alpha * .86)
		v.item("link", prev, e.side, .91, GOLD, alpha, .37 - close)
		v.ribbon(bottom, prev, .48, FROST, .87 * close * alpha, 5, u)
		v.glow(prev, .64, VOLT, alpha * (.74 + .24 * sin(25.0 * u)))


# 双轮分列两侧。高弧穿过身后，两轮之间的低弧依次带动七枚磁针转向。
func _studio_lodestone(v, e, u:float) -> void:
	if e.phase == "cast":
		for i in 2:
			var grip:Vector3 = e.left if i else e.hand
			var p := grip - UP * (.13 + .076 * u)
			v.item("gear", p, e.dir, .26, COPPER if i else IRON, 1.0, u * (i * 2.0 - 1.0) * TAU)
			v.item("needle", p + UP * .049, v.axis((1.0 - u) * 4.39 + i), .31, VOLT)
			v.glow(p, .19, GOLD if i else VOLT, u * .72)
	elif e.phase == "release":
		var alpha := _fade(u, .54)
		var align := smoothstep(.09, .61, u)
		var spread := .57 + .51 * _out(u * 2.81)
		var center:Vector3 = e.pos + UP * .72 - NEAR * .21
		var charge := .82 + .18 * sin(17.2 * u)
		for i in 2:
			var s := 2.0 * i - 1.0
			var hub := center + ACROSS * s * spread
			var tint := GOLD if i else VOLT
			var tilt := (NEAR + ACROSS * s * .24).normalized()
			var gear := _front(tilt, tilt.cross(UP), .29, .55)
			v.prop("gear", hub, gear.rotated(gear.y.normalized(), s * TAU * u), COPPER if i else IRON, alpha)
			v.glow(hub + gear.y * .17, .25, tint, alpha * charge)
			v.puff(hub, .41, tint, alpha * .8, 5, u)
			var prev := center - ACROSS * spread
			for j in 10:
				var t := (j + 1) * .1
				var arc := sin(PI * t)
				var height := 1.06 + .12 * sin(u * 9.0 + t * PI) if i else -.52
				var p := center + ACROSS * spread * (2.0 * t - 1.0) + (UP * height - NEAR * s * .93) * arc
				v.ribbon(prev, p, .114 if i else .087, tint, .87 * alpha, 5, u)
				prev = p
		for i in 7:
			var k := (i - 3.0) / 3.0
			var p := center + ACROSS * spread * k * .92 + NEAR * (1.04 - k * k * .64) - UP * (.53 - k * k * .21)
			var yaw:float = (1.0 - align) * (TAU * i / 7.0 + e.seed + u * 3.1)
			var axis := (-ACROSS * cos(yaw) + NEAR * sin(yaw) + UP * .39).normalized()
			v.item("needle", p, axis, .34, IRON, alpha, i)
			v.ribbon(p - axis * .16, p + axis * .12, .048, VOLT, alpha, 5, u)
			v.glow(p + axis * .16, .106, VOLT, alpha * charge)


func _lodestone(v, e, u:float) -> void:
	if e.studio:
		_studio_lodestone(v, e, u)
		return
	if e.phase == "cast":
		for i in 2:
			var grip:Vector3 = e.left if i else e.hand
			var p:Vector3 = grip + UP * (.21 + .23 * u)
			v.item("gear", p, e.dir, .74, COPPER if i else IRON, 1.0, u * (i * 2.0 - 1.0) * TAU)
			v.item("needle", p + UP * .12, v.axis((1.0 - u) * 4.39 + i), .82, VOLT)
			v.glow(p, .71, GOLD if i else VOLT, u * .72)
	elif e.phase == "release":
		var alpha := _fade(u, .54)
		var align := smoothstep(.09, .61, u)
		var separation:Vector3 = (e.side * .76 - e.dir * .65) * (.93 + 1.37 * _out(u * 2.81))
		var left:Vector3 = e.pos - separation + UP * 1.14
		var right:Vector3 = e.pos + separation + UP * 1.14
		v.item("gear", left, e.dir, 1.31, IRON, alpha, -TAU * u)
		v.item("gear", right, e.dir, 1.31, COPPER, alpha, TAU * u)
		var charge := .82 + .19 * sin(17.2 * u)
		v.glow(left + UP * .31, 1.29, VOLT, alpha * charge)
		v.glow(right + UP * .31, 1.29, GOLD, alpha * charge)
		v.puff(left, 1.54, VOLT, alpha, 5, u)
		v.puff(right, 1.54, GOLD, alpha, 5, u)
		for i in 2:
			var s:float = i * 2.0 - 1.0
			var prev := left
			for j in 8:
				var x := (j + 1) * .125
				var axis:Vector3 = e.dir * .76 + e.side * .65
				var p:Vector3 = left.lerp(right, x) + (axis * s * 2.47 + UP * (.72 + .29 * sin(u * 9.0 + x * PI))) * sin(x * PI)
				v.ribbon(prev, p, .49, GOLD if i else VOLT, .94 * alpha, 5, u)
				prev = p
		for i in 7:
			var angle:float = TAU / 7.0 * i + e.seed
			var f:Vector3 = v.axis(angle)
			var p:Vector3 = v.ground(e.origin + f * e.r * (.17 + .44 * _out(u * 1.63)), .53)
			var yaw := (1.0 - align) * (angle + u * 3.1)
			var axis:Vector3 = e.dir * cos(yaw) + e.side * sin(yaw)
			v.item("needle", p, axis, 1.56, IRON, alpha, i)
			v.ribbon(p - axis * .81, p + axis * .61, .29, VOLT, alpha, 5, u)
			v.glow(p + axis * .74, .56, VOLT, alpha * charge)


func _sprite(v, e, u:float) -> void:
	if e.studio:
		v = StageMark.new(v, e.target, e.pos - ACROSS * .89 + NEAR * .11, .39, .68)
	if e.phase == "cast":
		var p:Vector3 = e.target + UP * (1.2 + .51 * sin(7.61 * u)) + e.side * sin(14.0 * u) * (1.0 - u) * 1.24
		var tail:Vector3 = p - e.dir * .66 - e.side * .38 * cos(14.0 * u)
		v.ribbon(tail, p, .37, VOLT, .76, 5, u)
		v.item("dart", p, e.dir + UP * sin(7.61 * u), .56, GOLD, .91, u * 7.91)
		v.glow(p, .81 + .3 * u, VOLT, .88)
	elif e.phase == "release":
		var alpha := _fade(u, .21)
		var center:Vector3 = e.target + UP * 1.69
		var turn := _out(u * 4.1)
		v.puff(center, 1.12 + 1.39 * turn, VOLT, .74 * alpha, 5, u)
		v.glow(center, 1.44, FROST, _fade(u * 2.76, .09), 1.51)
		for i in 5:
			var f:Vector3 = v.axis(i * 1.26 + e.seed)
			var s := Vector3(-f.z, .0, f.x)
			var elbow:Vector3 = center + f * e.r * .43 + s * (.71 * cos(i * 2.44 + u * 4.0)) - UP * .33
			var tip:Vector3 = v.ground(e.target + f * e.r * (.67 + .21 * sin(i * 4.13)), .24)
			var branch := elbow + s * (1.26 + .43 * sin(i * 5.3)) + f * turn * .91 - UP * .8
			v.ribbon(center, elbow, .33, VOLT, alpha, 5, u)
			v.ribbon(elbow, tip, .23, FROST, alpha, 5, u)
			v.ribbon(elbow, branch, .13, GLACIER, .76 * alpha, 5, u)
			v.item("dart", elbow.lerp(tip, turn), tip - elbow, .49, GOLD, alpha * .74, u * TAU)
			v.glow(tip, .63, VOLT, alpha)


func _bow(v, p:Vector3, f:Vector3, draw_length:float, alpha:float, u:float) -> void:
	var grip := p + f * .36
	var nock := p - f * draw_length
	for i in 2:
		var s:float = i * 2.0 - 1.0
		var bend := grip + UP * (.66 * s) - f * .14
		var tip := grip + UP * (1.13 * s) - f * .61
		_timber(v, grip, bend, .119, COPPER, alpha)
		_timber(v, bend, tip, .089, GOLD, alpha)
		v.line(tip, nock, .067, FROST, alpha)
		v.glow(tip, .41, GOLD, alpha)
		v.ribbon(grip, tip, .34, VOLT, alpha * .83, 5, u)
	v.item("arrow", nock + f * .67, f, 1.36, IRON, alpha)


# 演武台已有真弓和同姿势的蒙皮分身。手上只做蓄电，分身外侧用细弦描出反曲弓。
func _studio_bow(v, e, u:float) -> void:
	var drawing:bool = e.phase == "cast"
	var grip:Vector3 = e.left
	var nock:Vector3 = e.hand
	var charge := smoothstep(.0, .73, u) if drawing else _fade(u * 2.31, .0)
	if charge > .0:
		var center := grip.lerp(nock, .48) + UP * (.043 * sin(PI * u))
		v.ribbon(nock, center, .057, GLACIER, .71 * charge, 5, u)
		v.ribbon(center, grip, .046, VOLT, .79 * charge, 5, u)
		v.glow(grip, .113, VOLT, .79 * charge, .91)
		v.glow(nock, .076, GOLD, .69 * charge, .89)
		for i in 2:
			var s := 2.0 * i - 1.0
			var spark:Vector3 = grip + UP * s * (.07 + .191 * charge) + e.dir * .04
			v.ribbon(grip, spark, .043, GLACIER, .66 * charge, 5, u)
			v.glow(spark, .058, FROST, .73 * charge)
	if drawing: return
	var flash := smoothstep(.0, .15, u)
	var alpha := flash * _fade(u, .68)
	var settle := smoothstep(.13, .44, u)
	for hit:Vector3 in e.points:
		var outward:Vector3 = (hit - e.origin).slide(UP).normalized()
		var side := Vector3(-outward.z, .0, outward.x)
		var bow := hit + outward * (.44 + .074 * settle) + UP * 1.21 + side * .11
		var pull := bow - outward * (.37 - .081 * settle + .032 * sin(PI * u * 9.) * (1. - settle))
		# 电弧从本体握点滑向分身腰侧。贴近侧翼时收束，让脸和帽檐保持清楚。
		var near_hip := hit - outward * .29 + UP * .91
		var bridge := grip.lerp(near_hip, .53) - UP * .19
		var transit := _fade(u * 1.91, .07)
		v.ribbon(grip, bridge, .064, GLACIER, .78 * transit, 5, u)
		v.ribbon(bridge, near_hip, .075, VOLT, .71 * transit, 5, u)
		v.glow(near_hip, .123, VOLT, .71 * transit)
		for i in 2:
			var sign_y := 2.0 * i - 1.0
			var prev := bow
			for j in 6:
				var t := (j + 1) / 6.0
				var flex := .225 * t * t - .076 * smoothstep(.81, 1., t)
				var edge := bow + UP * sign_y * t * (.34 + .31 * flash) - outward * flex
				v.ribbon(prev, edge, .044 - .019 * t, GLACIER if j < 4 else VOLT, .84 * alpha, 0, u)
				prev = edge
			v.line(prev, pull, .009, GOLD, .77 * alpha, .78)
			v.glow(prev, .067, GOLD, .87 * alpha)
			var flank := hit + outward * sign_y * .37 - side * .041
			var shin := flank + UP * .19 - outward * sign_y * .096
			var hem := flank + UP * .71 + outward * sign_y * (.052 + .037 * sin(7.3 * u + i))
			var elbow := flank + UP * 1.21
			var shoulder := elbow + UP * .31 - outward * sign_y * .14
			v.ribbon(shin, hem, .063, GLACIER, .58 * alpha, 5, u)
			v.ribbon(hem, elbow, .078, GLACIER, .63 * alpha, 5, u)
			v.ribbon(elbow, shoulder, .067, VOLT, .64 * alpha, 5, u)
			var spark := shin.lerp(hem, u * 2.) if u < .5 else hem.lerp(elbow, u * 2. - 1.)
			v.glow(spark, .091, VOLT, alpha * .76)
		v.glow(pull, .086, VOLT, .89 * alpha)
		v.puff(bow, .19, VOLT, .74 * alpha, 5, u)


func _split_bow(v, e, u:float) -> void:
	if e.studio:
		_studio_bow(v, e, u)
		return
	if e.phase == "cast":
		var grip:Vector3 = e.left.lerp(e.hand, .5) + UP * .19
		_bow(v, grip, e.dir, .12 + .51 * u, u, u)
		v.ribbon(grip - UP * .83, grip + UP * 1.14, .31, VOLT, .83 * u, 5, u)
	elif e.phase == "release":
		var alpha := _fade(u, .63)
		var close := _out(u * 2.47)
		var forward:Vector3 = (e.dir - e.side * .39).normalized()
		var source:Vector3 = e.origin + UP * 1.44 + forward * .79
		_bow(v, source, forward, .63 - .51 * close, alpha, u)
		v.ribbon(source - UP, source + UP * 1.47, .72 - .47 * close, FROST, .91 * alpha, 5, u)
		for k:int in e.points.size():
			var hit:Vector3 = e.points[k]
			var target:Vector3 = hit + UP * (Marks.high(e, k, 1.13) + .31) + forward * .79
			var copy := _hop(source, target, close, .31)
			_bow(v, copy, forward, .63 - .51 * close, alpha * (.37 + .63 * close), u)
			v.ribbon(hit + forward * .79 + UP * .13, target + UP * 1.47, 1.06, VOLT, alpha, 5, u)
			v.puff(copy, 1.47, VOLT, alpha * .87, 5, u)
			for i in 2:
				var sign_y := 2.0 * i - 1.0
				var offset := UP * sign_y * .83
				var prev := source + offset
				for j in 4:
					var x := (j + 1) * .25
					var arch := sign_y * sin(x * PI)
					var strip:Vector3 = source.lerp(copy, x) + offset + (e.side * sin(8.14 * u + x) + UP * .47) * arch * close
					v.ribbon(prev, strip, .37, GLACIER if i else GOLD, .79 * alpha, 5 if i else 0, u)
					prev = strip


# 郁保四。立旗、倒卷、顺风与列阵，分别保留惯性与受风方向。
func _vortex(v, e, u:float) -> void:
	if e.phase == "cast":
		var mast:Vector3 = (UP + e.dir * u * 1.71).normalized()
		var tip:Vector3 = e.hand + mast * 1.74
		v.item("banner", e.hand + mast * .64, mast, 2.42, MAUVE, .93, u * 1.24)
		for i in 2:
			var tail:Vector3 = tip - e.dir * (1.31 - 2.39 * u) + e.side * (i - .5) * .82 - UP * .47
			v.ribbon(tip, tail, .44, HAZE, .89, 6, u)
			v.line(tail, tip, .056, CHALK, .64 * u)
	elif e.phase == "release":
		var alpha := _fade(u, .49)
		var draw_in := _out(u * 1.35)
		var mouth:Vector3 = e.origin + e.dir * 1.17 + UP * .84
		var wind:Vector3 = e.end + UP * 1.12
		if e.longest_pull >= 0:
			var h:float = e.heights[e.longest_pull]
			wind = e.grips[e.longest_pull] + UP * h
		v.item("banner", mouth + UP * .47, UP - e.dir * .52, 2.41, MAUVE, alpha, -1.41 * draw_in)
		v.puff(mouth, 1.81 + .71 * sin(PI * u), INK, .91 * alpha, 1, u)
		for i in 2:
			var prev := mouth
			for j in 8:
				var x := (j + 1) / 8.0 * (1.0 - .63 * draw_in)
				var twist := 9.52 * x + 6.83 * u + PI * i
				var radius:float = (.06 + .4 * x) * e.width
				var p:Vector3 = mouth.lerp(wind, x) + e.side * cos(twist) * radius + UP * sin(twist) * radius * .33
				v.ribbon(prev, p, (.41 + .62 * x) * (1.0 - smoothstep(5.0, 8.0, j)), MAUVE if i else HAZE, .81 * alpha, 6, 1.0 - u)
				if j % 3 == 0:
					v.item("paper", p, prev - p, .63, GOLD, alpha, twist)
					v.line(p, prev, .047, CHALK, .69 * alpha)
					v.puff(p, 1.44, MAUVE, .57 * alpha, 1, u)
				prev = p
		# 一处脚点只起一股叶旋。风道随真实拖行方向弯转，不沿鼠标点反推敌人。
		if e.age > .42:return
		for i in mini(3, e.origins.size()):
			var t:float = e.age / .42
			var a := _fade(t, .39)
			var foot:Vector3 = v.ground(e.origins[i].lerp(e.grips[i], smoothstep(.0, .43, t)), .09)
			var ring:Vector3 = foot
			for k in 8:
				var f := (k + 1.) * .125
				var az := (f + t * 1.36) * TAU + 2.39 * i
				var side:Vector3 = e.dir * cos(az) + e.side * sin(az)
				var edge := foot + side * (.63 - .31 * f) + UP * (.14 + .67 * f * t)
				v.ribbon(ring, edge, .13 + .09 * f, MIST, .63 * a, 4, t)
				if k % 3 == 2:
					v.item("leaf", edge, side.cross(UP), .33, GOLD, a, az)
				ring = edge


func _burning_hooks(v, e, u:float) -> void:
	if e.phase == "cast":
		for i in 2:
			var grip:Vector3 = e.hand if i else e.left
			var f:Vector3 = e.dir * (1.0 - 2.0 * i)
			v.item("hook", grip + f * .39, f, 1.56, IRON, _out(u * 2.0), u * PI)
			v.ribbon(grip, grip + f * 1.07, .37, MAUVE, u, 3, u)
	elif e.phase == "release":
		var age:float = e.age
		var tick := maxf(.12, float(e.fx.get("tick", .5)))
		var pulse := 1.0 - smoothstep(.0, .21, fmod(age, tick)) if age >= tick else .0
		var alpha := smoothstep(.0, .29, e.duration - age)
		var spread := _out(age * 2.27)
		var loose := smoothstep(.0, .17, age)
		var r:float = .79 + maxf(.0, e.r * .83 - .79) * spread
		var phase := fmod(age / tick, 1.0)
		for i in 2:
			var ang:float = atan2(e.dir.z, e.dir.x) + i * PI + age * PI / tick
			var f:Vector3 = v.axis(ang)
			var tangent := Vector3(-f.z, .0, f.x)
			var bank := .32 * cos(ang * 2.0) - .17 * pulse
			var edge := f * cos(bank) + UP * sin(bank)
			var top := UP * cos(bank) - f * sin(bank)
			var center:Vector3 = v.ground(e.pos + f * r, 1.02 + .44 * sin(ang))
			if loose < 1.:
				var hand:Vector3 = e.hand if i else e.left
				var first:Vector3 = e.dir * (1. - 2. * i)
				center = (hand + first * .39).lerp(center, loose)
				tangent = first.slerp(tangent, loose)
				edge = UP.cross(tangent).normalized().rotated(tangent, lerpf(PI, bank, loose))
				top = tangent.cross(edge)
			var size := 1.56 + .06 * loose + .52 * spread
			# 局部 +X 始终指外，钩尖顺切线前行，每个结算间隔转过半圈。
			v.prop("hook", center, Basis(edge * size * (1. + .63 * loose), top * size * (1. + .71 * loose), tangent * size), IRON, alpha)
			var tip := center + tangent * size * .48
			var tail := center - tangent * size * .43
			v.glow(tip, .79 + .72 * pulse, MAUVE, alpha * .91, 1.09)
			v.ribbon(tip - tangent * 1.04 + edge * .59, tip, .61 + .46 * pulse, MAUVE, .93 * alpha, 3, phase)
			v.puff(tip + edge * .36, .73 + .49 * pulse, MAUVE, .91 * alpha, 3, phase)
			var prev := tail
			for j in 5:
				var arc := .43 + j * .29
				if arc > age * PI / tick: break
				var a := ang - arc
				var p:Vector3 = v.ground(e.pos + v.axis(a) * r, 1.02 + .44 * sin(a))
				v.ribbon(prev, p, .74 - j * .117, MAUVE if j < 2 else HAZE, (.91 - j * .14) * alpha, 4, 1.0 - phase)
				if j < 2: v.ribbon(p, prev, .49 + .29 * pulse, MAUVE, alpha * .77, 3, phase)
				prev = p


func _tailwind(v, e, u:float) -> void:
	if e.phase == "cast":
		var f:Vector3 = (UP * (1.13 - u) + e.dir * u).normalized()
		var pole:Vector3 = e.hand + f * .67
		v.item("banner", pole, f, 2.27, JADE, .96, -.71 * u)
		for i in 3:
			var tip := pole + f * .81 - UP * i * .17
			var tail:Vector3 = tip - e.dir * (.92 + u) + e.side * .27 * sin(8.0 * u + i)
			v.ribbon(tip, tail, .29, JADE if i else GOLD, .75 * u, 6, u)
	elif e.phase == "release":
		var alpha := _fade(u, .48)
		for i in 3:
			var lane:float = i - 1.0
			var pace := _out((u - absf(lane) * .06) * 1.38)
			var f:Vector3 = (e.dir + e.side * lane * .62).normalized()
			var across := Vector3(-f.z, .0, f.x)
			var nose:Vector3 = v.ground(e.origin + f * e.r * (.16 + .81 * pace), .19 + .32 * sin(PI * u))
			for j in 2:
				var s:float = j * 2.0 - 1.0
				var flow := u * 8.1 + i * 1.93
				var barb := nose - f * (1.67 + .41 * s) + across * (.51 * s + .32 * sin(flow)) + UP * (.16 + .27 * cos(flow))
				var notch := nose - f * (3.34 + .43 * s) + across * (1.11 * s + .51 * cos(flow)) + UP * (.41 + .33 * sin(flow))
				var wake := notch - f * 1.67 + across * (.38 * s + .69 * sin(flow + s))
				v.ribbon(wake, notch, .49, JADE, alpha * .63, 1, u)
				v.ribbon(notch, barb, .29, JADE, alpha * .79, 6, u)
				v.ribbon(barb, nose, .53, JADE, alpha * .89, 6, u)
				v.puff(wake, 1.31, CHALK, alpha * .44, 1, u)
			v.item("feather", nose, f + UP * .17, .78, CHALK, alpha, u * 5.2 + i)


# 人物志的镜兵墙低伏在台前。大纛偏向外沿，中央盾先起，左右各三面小盾逐个翻正。
func _studio_mirror_guard(v, e, u:float) -> void:
	if e.phase != "cast" and e.phase != "release": return
	var casting:bool = e.phase == "cast"
	var alpha := .46 + .54 * u if casting else _fade(u, .74)
	var lift := smoothstep(.0, 1.0, u) if casting else _out(u * 3.76)
	var root:Vector3 = e.pos - ACROSS * 1.09 + NEAR * .47
	var across := (ACROSS + NEAR * .46).normalized()
	var front := across.cross(UP)
	var flag_base := root - front * .16
	var height := .59 + .56 * lift if casting else 1.15 + .78 * lift
	var spread := .29 + .71 * _out(u * 1.76) if casting else 1.0
	var flutter := .18 * sin(PI * u) if casting else .27 * sin(TAU * u)
	var cloth := (-ACROSS + NEAR * (.16 + flutter)).normalized()
	var flag := Basis(cloth * (1.12 * spread), UP.cross(cloth), UP * height)
	v.prop("banner", flag_base + UP * height * .5, flag, Color("3a526f"), alpha)
	if casting:
		var command:Vector3 = e.hand + e.dir * (.14 + .43 * lift) - UP * (.08 + .17 * lift)
		v.ribbon(e.hand, command, .093, MIST, .79 * sin(PI * u), 0, u)
		v.glow(command, .13, GOLD, .84 * sin(PI * u))
		for i in 2:
			var side := across * (2.0 * i - 1.0)
			var foot := root + side * (.354 * u) - front * .158
			var shaft := (UP + side * (.48 - .412 * u) + front * (.28 * u)).normalized()
			v.ribbon(root + UP * .081, foot + UP * .081, .097, GLACIER, .8 * u, 7, u)
			v.item("spear", foot + shaft * .36, shaft, .72, IRON, u, i * PI)
		return
	for lane in range(-3, 4):
		var rank := absf(float(lane))
		var side := signf(float(lane))
		var settle := _out((u - .041 * rank) * 4.61)
		var distance := .0 if lane == 0 else .455 + .333 * (rank - 1.0)
		var along := side * distance * (.67 + .33 * settle)
		var foot := root + across * along - front * (.19 * along * along)
		var yaw := side * (1.21 * (1.0 - settle) + .12 * rank)
		var face := front * cos(yaw) + across * sin(yaw)
		var diameter := .62 if lane == 0 else .417 - .034 * rank
		var frame := _front(face, face.cross(UP), .98 - .53 * settle, diameter)
		var center := foot + UP * (diameter * (.29 + .21 * settle) + .043)
		var normal := frame.y.normalized()
		var rim := frame.z.normalized()
		var tangent := frame.x.normalized()
		# 钢面嵌在铜沿圆盾上，亮纹沿盾局部坐标掠过，环视时仍贴住实物。
		v.prop("shield", center, frame, Color("456187"), alpha)
		var boss := center + normal * diameter * .151
		v.prop("scale", boss, Basis(tangent * 1.03, normal * .37, rim * .73).scaled(Vector3.ONE * diameter), MIST, alpha)
		var shine := smoothstep(.08 + .054 * rank, .67 + .054 * rank, u)
		var streak := boss + normal * diameter * .058 + tangent * ((shine - .5) * diameter * .66)
		var lean := (rim + tangent * .29) * diameter * .32
		v.ribbon(streak - lean, streak + lean, .18 * diameter, FROST, .91 * alpha * sin(PI * shine), 0, u)
		v.glow(streak + lean * .63, .17 * diameter, FROST, alpha * sin(PI * shine))
		if lane == 0: continue
		var heel := foot - front * .14 + across * side * .049
		var shaft := (UP + across * side * (.068 * rank) + front * (.28 - .19 * settle)).normalized()
		var length := (.72 if rank == 1.0 else .72 * settle) + (.21 + .14 * rank) * settle
		v.item("spear", heel + shaft * length * .5, shaft, length, Color("445878"), alpha, lane * .43)
		_timber(v, heel - front * .14, center - normal * diameter * .12, .038, COPPER, alpha)
		if rank == 3.0:
			var knot := flag_base + UP * .61
			var bend := knot.lerp(heel, .56) + UP * (.047 + .049 * flutter)
			v.ribbon(knot, bend, .061, IRON, alpha * .86 * settle, 6, u)
			v.ribbon(bend, heel + UP * .24, .044, GOLD, alpha * .83 * settle, 6, u)


func _mirror_guard(v, e, u:float) -> void:
	if e.studio:
		_studio_mirror_guard(v, e, u)
		return
	if e.phase == "cast":
		var p:Vector3 = e.target + UP * .18
		# 手握长枪发令，旗影从预定墙心升起。近身布墙和演武台仅在低处展旗。
		var room:float = .0 if e.studio else smoothstep(1.24, 3.91, e.origin.distance_to(e.target))
		var lift := smoothstep(.0, 1.0, u)
		var pole := lerpf(.59 + .56 * lift, 1.12 + 2.09 * lift, room)
		var pivot:Vector3 = e.target + UP * lerpf(pole * .49, .39 + .45 * lift, room)
		var fold := (.29 + .71 * _out(u * 1.76)) * pole
		var cloth := Basis(UP, .28 * sin(PI * u) * (1.0 - lift)) * Basis(Vector3.RIGHT * fold, Vector3.FORWARD * pole, UP * pole)
		v.prop("banner", pivot, cloth, HAZE.lerp(MAUVE, lift), (.46 + .54 * lift) * lerpf(.78, 1., room))
		var command:Vector3 = e.hand + e.dir * (.14 + .43 * lift) - UP * (.08 + .17 * lift)
		v.ribbon(e.hand, command, .093 + .046 * room, MAUVE, .79 * sin(PI * u), 0, u)
		v.glow(command, .13 + .19 * room, GOLD, .84 * sin(PI * u))
		for i in 2:
			var s:float = i * 2.0 - 1.0
			var heel:Vector3 = v.ground(p + e.side * s * e.len * .5 * u, .18)
			v.ribbon(p, heel, lerpf(.14, .36, room), MAUVE, .8 * u, 7, u)
			v.item("spear", heel + UP * lerpf(.42, .82, room), UP - e.side * s * (1.0 - u), lerpf(1.19, 2.31, room), IRON, u, i * PI)
	elif e.phase == "release":
		var alpha := _fade(u, .74)
		var spacing:float = e.len / 7.0
		var mast:Vector3 = e.target + UP * (.84 + 2.3 * _out(u * 3.76))
		v.item("banner", mast, UP, 3.21, MAUVE, alpha, .32 * sin(PI * u))
		for i in 7:
			var lane:float = i - 3.0
			var lift := _out((u - .041 * absf(lane)) * 4.61)
			var base:Vector3 = v.ground(e.target + e.side * lane * spacing, .09)
			var angle := (1.0 - lift) * 1.42 * signf(lane)
			var face:Vector3 = e.dir * cos(angle) + e.side * sin(angle)
			var side := Vector3(-face.z, .0, face.x)
			var pivot := base + UP * (.43 + .71 * lift)
			var spear:Vector3 = (UP + e.dir * (.73 - .54 * lift) + e.side * lane * .064).normalized()
			var butt:Vector3 = v.ground(base + e.side * spacing * .39 * signf(lane) - e.dir * .21, .09)
			v.item("spear", butt + spear * (1.04 + .77 * lift), spear, 3.72, IRON, alpha, lane * .71)
			v.prop("shield", pivot, _front(face, side, .49 - .31 * lift, spacing * .99), MAUVE, alpha)
			var shine := pivot + face * .31
			v.ribbon(shine - side * spacing * .45, shine + side * spacing * .45, .38, MIST, alpha * (.36 + .51 * sin(PI * lift)), 7, u)
			v.line(shine, butt + spear * (2.90 + .77 * lift), .075, MAUVE, alpha * .76)
			if lane != .0:
				v.ribbon(mast, pivot + UP * .87, .32, HAZE, .48 * alpha * lift, 6, u)


# 时迁。遁术从释放起再不读取实时位置，空衣只留在消失处。
func _tripwire(v, e, u:float) -> void:
	if e.phase == "cast":
		var f:Vector3 = (e.dir + e.side * (.88 - .92 * u)).normalized()
		var knot:Vector3 = e.hand - f * .22
		v.item("dagger", e.hand + f * .23, f, .91, IRON, .94, u * 2.42)
		v.item("link", knot, f, .23, GOLD, .91, u)
		var prev:Vector3 = e.left
		for i in 5:
			var t := (i + 1) * .2
			var p := _hop(e.left, knot, t, -.67 + .46 * u)
			v.cord(prev, p, .08, GOLD, .86, u + .1 * t)
			prev = p
	elif e.phase == "release":
		var alpha := _fade(u, .61)
		var snap := smoothstep(.04, .49, u)
		var blade:Vector3 = (e.dir * .71 - UP + e.side * (.22 * sin(29.0 * u) * (1.0 - snap))).normalized()
		var knot:Vector3 = e.end - blade * .91
		v.item("dagger", e.end - blade * .41, blade, 1.24, IRON, alpha, .36)
		v.item("link", knot, blade, .25, GOLD, alpha, .47)
		v.glow(e.end + UP * .13, .83, MAUVE, .8 * _fade(u * 2.52, .07))
		var prev:Vector3 = e.origin + UP * .72
		for i in 9:
			var x := (i + 1) / 9.0
			var ripple := sin(18.43 * x - u * 16.19) * (1.0 - snap)
			var p:Vector3 = v.ground(e.origin.lerp(e.end, x) + e.side * ripple * .64, .29 + .44 * (1.0 - snap) * absf(ripple))
			if i == 8: p = knot
			v.ribbon(prev, p, .42, INK, .98 * alpha, 4, u)
			v.cord(prev, p, .095, GOLD, alpha * .89, u + .13 * x)
			if i % 3 == 1:
				var tight := smoothstep(.14 * (1.0 - x), .53 - .19 * x, u)
				var r:float = .37 + (.42 - .29 * tight) * e.width
				var sling := p
				for j in 7:
					var theta := (j + 1) * TAU / 7.0
					var bend:Vector3 = p + e.dir * (1.0 - cos(theta)) * r * .71 + e.side * sin(theta) * r
					bend += UP * (.61 * tight * sin(theta * .5))
					v.ribbon(sling, bend, .16, GOLD if j == 0 or j == 6 else COPPER, alpha, 6, u)
					sling = bend
				v.item("link", p, e.dir, .48, COPPER, alpha, x + tight * 1.18)
				v.puff(p, .71 + .83 * tight, HAZE, alpha * .63, 1, u)
			prev = p


func _backhand(v, e, u:float) -> void:
	if e.phase != "passive": return
	var alpha := _fade(u, .47)
	var reverse:Vector3 = (-e.dir + e.side * (.68 - 1.07 * u) - UP * .53).normalized()
	var grip:Vector3 = e.hand
	if e.studio and e.trigger == "lifesteal":
		var guard := grip + reverse * .119
		v.item("dagger", grip + reverse * .146, reverse, .51, IRON, alpha, -.39 - u * 1.17)
		v.line(guard, grip + reverse * .38, .028, VERMILION, alpha)
		var cut:Vector3 = e.target + UP * .93
		var drain := smoothstep(.04, .91, u)
		var prev := cut
		for i in 6:
			var x := maxf(.0, drain - (5 - i) * .093)
			var spark:Vector3 = _hop(cut, guard, x, .24) + e.side * .16 * sin(PI * x)
			if i > 0: v.ribbon(prev, spark, .057 + .014 * i, VERMILION, .87 * alpha, 3, u)
			prev = spark
		v.glow(prev, .17, VERMILION, alpha)
		v.glow(guard, .135, JADE, drain * alpha)
		return
	v.item("dagger", grip + reverse * .24, reverse, .84, IRON, alpha, -.39 - u * 1.17)
	v.line(grip + reverse * .12, grip + reverse * .64, .086, VERMILION, alpha)
	if e.trigger != "lifesteal" or e.origin.distance_squared_to(e.target) < .04:
		v.glow(grip, .47, VERMILION, .73 * sin(PI * u))
		if e.trigger == "on_hit":
			var cut:Vector3 = e.target + UP * (1.04 if e.studio else e.aim_height)
			var arc:Vector3 = e.side * .64 - e.dir * .72
			v.ribbon(cut - arc + UP * .37, cut + arc - UP * .41, .39, VERMILION, _fade(u, .21), 0, u)
			v.puff(cut + arc * .69, .91, VERMILION, _fade(u, .16), 0, u)
		return
	var wound:Vector3 = e.target + UP * e.aim_height
	var t := smoothstep(.04, .91, u)
	var bead:Vector3 = wound
	for i in 4:
		var x := maxf(.0, t - (3 - i) * .17)
		var p:Vector3 = _hop(wound, grip, x, .69) + e.side * .64 * sin(PI * x)
		if i > 0: v.ribbon(bead, p, .16 + .063 * i, VERMILION, .86 * alpha, 3, u)
		bead = p
	v.glow(bead, .51, VERMILION, alpha)
	v.glow(grip, .47, JADE, t * alpha)


func _vanish(v, e, u:float) -> void:
	if e.studio and e.phase == "release":
		v = StageMark.new(v, e.origin, e.pos + ACROSS * .69 - NEAR * .42, .42, .63)
	if e.phase == "cast":
		for i in 2:
			var hand:Vector3 = e.left if i else e.hand
			var f:Vector3 = v.axis(u * PI * 1.12 + i * PI)
			var hem:Vector3 = e.origin + f * (.91 - .41 * u) + UP * (.41 + 1.12 * u)
			if e.studio: hem = hem.lerp(e.pos + ACROSS * .69 - NEAR * .42 + UP * 1.13, u * .76)
			v.ribbon(hand, hem, .18 if e.studio else .51, INK, .82 * u, 6, u)
			v.item("feather", hem, UP + f * .63, .32 if e.studio else .71, MIST, .89 * u, u * 2.97)
		v.puff(e.origin + UP * .27, .83 + 1.17 * u, INK, .77 * u, 1, u)
	elif e.phase == "release":
		var empty:Vector3 = e.origin
		var fold := smoothstep(.13, .79, u)
		var alpha := _fade(u, .47)
		var collar := empty + UP * (1.89 - 1.54 * fold)
		v.puff(empty + UP * (.74 + u * .51), 2.24 + 1.07 * u, INK, alpha * .91, 1, u)
		v.puff(collar, 1.24 + .53 * u, INK, alpha * .87, 1, u)
		for i in 2:
			var f:Vector3 = v.axis(i * PI + 2.69 * fold + e.seed * .46)
			var twist := Vector3(-f.z, .0, f.x)
			var sleeve := collar + f * (1.03 - .52 * fold) - UP * (.49 - .39 * fold)
			var cuff := empty + f * (.91 + .27 * fold) + twist * .42 + UP * .19
			v.ribbon(collar, sleeve, .76, IRON, alpha * .79, 6, u)
			v.ribbon(sleeve, cuff, .89, INK, alpha * .93, 6, u)
			v.ribbon(collar, cuff - f * .36, .89, INK, alpha * .87, 4, u)
			v.puff(cuff, 1.34 + u, HAZE, alpha * .72, 1, u)
		for i in 3:
			var f:Vector3 = v.axis(i * TAU / 3.0 + e.seed)
			var drift:Vector3 = v.axis(i + 3.17 * u) * .27
			# 落羽仅取隐身起点的地形。逐片翻面、迟落，隐身后绝不跟随人物泄露走位。
			var landing := empty + f * (.71 + 1.09 * u) + drift
			if not e.studio:
				landing = v.ground(landing)
			var fall := clampf((u - .046 * i) * 1.29, .0, 1.)
			var lift := (2.17 - i * .31) * (1. - smoothstep(.0, 1., fall))
			var p := landing + UP * (.14 + lift + .083 * sin(12. * fall) * (1. - fall))
			var axis := f + UP * (.71 * (1. - fall) + .47 * sin(8. * fall) * (1. - fall))
			v.item("feather", p, axis, .81 - i * .09, MIST, _fade(u, .74), fall * (4.63 + i))


func _night_march(v, e, u:float) -> void:
	# 鼓沿局部 Z 等长居中，槌尖和气流在同一张鼓皮上汇合。
	var height := .62 if e.studio else .82
	var drum:Vector3 = e.origin + e.dir * .96 - e.side * .12 + UP * .57
	if e.studio:
		drum = e.origin - ACROSS * 1.07 + NEAR * .09 + UP * (.025 + height * .5)
	var skin := drum + UP * (.5 * height)
	if e.phase == "cast":
		var striker := skin + UP * ((.81 if e.studio else 1.47) * (1.0 - u * u * u))
		v.item("drum", drum, UP, height, COPPER, _out(u * 3.0), u * .31)
		_timber(v, e.hand, striker, .038 if e.studio else .033, GOLD, .94)
		v.glow(striker, .17 if e.studio else .36, MIST, u)
		for i in 3:
			var f:Vector3 = v.axis(i * TAU / 3.0 + u * 1.73)
			var reach := (.46 - .17 * u) if e.studio else (1.36 - .86 * u)
			v.ribbon(skin + f * reach + UP * (.19 * (1. - u)), skin, .088 if e.studio else .34, HAZE, .73 * u, 4, u)
	elif e.phase == "release":
		var alpha := _fade(u, .41)
		if not e.remote:
			var scatter := _out(u * 1.49)
			var recoil := (.023 if e.studio else .17) * sin(29.0 * u) * (1.0 - scatter)
			v.item("drum", drum - UP * recoil, UP, height, COPPER, alpha, .31)
			v.puff(skin, (.39 + .37 * scatter) if e.studio else (.81 + 1.72 * scatter), MIST, _fade(u * 2.75, .14), 4, u)
			if e.studio:
				# 鼓声从身后分两路卷起，四道刃影在双刀和鼓皮外依次亮眼、探刃。
				for i in 4:
					var left := i < 2
					var upper := i % 2 == 0
					var side := -ACROSS if left else ACROSS
					var t := clampf(1.21 * u - .051 * i, .0, 1.)
					var reveal := _out(t * 6.) * alpha
					var slash := smoothstep(.06, .37, t)
					var lift := (1.38 if upper else 1.04) if left else (1.71 if upper else .93)
					var rise := lift + .081 * sin(PI * (t * 1.65 + .27 * i))
					var reach := (.81 if upper else 1.19) + .099 * slash
					var mask:Vector3 = e.origin + side * reach - NEAR * (.59 if upper else .31) + UP * rise
					var neck := mask - UP * .128
					var fold := neck - side * .17 - NEAR * .16 - UP * .23
					var tail := skin - NEAR * .54 - side * .06
					v.ribbon(tail, fold, .147, HAZE, .73 * reveal, 4, t)
					v.ribbon(fold, neck, .29, INK, .97 * reveal, 4, t)
					v.puff(neck, .46, INK, reveal, 1, t)
					v.puff(mask, .39, INK, reveal, 1, t)
					v.ribbon(neck - side * .14, neck + side * .14, .084, HAZE, .88 * reveal, 6, t)
					for j in 2:
						v.glow(mask + ACROSS * ((j - .5) * .11) + NEAR * .085, .073, FROST, reveal)
					var cut := side if upper else -side
					var edge := (cut + UP * (.61 - .92 * slash)).normalized()
					var grip := neck + cut * .09 + NEAR * .13
					v.item("dagger", grip + edge * .12, edge, .46, IRON, reveal, PI * .5)
					v.ribbon(grip + cut * .26 + UP * .19, grip + edge * .33, .081, MIST, .77 * reveal * _fade(t, .26), 0, t)
				return
			for i in 4:
				var f:Vector3 = v.axis(e.seed + i * PI * .5 + .44 * scatter + .16 * sin(i * 4.21))
				var side := Vector3(-f.z, .0, f.x)
				var mask := drum + f * (.34 + (3.11 + .42 * cos(2.21 * i)) * scatter) + UP * (.79 + .54 * sin(PI * u * 1.47 + i))
				var neck := mask - UP * .42
				var fold := neck - f * .89 - side * .52 - UP * .31
				var tail := fold - f * (.64 + u * .74) + side * (.47 + .23 * sin(u * 9.41 + i))
				v.puff(mask, 1.53, INK, alpha, 1, u)
				v.puff(neck, 1.76, INK, alpha * .89, 1, u)
				v.ribbon(tail, fold, .59, HAZE, .78 * alpha, 4, u)
				v.ribbon(fold, neck, .93, INK, .96 * alpha, 4, u)
				v.ribbon(neck - side * .42, neck + side * .47, .31, HAZE, .91 * alpha, 6, u)
				v.item("dagger", neck + side * .59 - UP * .19, f + side * .53 - UP * .39, 1.13, IRON, alpha, i)
				for j in 2:
					var eye := mask + side * (j - .5) * .39 + f * .28
					v.glow(eye, .27, FROST, alpha * .97)
		# 只取可见的真实英雄受击点。各自独立，从局部短距离掠过。
		for index:int in e.points.size():
			var hit:Vector3 = e.points[index]
			var h := Marks.high(e, index, 1.07)
			var f:Vector3 = v.axis(e.seed + hit.x * .79 + hit.z * .37)
			var flank := Vector3(-f.z, .0, f.x)
			var start:Vector3 = hit - f * 1.31 + UP * (h + .64)
			var finish:Vector3 = hit + f * 1.22 + UP * (h - .64)
			var blade := start.lerp(finish, .45 + .55 * _out(u * 2.64))
			v.ribbon(start, blade, .81, INK, alpha, 4, u)
			v.puff(start + flank * .31, 1.34 + .49 * u, INK, alpha * .83, 1, u)
			v.item("dagger", blade, finish - start, 1.17, IRON, alpha, .41 + u)
			v.ribbon(start + flank * .17, finish, .31, MIST, _fade(u * 1.57, .09), 0, u)
