extends RefCounted

## 野猪林、黄泥冈和沿途群雄。只消费当前演出阶段，所有落地物都从结算位置起算。
const BOOK := {
	"wu_yong_q": [.69, "青白智珠沿墨线穿行，纸签逐张翻起，重金签先坠，双尾收向珠心"],
	"wu_yong_w": [1.34, "扇底紫烟分六股贴地漫开，气流掀起纸符一角，封口随纸身翻转，风歇后沉回雾底"],
	"wu_yong_e": [.55, "双扇错拍翻背，闪避处的独羽左右摇摆，翻面后缓缓落下"],
	"wu_yong_r": [1.66, "铜印加速坠地，四路松链逐节绷直，震波传到锁头才溅出金屑"],
	"wu_fire": [1.19, "指间点燃密信，地面火舌扯起逐渐焦黑的纸片与上旋的余烬"],
	"chao_rally": [1.42, "令牌高举，七枚铜钱排成北斗，青金星火逐枚升起呼应聚义旗"],
	"liu_tang_q": [.74, "赤绦逐圈勒紧刀柄，翻腕带动刀环，两幅绸尾先后甩开垂落，暖光沿弯刃挑至刀尖"],
	"liu_tang_w": [.61, "朴刀贴腰横抡，冷锋暖尾紧随弯刃，扫过正前方才擦出铜火"],
	"liu_tang_e": [.49, "刀锋挑断横绷的绸带，两截断头背向抽回，金丝跟着绸边回卷、垂落"],
	"liu_tang_r": [.92, "朴刀过顶加速劈下，弯刃咬土，刀背回颤，硬土从着刃处向两侧崩起，触地翻平"],
	"liu_cleave": [.78, "朴刀反手贴地回扫，低刃卷起带泥的草叶和一线沙尘"],
	"yang_zhi_q": [.92, "压肩突进，肩甲拖出三道爪痕，双足错拍蹬开砂石，刹步时风尾卷回"],
	"yang_zhi_w": [1.08, "刀尖入土，刀背回颤，六道裂口逐段掀起岩层，石屑落地低弹扬尘"],
	"yang_zhi_e": [.44, "重刀以厚背斜压，刀面绕撞点翻回，铜火沿切面溅开，沉屑先坠"],
	"yang_zhi_r": [1.19, "重刃顺着甲缝劈落，系绳从铆孔回抽，两列札甲依次翻飞，触地弹平"],
	"dai_zong_q": [1.68, "朱绳系牢双胫甲马，脚步交替压出朱砂印，绸尾沿足迹起伏，刹步时松落"],
	"dai_zong_w": [.94, "前足压符，后足掀纸，两翼步风分三拍推开浮尘，符尾随足翻卷"],
	"dai_zong_e": [.46, "寻常附伤只在胫侧掠过短风，震晕时铜扣正面碰撞、翻回，四片符纸从扣边弹开"],
	"dai_zong_r": [1.07, "起步折符，落脚压出四股弯风。纸符从折痕分开，裂片错向飘落，余气卷身而上"],
	"dai_dash": [1.18, "双手放出甲马符令，数排朱纸顺风齐翻，翠色长风穿过队列"],
	"shi_xiu_q": [.71, "掷斧沿扇面倾斜翻滚，锋光紧追刃趾，斧刃咬土溅出铜火，木柄回颤"],
	"shi_xiu_w": [1.03, "斧刃擦地拉开六道沙脊，细砂贴靴卷至眼前，重砾脱离急风后低跳落地"],
	"shi_xiu_e": [.53, "短斧先压后撩，三击越追越紧，末击从前两道蓝白锋影间穿出"],
	"shi_xiu_r": [1.41, "双斧以斧背击鼓，鼓皮下压回弹，红绸随鼓浪外卷，四面旗从杆头到旗尾依次绷起"],
	"shi_xiu_path": [1.33, "掌中白杨枝翻出亮叶，金线沿手中纸图拐过叶影标记转折"],
	"lu_zhishen_q": [1.32, "禅杖坠地，地裂所过盘根逐节翻起，柳须绷直回弹，金青叶片离梢飘落"],
	"lu_zhishen_w": [1.21, "掌托金莲，穿绳念珠随转腕下垂，重珠带动珠圈绕回禅杖，离瓣慢半拍落下"],
	"lu_zhishen_e": [.53, "杖击处挤起月牙泥脊，厚岩翻起、薄片后飞，碎块触地翻平带起短尘"],
	"lu_zhishen_r": [1.58, "铜钟坠地，钟唇交替回摆，碎金声浪贴着地裂冲开，尘停瓣返，余音渐弱"],
	"lu_sweep": [.91, "浑铁禅杖贴腰横扫，弯月杖锋卷开落叶，赤色袈裟带回绕手腕"],
	"shi_en_q": [.68, "木棒横推急刹，棒头两端分开扫尘，冲力剥起木刺"],
	"shi_en_w": [.73, "换手抢握短棒，青绳绕棒身逐圈收紧，绳结扣住时棒梢弹出两道短影"],
	"shi_en_e": [.48, "前后错步擦出两道青色风痕，脚尘腾起，卷叶在身侧翻落"],
	"shi_en_r": [.98, "长棒两端反向掠地，推开的风压裹着碎木与沙土沿击退方向滚远"],
	"jiang_smash": [1.01, "右拳砸地左掌开风，四道指节重痕打进土面，扇状土块向外崩开"],
	"shi_spear": [.85, "马背画戟平挥，双月牙刃与戟尖分出三道冷锋，红缨滞后翻卷"],
}

const SLOT_NOTES := {
	"yan_shun": {
		"liu_tang_q": "从肩侧翻腕举刀，四道黑金虎纹先张后扣，锋光沿刀脊滑向刀尖",
		"liu_tang_w": "低位蓄刀，反手撩起三道间距分明的虎爪刃痕",
		"liu_tang_e": "两片虎牙状短刃夹向刀身，合口处闪过一线暖金",
	},
}

const Grip = preload("res://chronicle/ensemble/presence/grasp.gd")
const UP := Vector3.UP
const IVORY := Color("fff1c9")
const BRASS := Color("e9a04d")
const EMBER := Color("f9682d")
const CINNABAR := Color("b52d20")
const SOIL := Color("986247")
const DUST := Color("d3a874")
const STEEL := Color("92b8ce")
const SILVER := Color("e6f9ff")
const MINT := Color("9ce1c1")
const GOLD_LEAF := Color("e9c876")
const PLUM := Color("73549c")
const JADE := Color("4ec4c6")
const WIND := Color("85d7fc")

func draw(v, e, u: float) -> void:
	if e.id in ["lu_zhishen_q", "lu_zhishen_w", "lu_zhishen_r", "lu_sweep"] and (e.phase == "cast" or e.id == "lu_zhishen_w"):
		_staff_pose(v, e)
	elif e.phase == "release" and e.id in ["lu_zhishen_q", "lu_zhishen_r"] and e.age < .10:
		_staff_pose(v, e)
	if e.phase == "release" and not e.studio and not e.points.is_empty() and e.age < .48:
		match e.id:
			"chao_rally", "yang_zhi_q", "dai_zong_w", "dai_dash", "shi_xiu_r": _answer(v, e)
			"wu_yong_q", "wu_yong_w", "shi_xiu_w", "dai_zong_r": _seal_contact(v, e)
			"liu_tang_w", "liu_tang_r", "liu_cleave", "shi_xiu_q", "lu_sweep", "shi_spear": _cut_contact(v, e)
			"yang_zhi_w", "yang_zhi_r": _plate_contact(v, e)
			"shi_en_q", "shi_en_r", "jiang_smash": _bar_contact(v, e)
	match e.id:
		"wu_yong_q": _pearl(v, e, u)
		"wu_yong_w": _mist(v, e, u)
		"wu_yong_e": _vanish(v, e, u)
		"wu_yong_r": _shackle(v, e, u)
		"wu_fire": _fire_letter(v, e, u)
		"chao_rally": _dipper(v, e, u)
		"liu_tang_q": _red_grip(v, e, u)
		"liu_tang_w": _sabre(v, e, u)
		"liu_tang_e": _edge(v, e, u)
		"liu_tang_r": _heave(v, e, u)
		"liu_cleave": _low_cut(v, e, u)
		"yang_zhi_q": _leopard(v, e, u)
		"yang_zhi_w": _quarry(v, e, u)
		"yang_zhi_e": _spine(v, e, u)
		"yang_zhi_r": _plates(v, e, u)
		"dai_zong_q": _courier(v, e, u)
		"dai_zong_w": _stride(v, e, u)
		"dai_zong_e": _buckle(v, e, u)
		"dai_zong_r": _soul(v, e, u)
		"dai_dash": _march(v, e, u)
		"shi_xiu_q": _hurled_axe(v, e, u)
		"shi_xiu_w": _sandstorm(v, e, u)
		"shi_xiu_e": _frenzy(v, e, u)
		"shi_xiu_r": _blood_oath(v, e, u)
		"shi_xiu_path": _route(v, e, u)
		"lu_zhishen_q": _willow(v, e, u)
		"lu_zhishen_w": _beads(v, e, u)
		"lu_zhishen_e": _tremor(v, e, u)
		"lu_zhishen_r": _temple_bell(v, e, u)
		"lu_sweep": _iron_moon(v, e, u)
		"shi_en_q": _bar(v, e, u)
		"shi_en_w": _quick_grip(v, e, u)
		"shi_en_e": _sidestep(v, e, u)
		"shi_en_r": _shove(v, e, u)
		"jiang_smash": _knuckles(v, e, u)
		"shi_spear": _crescent(v, e, u)

func _dir(e, a: float) -> Vector3:
	return e.dir * cos(a) + e.side * sin(a)

func _fade(u: float, start := .56) -> float:
	return 1. - smoothstep(start, 1., u)

func _ease(u: float) -> float:
	var t := 1. - clampf(u, 0., 1.)
	return 1. - t * t * t

func _sign(i: int) -> float:
	return 1. if i % 2 == 0 else -1.

# 大小碎片共用落地后的矮跳。主抛物线和次抛物线在接地点共用零位。
func _hop(u: float) -> float:
	if u < .72:
		return 4. * (u / .72) * (1. - u / .72)
	var t := (u - .72) / .28
	return .51 * t * (1. - t)

# 笔触顺着轨迹逐段提交，连接处沿用前一段的纹理坐标。
func _stroke(v, a: Vector3, b: Vector3, c: Vector3, n: int, w0: float, w1: float, color: Color, alpha: float, mode: int, phase: float) -> void:
	if alpha < .006: return
	var last := a
	for j in range(1, n + 1):
		var t := float(j) / n
		var p := a.lerp(b, t).lerp(b.lerp(c, t), t)
		v.ribbon(last, p, lerpf(w0, w1, t), color, alpha, mode, phase)
		last = p

# 受术位置、视野与身高都取自本次结算。演武台、挥空、未生效时不添受击。
# 限制同屏的细部落笔，近身反馈不再全沿脚下铺大圈；相位锁在地面坐标上，
# 某一人消失不会改变旁边人身上的摆动方向。
func _contact_height(e, i: int) -> float:
	return e.heights[i] if i < e.heights.size() else 1.05

func _salt(p: Vector3) -> float:
	return fposmod(p.x * .721 + p.z * .391, 1.)

func _answer(v, e) -> void:
	for i in mini(4, e.points.size()):
		var base: Vector3 = e.points[i]
		if base.distance_squared_to(e.origin) < .09: continue
		var salt := _salt(base)
		var t := clampf(e.age / (.32 + .15 * salt), .0, 1.)
		if t >= 1.: continue
		var d: Vector3 = (base - e.origin).slide(UP).normalized()
		if d.is_zero_approx(): d = e.dir
		var side := d.cross(UP)
		var w := smoothstep(.0, .13, t) * _fade(t, .29)
		var push := _ease(t)
		match e.id:
			"chao_rally":
				# 七星印先从脚面升至腰际，响应的是受益者，北斗阵纹另绘。
				var coin := base + UP * (.19 + _contact_height(e, i) * push) + side * .41
				v.item("coin", coin, d, .38, BRASS, w, t * 4.13)
				v.ribbon(coin - UP * (.19 + .36 * push), coin, .149, MINT, w, 6, t)
			"yang_zhi_q":
				# 起步的两片青甲从各自肩侧向后掠起。
				var shoulder := base + UP * (_contact_height(e, i) * 1.22)
				for s: float in [-1., 1.]:
					var lower := shoulder + side * (.31 + .24 * push) * s
					var high := lower - d * (.24 + .57 * push) + UP * (.39 - .23 * t)
					v.ribbon(lower, high, .184, STEEL, w, 4, t)
			"dai_zong_w", "dai_dash":
				var sign_i := 1. if salt < .5 else -1.
				var ankle := base + UP * (.12 + .43 * push) + side * (.32 * sign_i)
				var draw := ankle - d * (.23 + .61 * push) + side * (.21 * sign_i)
				v.ribbon(ankle, draw, .17, WIND, w, 4, t)
				if e.id == "dai_dash":
					v.item("paper", draw, UP - d * push, .46, CINNABAR, w, 4.4 * t)
				else:
					v.line(ankle, ankle + d * .39, .043, MINT, w, 1.18)
			"shi_xiu_r":
				# 鼓震牵动腕上短绸，末梢比根部慢半拍落下。
				var wrist := base + UP * _contact_height(e, i) + side * .41
				var knot := wrist + d * (.17 + .36 * push) + UP * .31 * sin(PI * t)
				var tail := knot + d * (.16 + .31 * push) - UP * .19 * cos(t * 8.9)
				v.ribbon(wrist, knot, .136, CINNABAR, w, 6, t)
				v.ribbon(knot, tail, .099, EMBER, w, 6, t)

func _seal_contact(v, e) -> void:
	for i in mini(4, e.points.size()):
		var base: Vector3 = e.points[i]
		var salt := _salt(base)
		var t := clampf(e.age / (.35 + .11 * salt), .0, 1.)
		if t >= 1.: continue
		var drift: Vector3 = e.side * (1. if salt < .5 else -1.)
		var mark := base + UP * _contact_height(e, i)
		var w := _fade(t, .34)
		match e.id:
			"wu_yong_q":
				# 智珠贯阵时每道墨眼向外打开半扇，余墨连同纸签飘向穿行方向。
				var start: Vector3 = mark - e.dir * .29
				var end: Vector3 = mark + e.dir * (.21 + .87 * _ease(t)) + drift * (.29 * t)
				var curve := mark + drift * (.24 + .31 * t) + UP * (.26 - .41 * t)
				_stroke(v, start, curve, end, 3, .138, .043, JADE, w, 4, t)
				v.item("paper", end, drift + UP * cos(3.8 * t), .38, MINT, w, 6.3 * t)
			"wu_yong_w":
				# 封口只在肩侧出现，后续沉默图标仍由状态层管理。
				var knot := mark + drift * .29 + UP * (.18 + .19 * _ease(t))
				var gather := _ease(t * 2.61)
				var crossbar := drift * (.47 - .31 * gather)
				v.ribbon(knot - crossbar, knot + crossbar, .15, PLUM, w, 4, t)
				v.item("paper", knot, UP + drift * (.71 - .56 * gather), .38, GOLD_LEAF, w, .84 * gather)
			"dai_zong_r":
				# 夺魄只震到落点周围的敌人，冷色断符勒到脚踝，下落时顺势松开。
				var low := base + UP * (.16 + .27 * sin(PI * t))
				var span := .57 - .26 * sin(PI * t)
				var toe: Vector3 = low + e.dir * .31
				v.ribbon(low - drift * span, toe, .127, WIND, w, 6, t)
				v.ribbon(toe, low + drift * span, .093, MINT, w, 6, t)
				v.item("paper", toe, drift + UP * (.37 - .68 * t), .41, WIND, w, 3.9 * t)
			"shi_xiu_w":
				var face := mark + UP * (.18 + .51 * _ease(t))
				var end := face + drift * (.27 + .31 * t)
				v.ribbon(mark - drift * .49 - UP * .18, end, .23, DUST, .76 * w, 1, t)
				v.puff(end, .56 + .26 * t, SOIL, .53 * w, 1, t)

func _cut_contact(v, e) -> void:
	for i in mini(4, e.points.size()):
		var root: Vector3 = e.points[i]
		var salt := _salt(root)
		var t := clampf(e.age / (.27 + .12 * salt), .0, 1.)
		if t >= 1.: continue
		var n: Vector3 = (root - e.origin).slide(UP).normalized()
		if n.is_zero_approx(): n = e.dir
		var tangent := n.cross(UP)
		var w := _fade(t, .17)
		var at := root + UP * _contact_height(e, i)
		var edge := tangent
		var tint := BRASS
		match e.id:
			"liu_tang_w":
				edge = (tangent + UP * (.63 if e.hero == "yan_shun" else -.17)).normalized()
			"liu_tang_r":
				edge = (n * .47 - UP).normalized()
				tint = EMBER
			"liu_cleave":
				at.y = lerpf(root.y, at.y, .47)
				edge = (-tangent + UP * .25).normalized()
				tint = GOLD_LEAF
			"shi_xiu_q":
				edge = (n + tangent * .53 - UP * .44).normalized()
				tint = EMBER
			"lu_sweep":
				edge = (-tangent + UP * .34).normalized()
				tint = GOLD_LEAF
			"shi_spear":
				edge = (tangent - UP * .41).normalized()
				tint = STEEL
		var point := at + edge * (.16 + .41 * _ease(t))
		v.line(at - edge * .31, point, .063, SILVER, w, 1.29)
		var throw_dir := edge * (.71 + .54 * salt) + n * .47 + UP * 1.02
		var chip := at + throw_dir * t - UP * (1.39 * t * t)
		if chip.y < root.y + .07: continue
		v.ribbon(at.lerp(chip, .39 + .51 * t), chip, .129, tint, 1. - t, 0, t)
		if e.id == "lu_sweep" or e.id == "liu_cleave":
			v.item("leaf", chip, edge + UP * (.73 - 1.43 * t), .41, tint, 1. - t * t, t * 6.)
		else:
			v.line(chip, chip - (throw_dir - UP * (2.78 * t)) * .086, .047, tint, 1. - t * t, 1.16)

func _plate_contact(v, e) -> void:
	for i in mini(4, e.points.size()):
		var root: Vector3 = e.points[i]
		var salt := _salt(root)
		var t := clampf(e.age / (.37 + .09 * salt), .0, 1.)
		if t >= 1.: continue
		var d: Vector3 = (root - e.target).slide(UP).normalized()
		if d.is_zero_approx(): d = e.dir
		var w := _fade(t, .43)
		if e.id == "yang_zhi_w":
			var toe := root + UP * .086
			var dirt := toe + d * (.19 + .52 * _ease(t))
			v.ribbon(toe, dirt, .21, SOIL, w, 1, t)
			v.item("chunk", dirt + UP * (.37 * _hop(t)), d, .24, SOIL, w, _soil_roll(salt, 6.88, t))
		else:
			# 小札从受击位置脱开，铆绳先绷断，甲片绕长边翻面后才落地。
			var chest := root + UP * _contact_height(e, i)
			var plate := chest + d * (.21 + .69 * _ease(t))
			plate.y = lerpf(chest.y, root.y + .079, t * t) + .49 * sin(PI * t)
			var axis := d.cross(UP) + UP * (.93 - 1.64 * t)
			v.item("scale", plate, axis, .39, STEEL, _fade(t, .82), t * 8.9 + salt)
			if t < .37: v.cord(chest, plate, .054, BRASS, 1. - t / .37, t)

func _bar_contact(v, e) -> void:
	for i in mini(4, e.points.size()):
		var end: Vector3 = e.points[i]
		var start: Vector3 = e.origins[i] if i < e.origins.size() else end
		var salt := _salt(end)
		var t := clampf(e.age / (.27 + .14 * salt), .0, 1.)
		if t >= 1.: continue
		var d: Vector3 = (start - e.origin).slide(UP).normalized()
		if d.is_zero_approx(): d = e.dir
		var side := d.cross(UP)
		var w := _fade(t, .34)
		if e.id == "shi_en_r":
			# 取实际推开前后位置。若被关墙挡住，或去路在雾中，不猜测位移距离。
			var foot := end + UP * .076
			if start.distance_squared_to(end) < .01:
				v.puff(foot + UP * (.09 + .17 * t), .47, SOIL, .63 * w, 1, t)
				continue
			var heel := start.lerp(end, _ease(t)) + UP * .076
			v.ribbon(heel, foot, .41, SOIL, w, 1, t)
			v.puff(foot + UP * (.19 + .26 * t), .79, DUST, .61 * w, 1, t)
		else:
			var p := start + UP * _contact_height(e, i)
			var push := d * (.28 + .69 * _ease(t))
			if e.id == "shi_en_q":
				var sliver := p + push + side * (.41 * t) - UP * (.63 * t * t)
				v.item("chunk", sliver, side + UP * (.46 - 1.31 * t), .32, DUST, w, 7. * t, .39)
				v.line(p - side * .28, p + side * .28, .053, BRASS, w, 1.11)
			else:
				var sweat := p + push + UP * (.47 * sin(PI * t))
				v.ribbon(p - side * .37, p + side * .37, .26, DUST, .63 * w, 4, t)
				v.line(sweat, sweat - d * .17 + UP * (.13 * t), .044, SILVER, w, 1.14)

func _jewel(v, e, p: Vector3, size: float, turn: float, alpha: float) -> void:
	v.glow(p, size * 1.18, JADE, .69 * alpha, .98)
	v.glow(p + UP * (.044 * size), size * .61, SILVER, alpha, 1.37)
	for i in 2:
		var axis := (_dir(e, turn + i * PI * .5) + UP * (.37 * sin(turn + i * 1.57))).normalized()
		var across := UP.cross(axis).normalized().rotated(axis, _sign(i) * (.67 + .36 * sin(turn)))
		var ring := Basis(across * 1.47, axis.cross(across) * .82, axis)
		v.prop("link", p, ring.scaled_local(Vector3.ONE * size), BRASS if i else STEEL, alpha)
		v.glow(p + axis * size * .43, size * .14, IVORY if i else MINT, alpha, 1.12)

# 吴用。贯穿在结算帧已经生效，以纸签间断续的墨痕标清全程。珠子掠过时，签尾才依次翻起。
func _pearl(v, e, u: float) -> void:
	var scale := .46 if e.studio else 1.
	if e.phase == "cast":
		var palm: Vector3 = e.left + UP * .19 + e.dir * .16
		_jewel(v, e, palm, (.18 + .52 * u) * scale, 4. * u * u, u)
		for i in 3:
			var spoke := _dir(e, i * TAU / 3. - u * 2.)
			var q := palm + spoke * ((1.2 - .85 * u) * scale)
			v.item("paper", q, UP + spoke * (.51 - .42 * u), (.42 - .24 * u) * scale, MINT, u, i + u * 3.1)
		return
	if e.phase != "release": return
	var base: Vector3 = e.origin + UP * 1.08
	var tip: Vector3 = e.end + UP * 1.08
	# 直线法术的站位随释放锁定，八个坡面高度只采一次。相邻两段墨线共用
	# 中点，陡坡上也不断开。只写本次独立的显示记录，战场持久对象不借用。
	var path := PackedVector3Array()
	if not e.studio and e.kind == "line_nuke":
		if e.link.has("pearl_ground"):
			path = e.link.pearl_ground
		elif e.link.is_empty():
			path.append(base)
			for i in 8:
				path.append(v.ground(base.lerp(tip, .1 + .116 * i), 1.08))
			path.append(tip)
			e.link["pearl_ground"] = path
	# 行程只读珠子的释放时钟。停珠以后，尾风继续前行，避免在终点僵住。
	var t := clampf(e.age / .286, 0., 1.)
	var width_tail := 1. - smoothstep(.286, .352, e.age)
	var spine := base.lerp(tip, t)
	var tail := base.lerp(tip, maxf(.0, t - .39 * width_tail))
	if not e.studio and u < .51:
		spine = v.ground(spine, 1.08)
		tail = v.ground(tail, 1.08)
	var head: Vector3 = (e.left + UP * .19 + e.dir * .16).lerp(spine, _ease(t * 3.))
	var crowded: bool = not e.studio and v.mix > .42
	var width := maxf(.28, e.width * .45)
	if u < .51:
		var light := _fade(u / .51, .44)
		var diameter := lerpf(.70, 1.12 - .61 * u, smoothstep(.0, .089, u))
		_jewel(v, e, head, diameter * scale, 4. + 14. * u, light)
		if t > .01:
			# 两缕尾风异步拧转，尾端放松，靠近珠身时收窄。高度和横摆都从珠子的实际行程取相位。
			var count := 5 if crowded or e.studio else 7
			var spread := smoothstep(.0, .21, t) * width_tail
			for lane in 2:
				var k := _sign(1 - lane)
				var last := tail
				for j in count:
					var x := (j + 1.) / count
					var spin := x * 5.73 - t * 4.12 + k * .37
					var lift := sin(PI * x) * spread
					var twist: Vector3 = e.side * (.73 * width * cos(spin)) + UP * (.62 * scale * sin(spin))
					var next := tail.lerp(head, x) + twist * (k * lift)
					var gauge := (.094 + .28 * lift + .09 * x) * scale
					v.ribbon(last, next, gauge, JADE if k > 0. else GOLD_LEAF, light * (.32 + .59 * x), 6 if k < 0. else 4, t)
					last = next
	# 纸签在珠子穿过本段的那一拍才卷起。相邻两段共用同一墨点，
	# 冷色签顺风外扬，鎏金签更重，旋转一周后先翻面落下。
	var guide := _fade(u, .19)
	var curl_scale := .153 * scale
	for i in 8:
		if e.studio and (i == 1 or i == 3 or i == 5 or i == 6): continue
		var f := .1 + .116 * i
		var since: float = e.age - f * .286
		var brass := i % 3 == 0
		var k := clampf(since / (.379 if brass else .426), .0, 1.)
		if k >= 1.: continue
		var sign_i := _sign(i)
		var station := path[i + 1] if path.size() == 10 else base.lerp(tip, f)
		var bend: Vector3 = e.side * sign_i * width * (.16 + .087 * sin(i * 2.8)) + UP * (.137 * scale * cos(i * 3.3 + t))
		var hint := guide * (1. - smoothstep(.0, .26, k))
		if hint > .01:
			var lead := base.lerp(tip, .0 if i == 0 else f - .058)
			if path.size() == 10 and i > 0: lead = path[i].lerp(station, .5)
			var loop := station + bend
			v.ribbon(lead, loop, .29 * scale, JADE, .69 * hint, 4, u)
			if not crowded or i == 7:
				var end := base.lerp(tip, 1. if i == 7 else f + .058)
				if path.size() == 10 and i < 7: end = station.lerp(path[i + 2], .5)
				v.ribbon(loop, end, curl_scale, GOLD_LEAF if brass else MINT, .73 * hint, 4, u)
		if k <= .0: continue
		var unfold := smoothstep(.0, .14, k)
		var lateral := sign_i * width * (.16 + .83 * sin(k * 2.64))
		var lift := (1.23 - 2.06 * k) * k
		var paper: Vector3 = station + bend * (1. - unfold) + e.side * (lateral * unfold) + (UP * lift + e.dir * (.53 * _ease(k))) * scale
		var spin := k * (5.1 + .72 * cos(i * 2.8)) + .41 * i
		var tilt: Vector3 = UP * cos(spin) + e.dir * sin(spin) + e.side * (.23 * sign_i)
		var opacity := _fade(k) * (.37 + .63 * unfold)
		v.item("paper", paper, tilt, (.68 + .08 * sin(i * 2.1)) * scale, GOLD_LEAF if brass else MINT, opacity, i + k * 4.)
		if not crowded and k < .61:
			var curl: Vector3 = paper - e.dir * ((.87 - .67 * k) * scale) - bend
			v.ribbon(curl, paper - tilt * (.21 * scale), curl_scale, WIND, .72 * unfold * _fade(k / .61, .31), 4, k)

