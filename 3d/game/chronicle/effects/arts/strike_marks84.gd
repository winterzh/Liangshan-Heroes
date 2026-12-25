extends RefCounted
## 四册的接触细节只取施放那一步的可见结算点。点不会跟踪移出视野的单位，
## 也不再扫描半径或重算推退。受击以秒计，长时地火和眩晕交给各自的状态层。
const UP := Vector3.UP
const WHITE := Color("fff0cf")
const GOLD := Color("ffc968")
const INK := Color("30293f")
const RUST := Color("ac633e")
const JADE := Color("81ebbf")
const ICE := Color("ace7ff")
const ASH := Color("917569")
const PEARL := Color("deefff")
const VIOLET := Color("a48aea")
const BLOOD := Color("cc3323")
const FIRE := Color("ff722e")

static func high(e, i:int, fallback:float) -> float:
	return e.heights[i] if not e.studio and i < e.heights.size() else fallback

static func strength(e, i:int) -> float:
	# 用本次技能配置的实际跳跃系数调节冲击亮度，不改跳数或伤害。
	return clampf(pow(float(e.fx.get("falloff", .85)), i), .0, 1.)

static func stopped(e) -> float:
	# 撞墙会缩短冲程。余振从真实停步时刻起算，不使用预设的跑动距离。
	return clampf((e.age - e.span) / maxf(.001, e.duration - e.span), .0, 1.) if e.landed and not e.studio else .0

static func clipped(e) -> float:
	# 截掉的路程只影响轮转相位，绝不能作为可见拖尾、脚印或弹道的长度。
	return maxf(.0, e.lost_trail) if not e.studio else .0

static func draw(v, e) -> void:
	if e.phase != "release" or e.studio or e.points.is_empty() or e.age >= .48:
		return
	# 只有群体增益需要落在各接收者的身上。本人独享的临时强化跟随本人的动画。
	var aid:bool = e.kind in ["rally", "haste", "shield", "atkspeed"]
	if aid:
		if e.kind in ["shield", "atkspeed"] and not e.fx.get("allies", false):
			return
	elif e.kind not in ["smite", "knockback", "line_nuke", "sector_nuke", "debuff", "blink"]:
		return
	var span := .48 if aid else (.24 if e.kind == "knockback" else .34)
	if e.age >= span:
		return
	var t:float = e.age / span
	var a := 1. - smoothstep(.23, 1., t)
	var snap := 1. - (1. - t) * (1. - t) * (1. - t)
	var primary:Vector3 = e.origin if aid or e.kind == "sector_nuke" else e.target
	# 小队保留物件。大群只给前几个可见落点铆钉、鳞片等，其余留受力方向。
	var detail := 2 if v.mix > .4 else 4
	for i in mini(e.points.size(), 12):
		var at:Vector3 = e.points[i]
		var d:Vector3 = e.dir if e.kind == "line_nuke" else (at - primary).slide(UP)
		d = e.dir if d.length_squared() < .001 else d.normalized()
		var s := Vector3(-d.z, .0, d.x)
		var p := at + UP * high(e, i, 1.08)
		if i >= detail:
			if aid:
				var glint := p - UP * (.74 - 1.04 * snap) + s * .37
				v.ribbon(glint - UP * .43, glint, .14, e.color, a * .77, 6, t)
			elif t < .72:
				v.line(p - d * .41 - UP * .15, p + (d + UP * .36) * (.32 + .56 * snap), .057, e.color, a * (1. - t), 1.32)
			continue
		if e.kind == "knockback" and i < e.origins.size():
			# 只画真实可见的位移末段。迷雾切断路径时 origins[i] 与落点相等。
			var delta:Vector3 = at - e.origins[i]
			if delta.length_squared() > .04:
				var last := at + UP * .23
				v.ribbon(last - delta.limit_length(1.88) * (1. - t), last, .28 - .14 * t, e.color, .72 * a, 1, t)
		if i % 2:
			s = -s
		if aid:
			_grant(v, e.id, at, p, d, s, t, snap, a)
		else:
			_strike(v, e.id, at, p, d, s, t, snap, a)

# 纸符、甲片、刃口都用本作已有的立体物件池；不建粒子节点或新的材质。
static func _slip(v, p:Vector3, axis:Vector3, c:Color, t:float, a:float) -> void:
	var seam := p + axis * .29
	v.item("paper", p, axis, .59, c, a, .64 + t * 2.7)
	v.line(seam - axis * .52, seam, .042, GOLD, a * .87, 1.22)

