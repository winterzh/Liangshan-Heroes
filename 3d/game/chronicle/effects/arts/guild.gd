extends RefCounted
## 书吏、医师与匠人。所有笔画、机括和抛物线都由当前事件重建。
## 落地的痕迹取结算位置，手中器物随骨骼，场上的单位和伤害由战斗层负责。

const BOOK := {
	"xiao_rang_q": [.74, "逆锋落墨，浓笔疾掠间露出断续金色飞白，笔尾顿住回钩，墨珠沿两侧迸散"],
	"xiao_rang_w": [1.06, "笔尖在符纸上顿笔折钩，青墨化开泉眼，五股碧泉托着朱字纸符随水翻起"],
	"xiao_rang_e": [.76, "双笺合缝迸出白光，九张金笺分层旋开，纸角曳着金色余辉翻落。实际击退并减速，不施加致盲"],
	"xiao_rang_r": [1.75, "巨笔贴地分六笔写出行字，金线追逐墨锋，收钩卷起纸页"],
	"pei_xuan_q": [.93, "铁判牌竖落溅墨，判笔划过横封，朱印落定后浓墨垂流"],
	"pei_xuan_w": [.43, "三页朱字律条错开翻起，依次合入剑脊，冷锋由锷推至剑尖"],
	"pei_xuan_e": [.39, "判词化作铁令，朱字纸尾带出飞白，击中才合拢封条"],
	"pei_xuan_r": [1.46, "惊堂木击案，双旗分张，文牒向八方飞出，受判敌将身前落下一牌"],
	"jiang_jing_q": [.46, "掌上小算盘亮出三档，算珠错落撞梁，迸出紫色微光"],
	"jiang_jing_w": [.84, "放大算架压向敌阵，珠子相撞崩散，木框从接榫处分开"],
	"jiang_jing_e": [1.72, "八颗冷星合成斜转的立方囚笼，棱线锁定后逐段松解"],
	"jiang_jing_r": [1.82, "双盘相掩显出细金月牙，量天尺掠过星刻，蚀影落在受击敌将身上"],
	"an_daoquan_q": [.69, "指间银针合束贯线，针尾交错震颤，碧色脉线逐节暗去"],
	"an_daoquan_w": [1.11, "以金针挑脱锁环，莲心吐出护体金线，碎环翻落两侧"],
	"an_daoquan_e": [.81, "倾壶引出青蓝双流，药露循实际跳链润泽友军、灼伤敌军"],
	"an_daoquan_r": [1.68, "双手展针交织紫丝，毒网经纬合拢，交织处剥起甲片"],
	"huangfu_duan_q": [.79, "驯兽鞭甩出波节，铜扣带着套索向下绞紧，三片护甲先后脱落"],
	"huangfu_duan_w": [1.03, "摇铃散开两弧青铜振纹，朱缨分落双虎脚边，掌印震起薄尘"],
	"huangfu_duan_e": [.84, "青叶随吐纳贴胸起伏，叶尖凝露后回落掌心"],
	"huangfu_duan_r": [1.95, "药壶倾出一道金泉，地面分枝抽芽，杏色花瓣从枝梢飘起"],
	"jin_dajian_q": [.65, "转动钢镜接住天光，冷白光束折向落点，横向眩光碎成亮斑"],
	"jin_dajian_w": [.92, "带药筒的火箭翻身俯冲，撞地后尾烟卷曲，铜箍从焰心弹开"],
	"jin_dajian_e": [5.0, "铁轨落地，成对齿轮反转咬合，滑刃沿轨折返并擦出火星"],
	"jin_dajian_r": [1.56, "悬起弩床，齿轮上弦，弩臂与成排弩矢依次扣入手边机匣"],
	"hou_jian_q": [.83, "缝线勒紧药囊，沿实际跳链翻弹，绳结崩开后药粉裹着散线翻腾"],
	"hou_jian_w": [1.20, "彩线从双手牵出，祈福布条随梭交织，在阵中迎风飘起"],
	"hou_jian_e": [1.15, "暗紫咒线盘出双耳死结，缝针从两侧反穿，余丝向内勒紧"],
	"hou_jian_r": [8.0, "木桩红线缝成眼眶，每次射击转向实际目标，瞳孔骤缩射出赤针"],
	"tao_zongwang_q": [.95, "铁锹扬泥，稠泥拉丝坠地摊开，泥块翻滚露出湿亮边缘"],
	"tao_zongwang_w": [1.03, "铁锹下切撬地，沿真实裂沟向两侧翻起土块与成列尘脊"],
	"tao_zongwang_e": [.66, "学得时五片背甲依次翻起，闪避时甲脊急弹，回血时青线牵拢袍襟"],
	"tao_zongwang_r": [1.46, "九片背甲逐节翻起如潮头，赤色气浪沿甲脊涌至双臂"],
	"song_qing_q": [.85, "铁扇弹出三张止行符，钉入地面后符尾翻折，细索绷紧"],
	"song_qing_w": [1.03, "敕书在双轴之间横向展开，朱印压纸，崩开的甲片贴卷滑落"],
	"song_qing_e": [1.12, "扇风托起暖焰，焰尾转作青绿，细灰与火星分层升起"],
	"song_qing_r": [1.67, "两半契书合印，金扇骨架自外向内撑起，绸带连成护篷"],
	"yue_he_q": [.61, "铁哨喷出扇形火霰，近端气浪推土，远端铁珠各带灼热尾迹"],
	"yue_he_w": [.86, "酥饼引火，起跳处蹬出烟痕，弧形余迹接到落地炸开的饼屑"],
	"yue_he_e": [.47, "哨孔依次发亮，三道短促气纹带着余烬从哨口迸出"],
	"yue_he_r": [4.5, "铁哨引燃空中火信，火弹按实际持续时间轮番斜落，烟柱与炽屑交叠"],
}

const Marks = preload("res://chronicle/effects/arts/strike_marks84.gd")
const UP := Vector3.UP
const GOLD := Color("f5bc58")
const IVORY := Color("fff0c4")
const JADE := Color("67d9a1")
const CELADON := Color("c2ffe3")
const INK := Color("292538")
const CINNABAR := Color("c54028")
const AMETHYST := Color("ac72e9")
const LILAC := Color("e6c4ff")
const SILVER := Color("daedff")
const STEEL := Color("7498af")
const AZURE := Color("72c8f6")
const BRASS := Color("cb8945")
const EMBER := Color("ff702c")
const EARTH := Color("98633c")
const DUST := Color("bf9c71")
# 正面有字的牌、卷略向天仰，避免角色横向施放时只剩一道纸边。
const PAGE_X := Vector3(.921, 0., -.389)
const PAGE_Y := Vector3(-.25, .777, -.575)
const PAGE_FACE := Vector3(.302, .627, .716)

# 人物志默认斜对演武台。台上的器物仍在三维空间里，转动镜头时不跟着转。
const DAIS_X := Vector3(.882948, 0., -.469472)
const DAIS_Z := Vector3(.469472, 0., .882948)

func _dais(e, x:float, height:float, depth:float) -> Vector3:
	return e.origin + (DAIS_X * x + UP * height + DAIS_Z * depth) * (e.aim_height / .91)

# 成套的榫卯、针脚、纸卷以同一个支点换算，避免单独改尺寸后接头脱开。
# 只在人物志里用。手、地面和被召唤者有外部锚点，先换入器物本地坐标。
class DaisGroup:
	var paint
	var factor:float
	var offset:Vector3

	func _init(v, pivot:Vector3, anchor:Vector3, scale_ratio:float) -> void:
		paint = v
		factor = scale_ratio
		offset = anchor - pivot * factor

	func local(p:Vector3) -> Vector3:
		return (p - offset) / factor

	func at(p:Vector3) -> Vector3:
		return offset + p * factor

	func ground(p:Vector3, lift:float = .0) -> Vector3:
		return paint.ground(p, lift)

	func axis(angle:float) -> Vector3:
		return paint.axis(angle)

	func burst(p:Vector3, d:Vector3, radius:float, c:Color, u:float, count:int, mode:int) -> void:
		paint.burst(at(p), d, radius * factor, c, u, count, mode)

	func item(key:String, p:Vector3, d:Vector3, size:float, c:Color, a:float, roll:float = .0) -> void:
		paint.item(key, at(p), d, size * factor, c, a, roll)

	func prop(key:String, p:Vector3, axes:Basis, c:Color, a:float) -> void:
		paint.prop(key, at(p), axes.scaled(Vector3.ONE * factor), c, a)

	func line(p:Vector3, q:Vector3, width:float, c:Color, a:float, heat:float = 1.) -> void:
		paint.line(at(p), at(q), width * factor, c, a, heat)

	func glow(p:Vector3, size:float, c:Color, a:float, heat:float = 1.) -> void:
		paint.glow(at(p), size * factor, c, a, heat)

	func ribbon(p:Vector3, q:Vector3, width:float, c:Color, a:float, mode:int, phase:float) -> void:
		paint.ribbon(at(p), at(q), width * factor, c, a, mode, phase)

	func puff(p:Vector3, size:float, c:Color, a:float, mode:int, phase:float) -> void:
		paint.puff(at(p), size * factor, c, a, mode, phase)

func _group(v, e, pivot:Vector3, at:Vector3, meters:float) -> DaisGroup:
	return DaisGroup.new(v, pivot, at, meters * e.aim_height / .91)

func draw(v, e, u:float) -> void:
	match e.id:
		"xiao_rang_q": _long_stroke(v, e, u)
		"xiao_rang_w": _well(v, e, u)
		"xiao_rang_e": _sun_page(v, e, u)
		"xiao_rang_r": _running_script(v, e, u)
		"pei_xuan_q": _gag(v, e, u)
		"pei_xuan_w": _statutes(v, e, u)
		"pei_xuan_e": _sentence(v, e, u)
		"pei_xuan_r": _court(v, e, u)
		"jiang_jing_q": _beads(v, e, u)
		"jiang_jing_w": _reckoning(v, e, u)
		"jiang_jing_e": _prison(v, e, u)
		"jiang_jing_r": _eclipse(v, e, u)
		"an_daoquan_q": _meridian(v, e, u)
		"an_daoquan_w": _preserve(v, e, u)
		"an_daoquan_e": _two_currents(v, e, u)
		"an_daoquan_r": _weave(v, e, u)
		"huangfu_duan_q": _lash(v, e, u)
		"huangfu_duan_w": _tiger_call(v, e, u)
		"huangfu_duan_e": _breath(v, e, u)
		"huangfu_duan_r": _orchard(v, e, u)
		"jin_dajian_q": _mirror(v, e, u)
		"jin_dajian_w": _rocket(v, e, u)
		"jin_dajian_e": _gears(v, e, u)
		"jin_dajian_r": _rearm(v, e, u)
		"hou_jian_q": _sachet(v, e, u)
		"hou_jian_w": _prayer(v, e, u)
		"hou_jian_e": _knot(v, e, u)
		"hou_jian_r": _watcher(v, e, u)
		"tao_zongwang_q": _mud(v, e, u)
		"tao_zongwang_w": _trench(v, e, u)
		"tao_zongwang_e": _scutes(v, e, u)
		"tao_zongwang_r": _surge(v, e, u)
		"song_qing_q": _pin(v, e, u)
		"song_qing_w": _decree(v, e, u)
		"song_qing_e": _purify(v, e, u)
		"song_qing_r": _promise(v, e, u)
		"yue_he_q": _grapeshot(v, e, u)
		"yue_he_w": _shortbread(v, e, u)
		"yue_he_e": _trill(v, e, u)
		"yue_he_r": _barrage(v, e, u)
	Marks.draw(v, e)

func _fade(u:float, start:float = .56) -> float:
	return 1.0 - smoothstep(start, 1.0, u)

func _out(t:float) -> float:
	var inv := 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - inv * inv

func _turn(e, angle:float) -> Vector3:
	return e.dir * cos(angle) + e.side * sin(angle)

# bend 是中点偏移量，供水柱、针线与弹跳余迹使用，首尾保持原始命中位置。
func _strand(v, start:Vector3, end:Vector3, bend:Vector3, width:float, tint:Color, a:float, mode:int, phase:float, count:int = 4) -> void:
	if a < .005:
		return
	var prev := start
	for i in count:
		var t := (i + 1.) / count
		var p := start.lerp(end, t) + bend * (4. * t * (1. - t))
		v.ribbon(prev, p, width * (1. - .28 * t), tint, a, mode, phase)
		prev = p

# 物件的 Z 轴沿长度，Y 轴取朝面的投影。直立的道具也能保持有向的正面。
func _piece(v, key:String, p:Vector3, z_dir:Vector3, face:Vector3, dims:Vector3, tint:Color, a:float) -> void:
	if a < .004 or z_dir.is_zero_approx():
		return
	var z := z_dir.normalized()
	var x := face.cross(z)
	if x.is_zero_approx():
		x = Vector3.RIGHT.cross(z) if absf(z.x) < .9 else Vector3.BACK.cross(z)
	x = x.normalized()
	v.prop(key, p, Basis(x * dims.x, z.cross(x) * dims.y, z * dims.z), tint, a)

# 木杆两端的金属箍跟随伸缩，直径与杆长分别指定。
func _rod(v, a:Vector3, b:Vector3, width:float, tint:Color, opacity:float) -> void:
	_piece(v, "club", (a + b) * .5, b - a, UP, Vector3(width * 30., width * 30., a.distance_to(b)), tint, opacity)

# 萧让 · 墨与飞白
func _brush(v, tip:Vector3, rake:Vector3, size:float, a:float) -> void:
	var shaft := rake.normalized() * size
	var ferrule := tip + shaft * .29
	_rod(v, ferrule, tip + shaft, .082 * size, BRASS, a)
	_piece(v, "coin", ferrule, PAGE_X, shaft, Vector3(.14, .54, .14) * size, GOLD, a)
	v.ribbon(ferrule, tip, .26 * size, INK, a, 4, .26)
	for s:float in [-1., 1.]:
		v.line(tip, ferrule + PAGE_X * s * .04 * size, .047 * size, BRASS, a * .81, .46)
	v.glow(tip, .23 * size, IVORY, a, 1.17)

# 沿程、侧偏、按笔粗细、距地高度。先逆入，笔腹铺开，再提锋疾行，临尾复按。
const INK_PATH := [
	Vector4(.045, -.51, .92, .39), Vector4(.102, -.29, 2.18, .23),
	Vector4(.205, .43, 2.43, .24), Vector4(.339, .61, 1.33, .35),
	Vector4(.498, .086, .79, .43), Vector4(.646, -.47, 1.16, .39),
	Vector4(.768, -.53, 1.87, .23), Vector4(.883, -.18, 1.12, .29),
	Vector4(.965, .14, 1.64, .19), Vector4(1., .0, .94, .21),
]

func _long_stroke(v, e, u:float) -> void:
	var unit := .265 if e.studio else 1.
	if e.phase == "cast":
		var rake:Vector3 = UP * (.42 + u) - e.dir * .66 - e.side * (.9 - u)
		var nib:Vector3 = e.hand - rake.normalized() * .58
		_brush(v, nib, rake, 1.24, _out(u * 4.))
		var wick:Vector3 = nib - e.side * (.24 + .47 * u) + UP * .31
		_strand(v, wick, nib, -UP * (.18 + .065 * u), .29, INK, u, 4, u, 3)
		v.puff(nib, .19 + .26 * u, INK, u, 4, u)
	elif e.phase == "release":
		var a := _fade(u, .24)
		var stroke := .45 + .55 * _out(u * 6.6)
		var swing := smoothstep(.0, .285, u)
		var rake:Vector3 = UP * (1.42 - .79 * swing) - e.dir * (.66 + .54 * swing) + e.side * (.1 + .84 * swing)
		var nib:Vector3 = e.hand - rake.normalized() * .58
		_brush(v, nib, rake, 1.24, _fade(u * 1.88, .41))
		# 一次按笔拆成笔腹、岔开的笔毫和丝间的飞白。笔腹只在用力处相接，
		# 提锋后从上一段末梢略往回搭，给干笔留出参差的尖端。
		const PRESS := [
			Vector2(.91, .71), Vector2(1.01, .97), Vector2(.74, .88),
			Vector2(.69, .73), Vector2(.44, .51), Vector2(.67, .66),
			Vector2(.86, .94), Vector2(.57, .71), Vector2(.87, .97), Vector2(.65, .89),
		]
		# 毛束的入笔侧偏、出笔侧偏、粗细和离纸位置。干湿两缕错开，
		# 不把整条笔画围出一圈描边。纸面上的金屑只现于笔锋短暂翻起时。
		const SPLIT := {
			2:Vector4(-.09, -.81, .79, .96), 4:Vector4(.27, .46, .33, .82),
			6:Vector4(.07, .69, .51, .95), 8:Vector4(-.28, -.41, .47, .74),
		}
		const FLECK := {
			1:Vector4(.21, .77, -.21, .48), 2:Vector4(.25, .54, .18, .29),
			3:Vector4(.52, .72, -.10, .24), 5:Vector4(.32, .68, .08, .28),
			6:Vector4(.08, .32, .16, .36), 8:Vector4(.40, .87, -.17, .37),
		}
		var dense := Color("101629")
		var pale := Color("98ddd6") if e.studio else Color("77949b")
		var wet := Color("224653") if e.studio else INK
		var rise := .32 if e.studio else .0
		var bleed := smoothstep(.06, .57, u)
		# 密集交战时只保留分锋和四处金痕，细毫、湿痕随场上笔触密度淡出。
		var detail:float = 1. if e.studio else 1. - smoothstep(.12, .42, v.mix)
		var prior := Vector4(.0, .0, .51, .53)
		var last:Vector3 = e.origin + UP * ((prior.w + rise) * unit)
		var before := last
		var spread:float = minf(unit, e.width * .37)
		for i in INK_PATH.size():
			var key:Vector4 = INK_PATH[i]
			var reach := clampf((stroke - prior.x) / (key.x - prior.x), .0, 1.)
			var part := prior.lerp(key, reach)
			var p:Vector3 = v.ground(e.origin.lerp(e.end, part.x) + e.side * (part.y * spread), (part.w + rise) * unit)
			var weight:Vector2 = PRESS[i]
			var start := last.lerp(before, .21 * smoothstep(.0, .29, reach) if SPLIT.has(i - 1) else .0)
			var dye := wet.lerp(dense, smoothstep(.57, .95, weight.y))
			v.ribbon(start, p, part.z * weight.x * unit, dye, a * weight.y, 4, u * .61)
			# 保持已写下的分叉和金屑在原处，笔尖未到的一截不提前出现。
			if SPLIT.has(i):
				var fork:Vector4 = SPLIT[i]
				var run := minf(reach, fork.w)
				var open := run / fork.w
				var drop := last.lerp(p, run / maxf(.0001, reach))
				var rift:Vector3 = e.side * spread + UP * (unit * (.41 if e.studio else .16))
				var brush_root := last + rift * fork.x
				var end := drop + rift * lerpf(fork.x, fork.y, open)
				v.ribbon(brush_root, end, fork.z * unit, wet, .83 * a, 4, .26 + .39 * u)
				if detail > .0:
					var dry_start := last - rift * (.42 * fork.x) + UP * (.08 * unit)
					var dry_end := drop - rift * lerpf(.42 * fork.x, .72 * fork.y, open) + UP * ((.08 + .11 * open) * unit)
					v.ribbon(dry_start, dry_end, (.116 + .29 * fork.z) * unit, pale, .81 * a * detail, 4, .68 + .21 * u)
			if FLECK.has(i):
				var dot:Vector4 = FLECK[i]
				var shine := detail if i == 2 or i == 3 else 1.
				if reach > dot.x and shine > .0:
					var end_t := minf(dot.y, reach)
					var feather:Vector3 = e.side * (dot.z * spread) + UP * (.12 * unit)
					var f1 := last.lerp(p, dot.x / reach) + feather * .56
					var f2 := last.lerp(p, end_t / reach) + feather * lerpf(.56, 1. + .72 * dot.y, (end_t - dot.x) / (dot.y - dot.x))
					v.ribbon(f1, f2, dot.w * unit, GOLD, a * .77 * shine, 0, u)
			if i == 1 or i == 3 or i == 6:
				var s := -1. if i == 3 else 1.
				var flight := clampf((u - .12 * part.x) * (1.57 + .22 * s), .0, 1.)
				var root := last.lerp(p, .62)
				if detail > .0:
					var stain:Vector3 = root + e.side * (s * .19 * part.z * spread)
					v.puff(stain, (.53 + .34 * bleed) * part.z * unit, wet, (.79 - .33 * bleed) * a * detail, 4, .16 + .53 * bleed)
				var edge:Vector3 = (e.side * (s * (1.12 + .33 * part.z)) + e.dir * (.34 * i)) * spread
				var splash := root + edge * flight + UP * (4. * flight * (1. - flight) * (.66 + .073 * i) * unit)
				v.puff(splash, (.37 + .219 * part.z) * unit, dense, a, 4, u)
			prior = key
			before = last
			last = p
			if stroke <= key.x:
				break
		var hook := smoothstep(.151, .347, u)
		var turn:Vector3 = last + e.side * (1.28 * hook * spread) + (UP * .76 - e.dir * 1.64) * (hook * hook * unit)
		# 顿住后先横压，再反挑，越往锋尖余墨越少。
		var knee:Vector3 = last + e.side * (.89 * hook * spread) + UP * (.09 * hook * unit)
		var lift:Vector3 = knee.lerp(turn, .46) + (e.side * .31 - UP * .11) * (hook * unit)
		v.puff(last, (1.06 + .42 * bleed) * unit, wet, a, 4, u)
		v.ribbon(last, knee, 1.02 * unit, dense, a * hook, 4, u)
		v.ribbon(knee, lift, .54 * unit, wet, a * hook, 4, u)
		v.ribbon(lift, turn, .091 * unit, wet, a * hook, 4, u)
		if detail > .0:
			v.ribbon(knee, turn.lerp(lift, .32) + UP * (.14 * hook * unit), .19 * unit, IVORY, a * hook * .65 * detail, 0, u)
		v.glow(turn, (.87 - .38 * hook) * unit, IVORY, a * (1. - u))