# 封口的一角先被气流托起。迎风翻面后纸身趋平，下沿不能穿过雾底。
func _mist_sheet(v, tip: Vector3, d: Vector3, side: Vector3, age: float, k: float, i: int, f: float, studio: bool, floor_y: float) -> void:
	var fall := smoothstep(.46 + .102 * k, .99, age)
	var turn := (4.18 + .73 * k) * age + .39 * i
	var span := (.31 + .083 * k) if studio else (.69 + .34 * k)
	var length := UP * cos(turn) + d * sin(turn)
	var broad := side.rotated(length, .23 * i - (.91 + .34 * k) * sin(1.72 * turn) * (1. - .76 * fall))
	var pivot := tip + UP * (.13 if studio else .24)
	pivot.y = lerpf(pivot.y, floor_y + .16 * span, fall)
	var p := pivot - length * (.22 * span) + side * (.19 * span * sin(turn) * fall)
	p.y = maxf(p.y, floor_y + span * (.5 * absf(length.y) + .17 * absf(broad.y)))
	v.prop("paper", p, Basis(broad, length.cross(broad), length).scaled(Vector3.ONE * span), Color("dfcbf9"), f)

func _mist(v, e, u: float) -> void:
	if e.phase == "cast":
		for i in 3:
			var spin := i * 2.13 - 1.67 * u
			var grip: Vector3 = e.hand + UP * .08
			var p := grip + _dir(e, spin) * (1.21 - .95 * u) - UP * (.68 - .37 * u - .17 * i)
			var turn := p.lerp(grip, .43) + _dir(e, spin - 1.48) * (.58 - .26 * u)
			_stroke(v, p, turn, grip, 3, .34 + .08 * i, .14, PLUM, .69 * u, 4, u)
			v.puff(p, .49 + i * .11, Color("b59bc7"), u * .54, 4, .61 * u + .15 * i)
		return
	if e.phase != "release": return
	if e.studio:
		_studio_mist(v, e, u)
		return
	# 扇风先贴地散开。各股沿不同的弯路前行，近地的暗雾先停，上层随同一阵风抬高。
	var wind := _dir(e, .59 + 3.72 * e.seed)
	var lift := _ease(u * 3.4)
	var center: Vector3 = e.origin
	v.puff(center + wind * (.16 + .62 * u) + UP * .61, 1.96 + 2.9 * lift, PLUM, .57 * _fade(u, .1), 4, u)
	for i in 6:
		var k := fposmod(.618034 * i + e.seed, 1.)
		var bend := sin(4.73 * i + 3.31 * k)
		var age := clampf((u - .062 * k) / (1. - .062 * k), 0., 1.)
		var push := _ease(age * (2.13 + 1.36 * k))
		var f := (.23 + .77 * smoothstep(0., .071, age)) * _fade(age, .26 + .24 * k)
		var phase := .38 * k + age * (.38 + .21 * k)
		var r: float = e.r * (.14 + (.57 + .21 * k) * push - .052 * age * age)
		var a: float = i * PI / 3. + .66 * e.seed + .21 * bend + .17 * lift
		var d := _dir(e, a)
		var side := _dir(e, a + PI * .5)
		var root: Vector3 = v.ground(center + (d * (.14 + .18 * k) - side * (.16 + .11 * bend)) * r, .19 + .21 * k)
		var front: Vector3 = v.ground(center + (d + side * (.14 * bend)) * r, .32 + .43 * k + .23 * age)
		var bow := root.lerp(front, .52) + side * (r * (.29 * bend - .14)) + UP * (.54 + .52 * cos(2.7 * i + 5.1 * age))
		var belly := root.lerp(bow, .5).lerp(bow.lerp(front, .5), .5)
		var breadth := 1.16 + r * (.18 + .052 * bend)
		var dusk := Color("472e67").lerp(PLUM, .21 + .74 * k)
		_stroke(v, root, bow, front, 3, breadth * .68, breadth, dusk, f * .49, 1, phase)
		v.puff(root + wind * age, breadth * (.95 + .37 * k), PLUM, .48 * f, 4, phase)
		v.puff(belly + UP * (.37 + .61 * age), breadth * 1.36, Color("9073b9"), .59 * f, 4, phase + .17 * (1. - age))
		v.puff(front, breadth * (1.28 - .39 * k), dusk, .63 * f, 1, .89 - .76 * phase)
		# 雾梢留出断口，符纸随上升气流翻面，雾散时纸片下坠。
		var gust := wind * (.36 + 1.58 * age) + side * (.64 * bend + .49 * sin(i + 5.1 * age))
		var tip := front + gust + UP * (.38 + (.77 + .87 * k) * sin(2.67 * age + .19))
		v.ribbon(belly.lerp(front, .61) + UP * .36, tip, .79 + .21 * breadth, Color("c6a5e5"), .37 * f, 1, phase)
		_mist_sheet(v, tip, d, side, age, k, i, f, false, front.y - (.32 + .43 * k + .23 * age) + .046)

# 雾在台沿分成六股。靠靴的雾薄而低，符纸在两翼翻高，露出羽扇和执扇的手。
func _studio_mist(v, e, u: float) -> void:
	var wind := _dir(e, .59 + 3.72 * e.seed)
	var lift := _ease(u * 3.4)
	var center: Vector3 = e.origin
	v.puff(center + wind * (.12 + .3 * u) + UP * .2, .82 + .68 * lift, PLUM, .47 * _fade(u, .1), 4, u)
	for i in 6:
		var k := fposmod(.618034 * i + e.seed, 1.)
		var age := clampf((u - .062 * k) / (1. - .062 * k), 0., 1.)
		var push := _ease(age * (2.13 + 1.36 * k))
		var f := (.23 + .77 * smoothstep(.0, .071, age)) * _fade(age, .26 + .24 * k)
		var phase := .38 * k + age * (.38 + .21 * k)
		var bend := sin(4.73 * i + 3.31 * k)
		var angle: float = i * PI / 3. + .66 * e.seed + .21 * bend + .17 * lift
		var d := _dir(e, angle)
		var side := _dir(e, angle + PI * .5)
		var flank := absf(sin(angle + .49))
		var span := .22 + (.73 + .21 * k) * push
		var root := center + (d * .36 - side * .22) * span + UP * .14
		var front := center + (d + side * (.091 * bend)) * span + UP * (.19 + .28 * flank)
		var bow := root.lerp(front, .52) - side * (.33 - .19 * bend) + UP * (.1 + .18 * flank)
		var breadth := .39 + .31 * flank
		var dusk := Color("472e67").lerp(PLUM, .21 + .74 * k)
		_stroke(v, root, bow, front, 4, breadth * .53, breadth, dusk, .64 * f, 1, phase)
		v.puff(root + wind * (.24 * age), .63, PLUM, .43 * f, 4, phase)
		v.puff(root.lerp(front, .67) + UP * (.13 * flank), breadth * 1.31, Color("9073b9"), .53 * f, 4, phase)
		v.puff(front, breadth * 1.24, dusk, .56 * f, 1, .89 - .76 * phase)
		var gust := side * (.19 * bend + .13 * sin(i + 5.1 * age)) + wind * (.067 + .09 * age)
		var rise := (.24 + .59 * flank * flank) * sin(2.67 * age + .19)
		var tip := front + gust + UP * (.094 + rise)
		_stroke(v, bow, front + UP * rise * .61, tip, 3, .27, .109, Color("c6a5e5"), .59 * f, 4, phase)
		_mist_sheet(v, tip, d, side, age, k, i, f, true, center.y + .03)

func _vanish(v, e, u: float) -> void:
	if e.phase != "passive": return
	# 虚扇留在闪避处。先手掠开，另一扇稍迟翻背，羽毛走一条缓沉的摆线。
	var drift: Vector3 = e.side * (1. if e.seed < .5 else -1.)
	var p: Vector3 = e.origin + UP * 1.24
	if e.trigger == "learn":
		# 习得时在掌中开扇，不凭空触发一次闪避。沿扇骨展开三枚羽签。
		var spread := _ease(u * 1.41)
		var hinge: Vector3 = e.left + e.dir * .17
		var alpha := smoothstep(.0, .14, u) * _fade(u, .57)
		for j in range(-1, 2):
			var rib: Vector3 = (UP + e.dir * .57 + e.side * (j * .84 * spread)).normalized()
			v.item("feather", hinge + rib * .31, rib, .67, MINT, alpha, .23 * j)
			v.line(hinge, hinge + rib * .49, .026, GOLD_LEAF, alpha, 1.14)
		return
	for i in 2:
		var t := (u - .108 * i) / (.69 + .05 * i)
		if t < .0 or t >= 1.: continue
		var sign_i := _sign(i)
		var sweep := _ease(t * 1.37)
		var vane := drift * sign_i
		var f := _fade(t, .17)
		var a: Vector3 = p + vane * (.13 + .85 * sweep) + UP * (.29 * sin(t * PI) - .17 * i)
		var axis: Vector3 = UP * (1. - .48 * t) + vane * (.33 + .62 * sweep) - e.dir * (.21 * t)
		v.item("fan", a, axis, .94, MINT, f * .64, sign_i * (.17 + t * 1.56))
		_stroke(v, a, a - e.dir * .51 + UP * (.66 - .39 * t), p, 3, .12, .39, JADE, .63 * f, 4, t)
	var swing := sin(8.8 * u)
	var flutter := cos(8.8 * u)
	var feather: Vector3 = e.origin + UP * (1.63 - 1.46 * u * u + .11 * swing) + drift * (.53 * swing * (1. - .76 * u))
	var plume: Vector3 = e.dir + drift * (.89 * flutter) + UP * (.51 * swing * (1. - u))
	v.item("feather", feather, plume, .97, SILVER, _fade(u, .8), .27 + 1.19 * swing)
	if u < .76:
		v.glow(feather, .38, MINT, .64 * _fade(u / .76), 1.)

const FORGED := Color("212a30")
const TEMPERED := Color("332d28")
const GILT := Color("996331")

# 环孔朝局部 Y，锻焊缝在 -X 侧。缩窄横截面，保留长轴的咬合量，隔几节在焊缝套一道金箍。
func _iron_link(v, a: Vector3, b: Vector3, roll: float, j: int, alpha: float) -> void:
	var pitch := a.distance_to(b)
	if pitch < .01: return
	var z := (b - a) / pitch
	var across := UP.cross(z).normalized()
	var x := across * cos(roll) + z.cross(across) * sin(roll)
	var y := z.cross(x)
	var p := (a + b) * .5
	var length := pitch * 1.48
	var width := length * .76
	var frame := Basis(x * width, y * width, z * length)
	v.prop("link", p, frame, FORGED if j % 2 else TEMPERED, alpha)
	if j % 5 == 1:
		var band := width * .239
		v.prop("coin", p - x * (.219 * width), Basis(x * band, z * band * 2.3, -y * band), GILT, alpha)

# 同一根锻链的微扭保持不变，近端先拉直，震动沿链腹滚向锁头。
const LINK_CANT := [
	0.00000, 0.06421, -0.07660, 0.02719, 0.04416, -0.07988, 0.05115, 0.01886, -0.07365, 0.06901, -0.00869,
	-0.05864, 0.07866, -0.03520, -0.03665, 0.07894, -0.05753, -0.01030, 0.06982, -0.07300, 0.01728, 0.05238
]

func _clank(t: float) -> float:
	if t <= .0 or t >= .96: return .0
	return sin(42. * t) * exp(-6. * t)

func _drag_chain(v, foot: Vector3, lock: Vector3, side: Vector3, count: int, loose: float, after: float, ring: float, alpha: float, scale: float) -> void:
	var low: Vector3 = v.ground(foot.lerp(lock, 1. / 3.))
	var high: Vector3 = v.ground(foot.lerp(lock, 2. / 3.))
	var bow := foot.distance_to(lock) * .076
	var last := foot + UP * ((.201 + .42 * loose + .105 * absf(ring)) * scale)
	var settled := after >= 1.08
	var interval := 1. / count
	for j in count:
		var x := (j + 1) * interval
		var s := x * 3.
		var floor_point: Vector3
		if s < 1.:
			floor_point = foot.lerp(low, s)
		elif s < 2.:
			floor_point = low.lerp(high, s - 1.)
		else:
			floor_point = high.lerp(lock, s - 2.)
		var point := floor_point + UP * (.201 * scale)
		var twist: float = (j % 2) * PI * .5 + LINK_CANT[j]
		if not settled:
			var belly := sin(PI * x)
			var wave := _clank(after - x * .12)
			var slack := (.42 - .09 * x - 1.29 * x * (1. - x)) * loose
			point += side * (belly * (bow * loose + .097 * wave * scale))
			point.y += (slack + (.105 + .08 * belly) * absf(wave)) * scale
			twist += .14 * wave
		_iron_link(v, last, point, twist, j, alpha)
		# 每一节被拉紧的瞬间，铜光抵达相应的咬合点，越过锁头便熄灭。
		var beat := (after - .12 * x) / .083
		if beat >= .0 and beat < 1. and j % 2 == 0:
			v.line(point - side * .091 * scale, point + side * .091 * scale, .043 * scale, GOLD_LEAF, sin(PI * beat), 1.22)
		last = point

# 印角挤出扁尘，碎土在印座外二次跳落，锁头处只溅短促的金屑。
func _seal_dust(v, at: Vector3, lock: Vector3, d: Vector3, side: Vector3, t: float) -> void:
	if t < .0 or t >= .46: return
	var k := t / .46
	var fade := _fade(k, .26)
	var spread := _ease(k)
	var corner := at + d * .48
	var dust := corner + d * (.15 + 1.27 * spread) + UP * (.102 + .19 * k)
	v.ribbon(corner + UP * .052, dust, .23 + .32 * k, SOIL, .53 * fade, 1, k)
	v.puff(dust, .47 + .99 * spread, DUST, .48 * fade, 1, k)
	for j in 2:
		var dir := d + side * (.36 if j else -.27)
		var piece := corner + dir * (.1 + spread * (.87 + .72 * j))
		piece.y += .069 + _hop(k) * (.293 + .26 * j)
		v.item("chunk", piece, dir + UP * cos(9. * k), .189 - .062 * j, SOIL, _fade(k, .81), k * (7. + 3. * j))
	# 冲量走完链长才会击响锁头。火屑尾迹与抛物线切向一致。
	if t <= .12: return
	var knock := (t - .12) / .34
	var ember := _fade(knock, .26)
	var fling := side * .81 - d * .63
	var grit := lock - d * (.15 + .43 * _ease(knock)) + UP * (.09 + .21 * knock)
	v.puff(grit, .58 + .65 * knock, DUST, .58 * ember, 1, knock)
	var spark := lock + fling * knock + UP * (.164 + 1.37 * knock * (1. - knock))
	v.line(spark, spark - (fling + UP * (1.37 - 2.74 * knock)) * minf(.143, knock), .029, GOLD_LEAF, ember, .92)

func _shackle(v, e, u: float) -> void:
	var close_up: bool = e.studio
	var size := .39 if close_up else 1.
	if e.phase == "cast":
		var focus: Vector3 = e.left.lerp(e.hand, .5) + UP * .35
		if close_up: focus += e.dir * .25 - UP * .43
		v.item("seal", focus, e.dir, .41 if close_up else .62, GILT, u, .1)
		for i in 4:
			var inward := _dir(e, i * PI * .5 + 1.4 * (1. - u))
			var q := focus + inward * ((.48 + .7 * (1. - u)) * (.61 if close_up else 1.))
			v.item("link", q, inward, .23 if close_up else .41, FORGED, u, i * PI * .5 + u)
			v.line(q, focus, .019, BRASS, .48 * u, .86)
		return
	if e.phase != "release": return
	var t: float = e.age
	var r: float = .73 if close_up else e.r
	# 近景将四锁置于台面左侧，仍以四个短链节交错咬合，避免只剩一只过大的链环。
	var at: Vector3 = e.origin.lerp(e.target, .49) + e.side * .61 if close_up else e.target
	var tension := clampf((t - .015) / .17, .0, 1.)
	var loose := 1. - tension * tension
	var after := t - .185
	var ring := _clank(after)
	var f := _fade(u, .68)
	var hub := at + UP * ((.181 + .42 * loose + .105 * absf(ring)) * size)
	var face: Basis = Basis(-e.side * .88, UP * .55, e.dir * .88).rotated(e.dir, .097 * ring).scaled_local(Vector3.ONE * size)
	v.prop("seal", hub, face, GILT, f)
	var count := 4 if close_up else clampi(roundi((r * .94 - .43) / .60), 1, LINK_CANT.size())
	var quake := _clank(after - .12)
	for i in 4:
		var d := _dir(e, PI * (.25 + .5 * i))
		var lateral := d.cross(UP) * _sign(i)
		var lock: Vector3 = v.ground(at + d * (r * .94))
		var eye := lock + UP * ((.201 + .33 * loose + .105 * absf(quake)) * size)
		v.item("tablet", eye + UP * (.13 if close_up else .078), UP + d * (.206 + .17 * loose + .19 * quake), 1.13 * size, GILT, f, .076 * ring)
		v.item("link", eye - d * (.038 * size), lateral, .55 * size, GILT, f, PI * .5)
		_drag_chain(v, at + d * (.43 * size), lock, lateral, count, loose, after, ring, f, size)
		if not close_up:
			_seal_dust(v, at, lock, d, lateral, after)
		elif after >= 0. and after < .46:
			var k := after / .46
			var dust := at + d * (.18 + .27 * _ease(k)) + UP * .064
			v.puff(dust, .26 + .23 * k, DUST, .48 * _fade(k, .26), 1, k)
			v.ribbon(hub, dust, .12, SOIL, .53 * _fade(k, .26), 1, k)
			for j in 2:
				var chip := dust + lateral * (_sign(j) * .086 * k) + UP * ((.13 + .094 * j) * _hop(k))
				v.item("chunk", chip, d + UP * cos(9. * k), .083 - .028 * j, SOIL, _fade(k, .81), k * (7. + 3. * j))
			if after > .12:
				var knock := (after - .12) / .34
				var fling := eye + (lateral * .19 - d * .21) * knock + UP * (.47 * knock * (1. - knock))
				v.ribbon(eye, fling, .054, GOLD_LEAF, .87 * _fade(knock), 0, knock)

func _fire_letter(v, e, u: float) -> void:
	if e.phase == "cast":
		# 火信由封蜡向手中烧蚀，明火贴着正在缩短的残纸，不穿过完整纸面。
		var root: Vector3 = e.left + UP * .13
		var burn := smoothstep(.26, 1., u)
		var axis: Vector3 = (e.dir + UP * (.094 + .36 * burn)).normalized()
		var length := .78 - .58 * burn
		var lit := root + axis * length
		var peel: Vector3 = e.side * .13 * sin(PI * burn)
		v.item("paper", root.lerp(lit, .5), axis, length, GOLD_LEAF.lerp(SOIL, burn), u, .27)
		v.ribbon(lit, lit + UP * (.16 + u * .51) + peel, .31, EMBER, u, 3, u)
		v.glow(lit, .28, IVORY, u, 1.32)
		v.line(e.hand, lit, .037, BRASS, u, .84)
		if burn > .0:
			var seal: Vector3 = lit + peel - UP * (.66 * burn * burn) + e.dir * (.51 * burn)
			v.item("coin", seal, e.dir, .159, CINNABAR, sin(PI * burn), burn * 5.34)
		return
	if e.phase != "release": return
	var f := _fade(u, .32)
	for i in 7:
		var a: float = i * 2.4 + e.seed
		var d := _dir(e, a)
		var p: Vector3 = v.ground(e.target + d * e.r * (.26 + .19 * (i % 3)), .12)
		var h := 1.29 + .39 * (i % 4)
		var gust := _dir(e, a + 1.71 + u * 1.58)
		var k := (.22 * (i % 3) + .56 * u)
		var q: Vector3 = p + UP * (h * (.42 + 1.2 * u)) + gust * (.49 + .62 * sin(i * 4. + u * 7.)) + e.dir * (.27 + .71 * u)
		v.ribbon(p, q, .83 + .19 * (i % 3), EMBER, f * .78, 3, k)
		v.puff(p + UP * .09, .84 + .37 * (i % 3), Color("663522"), f * .57, 1, k)
		var ash := q + gust * (.37 * u) + UP * (.35 * sin(i * 3. + 5. * u))
		v.item("paper", ash, d + UP * sin(11. * u + i), .72 - .61 * u, GOLD_LEAF.lerp(Color("352522"), _ease(u)), _fade(u), i + 6. * u)
		v.glow(ash - UP * .13, .31 - .18 * u, BRASS, f, 1.18)
		if i % 2 == 0:
			v.puff(q + UP * u, .66 + 1.65 * u, Color("704639"), .54 * _fade(u), 1, u)
			var spark := q + _dir(e, a + u * 6.) * (.19 + .51 * u) + UP * (.94 * u * u)
			v.line(spark, spark - UP * .19, .038, EMBER, _fade(u, .67), 1.29)

# 晁盖的聚义号令。斗柄朝向施法者身前，七星是阵纹，位置与实际单位无关。
const DIPPER := [
	Vector2(-.6, -.57), Vector2(-.81, -.15), Vector2(-.39, .13), Vector2(-.19, -.3),
	Vector2(.2, -.2), Vector2(.44, .15), Vector2(.8, .3),
]

