extends RefCounted
## 兵器的长轴为 +Z。围绕它的金属、灰烬、布料各自保留惯性。
## 瞬发的冲击固定在原地。跟身防具和冲锋只追随实测位置。
const BOOK := {
	"bao_xu_q": [.73, "披甲剑影压腕刺地，五道叉雷从剑尖错落窜出，末梢二次跳闪"],
	"bao_xu_w": [.76, "阔剑回抽，感应双弧锁住最远命中，支电沿实际拖行轨迹在甲面分叉，铁屑撞上剑格"],
	"bao_xu_e": [.36, "剑格蓄起细电，命中时断续的蓝弧跳至受击处"],
	"bao_xu_r": [.98, "三道电弧旋成滚雷，闪移后球壳迸开，电枝折向地面"],
	"fan_rui_q": [1.42, "羽扇反挑甩出符纸，紫雾顺风向两翼翻卷，幽绿蛊虫振翅穿雾"],
	"fan_rui_w": [.94, "羽扇挑起三股紫焰魂索，断符沿索倒卷，末梢减速绞成钩形咒印"],
	"fan_rui_e": [1.05, "阴门加速合闩震退，悬铃错拍回摆，门缝泄下的紫烟沿地向两侧冲开"],
	"fan_rui_r": [1.59, "烟焰中角冠高悬，两颊獠牙分列落点两侧，邪火沿地铺开，面甲逐片剥落"],
	"kong_ming_q": [1.12, "弓弦绷紧点燃两梢，六枚赤翎沿弓背张开，俯冲时收翼分出双焰尾"],
	"kong_ming_w": [1.22, "掌中莲心分出三色灵火，旋身下沉拖出绕转火尾"],
	"kong_ming_e": [.85, "箭尖穿过金环引出一线白炽日焰，余热卷起斜飞赤羽"],
	"kong_ming_r": [1.47, "金鳞日卵破壳展翅，双股火尾从翼根分向两肩，碎片携焰抛落四方"],
	"kong_liang_q": [1.02, "赤热锁节交错旋紧，链扣飞溅铁火，余烬坠地"],
	"kong_liang_w": [.74, "瞬步留下一串斜刀残光，落点两道灼刃交剪而过"],
	"kong_liang_e": [1.08, "铁甲炉瓣沿身合拢，火舌从板缝上窜后缩回肩侧"],
	"kong_liang_r": [1.24, "倒插炽刃留火为引，踏出断续焦痕，炭屑散落成灰"],
	"ma_lin_q": [.69, "铁笛指孔依次泛金，三道刺光高低错落，带出短促音波"],
	"ma_lin_w": [.89, "圆盾翻面扣地，盾沿崩起土块与一圈横飞金屑"],
	"ma_lin_e": [.41, "普通附伤仅掠过双刀刃光，幸运重击时铜钱从撞点旋起"],
	"ma_lin_r": [1.27, "双刀扣住横鼓急滚，轮缘压出车辙，碎石交替弹开"],
	"chen_da_q": [.86, "白点钢枪扇列破土，枪头顶开碎岩后斜钉在地"],
	"chen_da_w": [.75, "枪尖上挑截断气流，细白气缕随枪势散成两截"],
	"chen_da_e": [.83, "甲片翻面扣紧，背脊与肩侧钢刺逐节向外挺起"],
	"chen_da_r": [.98, "暗中亮起一双虎眼，钢枪突刺时三道爪痕斜掠落点"],
	"yang_chun_q": [.39, "铁镞前探，箭尾三片白翎依次分梢，翠丝沿羽轴向箭杆收拢"],
	"yang_chun_w": [.81, "灵蛇在命中的敌人间游走，鳞背起伏，岔舌逐珠掠过"],
	"yang_chun_e": [1.05, "两股白鳞绕身交织成软甲，青光顺鳞缝向上游移"],
	"yang_chun_r": [1.44, "蛇眼向上张开露出金边竖瞳，灰白石纹向四周蔓延，岩壳僵住再剥落"],
	"zheng_tianshou_q": [1.03, "银锁两端相向绞紧，锁舌咬合后悬铃短促回摆"],
	"zheng_tianshou_w": [1.14, "银锤敲落双令，役鬼现身处冷焰拔起，刀影出鞘"],
	"zheng_tianshou_e": [1.53, "银针压入地面，树根状阴脉分叉，紫萤沿脉回流"],
	"zheng_tianshou_r": [1.92, "坑沿石层向内翻陷，银片悬停后随黑色旋流沉入坑心"],
	"mu_chun_q": [.76, "拳布套住目标，交腕拧紧向下摔掼，沿实际落点激起扇形土浪"],
	"mu_chun_w": [1.12, "蹬足带起碎石，青绦随腕翻飞，落脚时拂过两侧尘浪"],
	"mu_chun_e": [.96, "两腕绷直靛边米白拳布，右腕套卷，布尾甩向身侧折回，朱线收进铜扣再松出短尾"],
	"mu_chun_r": [1.09, "金色拳锋左右交替抢出，缠腕布尾随加速连拳抖开"],
	"cao_zheng_q": [.88, "操刀鬼挥刀甩出阴煞，刃风破开紫焰，黑烬翻落"],
	"cao_zheng_w": [1.03, "咒线收紧勒住肋形护甲，甲片逐层锈蚀坍落"],
	"cao_zheng_e": [.87, "三枚镇魂铜钱缓落，香烟与玉色微光向胸口聚拢"],
	"cao_zheng_r": [1.05, "双刃磨出血线，跳至敌人时亮起赤刃，跳至友军时绽开青叶"],
	"song_wan_q": [.95, "重靴踏出带横纹的脚印，外围石板翻起，尘浪渐落"],
	"song_wan_w": [1.18, "云中披甲枪魂从身后拔起，卷着肩甲与云绦归身"],
	"song_wan_e": [.48, "金色横衡垂下双铃，衡端轻颤，云纹随之消退"],
	"song_wan_r": [1.39, "枪锋贯地劈开纵缝，两侧断岩错层翘起，尘土压回裂口"],
}

const Marks = preload("res://chronicle/effects/arts/strike_marks84.gd")
const UP := Vector3.UP
const ICE := Color("b5eeff")
const ARC := Color("488dff")
const GOLD := Color("ffbf58")
const IVORY := Color("fff1c9")
const HOT := Color("ff7823")
const COAL := Color("97351c")
const BLOOD := Color("d33239")
const MINT := Color("8bf2cb")
const VIOLET := Color("9a68d3")
const LILAC := Color("e0b9ff")
const INK := Color("302240")
const DUST := Color("a78361")
const STEEL := Color("a9b8c6")
const FLAMES := [Color("f3481b"), Color("ffb737"), Color("fff4b5")]

# 演武台侧方的两块空地。沿默认的三分之四视角布景，环看时仍是固定在台上的实物。
const ACROSS := Vector3(.882948, .0, -.469472)
const FRONT := Vector3(.469472, .0, .882948)

func _stage(e, across: float, depth: float, height := .0) -> Vector3:
	return e.pos + (ACROSS * across + FRONT * depth + UP * height) * e.aim_height

# 已离手、由许多物件拼成的局部结构按同一轴心等比收放，避免器物与焰尾各走各的。
# 只在人物志使用，手部起势与角色移动仍直接读原姿态。
class StudioScale:
	var brush
	var pivot: Vector3
	var factor: float
	var offset: Vector3

	func _init(v, center: Vector3, at: Vector3, size: float) -> void:
		brush = v
		pivot = center
		offset = at
		factor = size

	func _at(p: Vector3) -> Vector3:
		return offset + (p - pivot) * factor

	func ground(p: Vector3, lift := .0) -> Vector3:
		# 调用方仍在原物件的米制空间组装，落笔时才映射到台面。
		return brush.ground(p, lift)

	func item(key: String, p: Vector3, axis: Vector3, size: float, c: Color, a := 1., roll := .0) -> void:
		brush.item(key, _at(p), axis, size * factor, c, a, roll)

	func prop(key: String, p: Vector3, frame: Basis, c: Color, a := 1.) -> void:
		brush.prop(key, _at(p), frame.scaled_local(Vector3.ONE * factor), c, a)

	func glow(p: Vector3, size: float, c: Color, a := 1., heat := 1.) -> void:
		brush.glow(_at(p), size * factor, c, a, heat)

	func line(p: Vector3, q: Vector3, width: float, c: Color, a := 1., heat := 1.) -> void:
		brush.line(_at(p), _at(q), width * factor, c, a, heat)

	func ribbon(p: Vector3, q: Vector3, width: float, c: Color, a := 1., mode := 0, phase := .0) -> void:
		brush.ribbon(_at(p), _at(q), width * factor, c, a, mode, phase)

	func puff(p: Vector3, size: float, c: Color, a := 1., mode := 1, phase := .0) -> void:
		brush.puff(_at(p), size * factor, c, a, mode, phase)

func draw(v, e, u: float) -> void:
	match e.id:
		"bao_xu_q": _static_echo(v, e, u)
		"bao_xu_w": _lodestone(v, e, u)
		"bao_xu_e": _overload(v, e, u)
		"bao_xu_r": _ball_lightning(v, e, u)
		"fan_rui_q": _miasma(v, e, u)
		"fan_rui_w": _soul_brand(v, e, u)
		"fan_rui_e": _banishment(v, e, u)
		"fan_rui_r": _demon(v, e, u)
		"kong_ming_q": _dive(v, e, u)
		"kong_ming_w": _three_flames(v, e, u)
		"kong_ming_e": _sun_crow(v, e, u)
		"kong_ming_r": _nova(v, e, u)
		"kong_liang_q": _branding_chain(v, e, u)
		"kong_liang_w": _ember_step(v, e, u)
		"kong_liang_e": _brazier(v, e, u)
		"kong_liang_r": _charred_blade(v, e, u)
		"ma_lin_q": _flute(v, e, u)
		"ma_lin_w": _shield_drop(v, e, u)
		"ma_lin_e": _coin(v, e, u)
		"ma_lin_r": _thunder_roll(v, e, u)
		"chen_da_q": _iron_stakes(v, e, u)
		"chen_da_w": _breath_cut(v, e, u)
		"chen_da_e": _quills(v, e, u)
		"chen_da_r": _tiger(v, e, u)
		"yang_chun_q": _fletches(v, e, u)
		"yang_chun_w": _serpent(v, e, u)
		"yang_chun_e": _white_scales(v, e, u)
		"yang_chun_r": _gaze(v, e, u)
		"zheng_tianshou_q": _soul_lock(v, e, u)
		"zheng_tianshou_w": _forge(v, e, u)
		"zheng_tianshou_e": _veins(v, e, u)
		"zheng_tianshou_r": _abyss(v, e, u)
		"mu_chun_q": _throw(v, e, u)
		"mu_chun_w": _vault(v, e, u)
		"mu_chun_e": _wraps(v, e, u)
		"mu_chun_r": _barrage(v, e, u)
		"cao_zheng_q": _cleave(v, e, u)
		"cao_zheng_w": _rot(v, e, u)
		"cao_zheng_e": _incense(v, e, u)
		"cao_zheng_r": _bloodletting(v, e, u)
		"song_wan_q": _stomp(v, e, u)
		"song_wan_w": _guardian(v, e, u)
		"song_wan_e": _balance(v, e, u)
		"song_wan_r": _chasm(v, e, u)
	Marks.draw(v, e)

func _out(t: float) -> float:
	var left: float = clampf(1. - t, 0., 1.)
	return 1. - left * left * left

func _fade(t: float, threshold: float = .55) -> float:
	return 1. - smoothstep(threshold, 1., t)

func _spin(e, angle: float) -> Vector3:
	return e.dir * cos(angle) + e.side * sin(angle)

func _frame(axis_z: Vector3, normal: Vector3, size: Vector3) -> Basis:
	var z: Vector3 = axis_z.normalized()
	var x: Vector3 = normal.cross(z).normalized()
	if x.is_zero_approx():
		x = (Vector3.FORWARD if absf(z.y) > .9 else UP).cross(z).normalized()
	return Basis(x, z.cross(x).normalized(), z).scaled_local(size)

func _covered(e) -> float:
	var offset: Vector3 = e.pos - e.origin
	return clampf(offset.dot(e.dir), 0., e.len)

# 鲍旭。蓝白电心外套一股较宽的冷电晕，断口只保留短暂残光。
func _spark(v, a: Vector3, b: Vector3, width: float, t: float, strength: float) -> void:
	v.ribbon(a, b, width, ARC, strength * .86, 5, t)
	v.line(a, b, width * .12, ICE, strength, 1.55)

func _static_echo(v, e, u: float) -> void:
	var opening: bool = e.phase == "cast"
	if not opening and e.phase != "release":
		return
	var a: float = _out(u) * .82 if opening else _fade(u, .25)
	if a < .005:
		return
	# 残像握在剑格后，着地后锁住实际剑尖。腕甲还在前压，电枝不跟着手臂平移。
	var foot: Vector3 = e.origin - e.dir * .42
	var bite: Vector3 = v.ground(foot + e.side * .65 + e.dir * .48, .025)
	var plunge := .0 if opening else minf(1., u / .065)
	var lifted := 1. - plunge * plunge
	var after: float = maxf(.0, u - .065) if not opening else .0
	var flex := sin(after * 32.) * exp(-8.6 * after)
	var axis: Vector3 = (-UP + e.dir * (.24 + .42 * lifted - .29 * flex) + e.side * (.17 * lifted + .08 * flex)).normalized()
	var grip := bite - axis * 1.635 + UP * (.68 * lifted)
	if opening:
		var set_up := smoothstep(.04, .93, u)
		grip = e.hand.lerp(grip, set_up)
		axis = (axis + e.side * (1. - set_up) - e.dir * (1. - set_up) * 1.22).normalized()
		_spark(v, e.left, grip + axis * .22, .31, u, a)
	elif u >= .065:
		var flash := 1. - smoothstep(.01, .24, after)
		v.glow(bite + UP * .08, .53 + .8 * flash, ICE, a * (.47 + .53 * flash), 1.48)
		for k in 5:
			var t := after - .018 * ((k * 3) % 5)
			if t < .0:
				continue
			var noise := sin(k * 5.08 + e.seed * 2.14)
			var run := _out(t * (4.32 + noise))
			var ray := _spin(e, k * TAU * .2 + .21 + .29 * noise)
			var flank := ray.cross(UP)
			var reach: float = e.r * (.87 + .12 * sin(k * 3.71))
			var tip: Vector3 = v.ground(bite.lerp(e.origin + ray * reach, .13 + .87 * run), .09)
			var kink := flank * (.19 + .16 * noise) * run
			var knot := bite.lerp(tip, .4 + .11 * noise) - kink + UP * (.16 + .22 * flash)
			var fork := knot.lerp(tip, .46) + kink * 1.78 + UP * .13
			var strike := a * (.38 + .62 * (1. - smoothstep(.03, .38, t)))
			var return_arc := 1. - smoothstep(.0, .102, absf(t - .258 + noise * .041))
			_spark(v, bite, knot, .46, t, strike)
			v.ribbon(knot, fork, .41, ARC, strike, 5, t)
			v.ribbon(fork, tip, .32, ICE, strike, 5, t)
			var branch := knot.lerp(tip, .71) - flank * (.62 + .62 * absf(noise)) * run
			v.ribbon(knot, branch, .19, ICE, a * (.26 + .74 * return_arc), 5, t)
			v.puff(tip, .38 + t * .69, ICE, a * (.28 + .54 * return_arc), 5, t)
	var shoulders: Vector3 = foot + UP * (1.59 + .17 * lifted) + e.dir * (.11 + .17 * flex)
	v.prop("jian", grip + axis * .69, _frame(axis, e.dir, Vector3(3.21, 1.97, 1.89)), ICE, a)
	v.ribbon(foot + UP * .28, shoulders, 1.42, ARC, a * .58, 4, u)
	v.puff(shoulders + UP * .33, .58, ICE, a * .77, 5, u)
	for s: float in [-1., 1.]:
		var joint: Vector3 = shoulders + e.side * .42 * s
		var arm: Vector3 = grip - joint if s > .0 else -e.side * .25 - UP * .79
		v.item("scale", joint, arm, .74, ARC, a, .25 * s)
		v.ribbon(joint, joint + arm, .29, ICE, a * .65, 5, u)
	v.line(shoulders + e.side * .42, grip, .067, ICE, a, 1.32)

func _lodestone(v, e, u: float) -> void:
	var socket: Vector3 = e.origin + e.dir * (.46 if e.studio else .81) + UP * 1.08
	var size := .62 if e.studio else 1.
	if e.phase == "cast":
		var thrust := smoothstep(.31, .98, u)
		var axis: Vector3 = (e.dir + UP * (.51 * (1. - thrust)) - e.side * (.44 * sin(PI * u))).normalized()
		var guard: Vector3 = (e.hand + axis * (.17 * size)).lerp(socket, thrust)
		var blade := guard + axis * (1.13 * size)
		var a := _out(u)
		v.prop("jian", guard + axis * (.38 * size), _frame(axis, UP, Vector3(2.69, 1.76, 1.51) * size), ICE, a)
		for s: float in [-1., 1.]:
			var pole: Vector3 = blade + e.side * s * (.52 - .34 * thrust) * size
			_spark(v, pole, guard, .29, u, a)
			v.ribbon(pole, pole.lerp(e.end + UP * .62, .74 * u), .14, ARC, u * .52, 5, u)
	elif e.phase == "release":
		var a := _fade(u, .36)
		if a < .005:
			return
		var tail: Vector3 = e.end + UP * 1.06
		var landing: Vector3 = socket
		if e.longest_pull >= 0:
			var lift: float = e.heights[e.longest_pull]
			tail = e.origins[e.longest_pull] + UP * lift
			landing = e.grips[e.longest_pull] + UP * lift
		var haul := smoothstep(.0, .19 if e.longest_pull >= 0 else .76, u)
		var recoil := sin(PI * haul)
		socket -= e.dir * (.32 * recoil * size)
		var axis: Vector3 = (e.dir + UP * (.18 * recoil)).normalized()
		var blade := socket + axis * (1.13 * size)
		v.prop("jian", socket + axis * (.38 * size), _frame(axis, UP, Vector3(2.69, 1.76, 1.51) * size), ICE, a)
		v.glow(socket, .72 + .87 * recoil, ICE, a * .72, 1.37)
		# 两股感应弧共享一条轴。铁屑越过剑尖后撞在剑格处，沿程切换为短促火星。
		var top := socket
		var bottom := socket
		var tip := landing if e.longest_pull >= 0 else tail.lerp(landing, haul)
		var end_pt := tip.lerp(socket, smoothstep(.41, .83, u))
		for i in mini(4, e.origins.size()):
			var t := clampf(e.age / .31, .0, 1.)
			if t >= 1.:break
			var shade := 1. - smoothstep(.21, 1., t)
			var chest: Vector3 = e.grips[i] + UP * e.heights[i]
			var skid: Vector3 = (e.origins[i] - e.points[i]).slide(UP)
			var side: Vector3 = e.side if i % 2 else -e.side
			# 旧位移线只留贴地铁屑，电弧沿胸甲回弹，避免视觉上接通旁边的友军。
			if t < .63 and skid.length_squared() > .04:
				var grain: Vector3 = v.ground(e.origins[i].lerp(e.points[i], smoothstep(.0, .63, t)), .12)
				v.item("scale", grain, skid.normalized(), .15, STEEL, shade, 11.2 * t)
				v.puff(grain, .39 + .24 * t, DUST, .42 * shade, 1, t)
			var current := chest + skid.limit_length(.48) * (1. - t) + UP * (.13 - .31 * t)
			var kink: Vector3 = current.lerp(chest, .51) + side * (.24 * sin(34. * t + i)) + UP * (.26 * cos(21. * t))
			_spark(v, current, kink, .19, t, shade)
			_spark(v, kink, chest, .21, t, shade)
			for s: float in [-1., 1.]:
				var fork := chest + side * (s * (.24 + .28 * t)) - UP * (.13 + .59 * t)
				_spark(v, chest, fork, .17, t, shade)
				v.item("scale", fork, side, .19, STEEL, shade, s * 8.2 * t)
		for k in 8:
			var t := (k + 1.) * .125
			var theta := 7.7 * t + 9.2 * haul
			var around: Vector3 = e.side * cos(theta) + UP * sin(theta)
			var radius: float = e.width * .39 * t * (1. - .86 * haul)
			var core := socket.lerp(end_pt, t)
			var high := core + around * radius
			var low := core - around * radius
			v.ribbon(top, high, .33, ICE, a, 5, u)
			v.ribbon(bottom, low, .33, ARC, a, 5, u)
			top = high
			bottom = low
			var hit := .31 + .067 * k
			var side := around if k % 2 else -around
			if u < hit:
				var travel := 1. - smoothstep(hit - .21, hit, u)
				var p := socket.lerp(core + side * radius, travel)
				v.item("scale", p, -axis + side * .68, .43 * size, STEEL, a, theta * 1.3 + (1. - travel) * 3.1)
			elif u < hit + .107:
				var burst := (u - hit) / .107
				v.line(socket, socket + (side + axis * .44) * (.13 + .39 * burst) * size, .053, IVORY, a * (1. - burst), 1.45)
		_spark(v, socket, blade.lerp(end_pt, 1. - haul), .3, u, a * .75)
		v.puff(socket, .91 + .76 * haul, ARC, a * (.35 + .42 * recoil), 5, u)

