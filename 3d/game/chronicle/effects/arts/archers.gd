extends RefCounted

# 战斗层只提供当帧的手、足、方向和已结算的目标。所有余迹可用同一时刻重建。
const BOOK := {
	"yan_shun_q": [.83, "双手向两侧探出青色弯爪，两虎扑地划出爪沟，草叶随之翻起"],
	"yan_shun_w": [1.02, "金色虎眉与长须向颌前收拢，獠牙间迸出吼浪，托起四周青叶"],
	"yan_shun_e": [.56, "掌根生出三道短爪，暴击时爪痕撕开，吸血时血珠沿弧线回掌"],
	"yan_shun_r": [1.19, "獠牙合拢、黑金纹翻过两肩，人物化为可奔跑扑咬的猛虎"],
	"zhang_qing_q": [.39, "神石贴掌旋出，侧棱带起两缕冷风，撞上目标才顺着冲力崩裂，石屑短跳后伏地"],
	"zhang_qing_w": [.72, "飞石低掠，石芯倒跳擦出一道短尘，薄片向前泼开，落地再磕一次"],
	"zhang_qing_e": [.63, "蹬地刮起碎石，两道衣带随跃势先后收紧，落脚震开扇形土浪，石粒磕地再跳，青叶翻落"],
	"zhang_qing_r": [1.42, "冷月从肩后升起，石芯沿月牙翻转，月缘依次照亮，银叶随三片地雾向前掠去"],
	"zhang_stone": [.69, "指间弹石直击，碎裂甲片顺冲力翻跌，石块向侧下方偏飞"],
	"gong_wang_q": [.74, "黑金蜂群振翅聚掌，贴着直线范围起伏穿阵，留下断续风痕"],
	"gong_wang_w": [.86, "绛绫绕喉收紧，两端向外抽直截断声弧，断开的余波逐渐消散"],
	"gong_wang_e": [.94, "弯钩牵出下垂魂索，魂珠沿索回流，近掌聚拢成红光"],
	"gong_wang_r": [1.28, "五枚封妖符向外翻开，幽瞳随墨烟分作五股绕身出巡"],
	"ding_desun_q": [.81, "胸口蓄火，吼声推开断续的弧形火浪，余烬从浪头向外弹起"],
	"ding_desun_w": [.46, "飞标刃尖淬成白热，火星从标翼两侧向后剥落"],
	"ding_desun_e": [.89, "心口血脉搏动一次，两枚火标在肩外错拍翻身，白热刃锋甩出短促的扇形尾火与火星"],
	"ding_desun_r": [1.09, "两枚火标交叉护胸，蓄力后贴身劈开火流，步后拖出焦痕"],
	"ling_zhen_q": [3.0, "连炮后坐时膛烟仍向前涌，落点迸起偏斜土柱，灼热弹片回跳擦出火星"],
	"ling_zhen_w": [.94, "齿盘在地表咬合，两排带钩夹臂弹起回扣，锁销撞出火花"],
	"ling_zhen_e": [.99, "火药筒翻身落下，引线跟着筒盖甩动，焰心冲开黑烟，铁箍轮缘磕地后打旋倒伏"],
	"ling_zhen_r": [1.23, "炮轮归轴后逐发平射，膛烟从两侧剥开，破甲烟穿过命中处，铁屑碰地回弹"],
	"wei_dingguo_q": [1.21, "壶口收起时油线抽细，厚油滴落地摊成油舌，火苗沿油路错拍窜起，背风处拖出黑烟"],
	"wei_dingguo_w": [.95, "双手拢成炽球，炸开的火瓣横向冲出，边缘火舌回卷上升"],
	"wei_dingguo_e": [.97, "火种落在两踝，随步向后扬起明灭的火萤与细焰"],
	"wei_dingguo_r": [1.09, "火绳拧股抛出，索扣在真实落点收束，焦痕循牵引方向回卷，余烬沿绳退回掌边"],
	"li_ying_q": [.57, "箭镞钉住，尾羽轻颤，薄霜沿箭杆回凝，三趾冰爪依次下扣，爪尖崩碎弹落"],
	"li_ying_w": [.91, "雕翼下压，翼梢迟半拍扫下，罡风沿地面掀尘，左右涡流兜起白羽翻向空中"],
	"li_ying_e": [.78, "满弦羽箭分批扫过扇面，箭镞入土带起斜尘，箭尾上下左右轻颤后停稳"],
	"li_ying_r": [.83, "一支金箭穿过柳叶中脉，两半叶片被箭风卷起，失速后错身翻落"],
	"yan_qing_q": [1.15, "指间撒出五股药粉，落地铺开灰白烟障，低处暗粉沉降，烟丝在前沿翻卷"],
	"yan_qing_w": [.55, "斜踏借力，双袖错拍交剪，落地沉肩横肘，脚跟向侧后方擦起短尘"],
	"yan_qing_e": [.53, "背剑反手露锋，冷光沿刃而过，闪避时金边紫袖留在原处翻卷，暴击时锋线斜切过命中处"],
	"yan_qing_r": [1.24, "烟从双脚绕上肩头，原地留下空衣残影，衣领与下摆先后塌落，碎叶脱离烟流飘下"],
	"xuan_zan_q": [.87, "两道铁蹄印错拍砸地，砂土翻卷，震纹从蹄尖沿地面裂开"],
	"xuan_zan_w": [1.17, "勒缰刨土蓄力，鞍侧两缕红绸迎风错落翻卷，马蹄交替扬尘"],
	"xuan_zan_e": [.51, "骑手两肩叠甲扣合，出击时铜边向外张开，附伤命中处溅起火星"],
	"xuan_zan_r": [1.41, "令旗前压，成列蹄印按奔马步序交递扬尘，金色旗带随风拉长"],
	"ou_peng_q": [1.04, "金羽从不同高度旋入，羽尖撬起甲鳞，碎甲落地而羽片回旋"],
	"ou_peng_w": [1.13, "双翼蓄势收拢，冲锋时金褐羽轴带动两层飞羽低掠向后，羽尖卷起涡流"],
	"ou_peng_e": [.47, "金蓝星火在掌上错峰交会，附伤时在命中处合成一线"],
	"ou_peng_r": [1.49, "金羽绕身逆转，散开的甲鳞沿原轨迹回归，拼合成护身羽盾"],
	"ling_cannon": [1.26, "铁弹沿高抛弧落下，灼热弹壳崩飞，冲天烟柱由亮转暗"],
	"wei_fire": [1.43, "交错火绳在落点铺成火阵，数股火焰向内倾卷并抛出灰烬"],
}

const Impact = preload("res://chronicle/effects/arts/impact84.gd")
const UP := Vector3.UP
const BONE := Color("ffeabb")
const GOLD := Color("edac48")
const LACQUER := Color("a3331f")
const IRON := Color("526170")
const EARTH := Color("966246")
const DUST := Color("d5ab77")
const EMBER := Color("fa6022")
const COAL := Color("402b2a")
const PEARL := Color("e1f6ff")
const DEW := Color("8bcbbf")
const SKY := Color("72b3e9")
const INK := Color("44335e")
const SOUL := Color("c389fd")

func draw(v, e, u: float) -> void:
	match e.id:
		"yan_shun_q": _tiger_call(v, e, u)
		"yan_shun_w": _rally(v, e, u)
		"yan_shun_e": _fang_blood(v, e, u)
		"yan_shun_r": _tiger_mask(v, e, u)
		"zhang_qing_q": _stone_shot(v, e, u)
		"zhang_qing_w": _sling(v, e, u)
		"zhang_qing_e": _spring(v, e, u)
		"zhang_qing_r": _moon(v, e, u)
		"zhang_stone": _finger_shot(v, e, u)
		"gong_wang_q": _bees(v, e, u)
		"gong_wang_w": _silence(v, e, u)
		"gong_wang_e": _siphon(v, e, u)
		"gong_wang_r": _unseal(v, e, u)
		"ding_desun_q": _flame_roar(v, e, u)
		"ding_desun_w": _temper(v, e, u)
		"ding_desun_e": _heartbeat(v, e, u)
		"ding_desun_r": _dive(v, e, u)
		"ling_zhen_q": _salvo(v, e, u)
		"ling_zhen_w": _trap(v, e, u)
		"ling_zhen_e": _blast(v, e, u)
		"ling_zhen_r": _platform(v, e, u)
		"wei_dingguo_q": _oil(v, e, u)
		"wei_dingguo_w": _fireball(v, e, u)
		"wei_dingguo_e": _fireflies(v, e, u)
		"wei_dingguo_r": _lasso(v, e, u)
		"li_ying_q": _frost(v, e, u)
		"li_ying_w": _downdraft(v, e, u)
		"li_ying_e": _arrows(v, e, u)
		"li_ying_r": _willow(v, e, u)
		"yan_qing_q": _smoke_powder(v, e, u)
		"yan_qing_w": _sidestep(v, e, u)
		"yan_qing_e": _hidden_sword(v, e, u)
		"yan_qing_r": _vanish(v, e, u)
		"xuan_zan_q": _hoof_stomp(v, e, u)
		"xuan_zan_w": _horse_charge(v, e, u)
		"xuan_zan_e": _iron_recoil(v, e, u)
		"xuan_zan_r": _cavalry(v, e, u)
		"ou_peng_q": _plunder(v, e, u)
		"ou_peng_w": _skim(v, e, u)
		"ou_peng_e": _binary(v, e, u)
		"ou_peng_r": _rewind(v, e, u)
		"ling_cannon": _mortar(v, e, u)
		"wei_fire": _fire_net(v, e, u)
	if Impact.visible(e) and e.kind in ["smite", "line_nuke", "knockback", "rally", "haste", "atkspeed", "shield", "blink"]:
		_archer_contacts(v, e)

# 击退只有在同一段位移前后都可见时才有擦地路径。撞墙或只看见落点，就地收尾。
func _knockback_contact(v, e, i:int, at:Vector3, t:float) -> void:
	var foot:Vector3 = e.points[i]
	var prior:Vector3 = e.origins[i] if i < e.origins.size() else foot
	var d := Impact.radial(foot, prior, Impact.radial(foot, e.target, e.dir))
	var a := _fade(t, .31)
	var side := d.cross(UP)
	var air:bool = e.id == "li_ying_w"
	var low := foot + UP * .14
	if prior.distance_squared_to(foot) > .11:
		var start := prior.lerp(foot, _out(t)) + UP * .14
		var mid:Vector3 = v.ground(start.lerp(low, .54), .16 + .21 * t)
		v.ribbon(start, mid, .32, DEW if air else COAL, .69 * a, 4 if air else 1, t)
		v.ribbon(mid, low, .51, PEARL if air else EMBER, .72 * a, 4 if air else 3, t)
	if air:
		var turn := t * TAU
		var plume := at + side * .36 * sin(turn) + d * .64 * t + UP * (.49 * sin(PI * t) - .54 * t * t)
		v.item("feather", plume, side + UP * cos(turn), .76, PEARL, a, 5.4 * t)
		v.puff(low + d * .46 * t, .63 + .73 * t, DUST, .72 * a, 1, t)
	elif e.id == "wei_dingguo_w":
		Impact.ember(v, low, d, t, BONE, EMBER, COAL)
	else:
		var ash := at + d * (.31 + .51 * t) + UP * (.46 * t)
		v.ribbon(at - d * .31, ash, .29, LACQUER, a, 3, t)
		v.puff(ash, .61 + .38 * t, COAL, .61 * a, 1, t)
		Impact.chip(v, at, d * .81, t, "chunk", .17, GOLD.lerp(COAL, t), .23)

func _archer_contacts(v, e) -> void:
	var t:float = e.age / Impact.SECONDS
	var a := _fade(t, .43)
	var kick := _out(t * 1.83)
	var personal:bool = e.kind in ["atkspeed", "shield"] and not e.fx.get("allies", false)
	for i in mini(Impact.LIMIT, e.points.size()):
		var foot:Vector3 = e.pos if personal else e.points[i]
		var h := Impact.height(e, i)
		var at := foot + UP * h
		if e.kind == "knockback":
			_knockback_contact(v, e, i, at, t)
			continue
		var d := Impact.radial(foot, e.target, e.dir)
		var s := d.cross(UP)
		match e.id:
			"yan_shun_w":
				# 号令给友军治疗、提攻。亮纹从后背升过肩顶，与正面抓击区分。
				for j in 2:
					var crest := at + s * (.31 if j == 0 else -.31) + UP * (.63 * kick)
					v.ribbon(crest - UP * .68 - d * .31, crest, .19, DEW, a, 4, t)
					v.line(crest - UP * .13, crest + d * .23, .077, GOLD, a)
			"zhang_qing_w", "zhang_stone":
				var sling:bool = e.id == "zhang_qing_w"
				var kick_dir:Vector3 = d if sling else e.dir
				Impact.chip(v, at, kick_dir * .91 + s * .27, t, "stone", .21, IRON, .48 if sling else .19)
				if sling:
					v.ribbon(at, at + kick_dir * kick + UP * .31, .29, SKY, a, 4, t)
				else:
					v.puff(foot + UP * .21, .64 + .46 * t, EARTH, a, 1, t)
			"zhang_qing_e":
				var contact := foot + UP * .13
				v.ribbon(contact, contact + d * .59 * kick, .27, DEW, _fade(t * 2.), 4, t)
				Impact.chip(v, contact, d * .78 - s * .22, t, "stone", .23, EARTH, .61)
			"zhang_qing_r":
				var footlight := foot + UP * .16 + d * (.37 * kick)
				v.ribbon(footlight - d * (1.18 * kick), footlight, .19, SKY, a, 4, t)
				var arc := footlight + UP * .67 * sin(PI * t)
				v.item("leaf", arc, d + UP * cos(PI * t), .53, PEARL, a, t * 5.83)
			"gong_wang_q":
				# 蜂尾触身后折翼转向。穿行的主群不追逐已经离开的人。
				var dart:Vector3 = (e.dir * .39 + s * (.41 * sin(t * TAU)) + UP * .63).normalized()
				var rebound := at + dart * (.77 * kick)
				_bee(v, rebound, dart, .31, a, 36. * t + i)
				v.line(at - e.dir * .12, rebound, .051, GOLD, _fade(t * 2.))
			"gong_wang_w":
				var throat := at + UP * h * .29
				Impact.cuff(v, throat, d, s, t, LACQUER)
				v.ribbon(throat - s * .61 * kick, throat + s * .61 * kick, .17, BONE, .63 * a, 6, t)
			"gong_wang_e":
				var mote := at.lerp(e.target + UP * 1.12, kick) + UP * (.39 * sin(t * PI))
				v.ribbon(at.lerp(mote, t), mote, .17, SOUL, .89 * a, 4, t)
				v.glow(mote, .27, SOUL, a, 1.16)
			"ding_desun_e":
				var pump := sin(t * TAU)
				for j in 2:
					var rib := at + s * (.28 + .073 * pump) * (1. if j == 0 else -1.)
					v.line(rib - UP * .32, rib + UP * .17, .059, EMBER, a)
					v.ribbon(rib, rib + UP * (.53 + .19 * pump), .25, LACQUER, .87 * a, 3, t)
			"ling_zhen_w":
				var ankle := foot + UP * .21
				Impact.cuff(v, ankle, d, s, t, IRON, true)
				v.line(ankle + d * .39, ankle + d * .64 + UP * .46 * kick, .063, GOLD, _fade(t * 1.91))
			"ling_zhen_e":
				Impact.chip(v, at, d * 1.27, t, "scale", .39, GOLD.lerp(IRON,t))
				Impact.cut(v, at + UP * .21, s - UP * .16, t, BONE, COAL)
			"wei_dingguo_q":
				var sole := foot + UP * .081
				v.ribbon(sole - d * .49, sole + d * .71, .52, COAL, .73 * a, 1, t)
				Impact.ember(v, sole, d, t, GOLD, EMBER, IRON)
			"yan_qing_q":
				var mask := at + UP * (.38 * h) - d * .16
				v.puff(mask + s * (.51 * t), .69 + .67 * t, INK, .78 * a, 1, t)
				v.ribbon(mask - s * .43, mask + s * .43 + UP * .19 * t, .17, DUST, a, 4, t)
			"yan_qing_w":
				Impact.cut(v, at, e.side * .93 - UP * .21, t, PEARL, SKY)
				var fold:Vector3 = at + e.side * (.18 + .69 * kick) + d * .21
				v.ribbon(at, fold, .26, INK, a, 6, t)
			"xuan_zan_q":
				var heel := foot + UP * .13
				Impact.chip(v, heel, d * .71, t, "chunk", .31, EARTH, .86)
				v.puff(heel + d * .41 * kick, .83 + .39 * t, DUST, .81 * a, 1, t)
			"xuan_zan_r":
				for j in 2:
					var skid:Vector3 = foot + e.side * (.27 if j == 0 else -.27) + UP * .12
					var end:Vector3 = skid - e.dir * (.96 * kick) + UP * (.39 * t)
					v.ribbon(skid, end, .23, GOLD if j == 0 else DUST, a, 4, t)
					v.puff(end, .46, DUST, .61 * a, 1, t)
			"ou_peng_q":
				var barb := at + s * (.41 * kick) + UP * (.73 * t)
				v.item("feather", barb, s + UP * (.31 - t), .73, GOLD, a, .41 + 3.2 * t)
				Impact.chip(v, at, s * .81 - d * .29, t, "scale", .41, IRON)
			"ou_peng_r":
				for j in 2:
					var return_dir := d * .39 + s * (.77 if j == 0 else -.77)
					var hinge := at + return_dir * (1.21 - .72 * kick)
					v.item("scale", hinge, -UP + return_dir * (1. - kick), .61, GOLD, a, 1.2 * kick)
					v.ribbon(hinge + return_dir * .48, hinge, .21, SKY, a, 4, t)

func _fade(t: float, hold := .54) -> float:
	return 1.0 - smoothstep(hold, 1.0, t)

func _out(t: float) -> float:
	var inv := 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - inv * inv * inv

func _bow(a: Vector3, b: Vector3, bulge: Vector3, t: float) -> Vector3:
	return a.lerp(b, t) + bulge * (4.0 * t * (1.0 - t))

# 只画当前可见的一段曲线，端点与手、弹体或兵器始终共用同一个参数。
func _strand(v, a: Vector3, b: Vector3, bulge: Vector3, span: Vector2, width: float,
		color: Color, opacity: float, style: int, phase: float, pieces := 5) -> void:
	if opacity < .015 or span.y <= span.x:
		return
	var past := _bow(a, b, bulge, span.x)
	for j in pieces:
		var t := float(j + 1) / float(pieces)
		var next := _bow(a, b, bulge, lerpf(span.x, span.y, t))
		v.ribbon(past, next, width * (.75 + .25 * sin(PI * t)), color, opacity, style, phase)
		past = next

func _frame(z: Vector3, y: Vector3, size: Vector3) -> Basis:
	var f := z.normalized()
	var x := y.cross(f).normalized()
	return Basis(x * size.x, f.cross(x) * size.y, f * size.z)

# 轻片沿切向翻滚，重块沿抛物线落地。侧偏由入射方向决定。
func _debris(v, e, p: Vector3, u: float, reach: float, count: int, key: String,
		tint: Color, bias := .0, scale := .26) -> void:
	for i in count:
		var t := clampf(u * (1.0 + .22 * sin(7.5 * i)), .0, 1.0)
		var d: Vector3 = v.axis(e.seed * TAU + i * 2.4)
		d = (d + e.dir * bias).normalized()
		var stride := reach * (.67 + .25 * cos(i * 8.21))
		var stop: Vector3 = v.ground(p + d * stride, .075)
		var q := _bow(p, stop, UP * (.54 + .38 * sin(8.12 * i)), t)
		var spin := t * (7.4 + cos(i * 4.2) * 3.5)
		v.item(key, q, d * cos(spin) + UP * sin(spin), scale * (1.0 + .31 * cos(i * 3.9)),
			tint, _fade(t, .56) * _fade(u, .71), spin * 1.24)

# 燕顺。虎牙由宽根向内弯收，底部保留立体牙脊。
func _tusk(v, center: Vector3, axis: Vector3, forward: Vector3, size: float, alpha: float) -> void:
	var d := axis.normalized()
	var root := center - d * size * .5
	var knuckle := center + forward * size * .1
	var tip := center + d * size * .5
	v.prop("scale", center, _frame(d, forward, Vector3(.42, .61, 1.0) * size), BONE, alpha)
	v.line(root, knuckle, size * .23, BONE, .91 * alpha, 1.08)
	v.line(knuckle, tip, size * .14, BONE, alpha, 1.25)

func _studio_tiger_call(v, e, u: float) -> void:
	if e.phase == "cast":
		for hand: Vector3 in [e.hand, e.left]:
			for j in range(-1, 2):
				var root: Vector3 = hand + e.side * j * .069
				var tip: Vector3 = root + e.dir * (.09 + u * .22) + UP * (.21 - u * .27)
				v.line(root, tip, .032, BONE, .5 + u * .5, 1.1)
				v.glow(tip, .069, DEW, u)
	elif e.phase == "release":
		for i in 2:
			if i >= e.points.size():
				v.puff(e.hand if i == 0 else e.left, .29 + .24 * u, DEW, .53 * _fade(u), 4, u)
				continue
			# e.points 已随两头虎的实际脚点移动，爪沟只在当前脚点后方展开。
			var landing: Vector3 = e.points[i]
			var d: Vector3 = e.origin.direction_to(landing)
			d = d if d.length_squared() > .001 else e.dir
			var side := d.cross(UP)
			var t := clampf(u * 1.15 - (.0 if i == 0 else .075), .0, 1.0)
			var p := landing + UP * .036
			for j in range(-1, 2):
				var toe := p + side * j * .13 - d * absf(j) * .085
				var heel := toe - d * (.52 * _out(t * 1.5) * _fade(t, .37))
				v.ribbon(heel, toe, .106, COAL, .95 * _fade(t), 1, t)
				v.line(heel, toe, .031, GOLD, .87 * _fade(t, .16), 1.21)
				v.puff(toe, .18 + t * .21, DUST, .55 * _fade(t), 1, t)
				var lift := UP * (sin(PI * t) * (.31 + .11 * j))
				v.item("leaf", toe + side * j * t * .29 + lift, side + UP * sin(12.0 * t), .159,
					DEW, _fade(t), t * 8.0 + j)
			var grip: Vector3 = e.hand if d.dot(e.side) >= .0 else e.left
			_strand(v, grip, p, side * .094, Vector2(.23 + t * .72, 1.0), .147, DEW, .57 * _fade(t, .11), 4, t, 4)
			v.puff(p + UP * t * .17, .37 + .35 * t, DUST, .57 * _fade(t), 1, t)

func _tiger_call(v, e, u: float) -> void:
	if e.studio:
		_studio_tiger_call(v, e, u)
		return
	for s: float in [-1.0, 1.0]:
		var hand: Vector3 = e.hand if s > .0 else e.left
		if e.phase == "cast":
			# 两掌向左右分开，三道弯爪从指节向地面钩落，中爪略长。
			var wind := smoothstep(.0, .93, u)
			var out: Vector3 = e.side * s
			var d: Vector3 = (out + e.dir * (.61 - .29 * wind)).normalized()
			var fan := d.cross(UP) * s
			var alpha := .44 + .54 * wind
			var depth := minf(1.03, maxf(.21, hand.y - e.pos.y - .11))
			for j in range(-1, 2):
				var root := hand + fan * j * .091
				var reach := .44 + .92 * wind - .196 * absf(j)
				var tip := root + d * reach + fan * j * (.11 + .108 * wind) - UP * depth * (.086 + .91 * wind)
				var arch := UP * (.22 + .13 * wind) + d * .19 + fan * .049 * j
				_strand(v, root, tip, arch, Vector2(.0, 1.0), .247, Color("277962"), alpha, 4, u, 3)
				var nail := _bow(root, tip, arch, .66)
				v.ribbon(nail, tip, .131, DEW, .87 * alpha, 0, u)
			var leaf := hand + d * (.27 + .87 * wind) + UP * (.29 * sin(u * PI) - depth * .42 * wind)
			v.item("leaf", leaf, fan + UP * sin(u * 5.1), .413, DEW, wind, s * 5.17 * u)
		elif e.phase == "release":
			var index := 0 if s > .0 else 1
			if index >= e.points.size():
				v.puff(hand, .66 + u, DEW, .53 * _fade(u), 4, u)
				continue
			var landing: Vector3 = e.points[index]
			var d: Vector3 = e.origin.direction_to(landing)
			d.y = .0
			d = d.normalized() if d.length_squared() > .001 else e.side * s
			var side := d.cross(UP)
			var t := clampf(u * 1.15 - (.0 if s > .0 else .075), .0, 1.0)
			var push := _out(t * 1.5)
			var p: Vector3 = v.ground(e.origin.lerp(landing, .2 + .8 * push), .075)
			for j in range(-1, 2):
				var toe:Vector3 = v.ground(p + side * j * .32 - d * absf(j) * .31, .075)
				var heel:Vector3 = v.ground(toe - d * (1.47 * push * _fade(t, .37)), .069)
				v.ribbon(heel, toe, .375, COAL, .95 * _fade(t), 4, t)
				v.ribbon(heel + side * .084, toe + side * .084, .132, DEW, .87 * _fade(t, .16), 0, t)
				v.puff(toe, .54 + t * .61, DUST, .73 * _fade(t), 1, t)
				var lift := UP * (sin(PI * t) * (.7 + .27 * j))
				v.item("leaf", toe + side * j * t * .85 + lift, side + UP * sin(12.0 * t), .38,
					DEW, _fade(t), t * 8.0 + j)
			var leap: Vector3 = e.hand if d.dot(e.side) >= .0 else e.left
			_strand(v, leap, p, UP * .35, Vector2(.23 + t * .72, 1.0), .43, DEW, .61 * _fade(t, .11), 4, t, 4)
			v.puff(p + UP * t * .52, .87 + 1.49 * t, DUST, .68 * _fade(t), 1, t)