func _dipper(v, e, u: float) -> void:
	var close_up: bool = e.studio
	if e.phase == "cast":
		var hand: Vector3 = e.hand + UP * .24
		v.item("tablet", hand, UP + e.dir * (.8 - .67 * u), .53 if close_up else .82, BRASS, u)
		for i in 7:
			var a: Vector2 = DIPPER[i]
			var p: Vector3 = hand + (e.dir * a.x + e.side * a.y + UP * .29) * (.64 if close_up else 1.)
			v.glow(p, .14 if close_up else .22, IVORY, smoothstep(.0, .29, u - i * .092), 1.36)
		return
	if e.phase != "release": return
	var f := _fade(u, .48)
	var flag: Vector3 = e.origin - e.dir * .69 + UP * (1.39 + .72 * _ease(u * 4.))
	if close_up:
		var left := _dir(e, 1.08)
		var back := _dir(e, 2.65)
		flag = e.origin - left * 1.28 + back * .63
		var pole := (UP + back * .067 + left * (.047 * sin(8. * u))).normalized()
		var gust := left + back * (.19 + .21 * sin(8. * u))
		_studio_standard(v, flag, pole, gust, 1.43 + .89 * _ease(u * 4.), 1.03, f, 8. * u)
	else:
		v.item("banner", flag, UP - e.dir * .11, 3.74, CINNABAR, f, .21 * sin(u * 8.))
	var previous: Vector3 = flag
	var start: Vector3 = flag
	var scale := .54 if close_up else 1.
	for i in 7:
		var a: Vector2 = DIPPER[i]
		var spot: Vector3 = e.origin + (e.dir * a.x + e.side * a.y) * e.r
		var p: Vector3 = v.ground(spot, .23 * scale)
		if i > 0: v.line(previous, p, .046 * scale, BRASS, .65 * f, .97)
		else: start = p
		if i == 3: v.line(p, start, .046 * scale, BRASS, .65 * f, .97)
		var surge := clampf((u - .055 * i) * 1.5, 0., 1.)
		var spark: Vector3 = p + UP * ((1.94 * surge + .16) * scale)
		v.item("coin", p, e.dir, (.61 - .21 * surge) * scale, BRASS, f, .19 * sin(i + u * 8.))
		v.glow(p, (.81 - .42 * surge) * scale, IVORY, f, 1.12)
		v.glow(spark, .59 * scale, MINT, _fade(surge) * f, 1.33)
		v.ribbon(p, spark, .6 * scale, MINT, .62 * _fade(surge) * f, 6, surge)
		v.puff(spark, (1.04 - .37 * surge) * scale, GOLD_LEAF, .74 * f, 0, surge)
		previous = p

# 单刃的 +X 必须跟着切入方向走，竖劈时也保留刀面，避免模型绕轴翻面。
func _bladed(v, key: String, center: Vector3, tip: Vector3, edge: Vector3, size: float, tint: Color, alpha: float) -> void:
	var z := tip.normalized()
	var y := z.cross(edge).normalized()
	if y.is_zero_approx(): return
	v.prop(key, center, Basis(y.cross(z), y, z).scaled(Vector3.ONE * size), tint, alpha)

# 刘唐。热赤刀绦、冷口朴刀和粗土，抢攻的绞紧与重劈的进步分开处理。
func _blade_gleam(heel: Vector3, belly: Vector3, bow: Vector3, tip: Vector3, run: float) -> Vector3:
	if run < .66: return heel.lerp(belly, run / .66)
	var t := (run - .66) / .34
	return belly.lerp(bow, t).lerp(bow.lerp(tip, t), t)

func _scarlet_silk(v, e, h: Vector3, d: Vector3, ready: bool, u: float, f: float) -> void:
	# 从刀环到两段绸尾逐节滞后，抬腕先扯直近段，再把波峰甩到末梢。
	var knot := h - d * .284
	var beat := u * .34 if ready else .34 + .73 * u
	var pull := smoothstep(.04, .52, beat)
	# 戒环扣住绦首，转腕时绕刀柄摆动，惯性由紧绷的两股绸线带走。
	var recoil := .0 if ready else sin(16.7 * u) * exp(-4.7 * u)
	var eye: Vector3 = -d + e.side * (.34 * recoil) + UP * (.19 * recoil)
	v.item("link", knot, eye, .29, BRASS, f, .29 + .71 * pull + recoil)
	v.puff(knot, .27, CINNABAR, f, 6, beat)
	for i in 2:
		var side := _sign(i)
		var last := knot
		var shade := Color("a71619") if i == 0 else Color("ed4621")
		for j in 8:
			var k := (j + 1.) / 8.
			var phase := 10.6 * beat - 4.7 * k - .81 * i
			var sag := .0 if ready else smoothstep(.27 + .22 * k + .063 * i, .96, u)
			var snap := sin(phase) * (.13 + .22 * k) * (1. - .68 * sag)
			var length := (1.22 + .81 * pull - .28 * i - .34 * sag) * k
			var sweep := k * (.63 + side * .28 + .34 * cos(phase)) + .37 * sin(PI * k)
			var rise := k * (.84 + .27 * side + snap) - k * k * (1.21 - .63 * pull + .71 * sag)
			var p: Vector3 = knot - e.dir * length + e.side * sweep + UP * rise
			var width := (.42 - .092 * i) * (.68 + .24 * sin(PI * k) + .15 * cos(phase))
			v.ribbon(last, p, width, shade, f, 6, beat)
			last = p
	if ready: return
	# 加宽刀腹，留出深色刀背。沿真实刃弧擦过的亮点只在末段挑起。
	var edge: Vector3 = d.cross(e.side).rotated(d, -.53 + .84 * sin(9.2 * u) * exp(-3.7 * u))
	var center := h + d * .62
	v.prop("dao", center, Basis(edge * 2.59, d.cross(edge) * 1.98, d * 1.98), BRASS, f * .84)
	var heel := center - d * .34 + edge * .087
	var belly := center + d * .59 + edge * .11
	var tip := center + d * .99 - edge * .202
	var run := smoothstep(.0, .54, u * u * 1.7)
	var bow := center + d * .84 + edge * .088
	var flare := _blade_gleam(heel, belly, bow, tip, run)
	v.ribbon(heel, belly, .106, EMBER, f * .88, 0, u)
	_stroke(v, belly, bow, tip, 3, .11, .044, IVORY, f * .88, 0, u)
	v.glow(flare, .26, IVORY, f, 1.22)
	v.line(flare - e.side * .14, flare + e.side * .14, .03, GOLD_LEAF, f, 1.08)

func _red_grip(v, e, u: float) -> void:
	if e.hero == "yan_shun":
		_tiger_grip(v, e, u)
		return
	var ready: bool = e.phase == "cast"
	if not ready and e.phase != "release": return
	var tight := u if ready else 1.
	var f := u if ready else _fade(u)
	var d: Vector3 = (e.dir + UP * (.43 + .43 * tight)).normalized()
	if not e.studio:
		var flick := .0 if ready else sin(11. * u) * exp(-3.1 * u)
		d = (e.dir + UP * (.32 + .21 * tight + .37 * flick)).normalized()
	var n: Vector3 = d.cross(e.side)
	var h: Vector3 = e.hand
	var prev: Vector3 = h - d * .26
	for i in 10:
		var x := float(i) / 9.
		var taut := smoothstep(.28 * x, .62 + .38 * x, tight)
		var a := (x + .17 * taut) * 3.7 * PI
		var grip := .82 if e.studio else 1.
		var p: Vector3 = h + (d * (.36 * x - .18) + (e.side * sin(a) + n * cos(a)) * (.29 - .22 * taut)) * grip
		if i > 0: v.ribbon(prev, p, .084 if e.studio else .114, CINNABAR, f, 6, x)
		prev = p
	if not e.studio:
		_scarlet_silk(v, e, h, d, ready, u, f)
		if ready: v.glow(prev, .24, BRASS, u, 1.06)
		return
	if ready:
		v.glow(prev, .39, BRASS, u, 1.18)
		return
	_bladed(v, "dao", h + d * .51, d, -n, 1.65, BRASS, f * .65)
	var tip := h + d * 1.335 + n * .13
	var blade: Vector3 = h + d * .21 - n * .052
	var belly := h + d * 1.018 - n * .071
	var run := smoothstep(.0, .54, u * u * 1.7)
	var flare := _blade_gleam(blade, belly, h + d * 1.2 - n * .04, tip, run)
	v.ribbon(blade, belly, .18, EMBER, f * .72, 0, u)
	v.glow(flare, .49, IVORY, f, 1.41)
	v.line(flare - e.side * .25, flare + e.side * .25, .044, IVORY, f, 1.14)
	var knot: Vector3 = h - d * .246
	var turn := _ease(u * 1.6)
	# 抢攻时刀柄红绦从腕背甩出，掠过肩侧，柄尾两股先后抽紧。
	for i in 2:
		var bend: Vector3 = knot - e.dir * (.59 + .41 * turn) + e.side * (.84 + .41 * i) + UP * (.52 + .43 * sin(7. * u))
		var sag := smoothstep(.41 + .12 * i, .98, u)
		var tail: Vector3 = knot - e.dir * (1.17 + .53 * turn - .33 * sag) + e.side * (.51 + .41 * sin(8. * u - i)) + UP * (.49 - .47 * i - .61 * sag)
		_stroke(v, knot, bend, tail, 5, .24, .073, CINNABAR if i == 0 else EMBER, f, 6, u)

func _sabre(v, e, u: float) -> void:
	if e.hero == "yan_shun":
		_tiger_rake(v, e, u)
		return
	var scale := .68 if e.studio else 1.
	if e.phase == "cast":
		var d := _dir(e, -1.9 + .79 * u * u)
		var tangent := d.cross(UP)
		var h: Vector3 = e.hand + d * (.49 * scale)
		_bladed(v, "dao", h, d, tangent, 1.85 * scale, STEEL, u * .65)
		var tip := h + (d * .925 - tangent * .146) * scale
		v.line(h + d * (.1 * scale), tip, .067 * scale, SILVER, u, 1.11)
		v.ribbon(tip, tip - tangent * ((.27 + .51 * u) * scale), .19 * scale, EMBER, u * .62, 0, u)
		v.puff(e.pos - e.side * .34 + UP * .11, .85, DUST, .5 * u, 1, u)
		return
	if e.phase != "release": return
	# 朴刀尖在本地坐标 (-.079,0,.5)，沿真实刃口拉开。横掠正前方后收腕，
	# 取前一小段时间内走过的弧，尚未扫到的位置不预先画满一圈。
	var beat := minf(1., u * 1.36)
	var speed := beat * (1.35 + beat * (.30 - .65 * beat))
	var a := -1.11 + 5.62 * speed
	var d := _dir(e, a)
	var tangent := d.cross(UP)
	var f := _fade(u, .32)
	var c: Vector3 = e.origin + UP * (1.07 - .32 * speed)
	var reach: float = e.r * (.79 if e.studio else 1.)
	var out := smoothstep(.0, .151, u)
	var tip: Vector3 = c + d * reach
	if out < 1.:
		var grip: Vector3 = e.hand + (d * 1.415 - tangent * .146) * scale
		tip = grip.lerp(tip, out)
	var length := (1.85 + .12 * out) * scale
	_bladed(v, "dao", tip - (d * .5 - tangent * .079) * length, d, tangent, length, STEEL.lerp(BRASS, out), f * (.65 + .23 * out))
	var touch := 1. - smoothstep(.0, .82, absf(a))
	v.glow(tip, (.33 + .31 * touch) * scale, SILVER, f, 1.44)
	var past := clampf((u - .302) * 1.36, .0, 1.)
	var theta := 5.62 * (speed - past * (1.35 + past * (.30 - .65 * past)))
	var count := clampi(ceili(theta * 5.4), 3, 17)
	var prev := tip
	var trail := f * smoothstep(.0, .28, theta)
	for i in range(1, count + 1):
		var x := float(i) / count
		var back := _dir(e, a - x * theta)
		var q: Vector3 = c + back * reach * (1. - .083 * x) + UP * (.32 * x * theta / 5.62 + .13 * sin(PI * x)) * scale
		if out < 1.:
			var grip: Vector3 = e.hand + (back * 1.415 - back.cross(UP) * .146) * scale
			q = grip.lerp(q, out)
		var tone := SILVER.lerp(BRASS, x * 2.69) if x < .3717 else BRASS
		v.ribbon(prev, q, (.49 - .32 * x) * scale, tone, trail * (1. - .72 * x), 0, u)
		if i == 3 or i == 10:
			v.puff(q, (.74 - .26 * x) * scale, IVORY, (.53 + .37 * touch) * trail, 0, u)
		prev = q
	# 实战刃火跟真实受力点走。演武台没有目标，在正前方演示切向迸星。
	if e.studio and u > .106 and u < .57:
		v.burst(e.origin + UP * 1.007 + e.dir * (reach * .87), e.side, 1.64 * scale, BRASS, (u - .106) / .464, 4, 0)

func _edge(v, e, u: float) -> void:
	if e.phase != "passive": return
	if e.hero == "yan_shun":
		var sweep := _ease(u * 2.1)
		var jaw: Vector3 = e.hand + e.dir * (.31 + .32 * sweep) + UP * .17
		for i in 2:
			var d: Vector3 = e.side * _sign(i)
			var fang := jaw + d * (.41 - .29 * sweep)
			v.item("dagger", fang, -d + e.dir * .54, .42, IVORY, _fade(u), .17)
			v.line(fang + d * .23, fang, .044, BRASS, _fade(u, .29), 1.1)
		v.glow(jaw, .39, GOLD_LEAF, sweep * _fade(u), 1.13)
		return
	var age := maxf(.0, u - .17)
	var whip := sin(16.3 * age) * exp(-4.2 * age)
	var drop := smoothstep(.35, .98, u)
	if not e.studio and e.trigger == "stance":
		# 江湖身手的身法触发没有独立受击点。绦线横绷在刀口，断头先抽直再反卷。
		var fade := _fade(u, .51)
		var cut := _ease((u - .17) * 1.66)
		var axis: Vector3 = (e.dir + UP * (.21 + .25 * sin(PI * u))).normalized()
		var crosswise: Vector3 = (e.side - UP * .68).normalized()
		var center: Vector3 = e.hand + axis * .79
		var point := center + axis * (.66 * cut - .33 * (1. - smoothstep(.0, .17, u)))
		v.ribbon(e.hand + axis * .19, point, .105, STEEL, fade, 0, u)
		v.glow(point, .16, IVORY, fade, 1.11)
		for i in 2:
			var side := crosswise * _sign(i)
			var fixed := center + side * (.82 + .1 * cut) - axis * (.24 * cut)
			var loose := center + side * (.41 * cut + .21 * whip) + axis * ((.37 * cut + .28 * whip) * _sign(i)) - UP * (.41 * drop)
			var bend := fixed.lerp(loose, .45) + axis * (.38 * _sign(i) * sin(PI * cut)) + UP * (.19 * cut - .29 * drop)
			_stroke(v, fixed, bend, loose, 5, .213, .126, Color("c9281a"), fade, 6, u)
			var thread := loose + bend.direction_to(loose) * (.079 + .097 * cut)
			v.line(loose, thread, .024, GOLD_LEAF, fade * cut, 1.07)
			# 断口和飞丝分离。飞丝只受先前那一拽，不再跟着腕部跳动。
			if age > .0:
				var snag: Vector3 = e.origin + UP * 1.16 + e.dir * .76
				var thread_tip := snag + side * (.29 + 1.07 * age) + UP * (age * (1.29 - 2.17 * age))
				v.line(thread_tip, thread_tip - side * .16 + UP * (.089 * whip), .028, BRASS, fade * cut, 1.07)
		return
	var d: Vector3 = (e.dir + UP * .58).normalized()
	var p: Vector3 = e.hand + d * (.3 + _ease(u) * .91)
	var f := _fade(u, .49)
	var cut := _ease((u - .17) * 1.66)
	v.line(e.hand + d * .19, e.hand + d * 1.28, .053, STEEL, f * .7, 1.)
	v.glow(p, .36, IVORY, f, 1.26)
	for i in 2:
		var fixed_tip: Vector3 = e.hand + d * .71 + e.side * (.97 * _sign(i))
		var torn_tip: Vector3 = e.hand + d * .71 + e.side * ((.43 * cut + .19 * whip) * _sign(i)) + UP * ((.57 * cut + .25 * whip) * _sign(i) - .38 * drop)
		var curl: Vector3 = fixed_tip + e.dir * (.41 * cut - .18 * whip) - UP * (.33 * cut)
		_stroke(v, fixed_tip, curl, torn_tip, 4, .14, .065, CINNABAR, f, 6, u)
		v.line(torn_tip, torn_tip + curl.direction_to(torn_tip) * (.09 + .14 * cut), .023, BRASS, f * cut, .91)

# 江州劫法场的燕顺借用刘唐的刀法，保留燕顺本人的虎纹、虎爪与反手刀路。
func _tiger_grip(v, e, u: float) -> void:
	var ready: bool = e.phase == "cast"
	if not ready and e.phase != "release": return
	# 从持刀肩外翻起，虎纹沿刀身逐道扣合。逆着刀背画弧，避开脸和前胸。
	var grip := .21 * u if ready else .21 + .79 * smoothstep(.0, .52, u)
	var f := u if ready else _fade(u, .62)
	var across: Vector3 = (e.side * .94 + e.dir * .34).normalized()
	var turn := .04 + 1.02 * grip - (.0 if ready else .24 * smoothstep(.53, .94, u))
	var axis := across * cos(turn) + UP * sin(turn)
	var back := UP * cos(turn) - across * sin(turn)
	var h: Vector3 = e.hand
	var tip := h + axis * 1.59
	_bladed(v, "dao", h + axis * .59, axis, -back, 2.04, GOLD_LEAF, .97 * f)
	v.ribbon(h + axis * .24, tip, .26, GOLD_LEAF, .79 * f, 0, u)
	for i in 4:
		var flank := back * _sign(i)
		var lock := .0 if ready else smoothstep(.14 + .06 * i, .57 + .06 * i, u)
		var spread := .49 + .49 * sin(PI * grip) - .21 * lock
		var root := h + axis * (.48 + .29 * i)
		var outer := root - axis * (.39 - .21 * lock) + flank * spread
		var bend := root + axis * .29 + flank * (.73 * spread)
		var end := root + axis * .15 - flank * .07
		_stroke(v, outer, bend, end, 3, .31, .14, Color("492813"), f, 4, u)
		var ridge := outer.lerp(end, .5).lerp(bend, .5) + axis * .065
		v.ribbon(outer + axis * .08, ridge, .14, BRASS, f, 6, u)
		v.line(ridge, end, .051, GOLD_LEAF, .89 * f, 1.16)
	var run := .0 if ready else smoothstep(.09, .71, u)
	var flare := h.lerp(tip, .26 + .74 * run)
	v.glow(flare, .34, IVORY, f, 1.21)
	v.line(flare - back * .13, flare + back * .21, .047, IVORY, .87 * f, 1.24)

func _tiger_rake(v, e, u: float) -> void:
	var ready: bool = e.phase == "cast"
	if not ready and e.phase != "release": return
	var t := .0 if ready else _ease(u * 1.39)
	var angle := 1.19 + .83 * u if ready else 2.02 - 5.71 * t
	var d := _dir(e, angle)
	var f := u if ready else _fade(u, .27)
	var h: Vector3 = e.origin + UP * (.47 + 1.02 * t)
	var edge := _dir(e, angle - 1.57)
	var tip: Vector3 = h + d * e.r
	_bladed(v, "dao", tip - d * .95, d, edge, 1.89, GOLD_LEAF, .89 * f)
	if ready:
		v.puff(tip - UP * .22, 1.24, DUST, .69 * u, 1, u)
		v.ribbon(e.hand, tip, .18, BRASS, u * .72, 4, u)
		return
	for i in 3:
		var r: float = e.r * (1. - .12 * i)
		var prev: Vector3 = h + d * r - UP * (.11 * i)
		for j in 10:
			var back := _dir(e, angle + (j + 1.) * .26)
			var p := h + back * r - UP * (.11 * i + .039 * j)
			v.ribbon(prev, p, .23 - .014 * j, IVORY if i == 0 else BRASS, f * (.86 - .07 * j), 0, u)
			prev = p
	v.glow(tip, .37, IVORY, f, 1.26)

# _hop 在 .72 首次触地。落地前转平宽面，低跳时只略微翘边。
func _soil_roll(start: float, rate: float, t: float) -> float:
	if t < .58: return start + rate * t
	var hit := start + rate * .72
	var flat := roundf(hit / PI) * PI
	if t < .72: return lerpf(start + rate * t, flat, smoothstep(.58, .72, t))
	return flat + rate * .11 * _hop(t)

func _heave(v, e, u: float) -> void:
	var scale := .64 if e.studio else 1.
	var r: float = e.r * (.76 if e.studio else 1.)
	var offset: Vector3 = e.side * .46 if e.studio else Vector3.ZERO
	var cleft: Vector3 = v.ground(e.origin + offset + e.dir * r * .72, .046)
	if e.phase == "cast":
		var swing := clampf((u - .49) / .51, .0, 1.)
		swing *= swing
		var tilt := 2.04 - 2.5 * swing
		var d: Vector3 = e.dir * cos(tilt) + UP * sin(tilt)
		var edge: Vector3 = e.dir * sin(tilt) - UP * cos(tilt)
		# 朴刀刀尖上翘，刃腹 (x=.005, z=.437) 先咬地，松手后绕这一点震颤。
		var center: Vector3 = (e.hand + d * (.67 * scale)).lerp(cleft - (d * .874 + edge * .01) * scale, swing)
		var tip := center + (d - edge * .158) * scale
		_bladed(v, "dao", center, d, edge, 2. * scale, BRASS, u * .72)
		v.ribbon(center + (edge * .062 - d * .36) * scale, center + (d * .874 + edge * .01) * scale, .19 * scale, BRASS, u, 0, u)
		v.glow(tip, .51 * scale, IVORY, u, 1.39)
		v.puff(e.origin - e.dir * .35 + UP * .17, .56 + .82 * swing, SOIL, u * .71, 1, u)
		return
	if e.phase != "release": return
	var f := _fade(u, .34)
	var recoil := .11 * sin(17. * u) * exp(-6. * u)
	var tilt := -.46 - recoil
	var d: Vector3 = e.dir * cos(tilt) + UP * sin(tilt)
	var edge: Vector3 = e.dir * sin(tilt) - UP * cos(tilt)
	_bladed(v, "dao", cleft - (d * .874 + edge * .01) * scale, d, edge, 2. * scale, BRASS, _fade(u, .11) * .88)
	# 反推重劈前的刀尖轨迹。刀背跟着主刃下沉，收势时从最高处逐段消退。
	var pivot: Vector3 = cleft - e.dir * (1.66 * scale) + UP * (.92 * scale)
	var low := atan2(-.92, 1.66)
	var prev := cleft
	for j in range(1, 15):
		var x := j / 14.
		var angle := lerpf(low, 2.04, x * (1. - .84 * u))
		var radial: Vector3 = e.dir * cos(angle) + UP * sin(angle)
		var p := pivot + radial * (1.898 * scale)
		var gleam := _fade(u, .02) * (1. - .67 * x)
		v.ribbon(prev, p, (.84 - .61 * x) * scale, IVORY.lerp(EMBER, x), gleam, 0, u)
		if j % 4 == 1:
			v.line(p, p + radial * ((.14 + .49 * u) * scale), .049 * scale, BRASS, gleam, 1.03)
		prev = p
	v.puff(cleft, (.94 + 1.58 * _ease(u)) * scale, SOIL, .68 * _fade(u, .26), 1, u)
	v.glow(cleft, 1.44 * scale, BRASS, f, 1.17)
	var foot: Vector3 = e.origin + offset + UP * .066 - e.dir * .32
	var stop: Vector3 = v.ground(e.origin + offset + e.dir * r, .066)
	v.ribbon(foot, stop, .39, Color("57331f"), _fade(u, .65), 4, u)
	v.line(foot, stop, .091 * scale, EMBER, f, .95)
	for i in 10:
		var t := clampf((u - .014 * i) / (.74 + .055 * (i % 3)), .0, 1.)
		if t <= .0 or t >= 1.: continue
		var station := cleft.lerp(stop if i % 3 == 1 else foot, i / 10.)
		var p: Vector3 = station + e.side * _sign(i) * (.15 + (r * .47 + .23 * sin(i * 7.)) * _ease(t)) * scale
		var size := (.27 + .095 * (i % 3)) * scale
		var rise := (.74 + .37 * cos(5. * i)) * _hop(t) * scale
		p = v.ground(p, .23 * size + rise)
		v.item("chunk", p, _dir(e, i + 3. * minf(t, .72)), size, SOIL, _fade(t, .82), _soil_roll(float(i), 6.4, t))
		if i % 2 == 0: v.puff(p - UP * rise, (.66 + .86 * t) * scale, DUST, .51 * _fade(t, .42), 1, t)

func _low_cut(v, e, u: float) -> void:
	if e.phase == "cast":
		var drop: Vector3 = v.ground(e.pos + _dir(e, 1.95) * e.r * .8, .17)
		var p: Vector3 = (e.hand + e.side).lerp(drop, u * u)
		v.line(e.hand, p, .07, IVORY, u, 1.03)
		v.ribbon(p + UP * .68, p, .32, STEEL, u, 0, u)
		v.puff(drop, 1.21, DUST, .43 * u, 1, u)
		return
	if e.phase != "release": return
	var a := 1.95 - 5.96 * _ease(u * 1.61)
	var d := _dir(e, a)
	var f := _fade(u, .21)
	var p: Vector3 = v.ground(e.origin + d * e.r, .17)
	var z := (d - UP * .43).normalized()
	_bladed(v, "dao", p - z * .97, z, _dir(e, a - 1.57), 1.97, STEEL, .91 * f)
	var last := p
	for i in 10:
		var b := _dir(e, a + .273 * (i + 1))
		var q: Vector3 = v.ground(e.origin + b * e.r, .19)
		v.ribbon(last, q, .89 - .05 * i, DUST, f * (.89 - .06 * i), 1, u)
		v.ribbon(last + UP * .075, q + UP * .075, .21 - .012 * i, IVORY, f * (.71 - i * .062), 0, u)
		if i % 4 == 0: v.puff(q, .99 - .042 * i, SOIL, f * .64, 1, u)
		last = q
	for i in 6:
		var t := clampf((u - i * .058) / .71, 0., 1.)
		if t <= .0 or t >= 1.: continue
		var b := _dir(e, 1.87 - .91 * i - .91 * t)
		var q: Vector3 = v.ground(e.origin + b * e.r * (.78 + .28 * t), .16 + .66 * sin(PI * t))
		v.item("leaf", q, b + UP * cos(5. * t + i), .43 + .1 * (i % 3), GOLD_LEAF, _fade(t), t * 7. + i)