static func _shiver(v, p:Vector3, axis:Vector3, c:Color, t:float, a:float) -> void:
	var edge := p + axis * (.47 + .32 * t)
	v.ribbon(p - axis * .63, edge, .17, c, a * .86, 0, t)
	v.line(p - axis * .39, edge, .045, PEARL, a * .83, 1.33)

static func _chip(v, key:String, p:Vector3, launch:Vector3, c:Color, t:float, a:float, size:float) -> void:
	var axis := (launch - UP * (1.78 * t)).normalized()
	var point := p + launch * t - UP * (.89 * t * t)
	v.item(key, point, axis, size * (1. - .31 * t), c, a, t * 7.)
	v.ribbon(point - axis * .28, point, size * .29, c, a * .81, 0, t)

static func _crimp(v, at:Vector3, d:Vector3, s:Vector3, c:Color, t:float, a:float) -> void:
	var foot := at + UP * .19
	var corner := foot - s * .31 + d * (.38 - .27 * t) + UP * (.24 * t)
	v.ribbon(foot - d * .5, corner, .15, c, a, 6, t)
	v.ribbon(corner, foot + s * .5 + UP * .26, .12, c, a, 6, t)

static func _lick(v, p:Vector3, drift:Vector3, c:Color, t:float, a:float) -> void:
	var wake := p + drift * .27 + UP * (.17 + .39 * t)
	var end := wake + drift * (.42 - .19 * t) + UP * (.46 + .27 * t)
	v.ribbon(p, wake, .33 - .14 * t, c, a, 3, t)
	v.ribbon(wake, end, .21 - .08 * t, c, a * .84, 3, t)
	v.line(wake, end.lerp(wake, .49), .063, GOLD, a, 1.38)

static func _bolt(v, start:Vector3, knee:Vector3, end:Vector3, c:Color, t:float, a:float) -> void:
	v.ribbon(start, knee, .173, c, a, 5, t)
	v.ribbon(knee, end, .132, c, a, 5, t)
	v.line(start, knee, .034, PEARL, a, 1.42)