func _well(v, e, u:float) -> void:
	if e.phase == "cast":
		# 纸随笔锋略让。笔杆从真实握点穿过，笔尖始终在刚写完的那一点上。
		var size := .565 if e.studio else 1.24
		var goal:Vector3 = e.hand.lerp(e.left, .39) + e.dir * .38 - UP * .51
		if e.studio:
			goal = e.hand - DAIS_X * .218 - UP * .484 + DAIS_Z * .126
		var first := (PAGE_Y * .306 - PAGE_X * .086) * size
		var shoulder := (PAGE_Y * .156 + PAGE_X * .058) * size
		var base := (PAGE_X * .042 - PAGE_Y * .267) * size
		var hook := (-PAGE_X * .121 - PAGE_Y * .143) * size
		var step1 := first.lerp(shoulder, smoothstep(.01, .229, u))
		var step2 := step1.lerp(base, smoothstep(.255, .681, u))
		var offset := step2.lerp(hook, smoothstep(.74, .96, u))
		var rake:Vector3 = (e.hand - goal - offset).normalized()
		if rake.is_zero_approx():
			rake = UP
		var tip:Vector3 = e.hand - rake * (.467 if e.studio else .731)
		var paper := tip - offset
		var a := _out(u * 5.)
		_piece(v, "paper", paper - PAGE_FACE * (.029 * size), PAGE_Y, PAGE_FACE, Vector3(1.31, .86, 1.) * size, JADE, a)
		v.ribbon(paper + first, paper + step1, .144 * size, INK, a, 4, u)
		v.ribbon(paper + step1, paper + step2, .203 * size, INK, a, 4, u)
		v.ribbon(paper + step2, tip, .131 * size, INK, a, 4, u)
		_brush(v, tip, rake, .787 if e.studio else 1.23, a)
		v.puff(tip, (.12 + .384 * smoothstep(.65, 1., u)) * size, JADE, a, 2, u)
	elif e.phase == "release":
		var a := _fade(u, .48)
		var head:Vector3 = e.origin + e.dir * .72 + UP * (.26 + .93 * sin(PI * _out(u * 1.34)))
		if e.studio:
			v = _group(v, e, e.origin, _dais(e, .0, .025, -.17), .43)
			head = e.origin - DAIS_Z * .37 + UP * (.32 + .59 * sin(PI * _out(u * 1.34)))
		v.ribbon(e.origin, head, .63, JADE, a, 2, u)
		v.puff(head, 1.07, CELADON, .59 * a, 2, u)
		for i in 5:
			var f := clampf((u + .09 - i * .018) * 1.17, 0., 1.)
			var direction := _turn(e, i * TAU / 5.)
			var rim:Vector3 = v.ground(e.origin + direction * (e.r * _out(f * 1.42)), .08)
			var bend := UP * ((1.68 + .61 * sin(i * 3.7)) * sin(PI * f)) + UP.cross(direction) * (.86 - .4 * f)
			if e.studio:
				var side := -1. if i % 2 == 0 else 1.
				var row := float(i >> 1)
				direction = DAIS_X * side
				rim = e.origin + UP * .14 + DAIS_Z * (.84 - row * .96)
				rim += direction * ((1.44 + row * .39) * _out(f * 1.42))
				bend = UP * ((.94 + .46 * row) * sin(PI * f)) + direction * (.43 + .167 * row)
			# 符纸顺泉势从上涌处漂向外沿。水流先宽后窄，越过纸边再散成水滴。
			var ride:float = .51 if e.studio else .321 + .543 * smoothstep(.0, .95, f)
			var crest := head.lerp(rim, ride) + bend * (4. * ride * (1. - ride))
			var turn := UP.cross(direction) * (.163 if e.studio else .604 * sin(PI * f))
			var knee := head.lerp(crest, .51) + bend * (ride * ride) + turn
			var fall := crest.lerp(rim, .58) + bend * ((1. - ride) * (1. - ride)) - turn * .63
			var water := JADE if i % 2 else Color("52b4c7")
			v.ribbon(head, knee, .69, water, a * .81, 2, f)
			v.ribbon(knee, crest, .524, water, a * .81, 2, f)
			v.ribbon(crest, fall, .367, water, a * .81, 2, f)
			v.ribbon(fall, rim, .203, water, a * .81, 2, f)
			var flutter := sin(f * 7.56 + i * 2.31)
			var spine := (PAGE_Y + PAGE_X * (.57 * flutter) + direction * .36).normalized()
			var face := PAGE_FACE.rotated(spine, .617 * cos(i * 2.16 + f * 5.12))
			var size := 1.42 + .123 * sin(i * 3.61)
			if e.studio:
				size = .839
				spine = (direction + UP * (.14 + .46 * flutter)).normalized()
				face = DAIS_Z + UP * (.83 - .44 * flutter)
			var page := crest + UP * (.186 * size)
			_piece(v, "paper", page, spine, face, Vector3(1.19, 1., 1.) * size, JADE, a)
			var bead := page - spine * (.414 * size) - UP * (.265 * size * (.5 + .5 * flutter))
			v.puff(bead, .264 * size, CELADON, a, 2, f)
			v.puff(rim, 1.01 if e.studio else 1.51, JADE, a, 2, f)
			v.glow(bead, .192 * size, CELADON, a)

func _sun_page(v, e, u:float) -> void:
	var face:Vector3 = (PAGE_FACE * .74 - e.dir * .26).normalized()
	if e.studio:
		# 双笺在执卷手下方聚光，九张飞纸绕同一支点展开。
		v = _group(v, e, e.target, _dais(e, -.771, .067, .075), .387)
		face = DAIS_Z
	if e.phase == "cast":
		var center:Vector3 = e.target + UP * (1.35 + .62 * (1. - u))
		for s:float in [-1., 1.]:
			var p:Vector3 = center + e.side * (s * (.12 + 1.1 * (1. - u)))
			_piece(v, "paper", p, UP + e.side * (.44 * s * (1. - u)), face, Vector3.ONE * 1.52, GOLD, _out(u * 4.))
			var palm:Vector3 = e.hand if s > 0. else e.left
			if e.studio:
				_strand(v, v.local(palm), p, -DAIS_Z * 1.84 - UP * .53, .034, GOLD, u * .59, 0, u, 6)
			else:
				var fold:Vector3 = e.side * (.77 * s) - UP * (.42 + .19 * u)
				_strand(v, palm, p, fold, .099, GOLD, u * .59, 4, u, 3)
		v.glow(center, .38 + u * u * 1.54, IVORY, u, 1.3)
	elif e.phase == "release":
		var c:Vector3 = e.target + UP * 1.35
		var snap := _out(u * 3.2)
		var a := _fade(u, .22)
		v.glow(c, 1.76, IVORY, _fade(u * 1.94, .17), 1.55)
		v.puff(c, 2.53, GOLD, _fade(u * 1.85, .07), 0, u)
		# 合拢的两页从缝隙处翻开，纸面各自转向，落点在白光中露出。
		for s:float in [-1., 1.]:
			var hinge:Vector3 = (e.side * .12).lerp(PAGE_X * (.71 if e.studio else 1.36), snap)
			var wing := c + hinge * s + UP * (.29 * sin(PI * snap) - .284 * snap)
			var edge := (UP + PAGE_X * (.967 * snap * s)).normalized()
			var turn := face.rotated(edge, s * snap * 1.19)
			var size := 1.52 - .453 * snap
			var flash := _fade(u * 1.86, .28)
			_piece(v, "paper", wing, edge, turn, Vector3.ONE * size, GOLD, flash)
			v.glow(wing + edge * (.36 * size), .49, IVORY, flash, 1.31)
		for i in 9:
			var tier := float(i % 3)
			var curl := .56 * _out(u * 2.18) + u * (.43 + .054 * tier)
			var d := _turn(e, i * TAU / 9. + e.seed * .6 + curl)
			var flap := sin(PI * u) * (.92 + .47 * tier + .31 * sin(i * 3.4))
			var sheet:Vector3
			var size := 1.26 + .149 * tier
			var lift := sin(PI * u * 2.4 + 2.33 * i)
			var spine := (PAGE_X * cos(i * 2.14 + u * 2.8) + PAGE_Y * sin(i * 2.14 + u * 2.8)).normalized()
			var normal := PAGE_FACE.rotated(spine, .93 * lift)
			var tail := (.97 + .37 * tier) * snap
			if e.studio:
				# 同层飞纸错开前后、上下两圈，避免正视时相互盖住。
				var angle := TAU * i / 9. + .47 * u
				d = DAIS_X * cos(angle) + DAIS_Z * sin(angle)
				sheet = e.target + d * ((1.16 + .098 * (i % 2)) * (.24 + .76 * snap))
				sheet += UP * (.39 + sin(PI * u) * (1.45 + .5 * sin(i * 3.4)) * (.79 + .34 * (i % 2)))
				size = .862
				tail *= .46
			else:
				sheet = v.ground(e.target + d * e.r * (.21 + .79 * snap), .24 + 1.11 * (1. - snap) + flap)
			# 余辉只拖在一角。由远及近先细后亮，沿切向绕回纸边，避免九道直射光。
			var corner := sheet - spine * (.411 * size) + normal.cross(spine) * (.164 * size)
			var tangent := UP.cross(d)
			var start := corner + (tangent * .86 - d * .89 - UP * .143) * tail
			var middle := corner + (tangent * .59 - d * .181 + UP * (.285 * lift)) * tail
			v.ribbon(start, middle, .113, GOLD, a * .74, 0, u)
			v.ribbon(middle, corner, .332, GOLD, a * .74, 0, u)
			_piece(v, "paper", sheet, spine, normal, Vector3(1.16, .94, 1.) * size, GOLD, _fade(u))

# “行”六笔，最后一笔在竖钩处转锋。朝向以战场坐标固定，避免随施法者掉头。
const RUNNING_STROKES := [
	Vector4(-.23, -.71, -.62, -.39), Vector4(-.18, -.37, -.75, .18),
	Vector4(-.44, -.09, -.46, .71), Vector4(.025, -.57, .61, -.62),
	Vector4(-.11, -.14, .78, -.21), Vector4(.43, -.18, .43, .63),
	Vector4(.43, .63, .21, .5),
]

func _running_script(v, e, u:float) -> void:
	if e.phase == "cast":
		var p:Vector3 = e.hand + UP * (.22 + u) - e.side * .29
		_brush(v, p, UP - e.dir * .49, 1.18 + u * 1.23, _out(u * 5.))
		for i in 5:
			var paper:Vector3 = e.pos + _turn(e, 1.25 * i + u * 2.5) * (1.92 - u) + UP * (1. + u * 1.19)
			v.item("paper", paper, p - paper, .73, GOLD, _out(u * 4.), i - u * 3.)
			v.ribbon(paper, p, .16, INK, u * .78, 4, u)
	elif e.phase == "release":
		var a := _fade(u, .7)
		var path := .25 + 7. * _out(u * 1.22)
		var x := PAGE_X
		var y := Vector3(.389, 0., .921)
		var size:float = e.r * .61
		var tip:Vector3 = e.origin
		for i in 7:
			var f := clampf(path - i, 0., 1.)
			if f <= 0.:
				break
			var k:Vector4 = RUNNING_STROKES[i]
			var start:Vector3 = v.ground(e.origin + (x * k.x + y * k.y) * size, .16)
			var finish:Vector3 = v.ground(e.origin + (x * k.z + y * k.w) * size, .16)
			var belly := UP.cross(finish - start) * (.09 if i < 2 else -.033)
			tip = start.lerp(finish, f) + belly * (4. * f * (1. - f))
			var w := .81 if i != 6 else .52
			_strand(v, start, tip, belly * f * f, w * 2.01, INK, a, 4, f, 3)
			_strand(v, start + UP * .07, tip + UP * .07, belly * f * f, w * .65, GOLD, a, 6, f, 3)
			v.line(start.lerp(tip, .81) + UP * .09, tip + UP * .09, .067, IVORY, a, 1.05)
			v.puff(start, 1.28, INK, a * .88, 1, u)
		_brush(v, tip + UP * (2.4 * smoothstep(.74, .98, u)), UP + x * .38 - y * .21, 3.61, a)
		for i in 6:
			var t := clampf((u - .61 - i * .016) * 3.4, 0., 1.)
			if t > 0.:
				var d := _turn(e, TAU * i / 6. + t * .81)
				var p := tip + d * (3.3 * t) + UP * (1.85 * sin(PI * t) + .52 * t)
				v.item("paper", p, d + UP * (.44 - t), .86, GOLD, a, t * 5. + i)
				v.ribbon(tip.lerp(p, .68), p, .17, IVORY, a * .7, 6, t)

# 裴宣 · 判牌与封缄
func _iron_verdict(v, e, u:float) -> void:
	var iron := Color("292836")
	var ink := Color("191626")
	var dims := Vector3(3.08, 1.54, 2.41)
	if e.phase == "cast":
		var held:Vector3 = e.target + UP * (4.36 - 1.91 * u * u)
		_piece(v, "tablet", held, PAGE_Y, PAGE_FACE, dims, iron, _out(u * 4.))
		v.ribbon(held + PAGE_Y * .87, held + PAGE_Y * 1.82, .31, ink, u, 4, u)
		v.item("seal", e.hand + UP * (.12 + .23 * u), e.dir, .61, BRASS, _out(u * 6.))
		v.puff(e.target + UP * .09, e.r * (2. - u), ink, u * .67, 4, u)
		return
	if e.phase != "release":
		return
	var a := _fade(u, .59)
	var t := _out(u * 6.)
	var p:Vector3 = e.target + UP * (2.45 - .38 * t + .11 * sin(PI * 3. * t))
	_piece(v, "tablet", p, PAGE_Y, PAGE_FACE, dims, iron, a)
	# 封条横向展在“令”字下方。判笔从右往左抹过，末尾那一寸留给朱印。
	var bar := p + PAGE_FACE * .208 - PAGE_Y * .71
	var write := smoothstep(.025, .46, u)
	var close := smoothstep(.28, .505, u)
	var page_size := Vector3(1.08, .85, .21 + 1.82 * t)
	_piece(v, "paper", bar, PAGE_X, PAGE_FACE, page_size, IVORY, a * t)
	var start := bar + PAGE_X * .81 + PAGE_FACE * .079
	var nib := start - PAGE_X * (1.42 * write) + PAGE_Y * (.081 * sin(write * PI * 3.))
	v.ribbon(start, nib, .21, ink, a * t, 4, u)
	var lift := smoothstep(.376, .61, u)
	var rake := (PAGE_X * (1.16 - .38 * write) - PAGE_Y * (.69 + .41 * write) + PAGE_FACE * .24).normalized()
	_brush(v, nib + (PAGE_Y * .38 - PAGE_X * .42) * lift, rake, 1.29, a * (1. - lift))
	var stamp := bar - PAGE_X * .686 + PAGE_FACE * (.15 + .39 * (1. - close)) + PAGE_Y * (.73 * (1. - close))
	_piece(v, "seal", stamp, PAGE_Y, -PAGE_FACE, Vector3(.493, .387, .493), CINNABAR, a * smoothstep(.245, .41, u))
	v.glow(stamp + PAGE_FACE * .08, .55, CINNABAR, a * sin(PI * close), 1.18)
	# 两边墨滴以不同速度沿牌脚坠落，先撞地的一滴洇成较长的一笔。
	v.puff(e.target + UP * .116, e.r * (1. + .68 * t), ink, .65 * a, 4, u)
	for s:float in [-1., 1.]:
		var fall := clampf((u - .086 + .067 * s) * 2.62, .0, 1.)
		var lip := bar + PAGE_X * (s * .692)
		var hit:Vector3 = v.ground(lip + PAGE_X * (s * .111), .091)
		var drip := lip.lerp(hit, fall * fall)
		v.ribbon(lip.lerp(drip, smoothstep(.45, .81, u)), drip, .177, ink, a, 4, u)
		v.puff(drip, .286, ink, a * t, 4, u)
		var spread := _out((fall - .78) * 4.55)
		var dry:Vector3 = hit + PAGE_X * (s * spread * (.72 + .243 * s)) - e.dir * (.42 * spread)
		v.ribbon(hit, dry, .497, ink, a * spread, 4, u)
		v.puff(dry, .72, iron, a * .65 * spread, 4, u)

func _gag(v, e, u:float) -> void:
	if not e.studio:
		_iron_verdict(v, e, u)
		return
	if e.phase == "cast":
		var p:Vector3 = e.target + UP * (4.18 - 1.97 * u * u)
		_piece(v, "tablet", p, PAGE_Y, PAGE_FACE, Vector3(2.62, 1.44, 2.23), AMETHYST, _out(u * 4.))
		v.line(p + UP * .9, p + UP * 1.8, .11, LILAC, u)
		v.item("seal", e.hand + UP * (.12 + .23 * u), e.dir, .61, BRASS, _out(u * 6.))
		v.puff(e.target + UP * .09, e.r * (2. - u), INK, u * .67, 4, u)
	elif e.phase == "release":
		var t := _out(u * 6.)
		var a := _fade(u)
		var p:Vector3 = e.target + UP * (2.21 - .46 * t + .12 * sin(PI * 3. * t))
		_piece(v, "tablet", p, PAGE_Y, PAGE_FACE, Vector3(2.62, 1.44, 2.23), AMETHYST, a)
		v.puff(e.target + UP * .19, e.r * (1.02 + .91 * t), INK, .78 * a, 1, u)
		var crossbar := p + PAGE_FACE * .17 - PAGE_Y * .34
		for s:float in [-1., 1.]:
			var offset := PAGE_X * (s * (1. - t) * 1.28)
			_piece(v, "paper", crossbar + offset + PAGE_FACE * (.028 * s), PAGE_X + PAGE_Y * (.49 * s), PAGE_FACE, Vector3(.94, .92, 1.89), AMETHYST, a)
			var wick := crossbar + PAGE_X * s * .55
			var drop := wick - UP * (.28 + _out(u) * (1.14 + .28 * s))
			v.ribbon(wick, drop, .32, AMETHYST, a, 4, u)
			v.glow(drop, .22, LILAC, a)
			v.puff(drop + PAGE_X * s * .27, .86, AMETHYST, .61 * a, 1, u)
		v.glow(crossbar + PAGE_FACE * .13, .81, LILAC, _fade(u * 2.5, .14))