# 杨志。贴体的青钢札甲、重刀和刀口挤出的暖火。
func _leopard(v, e, u: float) -> void:
	if e.phase == "cast":
		for i in 2:
			var d: Vector3 = e.side * _sign(i)
			var p: Vector3 = e.pos + UP * (1.49 - .34 * u) + d * .38 - e.dir * .13
			for j in 3:
				var q: Vector3 = p + d * (.06 * j) - UP * (.12 * j) + e.dir * (.42 - .31 * u)
				v.item("scale", q, -UP + d * (.23 + .34 * u), .44, STEEL, u, i * PI)
			v.line(p - e.dir * .6, p, .052, BRASS, u, .83)
		return
	if e.phase != "release": return
	# 甲片跟着肩头向前压，踏地冲量从起步处排向两翼。左右后脚错拍，
	# 甲下三条爪痕在收势时从尾端卷回，避免人物已停而仍有等长的风线。
	var step := _ease(u * 3.3)
	var shut := smoothstep(.45, .94, u)
	var f := _fade(u, .32)
	var gleam := _fade(u, .27)
	var shadow := .74 * _fade(u / .85, .31)
	var gust := (.38 + .62 * step) * (1. - .88 * shut)
	var base: Vector3 = e.pos + UP * (1.15 + .25 * step - .09 * shut)
	var dust_reach: float = e.r * .8 - .52
	for i in 2:
		var d: Vector3 = e.side * _sign(i)
		for j in 3:
			var p: Vector3 = base + d * (.38 + .04 * step + (.06 + .036 * step) * j) - UP * ((.12 + .11 * step) * j)
			var roll := sin(u * 14. + j) * (.23 * step * (1. - shut))
			var q: Vector3 = p + (d * (.51 + j * .18) - e.dir * (3.21 - .36 * j) - UP * (.49 + roll)) * gust
			var bend: Vector3 = p.lerp(q, .37) + (UP * (.2 - .06 * j) - d * .18) * gust
			if u < .85:
				v.ribbon(q, bend, .31 - .041 * j, STEEL, shadow, 4, u)
			v.ribbon(bend, p, .23 - .031 * j, IVORY if j == 0 else BRASS, gleam, 0, u)
			v.item("scale", p, -UP + d * (.57 - .25 * step) + e.dir * (.55 * gust * step), .44 - .06 * step, STEEL, f, i * PI + roll)
			var t := (u - .083 * i - .047 * j) / (.716 + .038 * j)
			if t <= .0 or t >= 1.: continue
			var sweep := _dir(e, _sign(i) * (1.56 + j * .63))
			var dust: Vector3 = v.ground(e.origin + sweep * (.52 + dust_reach * _ease(t)), .081)
			v.puff(dust + UP * (.084 + .23 * t), .59 + 1.27 * t, DUST, .58 * _fade(t, .31), 1, t)
			v.item("stone", dust + UP * ((.56 - .11 * j) * _hop(t)), sweep, .27, SOIL, _fade(t, .74), t * (9. + j) + i)

func _quarry(v, e, u: float) -> void:
	var close_up: bool = e.studio
	var scale := .44 if close_up else 1.
	var blade_scale := .66 if close_up else 1.
	var strike: Vector3 = e.dir * .67 + e.side * .58 if close_up else e.dir * .98
	var base: Vector3 = v.ground(e.origin + strike, .06)
	var z: Vector3 = (e.dir * .16 - UP).normalized()
	# 以实体刀尖 (-.079, 0, .5) 为铰点。末帧不制动，重刃入地后刀背才开始左右颤动。
	var ready: bool = e.phase == "cast"
	if not ready and e.phase != "release": return
	var recoil := .0 if ready else sin(31. * u) * exp(-8. * u)
	var axis: Vector3 = (z + e.side * (.13 * recoil)).normalized()
	var broad: Vector3 = axis.cross(e.dir).normalized()
	var edge := broad.cross(axis)
	var frame := Basis(edge * (2.53 * blade_scale), broad * (1.96 * blade_scale), axis * (1.93 * blade_scale))
	var plunge := maxf(.0, (u - .56) / .44) if ready else .0
	var lift := 1.02 * (1. - plunge * plunge) if ready else -.13 * _ease(u * 28.) + .043 * recoil
	var point := base + UP * (lift * blade_scale)
	var hilt := point - axis * (.965 * blade_scale) + edge * (.19987 * blade_scale)
	var f := _fade(u, .22) if not ready else .82 * u
	v.prop("dao", hilt, frame, STEEL, f)
	if ready:
		v.ribbon(point, point - z * (1.27 * blade_scale), .16 * blade_scale, EMBER, u, 0, u)
		v.glow(point, .53 * blade_scale, IVORY, u, 1.53)
		for i in 3:
			var d := _dir(e, TAU * i / 3.)
			v.line(base + d * ((.82 - .47 * u) * scale), base + d * (.19 * scale), .033 * blade_scale, BRASS, u, .78)
		return
	v.glow(base, (.75 + recoil * .21) * scale, IVORY, f, 1.29)
	v.ribbon(base, hilt - axis * ((.49 + recoil * .22) * blade_scale), .19 * scale, EMBER, f, 0, u)
	if u < .546:
		v.puff(base + UP * (.17 * scale), (1.38 + 1.16 * _ease(u * 3.8)) * scale, SOIL, .77 * _fade(u * 1.83, .17), 1, u)
	var crowded: bool = not close_up and v.mix > .42
	# 刀口下的大块岩层绕埋在地里的根部翻起，岩脊交错，不把整片石板吹到半空。
	for i in 6:
		var angle := i * PI / 3. + .19 * sin(i * 4.37)
		var d := _dir(e, angle)
		var crosswise := d.cross(UP) * _sign(i)
		var t := (u - .013 * (i % 3)) / .9
		if t <= .0 or t >= 1.: continue
		var radius: float = e.r
		if close_up:
			var frontward := maxf(.0, cos(angle + .49))
			radius *= 1. - .37 * frontward * frontward
		var bend: Vector3 = v.ground(e.origin + (d * (.29 + .093 * sin(2.1 * i)) + crosswise * .076) * radius, .052)
		var rim: Vector3 = v.ground(e.origin + d * radius * (.873 + .083 * cos(i * 4.)), .052)
		var fork := bend.lerp(rim, .46) - crosswise * ((.57 + .28 * sin(i * 3.)) * scale)
		var fracture := minf(1., t / .192)
		var tip := base.lerp(bend, minf(1., fracture / .29))
		var dye := _fade(t, .4)
		var grain := .5 + .5 * sin(2.73 * i + .91)
		var ledge := i == 0 or i == 1 or i == 4
		v.ribbon(base, tip, (.52 + .22 * grain) * scale, Color("412b24"), .92 * dye, 4, t)
		if fracture > .29:
			tip = bend.lerp(fork, minf(1., (fracture - .29) / .33))
			v.ribbon(bend, tip, (.45 - .13 * grain) * scale, Color("583d31"), .83 * dye, 4, t)
		if fracture > .62:
			tip = fork.lerp(rim, (fracture - .62) / .38)
			v.ribbon(fork, tip, .24 * scale, SOIL, .77 * dye, 4, t)
		var offset := .38 + .46 * grain if ledge else .88 + .22 * grain
		var seat := base.lerp(bend, offset)
		if close_up: seat = bend.lerp(fork, .21 + .34 * grain)
		var delay := .056 * offset if not close_up else .056 + .063 * (.21 + .34 * grain)
		var age := clampf((t - delay) / (.68 + .17 * grain), .0, 1.)
		if age > .0 and age < 1.:
			var drive := smoothstep(.0, .195, age)
			var pressure := drive * (1. - smoothstep(.24, .79, age))
			var settle := .19 * sin(24. * age) * smoothstep(.28, .53, age) * (1. - smoothstep(.57, .94, age))
			var pry := maxf(.0, pressure + settle)
			var size := scale * ((1.18 if ledge else .78) + .33 * grain)
			var pitch := (.19 + .42 * pry) * (1. - .51 * grain)
			var azimuth := (d + crosswise * (.83 * sin(1.91 * i + 1.3))).normalized()
			var slant := azimuth * cos(pitch) + UP * sin(pitch)
			var across := UP.cross(slant).normalized().rotated(slant, .42 * sin(2.12 * i) - .083 * pry)
			var normal := slant.cross(across)
			var rock := seat + ((slant - azimuth) * .41 + UP * (.31 * pry - .396)) * size
			var bed := Basis(across * (1.11 + .26 * grain), normal * .93, slant * (1.47 - .31 * grain))
			v.prop("stone", rock, bed.scaled_local(Vector3.ONE * size), Color("674c3b"), _fade(age, .69))
			if ledge:
				var slide := smoothstep(.03, .27, age) * (1. - smoothstep(.28, .87, age))
				var cap := rock + (normal * .245 + across * (.12 + .13 * slide) - slant * (.17 + .076 * slide)) * size
				var slab := Basis(across * .89, normal * 1.12, slant * 1.03).rotated(normal, .49 - grain - .16 * slide)
				v.prop("chunk", cap, slab.scaled_local(Vector3.ONE * size), SOIL, _fade(age, .61))
				if not crowded:
					var seam := rock + (across * .39 + normal * .18) * size
					v.ribbon(seam - slant * (.32 * size), seam + slant * (.17 * size), .127 * size, EMBER, .74 * pry, 0, t)
			if not crowded or ledge:
				v.puff(seat + UP * (.13 * size), size * (.98 + .81 * _ease(age * 3.)), DUST, .68 * _fade(age, .28), 1, age)
		# 碎石从外侧断面脱落，顺裂缝飞掠。首落后重心降低，剩下少量横向滑动和一次低弹。
		var flight := (t - .056 - .063 * (.09 + .34 * (1. - grain))) / (.52 + .21 * grain)
		if flight > .0 and flight < 1. and (not crowded or ledge):
			var jump := _hop(flight)
			var path := .79 * minf(1., flight / .72) + .21 * flight
			var kick := sin(i * 2.75 + .43)
			var chip_size := (.29 + .25 * grain) * scale
			var split := bend.lerp(fork, .09 + .34 * (1. - grain))
			var landing := fork.lerp(rim, .37 + .32 * grain)
			var foot := split.lerp(landing, path) + crosswise * (.47 * scale * path * kick)
			if flight > .54 and not close_up:
				var floor_point: Vector3 = v.ground(foot, .038)
				foot.y = lerpf(foot.y, floor_point.y, smoothstep(.54, .69, flight))
			var chip := foot + UP * (chip_size * .28 + jump * scale * (.71 + .57 * grain))
			var roll := _sign(i) * (minf(.72, flight) + maxf(.0, flight - .72) * .23) * (8.3 - 2.7 * grain)
			v.item("stone" if i % 3 else "chunk", chip, crosswise + UP * sin(roll), chip_size, SOIL, _fade(flight, .84), roll)
			if not crowded:
				v.ribbon(foot - d * chip_size, foot + d * chip_size, chip_size * .72, Color("412c24"), .65 * _fade(flight, .77), 4, flight)
				if flight > .72:
					var impact := (flight - .72) / .28
					var grit := foot - d * (.47 * scale * impact)
					v.puff(grit, (.46 + .85 * _ease(impact)) * scale, DUST, .62 * _fade(impact, .17), 1, impact)
		if not crowded:
			v.puff(tip + UP * (.12 * scale), (.81 + t + .42 * grain) * scale, SOIL, .58 * fracture * dye, 1, t)

func _heavy_back(v, e, u: float) -> void:
	# 刀背先吃力，刃口朝外翻。压到最低点后轻微回弹，火屑沿接触面的切线飞出。
	var press := _ease(u * 4.)
	var recoil := maxf(.0, u - .24)
	var spring := sin(recoil * 13.1) * exp(-4.2 * recoil)
	var fade := _fade(u, .38)
	var strike: Vector3 = e.target - e.dir * .31 + UP * e.aim_height
	var at := strike + UP * (.06 * (1. - press) + .15 * spring)
	var axis: Vector3 = (e.dir - e.side * (.54 - .16 * press) + UP * (.18 - .48 * press + .22 * spring)).normalized()
	# 刀长锁在出手距离，只随握刀手转向。双方错开后，残影仍留在原撞点。
	var reach: Vector3 = at - e.hand
	var reach_at_hit: Vector3 = e.target - e.origin
	var span := clampf((reach_at_hit.length() - .67) * 1.42, 1.86, 2.76)
	var follow := smoothstep(.39, .87, reach.dot(e.dir)) * (1. - smoothstep(2.54, 3.2, reach.length()))
	axis = axis.lerp((reach + UP * .13).normalized(), .76 * follow).normalized()
	var across: Vector3 = axis.cross(UP).normalized()
	var edge := across.cross(axis).rotated(axis, -.22 - .51 * press + .18 * spring)
	var center := at - axis * (.31 * span) + edge * .124
	var heel := center - axis * (.18 * span) - edge * .11
	var back := at
	var point := center + axis * (.5 * span) - edge * .25
	v.prop("dao", center, Basis(edge * 3.18, axis.cross(edge) * 2.13, axis * span), STEEL, .91 * fade)
	v.ribbon(heel, back, .109, Color("c48a48"), fade, 6, u)
	v.ribbon(back, point, .067, GOLD_LEAF, fade, 0, u)
	v.line(center - axis * (.14 * span) + edge * .104, center + axis * (.29 * span) + edge * .138, .029, SILVER, .84 * fade, 1.04)
	var impact := _fade(u, .09)
	v.ribbon(back - axis * .46 + UP * (.79 - .38 * u), at, .36, STEEL, impact * .61, 4, u)
	v.ribbon(strike - axis * .26, strike + axis * .34, .22, BRASS, impact * .84, 0, u)
	v.glow(strike, .38 - .16 * press, IVORY, impact, 1.19)
	# 火星从同一撞点出发，脱离后不随刀身回抽。
	for i in 5:
		var t := clampf((u - .022 * i) * 1.23, .0, 1.)
		if t <= .0 or t >= 1.: continue
		var speed: Vector3 = e.side * _sign(i) * (.62 + .147 * i) + e.dir * (.37 * cos(i * 2.4)) + UP * (.42 + .31 * (i % 3))
		var gravity := 1.46 if i % 2 == 0 else 1.12
		var clearance: float = e.aim_height - .059
		var head := strike + speed * t - UP * minf(clearance + speed.y * t, gravity * t * t)
		var trail := maxf(.0, t - (.16 - t * .081))
		var tail := strike + speed * trail - UP * minf(clearance + speed.y * trail, gravity * trail * trail)
		v.line(tail, head, .036, BRASS, _fade(t, .28), 1.16)
		if i % 2 == 0: v.item("chunk", head, tail.direction_to(head), .119, BRASS, _fade(t, .4), 6. * t)

func _spine(v, e, u: float) -> void:
	if e.phase != "passive": return
	var f := _fade(u, .23)
	if e.trigger == "learn":
		v.item("scale", e.hand + UP * (.21 + .42 * u), e.dir, .64, STEEL, f, .74 * u)
		v.line(e.hand, e.hand + UP * .84, .041, BRASS, f, .96)
		v.glow(e.hand + UP * .42, .47, IVORY, f, 1.05)
		return
	if not e.studio and e.trigger == "bash":
		_heavy_back(v, e, u)
		return
	var p: Vector3 = e.target - e.dir * .36 + UP * 1.31
	var press := _ease(u * 4.)
	var rebound := maxf(.0, u - .24)
	var kick := sin(13.1 * rebound) * exp(-4.2 * rebound)
	var face: Vector3 = p + UP * (.12 - .07 * press + .11 * kick)
	_bladed(v, "dao", face, e.side, UP.rotated(e.side, -.48 * press + .34 * kick), 1.22, STEEL, .71 * f)
	v.line(face - e.side * .68, face + e.side * .68, .097, SILVER, f, 1.33)
	v.ribbon(p + UP * .62, face, .44, BRASS, f, 0, u)
	v.glow(face, .68 - .26 * press, BRASS, f, 1.32)
	for i in 2:
		var side: Vector3 = e.side * _sign(i)
		var point: Vector3 = p + side * (.46 + .58 * _ease(u)) + UP * (.33 * _hop(u) - .46 * u * u)
		v.line(point, point - side * .34 - UP * .12, .061, BRASS, f, 1.07)
		v.puff(point, .51, IVORY, f * .81, 0, u)
	v.burst(p, e.dir, 1.15, BRASS, u, 4, 0)

func _plates(v, e, u: float) -> void:
	var ready: bool = e.phase == "cast"
	if not ready and e.phase != "release": return
	var scale := .59 if e.studio else 1.
	var anchor: Vector3 = e.origin.lerp(e.target, .59) + e.side * .34 if e.studio else e.target
	var center: Vector3 = anchor + UP * (.91 if e.studio else 1.21)
	var f := u if ready else _fade(u, .57)
	var cut := .0 if ready else _ease(u * 6.2)
	# 先瞄穿绳再下劈。甲札的局部 z 沿片长，内侧铆孔在 (±.173,.042,-.331)；
	# 用旋转后的孔位牵住绳头，避免铁片翻身而绳子仍悬在原处。
	for i in 2:
		var sign_i := _sign(i)
		var d: Vector3 = e.side * sign_i
		for j in 4:
			var t := .0 if ready else clampf((u - .021 * j - .008 * i) / (.78 + .044 * j), .0, 1.)
			if t >= 1.: continue
			var height := .64 - .36 * j
			var a: Vector3 = center + (d * (.29 + .021 * j) + UP * height - e.dir * (.15 * sin(.94 * j))) * scale
			var p := a
			var drift := _ease(t * 1.24)
			var flight := minf(1., t / .72)
			var rebound := _hop(t)
			var size := (.71 - .041 * j) * scale
			var swing := .31 + (1.5 * PI - .31) * flight + (.16 + .09 * i) * rebound
			var roll := sign_i * (.13 + (3.04 + .47 * j) * drift)
			var along: Vector3 = e.dir * cos(roll) + e.side * sin(roll)
			var x := along.cross(UP)
			var s := sin(swing)
			var c := cos(swing)
			var y := -along * c - UP * s
			var z := along * s - UP * c
			if t > .0:
				var stride: float = .27 + .048 * j if e.studio else .49 + e.r * (.31 + .067 * j)
				p += d * (stride * drift) + e.dir * (sin(2.1 * j + i) * drift * (.23 if e.studio else 1.07))
				var support := (.49 * absf(z.y) + .106 * absf(y.y)) * size + .012
				var ground: Vector3 = v.ground(p, support)
				p.y = lerpf(a.y, ground.y, flight * flight) + (.31 + .18 * sin(i + j)) * rebound * scale
			var opacity := f * _fade(t, .81)
			v.prop("scale", p, Basis(x, y, z).scaled(Vector3.ONE * size), STEEL if (i + j) % 2 else Color("7894a9"), opacity)
			if t >= .79: continue
			var pin := p + (y * .042 - x * (.173 * sign_i) - z * .331) * size
			var tie := center + UP * ((height + .203) * scale)
			var thread := tie
			if t > .0:
				var torn := pin + (z * (.22 * sin(11. * t + j)) - x * (.19 * sign_i) + y * .074) * scale
				thread = tie.lerp(torn, _ease(t * 6.4))
			v.ribbon(pin, thread, .097 * scale, CINNABAR, f * _fade(t / .79), 6, t)
			if t > .0 and t < .48 and j % 2 == 0:
				v.line(pin.lerp(thread, .76), thread, .037 * scale, BRASS, _fade(t / .48, .27), .98)
	if ready:
		var sight := center + UP * ((.97 - 1.96 * u) * scale)
		v.line(center + UP * (.99 * scale), sight, .052 * scale, IVORY, u, 1.28)
		v.glow(sight, .52 * scale, BRASS, u, 1.3)
		v.glow(e.hand, .36, EMBER, u, 1.07)
		return
	var high: Vector3 = center + (UP * 1.45 - e.dir * .33) * scale
	var foot: Vector3 = anchor + UP * .16 + e.dir * (.41 * scale)
	var blade: Vector3 = high.lerp(foot, .23 + .74 * cut)
	var axis := high.direction_to(foot)
	_bladed(v, "dao", blade - axis * (.85 * scale), axis, -UP, 1.73 * scale, BRASS, _fade(u, .08))
	var trail := high.lerp(blade, smoothstep(.24, .76, u))
	v.ribbon(trail, blade, .49 * scale, EMBER, _fade(u, .19), 0, u)
	v.line(trail, blade, .082 * scale, IVORY, _fade(u, .2), 1.46)
	v.glow(blade, (.74 - .38 * cut) * scale, IVORY, _fade(u, .21), 1.35)
	if u < .43: v.burst(center, e.dir, e.r * .83 * scale, EMBER, u / .43, 6, 0)

# 纸马绑在本人脚腕。冲锋插值可能比模型领先一步，取骨骼相对根节点的
# 偏移量加到当前可见脚点。停步后若模型已经走远，旧符只在原处消散。
func _boot(v, e, right: bool, height: float, fallback: Vector3) -> Vector3:
	if e.studio or not is_instance_valid(e.actor) or e.hero != "dai_zong": return fallback
	if not "art" in v or not is_instance_valid(v.art) or not "stage" in v.art: return fallback
	var stage = v.art.stage
	if not is_instance_valid(stage) or not "people" in stage: return fallback
	var model = stage.people.get(e.actor.entity_id)
	if not is_instance_valid(model) or model.u != e.actor or not model.visible: return fallback
	if not model.body or not is_instance_valid(model.body.rig): return fallback
	if e.landed and model.global_position.distance_squared_to(e.pos) > .81: return fallback
	var bone := "Foot.R" if right else "Foot.L"
	var calf := "Calf.R" if right else "Calf.L"
	if model.body.rig.find_bone(bone) < 0 or model.body.rig.find_bone(calf) < 0: return fallback
	var joint: Vector3 = model.joint(bone).lerp(model.joint(calf), height)
	var out: Vector3 = model.body.global_basis.x.normalized() * (-1. if right else 1.)
	var at: Vector3 = joint + out * .123
	if e.kind == "charge": at += e.pos - model.global_position
	at.y = maxf(at.y, e.pos.y + .18 + .31 * height)
	return at

# 戴宗。纸背贴胫，符面朝外，横穿的朱绳把甲马缚在足侧。
func _leg_charm(v, e, foot: Vector3, side: Vector3, lean: float, f: float, phase: float) -> Vector3:
	var z: Vector3 = (UP - e.dir * lean + side * .14).normalized()
	var x: Vector3 = (e.dir * .61 + side * .82 + UP * .68).cross(z).normalized()
	var y := z.cross(x)
	v.prop("paper", foot, Basis(x * 1.06, y * .81, z * .81), Color("ecab4f"), f)
	var knot := foot + z * .13 + y * .028
	v.ribbon(knot - x * .22, knot + x * .22, .079, CINNABAR, f, 6, phase)
	return knot

