extends RefCounted
## 先锋诸将。只有阶段时钟和本次事件，铁链、飘带与飞屑均按相位重建。
const Gaff = preload("res://chronicle/effects/arts/hook84.gd")
const BOOK := {
	"hu_sanniang_q": [.78, "抡圆红锦索罩向落点，主索骤绷带动铜扣回弹，索沿擦起三股尘土"],
	"hu_sanniang_w": [.34, "掌中放索，斜套随飞索来向翻正，命中沿肩腰收紧两匝，甲片弹落"],
	"hu_sanniang_e": [.64, "双刀贴肩交叠，红绸从刀镡分向左右扬起"],
	"hu_sanniang_r": [1.02, "红白双索翻结，换位成功后金扣逆向穿梭，在两方实际落脚处松脱"],
	"xu_ning_q": [.72, "金枪先压入地，枪锋掠过处逐段翻沟，土沿向外倾倒，碎石弹滚，余尘留在落点"],
	"xu_ning_w": [.94, "举钩发令，四方枪尾依次点地，钩刃挺立回颤，金缨翻卷带起青叶"],
	"xu_ning_e": [.97, "钩镰压腕低伏，马蹄蹬地后随冲势挑起，双侧错步掀土，止步时钩头短促回颤"],
	"xu_ning_r": [1.17, "倒枪撬地，八柄巨钩依次咬入地面，横索从刃根绷紧，土块震落回跳"],
	"xu_drill": [.74, "钩镰低掠马腿，铁环沿刃口切向飞脱，贴着弧形尘痕弹跳滑停"],
	"hu_yanzhuo_q": [.86, "九节钢鞭先后交砸，触地反弹震出枝雷，缴械剑影沿冲力翻落"],
	"hu_yanzhuo_w": [.42, "钢鞭触敌后回弹，三道铜箍相继擦亮，受击处两缕鞭风斜向分开"],
	"hu_yanzhuo_e": [1.02, "双掌收链，四面铜盾沿地翻起，护片随盾翼锁合，铜索回荡后绷直"],
	"hu_yanzhuo_r": [1.20, "双鞭聚焰过顶，左右火尾错拍舒展，金节沿焰脊逆行回腕，火星从翼尖抛出"],
	"tang_long_q": [.33, "棘轮放链，铰刃翻起后扣紧，回收时刃根迸火，空钩卸力回掌"],
	"tang_long_w": [.67, "锚钩钉地绷索，铁链沿疾冲路径抽回，拖出双道擦痕"],
	"tang_long_e": [.64, "胸甲层层压合回弹，铆钉逐颗打入并留下淬火余温"],
	"tang_long_r": [6.0, "铜毂铁轴带起两轮斜锋锯刃，偏心绕身飞旋，齿尖擦出火屑与砂尾"],
	"han_tao_q": [.65, "黑枪贯开墨色风道，三股逆流绕枪错开，枪缨在尾部散开"],
	"han_tao_w": [.59, "两缕紫魂贴着枪杆逆行，在枪尖收成一点冷焰"],
	"han_tao_e": [.84, "煞云从五面下压，叠甲受挤裂开，铜铁甲片裹着紫烟翻落"],
	"han_tao_r": [1.26, "四面幽魂拖长墨尾扑出，青眼羽饰面甲压低回旋，尾烟绕足成绊"],
	"peng_qi_q": [.37, "抡链甩出弯镰，命中时倒刃咬合，铁链绷紧带起逆风红穗，空钩顺势收回"],
	"peng_qi_w": [4.0, "毒壶翻倾，沾毒钩镰贴地绕身，黏液从刃口甩进低伏毒雾"],
	"peng_qi_e": [.63, "两肋厚甲从下往上合拢，甲片缝隙透出回暖血色"],
	"peng_qi_r": [1.05, "两把钩镰相向咬合，绷紧的赤筋分股断裂，血气沿弯钩回流"],
	"lu_junyi_q": [3.0, "内外银枪贴坡循蛇形游走，横扫时枪刃依节加速，金缨甩动，刃下逐次扬尘"],
	"lu_junyi_w": [.96, "金创桩钉地，两壶受震后错摆，药叶打旋飞向获疗者，抵达时亮起暖光"],
	"lu_junyi_e": [.39, "重棍着力后短促回弹，击处迸出三点金屑，亮斑沿木纹折回掌心"],
	"lu_junyi_r": [.87, "三路刀尖依次掠过同一斩首点，金色甲片沿切线迸飞，翻落贴地，赤气循弧回手"],
	"guan_sheng_q": [1.05, "偃月刀抡起劈落，水光贴刃回卷，左右潜流相撞翻出三重浪脊，飞沫越浪落回坡岸"],
	"guan_sheng_w": [.56, "偃月刀带出半月潮，青浪展开，白沫翻过浪脊，水珠顺刀势洒落"],
	"guan_sheng_e": [.81, "铜牌随水线立起，旧位留涡，落点偃月刀贴地顿挫，刀尖逼开两侧白浪"],
	"guan_sheng_r": [1.49, "铜撞角沿水道斜切，艏浪在撞点炸开，帆桁滞后回摆，双舷翻桨收水，艉迹留在身后"],
	"qin_ming_q": [.49, "电火从三排铁刺汇进棒尖，枝雷随受击位置折转，银白回击沿原电道倒灌"],
	"qin_ming_w": [.74, "云地先导在半空击穿，主雷打出分叉焦痕，泥石被掀飞后翻滚落地"],
	"qin_ming_e": [.45, "击处短电沿狼牙棒折回，铁刺依次迸出电花，细电越过肩甲退至左腕"],
	"qin_ming_r": [1.06, "狼牙棒高擎撑开雷云，受击者头顶迎出电枝，天雷逐点接通回闪，地面腾起余烟"],
	"dong_ping_q": [.79, "双枪贴腕抡出高低两道交叉弧，先后钉地，枪杆回颤带动红缨，尘土顺来势飞散"],
	"dong_ping_w": [.75, "虚枪在旧位留下渐次散开的蓝影，真枪翻腕划出短刃光，枪尖挑开落点薄雾"],
	"dong_ping_e": [.49, "左右枪缨交替甩开，马蹄错拍带起贴地风痕，尘尾逐渐散去"],
	"dong_ping_r": [1.02, "双枪叠影循分身落位错步分开，平递、挑枪、外架各异，枪缨随惯性回荡成烟"],
	"hu_whips": [.71, "双鞭错开高低横击，铜色刃风沿鞭尖走过的弧线退去，低鞭卷起地尘"],
}

const Steel = preload("res://chronicle/effects/arts/steel_contacts.gd")
const UP := Vector3.UP
const IVORY := Color("fff1ce")
const GOLD := Color("f4ad43")
const GILT := Color("ffe18f")
const BRONZE := Color("bb713b")
const STEEL := Color("98b3c2")
const SILVER := Color("dff3ff")
const INK := Color("283147")
const SAND := Color("b29272")
const EARTH := Color("745341")
const CRIMSON := Color("be2041")
const SILK := Color("ee2444")
const ROSE := Color("ffae95")
const COAL := Color("ff642f")
const JADE := Color("67d3b3")
const CELADON := Color("c1ffcb")
const SHADOW := Color("453262")
const SOUL := Color("b18cff")
const GHOST := Color("93e4ef")
const VENOM := Color("94b548")
const BILE := Color("d1df63")
const SEA := Color("28778c")
const WAVE := Color("4fc3d6")
const FOAM := Color("cfedfa")
const CURRENT := Color("72b8ff")
const BLUE := Color("4c88db")

# 演武台斜列阵。固定在台面上，环看、暂停或倒放都能从另一侧看清甲背和枪尾。
const DAIS_X := Vector3(.88294759, .0, -.46947156)
const DAIS_Z := Vector3(.46947156, .0, .88294759)

func draw(v, e, u:float) -> void:
	if e.phase == "release" and not e.studio and e.age < .54 and not e.points.is_empty():
		_contacts(v, e)
	match e.id:
		"hu_sanniang_q": _capture(v, e, u)
		"hu_sanniang_w": _brocade(v, e, u)
		"hu_sanniang_e": _reprisal(v, e, u)
		"hu_sanniang_r": _exchange(v, e, u)
		"xu_ning_q": _furrow(v, e, u)
		"xu_ning_w": _marshal(v, e, u)
		"xu_ning_e": _couch(v, e, u)
		"xu_ning_r": _cage(v, e, u)
		"xu_drill": _hamstring(v, e, u)
		"hu_yanzhuo_q": _thunderclubs(v, e, u)
		"hu_yanzhuo_w": _whiplash(v, e, u)
		"hu_yanzhuo_e": _barding(v, e, u)
		"hu_yanzhuo_r": _ascend(v, e, u)
		"tang_long_q": _ratchet(v, e, u)
		"tang_long_w": _anchor(v, e, u)
		"tang_long_e": _rivets(v, e, u)
		"tang_long_r": _buzzsaw(v, e, u)
		"han_tao_q": _pierce(v, e, u)
		"han_tao_w": _distill(v, e, u)
		"han_tao_e": _crush(v, e, u)
		"han_tao_r": _host(v, e, u)
		"peng_qi_q": _drag(v, e, u)
		"peng_qi_w": _miasma(v, e, u)
		"peng_qi_e": _ribs(v, e, u)
		"peng_qi_r": _rend(v, e, u)
		"lu_junyi_q": _serpent(v, e, u)
		"lu_junyi_w": _salve(v, e, u)
		"lu_junyi_e": _stave(v, e, u)
		"lu_junyi_r": _decapitate(v, e, u)
		"guan_sheng_q": _breaker(v, e, u)
		"guan_sheng_w": _undertow(v, e, u)
		"guan_sheng_e": _mooring(v, e, u)
		"guan_sheng_r": _warship(v, e, u)
		"qin_ming_q": _branches(v, e, u)
		"qin_ming_w": _strike(v, e, u)
		"qin_ming_e": _leak(v, e, u)
		"qin_ming_r": _tempest(v, e, u)
		"dong_ping_q": _twins(v, e, u)
		"dong_ping_w": _feint(v, e, u)
		"dong_ping_e": _gallop(v, e, u)
		"dong_ping_r": _phantoms(v, e, u)
		"hu_whips": _sweep(v, e, u)

# 只在实战结算点给短反应。技能主势仍描画整个作用区，未命中时地面也有落势。
func _contacts(v, e) -> void:
	match e.kind:
		"smite", "line_nuke", "rally", "shield", "blink": pass
		_: return
	for i in mini(5, e.points.size()):
		var foot:Vector3 = e.points[i]
		var chest := Steel.chest(e, i)
		var out := Steel.outward(e, i)
		var along := out.cross(UP)
		var s := 1. if i % 2 == 0 else -1.
		var t:float = e.age / .4
		match e.id:
			"hu_sanniang_q":
				# 外索先落，再掠过各人的肩肘；末段收小，铜扣随绳一起回弹。
				var tight := _out(t * 1.92)
				var r := .72 - .31 * tight + .06 * sin(21. * t) * (1. - t)
				var knot := chest + out * r + UP * (.29 - .36 * tight)
				var last := knot
				for j in range(1, 7):
					var f := j / 6.
					var a := f * TAU
					var p := knot + (out * (cos(a) - 1.) + along * sin(a)) * r - UP * .24 * f
					v.cord(last, p, .094, SILK, .97 * _fade(t), f)
					last = p
				v.item("link", knot, along, .29, GILT, _fade(t), 1.29 * tight)
			"xu_ning_q":
				var end := foot.lerp(chest, .42)
				Steel.cut(v, end, e.dir + UP * .28, 1.43, .24, GILT, t * 1.83)
				Steel.skid(v, foot, e.dir * 1.29 + e.side * .39 * s, SAND, t)
			"xu_ning_w", "hu_yanzhuo_e":
				if foot.distance_squared_to(e.origin) < .05:
					continue
				# 友军接令时的半拍。长枪金缨由下至上展开，铜甲从外侧压入锁扣。
				if e.id == "xu_ning_w":
					var root := chest + along * .29 * s
					var tip := root + UP * (.32 + .62 * _out(t)) + out * .39
					v.ribbon(root, tip, .18, JADE, .84 * _fade(t), 6, t)
					v.item("leaf", tip, UP - along * .32 * s, .43, CELADON, _fade(t), 4.86 * t)
				else:
					var p := chest + out * (.73 - .32 * _out(t * 2.86))
					_plate(v, "scale", p, out, UP + along * .2 * s, .56, BRONZE, _fade(t))
					v.line(p - UP * .19, p + UP * .19, .062, GILT, _fade(t * 1.73), 1.31)
			"xu_ning_r":
				Steel.chip(v, "chunk", foot, out * 1.37, .73 + .13 * s, .32, EARTH, t * .79)
				Steel.cut(v, foot + UP * .32, UP - out * .43, 1.3, .24, GOLD, t * 1.4)
			"xu_drill":
				Steel.cut(v, foot.lerp(chest, .33), along - UP * .12, 1.56, .24, GILT, t * 1.87)
				Steel.skid(v, foot, along * 1.16, SAND, t)
			"hu_yanzhuo_q":
				# 铁鞭缴械后，短枝电只在近身跳一次，落下的甲叶沿切向抛开。
				var joint := chest + UP * .49 + along * .24 * s
				v.ribbon(chest - out * .52, joint, .17, CURRENT, _fade(t * 2.), 5, t)
				v.ribbon(joint, chest + out * .27, .22, SILVER, _fade(t * 2.), 5, t)
				Steel.chip(v, "scale", chest, along * s * .83 + out, .51, .27, BRONZE, t * .8)
			"hu_whips":
				Steel.cut(v, chest, along + UP * .21 * s, 1.32, .31, BRONZE, t * 1.54)
				v.burst(chest, along, .92, GOLD, t, 2)
			"tang_long_w":
				Steel.cut(v, chest, e.dir - UP * .27, 1.42, .2, BRONZE, t * 2.27)
				v.burst(foot + UP * .23, -e.dir, 1.1, GOLD, t * 1.3, 2)
			"guan_sheng_e":
				Steel.cut(v, chest, along + UP * .24, 1.35, .26, FOAM, t * 1.89)
				v.burst(foot + UP * .16, out, 1.15, WAVE, t, 3, 2)
			"dong_ping_w":
				Steel.cut(v, chest, e.dir + e.side * s * .29, 1.31, .19, CURRENT, t * 2.43)
				v.ribbon(chest - e.dir * .58, chest + UP * .55 * t, .22, STEEL, .81 * _fade(t), 4, t)
			"han_tao_q":
				Steel.cut(v, chest, e.dir, 1.97, .27, SOUL, t * 1.39)
				var plume:Vector3 = chest + e.dir * .83 * t + UP * (.33 * t)
				v.puff(plume, .53 + .32 * t, SHADOW, .71 * _fade(t), 1, t)
			"han_tao_e":
				Steel.chip(v, "scale", chest, out * .87 + along * s * .44, .49, .4, STEEL, t * .76)
				Steel.cut(v, chest, along * s - UP * .81, .92, .24, SOUL, t * 1.86)
			"han_tao_r":
				var bind := foot + UP * .26
				var end := bind - out * .29 + UP * .27
				_bend(v, bind - along * .48, bind + out * .92, end + along * .48, .23, SOUL, .86 * _fade(t), 1, t, 3)
				v.glow(end, .25, GHOST, .81 * _fade(t))
			"peng_qi_r", "lu_junyi_r":
				var axe:bool = e.id == "peng_qi_r"
				var axis:Vector3 = along * s + UP * (.51 if axe else -.27)
				Steel.cut(v, chest, axis, 1.28, .24, SILK if axe else GILT, t * 1.89)
				Steel.chip(v, "scale", chest, out * (.74 if axe else 1.36) + along * .51 * s, .54, .31, BRONZE if axe else STEEL, t * .81)
			"guan_sheng_q", "guan_sheng_r":
				var ram:bool = e.id == "guan_sheng_r"
				var flow:Vector3 = e.dir if ram else out
				var lift := .93 if ram else 1.33
				var wave := chest + flow * 1.12 * t + UP * lift * t * (1. - t)
				v.ribbon(foot + UP * .23, wave, .39, WAVE, .77 * _fade(t), 2, t)
				v.burst(chest, flow, 1.39 if ram else 1.12, FOAM, t, 2, 2)
			"qin_ming_w":
				var bend := chest + along * s * .27 + UP * .58
				v.ribbon(chest, bend, .24, SILVER, _fade(t * 1.7), 5, t)
				v.ribbon(bend, e.target + UP * 2.11, .15, CURRENT, .88 * _fade(t * 1.69), 5, t)
				v.glow(chest, .26, SILVER, _fade(t * 2.63), 1.48)
			"dong_ping_q":
				Steel.cut(v, chest, e.dir + e.side * .61 - UP * .24, 1.48, .19, SILVER, t * 1.98)
				Steel.cut(v, chest, e.dir - e.side * .61 + UP * .24, 1.48, .2, CURRENT, (t - .12) * 1.83)

func _out(t:float) -> float:
	var x := clampf(1.0 - t, 0.0, 1.0)
	return 1.0 - x * x * x

func _fade(t:float, start:float = .55) -> float:
	return 1.0 - smoothstep(start, 1.0, t)

func _radial(e, a:float) -> Vector3:
	return e.dir * cos(a) + e.side * sin(a)

func _quad(a:Vector3, b:Vector3, c:Vector3, t:float) -> Vector3:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)

func _bend(v, a:Vector3, b:Vector3, c:Vector3, w:float, tint:Color, alpha:float, mode:int, u:float, steps:int = 4) -> void:
	if alpha < .012:
		return
	var prev := a
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var p := _quad(a, b, c, t)
		v.ribbon(prev, p, w * (1.08 - .34 * t), tint, alpha, mode, u)
		prev = p

# 从游戏视距仍要看清钩口和枪刃。横截面独立增厚，握位与尖端保持原距离。
func _weapon(v, key:String, p:Vector3, axis:Vector3, span:float, broad:float, tint:Color, a:float, roll:float = .0) -> void:
	var z := axis.normalized()
	if z.is_zero_approx() or a < .01:
		return
	var x := (UP if absf(z.y) < .9995 else Vector3.FORWARD).cross(z).normalized().rotated(z, roll)
	v.prop(key, p, Basis(x * span * broad, z.cross(x) * span * broad, z * span), tint, a)

# 甲片从受力侧剥离。切向速度在落地后衰减，接触地面时把有厚度的甲片转至接近平躺。
func _spall(v, e, ground:Vector3, extent:float, u:float, n:int, tint:Color) -> void:
	var small:bool = e.studio
	var size := .54 if small else 1.
	var distance := extent * size
	var bias:Vector3 = e.dir * (.33 * distance)
	var first:float = e.seed * 3.4
	for i in n:
		var grain := sin(i * 5.4)
		var t := (u - .029 * i) * (1.24 + .066 * grain)
		if t <= .0 or t >= 1.:
			continue
		var d := _radial(e, first + 2.4 * i)
		var travel := d * (distance * (.73 + .18 * grain)) + bias
		var f := minf(1., t / .721)
		var skid := maxf(.0, (t - .721) / .279)
		var touch:Vector3 = v.ground(ground + d * (.18 * size) + travel * (.91 * f + .09 * _out(skid)), .0)
		var span := (.29 + .08 * cos(i * 3.1)) * size
		var hop := 4. * skid * (1. - skid)
		var height := (1. - f) * (1.05 + .21 * grain + (1.32 + .19 * i) * f) + .146 * hop
		var turn := lerpf(.67 * i, TAU * (1. + float(i % 2)), f * (1.4 - .4 * f)) + hop * (.34 + .05 * i)
		var front := UP * cos(turn) + d * sin(turn)
		var spine := d * cos(turn) - UP * sin(turn)
		var p := touch + UP * (height * size + span * (.125 + .38 * absf(front.dot(d))))
		_plate(v, "scale", p, front, spine, span, tint, _fade(t, .8))
		if t < .38:
			v.line(p - d * (.12 + t * .41) * size, p, .035 * size, IVORY, _fade(t / .38), 1.26)

# 起点是滑扣。相邻弧段共用端点，按同一角步长递推，锦带宽度用三倍角模拟捻转。
func _loop(v, p:Vector3, x:Vector3, z:Vector3, rise:float, turns:float, w:float, tint:Color, a:float, u:float, count:int) -> Vector3:
	var clasp := p + x - UP * rise * .5
	if a < .005:
		return clasp
	var prev := clasp
	var step := turns * TAU / count
	var dc := cos(step)
	var ds := sin(step)
	var c := 1.
	var s := .0
	var lift := rise / count
	for i in range(1, count + 1):
		var next_c := c * dc - s * ds
		s = s * dc + c * ds
		c = next_c
		var next := p + x * c + z * s + UP * (lift * i - .5 * rise)
		v.ribbon(prev, next, w * (1. + .11 * c * (4. * c * c - 3.)), tint, a, 6, u)
		prev = next
	v.item("link", clasp, z, w * 2.15, GOLD, a, u * 1.7)
	v.glow(clasp, w * 1.24, GILT, a * .89, 1.45)
	return clasp

func _capture(v, e, u:float) -> void:
	if e.phase == "cast":
		var pull := smoothstep(.0, 1., u)
		# 甩出前索套绕掌一周，离手时开口已经对正落点。
		var arm := _radial(e, TAU * (u * (.61 + .39 * u) - 1.))
		var edge:Vector3 = e.hand + arm * (.42 + pull * .61) + UP * (.19 + .41 * pull)
		var knot := _loop(v, edge, -arm * (.38 + .39 * pull), arm.cross(UP) * .69 + UP * (.32 - .19 * pull), .06, 1., .105, SILK, .9, u, 9)
		v.cord(e.hand, knot, .086, CRIMSON, .94, u)
		v.line(edge + arm * .4, edge + arm * .75, .037, GILT, pull)
		return
	if e.phase != "release":
		return
	var pinch := smoothstep(.0, .317, u)
	var recoil := maxf(.0, u - .317)
	var tension := sin(36. * recoil) * exp(-7.8 * recoil)
	var radius:float = lerpf(maxf(.61, e.r * .91), .57, pinch) - .113 * tension
	var pivot:Vector3 = e.target + UP * (1.47 - .51 * pinch + .092 * tension - .27 * smoothstep(.63, .97, u))
	var across := _radial(e, PI + .47 * (1. - pinch) + .18 * tension)
	var tilt := .32 * (1. - pinch) - .078
	var a := _fade(u, .62)
	var knot := _loop(v, pivot, across * radius, (across.cross(UP) + UP * tilt) * radius, .52, 1.27, .261, SILK, a, u, 15)
	var hand:Vector3 = e.hand
	var distance := hand.distance_to(knot)
	var slack := minf(.92, distance * .15) * (.94 * (1. - pinch) - .39 * smoothstep(.48, .91, u))
	var pull := _fade(u, .39)
	# 主索用捻股绳，锦套仍走连片织带。三段绷直后多出的预算留给触地飞尘。
	var prev := hand
	for i in range(1, 4):
		var f := i / 3.
		var bend := 4. * f * (1. - f)
		var q:Vector3 = hand.lerp(knot, f) + UP * (slack * bend) + e.side * (bend * (.29 * tension - .34 * slack))
		if i < 3 and not e.studio:
			var floor_at:Vector3 = v.ground(q, .126)
			q.y = maxf(q.y, floor_at.y)
		v.cord(prev, q, .218, CRIMSON, pull, u)
		prev = q
	var tail:Vector3 = knot + UP * (.59 + .23 * tension - .49 * u) + e.side * (.73 - .24 * pinch) - e.dir * (.31 * pinch)
	v.ribbon(knot, tail, .27, CRIMSON, a, 6, u)
	v.line(knot, tail, .041, GILT, a, 1.03)
	# 扫过的土痕固定在当时的地面位置，收扣后不随余索往回滑。
	for i in 3:
		var f := (u - .063 - i * .047) / .589
		if f <= .0 or f >= 1.:continue
		var d := _radial(e, 2.094 * i + e.seed)
		var foot:Vector3 = v.ground(e.target + d * (e.r * (.71 - .126 * i)), .137)
		var end:Vector3 = foot - (d + e.dir * .32) * (.36 + .91 * _out(f)) + UP * (.26 * f)
		v.ribbon(foot, end, .42 + f * .4, SAND, .59 * sin(PI * f), 1, f)
		if i < 2:v.puff(foot, .33 + .86 * f, EARTH, .52 * _fade(f, .22), 1, f)

func _brocade(v, e, u:float) -> void:
	match e.phase:
		"cast":
			var c:Vector3 = e.hand + e.dir * (.19 + .21 * u) + UP * (.15 + .18 * u)
			var knot := _loop(v, c, UP * .36 - e.dir * .31, e.side * (.27 + .31 * u), .1, 1., .093, SILK, .9, u, 9)
			_bend(v, e.left, e.left - UP * (.59 - u * .41), knot, .11, CRIMSON, .92, 6, u, 3)
		"release":
			var grip:Vector3 = e.hand
			var flick := _out(u / .34) * (1. - smoothstep(.34, .92, u))
			var end:Vector3 = grip + e.dir * (1.13 * flick) + e.side * sin(u * 5.2) * .33
			_bend(v, e.left, grip - UP * (.17 + .39 * u), grip, .1, CRIMSON, _fade(u), 6, u, 3)
			v.cord(grip, end, .2 * (1. - u), SILK, _fade(u), u)
			v.puff(grip, .41 + .31 * u, ROSE, .39 * (1. - u), 4, u)
		"flight":
			# 不跨越未探明区去找施术者。只给真实弹体留一截有限长度的尾索。
			var spin:float = 9.2 * e.age
			var tilt := .68 * (1. - smoothstep(.53, 1., u))
			var c := cos(spin)
			var s := sin(spin)
			var fin:Vector3 = UP * c + e.side * s
			var crossbar:Vector3 = e.side * c - UP * s
			var knot := _loop(v, e.pos, .52 * fin - e.dir * (.19 + .34 * tilt), crossbar * .73, .04, 1., .218, SILK, .99, u, 13)
			var reach:float = minf(2.3, e.age * e.travel_length / maxf(.01, e.duration) / 16.)
			v.item("link", knot, crossbar, .31, BRONZE, .95, spin)
			var slack:Vector3 = knot - e.dir * (.62 * reach) + fin * (.166 + .113 * c)
			var end:Vector3 = knot - e.dir * reach - fin * .28 - UP * (.09 * reach)
			_bend(v, knot, slack, end, .218, CRIMSON, .94, 6, u)
			v.ribbon(knot, knot - e.dir * .77 + crossbar * .42, .21, SILK, .92, 6, u)
			v.line(knot - e.dir * .31, knot, .052, GILT, .89, 1.12)
		"impact":
			# 命中才把斜套翻到胸腰位置。瞄准高度来自目标体型，贴脸命中不依赖上一帧弹体。
			var tighten := smoothstep(.0, .328, u)
			var release := maxf(.0, u - .328)
			var shock := sin(33. * release) * exp(-8.4 * release)
			var fit := clampf((e.aim_height - .86) * .48, .0, .31)
			var r := lerpf(1.02, .44 + fit, tighten) - .088 * shock
			var c:Vector3 = e.pos + UP * (.076 - .174 * tighten + .059 * shock)
			var across := _radial(e, PI + .49 * (1. - tighten) + shock * .23)
			var axis := across.cross(UP) + UP * (.38 * (1. - tighten) - .064)
			var knot := _loop(v, c, across * r, axis * r, .66 + .21 * tighten, 2., .203, SILK, _fade(u, .73), u, 19)
			v.item("link", knot, axis, .31, BRONZE, _fade(u, .73), .28 + .78 * shock)
			v.ribbon(knot, knot + across * (.83 - .36 * u) + UP * (.43 - .45 * u + .21 * shock), .19, ROSE, _fade(u), 6, u)
			_spall(v, e, e.target, 1.48, clampf((u - .102) / .898, .0, 1.), 5, STEEL)