func _fold_statutes(v, e, u:float) -> void:
	var a := _fade(u, .64)
	var open := smoothstep(.0, .173, u)
	var extend := _out(u * 3.28)
	var blade:Vector3 = (e.dir + UP * (.23 - .124 * extend)).normalized()
	var across:Vector3 = e.side if e.side.dot(PAGE_FACE) >= .0 else -e.side
	# 青锋剑的柄心位于长轴 -0.365 处。手不滑动，三个着页点从剑锷排到剑尖。
	var size := 1.57 + .343 * extend
	var center:Vector3 = e.hand + blade * (.365 * size)
	var tip := center + blade * (.5 * size)
	var guard:Vector3 = e.hand + blade * (.14 * size)
	_piece(v, "jian", center, blade, UP + across * .37, Vector3(2.32, 1.58, size), SILVER, a)
	for i in 3:
		var side := float(i - 1)
		var fold := smoothstep(.244 + .087 * i, .594 + .109 * i, u)
		var fan := open * (1. - fold)
		var seat := guard.lerp(tip, .152 + .296 * i)
		var wing := (across * .814 - UP * .382) * side + UP * (.173 + .272 * (1. - absf(side)))
		var page:Vector3 = e.hand.lerp(seat, extend) + wing * fan + UP * .086
		var z := (blade + (across * (.462 * side) + UP * (.183 - .089 * i)) * fan).normalized()
		var face := (UP + across * .58).normalized().rotated(z, (.25 * side + .163) * fan + fold * 1.291)
		var dims := Vector3(1.23, .82, .963).lerp(Vector3(.238, .31, .381), fold)
		_piece(v, "paper", page, z, face, dims, IVORY, a * open * (1. - .87 * fold))
		v.ribbon(seat + UP * .04, page - z * (.284 * fan), .097, GOLD, a * fan, 6, u)
		var flash := a * sin(PI * fold)
		v.line(seat - blade * .181, seat + blade * .215, .057, SILVER, flash, 1.32)
		v.glow(seat, .247, IVORY, flash, 1.11)
	var cold := smoothstep(.316, .832, u)
	v.ribbon(guard + UP * .038, guard.lerp(tip, cold) + UP * .038, .231, AZURE, a, 0, u)
	v.glow(tip, .319, SILVER, a * cold, 1.09)
	if e.trigger == "on_hit":
		var mark:Vector3 = e.target + UP * e.aim_height
		var axis:Vector3 = (e.side + UP * .87).normalized()
		var slash := _fade(u, .29)
		var end := mark + axis * (.24 + .53 * extend)
		v.line(mark - axis * .57, end, .078, SILVER, slash, 1.29)
		v.ribbon(mark - axis * .73, end, .193, AZURE, slash, 0, u)
		# 夹在剑脊的律条从受击处沿切面抖开。加点时不在本人身上划刀。
		var fragment:Vector3 = mark + e.side * (.27 + .43 * u) + UP * (.47 * sin(PI * u) - .46 * u)
		v.item("paper", fragment, axis - UP * u, .42, CINNABAR, slash, 6.3 * u)