func _courier_road(v, e, u: float, wait: float, step: float, travel: float, rest: float, brake: float, f: float) -> void:
	var run := smoothstep(.0, 1.53, travel)
	# 第 n 步落地恰在 n × 1.87，系甲马的这一腿要在低点。
	var stride := -cos(travel * PI / 1.87) * run * (1. - brake)
	var ochre := Color("d49b46")
	var clay := Color("a98c72")
	var red := Color("c32515")
	for i in 2:
		var side: Vector3 = e.side * _sign(i)
		var foot: Vector3 = e.pos + side * (.34 + .09 * run) + UP * (.46 + .098 * stride * _sign(i))
		foot = _boot(v, e, i == 0, .72, foot)
		var flutter := sin(1.19 * travel + 4.71 * step + i * 2.13)
		var lean := .52 + run * (1.29 + .18 * flutter) * (1. - brake)
		var knot := _leg_charm(v, e, foot, side, lean, f, u)
		# 起脚前，绸尾先垂到脚边再受力抽紧。重新进入视野时不再补画蓄势。
		if run < .999 and e.lost_trail < .001:
			var gather := f * (1. - run)
			var toe: Vector3 = e.pos + side * .39 + UP * .084
			var tip: Vector3 = toe - e.dir * (.72 + .94 * wait) + side * (.44 + .17 * i)
			var bow := tip.lerp(knot, .56) + side * (.29 + .22 * wait) + UP * (.15 + .29 * sin(PI * wait))
			_stroke(v, knot, bow, tip, 6, .36, .14, red, gather, 6, wait)
			v.ribbon(toe - e.dir * .22, toe + side * .21, .171, CINNABAR, gather, 4, wait)
			v.ribbon(toe + side * .21, toe + e.dir * .38, .113, ochre, gather, 6, wait)
			v.puff(tip + UP * .08, .73 + .61 * wait, clay, .68 * wait * gather, 1, wait)
		if travel < .06: continue
		# 贴地长绸固定在已走的路段。两幅绸不齐尾，起伏由经过该点的脚步带动。
		var span := minf(7.67 - 1.16 * i, travel) * (1. - .27 * brake)
		var last := knot
		for j in range(1, 7):
			var k := j / 6.
			var dist := span * k
			var wave := (travel - dist) * 1.13 + i * PI + 5.2 * rest
			var spread := (.43 + .25 * sin(wave)) * run
			var lift := .077 + (.19 + .12 * cos(wave)) * (1. - brake) + (.13 + .08 * stride * _sign(i)) * (1. - k) * (1. - brake)
			var p: Vector3 = v.ground(e.pos - e.dir * dist + side * (.46 + k * spread), lift)
			var width := (.53 - .35 * k) * (1. + .17 * sin(wave))
			var dye := red.lerp(ochre, .17 * i + .38 * k * k)
			v.ribbon(last, p, width, dye, f * run * (1. - .74 * k * k), 6, u)
			last = p
		# 侧向掀起的灰土沿冲撞宽度向后翻，不在身前另画一道弧墙。
		var edge: Vector3 = e.pos + side * (e.width * .44) - e.dir * minf(1.32, travel) + UP * (.18 + .052 * flutter)
		v.ribbon(foot - UP * .21, edge, .69, clay, .64 * run * f, 1, u)
		v.puff(edge, .84 + .17 * flutter, DUST, .46 * run * f, 1, u)
	if travel < .06: return
	# 朱砂印留在落脚处，灰土随后散开，砂砾离地后只低弹一次。
	var first := floori(travel / 1.87)
	for j in 4:
		var n := first - j
		if n < 0: break
		var t := clampf((travel - n * 1.87) / 7.48 + rest * 2.64, .0, 1.)
		if t >= 1.: continue
		var side: Vector3 = e.side * _sign(n)
		var mark: Vector3 = v.ground(e.origin + e.dir * (n * 1.87) + side * .31, .071)
		var dust: Vector3 = mark + side * (.18 + .64 * t) + UP * (.07 + .32 * t)
		var fade := _fade(t, .12) * f
		v.ribbon(mark, mark + e.dir * minf(.44, travel - n * 1.87), .27, red, fade, 4, t)
		v.puff(dust, .67 + 1.54 * t, clay.lerp(DUST, .29), .78 * fade, 1, t)
		if t < .72:
			var chip: Vector3 = mark + side * (.13 + t * 1.23) + UP * (.32 * _hop(t / .72))
			v.item("chunk", chip, side, .154 + .036 * sin(n * 1.6), SOIL, _fade(t / .72), _soil_roll(float(n), 5.04, t / .72))

# 冲锋先蓄势，再用实际位移确定尾迹长度。
func _courier(v, e, u: float) -> void:
	var close_up: bool = e.studio
	if e.phase == "cast":
		for i in 2:
			var hand: Vector3 = e.hand if i == 0 else e.left
			if not close_up:
				var side: Vector3 = e.side * _sign(i)
				var anchor := _boot(v, e, i == 0, .72, e.pos + side * .34 + UP * .46)
				var ankle: Vector3 = hand.lerp(anchor, u * u)
				var tie := _leg_charm(v, e, ankle, side, .52 + .89 * (1. - u), u, u)
				_stroke(v, hand, hand.lerp(tie, .6) + side * .37 - UP * .22, tie, 5, .083, .173, CINNABAR, u, 6, u)
				continue
			var p: Vector3 = hand.lerp(e.pos + e.side * (.28 * _sign(i)) + UP * .43, u * u)
			v.item("paper", p, UP + e.dir * (1. - u), .46, GOLD_LEAF, u, .37 * _sign(i))
			var knot: Vector3 = hand.lerp(p, .6) + e.side * (.17 * _sign(i)) - UP * .19
			_stroke(v, hand, knot, p - UP * (.46 * .46), 4, .039, .074, CINNABAR, .82 * u, 6, u)
			v.glow(p, .42, WIND, u, .85)
		return
	if e.phase != "release": return
	var windup := float(e.fx.get("windup", .4))
	var wait := clampf(e.age / maxf(windup, .01), .0, 1.)
	var step: float = maxf(.0, e.age - windup)
	var travel := clampf((e.pos - e.origin).dot(e.dir), .0, e.len)
	# 截短后的路程已锁在停步点。按剩余的收势时间放松红绳，未行过的路线不预铺风痕。
	var rest := maxf(.0, step - (float(e.len) + e.lost_trail) * 16. / SagaUnit.CHARGE_SPEED)
	var brake := smoothstep(.026, .197, rest)
	var f := _fade(u, .87) * (1. - brake)
	if not close_up:
		_courier_road(v, e, u, wait, step, travel, rest, brake, f)
		return
	# 人物志保留短距演武台的双幅风绸，取景与手脚落点不变。
	var run := smoothstep(.0, 1.53, travel)
	var stride := -cos(travel * PI / 1.87) * run * (1. - brake)
	for i in 2:
		var side: Vector3 = e.side * _sign(i)
		var foot: Vector3 = e.pos + side * (.28 + .044 * run) + UP * (.42 + .11 * _sign(i) * stride)
		var slant: Vector3 = UP - e.dir * (.25 + .89 * run * (1. - brake))
		v.item("paper", foot, slant, .46, GOLD_LEAF, f, .37 * _sign(i) + .09 * stride)
		var flutter := sin(1.19 * travel + 4.71 * step + i * 2.13)
		var knot := foot + slant.normalized() * .078
		var end: Vector3 = knot - e.dir * ((.46 + .52 * wait) * (1. - .49 * brake)) + side * (.09 + .11 * flutter)
		end.y += .11 * flutter - .22 * brake
		_stroke(v, knot, knot.lerp(end, .56) + UP * (.17 - .22 * flutter), end, 4, .126, .054, CINNABAR, .94 * f, 6, u)
		v.glow(foot, (.38 + .38 * wait) * .63, WIND, f * .76, 1.09)
		if run < .999:
			var inlet: Vector3 = e.origin - e.dir * (2.31 - 1.18 * wait) + side * (.91 - .38 * wait) + UP * .09
			var pull: Vector3 = inlet + side * (.6 + .47 * wait) + UP * (.52 + .71 * wait)
			var gather := f * (1. - run)
			_stroke(v, inlet, pull, foot, 6, .19, .52, WIND, (.31 + .6 * wait) * gather, 4, wait)
			v.puff(inlet, 1.19 - .21 * wait, DUST, .62 * gather, 1, wait)
			v.ribbon(foot - side * .16 - UP * .19, foot + side * .14 + UP * .21, .12, GOLD_LEAF, gather * wait, 0, wait)
		if travel < .06:
			continue
		var half: float = e.width * .46
		var front: Vector3 = e.pos + UP * .71 + e.dir * .49
		var wing: Vector3 = e.pos - e.dir * .52 + side * half + UP * (.46 + .08 * flutter)
		_stroke(v, front, front + side * (.72 * half) - UP * .14, wing, 3, .21, .46, WIND, .73 * f * run, 4, u)
		# 两脚错开半个步幅，绸边沿同一条曲线自然收尖，脚步停后绸尾下坠。
		var span := minf(1.95, travel)
		var last := foot
		for j in range(1, 7):
			var x := j / 6.
			var dist := span * x
			var wave := (travel - dist) * 1.13 + i * PI + 5.2 * rest
			var spread := (.66 + .24 * sin(wave)) * run * .47
			var lift := .11 + (.22 + .14 * cos(wave)) * (1. - brake)
			var p: Vector3 = v.ground(e.pos - e.dir * dist + side * (.34 + x * spread), lift)
			v.ribbon(last, p, (.51 - .36 * x) * .69, WIND.lerp(JADE, .41 * x), f * run * (1. - .82 * x * x), 6, u)
			last = p
	# 同一个足印在下一步之前固定在地面。
	var first := floori(travel / 1.87)
	for j in 4:
		var n := first - j
		if n < 0: break
		var dust: Vector3 = v.ground(e.origin + e.dir * (n * 1.87) + e.side * (.31 * _sign(n)), .16)
		var t := (travel - n * 1.87) / 7.48
		v.puff(dust, .72 + 1.09 * t, DUST, _fade(t, .01) * .57 * f, 1, t)

func _stride(v, e, u: float) -> void:
	var scale := .64 if e.studio else 1.
	if e.phase == "cast":
		for i in 2:
			var d: Vector3 = e.side * _sign(i)
			var press := smoothstep(.13 * i, 1., u)
			var shoe: Vector3 = e.pos + d * .29 + UP * (.25 - .06 * press)
			shoe = _boot(v, e, i == 0, .14, shoe) + UP * (.06 * (1. - press))
			v.item("paper", shoe, e.dir + UP * (.7 - .63 * press), .66 * scale, MINT, u, _sign(i) * .24)
			v.ribbon(shoe + d * ((1.3 - press) * scale), shoe, .33 * scale, MINT, u * .68, 4, u)
			v.glow(shoe, (.33 + .26 * press) * scale, IVORY, u, 1.)
		return
	if e.phase != "release": return
	for i in 2:
		var d: Vector3 = e.side * _sign(i)
		var t := (u - .16 * i) / .84
		var shoe: Vector3 = _boot(v, e, i == 0, .14, e.pos + d * .29 + UP * .19)
		if t <= .0:
			v.item("paper", shoe, e.dir + UP * .07, .66 * scale, MINT, 1., _sign(i) * .24)
			v.glow(shoe, .59 * scale, IVORY, 1., 1.)
			continue
		if t >= 1.: continue
		# 起步一足压纸，一足带起纸角。符随足走，尘线从起点沿两翼向后推。
		var push := _ease(t * 2.2)
		var lift := sin(PI * t)
		var ankle: Vector3 = shoe + (d * (.29 * lift) - e.dir * (1.04 * push) + UP * (.87 * lift)) * scale
		var tilt: Vector3 = e.dir * cos(3. * t) + UP * (.07 + sin(3. * t)) + d * (.22 * lift)
		v.item("paper", ankle, tilt, (.66 + .06 * push) * scale, MINT, _fade(t, .63), _sign(i) * .24 + 4.7 * t)
		if t < .73:
			var fold := ankle + (d * (.24 + .47 * push) - UP * (.38 * lift)) * scale
			_stroke(v, shoe, fold, ankle, 3, .38 * scale, .19 * scale, WIND, .81 * _fade(t / .73), 6, t)
		if t < .48: v.glow(shoe, (.59 + .17 * push) * scale, IVORY, _fade(t / .48, .03), 1.03)
		var earlier: Vector3 = e.origin + d * .29 + UP * .16
		for j in 3:
			var k := (t - .069 * j) / .862
			if k <= .0: break
			var wave := _ease(k * 1.89)
			var size: float = .36 + (e.r * .68 - .36) * wave * (.74 + .21 * sin(1.8 * j)) * scale
			var at: Vector3 = e.origin + e.dir * ((1.53 - j * 1.26 - .43 * k) * scale)
			var q: Vector3 = v.ground(at + d * size, .117 + .36 * k)
			if k < 1.:
				var arc: Vector3 = earlier.lerp(q, .5) + (e.dir * .48 + d * .42 + UP * (.26 * j * sin(PI * k))) * scale
				_stroke(v, earlier, arc, q, 3, .29 * scale, (.47 - j * .08) * scale, MINT, .76 * _fade(k, .23) * wave, 4, k)
				v.puff(q, (.61 + 1.35 * k) * scale, DUST, .63 * _fade(k, .19) * wave, 1, k)
			earlier = q

func _buckle(v, e, u: float) -> void:
	if e.phase != "passive": return
	var f := _fade(u, .18)
	if e.trigger == "learn":
		var ankle: Vector3 = _boot(v, e, true, .72, e.pos + e.side * .32 + UP * .46)
		v.item("coin", ankle, e.dir, .37, BRASS, f, PI * .5)
		v.ribbon(ankle, ankle - e.dir * (.46 + .62 * u), .16, CINNABAR, f, 6, u)
		v.glow(ankle, .33, IVORY, f, 1.19)
		return
	if e.trigger == "on_hit":
		var light := _fade(u * 1.72, .12)
		var shin: Vector3 = _boot(v, e, true, .78, e.pos + e.side * .31 + UP * .48)
		var pitch := sin(7.2 * u) * .33
		var ray: Vector3 = e.dir + UP * pitch
		var slip: Vector3 = shin + e.dir * (.17 + .69 * _ease(u * 1.8)) + UP * (.23 * u + .29 * pitch)
		v.ribbon(shin - e.dir * .21, slip, .15, WIND, .72 * light, 4, u)
		v.item("paper", slip, ray, .32, GOLD_LEAF, .78 * light, u * 4.59)
		v.line(slip - ray * .31, slip, .042, BRASS, light, 1.13)
		return
	if e.trigger != "bash": return
	var p: Vector3 = e.target - e.dir * .39 + UP * e.aim_height
	# 台上从胫甲前弹出金扣，符纸由膝下翻至腰带，给摆臂留出空隙。
	var scale := .55 if e.studio else 1.
	if e.studio: p = e.target - e.dir * .28 + UP * .58
	var rebound := sin(PI * clampf((u - .17) * 1.26, .0, 1.))
	var c: Vector3 = p - e.dir * ((.32 * (1. - _ease(u * 5.)) + .29 * rebound) * scale) + UP * .18 * rebound * scale
	# 铜扣的薄轴是 Y。正面触点保持不动，退扣时才翻转露出侧边。
	var pitch := -.29 * (1. - _ease(u * 5.)) + 1.41 * rebound
	var face: Vector3 = e.dir * cos(pitch) + UP * sin(pitch)
	var x: Vector3 = e.side.rotated(face, .71 * rebound)
	v.prop("coin", c, Basis(x, face, x.cross(face)).scaled(Vector3.ONE * (.58 * scale)), BRASS, f)
	v.ribbon(c - e.dir * 1.21 * scale - UP * .3 * scale, c, .28 * scale, WIND, f, 4, u)
	v.glow(p, .24 if e.studio else .61, IVORY, f, 1.46)
	for i in 4:
		var d := _dir(e, .66 + i * 1.66)
		var rim: Vector3 = p + (e.side * _sign(i) + UP * _sign(i >> 1)) * (.16 * scale)
		var q := rim + d * ((.89 + .24 * (i % 2)) * _ease(u) * scale) + UP * ((1.24 + .13 * i) * u - 1.62 * u * u) * scale
		v.item("paper", q, d + UP * sin(i + 11. * u), .43 * scale, GOLD_LEAF, _fade(u), i - u * 6.)
		v.ribbon(rim, q, .139 * scale, MINT, f * .84, 4, u)

# 折痕沿竖边，起步处两面收进同一道缝。落点的两半各有自己的倾角和下落速度。
func _fold_charm(v, hinge: Vector3, along: Vector3, side: Vector3, span: float, snap: float, f: float) -> void:
	var tilt := .46 * (1. - snap)
	var z := UP * cos(tilt) + side * sin(tilt)
	var x := along.rotated(z, 1.34 * snap * side.dot(along.cross(UP)))
	var width := span * (1. - .45 * snap)
	v.prop("paper", hinge, Basis(x * width, z.cross(x) * span, z * span), WIND, f)

func _split_charm(v, q: Vector3, d: Vector3, side: Vector3, floor_y: float, i: int, snap: float, u: float, f: float, scale: float) -> void:
	var span := (.89 - .41 * u) * scale
	for j in 2:
		var sign_j := _sign(j)
		var turn := sign_j * (1.04 * snap + u * (2.76 + .24 * i + .41 * j))
		var z := UP * cos(turn) + side * sin(turn)
		var x := d.rotated(z, sign_j * (.56 * snap + .71 * sin(8.6 * u + i + j) * u))
		var spread := (.13 + .46 * snap + .09 * sin(8. * u + i)) * sign_j
		var rise := .21 + (.22 * sign_j + .38) * sin(PI * u) - .54 * u * u
		var sheet := q + (side * spread + UP * rise) * scale
		sheet.y = maxf(sheet.y, floor_y + span * (.5 * absf(z.y) + .13 * absf(x.y)))
		v.prop("paper", sheet, Basis(x * span * .71, z.cross(x) * span, z * span), SILVER, f)

func _soul(v, e, u: float) -> void:
	if e.studio:
		_studio_soul(v, e, u)
		return
	if e.phase == "cast":
		var focus: Vector3 = e.pos + UP * 1.06
		for i in 4:
			var d := _dir(e, PI * .5 * i + u * .81)
			var p := focus + d * (1.42 - .96 * u)
			v.item("paper", p, UP + d * (.61 - .32 * u), 1.05, WIND, u, u * 1.49 + i)
			v.ribbon(p + UP * .31, focus, .2, MINT, .64 * u, 4, u)
		v.glow(focus, .85, SILVER, u, 1.36)
		return
	if e.phase != "release": return
	var f := _fade(u, .37)
	var p: Vector3 = e.target
	var snap := _ease(u * 4.8)
	# 闪现只在落点有判定。原地闪现不画重复的消失剪影，起落之间不画横扫。
	if e.origin.distance_squared_to(p) > .09:
		var fold: Vector3 = e.origin + UP * (1.19 - .66 * snap)
		for i in 2:
			var d: Vector3 = e.side * _sign(i)
			var offset := fold + d * (.46 - .41 * snap)
			_fold_charm(v, offset, e.dir, d, 1.66 - 1.38 * snap, snap, _fade(u, .02))
			v.ribbon(fold + d * .8 + UP * .46, offset, .61, MINT, .53 * _fade(u, .02), 4, u)
		v.puff(fold, 1.11 + snap, STEEL, .58 * _fade(u, .09), 4, u)
	var crown: Vector3 = p + UP * 2.63 - e.dir * .67
	var toe: Vector3 = v.ground(p + e.dir * .39 + e.side * .21, .089)
	# 着地先踏出朱砂足印，另一脚稍迟压上。足迹固定在实际落点，二次移动不拖走。
	if u < .54:
		for i in 2:
			var age := clampf((u - .063 * i) / .46, .0, 1.)
			if age >= 1. or (i == 1 and age <= .0): continue
			var seat: Vector3 = toe if i == 0 else v.ground(p - e.dir * .29 - e.side * .24, .061)
			var pointing := _dir(e, .21 * _sign(i))
			v.ribbon(seat - pointing * .23, seat + pointing * .24, .21, CINNABAR, _fade(age, .41), 6, age)
			var toe_dust := seat + pointing * (.19 + .46 * _ease(age)) + UP * (.31 * age)
			v.puff(toe_dust, .41 + .38 * age, DUST, .61 * _fade(age, .09), 1, age)
	_stroke(v, crown, toe + UP * 1.69 + e.side * .55, toe, 7, .22, .55, WIND, .83 * _fade(u, .12), 0, u)
	v.glow(toe, .96, MINT, f, 1.17)
	for i in 4:
		var a := i * PI * .5 + .64 + .12 * sin(i * 4.)
		var d := _dir(e, a)
		var crosswise := _dir(e, a + PI * .5)
		var lift := .3 + .73 * sin(PI * u)
		var q: Vector3 = v.ground(p + d * (.4 + (e.r * (.86 + .069 * sin(i * 2.)) - .4) * snap), lift)
		var start := p + UP * .34 + (d - crosswise) * .53
		var bend: Vector3 = start.lerp(q, .54) - crosswise * (e.r * (.48 - .37 * u)) + UP * (.39 * sin(i - 8. * u))
		_stroke(v, start, bend, q, 6, .21, .59, WIND, .69 * _fade(u, .24), 4, u)
		_split_charm(v, q, d, crosswise, q.y - lift + .03, i, snap, u, f, 1.)
		v.puff(q, 1.31 + .83 * u, JADE, .5 * _fade(u, .25), 1, u)
	var last: Vector3 = p + UP * .25
	for i in 12:
		var x := (i + 1.) / 12.
		var ray := _dir(e, x * 5.8 + u * 5.)
		var q: Vector3 = p + ray * (.42 + .57 * sin(PI * x)) + UP * (.25 + x * (.66 + u * 3.13))
		v.ribbon(last, q, .36 - .23 * x, SILVER if x > .61 else JADE, .69 * _fade(u, .56), 4, u)
		last = q
	v.glow(last, .59, SILVER, _fade(u, .56), 1.28)

# 演武台上仍保留起步处折符、落脚处四股风与腾起的余气。风尾从脚跟绕向背后，
# 散开的八片纸留在台面的低处，避开身前的弯刀。
func _studio_soul(v, e, u: float) -> void:
	if e.phase == "cast":
		var focus: Vector3 = e.pos + UP * .64
		for i in 4:
			var d := _dir(e, PI * .5 * i + u * .81)
			var sheet := focus + d * (1.07 - .68 * u)
			v.item("paper", sheet, UP + d * (.61 - .32 * u), .51, WIND, u, u * 1.49 + i)
			v.ribbon(sheet + UP * .16, focus, .103, MINT, .64 * u, 4, u)
		v.glow(focus, .46, SILVER, u, 1.36)
		return
	if e.phase != "release": return
	var f := _fade(u, .37)
	var p: Vector3 = e.target
	var snap := _ease(u * 4.8)
	if e.origin.distance_squared_to(p) > .09:
		var fold: Vector3 = e.origin + UP * (.94 - .56 * snap)
		for i in 2:
			var d: Vector3 = e.side * _sign(i)
			var offset := fold + d * (.27 - .24 * snap)
			_fold_charm(v, offset, e.dir, d, .74 - .59 * snap, snap, _fade(u, .02))
			v.ribbon(fold + d * .33 + UP * .27, offset, .26, MINT, .53 * _fade(u, .02), 4, u)
		v.puff(fold, .41 + .36 * snap, STEEL, .58 * _fade(u, .09), 4, u)
	var crown: Vector3 = p + UP * 1.63 - e.dir * .91
	var toe: Vector3 = p + UP * .14 + e.dir * .69
	_stroke(v, crown, crown - UP * 1.51 - e.side * .19, toe, 7, .089, .23, WIND, .83 * _fade(u, .12), 0, u)
	v.glow(toe, .49, MINT, f, 1.17)
	for i in 4:
		var a := i * PI * .5 + .64 + .12 * sin(i * 4.)
		var d := _dir(e, a)
		var across := _dir(e, a + PI * .5)
		var q := p + d * (.34 + (.67 + .13 * sin(i * 2.)) * snap) + UP * (.28 + .32 * sin(PI * u))
		var start := p + UP * .22 + (d - across) * .27
		var bend := start.lerp(q, .54) - across * (.38 - .24 * u) + UP * (.19 * sin(i - 8. * u))
		_stroke(v, start, bend, q, 6, .11, .26, WIND, .74 * _fade(u, .24), 4, u)
		_split_charm(v, q, d, across, p.y + .02, i, snap, u, f, .47)
		v.puff(q, .53 + .34 * u, JADE, .49 * _fade(u, .25), 1, u)
	var last := p + UP * .21
	for i in 12:
		var x := (i + 1.) / 12.
		var ray := _dir(e, x * 5.8 + u * 5.)
		var q: Vector3 = p - e.dir * (.92 * x * x) + ray * (.31 + .24 * sin(PI * x)) + UP * (.21 + x * (.49 + 1.13 * u))
		v.ribbon(last, q, .17 - .11 * x, SILVER if x > .61 else JADE, .75 * _fade(u, .56), 4, u)
		last = q
	v.glow(last, .26, SILVER, _fade(u, .56), 1.28)

func _march(v, e, u: float) -> void:
	if e.phase == "cast":
		for i in 2:
			var hand: Vector3 = e.hand if i == 0 else e.left
			for j in 3:
				var a: Vector3 = UP + e.side * (.36 * (j - 1) * u)
				v.item("paper", hand + a * .33, a, .76, CINNABAR, u, i * PI + j * .34)
			v.glow(hand + UP * .26, .61, MINT, u, 1.04)
		return
	if e.phase != "release": return
	for i in 3:
		var t := clampf((u + .09 - .097 * i) / .88, 0., 1.)
		if t <= .0 or t >= 1.: continue
		var f := _fade(t, .58)
		var row: Vector3 = e.origin + e.dir * (e.r * (.51 * (i - 1) + .22 * t))
		for j in 3:
			var gust := sin(t * 7. + 1.71 * j + i)
			var p: Vector3 = v.ground(row + e.side * ((j - 1) * e.r * .63 + gust * .44), .43 + (1.09 + .34 * gust) * sin(t * PI))
			var z: Vector3 = UP * cos(3.79 * t) + e.dir * sin(3.79 * t) + e.side * (.37 * gust)
			var tail: Vector3 = p - e.dir * (e.r * .25 * _ease(t * 4.)) - UP * (.21 + .17 * sin(7. * t))
			v.item("paper", p, z, .97, CINNABAR, f, j + 4.9 * t)
			_stroke(v, tail, tail.lerp(p, .61) + e.side * gust * .64 + UP * (.53 * gust), p, 3, .17, .54, MINT, .73 * f, 4, t)
			v.line(p - z * .49, p, .039, GOLD_LEAF, f * .81, .96)

# 石秀。扇面仍在释放时全部结算。斧口取自实体斧前趾的局部坐标，
# 每一段余光独立回采当时的倾角和自转，转弯时不把旧刃痕拧到新朝向。
const AXE_TOE := Vector3(.223, .0, .5)