func _overload(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var a: float = _fade(u, .13)
	var guard: Vector3 = e.hand + e.dir * .38
	for s: float in [-1., 1.]:
		_spark(v, guard + e.side * s * .24, guard + e.dir * (.38 + .74 * u), .18, u, a)
	if e.trigger != "learn":
		var dest: Vector3 = e.target + UP * (1.15 if e.studio else e.aim_height)
		var offset: Vector3 = guard - dest
		var joint: Vector3 = dest + offset.limit_length(.98) + UP * (.3 - u * .51)
		# 已经打中才出现过载。施术者离开后不再拖出干扰视野的长连线。
		if offset.length_squared() < 8.41:
			v.ribbon(guard, joint, .19, ARC, a * .71, 5, u)
		_spark(v, joint, dest, .29, u, a)
		v.glow(dest, .74 - u * .48, ICE, a, 1.16)
		if e.trigger == "slow" and not e.studio:
			var knee: Vector3 = e.target + e.side * (.39 + sin(u * 31.) * .13) + UP * .53
			var foot: Vector3 = e.target - e.side * .29 + UP * .13
			_spark(v, dest, knee, .137, u, a)
			_spark(v, knee, foot, .118, u, a)
			v.glow(foot, .29, ICE, a, 1.23)

func _ball_lightning(v, e, u: float) -> void:
	var center: Vector3 = e.origin + UP * 1.18
	var r: float = .0
	var a: float = .0
	var phase: float = .0
	if e.phase == "cast":
		r = 1.63 - .69 * _out(u)
		a = _out(u)
		phase = 4.1 * u
		v.ribbon(e.hand, center + UP * r, .29, ICE, a, 5, u)
		v.ribbon(e.left, center - UP * r, .29, ARC, a, 5, u)
	elif e.phase == "release":
		center = e.target + UP * 1.18
		r = .94 + 1.39 * _out(u * 2.9)
		a = _fade(u, .12)
		phase = 4.1 + _out(u) * 5.4
		var wake: float = _fade(minf(u * 2.55, 1.), .06)
		if wake > .0:
			var start: Vector3 = (e.origin + UP * 1.18).lerp(center, _out(u * 2.))
			_spark(v, start, center, .72, u, wake)
			v.ribbon(start + UP * .56, center, 1.24, ARC, wake * .4, 4, u)
		for i in 7:
			# 外壳崩解时，电弧由不同高度率先落地，再沿地表分叉游走。
			var scatter: float = sin(4.77 * i + e.seed * 3.31)
			var d: Vector3 = _spin(e, i * TAU / 7. + scatter * .236)
			var s := d.cross(UP)
			var fork: Vector3 = center + d * r * (.74 + scatter * .19) + UP * (.81 * cos(i * 3.17 + phase))
			var reach: float = e.r * (.33 + .64 * _out(u * (2.1 + .48 * (i % 4)))) * (.87 + scatter * .12)
			var tip: Vector3 = v.ground(e.target + d.rotated(UP, .34 * scatter) * reach, .09)
			var elbow := fork.lerp(tip, .46) + s * (.68 * cos(i * 7.1 + .47)) + UP * (.49 + .43 * scatter)
			var spark := a * (.78 + .21 * sin(36. * u + i * 5.17))
			v.ribbon(fork, elbow, .62, ARC, spark, 5, u)
			v.ribbon(elbow, tip, .42, ICE, spark, 5, u)
			v.ribbon(elbow, tip - d * .49 - s * 1.14, .23, Color("947fff"), spark * .8, 5, u)
			v.glow(tip, .46 + .18 * scatter, ARC, spark, 1.06)
			if i % 2 == 0:
				v.item("chunk", tip + UP * (sin(PI * u) * (.61 + .34 * scatter)), d, .33, STEEL, a, 12. * u)
	else:
		return
	# 三道倾角不同的球面经圈在落点剥开，见到落地电枝后让出中心。
	var shell: float = a if e.phase == "cast" else _fade(minf(u * 2.21, 1.), .19)
	if shell > .0:
		for i in 3:
			var ring_x: Vector3 = _spin(e, i * PI / 3. + phase)
			var ring_y: Vector3 = UP.rotated(ring_x, .27 * sin(phase + i))
			var last: Vector3 = center + ring_x * r
			for j in 7:
				var theta: float = TAU * (j + 1.) / 7.
				var pt: Vector3 = center + (ring_x * cos(theta) + ring_y * sin(theta)) * r
				v.ribbon(last, pt, .37, ICE if i == 0 else ARC, shell, 5, u)
				last = pt
		v.puff(center, r * 1.27, ARC, shell * .47, 1, u)
		v.glow(center, r * 1.31, ICE, shell * .57, 1.13)


# 樊瑞。符纸借风，金属印、铃、兽面把三种禁制的轮廓分开。
func _miasma(v, e, u: float) -> void:
	if e.phase == "cast":
		if e.studio:
			v = StudioScale.new(v, e.hand, e.hand, .54)
		var wind := smoothstep(.0, .39, u)
		var flick := smoothstep(.38, .89, u)
		var follow := smoothstep(.84, 1., u)
		var axis := (_spin(e, -.58 - .63 * wind + 1.98 * flick - .14 * follow) + UP * (.39 + .55 * wind - .94 * flick)).normalized()
		var tip: Vector3 = e.hand + axis * .99
		v.item("fan", e.hand + axis * .42, axis, 1.14, VIOLET, _out(u), -.77 + 1.28 * flick)
		for k in 4:
			var f := (k - 1.5) / 1.5
			var peel := clampf((u - .38 - .063 * k) * 2.26, .0, 1.)
			var ray := _spin(e, f * .53)
			var torn: Vector3 = tip + e.side * (f * .27) + ray * _out(peel) * (.88 + .29 * f)
			torn += UP * (.31 * sin(PI * peel) - .27 * peel * peel)
			v.item("paper", torn, ray - UP * (peel * .57), .58, LILAC, wind, peel * 4.41 + k)
			v.ribbon(tip, torn, .29, VIOLET, wind * .63, 4, peel)
	elif e.phase == "release":
		var a := _fade(u, .48)
		if a < .005:
			return
		var focus: Vector3 = _stage(e, -.85, -.12) if e.studio else e.target
		var span: float = e.aim_height * .84 if e.studio else e.r
		var size := .24 if e.studio else 1.
		# 中股先到，侧股绕卷。立足于施法时的风向，后续走位、转身都不会带走雾团。
		for k in 5:
			var f := (k - 2.) * .5
			var phase := sin(k * 5.19 + e.seed * 2.76)
			var t := maxf(.0, u - absf(f) * .079)
			var roll := _out(t * (1.95 + .29 * phase))
			var fold := sin(PI * roll) * (.17 + .12 * phase)
			var ray := _spin(e, f * (1.43 + .55 * roll) + fold)
			var p: Vector3 = focus + ray * span * (.15 + .44 * roll + .071 * phase)
			p -= e.dir * (.42 * span * (1. - roll))
			var curl := ray.cross(UP) * ((.78 + .79 * roll) * size)
			var drift := sin(13. * t + k)
			if e.studio:
				p.y = focus.y + .25 + .11 * drift
			else:
				p = v.ground(p, .27 + .13 * drift + .19 * (1. - roll))
			var eddy := p - ray * (.69 * size) + curl * (.44 + .28 * phase)
			v.ribbon(eddy - curl, eddy + curl * 1.28 + UP * (.47 * size), (2.24 + .31 * phase) * size, VIOLET, a * .67, 1, t)
			v.puff(p, (2.56 + 2.51 * roll) * size, Color("563777"), a * .69, 1, t)
			v.puff(eddy + UP * ((.3 + .22 * drift) * size), (1.61 + 1.76 * roll) * size, VIOLET, a * .47, 4, t)
			# 符片在卷流中翻面，虫身沿流线飞，翅膀围绕虫身对称扇动。
			var drop := smoothstep(.04, .95, t)
			var slip := p - curl * (.73 - .39 * drift) + UP * ((1.24 if e.studio else 2.03) * (1. - drop) + .42 * size * drift)
			slip.y = maxf(p.y + .13 * size, slip.y)
			var fall := -UP + ray * (.92 - .59 * drop) + curl * (.23 * drift)
			v.prop("paper", slip, _frame(fall, FRONT + ACROSS * sin(7. * t + k) if e.studio else ray + UP * drift, Vector3.ONE * (.356 if e.studio else .74)), LILAC, a)
			var beat_phase := 9. * t + k
			var bug := p + curl * sin(beat_phase) + UP * ((.42 if e.studio else .61) + (.21 if e.studio else .34) * cos(k * 3. + t * 17.))
			var body := (ray.cross(UP) * cos(beat_phase) + ray * .29 - UP * .31 * sin(k * 3. + t * 17.)).normalized() * .202
			var insect_size := .52 if e.studio else 1.
			v.glow(bug, .26 * insect_size, Color("c0ff70"), a, 1.38)
			v.line(bug - body * insect_size, bug + body * (.41 * insect_size), .04 * insect_size, MINT, a, .92)
			if k % 2 == 0:
				var wing := body.cross(UP).normalized() * (.16 * insect_size)
				var lift := wing.cross(body).normalized() * (.12 * insect_size * sin(t * 61. + k))
				v.item("leaf", bug + (wing + lift) * .63, wing + lift, .29 * insect_size, MINT, a * .74, k)
				v.item("leaf", bug + (lift - wing) * .63, lift - wing, .29 * insect_size, MINT, a * .74, -k)
		if e.studio:
			v.puff(focus + UP * .16, 1.07 + u * .38, INK, a * .8, 4, u)
		else:
			v.puff(focus + UP * .44, 2.21 + u * 1.67, INK, a * .83, 4, u)

# 摄魂咒只在已选位置卷起三股魂索，符纸是施术媒介，不模拟敌人身上的护盾或命中次数。
func _soul_brand(v, e, u: float) -> void:
	var focus: Vector3 = _stage(e, -.902, -.076) if e.studio else e.target
	var radius: float = e.aim_height * .547 if e.studio else e.r * .946
	var scale_m := .468 if e.studio else 1.
	var violet := Color("8542d4")
	var ember := Color("cc92ff")
	if e.phase == "cast":
		var lift := smoothstep(.0, 1., u)
		var axis := (_spin(e, -.75 + 1.16 * lift) + UP * (-.39 + 1.46 * lift)).normalized()
		var tip: Vector3 = e.hand + axis * (.98 * scale_m)
		# 人物志模型已握羽扇，扇口只留挑起的三缕紫火。
		if not e.studio:
			v.item("fan", e.hand.lerp(tip, .486), axis, 1.14, VIOLET, _out(u), -.46 + .93 * lift)
		v.ribbon(e.hand, tip, .187 * scale_m, INK, _out(u), 4, u)
		for i in 3:
			var spread: Vector3 = e.side * (i - 1.) * scale_m
			var plume := tip + spread * .386 + UP * (.31 + .27 * sin(PI * u + i * .46)) * scale_m
			v.ribbon(tip - axis * (.27 * scale_m), plume, .268 * scale_m, violet, _out(u), 3, u)
			v.glow(plume, .214 * scale_m, ember, u, 1.23)
			var ray := _spin(e, i * TAU / 3. + .24 - .46 * (1. - lift))
			var point: Vector3 = v.ground(focus + ray * radius, .082)
			v.ribbon(point, point + (UP * .823 - ray * .313) * scale_m * lift, .324 * scale_m, violet, u * .68, 4, u)
		return
	if e.phase != "release":
		return
	var a := _fade(u, .574)
	var sweep := 1. - pow(1. - u, 2.54)
	var fray := smoothstep(.018, .218, u)
	var knot := focus + UP * (.159 + scale_m * (.796 + .441 * (1. - sweep)))
	# 三股钩曲的索尾先挑离地面，再朝中心绞紧。开头的短亮线标记咒印落点。
	v.puff(knot, 1.38 * scale_m, INK, a * .75, 4, u)
	v.line(focus + UP * .13, knot + UP * (.46 * scale_m), .148 * scale_m, LILAC, _fade(u * 2.76, .073), 1.41)
	for i in 3:
		var angle := i * TAU / 3. + .24
		var draw_in := clampf((u - i * .038) * 1.17, .0, 1.)
		var travel := smoothstep(.0, 1., draw_in)
		var last := knot
		for j in 6:
			var f := (j + 1.) / 6.
			var bend := (1. - f) * (1.63 + .861 * sweep)
			var radial := _spin(e, angle + bend + 1.38 * sweep)
			var length_m := radius * f * (1. - .701 * travel)
			var height := .119 + scale_m * (.198 + .637 * sin(PI * f + .27 * i))
			var p: Vector3 = focus + radial * length_m + UP * height
			if j == 5:
				p = v.ground(p, .12 + .175 * scale_m)
			var width := (.515 - .294 * f) * scale_m
			v.ribbon(last, p, width, violet if j < 4 else VIOLET, a * .88, 6, u)
			if j == 0 or j == 4:
				v.line(last, p, .058 * scale_m, ember, a, 1.22)
			last = p
		# 同一张符沿折痕裂为两截，末端减速，烟火从符脚升起。
		var progress := 1. - travel * .933
		var heading := _spin(e, angle + (1. - progress) * (1.63 + .861 * sweep) + 1.38 * sweep)
		var tangent := heading.cross(UP)
		var strip := focus + heading * (radius * progress * (1. - .701 * travel))
		strip += UP * (.145 + scale_m * (.334 + .97 * sin(PI * travel) + .62 * travel))
		var size := scale_m * (1. - .53 * travel)
		var blade := (UP + tangent * (.73 - 1.4 * travel)).normalized()
		var normal := FRONT if e.studio else (heading + UP * .681).normalized()
		for s: float in [-1., 1.]:
			var axis := blade + tangent * s * (.506 * fray + .143 * sin(u * 19. + i))
			var chip := strip + (blade * .214 + tangent * (.192 * fray)) * s * size
			v.prop("paper", chip, _frame(axis, normal, Vector3(.879, .711, .437) * size), LILAC, a)
		v.ribbon(strip - heading * (.14 * size), strip + (UP * .771 + tangent * .425) * size, .517 * size, violet, a, 3, u)
		v.glow(strip, .271 * size, ember, a * .86, 1.27)
		# 索头向下折钩，三爪留有空隙，残火停在足下。
		var barb := _spin(e, angle + 1.38 * sweep)
		var turn := knot + (barb * .49 + UP * .294) * scale_m
		var tail := focus + barb * (.338 * scale_m) + UP * .118
		v.ribbon(turn, tail, .195 * scale_m, violet, a, 3, u)
		v.line(turn, knot + UP * (.46 * scale_m), .063 * scale_m, LILAC, a, 1.11)

func _banishment(v, e, u: float) -> void:
	var opening: bool = e.phase == "cast"
	if not opening and e.phase != "release":
		return
	var a: float = _out(u) * .68 if opening else _fade(u, .59)
	if a < .005:
		return
	# 先加速合门，撞闩以后门轴微退、门铃继续向内甩。两侧不同时归静。
	var strike := .105
	var drive := .0 if opening else minf(1., u / strike)
	var age := .0 if opening else maxf(.0, u - strike)
	var knock := sin(37. * age) * exp(-13. * age)
	var seam := minf(.04, .057 / maxf(e.r, .1))
	var gap: float = 1. - .23 * _out(u) if opening else lerpf(.77, seam, drive * drive) + .089 * maxf(.0, knock)
	var rise: float = 2.4 * _out(u) if opening else 2.4 - .14 * knock - 2.1 * smoothstep(.44, 1., u)
	# 两翼斜对向合拢，略加后仰。侧面仍看得见门楣、铰边和高低错落的悬铃。
	var across: Vector3 = _spin(e, 1.28)
	var front := across.cross(UP)
	var lean := (UP - front * .34).normalized()
	if e.studio:
		# 门扇在扇袖下方迎面闭合。门洞窄而高，保持能从正面看到两枚「令」字与铜铃。
		v = StudioScale.new(v, e.target, _stage(e, -.945, .066, .084), .29)
		across = ACROSS
		front = FRONT
		lean = (UP - front * .108).normalized()
		gap = seam + (gap - seam) * .265
		rise *= 1.57
	var sill: Vector3 = e.target - front * .52
	for s: float in [-1., 1.]:
		var foot: Vector3 = v.ground(sill + across * s * gap * e.r, .07)
		var top: Vector3 = foot + lean * rise
		var wing := (across * s + front * (.49 + .22 * (1. - u if opening else drive) + .23 * knock)).normalized()
		var outer := top + wing * 1.87 + UP * .17
		v.ribbon(foot, top, .75, INK, a, 4, u)
		v.line(foot, top, .071, LILAC, a, 1.04)
		v.ribbon(top - UP * .07, outer + UP * .27, .45, VIOLET, a, 6, u)
		v.line(outer, outer - lean * rise, .069, GOLD, .81 * a, .91)
		var panel := top + wing * .89 - lean * (rise * .48)
		var cover := 1.18 * rise
		if e.studio:
			cover *= .96
			panel += lean * .17
		v.prop("tablet", panel, _frame(lean, front + UP * .34 - across * s * .43, Vector3(4.1, 2.13, cover)), INK, a * .84)
		v.ribbon(foot - wing * .05, outer - lean * rise, .94, VIOLET, a * .71, 1, u)
		var swing := .13 * u if opening else (.13 + .37 * drive - 1.12 * sin((19. + s * .87) * age)) * exp(-3.7 * age)
		var down := -UP * cos(swing) + wing * sin(swing)
		var hanging := smoothstep(.19, .93, rise)
		var bell := outer + down * (.63 * hanging)
		v.line(outer, bell - down * (.17 * hanging), .037, GOLD, a * hanging, .7)
		v.item("bell", bell, -down, .57, GOLD, a * hanging, s)
		if age > .0:
			var jet := _out(age * 4.9)
			v.ribbon(foot + UP * .16, foot + wing * (2.27 * jet) + front * (.81 * jet) + UP * (.16 + .38 * jet), 1.12, VIOLET, a * .73, 4, age)
	if age > .0:
		var billow := _out(age * 4.5)
		v.puff(sill + UP * .27 + front * (.88 * billow), 1.29 + 2.04 * billow, INK, a, 4, age)
		v.ribbon(sill + lean * rise * (1. - .74 * age), sill + UP * .09, 1.22, LILAC, a * .61, 1, age)
		v.line(sill, sill + lean * (rise + .41), .113 * (1. - u), LILAC, 1. - smoothstep(.04, .34, age), 1.27)

func _demon(v, e, u: float) -> void:
	if e.phase == "cast":
		if e.studio:
			var crest := _stage(e, -.925, -.045, .89)
			var fan := (UP * .77 - ACROSS * (.38 + .29 * u)).normalized()
			v.item("fan", e.hand + fan * .263, fan, .59, BLOOD, _out(u) * .59, -.37)
			for s: float in [-1., 1.]:
				var horn := crest + ACROSS * s * .385 + UP * (.135 + u * .371)
				v.ribbon(crest - UP * .62 + ACROSS * s * .164, horn, .274, INK, _out(u), 4, u)
				v.line(horn - UP * .19, horn - ACROSS * s * .082 + UP * .075, .035, HOT, u, 1.37)
				v.glow(crest + ACROSS * s * .135, .158, BLOOD, u, 1.41)
			return
		var summit: Vector3 = e.pos + UP * (1.83 + .72 * u)
		v.item("fan", e.hand + UP * .48, UP, 1.36, BLOOD, _out(u), -.37)
		for s: float in [-1., 1.]:
			var plume: Vector3 = summit + e.side * s * 1.19 + UP * u * .76
			v.ribbon(e.pos + e.side * s * .53 + UP, plume, .76, INK, _out(u), 4, u)
			v.line(plume - UP * .52, plume - e.side * s * .25 + UP * .26, .084, HOT, u, 1.37)
			v.glow(summit + e.side * s * .48, .52, BLOOD, u, 1.41)
	elif e.phase == "release":
		var a: float = _fade(u, .55)
		var fire: float = _fade(u, .27)
		var rise: float = _out(u * 3.4)
		# 烟焰先到，两角向外挑起。额甲最后凝实，散去时颊片先脱开，灼眼多留一瞬。
		var form := smoothstep(.017, .157, u)
		var shed := smoothstep(.577, .932, u)
		var metal := form * (1. - shed)
		var embers := a * (.37 + .63 * _out(u * 9.7))
		var across: Vector3 = _spin(e, -.43 + .12 * rise)
		var front := across.cross(UP)
		var tilt := .43 + .39 * rise
		var face: Vector3 = e.target + UP * (2.84 + .783 * rise + .183 * shed) - front * (.315 + .238 * rise)
		if e.studio:
			# 魔面移到执扇的一侧，翘起的眉角在扇尖下留白。面甲朝前，前额略向后仰。
			v = StudioScale.new(v, e.target, _stage(e, -.925, -.045), .29)
			across = ACROSS.rotated(UP, .082 * sin(PI * u))
			front = across.cross(UP)
			tilt = .124 + .159 * rise
			face = e.target + UP * (3.28 + 1.46 * rise - 1.07 * u * u)
		var normal := front * cos(tilt) + UP * sin(tilt)
		var crown := UP * cos(tilt) - front * sin(tilt)
		var brow := face + crown * .48
		# 战场用宽额甲把角根扣在一起，下缘止于眉下，颌间正对真实受击者。
		var plate := face - normal * .14 + crown * (.623 + .37 * shed)
		var plate_size := Vector3(4.06, 2.21, 1.79)
		if e.studio:
			plate = face - normal * .14 + crown * .37 * shed
			plate_size = Vector3(3.85, 2.21, 2.97)
		v.puff(brow - normal * .31, 4.57 + .49 * (1. - form), INK, a * .93, 1, u)
		v.prop("scale", plate, _frame(-crown + normal * (.53 * shed), normal, plate_size), INK, metal)
		v.ribbon(brow + crown * .88, plate - crown * (plate_size.z * .47), 1.12, COAL, a * .87, 4, u)
		for s: float in [-1., 1.]:
			var outwards := across * s
			var peel := smoothstep(.491 + .031 * s, .888 + .031 * s, u)
			var split := (.258 * (1. - form) + .854 * peel) * (.54 if e.studio else 1.)
			var cheek := face + outwards * ((.81 if e.studio else 1.124) + split)
			cheek += normal * (.22 + .173 * peel) - crown * (.26 + .731 * peel * peel + .42 * (1. - form))
			var jaw := (-crown - outwards * .47).rotated(normal, s * (.61 * peel - .23 * (1. - form)))
			var shell := _out(u * 7.94) * (1. - peel)
			v.prop("scale", cheek, _frame(jaw, normal, Vector3(2.12, 1.14, 2.03)), COAL, shell)
			var eye := brow + outwards * .284 + normal * .65 - crown * .21
			var brow_end := eye + outwards * .921 + crown * .37
			v.ribbon(eye - crown * .11, brow_end + crown * .08, .691, INK, a, 4, u)
			v.line(eye, brow_end, .157, HOT, embers, 1.53)
			v.glow(eye + outwards * .34 + normal * .093, .448, GOLD, embers, 1.45)
			var root := brow + outwards * (.77 + .253 * shed) + crown * (.35 + .16 * shed)
			var bend := root + outwards * 1.08 + crown * (.24 + .49 * rise - .39 * shed)
			var horn := bend - outwards * (.397 - .62 * shed) + crown * 1.19 + normal * .24
			v.prop("scale", (root + bend) * .5, _frame(bend - root, normal, Vector3(1.64, 2.07, 1.81)), INK, embers)
			v.prop("scale", (bend + horn) * .5, _frame(horn - bend, normal, Vector3(.84, 1.39, 1.49)), COAL, embers)
			v.line(root + normal * .19, bend + normal * .17, .081, COAL, embers, 1.14)
			v.ribbon(bend, horn + crown * .49, .54, HOT, a * .72, 3, u)
			var tusk := (-crown - outwards * .22).rotated(normal, s * .61 * peel).normalized()
			var fang := cheek + normal * .35 + tusk * (.36 + .32 * peel)
			v.prop("scale", fang, _frame(tusk, normal, Vector3(.59, .67, 1.37)), IVORY, shell)
			v.line(fang - tusk * .296, fang + tusk * .571, .095, IVORY, shell, 1.15)
			v.ribbon(cheek, e.target + outwards * 2.37 + UP * .21, 1.16, BLOOD, fire * .72, 3, u)
		# 火锋贴地卷过，横向翻起焰舌。疏密、高度和燃尽时刻彼此错开。
		for k in 9:
			var jitter: float = sin(k * 4.17 + e.seed * 3.62)
			var ray := _spin(e, k * TAU / 9. + .19 * jitter + .24 * rise)
			var side := ray.cross(UP)
			var age: float = clampf((u - .039 * (k % 4)) * 1.14, .0, 1.)
			var weight := fire * _fade(age, .26) * (.76 + .18 * jitter)
			var dist: float = e.r * (.26 + .65 * _out(age * 3.45)) * (.84 + .15 * jitter)
			if e.studio:
				dist *= 1.88
			var tip: Vector3 = v.ground(e.target + ray * dist, .16)
			var cusp := tip - ray * (.66 + .48 * jitter) + side * (1.26 + .51 * jitter)
			var tongue := tip + UP * (.83 + .61 * jitter + .57 * sin(age * PI)) + side * .46
			if e.studio:
				# 前沿的低焰让出獠牙，靠后的焰舌向两颊收束。
				tongue.y = lerpf(tip.y, tongue.y, .76 - .24 * ray.dot(front))
				cusp = tip.lerp(cusp, .73)
			v.ribbon(cusp, tip, 1.26 + .39 * jitter, COAL, weight, 3, age)
			v.ribbon(tip, tongue, .91 + .36 * jitter, HOT, weight, 3, age)
			v.puff(cusp + UP * .37, 2.23 + .65 * jitter, INK, a * .49, 1, age)
			var flake: Vector3 = tip - ray * .54 + UP * (.36 + sin(PI * age) * (1.31 + .64 * (k % 3)))
			v.item("paper", flake, UP + ray * .93, .51, COAL, a, 9. * age + k)
			v.glow(flake + UP * .16, .138, HOT, a, 1.29)


# 孔明。翅尖在展开时滞后，俯冲时先折，弓弦、尾羽都沿实走轨迹送出。
func _studio_dive(v, e, u: float, rush: float, lift: float, folded: float, a: float) -> void:
	# 弓手侧身。让羽根落在背囊两边，前翼从弓梢后掠出，离弦后两翼向后收紧。
	var across := Vector3(.529919, .0, -.848048)
	var front := across.cross(UP)
	var root: Vector3 = e.pos - front * .396 + UP * (1.08 + .47 * lift - .53 * rush)
	for s: float in [-1., 1.]:
		var shoulder := root + across * s * .276
		var wing := across * s * (.48 + lift * (.482 - .328 * folded))
		wing += UP * (.21 + .438 * lift - .54 * rush + .085 * sin(PI * rush)) - front * (.071 + rush * .166)
		v.ribbon(shoulder, shoulder + wing, .173, GOLD, a, 3, u)
		for j in 4:
			var f := .26 + .23 * j
			var p := shoulder + wing * f
			var barb := across * s * (.179 + .17 * f) - front * (.215 + .15 * rush)
			barb += UP * (-.731 + .343 * f + .136 * sin(PI * rush + f)) * (1. - .39 * folded)
			v.item("feather", p + barb * .49, barb, barb.length() * 1.09, HOT if j % 2 else GOLD, a, s * .64)
			v.ribbon(p, p + barb * 1.23, .147, HOT, a * .78, 3, u)
		if _covered(e) > .16:
			var back: Vector3 = v.ground(e.pos - front * (.41 + .49 * rush) + across * s * .866, .203)
			var wake := back.lerp(shoulder + wing, .44) + across * s * (.21 + .17 * rush) + UP * .118
			v.ribbon(back, wake, .258, COAL, a * .59, 3, u)
			v.ribbon(wake, shoulder + wing, .291, HOT, a * .76, 3, u)
			v.item("feather", back + UP * (.49 * (1. - u)), -front + across * s * .62, .439, GOLD, a, 8. * u)
	v.puff(root, .574, GOLD, a * .8, 3, u)

func _fire_bow(v, e, u: float) -> void:
	# 取左手弓把和右手弦扣。短焰贴弓背分两路走到弓梢，赤翎向外翻，末段收向翼根。
	var pull := smoothstep(.0, .83, u)
	var flare := _out(u * 1.24)
	var fold := smoothstep(.716, 1., u)
	var nock: Vector3 = e.left.lerp(e.hand, pull)
	for s: float in [-1., 1.]:
		var side: Vector3 = e.side * s
		var limb: Vector3 = e.left - UP * s * .367 + e.dir * .141
		var tip: Vector3 = e.left - UP * s * .673 - e.dir * .117
		v.line(tip, nock, .038, IVORY, flare, 1.13)
		v.ribbon(e.left, limb, .139, HOT, flare, 3, u)
		v.ribbon(limb, tip, .106, GOLD, flare, 3, u)
		v.glow(tip, .229, GOLD, flare, 1.23)
		var shoulder: Vector3 = e.pos + side * .39 + UP * 1.22
		var hinge: Vector3 = (e.left + e.dir * .191 - UP * s * .22).lerp(shoulder, fold)
		var spread: Vector3 = side * (.17 + .774 * flare - .473 * fold)
		spread += e.dir * (.28 - .396 * fold) + UP * (.063 - .215 * s) * (1. - fold)
		v.ribbon(hinge, hinge + spread, .215, GOLD, flare, 3, u)
		for j in 3:
			var f := j * .5
			var open := _out((u - .047 * j) * 1.45)
			var root := hinge + spread * (.19 + .386 * f)
			var quill: Vector3 = side * (.67 - .284 * f) - e.dir * (.249 + .907 * f)
			quill += UP * (.158 * sin(u * PI + f) + (.054 - .207 * s) * (1. - fold))
			quill *= .31 + .689 * open
			var normal: Vector3 = UP + e.dir * .429 - side * (.19 + .27 * f)
			var size := Vector3(1.56, 1.11, 1.04) * quill.length()
			v.prop("feather", root + quill * .485, _frame(quill, normal, size), HOT if j != 1 else GOLD, open)
			v.ribbon(root, root + quill * 1.166, .257 - .056 * f, HOT if j else COAL, open, 3, u)
			v.line(root + quill * .127, root + quill * .853, .037, GOLD, open, 1.11)

func _dive(v, e, u: float) -> void:
	if e.phase == "cast":
		if not e.studio:
			_fire_bow(v, e, u)
			return
		var nock: Vector3 = e.hand.lerp(e.left, 1. - u)
		v.line(e.left + UP * .61, nock, .038, IVORY, _out(u))
		v.line(e.left - UP * .61, nock, .038, IVORY, _out(u))
		for s: float in [-1., 1.]:
			var barb: Vector3 = nock - e.dir * .24 + e.side * s * u * .32
			var size := .49 if e.studio else 1.
			v.item("feather", barb, (-e.dir + UP * .85).normalized(), .94 * size, HOT, u, s * .48)
			v.glow(barb, .47 * size, GOLD, u)
	elif e.phase == "release":
		var advance: float = _covered(e)
		var clipped := Marks.clipped(e)
		var rush := (advance + clipped) / maxf(.01, e.len + clipped)
		var lift: float = smoothstep(.0, maxf(.01, float(e.fx.get("windup", .4))), e.age)
		var a: float = _fade(u, .63)
		var root: Vector3 = e.pos + UP * (1.22 + .81 * lift - 1.27 * rush)
		var folded: float = smoothstep(.64, 1., rush)
		if e.studio:
			_studio_dive(v, e, u, rush, lift, folded, a)
			return
		var brake := Marks.stopped(e)
		root += UP * (.27 * sin(PI * brake))
		for s: float in [-1., 1.]:
			var shoulder: Vector3 = root + e.side * s * .39
			var wing: Vector3 = e.side * s * (.44 + lift * (1.18 - .83 * folded))
			wing += UP * (.98 * lift - 1.07 * rush + .16 * sin(PI * rush)) - e.dir * (.13 + rush * 1.18)
			# 停步时两翼先下压再向后收。外侧飞羽晚于肩根翻起。
			wing += UP * (.53 * brake - .17 * sin(PI * brake)) - e.side * s * (.31 * brake)
			v.ribbon(shoulder, shoulder + wing, .39, GOLD, a, 3, u)
			for j in 4:
				var f: float = .26 + .23 * j
				var p: Vector3 = shoulder + wing * f
				var fold := smoothstep(.061 * j, .71 + .061 * j, brake)
				var quill: Vector3 = (-e.dir * (1.13 - .21 * f) + UP * (f - .71 - .51 * rush + .92 * fold) + e.side * s * .29).normalized()
				v.item("feather", p + quill * .46, quill, 1.02 + f * .52, HOT if j % 2 else GOLD, a, s * .52)
				v.ribbon(p, p + quill * 1.31, .34, HOT, a * .72, 3, u)
			if advance > .16:
				var back: Vector3 = v.ground(e.pos - e.dir * minf(5.7, advance) + e.side * s * 1.19, .44)
				var wake: Vector3 = back.lerp(shoulder + wing, .44) + e.side * s * (.51 + .31 * rush) + UP * .37
				v.ribbon(back, wake, .44, COAL, a * .59, 3, u)
				v.ribbon(wake, shoulder + wing, .69, HOT, a * .76, 3, u)
				v.item("feather", back + UP * (.83 * (1. - u)), (-e.dir + e.side * .62 * s).normalized(), .86, GOLD, a, 8. * u)
		v.puff(root + e.dir * .37, 1.08, GOLD, a * .8, 3, u)

func _three_flames(v, e, u: float) -> void:
	if e.phase == "cast":
		var cup: Vector3 = e.left + UP * .24
		if e.studio:
			var float_to := _stage(e, -.93, -.083, .93)
			var seat: Vector3 = e.left.lerp(float_to, .32 + .68 * smoothstep(.0, 1., u))
			v.ribbon(e.left, seat, .066, GOLD, u * .67, 3, u)
			v = StudioScale.new(v, cup, seat, .446)
		v.item("lotus", cup, e.dir, 1.01, GOLD, _out(u))
		for i in 3:
			var spark: Vector3 = cup + _spin(e, i * TAU / 3. + u * 4.) * .36 + UP * (.28 + u * .46)
			v.ribbon(cup, spark, .27, FLAMES[i], u, 3, u)
			v.glow(spark, .29, FLAMES[i], u, 1.46)
	elif e.phase == "release":
		var a: float = _fade(u, .56)
		var height := .16
		if e.studio:
			v = StudioScale.new(v, e.target, _stage(e, -.93, -.083), .399)
			height += 2.53 * (1. - _out(u * 6.2))
		v.item("lotus", e.target + UP * height, e.dir, 2.03, GOLD, _fade(u, .16) * .82)
		for i in 3:
			var tint: Color = FLAMES[i]
			var head: Vector3 = e.target + UP * 1.02
			var last: Vector3 = head
			for j in 8:
				var t: float = u - (7. - j) * .042
				var ray: Vector3 = _spin(e, i * TAU / 3. + t * (4.36 - .14 * i))
				var dist: float = e.r * (.13 + (.64 - i * .049) * _out(t * 1.56 + .42))
				var h: float = .27 + (1.19 + .32 * i) * (1. - t) + .46 * sin(t * TAU + i * .46)
				if e.studio:
					dist *= 1.23
					h = maxf(.38, h * 1.51 + .48 + .236 * i)
				head = e.target + ray * dist + UP * h
				if j == 7 or (j % 2 == 1 and h < .9):
					head = v.ground(head, h)
				if j > 0:
					v.ribbon(last, head, .11 + .087 * j, tint, a * (.25 + j * .086), 3, u)
				last = head
			v.puff(head, 1.42, tint, a, 3, u)
			v.glow(head, .69, IVORY, a * .88, 1.26)
			var axis: Vector3 = UP + e.dir * .31
			if e.studio:
				axis += ACROSS * .35 * sin(6. * u + i)
				v.line(head, head + axis * .62, .056, tint, a, 1.23)
			v.item("petal", head + UP * .64, axis.normalized(), .82, tint, a, 5. * u + i)

func _sun_crow(v, e, u: float) -> void:
	if e.phase == "cast":
		var aim: Vector3 = e.left + e.dir * .39
		v.item("arrow", aim, e.dir, 1.73, HOT, _out(u), u * 2.)
		v.item("coin", aim + e.dir * .28, e.side, .69 + .66 * u, GOLD, _out(u), PI * .5)
		for j in 3:
			var tail: Vector3 = -e.dir * .83 + UP * (.6 - .49 * j)
			v.item("feather", aim + tail, tail.normalized(), .84, COAL, u, j * .71)
	elif e.phase == "release":
		var a: float = _fade(u, .24)
		var start: Vector3 = e.origin + UP * 1.24
		var tip: Vector3 = e.end + UP * .88
		var point: Vector3 = start.lerp(tip, .64 + .36 * _out(u * 6.1))
		v.item("arrow", point - e.dir * .63, e.dir, 2.29, IVORY, a, 7. * u)
		var last: Vector3 = start.lerp(point, .71 * u)
		v.line(last, point, .064 - .034 * u, IVORY, a, 1.29)
		v.glow(point, 1.17, GOLD, a, 1.38)
		for i in 7:
			var wave: float = sin(i * 4.23 + e.seed * 9.9)
			var sign_i: float = -1. if i % 2 else 1.
			var f: float = (i + 1.) / 7.
			var joint: Vector3 = start.lerp(point, lerpf(.71 * u, 1., f))
			joint += (UP * sin(i * 2.1 + 14. * u) + e.side * wave) * .24 * sin(PI * f)
			v.ribbon(last, joint, .59 + .17 * wave, HOT, a * .82, 3, u)
			var p: Vector3 = last.lerp(joint, .41 + .31 * wave)
			var t: float = clampf(u * 1.29 - i * .026, 0., 1.)
			var drift: Vector3 = e.side * sign_i * (.69 + wave * .29) + e.dir * (.71 + .46 * wave)
			var curve: Vector3 = p + drift * (.91 + t) + UP * ((.68 + .32 * wave) * sin(PI * t))
			var quill: Vector3 = (-e.dir * .61 + UP * (1.04 + wave * .44 - 1.23 * t) + drift * .53).normalized()
			v.ribbon(p, curve, .49, COAL, a * .76, 3, u)
			v.item("feather", curve + quill * .42, quill, .94 + .31 * wave, HOT if i % 3 else GOLD, _fade(t), sign_i * t * 4.5)
			if i % 2:
				v.glow(curve, .27, GOLD, a, 1.17)
			last = joint

func _nova(v, e, u: float) -> void:
	var nest := .0
	if e.studio:
		# 日卵在箭筒外侧孵化，翅膀向两旁展平，碎壳单独沿抛物线落回台面。
		nest = 6.37
		v = StudioScale.new(v, e.pos, _stage(e, .872, -.19), .155)
	if e.phase == "cast":
		var orb: Vector3 = e.pos + UP * (1.51 + .96 * u + nest)
		var coat := _out(u)
		var plumes := .47
		if not e.studio:
			# 从冠顶上方聚拢，最后一刻才落到破壳高度。下缘透光，火色集中在鳞尖。
			orb = e.pos + UP * (3.04 + .164 * sin(PI * u) - .57 * smoothstep(.685, 1., u))
			coat *= .57 + .214 * u
			plumes = .052
		for i in 8:
			var ray: Vector3 = _spin(e, TAU * i / 8. + u * 2.1)
			var p: Vector3 = orb + ray * (1.49 - .8 * _out(u))
			v.prop("scale", p, _frame(UP - ray * .31, ray, Vector3(1.57, 1.41, 1.9)), GOLD, coat)
			v.ribbon(p - UP * plumes, orb + UP * .94, .33, HOT, u, 3, u)
			if not e.studio and i % 2 == 0:
				v.line(p + UP * .287, p - ray * .271 + UP * .837, .055, GOLD, coat, 1.18)
		v.glow(orb, 2.21 if e.studio else 1.68, IVORY, u, 1.55)
	elif e.phase == "release":
		var orb: Vector3 = e.origin + UP * (2.47 + sin(u * PI) * 1.07 + nest)
		var a: float = _fade(u, .37)
		var open: float = _out(u * 3.2)
		var across := _spin(e, -.43)
		var front := across.cross(UP)
		if e.studio:
			across = ACROSS.rotated(UP, .285 - .45 * open)
			front = across.cross(UP)
		var crest := orb + UP * (.53 + .54 * open) + front * .34
		var breast := orb if e.studio else orb + UP * .218 - front * .248
		v.puff(breast, 1.56 + .39 * open, HOT, a * .72, 3, u)
		v.glow(orb, 1.16 - .64 * u, IVORY, a, 1.39)
		v.ribbon(orb - front * .36, crest, .76, GOLD, a, 3, u)
		v.item("scale", crest, (front - UP * .3).normalized(), .89, GOLD, a)
		v.item("dagger", crest + front * .47 - UP * .12, (front - UP * .31).normalized(), .67, HOT, a)
		for s: float in [-1., 1.]:
			var elbow: Vector3 = orb + across * s * 1.88 * open + UP * (1.14 - u) - front * .52
			v.ribbon(orb, elbow, .56, GOLD, a, 3, u)
			v.item("feather", crest + UP * .39 + across * s * .18, (UP - front * .78 + across * s * .62).normalized(), 1.01, HOT, a, s * .62)
			v.glow(crest + front * .22 + across * s * .19, .17, IVORY, a, 1.29)
			for i in 5:
				var f: float = i * .25
				var root: Vector3 = orb.lerp(elbow, .37 + .63 * f)
				var shaft: Vector3 = across * s * (.32 + open * (1.08 + .57 * f)) - front * (.39 + .83 * f)
				shaft += UP * (-1.09 + 1.72 * f + .52 * sin(PI * u + f))
				var tip: Vector3 = root + shaft * (.61 + .87 * open)
				v.item("feather", root.lerp(tip, .48), shaft.normalized(), root.distance_to(tip) * 1.1, GOLD if i % 2 else HOT, a, s * .55)
				v.ribbon(root, tip, .44, HOT, a * .66, 3, u)
			# 炎尾自翼根分开，先沿肩外展，再向下回钩。双翼与破壳高度保持不变。
			var fork := orb + across * s * (.216 + .13 * open)
			var tail := orb - UP * .833 + across * s * (1.013 + .318 * open) + front * .137
			var curl := tail - UP * (1.17 + .69 * u) + across * s * (.443 + .387 * sin(u * TAU)) + front * .59
			if e.studio:
				fork = orb
				tail = orb - UP * 1.21 + across * s * .32 + front * .83
				curl = tail - UP * (.71 + u) + across * s * (.91 + .56 * sin(u * TAU)) + front * .51
			v.ribbon(fork, tail, .53, HOT, a, 3, u)
			v.ribbon(tail, curl, .37, GOLD, a, 3, u)
		for i in 8:
			var noise: float = sin(i * 3.94 + e.seed * 8.26)
			var ray: Vector3 = _spin(e, i * TAU / 8. + 2.1 + noise * .27)
			var edge: Vector3 = v.ground(e.origin + ray * (e.r * (.82 + .13 * noise)), .16)
			if e.studio:
				edge += ray * (1.85 + .687 * noise)
			var t: float = clampf(u * (1.36 + .26 * noise), 0., 1.)
			var shell: Vector3 = (orb + ray * .69).lerp(edge, _out(t))
			shell += (UP * (1.29 + .59 * (i % 4)) + ray.cross(UP) * noise) * sin(PI * t)
			v.item("scale", shell, (UP - ray * .31).normalized(), 1.27 - .72 * u, GOLD, _fade(u, .66), 8. * u + i)
			var tail: Vector3 = shell - ray * (.43 + .21 * noise) + UP * (.41 - .84 * cos(PI * t))
			v.ribbon(tail, shell, .41, HOT, _fade(t, .39), 3, u)
			v.puff(edge.lerp(e.origin, (1. - open) * .53), 1.41 + noise * .53, HOT, a * .54, 3, u)


# 孔亮。红铁、锁扣和炭渣构成较重的近身火焰。
func _branding_chain(v, e, u: float) -> void:
	if e.phase == "cast":
		var prior: Vector3 = e.hand
		for k in 6:
			var p: Vector3 = e.hand + _spin(e, (u * 4.1 - k * .36)) * (.31 + k * .27) + UP * (.12 * k)
			if e.studio:
				# 锁头从刀柄朝外下甩，环节绕腕下方摆动，不从眼前掠过。
				var f := (k + 1.) / 6.
				var curl := sin(PI * f) * (.192 + .058 * u)
				p = e.hand - (ACROSS * .424 + UP * (.857 - .286 * u)) * f
				p += (FRONT * cos(4.1 * u - f * 4.) + ACROSS * sin(4.1 * u - f * 4.)) * curl
			v.item("link", prior.lerp(p, .5), (p - prior).normalized(), prior.distance_to(p) * 1.34, COAL, _out(u), k * PI * .5)
			v.glow(p, .108 if e.studio else .26, HOT, u)
			prior = p
	elif e.phase == "release":
		var a: float = _fade(u, .59)
		var tighten: float = _out(u * 3.6)
		var coil: float = 2.64 - 1.36 * tighten
		if e.studio:
			v = StudioScale.new(v, e.target, _stage(e, -.942, .065), .462)
			coil = 1.38 - .463 * tighten
		var prev: Vector3 = e.target + _spin(e, 2.08 * tighten) * coil + UP * .28
		for j in 14:
			var f: float = (j + 1.) / 14.
			var ray: Vector3 = _spin(e, 2.08 * tighten + f * TAU * 1.41)
			var p: Vector3 = e.target + ray * coil + UP * (.28 + f * 1.93 - .24 * u)
			var span: float = prev.distance_to(p)
			v.item("link", (prev + p) * .5, (p - prev).normalized(), span * 1.27, HOT if j % 2 else COAL, a, .5 * PI * j + .4 * u)
			v.ribbon(prev, p, .49, HOT, a * .81, 3, u)
			if j % 3 == 0:
				var spark: Vector3 = v.ground(e.target + ray * lerpf(coil, e.r * .81, _out(u)), .13 + 1.42 * sin(PI * u))
				v.line(spark, spark - ray * (.61 - .45 * u) + UP * (.41 * u), .061, GOLD, a, 1.48)
				v.glow(spark, .26, HOT, a)
			prev = p
		v.ribbon(e.target + UP * .19, prev, .83, COAL, a * .63, 3, u)

func _ember_step(v, e, u: float) -> void:
	if e.phase == "cast":
		var cross_dir: Vector3 = _spin(e, -1.58 * u) + UP * (.31 + .69 * u)
		v.item("dao", e.hand + cross_dir.normalized() * .58, cross_dir.normalized(), 1.68, GOLD, _out(u), .46)
		v.ribbon(e.hand, e.hand + cross_dir * 1.07, .46, HOT, u, 3, u)
		v.puff(e.pos + UP * .58 - e.dir * .34, 1.48, COAL, u * .71, 1, u)
	elif e.phase == "release":
		var a: float = _fade(u, .2)
		var center: Vector3 = e.target + UP
		if u < .49:
			for k in 3:
				var t: float = .14 + .29 * k
				var p: Vector3 = e.origin.lerp(e.target, t) + UP * (1.13 - t * .21)
				var blade: Vector3 = (-e.dir + e.side * (1.13 - t) + UP * (.79 - t)).normalized()
				v.item("dao", p, blade, 1.47, COAL, .48 * _fade(u * 2.03, t * .3), u * 2.)
				v.ribbon(p, p + e.dir * .86, .4, HOT, .57 * _fade(u * 2.03), 3, u)
		for s: float in [-1., 1.]:
			var t: float = _out((u + s * .053) * 2.33)
			var slash: Vector3 = _spin(e, s * lerpf(1.96, -.97, t))
			var reach: float = e.r * (.71 + .16 * sin(PI * t))
			var end_pt: Vector3 = center + slash * reach + UP * (1.34 - 1.48 * t)
			var begin_pt: Vector3 = center - slash * reach * .82 + UP * (.75 * t - .71)
			v.arc(center, atan2(slash.z, slash.x), reach, HOT, s * .18, a * .66, 1.08)
			var bend: Vector3 = slash.cross(UP) * (.92 * s) + UP * .26
			var middle: Vector3 = begin_pt.lerp(end_pt, .56) + bend
			v.ribbon(begin_pt, middle, .29, COAL, a, 3, u)
			v.ribbon(middle, end_pt, .62, HOT, a * .79, 3, u)
			v.line(middle, end_pt, .058, GOLD, a, 1.33)
			v.item("dao", end_pt, slash.normalized(), 1.79, GOLD, a, s * .48)
		v.burst(center, UP, 2.16, HOT, u, 5, 4)

func _brazier(v, e, u: float) -> void:
	if e.phase == "cast":
		var guard: Vector3 = e.left + UP * (.11 + .24 * u)
		if e.studio:
			guard = e.left + FRONT * .147 - UP * (.234 + .148 * u)
			v.item("scale", guard, UP + FRONT * .27, .415, COAL, _out(u), 1.31 * u)
			v.ribbon(e.hand - UP * .094, guard, .124, HOT, u, 3, u)
			v.glow(guard, .243, GOLD, u)
			return
		v.item("scale", guard, e.dir, .96, COAL, _out(u), 1.31 * u)
		v.ribbon(e.hand, guard, .48, HOT, u, 3, u)
		v.glow(guard, .91, GOLD, u)
	elif e.phase == "release":
		for k in 7:
			var ray: Vector3 = _spin(e, TAU * k / 7.)
			var t: float = _out((u - (k % 3) * .045) * 2.66)
			var a: float = _fade(u, .44 + .05 * (k % 3))
			var root: Vector3 = e.pos + ray * .67 + UP * .43
			var top: Vector3 = root + ray * (.94 - .89 * t) + UP * (.22 + 1.11 * t)
			if e.studio:
				# 炉瓣前低后高，七道火舌仍各自从甲缝升起。前沿火苗止于腰下。
				var near_side := smoothstep(-.37, .19, ray.dot(FRONT))
				root = e.pos + ray * .742 + UP * .173
				top = root + ray * (.486 - .356 * t) + UP * (.117 + t * (1.22 - .68 * near_side))
				var plate := _frame(top - root, ray, Vector3(.809, .59, root.distance_to(top)))
				v.prop("scale", root.lerp(top, .5), plate, COAL, a)
				var seam := ray.cross(UP) * .242
				var fire := (.342 + (.277 + .116 * cos(21. * u + k)) * sin(u * PI)) * (1. - .496 * near_side)
				var flare := top + seam + UP * fire + ray * (.069 + .138 * u)
				v.ribbon(root + seam, flare, .264 - .089 * near_side, HOT, a, 3, u)
				v.glow(top + seam, .175, GOLD, a, 1.14)
				continue
			# 调整炉瓣转轴与板长，起势时贴近腰甲，合拢时热缝与甲片一起转动。
			var height := root.distance_to(top)
			v.prop("scale", root.lerp(top, .5), _frame(top - root, ray, Vector3(1.3, .79, height)), COAL, a)
			var vent: Vector3 = top + ray.cross(UP) * .23
			var plume: Vector3 = vent + UP * (.46 + (.69 + .27 * cos(21. * u + k)) * sin(u * PI)) - ray * u * .42
			var crack := root + ray.cross(UP) * .21
			v.ribbon(crack, vent, .23, HOT, a, 3, u)
			v.ribbon(vent, plume, .39 - .19 * u, HOT, a, 3, u)
			if k % 2 == 0:
				var spark := vent.lerp(plume, .71) + ray.cross(UP) * (.16 * sin(19. * u + k))
				v.line(spark, spark + (plume - vent) * .31, .038, IVORY, a * sin(u * PI))
			v.glow(vent, .36, GOLD, a, 1.14)

func _charred_blade(v, e, u: float) -> void:
	var hilt: Vector3 = e.origin - e.dir * .58 + UP * 1.36
	var dir: Vector3 = (-UP + e.dir * .25).normalized()
	if e.phase == "cast":
		var held: Vector3 = e.hand.lerp(hilt + UP * .71, _out(u))
		v.item("dao", held + dir * .69, dir, 1.84, HOT, _out(u), -.67)
		v.ribbon(held, held + dir * 1.55, .53, HOT, u, 3, u)
	elif e.phase == "release":
		var wind: float = float(e.fx.get("windup", .2))
		var after: float = maxf(.0, e.age - e.span) if e.landed else .0
		var tail: float = clampf(after / maxf(.001, e.duration - e.span), .0, 1.)
		var a: float = 1. - tail
		var drive: float = _out(e.age / maxf(.01, wind * .9))
		var started: Vector3 = hilt + UP * (.71 * (1. - drive))
		var flame: float = .34 + .66 * (1. - smoothstep(wind, wind + .29, e.age))
		var clipped := Marks.clipped(e)
		# 读档、击退或穿过雾线改变了片段起点，不能在新起点额外插一把刀。
		if clipped < .01:
			v.item("dao", started + dir * .69, dir, 1.84, COAL, a, -.67)
			v.ribbon(e.origin + UP * .12, started + UP * (.43 * flame), .84 * flame, HOT, a, 3, e.age)
			v.puff(e.origin + UP * .24, 1.42, COAL, a * flame, 1, e.age)
		var dist: float = _covered(e)
		if dist <= .02:
			return
		# 前缘从脚边往身后翻。两侧错开高度，停步时焰尖随即收回。
		var front: float = smoothstep(.0, .93, dist) * (1. - smoothstep(.0, .57, tail))
		var tip: Vector3 = e.pos + UP * .22
		for s: float in [-1., 1.]:
			var crosswind: Vector3 = e.side * s * e.width * .39
			var root: Vector3 = tip + crosswind * .21 + UP * (.35 + .18 * s)
			var bend: Vector3 = tip - e.dir * minf(.61, dist * .46) + crosswind * .75
			var edge: Vector3 = tip - e.dir * minf(1.58 + .37 * s, dist) + crosswind
			edge += UP * ((.69 + .42 * s) * front)
			v.ribbon(root, bend, .58, GOLD, front, 3, e.age)
			v.ribbon(bend, edge, .36, HOT, front, 3, e.age)
			v.glow(bend, .28, GOLD, front, 1.27)
		# 以走过的路程给每处炭痕单独计时。撞墙截短后每米用时仍然相同。
		var pace: float = maxf(.0, e.span - wind) / maxf(.01, e.len + clipped)
		for k in 9:
			var x: float = .43 + k * 1.69 + .23 * sin(k * 4.3) - clipped
			if x < .0: continue
			if x >= dist:
				break
			var since: float = (dist - x) * pace + after
			if since >= .49:
				continue
			var side: Vector3 = e.side * (1. if k % 2 else -1.)
			var start: Vector3 = v.ground(e.origin + e.dir * x + side * (.23 + .14 * sin(k * 2.)), .1)
			var reach: float = minf(dist - x, .72 + .19 * cos(2.6 * k))
			var toe: Vector3 = start + (e.dir + side * .23) * reach
			var mark: float = smoothstep(.0, .37, reach) * _fade(since / .49, .34) * a
			v.ribbon(start, toe, .57, Color("472828"), mark, 4, since)
			var burn: float = 1. - smoothstep(.04, .24 + .03 * (k % 3), since)
			var tongue: Vector3 = start - e.dir * .19 + side * .15
			tongue += UP * (.16 + burn * (.41 + .27 * sin(19. * since + k * 3.5)))
			v.ribbon(toe, tongue, .58 * burn, HOT, mark * burn, 3, since * 3.)
			var fly: float = clampf(since / (.21 + .041 * (k % 3)), .0, 1.)
			if fly < 1.:
				var ember: Vector3 = start + side * fly * (.67 + .19 * (k % 3)) - e.dir * minf(x, .81 * fly)
				ember += UP * (4. * fly * (1. - fly) * (.57 + .17 * (k % 3)))
				var spark: float = mark * _fade(fly, .68)
				v.item("chunk", ember, side, .16 + .052 * (k % 3), COAL, spark, 8. * fly + k)
				v.glow(ember + UP * .04, .22, HOT, spark, 1.25)
			if fly > .78:
				var smoke: float = smoothstep(.78, 1., fly) * mark
				v.puff(start + UP * since, .81 + since, Color("61483a"), smoke * .48, 1, since)


# 马麟。短笛用金属管、指孔和口沿组装，滚动的双刀则跟随实走弧长。
func _pipe(v, p: Vector3, d: Vector3, a: float, t: float) -> void:
	var n: Vector3 = d.cross(UP).cross(d).normalized()
	# 棍身半径为 .016。放大横截面至指孔下沿，保持两头原有的包铜箍。
	v.prop("club", p, _frame(d, n, Vector3(4.11, 4.11, 1.45)), STEEL, a)
	v.line(p - d * .62, p + d * .62, .112, STEEL, a * .69, .61)
	for j in 5:
		var hole: Vector3 = p + d * (.39 - j * .16) + n * .069
		v.item("coin", hole, d, .094, GOLD, a)
		v.glow(hole + n * .016, .1, IVORY, a * (1. - smoothstep(.03, .3, absf(t - j * .21))), 1.36)
	v.line(p + d * .61, p + d * .69, .149, GOLD, a, .72)

func _flute(v, e, u: float) -> void:
	if e.phase == "cast":
		var d: Vector3 = _spin(e, (1. - u) * 1.48)
		_pipe(v, e.hand + d * .39, d, _out(u), u)
		v.ribbon(e.left, e.hand + d * 1.03, .29, GOLD, u * .51, 6, u)
	elif e.phase == "release":
		var a: float = _fade(u, .25)
		var axis: Vector3 = e.dir
		var cursor: Vector3 = e.origin + UP * 1.15 + axis * (1.15 + .57 * sin(27. * u))
		_pipe(v, cursor, axis, a, u)
		for j in 3:
			var t: float = clampf((u - .083 * j) * 1.31, 0., 1.)
			if j > 0 and t == .0:
				continue
			var strength: float = _fade(t, .15)
			var offset: Vector3 = e.side * ((j - 1) * e.width * .33) + UP * (.69 + j * .37)
			var tip: Vector3 = cursor.lerp(e.end + offset, .51 + .49 * _out(t * (2.91 - .3 * j)))
			var begin: Vector3 = cursor.lerp(tip, .13 + t * .74)
			var beat: Vector3 = cursor.lerp(tip, .51 + .46 * t)
			v.line(begin, tip, .056 - t * .039, IVORY, strength, 1.19)
			v.ribbon(beat, tip, .34 - t * .14, GOLD, strength, 0, t)
			v.glow(tip, .55 - .34 * t, GOLD, strength, 1.24)
			v.arc(beat, atan2(axis.z, axis.x) + 1.21, .43 + .89 * t, IVORY, .38 - j * .13, strength * .69, .97)
			v.glow(beat + UP * (.43 + t * .37), .19, IVORY, strength, 1.17)

func _shield_drop(v, e, u: float) -> void:
	if e.phase == "cast":
		var face: Vector3 = e.dir * (1. - .82 * u) + UP * u
		var center: Vector3 = e.left + e.dir * .37 + UP * u * .77
		var size := 1.
		if e.studio:
			center = e.left.lerp(_stage(e, -.854, .061, .726), .29 + .71 * _out(u))
			size = .26 + .563 * _out(u)
			face = FRONT * (1. - .15 * u) + UP * u
		v.prop("shield", center, _frame(e.side, face, Vector3.ONE * 1.37 * size), STEEL, _out(u))
		v.line(center - e.side * (.59 * size), center + e.side * (.59 * size), .082 * size, ICE, u)
		v.ribbon(e.hand, center, .33 * size * size, ICE, u * .59, 0, u)
	elif e.phase == "release":
		var t: float = _out(u * 8.7)
		var a: float = _fade(u, .46)
		var recoil: float = sin(PI * clampf((u - .11) * 3.03, 0., 1.))
		if e.studio:
			v = StudioScale.new(v, e.target, _stage(e, -.854, .061, .214 * (1. - t)), .361)
		var p: Vector3 = e.target + UP * (.33 + 1.32 * (1. - t) + .48 * recoil)
		var face: Vector3 = UP + e.dir * (.85 * (1. - t) - .42 * recoil) + e.side * .24 * sin(22. * u) * exp(-3. * u)
		if e.studio:
			face = UP + FRONT * (.85 * (1. - t) + .27 * recoil) + ACROSS * .19 * sin(22. * u) * exp(-3. * u)
			p += UP * (.074 + .39 * recoil)
		v.prop("shield", p, _frame(_spin(e, 1.24 + u * 2.31), face, Vector3.ONE * 3.12), STEEL, _fade(u, .25))
		v.glow(p + UP * .28, .77, ICE, a * .63, 1.2)
		for i in 8:
			var scatter: float = sin(4.23 * i + e.seed * TAU)
			var ray: Vector3 = _spin(e, i * TAU / 8. + .23 * scatter)
			var speed: float = _out(u * (1.46 + .49 * scatter))
			var spot: Vector3 = v.ground(e.target + ray * lerpf(1.26, e.r * (.84 + .13 * scatter), speed), .12)
			if e.studio:
				spot += ray * speed * (.73 + .14 * scatter)
			var chip: Vector3 = spot + UP * (.81 + .52 * scatter) * sin(PI * u)
			v.item("chunk", chip, ray, .44 + .28 * (i % 2), DUST, a, 2. * i + u * 8.)
			v.ribbon(spot - ray * minf(1.14, speed * 4.), spot, .87, DUST, a * .49, 1, u)
			if i % 3:
				v.line(chip - ray * .36, chip + ray * (.37 + scatter * .23), .042, GOLD, a, 1.28)
			v.puff(spot + UP * .13, 1.24 + .46 * scatter + u, DUST, a * .46, 1, u)

func _coin(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var a: float = _fade(u, .38)
	var p: Vector3 = e.hand.lerp(e.left, .5) + e.dir * .52
	if e.trigger == "learn":
		var charm: Vector3 = e.left + UP * (.19 + .48 * sin(PI * u))
		v.item("coin", charm, e.dir, .43, GOLD, a, u * TAU)
		v.glow(charm, .26, GOLD, a, 1.12)
		return
	var bash: bool = e.trigger == "bash"
	for s: float in [-1., 1.]:
		var d: Vector3 = (e.side * s * (.96 - .47 * u) + UP * .89).normalized()
		if not bash:
			var edge: Vector3 = (e.hand if s > .0 else e.left) + e.dir * .31
			var glint: Vector3 = edge + d * (.28 + .37 * _out(u * 1.83))
			v.line(edge, glint, .039, GOLD, _fade(u * 1.84, .14), 1.12)
			v.glow(glint, .16, IVORY, _fade(u * 1.84, .09), 1.08)
			continue
		v.item("dao", p, d, 1.21, STEEL, a * .78, .55 * s)
		v.line(p, p + d * .57, .057, GOLD, a, 1.14)
	var contact: Vector3 = e.target + UP * (1.17 if e.studio else e.aim_height)
	if not bash:
		# 附伤仍有擦刃碎金，只有真正触发眩晕才抛出完整铜钱。
		if e.trigger == "on_hit" and not e.studio:
			for side:float in [-1., 1.]:
				var arc:Vector3 = e.side * side * .62 + e.dir * (.29 + .12 * side)
				var fleck := contact + arc * u + UP * (.34 * sin(u * PI) + .22 * side * u)
				v.line(fleck - arc * .26, fleck, .053, GOLD, a, 1.24)
				v.glow(fleck, .137, IVORY, a)
		return
	var toss: Vector3 = contact + UP * (.22 + 3.74 * u * (1. - u)) + e.dir * u * .34
	v.ribbon(contact, toss, .14, GOLD, a * .72, 0, u)
	var roll:Vector3 = e.dir * cos(u * TAU * 1.39) + UP * sin(u * TAU * 1.39)
	v.item("coin", toss, roll, .55, GOLD, a, u * TAU * .72)
	v.glow(toss, .33, IVORY, a, 1.34)
	v.glow(contact, .58, GOLD, a * .78, 1.46)

func _thunder_roll(v, e, u: float) -> void:
	if e.phase == "cast":
		for s: float in [-1., 1.]:
			var hand: Vector3 = e.hand if s > 0. else e.left
			var d: Vector3 = (UP * (1. - u) + e.dir * s).normalized()
			if e.studio:
				# 双刀已在手中，冷锋从握点转入鼓沿，不在掌中再叠两柄实刀。
				var rim: Vector3 = e.pos + e.dir * .563 + UP * .554 + e.side * s * .358
				var spark: Vector3 = hand.lerp(rim, smoothstep(.12, 1., u)) + e.side * s * .216 * sin(PI * u)
				v.ribbon(hand, spark, .089, ICE, _out(u), 0, u)
				v.line(spark - d * .113, spark + d * .234, .039, GOLD, _out(u), 1.14)
				v.glow(spark, .218, ICE, _out(u), 1.24)
				continue
			v.item("dao", hand + d * .46, d, 1.54, GOLD, _out(u), .84 * s)
			v.ribbon(hand - d * .27, hand + d * 1.13, .22, ICE, u, 0, u)
	elif e.phase == "release":
		var dist: float = _covered(e)
		var wind: float = _out(e.age / maxf(.01, float(e.fx.get("windup", .3))))
		var a: float = _fade(u, .66)
		var brake := Marks.stopped(e)
		var traveled := dist + Marks.clipped(e)
		var roll: float = -traveled / .99 - wind * PI * .5 - .41 * _out(brake * 1.71) + .094 * sin(PI * 2. * brake)
		if e.studio:
			# 舞台演员原地做冲刺姿态，鼓与两道辙印保持同一接地点，行程仍由冲刺距离决定。
			var axle: Vector3 = e.pos + e.dir * (.563 + dist * .427)
			v = StudioScale.new(v, e.pos, axle, .427)
		var hub: Vector3 = e.pos + UP * (1.29 - .29 * wind + absf(sin(roll * 2.)) * .086)
		var drum: Basis = _frame(e.side, UP.rotated(e.side, roll), Vector3(2.18, 2.18, 1.63))
		v.prop("drum", hub, drum, STEEL, a * .72)
		for s: float in [-1., 1.]:
			var disk: Vector3 = hub + e.side * s * .84
			var tangent: Vector3 = e.dir.rotated(e.side, roll + s * .3)
			var spoke: Vector3 = tangent.cross(e.side)
			v.glow(disk, .61, ICE, a * .81, 1.41)
			for face: float in [-1., 1.]:
				var grip: Vector3 = disk + spoke * face * .56
				v.item("dao", grip, tangent * face, 1.66, STEEL, a, PI * .5 * s)
				v.line(grip - tangent * face * .61, grip + tangent * face * .88, .055, ICE, a, 1.28)
			if dist < .04:
				var rim: Vector3 = disk + tangent * 1.03
				v.ribbon(disk - tangent * .65 + spoke * .64, rim, .28, ICE, a * .67, 0, u)
				v.glow(rim, .37, GOLD, a, 1.16)
				continue
			var rear: Vector3 = v.ground(e.origin + e.dir * maxf(0., dist - 5.9) + e.side * s * .84, .12)
			var front: Vector3 = v.ground(disk, .16)
			v.ribbon(rear, front, .41, DUST, a * .71, 4, u)
			v.ribbon(rear + UP * .39, disk, .64, ICE, a * .48, 1, u)
			for j in 3:
				var lag: float = fmod(traveled * .168 + .27 * j + (.49 if s > .0 else .0), 1.)
				var t := minf(1., lag + brake)
				if t >= 1.: continue
				var kick: Vector3 = v.ground(front - e.dir * minf(dist, 4.7 * lag) + e.side * s * (.12 + .87 * t), .16)
				var chip: Vector3 = kick + UP * (4.3 * t * (1. - t))
				v.item("stone", chip, e.dir, .49 - .18 * t, DUST, a * _fade(t), t * 8.)
				v.puff(kick, .72 + 1.36 * t, DUST, a * .54 * _fade(t), 1, t)
		if dist > .06:
			v.ribbon(hub + e.dir * .83, hub - UP, .83, ICE, a * .6, 5, u)


# 陈达。白点钢枪的前端始终保留一小截冷银高光。
func _white_point(v, center: Vector3, axis: Vector3, length_m: float, a: float) -> void:
	var d: Vector3 = axis.normalized()
	v.item("spear", center, d, length_m, STEEL, a)
	v.line(center + d * length_m * .33, center + d * length_m * .52, .083, ICE, a, 1.32)
	v.glow(center + d * length_m * .48, .32, IVORY, a, 1.42)

func _iron_stakes(v, e, u: float) -> void:
	if e.phase == "cast":
		var down: Vector3 = (e.dir * (.95 - .52 * u) - UP * (.24 + u)).normalized()
		var socket: Vector3 = e.hand + down * .36
		_white_point(v, socket, down, 2.35, _out(u))
		v.puff(v.ground(socket + down * 1.11, .18), 1.03, DUST, u * .7, 1, u)
	elif e.phase == "release":
		var a: float = _fade(u, .52)
		for i in 5:
			var offset: float = i - 2.
			var p: Vector3 = v.ground(e.target + e.side * offset * e.r * .32 - e.dir * absf(offset) * .41, .12)
			var axis: Vector3 = (UP + e.dir * .67 + e.side * offset * .17).normalized()
			var height: float = 3.61 - absf(offset) * .36
			var drive: float = _out((u + .052 - .021 * absf(offset)) * 6.9)
			var sink := smoothstep(.48 + .045 * absf(offset), .97, u)
			var lift: float = height * (.61 * drive - .27 - .68 * sink) + .15 * sin(37. * u) * exp(-5. * u)
			_white_point(v, p + axis * lift, axis, height, a)
			v.puff(p, .85 + 1.46 * _out(u * 2.1), DUST, a * .65, 1, u)
			if not e.studio and sink > .0:
				v.puff(p + axis * (.24 * sink), .72 + .6 * sink, DUST, sin(sink * PI) * .53, 1, sink)
			for s: float in [-1., 1.]:
				var chip: Vector3 = p + e.side * s * (.17 + u * .69) + e.dir * .79 * u
				chip += UP * sin(PI * u) * (1.72 - absf(offset) * .29)
				v.item("chunk", chip, axis, .58 + .11 * s, DUST, a, s * u * 6. + i)

func _breath_cut(v, e, u: float) -> void:
	if e.phase == "cast":
		var axis: Vector3 = (e.dir - UP * (.17 + .42 * u)).normalized()
		if e.studio:
			v = StudioScale.new(v, e.hand, e.hand, .486)
		var tip: Vector3 = e.hand + axis * 1.54
		v.ribbon(tip + e.side * .39 + UP, tip, .33, ICE, _out(u), 4, u)
		v.ribbon(tip - e.side * .39 + UP, tip, .33, IVORY, _out(u), 4, u)
		v.glow(tip, .51, ICE, u, 1.18)
	elif e.phase == "release":
		var a: float = _fade(u, .36)
		var rise: float = _out(u * 3.33)
		var joint: Vector3 = e.target + UP * 1.33
		var axis: Vector3 = (e.dir + UP * (-.33 + 1.54 * rise)).normalized()
		if e.studio:
			# 钢枪从外侧斜挑，六缕气丝在枪尖两侧截断，给握枪手的回收留空。
			v = StudioScale.new(v, e.target, _stage(e, -.949, -.057), .411)
			joint += UP * .773
			axis = (-ACROSS * (.62 - .21 * rise) + FRONT * .23 + UP * (.49 + .867 * rise)).normalized()
		var tip: Vector3 = joint + axis * (1.47 * rise)
		_white_point(v, tip - axis * 1.76, axis, 3.52, _fade(u, .2))
		v.ribbon(joint - e.dir * .72 - UP * .92, tip, .53, ICE, a, 0, u)
		v.line(joint - e.side * 1.18, joint + e.side * 1.18, .07, IVORY, _fade(u, .06), 1.36)
		for s: float in [-1., 1.]:
			for i in 3:
				var p: Vector3 = joint + e.side * s * (.06 + 1.08 * rise) + UP * (.31 * i + .33 * u)
				var cut_end: Vector3 = p + e.side * (e.r * (.41 + .07 * i) * s) + UP * (.82 * sin(i * 8. + 5. * u))
				var bent: Vector3 = p.lerp(cut_end, .51) - e.dir * (.63 + i * .29) + UP * (.71 - .29 * i)
				if e.studio:
					p = joint + ACROSS * s * (.064 + .431 * rise) + UP * (.331 * i + .26 * u)
					cut_end = p + ACROSS * s * (.563 + .138 * i) + UP * (.452 * sin(i * 8. + 5. * u))
					bent = p.lerp(cut_end, .51) - FRONT * (.23 + i * .095) + UP * (.61 - .199 * i)
				v.ribbon(p, bent, .38 - i * .051, ICE, a * .86, 4, u)
				v.ribbon(bent, cut_end, .22 - i * .046, ICE, a * .57, 4, u)
				v.glow(p, .31, IVORY, a * .77, 1.13)

func _quills(v, e, u: float) -> void:
	if e.phase == "cast":
		var p: Vector3 = e.pos + UP * 1.23
		for i in 4:
			var ray: Vector3 = _spin(e, i * PI * .5 + u * .62)
			var plate: Vector3 = p + ray * (1.34 - .69 * u)
			v.item("scale", plate, UP, .96, STEEL, _out(u), i * PI * .5)
			v.ribbon(plate, p, .21, ICE, u * .63, 0, u)
	elif e.phase == "release":
		for i in 8:
			var ray: Vector3 = _spin(e, i * TAU / 8.)
			var upper: bool = i % 2 == 0
			var t: float = _out((u - (i % 3) * .046) * 3.46)
			var a: float = _fade(u, .52 + .16 * t)
			var tremor := .074 * sin(t * PI * 2.) * exp(-1.6 * t)
			var p: Vector3 = e.pos + ray * (.94 - .28 * t + tremor) + UP * (1.38 if upper else .92)
			var hinge: Vector3 = UP * (.38 + .62 * t) + ray * (.66 - .82 * t)
			v.prop("scale", p, _frame(hinge, ray, Vector3(1.37, .79, 1.06)), STEEL, a)
			var spike: Vector3 = (UP * (.87 - .53 * t + tremor) + ray * (.07 + .89 * t)).normalized()
			var tip: Vector3 = p + spike * (.17 + .74 * t)
			v.item("dagger", p.lerp(tip, .49), spike, .27 + .94 * t, STEEL, a, i * .7)
			v.line(p.lerp(tip, .57), tip, .055, IVORY, a, 1.22)
			if upper and not e.studio:
				var pin := p + ray * .12
				v.item("link", pin, ray.cross(UP), .33, GOLD, a, t * .81)
				v.glow(pin, .21, ICE, a * sin(t * PI), 1.15)

func _tiger(v, e, u: float) -> void:
	if e.phase == "cast":
		var crouch: Vector3 = e.pos - e.dir * .42 + UP * (1.37 - .74 * _out(u))
		v.puff(crouch, 1.84, INK, _out(u), 4, u)
		for s: float in [-1., 1.]:
			var eye: Vector3 = crouch + e.side * s * .36 + e.dir * .51
			v.line(eye - UP * .09, eye + e.side * s * .24 + UP * .07, .104, GOLD, u, 1.53)
			v.ribbon(crouch + e.side * s * .47, crouch + e.side * s * .71 + UP * .74, .48, INK, u, 4, u)
	elif e.phase == "release":
		var a: float = _fade(u, .43)
		var leap: float = _out(u * 3.1)
		var across := _spin(e, -.43)
		var front := across.cross(UP)
		var head: Vector3 = e.target + UP * (2.19 + .96 * sin(u * PI)) - front * (.58 + .49 * leap)
		var mid: Vector3 = e.origin.lerp(e.target, .57) + UP * 2.08
		v.ribbon(e.origin.lerp(mid, leap), mid, .78, INK, _fade(u, .08), 4, u)
		v.ribbon(mid.lerp(head, leap * .82), head, 1.61, INK, _fade(u, .11), 4, u)
		v.puff(head, 2.86, INK, a, 4, u)
		for s: float in [-1., 1.]:
			var eye: Vector3 = head + across * s * .31 + front * .68 + UP * .49
			var outer: Vector3 = eye + across * s * .59 + UP * .22 - front * .17
			v.ribbon(eye, outer, .32, COAL, a, 4, u)
			v.line(eye, outer, .109, GOLD, a, 1.44)
			v.glow(eye.lerp(outer, .37), .29, GOLD, a, 1.31)
			for j in 3:
				var brow: Vector3 = head + across * s * (.29 + .32 * j) + UP * 1.11
				v.ribbon(brow, brow + across * s * .21 - UP * .57 + front * .36, .19, COAL, a * .76, 4, u)
		var strike: Vector3 = e.target + UP * 1.23
		var tip: Vector3 = strike + e.dir * e.r * (.16 + .74 * _out(u * 6.))
		_white_point(v, tip - e.dir * 2.54, e.dir, 5.08, a)
		v.line(strike.lerp(tip, .24), tip, .049, IVORY, _fade(u, .18), 1.28)
		for j in 3:
			var t: float = _out((u - .028 * j) * 3.68)
			var origin: Vector3 = strike + across * (.67 * j - 2.53) + UP * (1.79 + .22 * j)
			var end_pt: Vector3 = strike + across * (.83 + .55 * j) - UP * (.73 - .19 * j) + front * (1.21 + .22 * j)
			var bend: Vector3 = strike + across * (.71 * j + .03) + UP * (.91 + .19 * j) + front * (.81 + .31 * j)
			var tail: Vector3 = origin.lerp(bend, u * .86)
			var joint: Vector3 = tail.lerp(bend, _out(t * 1.6))
			var claw: Vector3 = joint.lerp(end_pt, smoothstep(.23, 1., t))
			v.ribbon(tail, joint, .32, INK, a * .84, 4, u)
			v.ribbon(joint, claw, .49 - .076 * j, INK, a, 4, u)
			v.line(joint, claw, .053 - .007 * j, GOLD, a, 1.11)
		v.burst(strike, e.dir, 2.77, GOLD, u, 4, 0)


# 杨春。白羽、银鳞和碧瞳。只有真实跳点才生出蛇身，缺失的首段不穿越迷雾。
func _fletches(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var a: float = _fade(u, .27)
	var split: float = _out(u * 1.41)
	if e.studio:
		# 羽根从弓把前方分开。按实际左手取起点，尾羽沿竖向散开，不退到弓弦后。
		var direction := (-ACROSS + FRONT * .266 + UP * (.05 - .149 * u)).normalized()
		var nock: Vector3 = e.left + direction * (.107 + .149 * split)
		var head := nock + direction * (.573 + .07 * split)
		v.item("arrow", nock.lerp(head, .5), direction, nock.distance_to(head), STEEL, a, u)
		for i in 3:
			var flare := UP * (i - 1.) * split + FRONT * (.13 * sin(3.3 * i + u * 3.3))
			var vane := nock + direction * (.115 + .085 * split) + flare * .162
			var quill := (-direction + flare * .847).normalized()
			v.item("feather", vane, quill, .31, IVORY, a, i * .395 + u)
			v.ribbon(vane, head - direction * .127, .063, MINT, a, 6, u)
		return
	# 一镞三翎只在弓前分梢，不沿散开的羽轴画出第二支弹体或额外落点。
	if e.trigger == "on_hit":
		# 箭已命中。保留一个镞尖和三瓣震颤的白羽，不再在射手手上补一次发射。
		var tip:Vector3 = e.target + UP * e.aim_height - e.dir * .21
		var recoil:Vector3 = e.side * (.13 * sin(u * 26.) * (1. - u))
		var shaft:Vector3 = (e.dir - UP * .13 + recoil).normalized()
		var nock := tip - shaft * 1.26
		v.item("arrow", tip.lerp(nock, .5), shaft, 1.26, STEEL, a, u, 1.71)
		v.line(tip - shaft * .31, tip, .058, IVORY, a, 1.29)
		for j in 3:
			var spread:Vector3 = UP * cos(j * TAU / 3.) + e.side * sin(j * TAU / 3.)
			var vane := (-shaft + spread * (.42 + .65 * split)).normalized()
			var root := nock + shaft * .39
			v.item("feather", root + vane * .31, vane, .67, IVORY, a, j + u)
			v.ribbon(root + vane * .53, tip, .083, MINT, a * .89, 6, u)
		return
	var tip: Vector3 = e.left + e.dir * (1.18 + .756 * split) + UP * .068
	var tail: Vector3 = tip - e.dir * 1.573
	v.prop("arrow", tip.lerp(tail, .5), _frame(e.dir, UP, Vector3(2.71, 2.34, 1.573)), STEEL, a)
	v.line(tip - e.dir * .318, tip, .064, IVORY, a, 1.29)
	v.ribbon(tail, tip - e.dir * .211, .129, Color("257668"), a * .81, 6, u)
	var collar: Vector3 = tip - e.dir * .637
	for i in 3:
		var s := i - 1.
		var unfold := _out((u - .034 * i) * 1.81)
		var side: Vector3 = e.side * s
		var vane: Vector3 = -e.dir * (1.067 - .217 * absf(s) * unfold) + side * (.081 + .796 * unfold)
		vane += UP * (.106 - s * (.089 + .249 * unfold) + .083 * sin(PI * u + i))
		var front: Vector3 = UP - side * .247 + e.dir * .138
		var size := Vector3(1.684, 1.137, 1.02) * vane.length()
		v.prop("feather", collar + vane * .519, _frame(vane, front, size), IVORY, a)
		v.ribbon(collar + vane * .91, collar, .124, MINT, a * .82, 6, u)
		var shine := collar + vane * (.922 - .741 * unfold)
		v.line(shine, shine - vane * .178, .039, IVORY, a, 1.19)

func _serpent(v, e, u: float) -> void:
	if e.phase == "cast":
		var palm: Vector3 = e.left + UP * .18
		var previous: Vector3 = palm - e.dir * .41
		for i in 6:
			var d: Vector3 = _spin(e, i * 1.13 + u * 4.21)
			var p: Vector3 = palm + d * (.72 - .34 * u) + UP * (.09 * i)
			v.ribbon(previous, p, .24, MINT, _out(u), 6, u)
			v.item("scale", p, (p - previous).normalized(), .38, IVORY, _out(u), .38)
			previous = p
		v.glow(previous, .43, Color("abff65"), u, 1.28)
	elif e.phase == "release":
		var a: float = _fade(u, .43)
		v.puff(e.left, .94, MINT, _fade(u, .03) * .75, 4, u)
		if e.points.is_empty():
			return
		var first: Vector3 = e.points[0] + UP * Marks.high(e, 0, 1.08)
		var start: Vector3 = e.target + UP * 1.04
		if first.distance_to(start) > 5.95 or first.distance_to(start) < .81:
			start = first - e.dir * 1.56
		var count: int = e.points.size()
		var cursor: float = _out(u * 1.39) * count
		var active: int = mini(int(cursor), count - 1)
		for i in count:
			var dest: Vector3 = e.points[i] + UP * Marks.high(e, i, 1.08)
			var d: Vector3 = dest - start
			var normal: Vector3 = d.cross(UP).normalized()
			if normal.is_zero_approx():
				normal = e.side
			var bend: float = minf(.73, d.length() * .17)
			var prev: Vector3 = start
			for j in 3:
				var t: float = (j + 1.) / 3.
				var offset: float = sin((i + t) * 6.86 - u * 17.) * sin(t * PI)
				var p: Vector3 = start.lerp(dest, t) + (normal * offset + UP * sin(PI * t) * .64) * bend
				v.ribbon(prev, p, .47, Color("75db80"), a, 6, u)
				v.line(prev + UP * .04, p + UP * .04, .062, MINT, a, 1.08)
				if j == 1:
					v.item("scale", p, (p - prev).normalized(), .56, IVORY, a, offset)
				prev = p
			v.glow(dest, .52 + .28 * (1. - clampf(absf(i + 1. - cursor), .0, 1.)), MINT, a, 1.21)
			if i == active:
				var f: float = cursor - i
				# 头、眼与吐信沿蛇身曲线的实际切线转向。头和鳞脊采用相同的波形。
				var turn := cursor * 6.86 - u * 17.
				var wave := sin(PI * f)
				var crown := normal * sin(turn) + UP * .64
				var head := start.lerp(dest, f) + crown * (wave * bend)
				var slope := crown * (PI * cos(PI * f)) + normal * (6.86 * cos(turn) * wave)
				var forward := (d + slope * bend).normalized()
				if forward.is_zero_approx():
					forward = e.dir
				var flank := forward.cross(UP).normalized()
				if flank.is_zero_approx(): flank = normal
				v.prop("scale", head, _frame(forward, UP, Vector3(1.04, 1.3, .87)), MINT, a)
				for s: float in [-1., 1.]:
					var nose: Vector3 = head + forward * .38
					v.glow(head + flank * s * .22 + UP * .13, .17, GOLD, a, 1.55)
					v.line(nose, nose + forward * (.37 + .13 * sin(31. * u)) + flank * s * .14, .048, BLOOD, a)
			start = dest

func _white_scales(v, e, u: float) -> void:
	if e.phase == "cast":
		var center: Vector3 = e.pos + UP * .68
		for i in 5:
			var d: Vector3 = _spin(e, TAU * i / 5. + u * 2.6)
			var p: Vector3 = center + d * (1.24 - .54 * u) + UP * (.31 * u)
			v.item("petal", p, (UP + d).normalized(), .65, IVORY, _out(u), u * 3. + i)
			v.glow(p, .26, MINT, u, 1.19)
	elif e.phase == "release":
		var clasp: Vector3 = e.pos + e.dir * .57 + UP * .61
		v.prop("scale", clasp, _frame(-UP, e.dir, Vector3(1.17, .71, .89)), IVORY, _fade(u, .21))
		v.glow(clasp + e.dir * .12, .56, MINT, _fade(u, .17), 1.14)
		for s: float in [-1., 1.]:
			var prev: Vector3 = e.pos + UP * .37
			for j in 8:
				var t: float = _out((u - .051 * j) * 2.43)
				if t < .001:
					continue
				var a: float = _fade(u, .48 + .04 * j)
				var ray: Vector3 = _spin(e, j * .83 + PI * (.5 + .5 * s) + 1.41 * (1. - t))
				var p: Vector3 = e.pos + ray * (.76 + .64 * (1. - t)) + UP * (.38 + .17 * j * t)
				var flex := .091 * sin(t * PI * 2.) * (1. - t)
				var lean: Vector3 = -UP + ray.cross(UP) * (.62 - .39 * t) + ray * flex
				v.prop("scale", p, _frame(lean, ray, Vector3(1.13, .9, .82)), IVORY, a * t)
				v.ribbon(prev, p + ray * .08, .23, MINT, a * (.42 + .47 * sin(PI * t)), 6, u)
				if t > .23 and t < .96:
					v.glow(p + ray * .16, .42, MINT, sin(PI * (t - .23) / .73) * a, 1.23)
				if j % 2 == 0 and t > .67 and not e.studio:
					var corner := p + ray * .137
					var rim := ray.cross(UP) * .21
					v.line(corner - rim, corner + rim, .036, IVORY, smoothstep(.67, .96, t) * a, 1.16)
				prev = p

func _gaze(v, e, u: float) -> void:
	var casting: bool = e.phase == "cast"
	if not casting and e.phase != "release":
		return
	var a: float = _out(u) if casting else _fade(u, .57)
	var aperture: float = .14 * u if casting else (.14 + .86 * _out(u * 7.2)) * _fade(u, .46)
	var center: Vector3 = e.origin + UP * 2.89
	var horizontal := _spin(e, -.49)
	var vertical := UP * .496 - horizontal.cross(UP) * .868
	var floor_brush = v
	if e.studio:
		# 蛇瞳从箭囊外侧张开，倾向前方的石纹。瞳孔与上下眼睑使用同一张合进度。
		v = StudioScale.new(v, center, _stage(e, .903, -.054, 1.253), .217)
		horizontal = ACROSS
		vertical = (UP + FRONT * .217).normalized()
	else:
		# 张眼的行程大半交给上睑，下睑仍略向下弯，在发冠与弓梢上方留出空隙。
		center += UP * .263 + vertical * (.781 * aperture)
	var surface := horizontal.cross(vertical).normalized()
	var width: float = 2.61 * (_out(u) if casting else 1.)
	for s: float in [-1., 1.]:
		var last: Vector3 = center - horizontal * width
		for j in 8:
			var t: float = (j + 1.) * .125
			var p: Vector3 = center + horizontal * ((2. * t - 1.) * width) + vertical * (s * 1.18 * aperture * sin(t * PI))
			v.ribbon(last, p, .27 + .23 * sin(t * PI), MINT, a, 6, u)
			if j % 2 == 1:
				v.line(last, p, .067, IVORY, a * .83, 1.06)
			last = p
		var tip: Vector3 = center + vertical * s * .943 * aperture
		var edge := center + horizontal * (.27 * s * aperture)
		v.line(edge, tip, .096, GOLD, a, 1.09)
		v.line(edge, center - vertical * s * .943 * aperture, .087, GOLD, a, 1.16)
	v.puff(center - surface * .11, 2.86 * aperture, Color("234d36"), a * .84, 1, u)
	v.ribbon(center - vertical * aperture, center + vertical * aperture, .579, INK, a, 4, u)
	v.glow(center + horizontal * .24 + vertical * .42 + surface * .17, .248, IVORY, a * aperture, 1.36)
	if e.studio:
		# 虹膜短丝绕竖瞳向两侧散开，外圈铜黄，近瞳处冷青。
		for i in 16:
			var angle := TAU * (i + .43) / 16.
			var ray := horizontal * cos(angle) + vertical * sin(angle)
			var inner := center + (horizontal * cos(angle) * .32 + vertical * sin(angle) * .82) * aperture
			var outer := center + ray * (.92 + .137 * sin(7.39 * i)) * aperture
			v.line(inner, outer, .066, MINT if i % 3 else GOLD, aperture * a * .76, .92)
		v = floor_brush
	if casting:
		return
	# 石纹推进后短暂停住，散裂只改变碎片姿态，不再发出冲击。
	var stiffen: float = _out(u * 3.75)
	var shed: float = smoothstep(.54, .96, u)
	for i in 7:
		var rough: float = cos(i * 8.53 + .91 * e.seed)
		var ray := _spin(e, i * TAU / 7. + .21 * rough)
		var bend: Vector3 = v.ground(e.origin + ray * e.r * (.17 + .17 * stiffen + .11 * rough), .081)
		var spot: Vector3 = v.ground(e.origin + ray.rotated(UP, .18 + .319 * rough) * e.r * (.31 + .48 * stiffen + .14 * rough), .09)
		var elbow := bend.lerp(spot, .51) + ray.cross(UP) * (.43 + .86 * sin(i * 7.37))
		var normal := (UP * (1. - shed) + ray * (.29 + shed + .153 * rough)).normalized()
		var size := .87 + .37 * rough
		if e.studio:
			# 近处的壳片贴地翻起，较高的棱面留给后排，不截断弓和腰带。
			var facing := ray.dot(FRONT)
			size *= .409 - .168 * facing
			elbow = bend.lerp(spot, .51) + ray.cross(UP) * (.131 + .191 * sin(i * 7.37))
			if i == 5:
				var eye := _stage(e, .903, -.054, 1.253)
				var gleam := eye.lerp(spot, stiffen)
				v.ribbon(eye, gleam, .08, MINT, a * _fade(u, .076) * .73, 4, u)
				v.glow(gleam, .196, IVORY, a * _fade(u, .23), 1.28)
		var p: Vector3 = spot + UP * (.07 + stiffen * size * .71 * (1. - shed))
		var stroke := .47 if e.studio else 1.
		v.ribbon(e.origin + UP * .13, bend, .49 * stroke, STEEL, a * .62, 4, u)
		v.ribbon(bend, elbow, .338 * stroke, Color("3d5648"), a * .88, 4, u)
		v.ribbon(elbow, spot, .214 * stroke, MINT, a * .82, 4, u)
		v.prop("stone", p, _frame(normal, ray, Vector3(.91, .83, 1.62) * size), STEEL, a)
		v.puff(spot, (1.48 + size * shed) * stroke, STEEL, a * .56, 1, u)


# 郑天寿。清风山的银匠以冷锤、银锁、银针入术，黑煞天坑才让银器失重。
func _soul_lock(v, e, u: float) -> void:
	if e.phase == "cast":
		var clasp: Vector3 = e.hand + e.dir * .49
		if e.studio:
			clasp = e.hand + e.dir * .32 - UP * .11
			v.item("link", clasp, UP, .46, STEEL, _out(u), u * PI)
			v.item("bell", clasp - UP * .31, UP, .286, VIOLET, _out(u), .64)
			v.line(e.left, clasp, .036, LILAC, u, 1.18)
			v.ribbon(clasp, clasp.lerp(_stage(e, -.92, .0, .71), u * .74), .124, VIOLET, u * .62, 4, u)
			return
		v.item("link", clasp, UP, .79, STEEL, _out(u), u * PI)
		v.item("bell", clasp - UP * .49, UP, .46, VIOLET, _out(u), .64)
		v.line(e.left, clasp, .066, LILAC, u, 1.18)
		v.ribbon(clasp, clasp.lerp(e.target + UP, u * .5), .29, VIOLET, u * .62, 4, u)
	elif e.phase == "release":
		var a: float = _fade(u, .62)
		var latch: float = _out(u * 4.83)
		var slack := 1. - latch
		if e.studio:
			# 收回两侧多余的松弛量，留出锁舌下端悬铃的摆幅。
			v = StudioScale.new(v, e.target, _stage(e, -.821, .013, .193), .503)
			slack *= .214
		var center: Vector3 = e.target + UP * 1.14
		var clasp: Vector3 = center + e.dir * .96
		for s: float in [-1., 1.]:
			var prev: Vector3 = center - e.dir * (.82 + 1.7 * slack) + UP * s * .56
			prev += e.side * s * slack * 1.63
			for j in 6:
				var t: float = (j + 1.) / 6.
				var ray: Vector3 = _spin(e, PI * (1. - t) * s)
				var p: Vector3 = center + ray * (.82 + slack * 1.7)
				p += e.side * s * slack * 1.63 + UP * (.59 * s * (1. - t))
				v.item("link", (prev + p) * .5, (p - prev).normalized(), prev.distance_to(p) * 1.28, STEEL, a, j * PI * .5 + .59)
				v.line(prev, p, .061, LILAC, a * .72, 1.17)
				prev = p
			v.ribbon(center + e.side * s * e.r * .82, prev, .47, VIOLET, a * .57, 4, u)
		var swing: float = sin(26. * u) * exp(-3. * u)
		var pendant: Vector3 = (UP + e.side * swing).normalized()
		v.prop("tablet", clasp, _frame(UP - e.dir * .49, e.dir + UP * .49, Vector3(1.91, .98, 1.11)), STEEL, a * latch)
		v.line(clasp - e.side * .46, clasp + e.side * .46, .082, IVORY, a * latch, 1.27)
		v.item("bell", clasp - pendant * .69, pendant, .77, GOLD, a * latch)
		v.glow(clasp + UP * .22, .69 - u * .38, LILAC, a, 1.27)

func _forge(v, e, u: float) -> void:
	if e.phase == "cast":
		var anvil: Vector3 = e.left + UP * .19
		if e.studio:
			v = StudioScale.new(v, e.left, e.left, .474)
		var mallet: Vector3 = anvil + UP * (.47 + .73 * sin(PI * u)) + e.dir * .57
		v.item("hammer", mallet, (-e.dir - UP * .64).normalized(), 1.31, STEEL, _out(u), .53)
		for s: float in [-1., 1.]:
			v.item("tablet", anvil + e.side * s * .16, e.dir, .77, LILAC, _out(u), s * .28)
			v.glow(anvil + e.side * s * .21 + UP * .13, .27, LILAC, u)
	elif e.phase == "release":
		var a: float = _fade(u, .38)
		v.burst(e.left + UP * .18, UP, .511 if e.studio else 1.43, LILAC, u, 4, 0)
		for i in e.points.size():
			var base: Vector3 = e.points[i] + UP * .14
			if e.studio:
				# 役鬼本身持刀。令牌从锤下飞至两肩外侧，冷焰托住脚底，刃光仅在身侧划过。
				var side := ACROSS if (base - e.pos).dot(ACROSS) > .0 else -ACROSS
				var anchor := base - FRONT * .128
				var rise := _out(u * 2.66)
				var top := anchor + side * .346 + UP * (.476 + .564 * rise)
				var token: Vector3 = (e.left + UP * .12).lerp(top, _out(u * 3.34)) + UP * .119 * sin(PI * u)
				v.prop("tablet", token, _frame(UP - side * .34, FRONT, Vector3(.58, .411, .446)), STEEL, a)
				v.ribbon(anchor, top, .455, VIOLET, a * .64, 4, u)
				v.puff(base, .786, INK, a * .69, 1, u)
				v.ribbon(anchor + side * .19, top + UP * .169, .177, LILAC, a * .76, 3, u)
				var flash := anchor + side * (.245 + .221 * rise) + UP * (.573 - .28 * rise)
				v.line(flash - side * .13 + UP * .25, flash + side * .081 - UP * .152, .031, LILAC, a * rise, 1.34)
				continue
			var flank: float = 1. if i % 2 else -1.
			var blade: Vector3 = (UP + e.side * flank * .47).normalized()
			var shoulder := Marks.high(e, i, 1.12)
			var lift: float = _out(u * 2.66)
			var top: Vector3 = base + blade * (shoulder + .35 + .89 * lift)
			var take := _out(u * 3.44)
			var run: Vector3 = (e.left + UP * .18).lerp(base + e.side * flank * .32 + UP * shoulder, take)
			v.item("tablet", run + UP * (.63 * sin(PI * take)), blade, .93, STEEL, a, flank * 3.7 * take)
			v.ribbon(base, top, 1.46, VIOLET, a * .67, 4, u)
			v.puff(base + UP * .44, 2.06, INK, a * .73, 1, u)
			v.item("dao", top - blade * (.96 - .38 * lift), blade, 1.72, STEEL, a, .36 * flank)
			v.line(top - blade * .81, top + blade * .22, .071, LILAC, a, 1.4)
			v.ribbon(base + e.side * flank * .64, top + UP * .42, .56, LILAC, a * .72, 3, u)

func _veins(v, e, u: float) -> void:
	if e.phase == "cast":
		if e.studio:
			v = StudioScale.new(v, e.hand, e.hand, .532)
		for i in 5:
			var needle: Vector3 = e.hand + e.side * (i - 2.) * .14 + UP * (.16 + u * .39)
			var point: Vector3 = (-UP + e.side * (i - 2.) * .27).normalized()
			v.item("needle", needle, point, .94, STEEL, _out(u), .29)
			v.line(needle - point * .51, needle - point * .21, .057, LILAC, u, 1.1)
	elif e.phase == "release":
		var a: float = _fade(u, .61)
		var spread: float = _out(u * 2.49)
		if e.studio:
			v = StudioScale.new(v, e.target, _stage(e, -.833, -.176), .54)
		var home: Vector3 = e.target + UP * .16
		v.puff(home, 2.1 + 1.14 * spread, INK, a * .91, 4, u)
		for i in 4:
			var skew: float = sin(i * 7.81 + e.seed * 2.48)
			var ray := _spin(e, TAU * i / 4. + .34 * skew)
			var tangent := ray.cross(UP)
			var fork: Vector3 = v.ground(e.target + ray * e.r * (.14 + .32 * spread + .074 * skew), .112)
			var joint := home.lerp(fork, .53) + tangent * (.31 + .73 * skew)
			if not e.studio: joint = v.ground(joint, .136)
			v.item("needle", fork + UP * (.51 + .89 * (1. - spread)), ray * .29 - UP, 1.72, STEEL, a)
			v.ribbon(home, joint, .89, INK, a, 4, u)
			v.ribbon(joint, fork, .56, VIOLET, a * .91, 4, u)
			v.line(fork + UP * .13, fork + UP * .91 - ray * .23, .047, LILAC, a * .83, 1.09)
			for s: float in [-1., 1.]:
				var reach: float = .76 + .15 * s
				var tip: Vector3 = v.ground(e.target + ray.rotated(UP, .32 * s) * e.r * reach * (.26 + .74 * spread), .14)
				var knot := tip.lerp(fork, .48) + tangent * s * (.53 + .33 * cos(i * 6.9 + s))
				if not e.studio: knot = v.ground(knot, .126)
				var t: float = fmod(.14 * i + u * 1.93 + .28 * (s + 1.), 1.)
				var bead: Vector3
				if t < .25:
					bead = tip.lerp(knot, t * 4.)
				elif t < .5:
					bead = knot.lerp(fork, t * 4. - 1.)
				elif t < .75:
					bead = fork.lerp(joint, t * 4. - 2.)
				else:
					bead = joint.lerp(home, t * 4. - 3.)
				v.ribbon(fork, knot, .41, VIOLET, a * .73, 4, u)
				v.ribbon(knot, tip, .24, INK, a * .82, 4, u)
				v.glow(bead + UP * .064, .49, LILAC, a * sin(t * PI), 1.36)

func _abyss(v, e, u: float) -> void:
	var span: float = e.r
	if e.studio:
		# 扩开坑沿间隙，露出旋流与悬银，避免大块崩岩将中心封死。
		v = StudioScale.new(v, e.target, _stage(e, -.824, -.204), .334)
		span *= 1.71
	if e.phase == "cast":
		var point: Vector3 = e.target + UP * .23
		for k in 5:
			var ray: Vector3 = _spin(e, k * TAU / 5. + _out(u) * 1.91)
			var strip: Vector3 = v.ground(point + ray * span * (.81 - .53 * u), .23 + u * .54)
			v.item("tablet", strip, (UP - ray * .61).normalized(), .93, STEEL, _out(u), u * 4.1)
			v.ribbon(strip, point, .48, INK, u * .73, 4, u)
		v.puff(point, 1.56 + 1.64 * u, INK, u, 4, u)
	elif e.phase == "release":
		var a: float = _fade(u, .64)
		var open: float = _out(u * 4.39)
		var sink: float = smoothstep(.48, .94, u)
		var pit: Vector3 = e.target + UP * .17
		v.puff(pit, 3.17 + 2.56 * open, Color("1c1532"), a * .94, 4, u)
		# 旋流向内收窄，沿切线带走悬银。坑缘碎岩只在原地倾覆。
		for turn: float in [.0, PI]:
			var last := pit
			for j in 11:
				var f: float = (j + 1.) / 11.
				var spin: float = turn + 5.34 * f - 2.39 * u - sink * 1.19
				var radius: float = span * (.21 + .67 * open) * f * (1. - .68 * sink)
				var orbit := _spin(e, spin)
				var p: Vector3 = v.ground(e.target + orbit * radius, .18 + .21 * f)
				var width := .41 + 2.14 * sin(PI * (.11 + .89 * f))
				v.ribbon(last, p, width, INK, a * .91, 4, u)
				if j % 3 == 1:
					var lift := (1.19 + .79 * f) * open * (1. - sink)
					var silver := p + UP * lift
					var falling := (orbit.cross(UP) + UP * (.4 - sink)).normalized()
					v.item("scale", silver, falling, .87 - .42 * sink, STEEL, a, spin + 6.7 * u)
					v.ribbon(silver, last, .23, VIOLET, a * .68, 6, u)
					v.glow(silver + falling * .28, .24, LILAC, a * .83, 1.16)
				last = p
		for i in 8:
			var noise: float = sin(4.27 * i + .93 * e.seed)
			var angle := i * TAU / 8. + .22 * noise
			var ray := _spin(e, angle)
			var outer: Vector3 = v.ground(e.target + ray * span * (.83 + .084 * noise - .11 * open), .11)
			var tilt := (1. - sink) * open * (.92 + .33 * noise)
			var rock_axis := (ray + ray.cross(UP) * (.31 + .52 * noise) + UP * tilt).normalized()
			var rim := outer + UP * (.19 + .39 * tilt)
			var slab := _frame(rock_axis, UP, Vector3(1.47 + .62 * noise, 1.02, 1.71 + .58 * noise))
			if e.studio:
				slab = slab.scaled_local(Vector3(.672, .669, .558))
			v.prop("chunk", rim, slab, DUST, a * .93)
			v.puff(outer + ray * .21 + UP * .23, 1.81 + .58 * noise, INK, a * .66, 1, u)


# 穆春。腕带是受力方向的标尺，折返时布梢比拳峰迟一步。
func _throw(v, e, u: float) -> void:
	if e.phase == "cast":
		for s: float in [-1., 1.]:
			var wrist: Vector3 = e.hand if s > .0 else e.left
			var aim: Vector3 = wrist + e.dir * (.84 + u * .77) + e.side * s * (.69 - .42 * u)
			v.ribbon(wrist, aim, .27, BLOOD, _out(u), 6, u)
			v.line(aim, aim + UP * .24 - e.side * s * .16, .052, GOLD, u)
			v.ribbon(aim, aim.lerp(e.end + UP * .78, .54 * u), .19, IVORY, u * .53, 4, u)
	elif e.phase == "release":
		var tug := smoothstep(.0, .36, u)
		var stamp := smoothstep(.19, .41, u)
		var a: float = _fade(u, .22)
		var src: Vector3 = e.end + UP * .97
		var mat: Vector3 = v.ground(e.origin + e.dir * 1.38, .13)
		if e.longest_pull >= 0:
			mat = e.points[e.longest_pull] + UP * .13
			src = e.grips[e.longest_pull] + UP * (e.heights[e.longest_pull] * (.94 - .43 * stamp))
		for s: float in [-1., 1.]:
			var wrist: Vector3 = e.hand if s > .0 else e.left
			var reach: Vector3 = src + e.side * s * (.58 if e.longest_pull >= 0 else e.width * .36)
			var elbow: Vector3 = wrist.lerp(reach, .43 * (1. - tug)) + e.side * s * .73 + UP * (.41 + .71 * sin(PI * tug))
			var grip: Vector3 = reach.lerp(mat - e.side * s * .23, tug) + UP * (sin(PI * tug) * .83 + .61 * tug * (1. - stamp))
			if e.longest_pull >= 0:
				grip = src + e.side * s * (.44 - .72 * tug) + UP * (.17 * s * sin(PI * tug))
			var fold: Vector3 = elbow.lerp(grip, .46) + e.side * s * (.75 - .34 * tug) + UP * .42
			v.ribbon(wrist, elbow, .33, BLOOD, a, 6, u)
			v.ribbon(elbow, fold, .36, BLOOD, a, 6, u)
			v.ribbon(fold, grip, .29, GOLD, a, 6, u)
			v.item("link", grip, (grip - fold).normalized(), .51, GOLD, a, s * tug * .96)
			v.line(grip, grip - e.side * s * .42, .072, IVORY, a, 1.18)
		# 双股缠带收口时交叉，落脚不动的目标也有束带，绝不虚构翻墙摔落。
		if u < .51:
			for i in mini(3, e.origins.size()):
				var waist: Vector3 = e.grips[i] + UP * (e.heights[i] * (.94 - .43 * stamp))
				if e.age < .19 and e.origins[i].distance_squared_to(e.points[i]) > .04:
					var wake: Vector3 = e.origins[i].lerp(e.points[i], smoothstep(.0, .19, e.age)) + UP * .13
					v.ribbon(wake, e.points[i] + UP * .13, .27, DUST, .61 * (1. - e.age / .19), 1, u)
				var radius := .49 - .16 * tug
				var last: Vector3 = waist - e.dir * radius
				for j in 10:
					var angle := TAU * (j + 1.) * .13
					var arc: Vector3 = e.side * sin(angle) - e.dir * cos(angle)
					var piece := waist + arc * radius + UP * (.023 * (j + 1.) - .14 * sin(angle))
					v.ribbon(last, piece, .21, IVORY if j % 4 == 0 else BLOOD, _fade(u / .51, .57), 6, u)
					last = piece
		if not e.studio and e.points.is_empty():
			return
		var impact := smoothstep(.18, .46, u)
		v.puff(mat, 1.26 + impact * 1.74, DUST, a * .73, 1, u)
		for j in 7:
			var ray: Vector3 = _spin(e, (j - 3.) * .54)
			var t := smoothstep(.16, .68, u)
			var spot: Vector3 = v.ground(mat + ray * (.28 + t * (1.09 + .29 * (j % 3))), .12)
			var dirt: Vector3 = spot + UP * (sin(PI * t) * (.52 + .3 * (j % 3)))
			v.item("chunk", dirt, ray, .39, DUST, _fade(u, .56) * impact, 7. * t + j)
			v.ribbon(mat, spot, .58, DUST, a * .56, 1, u)

func _studio_vault(v, e, u: float, spring: float, step: Vector3, dist: float) -> void:
	# 沿本次蹬地的实际进度放绦，初段绕过小臂下缘，末梢从腰侧扫到后足。
	var across := Vector3(.529919, .0, -.848048)
	var front := across.cross(UP)
	var advance := clampf(dist / maxf(.01, e.len), .0, 1.)
	var land := smoothstep(.78, 1., u)
	var fade := 1. - land
	var lift := advance * (1. - land)
	var wrist: Vector3 = e.hand
	var hem := wrist - UP * (.427 + .088 * spring) - across * .243
	var train: Vector3 = e.pos + across * (1.13 + .29 * advance) - front * .291 + UP * .27
	var end := hem.lerp(train, advance)
	var prev := wrist
	for j in 9:
		var t := (j + 1.) / 9.
		var beat: float = 7.8 * t - e.age * 12.4
		var fold := sin(PI * t)
		var p := wrist.lerp(end, t)
		p += across * fold * (.102 * sin(beat) - .164) + front * (.115 + .139 * cos(beat)) * fold
		p.y = lerpf(wrist.y, end.y, _out(t * .95)) + fold * (.096 * sin(beat) + .205 * lift)
		var width := lerpf(.119, .034, t) * (.924 + .132 * cos(beat))
		v.ribbon(prev, p, width, MINT, fade * (.961 - .48 * t), 6, e.age)
		if j == 4 or j == 6:
			v.ribbon(prev, p + UP * (.083 * fold) - front * .034, .039, IVORY, fade * .73, 4, e.age)
		prev = p
	for j in 3:
		var sleeve: Vector3 = e.left - UP * (.138 + .129 * j) + across * (.067 * j)
		var wisp := sleeve + across * (.141 + .26 * advance) - UP * (.183 - .043 * j) - front * .18
		v.ribbon(sleeve, wisp, .096 - .014 * j, IVORY, (.8 - .16 * j) * fade * spring, 4, e.age)
	if dist <= .05:
		v.ribbon(step - e.dir * (.314 + spring * .24), step + UP * .221, .31, DUST, fade, 1, e.age)
		v.glow(step + UP * .13, .284, MINT, fade * spring, 1.09)
	if land > .0:
		for s: float in [-1., 1.]:
			var heel: Vector3 = e.pos + across * (.198 * s) + UP * .052
			var dust := heel + across * s * (.204 + land * .82) + UP * .117 * sin(PI * land)
			v.ribbon(heel, dust, .295, DUST, fade * .75, 1, land)
			v.puff(dust, .39 + .349 * land, DUST, fade * .62, 1, land)

func _vault(v, e, u: float) -> void:
	var step: Vector3 = e.origin - e.dir * .32 + e.side * .2 + UP * .12
	if e.studio:
		step = e.pos - e.dir * (.286 + .263 * _covered(e)) + e.side * .168 + UP * .092
	if e.phase == "cast":
		var heel: Vector3 = step + UP * (.64 * (1. - u))
		v.ribbon(e.pos + UP * .97, heel, .34, MINT, _out(u), 4, u)
		v.ribbon(heel - e.dir * .46, heel + e.dir * .26, .41, DUST, u, 1, u)
		v.line(heel + e.side * .16, heel - e.side * .16, .07, IVORY, u)
	elif e.phase == "release":
		var wind: float = maxf(.01, float(e.fx.get("windup", .2)))
		var spring: float = _out(e.age / wind)
		var tail: float = clampf((e.age - e.span) / maxf(.001, e.duration - e.span), .0, 1.) if e.landed else .0
		var a: float = 1. - tail
		var dist: float = _covered(e)
		# 蹬地时先碎后扬。各片走完各自的抛物线即落地，离开起点后只余薄尘。
		var start_seen := Marks.clipped(e) < .01
		for j in (4 if start_seen else 0):
			var flight: float = (e.age - .51 * wind - .016 * j) / (.154 + .024 * (j % 3))
			if flight <= .0 or flight >= 1.:
				continue
			var d: Vector3 = _spin(e, PI + (j - 1.5) * .61 + .17 * sin(4. * j))
			var kick: Vector3 = v.ground(step + d * (.14 + flight * (.62 + .32 * (j % 3))), .072)
			if e.studio:
				kick = step.lerp(kick, .493)
			kick += UP * (4. * flight * (1. - flight) * (.21 + .103 * (j % 3)))
			var chip: float = smoothstep(.0, .13, flight) * _fade(flight, .76) * a
			v.item("stone", kick, d, .15 + .058 * (j % 3), DUST, chip, flight * 5.1 + j)
		var wake: float = clampf((e.age - wind * .51) / .32, .0, 1.)
		if wake < 1. and start_seen:
			var size := .498 if e.studio else 1.
			v.puff(step - e.dir * wake * .86 * size + UP * wake * .31, (.83 + 1.65 * wake) * size, DUST, a * _fade(wake, .38) * .65, 1, wake)
		if e.studio:
			_studio_vault(v, e, u, spring, step, dist)
			return
		var wrist: Vector3 = e.hand
		var along: float = (wrist - e.pos).dot(e.dir)
		wrist += e.dir * (clampf(along, -dist, .0) - along)
		if dist <= .05:
			var crease: Vector3 = wrist + e.side * .22 - UP * .22
			var hem: Vector3 = crease + e.side * (.26 * spring) - UP * .42
			v.ribbon(wrist, crease, .22, MINT, a, 6, e.age)
			v.ribbon(crease, hem, .12, MINT, a * .73, 6, e.age)
			if start_seen:
				v.ribbon(step - e.dir * (.43 + spring * .76), step + UP * .33, .56, DUST, a, 1, e.age)
				v.glow(step + UP * .13, .41, MINT, a * spring, 1.09)
			return
		# 一股青绦贴右腕出锋，后半段有扭转和垂坠。另一边只留几段错开的袖风。
		var lift: float = smoothstep(.0, 2.14, dist) * (1. - smoothstep(.0, .72, tail))
		var length: float = minf(4.74, dist) * (1. - .82 * smoothstep(.06, .86, tail))
		var prev: Vector3 = wrist
		var flow: float = e.age * 12.4
		for j in 9:
			var t: float = (j + 1.) / 9.
			var fold: float = sin(PI * t) * lift
			var sway: float = .68 * t + .41 * fold * sin(t * 7.8 - flow)
			var high: float = lerpf(wrist.y - e.pos.y, .22, t) + fold * (.98 + .21 * cos(t * 8.9 - flow))
			var p: Vector3 = wrist.lerp(e.pos + e.side * .27, t) - e.dir * (length * t) + e.side * sway
			p = v.ground(p, maxf(.16, high))
			var width: float = lerpf(.28, .067, t) * (.9 + .16 * cos(t * 12. - flow))
			v.ribbon(prev, p, width, MINT, a * (.96 - .62 * t), 6, e.age)
			if j == 4 or j == 6:
				var fringe: Vector3 = p + e.side * (.23 * fold) + UP * (.21 * fold)
				v.ribbon(prev, fringe, .078, IVORY, a * lift * .6, 4, e.age)
			prev = p
		var sleeve: Vector3 = e.left
		along = (sleeve - e.pos).dot(e.dir)
		sleeve += e.dir * (clampf(along, .53 * length - dist, .0) - along)
		for j in 3:
			var t: float = .21 * j
			var wisp: Vector3 = sleeve - e.dir * (length * t) - e.side * (.73 * t)
			wisp += UP * (.23 * sin(8.2 * t) - .34 * t)
			var end: Vector3 = wisp - e.dir * (length * (.16 - .029 * j)) - e.side * .18
			end += UP * (.16 - .14 * j)
			v.ribbon(wisp, end, .23 - .037 * j, IVORY, lift * (.73 - .17 * j), 4, e.age)
		if e.landed:
			# 脚底的尘向两侧散开，停在墙边时也不越过落点。
			var spread: float = _out(tail * 1.38)
			for s: float in [-1., 1.]:
				var base: Vector3 = e.pos + UP * .12 + e.side * (.19 * s)
				var dust: Vector3 = base + e.side * s * (spread * (1.09 + .24 * s))
				dust -= e.dir * minf(dist, .52 * spread)
				dust = v.ground(dust, .17 + .31 * sin(PI * tail))
				v.ribbon(base, dust, .71, DUST, a * .75, 1, tail)
				v.puff(dust, .74 + .87 * spread, DUST, a * .62, 1, tail)

func _wraps(v, e, u: float) -> void:
	if e.phase != "cast" and e.phase != "release":
		return
	var gathering: bool = e.phase == "cast"
	var amount := _out(u) if gathering else _fade(u, .52)
	var tight := .0 if gathering else _out(u * 2.31)
	var clasp := .0 if gathering else smoothstep(.392, .677, u)
	var outward: Vector3 = -ACROSS if e.studio else e.side
	var size := .555 if e.studio else 1.
	var indigo := Color("273966")
	var scarlet := Color("e34032")
	var linen := Color("f9e8be")
	var phase := .87 * (1. - u) if gathering else 1. - u * .87
	# 左腕托住布头，双手拉直。右腕翻过布圈时，左侧余量逐寸卷到右臂上。
	var shoulder: Vector3 = e.pos + UP * (1.621 if e.studio else 1.319)
	var arm: Vector3 = (shoulder + outward * .229 - e.hand).normalized()
	var other: Vector3 = (shoulder - outward * .229 - e.left).normalized()
	if arm.is_zero_approx(): arm = -e.dir
	if other.is_zero_approx(): other = -e.dir
	var cuff: Vector3 = e.hand + arm * .155
	var grip: Vector3 = e.left + other * .143
	var axle := _frame(arm, outward - UP * .34, Vector3.ONE)
	var spool := _frame(other, -UP, Vector3.ONE)
	var radius := (.235 - .085 * tight) * size
	var knot := cuff + axle.y * radius
	var end := grip + spool.y * .14 * size
	var prev := grip + other * .139 + spool.y * .14 * size
	for j in 5:
		var t := (j + 1.) * .2
		var around := spool.y * cos(t * TAU) + spool.x * sin(t * TAU)
		var p := grip + other * (.139 * (1. - t)) + around * .14 * size
		v.ribbon(prev, p, .165 * size, indigo if j < 2 else linen, amount, 6, phase)
		prev = p
	var take := .0 if gathering else smoothstep(.096, .512, u)
	var sweep := PI + TAU * take
	var hinge := cuff + arm * .189 + (axle.y * cos(sweep) + axle.x * sin(sweep)) * radius
	var drawn := end.lerp(hinge, take)
	var slack := clampf(1. - drawn.distance_to(hinge) * .86, .0, 1.)
	var low := drawn.lerp(hinge, .44) - UP * (.057 + .175 * sin(take * PI) + .124 * slack) * (1. - take)
	if take < 1.:
		v.ribbon(drawn, low, .191 * size, linen, amount, 6, phase)
		v.ribbon(low, hinge, .23 * size, linen, amount, 6, phase)
	prev = hinge
	for j in 8:
		var t := (j + 1.) * .125
		var theta := (1. - t) * sweep
		var loop := axle.y * cos(theta) + axle.x * sin(theta)
		var p := cuff + arm * (.189 * (1. - t)) + loop * radius
		v.ribbon(prev, p, .211 * size, scarlet if j == 3 else linen, amount, 6, phase)
		prev = p
	# 只有一根自由端。先拉直，再把折痕甩到身侧，收扣后只剩一小截回弹的布尾。
	var open := .0 if gathering else smoothstep(.04, .267, u) * (1. - smoothstep(.576, .752, u))
	var reel := .0 if gathering else smoothstep(.41, .798, u)
	var kick := .0 if gathering else sin(PI * smoothstep(.735, .962, u))
	var length_m := (.367 + .768 * u) if gathering else (1.135 + .086 * open) * (1. - .883 * reel) + .094 * kick
	var along: Vector3 = -ACROSS * .97 - UP * .243 if e.studio else outward * .607 - e.dir * .795
	var across: Vector3 = ACROSS * .243 - UP * .97 if e.studio else outward * .795 + e.dir * .607
	var reach := along * length_m * size
	var turn := across * length_m * open * size
	var lift := UP * length_m * size * (.119 * open - .059 * kick)
	var hem := PackedVector3Array([
		knot + axle.y * .036 * size,
		knot + reach * .49 + lift * .73,
		knot + reach * .83 + lift,
		knot + reach * .97 + turn * .063 + lift,
		knot + reach * 1.053 + turn * .24 + lift * .63,
		knot + reach * (1.23 - .268 * open) + turn * .446,
		knot + reach * (1.63 - 1.217 * open) + turn * .614 - lift * 1.41 - UP * .109 * size
	])
	# 两次走同一条连续折线，宽靛边上压米白布面，朱线由布尾向扣眼收紧。
	for layer in 2:
		for j in 6:
			var t := (j + .5) / 6.
			var width := (.54 - .105 * t - .172 * reel - .092 * (1. - smoothstep(.0, .32, t))) * size
			if layer == 0:
				var pulse := .0 if gathering else 1. - smoothstep(.043, .287, absf(t - 1. + u * 1.392))
				v.ribbon(hem[j], hem[j + 1], width, indigo.lerp(scarlet, pulse), amount, 6, phase)
			else:
				var face := Color("debf97") if j >= 4 else linen
				v.ribbon(hem[j], hem[j + 1], width * .663, face, amount, 6, phase)
	var buckle := _frame(axle.x, axle.y, Vector3(.459, .352, .313) * size)
	v.prop("link", knot, buckle, GOLD, amount)
	v.line(knot - axle.x * .115 * size, knot + axle.x * .069 * size, .038 * size, GOLD, amount, 1.04)
	v.glow(knot, (.18 + .159 * clasp) * size, scarlet, amount * (.34 + .519 * clasp), 1.18)

func _barrage(v, e, u: float) -> void:
	if e.phase == "cast":
		var center: Vector3 = e.pos + UP * 1.29 + e.dir * .34
		for s: float in [-1., 1.]:
			var hand: Vector3 = e.hand if s > .0 else e.left
			var thumb: Vector3 = center + e.side * s * (.71 - .52 * _out(u))
			if e.studio:
				thumb = hand - ACROSS * s * (.12 + .17 * _out(u)) - UP * (.22 + .17 * u)
				v.ribbon(hand, thumb, .117, BLOOD, _out(u), 6, u)
				v.item("scale", thumb, e.dir, .253, GOLD, _out(u), s * .37)
				v.glow(thumb, .25, GOLD, u)
				continue
			v.ribbon(hand, thumb, .34, BLOOD, _out(u), 6, u)
			v.item("scale", thumb, e.dir, .53, GOLD, _out(u), s * .37)
			v.glow(thumb, .59, GOLD, u)
	elif e.phase == "release":
		var a: float = _fade(u, .73)
		var rhythm: float = 2.5 * u + 2.93 * u * u
		for s: float in [-1., 1.]:
			var hand: Vector3 = e.hand if s > .0 else e.left
			var t: float = fmod(rhythm + (.5 if s > .0 else .0), 1.)
			var speed: float = _out(t * 2.31) * _fade(t, .4)
			if e.studio:
				# 拳影从手下分别向两翼抢出，红绦在腰带下翻卷，让肩、刀与握点留在前景。
				var flank := -ACROSS * s
				var axis := (FRONT + flank * (.423 + .19 * speed) + UP * (.157 - .22 * t)).normalized()
				var palm: Vector3 = e.pos + flank * .785 + UP * (.944 + .089 * s) + FRONT * .083
				var punch := palm + axis * (.153 + .516 * speed)
				var thumb := axis.cross(UP)
				var trailing := hand.lerp(palm, .59) - UP * .226
				v.prop("scale", punch, _frame(axis, UP, Vector3(.653, .581, .486)), GOLD, a * .94)
				for j in 4:
					var r := punch + thumb * (j - 1.5) * .082 + axis * .16 + UP * (.091 - .026 * absf(j - 1.))
					v.item("link", r, axis, .197, GOLD, a, s * .42)
					v.line(r - axis * (.123 + speed * .316), r, .026, IVORY, a * speed, 1.18)
				var knot := punch - axis * .173
				var streamer := trailing + flank * .195 - UP * (.127 + .247 * sin(TAU * t))
				v.ribbon(hand, trailing, .079, BLOOD, a * .68, 6, u)
				v.ribbon(knot, streamer, .143, BLOOD, a, 6, u)
				v.ribbon(streamer, trailing, .107, BLOOD, a, 6, u)
				v.ribbon(palm, punch, .253, GOLD, a * speed * .71, 0, u)
				v.glow(punch + axis * .161, .207, IVORY, a * speed, 1.21)
				var shade := palm - axis * .19 + flank * (.137 + .189 * t) + UP * (.113 + t * .194)
				v.prop("scale", shade, _frame(axis + UP * .32, UP, Vector3(.516, .451, .373)), HOT, a * .48 * sin(t * PI))
				v.ribbon(shade, knot, .163, HOT, a * .65 * sin(t * PI), 4, u)
				continue
			var direction: Vector3 = (e.dir + e.side * s * (.44 - .53 * speed) + UP * (.31 - .27 * speed - .16 * sin(PI * t))).normalized()
			var guard: Vector3 = hand + e.side * s * .27 + UP * .19
			var fist: Vector3 = guard + direction * (.27 + 1.11 * speed)
			v.prop("scale", fist, _frame(direction, UP, Vector3(1.19, 1.09, .79)), GOLD, a * .91)
			for i in 4:
				var knuckle: Vector3 = fist + e.side * (i - 1.5) * .151 + direction * .29 + UP * (.16 - .049 * absf(i - 1.))
				v.item("link", knuckle, direction, .36, GOLD, a, s * .42)
				v.line(knuckle - direction * (.18 + speed * .56), knuckle, .042, IVORY, a * speed, 1.18)
			var tie: Vector3 = fist - direction * .31
			var drag := fposmod(t - .105, 1.)
			var lash := _out(drag * 2.31) * _fade(drag, .4)
			var loose: Vector3 = guard - e.dir * (.37 + .56 * lash) + e.side * s * .68 + UP * .54 * sin(TAU * drag)
			var twist: Vector3 = guard.lerp(loose, .48) + UP * (.28 + .38 * speed) + e.side * s * .29
			v.ribbon(tie, twist, .31, BLOOD, a, 6, u)
			v.ribbon(twist, loose, .24, BLOOD, a, 6, u)
			v.ribbon(guard, fist, .58, GOLD, a * speed * .71, 0, u)
			v.glow(fist + direction * .31, .47, IVORY, a * speed, 1.21)
			var echo: Vector3 = guard - direction * .23 + e.side * s * (.36 + t * .57) + UP * (.39 + t * .64)
			v.prop("scale", echo, _frame(direction + UP * .32, UP, Vector3(.97, .89, .61)), HOT, a * .48 * sin(t * PI))
			v.ribbon(echo, tie, .44, HOT, a * .65 * sin(t * PI), 4, u)


# 曹正。磨刃、剔骨、安魂与回血分别使用铸铁、锈甲、香烟和两色刃丝。
func _cleave(v, e, u: float) -> void:
	if e.phase == "cast":
		if e.studio:
			v = StudioScale.new(v, e.hand, e.hand, .431)
		var d: Vector3 = (_spin(e, 1.47 * (1. - u)) + UP * (1.17 - .93 * u)).normalized()
		var edge: Vector3 = e.hand + d * .79
		v.prop("dao", edge, _frame(d, UP, Vector3(3.59, 1.42, 1.57)), STEEL, _out(u))
		v.ribbon(e.hand, edge + d * .73, .46, VIOLET, u, 4, u)
		v.puff(edge + d * .81, .84, INK, u * .88, 3, u)
	elif e.phase == "release":
		var a: float = _fade(u, .31)
		var split: float = _out(u * 3.94)
		if e.studio:
			v = StudioScale.new(v, e.target, _stage(e, -.893, -.086), .382)
		var p: Vector3 = e.target + UP * .47
		var path: Vector3 = (e.side * .66 + e.dir).normalized()
		var chop: Vector3 = (path * (.64 + .38 * split) - UP * (.32 + 1.34 * split)).normalized()
		var center: Vector3 = p - chop * (.65 + .81 * (1. - split))
		v.prop("dao", center, _frame(chop, e.side, Vector3(4.37, 1.49, 2.77)), STEEL, a)
		var back: Vector3 = p - path * (1.11 if e.studio else 2.31) + UP * 2.48
		var slash: Vector3 = p + path * (1.52 if e.studio else 1.94)
		v.ribbon(back, slash, .91, INK, a, 4, u)
		v.line(back, slash, .097, LILAC, a, 1.45)
		v.puff(p, 1.64 + u * 1.37, VIOLET, a * .64, 3, u)
		# 两片阴火沿刀背向外掀，离刃越远越薄；斩痕中间留出空隙。
		var normal := path.cross(UP)
		for s: float in [-1., 1.]:
			var prev: Vector3 = p - path * (e.r * .49) + normal * s * .36
			for i in 6:
				var f: float = (i + 1.) / 6.
				var drift := sin(f * PI)
				var push: float = e.r * (.18 + .58 * split) * (.89 + .11 * s)
				var edge: Vector3 = v.ground(e.target + path * ((f * 1.28 - .51) * push) + normal * s * (drift * push + .34), .19 + drift * (.39 + .48 * u))
				var smoke := edge + normal * s * .26 + UP * (.36 + .68 * sin(PI * u + f * 2.21))
				v.ribbon(prev, edge, .43 + .62 * drift, VIOLET, a * .87, 4, u)
				v.ribbon(edge, smoke, .42 + .31 * drift, LILAC, a * .68, 3, u)
				if i % 2 == 0:
					var flake: Vector3 = edge + UP * (.21 + sin(PI * u) * (.67 + .26 * i))
					v.item("chunk", flake, normal, .29 + .18 * drift, INK, _fade(u, .57), 8. * u + i)
					v.puff(flake - normal * s * .33, .84 + u * .73, INK, a * .64, 1, u)
				prev = edge

func _rot(v, e, u: float) -> void:
	if e.phase == "cast":
		var blade: Vector3 = e.hand + e.dir * .19 + UP * .32
		v.item("dagger", blade, UP, .97, STEEL, _out(u), .81)
		for j in 3:
			var p: Vector3 = blade + UP * (.23 * j - .17)
			var cross_dir: Vector3 = _spin(e, j * .61 + u * 1.57)
			v.ribbon(p - cross_dir * .38, p + cross_dir * .38, .17, VIOLET, u, 6, u)
	elif e.phase == "release":
		var a: float = _fade(u, .58)
		var cinch: float = _out(u * 4.31)
		for i in 4:
			var t: float = clampf((u - i * .074) * 1.46, .0, 1.)
			var collapse: float = smoothstep(.29, .9, t)
			var rib: Vector3 = e.target + UP * (.17 + (1.83 - .34 * i) * (1. - collapse))
			var rust: Color = STEEL.lerp(Color("8f4726"), _out(t * 2.57))
			for s: float in [-1., 1.]:
				var torque: float = sin(3.78 * i + s * .72 + e.seed * TAU)
				var d: Vector3 = _spin(e, s * (1.43 + .12 * i + torque * .44 * collapse))
				var torn: Vector3 = rib + d * (1.27 - .56 * cinch + (1.24 + torque * .53) * collapse) - e.dir * (.09 * i)
				torn += UP * (.19 * torque * (1. - collapse) + .39 * sin(PI * collapse))
				var hinge: Vector3 = (d * (.47 - .29 * cinch) + e.dir + UP * (.21 * torque - .79 * collapse)).normalized()
				v.prop("scale", torn, _frame(hinge, UP + d * (1.53 - collapse), Vector3(.84, 1.06, 1.69 + torque * .19)), rust, a)
				v.ribbon(rib, torn + e.dir * .42, .19, VIOLET, a * (1. - .79 * collapse), 4, u)
				v.puff(torn - UP * .2, .54 + .64 * t, COAL, a * t * .74, 1, u)
		for s: float in [-1., 1.]:
			var tip: Vector3 = e.target + e.side * s * e.r * .69 + UP * .23
			v.ribbon(e.target + UP * 2.27, tip, .41, INK, a * .84, 4, u)
			v.line(e.target + UP * 2.27, tip, .059, LILAC, _fade(u, .18), 1.25)

func _incense(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var a: float = _fade(u, .43)
	var breath: Vector3 = e.pos + UP * (1.03 + .39 * u)
	if not e.studio and e.trigger == "regen":
		# 回气时一缕香从手边的三根香脚回到胸前。完整三钱阵留在习得时。
		var rim:Vector3 = e.left + UP * .19
		v.item("coin", rim, e.dir, .37, GOLD, a, u)
		for j in 3:
			var wick:Vector3 = rim + UP * (.39 + .067 * j) + e.side * (.13 * (j - 1.))
			v.line(rim, wick, .033, DUST, a, .67)
			v.glow(wick, .11, HOT, a, 1.28)
		var corner:Vector3 = rim + UP * .62 + e.side * (.16 * sin(8. * u))
		v.ribbon(rim + UP * .39, corner, .14, LILAC, a * .68, 1, u)
		v.ribbon(corner, breath, .17, MINT, a * .74, 1, u)
		v.glow(corner.lerp(breath, _out(u)), .21, MINT, a)
		return
	for i in 3:
		var d: Vector3 = _spin(e, TAU * i / 3. + u * .51)
		var plate: Vector3 = e.pos + d * .72 + UP * (.16 + .51 * (1. - u))
		v.item("coin", plate, d, .47, GOLD, a, (1. - u) * .67)
		v.ribbon(plate, breath + d.cross(UP) * .28, .29, LILAC, a * .62, 1, u)
		v.glow(plate.lerp(breath, _out(u)), .21, MINT, a, 1.11)

func _bloodletting(v, e, u: float) -> void:
	if e.phase == "cast":
		var point: Vector3 = e.hand.lerp(e.left, .5) + e.dir * .33
		for s: float in [-1., 1.]:
			var d: Vector3 = (UP * .42 + e.side * s + e.dir * .39).normalized()
			var grip: Vector3 = point - d * (.46 - .69 * u)
			v.prop("dao", grip, _frame(d, UP, Vector3(2.54, 1.21, 1.36)), STEEL, _out(u))
			v.line(grip - d * .47, grip + d * .59, .047, BLOOD, u, 1.14)
			v.glow(point + d * .13, .31, GOLD, u, 1.49)
	elif e.phase == "release":
		var a: float = _fade(u, .35)
		var source: Vector3 = e.origin + UP * 1.09
		for s: float in [-1., 1.]:
			var sprout: Vector3 = source + e.side * s * .46 + UP * (.37 + .38 * u)
			v.item("leaf", sprout, (UP + e.side * s).normalized(), .79, MINT, a, s * .63)
			v.ribbon(source - UP * .72, sprout, .39, MINT, a * .81, 6, u)
		v.glow(source, .86, MINT, a * .73, 1.09)
		var prev: Vector3 = source
		for i in e.points.size():
			var dest: Vector3 = e.points[i] + UP * Marks.high(e, i, 1.07)
			var heal: bool = i < e.heals.size() and e.heals[i]
			var d: Vector3 = (dest - prev).normalized()
			var across: Vector3 = d.cross(UP).normalized()
			if across.is_zero_approx():
				across = e.side
			var tone: Color = MINT if heal else BLOOD
			var t: float = clampf((u - i * .036) * 1.24, .0, 1.)
			var bend: Vector3 = prev.lerp(dest, .51) + UP * (.41 + .37 * sin(PI * t)) + across * (.48 if heal else -.48)
			# 治疗段从切入点就转青，敌方整段保持朱红。
			v.ribbon(prev, bend, .34, tone, a * .93, 6, u)
			v.ribbon(bend, dest, .41, tone, a, 6, u)
			var runner: Vector3 = prev.lerp(bend, t * 2.) if t < .5 else bend.lerp(dest, t * 2. - 1.)
			v.glow(runner, .36, IVORY, a, 1.29)
			if heal:
				for s: float in [-1., 1.]:
					var leaf: Vector3 = (UP + across * s * (.74 + .46 * t)).normalized()
					v.item("leaf", dest + leaf * (.33 + .38 * t), leaf, .97, MINT, a, s * .49)
				v.ribbon(dest - UP * .71, dest + UP * (.46 + t), .49, MINT, a, 4, u)
			else:
				var edge: Vector3 = (across + UP * .61).normalized()
				v.item("dagger", dest + edge * (.47 - .81 * t), -edge, 1.32, STEEL, a, .47)
				v.ribbon(dest - edge * 1.04, dest + edge * 1.04, .38, BLOOD, a, 0, u)
				v.line(dest - edge * .81, dest + edge * .89, .065, IVORY, a, 1.37)
			v.glow(dest, .71 - .27 * t, tone, a, 1.27)
			prev = dest


# 宋万。脚下是有重量的山石，头顶是云里金刚的轻薄云气。
func _stomp(v, e, u: float) -> void:
	var heel: Vector3 = e.origin + e.side * .26 - e.dir * .26 + UP * .12
	var toe: Vector3 = heel + e.dir * .91
	if e.phase == "cast":
		var lift: float = sin(PI * u) * .81
		v.ribbon(heel + UP * lift, toe + UP * (lift + .16), .44, GOLD, _out(u), 4, u)
		for s: float in [-1., 1.]:
			var d: Vector3 = e.side * s
			v.puff(heel + d * (.51 + .62 * u), .83, DUST, u * .73, 1, u)
			v.line(heel + d * .29, heel + d * .39 + UP * (.23 + lift), .054, GOLD, u)
	elif e.phase == "release":
		var a: float = _fade(u, .53)
		var pulse: float = _out(u * 2.69)
		v.ribbon(heel, toe, .81, Color("50392d"), a, 4, u)
		v.puff(toe, 1.02, DUST, a, 4, u)
		for i in 3:
			var groove: Vector3 = heel + e.dir * (.29 + .21 * i)
			v.line(groove - e.side * .28, groove + e.side * .29, .056, GOLD, a * .68, .88)
		for j in 8:
			var grain: float = sin(j * 3.81 + e.seed * 2.66)
			var d := _spin(e, TAU * j / 8. + .19 * grain)
			var r: float = e.r * (.25 + .66 * pulse) * (.84 + .14 * grain)
			var ground: Vector3 = v.ground(e.origin + d * r, .09)
			var rebound := absf(sin(PI * u * (1.58 + .21 * grain))) * (1. - u)
			var height := rebound * (.68 + .53 * (j % 3))
			var tilt := (d + UP * rebound * 1.42 + d.cross(UP) * grain * .6).normalized()
			var size := .84 + .36 * grain
			var dust := 1.
			if e.studio:
				height *= .694 - .249 * d.dot(FRONT)
				size *= .51
				dust = .426
			v.prop("chunk", ground + UP * height, _frame(tilt, UP, Vector3(1.43, .86, 1.24) * size), DUST, a)
			v.puff(ground + UP * .23, (1.88 + 1.48 * u) * dust, DUST, a * .61, 1, u)
			var edge := ground - d * .37 + d.cross(UP) * (2.18 + .91 * grain)
			v.ribbon(ground.lerp(edge, dust), ground, (1.14 + .48 * grain) * dust, DUST, a * .72, 1, u)
			if j % 2 == 0:
				v.ribbon(ground, ground - d * .27 - d.cross(UP) * (1.17 * dust), .21 * dust, GOLD, a * .49, 4, u)

func _guardian(v, e, u: float) -> void:
	var casting: bool = e.phase == "cast"
	if not casting and e.phase != "release":
		return
	var a: float = _out(u) * .71 if casting else _fade(u, .59)
	var depart: float = .49 * _out(u) if casting else (.49 + .51 * _out(u * 3.61)) * _fade(u, .28)
	var spine: Vector3 = e.pos - e.dir * (1.1 * depart) + UP * (1.37 + 1.21 * depart)
	var crown: Vector3 = spine + UP * (.46 + .32 * depart)
	var cloak: Vector3 = e.pos - e.dir * .36 + UP * .24
	v.puff(crown, .77 + .34 * depart, ICE, a * .64, 1, u)
	v.ribbon(cloak, spine, 1.32 + .74 * depart, ICE, a * .46, 4, u)
	var face := _spin(e, .94)
	var broad := face.cross(UP)
	v.prop("scale", crown + UP * .14, _frame(UP, face, Vector3(1.72, 1.12, 1.09)), STEEL, a * .83)
	v.ribbon(crown - UP * .41, spine - UP * .67, 1.54, ICE, a * .58, 1, u)
	v.line(crown - broad * .23 + face * .19, crown + broad * .23 + face * .19, .087, GOLD, a, 1.29)
	for s: float in [-1., 1.]:
		var shoulder: Vector3 = spine + broad * s * (.49 + .43 * depart)
		var arm: Vector3 = shoulder - UP * .47 + e.dir * (.29 + .57 * depart)
		var joint: Vector3 = e.hand if s > .0 else e.left
		if not e.studio:
			# 枪魂前臂追随持械手。肘点随手腕屈伸，不再从肩甲直穿到胸前。
			var reach := shoulder.distance_to(joint)
			var bend := clampf(.64 - .24 * reach, .13, .48)
			arm = shoulder.lerp(joint, .52) + broad * (s * bend) - UP * (.24 + .14 * depart)
			var wrist := arm.lerp(joint, .74)
			var forearm := (joint - arm).normalized()
			v.prop("scale", arm.lerp(wrist, .51), _frame(forearm, face, Vector3(.77, .53, maxf(.21, arm.distance_to(wrist)))), STEEL, a)
			v.item("link", wrist, forearm, .31, GOLD, a, .47 * s)
		v.prop("scale", shoulder, _frame(UP - broad * s * .63, face, Vector3(1.89, .92, 1.29)), STEEL, a)
		v.ribbon(arm, shoulder, .56, ICE, a * .68, 1, u)
		v.ribbon(arm, joint, .31, IVORY, a * .58, 6, u)
		var tail: Vector3 = cloak + broad * s * (.27 + 1.61 * depart)
		v.ribbon(shoulder, tail, .51 + .34 * depart, ICE, a * .52, 4, u)
		v.puff(tail, 1.24 * depart + .56, STEEL, a * .49, 1, u)
	var shaft: Vector3 = (e.dir * (.87 - .61 * depart) + UP * (.64 + .42 * depart) + e.side * .16).normalized()
	var hold: Vector3 = spine + e.side * (.59 + .49 * depart) + e.dir * .49
	if not e.studio:
		hold = hold.lerp(e.hand + shaft * .71, 1. - depart)
	v.item("spear", hold, shaft, 2.81 + 1.17 * depart, STEEL, a * .78)
	v.line(hold + shaft * 1.13, hold + shaft * (1.43 + .57 * depart), .085, ICE, a, 1.2)

func _balance(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var a: float = _fade(u, .33)
	var beam: Vector3 = e.pos + UP * (2.04 + .16 * sin(PI * u))
	var tilt: Vector3 = e.side + UP * (.29 * sin(14. * u) * (1. - u))
	v.line(beam - tilt * .89, beam + tilt * .89, .062, GOLD, a, 1.12)
	v.item("tablet", beam, UP, .57, STEEL, a, .31)
	for s: float in [-1., 1.]:
		var tip: Vector3 = beam + tilt * .79 * s
		var rope:Vector3 = (UP + e.side * (.36 * sin(14. * u + .7) * (1. - u))).normalized()
		v.line(tip, tip - rope * .27, .034, IVORY, a, .85)
		v.item("bell", tip - rope * .41, rope, .39, GOLD, a, s * .31)
		v.puff(tip - rope * .59, .71, ICE, a * .48, 1, u)
	if e.trigger == "on_hit" and not e.studio:
		var hit:Vector3 = e.target + UP * e.aim_height
		var fall := _out(u * 4.)
		var cap := hit + UP * (.37 - .33 * fall)
		v.line(cap - tilt * .59, cap + tilt * .59, .071, GOLD, a, 1.24)
		v.ribbon(hit + UP * .67, cap, .29, ICE, _fade(u, .11), 0, u)
		v.glow(cap, .33, IVORY, _fade(u, .17), 1.27)

func _chasm(v, e, u: float) -> void:
	if e.phase == "cast":
		var raised: Vector3 = (UP * (1.31 - 1.71 * u) + e.dir * (.42 + .53 * u)).normalized()
		var grip: Vector3 = e.hand + UP * (.74 * sin(PI * u))
		v.item("spear", grip + raised * .68, raised, 3.37, GOLD, _out(u))
		v.ribbon(grip, grip + raised * 2.33, .37, GOLD, u * .84, 0, u)
		var spot: Vector3 = e.origin + UP * .16 + e.dir * 1.23
		for s: float in [-1., 1.]:
			v.ribbon(spot + e.side * s * e.width * .39, spot.lerp(e.end + UP * .16, u * .74), .38, DUST, u * .61, 1, u)
	elif e.phase == "release":
		var a: float = _fade(u, .59)
		var strike: Vector3 = (e.dir - UP * 1.43).normalized()
		var impact: Vector3 = e.origin + e.dir * 1.26 + UP * .13
		var shaft: Vector3 = impact - strike * (1.81 - .28 * _out(u * 7.))
		v.item("spear", shaft, strike, 3.61, GOLD, _fade(u, .14))
		v.glow(impact, 1.33, GOLD, _fade(u, .11), 1.47)
		var last: Vector3 = impact
		var edge: float = e.width * .48
		# 主缝一次贯通，岩层从近到远翻起。错开压裂点，保留碎岩落下后的暗色裂隙。
		for i in 10:
			var f: float = (i + 1.) * .1
			var grain: float = sin(4.28 * i + .62 + e.seed * 1.39)
			var skew := cos(7.97 * i + .31)
			var t: float = clampf((u - .106 * f + .023 * grain) * 1.17 + .044, .0, 1.)
			var heave := _out(t * 4.18)
			var settle := smoothstep(.24 + .079 * skew, .84, t)
			var lift := heave * (1. - settle)
			var middle: Vector3 = e.origin.lerp(e.end, f) + e.side * grain * (.27 * edge) * (1. - f * .48)
			var split: Vector3 = v.ground(middle, .109)
			v.ribbon(last, split, .74 + .44 * lift, Color("332824"), a, 4, u)
			v.line(last + UP * .033, split + UP * .033, .041 + .036 * lift, GOLD, a * (.81 - .67 * settle), 1.12)
			var flank: Vector3 = e.side if i % 2 == 0 else -e.side
			var brim := split + flank * edge * (.37 + .18 * skew + .064 * heave)
			var rise := lift * (.83 + .56 * grain)
			var rock: Vector3 = brim + UP * (.12 + rise * .49) + e.dir * (.42 * skew)
			var dip: Vector3 = (flank * .86 - UP * rise + e.dir * (.34 + .71 * skew)).normalized()
			var slab := _frame(dip, UP, Vector3(1.68 + .63 * grain, 1.57 - .31 * skew, 1.18 + .39 * grain))
			v.prop("chunk", rock, slab, DUST, a)
			v.puff(brim + UP * .26, 1.61 + .84 * heave + .38 * grain, DUST, a * (.38 + .29 * lift), 1, u)
			var chip := split - flank * edge * (.15 + .43 * heave) + UP * (.11 + sin(PI * t) * (1.13 + .69 * skew))
			v.item("stone", chip, dip, .54 + .22 * skew, DUST, a, 9.19 * t + i)
			if i % 3 == 1:
				v.ribbon(split, chip, .81, DUST, a * lift * .77, 1, u)
			last = split