func _statutes(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	if not e.studio:
		_fold_statutes(v, e, u)
		return
	var t := _out(u * 1.7)
	var a := _fade(u, .38)
	var point:Vector3 = e.hand + e.dir * (.36 + t * .58) + UP * .28
	for i in 3:
		var heading := _turn(e, (i - 1.) * .94 * (1. - t * .7))
		v.item("paper", e.hand + heading * .63 + UP * (.15 + .14 * i), heading, .91, STEEL, a * (1. - t * .39), i * .18)
	_piece(v, "jian", point, e.dir + UP * .21, PAGE_FACE, Vector3(2.56, 1.63, 1.63), SILVER, a)
	var tip:Vector3 = point + e.dir * .8 + UP * .17
	v.ribbon(e.hand + UP * .09, tip, .43, AZURE, a, 0, u)
	v.glow(tip, .54, SILVER, a, 1.21)
	if e.trigger != "learn":
		var mark:Vector3 = e.target + UP * 1.21
		v.line(mark - e.side * .4 - UP * .41, mark + e.side * .36 + UP * .25, .081, SILVER, a)

func _flying_order(v, e, u:float) -> void:
	# 只取当前弹心与飞行方向。飞白按已经飞过的时间展开，不需要读施法者位置。
	var flutter:float = e.age * 21.4
	var span:float = minf(2.09, .54 + e.age * float(e.fx.get("proj_speed", 520.)) / 16.)
	var up:Vector3 = (UP + e.side * (.31 * sin(flutter * .57))).normalized()
	var aft:Vector3 = e.pos - e.dir * .447
	var tail:Vector3 = e.pos - e.dir * span
	_piece(v, "tablet", e.pos, e.dir, up, Vector3(1.71, 1.27, 1.26), Color("393140"), 1.)
	v.glow(e.pos + e.dir * .46, .282, GOLD, .83, 1.12)
	var bow:Vector3 = e.side * (.103 * sin(flutter)) + UP * (.074 * cos(flutter))
	var spread:float = smoothstep(.54, 1.22, span)
	var strip:Vector3 = (e.dir + bow * 2.9).normalized()
	var paper:Vector3 = aft - strip * (.491 * spread) + up * .077
	_piece(v, "paper", paper, strip, up, Vector3(.94, .71, 1.08 * spread), IVORY, spread)
	v.ribbon(aft, tail, .541, INK, .91 * spread, 4, u)
	v.ribbon(aft + up * .048, paper + bow, .083, CINNABAR, spread * .87, 6, u)
	v.puff(tail.lerp(aft, .16) + bow, .504, INK, .73 * spread, 4, u)
	for s:float in [-1., 1.]:
		var fleck:Vector3 = tail + e.side * (.21 * s) + bow * s
		v.ribbon(fleck, fleck + e.dir * (.343 + .122 * s), .129, INK, spread * .84, 4, u)

func _sentence(v, e, u:float) -> void:
	if e.phase == "cast":
		var point:Vector3 = e.hand + e.dir * (.42 + u * .16)
		v.item("paper", point, e.dir, .85, AMETHYST, _out(u * 5.), u * PI * .7)
		v.ribbon(e.left, point, .23, INK, u, 4, u)
		v.puff(point, .87 - .35 * u, AMETHYST, u, 4, u)
	elif e.phase == "release":
		var from_hand:Vector3 = e.hand + e.dir * .23
		v.puff(from_hand, .71 + u * .6, INK, _fade(u, .12), 4, u)
		for s:float in [-1., 1.]:
			var wisp:Vector3 = from_hand - e.dir * (.7 * u) + e.side * s * (.26 + u * .47)
			v.ribbon(wisp, from_hand, .19, AMETHYST, _fade(u, .21), 4, u)
	elif e.phase == "flight":
		if not e.studio:
			_flying_order(v, e, u)
			return
		var roll:float = e.age * 10.
		var tail:Vector3 = e.pos - e.dir * 1.93
		_piece(v, "tablet", e.pos, e.dir, UP + e.side * sin(roll) * .47, Vector3(1.59, 1.27, 1.17), LILAC, 1.)
		v.glow(e.pos + e.dir * .52, .46, LILAC, .94, 1.35)
		v.ribbon(tail, e.pos, .87, INK, .96, 4, u)
		v.puff(e.pos - e.dir * .43, 1.14, AMETHYST, .82, 1, u)
		for s:float in [-1., 1.]:
			var twist:Vector3 = e.side * cos(roll) + UP * sin(roll)
			_strand(v, tail + twist * s * .36, e.pos - twist * s * .12, twist.cross(e.dir) * s * .31, .26, AMETHYST, .92, 6, u, 3)
	elif e.phase == "impact":
		var p:Vector3 = e.pos + UP * .36
		var a := _fade(u, .42)
		v.puff(e.pos, 1.36 + .47 * u, INK, a, 4, u)
		v.glow(p, .81, LILAC, a)
		if not e.studio:
			# 保留飞行铁令的最后一小段，铜印等两纸贴合后才落下。
			var press := smoothstep(.18, .41, u)
			var order:Vector3 = e.pos - e.dir * (.48 - .26 * _out(u * 6.))
			_piece(v, "tablet", order, e.dir, UP, Vector3(.87, .72, .83), LILAC, _fade(u * 2.3, .11))
			var seal := p + PAGE_FACE * .16 + PAGE_Y * (.51 - .43 * press)
			_piece(v, "seal", seal, PAGE_FACE, PAGE_Y, Vector3(.42, .46, .36), CINNABAR, a * press)
			v.glow(seal, .29, GOLD, sin(PI * press), 1.27)
		for s:float in [-1., 1.]:
			var end := p + PAGE_X * s * (.77 - .72 * _out(u * 3.64))
			_piece(v, "paper", end, PAGE_X + PAGE_Y * s * .51, PAGE_FACE, Vector3(.94, .88, 1.49), AMETHYST, a)
			v.line(end - PAGE_X * .6, end + PAGE_X * .6, .052, LILAC, a)

func _court_flags(v, base:Vector3, rise:float, shock:float, a:float) -> void:
	for s:float in [-1., 1.]:
		var post := base + PAGE_X * 1.83 * s + UP * (.21 + .64 * rise) - PAGE_FACE * .46
		_piece(v, "banner", post, UP + PAGE_X * s * (.19 + shock * .33), -PAGE_FACE * s, Vector3(2.33, 2.82, 3.08), AMETHYST, a)

func _court(v, e, u:float) -> void:
	var base:Vector3 = e.origin + e.dir * 1.13 + UP * .94
	var palm:Vector3 = e.hand
	var stage = v
	var flags = v
	if e.studio:
		# 双旗向后立，案面贴近画面左下。惊堂木仍由骨骼手位引下。
		v = _group(stage, e, base, _dais(e, -.47, .425, .32), .325)
		flags = _group(stage, e, base, _dais(e, .0, .49, -.72), .43)
		palm = v.local(e.hand)
	if e.phase == "cast":
		var set_up := _out(u * 3.2)
		_piece(v, "tablet", base, e.side, UP, Vector3(1.9, 1.13, 3.1), BRASS, set_up)
		var mallet:Vector3 = base + UP * (.21 + 1.25 * sin(PI * u))
		_piece(v, "tablet", mallet, e.side + UP * (.36 * (1. - u)), UP, Vector3(.74, 1.92, 1.21), CINNABAR, set_up)
		v.line(palm, mallet, .12, GOLD, u)
		_court_flags(flags, base, u, .0, set_up)
	elif e.phase == "release":
		var a := _fade(u, .47)
		var shock := _out(u * 3.6)
		if not e.remote:
			_piece(v, "tablet", base, e.side, UP, Vector3(1.9, 1.13, 3.1), BRASS, a)
			_piece(v, "tablet", base + UP * (.21 + .16 * sin(PI * shock)), e.side, UP, Vector3(.74, 1.92, 1.21), CINNABAR, a)
			v.puff(base + UP * .19, 1.49 + shock, INK, .73 * a, 1, u)
			_court_flags(flags, base, 1., shock, a)
			for i in 8:
				var d := _turn(e, PI * i * .25)
				var slip:Vector3 = base + d * (.52 + 4.27 * _out(u)) + UP * (sin(u * PI) * (1.2 + .09 * i))
				if e.studio:
					slip = base + d * (.32 + 1.8 * _out(u)) + UP * (sin(PI * u) * (.77 + .112 * i))
				v.item("paper", slip, d + UP * (.77 - 1.4 * u), 1.13, AMETHYST, a, i + u * 3.3)
				v.ribbon(base.lerp(slip, .43 + .48 * u), slip, .51, AMETHYST, a * .75, 1, u)
		# 全图按可见受击者单独落印，无跨图连线。
		for index:int in e.points.size():
			var hit:Vector3 = e.points[index]
			if e.studio:
				# 示范给出的首两点在默认斜视下几乎共线，依次错开前后和高低。
				var place := -1.053 if index == 0 else (-.527 if index == 1 else .763)
				var location := _dais(e, place, .133 + .21 * (index % 2), .318 - .16 * index)
				v = _group(stage, e, hit, location, .308)
			var p := hit + UP * (Marks.high(e, index, 1.12) + 1.35 - shock * .46)
			_piece(v, "tablet", p, PAGE_Y, PAGE_FACE, Vector3(1.89, 1.3, 1.66), AMETHYST, a)
			v.ribbon(p - PAGE_X * .74 + PAGE_FACE * .15, p + PAGE_X * .74 + PAGE_FACE * .15, .18, LILAC, a, 6, u)
			v.puff(p - UP * .48, 1.56, AMETHYST, a * .68, 1, u)

# 蒋敬 · 算珠、天算与星轨
func _beads(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var a := _fade(u, .52)
	var hub:Vector3 = e.hand + UP * .58 + e.dir * .63
	var touch:Vector3 = e.target + UP * e.aim_height
	if not e.studio and e.trigger == "on_hit":
		# 附伤结算时只留算珠和短档。完整算盘留给加点，不在每次普攻时挡住人物。
		var across:Vector3 = (e.side + UP * .29).normalized()
		var axle:Vector3 = e.hand + UP * .14 + e.dir * .41
		_rod(v, axle - across * .44, axle + across * .44, .062, BRASS, a)
		for j in 3:
			var close := _out((u - j * .056) * 5.6)
			var slide := axle + across * (.31 - .21 * j - .28 * close)
			_piece(v, "coin", slide, UP, across, Vector3(.29, 1.1, .29), GOLD, a)
		var burst := _fade(u, .17)
		v.glow(touch, .53, LILAC, burst, 1.23)
		for s:float in [-1., 1.]:
			var chip := touch + across * s * (.21 + .52 * _out(u)) + UP * (.41 * sin(PI * u) - .47 * u)
			v.item("coin", chip, across + UP * sin(8. * u), .34, GOLD, a, u * 5.9 * s)
			v.ribbon(touch, chip, .12, AMETHYST, burst, 0, u)
		return
	if e.studio:
		v = _group(v, e, e.hand, e.hand, .358)
		touch = v.local(_dais(e, -.83, .62, .19))
		hub = e.hand + PAGE_Y * .54 - PAGE_X * .46
	var rail := (PAGE_Y + PAGE_X * (.27 - .51 * u)).normalized()
	var across := rail.cross(PAGE_FACE).normalized()
	for s:float in [-1., 1.]:
		var crosspiece := hub + rail * .52 * s
		_rod(v, crosspiece - across * .72, crosspiece + across * .72, .082, BRASS, a)
		_rod(v, hub + across * .68 * s - rail * .52, hub + across * .68 * s + rail * .52, .072, BRASS, a)
	_rod(v, hub - across * .68, hub + across * .68, .059, GOLD, a)
	for i in 3:
		var rod := hub + across * .42 * (i - 1.)
		var slide := _out((u - .072 * i) * 4.1)
		_rod(v, rod - rail * .52, rod + rail * .52, .046, BRASS, a)
		for s:float in [-1., 1.]:
			var bead := rod + rail * s * (.4 - .25 * slide)
			_piece(v, "coin", bead, across, rail, Vector3(.35, 1.34, .35), GOLD, a)
		v.glow(rod + PAGE_FACE * .14, .33, AMETHYST, slide * a, 1.29)
	if e.trigger != "learn":
		v.glow(touch, .45, LILAC, _fade(u, .15), 1.22)

func _reckoning(v, e, u:float) -> void:
	var windup:bool = e.phase == "cast"
	var a:float
	var drop := 0.
	var split := 0.
	if e.phase == "cast":
		a = _out(u * 4.)
		drop = 1. - u * u
	elif e.phase == "release":
		a = _fade(u, .44)
		split = _out((u - .076) * 1.29)
	else:
		return
	var c:Vector3 = e.target + UP * (.47 + 2.19 * drop)
	var arm:float = e.r * .62
	var track:float = e.r * .42
	var rail_axis:Vector3 = e.dir
	var beam_axis:Vector3 = e.side
	var bead_size := Vector3(.76, 2.14, .76)
	if e.studio:
		# 盘面朝外斜立，让两排算珠沿档错开；上提木框给脱榫后的斜杆留余量。
		v = _group(v, e, e.target, _dais(e, -.685, .0, .112), .321)
		c = e.target + UP * (.76 + 1.88 * drop + .73 * split)
		arm = 1.08
		track = .67
		rail_axis = UP * .67 - DAIS_Z * .742
		beam_axis = DAIS_X
		bead_size = Vector3(.375, 1.52, .375)
	for s:float in [-1., 1.]:
		var rail:Vector3 = c + rail_axis * (track + (.41 if e.studio else .91) * split) * s
		var tilt:Vector3 = beam_axis * arm + UP * (s * split * (.52 if e.studio else .93))
		_rod(v, rail - tilt, rail + tilt, .16, BRASS, a)
		var edge:Vector3 = c + beam_axis * (arm + split * (.77 if e.studio else 1.24)) * s
		var short_rod:Vector3 = rail_axis * track + UP * (split * s * .57)
		_rod(v, edge - short_rod, edge + short_rod, .15, BRASS, a)
	for i in 5:
		var rod:Vector3 = c + beam_axis * ((i - 2.) * arm * .4)
		var slant:Vector3 = rail_axis * track + beam_axis * ((.22 if e.studio else .49) * sin(i * 2.7) * split)
		_rod(v, rod - slant, rod + slant, .061, GOLD, a * (1. - split))
		for s:float in [-1., 1.]:
			var slide := .18 + .65 * drop if windup else .18 + .72 * split
			var bead:Vector3 = rod + slant * s * slide + UP * (sin(PI * split) * (1. + .26 * i))
			bead += beam_axis * (split * sin(i * 3.7 + s) * (.54 if e.studio else 1.))
			_piece(v, "coin", bead, beam_axis, rail_axis + UP * sin(split * 8. + i) * split, bead_size, GOLD if s > 0. else AMETHYST, a)
		if not windup:
			v.ribbon(rod - slant * .78, rod + slant * .78, .42, AMETHYST, a * (1. - split), 4, u)
			v.glow(rod, 1.07, LILAC, _fade(u * 3.16, .0), 1.38)
	if not windup:
		_rod(v, c - beam_axis * arm, c + beam_axis * arm, .116, BRASS, a)
		v.ribbon(c - beam_axis * arm, c + beam_axis * arm, .38, LILAC, _fade(u * 2.4, .12), 0, u)
		v.puff(e.target + UP * .25, arm * 1.21, AMETHYST, a * .52, 1, u)

func _prison(v, e, u:float) -> void:
	if e.phase == "cast":
		var star:Vector3 = e.left + UP * (.4 + .23 * u)
		v.item("coin", star, e.dir, .66, AZURE, _out(u * 4.), u * PI)
		for i in 4:
			var p:Vector3 = e.target + _turn(e, i * PI * .5 + .72 * u) * e.r * .82 + UP * (.18 + 2.47 * u)
			v.glow(p, .38, SILVER, u)
			v.line(p - UP * .86 * u, p, .057, AZURE, u)
	elif e.phase == "release":
		var a := _fade(u, .74)
		var lock := _out(u * 6.5)
		var open := smoothstep(.73, 1., u)
		var edge:float = e.r * (.58 + .17 * (1. - lock) + .21 * open)
		var tilt := .34 * (1. - lock) + .12 * sin(u * TAU)
		var body := Basis(UP, .61 + .95 * lock + .28 * u) * Basis(Vector3.RIGHT, tilt)
		var center:Vector3 = e.target + UP * (1.48 + .31 * sin(u * PI))
		var half_height := 1.28 + .54 * (1. - lock)
		for i in 8:
			var signs := Vector3(1. if (i & 1) != 0 else -1., 1. if (i & 2) != 0 else -1., 1. if (i & 4) != 0 else -1.)
			var p := center + body * (signs * Vector3(edge, half_height, edge))
			v.glow(p, .31, SILVER, a, 1.35)
			v.item("crystal", p, signs + UP * .29, .49, AZURE, a, u * 3. + i)
			if (i & 1) == 0:
				v.line(p, p + body.x * (2. * edge * (1. - open)), .058, AZURE, a)
			if (i & 2) == 0:
				v.ribbon(p, p + body.y * (2. * half_height * (1. - open * open)), .14, SILVER, a, 7, u)
			if (i & 4) == 0:
				v.line(p, p + body.z * (2. * edge * (1. - open * .81)), .058, AZURE, a)
		v.puff(center, 1.76, AZURE, .57 * _fade(u * 3.4, .12), 7, u)

func _eclipse(v, e, u:float) -> void:
	# 盘面向上微倾，两轮错位时以可见圆弧勾出月牙。
	var across := Vector3(.917, 0., -.399)
	var high := Vector3(-.25, .777, -.575).normalized()
	var pole := across.cross(high).normalized()
	var stage = v
	var hand_anchor:Vector3 = e.hand
	if e.studio:
		# 天算盘悬在执笔手下方。被蚀影触及的三个落点另用地面坐标。
		v = _group(v, e, e.origin + UP * 3.74, _dais(e, -.821, .816, .078), .21)
		hand_anchor = v.local(e.hand)
	if e.phase == "cast":
		var p:Vector3 = e.pos + UP * (1.5 + 2.24 * _out(u))
		var size := .81 + 2.64 * u
		_piece(v, "drum", p, pole, high, Vector3(size, size, .26), IVORY, _out(u * 4.))
		v.line(hand_anchor, p, .085, GOLD, u)
		for i in 8:
			var theta := TAU * i / 8. + u * .73
			var radial := across * cos(theta) + high * sin(theta)
			v.glow(p + radial * (1.8 + .51 * u), .26, IVORY, u)
	elif e.phase == "release":
		if not e.remote:
			var a := _fade(u, .61)
			var p:Vector3 = e.origin + UP * (3.74 + .54 * sin(PI * u))
			var drift := 1.43 - 1.32 * _out(u * 2.05) - smoothstep(.51, 1., u) * 1.67
			_piece(v, "drum", p, pole, high, Vector3(3.45, 3.45, .26), IVORY, a)
			_piece(v, "shield", p + across * drift + pole * .29, high, pole, Vector3(3.11, .32, 3.11), INK, a)
			v.puff(p + pole * .44 + across * drift, 3.09, INK, .83 * a, 1, u)
			var previous := p + across * 1.56 + pole * .2
			for i in 16:
				var theta := TAU * (i + 1.) / 16.
				var radial := across * cos(theta) + high * sin(theta)
				var rim := p + radial * 1.56 + pole * .2
				var lit := clampf(.54 - cos(theta - .196) * drift, .08, 1.)
				v.line(previous, rim, .053 + .096 * lit, IVORY, a * lit, 1.31)
				if i % 2 == 0:
					v.glow(rim + radial * (.4 + u * u * 1.46), .21 + .14 * lit, LILAC, a)
					v.line(rim, rim + radial * (.21 + .14 * sin(i + 3. * u)), .057, GOLD, a)
				previous = rim
			var hand := across * cos(u * TAU) + high * sin(u * TAU)
			var axle := p + pole * .51
			_rod(v, axle - hand * 1.84, axle + hand * 2.24, .078, GOLD, a)
			v.glow(axle + hand * 2.24, .48, IVORY, a)
			for i in 5:
				var tick := axle + hand * (.31 + i * .29)
				v.line(tick, tick + pole.cross(hand) * (.18 if i % 2 == 0 else .11), .043, GOLD, a, .83)
		for index:int in e.points.size():
			var hit:Vector3 = e.points[index]
			if e.studio:
				var base:Vector3 = e.origin.lerp(hit, .72)
				v = _group(stage, e, hit, base, .245)
			var center := hit + UP * Marks.high(e, index, 1.16)
			v.ribbon(center + UP * (2.87 - 1.9 * u), center - UP * .94, .62, AMETHYST, _fade(u * 2.1, .12), 4, u)
			v.puff(center + PAGE_X * .25, 1.64, INK, .73 * _fade(u * 1.69, .1), 1, u)
			v.glow(center, .89, LILAC, _fade(u * 1.77, .05), 1.35)

# 安道全 · 银针与经络
func _meridian(v, e, u:float) -> void:
	if e.phase == "cast":
		for i in 5:
			var d := _turn(e, (i - 2.) * (.46 - .41 * u))
			var tip:Vector3 = e.hand + d * (.72 + .27 * u) + UP * (.62 * (1. - u))
			v.item("needle", e.hand.lerp(tip, .54), tip - e.hand, .96, SILVER, _out(u * 4.), i)
			v.glow(tip, .18, JADE, u)
	elif e.phase == "release":
		var a := _fade(u, .36)
		var prev:Vector3 = e.origin + UP * 1.14
		v.ribbon(prev, e.end + UP * 1.02, .23, SILVER, _fade(u * 2.94, .04), 0, u)
		for i in 7:
			var sign_side := -1. if i % 2 else 1.
			var f := (i + 1.) / 7.
			var p:Vector3 = v.ground(e.origin.lerp(e.end, f), 1.04 + .17 * sin(i * 2.4))
			var flex := sign_side * (.42 + (1. - u) * .13 * sin(44. * u + i))
			var d:Vector3 = (e.dir + e.side * flex - UP * .38).normalized()
			var pin := p - d * (.39 + .53 * (1. - _out(u * 6.)))
			var flash := a * _fade(maxf(0., u - i * .034) * 1.4, .28)
			_piece(v, "needle", pin, d, UP, Vector3(2.31, 2.31, 1.29), SILVER, flash)
			var pulse: Vector3 = prev.lerp(p, .57) + UP * (.35 * sign_side * (1. - u)) + e.side * (.21 * sign_side)
			v.ribbon(prev, pulse, .21, JADE, flash, 6, u)
			v.ribbon(pulse, p, .21, JADE, flash, 6, u)
			v.glow(p, .34, CELADON, flash, 1.21)
			if i % 2:
				v.ribbon(pin, pin - e.side * flex * 1.39 + UP * (.19 + u * .45), .19, JADE, flash * .69, 4, u)
			prev = p

func _preserve(v, e, u:float) -> void:
	if e.phase == "cast":
		var knot:Vector3 = e.left.lerp(e.hand, .5) + e.dir * .39
		if e.studio:
			var center:Vector3 = e.left.lerp(e.hand, .5)
			var low := _dais(e, .0, .87, .29)
			var anchor:Vector3 = center.lerp(low, .79)
			v.line(e.hand, anchor - DAIS_X * .191, .013, GOLD, u, .89)
			v.line(e.left, anchor + DAIS_X * .191, .013, GOLD, u, .89)
			v = _group(v, e, knot, anchor, .43)
		for i in 5:
			var p:Vector3 = knot + e.side * (i - 2.) * .23
			v.item("link", p, e.side, .41, STEEL, _out(u * 5.), i * PI * .5)
		v.item("needle", knot + UP * (1.04 - u * .68), -UP + e.side * .21, 1.26, GOLD, _out(u * 4.))
		v.glow(knot, .24 + u * .51, IVORY, u)
	elif e.phase == "release":
		var a := _fade(u, .57)
		var lift := _out(u * 2.8)
		var c:Vector3 = e.origin + UP * (.35 + .35 * lift)
		if e.studio:
			v = _group(v, e, e.origin, _dais(e, .0, .0, -.31), .456)
		v.item("lotus", c, e.dir, 1.42 + .91 * lift, GOLD, a)
		v.glow(c + UP * .24, 1.23, IVORY, a)
		for i in 6:
			var d := _turn(e, TAU * i / 6.)
			var radius:float = e.r * (.12 + .81 * lift)
			var knee:Vector3 = v.ground(e.origin + d * radius, .14)
			var crown := knee + UP * ((2.54 + .44 * sin(i * 2.8)) * sin(u * PI)) - d * (.96 * lift)
			var tangent := UP.cross(d)
			var first := c + d * .71
			# 六针分左右两扇，内针矮、外针高，金线沿莲瓣反折到膝下。
			if e.studio:
				var side := 1. if i >= 3 else -1.
				var tier := float(i % 3)
				d = DAIS_X * side
				tangent = DAIS_Z * (.36 - .25 * tier)
				first = c + d * .64 + DAIS_Z * (.38 - .33 * tier)
				knee = v.ground(e.origin + d * (.39 + (1.02 + .27 * tier) * lift) + DAIS_Z * (.83 - .69 * tier), .16)
				crown = knee + UP * ((1.43 + .64 * tier) * sin(PI * u)) + d * (.32 * lift)
				crown -= DAIS_Z * (.33 * lift)
			_strand(v, first, knee, tangent * (1.17 * lift) - UP * .17, .26, GOLD, a * .72, 6, u, 3)
			_strand(v, knee, crown, d * (.29 if e.studio else .55) * lift, .33, IVORY, a * .81, 6, u, 2)
			v.glow(crown, .49, IVORY, a)
			v.item("needle", crown, crown - knee - d * .77, 1.28, GOLD, a)
			var link:Vector3 = c + d * (.32 + 2.51 * _out(u)) + UP * (.58 + 1.1 * sin(PI * u) - .97 * u * u)
			if e.studio:
				link = c + d * (.43 + 1.67 * _out(u)) + DAIS_Z * (.56 - .45 * (i % 3))
				link += UP * (.28 + (.72 + .24 * (i % 3)) * sin(PI * u) - .78 * u * u)
			v.item("link", link, d + UP * sin(i * 2.3 + u * 7.), .67, STEEL, _fade(u, .32), i + u * 9.4)

func _measure_drops(v, e, u:float) -> void:
	var a := _out(u * 4.)
	var tip:Vector3 = (e.dir * (.42 + .63 * u) + UP * (.91 - 1.55 * u)).normalized()
	var flask:Vector3 = e.left + tip * .102
	var mouth := flask + tip * .39
	_piece(v, "bottle", flask, tip, UP, Vector3(1.04, 1.04, .913), JADE, a)
	var close := smoothstep(.81, 1., u)
	var drop:Vector3 = e.left.lerp(e.hand, .5) + e.dir * (.72 + .47 * a) + UP * (.16 + .18 * sin(PI * u))
	drop = drop.lerp(e.pos + UP * 1.04, close)
	for s:float in [-1., 1.]:
		var start:Vector3 = mouth if s < 0. else e.hand
		var tint := JADE if s < 0. else AZURE
		var arc:Vector3 = e.side * (s * .59) + UP * (.11 - .34 * s)
		arc *= a * (1. - close * .61)
		_strand(v, start, drop, arc, .156, tint, a * .91, 2, u, 5)
		var t := .5 + .39 * sin(PI * (.92 * u + .41 * s))
		var bead := start.lerp(drop, t) + arc * (4. * t * (1. - t))
		v.glow(bead, .177, tint, a, 1.17)
		if s < .0:
			v.item("leaf", bead - UP * .051, drop - start + arc * (4. - 8. * t), .473, JADE, a * (1. - close), u * 2.16)
	v.puff(drop, .47, CELADON, a * .81, 2, u)
	v.glow(drop, .245, CELADON, a, 1.05)

func _two_currents(v, e, u:float) -> void:
	if e.phase == "cast":
		if not e.studio:
			_measure_drops(v, e, u)
			return
		var drop:Vector3 = e.left.lerp(e.hand, .5) + UP * (.62 - u * .18)
		v.glow(drop, .23 + .44 * u, CELADON, _out(u * 4.))
		v.item("bottle", e.left, e.dir * .75 + UP * (1. - 1.65 * u), .69, JADE, _out(u * 5.))
		v.ribbon(e.left, drop, .22, JADE, u, 2, u)
		v.ribbon(e.hand, drop, .22, AZURE, u, 2, u)
	elif e.phase == "release":
		var a := _fade(u, .42)
		var start:Vector3 = e.origin + UP * 1.04
		for s:float in [-1., 1.]:
			var color := JADE if s > 0. else AZURE
			var wing:Vector3 = start + _turn(e, s * (1.54 + u * 2.87)) * (.41 + .96 * _out(u))
			v.ribbon(start, wing + UP * sin(PI * u), .46, color, a, 2, u)
			v.puff(wing, .87, color, a, 2, u)
		var previous := start
		for i:int in e.points.size():
			var heals:bool = i < e.heals.size() and e.heals[i]
			var tint := JADE if heals else AZURE
			var p:Vector3 = e.points[i] + UP * Marks.high(e, i, .99)
			var t := clampf((u - .024 * i) * 1.18, 0., 1.)
			var wave := _fade(t, .26) * a
			var bend := UP * (.32 + .73 * sin(t * PI)) + UP.cross(p - previous) * (.1 if heals else -.1)
			_strand(v, previous, p, bend, .37 if heals else .3, tint, wave, 2, t)
			# 叶脉向上舒张，药针向下扎入。两股药波即便重合也能从轮廓区分。
			if not e.studio and t < .48:
				var front := _out(t * 2.1)
				var drop := previous.lerp(p, front) + bend * (4. * front * (1. - front))
				v.glow(drop, .27, CELADON if heals else SILVER, wave * (1. - front * .61), 1.22)
			v.glow(p, .58, CELADON if heals else SILVER, wave, 1.19)
			if heals:
				v.puff(p + UP * t, .95, JADE, wave, 2, t)
				v.item("leaf", p + UP * (.46 + t), e.side + UP * t, .52, CELADON, wave, t * 4.)
			else:
				var point:Vector3 = (e.side * .72 - UP).normalized()
				v.item("needle", p - point * (.41 - .19 * _out(t * 3.)), point, .87, SILVER, wave, .39)
				v.line(p + UP * .66 - e.side * .34, p - UP * .58 + e.side * .45, .092, AZURE, wave)
				v.puff(p - UP * t * .72, .73, AZURE, wave * .81, 7, t)
			previous = p

# 两列针眼在手前展开，牵出的上下两股线交替过梭，松手前翻转针尖。
func _thread_needles(v, e, u:float) -> void:
	var a := _out(u * 4.)
	var side:Vector3 = e.side if e.side.dot(PAGE_FACE) >= .0 else -e.side
	var center:Vector3 = e.pos + UP * (1.24 + .41 * a) + e.dir * (.41 + .64 * a)
	var prev:Vector3 = e.left
	for i in 6:
		var s := 1. if i % 2 else -1.
		var tier := float(i >> 1)
		var t := smoothstep(.041 * i, .492 + .041 * i, u)
		var grip:Vector3 = e.hand if s > .0 else e.left
		var offset:Vector3 = e.dir * (.455 * (tier - 1.)) + (side * .462 - UP * .29) * s
		var aim:Vector3 = (e.dir * (.46 + .234 * tier) + side * (.72 * s) + UP * (.57 - .94 * u - .21 * s)).normalized()
		var eye:Vector3 = grip.lerp(center + offset, t)
		var length := .43 + .77 * t
		_piece(v, "needle", eye + aim * (.44 * length), aim, UP, Vector3(1.57, 1.57, length), SILVER, a)
		v.ribbon(grip, eye, .086, AMETHYST, a * t, 6, u)
		v.ribbon(prev, eye, .059, LILAC if i % 2 else AMETHYST, a * t, 6, u)
		v.glow(eye, .134, LILAC, a * t, 1.09)
		prev = eye

func _weave(v, e, u:float) -> void:
	if e.phase == "cast":
		if not e.studio:
			_thread_needles(v, e, u)
			return
		for i in 6:
			var side := 1. if i % 2 else -1.
			var hand:Vector3 = e.hand if side > 0. else e.left
			var point:Vector3 = hand + (hand - e.origin).slide(UP).normalized() * (.14 + .24 * u) - UP * (.14 + .065 * i)
			v.item("needle", point, e.dir - UP * (.95 * u), .63, LILAC, _out(u * 5.))
			v.ribbon(hand, point, .043, AMETHYST, u, 6, u)
		_strand(v, e.left, e.hand, -UP * e.aim_height * .85, .039, AMETHYST, u, 6, u, 8)
	elif e.phase == "release":
		var a := _fade(u, .65)
		var across := _turn(e, .59)
		var along := _turn(e, .59 + PI * .5)
		if e.studio:
			# 斜立织面，前排针尖与后排的甲片之间留出景深。
			v = _group(v, e, e.target, _dais(e, -.73, .13, .16), .397)
			across = DAIS_X
			along = UP * .59 - DAIS_Z * .807
		# 经纬逐根交替，反向退针时只抽走尾线，破甲碎片留在结点上方。
		for i in 10:
			var d := across if i % 2 else along
			var axis := along if i % 2 else across
			var offset := float(i >> 1) * .35 - .7
			var half_chord:float = e.r * sqrt(1. - offset * offset)
			var mid:Vector3 = e.target + axis * (offset * e.r * .84)
			if i % 4 < 2:
				d = -d
			var thread := clampf(u * 3.39 + .17 - i * .026, 0., 1.)
			var width := .21 if i % 2 else .33
			var lift := .57 + .17 * sin(PI * thread + i)
			var start := mid - d * half_chord * .84
			var finish := mid + d * half_chord * .84
			var end:Vector3 = v.ground(start.lerp(finish, _out(thread)), lift)
			var bottom:Vector3 = start.lerp(finish, smoothstep(.58 + .018 * i, .99, u)) + UP * lift
			if e.studio:
				end = start.lerp(finish, _out(thread)) + UP * (1.12 + .064 * sin(PI * thread + i))
				bottom += UP * (1.12 + .064 * sin(PI * thread + i) - lift)
				width *= .53
			if thread <= .0:
				continue
			# 借拉紧经纬时的高低差穿过交点，保留长针前的一小段反光。
			var prev := bottom
			for j in 4:
				var f := (j + 1.) * .25
				var segment := bottom.lerp(end, f)
				var kink := (DAIS_Z * .13 + axis * .055) if e.studio else (UP * .41 + axis * .17)
				segment += kink * sin(3. * f * PI) * (1. if i % 2 else -1.)
				v.ribbon(prev, segment, width, AMETHYST if i % 2 else Color("5f3387"), a, 6, u)
				prev = segment
			v.line(end - d * 1.28, end, .06, LILAC, a, 1.12)
			v.item("needle", end - d * .32, d, 1.53, SILVER, a, u * TAU)
		for i in 5:
			var t := clampf((u - i * .056) * 1.29, 0., 1.)
			var d := _turn(e, i * 2.4)
			var origin:Vector3 = e.target + across * (.294 * (i - 2) * e.r) + along * (.294 * (i % 3 - 1) * e.r)
			var p:Vector3 = v.ground(origin + d * (1.21 * t), .31)
			if e.studio:
				p = v.ground(origin + d * (.48 * t) - DAIS_Z * .46, .27)
			v.puff(p, (2.11 + t * 1.56) * (.45 if e.studio else 1.), AMETHYST, a * .79, 1, t)
			v.glow(p + UP * .37, .61, LILAC, a * .74)
			v.item("scale", p + UP * (sin(t * PI) * (1.78 + .15 * i)), d + UP * sin(11. * t), .68 if e.studio else 1.05, STEEL, a, t * 9. + i)

# 皇甫端 · 驯兽与杏林
func _lash(v, e, u:float) -> void:
	if e.phase == "cast":
		var previous:Vector3 = e.hand
		for i in 9:
			var t := (i + 1.) / 9.
			var p:Vector3 = e.hand + e.dir * (1.61 * t * (2. * u - 1.))
			p += e.side * (.81 * sin(t * 4.3 + u) * t) + UP * (1.57 * sin(PI * t) + .52 * t)
			v.ribbon(previous, p, .19 - .11 * t, BRASS, _out(u * 5.), 6, u)
			previous = p
		v.item("link", previous, e.side, .4, BRASS, u)
	elif e.phase == "release":
		var a := _fade(u, .44)
		var pull := _out(u * 4.8)
		var center:Vector3 = e.target + UP * (1.63 - .37 * pull)
		var radius:float = e.r * (.81 - .47 * pull)
		var cinch := .0
		if not e.studio:
			cinch = smoothstep(.163, .534, u)
			center += UP * (.162 - .292 * cinch)
			radius *= 1.06 - .286 * cinch
		var anchor:Vector3 = center - e.dir * radius
		var previous:Vector3 = e.hand
		for i in 7:
			var f := (i + 1.) / 7.
			var p:Vector3 = e.hand.lerp(anchor, f)
			p += UP * (sin((f - u * 2.) * 11.) * sin(PI * f) * (.72 - .43 * pull))
			if not e.studio:
				p = p.lerp(e.hand.lerp(anchor, f), .83 * cinch)
			v.ribbon(previous, p, .23 - .057 * f, BRASS, a, 6, u)
			previous = p
		# 鞭梢从铜环处沿胸腹绕落，余绳越收越短，绳扣始终与鞭身末端相接。
		for i in 16:
			var f := (i + 1.) / 16.
			var p := center - _turn(e, f * TAU * 1.54) * radius - UP * (f * .87)
			if e.studio:
				v.ribbon(previous, p, .29, AMETHYST, a, 6, u)
			else:
				var theta := f * TAU * (1.24 + .372 * cinch)
				var winding := _turn(e, theta) * (radius * (1. - .253 * f))
				p = center - winding - UP * (f * .859 + .107 * sin(theta))
				v.ribbon(previous, p, .246 - .118 * f, BRASS.lerp(AMETHYST, .23 + .69 * f), a, 6, u)
			previous = p
		v.item("link", anchor, e.side, .63, GOLD, a)
		v.glow(anchor, .62 if e.studio else .361, LILAC if e.studio else GOLD, a * pull)
		v.puff(e.target + UP * .13, radius * 1.7 + u * 1.73, DUST, a * .72, 1, u)
		for i in 3:
			var d := _turn(e, 2.11 * i)
			var plate:Vector3 = center + d * (.56 + 1.62 * _out(u)) + UP * (1.21 * sin(u * PI) - u * .71)
			if not e.studio:
				var arc := clampf((u - .058 * i) * 1.426, .0, 1.)
				var loose := 1. - smoothstep(.765, 1., arc)
				var rim := _turn(e, 2.11 * i + .34 * cinch)
				var launch := center + rim * (.49 + .148 * i)
				var floor_at:Vector3 = v.ground(e.target + rim * (1.67 + .24 * i), .113)
				plate = launch.lerp(floor_at, arc) + UP * (4. * arc * (1. - arc) * (1.05 + .136 * i))
				var heading := (UP * cos(4.376 * arc) + rim * sin(4.376 * arc)).normalized()
				v.item("scale", plate, heading, .746, STEEL, a * loose, i + arc * 8.)
				v.ribbon(launch.lerp(plate, .47 + .48 * arc), plate, .267, AMETHYST, a * loose * .71, 1, arc)
				continue
			v.item("scale", plate, d + UP * sin(7. * u), .83, STEEL, a, i + u * 8.)
			v.ribbon(center.lerp(plate, .51), plate, .43, AMETHYST, a * .64, 1, u)

# 铃口向下颤动。两弧沿同一铃口起伏，缺口随摆锤转动。
func _chime(v, lip:Vector3, axis:Vector3, width:float, beat:float, a:float) -> void:
	var x := axis.cross(Vector3.FORWARD).normalized()
	if x.is_zero_approx():
		x = axis.cross(Vector3.RIGHT).normalized()
	var z := x.cross(axis)
	for i in 2:
		var t := fposmod(beat + .5 * i, 1.)
		var radius := width * (.34 + t * .82)
		var center := lip - axis * (.35 * t * width)
		var prev := center
		for j in 5:
			var angle := (j - 2.) * .604 + beat * .72 + PI * i
			var p := center + (x * cos(angle) + z * sin(angle)) * radius
			if j > 0:
				v.ribbon(prev, p, width * (.129 - .055 * t), CELADON if i else BRASS, a * sin(t * PI), 0, t)
			prev = p

func _tassel_point(lip:Vector3, foot:Vector3, bend:Vector3, t:float, u:float) -> Vector3:
	return lip.lerp(foot, t) + bend * (4. * t * (1. - t) * (.79 + .21 * sin(8. * t - 13. * u)))

func _paw(v, at:Vector3, facing:Vector3, size:float, t:float, a:float) -> void:
	var spread := UP.cross(facing)
	var heel:Vector3 = v.ground(at, .052)
	var ink := Color("653d2c")
	var press := a * smoothstep(.0, .16, t)
	# 宽掌垫、短趾垫压在同一个地平面上，虎爪收起，不再画撕裂的长沟。
	v.ribbon(heel - spread * (.36 * size), heel + spread * (.36 * size), .49 * size, ink, press, 4, t)
	for j in 4:
		var off := j - 1.5
		var toe := heel + (spread * (off * .192) + facing * (.35 - .061 * off * off)) * size
		var ray := (facing + spread * (off * .25)) * size * .147
		v.ribbon(toe - ray, toe + ray, .212 * size, ink, press, 4, t)
	v.puff(heel + facing * (.16 * size) + UP * (.17 * size * t), size * (.59 + .98 * t), DUST, press * _fade(t, .27), 1, t)

func _tiger_call(v, e, u:float) -> void:
	var size:float = .49 if e.studio else .75
	if e.phase == "cast":
		var swing := sin(u * 10.)
		var axis:Vector3 = (UP - e.side * (.64 * swing)).normalized()
		var bell:Vector3 = e.hand - axis * (.46 * size)
		var lip := bell - axis * (.45 * size)
		v.item("bell", bell, axis, size, BRASS, _out(u * 4.))
		if e.studio:
			_strand(v, e.left, e.hand, -UP * e.aim_height * .79, .041, CINNABAR, u, 6, u, 7)
		else:
			v.ribbon(e.left, e.hand, .14, CINNABAR, u, 6, u)
		v.glow(lip, .57 * size, GOLD, u * absf(swing))
		_chime(v, lip, axis, size, u * 1.67, u * .83)
	elif e.phase == "release":
		var a := _fade(u, .52)
		var axis:Vector3 = (UP - e.side * (.64 * sin(10. + 12. * u) * (1. - u))).normalized()
		var bell:Vector3 = e.hand - axis * (.46 * size)
		var lip := bell - axis * (.45 * size)
		v.item("bell", bell, axis, size, BRASS, a)
		_chime(v, lip, axis, size, 1.67 + 2.41 * u, a * .91)
		for i:int in e.points.size():
			var point:Vector3 = e.points[i]
			var facing:Vector3 = point - e.origin
			facing.y = 0.
			facing = e.dir if facing.is_zero_approx() else facing.normalized()
			var side := UP.cross(facing)
			var bend := side * (.62 if i % 2 else -.62) + UP * 1.036
			var pad:float = clampf(Marks.high(e, i, 1.) * .91, .77, 1.02)
			var stamp := point + facing * (.86 * pad)
			if e.studio:
				# 红缨若从右手横过身前，会同时挡住衣领和虎首。改从袖后绕落。
				var flank := signf((point - e.origin).dot(DAIS_X))
				facing = (DAIS_Z + DAIS_X * (.15 * flank)).normalized()
				side = UP.cross(facing)
				bend = (DAIS_X * (.35 * flank) - DAIS_Z * .65 + UP * .095) * e.aim_height
				pad = .43 * e.aim_height
				stamp = point + facing * (.624 * e.aim_height)
			else:
				stamp = v.ground(stamp, .028)
			var clock:float = u - .047 * i
			var head := clampf((clock + .04) * 2.82, .0, 1.)
			var tail := smoothstep(.071, .68, clock)
			var foot := point + UP * .081
			if head > tail:
				var prev := _tassel_point(lip, foot, bend, tail, u)
				for j in 6:
					var t := lerpf(tail, head, (j + 1.) / 6.)
					var p := _tassel_point(lip, foot, bend, t, u)
					v.ribbon(prev, p, size * (.073 + .033 * j), CINNABAR, a, 6, u)
					prev = p
				var knot:Vector3 = _tassel_point(lip, foot, bend, lerpf(tail, head, .83), u)
				v.glow(knot, size * .25, GOLD, a * _fade(head, .79), 1.16)
				v.ribbon(knot, prev + side * (size * .25), size * .089, CINNABAR, a, 6, u)
			var step := clampf((clock - .27) * 2.94, .0, 1.)
			if step > .0:
				_paw(v, stamp, facing, pad, step, a)

func _breath(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var air := sin(PI * (.045 + .955 * u))
	if e.trigger == "regen" and not e.studio:
		var heart:Vector3 = e.pos + UP * (1.17 + air * .07) + e.dir * .27
		var vein:Vector3 = (UP + e.side * .46 - e.dir * .19).normalized()
		var stem:Vector3 = heart + e.side * .28 - UP * .16
		var fold := smoothstep(.26, .86, u)
		var seed := (stem + vein * .37).lerp(heart, fold) + UP * (.16 * air)
		v.item("leaf", stem, vein, .73, JADE, air * .86, u * .89)
		v.ribbon(stem - vein * .31, seed, .11, JADE, air, 2, u)
		v.glow(seed, .19 + .093 * fold, CELADON, air)
		return
	var chest:Vector3 = e.pos + UP * (1.12 + air * .39) + e.dir * .44
	for s:float in [-1., 1.]:
		var stem:Vector3 = chest + PAGE_X * s * (.16 + .29 * air)
		var vein := (PAGE_Y + PAGE_X * s * air).normalized()
		_piece(v, "leaf", stem, vein, PAGE_FACE, Vector3(1.44, 1., .94), JADE, air)
		var dew:Vector3 = (stem + vein * .43).lerp(e.left, smoothstep(.43, .92, u))
		v.ribbon(stem - vein * .34, stem + vein * .39, .14, JADE, air, 0, u)
		v.glow(dew, .31, CELADON, air)
	v.puff(chest, .84, JADE, air * .48, 1, u)

func _orchard(v, e, u:float) -> void:
	if e.phase == "cast":
		if e.studio:
			var grip:Vector3 = e.hand
			v = _group(v, e, grip, grip, .34)
		var tip:Vector3 = e.hand + e.dir * .48 + UP * (.48 - u * .66)
		v.item("bottle", e.hand, tip - e.hand, 1.07, JADE, _out(u * 5.))
		v.ribbon(tip, tip - UP * (1.14 * u), .25, GOLD, u, 2, u)
		for i in 5:
			var d := _turn(e, i * 1.26 + u * 1.86)
			var leaf:Vector3 = tip + d * (1.4 - u) + UP * (.54 - .55 * u)
			v.item("leaf", leaf, d + UP * .24, .61, JADE, _out(u * 3.), i + u)
	elif e.phase == "release":
		var a := _fade(u, .63)
		var root:Vector3 = e.origin + UP * .16
		var fountain := root + UP * (2.68 - 1.79 * u)
		if e.studio:
			v = _group(v, e, e.origin, _dais(e, .0, .0, -.25), .402)
			# 壶嘴从右手一侧斜向莲心，避开额头。枝梢分别长在两边。
			fountain += -DAIS_X * 1.53 + DAIS_Z * .86
		v.item("bottle", fountain + UP * .4, e.dir * .28 - UP, 1.23, JADE, _fade(u * 1.67, .31))
		if e.studio:
			_strand(v, fountain, root, -UP * .46, .37, GOLD, _fade(u * 1.65, .27), 2, u, 5)
		else:
			v.ribbon(fountain, root, .73, GOLD, _fade(u * 1.65, .27), 2, u)
		v.puff(root, 1.97, CELADON, a * .51, 2, u)
		for i in 5:
			var t := clampf((u + .071 - i * .018) * 1.26, 0., 1.)
			var d := _turn(e, i * TAU / 5. + e.seed + .18 * sin(i * 2.7))
			var left := UP.cross(d) * (-1. if i % 2 else 1.)
			var trunk:Vector3 = v.ground(root + d * (e.r * (.29 + .057 * sin(i * 2.14)) * _out(t * 3.6)), .19)
			var arm := (d + left * .36).normalized()
			var end:Vector3 = v.ground(root + arm * (e.r * (.26 + .49 * _out((t - .13) * 1.97))), .25)
			var spur:Vector3 = v.ground(trunk + (d - left * .82) * (e.r * .19 * _out((t - .14) * 2.53)), .23)
			var growth := smoothstep(.087, .27, t)
			if e.studio:
				var flank := -1. if i % 2 == 0 else 1.
				var row := float(i >> 1)
				d = DAIS_X * flank
				left = DAIS_Z * (1. if i < 2 else -1.)
				arm = (d + left * .46).normalized()
				trunk = root + (d * (1.22 + .21 * row) + DAIS_Z * (.91 - row * .95)) * _out(t * 3.6)
				end = trunk + (d * .61 + left * .29) * _out((t - .13) * 1.97)
				spur = trunk + (d * .27 - left * .36) * _out((t - .14) * 2.53)
			_strand(v, root, trunk, left * .94 + UP * .11, .51, GOLD, a * .78, 4, t, 3)
			_strand(v, trunk, end, d * .68 + UP * .21, .39, JADE, a * growth, 4, t, 3)
			v.ribbon(trunk, spur, .27, JADE, a * growth, 4, t)
			var stem := (1.21 + .19 * i) if e.studio else 2.15
			v.item("bamboo", spur + UP * ((.41 * stem if e.studio else .73) * growth), UP - left * .68, stem, JADE, growth * a, i)
			v.item("leaf", end + UP * .22, arm + UP * .52, .91 if e.studio else 1.52, JADE, a * growth, u * 1.65)
			v.item("lotus", trunk + UP * (.21 * growth), arm, (.92 if e.studio else 1.51) * growth, Color("ffa488"), growth * a)
			v.puff(trunk + UP * .19, 1.84, JADE, a * growth * .66, 1, t)
			v.glow(end + UP * .37, 1.07, IVORY, growth * a)
			for j in 2:
				var bloom := _out((t - .16 - j * .074) * 1.27)
				var p := (trunk if j == 0 else spur) + UP * (sin(PI * bloom) * 1.54 + .54) - left * (bloom * 1.29)
				if e.studio:
					p = (trunk if j == 0 else spur) + UP * (sin(PI * bloom) * (1.31 + .18 * i) + .51)
					p += d * (.41 * sin(PI * bloom)) - left * (bloom * .57)
				v.item("petal", p, d + UP * cos(6. * bloom), .65 if e.studio else 1.04, Color("ffb088"), growth * a, bloom * TAU + i)

# 金大坚 · 磨镜、药箭与连弩
func _mirror(v, e, u:float) -> void:
	var mirror:Vector3 = e.left + UP * .36 + e.dir * .36
	var source := mirror + UP * 4.58 + Vector3(-1.44, 0., -.65)
	var focus:Vector3 = e.target + UP * 1.24
	if e.studio:
		# 入射光从持卷手外侧照进来，折往台前。两段光路仍以镜面法线平分。
		v = _group(v, e, mirror, _dais(e, -.892, .846, .091), .424)
		source = v.local(_dais(e, -1.173, 1.633, .397))
		focus = v.local(_dais(e, -.803, .183, .597))
	var normal := (mirror.direction_to(source) + mirror.direction_to(focus)).normalized()
	if e.studio:
		var axis := UP.lerp(normal, _out(u)).normalized() if e.phase == "cast" else normal
		var rim := mirror + (DAIS_X + UP * .29).slide(axis).normalized() * .546
		var thread := _out(u * 3.3) if e.phase == "cast" else _fade(u, .26)
		_strand(v, v.local(e.left), rim, -UP * .235, .057, AZURE, thread * .75, 6, u)
	if e.phase == "cast":
		var tilt:Vector3 = UP.lerp(normal, _out(u))
		var tangent:Vector3 = tilt.cross(e.side)
		_piece(v, "shield", mirror, tangent, tilt, Vector3(1.16, .44, 1.16), SILVER, _out(u * 5.))
		v.ribbon(source, mirror, .23, IVORY, u, 0, u)
		v.glow(mirror + tilt * .14, .26 + .43 * u, SILVER, u, 1.22)
	elif e.phase == "release":
		var a := _fade(u, .24)
		var burn := _fade(u * 1.86, .17)
		if e.studio:
			burn = _fade(u * 1.275, .32)
		_piece(v, "shield", mirror, normal.cross(e.side), normal, Vector3(1.16, .44, 1.16), SILVER, a)
		v.ribbon(source, mirror, .26, IVORY, burn * .62, 0, u)
		v.glow(mirror + normal * .14, .74 if e.studio else .94, SILVER, burn, 1.3)
		v.line(mirror, focus, .046 if e.studio else .073, SILVER, burn, 1.48)
		v.ribbon(mirror, focus, .298 if e.studio else .45, AZURE, burn * .91, 0, u)
		v.glow(focus, 1.28, SILVER, a, 1.56)
		var width:float = (.633 if e.studio else e.r) * (.51 + .47 * _out(u * 4.))
		for s:float in [-1., 1.]:
			v.line(focus + PAGE_X * width * s, focus, .071, IVORY, burn, 1.21)
		for i in 7:
			var d := _turn(e, i * TAU / 7. + e.seed)
			var point:Vector3 = focus + d * (width * (.64 + .22 * sin(7.1 * i))) + UP * ((.287 if e.studio else .71) * sin(i * 2.9 + u * 2.))
			v.ribbon(focus.lerp(point, .53 + u * .41), point, .19, AZURE, burn, 0, u)
			v.glow(point, .18 + .29 * absf(cos(i + u * 5.)), SILVER, a)

func _warhead(v, p:Vector3, heading:Vector3, a:float, u:float) -> void:
	var d := heading.normalized()
	v.item("arrow", p, d, 1.85, BRASS, a, u * 6.)
	_piece(v, "drum", p - d * .16, d, UP, Vector3(.41, .41, .78), CINNABAR, a)
	# 铜箍与导向尾羽随箭身滚转，近乎竖直时也有稳定的周向基准。
	var right := d.cross(Vector3.FORWARD if absf(d.y) > .97 else UP).normalized()
	for j in 3:
		var ray := right.rotated(d, j * TAU / 3. + u * 6.)
		_piece(v, "feather", p - d * .64 + ray * .142, -d + ray * .33, ray.cross(d), Vector3(.61, .39, .43), CINNABAR, a)
	v.line(p + d * .37, p + d * .89, .062, IVORY, a, 1.26)
	v.ribbon(p - d * .57, p - d * 1.79, .45, EMBER, a, 3, u)
	v.line(p - d * .55, p - d * 1.19, .093, IVORY, a)

func _rocket(v, e, u:float) -> void:
	var tip:Vector3 = e.target + UP * .09
	var rise:float = minf(5.5, 2.41 + e.origin.distance_to(e.target) * .24)
	var socket:Vector3 = e.origin + UP * 1.21 + e.dir * .56
	if e.phase == "cast":
		var f := u * u
		var launch:Vector3 = e.hand.lerp(socket, smoothstep(.08, .55, u))
		var p := launch.lerp(tip, f) + UP * (4. * rise * f * (1. - f))
		var heading := (tip - launch + UP * (4. * rise * (1. - 2. * f))).normalized()
		_warhead(v, p - heading * lerpf(.19, .925, _out(u * 3.)), heading, _out(u * 6.), u)
		# 炮烟沿已走过的抛物线弯曲，不让末段的直尾迹横穿弹道。
		var previous := p - heading * 1.83
		for j in 3:
			var z := f - (.099 + .094 * j)
			if z <= .0: break
			var old := socket.lerp(tip, z) + UP * (4. * rise * z * (1. - z))
			if (previous - old).dot(heading) < .0: continue
			v.ribbon(previous, old, .47 + .26 * j, DUST, .43 - .106 * j, 1, u)
			previous = old
		v.puff(p - heading * 2.29, .93 + u * .31, DUST, _out(u * 2.), 1, u)
		v.glow(tip, .24 + .52 * u, EMBER, u)
	elif e.phase == "release":
		var a := _fade(u, .41)
		var fan := _out(u * 3.4)
		# 接地时的入射角与投射末端切线一致，不能换成预设的固定斜角。
		var d := (tip - socket - UP * (4. * rise)).normalized()
		var tail := tip - d * 2.39
		var curl:Vector3 = tail - d * .96 + e.side * (.35 + u * 1.47)
		_warhead(v, tip - d * (.925 - .38 * fan), d, _fade(u * 3.1, .16), 1. + u * .29)
		v.ribbon(tip, tail, 1.17 + .57 * u, Color("695442"), a * .71, 1, u)
		v.ribbon(tail, curl, .76 + .76 * u, DUST, a * .47, 1, u)
		v.puff(tip + UP * .36, 1.23 + .94 * fan, EMBER, _fade(u * 1.8, .23), 3, u)
		v.glow(tip + UP * .45, 1.79, IVORY, _fade(u * 3.3), 1.44)
		for i in 6:
			var radial := _turn(e, i * TAU / 6. + e.seed)
			var point:Vector3 = v.ground(tip + radial * e.r * (.14 + fan * (.6 + .14 * sin(i * 2.1))), .11)
			var lift := UP * (sin(u * PI) * (1.31 + .29 * i))
			var shard := point + lift
			v.ribbon(tip.lerp(shard, .43 * fan), shard, .23 + .09 * sin(i), EMBER, a, 3, u)
			v.glow(shard, .31, GOLD, a, 1.34)
			v.puff(point + UP * (u * .62), 1.46, EARTH, a * .61, 1, u)
			if i % 2 == 0:
				v.item("link", shard, radial, .59, BRASS, a, 11. * u + i)

func _gears(v, e, u:float) -> void:
	var hand:Vector3 = e.hand
	if e.studio:
		v = _group(v, e, e.target, _dais(e, -.638, .105, .061), .346)
		hand = v.local(hand)
	if e.phase == "cast":
		for s:float in [-1., 1.]:
			var h := 1.83 - 1.51 * u * u
			var p:Vector3 = e.target + e.side * (s * (1.5 - .79 * u)) + UP * h
			if not e.studio: p = v.ground(p, h)
			v.item("gear", p, _turn(e, s * (u - 1.) * 3.91 + (.164 if s < 0. else .0)), 1.53, STEEL, _out(u * 4.))
			v.line(hand, p, .058, AZURE, u * .61)
	elif e.phase == "release":
		var rise := _out(e.age * 4.4)
		var a := _fade(u, .92)
		var speed:float = e.age * 3.74
		var head:Vector3 = e.target + UP * (.32 - .09 * rise)
		var gear_size:float = minf(1.55, e.r * .26)
		if e.studio:
			gear_size = .78
		for s:float in [-1., 1.]:
			var hub:Vector3 = head + e.side * s * gear_size * .453
			v.item("gear", hub, _turn(e, s * speed + (.164 if s < 0. else .0)), gear_size, STEEL, a)
			v.item("coin", hub + UP * .15, e.side, gear_size * .27, GOLD, a)
		for i in 4:
			var d := _turn(e, PI * .5 * i + .61)
			var axis := UP.cross(d)
			var start := head + d * .83
			var end:Vector3 = v.ground(e.target + d * e.r * (.35 + .49 * rise), .21)
			if e.studio:
				end = v.ground(e.target + d * (.89 + .56 * rise), .21)
			var slide := .5 - .5 * cos(speed * 2. + PI * (i % 2))
			var carriage := start.lerp(end, .15 + .79 * slide)
			_rod(v, start, end, .154, STEEL, a)
			v.ribbon(start + UP * .086, end + UP * .086, .18, AZURE, a * .58, 0, u)
			v.item("gear", carriage, _turn(e, -speed + i), .81 if e.studio else 1.33, BRASS, a)
			_piece(v, "dao", carriage + UP * .16, axis + d * .23, UP - d * .43, Vector3(3.14, 2.32, 1.91), SILVER, a)
			v.line(carriage - axis * .57 + UP * .17, carriage + axis * .8 + UP * .17, .066, AZURE, a * (.32 + .66 * sin(slide * PI)))
			var scrape := smoothstep(.86, 1., slide)
			if scrape > 0.:
				v.glow(carriage + UP * .31, .53, GOLD, scrape * a)
				v.line(carriage, carriage - d * .57 + axis * .42 + UP * (.34 + .28 * scrape), .044, IVORY, scrape * a)
		if rise < 1.:
			v.puff(head, 2.91, DUST, 1. - rise, 1, u)

# 演武台把弩床斜立在卷轴下方。机头指向台前，齿轮和五支弩矢都沿床面的法线入榫。
func _bench_rearm(v, e, u:float) -> void:
	var casting:bool = e.phase == "cast"
	var a := _out(u * 4.) if casting else _fade(u, .73)
	var lift := _out(u * 1.34) if casting else 1. - smoothstep(.68, .99, u)
	var fit := .0 if casting else _out(u * 3.3)
	var pull := .0 if casting else smoothstep(.21, .61, u)
	var bed := _dais(e, -.811, .714 + .093 * lift, .173)
	var tools := _group(v, e, Vector3.ZERO, bed, .213)
	var top := (DAIS_Z * .754 + UP * .656).normalized()
	var rail := (DAIS_X.cross(top) * .744 - DAIS_X * .668).normalized()
	var axle := top.cross(rail)
	var nose := rail * .89 + top * .11
	var notch := rail * (.67 - 1.31 * pull) + top * .23
	var heel := -rail * 1.08 + top * .095
	_piece(tools, "tablet", Vector3.ZERO, rail, top, Vector3(1.93, 2.35, 2.54), BRASS, a)
	_rod(tools, heel, nose, .145, STEEL, a)
	var lead := heel.lerp(notch, pull)
	_strand(tools, tools.local(e.left), lead, -UP * (.65 - .45 * pull), .084, GOLD.lerp(EMBER, pull), a * .83, 6, u)
	for s:float in [-1., 1.]:
		var gap := 1.63 - .56 * u if casting else 1.07 - .55 * fit
		var spin := u * 4. if casting else 4. + pull * 6.32
		var hub := axle * (s * gap) + top * (.194 + .258 * (1. - fit))
		var tooth := rail.rotated(top, s * spin)
		_piece(tools, "gear", hub, tooth, top, Vector3.ONE * 1.07, GOLD, a)
		_piece(tools, "coin", hub + top * .108, tooth, top, Vector3(.323, .56, .323), STEEL, a)
		if casting:
			tools.ribbon(heel, hub, .09, GOLD, a * u, 6, u)
			continue
		var elbow := nose + axle * s * (.47 + .67 * fit) + rail * .32
		var tip := elbow + axle * s * (.49 + .37 * fit) - rail * (.44 + .39 * pull)
		_rod(tools, nose, elbow, .18, BRASS, a)
		_rod(tools, elbow, tip, .137, STEEL, a)
		_piece(tools, "coin", elbow + top * .085, rail, top, Vector3.ONE * .39, GOLD, a)
		tools.line(notch, tip, .049, IVORY, fit * a)
		tools.ribbon(nose, elbow, .23, GOLD, fit * a, 0, u)
		tools.glow(tip, .37, GOLD, fit * a)
	if casting:
		return
	tools.glow(nose, .58, IVORY, a * fit, 1.19)
	for i in 5:
		var seat := _out((u - .18 - i * .077) * 4.27)
		var width := (i - 2) * (.592 - .43 * seat)
		var channel := top * (.33 + (1.17 + .16 * sin(i * 2.)) * (1. - seat)) + axle * width
		var aim := (rail + top * (.34 * (1. - seat))).normalized()
		var bolt := channel + rail * .29
		_piece(tools, "bolt", bolt, aim, top, Vector3(2.85, 2.85, 1.94), SILVER, a)
		tools.ribbon(bolt - aim * .91, bolt + aim * .76, .124, GOLD, a * .68, 0, u)
		tools.glow(bolt + aim * .96, .28, IVORY, (.63 + .37 * seat) * a)

func _rearm(v, e, u:float) -> void:
	if e.studio:
		_bench_rearm(v, e, u)
		return
	# 弩床先抬至肩上，装配结束再沿原轴收回手中。
	var build:float = _out(u * 1.34) if e.phase == "cast" else 1. - smoothstep(.68, .99, u)
	var plank:Vector3 = e.hand + e.dir * (.48 + .37 * build) + UP * (1.46 * build)
	var chassis:Vector3 = (e.dir + UP * .16).normalized()
	var axle:Vector3 = e.side
	if e.phase == "cast":
		_piece(v, "tablet", plank, chassis, UP, Vector3(1.93, 2.35, 2.54), BRASS, _out(u * 4.))
		for s:float in [-1., 1.]:
			var hub := plank + axle * s * (1.81 - .74 * u) + UP * (.94 - .61 * u)
			# 齿轮末端与装配后的轴线一致，旋转时不再翻过机匣。
			var radial := _turn(e, u * s * 4.)
			_piece(v, "gear", hub, radial, UP, Vector3.ONE * 1.07, GOLD, _out(u * 3.))
			v.ribbon(e.left, hub, .14, GOLD, u, 6, u)
	elif e.phase == "release":
		var a := _fade(u, .73)
		var refit := _out(u * 3.3)
		var draw_back := smoothstep(.21, .61, u)
		_piece(v, "tablet", plank, chassis, UP, Vector3(1.93, 2.35, 2.54), BRASS, a)
		var notch := plank + chassis * (.67 - 1.31 * draw_back) + UP * .23
		var nose := plank + chassis * .89 + UP * .11
		v.ribbon(e.hand, plank - chassis * .76, .37, GOLD, a * .79, 0, u)
		v.glow(nose, .71, IVORY, a * refit, 1.19)
		for s:float in [-1., 1.]:
			var hub := plank + axle * s * (1.07 - .55 * refit) + UP * (.33 - .14 * refit)
			_piece(v, "gear", hub, _turn(e, s * (4. + draw_back * 6.32)), UP, Vector3.ONE * 1.07, GOLD, a)
			var elbow := nose + axle * s * (.47 + .67 * refit) + chassis * .32
			var tip := elbow + axle * s * (.49 + .37 * refit) - chassis * (.44 + .39 * draw_back)
			_rod(v, nose, elbow, .18, BRASS, a)
			_rod(v, elbow, tip, .137, STEEL, a)
			v.item("coin", elbow + UP * .08, axle, .39, GOLD, a)
			v.line(notch, tip, .049, IVORY, refit * a)
			v.ribbon(nose, elbow, .26, GOLD, refit * a, 0, u)
			v.glow(tip, .47, GOLD, refit * a)
		for i in 5:
			var seat := _out((u - .18 - i * .077) * 4.27)
			var y := .31 + (1.29 + .21 * sin(i * 2.)) * (1. - seat)
			var channel := plank + UP * y + axle * ((i - 2) * (.68 - .54 * seat))
			var aim := (chassis + UP * (.34 * (1. - seat))).normalized()
			var ready := a * smoothstep(.017 + .028 * i, .157 + .028 * i, u)
			var lock := .054 * sin(seat * TAU * 1.5) * seat * seat
			channel += UP * lock - chassis * (.23 * draw_back * seat)
			_piece(v, "bolt", channel + chassis * .29, aim, UP, Vector3(3.24, 3.24, 1.94), SILVER, ready)
			v.ribbon(channel - aim * .58, channel + aim * .92, .19, GOLD, ready * .83, 0, u)
			v.glow(channel + chassis * .29 + aim * .96, .34, IVORY, (.63 + .37 * seat) * ready)
		v.ribbon(e.left, notch, .18, EMBER, a * draw_back, 6, u)

# 侯健 · 囊袋、布结与木桩
func _pouch(v, p:Vector3, seam:Vector3, size:float, a:float) -> void:
	_piece(v, "bottle", p, seam, UP, Vector3(1.02, 1.02, .73) * size, AMETHYST, a)
	var knot := p + seam.normalized() * (.23 * size)
	_piece(v, "link", knot, Vector3.RIGHT, seam, Vector3(.32, .29, .35) * size, GOLD, a)
	v.ribbon(knot, knot + Vector3(.29, .16, -.18) * size, .15 * size, AMETHYST, a, 6, .36)

func _sachet(v, e, u:float) -> void:
	if e.phase == "cast":
		var seam:Vector3 = UP + e.side * (.97 - u)
		var p:Vector3 = e.hand + e.dir * (.17 + .24 * u)
		var palm:Vector3 = e.left
		if e.studio:
			v = _group(v, e, e.hand, e.hand, .365)
			palm = v.local(e.left)
			p = e.hand - UP * .784 - DAIS_X * (.29 + .11 * u)
			v.ribbon(e.hand, p + seam.normalized() * .253, .051, GOLD, _out(u * 4.), 6, u)
		_pouch(v, p, seam, 1.1, _out(u * 4.))
		if e.studio:
			_strand(v, palm, p + seam.normalized() * .253, -UP * .41, .066, LILAC, u, 6, u)
		else:
			v.ribbon(palm, p + seam * .23, .12, LILAC, u, 6, u)
		v.item("needle", palm + e.side * (.46 * u), e.side, .81, SILVER, _out(u * 3.))
	elif e.phase == "release":
		var a := _fade(u, .43)
		if e.studio:
			v.puff(e.hand - (UP * .28 + DAIS_X * .092) * e.aim_height, .289, AMETHYST, _fade(u * 2.8, .14), 1, u)
		else:
			v.puff(e.hand + e.dir * .31, .79, AMETHYST, _fade(u * 2.8, .14), 1, u)
		# 判定从点选处起跳。无可见首目标时不凭空画出药粉或一段跨图的飞线。
		if e.points.is_empty():
			for s:float in [-1., 1.]:
				var knot:Vector3 = e.hand + e.side * s * (.36 + .21 * u) + UP * (.37 - .86 * u)
				v.ribbon(e.hand, knot, .13, AMETHYST, a, 6, u)
				v.item("needle", knot, e.side * s - UP * u, .58, SILVER, a)
			return
		var prev:Vector3 = e.target + UP * .96
		if e.studio:
			# 示范三跳沿台前错列。药囊起伏在腰下，手上的刀与药粉分层。
			v = _group(v, e, e.target, _dais(e, -.931, .0, .016), .375)
		for i:int in e.points.size():
			var p:Vector3 = e.points[i] + UP * Marks.high(e, i, .97)
			if e.studio:
				p = v.local(_dais(e, -.931 + .843 * i, .364 + .037 * (i % 2), .016 + .36 * (i % 2)))
			var t := clampf((u - i * .037) * 1.19, 0., 1.)
			var strength := Marks.strength(e, i)
			var span := prev.distance_squared_to(p)
			if span > .12 and span < 121.:
				var bend := UP * (.57 + .49 * strength) + UP.cross(p - prev) * .072
				_strand(v, prev, p, bend, .27, LILAC, a * .91, 6, t)
				var flip := _out(t * 2.06)
				var position := prev.lerp(p, flip) + bend * (4. * flip * (1. - flip))
				_pouch(v, position, UP * cos(flip * TAU) + e.side * sin(flip * TAU), 1.12 * strength, a * (1. - .61 * flip))
			v.puff(p + UP * (.46 * t), strength * (1.13 + 1.43 * _out(t * 2.8)), AMETHYST, a * .84, 1, t)
			v.glow(p, .71 * strength, LILAC, a * .73)
			for s:float in [-1., 1.]:
				var end:Vector3 = p + e.side * s * (.29 + .96 * _out(t)) + UP * (.93 * sin(t * PI))
				v.ribbon(p.lerp(end, t * .71), end, .13, GOLD, a * strength, 6, t)
			prev = p

# 人物志的祈福布条呈两端高、中央低的垂链。双手牵引两端，回线绕到背后。
func _hanging_prayers(v, e, u:float) -> void:
	var a := _fade(u, .56)
	var scale_ratio:float = e.aim_height / .91
	var prev:Vector3 = e.hand
	var first := Vector3.ZERO
	for i in 7:
		var t := _out((u + .09 - i * .018) * 2.63)
		var slot := (i - 3.) / 3.
		var x := slot * (.46 + .54 * t) - .042
		var height := .523 + t * (.153 + .667 * slot * slot + .076 * sin(i * 2.6 + 7. * u))
		var flag := _dais(e, x, height, .51 - .71 * slot * slot)
		var wave := sin(i + 6. * u)
		var fall := (DAIS_X * (.086 * wave + .056 * slot) - UP * (.344 + .042 * cos(i + 8. * u)) - DAIS_Z * .074) * scale_ratio
		if i == 0:
			first = flag
		_strand(v, prev, flag, -UP * (.176 if i == 0 else .083) * scale_ratio, .041 * scale_ratio, GOLD if i % 2 else JADE, a * .82, 6, u, 3)
		v.ribbon(flag, flag + fall, .145 * scale_ratio, CELADON if i % 2 else JADE, a, 6, u)
		_piece(v, "paper", flag + fall * .48, fall, DAIS_Z + DAIS_X * (.41 * wave), Vector3(.428, .326, .389) * scale_ratio, JADE, a)
		v.glow(flag + UP * (.076 * u), .15 * scale_ratio, CELADON, a * t)
		prev = flag
	var sag := minf(.652 * scale_ratio, minf(first.y, prev.y) * .63)
	_strand(v, prev, first, -DAIS_Z * (.79 * scale_ratio) - UP * sag, .04 * scale_ratio, GOLD, a, 6, u, 8)
	_strand(v, e.left, prev, (-DAIS_Z * .257 - UP * .527) * scale_ratio, .035 * scale_ratio, JADE, a * .76, 6, u, 6)

func _prayer(v, e, u:float) -> void:
	if e.phase == "cast":
		var loom:Vector3 = e.hand.lerp(e.left, .5) + e.dir * .34
		if e.studio:
			var center:Vector3 = e.hand.lerp(e.left, .5) - UP * (.397 * e.aim_height)
			center.y = maxf(center.y, .39 * e.aim_height)
			v = _group(v, e, loom, center, .397)
			v.ribbon(v.local(e.hand), loom + e.side * .66, .057, GOLD, u, 6, u)
			v.ribbon(v.local(e.left), loom - e.side * .66, .057, JADE, u, 6, u)
		var shuttle:Vector3 = loom + e.side * (.61 * cos(PI * 3. * u))
		v.item("needle", shuttle, e.side, .92, GOLD, _out(u * 4.))
		for i in 4:
			var p:Vector3 = loom + UP * (.14 * (i - 1.5))
			v.ribbon(p - e.side * .66, p + e.side * .66, .118, JADE if i % 2 else IVORY, _out(u * 3.), 6, u)
		v.glow(shuttle, .39, CELADON, u)
	elif e.phase == "release":
		if e.studio:
			_hanging_prayers(v, e, u)
			return
		var a := _fade(u, .56)
		var prev:Vector3 = e.hand
		var anchor:Vector3 = e.left
		# 梭线逐点高低交替，行至末端后再把最后一缕系回第一面布条。
		for i in 7:
			var d := _turn(e, i * TAU / 7. + .41 * u)
			var t := _out((u + .09 - i * .018) * 2.63)
			var rim:Vector3 = v.ground(e.origin + d * e.r * (.14 + .69 * t), .34)
			var flag := rim + UP * (.55 + 1.35 * t + .39 * sin(i * 2.6 + 7. * u))
			var tail := flag + UP.cross(d) * (.74 + .39 * t) - UP * (.61 + .31 * sin(i + 8. * u))
			_strand(v, prev, flag, -UP * .51, .19, GOLD if i % 2 else JADE, a * .82, 6, u, 3)
			if i == 0:
				anchor = flag
			v.ribbon(flag, tail, .64, CELADON if i % 2 else JADE, a, 6, u)
			v.item("paper", flag.lerp(tail, .45), tail - flag, 1.37, JADE, a, sin(i + 6. * u) * .69)
			v.glow(flag + UP * (u * .81), .46, CELADON, a * t)
			prev = flag
		_strand(v, prev, anchor, -UP * .51, .19, GOLD, a, 6, u, 3)
		v.ribbon(e.left, prev, .21, JADE, a * .76, 6, u)

func _knot(v, e, u:float) -> void:
	if e.phase == "cast":
		var crossing:Vector3 = e.hand.lerp(e.left, .5) + e.dir * .4
		for s:float in [-1., 1.]:
			var end:Vector3 = crossing + e.side * (.54 * s) + UP * (.47 - .94 * u) * s
			v.item("needle", end, end - crossing, 1.17, SILVER, _out(u * 4.))
			v.ribbon(crossing - (end - crossing), end, .17, AMETHYST, u, 6, u)
		v.puff(crossing, .72, INK, u, 4, u)
	elif e.phase == "release":
		var a := _fade(u, .68)
		var pull := _out(u * 2.12)
		var c:Vector3 = e.target + UP * (.41 + .51 * pull)
		var width:float = e.r * (.89 - .37 * pull)
		var previous:Vector3 = c + UP * .32
		# 绳结的交叉点分别从上下穿过，贴近低视角也能看清前后的线股。
		for i in 24:
			var theta := TAU * (i + 1.) / 24.
			var p:Vector3 = c + e.side * (width * sin(theta)) + e.dir * (width * .54 * sin(theta * 2.))
			p += UP * (.32 * cos(theta) + .27 * sin(3. * theta))
			v.ribbon(previous, p, .37, AMETHYST if i < 12 else Color("78418e"), a, 6, u)
			if i % 4 == 1:
				v.line(previous, p, .051, LILAC, a)
			previous = p
		for s:float in [-1., 1.]:
			var p:Vector3 = c + e.side * s * width * (1. - 1.23 * pull) + UP * (.24 * s)
			v.item("needle", p, -e.side * s + UP * .18, 1.41, SILVER, a)
			v.ribbon(c - e.dir * width * .92 + e.side * s * width * .74, p, .22, AMETHYST, a, 6, u)
		v.puff(c, 1.87 + pull, INK, a * .71, 1, u)
		v.glow(c + UP * .42, .76, LILAC, a)

const EYE_LEVEL := 2.09

func _watcher(v, e, u:float) -> void:
	var forward:Vector3 = e.dir
	if e.studio:
		# 安桩时目标是桩位，开火时原点才是桩位。两相都从同一处台面起算。
		var pole:Vector3 = e.origin if e.phase == "fire" else e.target
		var socket:Vector3 = v.ground(Vector3.ZERO) + (DAIS_Z * .026 - DAIS_X * .858) * (e.aim_height / .91)
		v = _group(v, e, pole, socket, .322)
		forward = (DAIS_Z - DAIS_X * .293).normalized()
	if e.phase == "cast":
		var peg:Vector3 = e.target + UP * (3.26 - 1.98 * u * u)
		if e.studio:
			peg = e.target + UP * (2.377 - 1.097 * u * u)
		_rod(v, peg - UP * 1.22, peg + UP * 1.22, .49, BRASS, _out(u * 4.))
		for s:float in [-1., 1.]:
			if e.studio:
				var needle := peg + UP * .73 - DAIS_X * (s * (.643 - .213 * u))
				var grip:Vector3 = v.local(e.left if s < 0. else e.hand)
				v.item("needle", needle, -DAIS_X * s + UP * .33, 1.42, SILVER, _out(u * 3.))
				_strand(v, grip, needle, -UP * .47, .092, CINNABAR, u, 6, u)
				continue
			var tip:Vector3 = peg + UP * .73 + e.side * s * (.96 - .53 * u)
			v.item("needle", tip, e.side * s + UP * .33, 1.42, SILVER, _out(u * 3.))
			v.ribbon(e.left if s < 0. else e.hand, tip, .13, CINNABAR, u, 6, u)
	elif e.phase == "release":
		var a := 1. - smoothstep(e.duration - .34, e.duration, e.age)
		var assemble := _out(e.age * 2.86)
		var t:float = e.age
		var foot:Vector3 = e.target + UP * (.04 - .58 * (1. - a))
		var last := float(e.fx.get("_last_fire_age", -1.))
		var recoil := 1. - smoothstep(.0, .21, t - last) if last >= .0 else .0
		# 桩体取战斗层最近一次真实射向，开火时眼眶收缩，机头沿射轴后坐。
		var face:Vector3 = (forward + UP * .59).normalized()
		var crossbar := UP.cross(face).normalized()
		var brow := face.cross(crossbar)
		var center := foot + UP * EYE_LEVEL - face * (.14 * recoil)
		_rod(v, foot, center + UP * .43, .49, BRASS, a)
		_piece(v, "gear", foot + UP * .11, face, UP, Vector3(1.36, 1.25, 1.36), STEEL, a)
		for i in 3:
			var leg:Vector3 = foot + v.axis(TAU * i / 3. + .4) * .84
			_rod(v, foot + UP * .81, leg, .128, EARTH, a)
		_piece(v, "drum", center, face, UP, Vector3(1.56, 1.4, .62), CINNABAR, a)
		var pupil := center + face * .36
		var slit := .47 * assemble * (.93 + .07 * sin(t * 4.67) - .54 * recoil)
		for s:float in [-1., 1.]:
			var tip := pupil + crossbar * s * (1.15 - .23 * assemble)
			var apex := pupil + brow * slit * s
			v.item("needle", tip, crossbar * s - UP * (.55 * s * (1. - assemble)), .89, SILVER, a)
			v.ribbon(apex, tip, .21, EMBER, a, 6, u)
			v.ribbon(apex, pupil - crossbar * s * (.92 + .23 * (1. - assemble)), .21, EMBER, a, 6, u)
			v.ribbon(tip, foot + UP * 1.19 + crossbar * s * (.46 + .17 * sin(4.8 * t)), .16, CINNABAR, a, 6, u)
		v.glow(pupil + face * .03, .87 + .29 * recoil, EMBER, .92 * a, 1.1)
		v.line(pupil - brow * slit * .8, pupil + brow * slit * .8, .21 - .103 * assemble, IVORY, a)
		if assemble < 1.:
			v.puff(foot + UP * .19, 1.74 + assemble, DUST, 1. - assemble, 1, assemble)
			v.burst(foot, UP, 1.46, EARTH, assemble, 5, 3)
	elif e.phase == "fire":
		var recoil := 1. - smoothstep(.0, .21, e.age)
		var eye:Vector3 = e.origin + UP * (EYE_LEVEL + .04) + (forward + UP * .59).normalized() * (.36 - .14 * recoil)
		var hit:Vector3 = e.target + UP * e.aim_height
		if e.studio:
			hit = e.origin - DAIS_X * .927 + DAIS_Z * 1.74 + UP * .91
		var a := _fade(u, .33)
		var d := eye.direction_to(hit)
		# 火线随结算立刻点亮。针锋已经到达，回振只在针尾发生。
		var puncture := hit - d * (.14 * (1. - _out(u * 5.)))
		var shaft:Vector3 = (d + e.side * (.13 * sin(u * 27.) * exp(-4.7 * u))).normalized()
		v.glow(eye + d * .39, .97, IVORY, _fade(u * 2.14), 1.35)
		v.line(eye.lerp(hit, .73 * u), hit, .068, EMBER, a, 1.3)
		v.ribbon(eye.lerp(hit, .51 * u), puncture, .23, CINNABAR, a, 6, u)
		v.item("needle", puncture - shaft * .54, shaft, 1.31, SILVER, a)
		v.glow(hit, .67, EMBER, a)
		v.burst(hit, d, .72, EMBER, u, 3, 0)

# 陶宗旺 · 铁锹、翻土与龟甲
func _spade(v, grip:Vector3, shaft:Vector3, face:Vector3, a:float) -> Vector3:
	var z := shaft.normalized()
	var tang := grip + z * .81
	var edge := tang + z * .55
	_rod(v, grip - z * .49, tang + z * .07, .082, BRASS, a)
	_piece(v, "scale", tang + z * .23, z, face, Vector3(.82, .62, .65), STEEL, a)
	var x := face.cross(z).normalized()
	v.line(edge - x * .19, edge + x * .19, .043, SILVER, a * .77, .62)
	return edge

func _mud(v, e, u:float) -> void:
	var clay := Color("807236")
	var wet := Color("c5b561")
	if e.phase == "cast":
		var heading:Vector3 = e.dir * .81 + e.side * (.89 - u) - UP * (.83 - u)
		var landing:Vector3 = e.target + UP * .21
		if e.studio:
			v = _group(v, e, e.hand, e.hand, .409)
			landing = v.local(_dais(e, -.658, .13, .056))
		var tip := _spade(v, e.hand, heading, UP, _out(u * 4.))
		var lob:Vector3 = tip.lerp(landing, u * u * u) + UP * (1.96 * sin(PI * u * u * u))
		_piece(v, "stone", lob, e.dir, UP, Vector3(.72, .53, .91), clay, _out(u * 5.))
		v.ribbon(tip.lerp(lob, u * .76), lob, .48, clay, u, 4, u)
		v.puff(lob, .86, clay, u, 4, u)
	elif e.phase == "release":
		var a := _fade(u, .74)
		var squash := _out(u * 4.1)
		var pool:Vector3 = e.target + UP * .068
		if e.studio:
			v = _group(v, e, e.target, _dais(e, -.658, .046, .056), .358)
		v.puff(pool, 1.68 + squash * 2.44, clay, a * .89, 1, u)
		_piece(v, "stone", pool, e.dir, UP, Vector3(1.31 + 1.74 * squash, .42 - .21 * squash, 1.6 + squash), clay, a)
		for i in 7:
			var t := clampf(u * (1.37 + .21 * sin(i * 1.72)), 0., 1.)
			var d := _turn(e, TAU * i / 7. + .17 * sin(i * 2.63))
			var shore:Vector3 = v.ground(pool + d * e.r * (.68 + .18 * sin(i * 4.73)) * _out(t), .09)
			var dangle := shore + UP * (4. * t * (1. - t) * (1.08 + .29 * cos(i * 3.2)))
			var base := pool.lerp(shore, .7 * t)
			_strand(v, base, dangle, UP * (.37 * sin(t * PI)), .68 - .29 * t, clay, a, 4, u, 2)
			v.item("chunk", dangle, d + UP * sin(11. * t), .47 + .18 * t, clay, a, i + t * 5.8)
			v.line(dangle - d * .14 + UP * .11, dangle + d * .13 + UP * .12, .048, wet, a, .62)
			_piece(v, "stone", shore, d, UP, Vector3(.47 + t * .86, .24 - t * .08, .69 + t * 1.06), clay, a)
			v.puff(shore + UP * .17, .79 + t * .97, clay, a * .72, 1, u)

func _trench(v, e, u:float) -> void:
	var grip = v
	if e.studio:
		grip = _group(v, e, e.hand, e.hand, .414)
	if e.phase == "cast":
		var swing := -1.26 + 2.21 * u * u
		var shaft:Vector3 = e.dir * cos(swing) - UP * sin(swing)
		var edge := _spade(grip, e.hand, shaft, e.dir + UP, _out(u * 5.))
		grip.ribbon(edge + UP * (.27 + .82 * u) - e.dir * .24, edge, .24, DUST, u, 1, u)
		if e.studio:
			v.line(_dais(e, -.17, .083, -.09), _dais(e, -.66 - .46 * u, .083, .27), .031, BRASS, u * .59)
		else:
			v.line(e.origin + UP * .12, v.ground(e.origin + e.dir * (1.54 + 1.31 * u), .12), .058, BRASS, u * .59)
	elif e.phase == "release":
		var a := _fade(u, .66)
		var lever := _out(u * 3.6)
		var point := _spade(grip, e.hand, e.dir * (.64 + lever * .54) - UP * (.84 - .86 * lever), UP, _fade(u * 1.83, .14))
		grip.puff(point, 1.86, EARTH, _fade(u * 2.17, .0), 1, u)
		if e.studio:
			v = _group(v, e, e.origin, _dais(e, -.17, .035, -.09), .363)
		# 真实阻路墙有独立地形。这里只扬起两侧松土，避免额外画出不可通行的地段。
		for i in 12:
			var f := (i + .5) / 12.
			var side := 1. if i % 2 else -1.
			var t := clampf((u - f * .13) * 1.31, 0., 1.)
			if t <= .0:
				continue
			var p:Vector3 = v.ground(e.origin.lerp(e.end, f) + e.side * (side * e.width * .28), .12)
			var cast_out:Vector3 = e.side * side * (.69 + .91 * _out(t)) + e.dir * (.56 * t)
			if e.studio:
				p = e.origin + (DAIS_Z - DAIS_X * 2.62) * f + DAIS_Z * (side * .134) + UP * .12
				cast_out = (DAIS_Z + DAIS_X * .38) * (side * (.17 + .58 * _out(t))) - DAIS_X * (.17 * t)
			else:
				var rest:Vector3 = v.ground(p + e.side * side * 1.6 + e.dir * .56, .12)
				cast_out = (rest - p) * t
			var clod := p + cast_out + UP * (4. * t * (1. - t) * (1.64 + .49 * sin(i * 2.4)))
			v.item("chunk", clod, e.dir + UP * sin(7. * t + i), .78 + .21 * cos(i * 2.1), EARTH, a, t * 8. + i)
			v.ribbon(p, clod, .66, EARTH, (1. - t) * a * .83, 1, u)
			v.puff(p + cast_out * .76 + UP * (.49 * t), 1.61 + 1.16 * t, DUST, a * .72, 1, t)

func _scutes(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	if e.trigger == "regen":
		# 合襟从肩到腰，两侧缝线在胸前交叠。只表现这一次实际回复。
		var bind := smoothstep(.0, .76, u)
		var a := _fade(u, .62)
		var chest:Vector3 = e.pos + UP * 1.14 + e.dir * .36
		for s:float in [-1., 1.]:
			var shoulder:Vector3 = chest + e.side * s * .39 + UP * .37
			var hem:Vector3 = chest + e.side * s * (.58 - .76 * bind) - UP * (.12 + .29 * bind)
			var stitch := shoulder.lerp(hem, .47 + .46 * bind)
			v.ribbon(shoulder, hem, .24, JADE, .69 * a, 6, u)
			v.line(shoulder, stitch, .035, CELADON, .73 * a, .67)
			v.glow(stitch, .21, CELADON, a)
		_piece(v, "scale", chest + UP * (.26 - .31 * bind), -UP, e.dir, Vector3.ONE * .45, BRASS, a * bind)
		return
	if e.trigger == "evade":
		# 闪避没有攻击者坐标，短促的反光只沿背甲外缘滑出。
		var a := _fade(u, .31)
		for i in 5:
			var delay := .033 * absf(i - 2.)
			var snap := _out((u + .043 - delay) * 6.1)
			var recoil := snap * (1. - smoothstep(.2, .83, u - delay))
			var d := -_turn(e, (i - 2.) * .55)
			var p:Vector3 = e.pos + d * (.38 + .29 * recoil) + UP * (1.24 + .21 * recoil)
			var axis := (UP + d * (1.33 * recoil)).normalized()
			_piece(v, "scale", p, axis, d, Vector3(.81, .81, .94), BRASS, a)
			var rim := p + axis * .43
			var tangent := UP.cross(d)
			var shine := rim + tangent * (.2 + u * .94) + UP * (.21 * sin(PI * u))
			v.line(rim, shine, .053, IVORY, a * recoil, 1.21)
			v.glow(shine, .16, GOLD, a * recoil)
		return
	for i in 5:
		var t := clampf((u + .043 - i * .041) * 1.22, 0., 1.)
		var hinge := sin(PI * t)
		var d := -_turn(e, (i - 2.) * .49)
		var p:Vector3 = e.pos + d * (.35 + .28 * hinge) + UP * (1.22 + .24 * hinge - .056 * absf(i - 2.))
		_piece(v, "scale", p, UP + d * (.21 + .98 * hinge), d, Vector3(.76, .86, .89), BRASS, hinge)
		var rim := p + UP * .31 + d * (.15 * hinge)
		var lateral := UP.cross(d)
		v.line(rim - lateral * .17, rim + lateral * .17, .042, GOLD, hinge, .78)

func _surge(v, e, u:float) -> void:
	if e.phase == "cast":
		if e.studio:
			v = _group(v, e, e.pos, _dais(e, .0, .047, .0), .479)
		var foot:Vector3 = e.pos + UP * .16
		for i in 5:
			var d := -_turn(e, (i - 2.) * .41)
			var p := foot + d * (2.04 - u * .94)
			v.item("chunk", p + UP * (.36 * u * sin(i * .31 + .4)), d, .71, EARTH, _out(u * 5.), u * i)
			v.ribbon(p, foot, .28, EMBER, u * .76, 3, u)
		v.puff(foot, 2.16, EARTH, u * .76, 1, u)
	elif e.phase == "release":
		var a := _fade(u, .67)
		var center:Vector3 = e.pos + UP * 1.08
		var plate:DaisGroup
		if e.studio:
			plate = _group(v, e, e.pos, e.pos, .408)
		# 三排甲片从腰背翻向肩峰，正面留空，避免遮掉手持武器。
		for i in 9:
			var tier := floorf(float(i) / 3.)
			var column := float(i % 3) - 1.
			var t := clampf((u + .053 - tier * .086 - absf(column) * .031) * 1.35, 0., 1.)
			var crest := sin(t * PI)
			var d := -_turn(e, column * (.61 + .27 * crest))
			var lift := -.66 + .42 * tier + crest * (.57 + .08 * tier)
			var p := center + UP * (lift + .19 * tier * crest) + d * (.59 + 1.16 * crest)
			if e.studio:
				# 持锹一侧留一道空隙，另外两列靠在背后。甲片贴后景，不扫过前臂。
				var lateral := -.913 if column < .0 else (.413 if column == .0 else .891)
				var x := lateral * (.788 + .212 * crest) - .042 * tier
				var h := .398 + .419 * tier + crest * (.143 + .064 * tier)
				p = plate.local(_dais(e, x, h, -.736 + .396 * absf(column)))
				d = (DAIS_X * (.71 * column) - DAIS_Z).normalized()
				_piece(plate, "scale", p, UP + d * (.97 * crest), -d, Vector3(1.31, 1.14, 1.26), BRASS, _out(t * 4.) * a)
				var flame := p - UP * (.46 + .48 * crest) - d * .236
				plate.ribbon(flame, p, .433, EMBER, a * crest, 3, t)
				plate.glow(p + d * .31, .57, GOLD, a * crest)
				plate.line(p + d * .29, p + d * (.47 + .51 * crest) + UP * .34, .052, IVORY, a * crest)
				continue
			_piece(v, "scale", p, UP + d * (.97 * crest), d, Vector3(1.31, 1.14, 1.26), BRASS, _out(t * 4.) * a)
			var trailing := p - UP * (.42 + .89 * crest) - d * .42
			v.ribbon(trailing, p, .59, EMBER, a * crest, 3, t)
			v.glow(p + d * .31, .57, GOLD, a * crest)
			v.line(p + d * .29, p + d * (.47 + .71 * crest) + UP * .34, .052, IVORY, a * crest)
		for s:float in [-1., 1.]:
			var palm:Vector3 = e.left if s < 0. else e.hand
			var shoulder:Vector3 = center + e.side * s * .52 + UP * .54
			var spine:Vector3 = center - e.dir * (1.02 + .61 * sin(u * PI)) + UP * .23
			if e.studio:
				# 热浪先沿背脊向外，再从袖下收回掌心。贴着骨骼移动的微光留在腕下。
				shoulder = _dais(e, -.443 * s, 1.078, -.39)
				spine = _dais(e, .186, .736 + .138 * sin(u * PI), -.842)
				var cuff:Vector3 = palm - (UP * .243 + DAIS_Z * .177) * e.aim_height
				_strand(v, spine, shoulder, -UP * .24 - DAIS_X * (.414 * s), .172, EMBER, a, 3, u)
				_strand(v, shoulder, cuff, -UP * (.301 * e.aim_height), .109, GOLD, a * smoothstep(.09, .31, u), 3, u)
				v.puff(cuff, .233, EMBER, a * smoothstep(.19, .39, u), 3, u)
				v.line(cuff, palm, .012, GOLD, a * smoothstep(.19, .39, u), .63)
				continue
			_strand(v, spine, shoulder, UP * .61 + e.side * s * .99, .46, EMBER, a, 3, u)
			var elbow:Vector3 = shoulder.lerp(palm, .52) + e.side * s * .22 - UP * .26
			var flush := a * smoothstep(.09, .31, u)
			v.ribbon(shoulder, elbow, .38, EMBER, flush, 3, u)
			v.ribbon(elbow, palm, .26, GOLD, flush, 3, u)
			v.item("scale", elbow, palm - elbow, .48, BRASS, flush, .57 * s)
			v.puff(palm, .71, EMBER, a * smoothstep(.19, .39, u), 3, u)

# 宋清 · 铁扇、敕书与契约
func _pin(v, e, u:float) -> void:
	if e.phase == "cast":
		if e.studio:
			v = _group(v, e, e.hand, e.hand, .374)
		var fan:Vector3 = e.hand + e.dir * .29 + UP * .2
		v.item("fan", fan, e.dir + UP * (.84 - u), 1.21, STEEL, _out(u * 4.), -.85 + 1.64 * u)
		for i in 3:
			var d := _turn(e, (i - 1.) * .47)
			var paper := fan + d * (.34 + .41 * u)
			v.item("paper", paper, d, .74, GOLD, _out(u * 3.), i * .26)
			v.line(paper, paper + d * .34, .049, IVORY, u)
	elif e.phase == "release":
		var a := _fade(u, .65)
		var previous:Vector3 = e.target + UP * .14
		var palm:Vector3 = e.hand
		if e.studio:
			v = _group(v, e, e.target, _dais(e, -.685, .034, .29), .448)
			palm = v.local(e.hand)
		for i in 3:
			var d := _turn(e, (i - 1.) * .56)
			var stick := _out((u - i * .023) * 6.3)
			var hole:Vector3 = v.ground(e.target + e.side * (i - 1.) * e.r * .59 + e.dir * e.r * (.43 if i == 1 else -.23), .09)
			if e.studio:
				hole = v.ground(e.target + DAIS_X * ((i - 1.) * .747) + DAIS_Z * (.26 if i == 1 else -.16), .14)
				d = (DAIS_Z + DAIS_X * (.23 * (i - 1.))).normalized()
			var p:Vector3 = hole + (UP - d) * (.79 - .74 * stick)
			var curl := UP * (.75 - .36 * stick + .19 * sin(17. * u + i) * (1. - u)) - d * .49
			v.item("dart", p + (UP - d) * .25, d - UP, .94, STEEL, a)
			_piece(v, "paper", p + curl * .66, curl + PAGE_Y * .21, PAGE_FACE, Vector3(1.49, 1., 1.29), GOLD, a)
			v.ribbon(palm.lerp(p, .61 * stick), p, .21, GOLD, _fade(u * 3.14, .1), 6, u)
			v.ribbon(previous, hole, .15, IVORY, a * stick, 6, u)
			v.glow(hole + UP * .19, .45, GOLD, a * stick)
			v.puff(hole, .93, DUST, a * stick, 1, u)
			previous = hole

func _decree(v, e, u:float) -> void:
	var hand:Vector3 = e.hand
	if e.studio:
		# 卷轴在执卷手下方展开，轴端、甲片与印面在同一局部空间。
		v = _group(v, e, e.target, _dais(e, -.783, .084, .093), .414)
		hand = v.local(e.hand)
	if e.phase == "cast":
		var p:Vector3 = e.target + UP * (1.84 + .55 * (1. - u))
		for s:float in [-1., 1.]:
			var axle := p + PAGE_X * s * (.17 + .31 * u)
			_rod(v, axle - PAGE_Y * .87, axle + PAGE_Y * .87, .12, GOLD, _out(u * 4.))
		v.item("seal", hand + UP * .24, e.side, .69, BRASS, u)
		v.line(hand, p, .047, GOLD, u)
	elif e.phase == "release":
		var a := _fade(u, .51)
		var spread := _out(u * 4.73)
		var width:float = .48 + (e.r * .47 - .48) * spread
		if e.studio:
			width = .48 + .447 * spread
		var c:Vector3 = e.target + UP * (1.84 + .72 * spread)
		_piece(v, "paper", c, PAGE_X, PAGE_FACE, Vector3(3.82, .97, width * 2.), GOLD, a)
		for s:float in [-1., 1.]:
			var axle := c + PAGE_X * s * width
			_rod(v, axle - PAGE_Y * .9, axle + PAGE_Y * .9, .139, GOLD, a)
			v.line(c + PAGE_Y * s * .56 - PAGE_X * width, c + PAGE_Y * s * .56 + PAGE_X * width, .033, IVORY, a * .71)
			var chip := axle + PAGE_FACE * .31 - PAGE_Y * (.44 + u * 1.87) + UP * (sin(PI * u) * .76)
			v.item("scale", chip, -PAGE_Y + PAGE_X * s * .39, .81, STEEL, a, u * 5. + s)
			v.ribbon(axle, chip, .19, CINNABAR, a, 4, u)
		var stamp := c + PAGE_X * width * .52 + PAGE_FACE * (.29 + .98 * (1. - _out(u * 5.)))
		_piece(v, "seal", stamp, PAGE_Y, -PAGE_FACE, Vector3(.79, .69, .79), CINNABAR, a)
		v.glow(stamp, .73, Color("ff784b"), a * spread, 1.09)
		v.puff(stamp - PAGE_Y * .21, 1.24, CINNABAR, a * .63, 1, u)

func _purify(v, e, u:float) -> void:
	if e.phase == "cast":
		var dir := _turn(e, -1.21 + u * 1.32)
		var palm:Vector3 = e.left
		if e.studio:
			v = _group(v, e, e.hand, e.hand, .412)
			palm = v.local(e.left)
		v.item("fan", e.hand + dir * .41, dir + UP * .41, 1.24, GOLD, _out(u * 4.), u * .59)
		var coal:Vector3 = palm + UP * .26
		v.puff(coal, .37 + .42 * u, EMBER, u, 3, u)
		if e.studio:
			_strand(v, e.hand + dir * .76, coal, -UP * 1.58, .115, IVORY, .69 * u, 4, u, 7)
		else:
			v.ribbon(e.hand + dir * .76, coal, .28, IVORY, .69 * u, 4, u)
	elif e.phase == "release":
		var a := _fade(u, .47)
		var tint := EMBER.lerp(JADE, smoothstep(.13, .51, u))
		if e.studio:
			v = _group(v, e, e.origin, _dais(e, .0, .0, -.23), .394)
		for i in 7:
			var theta := TAU * i / 7. + .18 * sin(i * 8.1)
			var t := clampf((u + .074 - i * .018) * 1.23, 0., 1.)
			var d := _turn(e, theta + 1.32 * t)
			var radius:float = e.r * (.18 + (.58 + .13 * cos(i * 2.87)) * _out(t * 2.19))
			var start:Vector3 = v.ground(e.origin + d * radius, .22)
			var trail := UP.cross(d)
			var knee := start + trail * 1.16 + UP * (.41 + .27 * sin(i + t * 5.))
			var end := start + trail * .48 - d * .42 + UP * (.46 + sin(t * PI) * (1.54 + .61 * sin(i * 1.83)))
			if e.studio:
				# 两侧流火各自回旋，近焰低、远焰高，留出躯干和手臂之间的空隙。
				var side := -1. if i % 2 == 0 else 1.
				var rank := float(i >> 1)
				trail = DAIS_X * side
				start = e.origin + trail * (1.31 + .19 * rank) + DAIS_Z * (.98 - .72 * rank)
				knee = start + trail * (.35 * sin(i + 4. * t)) + UP * (.38 + .21 * sin(i + t * 5.))
				end = start + trail * (.23 + .41 * sin(5.2 * t + i)) + UP * (.45 + sin(t * PI) * (1.14 + .31 * rank))
			_strand(v, knee, end, trail * .34, .49, tint, a * .87, 3, t, 2)
			v.puff(knee + UP * .24, 1.43, tint, a * .56, 3, t)
			v.puff(end, 1.37, JADE, a * .69, 1, t)
			v.glow(end + UP * t * .78, .33, CELADON, a)
			v.item("petal", end + UP * (.53 * t), d + UP * .87, .63, IVORY, a, 7.6 * t + i)

func _promise(v, e, u:float) -> void:
	if e.studio:
		# 八根扇骨靠后立成半篷，近侧开口朝向观众，绸缎沿后缘回缀。
		v = _group(v, e, e.origin, _dais(e, .0, .0, -.57), .422)
	if e.phase == "cast":
		var p:Vector3 = e.pos + UP * (1.62 + .81 * u)
		if e.studio:
			p += DAIS_Z * 2.1 - UP * .55
		for s:float in [-1., 1.]:
			var contract:Vector3 = p + e.side * s * (1.23 - .99 * u)
			_piece(v, "paper", contract, UP, -e.dir, Vector3(1.4, .76, 1.47), GOLD, _out(u * 4.))
			var grip:Vector3 = e.hand if s > 0. else e.left
			if e.studio:
				grip = v.local(grip)
			v.ribbon(grip, contract, .17, IVORY, u, 6, u)
		v.item("seal", p + UP * (.32 + 1.13 * (1. - u)), e.dir, .91, GOLD, u)
	elif e.phase == "release":
		var a := _fade(u, .72)
		var taut := _out(u * 2.78)
		var top:Vector3 = e.origin + UP * (2.51 + 1.53 * taut)
		if e.studio:
			top = e.origin + UP * (2.34 + 2.03 * taut) - DAIS_Z * .28 - DAIS_X * (.82 * taut)
		v.item("seal", top, e.dir, .91, GOLD, a)
		v.glow(top, 1.21, IVORY, a, 1.21)
		for s:float in [-1., 1.]:
			var contract:Vector3 = top + e.side * s * .24 - UP * .43
			if e.studio:
				contract = top + DAIS_X * ((.82 * taut) + s * (1.78 - .31 * taut)) - UP * .46
			_piece(v, "paper", contract, UP, -e.dir, Vector3(1.4, .76, 1.47), GOLD, a)
		var prev:Vector3 = Vector3.ZERO
		var first:Vector3 = Vector3.ZERO
		for i in 8:
			var d := _turn(e, i * PI * .25)
			var foot:Vector3 = v.ground(e.origin + d * e.r * (.73 + .12 * taut), .15)
			var knee:Vector3 = foot.lerp(top, .34 * taut) + UP * (.29 + 1.2 * taut)
			if e.studio:
				var angle := (float(i) / 7. - .5) * 2.78
				foot = e.origin + DAIS_X * (sin(angle) * (1.86 + .47 * taut)) + DAIS_Z * (1.04 - 1.87 * cos(angle)) + UP * .11
				knee = foot + UP * (.62 + taut * (1.53 + 1.15 * cos(angle)))
			if i == 0:
				first = knee
			else:
				_strand(v, prev, knee, -UP * .59, .34, IVORY, a * taut, 6, u, 3)
			_rod(v, foot, knee, .083, GOLD, a)
			v.line(knee, knee.lerp(top, taut), .046, GOLD, a * .87, .89)
			v.item("fan", knee, knee.direction_to(top) + UP * .17, 1.04 if e.studio else 1.46, GOLD, a, .33 * sin(i + 3. * u))
			v.ribbon(foot, knee, .36, IVORY, a * .52, 6, u)
			prev = knee
		if e.studio:
			_strand(v, prev, first, -DAIS_Z * 1.92 - UP * .37, .23, IVORY, a * taut, 6, u, 8)
		else:
			_strand(v, prev, first, -UP * .59, .34, IVORY, a * taut, 6, u, 3)

# 乐和 · 铁哨、火霰与天火
func _whistle(v, p:Vector3, heading:Vector3, a:float, air:float) -> Vector3:
	var d := heading.normalized()
	var lip := p + d * .71
	var normal := d.cross(UP).cross(d).normalized()
	_rod(v, p, lip, .17, STEEL, a)
	_piece(v, "coin", lip, normal, d, Vector3(.25, .55, .25), BRASS, a)
	for i in 3:
		var hole := p + d * (.23 + .127 * i) + normal * .087
		v.glow(hole, .091, GOLD, a * (.26 + .74 * sin(PI * clampf(air * 3. - i, 0., 1.))), 1.16)
	return lip

func _grapeshot(v, e, u:float) -> void:
	var half_arc := deg_to_rad(float(e.fx.get("arc", 60.)) * .5)
	if e.phase == "cast":
		var mouth := _whistle(v, e.hand, e.dir + UP * (.53 * (1. - u)), _out(u * 5.), u)
		for s:float in [-1., 1.]:
			var tip := mouth + _turn(e, half_arc * s) * (1.26 + .81 * u)
			v.line(mouth, tip, .047, GOLD, u)
		v.glow(mouth, .26 + u * .39, EMBER, u)
	elif e.phase == "release":
		var a := _fade(u, .37)
		var launch:Vector3 = e.origin + UP * 1.23 + e.dir * .71
		var blast_range := minf(e.len, float(e.fx.get("push_range", 64.)) / 16.)
		var fan := _out(u * 4.67)
		v.puff(launch + e.dir * .36, .95 + .34 * fan, EMBER, _fade(u * 2.17, .16), 3, u)
		v.ribbon(launch, launch + e.dir * (1.11 + .68 * fan), .58, GOLD, _fade(u * 2.76, .11), 3, u)
		v.puff(launch - e.dir * (.19 + .62 * u), 1.31 + u * 1.53, DUST, a * .61, 1, u)
		for i in 10:
			var theta := half_arc * (float(i) * 2. / 9. - 1.)
			var d := _turn(e, theta)
			var reach:float = e.len * (.89 + .09 * sin(i * 3.75)) * (.37 + .63 * fan)
			var p:Vector3 = v.ground(e.origin + d * reach, .74 + .38 * sin(i * 2.93) + .24 * (1. - u))
			var tail := launch.lerp(p, .19 + .63 * _out(u * 2.8))
			v.ribbon(tail, p, .23, EMBER, a, 3, u)
			v.line(tail.lerp(p, .67), p, .058, IVORY, a, 1.27)
			v.item("stone", p, d, .28, STEEL, a, u * 6.44 + i)
			if i % 3 == 0:
				var dust:Vector3 = v.ground(e.origin + d * blast_range * (.17 + .81 * _out(u * 2.6)), .19)
				v.puff(dust, 1.43, DUST, a * .73, 1, u)
				v.ribbon(dust - d * .77, dust + d * .43 + UP * .51, .49, GOLD, a * .72, 1, u)

func _shortbread(v, e, u:float) -> void:
	if e.phase == "cast":
		var cake:Vector3 = e.hand.lerp(e.pos + UP * 1.57 + e.dir * .29, _out(u))
		_piece(v, "drum", cake, UP, e.dir, Vector3(.62, .62, .16), DUST, _out(u * 5.))
		v.puff(cake + e.side * .24, .23 + .38 * u, EMBER, u, 3, u)
		for i in 4:
			var crumb := cake + _turn(e, PI * .5 * i + u) * .24 - UP * (u * u * (.49 + i * .13))
			v.item("chunk", crumb, e.dir, .12, GOLD, u, i + u * 4.)
	elif e.phase == "release":
		var a := _fade(u, .42)
		var after := _fade(u * 1.82, .14)
		var lift := _out(u * 3.1)
		var height:float = minf(3.21, e.origin.distance_to(e.target) * .29)
		v.puff(e.origin - e.dir * (.34 + u * .78) + UP * .21, 1.49 + u * 1.37, DUST, after, 1, u)
		var prev:Vector3 = e.origin + UP * .41
		for i in 6:
			var f := (i + 1.) / 6.
			var p:Vector3 = e.origin.lerp(e.target, f) + UP * (.41 + height * 4. * f * (1. - f))
			v.ribbon(prev, p, .39 - .19 * f, GOLD, after * .74, 1, u)
			prev = p
		var landing:Vector3 = e.target + UP * .13
		v.puff(landing + UP * .19, 1.17 + .79 * lift, EMBER, _fade(u * 1.93, .03), 3, u)
		v.glow(landing + UP * .19, 1.46, IVORY, after, 1.39)
		for i in 8:
			var d := _turn(e, i * PI * .25 + e.seed)
			var spread:float = e.r * (.7 + .19 * cos(i * 3.42))
			var t := clampf(u * (1.19 + .13 * sin(i * 2.35)), 0., 1.)
			var p:Vector3 = v.ground(landing + d * spread * _out(t * 1.46), .13)
			var crumb := p + UP * (4. * t * (1. - t) * (1.16 + .47 * sin(i + .48)))
			v.item("chunk", crumb, d + UP * cos(i + t * 6.), .53 + .17 * sin(i * 4.3), GOLD, a, i + t * 8.)
			var wake := landing.lerp(crumb, .57 * lift)
			v.ribbon(wake, crumb, .39, GOLD, after * .77, 1, u)
			v.puff(p, 1.63, DUST, a * .73, 1, u)
			if i % 2 == 0:
				v.ribbon(p - UP.cross(d) * .48, p + UP.cross(d) * .47 + UP * .36, .47, EMBER, after, 3, t)

func _trill(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var mouth := _whistle(v, e.hand, e.dir + UP * .11, _fade(u, .63), u)
	for i in 3:
		var t := clampf((u - i * .162) * 1.51, 0., 1.)
		var a := sin(t * PI)
		var crest:Vector3 = mouth + e.dir * (.23 + 1.43 * t) + UP * (.23 * t)
		var wing:Vector3 = (e.side + UP * .41) * (.24 + .39 * t)
		_strand(v, crest - wing, crest + wing, e.dir * (.11 + .22 * t), .18, IVORY if i % 2 else GOLD, a, 0, t)
		v.glow(crest + UP * (.14 + t * .33), .27, EMBER, a)
	if e.trigger != "learn":
		var hit:Vector3 = e.target + UP * e.aim_height
		v.puff(hit, .52, EMBER, _fade(u, .21), 3, u)
		if not e.studio:
			for i in 3:
				var t := clampf((u - .096 * i) * 1.61, .0, 1.)
				if t <= .0 or t >= 1.: continue
				var kick:Vector3 = e.side * (i - 1.) * .65 + e.dir * (.43 + .23 * i)
				var spark := hit + kick * t + UP * (.31 * sin(t * PI) + .23 * t)
				v.ribbon(spark - kick * .29, spark, .139, EMBER, _fade(t, .21), 3, t)
				v.glow(spark, .17, GOLD, _fade(t, .21), 1.26)

func _barrage(v, e, u:float) -> void:
	if e.phase == "cast":
		if e.studio:
			var whistle := _group(v, e, e.hand, e.hand, .41)
			var lip := _whistle(whistle, e.hand, -DAIS_X * .88 + UP * .45, _out(u * 5.), u)
			var start := whistle.at(lip)
			var flare_tip:Vector3 = start.lerp(_dais(e, -1.02, 1.826, -.167), u * u)
			v.ribbon(start, flare_tip, .125, EMBER, u, 3, u)
			v.glow(flare_tip, .26, IVORY, u, 1.35)
			for i in 3:
				var side := 1. if i == 1 else -1.
				var streak := _dais(e, side * (.81 + .086 * i), 1.62 - u * .39, -.34 + .18 * i)
				v.ribbon(streak, streak + UP * .355 - DAIS_X * (.14 * side), .127, EMBER, u, 3, u)
			return
		var mouth := _whistle(v, e.hand, e.dir * .43 + UP * .94, _out(u * 5.), u)
		var flare:Vector3 = mouth + (UP + e.dir * .47) * (u * u * 5.34)
		v.ribbon(mouth, flare, .36, EMBER, u, 3, u)
		v.glow(flare, .73, IVORY, u, 1.35)
		for i in 3:
			var d := _turn(e, TAU * i / 3.)
			var trail:Vector3 = e.target + d * e.r * .67 + UP * (6.1 - u * 2.7)
			if i == 0:
				# 首颗火石沿与后续火雨一致的入射方向下落，前摇末端衔接中心爆点。
				var wind:Vector3 = e.dir * .58 + e.side * .12
				var axis := UP - wind
				trail = e.target + UP * .15 + axis * ((1. - u * (.63 + .37 * u)) * 6.1)
				var burn := _out(u * 3.1)
				v.item("stone", trail, -axis, .82, EMBER, burn, 9. * u)
				v.glow(trail, 1.08, GOLD, burn, 1.35)
				v.ribbon(trail, trail + axis * (1.81 + u), .91, EMBER, burn, 3, u)
				continue
			v.ribbon(trail, trail + UP * 1.67 - e.dir * .77, .32, EMBER, u, 3, u)
	elif e.phase == "release":
		var a := 1. - smoothstep(e.duration - .43, e.duration, e.age)
		var wind:Vector3 = e.dir * .58 + e.side * .12
		var stage = v
		# 每道火线独立计次，首弹在结算处着地。后续只是现有持续场中的视觉降火。
		for i in 5:
			var cycles:float = e.age / .97 + .53 + float(i) * .2
			var wave := floorf(cycles)
			var t := cycles - wave
			var angle:float = e.seed * TAU + i * 2.39 + wave * 1.637
			var distance:float = e.r * (.21 + .62 * fposmod(i * .373 + wave * .713, 1.))
			if i == 0 and wave == 0.:
				distance = 0.
			var hit:Vector3 = stage.ground(e.target + _turn(e, angle) * distance, .15)
			if e.studio:
				# 斜落的火信分两列。火尾、余烬和烟柱都从各自的落点向外算。
				var flank := -1. if i % 2 == 0 else 1.
				var x := flank * (.629 + .089 * (i % 3) + .064 * sin(angle))
				var at := _dais(e, x, .071, .36 - .192 * i)
				v = _group(stage, e, hit, at, .217)
				wind = DAIS_X * (-.149 * flank) + DAIS_Z * .186
			if t < .53:
				var fly := t / .53
				var h := (1. - fly * (.63 + .37 * fly)) * (5.21 + i * .46)
				if e.studio:
					h = (1. - fly * (.63 + .37 * fly)) * (5.08 + i * .17)
				var p := hit + (UP - wind) * h
				var fire := _out(fly * 5.) * a
				var tail := p + (UP - wind) * ((1.17 if e.studio else 1.83) + fly)
				v.item("stone", p, wind - UP, .82, EMBER, fire, t * 9. + i)
				v.glow(p, 1.16, GOLD, fire, 1.46)
				v.ribbon(p, tail, 1.07, EMBER, fire, 3, fly)
				v.ribbon(tail, tail + UP * (.98 if e.studio else 1.36) - wind, .98, INK, fire * .77, 1, fly)
				for s:float in [-1., 1.]:
					var spark:Vector3 = p + e.side * s * .29
					v.line(spark, spark + (UP - wind) * (.94 + .37 * sin(i + 7. * t + s)), .048, IVORY, fire)
			else:
				var settle := (t - .53) / .47
				var ash := _fade(settle, .38) * a
				var pillar := hit + UP * (1.37 + 1.86 * settle) + wind * (1.81 * settle)
				v.puff(hit + UP * .24, 1.29 + .93 * _out(settle * 3.), EMBER, ash, 3, settle)
				v.glow(hit, 1.13, IVORY, ash * (1. - settle), 1.48)
				v.ribbon(hit, pillar, .99 + .49 * settle, Color("594943"), ash * .83, 1, settle)
				v.puff(pillar, 1.29 + .91 * settle, Color("725646"), ash * .67, 1, settle)
				for s:float in [-1., 1.]:
					var chip:Vector3 = hit + e.side * s * (1.83 * settle) + UP * ((1.23 + .36 * s) * sin(PI * settle))
					if not e.studio:
						chip += wind * (.93 * settle)
						v.item("chunk", chip, e.side * s + UP * (1. - 2. * settle), .39 - .14 * settle, EARTH, ash, 8.1 * settle + i)
					v.line(chip - e.side * s * .39 - UP * .26, chip, .061, GOLD, ash)
					v.glow(chip, .31, EMBER, ash)