func _axe_pose(v, e, reach: float, spread: float, t: float, windup := 1.) -> Transform3D:
	var sweep := t * t * (2.31 - 1.31 * t)
	var a := spread * (-.88 + 1.76 * sweep)
	var radial := _dir(e, a)
	var radius := .126 + .775 * t * (1.71 - .71 * t)
	# 极坐标轨迹的径向速度和切向速度。斧的自转平面沿飞行切线侧倾。
	var turn := radius * spread * 1.76 * t * (4.62 - 3.93 * t)
	var forward := (radial * (.775 * (1.71 - 1.42 * t)) + radial.cross(UP) * turn).normalized()
	var bank := (UP - forward.cross(UP) * .42).normalized()
	var spin := -.83 + 1.22 * windup * windup + 14.9 * t
	var c := cos(spin)
	var s := sin(spin)
	var shaft := bank * c + forward * s
	var edge := forward * c - bank * s
	var scale := .73 if e.studio else 1.
	var out := smoothstep(.0, .153, t)
	var length := (1.28 + .61 * out) * scale
	var frame := Basis(edge, shaft.cross(edge), shaft).scaled(Vector3.ONE * length)
	if t <= .0:
		return Transform3D(frame, e.hand + shaft * (.352 * length))
	var place: Vector3 = e.origin + radial * (reach * radius)
	var lift := (.972 + .34 * (1. - t) + .73 * sin(PI * t)) * scale
	var center: Vector3 = v.ground(place, lift)
	# 最后一转以实体刃趾接触的坡面为准。斜坡上不能拿斧柄中央的地高代替刃口。
	if t > .86 and not e.studio:
		var toe := center + frame * AXE_TOE
		var seat: Vector3 = v.ground(toe, .034)
		center.y += (seat.y - toe.y) * smoothstep(.86, 1., t)
	if out < 1.:
		var hand: Vector3 = e.hand + shaft * (.352 * length)
		center = hand.lerp(center, out)
	return Transform3D(frame, center)

func _hurled_axe(v, e, u: float) -> void:
	var reach: float = e.len
	var spread := deg_to_rad(float(e.fx.get("arc", 60.)) * .5)
	if e.phase == "cast":
		var ready := _axe_pose(v, e, reach, spread, .0, u)
		v.prop("axe", ready.origin, ready.basis, BRASS, u * .84)
		v.glow(ready * AXE_TOE, .49, BRASS, u, 1.33)
		for i in 2:
			var d := _dir(e, spread * _sign(i))
			v.line(e.origin + d * .83 + UP * .23, v.ground(e.origin + d * (reach * .43 * u + .84), .23), .044, EMBER, .62 * u, .98)
		return
	if e.phase != "release": return
	var scale := .73 if e.studio else 1.
	# 扇沿亮线瞬时标明两端，掀土从左到右短促接力。尘与标线共用地形样点。
	if u < .73:
		var slash := _fade(u / .73, .28)
		var prev: Vector3 = e.origin
		for i in 7:
			var weight := i / 6.
			var d := _dir(e, spread * (2. * weight - 1.))
			var ground: Vector3 = v.ground(e.origin + d * reach, .113)
			var q := ground + UP * ((.48 + .23 * sin(PI * weight)) * scale)
			if i > 0:
				var lip := prev.lerp(q, .5) + d * (reach * .0076)
				_stroke(v, prev, lip, q, 2, .34 * scale, .34 * scale, BRASS, .51 * slash, 0, u)
			if i % 2 == 0:
				var age := (u - .19 * weight) / .54
				if age >= .0 and age < 1.:
					var push := _ease(age)
					var heel: Vector3 = e.origin.lerp(ground, .19 + .42 * push) + UP * (.47 * scale)
					var across := d.cross(UP)
					var elbow := heel.lerp(q, .66) - across * ((.61 + .29 * sin(4.2 * i)) * scale) + UP * (.44 * scale)
					var power := _fade(age, .31)
					_stroke(v, heel, elbow, q, 3, .17 * scale, .61 * scale, EMBER, .46 * power, 4, age)
					v.puff(ground + (across * .52 + UP * .42) * (push * scale), (.89 + .71 * age) * scale, DUST, .58 * power, 1, age)
			prev = q
	var t := minf(1., u / .78)
	var settle := maxf(.0, (u - .78) / .22)
	var pose := _axe_pose(v, e, reach, spread, t)
	var toe := pose * AXE_TOE
	if settle > .0:
		# 刃趾咬住土，木柄以落点为轴回摆，斧头不在收势时滑行。
		pose.basis = pose.basis.rotated(pose.basis.y.normalized(), -.34 * sin(7.1 * settle) * exp(-3.6 * settle))
		pose.origin = toe - pose.basis * AXE_TOE
	var alpha := _fade(u, .73)
	v.prop("axe", pose.origin, pose.basis, BRASS.lerp(STEEL, smoothstep(.0, .15, t)), alpha)
	v.glow(toe, (.49 + .21 * t) * scale, IVORY, alpha, 1.37)
	var tail := toe
	var trail := _fade(u / .89, .76)
	for j in 6:
		var k := u / .78 - .025 * (j + 1)
		if k <= .0 or trail <= .006: break
		if k >= 1.: continue
		var ghost := _axe_pose(v, e, reach, spread, k) * AXE_TOE
		v.ribbon(tail, ghost, (.46 - .054 * j) * scale, IVORY if j < 2 else EMBER, (.89 - .109 * j) * trail, 0, u)
		tail = ghost
	if settle > .0:
		# 最后四束铜火从着地点沿来势偏转，替代全程悬在斧背后的亮线。
		var forward := _dir(e, spread * .88 + 1.14)
		v.burst(toe + UP * .04, forward, 1.32 * scale, BRASS, settle, 4, 0)

# 斧刃在柄轴侧面。以斧腹的切点约束挥扫，让手腕带起斧首，避免起手时横跳。
func _sand_edge(v, e, toe: Vector3, angle: float, lift: float, size: float, shade: Color, alpha: float) -> void:
	var radial := _dir(e, angle)
	var cut := _dir(e, angle - PI * .5) - UP * .46
	var shaft: Vector3 = e.hand.direction_to(toe).lerp(radial, .74 * lift).normalized()
	var edge := (cut - shaft * shaft.dot(cut)).normalized()
	_bladed(v, "axe", toe - (shaft * .342 + edge * .212) * size, shaft, edge, size, shade, alpha)

func _sandstorm(v, e, u: float) -> void:
	if e.studio:
		_studio_sandstorm(v, e, u)
		return
	if e.phase == "cast":
		var low: Vector3 = v.ground(e.pos + e.side * .84, .68 - .61 * u * u)
		_sand_edge(v, e, low, PI * .5, .0, 1.27, SOIL, u)
		v.puff(low, 1.39 * u, DUST, u * .68, 1, u)
		v.ribbon(low - e.dir * 1.61, low, .35, DUST, u, 1, u)
		return
	if e.phase != "release": return
	var t := _ease(u * 1.47)
	var a := PI * .5 - 6.2 * t
	var axis := _dir(e, a)
	var tip: Vector3 = v.ground(e.origin + axis * (.84 + .81 * t), .07 + 1.24 * t)
	_sand_edge(v, e, tip, a, t, 1.27 + .39 * t, SOIL.lerp(STEEL, _ease(t)), _fade(u, .17))
	for i in 6:
		var f := _fade(u, .37)
		var angle := a * .72 + PI * i / 3.
		var d := _dir(e, angle)
		var high := _dir(e, angle - .72)
		var push: float = e.r * (.14 + .78 * _ease(u * 3.8))
		var root: Vector3 = v.ground(e.origin + d * push * .74, .19)
		var lift := .36 + (1.18 + .41 * sin(i * 5.)) * t
		var crest: Vector3 = v.ground(e.origin + high * push, lift)
		var size := .21 + i * .023
		var debris := crest + high * (.19 * _ease(u)) + UP * (.2 * size - lift + (1.34 - i * .081) * _hop(u))
		var lip: Vector3 = root.lerp(crest, .46) + d * (.92 * t) - UP * (.16 + .35 * t)
		_stroke(v, root, lip, crest, 4, .91, 1.31 + .83 * t, DUST, .72 * f, 1, u)
		v.puff(crest, 1.44 + t, SOIL, .49 * f, 1, u)
		v.ribbon(crest, crest + _dir(e, angle - 2.31) * 1.53, .28, GOLD_LEAF, .51 * f, 4, u)
		v.item("chunk", debris, high, size, DUST, _fade(u), _soil_roll(float(i), -11., u))
		v.ribbon(debris - high * (.91 * (1. - u)), debris, .19, SOIL, .81 * f, 1, u)

# 近景能看清贴地的斧刃。六道沙脊向两边掀起，近身的细沙贴靴滚过，
# 外侧的土片随风翻面又回落，不把镜头前的一段沙脊抬到眼前。
func _studio_sandstorm(v, e, u: float) -> void:
	if e.phase == "cast":
		var low: Vector3 = e.pos + e.side * .84 + UP * (.68 - .61 * u * u)
		_sand_edge(v, e, low, PI * .5, .0, 1.01, SOIL, u)
		v.puff(low, .69 * u, DUST, .58 * u, 1, u)
		v.ribbon(low - e.dir * .73, low, .19, DUST, u, 1, u)
		return
	if e.phase != "release": return
	var t := _ease(u * 1.47)
	var a := PI * .5 - 6.2 * t
	var axis := _dir(e, a)
	var tip: Vector3 = e.origin + axis * (.84 + .39 * t) + UP * (.07 + .65 * t)
	_sand_edge(v, e, tip, a, t, 1.01 - .04 * t, SOIL.lerp(STEEL, _ease(t)), _fade(u, .17))
	var f := _fade(u, .37)
	for i in 6:
		var angle := a * .72 + PI * i / 3.
		var d := _dir(e, angle)
		var high := _dir(e, angle - .72)
		var side := _dir(e, angle - 2.29)
		var spread := (.24 + .97 * _ease(3.8 * u)) * (.94 + .06 * sin(i * 2.3))
		var flank := absf(sin(angle - .23))
		var rake := (.19 + .61 * flank * flank) * t
		var root: Vector3 = e.origin + d * spread * .71 + UP * .092
		var crest: Vector3 = e.origin + high * spread + UP * (.13 + rake * (.81 + .17 * sin(i * 5.)))
		var lip := root.lerp(crest, .51) + d * (.28 * t) - UP * (.08 + .17 * rake)
		_stroke(v, root, lip, crest, 4, .23, .38 + .29 * rake, DUST, .72 * f, 1, u)
		v.puff(crest, .42 + .52 * rake, SOIL, (.41 + .23 * flank) * f, 1, u)
		_stroke(v, crest, crest + side * .3 + UP * .14, crest + side * .58, 3, .096, .032, GOLD_LEAF, .66 * f, 4, u)
		var age := clampf((u - .034 * (i % 3)) * 1.22, .0, 1.)
		var size := .104 + .017 * i
		var chip: Vector3 = e.origin + high * (spread + .14 * _ease(age)) + UP * (.21 * size + (.38 + .41 * rake) * _hop(age))
		v.item("chunk", chip, high, size, DUST, _fade(u), _soil_roll(float(i), -9., age))
		v.ribbon(chip - side * (.27 * (1. - age)), chip, .094, SOIL, .72 * f, 1, u)

func _frenzy(v, e, u: float) -> void:
	if e.phase != "passive": return
	# 第一斧压下，第二斧反撩，末击从两道刃光之间抢出。三击间隔逐次缩短。
	var plane: Vector3 = e.side * .8 + UP * .6
	var first := smoothstep(.0, .21, u)
	var back := smoothstep(.21, .33, u)
	var finish := smoothstep(.33, .57, u)
	var turn := .65 - 1.21 * first + 1.07 * back - .91 * finish + .19 * smoothstep(.57, 1., u)
	# 升级攻速让真正的刃尖先回抖一次，避免第二斧和收势都匀速滑过。
	var spring := maxf(.0, u - .57)
	var grip := clampi(e.rank, 1, 3)
	turn += .23 * sin(spring * (21. + 3. * grip)) * exp(-8.1 * spring)
	var shaft: Vector3 = e.dir * cos(turn) + plane * sin(turn)
	var edge: Vector3 = e.dir * sin(turn) - plane * cos(turn)
	var p: Vector3 = e.hand + shaft * .339
	_bladed(v, "axe", p, shaft, edge, .94, STEEL, _fade(u, .38) * .64)
	var toe := p + (edge * AXE_TOE.x + shaft * AXE_TOE.z) * .94
	var hit := maxf(sin(first * PI), maxf(sin(back * PI), sin(finish * PI)))
	v.line(toe - shaft * .23, toe, .039, SILVER, hit, 1.32)
	for i in 3:
		var delay := .0 if i == 0 else (.21 if i == 1 else .33)
		var k := (u - delay) / (.48 + .094 * i)
		if k <= .0 or k >= 1.: continue
		var sign_i := _sign(i)
		var advance := _ease(k * (2.37 if i == 1 else 1.58))
		var start: Vector3 = e.hand + e.dir * .43 + plane * (.53 * sign_i) + UP * (.19 * i - .14)
		var point: Vector3 = start + e.dir * ((.53 + .13 * i) * advance) - plane * (.94 * advance * sign_i)
		var bend: Vector3 = start.lerp(point, .5) + e.dir * (.47 * advance)
		var f := _fade(k, .38)
		_stroke(v, start, bend, point, 4, .11, .24, SILVER if i == 1 else WIND, f, 0, k)
		if k < .57: v.glow(point, .24, SILVER, _fade(k / .57), 1.21)

# 击鼓用斧背，模型中心到锤面的偏移是 (-.212, 0, .32)，尾绦系在实柄的铜箍上。
func _drum_axe(v, head: Vector3, shaft: Vector3, axis: Vector3, size: float, f: float) -> Vector3:
	var edge := (axis - shaft * shaft.dot(axis)).normalized()
	var hub := head - (shaft * .32 - edge * .212) * size
	_bladed(v, "axe", hub, shaft, edge, size, BRASS, f)
	return hub - (shaft * .46 + edge * .071) * size

func _blood_oath(v, e, u: float) -> void:
	var ready: bool = e.phase == "cast"
	if not ready and e.phase != "release": return
	var f := u if ready else _fade(u, .32)
	var hit := smoothstep(.47, 1., u) if ready else 1.
	var rebound := .0 if ready else sin(27. * u) * exp(-6.2 * u)
	if e.studio:
		_studio_oath(v, e, u, ready, f, hit, rebound)
		return
	var drum_axis: Vector3 = (UP + e.dir * .16).normalized()
	var drum_depth := 1.16 - .085 * rebound
	var center: Vector3 = e.origin + UP * (.36 + .63 * (1. - hit) + .5 * drum_depth) + e.dir * 1.32
	var top: Vector3 = center + drum_axis * (drum_depth * .5)
	var size := 1.87 + .09 * rebound
	var drum_frame := Basis(e.side, drum_axis.cross(e.side), drum_axis)
	v.prop("drum", center, drum_frame.scaled_local(Vector3(size, size, drum_depth)), CINNABAR, .89 * f)
	for i in 2:
		var side: Vector3 = e.side * _sign(i)
		var tilt: Vector3 = (-side * (.51 + .67 * hit) + UP * (1.51 - 1.74 * hit + .51 * rebound)).normalized()
		var head: Vector3 = top + side * (.91 - .49 * hit) + drum_axis * (1.39 * (1. - hit) + .23 * absf(rebound))
		var knot := _drum_axe(v, head, tilt, drum_axis, 1.77, f)
		v.ribbon(knot, knot + side * .43 + UP * (.39 * rebound - .32), .21, CINNABAR, f, 6, u)
	if ready:
		v.glow(top, .8, BRASS, hit, 1.3)
		return
	v.glow(top, 1.17 + .19 * rebound, IVORY, f, 1.19)
	if u < .33: v.burst(top, UP, 2.04, BRASS, u / .33, 4, 0)
	# 旗在援军范围内受同一阵风，先掀靠近旗杆的上缘，分叉的旗尾再跟上。
	for i in 4:
		var t := clampf((u + .053 - .031 * i) * 1.12, 0., 1.)
		if t <= .0 or t >= 1.: continue
		var d := _dir(e, i * PI * .5 + .66)
		var wing := _dir(e, i * PI * .5 + 2.23)
		var wind := _ease(t * 3.76)
		var spot: Vector3 = v.ground(e.origin + d * e.r * .78, .0)
		var pole := (UP + d * (.52 - .43 * wind + .09 * sin(t * 13.))).normalized()
		var outward := (d + wing * .19).normalized()
		var alpha := _fade(t, .52) * _fade(u, .78)
		var flag_face := pole.cross(outward).normalized()
		var frame := Basis(flag_face.cross(pole), flag_face, pole)
		var height := 3.67 * wind
		var flag := spot + (pole * .5 + frame.x * .295) * height
		var crest := spot + pole * (.874 * height)
		var cloth := _ease(t * 2.74)
		var bend := crest + frame.x * (1.59 * cloth) - UP * (.48 * sin(t * 9.) * cloth)
		v.prop("banner", flag, frame.scaled(Vector3.ONE * height), CINNABAR, alpha)
		# 鼓浪由内向外掠过。只在移动的波峰卷起红绸，旗脚与鼓之间不挂长条。
		var sweep := _ease(t * 2.18)
		var arrival: Vector3 = center.lerp(spot, sweep) + UP * (.27 + .31 * sin(PI * sweep))
		var wake: Vector3 = center.lerp(spot, maxf(.0, sweep - .37)) + UP * .16
		var spread := wing * (1.12 + 1.37 * wind)
		var force := _fade(t, .12) * alpha
		_stroke(v, wake - spread * .49, arrival + spread * .17 + UP * 1.06, arrival, 5, .13, .58, CINNABAR, .71 * force, 6, t)
		_stroke(v, arrival - spread - d * .49, arrival + d * .84, arrival + spread - d * .49, 4, .69, .42, DUST, .54 * force, 1, t)
		v.puff(spot + UP * .24, 1.31 + .59 * wind, SOIL, .67 * force * wind, 1, t)
		v.ribbon(crest, bend, .92, CINNABAR, .79 * alpha, 6, t)
		for j in 2:
			var tail := _ease(t * (2.28 - .31 * j))
			var end: Vector3 = bend + (outward * (.87 + .31 * j) + UP * (.43 * _sign(j) + .53 * sin(t * 9. - 1.2))) * tail
			v.ribbon(bend, end, .42, CINNABAR if j else EMBER, alpha, 6, t)
			v.line(bend + UP * .11, end, .043, BRASS, .67 * alpha, .89)

# 旗杆由脚向上长，旗面沿模型正 X 展开。杆长和旗幅分别控制，顶上的短绦接在绑绳处。
func _studio_standard(v, foot: Vector3, pole: Vector3, gust: Vector3, height: float, cloth: float, alpha: float, phase: float) -> void:
	if height < .01 or alpha < .008: return
	var y := pole.cross(gust).normalized()
	var x := y.cross(pole)
	var frame := Basis(x * cloth, y * cloth, pole * height)
	v.prop("banner", foot + pole * (.5 * height) + x * (.295 * cloth), frame, CINNABAR, alpha)
	var crest := foot + pole * (.874 * height)
	var bend := crest + (x * .34 + y * .064 - UP * (.048 * sin(phase))) * cloth
	v.ribbon(crest, bend, .083 * cloth, CINNABAR, .79 * alpha, 6, phase * .1)
	for j in 2:
		var tail := bend + (x * (.18 + .097 * j) + UP * (.047 * _sign(j) - .085 * sin(phase - 1.2))) * cloth
		v.ribbon(bend, tail, .044 * cloth, CINNABAR if j else EMBER, alpha, 6, phase * .1)

# 双斧以斧背击鼓，鼓腹压缩时底边仍落地。四面旗在鼓后分两层扬起，给正中的双刀留空。
func _studio_oath(v, e, u: float, ready: bool, f: float, hit: float, rebound: float) -> void:
	var left := _dir(e, 1.08)
	var back := _dir(e, 2.65)
	var spot: Vector3 = e.origin + left * 1.02 - back * .41
	var axis := (UP - back * .23).normalized()
	var depth := .59 - .042 * rebound
	var span := .83 + .041 * rebound
	var center := spot + UP * (.49 * depth + .089 + .22 * (1. - hit))
	var top := center + axis * (.5 * depth)
	v.prop("drum", center, Basis(left * span, axis.cross(left) * span, axis * depth), CINNABAR, .94 * f)
	for i in 2:
		var s := _sign(i)
		var grip: Vector3 = e.hand if i == 0 else e.left
		var head := top + left * (.113 * s) + axis.cross(left) * (.056 * s) + axis * (.33 * (1. - hit) + .13 * absf(rebound))
		var lean := left * (.26 + .39 * hit) * s + back * (.15 * s)
		var shaft := (lean - UP * (.83 - .56 * hit + .083 * rebound)).normalized()
		var knot := _drum_axe(v, head, shaft, axis, .77, f)
		var tail := knot - UP * (.19 + .085 * rebound) - left * (.083 * s)
		_stroke(v, knot, knot.lerp(tail, .5) - back * .11, tail, 3, .076, .027, CINNABAR, f, 6, u)
		if ready:
			_stroke(v, grip, grip.lerp(knot, .4) - UP * .18, knot, 4, .033, .073, GOLD_LEAF, f * .53, 4, u)
	if ready:
		v.glow(top, .38, BRASS, hit, 1.3)
		return
	v.glow(top, .48 + .077 * rebound, IVORY, f, 1.16)
	if u < .33: v.burst(top, UP, .43, BRASS, u / .33, 4, 0)
	for i in 4:
		var t := clampf((u + .053 - .031 * i) * 1.12, 0., 1.)
		if t <= .0 or t >= 1.: continue
		var flank := left * _sign(i)
		var outer := 1. if i >= 2 else .0
		var foot: Vector3 = e.origin + flank * (.8 + .29 * outer) + back * (1.06 - .62 * outer)
		var wind := _ease(t * 3.76)
		var pole := (UP + flank * (.19 - .17 * wind + .048 * sin(13. * t))).normalized()
		var gust := flank + back * (.41 + .18 * sin(11. * t))
		var height := (1.46 - .39 * outer - .081 * _sign(i)) * wind
		var alpha := _fade(t, .52) * _fade(u, .78)
		_studio_standard(v, foot, pole, gust, height, (.73 - .18 * outer) * wind, alpha, 9. * t)
		var sweep := _ease(t * 2.18)
		var arrival := spot.lerp(foot, sweep) + UP * (.097 + .16 * sin(PI * sweep))
		var wake := spot.lerp(foot, maxf(.0, sweep - .37)) + UP * .081
		var tangent := UP.cross(foot - spot).normalized()
		var force := _fade(t, .12) * alpha
		_stroke(v, wake - tangent * .27, arrival + UP * .28, arrival, 4, .046, .18, CINNABAR, .78 * force, 6, t)
		_stroke(v, arrival - tangent * .38, arrival + back * .23, arrival + tangent * .38, 4, .27, .19, DUST, .6 * force, 1, t)
		v.puff(foot + UP * .11, .49 + .21 * wind, SOIL, .67 * force * wind, 1, t)

func _route(v, e, u: float) -> void:
	var ready: bool = e.phase == "cast"
	if not ready and e.phase != "release": return
	# 路标画在手持纸图上。盘陀路的安全坐标由关卡独立给出。
	var f := u if ready else _fade(u, .63)
	var unfolding := .0 if ready else _ease(u * 4.)
	var c: Vector3 = e.left + UP * (.07 + .21 * unfolding) + e.dir * .49
	var stem: Vector3 = (UP + e.side * .35 - e.dir * .18).normalized()
	var q: Vector3 = c + e.side * .77
	var map_axes := Basis(-e.side, UP, e.dir)
	v.prop("paper", c, map_axes.scaled_local(Vector3(.98 + 1.37 * unfolding, 1.03, .84 + .74 * unfolding)), IVORY, f)
	v.line(q - stem * .59, q + stem * .79, .073, IVORY, f, .67)
	for i in 5:
		var a: Vector3 = (e.side * _sign(i) + e.dir * .37 + UP * (.26 + u * .53)).normalized()
		var p: Vector3 = q + stem * (i * .22 - .28) + a * .19
		v.item("leaf", p, a, .72, MINT if i % 2 else SILVER, f, i * 1.44 + .46 * sin(6. * u + i))
	if ready: return
	var elbow: Vector3 = c + UP * .11
	var start: Vector3 = elbow - e.dir * .61 - e.side * .13
	var stop: Vector3 = elbow + e.side * .37 + e.dir * .41
	var pivot := start.lerp(elbow, smoothstep(.09, .32, u))
	var tip := elbow.lerp(stop, smoothstep(.32, .57, u))
	v.line(start, pivot, .059, BRASS, f, 1.21)
	v.line(elbow, tip, .059, BRASS, f, 1.21)
	var cursor := tip if u > .32 else pivot
	var pointer: Vector3 = (e.side * .63 + e.dir * .41 + UP * .89).normalized()
	# 图上转折处有松枝点注，位置随左手，不能在关卡中暗示另一条安全路径。
	var tap := .061 + .13 * absf(sin(PI * smoothstep(.21, .57, u)))
	v.item("bamboo", cursor + pointer * (.41 + tap), -pointer, .82, BRASS, f, .71, .39)
	v.glow(cursor, .23, IVORY, f, 1.23)
	var stop_ink := smoothstep(.52, .61, u) * f
	v.line(stop - e.side * .079, stop + e.side * .079, .053, CINNABAR, stop_ink, 1.09)