func _reprisal(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	# 学招时交刀亮相，实战蓄势让前后手错开。刀柄各认一只手，红绸慢半拍。
	var stance:bool = e.trigger == "stance"
	for s:float in [-1.0, 1.0]:
		var delay := .103 if s < .0 else .0
		var t := clampf((u - delay) / (1. - delay), .0, 1.)
		if t <= .0 or t >= 1.:
			continue
		var a := _out(t * 4.1) * _fade(t, .46)
		var spread := _out(t / .58)
		var base:Vector3 = e.hand if s > .0 else e.left
		var swing:Vector3 = e.side * s * (1.51 * spread - .92)
		var blade:Vector3 = (UP * (.72 + .24 * sin(PI * t)) + swing + e.dir * (.47 if stance else -.29)).normalized()
		var length := 1.16 if stance else 1.46
		var point := base + blade * length * .79
		_weapon(v, "dao", point - blade * length * .5, blade, length, 1.33, GILT, .91 * a, s * .62)
		var knot := base + blade * .14
		var tail:Vector3 = knot - e.dir * .41 + e.side * s * (.61 + .58 * spread) + UP * (.47 * sin(t * 5.2) - .21)
		_bend(v, knot, knot + e.side * s * .63 - UP * (.33 * sin(t * 8.4)), tail, .22, SILK, .95 * a, 6, t, 3)
		var sheen := base.lerp(point, spread)
		v.line(sheen - blade * .36, sheen, .046, IVORY, .87 * a, 1.21)
		v.glow(sheen, .19, GOLD, .87 * a, 1.23)

func _exchange(v, e, u:float) -> void:
	var winding:bool = e.phase == "cast"
	if winding or (e.phase == "release" and (e.trigger != "exchanged" or e.points.is_empty())):
		# 未交换时只把手上的两只索结收回，不能给任一端画出换位残像。
		var tension := u if winding else 1.0 - _out(u / .31)
		if not winding and tension <= .001:
			return
		var opacity := .89 if winding else .89 * _fade(u / .31, .22)
		var x:Vector3 = e.side * (.29 + .78 * tension)
		var c:Vector3 = e.hand.lerp(e.left, .5) + UP * (.53 * tension)
		for s:float in [-1.0, 1.0]:
			var band := SILK if s > 0.0 else GHOST
			var eye := _loop(v, c + x * s * .74, x * s * -.74, UP * .42 + e.dir * s * .3, .0, 1.0, .124, band, opacity, tension, 7)
			v.ribbon(e.hand if s > 0.0 else e.left, eye, .12, band, opacity, 6, tension)
		return
	if e.phase != "release":
		return
	var a := _fade(u, .52)
	var cross := _out(u / .71)
	var roll := -.93 + u * 4.46
	var arm:Vector3 = e.side * cos(roll) + UP * sin(roll)
	for s:float in [-1.0, 1.0]:
		var start:Vector3 = e.origin if s > 0.0 else e.target
		var end:Vector3 = e.target if s > 0.0 else e.points[0]
		var band := SILK if s > 0.0 else GHOST
		var grip_height := clampf(.5 * (e.hand.y + e.left.y) - e.pos.y, .84, 1.63)
		var swap_height := Steel.chest(e, 0).y - float(e.points[0].y)
		var p := start + UP * (grip_height if s > .0 else swap_height)
		var q := end + UP * (grip_height if s > .0 else swap_height)
		var prev := p
		var width := minf(1.43, .234 * p.distance_to(q)) * (1.0 - .27 * cross)
		for i in range(1, 10):
			var t := float(i) / 9.0
			var cur := p.lerp(q, t) + arm * (width * sin(t * TAU)) + UP * (sin(t * PI) * (.72 + s * .51 * cos(TAU * t)))
			v.ribbon(prev, cur, .36 - .15 * u, band, .97 * _fade(u, .31), 6, u)
			if t >= cross and t - 1.0 / 9.0 <= cross:
				var node := prev.lerp(cur, clampf(cross * 9.0 - (i - 1), .0, 1.0))
				v.item("link", node, (cur - prev).normalized(), .53, GOLD, a, roll * s)
				v.glow(node, .21, IVORY, a, 1.52)
			prev = cur
		var d := _radial(e, s * (u * 3.1 + PI * .5))
		var span := 1.59 - .76 * _out(u / .36) + .72 * u * u
		var knot := _loop(v, q - UP * (.38 * u), d * span, d.cross(UP) * span + UP * (.37 * s), .94, 1.19, .285, band, a, u, 12)
		v.ribbon(knot, knot + UP * (.56 + u) - d * .62, .159, band, a, 6, u)
		if not e.studio and u < .43:
			Steel.skid(v, end, d * .83, SAND, u / .43)

# 徐宁。各处的纵深、翻土方向和土层厚度。宽窄不一的断口之间露出暗沟。
const FURROW_BED := Color("603622")
const FURROW_BANKS := [
	Vector3(.087, 1., 1.08), Vector3(.184, -1., .73), Vector3(.335, 1., .92),
	Vector3(.436, 1., .61), Vector3(.592, -1., 1.17), Vector3(.764, 1., .81),
	Vector3(.922, -1., 1.04),
]

# 石头从断面抛出，第一次着地后只跳一小步，剩下的路程在地面减速滚完。
# 滚轴垂直于本块的行进方向。全程按当前位置采地，倒放时也能贴着斜坡。
func _furrow_stone(v, e, root:Vector3, flank:Vector3, t:float, mass:float, grain:float, chip:bool) -> void:
	var contact := .51 + .137 * grain
	var flight := minf(1., t / contact)
	var bounce := clampf((t - contact) / .145, .0, 1.)
	var roll := clampf((t - contact - .145) / (.855 - contact), .0, 1.)
	var coast := roll * (2. - roll)
	var run := .724 * flight + .161 * bounce + .115 * coast
	var radius:float = e.width * .5
	var track:Vector3 = flank * (radius * (.46 + .24 * grain)) + e.dir * (.39 + .55 * mass)
	var start := root + flank * (radius * .125)
	var foot:Vector3 = v.ground(start + track * run)
	var size := .22 + .22 * mass - .124 * grain
	var height := .42 + .49 * grain
	var lift := 4. * height * (flight * (1. - flight) + .098 * bounce * (1. - bounce))
	var turn := (3.3 + 2.4 * grain) * flight + 1.24 * bounce + coast * .23 * track.length() / size
	var spin := Basis(UP.cross(track).normalized(), turn) * Basis(UP, 8.7 * grain)
	var scale := Vector3(1., .83 + .27 * grain, .91 + .29 * grain) * size
	var stone := foot + UP * (lift + .354 * size)
	var a := smoothstep(.0, .051, t) * _fade(t, .79)
	v.prop("stone", stone, spin * Basis.from_scale(scale), EARTH, a)
	if chip and flight < 1.:
		var splinter:Vector3 = root.lerp(foot, .69) - e.dir * (.25 * flight) + UP * (.07 + 1.29 * lift)
		v.item("chunk", splinter, (flank + UP * cos(10. * flight)).normalized(), .41 * size, SAND, a * _fade(flight, .61), turn * 1.51)
	if t > contact:
		var age := (t - contact) / (1. - contact)
		# 烟根停在首次触地处，不追着滚石移动。
		var dust := start.lerp(foot, .724 / run) + UP * (.06 + .29 * age)
		v.puff(dust, size * (1.17 + 2.46 * _out(age)), SAND, .64 * smoothstep(.0, .09, age) * _fade(age, .23), 1, age)

# 按木杆握把到枪锋的距离反算入土俯角，抬脚处和落脚处可能不在同一高度。
func _dig_angle(v, e) -> float:
	var soil:Vector3 = v.ground(e.hand + e.dir * 2.13, .147)
	return asin(clampf((soil.y - e.hand.y) / (3.28 * .774), -.921, .29))

func _field_furrow(v, e, u:float) -> void:
	var surge := _out(u / .22)
	var pry := smoothstep(.13, .39, u)
	var shine := 1. - smoothstep(.2, .51, u)
	var previous:Vector3 = e.origin + UP * .069
	var front := 1.
	if shine > .005:
		# 枪锋擦地后向上挑。只有尖部和近端的压枪动作带金光，不跨坡拉直线。
		var point:Vector3 = e.end
		var pitch := -.06 + .37 * pry
		if surge < 1.:
			var press := _dig_angle(v, e)
			var launch:Vector3 = e.hand + (e.dir * cos(press) + UP * sin(press)) * (3.28 * .774)
			point = launch.lerp(e.end, surge)
			pitch = lerpf(press, pitch, surge)
			front = clampf((point - e.origin).dot(e.dir) / maxf(.01, e.len), .0, 1.)
		var tip:Vector3 = v.ground(point, .147 + .11 * surge + .57 * pry)
		var axis:Vector3 = e.dir * cos(pitch) + UP * sin(pitch)
		var tail := tip - axis * 3.28
		_weapon(v, "hook", tail.lerp(tip, .5), axis, 3.28, 1.58, GOLD, shine, -.43 + .61 * pry)
		v.ribbon(tail + UP * .17, tip - axis * .22, .36 + .25 * pry, GOLD, .64 * shine, 0, u)
		v.line(tip - axis * .76, tip, .057, GILT, .92 * shine, 1.19)
		v.puff(tip, .39 + .35 * pry, GILT, .81 * shine, 0, u)
	# 明暗沟线沿地起伏。土层压在沟边，翻起的是靠内一唇，随后向两侧塌落。
	var stain := _fade(u, .46)
	var seed:float = e.seed * TAU
	var last := .0
	for i in FURROW_BANKS.size():
		var bank:Vector3 = FURROW_BANKS[i]
		var grain := .5 + .5 * sin(seed + i * 2.39996)
		var t := bank.x + .024 * (grain - .5)
		var ground:Vector3 = v.ground(e.origin.lerp(e.end, t) + e.side * (.149 * cos(2.71 * i + seed)))
		var seam := ground + UP * .069
		var mass := bank.z
		if t > front:
			var lip := previous.lerp(seam, clampf((front - last) / (t - last), .0, 1.))
			v.ribbon(previous, lip, .64 + .55 * mass, FURROW_BED, .95 * stain, 4, u * .41)
			return
		last = t
		v.ribbon(previous, seam, .64 + .55 * mass, FURROW_BED, .95 * stain, 4, u * .41)
		if i == 0:
			v.ribbon(e.hand, previous.lerp(seam, .82), .21, GOLD, .8 * shine, 0, u)
		var slope := clampf((seam.y - previous.y) / maxf(.01, (seam - previous).dot(e.dir)), -.34, .34)
		previous = seam
		var f := clampf((u - .12 * t) / (1. - .12 * t), .0, 1.)
		if f <= .0:continue
		var flank:Vector3 = e.side * bank.y
		var open := _out(f / .21)
		var heave := open * (1. - smoothstep(.19, .67, f))
		var pace := open * _fade(f, .63)
		var along:Vector3 = (e.dir + UP * (slope + .087 * heave) + flank * (.33 * grain - .14)).normalized()
		var across := UP.cross(along).normalized().rotated(along, bank.y * (.14 + .73 * heave))
		var cut := Basis(across * (1.19 * mass), along.cross(across) * (.67 + .46 * heave), along * (1.64 * mass))
		var ledge := ground + flank * (.26 + .19 * open) + UP * (.12 * heave - .036)
		v.prop("chunk", ledge, cut, EARTH, pace)
		var wide := mass > .9
		if wide:
			# 较大的裂口留一块反向剥开的薄层。短锋反光只顺着断面掠过。
			var lip := ground - flank * .39 - along * (.31 + .44 * grain)
			var plate := Basis(along, -bank.y * (.44 + .97 * heave)) * cut
			v.prop("stone", lip, plate * Basis.from_scale(Vector3(.59, .39, .61)), BRONZE, pace * .92)
			if i > 0 and shine > .01:
				v.ribbon(lip - along * .54 + UP * .11, seam + along * .64 + UP * (.21 * heave), .22, GOLD, .67 * heave * shine, 0, f)
		var drift := flank * (.26 + .89 * _out(f))
		var dust := ground + drift + UP * (.14 + .22 * open + .18 * f)
		v.ribbon(ground - along * (.61 + .43 * mass) + UP * .082, dust + along * (.57 + .81 * grain),
			(.65 + 1.06 * open + .69 * f) * mass, SAND, .79 * open * _fade(f, .31), 1, .81 * f + .19 * grain)
		_furrow_stone(v, e, ground, flank, f, mass, grain, wide)
	var last_cut := previous.lerp(e.end + UP * .069, clampf((front - last) / (1. - last), .0, 1.))
	v.ribbon(previous, last_cut, .71, EARTH, .92 * stain, 4, u * .41)

func _furrow(v, e, u:float) -> void:
	if e.phase == "cast":
		var pitch := lerpf(.49, -.33 if e.studio else _dig_angle(v, e), smoothstep(.16, 1., u))
		var axis:Vector3 = e.dir * cos(pitch) + UP * sin(pitch)
		var span := 2.34 if e.studio else 3.28
		var tip:Vector3 = e.hand + axis * (.774 * span)
		_weapon(v, "hook", tip - axis * (.5 * span), axis, span, 1.0 if e.studio else 1.58, GOLD, _out(u), -.56 + .13 * u)
		v.line(e.hand, tip, .072, GILT, .78 * u, 1.16)
		v.ribbon(tip, tip - e.dir * .98 + UP * (.22 + .4 * u), .14, GOLD, .87, 6, u)
		v.glow(tip, .25, IVORY, u, 1.25)
		return
	if e.phase != "release":
		return
	if not e.studio:
		_field_furrow(v, e, u)
		return
	var surge := _out(u / .22)
	var a := _fade(u, .29)
	# 枪尖铲进土沿，前冲将尽时后手压柄撬起枪锋，随后枪头回落、尾环回提。
	# 以两端高度反推俯仰，整杆在台上保持 3.28 × .64 米长。
	const SPAN := 3.28
	const BROAD := 1.58
	var dig := smoothstep(.0, .093, u)
	var pry := smoothstep(.13, .41, u)
	var settle := smoothstep(.41, .74, u)
	var tip_height := .04 + .76 * (1. - dig) + 1.44 * pry - .34 * settle
	var butt_height := .74 + 1.12 * (1. - surge) - .30 * pry + .27 * settle
	var pitch := (tip_height - butt_height) / SPAN
	var axis:Vector3 = e.dir * sqrt(1. - pitch * pitch) + UP * pitch
	var path:Vector3 = e.origin.lerp(e.end, .61 + .39 * surge) + e.side * .35
	var tip:Vector3 = v.ground(path - e.dir * (.216 * pry + .054 * settle), tip_height)
	# 钩刃在局部 +X，器型居中时枪杆偏到 -.049。转腕仍绕杆心转。
	var roll := -.54 + .32 * dig + .58 * pry - .31 * settle
	var blade := UP.cross(axis).normalized().rotated(axis, roll)
	var center := tip - axis * (.5 * SPAN) + blade * (.049 * SPAN * BROAD)
	_weapon(v, "hook", center, axis, SPAN, BROAD, GOLD, _fade(u, .19), roll)
	v.ribbon(e.hand, tip - axis * (.48 * SPAN), .19, GOLD, .74 * _fade(u * 1.66, .22), 0, u)
	v.line(tip - axis * .54, tip, .057, GILT, .81 * _fade(u, .08), 1.04)
	var last:Vector3 = v.ground(e.origin, .1)
	for i in 6:
		var t := float(i + 1) / 6.0
		var f := clampf((u - .12 * t) / (.88 + .08 * t), .0, 1.0)
		var edge:Vector3 = v.ground(e.origin.lerp(e.end, t), .1)
		v.ribbon(last, edge, .96, EARTH, .89 * a, 4, u)
		last = edge
		if f <= .0:
			continue
		for s:float in [-1.0, 1.0]:
			var side:Vector3 = e.side * s
			var kick := .82 + .17 * sin(i * 5.24 + s)
			var reach:float = e.width * .46 * kick * _out(f)
			var p:Vector3 = edge + side * reach + e.dir * (f * 1.09 - .19)
			var lift := 4.0 * f * (1.0 - f) * kick
			v.ribbon(edge - e.dir * 1.24, p + UP * lift * .35, .94 + f * .96, SAND, .81 * a, 1, f)
			v.item("chunk", p + UP * lift, (side - UP * cos(f * 9.1)).normalized(), .23 + kick * .31, EARTH, _fade(u, .68), i + s * f * 9.8)
			v.ribbon(edge - e.dir * 1.56, p + UP * lift, .29 + .12 * kick, GOLD, .82 * a, 0, f)

func _studio_marshal(v, e, u:float) -> void:
	var winding:bool = e.phase == "cast"
	if not winding and e.phase != "release":
		return
	var tilt := u if winding else 1.
	var a := _out(u) if winding else _fade(u, .6)
	var axis:Vector3 = (e.dir * (1.06 - tilt) + UP * (.41 + tilt)).normalized()
	var head:Vector3 = e.hand + axis * .76
	v.item("hook", head - axis * .54, axis, 1.08, GOLD, .54 * a, tilt * PI)
	v.line(e.hand, head, .034, IVORY, .78 * a)
	if winding:
		for s:float in [-1., 1.]:
			v.ribbon(head, head - e.dir * (.16 + .24 * u) + e.side * (.093 * s) - UP * .14, .077, GILT, .85 * a, 6, u)
		v.glow(head, .13, CELADON, u, 1.23)
		return
	for i in 4:
		var f := clampf(u * 1.34 - .089 * i, .0, 1.)
		if f <= .0 or f >= 1.:
			continue
		var flank := DAIS_X * (-1. if i % 2 else 1.)
		var rear := 1. if i < 2 else .0
		var root:Vector3 = e.pos + flank * (.5 + .24 * rear + .26 * _out(f / .67)) + DAIS_Z * (.37 - .78 * rear) + UP * .12
		var lift := _out(f / .62)
		var tip := root + UP * (.27 + (.62 + .52 * rear) * lift) + flank * (.43 - .33 * lift)
		var alpha := _out(f / .34) * _fade(f, .53)
		_weapon(v, "hook", root.lerp(tip, .5), root.direction_to(tip), root.distance_to(tip), 1.24, GOLD, .89 * alpha, i * PI * .5)
		v.ribbon(tip - UP * .21, tip - flank * .29 - UP * .43 + DAIS_Z * (.16 * sin(f * 6.17)), .13, GOLD, .87 * alpha, 6, f)
		_bend(v, root - DAIS_Z * .25, root + flank * .35 + UP * .29, tip - UP * .3, .21, JADE, .73 * alpha, 4, f, 3)
		var leaf := root + flank * .16 + UP * (f * 1.16) + DAIS_Z * (.16 * cos(f * 6.67))
		v.item("leaf", leaf, (flank + UP * f).normalized(), .31, CELADON, alpha, 6.14 * f)
		v.glow(leaf, .106, CELADON, alpha, .92)

func _marshal(v, e, u:float) -> void:
	if e.studio:
		_studio_marshal(v, e, u)
		return
	var winding:bool = e.phase == "cast"
	if not winding and e.phase != "release":return
	var lift := smoothstep(.0, 1., u) if winding else 1.
	var settle := .0 if winding else sin(24. * u) * exp(-6.7 * u)
	var a := _out(u) if winding else _fade(u, .6)
	var shaft:Vector3 = (e.dir * (1.06 - lift + .105 * settle) + UP * (.41 + lift)).normalized()
	# 握把中心在模型局部 Z=-.274，手掌在施法交接时不沿杆滑移。
	var grip:Vector3 = e.hand
	var center := grip + shaft * (.274 * 2.38)
	var tip := center + shaft * 1.19
	var collar := center + shaft * (.294 * 2.38)
	var right:Vector3 = e.side.rotated(shaft, lift * PI)
	v.prop("hook", center, Basis(right, shaft.cross(right), shaft).scaled(Vector3.ONE * 2.38), GOLD, a)
	if winding:
		for s:float in [-1., 1.]:
			var tail:Vector3 = collar - e.dir * (.36 + .64 * lift) + e.side * (.19 * s) - UP * .31
			v.ribbon(collar, tail, .15, GILT, .93 * a, 6, u)
		v.glow(tip, .26, CELADON, lift, 1.34)
		return
	v.line(grip, tip, .079, IVORY, a)
	for i in 4:
		var f := 1.34 * u - .089 * i
		if f <= .0 or f >= 1.:continue
		var d := _radial(e, i * PI * .5 + PI * .25)
		var side := d.cross(UP)
		var root:Vector3 = v.ground(e.origin + d * (e.r * .425), .11)
		var rise := _out(f / .5)
		var stop := maxf(.0, f - .44)
		var echo := sin(27. * stop) * exp(-7.1 * stop)
		var seat := 1. - smoothstep(.0, .182, f)
		root.y += .51 * seat
		var axis := (UP * (.21 + rise) + d * (1.19 - 1.12 * rise - .21 * echo)).normalized()
		var neck := root + axis * (.794 * 2.5)
		var alpha := _out(f / .28) * _fade(f, .56)
		# 轴线经过竖直位置时仍使用固定的钩口方向，不在帧间翻刃。
		v.prop("hook", root + axis * 1.25, Basis(side * 4.85, axis.cross(side) * 4.85, axis * 2.5), GOLD, .94 * alpha)
		var loose := neck - d * (1.28 - .38 * echo) - UP * (.31 + .46 * rise) + side * (.38 * sin(f * 6.17))
		v.ribbon(neck, loose, .43, GOLD, .94 * alpha, 6, f)
		_bend(v, root - side * 1.46 + UP * .08, root + d * 1.26 + UP * .71, neck, .61, JADE, .75 * alpha, 4, f, 3)
		var leaf := root + d * (.22 + .33 * f) + UP * (f * (3.86 - 1.17 * f)) + side * (.42 * cos(f * 6.67))
		v.item("leaf", leaf, d + UP * (1. - 1.25 * f), .84, CELADON, alpha, 6.14 * f)
		v.glow(leaf, .24, CELADON, alpha, .92)

# 人物志的真枪由 Ritual 控制。钩口套在红缨前的刃根，旋腕时只转短镰与刃光。
func _studio_couch(v, e, u:float) -> void:
	var winding:bool = e.phase == "cast"
	if not winding and e.phase != "release":
		return
	var grip:Vector3 = e.hand
	var tip:Vector3 = e.weapon_tip
	var a := _out(u) if winding else _fade(u, .79)
	var moved := .0 if winding else clampf((e.pos - e.origin).dot(e.dir), .0, e.len)
	var wind := maxf(.01, float(e.fx.get("windup", .3)))
	var brace := .0 if winding else clampf(e.age / wind, .0, 1.)
	var rest := .0 if winding else maxf(.0, e.age - wind - e.len * 16. / SagaUnit.CHARGE_SPEED)
	var fold := smoothstep(.0, .163, rest)
	var surge := _out(moved / .58)
	var pull := surge * (1. - fold)
	var turn := u * .38 if winding else .38 + .23 * brace + .39 * pull - .28 * fold
	var reach := grip.distance_to(tip)
	if not tip.is_zero_approx() and reach > .32:
		var axis := grip.direction_to(tip)
		# 对应原枪的 1.147 米木柄与 .322 米枪锋。短套的横向钩尖在局部 +X。
		var socket := tip - axis * (reach * .322 / 1.469)
		var hook:Vector3 = (e.side * .76 - UP).slide(axis)
		if hook.length_squared() < .001:
			hook = e.dir.slide(axis)
		hook = hook.normalized().rotated(axis, .58 - .95 * turn)
		var span := reach * .312
		var frame := Basis(hook * (reach * .71), axis.cross(hook) * (reach * .47), axis * span)
		v.prop("hook", socket - axis * (.294 * span), frame, GOLD, .87 * a)
		var point := socket + hook * (.132 * .71 * reach) - axis * (.12 * span)
		var edge := socket + hook * (.12 * reach) + axis * (.079 * span)
		_bend(v, socket, edge, point, .055, GILT, .84 * a, 0, turn, 4)
		v.line(socket + axis * .027, tip, .022, SILVER, .79 * a, 1.12)
		v.glow(point, .069 + .057 * pull, IVORY, .68 * a, 1.08)
		var path := socket.lerp(grip, .18 + .17 * pull) + hook * (.174 + .12 * pull)
		_bend(v, point, path, path - axis * (.13 + .16 * pull) - hook * .094, .092, CURRENT, .72 * a, 4, u, 4)
		var ferrule := grip + axis * (.11 * reach)
		v.ribbon(ferrule, ferrule + axis * (.17 + .17 * turn), .069, GOLD, .64 * a, 0, u)
	else:
		v.ribbon(grip, grip + e.side * .16 - UP * .09, .074, GILT, .73 * a, 0, u)
		v.glow(grip, .085, IVORY, .57 * a, 1.04)
	if winding:
		return
	# 划痕从台前贴地起笔，越过靴侧才撩高。刹停时先收锋，余土按各自的起跳时刻落下。
	for s:float in [-1., 1.]:
		var flank:Vector3 = e.side * s
		var lead:Vector3 = e.pos + flank * (.52 + .047 * s) + e.dir * (.24 + .56 * surge) + UP * .049
		var trail := minf(moved, 1.49 + .12 * s)
		var weight := a * (.36 * brace + .64 * surge) * (1. - .84 * fold)
		var previous := lead
		for i in range(1, 8):
			var f := i / 7.
			var rise := f * f * (.16 + .39 * pull + .12 * s)
			var at:Vector3 = lead - e.dir * f * (trail + .29 * brace)
			at += flank * (.19 * f + .18 * sin(PI * f)) + UP * rise
			var fade := 1. - smoothstep(.43, 1.07, f)
			v.ribbon(previous, at, .049 + .109 * sin(f * PI), CURRENT, .76 * weight * fade, 4, u)
			v.line(previous, at, .021 - .013 * f, GILT, .87 * weight * fade, 1.08)
			previous = at
		if moved < .01:
			continue
		for j in 6:
			var seed := j * 2.399 + 1.81 * s
			var cut := .118 + .342 * j + .079 * sin(seed)
			var age := (moved - cut) * 16. / SagaUnit.CHARGE_SPEED + rest
			if moved < cut or age < .0:
				continue
			var f := clampf(age / (.158 + .033 * cos(seed)), .0, 1.)
			if f >= 1.:
				continue
			var root:Vector3 = lead - e.dir * (moved - cut) + flank * (.086 * sin(seed))
			var foot:Vector3 = root + flank * (.23 + .12 * cos(seed)) * f - e.dir * (.15 * f)
			var chip := foot + UP * ((.87 + .36 * sin(seed)) * f * (1. - f))
			v.item("chunk", chip, flank + UP * (1. - 2. * f), .091 + .029 * cos(seed), EARTH.lerp(SAND, .48), a * _fade(f, .69), seed + s * f * 6.9)
			v.puff(foot + UP * .066, .22 + .23 * f, SAND, .62 * a * sin(PI * f), 1, f)

func _couch(v, e, u:float) -> void:
	if e.studio:
		_studio_couch(v, e, u)
		return
	if e.phase == "cast":
		var ready:Vector3 = (e.dir + e.side * (.48 - u * .39) + UP * (.26 - .42 * u)).normalized()
		_weapon(v, "hook", e.hand + ready * (2.72 * .274), ready, 2.72, 1.81, GOLD, _out(u), PI * u)
		var point:Vector3 = e.hand + ready * (2.72 * .774)
		v.ribbon(point - ready * .57, point, .18, SILVER, .61 * u, 0, u)
		return
	if e.phase != "release":
		return
	var wind := float(e.fx.get("windup", .3))
	var brace := clampf(float(e.age) / maxf(.01, wind), .0, 1.0)
	var moved:float = clampf((e.pos - e.origin).dot(e.dir), .0, e.len)
	var brake:float = e.span if e.span > .0 else wind + (float(e.len) + e.lost_trail) * 16. / SagaUnit.CHARGE_SPEED
	var rest := maxf(.0, float(e.age) - brake)
	var fold := smoothstep(.0, .16, rest)
	var thrust := _out(moved / 1.1)
	var a := _fade(u, .83)
	# 钩柄在包绳范围内滑动，减速时最前端短暂向上越过收枪角度。
	var check := sin(39.4 * rest) * _fade(rest / .23, .0)
	var axis:Vector3 = (e.dir - UP * (.16 + .23 * brace - .29 * thrust - .13 * fold - .12 * check) + e.side * .09).normalized()
	var nose:Vector3 = e.hand + axis * (2.72 * .774 + thrust * .249 - brace * .157 - .135 * fold)
	_weapon(v, "hook", nose - axis * 1.36, axis, 2.72, 1.81, GOLD, a, PI + thrust * 1.13 - .26 * fold)
	v.ribbon(nose - axis * .57, nose, .18, SILVER, .61 * a, 0, u)
	if thrust < .999:
		var grip := a * (1. - thrust) * (1. - fold)
		for s:float in [-1.0, 1.0]:
			var heel:Vector3 = v.ground(e.origin + e.side * s * (.74 - .33 * brace), .15)
			var kick:Vector3 = v.ground(heel - e.dir * (1.75 + .23 * s), .16)
			v.ribbon(kick, heel, .29 * brace, SAND, grip * brace * .73, 1, brace)
			var wing:Vector3 = heel + e.dir * (.79 * brace) + e.side * s * (.67 + .31 * brace)
			_bend(v, wing, wing - e.dir * .89 + UP * .53, nose, .49, CURRENT, .82 * brace * grip, 4, u, 3)
			v.puff(heel - e.dir * .59, 1.13 * brace, SAND, .75 * grip, 1, u)
	if moved < .018:
		return
	# 钩尖挑开的气流先往两侧卷，再沿已通过的地面降下。钩背侧收得更早。
	var extent := clampf(float(e.width) * .43, .84, 2.12)
	var step_m := clampf(extent * 1.07, .83, 1.92)
	var index := floori(moved / step_m)
	var strength := a * thrust * (1. - .78 * fold)
	for s:float in [-1.0, 1.0]:
		var flank:Vector3 = e.side * s
		var edge := flank * extent
		var trail := minf(4.12 + .52 * s, moved)
		var start := nose - axis * (.13 - .09 * s)
		var bend := start + edge * (.76 + .09 * s) - axis * .12 + UP * (.08 + .17 * s)
		var crest:Vector3 = v.ground(e.pos + edge * 1.16 - e.dir * (.16 * trail), .49 + .17 * s)
		var end:Vector3 = v.ground(e.pos + edge * (.96 - .14 * s) - e.dir * trail, .12)
		var prev := start
		for j in range(1, 9):
			var f := j * .125
			var q := start.bezier_interpolate(bend, crest, end, f)
			var weight := strength * (1. - smoothstep(.41, 1.07, f))
			v.ribbon(prev, q, .13 + .21 * sin(PI * f), CURRENT.lerp(BLUE, f), .78 * weight, 4, u)
			if j <= 3:
				v.ribbon(prev, q, .13 * (1. - f), GILT, (.68 - f) * weight, 0, u)
			prev = q
		# 用脚下的距离定每次掀土的位置。枪停后，最后几粒碎石继续落地。
		for j in range(maxi(0, index - 4), index + 1):
			var seed := j * 2.39 + 1.73 * s
			var offset := sin(seed)
			var along := step_m * (j + .41 + .27 * offset)
			if along > moved:
				continue
			var flight := (moved - along) * 16. / SagaUnit.CHARGE_SPEED + rest
			var grain := cos(seed)
			var f := clampf(flight / (.19 + .044 * grain), .0, 1.)
			if f >= 1.:
				continue
			var foot:Vector3 = e.origin + e.dir * along + edge * (.81 + .13 * grain)
			var ground:Vector3 = v.ground(foot + flank * (.26 + .31 * extent) * f - e.dir * (.23 * f), .05)
			var chip := ground + UP * ((1.19 + .52 * offset) * f * (1. - f))
			v.item("chunk", chip, flank - e.dir * .46 + UP * (1. - 2. * f), .18 + .056 * grain, EARTH.lerp(SAND, .52), a * _fade(f, .72), seed + s * f * 6.8)
			var dust := ground.lerp(foot, .73) + UP * (.09 + .16 * f)
			v.puff(dust, .49 + f, SAND, .48 * a * sin(PI * f), 1, f)

# 台上八钩从地面轮番撑开，前排贴膝、后排至腰。横索绑在钩颈，收紧仍留中间人形。
func _studio_cage(v, e, u:float) -> void:
	var foot:Vector3 = e.pos - DAIS_X * .66 + DAIS_Z * .26 + UP * .076
	if e.phase == "cast":
		var press := smoothstep(.06, 1., u)
		var aim:Vector3 = e.hand.direction_to(foot)
		var tip:Vector3 = e.hand.lerp(foot, .23 + .77 * press)
		v.item("hook", tip - aim * .51, aim, 1.02, GOLD, .62 * _out(u), PI * u)
		v.line(e.hand, tip, .037, GILT, .76 * u, 1.12)
		for i in 4:
			var arm := _radial(e, i * PI * .5 + .4)
			v.ribbon(foot + arm * (.51 + .18 * u), foot + arm * .09, .165, SAND, .66 * u, 1, u)
		v.glow(tip, .14, GILT, u, 1.21)
		return
	if e.phase != "release":
		return
	var snap := _out(u / .16)
	var fold := smoothstep(.03, .34, u)
	var recoil := sin((u - .36) * 25.) * _fade(u, .38) * fold
	var a := _fade(u, .63)
	var butt:Vector3 = foot.lerp(e.hand, .54) + UP * (.24 - .16 * snap)
	v.item("hook", foot.lerp(butt, .5), butt.direction_to(foot), butt.distance_to(foot), GOLD, .62 * _fade(u / .41, .2), PI)
	v.puff(foot, .43 + .37 * snap, SAND, .63 * _fade(u, .16), 1, u)
	for s:float in [-1., 1.]:
		var arc:Vector3 = e.pos + DAIS_X * (.91 * s) + DAIS_Z * .26 + UP * .16
		_bend(v, foot, arc - DAIS_Z * .83 + UP * (.57 - .39 * snap), arc, .18, COAL, a * .74, 3, u, 4)
	var first := Vector3.ZERO
	var prev := Vector3.ZERO
	for i in 8:
		var angle := (i + .5) * PI * .25 + .081 * snap
		var arm := DAIS_X * sin(angle) + DAIS_Z * cos(angle)
		var flank := arm.cross(UP)
		var rear := .5 - .5 * cos(angle)
		var root:Vector3 = e.pos + (DAIS_X * (1.21 * sin(angle)) + DAIS_Z * (.81 * cos(angle))) * (.82 + .18 * snap)
		root += UP * (.18 - .076 * rear)
		var axis := (UP * (.49 + .71 * snap) + arm * (.31 - .37 * snap - .36 * fold + .059 * recoil) + flank * .21).normalized()
		var reach := (.54 + .74 * rear + .074 * sin(i * 2.3)) * (.43 + .57 * snap)
		var tip := root + axis * reach
		var neck := root + axis * (reach * .79)
		_weapon(v, "hook", root.lerp(tip, .5), axis, reach, 1.19, GOLD, .95 * a, PI)
		v.ribbon(root - arm * .44 - flank * .21, root, .22, EARTH, .84 * _fade(u, .19), 4, u)
		v.ribbon(root, neck, .127, COAL, .69 * a, 3, u)
		v.item("chunk", root - arm * (.25 * u) + UP * (1.27 * u * (1. - u)), arm, .093 + .044 * rear, EARTH, _fade(u, .71), u * 9.4 + i)
		v.puff(root, .37 + .18 * u, SAND, .62 * _fade(u, .24), 1, u)
		if i == 0:
			first = neck
		else:
			_bend(v, prev, prev.lerp(neck, .5) - UP * (.34 - .22 * fold), neck, .073, GOLD, .91 * a * fold, 6, u, 2)
		prev = neck
	_bend(v, prev, prev.lerp(first, .5) - UP * (.34 - .22 * fold), first, .073, GOLD, .91 * a * fold, 6, u, 2)

func _cage(v, e, u:float) -> void:
	if e.studio:
		_studio_cage(v, e, u)
		return
	if e.phase not in ["cast", "release"]:return
	var root:Vector3 = v.ground(e.origin + e.dir * .91, .105)
	if e.phase == "cast":
		var press := smoothstep(.06, 1., u)
		var d:Vector3 = (UP + e.dir * (.52 - press * .48)).normalized()
		var point := root + UP * (1.04 * (1. - press))
		v.item("hook", point + d * 1.47, -d, 2.94, GOLD, _out(u), PI * u)
		for i in 4:
			var arm := _radial(e, i * PI * .5 + .4)
			v.ribbon(root + arm * (1.32 + u), root + arm * .14, .33, SAND, .64 * u, 1, u)
		v.glow(point, .32, GILT, u, 1.26)
		return
	var snap := _out(u / .16)
	var lock := smoothstep(.05, .36, u)
	var opening := smoothstep(.66, .964, u)
	var a := _fade(u, .63)
	var fire := .71 * _fade(u, .33)
	var kick := maxf(.0, u - .038)
	var hammer_axis:Vector3 = (-UP - e.dir * (.04 + .066 * snap)).normalized()
	var butt := root - hammer_axis * (1.47 + .29 * sin(18. * kick) * exp(-6.7 * kick))
	v.puff(root, 2.3 + snap, SAND, .62 * _fade(u, .14), 1, u)
	_weapon(v, "hook", butt, hammer_axis, 2.94, 1.53, GOLD, _fade(u, .24), PI)
	for s:float in [-1., 1.]:
		var swirl := _radial(e, s * PI * .5 + .61 * snap)
		_bend(v, root + UP * 2.43, root + swirl * 2.43 + UP * .73, root + swirl.cross(UP) * (1.63 + 1.91 * snap), .86, COAL, fire, 3, u, 4)
	var first := Vector3.ZERO
	var prev := Vector3.ZERO
	var sag := UP * (1.25 - 1.03 * lock + .91 * opening)
	var bind := .93 * a * lock
	var scorch := .89 * _fade(u, .19)
	var haze := .67 * _fade(u, .24)
	for i in 8:
		# 对向钩成对上翻，枪尾钉在泥里。收束时弯钩与枪杆一起绕固定支点摆动。
		var arm := _radial(e, TAU * i * .125 + .073)
		var side := arm.cross(UP)
		var pair := float(i % 4)
		var f := _out(u / (.139 + .022 * pair))
		var stop := maxf(.0, u - .294 - .018 * pair)
		var recoil := .141 * sin(29. * stop) * exp(-6.8 * stop)
		var foot:Vector3 = v.ground(e.origin + arm * (e.r * .705), .127)
		var axis := (UP * (.29 + 1.33 * f - .33 * lock) + arm * (.89 - .94 * f - .78 * lock + recoil + .28 * opening) + side * .19).normalized()
		var length := (4.54 + .54 * sin(i * 2.3)) * (.67 + .33 * f)
		var blade := side.cross(axis).normalized()
		if blade.dot(arm) > .0:blade = -blade
		# 绑索系在枪锋下的铜套（局部 Z=.294），尖端留作钩口。
		var neck := foot + axis * (.794 * length)
		var wide := 1.73 * length
		v.prop("hook", foot + axis * (.5 * length), Basis(blade * wide, axis.cross(blade) * wide, axis * length), GOLD, .9 * a)
		var rip := foot - arm * (1.05 + 1.93 * f) - side * 1.4
		if scorch > .008:
			var start:Vector3 = v.ground(rip, .091)
			v.ribbon(start, foot, 1.61, EARTH, scorch, 4, u)
		v.ribbon(foot, foot + axis * 1.49, .71, COAL, .79 * a, 3, u)
		var dust := clampf((u - .011 * pair) / .89, .0, 1.)
		if dust > .0 and dust < 1.:
			var jump := minf(1., dust / .763)
			var bounce := maxf(.0, (dust - .763) / .237)
			var stone:Vector3 = v.ground(foot - arm * (1.59 * jump + .26 * _out(bounce)), .16)
			stone.y += (5.72 - .27 * pair) * jump * (1. - jump) + .63 * bounce * (1. - bounce)
			v.item("chunk", stone, arm, .47, EARTH, _fade(dust, .79), i + 8.2 * jump + 1.2 * bounce)
		v.puff(foot, 1.64 + .72 * u, SAND, haze, 1, u)
		if i == 0:
			first = neck
		else:
			_bend(v, prev, prev.lerp(neck, .5) - sag, neck, .28, GOLD, bind, 6, u, 2)
		prev = neck
	_bend(v, prev, prev.lerp(first, .5) - sag, first, .28, GOLD, bind, 6, u, 2)

func _hamstring(v, e, u:float) -> void:
	var k := .31 if e.studio else 1.
	if e.phase == "cast":
		var d := _radial(e, -1.56 + .33 * u)
		var foot:Vector3 = e.pos + UP * (.75 - .46 * u)
		v.item("hook", foot + d * (1.51 * k), d, 2.71 * k, GOLD, _out(u), .23)
		v.ribbon(foot + d * (1.63 * k), foot + d * (2.84 * k), .21 * k, GILT, .75 * u, 0, u)
		return
	if e.phase != "release":return
	var swing := smoothstep(.0, .633, u)
	var settle := smoothstep(.65, .92, u)
	var a := _fade(u, .49)
	var span:float = e.r * (.55 + .37 * sin(PI * swing))
	var width := 3.46 * k
	var arc := -1.23 + PI * swing - .094 * settle
	var trail := minf(1.74, PI * swing) * (1. - .63 * settle)
	for s:float in [-1., 1.]:
		var d := _radial(e, arc) * s
		var lift := .12 + k * (.31 + .082 * s - .145 * sin(PI * swing) + .14 * settle)
		var tip:Vector3 = v.ground(e.origin + d * span, lift)
		var heel:Vector3 = v.ground(e.origin + d * (span - width), lift + k * .219)
		var axis := heel.direction_to(tip)
		_weapon(v, "hook", tip - axis * (.5 * width), axis, width, 1.44, GOLD, a, .17 * s)
		var prev := tip
		# 尾迹取扫过的角度，未到的半圈不会提前出现。每两个短段共用一次地面采样。
		for j in 3:
			var t := (j + 1) / 3.
			var edge := d.rotated(UP, trail * t)
			var r := span - .678 * k * t
			var end:Vector3 = v.ground(e.origin + edge * r, lift - .088 * k * t)
			var middle := prev.lerp(end, .5) + edge * (.031 * r * trail * trail / 3.)
			var alpha := a * (.892 - .54 * t)
			v.ribbon(prev, middle, (.542 - .21 * t) * k, GILT, alpha, 0, u)
			v.ribbon(middle, end, (.492 - .217 * t) * k, GOLD, alpha, 0, u)
			v.puff(middle - UP * (lift - .15), (1.26 + .61 * t) * k, SAND, .62 * a * _out(swing / .24), 1, u)
			prev = end
		v.puff(tip - UP * (lift - .148), (.86 + u * 1.41) * k, SAND, .55 * a, 1, u)
		# 每只断环的飞出点和切线锁定在被勾断的一刻，后续沿固定轨迹运动。
		for i in 3:
			var cut := .093 + .111 * i + .023 * s
			var f := (u - cut) / (.55 + .047 * i)
			if f <= .0 or f >= 1.:continue
			var struck := smoothstep(.0, .633, cut)
			var radial := _radial(e, -1.23 + PI * struck) * s
			var tangent := radial.cross(UP)
			var launch:Vector3 = e.origin + radial * (e.r * (.55 + .37 * sin(PI * struck)) - .61 * k)
			var land := minf(1., f / .748)
			var skip := maxf(.0, (f - .748) / .252)
			var offset := (tangent * (1.59 + .37 * i) + radial * .51) * k
			var pos:Vector3 = v.ground(launch + offset * (.88 * land + .12 * _out(skip)), .124 * k)
			pos.y += k * ((1. - land) * (.36 + land * (2.61 + .71 * i)) + .44 * skip * (1. - skip))
			v.item("link", pos, tangent, .39 * k, STEEL, _fade(f, .81), 6.28 * land + .56 * _out(skip) + i)

# 呼延灼。局部 Z=-.354 是鞭把正中，Z=.5 是锋尖。握点至尖端始终等长。
func _thunderclubs(v, e, u:float) -> void:
	var studio:bool = e.studio
	var across:Vector3 = DAIS_X if studio else e.side
	var ahead:Vector3 = DAIS_Z if studio else e.dir
	var k := .279 if studio else 1.
	var plane:Vector3 = DAIS_X if studio else _radial(e, .87)
	var center:Vector3 = e.pos.lerp(e.target, .58) if studio else e.target
	if e.phase == "cast":
		var lift := smoothstep(.0, .56, u)
		var alpha := _out(u)
		var len_m := .92 if studio else 1.51
		for s:float in [-1., 1.]:
			var grip:Vector3 = e.hand if s > .0 else e.left
			var dive := smoothstep(.59 + .049 * (1. - s), 1. + .036 * (1. - s), u)
			var axis := (UP * (.39 + .97 * lift - 2.16 * dive) + across * (s * (.83 - .53 * lift - .69 * dive)) + ahead * (.26 - .52 * lift + 1.12 * dive)).normalized()
			var head := grip + axis * (.854 * len_m)
			v.item("whip", grip + axis * (.354 * len_m), axis, len_m, STEEL, alpha * (.49 if studio else 1.))
			v.ribbon(head - axis * (.44 * len_m), head, .093 if studio else .24, CURRENT, .88 * u, 5, u)
			v.puff(head, .24 if studio else .64, SILVER, .48 * u, 4, u)
		return
	if e.phase != "release":return
	var a := _fade(u, .47)
	var length := 3.56 * k
	var reach := .854 * length
	for s:float in [-1., 1.]:
		# 首鞭在结算拍触地，次鞭晚约 55 毫秒。鞭尖绕各自的握处反弹，击点不漂移。
		var lag := .0 if s > .0 else .064
		var t := maxf(.0, u - lag)
		var descent := 1. - smoothstep(-.089, .0, u - lag)
		var rebound := sin(PI * minf(1., t / .447)) * exp(-3.03 * t)
		var withdraw := smoothstep(.34, .846, t)
		var foot:Vector3 = v.ground(center + plane * (.68 * k * s) - ahead * (.086 * k * s), .129 if studio else .089)
		var side := (plane * s + ahead * .19).normalized()
		var at_hit := side * cos(.9175) - UP * sin(.9175)
		var grip := foot - at_hit * reach
		var tilt := .9175 - .774 * descent - .64 * rebound - .416 * withdraw
		var axis := side * cos(tilt) - UP * sin(tilt)
		var edge := grip + axis * reach
		_weapon(v, "whip", grip + axis * (.354 * length), axis, length, 1.03 if studio else 1.48, STEEL, .96 * a, s * .4)
		var flash := _fade(t / .47, .147)
		var spine := edge - axis * (.716 * length)
		v.ribbon(spine, edge, .49 * k, CURRENT, .84 * flash, 5, t)
		v.line(spine, edge, .073 * k, SILVER, .81 * flash, 1.32)
		if u < lag:continue
		var pulse := _out(t / .437)
		var dust := _fade(t, .274)
		v.puff(foot + UP * (t * k), (1.42 + 1.64 * t) * k, EARTH, .84 * dust, 1, t)
		for i in 3:
			var fork:Vector3
			if studio:
				fork = across * (s * (.27 + .117 * i)) + ahead * (.16 - .29 * i)
			else:
				fork = _radial(e, s * (.57 + i * .93)) * e.r * (.81 + .053 * sin(4.7 * i))
			# 分叉从同一击点向外推进。末端烟尘等雷枝抵达后才升起。
			var end:Vector3 = v.ground(foot + fork * (.094 + .906 * pulse), .16 * k)
			var kink := foot.lerp(end, .476) + side.cross(UP) * ((.39 if i % 2 else -.51) * k * s * pulse)
			var start := foot.lerp(kink, smoothstep(.26, .67, t))
			var remain := kink.lerp(end, smoothstep(.52, .93, t))
			var heat := a * (.91 + .09 * cos(33. * t + i))
			v.ribbon(start, kink, (.62 - t * .33) * k, CURRENT, .85 * heat, 5, t)
			v.ribbon(remain, end, .328 * k, STEEL if i == 1 else BLUE, .78 * heat, 5, t)
			if studio:
				v.glow(end, .085, SILVER, .67 * heat, 1.04)
			else:
				v.puff(end, 1.22 + t * 1.1, SAND, .7 * a * smoothstep(.13 + .021 * i, .313, t), 1, t)
		if t > .0 and t < .41:
			v.burst(foot, (across * s + UP).normalized(), 1.51 * k, GILT, t / .41, 3, 0)
	var f := (u - .08) / .92
	if f <= .0:return
	# 被缴械的剑先绕重心翻出，落地后短跳一次，终态剑尖不穿地。
	var flight := minf(1., f / .763)
	var skid := maxf(.0, (f - .763) / .237)
	var hop := 4. * skid * (1. - skid)
	var drift := -across * .52 - ahead * .33 if studio else ahead * 2.21 + across * 1.03
	var place:Vector3 = v.ground(center + drift * (.89 * flight + .11 * _out(skid)), .117 * k)
	var spin := TAU * 1.5 * flight + .279 * hop
	var axis := across * cos(spin) + UP * sin(spin)
	var hilt := place + UP * k * ((1. - flight) * (.79 + 8.53 * flight) + .41 * hop + .83 * absf(axis.y))
	v.item("jian", hilt, axis, 1.69 * k, STEEL, _fade(u, .791), 4.7 * flight + .23 * hop)
	v.line(hilt, hilt + axis * (.8 * k), .056 * k, SILVER, .72 * _fade(u), 1.1)

func _whiplash(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var practice:bool = e.trigger == "learn"
	var a := sin(PI * u) if practice else _fade(u, .32)
	var follow := _out(u / .65)
	var snap := sin(18.3 * u) * _fade(u / .57, .0)
	var d := _radial(e, -1.68 + 2.91 * follow if practice else .39 * follow - .13 * snap)
	var grip:Vector3 = e.hand
	var hit:Vector3 = e.target + UP * e.aim_height
	var axis := (d + UP * (.17 - .29 * follow)).normalized()
	if not practice and grip.distance_squared_to(hit) > .01:
		axis = (grip.direction_to(hit) + d.cross(UP) * (.38 * follow) + UP * (.18 * snap)).normalized()
	var length := 1.34
	# 刚鞭不伸长，短击时握点沿鞭柄下移，交锋首帧让鞭梢压在甲面。
	var reach := .854 * length
	if not practice:
		reach = lerpf(clampf(grip.distance_to(hit) - .23, .69, 1.26), reach, follow)
	var center := grip + axis * (reach - .5 * length)
	var tip := center + axis * (.5 * length)
	_weapon(v, "whip", center, axis, length, 1.72, BRONZE, .94 * a, .31)
	var sweep := d.cross(UP) * (.62 + .33 * follow)
	v.ribbon(tip, tip - sweep + UP * (.19 * snap), .22, GOLD, .69 * a, 0, u)
	# 每隔三节的铜箍相继擦亮。鞭身保持刚性，只有掠过的刃风沿切线张开。
	for j in 3:
		var joint := center + axis * ((-.214 + .074 * (2 + 3 * j)) * length)
		var flare := 1. - smoothstep(.0, .31, absf(u - .081 * j))
		var trail := joint - sweep * (.29 + .22 * j) + UP * (.083 * j + .14 * snap)
		v.line(joint, trail, .051 + .036 * flare, IVORY, .77 * a, 1.18)
	if practice:
		return
	for s:float in [-1.0, 1.0]:
		var t := (u - (.139 if s < .0 else .0)) / .861
		if t < .0 or t >= 1.:
			continue
		var strike:Vector3 = e.side * s + e.dir * .27 - UP * (.26 * s)
		v.ribbon(hit + strike * (.58 * t), hit + strike * (.51 + .89 * _out(t)), .18, GILT, _fade(t, .13) * .8, 0, t)

# 两对连环盾前低后高，后盾护肋，前盾遮膝。铜链从侧面下垂，留出交鞭的空当。
func _studio_barding(v, e, u:float) -> void:
	if e.phase == "cast":
		var palm:Vector3 = e.hand.lerp(e.left, .5) - UP * .19
		var width := lerpf(.47, .24, u)
		for i in 6:
			var f := float(i) / 5.
			var link := palm + DAIS_X * ((2. * f - 1.) * width) - UP * (.15 * sin(PI * f))
			v.item("link", link, DAIS_X, .194, STEEL, _out(u), PI * .5 * i + .26)
		v.ribbon(e.left, e.hand, .066, CELADON, .74 * u, 0, u)
		return
	if e.phase != "release":
		return
	var a := _fade(u, .53)
	var fan := _out(u / .62)
	var rise := smoothstep(.02, .31, u)
	for s:float in [-1., 1.]:
		var flank := DAIS_X * s
		var inner := Vector3.ZERO
		for j in 2:
			var rear := float(j)
			var place:Vector3 = e.pos + flank * (.55 + .24 * fan + .204 * rear) + DAIS_Z * (.48 - .94 * rear)
			var center := place + UP * (.33 + rise * (.24 + rear * .48))
			var outward := (DAIS_Z * (.84 - .31 * rear) + flank * (.27 + .28 * rear)).normalized()
			var normal := (outward * rise + UP * (1.29 - rise)).normalized()
			var across := UP.cross(outward)
			var along := across.cross(normal)
			var span := .568 + .121 * rear
			v.prop("shield", center, Basis(across, normal, along).scaled(Vector3.ONE * span), JADE, .92 * a)
			for k:float in [-1., 1.]:
				var wing := center + across * (.54 * k * span) - normal * (.14 * span)
				_plate(v, "scale", wing, normal, along, span * .59, STEEL, .87 * a)
				v.item("link", wing.lerp(center, .17), across, .135, GILT, a, .54 + rise)
				v.line(wing - along * .14, wing + along * .14, .023, CELADON, .65 * a, 1.07)
			var hinge := center - normal * .092 + along * (.21 - .42 * rear)
			if j == 0:
				inner = hinge
			else:
				_chain(v, inner, hinge, flank * (.12 * fan) - UP * (.18 - .09 * rise), BRONZE, a, .19, 7)
			v.puff(place + UP * .11, .39 + .17 * u, JADE, .4 * a, 4, u)
		var clasp:Vector3 = e.pos + DAIS_Z * .68 + UP * (.28 + .052 * rise)
		var corner:Vector3 = e.pos + flank * (.31 + .25 * fan) + DAIS_Z * .5 + UP * (.29 + .25 * rise)
		_bend(v, corner, corner.lerp(clasp, .53) - UP * .14, clasp, .076, JADE, .92 * a, 6, u, 3)
		v.item("link", clasp + flank * .066, flank, .183, GOLD, a, s * .73)

func _barding(v, e, u:float) -> void:
	if e.studio:
		_studio_barding(v, e, u)
		return
	if e.phase == "cast":
		# 以左右手为受力点，六只链环沿真实弧长排布、交替立卧。
		var hand:Vector3 = e.hand
		var left:Vector3 = e.left
		var slack:Vector3 = e.dir * (.16 + .21 * u) - UP * (.42 - .36 * u)
		_chain(v, left, hand, slack, STEEL, _out(u), .305, 6)
		v.ribbon(left, hand, .12, CELADON, u, 0, u)
		return
	if e.phase != "release":return
	var a := _fade(u, .53)
	var fan := _out(u / .62)
	var radius:float = 2.19 + minf(2.88, .41 * e.r) * fan
	var settle := smoothstep(.63, .96, u)
	var chain := .89 * a
	var first := Vector3.ZERO
	var prev := Vector3.ZERO
	var sag := UP * (.29 - .18 * fan + .13 * settle)
	var wave := sin(19. * u) * exp(-3.62 * u)
	for i in 4:
		var d := _radial(e, .76 + i * PI * .5)
		var across := d.cross(UP)
		var foot:Vector3 = v.ground(e.origin + d * radius, .081)
		var lag := .036 * float(i % 2)
		var rise := smoothstep(.006 + lag, .312 + lag, u)
		var stop := maxf(.0, u - .312 - lag)
		var lean := 1.32 * rise + .173 * sin(27. * stop) * exp(-7.7 * stop) - .29 * settle
		var normal := d * sin(lean) + UP * cos(lean)
		var upright := across.cross(normal)
		# 铜盾局部 +Y 为面，+Z 为上。绕接地的下缘抬起，活页、翼片和锁扣一起翻转。
		var node := foot + upright * 1.02 + normal * .28
		v.prop("shield", node, Basis(across, normal, upright).scaled(Vector3.ONE * 2.04), JADE, a * .84)
		var open := smoothstep(.087 + lag, .42 + lag, u)
		var flare := .66 - .38 * open + .096 * wave
		var joint := node - normal * .12
		var hinge := joint - across * .976
		if i == 0:
			first = hinge
		else:
			_bend(v, prev, prev.lerp(hinge, .5) - sag, hinge, .22, BRONZE, chain, 6, u, 2)
		prev = joint + across * .976
		for s:float in [-1., 1.]:
			var bearing := normal.rotated(upright, flare * s)
			var wing := joint + across * s * (.942 + .341 * open) - normal * (.032 + .043 * open) + UP * (.276 * (1. - rise))
			# 铜鳞尖端随盾面朝下，锁扣留在真正的接缝上。
			_plate(v, "scale", wing, bearing, -upright, 1.57, STEEL, .82 * a)
			v.item("link", joint + across * (.976 * s), across, .54, GILT, .92 * a, .63 + lean)
			v.line(wing - upright * .61, wing + upright * .71, .056, CELADON, .74 * a * (1. - .4 * open), 1.1)
		v.puff(foot, 1.03 + u * .72, JADE, .36 * a, 4, u)
	_bend(v, prev, prev.lerp(first, .5) - sag, first, .22, BRONZE, chain, 6, u, 2)

# ThunderLord 自带两柄九节钢鞭。只画两手外侧的焰脊，吸血发生时由专属回流贴着真鞭走。
func _ascend(v, e, u:float) -> void:
	var lifting:bool = e.phase == "cast"
	if not lifting and e.phase != "release":
		return
	var crown:Vector3 = e.hand.lerp(e.left, .5) - e.dir * .21
	crown.y = maxf(e.hand.y, e.left.y) + .99
	var open := .0 if lifting else smoothstep(.01, .31, u)
	var a := _out(u / .4) if lifting else _fade(u, .71)
	if not lifting and u < .32:
		v.burst(crown, UP, .98, GOLD, u / .32, 5, 0)
		v.glow(crown, .45 * (1.0 - u / .32), IVORY, .86, 1.32)
	# 侧向以实际两手分布为准，施法中转身或再接普攻都不让火尾交叉穿过脸。
	var across:Vector3 = (e.hand - e.left).slide(UP)
	var side:Vector3 = across.normalized() if across.length_squared() > .025 else e.side
	for s:float in [-1.0, 1.0]:
		var grip:Vector3 = e.hand if s > .0 else e.left
		var wing := side * s
		var delay := .0 if s > .0 else .052
		# 收势的火尾压进金节，余热停在腕扣，和起手高举的火翼分开。
		if not lifting and not e.studio and u > .46 + delay:
			var cool := clampf((u - .46 - delay) / (.54 - delay), .0, 1.)
			var band := grip + wing * (.23 - .16 * _out(cool))
			v.item("link", band, wing, .31, BRONZE, sin(PI * cool), 1.18 * cool)
			v.line(band - UP * .13, band + UP * .13, .067, COAL, sin(PI * cool), 1.23)
		var flow := smoothstep(delay, 1.0, u) if lifting else 1.0 - smoothstep(.24 + delay, .91 + .55 * delay, u)
		var spread := open if s > .0 else smoothstep(.01 + delay, .31 + delay, u)
		var rebound := .0 if lifting else sin(17.1 * (u - delay)) * spread * _fade(u / .82, .24)
		var head:Vector3 = crown + (wing * (1.76 + .23 * rebound) - e.dir * .56 - UP * (.51 + s * .16 - .28 * rebound)) * spread
		var elbow:Vector3 = grip + wing * (.72 + spread * .39) - e.dir * .28 + UP * (.89 + .51 * spread)
		var reach := flow if lifting else .13 + .87 * sqrt(flow)
		var prev := grip
		for i in range(1, 7):
			var t := reach * i / 6.0
			var p := _quad(grip, elbow, head, t)
			var hot := 1.0 - smoothstep(.02, .31, absf(t - flow))
			# 暗红焰底保持连续，明亮的金色火节间留一线暗缝，回流时逐节亮起。
			v.ribbon(prev, p, .089 + .24 * t + .061 * hot, CRIMSON.lerp(COAL, .54 * hot), a * (.41 + .31 * t), 3, flow)
			v.line(prev.lerp(p, .12), p, .031 + .052 * hot, COAL if i % 2 else GOLD, a * (.32 + .59 * hot), 1.19)
			if hot > .1:
				v.glow(p, .115 + .097 * hot, GILT, a * hot * .73, 1.34)
			prev = p
		if lifting or spread <= .0:
			continue
		# 向外舒展的火尾在马侧回钩，末段自下而上离地，收束到握鞭处。
		var foot:Vector3 = v.ground(e.pos + wing * 1.31 - e.dir * .84, .44)
		var arc:Vector3 = foot + wing * (.97 + .21 * rebound) - e.dir * .39 + UP * (1.32 + .24 * spread)
		var end := _quad(grip, elbow, head, reach * (5.0 / 6.0))
		var sweep := 1.0 - smoothstep(.56 + delay, .91 + delay, u)
		_bend(v, foot.lerp(end, 1.0 - sweep), arc.lerp(end, 1.0 - sweep), end, .45, SILK, .6 * spread * a * sweep, 3, u, 5)
		for j in 3:
			var f := (u - delay - .095 - j * .076) / .54
			if f <= .0 or f >= 1.0:
				continue
			var launch:Vector3 = wing * (.67 + j * .22) - e.dir * (.48 + .1 * j)
			var ash := head + launch * f + UP * f * (1.36 - 3.1 * f)
			var tangent := launch + UP * (1.36 - 6.2 * f)
			v.line(ash, ash - tangent * .084, .041, GILT, sin(PI * f) * a, 1.28)

func _sweep(v, e, u:float) -> void:
	if e.phase not in ["cast", "release"]:return
	var winding:bool = e.phase == "cast"
	var a := _out(u) if winding else _fade(u, .47)
	var k := .42 if e.studio else 1.
	var count := 7
	var length := 1.66 * k
	var turn := smoothstep(.0, 1., u) if winding else 1.
	var gather := .0 if winding else smoothstep(.517, .931, u)
	for s:float in [-1., 1.]:
		var grip:Vector3 = e.hand if s > .0 else e.left
		var delay := .047 * (s + 1.)
		var swing := .0 if winding else smoothstep(delay, .514 + delay, u)
		var angle := s * (1.3 + .76 * turn - 3.07 * swing + .38 * gather)
		var d := _radial(e, angle)
		var dive := sin(PI * swing)
		var axis := (d + UP * (.17 * s - .396 * dive + .18 * gather)).normalized()
		var tip := grip + axis * (.854 * length)
		_weapon(v, "whip", grip + axis * (.354 * length), axis, length, 1.55, BRONZE, a, s * .51)
		if winding:
			v.ribbon(grip, tip, .17 * k, GOLD, u, 0, u)
			continue
		# 实体鞭始终由手握住，越过鞭尖才出现有宽度的铜色鞭风。
		var reach:float = e.r * (.37 + .539 * dive + .137 * swing)
		var height := (.94 + .34 * s + .16 * dive - .15 * gather) * k
		var front:Vector3 = v.ground(e.origin + d * reach, height)
		v.ribbon(tip, front, .28 * k, BRONZE, .83 * a, 6, u)
		var prev := front
		var lag := minf(1.61, 3.07 * swing) * (1. - .64 * gather)
		for i in range(1, count + 1):
			var f := float(i) / count
			var behind := d.rotated(UP, -s * lag * f)
			var at:Vector3 = e.origin + behind * (reach - f * f * .69 * k)
			var next := at
			var dust := i % 2 == 1
			if dust:
				at = v.ground(at, .119)
				next.y = at.y - .119 + height
			else:next.y = prev.y
			next.y -= .135 * f * s * k
			v.ribbon(prev, next, (.83 - .48 * f) * (1. + s * .17) * k, BRONZE, a * (.91 - .48 * f), 6, u)
			if i <= 3:
				v.line(next + UP * .11 * k, prev + UP * .11 * k, .079 * k, GILT, a * (1. - f), 1.34)
			if dust:v.puff(at, (.83 + u + .54 * f) * k, SAND, a * (.52 - .19 * s) * _out(swing / .27), 1, u)
			prev = next

# 平放的齿盘、立起的甲片及铁环都以正 Y 为面法线。
func _plate(v, key:String, p:Vector3, normal:Vector3, spine:Vector3, size:float, tint:Color, a:float) -> void:
	var n := normal.normalized()
	var x := n.cross(spine).normalized()
	if x.length_squared() < .1:
		x = n.cross(Vector3.RIGHT if absf(n.x) < .9 else Vector3.FORWARD).normalized()
	v.prop(key, p, Basis(x * size, n * size, x.cross(n) * size), tint, a)

# 近端看得清交替的环孔，远端限制环数，保留受力时整条链的形变。
func _chain(v, hand:Vector3, head:Vector3, bow:Vector3, tint:Color, a:float, thick:float, limit:int = 17) -> void:
	var dist := hand.distance_to(head)
	if dist < .06 or a < .01:
		return
	var count := clampi(ceili(dist / (thick * .74)), 2, limit)
	var prev := hand
	for i in range(1, count + 1):
		var f := float(i) / count
		var p := hand.lerp(head, f) + bow * sin(PI * f)
		var axis := prev.direction_to(p)
		if axis.is_zero_approx():
			continue
		var side := (Vector3.RIGHT if absf(axis.y) > .95 else UP).cross(axis).normalized()
		side = side.rotated(axis, (.5 * PI if i % 2 else .0) + .23)
		var span := prev.distance_to(p) * 1.29
		var cross_size := minf(thick, span * 1.18)
		var basis := Basis(side * cross_size, axis.cross(side) * cross_size, axis * span)
		v.prop("link", prev.lerp(p, .5), basis, tint, a)
		prev = p

# 汤隆。棘轮在手中出链，钩头始终以真实弹体为准，拖回时才把链条拉直。
func _ratchet(v, e, u:float) -> void:
	var size := .52 if e.studio else 1.
	match e.phase:
		"cast":
			var d:Vector3 = (e.dir + UP * (.76 - .68 * u)).normalized()
			var roll := .34 + u * .30
			var center:Vector3 = e.hand + d * (.61 * size)
			var ring := Gaff.eye_at(center, d, 1.51 * size, 3.46 * size, roll)
			_plate(v, "gear", e.left, e.side, UP.rotated(e.side, -u * 4.1), .57 * size, BRONZE, _out(u))
			Gaff.head(v, center, d, 1.51 * size, 3.46 * size, STEEL, _out(u), roll, 1. - u)
			Gaff.chain(v, e.left, ring, -UP * (.18 * size), size, roll, STEEL, _out(u), 8)
		"release":
			_plate(v, "gear", e.left, e.side, UP.rotated(e.side, -4.1 - u * 10.1), .57 * size, BRONZE, _fade(u))
			v.ribbon(e.left, e.hand + e.dir * (1.09 * size), .22 * size, STEEL, .74 * _fade(u), 4, u)
			v.burst(e.hand, -e.dir, .86 * size, GOLD, u, 4, 0)
		"flight", "recover":
			var taut:bool = e.trigger == "hook_drag"
			var empty:bool = e.phase == "recover"
			var a := _fade(u, .74) if empty else 1.
			var since := Gaff.held_for(e)
			var bite := smoothstep(.0, .066, since) if taut else .0
			var spin := lerpf(.64 + float(e.age) * 2.31, 1.28, bite)
			if empty:
				spin = 1.39 - u * 1.91
			var axis:Vector3 = (e.dir - UP * (.03 + .13 * bite)).normalized()
			var center:Vector3 = e.pos - axis * (.23 * size)
			var ring := Gaff.eye_at(center, axis, 1.51 * size, 3.46 * size, spin)
			var hand:Vector3 = e.hand if e.hook_connected else ring - axis * (.38 * size)
			var sag := minf(.29 * size, hand.distance_to(ring) * .047) * (1. - .87 * bite)
			var bend:Vector3 = e.side * (sag * sin(e.age * 19.)) - UP * sag
			Gaff.chain(v, hand, ring, bend, size, spin, STEEL, a)
			Gaff.head(v, center, axis, 1.51 * size, 3.46 * size, STEEL, a, spin, bite)
			if e.hook_connected:
				var wheel:float = hand.distance_to(ring) * 2.73 / size
				_plate(v, "gear", hand, e.side + UP * .44, UP.rotated(e.side, wheel), .62 * size, BRONZE, .94 * a)
			if taut:
				var t := fposmod(since * 7.4, 1.)
				var grind := center + (axis * .21 - Gaff.flank(axis, spin) * .27) * size
				v.line(grind, grind + (axis * (.25 + .71 * t) + UP * (.15 - .31 * t)) * size, .047 * size, GILT, 1.0 - t, 1.35)
				v.glow(grind, .22 * size, GOLD, 1.0 - t, 1.26)
				if since < .14:
					v.burst(grind, -axis, .64 * size, IVORY, since / .14, 4, 0)
		"impact":
			if not e.studio:
				var axis:Vector3 = (e.dir + UP * (.44 * u)).normalized()
				var release:Vector3 = e.pos - axis * (.23 + .53 * _out(u))
				Gaff.head(v, release, axis, 1.51, 3.46, STEEL, _fade(u), 1.28 - u * 1.42, 1. - _out(u * 2.1))
				v.ribbon(e.pos, release, .18, IVORY, _fade(u), 0, u)
			v.burst(e.pos, (-e.dir + UP * .31).normalized(), 1.22 * size, GOLD, u, 6, 0)

func _studio_anchor(v, e, u:float) -> void:
	var tip:Vector3 = e.pos + UP * .097 + e.dir * .86 + e.side * .18
	if e.phase == "cast":
		var axis:Vector3 = (e.dir + UP * (1.22 - 2.34 * u)).normalized()
		var eye:Vector3 = e.hand.lerp(tip - axis * .78, u * u) + UP * (1.07 * u * (1. - u))
		_drag_hook(v, eye, axis, .82, 1.19, .73, _out(u))
		_chain(v, e.hand, eye, -UP * (.061 + .13 * u), STEEL, .86, .14, 13)
		return
	if e.phase != "release":
		return
	var a := _fade(u, .57)
	var snap := _out(u / .31)
	var axis:Vector3 = (e.dir * (.89 - snap * .44) - UP * (1. - .14 * sin(PI * u))).normalized()
	var eye := tip - axis * .788
	_drag_hook(v, eye, axis, .82, 1.19, .73, a)
	var start:Vector3 = (e.pos.lerp(e.origin, .76) + UP * .78).lerp(eye, smoothstep(.09, .71, u))
	_chain(v, start, eye, UP * (sin(u * 24.) * .084 * (1. - u)), STEEL, a, .155, 15)
	v.line(start, eye, .024, IVORY, _fade(u, .26), 1.17)
	v.puff(tip, .21 + .39 * snap, SAND, a * .62, 1, u)
	for s:float in [-1., 1.]:
		var heel:Vector3 = e.pos.lerp(e.origin, .79) + e.side * s * .19 + UP * .12
		for i in 3:
			var foot:Vector3 = heel.lerp(e.target + e.side * s * .19 + UP * .09, (i + 1.) / 3.)
			var mid := heel.lerp(foot, clampf(u * 1.51 - .13 * i, .0, 1.))
			v.ribbon(mid, foot, .14 + .13 * u, EARTH, .73 * a, 1, u)
			v.puff(mid + UP * (.07 + u * .091), .37 + u * .24, SAND, .59 * a, 1, u)
			v.line(foot, foot + e.side * s * (.071 + u * .22) + UP * (.67 * u * (1. - u)), .023, GOLD, .79 * _fade(u, .13), 1.17)
			heel = foot

func _anchor(v, e, u:float) -> void:
	if e.studio:
		_studio_anchor(v, e, u)
		return
	if e.phase == "cast":
		var aim:Vector3 = e.hand.lerp(e.target + UP * .25 + e.side * .64 + e.dir * .76, u * u * .91)
		var tilt:Vector3 = (e.dir + UP * (1.22 - 2.34 * u)).normalized()
		aim += UP * (3.1 * u * (1.0 - u))
		v.item("hook", aim + tilt * .33, tilt, 1.74, BRONZE, _out(u), .73)
		_chain(v, e.hand, aim, -UP * (.14 + .36 * u), STEEL, .86, .34, 13)
		return
	if e.phase != "release":
		return
	var a := _fade(u, .57)
	var snap := _out(u / .31)
	var tip:Vector3 = v.ground(e.target + e.dir * .92 + e.side * .64, .09)
	var axis:Vector3 = (e.dir * (.84 - snap * .37) - UP * (1.0 - .14 * sin(PI * u))).normalized()
	var anchor := tip - axis * 1.5
	_weapon(v, "hook", tip - axis * .84, axis, 1.68, 1.91, BRONZE, a, .73)
	v.puff(tip, .59 + 1.45 * snap, SAND, a * .63, 1, u)
	v.burst(tip, -e.dir, 1.31, BRONZE, u * 1.53, 3, 1)
	# 没有可见起跳点时只留落钩。原地闪现不向后虚构链条或脚印。
	if e.origin.distance_squared_to(e.target) < .002:
		return
	var start:Vector3 = (e.origin + UP * .96).lerp(anchor, smoothstep(.09, .71, u))
	_chain(v, start, anchor, UP * (sin(u * 24.0) * .24 * (1.0 - u)), STEEL, a, .53, 15)
	v.line(start, anchor, .068, IVORY, _fade(u, .26), 1.32)
	for s:float in [-1.0, 1.0]:
		var heel:Vector3 = e.origin + e.side * s * .37 + UP * .12
		for i in 3:
			var t := (i + 1.0) / 3.0
			var foot:Vector3 = v.ground(e.origin.lerp(e.target, t) + e.side * s * .31, .09)
			var mid := heel.lerp(foot, clampf(u * 1.51 - .13 * i, .0, 1.0))
			v.ribbon(mid, foot, .47 + .47 * u, EARTH, .74 * a, 1, u)
			v.puff(mid + UP * (.15 + u * .36), 1.15 + u, SAND, .72 * a, 1, u)
			v.line(foot, foot + e.side * s * (.18 + u * .66) + UP * (1.73 * u * (1.0 - u)), .052, GOLD, .82 * _fade(u, .13), 1.26)
			heel = foot

func _rivets(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	# 回血只让已有铆钉逐排冷却，不重复打出整套甲片和火星。
	if e.trigger == "regen":
		for i in 3:
			var t := (u - i * .13) / .74
			if t < .0 or t >= 1.:continue
			var a := sin(PI * t)
			var p:Vector3 = e.pos + e.dir * .41 + UP * (.91 + .2 * i)
			for s:float in [-1., 1.]:
				var pin:Vector3 = p + e.side * s * .2
				_plate(v, "coin", pin, e.dir, UP, .13, BRONZE, a)
				v.glow(pin, .21, COAL.lerp(GILT, t), .79 * a)
			v.line(p - e.side * .2, p + e.side * .2, .044, GILT, .77 * a)
		return
	for i in 3:
		var f := clampf((u - i * .1) / .8, .0, 1.0)
		if f <= .0 or f >= 1.0:
			continue
		var fit := _out(f / .38)
		var spring := sin(23.4 * f) * exp(-5.3 * f)
		var p:Vector3 = e.pos + e.dir * (1.19 - .58 * fit + .13 * spring) + UP * (.86 + .24 * i)
		var a := _fade(f, .57) * _out(f / .29)
		_plate(v, "scale", p, e.dir + UP * (.42 - .23 * fit), UP, .92 - .052 * i, STEEL, .96 * a)
		for s:float in [-1.0, 1.0]:
			var pin:Vector3 = p + e.side * s * .201 + e.dir * (.095 + .21 * (1.0 - fit))
			_plate(v, "coin", pin, e.dir, UP, .169, BRONZE, a)
			v.glow(pin, .24, COAL, .83 * a * _fade(f, .21), 1.28)
			var spark:Vector3 = pin + e.side * s * f + UP * (f * (1.51 - 1.88 * f))
			v.line(spark, pin.lerp(spark, .51), .051, GOLD, a * _fade(f, .23), 1.14)

# 用一层薄钢轮承力，四根铜辐之间透空。轴穿过毂孔，两道铜箍卡在轴肩。
# 刃片根部压进每个齿座，铆钉随盘转动。斜锋朝旋向挑出，三处刃尖曳着短火星。
func _saw_wheel(v, p:Vector3, shaft:Vector3, spoke:Vector3, s:float, radius:float,
		a:float, hot:float, phase:float) -> void:
	var x := shaft.cross(spoke)
	var z := spoke
	var frame := Basis(x * 1.58, shaft * .79, z * 1.58)
	v.prop("gear", p, frame.scaled(Vector3.ONE * radius), INK, a)
	var axle := Basis(x * 5.81, -z * 5.81, shaft * .261)
	v.prop("club", p, axle.scaled(Vector3.ONE * radius), BRONZE, a)
	var cap := Basis(x * .247, shaft * .33, z * .247)
	v.prop("shield", p + shaft * (.113 * radius), cap.scaled(Vector3.ONE * radius), INK, a)
	for j in 12:
		var out := z.rotated(shaft, TAU * j / 12.0)
		var cut := out.rotated(shaft, -.61 * s)
		var seat := p + (out * .77 + shaft * .027) * radius
		var blade := Basis(shaft.cross(cut) * .506, shaft * .36, cut * .535)
		v.prop("scale", seat, blade.scaled(Vector3.ONE * radius), STEEL, a)
		if j % 4 == 0:
			var tip := seat + cut * (.267 * radius)
			var rear := p + (tip - p).rotated(shaft, .44 * s)
			v.ribbon(rear, tip, radius * (.12 + .08 * hot), COAL, a * (.66 + .27 * hot), 3, phase)
			v.line(tip, tip - cut * (.235 * radius), .039 * radius, GILT, a * (.57 + .36 * hot), 1.24)

func _buzzsaw(v, e, u:float) -> void:
	var winding:bool = e.phase == "cast"
	if not winding and e.phase != "release":
		return
	var age:float = .0 if winding else e.age
	var spin := (u * u - 1.0) * 1.5 * PI if winding else 16.6 * age + 1.1 * sin(4.0 * age)
	var a := _out(u / .61) if winding else _fade(u, .954)
	var open := _out(age / .39) * _fade(u, .927)
	var bite := fposmod(age / maxf(.11, float(e.fx.get("tick", .5))), 1.0)
	var scrape := (1.0 - smoothstep(.0, .41, bite) + smoothstep(.82, 1.0, bite)) * smoothstep(.07, .2, age)
	# 人物志及实战沿用同一套装配和转速。公转半径缩小时同步缩小刃盘和抛屑。
	var folded := clampf(e.r * .194, .35, .62)
	var radius := lerpf(folded, clampf(.19 + e.r * .12, .38, 1.32), open)
	var rim := minf(e.r * .708, e.r - radius - .038)
	for s:float in [-1.0, 1.0]:
		var angle := age * 3.73 + s * (PI * .5 + .16 * sin(age * 4.9))
		var d := _radial(e, angle)
		var tangent := d.cross(UP)
		var drift := minf(e.r * .094, maxf(.0, e.r - radius - rim - .038)) * s * sin(5.4 * age)
		var span := .83 + .25 * _out(u) if winding else lerpf(1.08, rim + drift, open)
		var lift := lerpf(.76 + .06 * s, .72 + .15 * s * sin(age * 6.18) - .126 * scrape, open)
		var p:Vector3 = v.ground(e.pos + d * span, lift)
		var shaft := (UP + d * (.17 * sin(age * 6.4) + .09 * s) + tangent * (.16 * s + .112 * scrape)).normalized()
		var spoke := d.slide(shaft).normalized().rotated(shaft, -s * spin)
		_saw_wheel(v, p, shaft, spoke, s, radius, a, .68 * sin(PI * u) if winding else scrape, u if winding else bite)
		if winding:
			continue
		var tooth := p + tangent.slide(shaft).normalized() * radius
		var rear := p
		for j in range(1, 4):
			var behind:Vector3 = v.ground(e.pos + d.rotated(UP, .23 * j) * span, lift * (1.0 - .26 * j))
			v.ribbon(rear, behind, radius * (.52 + .13 * j), SAND, (.71 - .14 * j) * a * open, 1, bite)
			rear = behind
		for i in 3:
			var f := fposmod(bite + i * .32, 1.0)
			var chip := tooth + (-tangent * 1.81 + d * s * (.29 + i * .27) + UP * (.77 - f * 1.71)) * (f * radius)
			if f > .36 and not e.studio:
				var floor_at:Vector3 = v.ground(chip, .063)
				chip.y = maxf(chip.y, floor_at.y + .084 * sin(PI * (f - .36) / .64))
			v.line(chip + tangent * radius * (.4 - .25 * f), chip, .044 * radius, GILT, _fade(f, .28) * a * open, 1.42)
			if i == 0:
				v.item("chunk", chip, d, .12 * radius, EARTH, _fade(f, .48) * a * open, f * 12.7)
		if scrape > .19:
			v.puff(tooth, .62 * radius, GOLD, a * scrape * .57 * open, 3, bite)

# 韩滔。墨气的外缘压暗，内侧仅留细而冷的紫白锋口。
func _pierce(v, e, u:float) -> void:
	if e.phase == "cast":
		var h:Vector3 = e.hand + UP * .16
		v.item("spear", h + e.dir * (.55 - .29 * u), e.dir, 2.48, INK, _out(u))
		for s:float in [-1.0, 1.0]:
			var eddy:Vector3 = h - e.dir * (1.16 * u) + e.side * s * (.87 - .56 * u) + UP * .45
			v.ribbon(eddy, h + e.dir * 1.45, .31, SHADOW, .74 * u, 4, u)
			v.glow(eddy, .12, SOUL, u, 1.16)
		return
	if e.phase != "release":
		return
	var a := _fade(u, .38)
	var thrust := _out(u / .19)
	var end:Vector3 = e.end + UP * 1.16
	var at:Vector3 = e.origin + UP * 1.16
	var tip := at.lerp(end, .31 + .69 * thrust)
	_weapon(v, "spear", tip - e.dir * 1.79, e.dir, 3.58, 1.97, SOUL, .98 * a, u * PI)
	v.ribbon(at.lerp(end, u * u), tip, 1.24 - u * .53, INK, .89 * a, 1, u)
	v.line(at.lerp(end, u), tip, .091, SOUL, .92 * a, 1.35)
	for i in 3:
		var prev := tip
		for j in range(1, 9):
			var t := float(j) / 8.0
			var angle := 2.094 * i - 6.41 * t + u * 5.16
			var radius:float = (.32 + .53 * sin(PI * t)) * e.width * .41 * (1.0 - u * .43)
			var swirl:Vector3 = e.side * cos(angle) + UP * .58 * sin(angle)
			var p := tip.lerp(at, t * (.79 + .1 * i)) + swirl * radius
			v.ribbon(prev, p, .68 - .31 * t, SHADOW if j < 6 else SOUL, (.87 - .21 * t) * a, 4 if i != 1 else 1, u)
			prev = p
		var plume:Vector3 = prev - e.dir * (1.74 * u) + UP * (.33 + i * .28)
		v.ribbon(prev, plume, .28, CRIMSON, .88 * a, 6, u)
		v.item("feather", plume, -e.dir + e.side * (i - 1.0) * .24, .68, SILK, a, i * 2.3 + u * 7.4)

func _distill(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	if e.trigger == "on_hit":
		# 额外伤害结算在敌人身上。双缕魂气沿命中方向退回，末端才并入手边的枪尖。
		var hit:Vector3 = e.target + UP * e.aim_height
		var tip:Vector3 = e.hand + (hit - e.hand).limit_length(1.21)
		var gather := _out(u / .89)
		Steel.cut(v, hit, e.dir, 1.33, .22, GHOST, u * 3.1)
		for s:float in [-1., 1.]:
			var mid:Vector3 = hit.lerp(tip, .5) + e.side * .79 * s + UP * (.58 + .27 * s)
			var head := _quad(hit, mid, tip, gather)
			var tail := _quad(hit, mid, tip, maxf(.0, gather - .29))
			v.ribbon(tail, head, .23, SOUL, .87 * _fade(u), 4, u)
			v.puff(head, .39, SHADOW, .69 * _fade(u), 1, u)
		v.glow(tip, .29, GHOST, gather * _fade(u, .68), 1.16)
		return
	var axis:Vector3 = (e.dir + UP * .46).normalized()
	var tip:Vector3 = e.hand + axis * 1.29
	var a := sin(PI * u)
	_weapon(v, "spear", e.hand + axis * .34, axis, 1.96, 1.49, STEEL, .79 * a)
	for s:float in [-1.0, 1.0]:
		var radius := .61 * (1.0 - u)
		var swirl:Vector3 = e.side * cos(u * 6.8) + UP * sin(u * 6.8)
		var p:Vector3 = e.hand.lerp(tip, _out(u)) + swirl * radius * s
		var tail:Vector3 = p - axis * (.21 + radius) + e.side * s * .14
		_bend(v, tail - axis * .38, tail + swirl * .44 * s, p, .31, SOUL, a, 6, u, 3)
		v.puff(p, .58, SHADOW, .73 * a, 1, u)
		v.glow(p, .19, GHOST, .91 * a, 1.04)
	v.glow(tip, .32 * _out(u), SOUL, smoothstep(.14, .57, u) * _fade(u, .74), 1.28)

# 压甲与破甲都在同一处小范围内，甲片朝外翻，避免冲回施术者的脸和双手。
func _studio_crush(v, e, u:float) -> void:
	var center:Vector3 = e.pos.lerp(e.target, .63)
	if e.phase == "cast":
		for i in 3:
			var d := _radial(e, i * 2.094 + e.seed - u)
			var p := center + d * (.46 - u * .18) + UP * (1.14 + .12 * i)
			v.puff(p, .35 + .23 * u, SHADOW, .64 * u, 4, u)
			v.ribbon(p, p - UP * (u * .6), .075, SOUL, .61 * u, 4, u)
		return
	if e.phase != "release":
		return
	var clamp_down := _out(u / .19)
	var split := _out((u - .095) / .56)
	var a := _fade(u, .38)
	var lid := center + UP * (1.28 - clamp_down * .87)
	for i in 5:
		var d := _radial(e, i * 1.257 + e.seed)
		var side := d.cross(UP)
		var fall := clampf((u - .095) / .74, .0, 1.)
		var plate := lid + d * (.39 - clamp_down * .23 + split * .31)
		plate += UP * (fall * ((1.23 - .12 * i) * (1. - fall) - .26))
		var seam := lid + d * .17 + side * .11
		_plate(v, "scale", plate, d + UP * (.49 + .64 * fall), UP + side * (split * 2.36), .43, BRONZE if i % 2 else STEEL, .95 * a)
		v.line(seam, plate, .033, SOUL, a * _fade(u, .29), 1.22)
		var crown := center + d * (.47 - .22 * clamp_down) + UP * (1.46 - u * 1.12)
		_bend(v, crown, crown.lerp(seam, .54) + d * .19 + side * .11, seam, .24 - .11 * u, SHADOW, .81 * a, 1, u, 2)
		v.puff(plate - d * .12, .37 + .26 * u, SHADOW, .66 * a, 1, u)
		if i % 2 == 0:
			v.ribbon(crown, seam, .08, SOUL, .74 * a, 6, u)
	for i in 6:
		var f := clampf((u - .1 - .039 * i) * 1.43, .0, 1.)
		if f <= .0 or f >= 1.:
			continue
		var d := _radial(e, e.seed * 3.4 + 2.4 * i)
		var flake := center + d * (.12 + f * .49) + UP * (.078 + (1. - f) * (.36 + f * .85))
		v.item("scale", flake, d + UP * .28, .12 + .037 * cos(i * 3.1), INK, _fade(f, .72), i + f * 13.4)
		v.line(flake - d * .082, flake, .019, IVORY, _fade(f / .38), 1.17)

func _crush(v, e, u:float) -> void:
	if e.studio:
		_studio_crush(v, e, u)
		return
	if e.phase == "cast":
		for i in 3:
			var d := _radial(e, i * 2.094 + e.seed - u)
			var p:Vector3 = e.target + d * (2.26 - u * .75) + UP * (2.63 + .32 * i)
			v.puff(p, .94 + u, SHADOW, .64 * u, 4, u)
			v.ribbon(p, p - UP * (u * 1.68), .19, SOUL, .61 * u, 4, u)
		return
	if e.phase != "release":
		return
	var clamp_down := _out(u / .19)
	var split := _out((u - .095) / .56)
	var a := _fade(u, .38)
	var lid:Vector3 = e.target + UP * (2.93 - clamp_down * 2.17)
	for i in 5:
		var d := _radial(e, i * 1.257 + e.seed)
		var side := d.cross(UP)
		var fall := clampf((u - .095) / .74, .0, 1.0)
		var plate := lid + d * (1.38 - clamp_down * .91 + split * 1.46)
		plate += UP * (fall * ((3.06 - .32 * i) * (1.0 - fall) - .63))
		var seam := lid + d * .51 + side * .32
		_plate(v, "scale", plate, d + UP * (.49 + .64 * fall), UP + side * (split * 2.36), 1.24, BRONZE if i % 2 else STEEL, .96 * a)
		v.line(seam, plate, .086, SOUL, a * _fade(u, .29), 1.31)
		var crown:Vector3 = e.target + d * (1.64 - .69 * clamp_down) + UP * (3.32 - u * 2.71)
		var bend := crown.lerp(seam, .54) + d * .54 + side * .29
		_bend(v, crown, bend, seam, .82 - .43 * u, SHADOW, .83 * a, 1, u, 2)
		v.puff(plate - d * .32, 1.16 + .71 * u, SHADOW, .74 * a, 1, u)
		if i % 2 == 0:
			v.ribbon(crown, seam, .23, SOUL, .74 * a, 6, u)
	_spall(v, e, e.target, 3.1, clampf((u - .1) / .9, .0, 1.0), 6, INK)

func _studio_host(v, e, u:float) -> void:
	var winding:bool = e.phase == "cast"
	if not winding and e.phase != "release":
		return
	var a := _out(u) if winding else _fade(u, .65)
	var strike := .0 if winding else _out(u / .29)
	var bind := .0 if winding else smoothstep(.19, .74, u)
	for i in 4:
		var side := -1. if i % 2 else 1.
		var rear := 1. if i < 2 else .0
		var angle := side * (1.01 + 1.18 * rear - .27 * bind + .087 * strike * sin(i * 3.51 + u * 6.71))
		var d := DAIS_Z * cos(angle) + DAIS_X * sin(angle)
		var span := lerpf(1.19, .83, u) if winding else lerpf(.83, 1.18 - .23 * bind + .043 * cos(5.91 * u + i), strike)
		var lift := .78 + .42 * rear
		if winding:
			lift = lerpf(.25, lift, u)
		else:
			lift += .14 * sin(PI * strike) - .44 * bind + .087 * sin(i + u * 8.44) * strike
		var head:Vector3 = e.pos + d * span + UP * lift
		var turn := (DAIS_Z + DAIS_X * side * (.39 - .68 * bind) + UP * (.21 - .15 * bind)).normalized()
		var cheek := turn.cross(UP)
		_plate(v, "scale", head, turn, UP, .47 + .071 * rear, SOUL, a)
		v.puff(head - turn * .14, .72, SHADOW, .71 * a, 1, u)
		for s:float in [-1., 1.]:
			var point := head + cheek * (.13 * s)
			var eye := head + turn * .089 + cheek * (.075 * s)
			_plate(v, "feather", point - turn * .11 + UP * .072, turn, UP + cheek * .78 * s, .38, GHOST, a)
			v.glow(eye, .092, GHOST, .96 * a, 1.24)
			v.line(eye, eye - turn * .29 + UP * .071, .027, SOUL, .84 * a, 1.15)
		var prev := head
		for j in range(1, 7):
			var t := float(j) / 6.
			var trail := d.rotated(UP, (.29 + .26 * strike + 1.17 * bind) * t)
			var r := span * (1. - t * (.65 - .51 * bind))
			var p:Vector3 = e.pos + trail * r + UP * (.12 + (lift - .12) * (1. - t) + .087 * sin(t * PI * 2.))
			v.ribbon(prev, p, .49 - .34 * t, SHADOW, .79 * a, 4 if j > 2 else 1, u)
			if j == 1 or j == 3:
				v.puff(p, .41 + .15 * sin(i + t * PI), SOUL, .42 * a, 1, u)
			prev = p

func _host(v, e, u:float) -> void:
	if e.studio:
		_studio_host(v, e, u)
		return
	if e.phase == "cast":
		for i in 4:
			var d := _radial(e, PI * .5 * i + .39 - u * .68)
			var p:Vector3 = e.pos + d * (1.73 - .84 * u) + UP * (.48 + u * 1.27)
			_plate(v, "scale", p, d, UP, .77, SHADOW, _out(u))
			v.ribbon(p, p - d * .74 - UP * (.24 + .97 * u), .56, SHADOW, .76 * u, 4, u)
			for s:float in [-1.0, 1.0]:
				v.glow(p + d * .11 + d.cross(UP) * .13 * s, .118, GHOST, .96 * u, 1.23)
		return
	if e.phase != "release":
		return
	var a := _fade(u, .65)
	var strike := _out(u / .29)
	var bind := smoothstep(.19, .74, u)
	for i in 4:
		var heading := PI * .5 * i - .29 + .71 * bind + .11 * sin(i * 3.51 + u * 6.71) * strike
		var d := _radial(e, heading)
		var across := d.cross(UP)
		var span:float = lerpf(.89, e.r * (.65 - .15 * bind + .053 * cos(5.91 * u + i)), strike)
		var base:Vector3 = v.ground(e.origin + d * span, .1)
		var head := base + UP * (1.63 + .47 * sin(PI * strike) - 1.06 * bind + .19 * cos(i + u * 8.44))
		var turn := (d + across * bind * 1.41 + UP * (.41 - .26 * bind)).normalized()
		_plate(v, "scale", head, turn, UP, 1.53, SOUL, a)
		v.puff(head - turn * .43, 2.18, SHADOW, .83 * a, 1, u)
		for s:float in [-1.0, 1.0]:
			var cheek := head + turn.cross(UP) * .36 * s
			var eye := head + turn * .23 + turn.cross(UP) * .227 * s
			_plate(v, "feather", cheek - turn * .33 + UP * .17, turn, UP + across * .78 * s, 1.18, GHOST, a)
			v.glow(eye, .24, GHOST, .96 * a, 1.41)
			v.line(eye, eye - turn * .89 + UP * .19, .077, SOUL, .91 * a, 1.24)
		var prev := head
		for j in range(1, 7):
			var t := float(j) / 6.0
			var theta := heading - (.42 * strike + 1.34 * bind) * t
			var r := span * (1.0 - t * (.86 - .75 * bind))
			var p:Vector3 = e.origin + _radial(e, theta) * r + UP * (1.23 - .91 * bind + .53 * sin(t * PI) + .23 * sin(u * 8.72 + t * 5.62))
			p.y = lerpf(head.y, p.y, minf(1.0, 3.0 * t))
			v.ribbon(prev, p, (1.51 - .78 * t) * (.98 + .24 * strike), SHADOW, .88 * a, 4 if j > 2 else 1, u)
			if j == 1 or j == 3:
				v.puff(p, 1.31 + .53 * sin(i + t * PI), SOUL, .49 * a, 1, u)
			prev = p

# 彭玘。链尾锁在钩柄的穿索眼，铜套套在锻铁箍上。眼孔在模型中轴的 -.461 处。
func _drag_hook(v, eye:Vector3, axis:Vector3, span:float, broad:float, roll:float, a:float) -> void:
	_weapon(v, "hook", eye + axis * (.461 * span), axis, span, broad, BRONZE, a, roll)
	var across := UP.cross(axis).normalized().rotated(axis, roll)
	var face := axis.cross(across)
	var joint := eye + axis * (.079 * span)
	var tube := Basis(across * 1.64 * broad, face * 1.64 * broad, axis * .083)
	v.prop("club", joint, tube.scaled(Vector3.ONE * span), GOLD, a)
	v.item("link", eye - axis * (.041 * span), axis, .112 * span * broad, BRONZE, a, roll + PI * .5)

func _drag(v, e, u:float) -> void:
	var size := .36 if e.studio else 1.
	var span := 1.88 * size
	var gauge := span * (1.18 if e.studio else 1.98)
	if e.phase == "cast":
		var d := _radial(e, u * 4.37 - 4.84)
		var ring:Vector3 = e.hand + (d * (.57 + .72 * u) + UP * (.24 + .38 * sin(PI * u))) * size
		var axis := d.cross(UP).normalized()
		var center := ring - Gaff.eye_at(Vector3.ZERO, axis, span, gauge, 1.13)
		Gaff.chain(v, e.hand, ring, -UP * (.26 * size), size, 1.13, BRONZE, _out(u), 8)
		Gaff.head(v, center, axis, span, gauge, BRONZE, _out(u), 1.13, 1. - u)
		v.arc(e.hand, atan2(d.z, d.x), (.51 + .74 * u) * size, BRONZE, .18, .62 * u, .7)
		return
	if e.phase == "release":
		var swing := _radial(e, -.47 + 1.6 * _out(u))
		v.arc(e.hand, atan2(swing.z, swing.x), 1.31 * size, BRONZE, .21, _fade(u, .28), 1.03)
		v.ribbon(e.hand - e.side * (.61 * size), e.hand + e.dir * (1.48 * size), .49 * size, SAND, .62 * _fade(u), 1, u)
		for i in 4:
			var p:Vector3 = e.hand + (UP * (u * (1.14 - u * 1.7) - .13 * i) - e.side * (u * (.47 + .2 * i))) * size
			v.glow(p, .11 * size, GOLD, _fade(u), 1.09)
		return
	if e.phase in ["flight", "recover"]:
		var drag:bool = e.trigger == "hook_drag"
		var empty:bool = e.phase == "recover"
		var a := _fade(u, .76) if empty else 1.
		var since := Gaff.held_for(e)
		var bite := smoothstep(.0, .082, since) if drag else .0
		var cycle:float = e.age * 12.8
		var jolt := exp(-10. * since) * sin(since * 41.) if drag else .0
		var axis:Vector3 = (e.dir + e.side * (.08 * cos(cycle) * (1. - bite) + .093 * jolt) + UP * (-.21 + .11 * bite)).normalized()
		var spin := lerpf(1.13 + .38 * sin(cycle), 1.31, bite)
		var offset := .115 * span
		if e.studio:
			offset = minf(offset, maxf(.0, (e.pos - e.hand).dot(axis) * .18))
		var center:Vector3 = e.pos - axis * offset
		var eye := Gaff.eye_at(center, axis, span, gauge, spin)
		var hand:Vector3 = e.hand if e.hook_connected else eye - axis * (.37 * size)
		var dist := hand.distance_to(eye)
		var sag := minf(dist * .086, .59 * size) * (1. - .91 * bite)
		var sway := minf(dist * .23, size * (.32 - .29 * bite))
		var swing:Vector3 = e.side * (sin(cycle) * sway + .19 * size * jolt) - UP * sag
		Gaff.chain(v, hand, eye, swing, size, spin, BRONZE, a)
		Gaff.head(v, center, axis, span, gauge, BRONZE, a, spin, bite)
		var flow := axis if drag or empty else -axis
		var knot := eye + axis * (.079 * span)
		var silk:Vector3 = knot + (flow * .91 + e.side * .37 * sin(cycle) - UP * .32) * size
		_bend(v, knot, knot + (flow * .36 + UP * .33) * size, silk, .17 * size, CRIMSON, .91 * a, 6, u, 3)
		if drag:
			var foot:Vector3 = v.ground(e.pos + e.dir * (.34 * size), .13 * size)
			var t := fposmod(since * 6.31, 1.0)
			if since < .13:
				v.burst(e.pos, -axis, .67 * size, GOLD, since / .13, 5, 0)
			v.ribbon(foot, foot + e.dir * (1.43 * size), .53 * size, SAND, .64, 1, t)
			v.item("chunk", foot + (e.dir * t + UP * (t * (1.09 - t))) * size, e.side, .18 * size, EARTH, _fade(t), cycle)
		return
	if e.phase == "impact":
		if e.studio:
			# 演武台同步展示回拖和接触，钩头只由实际拖回轨迹绘制一次。
			v.burst(e.pos, -e.dir, .36, GOLD, u, 4, 0)
			return
		var free := _out(u / .36)
		var axis:Vector3 = (e.dir + UP * (-.10 + .44 * free)).normalized()
		var p:Vector3 = e.pos - axis * (.115 * span + .68 * free) + UP * (.26 * free)
		Gaff.head(v, p, axis, span, gauge, BRONZE, _fade(u), 1.31 + 1.02 * free, 1. - free)
		v.ribbon(e.pos, p - e.dir * .44, .33, CRIMSON, _fade(u), 4, u)
		v.burst(e.target + UP * .19, -e.dir, 1.51, SAND, u, 6, 1)

# 腐毒先从左掌的瓶口泻下，再被贴地钩尖搅成六股错开的薄雾。台心留空。
func _studio_miasma(v, e, u:float) -> void:
	var winding:bool = e.phase == "cast"
	if not winding and e.phase != "release":
		return
	var age:float = .0 if winding else e.age
	var a := _out(u) if winding else _fade(u, .93)
	var open := _out(age / .28)
	var angle := 3.54 * age + .29 * sin(4.3 * age)
	var radial := _radial(e, angle)
	var tangent := radial.cross(UP)
	var span := .61 + .42 * open
	var hook:Vector3 = e.pos + radial * span + UP * (.63 - .23 * open + .095 * cos(4.4 * age))
	var axis := (tangent + UP * .13).normalized()
	if winding:
		hook = (e.hand + axis * .16).lerp(hook, smoothstep(.31, 1., u))
	_weapon(v, "hook", hook, axis, .97, 1.22, STEEL, .94 * a, .47 + .39 * sin(3.46 * age))
	var nose := hook + axis * .48
	v.ribbon(hook + axis * .22, nose, .12, BILE, .73 * a, 0, u)
	if age < .69:
		var f := age / .69
		var lean := u if winding else 1.
		var mouth:Vector3 = (UP * cos(lean * 2.33 + f * .53) + e.dir * sin(lean * 2.33 + f * .53)).normalized()
		var lip:Vector3 = e.left + mouth * .155
		v.item("bottle", e.left - mouth * .037, mouth, .395, VENOM, a * _fade(f))
		var fall := .16 * u * u if winding else .16 + .84 * _out(f / .49)
		var low := lip.lerp(hook, fall)
		_bend(v, lip, lip.lerp(low, .49) - UP * (.027 + .23 * fall), low, .055, BILE, lean * _fade(f), 6, u, 4)
	if winding:
		return
	var behind:Vector3 = e.pos + radial.rotated(UP, .89) * span + UP * .21
	_bend(v, behind, hook - tangent * span * .4, nose, .16, VENOM, .79 * a, 2, u, 4)
	var beat := age / maxf(.11, float(e.fx.get("tick", .5)))
	for i in 6:
		var f := fposmod(beat + i * .31, 1.)
		var d := _radial(e, angle - .56 - .998 * i)
		var heel:Vector3 = e.pos + d * (span + .061 * cos(2.2 * age + i)) + UP * .097
		var lip := heel + d * (.097 * f) + UP * (.14 + .21 * sin(PI * f))
		var mist := (.35 + .12 * sin(3.1 * age + i)) * a
		v.puff(lip, .53 + .19 * f, VENOM, mist, 1, f)
		v.ribbon(heel - d.cross(UP) * .41, lip, .27, BILE, .59 * a, 4, f)
		if i < 3:
			var bead := nose - tangent * (.42 * f) + d * (.18 * f) + UP * f * (.68 - 1.06 * f)
			v.glow(bead, .076, BILE, _fade(f, .71) * a, .95)
			v.line(bead, bead + tangent * .072 + UP * (.12 * f - .055), .021, IVORY, .79 * a * _fade(f, .73))

func _miasma(v, e, u:float) -> void:
	if e.studio:
		_studio_miasma(v, e, u)
		return
	if e.phase == "cast":
		var mouth:Vector3 = (UP * cos(2.11 * u) + e.dir * sin(2.11 * u)).normalized()
		v.item("bottle", e.left, mouth, .66, VENOM, _out(u))
		var lip:Vector3 = e.left + mouth * .32
		v.ribbon(lip, lip - UP * (.72 * u), .104, BILE, u * u, 6, u)
		v.puff(lip + UP * .14, .66 + .44 * u, VENOM, .58 * u, 1, u)
		v.item("hook", e.hand + e.dir * .37, e.dir, 1.61, BRONZE, _out(u), .38)
		return
	if e.phase != "release":
		return
	var age:float = e.age
	var a := _fade(u, .93)
	var open := _out(age / .28)
	var tip_angle := 3.54 * age + .29 * sin(age * 4.3)
	var radial := _radial(e, tip_angle)
	var tangent := radial.cross(UP)
	var span:float = lerpf(.84, e.r * .73, open)
	var base:Vector3 = v.ground(e.pos + radial * span, .46 + .17 * cos(4.4 * age))
	var nose := base + tangent * .76
	_weapon(v, "hook", base, tangent + UP * .13, 2.27, 2.02, VENOM, a, .47 + .39 * sin(age * 3.46))
	v.ribbon(base, nose + tangent * .29, .32, BILE, .85 * a, 6, u)
	var sickle:Vector3 = v.ground(e.pos + radial.rotated(UP, .78) * span, .42)
	_bend(v, sickle, base - tangent * span * .41, nose, .62, VENOM, .77 * a, 6, u, 4)
	if age < .69:
		var f := age / .69
		var lip:Vector3 = e.left + e.dir * .27 - UP * .16
		v.item("bottle", e.left, e.dir - UP * (.57 + f), .66, VENOM, _fade(f))
		_bend(v, lip, lip - UP * .41, base, .14, BILE, .71 * _fade(f), 6, f, 3)
	var pulse := age / maxf(.11, float(e.fx.get("tick", .5)))
	for i in 6:
		var t := fposmod(pulse + i * .31, 1.0)
		var d := _radial(e, tip_angle - .53 - .91 * i)
		var p:Vector3 = v.ground(e.pos + d * span * (.81 + .14 * cos(i + age * 3.42)), .21 + .18 * t)
		var thick := 2.28 + .68 * cos(2.2 * age + i)
		v.puff(p, thick + t * 1.05, VENOM, a * (.56 + .21 * sin(PI * t)), 1, t)
		v.ribbon(p - d.cross(UP) * 1.37, p + UP * (.23 * t), .93 + t * .42, Color("5a842b"), .71 * a, 1, t)
		if i < 3:
			var droplet := nose + tangent * (.74 * t) + radial * (t * (.31 + i * .24)) + UP * (t * (1.12 - 1.58 * t))
			v.glow(droplet, .17 - .07 * t, BILE, _fade(t, .71) * a, .95)

func _ribs(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	if e.trigger == "regen":
		var a := sin(PI * u)
		for s:float in [-1., 1.]:
			var outer := _radial(e, s * 1.22)
			var root:Vector3 = e.pos + outer * .44 + UP * .86
			var seam:Vector3 = root + UP * (.64 * _out(u)) + e.dir * (.23 * u)
			_plate(v, "scale", seam, outer, UP, .37, BRONZE, .81 * a)
			v.ribbon(root.lerp(seam, u * .57), seam, .14, CRIMSON, .9 * a, 6, u)
			v.glow(seam, .22, ROSE, .77 * a)
		return
	for i in 3:
		var f := clampf((u - i * .11) / .78, .0, 1.0)
		var lock := _out(f / .66)
		var a := sin(PI * f)
		for s:float in [-1.0, 1.0]:
			if e.studio:
				var flank := DAIS_X * s
				var jaw := (flank * (.96 - .46 * lock) + DAIS_Z * (.35 + .37 * lock)).normalized()
				var plate:Vector3 = e.pos + flank * (.36 + .31 * (1. - lock)) + DAIS_Z * .12
				plate += UP * (.76 + .147 * i + .12 * lock)
				var ridge := plate + jaw * .06
				_plate(v, "scale", plate, jaw + UP * .23, UP + flank * .21, .37 + .023 * i, BRONZE, .89 * a)
				v.ribbon(ridge - UP * .086, ridge + UP * .14, .091, SILK, .79 * a, 3, f)
				v.line(ridge, ridge + jaw.cross(UP) * .147 * s, .024, GOLD, .74 * a, 1.09)
				continue
			var d := _radial(e, s * (1.72 - .75 * lock))
			var p:Vector3 = e.pos + d * (.69 + .37 * (1.0 - lock))
			p.y = lerpf(e.hand.y, e.left.y, .5) - .42 + .29 * i + .23 * lock
			var seam := p + d * .093
			_plate(v, "scale", p, d + UP * .32, UP + e.side * (.42 * s), .81 + .07 * i, BRONZE, .95 * a)
			v.ribbon(seam - UP * .19, seam + UP * .31, .225, SILK, .93 * a, 3, f)
			v.line(seam, seam + d.cross(UP) * .34 * s, .055, GOLD, .73 * a, 1.1)

func _rend(v, e, u:float) -> void:
	var jaw := _radial(e, 2.29)
	if e.phase == "cast":
		for s:float in [-1.0, 1.0]:
			var p:Vector3 = e.target + jaw * s * (1.61 - .52 * u) + UP * (1.2 + s * .54)
			var axis := (-jaw * s - UP * (.53 * s)).normalized()
			_weapon(v, "hook", p, axis, 2.16, 1.88, BRONZE, .88 * _out(u), -s * PI * .5)
			v.ribbon(p, p - axis * 1.48, .23, CRIMSON, .77 * u, 4, u)
		return
	if e.phase != "release":
		return
	var clamp_in := _out(u / .14)
	var wrench := smoothstep(.11, .43, u)
	var tremor := sin(49.0 * u) * exp(-4.7 * u)
	var a := _fade(u, .5)
	var core:Vector3 = e.target + UP * 1.08
	for s:float in [-1.0, 1.0]:
		var axis := (jaw * -s - UP * (s * (.53 - .64 * wrench))).normalized()
		var edge := core - axis * (1.08 - 1.27 * clamp_in + .96 * wrench) + UP * (s * (.27 + .13 * tremor))
		_weapon(v, "hook", edge - axis * 1.08, axis, 2.44, 1.96, BRONZE, .97 * a, -s * PI * (.5 + .18 * wrench))
		v.ribbon(edge - axis * 1.44, edge, .37, SILK, .83 * a, 0, u)
		var haft := edge - axis * 2.21
		_chain(v, haft, haft - axis * (1.31 - wrench * .4), -UP * (.33 - .31 * wrench), BRONZE, a, .53, 4)
		for i in 4:
			var strain := clampf((u - .16 - .054 * i) / .42, .0, 1.0)
			var snap := _out(strain / .43)
			var p:Vector3 = core + UP * (.14 * (i - 1.5)) + e.dir * .19
			var barb := p - axis * (.38 + .91 * wrench)
			var end := p.lerp(barb, snap) + UP * s * (.22 * sin(PI * snap))
			v.line(barb, end, .084, ROSE if i % 2 else SILK, a * clamp_in * (1.0 - snap), 1.19)
			if strain > .0 and strain < 1.0:
				v.glow(end - axis * (.28 * strain), .154, SILK, _fade(strain), 1.27)
		var return_t := clampf((u - .24 - .057 * s) / (.76 - .057 * s), .0, 1.0)
		if return_t > .0:
			var hand:Vector3 = e.hand if s > .0 else e.left
			var mid:Vector3 = core.lerp(hand, .51) + UP * (1.64 + s * .31) + e.side * (s * 1.09)
			var flow := _quad(core, mid, hand, return_t)
			var tail := _quad(core, mid, hand, maxf(.0, return_t - .19))
			v.ribbon(tail, flow, .49, CRIMSON, .95 * _fade(return_t, .89), 3, return_t)
			v.glow(flow, .25, SILK, .95 * _fade(return_t, .92), 1.22)
	if u < .36:
		v.puff(core, .86 + .41 * clamp_in, CRIMSON, .83 * _fade(u / .36), 4, u)

# 卢俊义。两路枪影沿同一条起伏曲线取切线，银刃、枪缨和尾迹不会各走一条轨道。
func _serpent_path(e, t:float, s:float, beat:float = .0) -> Vector3:
	var wake := maxf(.0, t)
	var life:float = e.span if e.phase == "cast" else e.duration
	var opening := _out(wake / .34) * smoothstep(.0, .29, maxf(.0, life - wake))
	var accent := .21 * sin(wake * 5.42) if beat <= .0 else .104 * sin(wake * beat)
	var angle := 4.68 * wake + accent + .5 * PI * s
	var fold := sin(2.03 * angle + wake * 2.08)
	var radius:float = lerpf(.96, e.r * (.554 + s * (.127 + .093 * fold)), opening)
	var height := 1.16 + .48 * s * cos(angle * 2.12) + .24 * sin(3.31 * angle)
	return e.pos + _radial(e, angle) * radius + UP * height

# 演武台上的枪影以双手握杆的平面为准。保留内外圈，收窄上下摆幅，枪尖不再扫到脚下。
func _studio_serpent_point(e, t:float, s:float, grip:Vector3, slope:Vector3) -> Vector3:
	var p := _serpent_path(e, t, s)
	var ripple:float = p.y - e.pos.y - 1.16
	p.y = grip.y - .084 + (p - grip).dot(slope) + .105 * ripple
	return p

func _studio_serpent(v, e, u:float) -> void:
	var winding:bool = e.phase == "cast"
	if not winding and e.phase != "release":
		return
	var grip:Vector3 = e.hand.lerp(e.left, .5)
	var hold:Vector3 = e.left - e.hand
	var flat := hold.slide(UP)
	# 两手重叠或枪身接近直立时平滑减小斜率，避免残影在换握瞬间翻转。
	var slope := (flat * hold.y / maxf(.046, flat.length_squared())).limit_length(.23)
	var age:float = .0 if winding else e.age
	var a := _out(u) if winding else _fade(u, .95)
	var reach := .60 * (2.32 + 1.57 * _out(age / .33))
	for s:float in [-1.0, 1.0]:
		var p := _studio_serpent_point(e, age, s, grip, slope)
		var next := _studio_serpent_point(e, age + .019, s, grip, slope)
		var axis := p.direction_to(next)
		if winding:
			var d := _radial(e, s * lerpf(.37, PI * .5, u))
			var offset:Vector3 = e.pos + d * .96 - p
			p += offset.slide(UP) + UP * offset.dot(slope)
			var tangent := d.cross(UP)
			axis = (tangent + UP * tangent.dot(slope)).normalized().slerp(axis, u)
		var tip := p + axis * (.5 * reach)
		var socket := tip - axis * (.23 * reach)
		_weapon(v, "spear", p, axis, reach, .91, STEEL, .42 * a, 2.37 * age * s)
		v.line(socket, tip, .037, SILVER, .62 * a, 1.07)
		var tail := socket - axis * (.34 * reach) + UP * (.087 * sin(17.4 * age + s))
		var knot := socket.lerp(tail, .53) + axis.cross(UP) * (.097 * s) + UP * .061
		_bend(v, socket, knot, tail, .103, GOLD, .53 * a, 6, u, 2)
		if winding:
			continue
		var prev := p
		for i in range(1, 7):
			var f := float(i) / 6.0
			var at := _studio_serpent_point(e, maxf(.0, age - f * .27), s, grip, slope)
			v.ribbon(prev, at, .46 - .29 * f, SILVER if i < 4 else STEEL, a * (.61 - .46 * f), 4, u)
			if i <= 2:
				v.line(prev, at, .031, SILVER, .42 * a, 1.04)
			prev = at

func _serpent(v, e, u:float) -> void:
	if e.studio:
		_studio_serpent(v, e, u)
		return
	var interval := maxf(.08, float(e.fx.get("tick", .5)))
	var beat := TAU / interval
	if e.phase == "cast":
		for s:float in [-1.0, 1.0]:
			var d := _radial(e, s * lerpf(.37, PI * .5, u))
			var start := _serpent_path(e, .0, s, beat)
			var next := _serpent_path(e, .019, s, beat)
			var p:Vector3 = e.pos + d * .96
			p.y = lerpf(p.y + 1.14, start.y, smoothstep(.12, 1.0, u))
			var axis := (d.cross(UP) + UP * (.29 * s)).normalized().slerp(start.direction_to(next), u)
			var floor_at:Vector3 = v.ground(p, .0)
			p.y = floor_at.y + maxf(p.y - e.pos.y, .13 + absf(axis.y) * 1.16)
			_weapon(v, "spear", p, axis, 2.32, 1.83, SILVER, _out(u))
			v.ribbon(p - axis * .95, p + axis * 1.08, .21, GILT, .73 * u, 0, u)
		return
	if e.phase != "release":
		return
	var age:float = e.age
	var a := _fade(u, .95)
	# 只有横扫节拍触发刃闪和扬尘，时钟来自持续技能本身，暂停时保持不动。
	var phase := fposmod(age / interval, 1.0)
	var pulse := (1.0 - smoothstep(.0, .31, minf(phase, 1.0 - phase))) * smoothstep(.12, .76, age / interval)
	var reach := 2.32 + 1.57 * _out(age / .33)
	var tail_time := minf(age, .32)
	for s:float in [-1.0, 1.0]:
		var p := _serpent_path(e, age, s, beat)
		var next := _serpent_path(e, age + .019, s, beat)
		var axis := p.direction_to(next)
		var under:Vector3 = v.ground(p, .0)
		var height := maxf(.13 + absf(axis.y) * reach * .5, p.y - e.pos.y - .23 * pulse)
		p.y = under.y + height
		var tip := p + axis * (reach * .5)
		# 环绕长枪在斜坡上除了枪心还要照顾枪锋，整根沿同一根轴上抬。
		var ridge:Vector3 = v.ground(tip, .11)
		if ridge.y > tip.y:
			p.y += ridge.y - tip.y
			tip.y = ridge.y
		var socket := tip - axis * (reach * .226)
		_weapon(v, "spear", p, axis, reach, 1.83, SILVER, a, 2.37 * age * s)
		v.line(socket, tip, .113 + .048 * pulse, SILVER, .91 * a, 1.39 + .29 * pulse)
		var tassel := socket - axis * (1.62 + .39 * pulse) + UP * (.46 * sin(17.4 * age + s))
		tassel.y = maxf(under.y + .13, tassel.y)
		var fold := socket.lerp(tassel, .53) + axis.cross(UP) * .33 * s + UP * .27
		_bend(v, socket, fold, tassel, .42, GOLD, a, 6, u, 2)
		var d := Vector3(p.x - e.pos.x, .0, p.z - e.pos.z).normalized()
		var pivot:Vector3 = e.pos + UP * (1.17 + .34 * s)
		v.ribbon(pivot + d * .86 - d.cross(UP) * .96, pivot + d * 1.56, .28, GILT, .67 * a, 0, u)
		# 七段尾迹只补采两处地高，按同一时刻的轨迹插值，不在开场重复采零时刻。
		var mid := _serpent_path(e, age - tail_time * 4.0 / 7.0, s, beat)
		var end := _serpent_path(e, age - tail_time, s, beat)
		var mid_floor:Vector3 = v.ground(mid, .0)
		var end_floor:Vector3 = v.ground(end, .0)
		var prev := p
		for i in range(1, 8):
			var f := float(i) / 7.0
			var point := mid if i == 4 else end if i == 7 else _serpent_path(e, age - f * tail_time, s, beat)
			var h := lerpf(under.y, mid_floor.y, i * .25) if i <= 4 else lerpf(mid_floor.y, end_floor.y, (i - 4.0) / 3.0)
			point.y += h - e.pos.y
			var trail := SILVER if i < 4 else STEEL
			if s < .0:
				trail = trail.lerp(GILT, .24)
			v.ribbon(prev, point, 1.05 - .68 * f + .17 * pulse, trail, a * (.94 - .51 * f), 4, u)
			if i <= 2:
				v.line(prev, point, .081 - .037 * f, SILVER, .71 * a, 1.12)
			prev = point
		v.puff(under + UP * .17, 1.12 + .68 * pulse, SAND, (.32 + .31 * pulse) * a, 1, phase)

# 舞台治疗与立桩共用一个物理桩顶，药壶、纸签、横担和挂绳始终相接。
func _studio_salve(v, e, u:float) -> void:
	if e.phase == "cast":
		var hand:Vector3 = e.hand.lerp(e.left, .49) + UP * .11
		v.item("bottle", hand, UP + e.dir * (.73 - .53 * u), .34, JADE, _out(u))
		for i in 3:
			var d := _radial(e, 2.094 * i + 3.8 * u)
			v.item("leaf", hand + d * (.31 - .14 * u), UP + d * .52, .19, CELADON, _out(u), u * 4.1)
		v.glow(hand + UP * .16, .12, GILT, u, 1.13)
		return
	var anchor:Vector3 = e.origin if e.phase == "fire" else e.target
	var base:Vector3 = e.pos.lerp(anchor, .73) + UP * .115
	if e.phase == "fire":
		var spout := base + UP * 1.24
		v.glow(spout, .21, CELADON, _fade(u), 1.23)
		for ally:Vector3 in e.points:
			var end:Vector3 = e.pos.lerp(ally, .69) + UP * .92
			var mid := end.lerp(spout, .53) + UP * .22
			var p := _quad(spout, mid, end, _out(u))
			var trail := _quad(spout, mid, end, _out(maxf(.0, u - .24)))
			v.ribbon(trail, p, .096, JADE, .76 * _fade(u), 4, u)
			v.item("leaf", p, spout.direction_to(end), .19, CELADON, _fade(u, .82), u * PI)
			v.glow(end, .117, GHOST, .77 * sin(PI * u), .96)
		return
	if e.phase != "release":
		return
	var age:float = e.age
	var t := clampf(age / .96, .0, 1.)
	var plant := _out(t / .16)
	var a := smoothstep(.0, .26, maxf(.0, e.duration - age))
	var foot := base + UP * (.72 * (1. - plant) + .043 * sin(29. * t) * exp(-6.12 * t))
	var top := foot + UP * 1.24
	var fore := DAIS_Z
	var across := DAIS_X
	var flutter := sin(4.13 * age)
	v.prop("club", foot + UP * .58, Basis(across * 2.97, -fore * 2.97, UP * 1.34), GOLD, a)
	_weapon(v, "club", top - UP * .17, across, .86, 1.41, BRONZE, a)
	_plate(v, "lotus", top, UP, fore, .39, JADE, a)
	_plate(v, "paper", foot + UP * .58 + fore * .073, fore, UP + across * .083 * flutter, .46, IVORY, a)
	for s:float in [-1., 1.]:
		var hook := top - UP * .17 + across * s * .34
		var neck := UP.rotated(across, .18 * sin(3.17 * age + s))
		var bottle := hook - neck * .22
		v.line(hook, bottle, .023, BRONZE, a, .49)
		var frame := Basis(across, neck.cross(across), neck) * Basis(Vector3.BACK, .52 * s)
		v.prop("bottle", bottle, frame.scaled(Vector3.ONE * .39), JADE, a)
		var flag_end := hook - UP * .15 - fore * (.38 + .073 * flutter) + across * .097 * s
		v.ribbon(hook, flag_end, .129, JADE, .87 * a, 6, fposmod(age * .78, 1.))
		var trail := _radial(e, age * 1.57) * s
		var bud := foot + trail * .36 + UP * (.16 + .059 * flutter)
		_bend(v, foot - trail.cross(UP) * .18 + UP * .072, bud, bud + trail.cross(UP) * .24, .154, JADE, .71 * a, 4, u, 2)
	for i in 3:
		var d := _radial(e, i * 2.094 + 2.03 * age)
		var leaf := top + d * (.25 + .059 * cos(age * 3.11 + i)) + UP * (.039 + .12 * sin(age * 2.71 + i))
		v.item("leaf", leaf, d.cross(UP) + UP * .18, .24, CELADON, .87 * a, age * 3.3 + i)
	v.glow(top + UP * .071, .154 + .034 * flutter, JADE, a, .91)
	if t < 1.:
		if t > .08 and t < .56:
			v.burst(foot, UP, .39, SAND, (t - .08) / .48, 4, 1)
		for i in 4:
			var d := _radial(e, TAU * i / 4. + e.seed)
			var p := base + d * .42 * _out(t) + UP * (.14 + .16 * sin(t * PI))
			v.ribbon(p - d * .48, p, .16, JADE, _fade(t, .48) * .73, 4, t)
			v.item("leaf", p, d + UP * (.63 * sin(t * 5.8)), .23, CELADON if i % 2 else GILT, _fade(t, .64), 7.36 * t + i)

func _salve(v, e, u:float) -> void:
	if e.studio:
		_studio_salve(v, e, u)
		return
	if e.phase == "cast":
		var p:Vector3 = e.hand.lerp(e.left, .49) + UP * .26
		v.item("bottle", p, UP + e.dir * (.73 - .53 * u), .69, JADE, _out(u))
		for i in 3:
			var d := _radial(e, 2.094 * i + 3.8 * u)
			v.item("leaf", p + d * (.59 - .28 * u), UP + d * .52, .43, CELADON, _out(u), u * 4.1)
		v.glow(p + UP * .31, .23, GILT, u, 1.13)
		return
	if e.phase == "fire":
		var top:Vector3 = e.origin + UP * 2.33
		var fly := _out(u)
		var lead := _out(maxf(.0, u - .24))
		var pulse := _fade(u)
		var glow := smoothstep(.53, .99, fly) * _fade(u, .69)
		v.glow(top, .49, CELADON, pulse, 1.31)
		for i in e.points.size():
			var end := Steel.chest(e, i)
			var mid := end.lerp(top, .53) + UP * .43 + (end - top).cross(UP) * .085
			var p := _quad(top, mid, end, fly)
			var trail := _quad(top, mid, end, lead)
			var tangent := (mid - top).lerp(end - mid, fly)
			v.ribbon(trail, p, .23, JADE, .76 * pulse, 4, u)
			v.item("leaf", p, tangent, .44, CELADON, _fade(u, .82), fly * PI * 1.6)
			v.glow(end, .24 + u * .21, GILT, .81 * glow, .96)
		return
	if e.phase != "release":
		return
	var age:float = e.age
	var t := clampf(age / .96, .0, 1.0)
	var fall := minf(1., t / .16)
	var plant := fall * fall
	var impact := maxf(.0, age - .96 * .16)
	var ring := sin(14.3 * impact) * _fade(impact / 1.34, .0) if impact < 1.34 else .0
	var a := smoothstep(.0, .26, maxf(.0, e.duration - age))
	var foot:Vector3 = e.target + UP * (1.63 * (1.0 - plant) - .044 * ring)
	var post := foot + UP * 1.09
	var fore := _radial(e, .73)
	var across := fore.cross(UP)
	var flutter := sin(4.13 * age)
	var tip := foot + UP * 2.33
	# 两壶受落桩冲量后向相反方向摆动，衰减后只随横担处的风轻晃。
	v.prop("club", post, Basis(across * 5.9, fore * 5.9, UP * 2.54), GOLD, a)
	_weapon(v, "club", tip - UP * .32, across, 1.84, 1.55, BRONZE, a)
	_plate(v, "lotus", tip, UP, fore, .79, JADE, a)
	_plate(v, "paper", post + fore * .14, fore, UP + across * .083 * flutter, .89, IVORY, a)
	var wind := _radial(e, age * 1.57)
	var rippling := fposmod(age * .78, 1.0)
	for s:float in [-1.0, 1.0]:
		var hook := tip - UP * .32 + across * s * .74
		var sway := .13 * sin(3.17 * age + s) + ring * (.073 + .33 * s)
		var neck := UP.rotated(across, sway)
		var bottle := hook - neck * .57
		v.line(hook, bottle + neck * (.78 * .381), .049, BRONZE, a, .49)
		var frame := Basis(across, neck.cross(across), neck) * Basis(Vector3.BACK, .52 * s)
		v.prop("bottle", bottle, frame.scaled(Vector3.ONE * .78), JADE, a)
		var flag_end := hook - UP * .29 - fore * (.83 + .14 * flutter) + across * .21 * s
		v.ribbon(hook, flag_end, .29, JADE, .93 * a, 6, rippling)
		var trail := wind * s
		var bud := foot + trail * .81 + UP * (.28 + .11 * flutter)
		_bend(v, foot - trail.cross(UP) * .37 + UP * .12, bud, bud + trail.cross(UP) * .51, .34, JADE, .73 * a, 4, u, 2)
	for i in 3:
		var d := _radial(e, i * 2.094 + 2.03 * age)
		var leaf := foot + d * (.53 + .13 * cos(age * 3.11 + i)) + UP * (2.37 + .26 * sin(age * 2.71 + i))
		v.item("leaf", leaf, d.cross(UP) + UP * .18, .52, CELADON, .87 * a, age * 3.3 + i)
	v.glow(tip + UP * .17, .28 + .079 * flutter, JADE, a, .91)
	if t >= 1.0:
		return
	if t > .16 and t < .64:
		v.burst(e.target, UP, 1.47, SAND, (t - .16) / .48, 4, 1)
	for i in 4:
		var d := _radial(e, TAU * i / 4.0 + e.seed)
		var p:Vector3 = v.ground(e.target + d * e.r * .67 * _out(t), .28 + .31 * sin(t * PI))
		v.ribbon(p - d * 1.47, p, .46, JADE, _fade(t, .48) * .73, 4, t)
		v.item("leaf", p, d + UP * (.63 * sin(t * 5.8)), .73, CELADON if i % 2 else GILT, _fade(t, .64), 7.36 * t + i)

func _stave(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var practice:bool = e.trigger == "learn"
	var a := sin(PI * u) if practice else _fade(u, .33)
	var swing := _out(u / .49)
	var shock := sin(16.8 * u) * _fade(u / .64, .0)
	var d := _radial(e, -.99 + 1.31 * swing - .12 * a if practice else .21 * shock)
	var grip:Vector3 = e.hand
	var target:Vector3 = e.target + UP * e.aim_height
	var axis := (d + UP * (.36 - .53 * swing)).normalized()
	if not practice and grip.distance_squared_to(target) > .016:
		axis = (grip.direction_to(target) + UP * (.27 * shock) + d.cross(UP) * (.13 * swing)).normalized()
	var reach := 1.31
	if not practice:
		reach = lerpf(clampf(grip.distance_to(target) - .21, .83, 1.84), reach, swing)
	var tip := grip + axis * (reach - .12 * shock)
	_weapon(v, "club", tip - axis * 1.13, axis, 2.26, 1.38, GOLD, .91 * a)
	v.ribbon(tip - axis * .74 - e.side * .56, tip, .19, GILT, .74 * a, 0, u)
	v.glow(tip.lerp(grip, smoothstep(.31, 1.0, u)), .24, IVORY, a, 1.23)
	if not practice:
		v.line(tip, tip - e.side * .91, .063, GOLD, .87 * a, 1.25)
		for j in 3:
			var throw_dir := _radial(e, .69 * (j - 1)) * (.91 - .16 * j)
			var spark := target + throw_dir * u + UP * u * (.39 + .46 * j - 1.33 * u)
			var tangent := throw_dir + UP * (.39 + .46 * j - 2.66 * u)
			v.line(spark - tangent * .23, spark, .048, GILT, .72 * a, 1.2)

func _decapitate(v, e, u:float) -> void:
	var lifting:bool = e.phase == "cast"
	if not lifting and e.phase != "release":
		return
	var core:Vector3 = e.target + UP * 1.31
	var reach := minf(3.31, .77 * e.r)
	var light := _out(u) if lifting else 1.
	for i in 3:
		# 二次曲线的半程点恒为 core。第一刀在击发首帧过点，随后两刀沿各自切线穿过。
		var elapsed := (.241 * (u - 1.) if lifting else u) - .036 * i
		var t := clampf(elapsed / .69, .0, 1.0)
		if t >= 1.:
			continue
		var d := _radial(e, TAU * i / 3. + .34)
		var across := d.cross(UP)
		var slice := smoothstep(-.241, .241, elapsed)
		var axis := (-d + UP * (.115 - .115 * i)).normalized()
		var curl := across * (1.31 + .21 * i) - UP * (.61 + .22 * i)
		var entry := core - axis * reach - curl
		var exit := core + axis * reach - curl
		var control := core + curl
		var edge := _quad(entry, control, exit, slice)
		var blade := (axis * reach + curl * (2.0 - 4.0 * slice)).normalized()
		var span := 1.53 + .98 * smoothstep(.0, .47, slice)
		var broad := 1.67 * span
		var x := UP.cross(blade).normalized().rotated(blade, i * .8 - .84 * t)
		# dao 的反曲刀尖偏在局部 -X，刀尖与金色刃线共用同一世界坐标。
		var center := edge - blade * (.5 * span) + x * (.079 * broad)
		var tint := STEEL.lerp(SILVER, smoothstep(.0, .31, slice))
		v.prop("dao", center, Basis(x * broad, blade.cross(x) * broad, blade * span), tint, light * _fade(t, .47))
		if lifting:
			v.ribbon(edge - blade * (span * .72), edge, .19 + .21 * slice, GILT, .81 * u, 0, u)
			continue
		var prev := edge
		for j in range(1, 5):
			var f := float(j) * .25
			var along := maxf(.0, slice - f * (.73 - .42 * t))
			var trail := _quad(entry, control, exit, along)
			v.ribbon(prev, trail, .46 - .24 * f, GILT, .88 * _fade(t, .42), 6, t)
			if j < 3:
				v.line(trail, prev, .083, SILVER, .81 * _fade(t, .31), 1.33)
			prev = trail
		if elapsed < .0:
			continue
		var flight := minf(1., t / .717)
		var skid := maxf(.0, (t - .717) / .283)
		var hop := 4. * skid * (1. - skid)
		var travel := (-d + across * .23).normalized()
		var ground:Vector3 = v.ground(core + travel * (2.67 * flight + .28 * _out(skid)), .065)
		var turn := (i - 2.) * (1. - flight) + TAU * flight + .53 * hop
		var face := UP * cos(turn) + travel * sin(turn)
		var ridge := travel * cos(turn) - UP * sin(turn)
		var height := (1. - flight) * (1.31 + 2.71 * flight) + .16 * hop
		var chip := ground + UP * (height + .123 * absf(sin(turn)))
		_plate(v, "scale", chip, face, ridge, .33, GOLD, _fade(t, .71))
		var tangent := travel * 2.67 + UP * (1.4 - 5.42 * flight)
		v.line(chip - tangent.normalized() * .64, chip, .043, GILT, _fade(flight, .57), 1.3)
	if lifting:
		return
	if u < .47:
		v.burst(core, e.dir, 2.24, GOLD, u / .47, 6, 0)
		v.glow(core, .57, IVORY, .79 * _fade(u / .47), 1.41)
	if u > .19:
		var f := (u - .19) / .81
		var mid:Vector3 = core.lerp(e.hand, .58) - e.side * 1.37 + UP * .92
		var p := _quad(core, mid, e.hand, f)
		var prev := _quad(core, mid, e.hand, maxf(.0, f - .21))
		var a := _fade(u, .62)
		v.ribbon(prev, p, .21 + .27 * sin(PI * f), CRIMSON, a, 3, f)
		v.line(prev, p, .057, ROSE, a, 1.21)

# 关胜。浪头用上涌、前扑、重力回落三个分量，飞沫单独脱离浪脊。
func _studio_breaker(v, e, u:float) -> void:
	var center:Vector3 = e.pos.lerp(e.target, .57)
	if e.phase == "cast":
		var arm:Vector3 = (e.dir + UP * (.39 - .71 * u)).normalized()
		var edge:Vector3 = e.hand + arm * .67
		v.item("glaive", edge - arm * .49, arm, .98, JADE, .41 * _out(u), -.91)
		for s:float in [-1., 1.]:
			var base:Vector3 = center + e.side * (.38 * s) - e.dir * .29 + UP * .16
			var lip:Vector3 = center + e.side * (.095 * s) + UP * (.14 + .19 * u)
			_bend(v, base, base + e.dir * .54 + UP * .12, lip, .17, WAVE, .75 * u, 2, u, 3)
		v.ribbon(edge, edge - arm * .43, .13, WAVE, u, 2, u)
		return
	if e.phase != "release":
		return
	for i in 3:
		var h := float(i) - 1.
		var delay := .042 * absf(h) + .018 * h
		var t := clampf((u - delay) / (1. - delay), .0, 1.)
		var a := _fade(t, .56)
		var d := _radial(e, h * .63)
		var side := d.cross(UP)
		var surge := _out(t / .31)
		var plunge := smoothstep(.24, .71, t)
		var rise := 4. * t * (1. - t)
		var height := (1.01 - .34 * absf(h)) * (.49 * rise + .64 * surge * _fade(t, .38))
		var base:Vector3 = center + e.side * (.294 * h) - d * .37 + UP * .089
		var front := base + d * (.18 * surge + .43 * plunge)
		v.tides.breaker(front, d, .48 - .14 * absf(h), .34, height, .14, e.age, e.seed * TAU + i * 2.7, SWELL, .94 * a)
		var lip := front + UP * (.86 * height) + d * (.062 + .073 * plunge)
		v.ribbon(base - d * .14, front + d * .33, .48, SEA, .63 * a, 2, t)
		v.puff(lip, .27 + .16 * surge, WAVE, .62 * a, 2, t)
		for j in 3:
			var f := clampf(t * 1.21 - .052 * j, .0, 1.)
			if f <= .0 or f >= 1.:
				continue
			var drift := d * (.54 + .092 * j) + side * ((j - 1. + .21 * h) * .17)
			var peak := 1.17 - absf(h) * .42 + .14 * sin(i * 5.77 + j * 2.41)
			var p := base + drift * f + UP * (4. * peak * f * (1. - f))
			var falling := (drift + UP * (4. * peak * (1. - 2. * f))).normalized()
			v.line(p - falling * (.19 - .073 * f), p, .037 - .014 * f, FOAM, _fade(f, .82), 1.14)
			v.glow(p, .084 - .039 * f, WAVE, _fade(f, .89), 1.19)

# 刃背反翘，刀尖落在局部负 X 侧。蓄力结束和击发首帧共用一副握姿。
func _moon_edge(v, e, wind:float, recovery:float) -> void:
	var fall := smoothstep(.22, 1.0, wind)
	var turn := _radial(e, -.93 + .93 * fall + .32 * recovery)
	var pitch := .67 + .39 * sin(PI * wind) - 1.05 * fall + .24 * recovery
	var shaft := turn * cos(pitch) + UP * sin(pitch)
	var flank := UP.cross(turn)
	var edge := flank * cos(-1.18) + shaft.cross(flank) * sin(-1.18)
	var mid:Vector3 = e.hand + shaft * (.274 * 2.56)
	var tip := mid + shaft * 1.28 - edge * .281
	var belly := mid + shaft * .88 + edge * .274
	var a := _out(wind) * (1.0 - recovery)
	v.prop("glaive", mid, Basis(edge * 3.425, shaft.cross(edge) * 3.425, shaft * 2.56), JADE, a)
	v.ribbon(tip, belly, .31, WAVE, a, 2, .78 * wind + .22 * recovery)

func _breaker(v, e, u:float) -> void:
	if e.studio:
		_studio_breaker(v, e, u)
		return
	if e.phase == "cast":
		_moon_edge(v, e, u, .0)
		for s:float in [-1.0, 1.0]:
			var aim := _radial(e, s * .85)
			var source:Vector3 = v.ground(e.target + e.side * (s * e.r * (.63 - .35 * u)) - aim * 1.27, .18)
			var lip:Vector3 = v.ground(e.target - e.dir * 1.27 + e.side * (s * .26), .16 + .37 * u)
			_bend(v, source, source + e.dir * 2.43, lip, .54 + .35 * u, WAVE, .74 * u, 2, u, 3)
		return
	if e.phase != "release":
		return
	if u < .181:
		_moon_edge(v, e, 1.0, smoothstep(.0, .181, u))
	for i in 3:
		var h := float(i) - 1.0
		var delay := .042 * absf(h) + .018 * h
		var t := clampf((u - delay) / (1.0 - delay), .0, 1.0)
		var a := _fade(t, .56)
		var d := _radial(e, h * .85)
		var side := d.cross(UP)
		var base:Vector3 = v.ground(e.target + e.side * (h * e.r * .28) - d * 1.27, .11)
		var rise := 4.0 * t * (1.0 - t)
		var surge := _out(t / .31)
		var height := .37 * (1.0 - surge) + (4.41 - 1.09 * absf(h)) * (.49 * rise + .64 * surge * _fade(t, .38))
		var wash:Vector3 = v.ground(e.target + d * e.r * (.14 + .63 * _out(t)), .12)
		# 波腹向后蓄力，浪尖超过最高点才前扑。两侧的浪花错开半拍。
		var curl := base
		var plunge := smoothstep(.24, .71, t)
		var pitch := .64 + surge * (.86 + .2 * h) + 1.13 * t
		v.puff(base + d * .53 + UP * (.27 * height), 2.54 + .85 * surge, SEA, .68 * a, 1, t)
		for j in range(1, 8):
			var f := float(j) / 7.0
			var angle := f * (1.69 + .58 * surge + .71 * plunge)
			var surge_x := pitch * (1.0 - cos(angle)) - .82 * sin(1.56 * angle)
			var fold := side * (sin(3.41 * f) * (.41 + .29 * h) + .39 * h * f)
			var front := base + d * surge_x + fold + UP * (height * sin(angle) + (wash.y - base.y) * .65 * f * plunge)
			var dye := SEA.lerp(WAVE, f * f)
			v.ribbon(curl, front, (2.09 - 1.14 * f) * (1.0 - .13 * absf(h)), dye, (.61 + .18 * f) * a, 2, t)
			curl = front
		v.puff(curl, 1.13 + .72 * t, WAVE, .65 * a, 2, t)
		v.ribbon(base.lerp(wash, t), wash, 1.82 + t * .77, SEA, .58 * a, 2, t)
		for j in 3:
			var f := clampf(t * 1.21 - .052 * j, .0, 1.0)
			if f <= .0 or f >= 1.0:
				continue
			var fling := d * (3.16 + .72 * j) + side * (j - 1.0 + .21 * h) * 1.61
			if f > .54:
				var landing:Vector3 = v.ground(base + fling, .065)
				fling.y = (landing.y - base.y) * smoothstep(.54, .91, f)
			var peak := 5.16 - absf(h) + .86 * sin(i * 5.77 + j * 2.41)
			var p := base + fling * f + UP * (4.0 * peak * f * (1.0 - f))
			var fall := (fling + UP * (4.0 * peak * (1.0 - 2.0 * f))).normalized()
			v.line(p - fall * (.48 - .17 * f), p, .089 - .031 * f, FOAM, _fade(f, .82), 1.14)
			var spark := smoothstep(.117, .181, u) if j == 2 and i != 1 else 1.0
			v.glow(p, .156 - .077 * f, WAVE, _fade(f, .89) * spark, 1.26)

# 先让刀锋贯穿整个命中区。后涌的水面沿同一弧线翻卷，转身或目标退场都不拖走浪头。
func _crescent_tide(v, e, u:float) -> void:
	var reach := float(e.fx.tide_reach) / 16.
	var half := deg_to_rad(float(e.fx.tide_angle) * .5)
	var rise := _out(u / .37)
	var fall := _fade(u,.28)
	var crest := reach * (.70 + .26 * rise + .035 * u)
	var body := (.68 + .50 * sin(PI * rise * .79)) * (.4 + .6 * fall)
	var breadth := reach * (.32 - .16 * rise)
	var seed:float = e.seed * TAU
	v.tides.crescent(e.origin,e.dir,crest,half,breadth,body,e.age,seed,Color("0c8388"),fall)
	v.tides.crescent(e.origin,e.dir,crest * (.43 + .33 * rise),half*.94,breadth*.86,
			body*.46,e.age,seed+3.83,Color("249eae"),.71*_fade(u,.12))
	# 最外沿是短促的青白刀光。细弧在第一拍就到达最远受击者，随后并入浪唇。
	var flash := 1. - smoothstep(.04,.51,u)
	if flash>.0:
		var prev := Vector3.ZERO
		for j in 25:
			var f := j / 24.
			var weight := sin(PI * f)
			var ray := _radial(e,(2.*f-1.)*half)
			var p:Vector3 = v.ground(e.origin + ray * (reach - .12*weight), .16 + (.24+.54*rise)*weight)
			if j>0:
				var strength := sin(PI*(f-1./48.))
				v.ribbon(prev,p,.16+.28*strength,FOAM,flash*(.46+.54*strength),2,u)
			prev = p
	# 成簇水珠沿浪尖迸开，着地即散。固定角度与相位，不在渲染帧抽随机数。
	for i in 15:
		var f := (i + .5 + .27*sin(i*2.67)) / 15.
		var start := .027 + .09*f + .04*sin(i*5.62)
		var t := (u-start)/(.56+.17*cos(i*3.24))
		if t<=.0 or t>=1.:continue
		var ray := _radial(e,(f*2.-1.)*half)
		var near := reach * (.70 + .26 * _out(start/.37))
		var drift := ray * (reach-near) + UP.cross(ray)*(.48+.24*cos(i*1.9))
		var height := .5+.48*(1.+sin(i*2.26))
		var p:Vector3 = v.ground(e.origin+ray*near+drift*t,.09+.59*(1.-t)+4.*height*t*(1.-t))
		var tangent := (drift+UP*(4.*height*(1.-2.*t)-.59)).normalized()
		var alpha := smoothstep(.0,.14,t)*_fade(t,.62)*fall
		v.line(p-tangent*(.11+.17*(1.-t)),p,.048,FOAM,alpha,1.1)
		if i%3==0:v.glow(p,.11,FOAM,alpha,1.1)

func _undertow(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var practice:bool = e.trigger == "learn"
	if not practice and e.fx.has("tide_reach"):
		_crescent_tide(v,e,u)
		if e.studio:return
	var sweep := _out(u / .82)
	var a := sin(PI * u) if practice else _fade(u, .36)
	var grip:Vector3 = e.hand
	var hit:Vector3 = e.target + UP * e.aim_height
	var primary:Vector3 = e.dir
	var toward := hit - grip
	var slant := .0
	if not practice and toward.length_squared() > .01:
		slant = clampf(toward.y / toward.length(), -.61, .32)
		toward.y = .0
		if toward.length_squared() > .01:
			primary = toward.normalized()
	var turn := -1.34 + 2.43 * sweep if practice else .99 * sweep
	var d := primary.rotated(UP, -turn)
	var axis := (d + UP * (slant - .09 - .14 * sweep)).normalized()
	var edge := UP.cross(d).rotated(axis, -.18)
	var center := grip + axis * (.274 * 2.53)
	var tip := center + axis * 1.265 - edge * (.082 * 3.5673)
	var belly := center + axis * (.343 * 2.53) + edge * (.08 * 3.5673)
	v.prop("glaive", center, Basis(edge * 3.5673, axis.cross(edge) * 3.5673, axis * 2.53), JADE, .87 * a)
	var prev := tip
	var back := minf(1.81, 2.43 * sweep) if practice else .69 + .87 * sweep
	var wing := tip - grip
	for j in range(1, 7):
		var f := float(j) / 6.0
		var trail := grip + wing.rotated(UP, back * f) * (1. - .21 * f) + UP * (.19 * f)
		v.ribbon(prev, trail, .48 - .22 * f, WAVE, a * (.87 - .39 * f), 2, u)
		prev = trail
	v.line(belly, tip, .074, GILT, a, 1.26)
	if practice:
		return
	# 水珠从命中处沿扫刀切线飞出，脱刃后不再绕着正在回收的手腕打转。
	for i in 4:
		var t := (u - i * .067) / (.64 + .05 * i)
		if t < .0 or t >= 1.24:
			continue
		var offset := _radial(e, 1.09 - .31 * i) * (1.42 - .145 * i)
		var fall:Vector3 = v.ground(hit + offset, .084)
		if t >= 1.:
			# 先落下的重水珠触地分为两瓣，细水珠在半空散开。
			if i < 2:
				var split := (t - 1.) / .24
				v.burst(fall, offset, .48, FOAM, split, 2, 2)
			continue
		var rise := .69 + .21 * i
		var p := hit.lerp(fall, t) + UP * (rise * t * (1. - t))
		var tangent := fall - hit + UP * (rise * (1. - 2. * t))
		v.line(p, p - tangent * .137, .072, WAVE, _fade(t, .63) * a, 1.11)
		v.glow(p, .181 - .019 * i, FOAM, _fade(t, .71) * a, 1.08)

func _mooring(v, e, u:float) -> void:
	if e.phase != "cast" and e.phase != "release":
		return
	var cast:bool = e.phase == "cast"
	var bearing := _radial(e, .84)
	var left:Vector3 = v.ground(e.target - bearing * .97, .12)
	var right:Vector3 = v.ground(e.target + bearing * 1.03, .12)
	var a := _out(u) if cast else _fade(u, .57)
	var sink := .0 if cast else _out(u / .17)
	var erect := smoothstep(.0, 1., u) if cast else 1.
	var tilt := 1.08 * erect + .28 * sink
	var normal:Vector3 = UP * cos(tilt) + e.dir * sin(tilt)
	var spine:Vector3 = UP * sin(tilt) - e.dir * cos(tilt)
	var gate := left + UP * (.11 + .67 * erect + .17 * sink)
	_plate(v, "tablet", gate, normal, spine, 1.3, BRONZE, a)
	if cast:
		# 刀落的一侧先泛白，铜牌从对岸斜立。两端都落在要津范围内。
		v.ribbon(left, left.lerp(right, _out(u)), .17 + .41 * u, WAVE, .72 * u, 2, u)
		v.glow(gate + spine * .21, .21, CELADON, u, 1.24)
		return
	v.ribbon(gate - spine * .64, gate + spine * .49, .37, JADE, a * .76, 6, u)
	var kick := sin(24.8 * u) * _fade(u / .5, .0)
	var blade:Vector3 = -(UP + e.dir * .22 + e.side * (.34 - .26 * sink + .11 * kick)).normalized()
	var edge := blade.cross(UP.cross(blade).normalized())
	var point := right + UP * (.12 * (1. - sink) + .078 * kick)
	var mid := point - blade * 1.385 + edge * (.082 * 2.77)
	v.prop("glaive", mid, Basis(edge * 2.77, blade.cross(edge) * 2.77, blade * 2.77), JADE, .87 * a)
	v.ribbon(point, mid + blade * .61, .28, FOAM, a, 2, u)
	var root:Vector3 = e.target + UP * .17
	var departed:bool = e.origin.distance_squared_to(e.target) > .09
	var eddy:Vector3 = e.origin + UP * .13
	var axis := _radial(e, 5.3 * u) * (1.89 - 1.21 * u)
	var spread:float = e.r * .89 * _out(u / .53)
	for s:float in [-1.0, 1.0]:
		# 仅看见落点时框架令 origin = target，不在落点叠画旧位回涡。
		if departed:
			var prev := eddy + axis * s
			for j in range(1, 6):
				var f := float(j) / 5.0
				var turn := eddy + axis.rotated(UP, f * 3.64) * (s * (1.0 - .78 * f))
				v.ribbon(prev, turn, .79 - .33 * f, SEA, .78 * a, 2, u)
				prev = turn
		var wake:Vector3 = v.ground(root + e.side * (.49 * s) - e.dir * (1.14 + .76 * u), .17)
		v.ribbon(wake - e.dir * (1.45 - .71 * u), wake + e.dir * 1.07, .49, WAVE, .62 * a, 2, u)
		var flank:Vector3 = v.ground(root + e.side * s * spread, .17)
		_bend(v, point, flank - e.dir * .71 + UP * (.42 + .16 * kick), flank + e.dir * .77, .5, WAVE, .87 * a, 2, u, 3)
		v.puff(flank, .58 + .49 * u, FOAM, .61 * a, 2, u)
	if u < .29:
		v.burst(right, UP, 1.47, FOAM, u / .29, 4, 2)

# 幽舸。船艏过结算点，短距离施放时从侧后方切入，让出施法者的坐骑。
# 水床独立于船体，不随横摇倾倒。入水、吃浪、散帆后仍保留一小段回流。
const HULL_JADE := Color(.29, 1.14, 1.08)
const CHANNEL := Color("144d66")
const SWELL := Color("1695ab")
const MIST := Color("71dfd4")

# 演武台把水道放到持刀手另一侧。船舷、桨叶、帆桁和舰旗全按同一根龙骨定尺。
func _studio_ship(v, e, t:float) -> void:
	var casting:bool = e.phase == "cast"
	if not casting and e.phase != "release":
		return
	var u := .0 if casting else t
	var rise := smoothstep(.14, 1., t) if casting else 1.
	var flood := smoothstep(.0, .77, t) if casting else 1.
	var flow := .23 * t if casting else .23 + .77 * t
	var contact := _out(u / .119)
	var plunge := smoothstep(.43, .97, u)
	var travel := -.73 + .17 * rise + .19 * contact + .89 * u - .13 * u * u
	var water := flood * _fade(u, .705)
	var a := rise * _fade(u, .43)
	var span := 1.48
	var course:Vector3 = e.dir
	var starboard := UP.cross(course)
	var strike:Vector3 = e.pos.lerp(e.target, .19) + DAIS_X * .34 + DAIS_Z * .13 + UP * .13
	var surface := strike + course * (travel * span)
	var ram := surface + course * (.487 * span)
	var wake := surface - course * (.417 * span)
	var pitch := .112 * (1. - contact) - .072 * sin(u * PI * 2.97) + .126 * plunge
	var d := (course * cos(pitch) + UP * sin(pitch)).normalized()
	var right := starboard.rotated(d, .057 * sin(10.68 * u) * _fade(u, .67))
	var up := d.cross(right)
	var hull := surface + UP * span * (.019 - .051 * (1. - contact) - .13 * plunge - .12 * (1. - rise))
	var yaw := -.44 + .12 * sin(6.83 * u)
	var billow := (.47 + .53 * contact) * (1. - .71 * plunge)
	var normal := d.rotated(up, yaw)
	var yard := (-right).rotated(up, yaw)
	var height := .394 * span * (.39 + .39 * rise + .22 * contact - .38 * plunge)
	var sail := hull + up * ((.541 - .087 * plunge) * span - .5 * height) - normal * (.038 * span * billow)
	var mast := hull + up * (.587 * span)
	var solidity := (.61 + .071 * contact - .17 * smoothstep(.23, .57, u)) * a
	v.prop("warhull", hull, Basis(right * span, up * span, d * span), HULL_JADE, solidity)
	v.prop("junk_sail", sail, Basis(yard * span * .45, normal * span * .45 * billow, up * height), HULL_JADE, .96 * solidity)
	var knot := mast - d * .19 + up * (.043 * sin(flow * 14.5)) + right * .04
	v.ribbon(mast, knot, .059, MIST, .91 * a, 6, flow)
	v.ribbon(knot, knot - d * .23 + up * (.043 * sin(flow * 16.6 - 1.2)), .039, GHOST, a, 4, flow)
	v.line(hull + up * (.11 * span), mast, .016, MIST, .52 * a, .91)
	var top := sail + up * height * .433
	v.ribbon(top - yard * .112 * span, top + yard * .171 * span + up * .056 * height, .043, GHOST, .54 * a, 4, flow)
	# 水道锁在台面，船体可以独立侧倾。两边的白沫由船首向后翻，尾浪晚于硬帆退去。
	var nose := ram + course * .126
	var rear := wake - course * (.049 + .22 * flow)
	v.ribbon(rear, nose, .62, CHANNEL, .84 * water, 4, flow)
	v.ribbon(nose, rear, .49, SEA, .78 * water, 2, flow)
	for s:float in [-1., 1.]:
		var flank := right * s
		var side := starboard * s
		var eye := hull + (d * .407 + flank * .068 + up * .091) * span
		var rail := hull + (flank * .149 + up * .073) * span
		var aft := hull + (flank * .118 - d * .405 + up * .104) * span
		v.line(eye + d * .025, eye - d * .093 + up * .019, .023, GHOST, .88 * a, 1.17)
		v.ribbon(eye, rail + d * .078, .047, MIST, .62 * a, 4, flow)
		v.ribbon(rail + d * .078, aft, .039, GHOST, .59 * a, 4, flow)
		var streamer := aft - course * (.22 + .17 * u) + UP * (.071 + .042 * sin(flow * 12.6 + s))
		v.ribbon(aft, streamer, .12, MIST, .46 * a, 4, flow)
		v.puff(streamer, .22 + .14 * u, MIST, .39 * a, 1, flow)
		for i in 4:
			var stroke := u * 9.61 - i * .23 - .73 * (1. - rise)
			var lock := hull + (flank * .143 + up * .088 + d * (.185 - .112 * i)) * span
			var shaft := (flank + d * (.56 * cos(stroke)) - up * (.39 + .19 * sin(stroke))).normalized()
			var blade := lock + shaft * (span * .207)
			var edge := up.cross(shaft).normalized().rotated(shaft, (.5 - .5 * sin(stroke)) * 1.17)
			v.item("club", lock + shaft * (span * .071), shaft, span * .224, HULL_JADE, solidity * 1.13)
			v.prop("scale", blade, Basis(edge * .096, shaft.cross(edge) * .081, shaft * .16), HULL_JADE, solidity * 1.16)
			var wet := (1. - smoothstep(.0, .07, blade.y - surface.y)) * (1. - smoothstep(.19, .59, plunge))
			if wet > .01:
				var splash := Vector3(blade.x, surface.y + .035, blade.z)
				v.ribbon(splash + course * .05, splash - course * (.099 + .065 * wet), .083, WAVE, .73 * wet * a, 2, flow)
		var pressure := contact * (1. - plunge)
		var crest := ram + side * (.19 + .16 * pressure) - course * .15 + UP * (.039 + .19 * pressure)
		var belly := surface + side * (.34 + .13 * pressure)
		var tail := rear + side * (.31 + .082 * sin(flow * 6.33 + s))
		v.ribbon(nose, crest, .22, SWELL, .91 * water, 2, flow)
		v.ribbon(crest, belly, .17, FOAM, .81 * water, 2, flow)
		v.ribbon(belly, tail, .33, SEA, .86 * water, 2, flow)
		v.ribbon(rail - up * .11, tail - side * .13, .25, SWELL, .73 * water, 2, flow)
		v.puff(crest, .31 + .096 * contact, WAVE, .79 * water, 2, flow)
		v.puff(tail, .22 + .147 * plunge, SEA, .54 * water, 2, flow)
		if u > .0 and u < .76:
			var splash := strike + side * (.11 + .33 * contact)
			v.ribbon(strike, splash, .19, WAVE, .81 * _fade(u / .53, .29), 2, flow)
			for i in 4:
				var seed_angle:float = i * 2.41 + s * 1.17 + e.seed * 3.6
				var f := clampf((u - .026 * i) / (.51 + .108 * cos(seed_angle)), .0, 1.)
				var drift := side * (.27 + i * .093) + course * (.17 + .34 * sin(seed_angle))
				var h := .28 + .115 * sin(seed_angle + 1.34) + .021 * i
				var drop := strike + side * .11 + drift * f + UP * ((.079 + 4. * h * f) * (1. - f))
				var axis := (drift + UP * (4. * h * (1. - 2. * f) - .079)).normalized()
				v.ribbon(drop - axis * (.063 + .059 * (1. - f)), drop, .042, FOAM, .88 * sin(PI * f), 2, f)
				v.line(drop - axis * .061, drop, .016, GHOST, .73 * sin(PI * f), 1.06)

func _warship(v, e, u:float) -> void:
	if e.studio:
		_studio_ship(v, e, u)
		return
	var span:float = clampf(e.r * .552, 6.74, 10.3)
	var distance:float = e.origin.distance_to(e.target)
	var slant := lerpf(.53, .19, smoothstep(span * .66, span * 1.36, distance))
	var course := _radial(e, slant)
	if e.phase == "cast":
		var rise := smoothstep(.14, 1.0, u)
		var flood := smoothstep(.0, .77, u)
		_ship_frame(v, e, span, course, .0, rise, flood, .23 * u)
	elif e.phase == "release":
		_ship_frame(v, e, span, course, u, 1.0, 1.0, .23 + .77 * u)

func _ship_frame(v, e, span:float, course:Vector3, u:float, rise:float, flood:float, flow:float) -> void:
	if flood <= .002:
		return
	var contact := _out(u / .119)
	var plunge := smoothstep(.43, .97, u)
	# warhull 的铜撞角在局部 (0, .108, .5)，把俯仰后的投影对准命中点。
	var bite := .5 * cos(.112) - .108 * sin(.112)
	var forward := -.73 + (.73 - bite) * rise + .054 * contact + .95 * u - .13 * u * u
	var stern:Vector3 = v.ground(e.target - course * span * .73, .08)
	var shore:Vector3 = v.ground(e.target + course * span * .4, .08)
	var surface := stern.lerp(shore, (forward + .73) / 1.13)
	surface.y = lerpf(e.target.y + .08, surface.y, .37)
	var starboard := UP.cross(course)
	var water := flood * _fade(u, .705)
	var heel := (.057 * sin(10.68 * u) + .049 * sin(28.0 * u) * _fade(u / .49, .0)) * _fade(u, .67)
	var pitch := .112 * (1.0 - contact) - .072 * sin(u * PI * 2.97) + .126 * plunge
	var d := course * cos(pitch) + UP * sin(pitch)
	var right := starboard.rotated(d, heel)
	var up := d.cross(right)
	var ram := surface + (d * .5 + up * .108) * span
	ram.y = surface.y
	var wash := surface - course * (span * .417)
	var origin:Vector3 = e.target - course * (span * (1.31 - .28 * plunge))
	_keel_water(v, course, starboard, ram, wash, origin, span, contact, plunge, water, flow)
	# 甲板经过撞点时由水雾接管实体轮廓，缆绳与舷缘仍有逆光。
	var crossing := 1.0 - smoothstep(.02, .38, absf(forward))
	var a := _fade(u, .43) * rise
	var solidity := (.32 + .052 * contact - .153 * crossing) * a
	var hull := surface + UP * span * (.008 - .064 * (1.0 - contact) - .208 * plunge - .132 * (1.0 - rise))
	var snap := maxf(.0, u - .047)
	var lag := sin(22.1 * snap) * _fade(snap / .59, .0)
	var yaw := -.44 + .12 * sin(6.83 * u) + lag * .105
	var billow := (.47 + .53 * _out(snap / .147) + lag * .19) * (1.0 - .71 * plunge)
	var normal := d.rotated(up, yaw)
	var yard := (-right).rotated(up, yaw)
	var height := .394 * span * (.39 + .39 * rise + .22 * contact - .38 * plunge)
	var sail := hull + up * ((.541 - .087 * plunge) * span - .5 * height) - normal * (.038 * span * billow)
	var mast := hull + up * (.587 * span)
	if solidity > .008:
		v.prop("warhull", hull, Basis(right * span, up * span, d * span), HULL_JADE, solidity)
		v.prop("junk_sail", sail, Basis(yard * span * .45, normal * span * .45 * billow, up * height), HULL_JADE, solidity * 1.22)
		var knot := mast - d * .96 + up * (.19 * sin(flow * 14.5)) + right * .19
		v.ribbon(mast, knot, .23, MIST, .93 * a, 6, flow)
		v.ribbon(knot, knot - d * 1.15 + up * (.19 * sin(flow * 16.6 - 1.2)), .16, GHOST, a, 4, flow)
		v.line(hull + up * (.11 * span), mast, .047, MIST, .42 * a, .91)
		var top := sail + up * height * .433
		v.ribbon(top - yard * .112 * span, top + yard * .171 * span + up * .056 * height, .17, GHOST, .56 * a, 4, flow)
	for s:float in [-1.0, 1.0]:
		var flank := right * s
		if solidity > .008:
			var eye := hull + (d * .407 + flank * .068 + up * .091) * span
			var rail := hull + (flank * .149 + up * .073) * span
			var aft := hull + (flank * .118 - d * .405 + up * .104) * span
			v.line(eye + d * .12, eye - d * .49 + up * .086, .084, GHOST, .94 * a, 1.27)
			v.ribbon(eye, rail + d * .39, .19, MIST, .64 * a, 4, flow)
			v.ribbon(rail + d * .39, aft, .17, GHOST, .57 * a, 4, flow)
			var streamer := aft - course * (1.21 + 1.04 * u) + UP * (.33 + .21 * sin(flow * 12.6 + s))
			v.ribbon(aft, streamer, .55, MIST, .45 * a, 4, flow)
			v.puff(streamer, 1.12 + .73 * u, MIST, .37 * a, 1, flow)
			for i in 4:
				# 舷侧桨锁不动。划水时切入水面，回程翻桨。
				var t := u * 9.61 - i * .23 - .73 * (1.0 - rise) + .38 * contact
				var lock := hull + (flank * .143 + up * .088 + d * (.185 - .112 * i)) * span
				var stroke := sin(t)
				var shaft := (flank + d * (.56 * cos(t)) - up * (.365 + .235 * stroke)).normalized()
				var blade := lock + shaft * (span * .209)
				v.item("club", lock + shaft * (span * .071), shaft, span * .224, HULL_JADE, solidity * 1.28)
				# 推水时桨面竖立，回程时转平。桨叶后端与桨柄重合一小段。
				var feather := 1.37 * smoothstep(-.55, .81, stroke)
				var edge := up.cross(shaft).normalized().rotated(shaft, feather)
				v.prop("scale", blade, Basis(edge * .43, shaft.cross(edge) * .33, shaft * (.087 * span)), HULL_JADE, solidity * 1.28)
				var wet := (1.0 - smoothstep(.02, .31, blade.y + shaft.y * .0435 * span - surface.y)) * (1.0 - smoothstep(.19, .59, plunge))
				if wet > .01:
					var splash := Vector3(blade.x, surface.y + .13, blade.z)
					var churn := course * (.46 + .37 * wet) - flank * (.25 * wet)
					v.ribbon(splash + course * .22, splash - churn, .37, WAVE, .73 * wet * a, 2, flow)
		_prow_spray(v, e, ram, course, starboard * s, s, contact, plunge, water, flow, u)

# 深青色水床先漫过陆地，泡沫与水纹沿通道两边展开。尾端钉在经过的地面上。
func _keel_water(v, course:Vector3, right:Vector3, ram:Vector3, wash:Vector3, origin:Vector3, span:float, contact:float, plunge:float, water:float, flow:float) -> void:
	var head:Vector3 = v.ground(ram + course * (.93 + contact * .58), .115)
	var back:Vector3 = v.ground(origin, .085)
	var mid:Vector3 = v.ground(back.lerp(ram, .54), .11)
	var spread := span * (.19 + .071 * contact + .067 * plunge)
	var under := 2.24 + contact * .83
	v.ribbon(back, head, under, CHANNEL, .81 * water, 4, flow)
	v.ribbon(head, back, under * .81, SEA, .81 * water, 2, flow)
	for s:float in [-1.0, 1.0]:
		var side := right * s
		var narrow := head + side * spread * .27
		var belly:Vector3 = v.ground(mid + side * spread * .65, .12)
		var tail:Vector3 = v.ground(back + side * spread * (.73 + .089 * sin(flow * 6.33 + s)), .11)
		v.ribbon(narrow, belly, 2.07, CHANNEL, .76 * water, 4, flow)
		v.ribbon(belly, tail, 2.26, SEA, .74 * water, 4, flow)
		var curl := belly + side * (.49 + .18 * sin(5.32 * flow + s))
		var crest := tail + side * (.52 + .31 * contact)
		v.ribbon(narrow, curl, 1.87, SWELL, .97 * water, 2, flow)
		v.ribbon(curl, crest, 1.66, SEA, .9 * water, 2, flow)
		# 船艉越过之后，浪花先向外散开，再沉回中心水道。
		var fall := smoothstep(.56, .96, flow)
		var ridge := wash + side * spread * (1.26 + .24 * contact - .49 * fall) + UP * (.14 + .32 * contact * (1.0 - fall))
		v.ribbon(curl + course * .52, ridge, .83 + .23 * flow, WAVE, .88 * water, 2, flow)
		v.ribbon(ridge, crest - course * .49, .64 + .42 * fall, WAVE, .78 * water, 2, flow)
		v.puff(ridge, 1.34 + .83 * fall, SWELL, .63 * water, 2, flow)
		var eddy := tail.lerp(wash, .29) - side * (.29 * fall)
		v.ribbon(eddy + side * .49, eddy - course * 1.37 - side * .4, .68, MIST, .69 * water, 2, flow)
	v.puff(wash + UP * .15, 1.64 + 1.38 * plunge, SEA, .62 * water, 2, flow)

# 艏前有跟船翻滚的短浪，第二层飞沫只从真实撞点抛出一次。
func _prow_spray(v, e, ram:Vector3, course:Vector3, side:Vector3, s:float, contact:float, plunge:float, water:float, flow:float, u:float) -> void:
	var pressure := contact * (1.0 - plunge)
	var root := ram + side * .19 + UP * .07
	var lip := root + side * (.92 + .52 * pressure) - course * (.46 + .24 * pressure) + UP * (.16 + 1.12 * pressure)
	var crown := lip + side * (.45 + .31 * pressure) - course * .52 - UP * .16
	var trail := crown + side * .37 - course * (1.37 + pressure * .66) - UP * (.92 * pressure)
	var a := water * (1.0 - .7 * plunge)
	v.ribbon(root, lip, 1.13, SWELL, .96 * a, 2, flow)
	v.ribbon(lip, crown, .88, FOAM, .95 * a, 2, flow)
	v.ribbon(crown, trail, .84, WAVE, .83 * a, 2, flow)
	v.ribbon(root - course * .39, trail, 1.53, SEA, .83 * a, 2, flow)
	v.puff(lip, .71 + .82 * pressure, WAVE, .81 * a, 2, flow)
	if u <= .0 or u >= .76:
		return
	var strike:Vector3 = e.target + UP * .14
	var pulse := _fade(u / .53, .29)
	var surge := strike + side * (.49 + 1.59 * contact) + UP * (.14 + .74 * pressure * pulse)
	v.ribbon(strike, surge, .76, WAVE, .81 * pulse, 2, flow)
	v.puff(surge, .61 + .83 * contact, FOAM, .62 * pulse, 2, flow)
	for i in 4:
		var seed_angle:float = i * 2.41 + s * 1.17 + e.seed * 3.6
		var f := clampf((u - .026 * i) / (.51 + .108 * cos(seed_angle)), .0, 1.0)
		if f <= .0 or f >= 1.0:
			continue
		var drift := side * (1.73 + i * .48) + course * (1.07 + 2.16 * sin(seed_angle))
		var h := 1.18 + .56 * sin(seed_angle + 1.34) + .14 * i
		if f > .57:
			var land:Vector3 = v.ground(strike + side * .71 + drift, .09)
			drift.y = (land.y - strike.y) * smoothstep(.57, .91, f)
		var p := strike + side * .71 + drift * f + UP * ((.33 + 4.0 * h * f) * (1.0 - f))
		var axis := (drift + UP * (4.0 * h * (1.0 - 2.0 * f) - .33)).normalized()
		var spray := sin(PI * f)
		v.ribbon(p - axis * (.27 + .36 * (1.0 - f)), p, .14 + .07 * spray, FOAM, .93 * spray, 2, f)
		v.line(p - axis * .22, p, .043, GHOST, .79 * spray, 1.06)

# 秦明。电弧的折点与分枝由事件种子固定，亮度按导通、回击、余辉衰减。
func _branches(v, e, u:float) -> void:
	var casting:bool = e.phase == "cast"
	if not casting and e.phase != "release":
		return
	var wind := u if casting else 1.0
	var follow := .0 if casting else _out(u / .31)
	var yaw := _radial(e, -.42 * (1.0 - wind) + .083 * follow)
	var pitch := .295 + .44 * sin(PI * wind) + .15 * (1.0 - wind) - .16 * follow
	var shaft := yaw * cos(pitch) + UP * sin(pitch)
	var x := UP.cross(yaw).rotated(shaft, .73 * wind + .12 * follow)
	var y := shaft.cross(x)
	var center:Vector3 = e.hand + shaft * (.341 * 1.54)
	var pole := center + shaft * .77
	var a := _out(u) if casting else _fade(u, .36)
	v.prop("mace", center, Basis(x * 1.9712, y * 1.9712, shaft * 1.54), STEEL, a)
	if casting:
		# 棒头四排铁刺隔行错开半齿。三股游离电从不同刺尖收向顶钉。
		for i in 3:
			var row := i + 1
			var angle := (4 * i + row) * PI / 6.0
			var spoke := x * cos(angle) + y * sin(angle)
			var tip := center + shaft * ((.137 + .078 * row) * 1.54) + spoke * (.159 * 1.9712)
			var p := tip + (spoke * .72 + shaft * .36) * (1.0 - wind)
			v.ribbon(p, pole, .23, CURRENT, u, 5, u)
			v.glow(p, .14 * (1.0 + .21 * sin(15.7 * u + angle)), SILVER, u, 1.24)
		return
	v.ribbon(e.hand, pole, .32, CURRENT, .85 * a, 5, u)
	for s:float in [-1.0, 1.0]:
		var tine := pole + x * (.52 * s) + y * (.41 + .17 * s)
		v.ribbon(tine, pole, .23, BLUE, .86 * _fade(u / .55), 5, u)
	v.glow(pole, .46, SILVER, .81 * _fade(u, .21), 1.44)
	if e.points.is_empty():
		return
	# 首个目标可在选点之外。只在短距把引雷接到手中，远端从目标上方接天电。
	var first := Steel.chest(e, 0)
	var prev:Vector3 = pole if pole.distance_squared_to(first) < 100.0 else first - e.dir * .74 + UP * 2.61
	var charge := 1.0
	var falloff := clampf(float(e.fx.get("falloff", .85)), .15, 1.0)
	for i:int in e.points.size():
		var delay := .037 * i
		if u < delay:
			break
		var hit := Steel.chest(e, i)
		var t := minf((u - delay) / .83, 1.0)
		# 拐向取自该跳的两端。击穿之后银白的回击沿原电道向前一跳倒灌。
		var lateral := (hit - prev).cross(UP)
		var length := lateral.length()
		var sign_y := -1.0 if i % 2 else 1.0
		var bend := lateral * (sign_y * minf(.16, .83 / maxf(.001, length)))
		var joint := prev.lerp(hit, .39) + bend * .56 + UP * (.44 + .24 * charge)
		var fork := prev.lerp(hit, .72) - bend * .64 - UP * .14
		var spark := _fade(t / .26, .0) + .59 * (1.0 - smoothstep(.0, .17, absf(t - .37)))
		var flare := _fade(t, .34) * (.59 + .41 * spark)
		var back := smoothstep(.0, .31, t)
		v.ribbon(prev, joint, .49 * charge, CURRENT, flare * (.72 + .28 * back), 5, t)
		v.ribbon(joint, fork, .44 * charge, BLUE, flare, 5, t)
		v.ribbon(fork, hit, .36 * charge, CURRENT, flare, 5, t)
		v.line(fork.lerp(joint, maxf(.0, back - .46)), fork.lerp(joint, minf(1.0, back + .54)), (.051 + .033 * spark) * charge, SILVER, flare, 1.4)
		v.ribbon(joint, joint + bend + UP * (.39 * charge), .18 * charge, CURRENT, .76 * flare, 5, t)
		v.glow(hit, (.43 + .21 * spark) * charge, SILVER, flare, 1.51)
		v.puff(hit - UP * .41, (.75 + .47 * back) * charge, CURRENT, .49 * flare, 5, t)
		prev = hit
		charge *= falloff

func _studio_strike(v, e, u:float) -> void:
	var root:Vector3 = e.pos.lerp(e.target, .72) + UP * .116
	var top := root + UP * 2.49 - DAIS_Z * .18
	var joint:Vector3 = root + UP * 1.14 + DAIS_X * (.31 - e.seed * .52)
	if e.phase == "cast":
		var leader := top.lerp(joint, u * .97)
		v.puff(top, .65 + .21 * u, INK, .67 * u, 1, u)
		v.ribbon(top, leader, .11, BLUE, .87 * u, 5, u)
		for s:float in [-1., 1.]:
			var start := root + DAIS_X * (.37 * s)
			var end := start.lerp(joint, u * .69)
			v.ribbon(start, end, .077, CURRENT, .82 * u, 5, u)
			v.glow(end, .096, SILVER, u, 1.14)
		return
	if e.phase != "release":
		return
	var a := _fade(u, .19)
	var recoil := exp(-u * 4.19) + .31 * exp(-absf(u - .24) * 18.)
	var high := top.lerp(joint, .56) - DAIS_X * .11
	var low := joint.lerp(root, .38) - DAIS_X * .14
	var prev := top
	for p:Vector3 in [high, joint, low, root]:
		v.ribbon(prev, p, .19 + .16 * recoil, CURRENT, .89 * a, 5, u)
		v.line(prev, p, .041 * recoil, SILVER, .91 * a, 1.39)
		prev = p
	v.glow(root + UP * .19, .19 + .29 * recoil, SILVER, a, 1.31)
	for s:float in [-1., 1.]:
		var branch := high + DAIS_X * (.36 * s) - UP * .23
		v.ribbon(high, branch, .13, BLUE, .77 * a, 5, u)
		v.ribbon(branch, branch - UP * .37 + DAIS_Z * s * .15, .069, CURRENT, .69 * a, 5, u)
	for i in 5:
		var d := _radial(e, i * 1.257 + e.seed * 1.89)
		var toe := root + d * (.34 + .14 * sin(4.63 * i))
		var split := root.lerp(toe, .57) + d.cross(UP) * .084
		v.ribbon(root, split, .14, INK, .89 * _fade(u, .68), 4, u)
		v.ribbon(split, toe, .081, EARTH, .85 * _fade(u, .68), 4, u)
		v.line(split, toe, .027, GOLD, .81 * a, 1.21)
		v.puff(toe + UP * (.11 + .43 * u), .19 + .31 * u, EARTH, .48 * _fade(u, .52), 1, u)
		v.item("chunk", toe + UP * (1.49 * u * (1. - u)), d, .102, INK, _fade(u, .74), i + 8.6 * u)

func _strike(v, e, u:float) -> void:
	if e.studio:
		_studio_strike(v, e, u)
		return
	var root:Vector3 = v.ground(e.target, .09)
	var top:Vector3 = root + UP * 6.71 - e.dir * .83
	var joint:Vector3 = root + UP * 2.87 + e.side * (.61 - e.seed)
	if e.phase == "cast":
		var leader := top.lerp(joint, u * .97)
		v.puff(top, 2.02 + .62 * u, INK, .67 * u, 1, u)
		v.ribbon(top, leader, .31, BLUE, .87 * u, 5, u)
		for s:float in [-1.0, 1.0]:
			var start:Vector3 = v.ground(root + e.side * s * 1.12, .09)
			var end := start.lerp(joint, u * (.76 + .16 * s))
			v.ribbon(start, end, .16, CURRENT, .81 * u, 5, u)
			v.glow(end, .156, SILVER, u, 1.23)
		return
	if e.phase != "release":
		return
	var a := _fade(u, .19)
	var recoil := exp(-u * 4.19) + .31 * exp(-absf(u - .24) * 18.0)
	var high:Vector3 = top.lerp(joint, .56) - e.side * .64
	var low:Vector3 = joint.lerp(root, .38) + e.dir * .41
	var prev := top
	for p:Vector3 in [high, joint, low, root]:
		v.ribbon(prev, p, .49 + .47 * recoil, CURRENT, .93 * a, 5, u)
		v.line(prev, p, .087 * recoil, SILVER, .94 * a, 1.64)
		prev = p
	v.glow(root + UP * .52, .42 + .77 * recoil, SILVER, a, 1.47)
	for s:float in [-1.0, 1.0]:
		var branch:Vector3 = high + e.side * s * 1.43 - UP * .64
		v.ribbon(high, branch, .31, BLUE, .76 * a, 5, u)
		v.ribbon(branch, branch - UP * 1.11 + e.dir * s * .51, .17, CURRENT, .69 * a, 5, u)
	for i in 5:
		var d := _radial(e, i * 1.257 + e.seed * 1.89)
		var toe:Vector3 = v.ground(root + d * (e.r * (.51 + .31 * sin(4.63 * i))), .068)
		var split:Vector3 = v.ground(root.lerp(toe, .57) + d.cross(UP) * .21, .075)
		var flight := .68 + .11 * sin(5.1 * i)
		var f := minf(1.0, u / flight)
		var travel := _out(u / .151)
		var scorch := _fade(u, .68)
		var end := split.lerp(toe, travel)
		v.ribbon(root, split, .33, INK, .91 * scorch, 4, u)
		v.ribbon(split, end, .21, EARTH, .85 * scorch, 4, u)
		v.line(split, end, .067, GOLD, .84 * a, 1.32)
		var plume := toe + UP * (.21 + 1.37 * u) - d * .24 * u
		v.puff(plume, .36 + u * .98, EARTH, .55 * _fade(u, .52), 1, u)
		var hop := (u - flight) / .21
		var bounce := .41 * clampf(hop * (1.0 - hop), .0, .25)
		var air := split.lerp(toe, f) + UP * (.032 + 3.64 * f * (1.0 - f) + bounce)
		v.item("chunk", air, d, .22, INK, _fade(u, .74), i + 7.6 * f + .74 * clampf(hop, .0, 1.0))

func _leak(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var practice:bool = e.trigger == "learn"
	var a := sin(PI * u) if practice else _fade(u, .42)
	var shoulder:Vector3 = e.pos + e.side * .47
	shoulder.y = lerpf(e.hand.y, e.left.y, .5) + .43
	var axis:Vector3 = (e.dir + UP * .41).normalized()
	var reach:Vector3 = e.target + UP * e.aim_height - e.hand
	var length := reach.length()
	var contact:bool = not practice and length > .13 and length < 2.91
	if contact:
		axis = reach / length
	var span := minf(1.29, .87 * length) if contact else .37 + .61 * _out(u)
	var shaft:Vector3 = e.hand + axis * span
	var branch:Vector3 = shoulder - e.side * .99 - e.dir * .29 + UP * .26
	var waist:Vector3 = shoulder - UP * .79 + e.dir * .63
	var advance := smoothstep(.01, .42, u) if contact else 1.
	var dart:Vector3 = e.hand + reach if contact else waist
	if not practice and u < .39:
		# 隔着长枪或目标在结算后位移也给碰点一跳近身电，绝不把手臂拉成远距连线。
		var impact:Vector3 = e.target + UP * e.aim_height
		var arc:Vector3 = impact - e.dir * .27 + UP * .29
		v.ribbon(impact + e.side * .31, arc, .16, SILVER, _fade(u / .39), 5, u)
		v.ribbon(arc, impact - e.side * .31, .21, BLUE, _fade(u / .39), 5, u)
	v.ribbon(dart, shaft, .22, CURRENT, .77 * a * (1. - .37 * advance), 5, u)
	v.ribbon(shaft, e.hand, .31, CURRENT, a, 5, u)
	v.ribbon(e.hand, shoulder, .27, BLUE, .91 * a, 5, u)
	v.ribbon(shoulder, branch, .36, CURRENT, .86 * a * (.42 + .58 * advance), 5, u)
	v.ribbon(branch, e.left, .31, CURRENT, .83 * a * advance, 5, u)
	for i in 3:
		var t := (u - i * .143) * 1.56
		if t < .0 or t >= 1.:
			continue
		var pulse := sin(PI * t)
		var base:Vector3 = e.hand + axis * (span * (.91 - .14 * i))
		var jump:Vector3 = base + e.side * (.23 * sin(9.23 * t + i)) + UP * (.41 * t)
		v.ribbon(base, jump, .24, CURRENT, .91 * pulse, 5, t)
		v.glow(jump, .111, SILVER, a * pulse, 1.29)

# 雷云沿台后上方排开，电势先沿棒尖冲到云底，再由分开的云团各自向下走。
func _studio_tempest(v, e, u:float) -> void:
	var winding:bool = e.phase == "cast"
	if not winding and e.phase != "release":
		return
	var turn := u if winding else 1.
	var open := .0 if winding else _out(u / .22)
	var alpha := u if winding else _fade(u, .38)
	var axis:Vector3 = (UP * (.49 + .48 * turn) - DAIS_X * (.65 - .33 * turn) + e.dir * .12).normalized()
	var tip:Vector3 = e.hand + axis * .72
	_weapon(v, "mace", tip - axis * .46, axis, .92, 1.02, STEEL, .46 * alpha, 1.73 * turn + .44 * open)
	v.glow(tip, .19 + .087 * (1. - open), GILT, alpha, 1.26)
	v.ribbon(e.hand, tip, .129, GOLD, .81 * alpha, 3, u)
	var fork:Vector3 = e.pos - DAIS_X * .69 - DAIS_Z * .17 + UP * 2.72
	v.ribbon(tip, fork, .14, CURRENT, .88 * alpha, 5, u)
	for i in 5:
		var j := float(i) - 2.
		var tilt := .058 * sin(i * 4.9 + open * .68)
		var node:Vector3 = e.pos + DAIS_X * (j * (.43 + .085 * open)) - DAIS_Z * (.41 - .064 * j * j)
		node += UP * (2.91 - .061 * j * j + tilt)
		var flash := node + UP * (.046 + tilt) - DAIS_X * (.13 * j)
		v.puff(node, .68 + .11 * sin(i * 5.12 + turn), INK, .68 * alpha, 1, u)
		v.ribbon(node - DAIS_X * .24, node + DAIS_X * .24 + UP * tilt, .29, BLUE, .53 * alpha, 1, u)
		v.ribbon(fork, flash, .104, CURRENT, .74 * alpha, 5, u)
		v.ribbon(flash, node, .127, BLUE, .83 * alpha, 5, u)
	if winding:
		return
	for i:int in e.points.size():
		var mark:Vector3 = e.pos.lerp(e.points[i], .81) + UP * .17
		var offset := _radial(e, i * 2.39 + e.seed * 5.14)
		var t := clampf(u / (.43 + .06 * sin(i * 3.24 + e.seed)), .0, 1.)
		var brightness := _fade(t, .21) * (.71 + .29 * exp(-t * 5.16))
		var knee := mark + UP * (1.19 + .14 * sin(i * 8.13)) + offset * .16
		var peak := mark + UP * (2.5 + .12 * cos(i * 4.31)) - offset * .19
		v.ribbon(peak, knee, .147, BLUE, brightness, 5, t)
		v.ribbon(knee, mark, .19 - .072 * t, CURRENT, brightness, 5, t)
		v.glow(mark, .19, SILVER, .86 * brightness, 1.29)
		v.puff(mark, .22 + u * .39, STEEL, .47 * _fade(u, .42), 1, u)

func _tempest(v, e, u:float) -> void:
	if e.studio:
		_studio_tempest(v, e, u)
		return
	if e.phase == "cast":
		var axis:Vector3 = (UP + e.dir * (1.29 - 1.13 * u)).normalized()
		var tip:Vector3 = e.hand + axis * (1.77 * .841)
		_weapon(v, "mace", tip - axis * .885, axis, 1.77, 1.51, BRONZE, _out(u), u * 1.73)
		for i in 5:
			var d := _radial(e, TAU * i / 5.0 - 1.71 * u)
			var node:Vector3 = e.pos + d * (3.32 - .99 * u) + UP * (4.34 + .27 * cos(i * 4.9))
			v.puff(node, 2.11 + u * .33, INK, .59 * u, 1, u)
			v.ribbon(node, tip, .29, BLUE, .72 * u, 5, u)
		v.glow(tip, .49 * u, SILVER, u, 1.34)
		return
	if e.phase != "release":
		return
	if not e.remote:
		var a := _fade(u, .38)
		var open := _out(u / .22)
		var axis:Vector3 = (UP + e.dir * (.16 + .74 * u)).normalized()
		var tip:Vector3 = e.hand + axis * (1.77 * .841)
		_weapon(v, "mace", tip - axis * .885, axis, 1.77, 1.51, BRONZE, a, 1.73 + u * .44)
		v.glow(tip, .42 + .29 * (1.0 - open), GILT, a, 1.41)
		v.ribbon(e.hand, tip, .44, GOLD, .89 * a, 3, u)
		v.puff(tip + UP * 1.64, 3.29 + .63 * open, INK, .71 * a, 1, u)
		for i in 5:
			var d := _radial(e, TAU * i / 5.0 - 1.71 + .53 * u)
			var node:Vector3 = e.pos + d * (2.33 + open * (.97 + .41 * sin(i + 5.33 * u))) + UP * (4.34 + (.27 + .2 * open) * cos(i * 4.9) + u * .53)
			var flash := node - d * (.46 + .68 * open) + UP * .34
			v.puff(node, 3.02 + u * .63 + .42 * sin(i * 5.12), INK, .83 * a, 1, u)
			v.ribbon(node - d.cross(UP) * 1.31, node + d.cross(UP) * 1.42 + UP * .42, 1.37, BLUE, .58 * a, 1, u)
			v.ribbon(tip.lerp(flash, smoothstep(.35, .91, u)), flash, .38, CURRENT, .81 * a, 5, u)
			v.ribbon(flash, node, .53, BLUE, .84 * a, 5, u)
	# 各点独立接天。从不在两个全图受击者之间跨视野连线。
	for i:int in e.points.size():
		var mark := Steel.chest(e, i)
		v.puff(e.points[i] + UP * .22, .48 + u * 1.34, STEEL, .54 * _fade(u, .42), 1, u)
		if u >= .49:
			continue
		var variation := sin(i * 3.24 + e.seed)
		var t := u / (.43 + .06 * variation)
		if t >= 1.0:
			continue
		var offset := _radial(e, i * 2.39 + e.seed * 5.14)
		var formed := smoothstep(.0, .089 + .047 * variation, t)
		var return_arc := 1.0 - smoothstep(.0, .19, absf(t - .41 - .085 * variation))
		var brightness := _fade(t, .21) * (.58 + .42 * maxf(return_arc, _fade(t / .29, .0)))
		var knee := mark + UP * (2.76 + .39 * sin(i * 8.13)) + offset * .54
		var peak := mark + UP * (5.83 + .57 * cos(i * 4.31)) - offset * .59
		v.ribbon(peak, peak.lerp(knee, .76 + .24 * formed), .47 + .13 * return_arc, BLUE, brightness, 5, t)
		v.ribbon(mark, mark.lerp(knee, .41 + .59 * formed), .61 - .21 * t + .16 * return_arc, CURRENT, brightness, 5, t)
		v.glow(mark, .49 + .14 * return_arc, SILVER, .89 * brightness, 1.49)

# 董平。双枪分别从左右手起势，同一落点的两根枪杆有不同的入射角和衰减振幅。
func _studio_twins(v, e, u:float) -> void:
	var winding:bool = e.phase == "cast"
	if not winding and e.phase != "release":
		return
	for s:float in [-1., 1.]:
		var grip:Vector3 = e.hand if s > .0 else e.left
		var pin:Vector3 = e.pos.lerp(e.target, .62) + DAIS_X * (.16 * s) + DAIS_Z * (.11 * s) + UP * .13
		var t := .0 if winding else clampf((u - (.029 if s < .0 else .0)) * 1.05, .0, 1.)
		var arrive := _out(t / .129)
		var f := maxf(.0, t - .096)
		var recoil := .15 * sin(f * (37.1 + s * 3.9)) * exp(-6.47 * f)
		var a := _out(u) if winding else _fade(u, .66)
		var draw_back := u if winding else 1.
		var aim:Vector3 = (e.dir * .47 + DAIS_X * (.24 * s) + UP * (.49 - draw_back)).normalized()
		var planted := (DAIS_X * (.29 * s + recoil) + DAIS_Z * (.17 + .18 * s) - UP).normalized()
		var axis := aim.slerp(planted, arrive)
		var edge := (grip + aim * (.56 - .31 * draw_back)).lerp(pin, arrive)
		var butt := edge - axis * 1.18
		var tail := edge - axis * .29 + DAIS_X * (.17 * s * recoil)
		_weapon(v, "spear", edge.lerp(butt, .5), axis, 1.18, 1.09, STEEL, (.43 + .49 * arrive) * a, s * (.38 + recoil))
		v.ribbon(grip.lerp(butt, _out(t / .42)), edge, .102, CURRENT, .63 * a * _fade(t / .39, .16), 0, t)
		v.line(tail, edge, .028, SILVER, .76 * a * _fade(t, .24), 1.23)
		var fringe := tail - axis * .42 + DAIS_X * (.23 * s) + UP * (.054 + recoil)
		_bend(v, tail, tail - axis * .14 + UP * .19, fringe, .108, SILK, .83 * a, 6, t, 3)
		if t > .068:
			var dirt := pin + DAIS_X * (.37 * s * _out(f / .63))
			v.ribbon(pin, dirt, .18 + .21 * f, SAND, .59 * a, 1, f)
			v.puff(pin, .34 + f * .32, SAND, .64 * a, 1, f)
			for i in 3:
				var d := _radial(e, .31 + s * (1.08 + i * .38))
				var chip := pin + d * f * (.31 + .075 * i) + UP * (f * (1.04 - f) * (1.13 + .14 * i))
				v.item("chunk", chip, d, .081, EARTH, a, f * 9.46 + i)

func _twins(v, e, u:float) -> void:
	if e.studio:
		_studio_twins(v, e, u)
		return
	var casting:bool = e.phase == "cast"
	if not casting and e.phase != "release":
		return
	var a := _out(u) if casting else _fade(u, .66)
	for s:float in [-1.0, 1.0]:
		var grip:Vector3 = e.hand if s > .0 else e.left
		var pin:Vector3 = v.ground(e.target - e.side * s * .47 + e.dir * (.26 * s), .037)
		# 右枪在击发时先扎入，左枪落后约一帧。枪尾绕着已经钉住的枪尖回颤。
		var late := s < .0
		var elapsed := (-.039 if late else .0) + (.0 if casting else u)
		var f := maxf(.0, elapsed)
		var recoil := .23 * sin(f * (37.1 + s * 3.9)) * exp(-6.47 * f)
		var axis:Vector3 = (e.dir * (.61 + recoil + .36 * s) - e.side * s * (.77 - recoil) - UP * (.77 + .25 * s)).normalized()
		var tip := pin
		var arrival := 1.0
		if casting or elapsed < .0:
			var wind := minf(1.0, u / .68) if casting else 1.0
			var wind_axis:Vector3 = (e.dir + e.side * s * (.39 - .54 * wind) + UP * (.53 - .39 * wind + .18 * s)).normalized()
			var launch := grip + wind_axis * (.774 * 2.29)
			var progress := (u - .68) / .32 if casting else 1.0
			if late:
				progress = (.783 * progress) if casting else (.783 + .217 * u / .039)
			arrival = smoothstep(.0, 1.0, progress)
			var arc:Vector3 = launch.lerp(pin, .52) + UP * (1.63 + .37 * s) + e.side * (.42 * s)
			tip = _quad(launch, arc, pin, arrival)
			axis = wind_axis.slerp(axis, arrival)
		var span := lerpf(2.29, 3.41, arrival)
		var butt := tip - axis * span
		var tail := tip - axis * (.226 * span)
		var roll := s * (.38 + recoil)
		_weapon(v, "spear", tip.lerp(butt, .5), axis, span, 1.29 + .62 * arrival, STEEL, a, roll)
		v.line(tail, tip, .064, SILVER, a * _fade(f, .24), 1.31)
		if casting:
			v.ribbon(tail, tail - axis * (1.16 + .37 * arrival) + UP * (.34 * arrival), .133 + .19 * arrival, SILK, a, 6, u)
			continue
		v.ribbon(butt, tip, .28, CURRENT, .63 * _fade(f / .39, .16), 0, f)
		var knot:Vector3 = tail - axis * .39 + e.side * .28 * s + UP * (.36 + recoil)
		var fringe:Vector3 = tail - axis * 1.13 + e.side * .67 * s + UP * (.17 + recoil * 1.33 - .42 * _out(f / .63))
		_bend(v, tail, knot, fringe, .36, SILK, .91 * a, 6, f, 3)
		if elapsed < .0:
			continue
		# 扇形尘线沿入射方向延伸。泥块先掠出，触地后只留一小段滚移。
		var spread:Vector3 = (e.dir * .39 - e.side * s).normalized()
		var dirt:Vector3 = v.ground(pin + spread * e.r * .74 * _out(f / .63), .19)
		v.ribbon(pin, dirt, .56 + .61 * f, SAND, .69 * a, 1, f)
		v.puff(pin, 1.09 + f * 1.47, SAND, .77 * a, 1, f)
		for i in 3:
			var d := _radial(e, -s * (.64 + i * .49))
			var flight := .47 + .117 * i
			var hit := minf(1.0, f / flight)
			var skid := _out((f - flight) / .23)
			var run := d * (1.21 + .39 * i + .19 * skid)
			var landing:Vector3 = v.ground(pin + run, .083)
			var chip := pin.lerp(landing, hit) + UP * (hit * (1.0 - hit) * (3.32 + .47 * i))
			v.item("chunk", chip, d, .19, EARTH, a, 6.41 * hit + skid + i)

func _studio_feint(v, e, u:float) -> void:
	var grip:Vector3 = e.hand
	if e.phase == "cast":
		var axis := _radial(e, .26 + 1.24 * u)
		var tip := grip + axis * .46
		v.item("spear", tip - axis * .48, axis, .96, STEEL, .58 * _out(u))
		v.ribbon(grip, tip, .093, CURRENT, .77 * u, 4, u)
		v.puff(e.pos - e.dir * .23 + UP * .21, .37 * u, STEEL, .44 * u, 1, u)
		return
	if e.phase != "release":
		return
	var a := _fade(u, .56)
	var drift := _out(u / .58)
	var ghost:Vector3 = e.pos.lerp(grip, .38) - e.dir * (.63 + .19 * drift) - e.side * .18
	ghost.y = clampf(grip.y - .31 + .19 * u, .7, 1.47)
	var false_axis := _radial(e, 1.5 + .66 * drift)
	_weapon(v, "spear", ghost, false_axis, 1.09, .98, BLUE, .54 * a, u * 1.46)
	for j in 2:
		var past := _radial(e, 1.31 - .51 * j + .44 * drift)
		var echo:Vector3 = ghost + e.dir * drift * (.15 + .21 * j) - UP * (.14 * j)
		_weapon(v, "spear", echo, past, 1.09, .98, CURRENT, (.43 - .11 * j) * _fade(u, .32))
		v.ribbon(echo + past * .53, ghost + false_axis * .53, .087, BLUE, .69 * a, 6, u)
	for i in 3:
		var p := ghost + false_axis * ((i - 1.) * .34)
		v.ribbon(p, p + UP * (.14 + .32 * u) - e.dir * (.29 * u), .17, CURRENT, .59 * a, 4, u)
		v.puff(p - UP * .18, .26 + .32 * u, STEEL, .42 * a, 1, u)
	var aim := (_radial(e, -1.36 + 2.86 * _out(u / .49)) + UP * (.62 * drift - .32)).normalized()
	var head := grip + aim * .53
	_weapon(v, "spear", head - aim * .56, aim, 1.12, 1.09, STEEL, .63 * a)
	v.ribbon(head - aim * .37, head, .117, SILVER, .73 * a, 0, u)
	v.line(ghost.lerp(grip, drift), grip, .022, SILVER, .55 * _fade(u, .18), 1.15)
	for s:float in [-1., 1.]:
		var side := _radial(e, s * (.74 + .42 * drift))
		var flank:Vector3 = e.pos.lerp(e.target, .61) + side * .32 * _out(u / .64) + UP * .21
		var fold:Vector3 = grip + e.dir * .38 + side * .29 - UP * .27
		_bend(v, grip, fold, flank + UP * (.24 * drift), .18, CURRENT, .61 * a, 4, u, 3)
		v.puff(flank, .26 + u * .43, STEEL, .49 * a, 1, u)

func _feint(v, e, u:float) -> void:
	if e.studio:
		_studio_feint(v, e, u)
		return
	if e.phase == "cast":
		var axis := _radial(e, .26 + 1.24 * u)
		var false_tip:Vector3 = e.hand + axis * (2.48 * .774)
		_weapon(v, "spear", false_tip - axis * 1.24, axis, 2.48, 1.72, STEEL, _out(u))
		v.ribbon(e.hand, false_tip, .23, CURRENT, .84 * u, 4, u)
		v.puff(e.pos - e.dir * .43 + UP * .35, .91 * u, STEEL, .44 * u, 1, u)
		return
	if e.phase != "release":
		return
	var a := _fade(u, .56)
	var drift := _out(u / .58)
	if e.origin.distance_squared_to(e.target) > .09:
		var false_axis := _radial(e, 1.5 + .66 * drift)
		var reach:Vector3 = (e.hand - e.pos).limit_length(2.61)
		var ghost:Vector3 = e.origin + reach * (1. - drift) + UP * (reach.y * drift + .61 * u) - e.dir * (.58 * drift)
		var center := ghost + false_axis * (2.48 * .274)
		_weapon(v, "spear", center, false_axis, 2.48, 1.72, BLUE, .77 * a, u * 1.46)
		for j in 2:
			var split := _out(u / (.24 + .14 * j))
			var past := _radial(e, 1.5 + (.41 - .49 * j) * split)
			var echo:Vector3 = ghost + e.dir * split * (.48 + .61 * j) - UP * (.17 * j * split)
			_weapon(v, "spear", echo + past * (2.48 * .274), past, 2.48, 1.66, CURRENT, (.58 - .14 * j) * split * _fade(u, .32))
			v.ribbon(echo + past * (2.48 * .548), center + false_axis * (2.48 * .274), .33, BLUE, .64 * a, 6, u)
		for i in 3:
			var p := center + false_axis * ((i - 1.0) * .84)
			v.ribbon(p, p + UP * (.38 + .81 * u) - e.dir * (.91 * u), .43, CURRENT, .61 * a, 4, u)
			v.puff(p - UP * .41, .67 + u, STEEL, .46 * a, 1, u)
	var grip:Vector3 = e.hand
	var angle := -1.36 + 2.86 * _out(u / .49)
	var axis := _radial(e, angle)
	var aim := (axis + UP * (.72 * drift - .34)).normalized()
	var head := grip + aim * (2.66 * .774)
	_weapon(v, "spear", head - aim * 1.33, aim, 2.66, 1.83, STEEL, a)
	v.ribbon(head - aim * .87, head, .34, SILVER, .74 * a, 0, u)
	# 换位完成后高光只走枪尖，两个地点之间不画穿过树林和未探索地块的横线。
	v.line(head - aim * .57, head, .071, SILVER, .79 * _fade(u, .18), 1.23)
	for s:float in [-1.0, 1.0]:
		var side := _radial(e, s * (.74 + .42 * drift))
		var flank:Vector3 = v.ground(e.target + side * e.r * .66 * _out(u / .64), .33)
		var fold:Vector3 = grip + e.dir * 1.19 + side * .87 - UP * .49
		_bend(v, grip, fold, flank + UP * (.56 * drift), .51, CURRENT, .61 * a, 4, u, 3)
		v.puff(flank, .69 + u * 1.53, STEEL, .54 * a, 1, u)

func _gallop(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	for s:float in [-1.0, 1.0]:
		var f := u * 1.36 - .17 * (s + 1.0)
		if f <= .0 or f >= 1.:
			continue
		var a := sin(PI * f)
		var grip:Vector3 = e.hand if s > .0 else e.left
		# 每只脚的蹬地痕锁定触发位置，双枪随手前递；加速时不会拖着尘土一起跑。
		var heel:Vector3 = v.ground(e.origin + e.side * s * .61 + e.dir * (.29 * s), .14)
		var thrust := _out(f)
		var tip:Vector3 = grip + e.dir * (.47 + 1.01 * thrust) + UP * (.34 * a) + e.side * (.23 * s * a)
		var shaft := (tip - grip).normalized()
		var length := tip.distance_to(grip) + .67
		_weapon(v, "spear", tip - shaft * length * .5, shaft, length, 1.46, STEEL, .72 * a)
		v.line(tip - shaft * .47, tip, .074, SILVER, a, 1.22)
		var end:Vector3 = grip - e.dir * .62 - UP * (.29 * f) + e.side * (.49 * s * sin(5.44 * f))
		_bend(v, tip - e.dir * .39, grip + UP * .44, end, .26, SILK, .91 * a, 6, f, 3)
		var scuff:Vector3 = v.ground(heel - e.dir * (.94 + 1.13 * thrust) + e.side * .31 * s, .14 + .26 * a)
		v.ribbon(heel, scuff, .37, CURRENT, .84 * a, 4, f)
		v.line(heel + UP * .14, scuff + UP * .24, .053, SILVER, .66 * a, 1.14)
		v.puff(heel.lerp(scuff, .53 * thrust), .37 + .51 * thrust, SAND, .64 * a, 1, f)

# 分身自身已经带双枪。枪影贴各分身落点内侧，从枪根分叉，不再从台心横扫到屏幕外。
func _studio_phantoms(v, e, u:float) -> void:
	if e.phase == "cast":
		for s:float in [-1., 1.]:
			var grip:Vector3 = e.hand if s > .0 else e.left
			for i in 3:
				var axis := (_radial(e, s * (.46 + .37 * i) * (1. - u)) + UP * (.13 + .23 * i)).normalized()
				var p := grip + axis * .073
				v.item("spear", p, axis, .91, CURRENT, _out(u) * (.43 - .09 * i), u * s)
				v.ribbon(p, p + axis * .45, .079, SILVER, .61 * u, 0, u)
		return
	if e.phase != "release":
		return
	var a := _fade(u, .58)
	var stride := _out(u / .33)
	for s:float in [-1., 1.]:
		var grip:Vector3 = e.hand if s > .0 else e.left
		v.ribbon(grip - UP * .21, grip + UP * .28, .102, CURRENT, .61 * _fade(u, .21), 4, u)
	for target:Vector3 in e.points:
		var d:Vector3 = (target - e.pos).slide(UP).normalized()
		var side := d.cross(UP)
		var root:Vector3 = e.pos.lerp(target, .86 * stride)
		var step := root + UP * (.99 + .23 * sin(PI * stride))
		v.ribbon(e.pos.lerp(root, u) + UP * .87, step, .23, BLUE, .65 * _fade(u, .24), 4, u)
		v.puff(root + UP * .16, .57 + .21 * u, CURRENT, .59 * a, 1, u)
		for s:float in [-1., 1.]:
			var axis := (UP + side * s * (.19 + .36 * stride) - d * .26).normalized()
			var shaft := step + side * s * .093 + UP * .083 * s
			var tip := shaft + axis * .57
			_weapon(v, "spear", shaft, axis, 1.14, 1.09, CURRENT, .59 * a, u * 2.18 * s)
			v.line(tip - axis * .23, tip, .031, SILVER, .76 * a, 1.13)
			v.ribbon(tip - axis * .25, shaft - side * .092 * s + UP * (.084 * sin(u * 12.9)), .117, CURRENT, a * .84, 6, u)
			_bend(v, root + UP * .13, shaft - d * .22, tip - axis * .32, .19, BLUE, .63 * a, 4, u, 3)
			v.puff(tip - axis * .24 + UP * (.18 * u), .19 + .21 * u, BLUE, .49 * sin(PI * u), 1, u)

func _phantoms(v, e, u:float) -> void:
	if e.studio:
		_studio_phantoms(v, e, u)
		return
	if e.phase == "cast":
		for s:float in [-1.0, 1.0]:
			var grip:Vector3 = e.hand if s > .0 else e.left
			for i in 3:
				var axis := (_radial(e, s * (.46 + .37 * i) * (1.0 - u)) + UP * (.13 + .23 * i)).normalized()
				var p := grip + axis * (2.34 * .274)
				_weapon(v, "spear", p, axis, 2.34, 1.27, CURRENT, _out(u) * (.61 - .11 * i), u * s)
				v.ribbon(p, p + axis * 1.16, .18, SILVER, .62 * u, 0, u)
		return
	if e.phase != "release":
		return
	var a := _fade(u, .58)
	var origin:Vector3 = e.origin + UP * 1.14
	for s:float in [-1.0, 1.0]:
		var arm:Vector3 = origin + e.side * s * .4
		v.ribbon(arm - UP * .62, arm + UP * .93, .39, CURRENT, .68 * _fade(u, .21), 4, u)
	# 分枪只追踪本次已经生成且可见的分身落点，绝不在堵塞的格子重复立影。
	for i:int in e.points.size():
		var target:Vector3 = e.points[i]
		var d := Vector3(target.x - origin.x, .0, target.z - origin.z)
		if d.length_squared() < .001:
			d = _radial(e, .61 + 2.094 * i)
		d = d.normalized()
		var side := d.cross(UP)
		var body := Steel.chest(e, i)
		var posture := float(i % 3)
		var time := .285 + .042 * posture
		var stride := _out(u / time)
		var lift := sin(PI * stride)
		var landing := maxf(.0, u - time)
		var sway := sin(16.7 * landing) * _fade(landing / .47, .0)
		var step := origin.lerp(body, stride) + UP * (.43 * lift - .14 * sway)
		step += side * ((posture - 1.0) * .59 * lift)
		var footfall:Vector3 = v.ground(step, .17)
		v.ribbon(origin.lerp(body, u), step, .73, BLUE, .73 * _fade(u, .24), 4, u)
		v.puff(footfall, 1.46 + .77 * u, CURRENT, .67 * a, 1, u)
		for s:float in [-1.0, 1.0]:
			var open := smoothstep(.04, time + .13 + s * .041, u)
			var widen := (.22 + .29 * posture) * open
			var pitch := lerpf(.13 + .23 * posture, .12 + .44 * (1.0 - absf(1.0 - posture)) + .17 * s, open)
			var axis := (d + side * s * (widen + .12 * sway) + UP * (pitch + .16 * sway)).normalized()
			var shaft := step + side * s * (.18 + .31 * stride) + UP * (.16 + .14 * s)
			var tip := shaft + axis * (2.82 * .774)
			_weapon(v, "spear", shaft + axis * (2.82 * .274), axis, 2.82, 1.82, CURRENT, .86 * a, u * 2.18 * s)
			v.line(tip - axis * .59, tip, .077, SILVER, a, 1.22)
			var knot := tip - axis * (.226 * 2.82)
			var fringe := knot - axis * 1.41 + side * s * (.41 * sway - .26 * lift) + UP * (.39 * sin(u * 12.9) - .36 * open)
			v.ribbon(knot, fringe, .32, CURRENT, a * .91, 6, u)
			var foot := footfall - side * s * .44
			var flare := shaft + side * s * .84 + UP * .76 - d * .57
			_bend(v, foot, shaft - d * .51, flare, .61, BLUE, .73 * a, 4, u, 3)
			v.puff(tip - axis * .51 + UP * (.49 * u), .47 + .57 * u, BLUE, .53 * sin(PI * u), 1, u)