func _tiger_breath(v, e, jaw: Vector3, u: float) -> void:
	var inhale := smoothstep(.0, .91, u)
	var alpha := .39 + .61 * inhale
	var muzzle: Vector3 = jaw + e.dir * (.69 - .31 * inhale) + UP * (.12 + .11 * inhale)
	var brow := muzzle + UP * .32
	for s: float in [-1.0, 1.0]:
		var out: Vector3 = e.side * s
		# 虎眉由两侧向中间压低，獠牙向内弯。长须贴着虎口吸气，起手集中在头部。
		var temple: Vector3 = muzzle + out * (.84 - .24 * inhale) - e.dir * .29 + UP * (.53 - .093 * inhale)
		var cheek: Vector3 = muzzle + out * (.61 - .23 * inhale) + UP * .083
		var ridge := temple.direction_to(brow)
		var crest := _frame(ridge, UP, Vector3(.63, .83, temple.distance_to(brow)))
		v.prop("scale", temple.lerp(brow, .5), crest, Color("af5e17"), alpha)
		v.ribbon(temple + UP * .093, brow + UP * .053, .163, GOLD, alpha, 6, u)
		v.ribbon(temple, cheek, .237, Color("bd631b"), .87 * alpha, 4, u)
		var fang: Vector3 = (-UP + e.dir * .32 - out * .28).normalized()
		var tip := cheek + fang * (.67 - .14 * inhale)
		var body := _frame(fang, e.dir, Vector3(.339, .52, cheek.distance_to(tip)))
		v.prop("scale", cheek.lerp(tip, .5), body, BONE, alpha)
		v.ribbon(cheek, tip, .119, GOLD, .81 * alpha, 6, u)
		for j in 2:
			var spread := 1.14 - .32 * inhale - .19 * j
			var end: Vector3 = cheek + out * spread - e.dir * (.81 + .21 * j) + UP * (.24 - .46 * j)
			var lift: Vector3 = e.dir * .56 + UP * (.14 * sin(PI * u + j) - .12 * j)
			_strand(v, end, cheek, lift, Vector2(.0, 1.0), .199 - .06 * j, GOLD, alpha * .87, 4, u, 4)
	v.glow(muzzle, .15 + .147 * inhale, GOLD, .85, 1.17)

func _rally(v, e, u: float) -> void:
	var jaw: Vector3 = e.pos + UP * 1.58 + e.dir * .4
	if e.phase == "cast":
		if not e.studio:
			_tiger_breath(v, e, jaw, u)
			return
		for s: float in [-1.0, 1.0]:
			var root: Vector3 = jaw + e.side * (.57 - .35 * u) * s
			_tusk(v, root, -UP + e.dir * .34 - e.side * s * .23, e.dir, .6, .44 + u * .55)
			v.ribbon(root - e.dir, root, .22, GOLD, .61 * u, 6, u)
		v.glow(jaw, .18 + .46 * u, GOLD, .85, 1.2)
	elif e.phase == "release":
		var alpha := _fade(u, .26)
		var spread := _out(u * 1.08)
		v.puff(jaw + e.dir * .43, .97 + spread, GOLD, .47 * _fade(u * 2.13), 1, u)
		# 弧带宽度固定为米制，范围提升时只拉长声浪，不随半径铺成大片实色。
		for j in 4:
			var a: float = j * PI * .5 + e.seed
			var front: Vector3 = v.axis(a)
			var reach: float = maxf(.31, e.r * spread) * (.97 + .026 * cos(j * 8.97))
			var pivot: Vector3 = v.ground(e.origin + front * reach, 1.43 - 1.06 * spread)
			var offset := front.cross(UP) * reach * (.53 + .05 * cos(j * 1.32))
			var bend := front * reach * .17
			_strand(v, pivot - bend - offset, pivot - bend + offset, bend, Vector2(.0, 1.0), .41, GOLD, alpha * .67, 6, u, 5)
			v.puff(pivot + UP * .19, .74 + 1.68 * u, DUST, alpha * .49, 1, u)
		for i in 8:
			var d: Vector3 = v.axis(i * TAU / 8.0 + e.seed)
			var t := clampf(u * 1.23 - (i % 3) * .08, .0, 1.0)
			var p: Vector3 = v.ground(e.origin + d * e.r * (.28 + .49 * _out(t)), .16)
			var tip := p + UP * ((1.6 + .46 * sin(i + t * 6.0)) * t)
			v.ribbon(p, tip, .36, DEW, .67 * _fade(t), 6, t)
			v.item("leaf", tip, d + UP * cos(t * 5.0), .71, DEW, _fade(t), i + t * 5.0)