# 鲁智深。Earthstrike 和 MountainSlam 已有双手握杖动作，触地帧只描杖上黄铜和撞点。
# .225 / .235 对齐 fissure.gd 中的裂墙、回音扫过时间，地形和敌人脚下的余震仍归原演出。
func _staff_pose(v, e) -> void:
	if e.studio or e.hero != "lu_zhishen" or not is_instance_valid(e.actor): return
	if not "art" in v or not is_instance_valid(v.art) or not "stage" in v.art: return
	var stage = v.art.stage
	if not is_instance_valid(stage) or not "people" in stage: return
	var model = stage.people.get(e.actor.entity_id)
	if not is_instance_valid(model) or model.u != e.actor or not model.visible: return
	if not model.body or not is_instance_valid(model.body.rig): return
	var rig: Skeleton3D = model.body.rig
	var joint := rig.find_bone(&"Ritual")
	if joint < 0: return
	# 同 contact_spark79 的禅杖刃口标定。翻腕抡杖时手背会远离铁杆。
	var frame := rig.global_transform * rig.get_bone_global_pose(joint) * rig.get_bone_global_rest(joint).affine_inverse()
	var handle: Vector3 = frame * Grip.STAFF[0]
	var along: Vector3 = Grip.STAFF[1].normalized()
	var shaft := frame.basis * along
	var edge := handle + shaft * 1.239
	var slam: bool = e.id in ["lu_zhishen_q", "lu_zhishen_r"]
	if slam:
		if model.body.clip != ("Earthstrike" if e.id == "lu_zhishen_q" else "MountainSlam") or e.actor._cast_serial != e.serial: return
		# shape77_arms.moon 的实铲在杆身正端，月牙在另一端。铲口是抛物线，
		# 随落杖转到曲线上最低的一点，侧着敲地时先着地的是外角。
		var across := frame.basis * along.cross(Vector3.RIGHT).normalized()
		var turn := clampf(.166 * across.y / (.144 * minf(-.1, shaft.y)), -1., 1.)
		turn *= smoothstep(.07, .42, -shaft.normalized().y)
		edge += across * (.166 * turn) - shaft * (.072 * turn * turn)
	if edge.distance_squared_to(handle) < .04: return
	if "host" in v.art and is_instance_valid(v.art.host) and not v.art.host.seen(e.planar(edge)): return
	e.weapon_grip = handle
	e.weapon_tip = edge
	if not slam: return
	var neck := handle + shaft * 1.017
	e.link["staff_neck"] = neck
	if e.phase != "release" or e.drawn_tick >= 0 or e.link.has("staff_contact") or shaft.y >= .0: return
	# 仅首个可见的触地帧固定撞点。下坡处保留铲上火星，尘土落到坡面。
	# 上坡若有部分刃口入土，从铲颈向外找可见的交界，避免光从地下透出。
	var floor_at: Vector3 = v.ground(edge, .024)
	if edge.y < floor_at.y and neck.y > v.ground(neck, .024).y:
		var upper := neck
		for i in 5:
			var p := upper.lerp(edge, .5)
			if p.y > v.ground(p, .024).y: upper = p
			else: edge = p
		floor_at = v.ground(edge, .024)
	edge.y = maxf(edge.y, floor_at.y)
	e.link["staff_contact"] = edge
	e.link["staff_floor"] = floor_at

func _staff_flash(v, e, weight: float) -> void:
	var t: float = e.age
	if t >= .32: return
	var hit: Vector3 = e.link.staff_contact
	if not v.art.host.seen(e.planar(hit)): return
	var soil: Vector3 = e.link.staff_floor
	var light := _fade(t / .24, .09) * weight
	# 杖颈随收势退去，爆光和金屑留在原地，不随下一次普攻带走。
	if t < .10 and e.weapon_tip != Vector3.ZERO:
		v.ribbon(e.link.staff_neck, e.weapon_tip, .114, BRASS, .91 * light * _fade(t / .10, .0), 0, t)
	v.glow(hit, .54, IVORY, .86 * light, 1.21)
	v.burst(hit, e.dir, .94, BRASS, t / .32, 4, 0)
	var gap := clampf(hit.y - soil.y, .0, .51)
	v.puff(soil + UP * (.059 + gap * .42), .36 + gap, DUST, .53 * light, 1, t / .32)

func _willow(v, e, u: float) -> void:
	var heel: Vector3 = v.ground(e.origin + e.dir * .93, .115)
	if e.phase == "cast":
		var swing := maxf(.0, (u - .51) / .49)
		var falling := swing * swing
		var raised: Vector3 = e.hand + e.dir * .24 + e.side * .21 - UP * .63
		var rim := raised.lerp(heel, falling) + UP * (.18 * sin(PI * u))
		var grip: Vector3 = e.hand
		if e.weapon_tip != Vector3.ZERO and e.weapon_grip != Vector3.ZERO:
			grip = e.weapon_grip
			rim = e.weapon_tip
		if not e.studio and e.weapon_tip != Vector3.ZERO and e.link.has("staff_neck"):
			v.ribbon(grip, e.link.staff_neck, .082, BRASS, .76 * u, 0, u)
			v.ribbon(e.link.staff_neck, rim, .114, BRASS, .92 * u, 0, u)
			v.glow(rim, .24 + .19 * falling, IVORY, .84 * u, 1.19)
		else:
			v.ribbon(grip, rim, .17, BRASS, u, 0, u)
			v.glow(rim, .41 + .32 * falling, IVORY, u, 1.36)
		for i in 5:
			var d := _dir(e, i * 2.4 - u * 1.8)
			var p := heel + d * (1.48 - 1.13 * u * u) + UP * (.49 * sin(u * PI))
			v.item("leaf", p, d + UP * .31, .47, GOLD_LEAF if i % 2 else MINT, u, i + u * 4.)
			v.line(p, p + d * (.37 * u), .024, DUST, u * .73, .64)
		return
	if e.phase != "release": return
	var t: float = e.age
	var hit := _fade(clampf(t / .46, .0, 1.), .13)
	if not e.studio and e.link.has("staff_contact"):
		_staff_flash(v, e, 1.)
	elif hit > .0:
		v.glow(heel, 1.19, IVORY, hit, 1.46)
		v.ribbon(heel + UP * 1.41 - e.dir * .47, heel, .52, BRASS, hit, 0, u)
		v.burst(heel, e.dir, 1.67, BRASS, t / .46, 4, 0)
	# 与主裂缝共用 .225 秒的传播时间。壁石先拱起根节，梢端挂叶至根须绷直。
	for i in 6:
		var station := .087 + i * .174
		var k := (t - .225 * station) / 1.08
		if k <= .0 or k >= 1.: continue
		var side: Vector3 = e.side * _sign(i)
		var axis: Vector3 = e.origin + e.dir * e.len * station
		var root: Vector3 = v.ground(axis + side * (e.width * .37), .078)
		var grain := sin(i * 2. + .2)
		var height := 1.12 + .32 * grain
		var snap := .13 + .023 * (i % 3)
		var lift := _ease(k / snap)
		var flight := maxf(.0, (k - snap) / (1. - snap))
		var yield_back := _fade(k, .21)
		var drive := lift * yield_back
		var kick := sin(15. * flight) * _fade(flight * 2.1, .0)
		var heel_knot := root + (side * .16 + UP * (.47 * height)) * drive
		var elbow: Vector3 = root + (side * (.76 + .11 * kick) + UP * (.68 * height) + e.dir * .19) * drive
		var twig: Vector3 = side * (.94 + .13 * grain) + UP * height - e.dir * .28
		var tip: Vector3 = root + (twig + (side * .23 - UP * .18) * kick) * drive
		var split: Vector3 = elbow + (side * .38 + e.dir * .53 + UP * (.46 - .19 * grain)) * lift * drive
		var toe: Vector3 = tip + (side * .34 - e.dir * .38 + UP * .13) * lift * drive
		var f := _fade(k, .37)
		# 横截面连接两个实际根梢，根须在近景中有厚度和背光面。
		if not e.studio and drive > .025:
			var stem := tip - root
			var z := stem.normalized()
			var x: Vector3 = z.cross(e.dir).normalized()
			var radius := (.84 + .23 * lift) * drive
			v.prop("briar", root.lerp(tip, .5), Basis(x * radius, z.cross(x) * radius, stem), SOIL, f)
		v.ribbon(root, heel_knot, .34, SOIL, f, 4, k)
		v.ribbon(heel_knot, elbow, .24, SOIL, f, 4, k)
		v.ribbon(elbow, tip, .176, SOIL, f, 4, k)
		v.ribbon(elbow, split, .15, DUST, f, 4, k)
		v.ribbon(tip, toe, .137, DUST, f, 4, k)
		v.item("leaf", split, side + e.dir * .53 + UP * sin(13. * k), .52 * drive, MINT, f, 3. * k)
		# 脱叶初速沿主根指向，落叶跟随地形，根回弹不把离枝的叶子拉回。
		var leaf := tip
		var gust := .0
		var flutter := sin(9. * flight + i)
		if flight > .0:
			gust = _ease(flight * 1.87)
			var arc := 4. * flight * (1. - flight)
			leaf = root + twig + side * (.94 * gust + .32 * flutter * flight) + e.dir * ((.42 + .61 * grain) * flight)
			var floor_point: Vector3 = v.ground(leaf, .078)
			leaf.y = lerpf(root.y, floor_point.y, gust) + height * (1. - flight) + (1.32 + .16 * grain) * arc
		v.item("leaf", leaf, side + e.dir * flutter + UP * cos(flight * 7.), (.97 - .11 * (i % 3)) * lift, GOLD_LEAF if i % 3 else MINT, _fade(flight, .78), 6.4 * flight + i)
		if i % 2 == 0:
			var leaf2: Vector3 = leaf - side * (.54 * gust) + (UP * .38 + e.dir * .47) * (gust * (1. - flight))
			v.item("leaf", leaf2, e.dir + UP * sin(i + flight * 7.), .55 * lift, MINT, _fade(flight, .68), i - 8.1 * flight)

func _field_beads(v, e, u: float, ready: bool, f: float, gather: float) -> void:
	# 先托到掌外再回腕。莲座与珠串错层，串头靠近禅杖时绳身才一并收紧。
	var feed := gather * gather
	var bloom := smoothstep(.0, .71, u) if ready else 1. - .86 * feed
	var arc := sin(PI * gather)
	var phase := 1.53 * u if ready else 1.53 + 3.7 * _ease(u)
	var palm: Vector3 = e.left + e.dir * .55 + UP * (.12 + .16 * bloom)
	var staff: Vector3 = e.hand + e.dir * .09 - UP * .074
	var rod: Vector3 = -UP
	if e.weapon_tip != Vector3.ZERO and e.weapon_grip != Vector3.ZERO:
		rod = e.weapon_grip.direction_to(e.weapon_tip)
		staff = e.weapon_grip + rod * .23
	var center: Vector3 = palm.lerp(staff, feed) + e.dir * (.32 * arc) - UP * (.19 * arc)
	var seat := center - UP * (.073 + .041 * arc)
	var face: Vector3 = (e.dir + UP * (.19 - .11 * gather)).normalized()
	v.item("lotus", seat, face, 1.21 * bloom, Color("e59649"), f, .13 * sin(phase))
	v.glow(seat + UP * .088, .32 * bloom, GOLD_LEAF, f, .89)
	var orbit := (.71 + .40 * bloom) * (1. - feed) + .32 * feed
	var lean := .21 + .47 * feed
	var last := center
	for i in 13:
		var link := TAU * i / 12.
		# 珠圈的背面比收绳的手慢半拍，首尾使用相同的滞后量以闭合串绳。
		var a := phase + link - .21 * arc * (1. - cos(link))
		var axis := _dir(e, a)
		# 靠近衣领的半串自然下垂，绕开眉眼。
		var slack := maxf(.0, -cos(a))
		var sag := .41 * (1. - feed) * slack * slack
		var p := center + axis * orbit + UP * (.13 - .17 * feed - lean * orbit * sin(a) + .044 * cos(a * 2. + phase) - sag)
		if i > 0: v.ribbon(last, p, .089 - .038 * feed, Color("c35d21"), f, 6, u)
		if i < 12:
			# 铜珠沿绳切线穿孔，压厚圆郭，四颗较大的隔珠用亮边辨出转动。
			var slope := -lean * orbit * cos(a) - .088 * sin(a * 2. + phase)
			slope -= .82 * (1. - feed) * slack * sin(a)
			var tangent := (_dir(e, a + PI * .5) * orbit + UP * slope).normalized()
			var cross_axis := UP.cross(tangent).normalized()
			var spacer := i % 3 == 0
			var size := (.346 if spacer else .304) * (1. - .59 * feed)
			var bead := Basis(cross_axis * size, tangent * size * 6.63, cross_axis.cross(tangent) * size)
			v.prop("coin", p, bead, GOLD_LEAF if spacer else Color("9c451e"), f)
			if spacer: v.glow(p + UP * size * .34, size * .65, IVORY, f * .74, 1.06)
		last = p
	if ready: return
	# 离瓣从花托边缘依次脱开，转过半圈后向握杖手下垂。
	for i in 4:
		var t := clampf((u - .29 - .046 * i) * 1.94, .0, 1.)
		if t <= .0 or t >= 1.: continue
		var a := PI * .5 * i + 1.87 * _ease(t)
		var radial := _dir(e, a)
		var flutter := sin(i * 1.73 + 10.4 * t) * t
		var petal := seat + radial * (.36 + .47 * sin(PI * t)) + UP * (.72 * t - 1.34 * t * t + .09 * flutter)
		v.item("petal", petal, radial + UP * (.76 - t + .34 * flutter), .39 - .11 * t, EMBER, f * _fade(t), i + 5.9 * t)
	var tip := staff + rod * (.89 * gather)
	if e.weapon_tip != Vector3.ZERO and e.weapon_grip != Vector3.ZERO:
		tip = staff.lerp(e.weapon_tip, gather)
	v.ribbon(staff - rod * (.69 * gather), tip, .159, BRASS, f, 0, u)
	v.glow(tip, .29, IVORY, f * gather, 1.17)

func _beads(v, e, u: float) -> void:
	var ready: bool = e.phase == "cast"
	if not ready and e.phase != "release": return
	var f := u if ready else _fade(u, .58)
	var gather := .0 if ready else smoothstep(.13, .81, u)
	if not e.studio:
		_field_beads(v, e, u, ready, f, gather)
		return
	var bloom := smoothstep(.0, .71, u) if ready else 1. - .7 * gather
	# 近景中莲座垂在托掌下方。珠串绕过袖底，再沿禅杖下落，两处系点随双手收势。
	var scale := .43
	var palm: Vector3 = e.left + e.side * .29 + e.dir * .26 - UP * .43
	var staff: Vector3 = e.hand - UP * .46
	var arc := sin(PI * gather)
	var center := palm.lerp(staff, gather * gather)
	center.y -= .13 * arc
	var tilt := .31 + .93 * gather
	var hoop: Vector3 = e.dir * cos(tilt) + UP * sin(tilt)
	var orbit := .38 - .21 * gather
	var phase := 1.53 * u if ready else 1.53 + 3.7 * _ease(u)
	var flower := center + UP * (.029 + .041 * bloom)
	_stroke(v, e.left - UP * .13, palm - e.side * .15, flower, 4, .018, .034, BRASS, f * (1. - gather), 6, u)
	v.item("lotus", flower, e.dir, .92 * bloom * scale, GOLD_LEAF, f)
	v.glow(flower, .44 * bloom * scale, GOLD_LEAF, f, .89)
	var last: Vector3 = center
	for i in 11:
		var link := TAU * i / 10.
		var a := link + phase - .21 * arc * (1. - cos(link))
		var d: Vector3 = e.side * cos(a) + hoop * sin(a)
		var p := center + d * orbit - UP * (.32 * (1. - gather) * (.5 - .5 * cos(a)) * scale)
		if i > 0: v.ribbon(last, p, .069 * scale, BRASS, f, 6, u)
		if i < 10:
			var size := .129 - .044 * gather
			v.item("stone", p, d, size, Color("955a2b"), f, a)
			if i % 3 == 0: v.glow(p, .239 * scale, BRASS, f, 1.04)
		last = p
	if not ready:
		var tip: Vector3 = staff - UP * (.59 * gather)
		v.ribbon(staff + UP * (.14 * gather), tip, .21 * scale, BRASS, f, 0, u)
		v.glow(tip, .55 * scale, IVORY, f * gather, 1.17)

func _broken_earth(v, e, u: float) -> void:
	var p: Vector3 = e.target + UP * .093
	var heat := _fade(u, .06)
	var shove := _ease(u * 3.7)
	# 杖口压进地面，先挤出月牙状泥脊。裂口局限在受击者足下。
	var heel: Vector3 = p - e.dir * .38
	# 只有实际重击时才把沉劲从被击高度压至泥脊，习得与普通攻击不画震线。
	if u < .41:
		var high: Vector3 = e.target + UP * e.aim_height - e.dir * .26
		var down := high.lerp(heel, _ease(u / .41))
		v.ribbon(down, heel, .24, SOIL, .73 * heat, 1, u)
		v.line(down + e.side * .071, heel, .048, GOLD_LEAF, heat, 1.09)
	v.glow(heel, .44, BRASS, heat, 1.14)
	v.puff(p, .87 + 1.46 * u, DUST, .61 * _fade(u, .22), 1, u)
	for i in 2:
		var side: Vector3 = e.side * _sign(i)
		var lip: Vector3 = heel + (side * .52 + e.dir * .23) * shove
		var rip: Vector3 = lip + (side * .27 - e.dir * (.28 + .15 * i)) * shove
		v.ribbon(heel, lip, .183, Color("442d25"), _fade(u, .49), 4, u)
		v.ribbon(lip, rip, .119, Color("563a27"), _fade(u, .33), 4, u)
		v.line(heel + UP * .037, lip + UP * .026, .039, GOLD_LEAF, heat, .98)
		var settle := smoothstep(.31, .88, u)
		var wedge: Vector3 = lip + UP * (.087 * sin(PI * shove) - .042 - .031 * settle)
		v.item("chunk", wedge, side, .54 - .082 * i, SOIL, _fade(u, .58), _sign(i) * (.33 + .66 * shove - .72 * settle))
	# 三片主岩先翻起，夹在缝里的薄片随后飞得更远。触地时翻滚变缓，只留一口尘。
	for i in 6:
		var small := i % 2 == 1
		var delay := .016 * (i % 3) + (.052 if small else .0)
		var t := clampf((u - delay) / minf(1. - delay, .86 + .018 * i), .0, 1.)
		if t <= .0 or t >= 1.: continue
		var offset: float = e.seed * .47 + .18 * sin(2.3 * i)
		var axis := _dir(e, .18 + TAU * i / 6. + offset)
		var size := (.29 if small else .54) + .064 * cos(i * 3.71)
		var travel := .29 + (.33 * t + .67 * _ease(t)) * ((1.15 if small else .81) + .16 * sin(i * 2.43))
		var ground: Vector3 = v.ground(p + axis * travel, size * .19)
		var hop := _hop(t)
		var lift := ((.77 if small else .49) + .11 * (i % 3)) * hop
		var piece := ground + UP * lift
		var spin := _soil_roll(.0, _sign(i) * (4.9 + .31 * i), t)
		var ray: Vector3 = (axis + UP * (.43 * sin(spin) * hop)).normalized()
		v.item("chunk", piece, ray, size, STEEL if small else SOIL, _fade(t, .77), spin)
		if small:
			v.ribbon(piece - axis * .24 - UP * (.45 * lift), piece, .17, DUST, .67 * _fade(t, .21), 1, t)
		else:
			v.ribbon(ground - axis * .33, ground + axis * .13, .32, Color("523932"), .86 * _fade(t, .6), 4, t)
			v.ribbon(p.lerp(ground, .54), piece, .34, DUST, .63 * _fade(t, .24), 1, t)
			if t >= .72: v.puff(ground, .39 + .81 * (t - .72), DUST, .62 * _fade(t, .75), 1, t)

func _tremor(v, e, u: float) -> void:
	if e.phase != "passive": return
	if e.trigger == "learn":
		var hand: Vector3 = e.hand + UP * .18
		v.item("bell", hand, UP + e.side * (.23 * sin(13. * u)), .54, BRASS, _fade(u))
		v.glow(hand - UP * .13, .59, GOLD_LEAF, _fade(u), 1.08)
		return
	if not e.studio and e.trigger == "bash":
		_broken_earth(v, e, u)
		return
	var p: Vector3 = e.target + UP * .09
	v.glow(p, .82, BRASS, _fade(u, .04), 1.17)
	v.puff(p, .91 + 1.71 * u, DUST, .63 * _fade(u, .2), 1, u)
	for i in 5:
		var d := _dir(e, 2.4 * i)
		var q: Vector3 = v.ground(p + d * (.21 + _ease(u) * (.84 + .27 * sin(float(i)))), .09)
		var h := .46 + .13 * (i % 3)
		var piece := q + UP * (_hop(u) * h)
		v.item("chunk", piece, d, .32 + .051 * (i % 3), SOIL, _fade(u, .82), _soil_roll(float(i), 7.1, u))
		v.ribbon(p.lerp(q, .35), piece, .29, DUST, .78 * _fade(u, .19), 1, u)
		if i % 2 == 0: v.line(piece - d * .23, piece + UP * .074, .049, GOLD_LEAF, _fade(u, .18), .86)
		if u >= .72: v.puff(q, .33 + .46 * (u - .72), DUST, .53 * _fade(u, .75), 1, u)