static func _grant(v, id:String, at:Vector3, p:Vector3, d:Vector3, s:Vector3, t:float, snap:float, a:float) -> void:
	var rise := at.lerp(p, snap) + UP * (.17 + .35 * t)
	var heel := at + UP * .13
	var arm := p + s * (.54 - .21 * snap)
	var angle := t * 3.1
	var spiral := s * cos(angle) - d * sin(angle)
	match id:
		"xiao_rang_w":
			# 朱字随泉水翻上肩头。
			var page := rise + spiral * .45
			_slip(v, page, (UP - s * .48).normalized(), JADE, t, a)
			v.ribbon(heel + s * .41, page, .19, JADE, a, 2, t)
			v.glow(page + UP * .12, .21, PEARL, a)
		"xiao_rang_r":
			var brush := heel + s * .31 - d * (.74 * snap)
			v.ribbon(brush, arm, .159, INK, a, 4, t)
			v.line(brush + s * .046, arm, .053, GOLD, a, 1.34)
			v.ribbon(arm, arm + d * (.32 + .27 * snap) + UP * .36, .24 - .17 * t, GOLD, a, 0, t)
		"an_daoquan_w":
			# 护体到位时两枚金针错开，不把无减益的目标画成被解锁。
			for sign_v:float in [-1., 1.]:
				var pin := rise + s * (.72 - .34 * snap) * sign_v
				var axis := (UP - s * (.55 * sign_v)).normalized()
				v.item("needle", pin, axis, .78, PEARL, a, .37, 2.08)
				v.line(pin - axis * .23, pin + axis * .39, .052, JADE, a)
			v.glow(rise + d * .32, .34, JADE, a * .79)
		"huangfu_duan_r":
			var branch := rise + spiral * (.49 - .25 * t)
			v.ribbon(heel - d * .27, branch, .13, JADE, a * .84, 6, t)
			v.item("leaf", branch, UP + s * .68, .72, JADE, a, t)
			v.item("petal", branch - s * .24, UP - s, .58, WHITE, a, .37 + t)
			v.glow(branch, .27, GOLD, a * .72)
		"hou_jian_w":
			var stitch := rise + s * .32 + d * (.22 * sin(10. * t))
			v.item("needle", stitch, UP + d * .42, .67, PEARL, a, t, 2.21)
			v.ribbon(heel + s * .27, stitch, .125, JADE, a, 6, t)
			v.ribbon(rise - s * .39, stitch, .097, GOLD, a, 6, t)
		"song_qing_e":
			_lick(v, rise - UP * .41 + d * .31, s * .65, GOLD, t, a)
			v.item("petal", rise - spiral * .41, spiral + UP, .57, WHITE, a, angle)
		"song_qing_r":
			var promise := arm + UP * (.63 - .57 * snap)
			v.item("seal", promise, UP, .47, BLOOD, a, angle * .23)
			v.line(arm - s * .23, promise, .072, GOLD, a)
			v.ribbon(arm - d * .48, arm + d * .48, .17, GOLD, a * snap, 0, t)
		"shi_yong_r":
			var sun := rise + d * .36
			v.ribbon(heel + d * .36, sun + UP * .47, .31, GOLD, a, 0, t)
			v.glow(sun, .47, WHITE, a, 1.21)
			v.line(sun - s * .6, sun + s * .6, .058, GOLD, a * (1. - t), 1.35)
		"zou_run_e":
			# 零半径潜行只在本人原地脱下一截骨影，长脊的移动仍由主动画负责。
			var bone := heel - d * (.29 + .48 * snap) + s * .31 + UP * (.24 * sin(t * PI))
			v.item("vertebra", bone, UP + d * .56, .35, PEARL, a, t * 4.3)
			v.ribbon(bone, heel + s * .39, .171, JADE, a, 4, t)
		"zhu_gui_r":
			var pass_mark := rise - d * .38
			v.item("tablet", pass_mark, UP + s * .33, .6, RUST, a, t)
			v.ribbon(heel - d * .68, pass_mark, .21, VIOLET, a, 4, t)
			v.glow(pass_mark + UP * .19, .22, GOLD, a)
		"zhu_fu_e":
			var ink := rise + spiral * .44
			_slip(v, ink, spiral.cross(UP), INK, t, a)
			v.ribbon(heel + s * .32, ink, .27, INK, a * .91, 4, t)
			v.line(ink - d * .21, ink + d * .21, .046, JADE, a)
		"sun_xin_w":
			for sign_v:float in [-1., 1.]:
				var plate := p + s * sign_v * (.81 - .46 * snap) - UP * ((1. - snap) * .54)
				v.item("scale", plate, UP - d * .18, .69, ICE, a, .52 * sign_v)
				v.line(plate - UP * .26, plate + UP * .29, .047, ICE, a)
		"sun_erniang_e":
			var corner := rise + spiral * .45
			v.item("crystal", corner, UP + d * .56, .51, PEARL, a, t * .8)
			v.ribbon(heel + s * .49, corner, .38, ICE, a * .76, 7, t)
			v.ribbon(corner, arm + UP * .26, .21, PEARL, a * .85, 7, t)
		"wang_dingliu_w":
			var pole := arm + d * .41
			v.item("gear", pole, UP, .47, GOLD, a, -angle * 1.44)
			_bolt(v, pole - d * .81, pole - d * .21 + UP * .36, pole, ICE, t, a)
		"yu_baosi_e":
			var plume := heel + s * .34 - d * (.52 + .49 * snap)
			v.item("feather", plume, -d + UP * .29, .71, PEARL, a, t)
			v.ribbon(plume - d * .37, heel + s * .39 + UP * .24, .19, JADE, a, 6, t)
			v.ribbon(plume + s * .16, heel - s * .34, .116, ICE, a, 6, t)