func _fang_blood(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	for i in range(-1, 2):
		var palm: Vector3 = e.hand + e.side * i * .105
		var tip: Vector3 = palm + (e.dir * (.73 - absf(i) * .14) + UP * .29) * _fade(u, .12)
		var hit: Vector3 = e.target + UP * e.aim_height + e.side * i * .19
		if e.trigger == "crit":
			var claw: Vector3 = hit + (UP - e.side * .34) * .47
			var edge: Vector3 = claw - (UP - e.side * .34) * _out(u * 4.2)
			v.ribbon(claw.lerp(edge, u), edge, .14, LACQUER, _fade(u, .32), 0, u)
			v.glow(edge, .18, GOLD, _fade(u * 1.7), 1.41)
		elif e.trigger == "lifesteal":
			var lift := UP * (.32 + .16 * i)
			var t := clampf((u - .057 * (i + 1)) * 1.29, .0, 1.0)
			var here := _bow(hit, palm, lift, t)
			v.ribbon(_bow(hit, palm, lift, maxf(.0, t - .21)), here, .13, LACQUER, _fade(u, .72), 6, t)
			v.glow(here, .16, EMBER, _fade(u, .77), 1.39)
		v.line(tip, palm, .054, LACQUER, _fade(u), 1.1)
		v.glow(tip.lerp(palm, _out(u)), .16, EMBER, _fade(u), 1.36)
	v.puff(e.hand, .43 * sin(PI * u), LACQUER, .5 * _fade(u), 3, u)

# 人物志由实体虎接替燕顺。金黑虎纹从肩侧向后压低，面部与獠牙交给兽身。
func _studio_tiger(v, e, u: float, cast: bool) -> void:
	var shift := .0 if cast else smoothstep(.0, .36, u)
	var strength := smoothstep(.0, .74, u) if cast else _fade(u, .31)
	for s: float in [-1.0, 1.0]:
		var flank: Vector3 = e.side * s
		for j in 3:
			var t := .0 if cast else smoothstep(.06 * j, .53 + .06 * j, u)
			var reach := smoothstep(j * .09, .81 + j * .07, u) if cast else 1.0
			var foot: Vector3 = e.pos + flank * (.43 + .21 * t) - e.dir * (.09 + .19 * j + .28 * t)
			var low := foot + UP * (.38 + .18 * j - .21 * shift)
			var high: Vector3 = foot + UP * (1.21 + .14 * j - .54 * shift) + e.dir * (.29 - .11 * t)
			var ridge := flank * (.14 + .03 * j) + UP * .08
			var span := Vector2(t * .69, reach)
			var fade := strength * (1.0 - .64 * t)
			_strand(v, low, high, ridge, span, .086, COAL, .54 * fade, 4, u, 4)
			_strand(v, low + UP * .034, high, ridge + flank * .021, span, .028, GOLD, .77 * fade, 0, u, 4)
		if cast:
			continue
		var press := smoothstep(.0, .22, u + .036 * s)
		var paw: Vector3 = e.pos + e.dir * (.69 + .12 * s) + flank * .35 + UP * .018
		for j in range(-1, 2):
			var claw: Vector3 = paw + e.side * j * .086 - e.dir * absf(j) * .057
			var scratch: Vector3 = claw - e.dir * (.19 + .18 * press) + flank * .042
			v.ribbon(scratch, claw, .039, EARTH, press * _fade(u, .62), 4, u)
			v.ribbon(scratch.lerp(claw, .28), claw, .017, GOLD, press * _fade(u, .31), 0, u)
		var dust: Vector3 = paw + (flank * .44 - e.dir * .27 + UP * .22) * u
		v.puff(dust, .26 + .47 * u, DUST, .47 * press * _fade(u, .43), 1, u)

func _tiger_mask(v, e, u: float) -> void:
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	if e.studio:
		_studio_tiger(v, e, u, cast)
		return
	var t := .0 if cast else u
	var open := u if cast else _fade(t, .32)
	var jaw: Vector3 = e.pos + UP * (1.71 - .63 * _out(t * 2.0)) + e.dir * (.43 + .59 * _out(t * 1.7))
	if not cast and is_instance_valid(e.actor) and e.actor._form_t > .0:
		# 变身后手骨采样已切到兽身下颚。收口时让獠牙跟随实体虎头移动。
		jaw = jaw.lerp(e.hand + UP * .16, smoothstep(.0, .41, t))
	for s: float in [-1.0, 1.0]:
		var cheek: Vector3 = jaw + e.side * .45 * s
		var eye: Vector3 = cheek + UP * .12
		var brow: Vector3 = eye - e.dir * .54 + UP * .38
		var snout: Vector3 = jaw + e.dir * .45 - UP * .12
		v.ribbon(brow, snout, .48, GOLD, .76 * open, 6, t)
		v.ribbon(eye - e.dir * .91, cheek + e.dir * .24 - UP * .3, .63, COAL, .83 * open, 1, t)
		v.line(eye - e.side * s * .22, eye + e.side * s * .19 + UP * .17, .104, GOLD, open, 1.53)
		v.glow(eye, .27, BONE, open, 1.45)
		var fang: Vector3 = cheek + e.dir * .25 - UP * (.22 + .14 * open)
		_tusk(v, fang, -UP + e.dir * .18 - e.side * s * .25, e.dir, .81, open)
		var lower: Vector3 = fang - UP * (.78 - .55 * _out(t * 3.0)) - e.side * s * .15
		_tusk(v, lower, UP + e.dir * .37, e.dir, .49, open)
		for j in 4:
			var q := clampf((t - j * .062) * 1.32, .0, 1.0)
			var root: Vector3 = cheek - e.dir * (.41 + j * .47) - UP * j * .052
			var outside: Vector3 = root + e.side * s * (.54 - .16 * q) - UP * .41
			var ridge: Vector3 = root - e.side * s * .41 + UP * (.48 * sin(q * PI) + .24)
			var alpha := (u * .49 if cast else .49 + .51 * _out(q * 5.0)) * _fade(q, .56)
			v.ribbon(outside, ridge, .48, COAL, .89 * alpha, 1, q)
			var bend: Vector3 = e.side * s * .19 + UP * (.25 - .11 * q)
			_strand(v, outside, ridge, bend, Vector2(.0, .63 + .34 * _out(q)), .18, GOLD, .89 * alpha, 6, q, 2)
		if not cast:
			var paw: Vector3 = e.pos + e.side * s * .76 + e.dir * (.59 + _out(t) * .82) + UP * .15
			v.puff(paw, 1.23 + t, EARTH, .57 * _fade(t), 1, t)
			for j in range(-1, 2):
				var toe: Vector3 = paw + e.side * j * .25
				v.ribbon(toe - e.dir * _out(t * 2.0), toe, .16, GOLD, _fade(t, .42), 0, t)

# 飞石、炮弹破片和箍轮共享两段抛物线。首落之后削去平动速度，二次落地时停稳。
# 以一次地形取样决定本帧接触高度，不给碎屑创建物理体，也不依赖上一帧。
func _rebound(clock: float) -> float:
	var t := clampf((clock - 1.0) / .36, .0, 1.0)
	return .48 * t * (1.0 - t)

func _skip(v, origin: Vector3, stride: Vector3, rise: float, rest: float, clock: float) -> Vector3:
	if clock <= 1.0:
		var hit: Vector3 = v.ground(origin + stride * .86, rest)
		return _bow(origin, hit, UP * rise, clock)
	var t := minf(1.0, (clock - 1.0) / .36)
	var stop: Vector3 = v.ground(origin + stride * (.86 + .14 * t * (2.0 - t)), rest)
	return stop + UP * rise * _rebound(clock)

# 一侧崩掉的薄片飞得远，石芯短跳后横卧。旋轴随入射方向，接近竖直时也不翻面。
func _split_stone(v, e, hit: Vector3, u: float, reach: float, sling: bool) -> void:
	var count := 8 if sling else 7
	for i in count:
		var phase: float = TAU * e.seed + i * 2.4
		var chip := sin(phase)
		var edge := cos(phase)
		var aim: Vector3 = (e.dir * ((1.26 if sling else .81) + .71 * edge) + e.side * chip).normalized()
		var scale := (.31 if sling else .26) * (1.0 + .31 * edge)
		var stride := aim * reach * (.71 - .23 * edge)
		var clock := u / (.629 + .077 * chip)
		var p := _skip(v, hit, stride, .41 - .3 * chip, scale * .146, clock)
		var tumble := maxf(.0, 1.0 - clock)
		var rock := _frame(aim, UP, Vector3.ONE * scale)
		rock = rock.rotated(aim, (TAU + edge * 1.86) * tumble)
		rock = rock.rotated(aim.cross(UP), (chip - 7.1) * tumble + .23 * sin(clampf((clock - 1.0) / .36, .0, 1.0) * PI))
		v.prop("chunk", p, rock, DUST if sling else IRON, _fade(u, .64 + .09 * edge))

# 张清。神石直接服从物理弹道，飞石重心偏低、打中后石芯倒跳。
func _stone_shot(v, e, u: float) -> void:
	match e.phase:
		"cast":
			var stone: Vector3 = e.hand + UP * (.19 * (1.0 - u) + .23 * sin(u * PI))
			v.item("stone", stone, e.dir, .55, IRON, 1.0, u * 4.3)
			v.line(stone - e.dir * .56, stone + e.dir * (.56 + u), .036, PEARL, .47 + .36 * u)
			for s: float in [-1.0, 1.0]:
				var p: Vector3 = stone + e.side * s * (.89 - .63 * u)
				v.ribbon(p - e.dir * u, p, .16, SKY, .73 * u, 4, u)
				v.glow(p, .18, PEARL, u)
		"release":
			var start: Vector3 = e.origin + UP * 1.12
			for j in 4:
				var d: Vector3 = e.side * cos(j * PI * .5) + UP * sin(j * PI * .5)
				var p: Vector3 = start + d * (.24 + u * .38)
				v.ribbon(p + e.dir * .7, p - e.dir * (1.33 * u), .19, PEARL, .81 * _fade(u, .07), 4, u)
			v.puff(start, .8 + .8 * u, SKY, .36 * _fade(u), 1, u)
		"flight":
			var spin: float = e.age * 29.0
			var trail: float = minf(3.4, (e.pos - e.origin).slide(UP).length() * .76)
			var stone := _frame(e.dir, UP, Vector3.ONE * .55)
			stone = stone.rotated(e.dir, 4.3 + spin * .62).rotated(e.side, spin)
			v.prop("stone", e.pos, stone, IRON, 1.0)
			var shine: Vector3 = e.pos + e.dir * .09 + stone.y * .24
			v.glow(shine, .26, PEARL, .65, 1.28)
			v.ribbon(e.pos - e.dir * trail, e.pos, .42, SKY, .64, 4, u)
			var wake: Vector3 = e.side * (.21 + .06 * cos(spin)) + UP * .082 * sin(spin)
			for s: float in [-1.0, 1.0]:
				var root: Vector3 = e.pos + wake * s
				# 以侧棱的历史自转角取两点，近射尾丝不能越过手掌。
				var length_m := trail * (.61 + .086 * s)
				var previous := spin - 29. * length_m * 16. / maxf(1., float(e.fx.get("proj_speed",640.)))
				var old:Vector3 = e.side * (.21 + .06 * cos(previous)) + UP * .082 * sin(previous)
				var tip:Vector3 = e.pos - e.dir * length_m + old * s * 1.82
				var bend:Vector3 = root.lerp(tip, .57) + e.side * (.11 * s * sin(previous))
				v.line(tip, bend, .031, SKY, .59)
				v.line(bend, root, .048, PEARL, .77)
		"impact":
			_split_stone(v, e, e.pos, u, 2.32, false)
			var carry: Vector3 = e.pos + e.dir * .66 * _out(u * 1.45) - UP * (.58 * u * u)
			v.puff(carry, .6 + 2.34 * _out(u), DUST, .69 * _fade(u, .15), 1, u)
			v.glow(e.pos, .98 * _fade(u, .0), PEARL, _fade(u * 2.5), 1.68)
			for s: float in [-1.0, 1.0]:
				var edge: Vector3 = e.pos + (e.side * s * 1.26 + e.dir * .61 + UP * s * .37) * _out(u * 2.0)
				v.line(e.pos.lerp(edge, u), edge, .125, PEARL, _fade(u * 1.65), 1.3)

func _sling(v, e, u: float) -> void:
	var hit: Vector3 = e.target + UP * .9
	if e.phase == "cast":
		var held: Vector3 = e.hand - e.dir * u * .35 + e.side * .25
		v.item("stone", held, e.side, .64, Color("7d93a4"), 1.0, u * -3.72)
		v.ribbon(e.left, held, .15, SKY, .68 * u, 6, u)
		for s: float in [-1.0, 1.0]:
			var edge: Vector3 = e.target + UP * .13 + e.side * s * (.97 - .56 * u)
			v.line(edge - e.dir * .64, edge, .052, PEARL, .61 * u)
	elif e.phase == "release":
		var travel := clampf(u / .125, .0, 1.0)
		var throw_from: Vector3 = e.hand - e.dir * .35 + e.side * .25
		var t := clampf((u - .125) / .875, .0, 1.0)
		var curve: Vector3 = UP * .74 + e.side * .41
		_strand(v, throw_from, hit, curve, Vector2(_out(t * 1.55), travel), .33, PEARL, .68 * _fade(t, .16), 1, u, 7)
		if travel < 1.0:
			v.item("stone", _bow(throw_from, hit, curve, travel), e.side, .64, IRON, 1.0, -3.72 - 4.4 * travel)
			return
		var clock := t / .597
		var stride: Vector3 = e.side * .44 - e.dir * 1.04
		var p := _skip(v, hit, stride, .41, .21, clock)
		var turn := minf(clock, 1.0) * 7.6 + minf(.41, maxf(.0, clock - 1.0)) * 3.1
		v.item("stone", p, e.side, .55, IRON, _fade(t, .79), -8.12 - turn)
		v.glow(hit, 1.4, SKY, _fade(t * 3.4), 1.62)
		v.puff(hit - UP * (.47 * t), 1.57 + 1.55 * t, EARTH, .76 * _fade(t), 1, t)
		_split_stone(v, e, hit, t, minf(e.r, 2.84), true)
		# 落地后让飞溅的亮屑换成石芯擦地的尘痕，打击和回弹不同时炸开。
		if clock < 1.0:
			v.burst(hit, e.dir, 1.69, PEARL, t, 4, 0)
		else:
			var scuff := (t - .597) / .403
			var contact := hit + stride * .86
			contact.y = p.y - .16 - .41 * _rebound(clock)
			v.puff(contact + UP * .31 * scuff, .37 + .88 * scuff, DUST, .71 * _fade(scuff, .36), 1, scuff)
			v.ribbon(contact, contact + stride * .59 * _out(scuff), .25, EARTH, .8 * _fade(scuff), 1, scuff)

# 蹬地前后共用四块石子的落脚位置，蓄势的末帧就是放招的首帧。
func _heel_stones(v, e, u: float, cast: bool) -> void:
	var root: Vector3 = e.pos if cast else e.origin
	# 人物志的站台锁住人物，放招时把起点移到身后。蓄势也在同一落脚点取样。
	if cast and e.studio: root -= e.target - e.origin
	var kick := _out((u - .32) / .68) if cast else 1.0
	var heel: Vector3 = root - e.dir * (.19 + .18 * kick) + UP * .062
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0
		var spread := .092 + .077 * i
		var size := .174 + .035 * sin(5.1 * i)
		var aim: Vector3 = (e.side * s * (.28 + .17 * i) - e.dir).normalized()
		var p: Vector3 = heel + e.side * (s * spread) + aim * (.041 + i * .03)
		p += UP * (.057 + .021 * i) * kick
		var turn := s * (i + .76 * kick)
		var alpha := .67 + .33 * kick
		if cast:
			var scuff := p + aim * (.13 + .43 * kick) - UP * (.051 * kick)
			v.line(p, scuff, .047, DEW, .77 * kick)
		else:
			var clock := u / (.46 + .045 * i)
			var stride := aim * ((.44 + .091 * i) if e.studio else (1.62 - .16 * i))
			p = _skip(v, p, stride, .19 + .071 * i, .044, clock)
			turn += s * (minf(1.0, clock) * 6.9 + .68 * _out((clock - 1.0) / .36))
			alpha = _fade(u, .52 + .047 * i)
		v.item("stone", p, aim, size, EARTH, alpha, turn)

func _spring(v, e, u: float) -> void:
	if e.phase == "cast":
		_heel_stones(v, e, u, true)
		return
	if e.phase != "release":
		return
	# Figure.rush 的 .19 秒二次缓出只影响可见人物，伤害仍在原有结算时刻发生。
	# 战雾裁去出发点后，原点和目标点相等，只画当地的落脚扬尘。
	var distance: float = e.origin.distance_to(e.target)
	var arrival := .0
	if distance > .01:
		arrival = .19 / maxf(.19, e.duration)
		_heel_stones(v, e, u, false)
		var leap := minf(1.0, u / arrival)
		var head := leap * (2.0 - leap)
		var tail := smoothstep(.07, .74, u)
		var a: Vector3 = e.origin + UP * .37
		var b: Vector3 = e.target + UP * .49
		var lift: Vector3 = UP * minf(2.37, .49 + .151 * distance) + e.side * minf(.33, .056 * distance)
		var edge: Vector3 = e.side * .16 + UP * .13
		var alpha := _fade(u, .14)
		_strand(v, a, b, lift, Vector2(tail, head), .28, DEW, .71 * alpha, 6, u, 5)
		var lag := clampf((u - .021) / arrival, .0, 1.0)
		_strand(v, a - edge, b, lift - edge, Vector2(tail * tail, lag * (2.0 - lag)), .105, PEARL, .63 * alpha, 4, u, 3)
		var wake: Vector3 = e.origin - e.dir * (.33 + .38 * head) + UP * (.19 + .42 * u)
		v.puff(wake, .74 + 1.04 * head, DUST, .67 * _fade(u, .19), 1, u)
	# 先短暂标明已结算的接触位置，衣带落下才将压力从脚跟传向扇缘。
	var t := (u - arrival) / maxf(.001, 1.0 - arrival)
	if t < .0:
		var touch: Vector3 = e.target + UP * .067
		v.ribbon(touch - e.dir * .21, touch + e.dir * .32, .19, DEW, .72, 4, u)
		return
	for j in range(-2, 3):
		var side := .36 * j + .057 * sin(4.13 * j)
		var aim: Vector3 = (e.dir + e.side * (side * 2.29)).normalized()
		var delay := .034 * absf(j)
		var age := clampf((t - delay) / (1.0 - delay), .0, 1.0)
		if age <= .0 and j != 0: continue
		var leaf := absi(j) == 2
		var drive := _out(age * (1.13 if leaf else 1.51))
		var reach: float = e.r * (.88 + .087 * cos(j * 4.16)) * drive
		var foot: Vector3 = v.ground(e.target + aim * reach, .064)
		var back := minf(reach, .31 if e.studio else 1.13)
		var rise := sin(PI * age)
		var width := .29 if e.studio else .74
		var trail := foot - aim * back + UP * (.063 + .32 * rise)
		v.ribbon(trail, foot, width, DUST, .77 * _fade(age, .26), 1, age)
		var dust := foot - aim * (back * .41) + UP * (.081 + .32 * rise)
		v.puff(dust, width * (1.09 + 1.28 * drive), EARTH, .69 * _fade(age, .18), 1, age)
		# 共用扇缘的地形高度。石粒两次触地，外缘轻叶则被气流卷起再落下。
		if leaf:
			var flutter := sin(age * 11.47 + j) * rise
			var swirl: Vector3 = e.side * (.16 * flutter) + UP * (rise * .63 + .09 * flutter)
			v.item("leaf", foot + swirl, aim + UP * flutter, .38, DEW, _fade(age), j + 9.31 * drive)
		else:
			var clock := age / (.57 + .047 * j)
			var hop := 4.0 * clock * (1.0 - clock) if clock <= 1.0 else _rebound(clock)
			var spin := j + 7.3 * minf(1.0, clock) + .81 * _out((clock - 1.0) / .36)
			var p := foot + UP * ((.47 + .051 * j) * hop)
			var rock := _frame(aim, UP, Vector3(.87, .61, 1.0) * (.29 + .036 * j))
			v.prop("stone", p, rock.rotated(aim, spin * .71).rotated(e.side, spin), DUST, _fade(age, .66))

# 每三点是一片雾的脊线。依次为横向位置、沿该处圆弦的起止位置、厚度。
const MOON_BANKS := [
	Vector4(-.853, -.52, .46, .79), Vector4(-.567, -.227, .71, 1.12), Vector4(-.281, -.51, .54, .66),
	Vector4(-.384, -.132, .72, .59), Vector4(-.074, -.034, .93, .97), Vector4(.345, -.32, .83, 1.14),
	Vector4(-.091, -.704, .34, .76), Vector4(.317, -.451, .49, 1.25), Vector4(.829, -.19, .79, .67),
]

func _moon_fog(v, e, t: float) -> void:
	# 以施法点为圆心，雾沿原朝向流动，不采样隐身队友的位置。
	var radius: float = 1.31 if e.studio else e.r
	var scale: float = .193 if e.studio else minf(1.0, radius * .061)
	var previous := Vector3.ZERO
	for i in MOON_BANKS.size():
		var bank: Vector4 = MOON_BANKS[i]
		var wave: float = i * 2.41 + e.seed * 1.19
		# 石从月牙靠右的一端切入，右、中、左三片地雾顺着掠过的方向先后前推。
		var sway := sin(wave)
		var swell := cos(wave)
		var roll_delay := .134 * (1.0 - bank.x) + .019 * (1.0 + swell)
		var age := clampf((t - roll_delay) / (1.0 - roll_delay), .0, 1.0)
		var push := _out(age * (.94 + .091 * sway))
		var roll := wave + age * 4.38
		var across := sin(roll)
		var forward := cos(roll)
		var side := bank.x + .069 * (1.0 - absf(bank.x)) * across
		var reach := radius * sqrt(1.0 - side * side)
		var drift := reach * lerpf(bank.y, bank.z, push)
		var offset: Vector3 = e.side * (radius * side) + e.dir * drift
		var p: Vector3 = v.ground(e.origin + offset, scale * (.376 + .148 * across))
		var lift := sin(PI * age)
		var breadth := scale * bank.w * (.78 + .41 * lift)
		var alpha := (.19 + .81 * smoothstep(.0, .14, age)) * _fade(age, .34 + .13 * sway)
		var phase := .19 + .17 * sway + .63 * age
		# 底层贴地连成薄雾，上层只有几处亮边被横风卷起。
		if i % 3 != 0:
			v.ribbon(previous, p, 3.15 * breadth, Color("80a7c9"), alpha * .32, 1, phase)
		previous = p
		v.puff(p, 3.72 * breadth, Color("6b8eb4"), .63 * alpha, 4, phase)
		var fold: Vector3 = e.side * (.86 * forward) + e.dir * (.78 * across + .56 * lift)
		var crest := (offset + fold * breadth).limit_length(radius)
		var lip := p + (crest - offset) + UP * breadth * (.28 + lift * (.53 + .34 * swell))
		v.puff(lip, breadth * (2.27 + .52 * forward), PEARL, alpha * (.41 + .091 * sway), 1, .93 - .69 * phase)
		if i == 3 or i == 7:
			var flutter := sin(roll * 1.73)
			var facing: Vector3 = e.dir + e.side * (.83 * across) + UP * (.42 * flutter)
			var skim: Vector3 = (crest + e.dir * (1.27 * age * scale) + e.side * (.57 * scale * lift * flutter)).limit_length(radius)
			var leaf := lip + (skim - crest) + UP * (.58 * lift * scale)
			v.item("leaf", leaf, facing, .169 if e.studio else .57, PEARL, alpha, roll + age * 4.13 + .46 * flutter)

func _moon(v, e, u: float) -> void:
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	var t := .0 if cast else u
	var build := smoothstep(.0, .93, u) if cast else 1.0
	var alpha := build * _fade(t, .33)
	var scale: float = .29 if e.studio else 1.0
	var below: Vector3
	var above: Vector3
	var rim: Vector3
	if e.studio:
		# 人物志低机位把月牙斜立在空肩后方，避开手里的石子和脸。
		var across: Vector3 = (e.side + e.dir * .49).normalized()
		var back := across.cross(UP)
		var moon: Vector3 = e.origin - across * .93 + back * .41 + UP * (1.08 + .56 * build + .24 * _out(t))
		below = moon + across * .21 - UP * .42
		above = moon + across * .09 + UP * .49
		rim = (-across + UP * .13 + back * .12) * .47
	else:
		var moon: Vector3 = e.origin - e.dir * 1.28 + UP * (1.03 + 1.38 * build + .91 * _out(t))
		below = moon + e.side * 1.52 + e.dir * .57 + UP * .12
		above = moon - e.side * 1.52 + e.dir * .57 - UP * .12
		rim = -e.dir * 1.62 + UP * .15
	var eclipse := smoothstep(.221, .94, t)
	var phase := .5 * (build + t)
	var sweep := smoothstep(.0, .59, t)
	# 亮边只在飞石切过时抬高，月腹先薄，靠近起手的一端随后逐寸隐去。
	var start := .93 * eclipse
	for layer in 2:
		var bend := rim * (lerpf(.809, .979, eclipse) if layer == 0 else 1.0)
		var previous := _bow(below, above, bend, start)
		for j in 8:
			var f := lerpf(start, 1.0, (j + 1.0) * .125)
			var next := _bow(below, above, bend, f)
			var swell := sin(PI * ((j + .5) * .125))
			var pulse := maxf(.0, 1.0 - 7.1 * absf(f - .0625 - sweep)) if not cast else .0
			var width := scale * (.041 + .959 * swell) * (1.0 - .72 * eclipse)
			if layer == 0:
				v.ribbon(previous, next, width * .93, SKY.lerp(PEARL, .63 * pulse), .82 * alpha * (1.0 - eclipse), 1, phase)
			else:
				v.ribbon(previous, next, width * (.52 + .19 * pulse), PEARL, alpha, 0, phase)
			previous = next
	var stone := _bow(below, above, rim * .774, sweep)
	if cast and not e.studio:
		stone = _bow(e.hand, below, UP * .49, build)
	# 以月面法线作参考，石芯从尖端入弯、穿过月腹，再沿另一端切出。
	var tangent := (above - below + rim * (3.096 * (1.0 - 2.0 * sweep))).normalized()
	var normal := (above - below).cross(rim).normalized()
	var spin := _frame(tangent, normal, Vector3.ONE * (.451 * scale))
	var silver := alpha * (1.0 - smoothstep(.46, .67, t))
	v.prop("stone", stone, spin.rotated(normal, 4.76 * build + 9.24 * sweep), PEARL, silver)
	v.glow(stone, scale * (.69 + .27 * sin(PI * sweep)), SKY, .84 * silver, 1.14)
	if not cast:
		var veil := _bow(below, above, rim * .91, lerpf(.13, .88, eclipse))
		v.puff(veil, scale * (1.12 + 1.28 * eclipse), PEARL, .63 * sin(PI * eclipse), 4, phase)
		_moon_fog(v, e, t)

func _finger_shot(v, e, u: float) -> void:
	if e.phase == "cast":
		var p: Vector3 = e.hand + e.dir * .18 + UP * .11
		v.item("stone", p, e.dir, .38, IRON, 1.0, -u * 2.5)
		v.glow(p + UP * .15, .22, PEARL, u, 1.35)
		v.line(e.left, p, .041, DUST, .75 * u)
	elif e.phase == "release":
		var hit: Vector3 = e.target + UP * 1.31
		var b: Vector3 = v.ground(hit + e.side * 1.7 + e.dir * .8, .16)
		var travel := clampf(u * 1.31, .0, 1.0)
		var stone := _bow(hit, b, UP * .24, travel)
		v.line(e.hand.lerp(hit, _out(u * 1.41)), hit, .086, PEARL, _fade(u * 2.19), 1.28)
		v.item("stone", stone, e.dir, .38, IRON, _fade(u, .72), -2.5 + travel * 11.0)
		v.ribbon(hit.lerp(stone, u), stone, .24, PEARL, .79 * _fade(u), 1, u)
		v.puff(hit + e.dir * .27, .83 + .89 * u, DUST, .67 * _fade(u, .24), 1, u)
		v.glow(hit, .51, BONE, _fade(u * 2.1), 1.32)
		_debris(v, e, hit, u, 2.48, 5, "scale", IRON, 1.26, .38)
		v.burst(hit, e.dir, 1.22, BONE, u, 4, 0)

# 龚旺。蜂群以虫腹和一对振翅构成，符术则用束带、纸符和有垂度的魂索。
func _bee(v, p: Vector3, d: Vector3, size: float, alpha: float, phase: float) -> void:
	var side := d.cross(UP).normalized()
	v.prop("stone", p, _frame(d, UP, Vector3(.64, .71, 1.1) * size), COAL, alpha)
	v.glow(p - d * size * .32, size * .61, GOLD, alpha, 1.32)
	for s: float in [-1.0, 1.0]:
		var wing := (side * s + UP * (.38 + 1.16 * sin(phase)) - d * .37).normalized()
		v.item("leaf", p + wing * size * .58, wing, size * 1.03, PEARL, .8 * alpha, .43 * s)

func _bees(v, e, u: float) -> void:
	if e.phase == "cast":
		for i in 3:
			var az := i * TAU / 3.0 + u * 4.6
			var p: Vector3 = e.hand + (e.side * sin(az) + UP * cos(az)) * (.85 - .49 * u)
			_bee(v, p, e.dir, .25, .54 + u * .46, 17.0 * u + i)
		v.ribbon(e.hand, e.hand + e.dir * (1.0 + 2.0 * u), .29, INK, .55 * u, 4, u)
	elif e.phase == "release":
		for i in 7:
			var t := clampf((u - i * .032) * 1.26, .0, 1.0)
			var az := 2.41 * i + t * 9.3
			var spread := minf(1.0, t * 8.2)
			var run := _out(t * (1.79 - .12 * i)) * (1.0 - .044 * i)
			var path: Vector3 = e.origin.lerp(e.end, run)
			var p: Vector3 = path + e.side * sin(az) * e.width * .39 * spread + UP * (1.0 + .51 * cos(az))
			var d: Vector3 = (e.dir + e.side * .41 * cos(az) - UP * .29 * sin(az)).normalized()
			_bee(v, p, d, .42 + .083 * cos(i * 3.9), _fade(t, .45), i + t * 47.0)
			var tail: Vector3 = p - d * minf(1.88, run * e.len) * _fade(t, .34)
			v.ribbon(tail, p, .38, SOUL if i % 2 else GOLD, .69 * _fade(t, .3), 4, t)
			v.puff(tail.lerp(p, .76), .47, INK, .46 * _fade(t), 1, t)

func _studio_silence(v, e, u: float) -> void:
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	var t := .0 if cast else u
	var wind := smoothstep(.04, .93, u) if cast else 1.0
	var tighten := _out(t * 5.1)
	var snap := smoothstep(.034, .27, t)
	var alpha := .48 + .52 * wind if cast else _fade(t, .58)
	var across: Vector3 = (e.dir * .8 + e.side * .6).normalized()
	var back := across.cross(UP)
	var center: Vector3 = e.origin + across * 1.37 + back * .11 + UP * 1.107
	var feed := minf(1.0, .13 + 1.54 * wind)
	var sweep := smoothstep(.57, 1.0, wind)
	for s: float in [-1.0, 1.0]:
		var hand: Vector3 = e.hand if s > .0 else e.left
		var dye := Color("ba4331") if s > .0 else Color("822036")
		var clasp := center - across * .373 + UP * s * (.28 - .129 * tighten) + back * s * .096
		# 执枪手从杆下送出细绫，另一股从臂后绕至腰侧。绫身离开掌缘才展开。
		var bend := back * .08 + UP * .041 if s > .0 else back * .86 - across * .43 - UP * .39
		bend *= 1.0 - .27 * tighten
		var previous := hand
		for j in 6:
			var f := feed * (j + 1.0) / 6.0
			var next := _bow(hand, clasp, bend, f)
			var width := .017 + .079 * smoothstep(.16, .65, f)
			v.ribbon(previous, next, width, dye, alpha * (.41 + .59 * smoothstep(.11, .54, f)), 6, .5 * (wind + t))
			previous = next
		if sweep > .0:
			v.prop("link", clasp, _frame(UP, back, Vector3(.161, .15, .169)), GOLD, alpha * _out(sweep * 6.0))
			# 交会处保留前后层次，绫尾抽紧时掠过短声弧，松开后下垂。
			var waist := center + back * s * .044 + UP * s * (.12 * (1.0 - tighten))
			var tail := center + across * (.44 + .23 * snap) - UP * s * (.13 + .16 * snap) - UP * .29 * t * t
			var curl := UP * s * (.13 * sin(8.4 * t + s) - .055) + back * s * .11
			previous = clasp
			for j in 8:
				var f := (j + 1.0) / 8.0 * sweep
				var next := _bow(clasp, waist, UP * s * .051, f * 2.0) if f < .5 else _bow(waist, tail, curl, f * 2.0 - 1.0)
				var width := (.098 + .032 * sin(PI * f)) * (1.0 - .87 * smoothstep(.66, 1.0, f))
				v.ribbon(previous, next, width, dye, alpha, 6, .5 * (wind + t))
				previous = next
		var split := smoothstep(.07, .32, t)
		var crest := center + across * s * (.33 - .23 * tighten)
		for h: float in [-1.0, 1.0]:
			var torn := crest + UP * h * .241 * split
			var edge := crest - across * s * .14 + UP * h * .398
			_strand(v, torn, edge, across * s * .052, Vector2(.0, 1.0), .085 - .027 * split,
				Color("97c4cf"), .92 * wind * _fade(t, .42), 4, t, 3)
			if split > .0:
				v.puff(torn, .127 + .091 * split, SOUL, .62 * split * _fade(t, .39), 4, t)

func _silence(v, e, u: float) -> void:
	if e.studio:
		_studio_silence(v, e, u)
		return
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	var t := .0 if cast else u
	var wind := smoothstep(.04, .93, u) if cast else 1.0
	var tighten := _out(t * 5.1)
	var snap := smoothstep(.034, .27, t)
	var alpha := .48 + .52 * wind if cast else _fade(t, .58)
	var throat: Vector3 = e.target + UP * (1.43 + .32 * (1.0 - wind))
	var radius := 1.295 + .64 * (1.0 - wind) - .76 * tighten
	var echo: float = e.r * (.19 + .51 * (1.0 - _out(t * 1.28))) * (.71 + .29 * wind)
	var length := .69 + .37 * wind + 1.19 * snap - .83 * smoothstep(.53, .98, t)
	var contact := radius + length - echo
	var split := smoothstep(-.08, .52, contact) * snap
	var taut := 1.0 - smoothstep(.0, .72, absf(contact))
	for s: float in [-1.0, 1.0]:
		var d: Vector3 = e.dir * s
		var across: Vector3 = e.side * s
		var knot := throat + d * radius + UP * s * .057
		if cast:
			var grip: Vector3 = e.hand if s > .0 else e.left
			var tip: Vector3 = grip + d * .37 + across * (.82 - .48 * wind) - UP * (.53 - .34 * wind)
			_strand(v, grip, tip, -e.dir * .31 + UP * (.27 * sin(PI * u)), Vector2(.0, 1.0),
				.16, LACQUER, .87 * (1.0 - wind), 6, u, 3)
		# 两端各绕半圈，绫身贴喉，铜扣和两道绫尾始终接在绫身的同一对端点。
		var previous := knot
		for j in 7:
			var f := (j + 1.0) / 7.0 * wind
			var angle := PI * f
			var turn := d * cos(angle) + across * sin(angle)
			var rise := .057 * s * cos(angle) + sin(angle) * (.13 + .27 * (1.0 - tighten)) * s
			var next := throat + turn * radius + UP * rise
			v.ribbon(previous, next, .47 - .094 * tighten, Color("822036"), alpha, 6, .5 * (wind + t))
			previous = next
		v.prop("link", knot, _frame(UP, d, Vector3(.51, .42, .52)), GOLD, alpha)
		var tug := .0 if cast else _out(t * 3.91)
		previous = knot
		for j in 6:
			var f := (j + 1.0) / 6.0
			var wave := 5.27 * f - 8.41 * t + .47 * s
			var fold := sin(PI * f) * (.57 - .31 * snap) + .21 * f * sin(wave)
			var lift := f * (.19 * s + .31 * cos(wave) - .29 * (1.0 - tug) - .73 * t * t)
			var next := knot + d * length * f + (across * fold + UP * lift) * (1.0 - .91 * taut * f)
			var width := (.415 + .059 * cos(wave)) * (1.0 - .77 * smoothstep(.53, 1.06, f))
			v.ribbon(previous, next, width, Color("ba4331"), alpha, 6, t)
			previous = next
		# 声弧向内回缩，绫梢抽过时从中间断开，断口向两侧退去。
		var crest := throat + d * echo
		var span := echo * .61
		for h: float in [-1.0, 1.0]:
			var torn := crest + across * h * span * .68 * split - UP * .32 * split
			var edge := crest + (across * h * span - d * echo * .216) + UP * .13
			_strand(v, torn, edge, d * (.088 * echo) + UP * .17, Vector2(.0, 1.0),
				.34 - .145 * split, Color("97c4cf"), .88 * wind * _fade(t, .42), 4, t, 3)
			if split > .0:
				v.puff(torn, .39 + .34 * split, SOUL, .58 * split * _fade(t, .39), 4, t)

func _studio_siphon(v, e, u: float) -> void:
	# 钩尾的环扣和索端共用落点。最后一段只留一缕细丝接掌，给长枪握把留空。
	var anchor: Vector3 = e.target + UP * .87
	var aim: Vector3 = (e.dir + e.side * .19 - UP * .15).normalized()
	if e.phase == "cast":
		var pitch := smoothstep(.52, 1.0, u)
		var ring := _bow(e.hand, anchor, UP * .12, pitch)
		v.item("hook", ring + aim * .321, aim, .66, SOUL, .91, PI * (.71 + u))
		v.ribbon(e.hand, ring, .046, SOUL, .74 * pitch, 4, u)
		for i in 4:
			var p: Vector3 = anchor + v.axis(i * PI * .5 + 1.2 * u) * (.17 + .19 * (1.0 - u))
			v.ribbon(p, p + UP * (.091 + .26 * u), .073, SOUL, .64 * u, 4, u)
	elif e.phase == "release":
		var sag: Vector3 = -UP * .21 * _fade(u, .07) + e.side * .096 * sin(6.2 * u)
		var alpha := _fade(u, .59)
		var retract := smoothstep(.59, .97, u)
		var ring := _bow(anchor, e.hand, sag, retract)
		v.item("hook", ring + aim * .321, aim, .66, SOUL, alpha, 1.71 * PI + .9 * u)
		_strand(v, anchor, e.hand, sag, Vector2(retract, 1.0), .137, INK, alpha, 4, u, 7)
		_strand(v, anchor, e.hand, sag + UP * .035, Vector2(retract, 1.0), .057, SOUL, alpha * .92, 6, u, 7)
		for i in 4:
			var t := clampf((u - i * .094) * 1.41, .0, 1.0)
			var travel := maxf(retract, t * (.73 + .27 * t))
			var p := _bow(anchor, e.hand, sag, travel)
			var q := _bow(anchor, e.hand, sag, maxf(retract, travel - .14))
			v.ribbon(q, p, .072, SOUL, alpha * .94, 6, t)
			v.glow(p, .138, SOUL.lerp(EMBER, travel), alpha * _fade(travel, .84), 1.21)
		v.puff(anchor, .59 + .37 * u, INK, .64 * _fade(u, .13), 4, u)
		v.glow(e.hand, .132, EMBER, sin(u * PI) * .76, 1.22)

func _siphon(v, e, u: float) -> void:
	if e.studio:
		_studio_siphon(v, e, u)
		return
	var from: Vector3 = e.target + UP * 1.12
	if e.phase == "cast":
		v.item("hook", e.hand + e.dir * .46, e.dir, 1.2, SOUL, .91, PI * (.71 + u))
		for i in 4:
			var p: Vector3 = from + v.axis(i * PI * .5 + 1.2 * u) * (.43 + e.r * .45 * (1.0 - u))
			v.ribbon(p, p + UP * (.17 + .57 * u), .18, SOUL, .64 * u, 4, u)
	elif e.phase == "release":
		var sag: Vector3 = -UP * minf(.68, from.distance_to(e.hand) * .11) * _fade(u, .07) + e.side * .23 * sin(6.2 * u)
		var a := _fade(u, .59)
		var retract := smoothstep(.59, .97, u)
		var head: Vector3 = _bow(from, e.hand, sag, retract)
		v.item("hook", head, e.dir, 1.19, SOUL, a, 1.71 * PI + .9 * u)
		_strand(v, from, e.hand, sag, Vector2(retract, 1.0), .46, INK, a, 4, u, 7)
		_strand(v, from, e.hand, sag + UP * .09, Vector2(retract, 1.0), .17, SOUL, a * .92, 6, u, 7)
		for i in 4:
			var t := clampf((u - i * .094) * 1.41, .0, 1.0)
			var travel := maxf(retract, t * (.73 + .27 * t))
			var p: Vector3 = _bow(from, e.hand, sag, travel)
			var q: Vector3 = _bow(from, e.hand, sag, maxf(retract, travel - .14))
			v.ribbon(q, p, .22, SOUL, a * .94, 6, t)
			v.glow(p, .39, SOUL.lerp(EMBER, travel), a, 1.29)
		v.puff(from, 1.19 + u, INK, .64 * _fade(u, .13), 4, u)
		v.glow(e.hand, .71, EMBER, sin(u * PI) * .85, 1.45)

func _studio_unseal(v, e, u: float) -> void:
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	var active := u if cast else 1.0
	var center: Vector3 = e.origin + UP * .89
	if cast:
		v.glow(e.left, .145 + u * .097, SOUL, .83, 1.32)
	else:
		v.puff(center + UP * u * .16, .49 + .37 * u, INK, .59 * _fade(u, .16), 4, u)
	for i in 5:
		var d: Vector3 = v.axis(i * TAU / 5.0 + .6 - 1.43 * (1.0 - active))
		var a := center + d * (.34 + .34 * active) + UP * (.24 + .16 * sin(i * 2.5 + active * PI))
		if cast:
			v.item("paper", a, UP + d * (.71 - .64 * u), .39, SOUL, .91, i * 1.26)
			v.ribbon(center, a, .081, INK, .68 * u, 4, u)
		elif i < e.points.size():
			var t := clampf((u - i * .041) * 1.21, .0, 1.0)
			var cross := d.cross(UP)
			var b: Vector3 = e.points[i] + UP * (.26 + .067 * sin(t * 6.41 + i))
			var push := _out(t * 1.66)
			var bend := cross * .27 + UP * .16
			var p := _bow(a, b, bend, push)
			var alpha := _fade(t, .57)
			# 破符向兽体脚下收拢，靠地的两束紫火勾住烟边，不遮住妖灵本身。
			v.item("paper", p + UP * .14 * push, UP * cos(7.2 * t) + d * sin(7.2 * t), .39,
				SOUL, _fade(t, .14), i * 1.26 + t * 4.7)
			_strand(v, a, b, bend, Vector2(maxf(.0, push - .44), push), .19, INK, .65 * alpha, 4, t, 3)
			v.puff(p - UP * .085, .37 + .11 * t, INK, .48 * alpha, 1, t)
			v.puff(p, .43 + .093 * sin(12.0 * t), INK, .59 * alpha, 4, t)
			for s: float in [-1.0, 1.0]:
				var foot := p + cross * s * .12 + d * .084 - UP * .14 * push
				v.line(foot, foot + cross * s * .076 + UP * .057, .036, SOUL, alpha, 1.41)

func _unseal(v, e, u: float) -> void:
	if e.studio:
		_studio_unseal(v, e, u)
		return
	if e.phase == "cast":
		for i in 5:
			var d: Vector3 = v.axis(i * TAU / 5.0 + .6 - 1.43 * (1.0 - u))
			var p: Vector3 = e.pos + d * (.45 + .49 * u) + UP * (1.59 + .27 * sin(i * 2.5 + u * PI))
			v.item("paper", p, UP + d * (.71 - .64 * u), .84, SOUL, .91, i * 1.26)
			v.ribbon(e.pos + UP * .95, p, .18, INK, .68 * u, 4, u)
		v.glow(e.left, .35 + u * .28, SOUL, .83, 1.32)
	elif e.phase == "release":
		v.puff(e.origin + UP * (1.18 + u), 1.21 + 1.57 * u, INK, .67 * _fade(u, .16), 4, u)
		for i in mini(5, e.points.size()):
			var t := clampf((u - i * .041) * 1.21, .0, 1.0)
			var d: Vector3 = v.axis(i * TAU / 5.0 + .6)
			var cross := d.cross(UP)
			var a: Vector3 = e.origin + d * .94 + UP * 1.59
			var b: Vector3 = e.points[i] + UP * (Impact.height(e, i) + .43 * sin(t * 6.41 + i))
			var push := _out(t * 1.66)
			var bend := cross * 1.06 + UP * .43
			var p := _bow(a, b, bend, push)
			var alpha := _fade(t, .57)
			v.item("paper", p + UP * .43, UP * cos(7.2 * t) + d * sin(7.2 * t), .85, SOUL, _fade(t, .14), i * 1.26 + t * 4.7)
			_strand(v, a, b, bend, Vector2(maxf(.0, push - .44), push), .64, INK, .73 * alpha, 4, t, 3)
			v.puff(p - UP * .11, 1.14 + .37 * t, INK, .73 * alpha, 1, t)
			v.puff(p, 1.23 + .31 * sin(12.0 * t), INK, .74 * alpha, 4, t)
			var facing := Impact.radial(e.points[i], e.origin, d)
			for s: float in [-1.0, 1.0]:
				var eye := p + facing.cross(UP) * s * .21 + facing * .32
				v.line(eye, eye + facing.cross(UP) * s * .19 + UP * .1, .092, SOUL, alpha, 1.51)

# 丁得孙。火星刚脱离刃口时沉，随后带着余热被上升气流托起。
func _sparks(v, p: Vector3, axis: Vector3, side: Vector3, t: float, length: float, count: int) -> void:
	for j in count:
		var q := clampf(t * (1.02 + .21 * cos(j * 9.1)), .0, 1.0)
		var wind := axis * (.72 + .25 * sin(j * 5.3)) + side * (.66 * cos(j * 2.46))
		var d := wind * length
		var lift := .73 + .61 * sin(3.81 * j)
		var tail := maxf(.0, q - .07)
		var here := p + d * _out(q) + UP * (lift * q * (2.13 - 1.84 * q) + .35 * q * q)
		var last := p + d * _out(tail) + UP * (lift * tail * (2.13 - 1.84 * tail) + .35 * tail * tail)
		var alpha := _fade(q, .39) * _fade(t, .54)
		v.line(last, here, .054, EMBER, alpha, 1.45)
		v.glow(here, .119, BONE.lerp(EMBER, q), alpha, 1.25)

func _flame_roar(v, e, u: float) -> void:
	if e.phase == "cast":
		var throat: Vector3 = e.pos + UP * 1.41 + e.dir * .24
		for s: float in [-1.0, 1.0]:
			var intake: Vector3 = throat + e.dir * (.9 - .53 * u) + e.side * s * .76 - UP * .34
			_strand(v, intake, throat, e.side * s * .25, Vector2(.0, 1.0), .21, EMBER, .43 + .34 * u, 3, u, 3)
		v.puff(throat, .46 + .58 * u, LACQUER, .82, 3, u)
		v.glow(throat, .63 * u, BONE, .94, 1.46)
	elif e.phase == "release":
		var mouth: Vector3 = e.origin + UP * 1.43 + e.dir * .29
		v.glow(mouth, .69, BONE, _fade(u * 3.0), 1.54)
		v.puff(mouth + e.dir * .36, 1.18, EMBER, .72 * _fade(u * 2.1), 3, u)
		# 喝声的压力沿波前传开。焰舌留在波前，中心的空气已经散尽。
		for j in 7:
			var az: float = j * TAU / 7.0 + e.seed + .09 * sin(j * 4.72)
			var d: Vector3 = v.axis(az)
			var travel := _out(u * (1.41 + .27 * sin(j * 4.66)))
			var reach: float = e.r * travel * (.93 + .07 * cos(j * 3.4))
			var p: Vector3 = v.ground(e.origin + d * reach, .19 + (1.0 - travel) * 1.24)
			var heat := _fade(u, .28 + .11 * cos(j * 2.6))
			var half := reach * (.32 + .064 * sin(j * 2.19))
			var edge := d.cross(UP) * half
			var start := p - edge - d * (.16 + half * .19)
			var end := p + edge - d * half * .13 + UP * .18
			_strand(v, start, end, d * half * .19 + UP * .12, Vector2(.0, 1.0), .61, EMBER, heat * .8, 3, u, 3)
			v.puff(p - d * .38, 1.04 + .81 * u, EARTH, .64 * heat, 1, u)
			var ember := p + d * u * 1.46 + UP * (.26 + sin(u * PI) * (1.03 + .45 * cos(j * 4.18)))
			v.ribbon(ember - (d + UP) * .24, ember, .135, GOLD, heat, 3, u)
			v.glow(ember, .14, BONE, heat, 1.29)

func _temper(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var d: Vector3 = e.dir + UP * (.66 - .56 * _out(u * 1.75))
	d = d.normalized()
	var root: Vector3 = e.hand
	if e.trigger == "on_hit":
		# 标尖钉入真实接触高度后，只让标尾围绕固定尖端衰振，不能把标尖再抬起来。
		var oscillation := exp(-11.4 * u)
		d = (e.dir + (UP * .19 * sin(49. * u) + e.side * .11 * sin(34. * u)) * oscillation).normalized()
		root = e.target + UP * e.aim_height - d * .53
	var tip := root + d * .58
	v.item("dart", root + d * .12, d, .96, EMBER, _fade(u), u * 5.9)
	v.ribbon(root - d * .79, tip, .34, EMBER, .81 * _fade(u, .29), 3, u)
	v.line(tip - d * .31, tip, .082, BONE, _fade(u, .24), 1.62)
	v.glow(tip, .31, EMBER, _fade(u, .33), 1.46)
	_sparks(v, root, -d, e.side, u, 1.12, 4)

func _studio_heartbeat(v, e, u: float) -> void:
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	var heart: Vector3 = e.pos + UP * 1.492 + e.dir * .18
	var across: Vector3 = (e.side + e.dir * .49).normalized()
	var cycle := .0 if cast else 2.0 * u + 1.1 * u * u
	var beat := .5 + .5 * cos(TAU * cycle)
	var alpha := u if cast else _fade(u, .68)
	v.glow(heart, .138 + .112 * (u * u if cast else beat), LACQUER if cast else EMBER, .79 * alpha, 1.24)
	for s: float in [-1.0, 1.0]:
		var hand: Vector3 = e.hand if s > .0 else e.left
		var outward := across * s
		var t := fposmod(cycle + (.0 if s > .0 else .5), 1.0)
		var angle := TAU * t
		var elbow: Vector3 = heart.lerp(hand, .57) + outward * .16 - e.dir * .08 - UP * .21
		v.ribbon(heart, elbow, .069, LACQUER, .76 * alpha, 6, t)
		v.ribbon(elbow, hand, .061, EMBER, .82 * alpha, 3, t)
		if not cast:
			var point := heart.lerp(elbow, t * 2.0) if t < .5 else elbow.lerp(hand, t * 2.0 - 1.0)
			v.glow(point, .094, GOLD, alpha, 1.27)
		# 只有尾环越过掌心，标刃始终随腕向肩外翻，避免在收势时横过胸口。
		var pitch := -.13 - .56 * (1.0 - u) if cast else -.13 + .59 * sin(angle)
		var d: Vector3 = (outward + e.dir * (.11 + .16 * cos(angle)) + UP * pitch).normalized()
		var blade := hand + d * .681
		v.item("dart", hand + d * .305, d, .752, LACQUER, alpha, s * PI * (.5 + cycle * 2.0))
		v.ribbon(hand + d * .123, blade, .093, EMBER, alpha * .82, 3, u)
		if cast:
			continue
		v.line(blade - d * .19, blade, .025, BONE, alpha, 1.21)
		for j in 3:
			var old := angle - minf(cycle * TAU, (j + 1.0) * .49)
			var prior: Vector3 = (outward + e.dir * (.11 + .16 * cos(old)) + UP * (-.13 + .59 * sin(old))).normalized()
			var previous := hand + prior * .681
			v.ribbon(blade, previous, .132 - j * .034, EMBER if j == 0 else LACQUER, alpha * (.93 - .17 * j), 3, u)
			blade = previous

func _heartbeat(v, e, u: float) -> void:
	if e.studio:
		_studio_heartbeat(v, e, u)
		return
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	var prep := smoothstep(.0, 1.0, u) if cast else 1.0
	var age := .0 if cast else u
	var alpha := prep if cast else _fade(u, .68)
	var beat := smoothstep(.0, .092, age) * (1.0 - smoothstep(.092, .31, age))
	var heart: Vector3 = e.pos + UP * 1.36 + e.dir * .238
	v.glow(heart, .247 + .395 * beat, LACQUER.lerp(EMBER, beat), alpha * (.47 + .49 * beat), 1.37)
	for s: float in [-1.0, 1.0]:
		if beat > .0:
			var vein: Vector3 = heart + e.side * s * (.127 + .114 * beat) + UP * .103
			v.line(heart - UP * .073, vein, .068, EMBER, beat * .91, 1.32)
		var hand: Vector3 = e.hand if s > .0 else e.left
		var outward: Vector3 = (e.side * .89 - e.dir * .456).normalized() * s
		var t := clampf((age - (.0 if s > .0 else .256)) / .594, .0, 1.0)
		var turn := smoothstep(.02, .84, t)
		var flare := smoothstep(.07, .35, t) * (1.0 - smoothstep(.61, .93, t))
		var settle := smoothstep(.79, 1.0, t)
		var pitch := lerpf(-.28, s * (-.654 + 1.287 * turn), prep) - .17 * s * settle
		var d := outward * cos(pitch) + UP * sin(pitch)
		# 柄心在局部 Z=-.24。绕腕挑落的同时翻过半面，给尾环和双翼留下冷铁轮廓。
		var roll := PI * s * (.43 + turn - .082 * settle)
		var frame := _frame(d, UP, Vector3.ONE) * Basis(Vector3.BACK, roll)
		var center := hand + d * .38
		var tip := center + d * .79
		v.prop("dart", center, Basis(frame.x * 1.93, frame.y * 1.79, d * 1.58), GOLD, alpha)
		var heat := alpha * (.38 + .62 * flare)
		var ridge := center + d * .127
		for edge: float in [-1.0, 1.0]:
			v.line(ridge + frame.y * .057 * edge, tip, .078 + .052 * flare, BONE, heat, 1.58)
			v.line(ridge + frame.x * .167 * edge, tip, .052 + .029 * flare, EMBER, heat, 1.39)
		if flare > .0:
			# 三股焰舌从刃腰到尖端取不同的回溯时间，短根贴刃、外缘扇开，收腕即熄。
			for lane: float in [-1.0, .0, 1.0]:
				var reach := .914 + lane * .207
				var delay := .35 - .081 * absf(lane) + .032 * lane
				var prior := s * (-.654 + 1.287 * smoothstep(.02, .84, t - delay))
				var swept := outward * cos(prior) + UP * sin(prior)
				var root := hand + d * reach
				var tail := hand + swept * (reach + .074 * flare) + UP * (.084 * flare)
				var width := (.68 - .235 * absf(lane)) * (.54 + .46 * flare)
				v.ribbon(root, tail, width, Color("ff8a16") if lane == .0 else EMBER, alpha * flare, 3, t)
		# 火星脱刃后保持甩出瞬间的切速，随后沿短抛物线落下。
		for i in 2:
			var launch := .312 + .119 * i
			var flight := (t - launch) / .462
			if flight <= .0 or flight >= 1.0:
				continue
			var angle := s * (-.654 + 1.287 * smoothstep(.02, .84, launch))
			var radial := outward * cos(angle) + UP * sin(angle)
			var tangent := (UP * cos(angle) - outward * sin(angle)) * s
			var velocity := tangent * (.93 - .22 * i) + radial * (.31 + .16 * i)
			var p := hand + radial * (1.151 - .106 * i) + velocity * flight - UP * .342 * flight * flight
			var trail := (velocity - UP * .684 * flight) * (.223 - .132 * flight)
			v.line(p - trail, p, .059 - .009 * i, BONE if i == 0 else GOLD, alpha * sin(PI * flight), 1.49)

# 冲锋前摇包含在 release 内。足迹的长度由实际位移裁切，碰墙时不会越墙。
func _stride(e) -> float:
	var delta: Vector3 = e.pos - e.origin
	return clampf(delta.dot(e.dir), .0, e.len)

func _studio_dive(v, e, u: float, cast: bool) -> void:
	var wind := float(e.fx.get("windup", .3))
	var age: float = .0 if cast else e.age
	var along := .0 if cast else _stride(e)
	var prep := u * .45 if cast else .45 + .55 * smoothstep(.0, wind, age)
	var swing := _out((age - wind) * 7.6)
	var alpha := .53 + .47 * u if cast else _fade(u, .67)
	for s: float in [-1.0, 1.0]:
		var hand: Vector3 = e.hand if s > .0 else e.left
		var outward: Vector3 = e.side * s
		# 镜头这一侧已有持刀手，火标从掌下向外挑。交叉火痕压到脚前，避开持刀侧的脸。
		var blade: Vector3 = (e.dir * (.24 + .36 * swing) + outward * (.31 + .38 * swing) - UP * (.69 - .29 * swing)).normalized()
		var tip := hand + blade * .63
		v.item("dart", hand + blade * .276, blade, .708, GOLD, alpha, s * .58)
		v.ribbon(hand + blade * .12, tip, .071 + .041 * prep, EMBER, alpha, 3, prep)
		v.glow(tip, .091 + .045 * prep, BONE, alpha, 1.29)
		if age <= wind:
			var mark: Vector3 = e.pos + outward * .26 + UP * .067
			var bank: Vector3 = mark - e.dir * .55
			var scorch: Vector3 = mark + e.dir * (.28 + prep * .52) - outward * .49
			_strand(v, bank, scorch, outward * .13, Vector2(.0, 1.0), .164, LACQUER, alpha * .73, 4, prep, 4)
			_strand(v, bank + UP * .14, tip, outward * .22 - UP * .07, Vector2(.0, 1.0), .14, EMBER, prep * .82, 3, prep, 4)
			v.puff(mark, .31 + .21 * prep, DUST, prep * .59, 1, prep)
			v.puff(bank + UP * .14, .39, EMBER, .73 * prep, 3, prep)
		elif along > .02:
			var heel: Vector3 = e.pos - e.dir * minf(1.21, along) + outward * .46 + UP * .089
			var crest := heel + outward * .14 + UP * (.19 + .16 * swing)
			var curl := outward * (.21 + .093 * sin(12.0 * u + s)) - UP * .13
			_strand(v, crest, tip, curl, Vector2(.0, 1.0), .179, EMBER, .88 * alpha, 3, u, 5)
			_strand(v, crest - UP * .074, tip, curl, Vector2(.0, 1.0), .042, GOLD, .81 * alpha, 4, u, 4)
			v.ribbon(heel, e.pos + outward * .43 + UP * .067, .23, COAL, .7 * alpha, 4, u)
			v.puff(heel + UP * u * .18, .49, LACQUER, .59 * alpha, 1, u)
			v.puff(crest, .38, EMBER, .61 * alpha, 3, u)
	if age > wind:
		var trail: Vector3 = e.pos - e.dir * minf(along, .74) + UP * .071
		var t := clampf((age - wind) * 1.61, .0, 1.0)
		for j in 6:
			var q := clampf(t * (1.02 + .21 * cos(j * 9.1)), .0, 1.0)
			var end: Vector3 = trail - e.dir * (.56 + .17 * sin(j * 5.3)) + e.side * (.48 * cos(j * 2.46))
			var lift := UP * (.32 + .18 * sin(3.81 * j))
			var here := _bow(trail, end, lift, q)
			v.line(_bow(trail, end, lift, maxf(.0, q - .07)), here, .023, EMBER, alpha, 1.23)
			v.glow(here, .061, BONE.lerp(EMBER, q), alpha * _fade(q, .39), 1.17)

func _dive(v, e, u: float) -> void:
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	if e.studio:
		_studio_dive(v, e, u, cast)
		return
	var wind := float(e.fx.get("windup", .3))
	var age: float = .0 if cast else e.age
	var along := _stride(e) if not cast else .0
	var prep := u * .45 if cast else .45 + .55 * smoothstep(.0, wind, age)
	var swing := _out((age - wind) * 7.6)
	var stopped := smoothstep(.0, .24, maxf(.0,age - float(e.span)))
	var alpha := .53 + .47 * u if cast else _fade(u, .67)
	var chest: Vector3 = e.pos + UP * (1.31 - .27 * prep) + e.dir * .35
	for s: float in [-1.0, 1.0]:
		var hand: Vector3 = e.hand if s < 0 else e.left
		var root: Vector3 = hand.lerp(chest + e.side * s * .52, prep * (1.0 - swing))
		var blade: Vector3 = (e.dir * (.28 + .73 * swing) - e.side * s * (.91 - swing * 1.29) + UP * (.61 - .49 * swing)).normalized()
		var tip := root + blade * 1.18
		v.item("dart", root + blade * .48, blade, 1.41, GOLD, alpha, s * .58)
		v.ribbon(root, tip, .19 + .16 * prep, EMBER, alpha, 3, prep)
		v.glow(tip, .23 + .14 * prep, BONE, alpha, 1.47)
		if age <= wind:
			var mark:Vector3 = v.ground(e.origin + e.side * s * e.width * .28, .08)
			var bank:Vector3 = v.ground(mark - e.dir * 1.34, .09)
			var scorch:Vector3 = v.ground(mark + e.dir * (.63 + prep * 1.65) - e.side * s * .45, .11)
			_strand(v, bank, scorch, e.side * s * .33, Vector2(.0, 1.0), .39, LACQUER, alpha * .73, 4, prep, 4)
			_strand(v, bank + UP * .39, root, e.side * s * .36, Vector2(.0, 1.0), .32, EMBER, prep * .85, 3, prep, 4)
			v.puff(mark, .64 + .79 * prep, DUST, prep * .67, 1, prep)
			v.puff(bank + UP * .32, .79, EMBER, .73 * prep, 3, prep)
		elif along > .02:
			var heel: Vector3 = v.ground(e.pos - e.dir * minf(4.23, along) + e.side * s * .85, .17)
			var crest:Vector3 = tip - e.dir * minf(3.51, along) * (1. - stopped) + e.side * s * .51 + UP * (.43 * stopped)
			v.ribbon(crest, tip, .57, EMBER, .94 * alpha, 3, u)
			v.line(crest - UP * .21, tip, .077, GOLD, .86 * alpha, 1.44)
			v.ribbon(heel, e.pos + e.side * s * .51 + UP * .13, .49, COAL, .7 * alpha, 4, u)
			v.puff(heel + UP * u * .51, 1.19, LACQUER, .63 * alpha, 1, u)
			v.puff(chest + e.side * s * .59, .92, EMBER, .61 * alpha, 3, u)
	if age > wind:
		_sparks(v, e.origin + UP * .31, -e.dir, e.side, clampf((age - wind) * 1.61, .0, 1.0), 2.12, 6)

# 凌振。车轮按横轴立放，耳轴固定在炮架上，炮管只沿自身轴向后坐。
func _carriage(v, base: Vector3, d: Vector3, side: Vector3, pitch: float, size: float,
		open: float, recoil: float, opacity: float) -> Vector3:
	var aim := d * cos(pitch) + UP * sin(pitch)
	var axle := base + UP * (.61 * size)
	var hinge := axle + UP * ((.21 + maxf(.0, pitch - .13) * .62) * size)
	# 模型耳轴中心位于本地 -.033，炮身长 2.72 时平移 .09 使其落在车架承口。
	var chamber := hinge + aim * size * (.09 - recoil * .31) + UP * size * (.73 * open)
	var muzzle := chamber + aim * size * 1.36
	var wheel := _frame(UP, side, Vector3(1.24, 1.61, 1.24) * size)
	v.prop("club", axle, _frame(side, UP, Vector3(5.1, 5.1, 1.73) * size), IRON, opacity)
	for s: float in [-1.0, 1.0]:
		var hub := axle + side * s * (.68 + open * 1.03) * size
		v.prop("gear", hub, wheel.rotated(side, open * 2.33 * s), GOLD, opacity)
		v.prop("coin", hub + side * s * size * .13, _frame(UP, side * s, Vector3(.41, .97, .41) * size), IRON, opacity)
		var foot := base - d * (1.53 * size) + side * (.51 + open * .52) * s * size + UP * (.13 + .64 * open) * size
		var rest := hinge + side * s * size * .39
		var socket := axle + side * s * size * .39
		v.prop("club", socket.lerp(rest, .5), _frame(UP, d, Vector3(5.3 * size, 5.3 * size, socket.distance_to(rest) + .17 * size)), IRON, opacity)
		v.prop("club", rest - aim * .12 * size, _frame(aim, UP, Vector3(4.8, 4.8, .87) * size), EARTH, opacity)
		v.prop("club", foot.lerp(rest, .5), _frame(rest - foot, UP, Vector3(5.1 * size, 5.1 * size, rest.distance_to(foot))), EARTH, opacity)
		v.item("chunk", foot, d, .45 * size, IRON, opacity, .17 * s)
	v.item("cannon", chamber, aim, 2.72 * size, IRON, opacity)
	return muzzle

func _vent(muzzle: Vector3, d: Vector3, side: Vector3, size: float) -> Vector3:
	# 火门相对炮口沿本地 -Z 后退 .752，抬高 .135。
	return muzzle + (side.cross(d) * .135 - d * .752) * 2.72 * size

func _kick(t: float) -> float:
	# 膛压先顶住后坐限位，复位时回越耳轴约 4%，炮身、膛烟与炮口都读同一曲线。
	var restore := clampf((t - .16) / .72, .0, 1.)
	return _out(t * 6.4) * (1.0 - smoothstep(.16, .71, t)) - .046 * sin(PI * smoothstep(.61,.99,restore))

func _muzzle_flash(v, p: Vector3, d: Vector3, side: Vector3, t: float, size: float) -> void:
	var vent := _vent(p, d, side, size)
	var fuse := _fade(t * 3.63)
	if fuse > .005:
		v.glow(vent, .31, GOLD, fuse, 1.64)
		v.line(vent, vent + UP * .31 - d * .16, .068, BONE, fuse, 1.44)
	v.puff(vent + UP * .64 * t, .29 + .47 * t, IRON, .58 * _fade(t, .29), 1, t)
	var pressure := _fade(t * 2.31, .14)
	var push := _out(t * 4.71)
	var length := (.31 + .62 * push) * size
	# 炮膛仍在后坐时，喷出的烟团已有向前的速度。内焰先白后黄，外焰向两侧剥开。
	if pressure > .005:
		v.glow(p, .53 * size, BONE, pressure, 1.55)
		v.ribbon(p, p + d * length, (.39 + .19 * push) * size, BONE.lerp(GOLD, push), pressure, 3, t)
	var carried := p + d * size * (.31 * _kick(t) + .84 * _out(t * 2.41) + t * .36)
	for s: float in [-1.0, 1.0]:
		if pressure > .005:
			var edge := p + (d + side * s * (.29 + .41 * push)) * length * (.73 + .09 * s)
			v.ribbon(p, edge, .38 * size, EMBER, pressure, 3, t)
		var billow := carried + UP * t * (.84 + .24 * s) + side * s * (.13 + .68 * _out(t))
		v.puff(billow, (.76 + t * 1.37) * size, DUST.lerp(IRON, push), .69 * _fade(t, .46), 1, t)

# 炮击事件抵达时已经结算。从后坐前的炮口反推上一瞬的余迹，首帧直达真落点。
# 若 y(t) = lerp(y0, y1, t) + 4h·t·(1-t)，则初始斜率为 (y1-y0+4h)/水平射程。
func _shell_wake(v, launch: Vector3, hit: Vector3, aim: Vector3, u: float, width: float) -> void:
	var direction := Vector3(aim.x, .0, aim.z)
	var reach := (hit - launch).dot(direction.normalized())
	var heat := _fade(u * 2.35, .08)
	if reach <= .17 or heat < .01:
		return
	var lift := UP * maxf(.0, (launch.y - hit.y + reach * aim.y / direction.length()) * .25)
	var start := smoothstep(.04, .56, u)
	var prev := _bow(launch, hit, lift, start)
	# 伤害在开火事件内结算。铁弹已到尽头，只短暂保留铁芯和从弹道剥落的热烟。
	var tangent := (hit - launch - lift * 4.).normalized()
	if u < .28:
		var contact := u / .28
		v.item("stone", hit + tangent * (.14 * _out(contact * 1.6)), tangent, width * 2.31, COAL, _fade(contact), 5.7 * contact)
	var trail := _bow(launch, hit, lift, .81) + UP * (.67 * u)
	v.puff(trail, .48 + .74 * u, IRON, .57 * heat, 1, u)
	var pieces := clampi(ceili(6.0 + lift.y * 3.4), 7, 13)
	for j in pieces:
		var t := lerpf(start, 1.0, float(j + 1) / float(pieces))
		var p := _bow(launch, hit, lift, t)
		var tint := EMBER.lerp(GOLD, t * t)
		v.ribbon(prev, p, width * (.84 + .21 * t), tint, heat * (.46 + .36 * t), 3, u)
		prev = p

func _hot_shards(v, e, at: Vector3, u: float, size: float, count: int) -> void:
	_scatter_shards(v, at, u, size, count, e.seed, e.dir)

func _scatter_shards(v, at: Vector3, u: float, size: float, count: int, seed: float, drift: Vector3) -> void:
	var alpha := _fade(u, .59)
	for j in count:
		var d: Vector3 = v.axis(j * 2.4 + seed * TAU)
		var stride := (d + drift * .29) * (2.31 + .71 * sin(j * 4.73)) * size
		var rise := size * (.93 + .41 * cos(j * 5.02))
		var scale := size * (.18 + .076 * cos(j * 2.9))
		var t := u / (.622 + .084 * cos(j * 3.73))
		var p := _skip(v, at, stride, rise, .16 * scale, t)
		var spin := (j - 8.13) * maxf(.0, 1.0 - t)
		var chunk := _frame(d, UP, Vector3.ONE * scale)
		chunk = chunk.rotated(d, spin * 1.52).rotated(d.cross(UP), spin + _rebound(t) * 2.1)
		v.prop("chunk", p, chunk, EMBER.lerp(IRON, smoothstep(.13, .97, t)), alpha)
		# 同一条热尾从飞行切线折向着地点。弹屑着地后仅擦出一寸火星。
		if t < 1.0:
			var velocity := stride * .86 + UP * (4.0 * rise * (1.0 - 2.0 * t))
			v.ribbon(p - velocity * minf(t, .117), p, .17 * size, GOLD.lerp(EMBER, t), _fade(t, .27), 3, t)
		elif t < 1.24:
			var rub := (t - 1.0) / .24
			var start := p - UP * rise * _rebound(t)
			v.ribbon(start, start + (stride * .094 + UP * .077 * size) * _out(rub), .117 * size, GOLD, _fade(rub), 3, rub)

# 演武台的轮炮单独靠身侧架设，对准台沿的近落点，炮口与火门都沿原炮膛后坐。
func _studio_salvo(v, e, u: float) -> void:
	var base: Vector3 = v.ground(e.origin + e.dir * .21 - e.side * .99, .012)
	var d: Vector3 = e.target - base
	d.y = .0
	d = d.normalized()
	var side := d.cross(UP)
	var size := .45
	var pitch := .43
	if e.phase == "cast":
		var raise := smoothstep(.0, .82, u)
		var angle := lerpf(.11, pitch, raise)
		var axis := d * cos(angle) + UP * sin(angle)
		var rim := _carriage(v, base, d, side, angle, size, .27 * (1.0 - raise), .0, smoothstep(.0, .39, u))
		var touch := _vent(rim, axis, side, size)
		var match_tip := touch + (UP * .17 - d * .16) * (1.0 - u)
		v.ribbon(touch, match_tip, .019, EARTH, .83 * raise, 4, u)
		v.glow(match_tip, .071, GOLD, raise, 1.12)
		v.puff(match_tip + UP * u * .096, .14, IRON, .41 * raise, 1, u)
	elif e.phase == "release":
		var last := float(e.fx.get("_last_fire_age", -1.0))
		# 人物志只演示一轮，使用与 volley 相同的后半段时间。
		var t := clampf((e.age - last) / maxf(.001, e.duration - last), .0, 1.0) if last >= .0 else .0
		_carriage(v, base, d, side, pitch, size, .0, _kick(t), _fade(u, .917))
		if t > .0:
			for s: float in [-1.0, 1.0]:
				var heel := base + side * s * .31 - d * (.06 + .23 * t)
				v.puff(heel + UP * .09, .18 + .31 * t, DUST, .39 * _fade(t, .23), 1, t)
	elif e.phase == "volley":
		var aim := d * cos(pitch) + UP * sin(pitch)
		var launch := base + (UP * (.82 + (pitch - .13) * .62) + aim * 1.45) * size
		var muzzle := launch - aim * _kick(u) * .31 * size
		var vent := _vent(muzzle, aim, side, size)
		var pressure := _fade(2.71 * u, .08)
		v.glow(vent, .092, GOLD, _fade(u * 3.63), 1.21)
		v.puff(vent + UP * .27 * u, .072 + .16 * u, IRON, .43 * _fade(u, .23), 1, u)
		v.glow(muzzle, .17, BONE, pressure, 1.2)
		v.ribbon(muzzle, muzzle + aim * (.14 + .21 * _out(u * 4.)), .18, GOLD, pressure, 3, u)
		for s: float in [-1.0, 1.0]:
			var cloud := muzzle + (aim * .42 + side * s * .16 + UP * .37) * u
			v.puff(cloud, .17 + u * .48, IRON, .51 * _fade(u, .33), 1, u)
		var hit: Vector3 = e.target + UP * .047
		_shell_wake(v, launch, hit, aim, u, .052)
		v.glow(hit, .26, BONE, _fade(u * 2.43), 1.23)
		v.puff(hit + UP * u * .24, .29 + .47 * u, EMBER, .88 * _fade(u, .14), 3, u)
		v.puff(hit + UP * (.12 + .47 * u), .21 + .54 * u, COAL, .44 * _fade(u, .45), 1, u)
		_hot_shards(v, e, hit, u, .17, 5)

func _salvo(v, e, u: float) -> void:
	if e.phase == "volley" and e.remote:
		# 常规种子含炮位坐标。雾中的落弹只以可见落点旋转火舌，土石向四周散开。
		var hit: Vector3 = e.target + UP * .17
		var spin := fposmod(hit.x * .317 + hit.z * .719, 1.0)
		_salvo_impact(v, hit, e.r, u, spin, Vector3.ZERO)
		return
	if e.studio:
		_studio_salvo(v, e, u)
		return
	var base: Vector3 = v.ground(e.origin + e.dir * 1.48, .03)
	if e.phase == "cast":
		var pitch := .09 + .42 * smoothstep(.0, .82, u)
		var aim: Vector3 = e.dir * cos(pitch) + UP * sin(pitch)
		var mouth := _carriage(v, base, e.dir, e.side, pitch, .82, (1.0 - u) * .43, .0, .53 + .47 * u)
		var touch := _vent(mouth, aim, e.side, .82)
		var fire: Vector3 = touch + (UP * .47 - e.dir * .54) * (1.0 - u)
		v.line(touch, fire, .047, EARTH, .89, .63)
		v.glow(fire, .24, GOLD, .94, 1.56)
		v.puff(fire + UP * u * .28, .44, IRON, .48, 1, u)
	elif e.phase == "release":
		# 炮架在引导期间连续存在，逐发后坐、火门与落弹只读取真实炮击的时间基准。
		var last := float(e.fx.get("_last_fire_age", -1.0))
		var recoil := _kick((e.age - last) / .48) if last >= .0 else .0
		_carriage(v, base, e.dir, e.side, .51, .82, .0, recoil, _fade(u, .964))
		var t := clampf(e.age / .51, .0, 1.0)
		if t < 1.0:
			for s: float in [-1.0, 1.0]:
				var p: Vector3 = base + e.side * s * .65
				v.puff(p - e.dir * t * .75, .56 + 1.24 * t, DUST, .55 * _fade(t), 1, t)
				v.ribbon(p, p - e.dir * t * 1.6, .26, EARTH, .67 * _fade(t), 4, t)
	elif e.phase == "volley":
		var aim: Vector3 = e.dir * cos(.51) + UP * sin(.51)
		var launch: Vector3 = base + (UP * (.82 + .38 * .62) + aim * 1.45) * .82
		var muzzle := launch - aim * _kick(u) * .31 * .82
		_muzzle_flash(v, muzzle, aim, e.side, u, .82)
		var p: Vector3 = e.target + UP * .17
		_shell_wake(v, launch, p, aim, u, .21)
		_salvo_impact(v, p, e.r, u, e.seed, e.dir)

func _salvo_impact(v, p: Vector3, radius: float, u: float, seed: float, drift: Vector3) -> void:
	var surge := _out(u * 3.67)
	var front := _out(u * 1.19)
	var fire := _fade(u * 1.73, .13)
	var dust := _fade(u)
	v.glow(p, .97, BONE, _fade(u * 2.23), 1.57)
	v.puff(p + UP * (.39 * surge + .36 * u), 1.05 + 2.31 * u, EMBER, _fade(u, .17), 3, u)
	# 四块破口沿来弹方向偏置。远端事件只传落点种子及零向量，不反推出炮位。
	for i in 4:
		var angle := i * PI * .5 + .69 + seed
		var bias := sin(angle * 2.79)
		var d: Vector3 = v.axis(angle + .29 * bias)
		var blow := d + drift * .13
		var q: Vector3 = v.ground(p + blow * radius * (.54 + .079 * bias) * front, .16)
		if fire > .005:
			var tongue := p + blow * (.29 + .89 * surge) + UP * (.46 + surge * (1.02 + .46 * bias))
			v.ribbon(p, tongue, .52, GOLD if i == 0 else EMBER, fire, 3, u)
		v.ribbon(p.lerp(q, u), q, .59, DUST, .61 * dust, 1, u)
		var cap := q - d * (.34 * u * u) + UP * u * (.96 + .51 * bias)
		v.puff(cap, .83 + 1.16 * u, EARTH.lerp(COAL, surge), .59 * dust, 1, u)
	_scatter_shards(v, p, u, 1.0, 5, seed, drift)

# 演武台的近身落点往侧面让开，便于从抛物起手一直看到落地。
func _studio_mark(e) -> Vector3:
	return e.origin + e.dir * .79 + e.side * .66

func _trap(v, e, u: float) -> void:
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	var t := .0 if cast else u
	var cock := u if cast else 1.0
	var snap := _out(t * 6.2)
	var alpha := .27 + .61 * u if cast else _fade(t, .61)
	var size := .317 if e.studio else 1.0
	var root: Vector3 = (_studio_mark(e) if e.studio else e.target) + UP * (.12 * size)
	var phi := (.07 + 1.91 * snap + .16 * sin(t * 27.0) * _fade(t, .09))
	v.item("gear", root, e.dir.rotated(UP, cock * 1.63 - snap * 2.53), 2.21 * size, IRON, alpha)
	v.item("gear", root + UP * (.12 * size), e.dir.rotated(UP, -cock + snap * 4.3), .87 * size, GOLD, alpha)
	for s: float in [-1.0, 1.0]:
		var axis: Vector3 = e.side * s * cos(phi) + UP * sin(phi)
		var x: Vector3 = -e.side * s * sin(phi) + UP * cos(phi)
		var pivot: Vector3 = root + e.side * s * (.92 * size)
		v.prop("club", pivot, _frame(e.dir, UP, Vector3(4.5, 4.5, 2.16) * size), GOLD, alpha)
		v.puff(pivot, 1.36 * size, EARTH, .68 * snap * alpha, 1, t)
		var pin: Vector3 = pivot + e.dir * s * (1.43 - .72 * snap) * size + UP * (.115 * size)
		v.prop("bolt", pin, _frame(-e.dir * s, UP, Vector3(2.3, 2.3, .74) * size), GOLD, alpha)
		for j in range(-1, 2):
			var start: Vector3 = pivot + e.dir * j * (.72 * size)
			var arm := start + axis * (.71 * size)
			var basis := Basis(x, axis.cross(x), axis).scaled_local(Vector3(2.26, 2.11, 1.74) * size)
			v.prop("hook", arm, basis, IRON, alpha)
			v.ribbon(start, arm + axis * (.73 * size), .19 * size, SKY, .84 * alpha, 0, t)
		if not cast and t > .09:
			v.burst(pivot + UP * (.27 * size), UP, .86 * size, BONE, clampf((t - .09) * 1.97, .0, 1.0), 3, 0)

# 箍轮的轴孔沿本地 Y。首触是轮缘，此后角动量逐渐耗散，最后以轴套贴地。
func _rim_roll(v, center: Vector3, outward: Vector3, travel: float, lift: float, size: float,
		u: float, index: int) -> void:
	var clock := u / (.573 + .055 * index)
	var angle := 1.27 + .089 * index
	var tilt := angle + (minf(clock, 1.0) - 1.0) * (7.84 + .64 * index)
	var slide := clampf((clock - 1.0) / .36, .0, 1.0)
	if clock > 1.0:
		tilt = angle * (1.0 - smoothstep(.0, .93, slide)) + .27 * sin(TAU * slide)
	var seat := angle if clock <= 1.0 else tilt
	var height := size * maxf(.068, .493 * absf(sin(seat)) + .041 * absf(cos(seat)))
	var p := _skip(v, center, outward * travel, lift, height, clock)
	var spin := minf(clock, 1.0) * 8.9 + index + 2.24 * slide * (2.0 - slide)
	var basis := _frame(outward, UP, Vector3.ONE * size).rotated(UP, spin)
	v.prop("gear", p, basis.rotated(outward, tilt), IRON, _fade(u, .73))

func _studio_blast(v, e, u: float) -> void:
	var core := _studio_mark(e) + UP * .19
	if e.phase == "cast":
		var toss := smoothstep(.23, 1.0, u)
		var rim: Vector3 = e.hand + e.dir * .096 + e.side * .052 - UP * .074
		var keg := _bow(rim, core, UP * .23, toss)
		var axis: Vector3 = UP.rotated(e.side, sin(TAU * toss) * .75)
		v.item("drum", keg, axis, .37, LACQUER, 1.0, u * 6.2)
		var cap := keg + axis * .18
		var spark: Vector3 = cap + UP * (.035 + .11 * (1.0 - u)) + e.side * (.091 * (1.0 - u))
		v.line(cap, spark, .018, COAL, .94, .76)
		v.glow(spark, .092, GOLD, .97, 1.38)
		for j in 3:
			var s := fposmod(3.2 * u + j * .33, 1.0)
			var star: Vector3 = spark + (UP * .092 + v.axis(j * 2.4) * .083) * s
			v.ribbon(spark, star, .014, GOLD, _fade(s), 3, s)
	elif e.phase == "release":
		var pressure := _out(u * 3.17)
		v.glow(core, .24 + .23 * pressure, BONE, _fade(u * 3.26), 1.46)
		v.puff(core, .48 + pressure * .43, COAL, .58 * _fade(u, .41), 1, u)
		# 火焰先压平，再由药筒的三个破口冒烟。飞出的铁箍和木屑落回台面。
		for i in 6:
			var d: Vector3 = v.axis(i * 2.4 + e.seed)
			var jet := core + d * (.28 + .091 * sin(i * 4.33)) * pressure
			var edge: Vector3 = v.ground(jet + d * pressure * .16, .068)
			var tip := jet + UP * (.22 + .17 * cos(i * 4.27)) * pressure
			v.puff(jet, .37 + pressure * .21, EMBER, _fade(u * 1.94, .21) * .84, 3, u)
			v.ribbon(edge, tip, .16, GOLD, .78 * _fade(u * 2.32), 3, u)
			v.puff(edge + UP * u * .28, .29 + .4 * u, IRON, .48 * _fade(u), 1, u)
		for j in 3:
			var d: Vector3 = v.axis(j * TAU / 3.0 + .98)
			_rim_roll(v, core, d, .59, .46 + .16 * j, .26 - .041 * j, u, j)
			var smoke: Vector3 = core + UP * (.22 + (.62 + .22 * j) * u) + d * u * .29 + e.side * u * .17
			v.puff(smoke, .43 + .46 * u, COAL, .57 * _fade(u, .49), 1, u)
			v.puff(smoke - UP * .19, .48, LACQUER, .8 * _fade(u * 1.51), 3, u)
		_debris(v, e, core, u, .62, 5, "scale", IRON, .0, .137)

func _blast(v, e, u: float) -> void:
	if e.studio:
		_studio_blast(v, e, u)
		return
	var core: Vector3 = e.target + UP * .73
	if e.phase == "cast":
		var toss := clampf((u - .23) / .77, .0, 1.0)
		var keg := _bow(e.hand, core, UP * .75, toss)
		var lean := sin(toss * TAU) * .87
		var axis: Vector3 = UP.rotated(e.side, lean)
		var body := _frame(UP, e.dir, Vector3.ONE * .79).rotated(UP, u * 6.2).rotated(e.side, lean)
		v.prop("drum", keg, body, LACQUER, 1.0)
		var cap := keg + axis * .393
		var spark: Vector3 = cap + UP * (.035 + .33 * (1.0 - u)) + (e.side * .22 - e.dir * .14) * (1.0 - u)
		v.line(cap, spark, .046, COAL, .94, .76)
		v.glow(spark, .29, GOLD, .97, 1.57)
		_sparks(v, spark, UP, e.side, u, .64, 3)
	elif e.phase == "release":
		var pressure := _out(u * 3.17)
		v.glow(core, .63 + .64 * pressure, BONE, _fade(u * 3.26), 1.56)
		v.puff(core - UP * .21, 1.21 + pressure * 1.74, COAL, .78 * _fade(u, .41), 1, u)
		for j in 6:
			var d: Vector3 = v.axis(j * 2.4 + e.seed)
			var edge: Vector3 = v.ground(core + d * e.r * pressure * (.62 + .19 * cos(j * 3.76)), .22)
			var jet := core + d * pressure * (.67 + .31 * sin(j * 4.33)) + UP * (.3 + .53 * cos(j * 4.27))
			var scorch := jet - UP * .35 + d.cross(UP) * .41
			v.puff(jet, 1.07 + pressure * .82, EMBER, _fade(u * 1.94, .21) * .84, 3, u)
			v.ribbon(scorch, edge + UP * (.28 + .74 * sin(u * PI)), .25, GOLD, .78 * _fade(u * 2.32), 3, u)
			v.puff(edge + UP * u * (.81 + .31 * cos(j * 2.5)), 1.22 + 2.21 * u, IRON, .64 * _fade(u), 1, u)
		var rise := .39 * _out(u * 4.3) + .61 * u
		var roll := smoothstep(.23, .87, u)
		for j in 3:
			var d: Vector3 = v.axis(j * TAU / 3.0 + .98)
			_rim_roll(v, core, d, 3.55, 1.4 + .41 * j, .76 - .13 * j, u, j)
			var smoke := core + UP * (.45 + (1.48 + .57 * j) * rise) + d * (1.19 * rise - .43 * roll)
			v.puff(smoke, 1.38 + 1.68 * u, COAL, .73 * _fade(u, .49), 1, u)
			v.puff(smoke - UP * .52, 1.38, LACQUER, .86 * _fade(u * 1.51), 3, u)
		_debris(v, e, core, u, e.r, 5, "scale", IRON, .0, .43)

# 三阶段共用台面上的炮座。fire 的 origin 已换成战斗炮位，只沿用它的台面高度。
func _studio_platform(v, e, u: float) -> void:
	var base: Vector3 = UP * e.origin.y + e.dir * .34 + e.side * .86
	var size := .398
	var pitch := .13
	if e.phase == "cast":
		var p := base + UP * (.11 * size)
		var turning: Vector3 = e.dir.rotated(UP, .36)
		var axle := turning.cross(UP)
		v.item("gear", p, turning.rotated(UP, (u - 1.0) * 1.6), 1.92 * size, GOLD, .41 + .38 * u)
		for s: float in [-1.0, 1.0]:
			var hub := base + (axle * s * (2.16 - .45 * u) + UP * .61) * size
			var wheel := _frame(UP, axle, Vector3(1.24, 1.61, 1.24) * size).rotated(axle, u * 2.33 * s)
			v.prop("gear", hub, wheel, GOLD, .43 + .55 * u)
			v.line(hub, p, .026, GOLD, .71 * u)
		v.ribbon(e.hand, e.left, .078, EMBER, .74 * u, 3, u)
	elif e.phase == "release":
		var age: float = e.age
		var open := 1.0 - smoothstep(.0, .162, age)
		var settle := clampf((age - .105) * 1.63, .0, 1.0)
		var alpha := 1.0 - smoothstep(maxf(.0, e.duration - .24), e.duration, age)
		var last := float(e.fx.get("_last_fire_age", -1.0))
		var recoil := _kick((age - last) / maxf(.001, e.duration - last)) if last >= .0 else .0
		var aim: Vector3 = e.dir.rotated(UP, open * .36)
		var side := aim.cross(UP)
		v.item("gear", base + UP * (.11 * size), aim, 1.92 * size, IRON, alpha)
		_carriage(v, base, aim, side, pitch + .37 * open, size, open, recoil, alpha)
		if age < .73:
			for s: float in [-1.0, 1.0]:
				var foot := base + (-aim * 1.53 + side * s * .51 + UP * .13) * size
				var tail := foot + (side * s - aim) * _out(settle) * .25
				v.ribbon(foot, tail, .14, EARTH, .69 * _fade(settle), 1, settle)
				v.puff(tail + UP * settle * .13, .15 + .35 * settle, DUST, .53 * _fade(settle), 1, settle)
				v.burst(foot, side * s, .22, BONE, settle, 3, 0)
	elif e.phase == "fire":
		var aim: Vector3 = e.dir * cos(pitch) + UP * sin(pitch)
		var launch := base + (UP * .82 + aim * 1.45) * size
		var muzzle := launch - aim * _kick(u) * .31 * size
		var vent := _vent(muzzle, aim, e.side, size)
		var hit: Vector3 = base + e.dir * .94 + UP * .063
		var flash := _fade(u * 2.31, .14)
		v.glow(vent, .085, GOLD, _fade(u * 3.63), 1.37)
		v.puff(vent + UP * .23 * u, .093 + .17 * u, IRON, .55 * _fade(u, .29), 1, u)
		v.glow(muzzle, .17, BONE, flash, 1.42)
		v.ribbon(muzzle, muzzle + aim * (.093 + .14 * _out(u * 4.71)), .18, GOLD, flash, 3, u)
		for s: float in [-1.0, 1.0]:
			var billow: Vector3 = muzzle + (aim * .21 + e.side * s * .11 + UP * .39) * u
			v.puff(billow, .19 + u * .35, IRON, .51 * _fade(u, .46), 1, u)
		_shell_wake(v, launch, hit, aim, u, .047)
		v.glow(hit, .19, GOLD, _fade(u, .21), 1.41)
		v.puff(hit + UP * u * .24, .21 + .27 * u, IRON, .55 * _fade(u), 1, u)
		v.puff(hit + UP * .057, .23 + u * .14, EMBER, _fade(u * 1.68), 3, u)
		_hot_shards(v, e, hit, u, .089, 4)

func _platform(v, e, u: float) -> void:
	if e.studio:
		_studio_platform(v, e, u)
		return
	if e.phase == "cast":
		var p: Vector3 = e.target + UP * .17
		v.item("gear", p, e.dir.rotated(UP, u * 1.6), 1.92, GOLD, .41 + .38 * u)
		for s: float in [-1.0, 1.0]:
			var hub: Vector3 = p + e.side * s * (2.48 - .64 * u) + UP * .53
			v.prop("gear", hub, _frame(UP.rotated(e.side, u * 2.33 * s), e.side, Vector3(1.3, 1.69, 1.3)), GOLD, .43 + .55 * u)
			v.line(hub, p, .064, GOLD, .71 * u)
		v.ribbon(e.hand, e.left, .23, EMBER, .74 * u, 3, u)
	elif e.phase == "release":
		var age: float = e.age
		var open := 1.0 - smoothstep(.0, .162, age)
		var settle := clampf((age - .105) * 1.63, .0, 1.0)
		var alpha := 1.0 - smoothstep(maxf(.0, e.duration - .24), e.duration, age)
		var last := float(e.fx.get("_last_fire_age", -1.0))
		var recoil := _kick((age - last) / .3) if last >= .0 else .0
		var aim: Vector3 = e.dir.rotated(UP, open * .36)
		var side := aim.cross(UP)
		v.item("gear", e.target + UP * .11, aim, 1.92, IRON, alpha)
		_carriage(v, e.target, aim, side, .13 + .37 * open, 1.08, open, recoil, alpha)
		if age < .73:
			for s: float in [-1.0, 1.0]:
				var foot: Vector3 = e.target - aim * 1.65 + side * s * .56 + UP * .14
				var tail := foot + (side * s - aim) * _out(settle) * 1.26
				v.ribbon(foot, tail, .49, EARTH, .73 * _fade(settle), 1, settle)
				v.puff(tail + UP * settle * .36, .41 + 1.45 * settle, DUST, .69 * _fade(settle), 1, settle)
				v.burst(foot, side * s, .77, BONE, settle, 3, 0)
	elif e.phase == "fire":
		var aim: Vector3 = e.dir * cos(.13) + UP * sin(.13)
		var launch: Vector3 = e.origin + (UP * .82 + aim * 1.45) * 1.08
		var muzzle := launch - aim * _kick(u) * .31 * 1.08
		var hit: Vector3 = e.target + UP * e.aim_height
		_muzzle_flash(v, muzzle, aim, e.side, u, 1.08)
		_shell_wake(v, launch, hit, aim, u, .16)
		# 平射的破甲烟会越过受击点，和连炮向上的土柱分开。
		var through: Vector3 = e.dir * _out(3.4 * u)
		v.glow(hit, .66, GOLD, _fade(u, .21), 1.58)
		v.puff(hit + through * .61 + UP * u * .48, .86 + u, IRON, .58 * _fade(u), 1, u)
		v.puff(hit + through * .31 - UP * (.21 * u * u), .73 + u * .48, EMBER, _fade(u * 1.68), 3, u)
		_hot_shards(v, e, hit, u, .62, 4)

# 魏定国。油焰贴地流淌，爆焰受压横推，绳火受绳上节点牵引。
# 一道油线沿壶口抛出，前缘圆厚，收壶时先从高处抽细断开。起手、释放共用壶口和落点。
func _oil_stream(v, spout: Vector3, hit: Vector3, u: float, scale: float, casting: bool) -> void:
	var front := u if casting else 1.0
	var back := .0 if casting else _out(u)
	var lift := UP * (.47 if scale < 1.0 else 1.14) * scale
	var p := _bow(spout, hit, lift, back)
	var pieces := 5 if casting else 4
	for j in pieces:
		var t := lerpf(back, front, float(j + 1) / pieces)
		var next := _bow(spout, hit, lift, t)
		var gauge := (.17 + .072 * t * t) * scale
		if not casting:
			gauge *= .51 + .49 * t
		v.ribbon(p, next, gauge, COAL.lerp(EARTH, t * .23), .82, 6, u)
		p = next
	if casting:
		v.glow(p, .24 * scale, GOLD, .57, .85)

func _oil(v, e, u: float) -> void:
	var casting: bool = e.phase == "cast"
	if not casting and e.phase != "release":
		return
	var stage: bool = e.studio
	var scale := .45 if stage else 1.0
	var source: Vector3 = _studio_mark(e) + UP * .057 if stage else e.target + UP * .12
	if casting or u < .21:
		var tilt := u * 2.14 if casting else 2.14
		var axis: Vector3 = e.dir * sin(tilt) + UP * cos(tilt)
		var spout: Vector3 = e.hand + axis * (.65 * scale)
		if casting:
			v.item("bottle", e.hand + axis * (.13 * scale), axis, 1.04 * scale, EARTH, 1.0, u * .45)
			v.puff(e.left, (.41 + .34 * u) * scale, EMBER, .87, 3, u)
			if u > .53:
				_oil_stream(v, spout, source, (u - .53) / .47, scale, true)
			return
		_oil_stream(v, spout, source, u / .21, scale, false)
	var pool_scale := .26 if stage else 1.0
	var flame := _out(u * 3.0)
	var puddle := _out(u * 2.18)
	v.puff(source + UP * .27 * scale, (.27 + .41 * flame) if stage else (.82 + 1.31 * flame), EMBER, .72 * _fade(u, .37), 3, u)
	v.puff(source, (.22 + .57 * puddle) if stage else (.71 + 2.09 * puddle), COAL, .74 * _fade(u), 1, u)
	# 油滴按各自的落地时刻留下油舌。飞行中的丝线随重力转向，地面的火苗只从油舌上生长。
	for i in 7:
		var d: Vector3 = v.axis(i * 2.4 + e.seed + .15 * sin(i * 4.8))
		var side := d.cross(UP)
		var arrival := 1.0 / (4.12 + .72 * cos(i * 2.71))
		var travel := minf(1.0, u / arrival)
		var distance: float = .35 + .13 * cos(i * 3.79) if stage else e.r * (.52 + .32 * cos(i * 3.79))
		var landing: Vector3 = v.ground(source + d * distance, .028 if stage else .08)
		var fade := _fade(u, .57 + .073 * sin(i * 2.61))
		if travel < 1.0:
			var arc := UP * (.58 + .37 * cos(i)) * scale
			var bead := _bow(source, landing, arc, travel)
			var neck := _bow(source, landing, arc, maxf(.0, travel - .13))
			var stem := _bow(source, landing, arc, maxf(.0, travel - .36))
			v.ribbon(stem, neck, .119 * scale, COAL, .83, 6, u)
			v.ribbon(neck, bead, .251 * scale, EARTH, .91, 6, u)
			v.glow(bead, .173 * scale, GOLD, .53 * sin(PI * travel), .88)
			continue
		var age := u - arrival
		var spread := _out(age * 5.94)
		var pool := (.84 + .31 * cos(i * 3.11)) * pool_scale
		var heel := landing - d * pool * (.24 + 1.27 * spread)
		var lip := landing + d * pool * (.24 + .76 * spread)
		v.ribbon(heel, lip, (1.05 + .34 * spread) * pool, COAL, fade * .91, 1, u)
		var ignite := smoothstep(.0, .091, age) * fade
		if ignite < .005:
			continue
		var fire := heel.lerp(lip, .42 * spread)
		var flick := sin(i * 3.2 + age * 15.32)
		var high := (.71 + .29 * flick) * scale * (.55 + .55 * spread)
		var lean := side * (.26 + .16 * sin(age * 12.41 + i)) + d * (.19 * (1.0 - spread))
		var tip := fire + UP * high + lean * scale
		v.puff(fire + UP * .25 * scale, 1.12 * pool, LACQUER, ignite, 3, age)
		v.ribbon(fire, tip, (.61 + .068 * flick) * scale, EMBER.lerp(GOLD, .52 * (1.0 - spread)), ignite, 3, age)
		v.puff(lip - d * pool * .39 + UP * .19 * scale, .76 * pool, EMBER, ignite * .87, 3, age)
		var smoke := tip + (UP * .73 + side * .49) * age * scale
		v.puff(smoke, (.8 + .76 * age) * pool_scale, COAL, ignite * .62, 1, age)

func _studio_fireball(v, e, u: float) -> void:
	var center := _studio_mark(e) + UP * .39
	if e.phase == "cast":
		var palm: Vector3 = e.hand.lerp(e.left, .5) + e.dir * .29 + e.side * .16
		var travel := smoothstep(.61, 1.0, u)
		var ball := _bow(palm, center, UP * .29, travel)
		var size := .123 + .29 * smoothstep(.0, .73, u)
		v.puff(ball, size, EMBER, .96, 3, u)
		v.glow(ball, size * .49, BONE, .85, 1.34)
		for s: float in [-1.0, 1.0]:
			var hand: Vector3 = e.hand if s < .0 else e.left
			var curl: Vector3 = e.side * s * (.15 - .11 * travel)
			_strand(v, hand, ball, UP * .29 * travel * travel + curl, Vector2(travel * .81, 1.0), .079, EMBER, .76, 3, u, 3)
	elif e.phase == "release":
		var drive := _out(u * 1.79)
		var curl := smoothstep(.06, .89, u)
		v.puff(center, .42 + .44 * drive, EMBER, _fade(u * 2.46), 3, u)
		v.glow(center, .24 + .26 * drive, BONE, _fade(u * 3.46), 1.36)
		# 火瓣从低处向外冲。靠身的火浪更平，远侧上卷，烟向台后让开。
		for i in 9:
			var d: Vector3 = v.axis(i * 2.4 + e.seed)
			var outer := clampf(.5 + .5 * d.dot(e.dir), .0, 1.0)
			var front: Vector3 = v.ground(center + d * (.37 + .12 * cos(i * 3.04)) * drive, .18 + .091 * sin(i * 8.17))
			var turn := d.cross(UP) * .14 * sin(6.14 * u + i)
			var rise := .19 + curl * (.37 + .51 * outer + .17 * sin(i * 4.2))
			var peak := front + UP * rise - d * curl * .18 + turn
			var alpha := _fade(u, .4 + .11 * cos(i * 4.81))
			var size := (.51 + .14 * cos(3.85 * i)) * (.61 + .57 * drive)
			v.puff(peak + UP * .16 + e.side * u * .21, size * .89, COAL, .47 * alpha, 1, u)
			v.puff(front + turn * .33 + UP * .12, size, EMBER, .82 * alpha, 3, u)
			v.ribbon(front - d * .093, peak + UP * .18, size * .54, GOLD if i % 3 == 0 else LACQUER, .81 * alpha, 3, u)
			if i % 2 == 0:
				var ash: Vector3 = v.ground(center + d * drive * .58, .089)
				v.puff(ash + UP * .14 * u, .29 + drive * .31, DUST, .49 * alpha, 1, u)
		_sparks(v, center, e.dir, e.side, u, .47, 5)

func _fireball(v, e, u: float) -> void:
	if e.studio:
		_studio_fireball(v, e, u)
		return
	var center: Vector3 = e.target + UP * 1.02
	if e.phase == "cast":
		var palm: Vector3 = e.hand.lerp(e.left, .5) + e.dir * .43
		var travel := smoothstep(.61, 1.0, u)
		var ball := _bow(palm, center, UP * 1.28, travel)
		var size := .28 + .97 * smoothstep(.0, .73, u)
		v.puff(ball, size, EMBER, .96, 3, u)
		v.glow(ball, size * .49, BONE, .85, 1.47)
		for s: float in [-1.0, 1.0]:
			var hand: Vector3 = e.hand if s < .0 else e.left
			var curl: Vector3 = e.side * s * (.41 - .31 * travel)
			_strand(v, hand, ball, UP * 1.28 * travel * travel + curl, Vector2(travel * .81, 1.0), .23, EMBER, .76, 3, u, 3)
	elif e.phase == "release":
		var drive := _out(u * 1.79)
		v.puff(center, 1.11 + 1.31 * drive, EMBER, _fade(u * 2.46), 3, u)
		v.glow(center, .71 + .77 * drive, BONE, _fade(u * 3.46), 1.49)
		# 爆焰由大小不一的翻滚气团组成，最外层的气浪单独卷起土灰。
		for i in 9:
			var d: Vector3 = v.axis(i * 2.4 + e.seed)
			var curl := smoothstep(.06, .89, u)
			var shift := (.39 + .22 * cos(i * 3.04)) * drive
			var front: Vector3 = v.ground(center + d * e.r * shift, .42 + .41 * sin(i * 8.17))
			var turn := d.cross(UP) * .69 * sin(6.14 * u + i)
			var peak := front + UP * (.41 + curl * (1.73 + .65 * sin(i * 4.2))) - d * curl + turn
			var alpha := _fade(u, .4 + .11 * cos(i * 4.81))
			var scale := (1.44 + .54 * cos(3.85 * i)) * (.61 + .57 * drive)
			v.puff(peak + UP * .31, scale * 1.32, COAL, .69 * alpha, 1, u)
			v.puff(front + turn * .33 + UP * .27, scale, EMBER, .86 * alpha, 3, u)
			v.ribbon(front - d * .24, peak + UP * .41, scale * .49, GOLD if i % 3 == 0 else LACQUER, .77 * alpha, 3, u)
			if i % 2 == 0:
				var ash: Vector3 = v.ground(center + d * e.r * drive * .91, .24)
				v.puff(ash + UP * .51 * u, 1.19 + drive * 1.37, DUST, .62 * alpha, 1, u)
		_sparks(v, center, e.dir, e.side, u, e.r * .85, 5)

func _fireflies(v, e, u: float) -> void:
	var forward:Vector3 = e.dir
	if e.phase == "release" and not e.studio:
		forward = Impact.radial(e.pos, e.origin, e.dir)
	for s: float in [-1.0, 1.0]:
		var foot: Vector3 = v.ground(e.pos + forward.cross(UP) * s * .31, .16)
		if e.phase == "cast":
			var hand: Vector3 = e.hand if s < .0 else e.left
			var p := _bow(hand, foot, e.side * s * .33, u * u)
			v.item("petal", p, -UP + e.dir * .27, .31, GOLD, .87, s * u * 5.31)
			v.ribbon(p + UP * (.21 + .53 * u), p, .24, EMBER, .81, 3, u)
			v.glow(p, .34, GOLD, .93, 1.27)
		elif e.phase == "release":
			var tip: Vector3 = foot - forward * (.52 + .28 * cos(s + 16.0 * u)) + UP * .67
			v.ribbon(foot, tip, .48, EMBER, .96 * _fade(u, .72), 3, u)
			v.puff(foot - forward * .24, .79, LACQUER, .76 * _fade(u, .56), 3, u)
			v.glow(foot, .42, GOLD, _fade(u), 1.25)
			for i in 4:
				var t := fposmod(u * 1.3 + i * .25, 1.0)
				var sweep: Vector3 = -forward * (t * (1.28 + .42 * sin(i * 2.6))) + forward.cross(UP) * s * .28 * sin(t * 7.51 + i)
				var p: Vector3 = foot + sweep + UP * (.16 + t * (.81 + .56 * cos(i * 5.1)))
				var flicker := (.54 + .44 * sin(t * 16.0 + i * 2.2)) * sin(PI * t) * _fade(u, .67)
				v.glow(p, .29, BONE, flicker, 1.52)
				v.line(p, p + forward * .21 - UP * .16, .068, EMBER, flicker, 1.42)

func _noose(v, root: Vector3, axis: Vector3, cross: Vector3, radius: float, phase: float, alpha: float) -> void:
	var prev := root
	for j in 16:
		var az := (j + 1) * TAU / 16.
		var p := root + axis * (1. - cos(az)) * radius + cross * sin(az) * radius * .84
		v.cord(prev, p, .122, LACQUER, alpha, phase + j * .071)
		var hot := .5 + .5 * cos(az * 3. - phase * 19.)
		v.ribbon(prev, p + UP * (.03 + .069 * hot), .121 + .12 * hot, EMBER, alpha * (.53 + .34 * hot), 3, phase)
		if j % 4 == 2:
			v.glow(p, .094 + .12 * hot, GOLD, alpha, 1.24)
		prev = p

func _lasso(v, e, u: float) -> void:
	if e.phase == "cast":
		var az := (minf(1., u / .72) - 1.) * TAU * 1.34
		var pole: Vector3 = (e.dir * cos(az) + e.side * sin(az) + UP * (.21 + .12 * sin(az))).normalized()
		var cast_out := smoothstep(.64, 1., u)
		var aim: float = clampf((e.target - e.origin).dot(e.dir), minf(e.len, 2.4), e.len)
		var dest: Vector3 = v.ground(e.origin + e.dir * aim, 1.02) - pole * .81
		var root: Vector3 = (e.hand + pole * .48).lerp(dest, cast_out) + UP * (.32 * sin(cast_out * PI))
		v.cord(e.hand, root, .118, LACQUER, .98, u)
		_noose(v, root, pole, UP.cross(pole).normalized(), .48 + .33 * u, u, .64 + .35 * u)
		v.puff(root + pole * 1.41, .42, EMBER, .84 * u, 3, u)
	elif e.phase == "release":
		var caught: bool = e.longest_pull >= 0
		var tighten := smoothstep(.0, .16 if caught else .25, u)
		var haul := smoothstep(.01, .29 if caught else .54, u)
		var coil := smoothstep(.36, .93, u)
		var full: Vector3 = e.end + UP * 1.05
		var limit: float = minf(float(e.fx.get("pull_dist", 200.0)) / 16.0, e.len)
		var landing: Vector3 = full - e.dir * limit
		if caught:
			var h: float = e.heights[e.longest_pull] * .84
			full = e.origins[e.longest_pull] + UP * h
			landing = e.grips[e.longest_pull] + UP * h
		var pole: Vector3 = (e.dir + UP * (.31 - .52 * tighten)).normalized()
		var radius := (.85 - .38 * tighten) * (1. - .67 * coil)
		var center := landing if caught else full.lerp(landing, haul)
		var knot := (center - pole * radius).lerp(e.hand, coil)
		var sag: Vector3 = -UP * (.43 - .37 * sin(PI * haul)) + e.side * (.19 * sin(17.3 * u))
		var middle: Vector3 = e.hand.lerp(knot, .5)
		sag.y = maxf(sag.y, v.ground(middle, .11).y - middle.y)
		var alpha := _fade(u, .76)
		var prev: Vector3 = e.hand
		for j in 8:
			var t := (j + 1.) / 8.
			var next := _bow(e.hand, knot, sag, t)
			v.cord(prev, next, .148, LACQUER, alpha, u + t)
			v.ribbon(prev, next, .27, EMBER, alpha * .74, 3, t + u * 1.8)
			prev = next
		_noose(v, knot, pole, e.side, radius, u, alpha)
		v.item("link", knot, e.dir, .41, IRON, alpha, u * 7.52)
		for j in 3:
			var t := fposmod(1. - u * 1.6 + j / 3., 1.)
			var flame := _bow(e.hand, knot, sag, t)
			v.puff(flame + UP * .07, .48 + .13 * cos(j * 3.7 + 9.2 * u), EMBER, .83 * alpha, 3, u)
			v.glow(flame, .19, GOLD, alpha, 1.31)
		# 火线沿已发生的位移退去。没有拉动的位置只套腰，不在墙下继续划出移动轨迹。
		if e.age > .41:
			return
		for i in mini(4, e.origins.size()):
			var t := clampf(e.age / .41, .0, 1.)
			var burn := 1. - smoothstep(.25, 1., t)
			var waist: Vector3 = e.grips[i] + UP * (e.heights[i] * .84)
			var outer: Vector3 = e.origins[i]
			var touch: Vector3 = e.points[i]
			if outer.distance_squared_to(touch) > .04:
				var trail: Vector3 = v.ground(outer.lerp(touch, smoothstep(.0, .61, t)), .07)
				v.ribbon(trail, touch + UP * .11, .31, EMBER, burn * .68, 3, t)
			var last: Vector3 = waist - e.dir * .43
			for j in 7:
				var az := (j + 1.) * TAU / 7.
				var spot: Vector3 = waist + (e.side * sin(az) - e.dir * cos(az)) * (.43 - .13 * t) + UP * (.17 * j / 7.)
				v.ribbon(last, spot, .18, EMBER, burn, 3, t)
				last = spot
			v.puff(waist + UP * (.24 + .53 * t), .72, COAL, burn * .54, 1, t)

# 旧剧情炮击与布火阵分别落一枚高抛弹和交错的引火索，存续地火由场系统接续。
func _mortar(v, e, u: float) -> void:
	var touch: Vector3 = e.target + UP * .33
	if e.phase == "cast":
		var start: Vector3 = e.hand + UP * .41
		var travel := u * (.78 + .22 * u)
		var lift := UP * minf(5.8, 1.94 + start.distance_to(touch) * .18)
		var p := _bow(start, touch, lift, travel)
		v.item("stone", p, e.dir, .79, IRON, 1.0, 9.46 * u)
		var vent:Vector3 = p + (e.side * sin(9.46 * u) + UP * cos(9.46 * u)) * .33
		var fuse:Vector3 = vent + (UP * .27 - e.dir * .32) * (1. - travel)
		v.cord(vent, fuse, .043, DUST, 1., u)
		v.glow(fuse, .18, GOLD, .92, 1.49)
		_strand(v, start, touch, lift, Vector2(maxf(.0, travel - .24), travel), .42, COAL, .79, 1, u, 4)
		v.puff(p + UP * .24, .64, EMBER, .94, 3, u)
	elif e.phase == "release":
		var fan := _out(u * 2.81)
		v.ribbon(touch + UP * 2.6 - e.dir * 1.36, touch, .42, EMBER, _fade(u * 4.13), 3, u)
		v.glow(touch, 1.43 + 1.28 * fan, BONE, _fade(u * 3.57), 1.57)
		for j in 5:
			var d: Vector3 = v.axis(j * TAU * .2 + e.seed)
			var edge: Vector3 = v.ground(touch + d * e.r * .72 * fan, .26)
			var p := touch + d * (.32 + .82 * u) + UP * (1.04 + .69 * j) * _out(u * (.98 + .13 * j))
			v.puff(edge, 1.57 + 1.19 * u, DUST, .73 * _fade(u, .27), 1, u)
			v.puff(p, 1.45 + .27 * j + 1.13 * u, EMBER.lerp(COAL, smoothstep(.07, .41, u)), .74 * _fade(u, .48), 1, u)
			v.ribbon(touch, p, .98, EMBER, .72 * _fade(u * 1.84, .11), 3, u)
		_debris(v, e, touch, u, e.r * .8, 7, "chunk", COAL, .38, .47)
		_sparks(v, touch, e.dir, e.side, u, e.r * .72, 5)

func _fire_net(v, e, u: float) -> void:
	if e.phase == "cast":
		for i in 4:
			var d: Vector3 = v.axis(PI * .5 * i + u * .81)
			var anchor:Vector3 = v.ground(e.target + d * e.r * (.18 + .69 * u), .21)
			v.ribbon(e.target + UP * .16, anchor, .16, LACQUER, .82 * u, 6, u)
			v.puff(anchor, .57, EMBER, .87 * u, 3, u)
	elif e.phase == "release":
		for i in 6:
			var d: Vector3 = e.dir if i < 3 else e.side
			var side := d.cross(UP)
			var offset: float = e.r * (i % 3 - 1) * .47
			var center: Vector3 = e.target + side * offset + UP * .11
			var reach: float = sqrt(maxf(.0, e.r * e.r - offset * offset)) * .92
			var a: Vector3 = v.ground(center - d * reach, .12)
			var b: Vector3 = v.ground(center + d * reach, .12)
			var t := clampf((u - .024 * i) * 1.17, .0, 1.0)
			var burn := _out(t * 2.75)
			var alpha := _fade(t, .46)
			var bend := side * .53 * sin(2.36 * i + .74)
			# 绳腹和燃点各自取当地坡高，避免中央凹地浮火或凸坡吞掉绳结。
			var prev := a
			for j in 3:
				var knot:Vector3 = b if j == 2 else v.ground(_bow(a,b,bend,(j + 1.) / 3.),.137)
				v.cord(prev,knot,.11,LACQUER,.82 * alpha,t)
				prev = knot
			for s: float in [-1.0, 1.0]:
				var f := .5 + (.32 + .09 * cos(i * 2.67 + s)) * s * burn
				var base:Vector3 = v.ground(_bow(a, b, bend, f),.14)
				var tip: Vector3 = base.lerp(e.target, .36 * t) + UP * (1.19 + .57 * sin(i * 5.49 + t * 11.12))
				v.ribbon(base, tip + side * .37 * s, .86, EMBER, .82 * alpha, 3, t)
				v.puff(base + UP * .29, 1.14 + .36 * sin(i * 4.3 + t * 7.5), LACQUER, .89 * alpha, 3, t)
				v.item("petal", tip + UP * 1.15 * t, d + UP * sin(t * 8.0), .24, COAL, alpha, t * 11.9)

# 李应。霜爪从箭头分叉，雕羽下压，群箭沿扇面落地。
func _frost(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	# 减速在命中时触发。箭镞钉在当次受击高度，杆尾绕镞尖振动；习得时只在掌前结霜。
	var contact: bool = e.trigger == "slow"
	var aim: Vector3 = (e.dir - UP * .16).normalized() if contact else (e.dir + UP * .21).normalized()
	var shake := exp(-12.4 * u) if contact else .0
	var d: Vector3 = (aim + (UP * (.15 * sin(51.0 * u)) + e.side * (.074 * sin(73.0 * u))) * shake).normalized()
	var hit: Vector3 = e.target + UP * e.aim_height if contact else e.hand + aim * 1.08
	var tip := hit + aim * (.077 * _out(u * 8.1) if contact else .0)
	var nock := tip - d * 1.08
	var alpha := _fade(u, .46)
	# 实战接触帧还保留着普攻的实体羽箭，霜箭在交接时渐显。
	var shaft := smoothstep(.0, .058, u) if contact and not e.studio else 1.0
	v.item("arrow", nock.lerp(tip, .5), d, 1.08, PEARL, alpha * shaft)
	var freeze := _out(u * 2.63)
	var root := tip if contact else nock
	var end := nock if contact else tip
	v.ribbon(root, root.lerp(end, freeze), .21, SKY, .84 * alpha, 7, u)
	var breath := hit - aim * (.29 * freeze) - UP * (.48 * u * u)
	v.puff(breath, .51 + .52 * freeze, SKY, .67 * _fade(u, .21), 7, u)
	for i in range(-1, 2):
		# 先展开趾骨再向下扣。薄冰从爪尖脱落，三枚碎片错拍触地，余下的根部仍挂在箭头上。
		var delay := .043 * absf(i) + .014 * i
		var t := clampf((u - delay) / (1.0 - delay), .0, 1.0)
		if t <= .0: continue
		var reach := _out(t * 4.93)
		var curl := _out((t - .071) * 3.47)
		var wing: Vector3 = e.side * float(i)
		var joint := hit + (wing * .41 - aim * .31 + UP * (.39 - .21 * absf(i))) * reach
		var claw := (aim * (.77 + .42 * curl) + wing * .14 - UP * (.11 + 1.42 * curl)).normalized()
		var span := (.41 + .048 * i) * (.14 + .86 * reach)
		var fall := (t - .388) / .448
		var length := span * (1.0 - .49 * smoothstep(.0, .14, fall))
		v.line(hit, joint, .056, PEARL, alpha, 1.16)
		v.item("crystal", joint + claw * (.5 * length), claw, length, SKY, alpha, i * .67)
		if fall <= .0: continue
		var crack := joint + claw * (.76 * span)
		var drift := wing * .37 + aim * (.31 + .082 * i)
		drift.y = .0
		var height: float = v.ground(crack + drift * .86, .047).y if contact else crack.y - .68
		var endpoint := crack + drift * .86
		endpoint.y = height
		var rise := .096 + .036 * i
		var p := _bow(crack, endpoint, UP * rise, minf(1.0, fall))
		if fall > 1.0:
			p += drift * (.14 * _out((fall - 1.0) / .36)) + UP * (.37 * _rebound(fall))
		var spin := minf(fall, 1.36) * (7.9 + .61 * i)
		var shard := _frame(claw, UP, Vector3.ONE * (.49 * span))
		shard = shard.rotated(claw, spin * .61 + i * .67).rotated(e.side, spin)
		v.prop("crystal", p, shard, PEARL, _fade(u, .68))

# 李应展翼。肩、肘先压，翼梢受风滞后，左右涡流从翼下压至地面再带起落羽。
func _downdraft(v, e, u: float) -> void:
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	var stage: bool = e.studio
	var across: Vector3 = (e.dir * .8 + e.side * .6).normalized() if stage else e.side
	var back: Vector3 = across.cross(UP) if stage else -e.dir
	var t := .0 if cast else u
	var lift := u if cast else 1.0 - 1.51 * _out(t * 3.81)
	var cover := .35 + .65 * u if cast else _fade(t * 1.83, .11)
	if cover > .005:
		for s: float in [-1.0, 1.0]:
			var outward := across * s
			var shoulder: Vector3 = e.pos + UP * 1.43 + outward * .31
			if stage:
				shoulder += back * .25 + UP * .03 - outward * .02
			var elbow := shoulder + outward * (.49 if stage else 1.02) + UP * lift * (.31 if stage else .54)
			if stage:
				elbow += back * .15
			v.ribbon(shoulder, elbow, .156 if stage else .43, SKY, cover, 4, u)
			for j in 4:
				var delay := .028 * (3 - j)
				var flex := lift if cast else 1.0 - 1.51 * _out((u - delay) * 3.81)
				var fan := flex - (.33 if stage else .24) * j
				var d := (outward + UP * fan + back * (.22 + (.24 if stage else .34) * j)).normalized()
				var root := elbow.lerp(shoulder, .18 * j)
				var size := .812 - .071 * j if stage else 1.61 - .16 * j
				v.item("feather", root + d * size * .5, d, size, PEARL, cover, s * (.17 + .24 * flex))
	if cast:
		return
	for s: float in [-1.0, 1.0]:
		for j in 3:
			var slip := (.026 + .009 * s) * absf(j - 1)
			var elapsed := maxf(.0, (u - slip) / (1.0 - slip))
			var drive := _out(elapsed * 1.36)
			var az := ((j - 1) * .72 + .27 * elapsed) if stage else ((j - 1) * .93 + .37 * elapsed)
			var d := across * cos(az) * s - back * sin(az)
			var tangent := d.cross(UP) * s
			var front: Vector3
			var crest := cos(j * 2.3 + s)
			if stage:
				front = e.pos + d * (.41 + drive * (.67 + .08 * sin(j * 3.1 + s))) + UP * .13
			else:
				front = v.ground(e.target + d * e.r * drive * (.84 + .11 * sin(j * 3.1 + s)), .26)
			# 前缘沿地面推进，涡心升起后反卷。羽片沿涡流切线翻身，浮尘留在下沿。
			var turn := elapsed * (3.24 + .37 * crest)
			var swirl := sin(turn)
			var lean := cos(turn)
			var rise := swirl * (1.0 - .43 * elapsed)
			var height := (.69 + .27 * crest) if stage else (1.46 + .77 * crest)
			var curl := UP * height * maxf(.0, rise)
			var roll := d * (lean - 1.0) * (.106 if stage else .43)
			var tip := front + curl + tangent * (.31 if stage else 1.27) + roll
			var tail := front - tangent * ((.38 + .08 * j) if stage else (1.34 + .35 * j))
			tail += UP * (.069 if stage else .16) - d * (.29 if stage else 1.18)
			var alpha := _fade(elapsed, .37)
			var arch := d * (.39 if stage else 1.03) - curl * .21
			_strand(v, tail, tip, arch, Vector2(.0, 1.0), .219 if stage else .61, SKY, .74 * alpha, 4, elapsed, 4)
			var vane := tangent + UP * lean - d * swirl
			v.item("feather", tip, vane, .33 if stage else .84, PEARL, alpha, s * (turn * 2.51 + j))
			v.puff(front, (.48 + t * .25) if stage else (1.33 + t * .72), DUST, .53 * alpha, 1, elapsed)

func _bow_limbs(v, grip: Vector3, d: Vector3, side: Vector3, pull: float, alpha: float) -> Vector3:
	var nock := grip - d * (.21 + .59 * pull)
	var tilt := (UP * .61 + side * .79).normalized()
	for s: float in [-1.0, 1.0]:
		var elbow := grip + tilt * s * (.59 - .06 * pull) - d * .12
		var horn := grip + tilt * s * (.93 - .12 * pull) - d * (.23 + .14 * pull)
		v.line(grip, elbow, .095, EARTH, alpha, .65)
		v.line(elbow, horn, .074, GOLD, alpha, .86)
		v.line(horn, nock, .028, PEARL, alpha, 1.16)
		v.glow(horn, .11, BONE, alpha, 1.09)
	return nock

# 扇面依旧十一支。命中者取方位最近的未占箭道，远近重叠时用旁边一束。
# 每道用四位存下可见接触点序号加一，零为落地箭。没有命中时不分配额外容器。
func _arrow_lanes(e, half_angle:float) -> int:
	if e.studio or half_angle < .001:return 0
	var lanes := 0
	for i in mini(Impact.LIMIT, e.points.size()):
		var delta:Vector3 = e.points[i] - e.origin
		var reach := delta.dot(e.dir)
		if reach < 1.24:continue
		var azimuth := atan2(-delta.dot(e.side), reach)
		var center := clampi(roundi(5. * azimuth / half_angle), -5, 5)
		for n in 7:
			var lane := center + (1 if n % 2 else -1) * ((n + 1) >> 1)
			if absi(lane) > 5:continue
			var shift := (lane + 5) * 4
			if (lanes >> shift) & 15:continue
			lanes |= (i + 1) << shift
			break
	return lanes

func _arrows(v, e, u: float) -> void:
	var half := deg_to_rad(float(e.fx.get("arc", 60.0)) * .5)
	var reach: float = e.len if e.len > .0 else float(e.fx.get("range", 280.0)) / 16.0
	if e.phase == "cast":
		var nock := _bow_limbs(v, e.left, e.dir, e.side, _out(u), .57 + .42 * u)
		for j in range(-2, 3):
			var d: Vector3 = e.dir.rotated(UP, half * j * (.13 + .29 * u))
			v.item("arrow", nock + d * .65, d, 1.3, DEW, .59 + .4 * u, .31 * j)
		for s: float in [-1.0, 1.0]:
			var d: Vector3 = e.dir.rotated(UP, half * s)
			var tip: Vector3 = v.ground(e.origin + d * reach, .23)
			v.line(tip - d * 2.45, tip, .063, DEW, .64 * u, .94)
	elif e.phase == "release":
		if u < .34:
			_bow_limbs(v, e.left, e.dir, e.side, exp(-19.0 * u) * cos(43.0 * u), _fade(u / .34))
		var lanes := _arrow_lanes(e, half)
		# 扇形结算在松弦当帧。亮口只闪一次，随后是箭杆的物理余振。
		if not e.studio and u < .18:
			for i in mini(Impact.LIMIT, e.points.size()):
				var touch:Vector3 = e.points[i] + UP * Impact.height(e, i)
				Impact.cut(v, touch, e.dir * .64 + UP * .16, u / .18, PEARL, DEW)
		for j in range(-5, 6):
			var az := half * (j * .198 + .014 * sin(j * 3.18))
			var d: Vector3 = e.dir.rotated(UP, az)
			var row := (j + 5) % 3
			var shift := .008 * absf(j) + (.016 if j % 2 else .0)
			# 拉满时可见的五枝先留在弦上，其余六枝按原出弦时刻补进扇面。
			if u < shift and j % 2:
				continue
			var index := ((lanes >> ((j + 5) * 4)) & 15) - 1
			var span := reach
			var anchor:Vector3
			if index >= 0:
				anchor = e.points[index] + UP * Impact.height(e, index)
				var delta:Vector3 = (anchor - e.origin).slide(UP)
				d = delta.normalized()
				span = delta.length()
			else:
				if row == 1:
					span *= .67 + .062 * cos(j * 4.2)
				elif row == 2:
					span *= .34 + .047 * sin(j * 5.43)
				anchor = v.ground(e.origin + d * span, -.041)
			var flight := .141 + .037 * span / maxf(.01, reach)
			if index >= 0:
				flight = .053 + .066 * span / maxf(.01, reach)
			var t := clampf((u - shift) / flight, .0, 1.0)
			var settle := clampf((u - shift - flight) * 1.27, .0, 1.0)
			var source: Vector3 = e.origin + UP * 1.27 + d * .51
			if t < .67:
				var nock: Vector3 = e.left - e.dir * .8
				source = (nock + d * 1.3).lerp(source, smoothstep(.0, .67, t))
			var arc := UP * (.12 + .022 * span if index >= 0 else .32 + .049 * span)
			var tip := _bow(source, anchor, arc, t)
			var velocity := (anchor - source + arc * (4.0 * (1.0 - 2.0 * t))).normalized()
			var slip := smoothstep(.0, .23, t)
			var size := lerpf(1.3, 1.46, slip)
			if t >= 1.0:
				# 镞尖扎入土中，杆身绕镞尖横纵两向衰振。灰土顺入射方向擦出，不跟箭尾漂移。
				var twist := settle * (48.0 + 3.24 * row)
				var damp := exp(-10.41 * settle)
				var tangent := d.cross(UP)
				var bend := UP * (.17 * sin(twist)) + tangent * (.086 * sin(twist * 1.47))
				velocity = (velocity + bend * damp).normalized()
				var surface := anchor
				if index >= 0:
					var splinter := anchor - d * .19
					Impact.chip(v, splinter, tangent * .57 - d * .28, minf(1., settle * 2.61), "scale", .22, IRON, .21)
				else:
					surface += UP * .11
					var dirt := surface + d * (.41 * _out(settle * 3.71)) + UP * (settle * .49)
					v.puff(dirt, .68 + .72 * settle, DUST, .76 * _fade(settle * 2.27), 1, settle)
				if settle < .264:
					var wake := _bow(source, anchor, arc, .49 + .48 * _out(settle * 2.07))
					v.ribbon(wake, surface, .21, DEW if row == 0 else PEARL, .67 * _fade(settle * 3.8, .08), 4, settle)
			else:
				velocity = d.lerp(velocity, slip).normalized()
				var tail := _bow(source, anchor, arc, maxf(.0, t - .28))
				v.ribbon(tail, tip, .18, PEARL if j % 2 else DEW, .78, 4, t)
			var alpha := _fade(u, .63 + .073 * cos(j * 5.61))
			if index >= 0:
				alpha = _fade(settle * 3.83, .34)
				if alpha <= .005:continue
			v.item("arrow", tip - velocity * (size * .5), velocity, size, DEW, alpha, j * (.155 + .755 * t))
			v.line(tip - velocity * 1.21, tip, .043, PEARL, .72 * alpha, 1.18)

func _willow(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	# 暴击到达时箭尖已经穿过真实命中点。人物志和习得演示才先有引弦校准。
	var struck: bool = e.trigger == "crit"
	var leaf: Vector3 = e.target + UP * e.aim_height if struck else e.hand + e.dir * 1.51
	var nock: Vector3 = leaf - e.dir * 1.51
	var split := .0 if struck else .19
	var t := maxf(.0, (u - split) / (1.0 - split))
	var pierce := _out(t * 3.69)
	var draw_back := .0 if struck else .42 * (1.0 - smoothstep(.0, split, u))
	var tip: Vector3 = leaf + e.dir * (.47 * pierce - draw_back)
	var alpha := _fade(u, .43)
	v.item("arrow", tip - e.dir * .71, e.dir, 1.42, GOLD, alpha, .32 + 1.64 * pierce)
	v.line(nock, tip, .079, BONE, .88 * alpha, 1.32)
	v.glow(tip, .36, GOLD, alpha, 1.46)
	v.ribbon(nock - e.dir * .71, tip, .22, GOLD, .82 * alpha, 0, u)
	# 两半柳叶贴合成一条中脉，箭尖到达后才随尾流翻开。先向前带起，随后失速飘落。
	for s: float in [-1.0, 1.0]:
		var roll := t * (8.4 + .87 * s)
		var eddy := sin(roll) * t
		var width := .044 + .47 * _out(1.67 * t) + .076 * eddy
		var p: Vector3 = leaf + e.side * s * width + e.dir * (.31 * pierce + .11 * eddy)
		p += UP * (.18 * pierce + .073 * eddy - t * t * (.76 + .091 * s))
		if struck and t > .49:
			p.y = maxf(p.y, v.ground(p, .11).y)
		var blade: Vector3 = (UP + e.side * s * (.04 + .58 * t) + e.dir * (.29 + .61 * sin(roll))).normalized()
		var half := _frame(blade, e.dir, Vector3(.49, .76, .93)).rotated(blade, s * (roll + .43 * pierce))
		v.prop("leaf", p, half, DEW, _fade(u, .59))
		v.glow(p, .18, BONE, .84 * sin(PI * t), 1.19)

# 燕青。施粉的低烟向外铺，遁身的高烟原地收，移步以短折线和横肘为重心。
func _smoke_powder(v, e, u: float) -> void:
	var stage: bool = e.studio
	var ash := Color("a99fad")
	var mark: Vector3 = _studio_mark(e) + UP * .12 if stage else e.target + UP * .31
	var scatter := .16 if stage else .37
	if e.phase == "cast":
		for i in 5:
			var t := clampf((u - .061 * i) * 1.32, .0, 1.0)
			var hit: Vector3 = mark + e.side * (i - 2) * scatter
			var lift := UP * (.74 + .25 * cos(i * 2.9)) * (.43 if stage else 1.0)
			var p := _bow(e.hand, hit, lift, t)
			var tail := _bow(e.hand, hit, lift, maxf(.0, t - .08))
			v.puff(p, (.097 + .14 * t) if stage else (.23 + .37 * t), ash, .71, 1, t)
			v.line(tail, p, .018 if stage else .048, PEARL, .73, 1.01)
	elif e.phase == "release":
		# 五把粉先沿横向触地。前沿灰白，翻卷过后沉下的暗粉托住稍高的烟丝。
		var fan := _out(u * 3.0)
		var h := .29 if stage else .71
		v.puff(mark + UP * h * fan, (.41 + .53 * fan) if stage else (1.06 + 1.44 * fan),
			PEARL, .61 * _fade(u * 2.62), 1, u)
		for i in 7:
			var lag := .017 * i
			var t := maxf(.0, (u - lag) / (1.0 - lag))
			var swirl := sin(i * 2.39)
			var run := _out(t * 1.29)
			var d: Vector3 = v.axis(e.seed + i * TAU / 7.0 + t * (.39 + .17 * swirl))
			var drift := d.cross(UP)
			var width: float = .37 + .068 * swirl if stage else e.r * (.59 + .18 * swirl)
			var base: Vector3 = mark + d * run * width + e.side * ((i % 5 - 2) * scatter * (1.0 - run))
			if not stage:
				base = v.ground(base, .17 + .17 * run)
			var roll := t * (4.72 + .89 * swirl)
			var rise := run * (.64 + .38 * sin(roll)) + t * (.71 + .48 * sin(i * 5.11))
			var billow := base + UP * rise * (.42 if stage else 1.0)
			billow += (drift * sin(roll) - d * (.61 * (1.0 - cos(roll)))) * (.14 if stage else .53)
			var alpha := _fade(t, .46 + .1 * cos(i * 4.67))
			var fog := ash.lerp(PEARL, .17 * (1.0 - t))
			var tip := billow + drift * ((.18 + .12 * t) if stage else (.67 + .43 * t))
			tip += UP * ((.18 if stage else .4) * cos(roll)) - d * (.27 * run * t)
			v.puff(base, (.29 + .39 * run) if stage else (.91 + 1.42 * run), INK, .51 * alpha, 1, t)
			v.puff(billow, (.31 + .34 * run) if stage else (1.01 + 1.71 * run), fog, .49 * alpha, 1, t)
			v.ribbon(billow, tip, .24 if stage else .86, PEARL, .31 * alpha, 1, t)
			v.puff(base.lerp(billow, .48) + drift * (.092 if stage else .27), .47 if stage else 1.67, ash, .51 * alpha, 1, t)
			if stage:
				v.glow(base + drift * .091 + UP * .41 * sin(PI * t), .042, PEARL, .79 * alpha, 1.09)

func _sidestep(v, e, u: float) -> void:
	if e.phase == "cast":
		var heel: Vector3 = e.pos + e.side * .34 + UP * .1
		var toe: Vector3 = heel + e.dir * .41 - e.side * .31
		v.ribbon(heel, toe, .21, IRON, .91, 4, u)
		v.ribbon(toe, toe + e.dir * .77 + e.side * u * .54, .16, SKY, .86 * u, 6, u)
		v.line(e.left, e.left + e.side * .43 - e.dir * .27, .063, PEARL, u, 1.24)
	elif e.phase == "release":
		var distance: float = e.origin.distance_to(e.target)
		var a: Vector3 = e.origin + UP * .13
		var b: Vector3 = e.target + UP * .13
		var pivot := b
		# 战雾裁去起点时只留下落地的拧身，不能用衣袖向暗区倒推出一段路径。
		if distance > .01:
			var bend: Vector3 = e.side * minf(1.44, distance * .31)
			pivot = v.ground(e.origin.lerp(e.target, .41) + bend, .13)
			v.ribbon(a.lerp(pivot, _out(u)), pivot, .27, INK, .84 * _fade(u, .12), 4, u)
			v.ribbon(pivot.lerp(b, u * u), b, .21, SKY, .81 * _fade(u), 4, u)
		var push := _out(u * 3.0)
		var sink := sin(PI * push)
		v.puff(pivot + UP * .35 * u, .66 + .91 * u, DUST, .56 * _fade(u), 1, u)
		for s: float in [-1.0, 1.0]:
			var lift := UP * (1.09 + .26 * s)
			var flank: Vector3 = e.side * s * .51
			var root := pivot + lift + flank
			var dest := b + lift - flank - UP * (.17 * sink)
			# 肘侧先收，另一袖拖半拍，拧身下压后衣边才向上回弹。
			var arch := UP * (.34 + .07 * s + .16 * sink) + flank * (.63 + .17 * push)
			var tail := clampf(u * (1.0 + .12 * s), .0, .99)
			var tip := _bow(root, dest, arch, tail)
			var opacity := .69 * _fade(u, .19)
			for i in 10:
				var t := (i + .5) * .1
				var next := _bow(root, dest, arch, lerpf(tail, 1.0, (i + 1) * .1))
				var width := lerpf(.017, .26, smoothstep(.0, .66, t)) * (1.0 - .25 * smoothstep(.72, 1.0, t))
				v.ribbon(tip, next, width, PEARL, opacity * smoothstep(-.05, .63, t), 6, u)
				tip = next
		var elbow: Vector3 = e.target + UP * (1.21 - .17 * sink) + e.dir * .56
		var end: Vector3 = elbow + e.side * (.64 + 1.04 * push)
		v.ribbon(elbow - e.side * .64, end, .39, SKY, _fade(u * 1.87), 0, u)
		v.burst(elbow, e.side, 1.36, BONE, u, 4, 0)
		# 腾出一簇亮屑，把着地擦痕钉在真实落点，不跟着后续移动的角色走。
		var heel: Vector3 = b - UP * .067
		v.ribbon(heel, heel + (e.dir * .59 - e.side * .42) * push, .26, EARTH, .77 * _fade(u), 1, u)
		v.puff(heel + e.dir * (.31 * push) + UP * (.24 * u), .45 + .86 * push, DUST, .68 * _fade(u), 1, u)

func _hidden_sword(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var evade: bool = e.trigger == "evade"
	var struck: bool = e.trigger == "crit"
	# 青锋剑护手在模型纵轴的 -.249；握柄随肩拔出，刃尖绕腕转过，收剑时向下回摆。
	var pull := smoothstep(.0, .33, u) - smoothstep(.43, .91, u)
	var flick := sin(PI * minf(1.0, u * 2.29))
	var settle := maxf(.0, u - .37)
	var follow := exp(-9.0 * settle) * sin(22.0 * settle)
	var axis: Vector3 = (-e.side - UP * (.67 - .49 * flick + .19 * follow)).normalized()
	var seat: Vector3 = e.pos - e.dir * .37 + e.side * .257 + UP * 1.09
	var guard := seat - axis * (.49 * pull) + UP * (.074 * flick)
	var size := 1.43
	var blade := _frame(axis, e.dir, Vector3.ONE * size).rotated(axis, -.54 + .91 * flick + .31 * follow)
	var tip := guard + blade.z * .749
	var alpha := _fade(u, .55)
	v.prop("jian", guard + blade.z * .249, blade, INK, .91 * alpha)
	var edge := blade.x * .03
	var travel := _out(u * 2.07)
	var glint := guard.lerp(tip, travel) + edge * (1.0 - travel)
	v.line(guard.lerp(tip, maxf(.0, travel - .53)) + edge, glint, .051, PEARL, pull, 1.29)
	v.glow(glint, .19 + .082 * flick, PEARL, pull, 1.36)
	v.ribbon(guard, tip, .19, SOUL, .71 * pull, 0, u)
	if struck:
		# 命中瞬间锋线已过要害。刀口前段外送，末段追上后只留一缕短促的暗雾。
		var hit: Vector3 = e.target + UP * e.aim_height
		var cut: Vector3 = (e.side + UP * .64 + e.dir * .17).normalized()
		var lead := _out(u * 3.2)
		var root := hit - cut * (.52 - 1.32 * smoothstep(.013, .49, u))
		var point := hit + cut * (.19 + .87 * lead)
		var opacity := _fade(u * 1.74, .09)
		v.line(root, point, .073, PEARL, opacity, 1.42)
		v.ribbon(root - UP * .073, point, .18, SOUL, .78 * opacity, 0, u)
		v.puff(hit + cut * (.36 * lead) + UP * (.31 * u), .53 + .46 * lead, INK, .59 * _fade(u, .078), 4, u)
		Impact.chip(v, hit, cut * .56, u, "scale", .22, IRON, .27)
		return
	v.ribbon(seat, guard, .18, INK, .85 * pull, 4, u)
	if evade:
		# 残袖留在受击瞬间的原地。肘先收、袖口后甩，金边贴着衣料的末端翻面。
		var tuck := _out(u * 2.77)
		var whip := _out((u - .095) * 1.96)
		var turn := sin(PI * whip)
		var shoulder: Vector3 = e.origin + UP * (1.39 - .22 * tuck) + e.side * (.37 - .58 * tuck)
		var elbow: Vector3 = e.origin + UP * (.89 + .33 * turn) - e.side * (.21 + .54 * whip) - e.dir * .29
		var wrist: Vector3 = e.origin + UP * (.91 + .57 * turn - .29 * u * u) - e.side * (.76 + .47 * whip)
		var hem: Vector3 = wrist + e.dir * (.23 + .19 * turn) - UP * (.27 - .33 * turn)
		var shade := _fade(u, .18)
		v.ribbon(shoulder, elbow, .31, INK, .81 * shade, 6, u)
		v.ribbon(elbow, wrist, .34 + .08 * turn, SOUL, .72 * shade, 6, u)
		v.ribbon(elbow, hem, .23, INK, .76 * shade, 6, u)
		v.ribbon(wrist, hem, .072, BONE, .71 * shade, 0, u)

# 衣下卷起的叶片脱离上升的烟流，自转减慢，落地前只剩轻微摆动。
func _shed_leaf(v, p: Vector3, drift: Vector3, height: float, t: float, side: float,
		j: int, stage: bool, alpha: float) -> void:
	var age := clampf((t - .016 * j) / (.72 + .026 * j), .0, 1.0)
	var glide := age * (2.0 - age)
	var flutter := (8.9 + .64 * j) * glide
	var tangent := drift.cross(UP)
	var sway := sin(flutter + j) * sin(age * PI)
	var speed := .25 if stage else .81
	var rise := (.22 if stage else .53) * 4.0 * age * (1.0 - age)
	var place := p + drift * (speed * glide) + tangent * (.31 * speed * sway) + UP * (rise - height * age * age)
	var forward := (drift + tangent * (.31 * sway) + UP * (.57 * sway)).normalized()
	var frame := _frame(forward, UP, Vector3.ONE * (.216 if stage else .41))
	v.prop("leaf", place, frame.rotated(forward, side * (TAU * glide + .77 * sway)), IRON, alpha)

func _vanish(v, e, u: float) -> void:
	# 遁形之后只查施法瞬间的原点和朝向，不采样 e.pos、手骨或新的角色坐标。
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	var stage: bool = e.studio
	var t := .0 if cast else u
	var root: Vector3 = e.origin + UP * (.103 if stage else .12)
	var collapse := smoothstep(.086, .59, t)
	for s: float in [-1.0, 1.0]:
		var outward: Vector3 = e.side * s
		for j in 5:
			var q := clampf(u * 1.44 - j * .11, .0, 1.0) if cast else 1.0
			if q <= .005:
				continue
			var height := (.29 * j + .16) if stage else (.38 * j + .23)
			var rise := height * q + t * (.42 if stage else .73)
			var wrap := j * 1.03 + q * PI
			var az := wrap + s * (2.3 * t + .58 * sin(t * PI))
			var d: Vector3 = (e.side * cos(az) + e.dir * sin(az)) * s
			var foot: Vector3
			var curl: Vector3
			if stage:
				# 台面机位在双肩前，烟从身后卷上，给脸部和抬手动作留出空档。
				foot = root + outward * (.41 + (.47 + .13 * sin(az) + .13 * t) * q)
				foot += UP * rise - e.dir * (.29 + .23 * cos(az))
				curl = outward * .22 * cos(az) + e.dir * .21 * sin(az) + UP * .29
			else:
				foot = root + d * (.74 + .27 * sin(az) + .47 * t - .22 * collapse) + UP * rise
				curl = d.cross(UP) * s * .67 + UP * (.39 - .21 * collapse)
			var alpha := q * _fade(t, .31 + j * .07)
			var spread := .51 + .17 * t + .079 * cos(az) if stage else 1.19 + .82 * t
			v.puff(foot, spread, INK, (.64 if stage else .73) * alpha, 1, u)
			v.ribbon(foot, foot + curl, .21 if stage else .46, SOUL, (.71 if stage else .51) * alpha, 4, u)
			if not cast and j % 2 == 0:
				# 从烟影凝定那一刻起算每片叶的轨迹，不让落叶随烟团飘到高处。
				var drift: Vector3 = (e.side * cos(wrap) + e.dir * sin(wrap)) * s
				var start := root + drift * (.74 + .27 * sin(wrap))
				if stage:
					drift = outward
					start = root + outward * (.88 + .13 * sin(wrap)) - e.dir * (.29 + .23 * cos(wrap))
				_shed_leaf(v, start + UP * height, drift, height, t, s, j, stage, alpha)
		if not cast:
			# 衣领比下摆先塌下，左右错开一拍，原位置留一瞬空心人形。
			var follow := smoothstep(.044 + s * .041, .71 + s * .06, t)
			var shoulder := root + UP * (1.49 - .63 * collapse) + outward * (.37 - .14 * collapse)
			var hem: Vector3 = root + outward * (1.37 - .74 * follow) - e.dir * (.53 + .41 * follow)
			var lift: Vector3 = e.dir * .43 + UP * (.41 - .31 * follow)
			if stage:
				shoulder = root + UP * (1.42 - .51 * collapse) + outward * .31 - e.dir * .22
				hem = root + outward * (.84 - .32 * follow) - e.dir * (.19 + .23 * follow)
				lift = outward * .16 - e.dir * .17 + UP * .23
			else:
				hem = v.ground(hem, .12)
				var clasp:Vector3 = root + e.dir * .19 + UP * (1.36 - 1.24 * smoothstep(.07, .69, t))
				var loose := shoulder.lerp(clasp, .61) - UP * (.19 * sin(PI*t))
				v.cord(shoulder, loose, .039, GOLD, .81 * _fade(t,.37), t)
				v.cord(loose, clasp, .041, DUST, .81 * _fade(t,.37), t)
			_strand(v, shoulder, hem, lift, Vector2(t * follow, 1.0), .128 if stage else .32,
				INK, .79 * _fade(t), 6, t, 5 if stage else 4)

# 宣赞。蹄铁开口向后，蹄尖带弧，奔跑以走过的实距分步。
func _shoe(v, p: Vector3, d: Vector3, side: Vector3, radius: float, alpha: float, light: bool) -> void:
	if alpha < .01:
		return
	var prev := p - d * radius * .88 + side * radius * .87
	for j in 5:
		var az := j * PI / 3.0
		var q := p + (side * cos(az) + d * sin(az)) * radius
		if j == 4:
			q = p - d * radius * .88 - side * radius * .87
		v.ribbon(prev, q, radius * .46, GOLD if light else EARTH, alpha, 4, .61)
		if radius > .47:
			v.line(prev + UP * .02, q + UP * .02, radius * .086, BONE, .72 * alpha, .92)
		prev = q

func _hoof_stomp(v, e, u: float) -> void:
	for s: float in [-1.0, 1.0]:
		var p: Vector3 = v.ground(e.origin + e.dir * (.81 + .21 * s) + e.side * s * .76, .09)
		if e.phase == "cast":
			var raised: Vector3 = p - e.dir * u * .22 + UP * u * (.49 + .12 * s)
			_shoe(v, raised, e.dir, e.side, .48, .46 + .49 * u, true)
			v.puff(p, .57 + .43 * u, DUST, .52 * u, 1, u)
		elif e.phase == "release":
			var t := clampf((u - (.0 if s < .0 else .078)) * 1.09, .0, 1.0)
			var strike := _out(t * 11.42)
			var raised: Vector3 = p - e.dir * .22 * (1.0 - strike) + UP * (.49 + .12 * s) * (1.0 - strike)
			_shoe(v, raised, e.dir, e.side, .57, _fade(t, .69), false)
			v.puff(p + UP * .39 * t, .67 + 1.43 * _out(t * 2.0), DUST, strike * .66 * _fade(t), 1, t)
			for j in 3:
				var d: Vector3 = e.side * s * sin(.37 + j * 1.09) + e.dir * cos(.37 + j * 1.09)
				var end: Vector3 = v.ground(e.origin + d * e.r * .93, .08)
				var toe: Vector3 = p + d * .53
				var middle := toe.lerp(end, .44) + d.cross(UP) * .32 * s
				var tip := middle.lerp(end, _out(t * 2.62))
				var alpha := strike * _fade(t, .32)
				v.ribbon(toe, middle, .39, EARTH, .93 * alpha, 4, t)
				v.ribbon(middle, tip, .29, EARTH, .88 * alpha, 4, t)
				v.item("chunk", tip + UP * .71 * sin(PI * t), d, .43, DUST, alpha, t * 9.18)
				v.puff(middle + UP * t * .52, .84 + t * .77, DUST, .69 * alpha, 1, t)

# 冲刺时模型在两步之间插值。借双手中点修正鞍座和翼根的前后位置，
# 只在已走过的距离内回贴，蹄印与撞击仍用真实脚点。
func _dash_back(e, along: float) -> Vector3:
	if along < .01 or e.landed:
		return e.pos
	var grip: Vector3 = e.hand.lerp(e.left, .5)
	var lag: float = (e.pos - grip).dot(e.dir) + .23
	return e.pos - e.dir * clampf(lag, .0, minf(along, 1.45))

func _studio_horse_charge(v, e, u: float, cast: bool) -> void:
	var wind := float(e.fx.get("windup", .4))
	if cast or e.age <= wind:
		var prep: float = .48 * u if cast else .48 + .52 * smoothstep(.0, wind, e.age)
		for s: float in [-1.0, 1.0]:
			var hand: Vector3 = e.hand if s > .0 else e.left
			var cheek: Vector3 = e.pos + e.dir * (.93 - .14 * prep) + UP * 1.01 + e.side * s * .155
			_strand(v, hand, cheek, -UP * (.14 - .11 * prep), Vector2(.0, 1.0), .043, EARTH, .84, 6, prep, 3)
			var scratch: Vector3 = e.pos + e.dir * .37 + e.side * s * .26 + UP * .062
			var soil: Vector3 = scratch - e.dir * (.22 + .21 * cos(12.6 * prep + s))
			v.ribbon(scratch + e.dir * .18, soil, .11, EARTH, .87, 4, prep)
			v.puff(soil, .19 + .32 * prep, DUST, .64 * prep, 1, prep)
			v.puff(soil - e.dir * .35 + UP * .15, .43 + .17 * prep, EARTH, prep * .66, 1, prep)
			for j in 3:
				var p: Vector3 = scratch + e.dir * (j * .21 + prep * .14) + e.side * s * j * .072
				v.ribbon(p, p + e.dir * .19 - e.side * s * .09, .056, GOLD, prep * .73, 0, prep)
		return
	var along := _stride(e)
	if along < .04:
		return
	var alpha := _fade(u, .66)
	var beat := floori(along / .72)
	for j in 4:
		var index := beat - j
		if index < 0:
			break
		var s := 1.0 if index % 2 == 0 else -1.0
		var distance := (along - index * .72) * .65
		var t := clampf(distance / 1.48, .0, 1.0)
		var p: Vector3 = e.pos - e.dir * distance + e.side * s * .41 + UP * .068
		var dust: Vector3 = p - e.dir * t * .21 + UP * t * .57 + e.side * s * .19 * t
		v.puff(dust, .28 + t * .56, DUST if index % 3 else EARTH, .59 * alpha * _fade(t), 1, t)
		v.ribbon(p, dust, .19, EARTH, .57 * alpha * _fade(t), 1, t)
		if j < 2:
			_shoe(v, p, e.dir, e.side, .177, alpha * _fade(t), false)
	# 人物志为步姿，绸带扣在两侧腰封，向后顺髋下垂。远侧绸带不再扬到头盔上。
	var seat: Vector3 = e.pos - e.dir * .094 + UP * 1.187
	var settle := smoothstep(.0, .29, maxf(.0, e.age - e.span))
	for s: float in [-1.0, 1.0]:
		var outward: Vector3 = e.side * s
		var knot := seat + outward * .294
		var run := minf(along, 1.164 + .097 * s) * (1.0 - .25 * settle)
		var prev := knot
		v.prop("coin", knot, _frame(e.dir, outward, Vector3.ONE * .134), GOLD, alpha)
		for i in 9:
			var t := (i + 1.0) / 9.0
			var wave := along * 1.67 + settle * 2.31 + s * 1.26 - run * t * 4.32
			var flutter := smoothstep(.0, .53, t) * smoothstep(.0, .83, run)
			var spread := .21 * sin(t * 2.11) + .072 * t + .068 * sin(wave + .87) * flutter
			var lift := (.091 + .067 * t) * flutter * sin(wave) - (.38 + .127 * s) * run * t
			var p: Vector3 = knot - e.dir * run * t + outward * spread * minf(1.0, run)
			p += UP * (lift - .34 * settle * t * t)
			var width := (.129 + .022 * cos(wave)) * (1.0 - .85 * smoothstep(.56, 1.06, t))
			v.ribbon(prev, p, width, LACQUER, .92 * alpha * (1.0 - .77 * smoothstep(.67, 1.09, t)), 6, u)
			prev = p

func _horse_charge(v, e, u: float) -> void:
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	if e.studio:
		_studio_horse_charge(v, e, u, cast)
		return
	var wind := float(e.fx.get("windup", .4))
	var along := .0 if cast else _stride(e)
	if cast or e.age <= wind:
		var prep: float = .48 * u if cast else .48 + .52 * smoothstep(.0, wind, e.age)
		for s: float in [-1.0, 1.0]:
			var hand: Vector3 = e.hand if s < .0 else e.left
			var cheek: Vector3 = e.pos + e.dir * (1.47 - .18 * prep) + UP * 1.49 + e.side * s * .27
			_strand(v, hand, cheek, -UP * (.29 - .25 * prep), Vector2(.0, 1.0), .11, EARTH, .88, 6, prep, 3)
			var scratch:Vector3 = v.ground(e.origin + e.dir * .78 + e.side * s * .43, .11)
			var soil:Vector3 = v.ground(scratch - e.dir * (.41 + .41 * cos(12.6 * prep + s)), .12)
			v.ribbon(scratch + e.dir * .36, soil, .23, EARTH, .87, 4, prep)
			v.puff(soil, .43 + .75 * prep, DUST, .64 * prep, 1, prep)
			var spray: Vector3 = soil - e.dir * .83 + UP * .31
			v.puff(spray, .97 + .36 * prep, EARTH, prep * .76, 1, prep)
			for j in 3:
				var p: Vector3 = scratch + e.dir * (j * .67 + prep * .41) + e.side * s * j * .13
				v.ribbon(p, p + e.dir * .46 - e.side * s * .18, .14, GOLD, prep * .73, 0, prep)
		return
	if along < .04:
		return
	var alpha := _fade(u, .66)
	var beat := floori(along / 1.06)
	# 马停下后不续画新蹄印。已经扬起的尘仍有前一拍的惯性，不能悬在半空不动。
	var coast := maxf(.0, e.age - e.span)
	for j in 5:
		var index := beat - j
		if index < 0:
			break
		var s := 1.0 if index % 2 == 0 else -1.0
		var x := float(index) * 1.06
		var t := clampf((along - x) / 5.31 + coast * 2.81, .0, 1.0)
		var p: Vector3 = v.ground(e.origin + e.dir * x + e.side * s * .56, .14)
		var dust: Vector3 = p - e.dir * t * 1.06 + UP * t * 1.46 + e.side * s * .69 * t
		v.puff(dust, .59 + t * 1.76, DUST if index % 3 else EARTH, .72 * alpha * _fade(t), 1, t)
		v.ribbon(p, dust, .61, EARTH, .57 * alpha * _fade(t), 1, t)
		if j < 2:
			_shoe(v, p, e.dir, e.side, .34, alpha * _fade(t), false)
	var seat: Vector3 = _dash_back(e, along) - e.dir * .18 + UP * 1.48
	var settle := smoothstep(.0, .29, maxf(.0, e.age - e.span))
	for s: float in [-1.0, 1.0]:
		var outward: Vector3 = e.side * s
		var knot := seat + outward * .37
		var run := minf(along, (3.52 + .33 * s) * (1.0 - .36 * settle))
		var beat_phase := along * .72 + settle * 2.31 + s * 1.26
		var prev := knot
		v.prop("coin", knot, _frame(e.dir, outward, Vector3.ONE * .21), GOLD, alpha)
		# 起伏随里程从鞍扣传到绸尾，金线由同一绸面织边，止步后末梢下坠。
		for i in 9:
			var t := (i + 1.0) / 9.0
			var wave := beat_phase - run * t * 2.18
			var flutter := smoothstep(.0, .53, t) * smoothstep(.0, 1.35, run)
			var spread := .76 * sin(t * 2.11) + .24 * t + .19 * sin(wave + .87) * flutter
			var lift := .24 * sin(PI * t) + (.13 + .24 * t) * flutter * sin(wave) + .13 * s * t
			var p: Vector3 = knot - e.dir * run * t + outward * spread * minf(1.0, run)
			p += UP * (lift * (1.0 - .43 * settle) - .87 * settle * t * t)
			var width := (.31 + .047 * cos(wave)) * (1.0 - .85 * smoothstep(.56, 1.06, t))
			v.ribbon(prev, p, width, LACQUER, .93 * alpha * (1.0 - .77 * smoothstep(.67, 1.09, t)), 6, u)
			prev = p

func _studio_iron_recoil(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var strike: bool = e.trigger == "on_hit"
	var seat := _out(u * 4.15)
	var kick := sin(PI * minf(1.0, u * 2.23)) if strike else .0
	var chest: Vector3 = e.pos + UP * 1.32 + e.dir * (.97 - .23 * kick)
	for j in range(-1, 2):
		var d: Vector3 = e.dir.rotated(UP, j * .59)
		var p: Vector3 = chest - e.side * j * (.91 - .51 * seat) - e.dir * .13 * absf(j)
		var rivet := p + d * .13 + UP * .27
		v.prop("scale", p, _frame(-UP, d, Vector3(.87, .87, .91)), IRON, _fade(u, .58))
		v.ribbon(rivet, p + d * .13 - UP * .37, .17, GOLD, .69 * _fade(u, .27), 0, u)
		v.glow(rivet, .13, GOLD, _fade(u), 1.14)
		if strike:
			v.line(rivet, rivet + d * kick * .87 + UP * .24 * kick, .057, BONE, .87 * _fade(u), 1.37)
	if strike:
		var struck:Vector3 = e.target + UP * e.aim_height
		v.burst(struck, e.dir, 1.12, GOLD, u, 3, 0)
		Impact.chip(v, struck, e.dir * .54 + e.side * .43, u, "scale", .29, IRON)

func _iron_recoil(v, e, u: float) -> void:
	if e.studio:
		_studio_iron_recoil(v, e, u)
		return
	if e.phase != "passive":
		return
	var strike: bool = e.trigger == "on_hit"
	var seat := _out(u * 4.15)
	var kick := sin(PI * minf(1.0, u * 2.23)) if strike else .0
	var alpha := _fade(u, .58)
	# 取双手中点估计上身起伏。骑姿有马鞍的高度，步姿仍以实际双手为准。
	var grip: Vector3 = e.hand.lerp(e.left, .5)
	var mounted: bool = e.hero == "xuan_zan"
	var chest: Vector3 = e.pos.lerp(grip - e.dir * .36, .37)
	chest.y = e.pos.y + clampf(grip.y - e.pos.y + .136, 2.09 if mounted else 1.13, 2.48 if mounted else 1.56)
	for s: float in [-1.0, 1.0]:
		var out: Vector3 = e.side * s
		var shoulder: Vector3 = chest + out * (.83 - .23 * seat + .11 * kick) - e.dir * (.12 * kick)
		# 后甲从肩后滑入，外片绕铆钉向前扣。铜边勾出两道下垂尖角，保留中间的骑手剪影。
		for j in 2:
			var face: Vector3 = (out + e.dir * (-.46 if j == 0 else .59) + UP * .39).normalized()
			var fall: Vector3 = (-UP + out * (.24 + .36 * kick) + e.dir * (.15 - .43 * j)).normalized()
			var center: Vector3 = shoulder + e.dir * (-.31 + .49 * j - .19 * (1.0 - seat) * (1 - j))
			center += out * (.066 * j) + UP * (.055 - .11 * j)
			var frame := _frame(fall, face, Vector3(1.19, 1.06, .93 + .099 * j))
			v.prop("scale", center, frame, Color("263f54") if j == 0 else Color("40657b"), alpha)
			var peak := center + frame * Vector3(.0, .11, .427)
			for k: float in [-1.0, 1.0]:
				var edge := center + frame * Vector3(k * .259, .054, -.047)
				v.ribbon(edge, peak, .106, GOLD, .87 * alpha, 6, u)
			if j == 1:
				var pin := center + frame * Vector3(.0, .147, -.245)
				v.prop("coin", pin, _frame(fall, face, Vector3(.239, .52, .239)), GOLD, alpha)
				if strike:
					var flick: Vector3 = pin + (out * .44 + e.dir * .57 + UP * .13) * kick
					v.ribbon(pin, flick, .123, BONE, .78 * alpha, 0, u)
	if strike:
		var struck:Vector3 = e.target + UP * e.aim_height
		v.burst(struck, e.dir, 1.12, GOLD, u, 3, 0)
		Impact.chip(v, struck, e.dir * .54 + e.side * .43, u, "scale", .29, IRON)

func _cavalry_banner(v, hand: Vector3, pole: Vector3, roll: float, alpha: float) -> void:
	# 旗面延伸到 +.645，杆头最左为 -.055。器物按包围盒居中后，杆轴在局部 X=-.295。
	var frame := _frame(pole, UP, Vector3.ONE) * Basis(Vector3.BACK, roll)
	var center := hand + pole * 1.03 + frame.x * (.295 * 2.42)
	v.prop("banner", center, frame.scaled(Vector3.ONE * 2.42), GOLD, alpha)

func _studio_cavalry(v, e, u: float) -> void:
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	var press := .0 if cast else _out(u * 3.82)
	var alpha := .57 + .43 * u if cast else _fade(u, .58)
	var across: Vector3 = (e.side + e.dir * .49).normalized()
	var lift := .33 - .19 * u if cast else .14 - .37 * press
	var pole := (across + UP * lift + across.cross(UP) * .13).normalized()
	# 令旗从握刀手往刃外斜挑。让旗面随重力垂在刀下，旗杆和系带共用同一转轴。
	var twist := -.24 + .29 * u if cast else .05 + .23 * sin(10.0 * u) * _fade(u)
	var fall := (Vector3.DOWN + pole * pole.y).normalized().rotated(pole, twist)
	var frame := Basis(fall, pole.cross(fall), pole)
	var length := .968
	var center: Vector3 = e.hand + (pole * .394 + fall * .295) * length
	var top: Vector3 = e.hand + pole * (.779 * length)
	v.prop("banner", center, frame.scaled(Vector3.ONE * length), GOLD, alpha)
	for s: float in [-1.0, 1.0]:
		var tail := top + fall * (.58 + .19 * press + .094 * s) + pole * (.126 + s * .071)
		var curl := pole * .11 * sin(14.0 * u + s) + frame.y * .12 * s
		_strand(v, top, tail, curl, Vector2(.0, 1.0), .069, GOLD, .84 * (u if cast else _fade(u)), 6, u, 4)
		if cast:
			var p: Vector3 = e.pos + e.side * s * .71 + UP * .061
			_shoe(v, p, e.dir, e.side, .173, .67 * u, true)
	if cast:
		return
	for lane in range(-1, 2):
		var t := clampf((u - .061 * absf(lane)) * 1.08, .0, 1.0)
		var reach := 1.23 - .14 * absf(lane)
		var run := reach * 1.32 * smoothstep(.0, .91, t)
		var rail: Vector3 = e.origin + e.side * lane * .57 - e.dir * reach * .54
		var stride := .41
		var beat := floori(run / stride)
		for j in 3:
			var index := beat - j
			if index < 0:
				break
			var s := -1.0 if index % 2 else 1.0
			var lag := clampf((run - stride * index) / (stride * 3.0), .0, 1.0)
			var p: Vector3 = rail + e.dir * index * stride + e.side * s * .14 + UP * .066
			var ink := _fade(lag, .36) * _fade(t, .67) * smoothstep(.0, .09, t)
			if j == 0:
				_shoe(v, p, e.dir, e.side, .174, ink, true)
			var tail: Vector3 = p - e.dir * lag * .52 + UP * lag * .33 + e.side * s * lag * .21
			v.puff(tail, .34 + lag * .47, DUST, .57 * ink, 1, lag)
			v.ribbon(tail, p + e.dir * .133, .087, GOLD, .71 * ink, 6, lag)

func _cavalry(v, e, u: float) -> void:
	if e.studio:
		_studio_cavalry(v, e, u)
		return
	if e.phase == "cast":
		var d: Vector3 = (UP + e.dir * (.17 + .56 * u)).normalized()
		_cavalry_banner(v, e.hand, d, -.49 * u, .57 + .43 * u)
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = e.pos + e.side * s * 1.53 + UP * .1
			_shoe(v, p, e.dir, e.side, .41, .67 * u, true)
			v.ribbon(e.hand + d * 1.89, e.hand + d * 1.46 - e.dir + e.side * s * .33, .27, LACQUER, .81 * u, 6, u)
	elif e.phase == "release":
		var press := _out(u * 3.82)
		var staff: Vector3 = (UP * (1.0 - .42 * press) + e.dir * (.73 + .46 * press)).normalized()
		var top: Vector3 = e.hand + staff * 1.89
		_cavalry_banner(v, e.hand, staff, -.49 + .23 * press, _fade(u, .58))
		for s: float in [-1.0, 1.0]:
			var tail: Vector3 = top - e.dir * (1.15 + 2.61 * press) + e.side * s * .47
			_strand(v, top, tail, UP * .36 * sin(14.0 * u + s), Vector2(.0, 1.0), .23, GOLD, .84 * _fade(u), 6, u, 3)
		for lane in range(-1, 2):
			var t := clampf((u - .061 * absf(lane)) * 1.08, .0, 1.0)
			var side := lane * .42
			var reach: float = e.r * sqrt(1.0 - side * side)
			var run := reach * 1.32 * smoothstep(.0, .91, t)
			var rail: Vector3 = e.origin + e.side * side * e.r * .67 - e.dir * reach * .42
			var stride := maxf(.83, reach * .123)
			var beat := floori(run / stride)
			for j in 3:
				var index := beat - j
				if index < 0:
					break
				var s := -1.0 if index % 2 else 1.0
				var lag := clampf((run - stride * index) / (stride * 3.0), .0, 1.0)
				var p: Vector3 = v.ground(rail + e.dir * index * stride + e.side * s * .51, .12)
				var alpha := _fade(lag, .36) * _fade(t, .67) * smoothstep(.0, .09, t)
				if j == 0:
					_shoe(v, p, e.dir, e.side, .42, alpha, true)
				var tail: Vector3 = p - e.dir * lag * 1.28 + UP * lag * .84 + e.side * s * lag * .69
				v.puff(tail, .87 + lag * 1.66, DUST, .78 * alpha, 1, lag)
				v.ribbon(tail, p + e.dir * .36, .23, GOLD, .71 * alpha, 6, lag)

# 欧鹏。金翅的羽轴向外展开，回溯时连同甲鳞沿原先的立体轨迹逆向归位。
func _plunder(v, e, u: float) -> void:
	if e.phase == "cast":
		for i in range(-3, 4):
			var d: Vector3 = (e.dir + e.side * i * (.32 - .27 * u) + UP * (.73 - .51 * u)).normalized()
			var root: Vector3 = e.hand + e.side * i * .14
			v.item("feather", root + d * .55, d, 1.12, GOLD, .55 + .43 * u, i * .17)
			v.line(root, root + d * .94, .036, BONE, .67 * u, 1.26)
	elif e.phase == "release":
		for i in 7:
			var az: float = TAU * i / 7.0 + e.seed
			var t := clampf((u - .009 * i) * 1.06, .0, 1.0)
			var hit := _out(t * 5.19)
			var peel := smoothstep(.11, .93, t)
			var d: Vector3 = v.axis(az)
			var side := d.cross(UP)
			var bite: Vector3 = v.ground(e.target + d * e.r * (.19 + .091 * cos(i * 4.19)), .91 + .33 * cos(2.7 * i))
			var lift := UP * (.76 + .36 * sin(2.13 * i))
			var p: Vector3 = bite + d * e.r * .46 * (1.0 - hit) + lift * (1.0 - hit + 1.32 * peel)
			p += side * (sin(hit * PI) + 1.14 * peel) + d * peel * .52
			var blade := (-d + side * 1.13 * peel + UP * (1.52 * peel - .61)).normalized()
			var alpha := _fade(t, .62)
			v.item("feather", p - blade * .5, blade, 1.19, GOLD, alpha, .6 + peel * 6.4)
			v.line(p - blade * .86, p, .064, GOLD, .87 * alpha, 1.24)
			_strand(v, p - blade * 1.41, p, side * .42 - UP * .13, Vector2(.0, 1.0), .29, GOLD, .71 * alpha, 4, t, 2)
			if hit > .82:
				var fall := clampf((t - .084) * 1.53, .0, 1.0)
				var stop: Vector3 = v.ground(bite + d * 1.52 + side * .37, .085)
				var chip := _bow(bite, stop, lift, fall)
				var roll := lerpf(i * .53, TAU, fall * (2.0 - fall))
				v.item("scale", chip, side + UP * cos(11.0 * fall), .62, IRON, _fade(t, .78), roll)
				v.glow(bite, .37, BONE, _fade(fall * 3.68), 1.45)

func _skim(v, e, u: float) -> void:
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	var wind := float(e.fx.get("windup", .3))
	var age: float = .0 if cast else e.age
	var along := .0 if cast else _stride(e)
	var fold := .48 * u if cast else .48 + .52 * smoothstep(.0, wind, age)
	var dive := _out((age - wind) * 8.72)
	var recover := smoothstep(.68, .98, u) if not cast else .0
	if not cast and not e.studio:
		# 撞墙提前停下时就收翼，不等名义冲刺路程跑完。
		recover = smoothstep(.0, maxf(.06, e.duration - e.span), maxf(.0, age - e.span))
	var alpha := .47 + .53 * u if cast else _fade(u, .81)
	var spread := dive * (1.0 - .46 * recover)
	var spine: Vector3 = _dash_back(e, along) - e.dir * (.26 + .19 * spread) + UP * (1.22 - .28 * dive + .2 * recover)
	var stroke := along * .42 + recover * 1.71
	for s: float in [-1.0, 1.0]:
		var outward: Vector3 = e.side * s
		var shoulder := spine + outward * (.31 + .09 * spread)
		var beat := sin(stroke + .12 * s) * spread
		var wrist: Vector3 = shoulder + outward * (.51 + .87 * spread) - e.dir * (.32 + .42 * spread)
		wrist += UP * (.51 * fold - .59 * dive + .34 * recover + .09 * beat)
		var arch: Vector3 = UP * (.08 + .065 * spread) + e.dir * (.14 * spread - .07)
		# 翼根只露出细窄的前缘，腕节随着俯冲压低后掠，给肩背和双腿留出空隙。
		var previous := shoulder
		for j in 3:
			var joint := _bow(shoulder, wrist, arch, (j + 1.0) / 3.0)
			v.ribbon(previous, joint, .15 - .019 * j, Color("945324"), .87 * alpha, 6, u)
			previous = joint
		var wing_tip := wrist
		for i in 6:
			var t := (i + 1.0) / 6.0
			var root := _bow(shoulder, wrist, arch, t)
			var reach := .16 + .13 * t + spread * (.12 + .43 * t * t)
			var sweep := .48 + .35 * sin(PI * t) + .93 * t
			var edge := .058 * cos(2.71 * i) + .1 * spread * sin(stroke - 1.38 * t)
			var drop := lerpf(.41 + .36 * t, .12 + .19 * t, spread) - edge
			var axis: Vector3 = outward * reach - e.dir * (sweep + .067 * sin(3.83 * i)) - UP * drop
			var normal: Vector3 = UP + outward * (.35 - .22 * spread + .14 * t) - e.dir * edge
			var body := _frame(axis, normal, Vector3(1.29 + .31 * spread, .96, axis.length()))
			var tint := Color("402318").lerp(Color("804521"), t)
			v.prop("feather", root + axis * .5, body, tint, alpha * (.49 + .16 * t))
			# 顺着模型的翎管画金褐羽轴。短覆羽只叠在内翼，外侧保留分开的长羽尖。
			var base := root + body * Vector3(-.034, .036, .11)
			var end := root + body * Vector3(.05, .031, .86)
			v.ribbon(base, end, .14 - .027 * t, Color("a35d20"), .92 * alpha, 4, u)
			if i == 1 or i == 3:
				var covert: Vector3 = axis * .51 + outward * .1 + UP * .045
				var face := _frame(covert, normal, Vector3(1.07 + .21 * spread, .83, covert.length()))
				v.prop("feather", root + UP * .05 + covert * .5, face, Color("95511a"), .51 * alpha)
			if i == 5:
				wing_tip = root + axis + body.x * .08 - body.y * .025
		if along > .11:
			var tail: Vector3 = v.ground(wing_tip - e.dir * minf(along, 3.04) + outward * .31, .22)
			var curl := outward * (.35 + .1 * beat) + UP * (.14 + .09 * cos(stroke))
			var point := tail
			for j in 4:
				var t := (j + 1.0) / 4.0
				var next := _bow(tail, wing_tip, curl, t)
				var width := (.083 + .24 * sin(PI * t)) * smoothstep(.0, .37, t)
				v.ribbon(point, next, width, Color("72989a"), .63 * alpha * smoothstep(.0, .52, t), 4, u)
				point = next
			v.puff(tail, .57 + .62 * u, DUST, .47 * alpha, 1, u)
		if age <= wind:
			var p: Vector3 = e.origin + e.side * s * e.width * .4 + UP * .17
			var wake: Vector3 = p - e.dir * .66
			var face: Vector3 = p + e.dir * (.94 + fold * .89) - e.side * s * .91
			_strand(v, wake, face, e.side * s * .44 + UP * .23, Vector2(.0, 1.0), .39, SKY, .71 * fold, 4, fold, 4)

func _binary(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var core: Vector3 = e.target + UP * e.aim_height if e.trigger == "on_hit" else e.hand
	var a: Vector3 = core - e.dir * .48
	var b: Vector3 = core + e.dir * .71
	for s: float in [-1.0, 1.0]:
		var t := clampf((u - (.0 if s > .0 else .117)) * 1.23, .0, 1.0)
		var tint := GOLD if s > .0 else SKY
		var angle := t * TAU
		var offset: Vector3 = (e.side * cos(angle) + UP * sin(angle)) * (.59 * s * (1.0 - t))
		var p := a.lerp(b, t) + offset
		var alpha := _fade(u, .63)
		v.ribbon(a.lerp(b, maxf(.0, t - .28)) + offset * .78, p, .14, tint, alpha, 0, t)
		v.glow(p, .28 + .17 * sin(PI * t), tint, alpha, 1.43)
		v.item("feather", p, (e.dir + UP * cos(angle) - e.side * sin(angle)).normalized(), .48, tint, alpha * sin(PI * t), angle)
		v.line(p - UP * .23, p + UP * .23, .063, PEARL, alpha * sin(PI * t), 1.17)
	v.line(a.lerp(b, .53), b, .068, BONE, sin(u * PI) * smoothstep(.43, .81, u), 1.31)

func _studio_rewind(v, e, u: float) -> void:
	var cast: bool = e.phase == "cast"
	if not cast and e.phase != "release":
		return
	var center: Vector3 = e.pos + UP * 1.013
	var clock := .0 if cast else smoothstep(.0, .31, u) - smoothstep(.32, .79, u)
	var lock := .0 if cast else smoothstep(.63, .81, u)
	var alpha := .43 + .51 * u if cast else _fade(u, .84)
	var light := sin(PI * lock)
	var across: Vector3 = (e.side + e.dir * .49).normalized()
	var back := across.cross(UP)
	# 整圈甲鳞前低后高，近侧压在腰带以下。去程和倒流共用相同的八条轨道。
	for i in 8:
		var az := i * TAU / 8.0
		var turn := az + (1.67 * u if cast else 1.67 + clock * 3.97)
		var d := across * cos(turn) + back * sin(turn)
		var stem := d.cross(UP)
		var radius := .79 + (.31 * (1.0 - u) if cast else (.31 + .082 * sin(i * 3.73)) * clock)
		var wave := .39 * sin(turn) + .071 * sin(az) + .144 * sin(PI * clock)
		var p := center + d * radius + UP * wave
		if cast:
			v.item("feather", p + d * .09, stem, .377, GOLD, alpha, i * .38)
			v.line(p - stem * .12, p + stem * .18, .023, BONE, .83 * u, 1.18)
			continue
		var axis := (stem * (1.0 - lock) + UP * (.79 * lock + .27 * clock) - d * .23 * lock).normalized()
		v.item("feather", p + d * .09, axis, .377 + .103 * lock, GOLD, alpha, i * .38 + clock * TAU)
		var face := (-UP + stem * .59 * clock + d * .13).normalized()
		var armor := _frame(face, d, Vector3(.42, .41, .51)).rotated(face, clock * 4.36)
		v.prop("scale", p, armor, SKY, alpha * (.95 - .18 * clock))
		var drift := stem * (1.0 - lock) * sin(PI * clock) * (.35 if u < .32 else -.35)
		var halo := p + d * .116
		v.ribbon(halo + drift, halo, .129, SKY if u > .32 else GOLD, .84 * alpha, 7, u)
		v.ribbon(halo - UP * .18, halo + UP * .23, .084, SKY, .72 * alpha, 0, u)
		v.line(p + UP * .19, p - UP * .18, .031, PEARL, light, 1.31)
		v.glow(p, .17, BONE, light, 1.23)
	if cast:
		v.glow(e.hand, .124 + .061 * u, SKY, .81, 1.27)
	else:
		v.glow(center, .34, SKY, .83 * alpha * (.51 + .49 * light), 1.31)

func _rewind(v, e, u: float) -> void:
	if e.studio:
		_studio_rewind(v, e, u)
		return
	var center: Vector3 = e.pos + UP * 1.12
	if e.phase == "cast":
		for i in 8:
			var d: Vector3 = v.axis(i * TAU / 8.0 + 1.67 * u)
			var p := center + d * (1.31 - .39 * u) + UP * .27 * sin(i * TAU / 8.0)
			var stem := d.cross(UP)
			v.item("feather", p, stem, .84, GOLD, .43 + .51 * u, i * .38)
			v.line(p - stem * .22, p + stem * .38, .042, BONE, .83 * u, 1.18)
		v.glow(e.hand, .28 + .14 * u, SKY, .81, 1.37)
	elif e.phase == "release":
		# 时间参数先正向再反向，同一羽片和甲鳞都按同一个参数回到起点。
		var clock := smoothstep(.0, .31, u) - smoothstep(.32, .79, u)
		var lock := smoothstep(.63, .81, u)
		var alpha := _fade(u, .84)
		var light := sin(PI * lock)
		for i in 8:
			var az := i * TAU / 8.0
			var d: Vector3 = v.axis(az + 1.67 + clock * 3.97)
			var stem := d.cross(UP)
			var separation := 1.23 + .36 * sin(i * 3.73)
			var wave := .27 * sin(az) + (.51 + .29 * cos(az * 3.0)) * sin(clock * PI)
			var p := center + d * (.92 + separation * clock) + UP * wave
			var axis := (stem * (1.0 - lock) + UP * (.79 * lock + .27 * clock) - d * .23 * lock).normalized()
			v.item("feather", p + d * .13, axis, .87 + .39 * lock, GOLD, alpha, i * .38 + clock * TAU)
			var face := (-UP + stem * .59 * clock + d * .13).normalized()
			var armor := _frame(face, d, Vector3(1.27, 1.06, 1.39)).rotated(face, clock * 4.36)
			v.prop("scale", p, armor, SKY, alpha * (.95 - .18 * clock))
			var drift := stem * (1.0 - lock) * sin(PI * clock) * (1.25 if u < .32 else -1.25)
			var halo := p + d * .22
			v.ribbon(halo + drift, halo, .42, SKY if u > .32 else GOLD, .84 * alpha, 7, u)
			v.ribbon(halo - UP * .38, halo + UP * .57, .26, SKY, .72 * alpha, 0, u)
			v.line(p + UP * .43, p - UP * .39, .067, PEARL, light, 1.39)
			v.glow(p, .37, BONE, light, 1.26)
		v.glow(center, .86, SKY, .83 * alpha * (.51 + .49 * light), 1.42)