func _temple_bell(v, e, u: float) -> void:
	# 人物志近景把钟落在持杖侧的空地，钟顶和花瓣退到胸口以下。
	# 战场上的真身、裂地圆心和回声半径都保持原位。
	var close_up: bool = e.studio
	var scale := .41 if close_up else 1.
	var offset: Vector3 = e.dir * .62 + e.side * 1.22 if close_up else e.dir * 1.39
	var strike: Vector3 = v.ground(e.origin + offset, .096)
	if e.phase == "cast":
		var spade: bool = not close_up and e.weapon_tip != Vector3.ZERO and e.link.has("staff_neck")
		if spade:
			# 只调整钟身的坠落位置，裂地、回声和花瓣仍从技能原点展开。
			strike = strike.lerp(v.ground(e.weapon_tip, .096), smoothstep(.48, .91, u))
		var pull := maxf(.0, (u - .47) / .53)
		var drop := pull * pull
		var back: Vector3 = e.hand - e.dir * .39 + UP * .93 + e.side * .34
		if close_up:
			back = strike - e.dir * .24 + e.side * .11 + UP * clampf(e.hand.y - .41, .84, 1.02)
		var bowl := back.lerp(strike + UP * (1.066 * scale), drop) + UP * (.38 * scale * sin(PI * u))
		var tilt: Vector3 = (UP + e.side * ((1. - drop) * .39) - e.dir * (.24 * sin(PI * drop))).normalized()
		var size := (1.29 + 1.14 * u) * scale
		var across: Vector3 = tilt.cross(e.dir).normalized()
		v.prop("bell", bowl, Basis(across * size, tilt.cross(across) * size, tilt * size), BRASS.lerp(GILT, drop), u * .83)
		v.glow(bowl - tilt * (.344 * size), (.66 + .43 * u) * scale, IVORY, u, 1.13)
		if close_up:
			var cap := bowl + tilt * (.427 * size)
			_stroke(v, cap, cap.lerp(e.hand, .33) - UP * .13, e.hand, 4, .071, .034, BRASS, u * .51, 0, u)
		elif spade:
			v.ribbon(e.link.staff_neck, e.weapon_tip, .114, IVORY, .89 * u, 0, u)
			v.ribbon(e.weapon_tip, bowl - tilt * (.344 * size), .11, BRASS, .57 * u, 0, u)
		else:
			if e.weapon_tip != Vector3.ZERO and e.weapon_grip != Vector3.ZERO:
				var axis: Vector3 = e.weapon_grip.direction_to(e.weapon_tip)
				v.line(e.weapon_tip - axis * .23, e.weapon_tip, .068, IVORY, u, 1.24)
				v.ribbon(e.weapon_tip, bowl + tilt * (.38 * size), .18, BRASS, u * .67, 0, u)
			else:
				v.ribbon(e.hand, strike + UP * .16, .24, BRASS, u * .67, 0, u)
		for i in 6:
			var d := _dir(e, i * PI / 3. + u)
			var p := strike + (d * (1.62 - .56 * u) + UP * (.24 + .56 * u)) * scale
			v.item("petal", p, d + UP * .56, .54 * scale, GOLD_LEAF, u, i + u * 5.)
		return
	if e.phase != "release": return
	var t: float = e.age
	var planted: bool = not close_up and e.link.has("staff_contact")
	if planted:
		strike = e.link.staff_floor + UP * .072
		_staff_flash(v, e, .72)
	# 钟舌下端在局部 Z=-.47，钟唇在 -.344。以同一横轴贯穿蓄势与回摆，
	# 避免近乎竖直时通用道具坐标系在两根参考轴之间跳变。
	var sway := sin(24. * t) * exp(-3.23 * t)
	var amplitude := absf(sway)
	var axis: Vector3 = (UP + e.side * (.312 * sway)).normalized()
	var edge: Vector3 = axis.cross(e.dir)
	var focus := strike + UP * ((1.066 + .21 * amplitude + .45 * u * u) * scale)
	var lip := focus - axis * (.836 * scale)
	var f := _fade(u, .23)
	var span := 2.43 * scale
	v.prop("bell", focus, Basis(edge * span, -e.dir * span, axis * span), GILT, .83 * f)
	v.glow(lip, (1.09 + .34 * amplitude) * scale, IVORY, f * (.72 + .28 * cos(48. * t)), 1.18)
	# 余震只随钟唇的摆动掀起金屑，落点固定，不能把它误读成第二次伤害。
	if not close_up and t < .77:
		for i in 3:
			var beat := (t - (.067 + i * PI / 24.)) / .36
			if beat < .0 or beat >= 1.: continue
			var side: Vector3 = e.dir.cross(UP) * _sign(i)
			var tap := strike + side * .79 + UP * .11
			var ray := side * (.58 - .09 * i) + UP * (1.77 - .21 * i)
			var chip := tap + ray * beat - UP * (ray.y * beat * beat)
			v.line(chip, chip - (ray - UP * (2. * ray.y * beat)) * .093, .049, GOLD_LEAF, (1. - beat) * (.94 - .22 * i), 1.32)
	var core := .24 + .09 * amplitude if planted else .49 + .17 * amplitude
	v.ribbon(strike, focus + axis * (.77 * scale), core * scale, BRASS, f * .74, 0, u)
	# 首浪紧贴主地裂前缘，二音沿错开的沟槽回收。薄尘止在外缘，花瓣随回声翻起。
	var front := clampf(t / .235, .0, 1.)
	var echo := .33 + .67 * exp(-2.3 * maxf(0., t - .235))
	var light := _fade(u, .51) * echo
	var reach: float = lerpf(minf(1.1 * scale, e.r), e.r, front)
	for i in 10:
		var angle := TAU * i / 10.
		var d := _dir(e, angle)
		var tangent := d.cross(UP)
		var delay := .042 * (i % 4)
		var backbeat := smoothstep(.235 + delay, 1.35 + delay, t)
		var sweep := lerpf(reach, 1.38 * scale, backbeat)
		var pulse := sin(angle * 2. - t * 6.)
		var lift := sin(PI * backbeat)
		var p: Vector3 = v.ground(e.origin + d * sweep, (.27 + lift * (.39 + .21 * pulse)) * (.64 if close_up else 1.))
		var width := (.194 + .055 * pulse) * (1. - .29 * backbeat)
		var prong := tangent * (sweep * sin(width))
		var dip := d * (sweep * (1. - cos(width)))
		var rise := UP * ((.094 + .13 * lift) * pulse)
		_stroke(v, p - dip - prong - rise, p + dip, p - dip + prong + rise, 4, .19 + .19 * echo, .37 + .35 * echo, BRASS if i % 2 else GOLD_LEAF, (.69 + .16 * pulse) * light, 0, u)
		if i % 2 == 0:
			var petal := p + UP * ((.13 + 1.05 * lift) * scale) + tangent * (.57 * pulse * lift)
			v.item("petal", petal, tangent + UP * cos(7. * t + i), (.86 - .34 * backbeat) * scale, GOLD_LEAF, _fade(u, .68), i + 6. * t)
			if backbeat < .12:
				v.puff(p + UP * .11, (.82 + 1.21 * echo) * scale, DUST, .41 * light * _fade(backbeat / .12, .0), 1, u)
	# 两侧钟唇交替向外弹，振幅随钟身衰减，收尾露出地面裂纹。
	if t >= 1.08: return
	for i in 2:
		var side := edge * _sign(i)
		var foot := lip + side * (.891 * scale)
		var beat := maxf(.0, -sway * _sign(i))
		var reach_lip: Vector3 = foot + (side * (.51 + .94 * beat) + UP * (.13 + .26 * beat)) * scale
		var width_lip: Vector3 = e.dir * ((.72 + .49 * beat) * scale)
		_stroke(v, foot - width_lip, reach_lip, foot + width_lip, 4, .11 * scale, .25 * scale, GOLD_LEAF, _fade(t / 1.08, .35) * (.19 + .67 * beat), 4, u)

func _iron_moon(v, e, u: float) -> void:
	if e.phase == "cast":
		var h: Vector3 = e.hand
		var z: Vector3 = (_dir(e, -2.42 + .62 * u) + UP * (.23 - .28 * u)).normalized()
		if e.weapon_tip != Vector3.ZERO and e.weapon_grip != Vector3.ZERO:
			h = e.weapon_grip
			z = h.direction_to(e.weapon_tip)
			v.line(e.weapon_tip - z * .27, e.weapon_tip, .076, IVORY, u, 1.19)
		else:
			v.item("staff", h + z * .48, z, 2.67, STEEL, .62 * u, .29)
			v.line(h + z * 1.31, h + z * 1.78, .088, IVORY, u, 1.19)
		v.ribbon(h - z * .67, h - z * .98 - UP * .44, .24, CINNABAR, u, 6, u)
		return
	if e.phase != "release": return
	var turn := _ease(u * 1.48)
	var angle := -1.8 + 6.07 * turn
	var d := _dir(e, angle)
	var tangent := _dir(e, angle + 1.57)
	var f := _fade(u, .24)
	var h: Vector3 = e.origin + UP * (1.09 + .24 * sin(PI * turn))
	var head := h + d * 2.27
	_bladed(v, "staff", head - d * 1.44, d, tangent, 2.91, STEEL, .92 * f)
	v.glow(head, .57, IVORY, f, 1.26)
	var prev: Vector3 = head
	var swept := minf(4.43, .18 + turn * 6.07)
	var strokes := clampi(ceili(swept * 5.86), 3, 26)
	for i in strokes:
		var x := (i + 1.) / strokes
		var b := _dir(e, angle - swept * x)
		var r := lerpf(2.27, e.r, _ease(x * 4.6) * smoothstep(.0, .39, turn)) * (1. - .16 * x * x)
		var q: Vector3 = h + b * r - UP * (.63 * sin(PI * x))
		v.ribbon(prev, q, .79 - .59 * x, GOLD_LEAF, (.86 - .68 * x) * f, 0, u)
		if i % 5 == 3:
			v.puff(q - UP * .28, 1.03 + x * .73, DUST, .39 * f, 1, u)
		prev = q
	for i in 7:
		var b := _dir(e, TAU * i / 7. + .77 * turn + .29 * u)
		var p: Vector3 = v.ground(e.origin + b * e.r * (.34 + .54 * turn), .13 + .83 * sin(PI * u))
		v.item("leaf", p, b + UP * sin(i + 8. * u), .69, GOLD_LEAF, _fade(u, .61), i + 7. * u)
	var knot: Vector3 = e.hand + UP * .037
	var bend: Vector3 = knot + _dir(e, angle - .43) * (1.03 - .89 * u)
	v.ribbon(knot, bend, .21, CINNABAR, _fade(u, .8), 6, u)
	v.ribbon(bend, knot - tangent * (1.36 - 1.25 * u) - UP * .31, .17, CINNABAR, _fade(u, .71), 6, u)

# 施恩。熟木棍的两端都受力，靠手位、木刺和脚下扬尘表现，不画锋刃。
func _oak(v, p: Vector3, z: Vector3, length: float, spin: float, color: Color, alpha: float) -> void:
	var x := UP.cross(z).normalized().rotated(z, spin)
	var thick := maxf(length * 1.16, 3.24)
	v.prop("club", p, Basis(x * thick, z.cross(x) * thick, z * length), color, alpha)

func _bar(v, e, u: float) -> void:
	var ready: bool = e.phase == "cast"
	if not ready and e.phase != "release": return
	var scale := .63 if e.studio else 1.
	var f := u if ready else _fade(u, .27)
	var thrust := .0 if ready else _ease(u * 6.)
	var rebound := .0 if ready else sin(21. * u) * exp(-6.1 * u)
	var turn := -.86 * (1. - u) if ready else .19 * rebound
	var z := _dir(e, PI * .5 + turn)
	var p: Vector3 = e.origin + UP * (.92 + .11 * rebound) + e.dir * (.41 + .68 * thrust * scale)
	if ready: p = e.left.lerp(e.hand, .5).lerp(p, u)
	var half: float = e.r * (.61 if e.studio else .74)
	_oak(v, p, z, 2. * half, u * .38, DUST, .95 * f)
	for i in 2:
		var tip := p + z * (_sign(i) * half)
		var ring := tip - z * (_sign(i) * .16)
		v.line(tip, ring, .089, IVORY, .93 * f, .91)
		if ready:
			v.ribbon(ring, ring - e.dir * (.32 + .37 * u), .14, MINT, u * .58, 4, u)
			continue
		var back: Vector3 = tip - e.dir * (1.16 * thrust * scale)
		var bounce: Vector3 = v.ground(tip + z * _sign(i) * (.54 * _ease(u) * scale), .26)
		var elbow: Vector3 = tip.lerp(back, .49) + (z * .53 * _sign(i) + UP * .31) * scale
		_stroke(v, back, elbow, tip, 4, .13 * scale, .49 * scale, MINT, .88 * f, 4, u)
		v.puff(bounce, (.76 + 1.21 * u) * scale, DUST, .74 * _fade(u), 1, u)
		v.ribbon(tip, bounce, .33 * scale, SOIL, .63 * _fade(u, .29), 1, u)
		if e.studio:
			var contact: Vector3 = e.origin + UP * .92 + e.dir * (.41 + .68 * scale) + e.side * (half * _sign(i))
			v.burst(contact, e.dir + e.side * (.3 * _sign(i)), .88 * scale, GOLD_LEAF, u, 3, 3)
	if not ready:
		v.ribbon(p - z * half, p + z * half, .34, DUST, .56 * f, 1, u)

func _quick_grip(v, e, u: float) -> void:
	var ready: bool = e.phase == "cast"
	if not ready and e.phase != "release": return
	var f := u if ready else _fade(u, .53)
	var shift := u * .39 if ready else .39 + .56 * _ease(u * 1.67)
	var flick := .0 if ready else sin(13. * u) * exp(-2.1 * u)
	var d: Vector3 = (e.dir + e.side * (.51 - shift) + UP * (.18 + .51 * flick)).normalized()
	var hand: Vector3 = e.left.lerp(e.hand, shift)
	if e.studio:
		# 刀刃朝上，短棒斜指另一侧的台沿。铜绳在指节以外收紧，弹影从棒梢折回。
		d = (e.dir * .41 + e.side * (.89 - .19 * shift) - UP * (.38 - .18 * flick)).normalized()
		var across := UP.cross(d).normalized()
		var crest := d.cross(across)
		var grip := hand + d * (.29 - .068 * shift)
		v.item("club", grip, d, 1.13, BRASS, f * .93, .14 * flick)
		var knot := hand
		for j in 7:
			var roll := 1.94 * j + shift * TAU
			var turn := hand + d * (.125 + .058 * j) + (across * cos(roll) + crest * sin(roll)) * (.091 - .035 * shift)
			if j > 0: v.ribbon(knot, turn, .041, MINT, .92 * f, 6, u)
			knot = turn
		v.glow(knot, .108, GOLD_LEAF, f, 1.)
		if ready: return
		var end := grip + d * .56
		for j in 2:
			var step := clampf((u - .16 * j) * 1.79, 0., 1.)
			if step <= .0 or step >= 1.: continue
			var tail := end - d * (.48 - .14 * step) + across * _sign(j) * .075 - crest * (.18 * _sign(j) * sin(step * PI))
			var arc := end + d * .12 - crest * (.26 * _sign(j))
			_stroke(v, tail, arc, end, 5, .052, .122, MINT, .92 * _fade(step), 4, step)
			v.puff(end, .28 - .11 * step, GOLD_LEAF, .71 * _fade(step), 0, step)
		return
	var p := hand + d * (.53 - shift * .39)
	_oak(v, p, d, 1.88, .14 * flick, BRASS, f * .93)
	# 绳从手外沿棒轴向前缠绕，前两圈先贴木，末梢留到握紧的瞬间才扣实。
	var normal := UP.cross(d).normalized()
	var raised := d.cross(normal)
	var last := hand
	for i in 13:
		var k := i / 12.
		var pull := smoothstep(k * .38, .48 + k * .38, shift)
		var a := 2.14 * TAU * k + shift * TAU
		var radius := .074 + (.154 + .13 * k) * (1. - pull)
		var q := hand + d * (.063 + (.91 - .31 * pull) * k) + (normal * cos(a) + raised * sin(a)) * radius
		if i > 0: v.ribbon(last, q, .159 - .042 * pull, Color("54b69e").lerp(MINT, k), .95 * f, 6, u)
		last = q
	# 两只绳耳沿棍面收紧，末梢随后弹起。余影也按同一根棍轴作平面。
	var clasp := last + d * .23 - raised * (.21 - .17 * shift)
	var stretch := smoothstep(.33, .89, shift)
	v.ribbon(last, clasp, .113, GOLD_LEAF, f, 6, u)
	for s: float in [-1., 1.]:
		var loop := clasp + normal * s * (.079 + .14 * (1. - stretch)) - raised * .089
		var tail := clasp - raised * (.19 + .11 * stretch) + d * (.17 * s * flick)
		v.ribbon(clasp, loop, .057, MINT, f, 6, u)
		v.ribbon(loop, tail, .046, GOLD_LEAF, f, 6, u)
	v.glow(last, .144, GOLD_LEAF, f, 1.03)
	if ready: return
	var tip := p + d * .92
	for i in 2:
		var t := clampf((u - .16 * i) * 1.79, 0., 1.)
		if t <= .0 or t >= 1.: continue
		var trail: Vector3 = tip - d * (.97 - .32 * t) - normal * _sign(i) * .53 - raised * (.67 * _sign(i) * sin(t * PI))
		var bend: Vector3 = tip + d * .29 - raised * (.84 * _sign(i))
		_stroke(v, trail, bend, tip, 5, .11, .31, MINT, .92 * _fade(t), 4, t)
		v.puff(tip, .88 - .39 * t, GOLD_LEAF, .71 * _fade(t), 0, t)

func _sidestep(v, e, u: float) -> void:
	if e.phase != "passive": return
	var scale := .59 if e.studio else 1.
	var side: Vector3 = e.side * (1. if e.seed > .5 else -1.)
	for i in 2:
		var t := clampf((u - .17 * i) / .83, 0., 1.)
		if t <= .0: continue
		var a: Vector3 = e.origin + e.dir * (_sign(i) * .24) + side * (.21 * _sign(i)) + UP * .09
		var b: Vector3 = a - side * (1.26 - .29 * i) * _ease(t * 1.6) * scale
		if not e.studio:
			a = v.ground(a, .069)
			b = v.ground(b, .069)
		var kick: Vector3 = b + UP * (.73 + .24 * _sign(i)) - e.dir * (.66 * scale)
		_stroke(v, a, kick, b - e.dir * (.39 * scale), 5, .15 * scale, .42 * scale, MINT, .81 * _fade(t), 4, t)
		v.ribbon(b, a, (.51 - .09 * i) * scale, SOIL, .87 * _fade(t), 1, t)
		v.puff(b, (.91 + .61 * t - .13 * i) * scale, DUST, .79 * _fade(t), 1, t)
		v.line(a - e.dir * .19, a + e.dir * .19, .063, GOLD_LEAF, .72 * _fade(t), .82)
	var p: Vector3 = e.origin - side * (1.17 * _ease(u) * scale) + UP * (.17 + .92 * sin(u * PI))
	if not e.studio:
		p = v.ground(p, .081 + .92 * _hop(u))
	var roll := _soil_roll(.0, 6., u) if not e.studio else 6. * u
	v.item("leaf", p, side * cos(9. * u) + e.dir * sin(9. * u), .69 * scale, MINT, _fade(u, .79), roll)

func _shove(v, e, u: float) -> void:
	var ready: bool = e.phase == "cast"
	if not ready and e.phase != "release": return
	var f := u if ready else _fade(u, .24)
	var t := .0 if ready else _ease(u * 1.56)
	var angle := (-2.12 + .91 * u * u) if ready else -1.21 + 4.26 * t
	var z := _dir(e, angle)
	var scale := .56 if e.studio else 1.
	var half: float = e.r * .71
	var h: Vector3 = e.origin + UP * (.56 + .34 * (1. - t))
	if e.studio:
		h += e.dir * .48 + e.side * .39 + UP * (.27 * t)
		half *= .81
	if ready: h = e.hand.lerp(h, u)
	var pole := (z - UP * (.39 * cos(angle))).normalized()
	_oak(v, h, pole, half * 2., .0, BRASS, f)
	for i in 2:
		var end := h + pole * (_sign(i) * half)
		var back: Vector3 = _dir(e, angle - .72) * _sign(i)
		v.glow(end, .43, IVORY, .89 * f, 1.04)
		v.ribbon(h + back * half, end, .37, MINT, .69 * f, 4, u)
		if ready:
			v.puff(v.ground(end, .19), .71, SOIL, .43 * u, 1, u)
			continue
		var prev: Vector3 = end
		for j in 10:
			var prior := angle - (j + 1) * .21
			var path := (_dir(e, prior) - UP * (.39 * cos(prior))).normalized()
			var q: Vector3 = h + path * (_sign(i) * half)
			v.ribbon(prev, q, .59 - .041 * j, GOLD_LEAF, f * (.82 - .059 * j), 4, u)
			prev = q
	if ready: return
	# 战场上的滑痕取真实位移。空挥只在棍程以内推开浮尘。
	var push := float(e.fx.get("push", 24.)) / 16. if e.studio else .0
	var rush := _ease(u * 2.67)
	for i in 8:
		var d := _dir(e, i * PI / 4. + .14)
		var tangent := _dir(e, i * PI / 4. + 1.71)
		var dist: float = e.r * (.49 + .51 * rush) + push * (.72 * u)
		if e.studio:
			dist = e.r * (.39 + .36 * rush) + push * (.133 * u)
		var front: Vector3 = v.ground(e.origin + d * dist, .19 + .16 * sin(PI * u))
		var rear: Vector3 = front - d * ((.91 - .46 * u) * scale)
		var splinter := front + UP * (.67 * _hop(u) * scale)
		v.ribbon(rear, front, 1.06 * scale, DUST, .67 * _fade(u, .39), 1, u)
		var arc := tangent * (.79 * scale)
		_stroke(v, front - arc - d * .11, front + d * (.32 * scale), front + arc - d * .11, 3, .22 * scale, .41 * scale, MINT, .57 * _fade(u, .16), 4, u)
		v.line(splinter, splinter + (tangent * (.32 * cos(i + u * 10.)) + UP * (.32 * sin(i + u * 10.))) * scale, .052 * scale, DUST, _fade(u, .64), .63)

# 战役。蒋门神的右拳砸下，左掌横开。史文恭的戟线高于步兵，从鞍上压落。
func _knuckles(v, e, u: float) -> void:
	var base: Vector3 = v.ground(e.origin + e.dir * 1.07, .11)
	if e.phase == "cast":
		var high: Vector3 = e.hand + UP * .14
		v.ribbon(high - e.dir * .26 + UP * .84, high, .47, SOIL, u, 1, u)
		v.ribbon(e.left - e.side * .79, e.left, .32, DUST, u, 4, u)
		for i in 4:
			var offset: Vector3 = e.side * ((i - 1.5) * .102)
			v.glow(high + offset, .16, BRASS, u, .92)
		v.puff(base, .89 + .73 * u, DUST, .44 * u, 1, u)
		return
	if e.phase != "release": return
	var f := _fade(u, .24)
	var impact := _ease(u * 4.1)
	var face: Vector3 = base + UP * (.82 - .71 * impact)
	var arm: Vector3 = face + UP * 1.57 - e.dir * .56
	if u < .23:
		var drop := smoothstep(.0, .23, u)
		face = (e.hand + UP * .14).lerp(face, drop)
		arm = (e.hand - e.dir * .26 + UP * .98).lerp(arm, drop)
	v.ribbon(arm, face, .47 + .6 * impact, BRASS, f * .78, 4, u)
	v.ribbon(face - e.side * .51 + UP * .29, face + e.side * 1.49 + UP * .51, .73, DUST, f * .68, 1, u)
	v.glow(base, 1.18, BRASS, f, 1.14)
	var back: Vector3 = e.origin - e.side * .96 + UP * 1.66
	var knuckle: Vector3 = e.origin + e.dir * 1.94 + UP * (1.17 - .53 * impact)
	_stroke(v, back, knuckle, face + e.side * .96, 8, .21, .67, BRASS, .69 * f, 4, u)
	v.puff(base + UP * .21, 1.81 + 1.23 * impact, SOIL, .74 * _fade(u, .21), 1, u)
	for i in 4:
		var p: Vector3 = base + e.side * ((i - 1.5) * .26)
		var q: Vector3 = p + e.dir * (.56 - .12 * absf(i - 1.5))
		v.ribbon(p + UP * .74, q, .19, EMBER, f * .63, 4, u)
		v.item("chunk", q, e.dir + UP * (.21 * (1. - impact)), .44, SOIL, _fade(u, .61), .28 * i)
	for i in 9:
		var d := _dir(e, (i - 4) * .63)
		var t := clampf((u + .03 - .013 * i) / .91, .0, 1.)
		if t <= .0 or t >= 1.: continue
		var dist: float = e.r * (.16 + (.64 + .13 * cos(.96 * i)) * _ease(t * 1.67))
		var q: Vector3 = v.ground(e.origin + d * dist, .21)
		var arc := q + UP * ((.67 + .48 * sin(2. * i)) * _hop(t))
		v.item("chunk", arc, d, .49 + .19 * sin(i * 4.), SOIL, _fade(t, .76), t * 8. + i)
		v.puff(q, 1.04 + 1.49 * t, DUST, .69 * _fade(t, .29), 1, t)
		v.ribbon(base.lerp(q, .14), q, 1.21, SOIL, .64 * _fade(t, .19), 1, t)
		if i % 2 == 0:
			v.item("chunk", q - d * .39 + UP * (.5 * _hop(t)), d, .19, SOIL, _fade(t, .72), 9. * t)

func _crescent(v, e, u: float) -> void:
	if e.phase == "cast":
		var d: Vector3 = (_dir(e, -1.34 + 1.05 * u) + UP * (.69 - .77 * u)).normalized()
		var tip: Vector3 = e.hand + d * 1.97
		v.line(e.hand + d * 1.46, tip, .064, SILVER, u, 1.31)
		for i in 2:
			var blade: Vector3 = tip - d * .49 + e.side * (.22 * _sign(i))
			v.glow(blade, .28, STEEL, u, 1.08)
			v.line(blade - d * .34, blade, .047, SILVER, u, 1.19)
		v.ribbon(tip - d * .79, tip - d * 1.34 - UP * .43, .17, CINNABAR, u, 6, u)
		return
	if e.phase != "release": return
	var t := _ease(u * 1.42)
	var f := _fade(u, .32)
	var a := -.29 + 3.97 * t
	var d := _dir(e, a)
	var edge := _dir(e, a + 1.57)
	var c: Vector3 = e.origin + UP * (2.24 - .79 * t)
	var shaft := (d - UP * .11).normalized()
	# 先由马上持戟的手推送，出手之后戟影独立横开。三层锋线只铺过已经扫过的角度。
	var extension := smoothstep(.0, .16, u)
	var tip: Vector3 = (e.hand + shaft * 1.97).lerp(c + shaft * 3.16, extension)
	_bladed(v, "halberd", tip - shaft * 1.86, shaft, edge, 3.72, STEEL, f * .77)
	v.glow(tip, .59, SILVER, f, 1.43)
	# 月牙刃低于戟尖，三层弧痕都往转身方向拖尾，马身中线留空。
	for j in 3:
		var r: float = e.r * (1. - .116 * j)
		var neck := tip - shaft * (j * .37) - UP * (.18 * j)
		var prev: Vector3 = neck
		var spread := minf(2.54 - .32 * j, .12 + 3.97 * t)
		var steps := clampi(ceili(spread * 7.48), 3, 19 - 3 * j)
		for i in steps:
			var x := (i + 1.) / steps
			var b := _dir(e, a - x * spread)
			var flare := _ease(x * 3.66) * extension
			var reach := lerpf(3.14 - .37 * j, r, flare)
			var q: Vector3 = c + b * reach + UP * (.81 * x - .21 * j - .34 * (1. - flare))
			if extension < 1.: q = neck.lerp(q, extension)
			v.ribbon(prev, q, (.51 - .084 * j) * (1. - .65 * x), SILVER if j == 0 else STEEL, (.86 - .59 * x) * f, 0 if j == 0 else 4, u)
			prev = q
	var tassel := tip - shaft * .86
	var bend := tassel - edge * .61 + UP * (.21 * sin(9. * u))
	v.ribbon(tassel, bend, .34, CINNABAR, _fade(u, .64), 6, u)
	for i in 3:
		var end: Vector3 = bend - edge * (.69 + .18 * i) - UP * (.26 + .21 * sin(8. * u - i)) - d * (.24 * i)
		v.ribbon(bend, end, .16, CINNABAR if i % 2 else EMBER, _fade(u, .54), 6, u)