static func _strike(v, id:String, at:Vector3, p:Vector3, d:Vector3, s:Vector3, t:float, snap:float, a:float) -> void:
	var heel := at + UP * .13
	var shoulder := p + s * .32
	var front := p - d * .3
	var kick := 4. * t * (1. - t)
	match id:
		# 书吏、医师和匠人。铁判封喉、金针封脉、甲片剥落分别落在不同高度。
		"xiao_rang_q":
			var pen := shoulder + d * (snap * .76 - .31)
			v.ribbon(front - s * .45, pen, .25 - t * .16, INK, a, 4, t)
			v.line(front - s * .36, pen, .049, GOLD, a, 1.32)
			v.puff(pen + s * (.27 * snap), .29, INK, a * .81, 4, t)
		"xiao_rang_e":
			var leaf := shoulder + d * (.27 + .96 * snap) + UP * (.48 * kick)
			_slip(v, leaf, (d + UP * (1. - t)).normalized(), WHITE, t, a)
			v.ribbon(heel, leaf, .158, GOLD, a, 0, t)
		"pei_xuan_q":
			var throat := front + UP * .23
			_slip(v, throat + s * .22, (s - UP * .28).normalized(), BLOOD, t, a)
			v.ribbon(throat - s * .44, throat + s * .44, .153, INK, a, 4, t)
			v.glow(throat, .19, BLOOD, a)
		"jiang_jing_w":
			_chip(v, "coin", shoulder, d * 1.27 + UP * 1.06, GOLD, t, a, .39)
			_chip(v, "coin", p - s * .21, -s * .81 + UP * .69, VIOLET, t, a, .34)
			v.glow(front, .31, WHITE, a * (1. - t), 1.19)
		"jiang_jing_e":
			for sign_v:float in [-1., 1.]:
				var bolt := heel + s * (.68 - .27 * snap) * sign_v
				v.item("crystal", bolt + UP * (.43 * snap), UP, .84 * snap, VIOLET, a, t * sign_v)
				v.line(bolt, p + s * .38 * sign_v, .043, ICE, a * .81)
		"an_daoquan_q":
			var axis := (d - UP * .27 + s * (.19 + .073 * sin(26. * t) * (1. - t))).normalized()
			var pin := shoulder - axis * .37
			v.item("needle", pin, axis, .86, PEARL, a, .33, 2.67)
			v.line(pin - axis * .34, shoulder, .044, JADE, a, 1.29)
			v.ribbon(shoulder, heel - d * .28, .114, JADE, a * .77, 6, t)
		"an_daoquan_r":
			_chip(v, "scale", shoulder, s * .81 + UP * .36, VIOLET, t, a, .53)
			v.ribbon(p - s * .51 - UP * .33, shoulder + UP * .34, .096, VIOLET, a, 6, t)
			v.ribbon(p + s * .51 - UP * .33, p - s * .38 + UP * .36, .132, JADE, a, 6, t)
		"huangfu_duan_q":
			_shiver(v, front, (s - UP * .61).normalized(), GOLD, t, a)
			_chip(v, "scale", shoulder, s * .71 + d * .39 + UP * .24, RUST, t, a, .46)
		"jin_dajian_q":
			var flash := front + UP * .31
			v.line(flash - s * .57, flash + s * .57, .069, PEARL, a * (1. - t), 1.6)
			v.glow(flash, .44 - .19 * t, WHITE, a, 1.23)
			v.ribbon(flash, flash + (UP - s) * (.28 + .54 * snap), .136, ICE, a * .76, 0, t)
		"jin_dajian_w":
			_chip(v, "link", shoulder, d * 1.26 + UP * 1.053, RUST, t, a, .39)
			_lick(v, front, d + s * .39, FIRE, t, a)
		"hou_jian_e":
			var nip := p + s * (.5 - .28 * snap)
			v.item("needle", nip, UP - d * .26, .7, PEARL, a, t, 1.94)
			v.ribbon(heel - d * .48, nip, .115, VIOLET, a, 6, t)
			v.ribbon(nip, heel + d * .51, .121, BLOOD, a, 6, t)
		"tao_zongwang_q":
			_chip(v, "scale", front - s * .28, -s * .68 + UP * .34, ASH, t, a, .5)
			var mud := heel + d * .4 + UP * (.17 * kick)
			v.ribbon(front, mud, .26, RUST, a, 2, t)
			v.puff(mud, .68, ASH, a * .79, 1, t)
		"song_qing_q":
			_slip(v, heel + s * .38 + UP * (.76 - .52 * snap), (s - UP).normalized(), GOLD, t, a)
			_crimp(v, at, d, -s, GOLD, t, a)
		"song_qing_w":
			_chip(v, "scale", front, -s * .85 + UP * .24, RUST, t, a, .57)
			var lip := shoulder + UP * .17
			v.item("seal", lip + UP * (.24 - .19 * snap), UP, .37, BLOOD, a, t)
			v.line(lip - s * .54, lip, .072, GOLD, a)
		"yue_he_q":
			# 击中处沿实际扇面方向反跳铁霰，不再从扇心重复开炮。
			var ricochet := shoulder + (d * 1.26 + s * .48) * t + UP * .45 * kick
			v.item("stone", ricochet, d, .24, ASH, a, t * 7.)
			v.line(ricochet - d * .31, ricochet, .054, GOLD, a, 1.39)
			v.puff(front, .57, FIRE, a * .76, 3, t)
		"yue_he_w":
			_chip(v, "chunk", heel + d * .41, d * 1.39 + UP * 1.36, RUST, t, a, .42)
			_lick(v, heel + s * .28, d, GOLD, t, a)
		# 雷、火、拳脚和枪术。让冲量从命中高度开始，避免整片地面一起发光。
		"bao_xu_q":
			var knee := shoulder + UP * (.31 + .13 * sin(t * 18.))
			_bolt(v, front - s * .37, knee, heel + d * .41, ICE, t, a)
			v.glow(knee, .24, ICE, a, 1.25)
		"bao_xu_r":
			var knee := heel + s * .51 + UP * (.21 + .29 * kick)
			_bolt(v, front, knee, heel - d * .42, Color("5089ff"), t, a)
			_crimp(v, at, -d, s, ICE, t, a)
		"fan_rui_w":
			var wisp := shoulder - d * (.8 * snap) + UP * (.67 * snap)
			_slip(v, wisp, (-d + UP).normalized(), VIOLET, t, a)
			v.ribbon(front - s * .18, wisp, .31, INK, a, 4, t)
			v.puff(wisp, .34, VIOLET, a * .86, 4, t)
		"fan_rui_e":
			for sign_v:float in [-1., 1.]:
				var post := p + s * sign_v * (.71 - .38 * snap)
				v.item("tablet", post, UP, .93, INK, a, .37 * sign_v)
				v.line(post - UP * .53, post + UP * .52, .049, VIOLET, a)
		"fan_rui_r":
			_lick(v, heel + d * .39, s * .71, VIOLET, t, a)
			v.ribbon(front, shoulder + UP * (.52 * t), .175, BLOOD, a, 3, t)
			v.puff(shoulder + UP * (.65 * t), .65, INK, a * .61, 1, t)
		"kong_ming_w":
			_lick(v, heel + s * .34, d, FIRE, t, a)
			v.glow(heel - s * .31 + UP * (.41 + .54 * t), .29, GOLD, a, 1.24)
			v.line(front, shoulder + UP * .31, .069, WHITE, a, 1.41)
		"kong_ming_e":
			var quill := shoulder + d * (1.37 * t) + UP * (.32 * kick)
			v.item("feather", quill, d - UP * .24, .72, GOLD, a, 4.1 * t)
			v.ribbon(front, quill, .22, FIRE, a, 3, t)
			v.line(quill - d * .59, quill, .053, WHITE, a, 1.37)
		"kong_ming_r":
			var crest := shoulder + (d + UP) * (.42 + .53 * snap)
			v.item("feather", crest, UP + d, .91, FIRE, a, t * 4.3)
			v.ribbon(front, crest, .293, GOLD, a, 3, t)
			v.glow(front, .48, WHITE, a * (1. - t), 1.24)
		"kong_liang_q":
			var lock := shoulder - UP * (.16 + .47 * t)
			v.item("link", lock, s + UP, .61, RUST, a, .39 + t)
			_lick(v, lock - s * .21, -s, FIRE, t, a)
		"kong_liang_w":
			_shiver(v, front, (s + UP * .63).normalized(), FIRE, t, a)
			_shiver(v, shoulder, (s - UP * .57).normalized(), BLOOD, t, a)
		"ma_lin_q":
			var tip := shoulder + d * (.33 + .27 * snap)
			v.line(front - d * .3, tip, .069, PEARL, a, 1.24)
			v.ribbon(tip, tip + s * .48 + UP * .17, .115, GOLD, a, 0, t)
			v.ribbon(front, front - s * .51 - UP * .24, .12, ICE, a, 0, t)
		"ma_lin_w":
			_shiver(v, front, s, GOLD, t, a)
			_chip(v, "chunk", heel + d * .36, d * 1.41 + UP * .93, ASH, t, a, .44)
		"chen_da_q":
			var drive := (UP + d * .32).normalized()
			var point := shoulder + drive * (.66 * snap)
			v.line(heel + s * .39, point, .057, WHITE, a, 1.23)
			v.ribbon(heel + s * .42, point, .19, PEARL, a, 0, t)
			_chip(v, "chunk", heel, -s * .81 + UP * 1.16, RUST, t, a, .34)
		"chen_da_w":
			var throat := front + UP * .25
			for sign_v:float in [-1., 1.]:
				var end := throat + s * sign_v * (.27 + .41 * snap) + UP * (.38 * t)
				v.ribbon(throat + s * sign_v * (.15 * snap), end, .144, ICE, a, 4, t)
				v.line(end, end + UP * .26, .043, WHITE, a)
		"chen_da_r":
			var tip := front + d * (.34 + .91 * snap)
			v.line(front - d * .47, tip, .066, PEARL, a, 1.27)
			v.ribbon(front - d * .69, tip, .31, INK, a, 4, t)
			_crimp(v, at, d, -s, ICE, t, a)
		"yang_chun_r":
			_chip(v, "stone", shoulder, s * .59 + UP * .19, ASH, t, a, .49)
			v.item("scale", front, UP, .69, ASH, a, .19)
			v.ribbon(heel + s * .33, front, .27, JADE, a * .74, 7, t)
		"zheng_tianshou_q":
			var shackle := p - d * .38 - UP * (.47 - .37 * snap)
			v.item("link", shackle, UP, .54, INK, a, t * 1.4)
			v.item("link", shackle + UP * .38, UP, .54, VIOLET, a, t * 1.4 + PI * .5)
			_crimp(v, at, d, s, VIOLET, t, a)
		"cao_zheng_q":
			_lick(v, front - s * .18, -d, VIOLET, t, a)
			_shiver(v, shoulder, (UP - s).normalized(), INK, t, a)
		"cao_zheng_w":
			_chip(v, "vertebra", shoulder, s * .79 + UP * .49, ASH, t, a, .44)
			_chip(v, "scale", front, -s * .64 + UP * .26, INK, t, a, .53)
		"song_wan_q":
			var spray := heel + d * (.28 + .59 * snap)
			v.puff(spray, .63, ASH, a * .81, 1, t)
			_chip(v, "stone", spray, d * .33 + UP * 1.33, RUST, t, a, .43)
			v.ribbon(spray, shoulder + UP * .35, .14, WHITE, a * .73, 1, t)
		"song_wan_r":
			_chip(v, "chunk", heel + s * .31, d * 1.24 + UP * 1.38, RUST, t, a, .6)
			v.ribbon(heel - s * .32, front + d * .81, .25, ASH, a, 1, t)
			v.line(heel - d * .39, heel + d * .81, .089, GOLD, a)

		# 关前力士与榜头。横扫把碎片甩向切线，冲拳和飞锤保留直线惯性。
		"du_qian_r":
			var crush := heel + d * .44
			v.ribbon(shoulder + UP * .71, crush, .28, GOLD, a, 1, t)
			v.puff(crush, .72, RUST, a * .73, 1, t)
			_chip(v, "link", p - s * .31, -s * .87 + UP * .66, GOLD, t, a, .41)
		"xue_yong_r":
			var tooth := heel + s * (.61 - .22 * snap)
			v.item("dagger", tooth + UP * .17, UP - s * .65, .76, ICE, a, t)
			_chip(v, "scale", shoulder, s * .87 + UP * .54, ICE, t, a, .48)
			v.ribbon(tooth, heel - s * .49, .123, VIOLET, a, 6, t)
		"xue_yong_e":
			_chip(v, "scale", shoulder, s * .84 + UP * .66, INK, t, a, .42)
			v.puff(heel + d * .36, .73, INK, a * .79, 1, t)
			_shiver(v, front, (s + UP * .32).normalized(), VIOLET, t, a)
		"li_zhong_r":
			_chip(v, "crystal", shoulder, d * 1.18 + UP * 1.63, ICE, t, a, .64)
			_shiver(v, front, (UP + d * .48).normalized(), ICE, t, a)
		"zhou_tong_q":
			var moon := front + UP * .51
			v.ribbon(moon - s * .47, moon + UP * .16, .198, ICE, a, 0, t)
			v.ribbon(moon + UP * .16, moon + s * .51 - UP * .27, .13, PEARL, a, 0, t)
			_chip(v, "petal", shoulder, s * .87 + UP * 1.06, WHITE, t, a, .49)
		"du_xing_q":
			var mask := shoulder - d * (.57 * snap) + UP * (.47 * t)
			_slip(v, mask, (-d + UP).normalized(), INK, t, a)
			v.ribbon(heel + s * .31, mask, .26, VIOLET, a, 4, t)
		"du_xing_w":
			var latch := front + s * (.61 - .32 * snap)
			v.item("link", latch, s - UP * .48, .49, GOLD, a, t * 1.36)
			v.line(latch - UP * .58, latch + UP * .54, .073, VIOLET, a)
			v.puff(latch, .46, INK, a * .76, 4, t)
		"du_xing_r":
			_chip(v, "crystal", shoulder, d * .61 + UP * .91, VIOLET, t, a, .6)
			_shiver(v, front, (s - UP * .93).normalized(), VIOLET, t, a)
			v.ribbon(shoulder, heel - s * .31, .086, INK, a, 4, t)
		"zou_yuan_q":
			var sprout := heel + s * .36
			v.item("bamboo", sprout + UP * (.42 * snap), UP + s * .12, .82 * snap, JADE, a, t)
			v.item("leaf", sprout + UP * (.73 * snap), s + UP, .53, JADE, a, -t)
			v.line(front, p + d * .28 - s * .38, .062, JADE, a)
		"cai_fu_q":
			_chip(v, "link", heel + s * .36, s * .64 + UP * 1.69, RUST, t, a, .48)
			v.ribbon(heel - s * .43, shoulder + UP * .37, .219, BLOOD, a, 1, t)
			v.line(heel - s * .51, heel + s * .6, .068, GOLD, a)
		"cai_fu_w":
			var seal := p + UP * (.74 - .56 * snap)
			v.item("seal", seal, UP + d * .26, .4, GOLD, a, t * .29)
			_bolt(v, seal, shoulder + s * .21, heel + d * .21, BLOOD, t, a)
		"cai_qing_q":
			var silk := shoulder + d * (.47 + .51 * snap) + UP * (.31 * kick)
			v.item("petal", silk, d + s * .39, .46, BLOOD, a, 5.1 * t)
			v.ribbon(front, silk, .181, BLOOD, a, 6, t)
			v.line(front - d * .57, silk, .049, GOLD, a, 1.37)
		"li_yun_w":
			var jaw := front + UP * .24
			for sign_v:float in [-1., 1.]:
				var fang := jaw + s * .38 * sign_v + UP * (.49 - .34 * snap)
				v.item("dagger", fang, -UP + s * sign_v * .23, .62, PEARL, a, t)
				v.ribbon(fang, jaw, .168, INK, a, 4, t)
		"jiao_ting_q":
			_chip(v, "chunk", front, d * 1.3 + UP * .79, ASH, t, a, .46)
			v.ribbon(heel, shoulder + d * (.61 * snap), .29, RUST, a, 1, t)
			v.puff(front, .61, ASH, a * .63, 1, t)
		"shi_yong_q":
			_shiver(v, front, s, GOLD, t, a)
			_chip(v, "chunk", shoulder, s * 1.36 + UP * .71, FIRE, t, a, .33)
		"shi_yong_w":
			_chip(v, "chunk", shoulder, d * 1.67 + UP * .48, RUST, t, a, .56)
			v.ribbon(front, front + d * (1.13 * snap), .194, GOLD, a, 3, t)
			v.line(heel, heel + d * .83, .059, GOLD, a)
		# 暗器、冰毒与偷袭。减速下沉到踝部，封口抬至颈肩。
		"bai_sheng_w":
			var weight := heel + s * .54 + UP * (.48 - .37 * snap)
			v.item("stone", weight, d, .31, ASH, a, t * 5.1)
			v.ribbon(weight, p - s * .43, .118, RUST, a, 6, t)
			v.ribbon(heel - s * .53, shoulder, .131, RUST, a, 6, t)
			v.puff(front, .48, ASH, a * .63, 1, t)
		"bai_sheng_r":
			_chip(v, "stone", shoulder, d * 1.77 + UP * .54, ASH, t, a, .39)
			v.line(front - d * .61, p + d * 1.36, .079, WHITE, a, 1.38)
			v.puff(front, .51, RUST, a * .61, 1, t)
		"bai_drug":
			var spill := heel + d * .33
			v.ribbon(front + UP * .13, spill, .27, Color("b1d16a"), a, 2, t)
			v.puff(spill, .63, Color("829b56"), a * .77, 2, t)
			_crimp(v, at, d, s, JADE, t, a)
		"zhu_gui_w":
			var root := heel - s * .46
			v.ribbon(front + UP * .29, root, .24, INK, a, 4, t)
			v.item("chunk", root + UP * (.43 - .36 * snap), -UP + s, .49, ASH, a, t * 2.8)
			_crimp(v, at, d, s, VIOLET, t, a)
		"zhu_fu_q":
			var speck := heel + d * (.84 * snap) - s * .29
			v.ribbon(front + UP * .3, speck, .31, INK, a, 4, t)
			v.line(front, speck, .055, VIOLET, a)
			v.puff(speck, .53, INK, a, 4, t)
		"zhu_fu_w":
			var mouth := front + UP * .27
			_slip(v, mouth - s * .25, (s + UP * .31).normalized(), INK, t, a)
			v.ribbon(mouth - s * .49, mouth + s * .49, .146, VIOLET, a, 4, t)
			v.ribbon(mouth + s * .42, heel + d * .29, .123, INK, a, 4, t)
		"li_li_q":
			var spirit := shoulder - d * (.77 * snap) + UP * (.48 * kick)
			v.item("coin", spirit, -d, .39, GOLD, a, t * 6.3)
			v.ribbon(front, spirit, .21, VIOLET, a, 4, t)
			v.puff(spirit, .44, INK, a * .63, 4, t)
		"li_li_w":
			var stamp := front + UP * (.39 - .26 * snap)
			v.item("seal", stamp, -d + UP * .29, .49, BLOOD, a, t * .24)
			v.glow(stamp, .28, GOLD, a)
			_chip(v, "scale", p - s * .3, -s * .71 + UP * .31, RUST, t, a, .59)
		"sun_xin_q":
			var mist := heel + d * .36
			v.ribbon(front, mist, .23, ICE, a, 1, t)
			v.puff(mist, .68, ICE, a * .67, 1, t)
			_crimp(v, at, d, s, PEARL, t, a)
		"gu_dasao_w":
			_chip(v, "leaf", heel + s * .26, d * .82 + UP * 1.84, JADE, t, a, .57)
			v.ribbon(front - s * .36, heel + s * .39, .18, JADE, a, 0, t)
			v.puff(heel, .54, ASH, a * .57, 1, t)
		"zhang_qing_cai_w":
			var leaf := shoulder + d * (.32 + .74 * t) - UP * (.83 * t * t)
			v.item("leaf", leaf, d - s * .29, .59, JADE, a, t * 4.3)
			v.ribbon(front, leaf, .26, Color("8cb451"), a, 4, t)
			v.puff(heel - s * .24, .41, JADE, a * .66, 1, t)
		"zhang_qing_cai_r":
			_chip(v, "petal", shoulder, s + UP * .89, Color("90ba65"), t, a, .54)
			v.puff(heel + d * .28, .72, Color("8ea345"), a * .76, 4, t)
			v.ribbon(heel - s * .33, front, .196, JADE, a, 2, t)
		"sun_erniang_w":
			_chip(v, "crystal", shoulder, s * .63 + UP * .61, ICE, t, a, .57)
			_chip(v, "crystal", front, -s * .83 + UP * .34, PEARL, t, a, .46)
			v.glow(front, .33, PEARL, a)
		"wang_dingliu_q":
			var shackle := heel + s * .42
			_bolt(v, shoulder, front - s * .38, shackle, ICE, t, a)
			v.item("link", shackle, s + UP * .31, .52, GOLD, a, t * 2.7)
		"wang_dingliu_e":
			var arc := shoulder + s * (.24 * snap) + UP * (.41 * kick)
			_bolt(v, front - s * .67, arc, p + d * .67, PEARL, t, a)
			v.item("dart", arc, s + UP * .24, .54, GOLD, a, 4.1 * t)
			v.glow(arc, .35, ICE, a)
		"shi_qian_q":
			var hitch := heel + d * .31
			v.item("link", hitch, UP - s, .42, RUST, a, t * .6)
			_crimp(v, at, d, s, RUST, t, a)
			v.ribbon(hitch, heel - d * .37, .127, INK, a, 6, t)
