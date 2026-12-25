extends RefCounted
## 兵器、足迹与施术物只读取演出快照。全段飞行和瞬时贯线分别处理。

const Gaff = preload("res://chronicle/effects/arts/hook84.gd")
const BOOK := {
	"huang_xin_q": [.88, "重剑压出三座错落岩峰，紫光透过石隙，碎甲翻落"],
	"huang_xin_w": [.92, "双弯刃合扣咽喉，绛红血珠循弧线倒卷入掌"],
	"huang_xin_e": [.34, "黑焰卷着镶铁紫瞳追身，两缕梦烟向后翻卷，命中时眼睑闭合"],
	"huang_xin_r": [1.42, "十指铁节从地面交错扣合，铜铃被缚在掌心失声"],
	"sun_li_q": [.36, "钢鞭翻身飞掷牵出双色鞭影，撞击抛星回弹"],
	"sun_li_w": [.79, "蹬地扬尘后钢鞭在落脚处楔地，两侧岩片翻起落回"],
	"sun_li_e": [.63, "九节钢鞭递亮回震，暴击时鞭梢挑出短弧，受击处迸开金橙火星，吸血时红线收回虎口"],
	"sun_li_r": [1.24, "三支登州骑旗分道展开，双蹄印踏尘衬出分身"],
	"hao_siwen_q": [.98, "寒星触地迸成六枝冰花，分叉霜脉尽头腾起低雾"],
	"hao_siwen_w": [.4, "四枚倒生冰棱护着玄冰珠旋进，双股霜尾绞合，撞碎后冰枷扣住双足"],
	"hao_siwen_e": [.96, "八点星芒交织成井字，翠色护气沿肩甲向上收拢"],
	"hao_siwen_r": [5.0, "三柄冰枪俯冲巡转，沿每次寒潮留下开裂的冰棱与霜尾"],
	"deng_fei_q": [5.0, "双列铁环甩开两枚错层链弹，弹头擦地时溅火"],
	"deng_fei_w": [.91, "竖齿轮反向咬转，连杆撑开围栏后向外翻倒卸力"],
	"deng_fei_e": [1.02, "引信燃尽炮管后坐，焰柱冲天，炮火同时落在敌军身上"],
	"deng_fei_r": [.81, "三爪长钩旋出，刃口随受力合扣，拖痕沿敌人实际位移划至脚边，余链回掌"],
	"yang_lin_q": [.55, "十字镖旋出袖口，在喉高闪出交锋亮痕后偏转落下"],
	"yang_lin_w": [.49, "枪尖错开三道豹爪寒芒，重击时甲片向下震落"],
	"yang_lin_e": [.76, "起步留下墨色衣摆，现身时银枪劈开旋落的柳叶"],
	"yang_lin_r": [1.19, "令旗前指分出合围双翼，金色追迹沿两翼依次跃起"],
	"lu_fang_q": [.81, "方天戟压低横扫，金弧沿戟尖收锋，外沿六道土痕标出范围，扫过处尘石依次翻落"],
	"lu_fang_w": [1.04, "戟尾击鼓震起绯色战绸，青叶随鼓声向袍泽散开"],
	"lu_fang_e": [.7, "双雉翎折向胸前，红色细流沿翎回拢至握戟手"],
	"lu_fang_r": [1.02, "月牙戟影随手中战戟破风，盔后两缕红绸长短错落，收势垂下"],
	"guo_sheng_q": [.69, "银戟翻转贯线，月牙双刃绞出金银螺纹并钉向地面"],
	"guo_sheng_w": [.64, "从斜下方反撩画戟，银白扇刃贴着前方挑飞铁屑"],
	"guo_sheng_e": [.62, "肩侧三层甲叶交叠，闪避时寒光擦过甲缝偏向身后"],
	"guo_sheng_r": [1.44, "十二柄白戟环列震开，血色绸索骤然绷紧再分段垂落"],
	"wang_ying_q": [.73, "掌焰挤成五指形火浪，落点骤亮后焦烟向上翻卷"],
	"wang_ying_w": [.95, "提绳甩起双腹油壶，引火芯拖出火星，壶碎后油线扇形铺开"],
	"wang_ying_e": [.94, "赤色脉搏从双腕急跳，向四周送出两重快慢相接的血浪"],
	"wang_ying_r": [.77, "两枚金钱在掌间先后翻转，重叠火舌合成一簇亮芯"],
	"xiang_chong_q": [.87, "两枚索镖交错钉地，绳圈盘绕收紧后卸力坠落"],
	"xiang_chong_w": [.64, "弓弦张满回震，长箭贯线压出锥形白气与飞散尾羽"],
	"xiang_chong_e": [.76, "足踝两股风绞起芦叶，反向贴地掠过脚后跟"],
	"xiang_chong_r": [1.28, "背盾后八路镖影如臂展开，逐对回收装入双掌"],
	"li_gun_q": [.8, "带角火龙箭贯穿直线，火脊蜿蜒扫过，龙鳞逐片飘散"],
	"li_gun_w": [.94, "七星火种在地面连成斗形，焰柱参差上冲卷起黑灰"],
	"li_gun_e": [.72, "盾缘迸出三股心火，先后掠过臂甲，在刀尖汇成金焰"],
	"li_gun_r": [.48, "双铜壳合成火雷，三瓣甲叶拖着分叉折电旋飞，落雷贯下炸散熔片"],
	"duan_jingzhu_q": [1.23, "弯刀低掠卷起金色刀风，亮边贴地回旋，尾端收尖渐隐"],
	"duan_jingzhu_w": [.91, "隼翼展开俯冲，金色飞羽沿刀背依次收拢催锋"],
	"duan_jingzhu_e": [.64, "牧马刀下铁镫短摆，对骑兵和暴击分别亮出低高刀痕"],
	"duan_jingzhu_r": [5.0, "内外刀阵交错逆旋，刀锋随节拍压低扫尘再上翻"],
}

const Steel = preload("res://chronicle/effects/arts/steel_contacts.gd")
const U := Vector3.UP
const GOLD := Color("ffc260")
const BRASS := Color("cc8741")
const PEARL := Color("fff3c6")
const SILVER := Color("daf2ff")
const IRON := Color("8296a8")
const INK := Color("302741")
const SMOKE := Color("70626a")
const CLAY := Color("be895d")
const RUBY := Color("d72948")
const SCARLET := Color("ff6534")
const FLAME := Color("ff982e")
const WINE := Color("962a5b")
const IRIS := Color("9364d8")
const MAUVE := Color("e6b6ff")
const ICE := Color("6ec6ff")
const SPRING := Color("7ce0ac")

# 人物志的演武台上，兵器在前手的一侧落地，后排可以升至肩高。
# 两个方向固定在台面，环视和拖动进度时器物仍在原处。
const STAGE_WING := Vector3(-.8, .0, .6)
const STAGE_BACK := Vector3(-.6, .0, -.8)
# 盾将从持刀一侧展招。人物志中刀盾分列两边，亮出的刀锋下方留给飞行轨迹。
const SHIELD_WING := Vector3(-.83, .0, -.56)
const SHIELD_FRONT := Vector3(-.56, .0, .83)

func draw(v, e, u: float) -> void:
	if e.phase == "release" and not e.studio and e.age < .52 and not e.points.is_empty():
		_contacts(v, e)
	match e.id:
		"huang_xin_q": _three_peaks(v, e, u)
		"huang_xin_w": _drain(v, e, u)
		"huang_xin_e": _nightmare(v, e, u)
		"huang_xin_r": _iron_grasp(v, e, u)
		"sun_li_q": _whip_throw(v, e, u)
		"sun_li_w": _wedge(v, e, u)
		"sun_li_e": _whip_grip(v, e, u)
		"sun_li_r": _riders(v, e, u)
		"hao_siwen_q": _snowflake(v, e, u)
		"hao_siwen_w": _ankle_ice(v, e, u)
		"hao_siwen_e": _well_stars(v, e, u)
		"hao_siwen_r": _ice_lances(v, e, u)
		"deng_fei_q": _flails(v, e, u)
		"deng_fei_w": _gear_fence(v, e, u)
		"deng_fei_e": _signal_cannon(v, e, u)
		"deng_fei_r": _haul(v, e, u)
		"yang_lin_q": _cross_dart(v, e, u)
		"yang_lin_w": _leopard(v, e, u)
		"yang_lin_e": _stealth(v, e, u)
		"yang_lin_r": _pursuit(v, e, u)
		"lu_fang_q": _heavy_sweep(v, e, u)
		"lu_fang_w": _drum_roll(v, e, u)
		"lu_fang_e": _blood_plumes(v, e, u)
		"lu_fang_r": _duel(v, e, u)
		"guo_sheng_q": _pitch(v, e, u)
		"guo_sheng_w": _counter(v, e, u)
		"guo_sheng_e": _lamellar(v, e, u)
		"guo_sheng_r": _arena(v, e, u)
		"wang_ying_q": _palm(v, e, u)
		"wang_ying_w": _oil(v, e, u)
		"wang_ying_e": _pulse(v, e, u)
		"wang_ying_r": _luck(v, e, u)
		"xiang_chong_q": _snare(v, e, u)
		"xiang_chong_w": _pierce(v, e, u)
		"xiang_chong_e": _wind_step(v, e, u)
		"xiang_chong_r": _eight_arms(v, e, u)
		"li_gun_q": _dragon(v, e, u)
		"li_gun_w": _dipper(v, e, u)
		"li_gun_e": _heart_fire(v, e, u)
		"li_gun_r": _thunderbolt(v, e, u)
		"duan_jingzhu_q": _recurve(v, e, u)
		"duan_jingzhu_w": _falcon(v, e, u)
		"duan_jingzhu_e": _stirrup(v, e, u)
		"duan_jingzhu_r": _saber_dance(v, e, u)

# 齿轮和戟阵都会推人，擦痕只覆盖本次实际位移。起点被遮住时只画脚边反应。
func _push(v, e, i: int, t: float) -> void:
	var foot: Vector3 = e.points[i]
	var source: Vector3 = e.origins[i] if i < e.origins.size() else foot
	var delta := (foot - source).slide(U)
	var wheel: bool = e.id == "deng_fei_w"
	var force := delta.normalized() if delta.length_squared() > .01 else Steel.outward(e, i)
	var hit := Steel.chest(e, i)
	if wheel:
		v.burst(hit, force, .94, FLAME, t * 1.62, 3)
		Steel.chip(v, "chunk", foot, force * .83, .49, .23, CLAY, t)
	else:
		Steel.cut(v, hit, force + U * .39, 1.12, .26, RUBY, t * 1.97)
		v.item("feather", hit + force * .46 * t + U * t * (.68 - 1.57 * t), force - U * t, .56, SILVER, _fade(t), 6.3 * t)
	if delta.length_squared() < .032:
		return
	var a := .81 * _fade(t, .37)
	var side := force.cross(U) * .17
	var from: Vector3 = v.ground(source.lerp(foot, t * .83), .077)
	var to := foot + U * .077
	if wheel:
		v.ribbon(from, to, .4, CLAY, a, 1, t)
		v.line(to - side, to + side, .062, FLAME, a)
	else:
		v.ribbon(from - side, to - side, .15, CLAY, a, 4, t)
		v.ribbon(from + side, to + side, .15, CLAY, a, 4, t)
	v.puff(to + U * t * .41, .66 + .65 * t, CLAY, .67 * a, 1, t)

func _contacts(v, e) -> void:
	match e.kind:
		"smite", "knockback", "line_nuke", "sector_nuke", "rally", "haste", "atkspeed", "blink": pass
		_: return
	for i in mini(5, e.points.size()):
		var t: float = e.age / .44
		if e.kind == "knockback":
			_push(v, e, i, t)
			continue
		var foot: Vector3 = e.points[i]
		var hit := Steel.chest(e, i)
		var out := Steel.outward(e, i)
		var across := out.cross(U)
		var side := 1. if i % 2 == 0 else -1.
		match e.id:
			"huang_xin_q":
				# 被岩峰冲开的甲片先侧翻，脚边留向外散开的土色擦痕。
				Steel.chip(v, "scale", hit, out * .87 + across * .54 * side, .47, .33, IRON, t * .89)
				Steel.skid(v, foot, out, CLAY, t)
			"huang_xin_r":
				var point := hit + U * .16
				var grip := _away(t * 2.1)
				for sign_x: float in [-1., 1.]:
					var end := point + across * sign_x * (.66 - .42 * grip)
					v.item("link", end, across, .41, BRASS, _fade(t), sign_x * (.39 + grip))
					v.line(end - U * .19 * sign_x, point, .048, MAUVE, _fade(t * 1.42))
			"sun_li_w":
				Steel.skid(v, foot, out * 1.27, SMOKE, t)
				Steel.chip(v, "chunk", foot, out * .93 + across * .46 * side, .65, .31, CLAY, t)
			"yang_lin_e":
				Steel.cut(v, hit, e.dir + across * .39, 1.24, .21, SILVER, t * 2.22)
				var leaf: Vector3 = hit - e.dir * .62 * t + U * .36 * t
				v.item("leaf", leaf, across + U * (.37 - t), .59, SPRING, _fade(t), t * 7.93)
			"hao_siwen_q":
				var heel := foot.lerp(hit, .28)
				v.puff(heel, .66 + .57 * t, ICE, .74 * _fade(t), 7, t)
				Steel.chip(v, "crystal", heel, out * .71, .49, .41, SILVER, t)
				Steel.chip(v, "crystal", heel, out * .38 + across * .51 * side, .33, .27, ICE, t * 1.24)
			"yang_lin_q":
				Steel.cut(v, hit, e.side * side + U * .58, .91, .18, SILVER, t * 1.93)
				Steel.chip(v, "scale", hit, e.dir * .94 - e.side * .52 * side, .31, .24, IRON, t * 1.17)
			"yang_lin_r", "lu_fang_w", "wang_ying_e":
				# 只给确实接到号令的同伴起势。脚下风尾、回春青叶和腕部双脉不混用。
				if foot.distance_squared_to(e.origin) < .05:
					continue
				if e.id == "yang_lin_r":
					var wing: Vector3 = foot + U * (.19 + .38 * t) - e.dir * t * .84
					v.item("feather", wing, -e.dir + U * t, .62, GOLD, _fade(t), side * 4.2 * t)
					v.ribbon(wing - e.dir * .55, foot + U * .14, .21, PEARL, .71 * _fade(t), 4, t)
				elif e.id == "lu_fang_w":
					var leaf := hit + across * side * .36 + U * (.59 * _away(t) - .24)
					v.item("leaf", leaf, U + across * side, .57, SPRING, _fade(t), t * 6.1)
					v.ribbon(leaf - U * .57, leaf, .18, SPRING, .83 * _fade(t), 6, t)
				else:
					var pulse := .59 + .32 * cos(11.3 * t)
					for sign_x: float in [-1., 1.]:
						var wrist := hit + across * .36 * sign_x - U * .14
						v.glow(wrist, .18 + .13 * pulse, RUBY, pulse * _fade(t), 1.2)
						v.ribbon(wrist - out * .43, wrist, .19, SCARLET, pulse * _fade(t), 3, t)
			"lu_fang_q":
				Steel.cut(v, hit, across - U * .41, 1.52, .31, GOLD, t * 1.87)
				Steel.skid(v, foot, across * 1.17, CLAY, t)
			"guo_sheng_q":
				Steel.cut(v, hit, e.dir, 1.81, .21, SILVER, t * 2.05)
				Steel.chip(v, "scale", hit, e.dir * .99 + e.side * side * .72, .53, .3, BRASS, t)
			"guo_sheng_w":
				Steel.cut(v, hit, -across + U * .91, 1.29, .26, PEARL, t * 1.87)
				v.burst(hit, -across + U, 1.04, FLAME, t * 1.42, 2)
			"wang_ying_q":
				Steel.cinder(v, hit, out * .89, SCARLET, t)
				v.burst(hit, out, .76, FLAME, t, 2, 4)
			"xiang_chong_q":
				var buckle := hit.lerp(foot, .41)
				var pull := _away(t * 2.84)
				var d := across * (.67 - .31 * pull)
				v.cord(buckle - d, buckle + out * .37, .094, SPRING, _fade(t), t)
				v.cord(buckle + out * .37, buckle + d, .094, BRASS, _fade(t), t)
				v.item("link", buckle + out * .37, across, .31, BRASS, _fade(t), .46 * pull)
			"xiang_chong_w":
				Steel.cut(v, hit, e.dir, 1.32, .19, PEARL, t * 2.24)
				v.burst(hit, e.dir, .91, GOLD, t * 1.64, 2)
			"li_gun_q":
				Steel.cinder(v, hit, e.dir * 1.25 + e.side * .21 * side, FLAME, t)
				Steel.cut(v, hit, e.dir, 1.61, .21, PEARL, t * 2.34)
			"li_gun_w":
				Steel.cinder(v, foot.lerp(hit, .47), out * .37, FLAME, t * .86)
				v.burst(hit, U, .97, GOLD, t, 2, 4)

func _away(t: float) -> float:
	var left := 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - left * left * left

func _fade(t: float, after: float = .52) -> float:
	return 1.0 - smoothstep(after, 1.0, t)

func _radial(e, a: float) -> Vector3:
	return e.dir * cos(a) + e.side * sin(a)

# 起飞前几帧只留已经飞过的尾迹，避免火舌比短程弹道还长。
func _wake_span(e, cap: float) -> float:
	return minf(cap, e.age * e.travel_length / maxf(.01, e.duration) / 16.0)

# 扁平物件用长轴和面法线放置，便于布置竖立的甲片、车轮和圆盾。
func _plate(v, key: String, p: Vector3, axis_z: Vector3, normal: Vector3, size: float, c: Color, alpha: float) -> void:
	var z := axis_z.normalized()
	var x := normal.cross(z).normalized()
	v.prop(key, p, Basis(x, z.cross(x), z).scaled(Vector3.ONE * size), c, alpha)

# 链条、鞭身和岩棱的横截面单独给尺寸，长节不会随距离膨胀。
func _shaft(v, key: String, p: Vector3, axis: Vector3, thickness: float, length: float, c: Color, a: float, roll: float = .0) -> void:
	if length < .005 or thickness < .005 or a < .008:
		return
	var z := axis.normalized()
	var x := (U if absf(z.y) < .997 else Vector3.FORWARD).cross(z).normalized()
	var frame := Basis(x, z.cross(x), z) * Basis(Vector3.BACK, roll)
	v.prop(key, p, frame * Basis.from_scale(Vector3(thickness, thickness, length)), c, a)

# 黄信 · 丧门剑、三山与铜铃
func _three_peaks(v, e, u: float) -> void:
	if e.studio:
		_portrait_peaks(v, e, u)
		return
	var reach: float = e.r
	if e.phase == "cast":
		var blade: Vector3 = (U * (1.1 - .75 * u) + e.dir * (.18 + .8 * u)).normalized()
		v.item("jian", e.hand + blade * .6, blade, 1.56, BRASS, _away(u))
		for j in 3:
			var high: Vector3 = e.hand + blade * (.56 + .33 * j)
			var flank: Vector3 = e.side * (.47 - u * .34)
			v.line(high - flank, high, .05, IRIS, u)
			v.line(high + flank, high, .05, GOLD, u)
		v.glow(e.hand + blade * 1.32, .45, MAUVE, u)
	elif e.phase == "release":
		var press := _away(u * 6.0)
		var a := _fade(u)
		var center: Vector3 = e.target
		var tip: Vector3 = center + U * (2.45 - 2.34 * press) - e.dir * .46
		var spine: Vector3 = (U - e.dir * .32).normalized()
		_shaft(v, "jian", tip + spine * 1.51, -spine, 4.8, 3.23, GOLD, _fade(u, .22))
		v.ribbon(tip + spine * 3.7, tip, .66, MAUVE, (1.0 - press) * .73, 4, u)
		v.puff(center + U * .4, 1.65 + press, GOLD, .8 * _fade(u * 2.6), 0, u)
		for j in 3:
			var ray := _radial(e, TAU * j / 3.0 + .2)
			var crossbar := ray.cross(U)
			var mid: Vector3 = v.ground(center + ray * reach * (.38 + .35 * _away(u * 1.7)), .08)
			var ridge := (U - ray * .28 + crossbar * (.18 * cos(j))).normalized()
			var peak := (1.98 + .62 * sin(2.0 * j + .9)) * a * _away(u * 6.5)
			var crown := mid + ridge * peak
			_shaft(v, "chunk", mid.lerp(crown, .39), ridge, 1.25, peak * 1.38, INK, .79 * a, j * 2.41)
			for k: int in [-1, 1]:
				var side := crossbar * float(k)
				var foot := mid + side * .56
				var shoulder := foot + (ridge + side * .45) * peak * (.57 + .14 * k)
				_shaft(v, "stone", foot.lerp(shoulder, .36), shoulder - foot, 1.09, peak * (.87 + .13 * k), IRIS, .73 * a, 1.15 * k + j)
				v.ribbon(foot + side * .39, shoulder, .48, IRIS, a, 4, u)
				v.ribbon(shoulder, crown, .27, MAUVE, a, 0, u)
				var chip: Vector3 = mid + crossbar * float(k) * (.1 + u * 1.4) + ray * u * .72
				chip.y += (1.05 + .34 * float(k)) * 4.0 * u * (1.0 - u)
				v.item("scale", chip, ray, .42, BRASS, a, u * (7.0 + j))
			v.glow(crown, .47, MAUVE, a * .84)
			v.puff(mid + U * .34, 1.78 + u * 2.1, CLAY, a * .73, 1, u)

func _portrait_peaks(v, e, u: float) -> void:
	var center: Vector3 = e.pos + STAGE_WING * .89
	var spine := (U + STAGE_WING * .21).normalized()
	if e.phase == "cast":
		var raised: Vector3 = e.hand + spine * .31
		v.item("jian", raised, spine, .95, BRASS, _away(u))
		for j in 3:
			var point := raised + spine * (.14 * j)
			var side := STAGE_BACK * (.21 - u * .14)
			v.line(point + side, point, .026, IRIS, u)
			v.line(point - side, point, .026, GOLD, u)
		v.glow(raised + spine * .45, .18, MAUVE, u)
	elif e.phase == "release":
		var press := _away(u * 6.0)
		var a := _fade(u)
		var tip := center + U * (.84 - .79 * press)
		var size := 1.06 - .13 * press
		_shaft(v, "jian", tip + spine * size * .5, -spine, 1.28, size, GOLD, _fade(u, .22))
		v.ribbon(tip + spine * size, tip, .21, MAUVE, (1.0 - press) * .73, 4, u)
		v.puff(center + U * .16, .41 + .42 * press, GOLD, .79 * _fade(u * 2.6), 0, u)
		# 主峰立在剑后，两座矮峰从剑身左右翻起，让剑脊和三处山尖都能看清。
		for j in 3:
			var lane := j - 1.0
			var ray := (STAGE_WING * lane + STAGE_BACK * (.93 - 1.17 * lane * lane)).normalized()
			var foot := center + ray * (.11 + .23 * _away(u * 1.7))
			var ridge := (U + ray * .19).normalized()
			var high := (.81 - .36 * lane * lane + .089 * lane) * _away(u * 6.5) * a
			var summit := foot + ridge * high
			_shaft(v, "chunk", foot.lerp(summit, .44), ridge, .46, high * 1.19, INK, .86 * a, j * 2.41)
			for k: int in [-1, 1]:
				var flank := ray.cross(U) * float(k)
				var root := foot + flank * .12
				var shoulder := root + (ridge + flank * .35) * high * (.59 + .16 * k)
				_shaft(v, "stone", root.lerp(shoulder, .39), shoulder - root, .27, high * (.83 + .13 * k), IRIS, .74 * a, 1.15 * k + j)
				v.ribbon(root + flank * .071, shoulder, .11, IRIS, a, 4, u)
				v.ribbon(shoulder, summit, .059, MAUVE, a, 0, u)
				var chip := foot + flank * (.05 + .24 * u) + U * (.18 + 1.17 * u * (1.0 - u))
				v.item("scale", chip, ray, .13, BRASS, a, u * (7.0 + j))
			v.glow(summit, .13, MAUVE, a * .82)
			v.puff(foot + U * .082, .37 + u * .33, CLAY, a * .59, 1, u)

func _drain(v, e, u: float) -> void:
	var grip: Vector3 = e.hand
	if e.phase == "cast":
		for k: int in [-1, 1]:
			var edge: Vector3 = grip + e.side * float(k) * (.48 - .35 * u)
			v.item("hook", edge, e.dir, .72, WINE, _away(u), .0 if k > 0 else PI)
			v.ribbon(edge + e.dir * .33, grip, .14, RUBY, u, 6, u)
		v.glow(grip, .32 + u * .32, WINE, u)
	elif e.phase == "release":
		var throat: Vector3 = e.target + U * 1.4
		var pinch := _away(u * 8.0)
		var a := _fade(u * 1.65, .24)
		v.puff(throat, 1.7 - pinch, RUBY, .84 * a, 4, u)
		for k: int in [-1, 1]:
			var side: Vector3 = e.side * float(k)
			var edge: Vector3 = throat + side * (1.62 - pinch) - e.dir * .56 + U * (.29 * k)
			_shaft(v, "hook", edge, e.dir - side * .65 - U * (.28 * k), 2.95, 1.94, BRASS, a, .37 if k > 0 else PI + .37)
			v.line(edge + side * .84, throat, .059, PEARL, a)
			v.ribbon(edge, throat, .54, WINE, a, 4, u)
		if e.points.is_empty() and not e.studio:
			# 空放仍获得后续吸血能力，但没有敌人被命中，不凭空抽回四缕血珠。
			v.glow(grip, .47, SCARLET, _away(u * 2.3) * _fade(u), 1.14)
			return
		for j in 4:
			var source := throat if e.points.is_empty() else Steel.chest(e, j % e.points.size())
			var t := clampf((u - .06 * j) / .8, 0.0, 1.0)
			var bend: Vector3 = e.side * (1.29 * cos(2.2 * j)) + U * (.41 + .55 * j)
			var bead := source.lerp(grip, t) + bend * (4.0 * t * (1.0 - t))
			var trail := bead
			for i in 4:
				var lag := maxf(.0, t - .105 * (i + 1))
				var back := source.lerp(grip, lag) + bend * (4.0 * lag * (1.0 - lag))
				v.ribbon(trail, back, .27 - .038 * i, RUBY if j % 2 == 0 else WINE, _fade(t, .81), 6, t)
				trail = back
			v.glow(bead, .43, RUBY, _fade(t, .88), 1.14)
		v.glow(grip, .65, SCARLET, smoothstep(.5, .78, u) * _fade(u, .84))

func _eye(v, e, p: Vector3, width: float, opening: float, alpha: float) -> void:
	var brow: Vector3 = (e.dir * .86 - e.side * .51).normalized()
	var prev: Vector3
	for sign_y: int in [-1, 1]:
		prev = p - brow * width
		for j in range(1, 7):
			var point: Vector3 = p + brow * width * (j / 3.0 - 1.0) + U * (sin(PI * j / 6.0) * opening * width * sign_y)
			v.ribbon(prev, point, width * .24, IRIS if sign_y < 0 else MAUVE, alpha, 6, opening)
			prev = point
	if e.studio or e.phase != "flight":
		v.line(p - U * width * opening * .67, p + U * width * opening * .67, width * .15, MAUVE, alpha, 1.38)
		v.glow(p, width * opening * 1.24, IRIS, alpha, 1.45)
	else:
		# 铁环立在上下眼睑之间，竖瞳前后都能看见，瞳边留出一圈暗部。
		var face := U.cross(brow)
		var h := width * opening
		var rim := Basis(brow, face, U) * Basis.from_scale(Vector3(.93 * width, .81 * width, h * 1.58))
		v.prop("link", p, rim, IRON, alpha)
		v.line(p - U * h * .52, p + U * h * .52, width * .091, MAUVE, alpha, 1.38)
		v.glow(p, h * .91, IRIS, alpha, 1.45)
		v.glow(p + U * h * .29 - brow * .046, .137, SILVER, alpha, 1.58)

func _nightmare(v, e, u: float) -> void:
	if e.phase == "cast":
		var socket: Vector3 = e.hand.lerp(e.left, .37) + U * .34
		v.puff(socket, .89, INK, _away(u), 3, u)
		_eye(v, e, socket, .59, .48 * u, _away(u))
	elif e.phase == "release":
		var tail: Vector3 = e.hand.lerp(e.left, .37) + U * .34
		for j in 3:
			var plume: Vector3 = tail - e.dir * u + e.side * (j - 1.0) * u * .58 + U * u * u
			v.ribbon(plume, tail + e.dir * .55, .29, IRIS if j == 1 else INK, 1.0 - u, 3, u)
	elif e.phase == "flight":
		var head: Vector3 = e.pos
		var wave: float = e.age * 18.0
		v.puff(head, 1.73, INK, .87, 4, u)
		_eye(v, e, head, .98, .56 + .1 * sin(wave), .96)
		if not e.studio:
			var span := _wake_span(e, 2.44)
			var brow: Vector3 = (e.dir * .86 - e.side * .51).normalized()
			var corner := head - brow * .94
			if span < .84:
				return
			# 两缕烟从眼尾反折，中央的黑焰压在眼角后方，瞳孔保持通透。
			v.ribbon(corner, head - e.dir * span + U * .18, .634, INK, .87, 3, u)
			for k: int in [-1, 1]:
				var last := corner
				for j in range(1, 6):
					var f := .2 * j
					var rise := sin(PI * f) * (.24 + .12 * cos(wave - 3.2 * f)) + .41 * f
					var smoke: Vector3 = corner.lerp(head - e.dir * span, f)
					smoke += U * (rise * k + .14 * f) + e.side * (.34 * sin(4.9 * f - wave * .65) * f * k)
					v.ribbon(last, smoke, .49 - .36 * f, IRIS if k > 0 else INK, .91 - .45 * f, 4, u)
					last = smoke
			return
		for j in 3:
			var ash: Vector3 = head - e.dir * (1.44 + .26 * j) + U * (.3 + sin(wave + j) * .28) + e.side * (j - 1.0) * .39
			v.ribbon(head, ash - e.dir * .73, .76, IRIS if j == 1 else INK, .86, 3 if j == 1 else 4, u)
	elif e.phase == "impact":
		# 眼睑先在命中高度闭合，再从肩侧向上收去，避免触身一帧突然跳高。
		var p: Vector3 = e.pos + U * .69 * _away(u * 1.72)
		var a := _fade(u, .64)
		_eye(v, e, p, .89, .55 * (1.0 - _away(u * 1.53)), a)
		for j in 5:
			var s: Vector3 = e.side * (.31 * j - .62)
			var bottom: Vector3 = p + s * .72 - U * (1.16 * u * u + .19 * sin(j * 1.7))
			v.ribbon(p + s, bottom, .28, INK if j % 2 == 1 else IRIS, .74 * a, 4, u)
		v.puff(p, 1.65 * (1.0 - .5 * u), MAUVE, .55 * _fade(u * 2.0), 4, u)

func _iron_grasp(v, e, u: float) -> void:
	if e.studio:
		_portrait_grasp(v, e, u)
		return
	var span: float = e.r
	if e.phase == "cast":
		var bell: Vector3 = e.hand + U * .39
		v.item("bell", bell, U + e.side * cos(u * 14.0) * .58, .78, BRASS, _away(u))
		for j in 10:
			var spoke := _radial(e, TAU * j / 10.0 + u)
			var tip: Vector3 = v.ground(e.target + spoke * span * .9, .12)
			v.item("link", tip, spoke + U * u, .49, IRIS, u, PI * .5)
			v.line(tip - spoke * .39, tip + spoke * .39, .044, MAUVE, u)
	elif e.phase == "release":
		var fold := _away(u * 4.5)
		var settle := smoothstep(.56, 1.0, u)
		var a := _fade(u, .68)
		var bell: Vector3 = e.target + U * (3.54 - .62 * fold - 2.15 * settle)
		v.item("bell", bell, U + e.side * (cos(u * 36.0) * .47 * (1.0 - fold)), 1.69, GOLD, a)
		v.puff(bell, 2.9 - fold, IRIS, .74 * a, 4, u)
		v.glow(bell - U * .66, .82, GOLD, a)
		v.line(bell - U * 2.0, bell + U * .78, .13, PEARL, _fade(u * 2.8))
		for j in 10:
			var angle := TAU * j / 10.0
			var spoke := _radial(e, angle)
			var root: Vector3 = v.ground(e.target + spoke * span * .95, .06)
			var joint: Vector3 = root - spoke * span * (.07 + .36 * fold) + U * (1.19 + .78 * (j % 2)) * (1.0 - settle)
			var tip: Vector3 = joint.lerp(bell + _radial(e, angle + .48) * .74 + U * (.38 * (j % 2) - .69), fold)
			tip += U * (1.6 * (1.0 - fold))
			_shaft(v, "link", root.lerp(joint, .5), joint - root, .92, root.distance_to(joint) * 1.06, IRON, a, angle)
			_shaft(v, "link", joint.lerp(tip, .5), tip - joint, .68, joint.distance_to(tip) * 1.08, BRASS, a, angle + 1.57)
			v.item("gear", joint, spoke, .47, BRASS, a, 1.57)
			v.ribbon(root, joint, .23, IRIS, .81 * a, 4, u)
			v.ribbon(joint, tip, .21, MAUVE, a * .65, 0, u)
			if j % 2 == 0:
				v.puff(root, .65 + u * 1.24, SMOKE, .47 * a, 1, u)

func _portrait_grasp(v, e, u: float) -> void:
	var center: Vector3 = e.pos + STAGE_WING * .97
	if e.phase == "cast":
		var bell: Vector3 = e.hand + STAGE_WING * .13 + U * .21
		v.item("bell", bell, U + e.side * cos(u * 14.0) * .58, .31, BRASS, _away(u))
		for j in 10:
			var ray := _radial(e, TAU * j / 10.0 + .59 * u)
			var tip := center + ray * .47 + U * .083
			v.item("link", tip, ray + U * u, .17, IRIS, u, PI * .5)
			v.line(tip - ray * .13, tip + ray * .13, .017, MAUVE, u)
	elif e.phase == "release":
		var fold := _away(u * 4.5)
		var settle := smoothstep(.56, 1.0, u)
		var a := _fade(u, .68)
		var bell := center + U * (1.32 - .34 * fold - .71 * settle)
		v.item("bell", bell, U + e.side * (cos(u * 36.0) * .47 * (1.0 - fold)), .49, GOLD, a)
		v.puff(bell, .87 - .24 * fold, IRIS, .61 * a, 4, u)
		v.glow(bell - U * .19, .21, GOLD, a)
		v.line(bell - U * .55, bell + U * .28, .049, PEARL, _fade(u * 2.8))
		for j in 10:
			var angle := TAU * j / 10.0
			var ray := _radial(e, angle)
			var root := center + ray * .47 + U * .031
			var joint := root - ray * (.037 + .071 * fold) + U * (.39 + .18 * (j % 2)) * (1.0 - settle)
			var lock := bell + _radial(e, angle + .37) * .19 + U * (.084 * (j % 2) - .18)
			var tip := joint.lerp(lock, fold) + U * (.47 * (1.0 - fold))
			_shaft(v, "link", root.lerp(joint, .5), joint - root, .23, root.distance_to(joint) * 1.06, IRON, a, angle)
			_shaft(v, "link", joint.lerp(tip, .5), tip - joint, .18, joint.distance_to(tip) * 1.08, BRASS, a, angle + 1.57)
			v.item("gear", joint, ray, .13, BRASS, a, 1.57)
			v.ribbon(root, joint, .061, IRIS, .78 * a, 4, u)
			v.ribbon(joint, tip, .053, MAUVE, a * .61, 0, u)
			if j % 2 == 0:
				v.puff(root + U * .05, .19 + u * .27, SMOKE, .39 * a, 1, u)


# 孙立 · 重钢鞭、双蹄与骑旗
# 孙立按初始投距决定整周数。回采端点与鞭头共用转角，贴脸掷出时不向身后拖出一条长尾。
func _whip_frame(e, age: float, turns: float) -> Transform3D:
	var f := clampf(age / maxf(.01, e.duration - .028), .0, 1.)
	var angle := lerpf(.78, PI * .5 + turns * TAU, f)
	var axis: Vector3 = e.dir * sin(angle) + U * cos(angle)
	var span := maxf(.0, minf(e.age - age, e.age) * float(e.fx.get("proj_speed", 480.)) / 16.)
	var pivot: Vector3 = e.pos - e.dir * span + axis * (.6 * (1. - _away(f * 3.2)) - .21 * f * f)
	pivot += U * minf(.67, e.travel_length * .003) * sin(PI * f)
	var side: Vector3 = e.side
	return Transform3D(Basis(side, axis.cross(side), axis), pivot)

func _whip_throw(v, e, u: float) -> void:
	if e.studio:
		_portrait_whip(v, e, u)
		return
	if e.phase == "cast":
		var axis: Vector3 = U * cos(1.52 * u - .74) + e.dir * sin(1.52 * u - .74)
		var tip: Vector3 = e.hand + axis * 1.49
		_shaft(v, "whip", e.hand + axis * .6, axis, 3.2, 1.8, BRASS, _away(u))
		v.ribbon(e.hand, tip, .23, IRIS, u, 4, u)
		v.line(e.hand, tip, .043, PEARL, u)
		v.glow(tip, .45, GOLD, u)
	elif e.phase == "release":
		var flash: Vector3 = e.hand + e.dir * .81
		v.ribbon(e.hand - e.dir * .41, flash, .43, BRASS, 1.0 - u, 0, u)
		v.ribbon(e.hand + U * .88, flash, .34, IRIS, 1.0 - u, 4, u)
		v.burst(flash, -e.dir, .78, GOLD, u, 3)
	elif e.phase == "flight":
		var turns := clampf(roundf((e.duration - .028) * 3.41), .0, 5.)
		var frame := _whip_frame(e, e.age, turns)
		var axis := frame.basis.z
		var head := frame.origin + axis * 1.09
		var heel := frame.origin - axis * .96
		_shaft(v, "whip", frame.origin, axis, 3.82, 2.18, BRASS, 1., u * 4.8)
		for j in 5:
			var prior: float = maxf(.0, e.age - .018 * (j + 1))
			var last := _whip_frame(e, prior, turns)
			var trail := last.origin + last.basis.z * 1.09
			var drag := last.origin - last.basis.z * .96
			v.ribbon(head, trail, .48 - .061 * j, GOLD, .91 - .12 * j, 0, u)
			v.ribbon(heel, drag, .39 - .052 * j, IRIS, .87 - .14 * j, 6, u)
			head = trail
			heel = drag
			if prior <= .0:break
		v.glow(frame.origin + axis * 1.02, .51, PEARL, .88)
		v.glow(frame.origin - axis * .89, .36, MAUVE, .76)
	elif e.phase == "impact":
		var p: Vector3 = e.pos
		var recoil := u * (2. - u)
		var axis: Vector3 = e.dir * cos(recoil * 3.21) + U * sin(recoil * 3.21)
		var bounce: Vector3 = p - e.dir * (1.09 + .89 * _away(u)) + U * (3.36 * u - 4.1 * u * u)
		_shaft(v, "whip", bounce, axis, 3.82, 2.18, BRASS, _fade(u, .46), 4.8 + recoil * 1.35)
		v.ribbon(p, bounce, .46, IRIS, _fade(u, .25), 4, u)
		v.glow(p, 1.48 - u, GOLD, _fade(u * 2.4), 1.5)
		v.burst(p, e.dir + U * .25, 1.85, GOLD, u, 6)
		for j in 3:
			var spin := TAU * j / 3.0 + u * 4.4
			var hook: Vector3 = p + _radial(e, spin) * (.83 - .49 * u) + U * .62
			v.ribbon(hook, hook - _radial(e, spin + 1.55) * .54, .14, IRIS, _fade(u), 6, u)

# 人物志的投距只有一臂多。离手时握柄在掌中，转过一圈后由鞭尖触及落点。
# 用同一条曲线回采两端的轨迹，拖动时间轴时不依赖上一帧的武器位置。
const PORTRAIT_WHIP_HALF := .46

func _portrait_whip_center(e, t: float) -> Vector3:
	var raised: Vector3 = e.dir * sin(.79) + U * cos(.79)
	var start: Vector3 = e.hand + raised * .31
	var stop: Vector3 = e.target + U * e.aim_height - e.dir * PORTRAIT_WHIP_HALF
	return start.lerp(stop, t) + (U * .14 + e.side * .09) * (4.0 * t * (1.0 - t))

func _portrait_whip_axis(e, t: float) -> Vector3:
	var angle := lerpf(.79, -PI * 1.5, t)
	return e.dir * sin(angle) + U * cos(angle)

func _portrait_whip(v, e, u: float) -> void:
	if e.phase == "cast":
		# 近景能看见模型自带的双鞭。起手只在右腕收紧紫气，出手才出现飞鞭。
		var lift := _portrait_whip_axis(e, .0)
		for k: int in [-1, 1]:
			var coil: Vector3 = e.side * cos(4.7 * u) + lift.cross(e.side) * sin(4.7 * u)
			var edge: Vector3 = e.hand + lift * .18 + coil * k * (.19 - .1 * u)
			v.ribbon(e.hand - lift * .11, edge, .085, IRIS, .77 * u, 4, u)
			v.ribbon(edge, e.hand + lift * .34, .058, GOLD, .83 * u, 0, u)
		v.glow(e.hand + lift * .25, .17, MAUVE, u)
	elif e.phase == "release":
		var flash: Vector3 = e.hand + _portrait_whip_axis(e, .0) * .3
		v.ribbon(e.hand, flash, .13, BRASS, 1.0 - u, 0, u)
		v.ribbon(e.hand + U * .29, flash, .11, IRIS, 1.0 - u, 4, u)
		v.burst(flash, -e.dir, .31, GOLD, u, 3)
	elif e.phase == "flight":
		var center := _portrait_whip_center(e, u)
		var axis := _portrait_whip_axis(e, u)
		_shaft(v, "whip", center, axis, 1.13, PORTRAIT_WHIP_HALF * 2.0, BRASS, 1.0, u * 1.84)
		var head := center + axis * PORTRAIT_WHIP_HALF
		var heel := center - axis * .41
		v.glow(head, .18, PEARL, .88)
		v.glow(heel, .13, MAUVE, .79)
		for j in 8:
			var t := maxf(.0, u - .042 * (j + 1))
			var past := _portrait_whip_center(e, t)
			var spin := _portrait_whip_axis(e, t)
			var edge := past + spin * PORTRAIT_WHIP_HALF
			var grip := past - spin * .41
			v.ribbon(head, edge, .13 - .012 * j, GOLD, .87 - .09 * j, 0, u)
			v.ribbon(heel, grip, .084 - .007 * j, IRIS, .84 - .09 * j, 6, u)
			head = edge
			heel = grip
			if t <= .0:
				break
	elif e.phase == "impact":
		var p: Vector3 = e.pos
		var axis: Vector3 = e.dir * cos(2.76 * u) + U * sin(2.76 * u)
		var bounce: Vector3 = p - e.dir * (PORTRAIT_WHIP_HALF + .17 * _away(u)) + U * (.82 * u - 1.26 * u * u)
		_shaft(v, "whip", bounce, axis, 1.13, PORTRAIT_WHIP_HALF * 2.0, BRASS, _fade(u, .32), 1.84 + u * 2.09)
		v.ribbon(p, bounce, .15, IRIS, _fade(u, .21), 4, u)
		v.glow(p, .53 - .39 * u, GOLD, _fade(u * 2.4), 1.42)
		v.burst(p, -e.dir + U * .39, .63, GOLD, u, 6)
		for j in 3:
			var spin := TAU * j / 3.0 + u * 4.4
			var hook: Vector3 = p + _radial(e, spin) * (.24 - .14 * u) + U * .21
			v.ribbon(hook, hook - _radial(e, spin + 1.55) * .17, .047, IRIS, _fade(u), 6, u)

func _wedge(v, e, u: float) -> void:
	if e.studio:
		_portrait_wedge(v, e, u)
		return
	if e.phase == "cast":
		var root: Vector3 = e.pos + U * .11
		for j in 3:
			var grip: Vector3 = e.hand + e.dir * (.32 * j)
			v.line(root - e.dir * (.91 - .53 * u), grip, .058, IRIS, u)
			v.glow(grip, .29, GOLD, u)
		v.puff(root - e.dir * .41, 1.28 * u, CLAY, u * .55, 1, u)
	elif e.phase == "release":
		var old: Vector3 = e.origin + U * .19
		var strike: Vector3 = e.target + U * .09
		var drive := _away(u * 7.5)
		var a := _fade(u, .43)
		if e.origin.distance_squared_to(e.target) > .04:
			v.puff(old - e.dir * u, 1.16 + u * 1.25, CLAY, .67 * a, 1, u)
			v.ribbon(old + U * .4, strike + U * .86, .31, IRIS, .7 * _fade(u * 2.86), 4, u)
		_shaft(v, "whip", strike - e.dir * .93 + U * (2.62 - 1.56 * drive), -U + e.dir * .32, 4.36, 2.56, GOLD, _fade(u * 1.5))
		v.glow(strike, 1.34, PEARL, _fade(u * 3.5), 1.6)
		var crack: Vector3 = v.ground(strike - e.dir * e.r, .09)
		for j in 5:
			var s := .5 * j - 1.0
			var middle: Vector3 = v.ground(strike + e.dir * e.r * s * .86 + e.side * .14 * cos(j * 3.1), .09)
			v.ribbon(crack, middle, .44, INK, a, 4, u)
			v.line(crack, middle, .083, MAUVE, .82 * a)
			crack = middle
			for k: int in [-1, 1]:
				var side: Vector3 = e.side * float(k)
				var f := clampf(u * (1.0 + .18 * cos(j + float(k))), .0, 1.0)
				var stone: Vector3 = v.ground(middle + side * ((1.77 - .66 * s * s) * _away(f)), .11 + 4. * f * (1. - f) * (1.53 - s * s * .94))
				v.item("chunk", stone, side + U * sin(f * 6.8), .94 - .48 * s * s, CLAY, a, j + f * 6.6)
				if j % 2 == 1:
					var wedge := middle + side * .72 * drive
					_shaft(v, "stone", wedge, U + side * .72, 1.17, (1.22 + .18 * k) * drive * a, SMOKE, a, j + .4 * k)
					v.puff(wedge + side * f * 1.72 + U * .43, 1.44 + u * 1.5, CLAY, a * .79, 1, f)
				else:
					v.ribbon(middle, stone, .49, GOLD, a * .72, 1, f)
					v.line(middle, middle + side * (1.96 - s * s) + e.dir * (.42 * k), .069, IRIS, a)

func _portrait_wedge(v, e, u: float) -> void:
	var strike: Vector3 = e.pos + STAGE_WING * .83 + U * .076
	if e.phase == "cast":
		var foot: Vector3 = e.pos - STAGE_WING * .21 + U * .083
		for j in 3:
			var grip: Vector3 = e.hand + e.dir * (.113 * j)
			v.line(foot, grip, .024, IRIS, u)
			v.glow(grip, .12, GOLD, u)
		v.puff(foot, .56 * u, CLAY, u * .48, 1, u)
	elif e.phase == "release":
		var step_from: Vector3 = e.pos + (e.origin - e.pos).limit_length(.93) + STAGE_BACK * .28 + U * .11
		var drive := _away(u * 7.5)
		var a := _fade(u, .43)
		v.puff(step_from, .41 + u * .51, CLAY, .53 * a, 1, u)
		v.ribbon(step_from + U * .14, strike + U * .29, .13, IRIS, .63 * _fade(u * 2.86), 4, u)
		var tilt := (U + STAGE_WING * .27).normalized()
		_shaft(v, "whip", strike + tilt * (.89 - .52 * drive), -tilt, 1.36, .89, GOLD, _fade(u * 1.5))
		v.glow(strike, .49, PEARL, _fade(u * 3.5), 1.38)
		var crack := strike - STAGE_BACK * .71
		for j in 5:
			var s := .5 * j - 1.0
			var middle := strike + STAGE_BACK * (.59 * s) + STAGE_WING * (.057 * cos(j * 3.1))
			v.ribbon(crack, middle, .14, INK, a, 4, u)
			v.line(crack, middle, .03, MAUVE, .82 * a)
			crack = middle
			for k: int in [-1, 1]:
				var side := STAGE_WING * float(k)
				var f := clampf(u * (1.0 + .18 * cos(j + float(k))), .0, 1.0)
				var rock := middle + side * ((.47 - .21 * s * s) * _away(f)) + U * (4.0 * f * (1.0 - f) * (.43 - .21 * s * s))
				v.item("chunk", rock, side + U * sin(f * 6.8), .24 - .11 * s * s, CLAY, a, j + f * 6.6)
				if j % 2 == 1:
					var wedge := middle + side * .17 * drive
					_shaft(v, "stone", wedge, U + side * .72, .33, (.43 + .065 * k) * drive * a, SMOKE, a, j + .4 * k)
					v.puff(wedge + side * f * .31 + U * .13, .38 + u * .33, CLAY, a * .62, 1, f)
				else:
					v.ribbon(middle, rock, .16, GOLD, a * .68, 1, f)
					v.line(middle, middle + side * (.53 - .24 * s * s) + STAGE_BACK * (.11 * k), .021, IRIS, a)

func _whip_grip(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	if not e.studio:
		_whip_recoil(v, e, u)
		return
	var axis: Vector3 = (e.dir + U * (1.16 - .64 * u) + e.side * .24).normalized()
	var a := sin(u * PI)
	_shaft(v, "whip", e.hand + axis * .91, axis, 3.75, 2.34, BRASS, .92 * a)
	v.ribbon(e.hand, e.hand + axis * 2.08, .35, BRASS, .68 * a, 0, u)
	for j in 6:
		var p: Vector3 = e.hand + axis * (.46 + .29 * j)
		var hot := maxf(.0, 1.0 - absf(j - 6.5 * u) * .52)
		v.line(p - e.side * .18, p + e.side * .18, .093, PEARL, hot * a)
		v.glow(p, .38, GOLD, hot * a)
	if e.trigger == "crit":
		var point: Vector3 = e.target + U * 1.07
		v.burst(point, e.dir + U * .43, .95, GOLD, u, 3)
		v.line(point - U * .51, point + U * .52, .082, PEARL, _fade(u * 2.48))
	else:
		var tip: Vector3 = e.hand + axis * (1.97 * (1.0 - u)) + e.side * sin(PI * u) * .72
		if e.trigger == "lifesteal":
			tip = (e.target + U).lerp(e.hand, _away(u)) + U * .29 * a
		v.ribbon(tip, e.hand, .32, RUBY, a, 6, u)
		v.glow(e.hand, .41, SCARLET, a * .79)

func _whip_recoil(v, e, u: float) -> void:
	var crit: bool = e.trigger == "crit"
	var drain: bool = e.trigger == "lifesteal"
	var hand: Vector3 = e.hand
	# 接触点留在受击者迎鞭一侧。触发当帧已击中，随后鞭尖从马颈外侧翻起。
	var hit: Vector3 = e.target + U * (e.aim_height * .93) - e.dir * .19 + e.side * .17
	var span := hit.distance_to(hand)
	var lift := _away(u * 2.21) if crit else 1.0
	var crest := sin(PI * clampf(u * 1.31, .0, 1.0))
	var raised: Vector3 = (e.dir * 1.12 - e.side * (.31 + .26 * crest) + U * (.61 + .45 * crest)).normalized()
	var axis := raised
	var reach := 1.97
	if crit and (hit - hand).dot(e.dir) > .24:
		axis = (hit - hand).normalized().slerp(raised, lift)
		reach = lerpf(clampf(span, 1.24, 2.11), reach, lift)
	var a := _fade(u, .66) * (1.0 if crit else _away(u * 5.8))
	var tip := hand + axis * reach
	var length := reach / .854
	var across: Vector3 = e.side.cross(axis).normalized()
	# 模型握心在 -.354，九道节肩从 -.201 起，每三节一道铜箍。
	_shaft(v, "whip", hand + axis * (.354 * length), axis, 3.56, length, BRASS, a * .96, .46 * crest)
	v.ribbon(hand + axis * (.16 * length), tip, .24, FLAME, a * .68, 0, u)
	for j in 9:
		var toward := 1.0 - smoothstep(.0, .12, absf(u - (.025 + .034 * j)))
		var t := clampf((u - .3 - .044 * (8 - j)) / .31, .0, 1.0)
		var back := sin(PI * t)
		var hot := maxf(toward, back * .86)
		var kick := sin(TAU * t) * (1.0 - t)
		var p := hand + axis * ((.153 + .074 * j) * length - .136 * kick)
		var half_bar := across * (.157 - .006 * j + .153 * hot)
		if j % 3 == 0:
			_plate(v, "coin", p, across, axis + across * (.49 * kick), .388 - .015 * j, GOLD, a)
		v.line(p - half_bar, p + half_bar, .069 + .073 * hot, FLAME.lerp(PEARL, hot), a * (.47 + .53 * hot), 1.57)
		if hot > .48:
			v.glow(p + half_bar * .66, .39 + .22 * hot, GOLD, smoothstep(.48, .96, hot) * a, 1.52)
	if crit:
		# 只追出一段翻梢的短弧，前端随鞭收走。骑手跑开后不从旧落点拉出长线。
		var wake := _fade(u / .83, .42) * (1.0 - smoothstep(2.46, 3.05, span))
		if wake > .008:
			var prev := hit
			for j in 6:
				var f := lerpf(.78 * smoothstep(.15, .78, u), 1.0, j * .2)
				var edge: Vector3 = hit.lerp(tip, f) + (e.dir * .48 + e.side * .41) * (sin(PI * f) * lift)
				if j > 0:
					v.ribbon(prev, edge, .16 + .37 * sin(PI * (j - .5) / 5.0), GOLD.lerp(PEARL, f), wake, 0, u)
				prev = edge
			v.glow(tip, .63, GOLD, wake, 1.62)
		var flash := _fade(u / .57, .13)
		v.glow(hit, .87, FLAME, flash, 1.58)
		# 吮血与蓄势不掉甲片；只有钢鞭重击才从迎鞭侧打落铜鳞。
		Steel.chip(v, "scale", hit, (e.dir - e.side * .61) * .87, .42, .29, BRASS, u * 1.24)
		v.line(hit - e.side * .42 + U * .21, hit + e.side * .42 - U * .21, .14, PEARL, flash, 1.65)
		# 拆成快慢两束。亮头拖着橙色短尾，弹开后沿各自的抛物线下坠。
		for j in 5:
			var t := u / (.69 + .068 * ((j * 3) % 5))
			if t >= 1.0:
				continue
			var ray := _radial(e, (j - 2.0) * .76 + .17 * sin(j * 3.4 + e.seed * TAU))
			var delta := ray * (1.46 + .37 * cos(2.2 * j))
			var speed := 2.39 + .97 * sin(2.36 * j + .39)
			var head := hit + delta * t + U * (speed * t - (speed + .76) * t * t)
			var past := maxf(.0, 1.09 * t - .21)
			var tail := hit + delta * past + U * (speed * past - (speed + .76) * past * past)
			var shine := _fade(t, .54)
			v.line(tail, head, .115 - .046 * t, FLAME if j % 2 else GOLD, shine, 1.68)
			if j % 2 == 0:
				v.glow(head, .38 - .18 * t, GOLD, shine, 1.58)
	elif drain:
		var pull := _away(u * 1.17)
		var bead: Vector3 = hit.lerp(hand, pull) + (e.side * .62 + U * .21) * sin(PI * pull)
		var tail: Vector3 = hit.lerp(hand, pull * pull) + (e.side * .62 + U * .21) * sin(PI * pull * pull)
		v.ribbon(tail, bead, .29, RUBY, a, 6, u)
		v.ribbon(bead, hand, .129, SCARLET, a, 6, u)
		v.glow(bead, .45, RUBY, a, 1.44)
		v.glow(hand, .38, SCARLET, a * pull)
	else:
		# 学得时只在鞭身走光。
		v.glow(hand.lerp(tip, _away(u * 1.26)), .51, GOLD, a, 1.34)

func _riders(v, e, u: float) -> void:
	if e.studio:
		_portrait_riders(v, e, u)
		return
	if e.phase == "cast":
		for j in 3:
			var dash: Vector3 = v.axis(.6 + TAU * float(j) / 3.0)
			var flag: Vector3 = e.pos + dash * (.46 + .54 * u) + U * (1.3 + .28 * u)
			v.item("banner", flag, U + dash * .28, 1.08, IRIS, _away(u), .6 + TAU * j / 3.0)
			v.ribbon(e.hand, flag, .19, GOLD, u * .63, 6, u)
		v.glow(e.hand, .58, MAUVE, u)
	elif e.phase == "release":
		# 召唤会就近寻找空格，骑旗只落在实际可见的格子。
		var a := _fade(u, .46)
		v.glow(e.origin + U * 1.35, 1.35, MAUVE, _fade(u * 2.4))
		for j in mini(3, e.points.size()):
			var foot: Vector3 = e.points[j]
			var path: Vector3 = (foot - e.origin).slide(U).normalized()
			if path.is_zero_approx():
				path = e.dir
			var across := path.cross(U)
			var launch: Vector3 = e.origin + path + U * 1.58
			var wavering := sin(u * 14.0 + j * 2.0)
			var mast := (U + path * (.33 - .12 * wavering)).normalized()
			var raised := 1.68 + 1.52 * _away(u * 3.7) - .54 * u * u
			var flag := foot + mast * raised * .47
			v.ribbon(launch, flag, .45, IRIS, .6 * _fade(u * 1.77), 6, u)
			v.item("banner", flag, mast, raised, IRIS, a, atan2(path.z, path.x))
			v.item("whip", flag + across * .37, U + across * .46, 1.6, BRASS, .76 * a)
			var knot := flag + mast * raised * .43
			v.ribbon(knot, knot + U * (.21 * wavering - .26) - path * 1.45, .31, GOLD, a, 6, u)
			for k: int in [-1, 1]:
				var hoof: Vector3 = v.ground(foot + across * (.45 * k) + path * (.31 * k), .11)
				var heel := hoof - path * .34
				var toe := hoof + path * .34
				v.ribbon(heel + across * .26, toe + across * .18, .17, MAUVE, a, 6, u)
				v.ribbon(toe + across * .18, toe + path * .09, .16, GOLD, a, 6, u)
				v.ribbon(toe + path * .09, toe - across * .18, .16, GOLD, a, 6, u)
				v.ribbon(toe - across * .18, heel - across * .26, .17, MAUVE, a, 6, u)
				var stamp := clampf((u - .04 * j - .04 * (k + 1)) * 1.41, .0, 1.)
				var dust: Vector3 = v.ground(hoof - path * stamp * 1.68, .21 + stamp * .44)
				v.puff(dust, .93 + stamp * 1.31, CLAY, .78 * a * _away(stamp * 9.), 1, stamp)

func _portrait_riders(v, e, u: float) -> void:
	if e.phase == "cast":
		for j in 3:
			var path: Vector3 = v.axis(.6 + TAU * j / 3.0)
			var mid: Vector3 = e.pos + path * (.58 + .41 * u) + U * (.57 + .27 * u)
			_held_banner(v, mid, (U + path * .19).normalized(), path.cross(U), .53, IRIS, _away(u))
			v.ribbon(e.hand, mid, .071, GOLD, u * .51, 6, u)
		v.glow(e.hand, .21, MAUVE, u)
	elif e.phase == "release":
		var a := _fade(u, .46)
		v.glow(e.hand, .34, MAUVE, _fade(u * 2.4))
		# 镜像在台后方入场。阵旗沿各自的入场方向插在台缘，旗面向场内收。
		for j in mini(3, e.points.size()):
			var approach: Vector3 = (e.points[j] - e.origin).slide(U)
			var path := approach.normalized()
			if path.is_zero_approx():
				path = e.dir
			var foot: Vector3 = e.origin + approach.limit_length(1.17)
			var across := path.cross(U)
			var flutter := sin(u * 14.0 + j * 2.0)
			var mast := (U + across * .083 - path * .11).normalized()
			var raised := .68 + .54 * _away(u * 3.7) - .21 * u * u
			var middle := foot + mast * raised * .5
			var hem := (-path + across * (.61 + .15 * flutter)).normalized()
			_held_banner(v, middle, mast, hem, raised, IRIS, a)
			v.ribbon(e.hand, middle, .12, IRIS, .41 * _fade(u * 1.77), 6, u)
			v.item("whip", middle + across * .17, U + across * .29, .65, BRASS, .72 * a)
			var knot := foot + mast * raised * .94
			v.ribbon(knot, knot + U * (.083 * flutter - .091) + hem * .51, .083, GOLD, a, 6, u)
			for k: int in [-1, 1]:
				var hoof := foot + across * (.17 * k) + path * (.084 * k) + U * .05
				var heel := hoof - path * .14
				var toe := hoof + path * .12
				v.ribbon(heel + across * .084, toe + across * .067, .055, MAUVE, a, 6, u)
				v.ribbon(toe + across * .067, toe + path * .038, .053, GOLD, a, 6, u)
				v.ribbon(toe + path * .038, toe - across * .067, .053, GOLD, a, 6, u)
				v.ribbon(toe - across * .067, heel - across * .084, .055, MAUVE, a, 6, u)
				v.puff(hoof - path * u * .63 + U * (.076 + .15 * u), .39 + u * .41, CLAY, .58 * a, 1, u)


# 郝思文 · 井宿和六棱霜晶
func _snowflake(v, e, u: float) -> void:
	var size := .31 if e.studio else 1.0
	if e.phase == "cast":
		var star: Vector3 = e.pos + U * 1.58 + e.dir * (.37 + .46 * u)
		if e.studio:
			star = e.hand + STAGE_WING * .19 - U * .17
		for j in 6:
			var a := TAU * j / 6.0 + 1.35 * u
			var r: Vector3 = U * cos(a) + e.side * sin(a)
			v.item("crystal", star + r * (.74 - .5 * u) * size, -r, .46 * size, ICE, _away(u), a)
		v.puff(star, .86 * size, SILVER, u, 7, u)
	elif e.phase == "release":
		var p: Vector3 = e.target + U * .12
		var span: float = e.r
		if e.studio:
			p = e.pos + STAGE_WING * .76 + U * .095
			span = .51
		var grow := _away(u * 2.7)
		var breath := _fade(u, .44)
		v.line(p + U * (3.9 - 2.0 * grow) * size, p, .13 * size, SILVER, _fade(u * 3.4))
		v.puff(p + U * .48 * size, (1.3 + grow * 1.56) * size, ICE, .92 * _fade(u * 1.42), 7, u)
		for j in 6:
			var axis := _radial(e, TAU * j / 6.0 + .13)
			var across := axis.cross(U)
			var end: Vector3 = v.ground(p + axis * span * (.14 + .86 * grow), .12)
			var joint := p.lerp(end, .54 + .045 * sin(j * 2.78))
			v.ribbon(p, end, .83 * size, ICE, breath * .96, 7, u)
			for k: int in [-1, 1]:
				var branch: Vector3 = joint + (axis + across * float(k)) * span * (.21 + .03 * cos(j + k)) * grow
				v.ribbon(joint, branch, .34 * size, ICE, breath * .93, 7, u)
				v.line(joint.lerp(branch, .51), branch - axis * .65 * size, .053 * size, SILVER, breath * .74)
			var fang := (U * (1.15 + .47 * cos(j * 3.1)) + axis).normalized()
			v.item("crystal", end + fang * .48 * breath * size, fang, ((1.47 + .34 * cos(j * 2.46)) * breath + .03) * size, ICE, breath, j * .4)
			v.puff(end + (U * .32 - axis * .38) * size, (1.55 + 2.06 * u) * size, SILVER, breath * .76, 1, u)

func _pearl(v, e, p: Vector3, angle: float, size: float, a: float) -> void:
	v.glow(p, size * 1.25, ICE, a, 1.3)
	for j in 4:
		var spoke: Vector3 = e.side * cos(angle + PI * j * .5) + U * sin(angle + PI * j * .5)
		var tip := p + spoke * size * .4
		v.item("crystal", tip, spoke + e.dir * .4, size * .84, SILVER, a, angle)
		v.line(tip, p + e.dir * size * .56, .041, ICE, a)

func _ankle_ice(v, e, u: float) -> void:
	if e.phase == "cast":
		_pearl(v, e, e.hand + U * .37, u * 3.5, .27 + u * .47, _away(u))
	elif e.phase == "release":
		var residue: Vector3 = e.hand + U * .37
		for j in 4:
			var old: Vector3 = residue + e.side * cos(j * 2.6) * u * .76 - e.dir * u * .5 + U * (u * .6 - u * u)
			v.item("crystal", old, U + e.dir * sin(j + u * 6.0), .27, ICE, 1.0 - u, j + 4.0 * u)
		v.puff(residue, .77 + .55 * u, ICE, .74 * (1.0 - u), 7, u)
	elif e.phase == "flight":
		if not e.studio:
			_ice_spindle(v, e, u)
			return
		_pearl(v, e, e.pos, 3.5 + e.age * 9.4, 1.04, 1.0)
		v.ribbon(e.pos - e.dir * 2.38, e.pos, .81, ICE, .84, 7, u)
		v.ribbon(e.pos - e.dir * 1.87 + U * .38, e.pos, .49, Color("3089e2"), .72, 4, u)
		v.line(e.pos - e.dir * 1.11, e.pos, .073, SILVER, .8)
	elif e.phase == "impact":
		var cuff: Vector3 = e.target + U * .27
		var grip := _away(u * 3.2)
		var a := _fade(u, .7)
		v.ribbon(e.pos, cuff, .48, SILVER, _fade(u * 2.2), 7, u)
		v.burst(e.pos, -U, .85, ICE, u, 4, 5)
		for k: int in [-1, 1]:
			var side: Vector3 = e.side * float(k)
			var fit := clampf((e.aim_height - 1.) * .31, -.07, .2)
			var p := cuff + side * (1.19 - (.73 - fit) * grip)
			if not e.studio:
				p = v.ground(p, .27)
				var shard: Vector3 = p + e.dir * .19 * k
				Steel.chip(v, "crystal", shard, side * .73 - e.dir * .26, .34, .29, ICE, u)
			var incline := (U - side * (.12 + .54 * grip)).normalized()
			v.item("crystal", p + incline * .18, incline, 1.13, ICE, a, k * .42)
			v.item("crystal", p + e.dir * .3, incline + e.dir * .46, .78, SILVER, .84 * a, k * .67)
			v.line(p + e.dir * .42, cuff + e.dir * .4, .081, SILVER, a)
			v.puff(p - U * .11, .94, ICE, a * .59, 7, u)

func _ice_spindle(v, e, u: float) -> void:
	var core: Vector3 = e.pos
	var angle: float = 3.5 + e.age * 9.4
	var span := _wake_span(e, 2.67)
	# 珠心为一枚长晶，四棱的尖端反向张开，收拢的根部留出冰蓝珠光。
	_shaft(v, "crystal", core, e.dir, 1.12, 1.29, ICE, 1.0, angle)
	v.glow(core + e.dir * .193, .839, ICE, .92, 1.36)
	for j in 4:
		var turn := angle + PI * j * .5
		var spoke: Vector3 = e.side * cos(turn) + U * sin(turn)
		var root: Vector3 = core + e.dir * .239 + spoke * .101
		var tip: Vector3 = core - e.dir * .47 + spoke * (.664 + .043 * sin(turn * 2.0))
		_shaft(v, "crystal", root.lerp(tip, .5), tip - root, .753, tip.distance_to(root), SILVER, 1.0, turn)
		v.line(core + e.dir * .486, tip, .047, SILVER, .82)
		if j % 2 != 0 or span <= .51:
			continue
		var last := tip
		for k in range(1, 7):
			var f := k / 6.0
			var twist := turn - 3.15 * f
			var ray: Vector3 = e.side * cos(twist) + U * sin(twist)
			var p: Vector3 = core - e.dir * lerpf(.47, span, f) + ray * (.631 - .48 * f)
			v.ribbon(last, p, .373 - .268 * f, ICE if j == 0 else SILVER, .94 - .58 * f, 7, u)
			last = p
	v.ribbon(core, core - e.dir * span, .464, Color("3089e2"), .71, 7, u)

func _well_stars(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var lift: Vector3 = e.pos + U * (maxf(1.63, e.hand.y - e.pos.y - .24) + 1.16 * _away(u))
	var size := .55 if e.studio else 1.0
	if e.studio:
		lift = e.pos + U * (.67 + .41 * _away(u))
	if e.trigger == "regen" and not e.studio:
		# 学习时井宿八星展开；回复时四点沿双肩收进，降低反复出现的遮挡。
		for j in 4:
			var spoke := _radial(e, .79 + j * PI * .5)
			var join: Vector3 = e.pos + U * (1.23 + .21 * sin(PI * u))
			var tip := join + spoke * (.84 - .53 * _away(u))
			var a := .72 * sin(u * PI)
			v.ribbon(tip + U * .46, tip, .18, SPRING, a, 4, u)
			v.glow(tip, .26, SILVER, a, 1.09)
		return
	var a: float = sin(PI * u)
	for j in 4:
		var spoke := _radial(e, PI * .5 * j + u * .53 - .4)
		var span := (1.56 - .74 * u) * size
		var offset := spoke.cross(U) * .36 * span
		var tip := lift + spoke * span
		v.ribbon(tip + offset, lift - spoke * span + offset, .22 * size, SPRING, a * .91, 0, u)
		v.ribbon(tip + offset - (U * .87 + spoke * .32) * size, tip + offset, .27 * size, SPRING, a * .72, 4, u)
		v.glow(tip + offset, .41 * size, SILVER, a)
		v.glow(tip - offset, .49 * size, SPRING, a, 1.24)
	v.puff(lift, 1.62 * size, SPRING, .39 * a, 1, u)

func _ice_lances(v, e, u: float) -> void:
	if e.studio:
		_portrait_lances(v, e, u)
		return
	var apex: Vector3 = e.pos + U * 1.48
	if e.phase == "cast":
		for j in 3:
			var spoke := _radial(e, TAU * j / 3.0)
			var axis := (spoke * .43 - U).normalized()
			var shaft := apex + spoke * (.87 + u * .87) + U * 1.54
			v.item("spear", shaft, axis, 2.81, ICE, _away(u))
			v.item("crystal", shaft + axis * 1.23, axis, 1.0, SILVER, _away(u))
			v.ribbon(shaft + U, shaft - U, .33, ICE, u, 7, u)
	elif e.phase == "release":
		# 枪尖下探对齐下一次周期判定。留下的冰棱驻在上一拍的角度，不随枪倒转。
		var tick := maxf(.04, float(e.fx.get("tick", .5)))
		var beat: float = e.age / tick
		var t := fmod(beat, 1.0)
		var expand := _away(beat * 1.45)
		var a := _fade(u, .93)
		var stop := smoothstep(.91, 1.0, u)
		for j in 3:
			var base_angle := TAU * j / 3.0
			var angle := base_angle + beat * 1.37
			var spoke := _radial(e, angle)
			var tangent := _radial(e, angle + PI * .5)
			var height := 1.89 * (1.0 - expand) + .23 + 1.38 * sin(PI * t)
			var tip: Vector3 = v.ground(e.pos + spoke * lerpf(2.18, e.r * .92, expand) * (1.0 - .13 * stop), height)
			var axis := (tangent * (.13 + expand) + spoke * .26 - U * (1.79 - .91 * sin(PI * t))).normalized()
			var tail := tip - axis * 2.96
			v.item("spear", tip.lerp(tail, .5), axis, 2.96, ICE, a, angle)
			v.item("crystal", tip + axis * .09, axis, 1.32, SILVER, a, -angle)
			v.ribbon(tail + U * .72, tip, .86, ICE, a * .82, 7, t)
			v.line(tail, tip, .053, SILVER, a * .84)
			var wake := tip
			for k in 4:
				var drift := (k + 1.0) * .25
				var wind := _radial(e, angle - .94 * drift)
				var trail: Vector3 = e.pos + wind * lerpf(2.18, e.r * (.92 - drift * .24), expand)
				trail.y = tip.y + drift * (1.94 - .84 * drift)
				v.ribbon(wake, trail, 1.05 - drift * .47, ICE, a * (.87 - drift * .52), 7, t)
				wake = trail
			v.glow(tip, .81, ICE, a)
			v.ribbon(apex + spoke * .74, tip, 1.14, ICE, a * .41, 4, t)
			if beat >= 1.0:
				var previous := _radial(e, base_angle + floorf(beat) * 1.37)
				var foot: Vector3 = v.ground(e.pos + previous * e.r * .92, .15)
				var crack := (1.0 - t) * a
				v.ribbon(foot - previous * 3.68, foot, .55, SILVER, crack * .76, 7, t)
				v.item("crystal", foot + U * .48, U + previous * .73, 1.74 - .96 * t, ICE, crack, angle)
				v.puff(foot + U * .28, 1.39 + 1.94 * _away(t), ICE, crack * .78, 1, t)

func _portrait_lances(v, e, u: float) -> void:
	if e.phase == "cast":
		for j in 3:
			var spoke := _radial(e, TAU * j / 3.0)
			var axis := (spoke * .43 - U).normalized()
			var shaft: Vector3 = e.pos + spoke * (.47 + .31 * u) + U * (1.06 + .23 * spoke.dot(STAGE_BACK))
			v.item("spear", shaft, axis, .83, ICE, _away(u))
			v.item("crystal", shaft + axis * .38, axis, .29, SILVER, _away(u))
			v.ribbon(shaft + U * .31, shaft - U * .31, .11, ICE, u, 7, u)
	elif e.phase == "release":
		var beat: float = e.age / maxf(.04, float(e.fx.get("tick", .5)))
		var t := fmod(beat, 1.0)
		var expand := _away(beat * 1.45)
		var a := _fade(u, .93)
		var radius := lerpf(.79, 1.073, expand) * (1.0 - .13 * smoothstep(.91, 1.0, u))
		for j in 3:
			var home := TAU * j / 3.0
			var angle := home + beat * 1.37
			var spoke := _radial(e, angle)
			var tangent := _radial(e, angle + PI * .5)
			# 枪尖在同一拍扎进台面，背后跃高，身前贴膝掠过。
			var rear := .5 + .5 * spoke.dot(STAGE_BACK)
			var height := .17 + (1.0 - expand) * .44 + (.19 + .41 * rear) * sin(PI * t)
			var tip: Vector3 = e.pos + spoke * radius + U * height
			var axis := (tangent * (.13 + expand) + spoke * .29 - U * (1.78 - .89 * sin(PI * t))).normalized()
			var length := .78 + .18 * rear
			var tail := tip - axis * length
			v.item("spear", tip.lerp(tail, .5), axis, length, ICE, a, angle)
			v.item("crystal", tip + axis * .038, axis, .41, SILVER, a, -angle)
			v.ribbon(tail + U * .13, tip, .24, ICE, a * .82, 7, t)
			v.line(tail, tip, .027, SILVER, a * .84)
			var wake := tip
			for k in 4:
				var f := (k + 1.0) * .25
				var wind := _radial(e, angle - .94 * f)
				var trail: Vector3 = e.pos + wind * (radius - .17 * f) + U * (height + f * (.49 - .17 * f))
				v.ribbon(wake, trail, .31 - .17 * f, ICE, a * (.87 - f * .52), 7, t)
				wake = trail
			v.glow(tip, .21, ICE, a)
			v.ribbon(e.pos + spoke * .56 + U * .51, tip, .26, ICE, a * .43, 4, t)
			if beat >= 1.0:
				var previous := _radial(e, home + floorf(beat) * 1.37)
				var foot: Vector3 = e.pos + previous * 1.073 + U * .052
				var crack := (1.0 - t) * a
				v.ribbon(foot - previous * .52, foot, .14, SILVER, crack * .76, 7, t)
				v.item("crystal", foot + U * .136, U + previous * .73, .48 - .26 * t, ICE, crack, angle)
				v.puff(foot + U * .09, .38 + .47 * _away(t), ICE, crack * .68, 1, t)


# 邓飞 · 铁链的相邻环绕长轴交错九十度。落钩回程才加入重力弧垂。
func _links(v, start: Vector3, stop: Vector3, bend: Vector3, count: int, a: float, twist: float) -> void:
	var last := start
	for j in count:
		var t := (j + 1.0) / float(count)
		var next := start.lerp(stop, t) + bend * (4.0 * t * (1.0 - t))
		var gap := next - last
		if gap.length_squared() > .0001:
			v.item("link", last.lerp(next, .5), gap, gap.length() * 1.19, IRON, a, twist + (j % 2) * PI * .5)
		last = next

func _flail_head(v, p: Vector3, axis: Vector3, roll: float, a: float) -> void:
	# 两面铆钉拱壳共用一圈铁齿，旋转时齿缘和弹芯相互咬合。
	var normal := U * cos(roll) + axis.cross(U) * sin(roll)
	for k: int in [-1, 1]:
		var face := normal * float(k)
		var frame := Basis(face.cross(axis), face, axis) * Basis.from_scale(Vector3(.78, 1.62, .78))
		v.prop("shield", p + face * .15, frame, IRON, a)
	_plate(v, "gear", p, axis, normal, 1.06, BRASS, a)

func _flails(v, e, u: float) -> void:
	if e.phase == "cast":
		for k: int in [-1, 1]:
			var hand: Vector3 = e.hand if k > 0 else e.left
			var spoke := _radial(e, .73 + u * 2.4 + (.0 if k == 1 else PI))
			var weight := hand + spoke * (.74 + u * .64) - U * (.84 - .79 * u)
			_links(v, hand, weight, -U * (.31 - u * .26), 4, _away(u), u * 2.1)
			_flail_head(v, weight, spoke.cross(U), u * PI, _away(u))
	elif e.phase == "release":
		var tick := maxf(.04, float(e.fx.get("tick", .4)))
		var beat: float = e.age / tick
		var a := _fade(u, .957)
		var out := _away(e.age * 4.5)
		for j in 2:
			var hand: Vector3 = e.hand if j == 0 else e.left
			var phase := fmod(beat + j * .5, 1.0)
			var angle := 3.13 + j * PI + beat * 2.37 - sin(TAU * beat) * .07
			var spoke := _radial(e, angle)
			var tangent := _radial(e, angle + PI * .5)
			var radius: float = lerpf(1.32, e.r * (.89 - .055 * sin(TAU * phase)), out)
			var height := .29 + .94 * sin(PI * phase) + .42 * (1.0 - out)
			var weight: Vector3 = v.ground(e.pos + spoke * radius, height)
			var start := hand + spoke * 1.38 - U * .05
			weight = start.lerp(weight, out)
			var bend := -tangent * (.49 * out) - U * (.05 + .07 * out)
			_links(v, hand, weight, bend, 7, a, angle * .68)
			_flail_head(v, weight, tangent, angle * 3.0, a)
			var trail: Vector3 = v.ground(e.pos + _radial(e, angle - .53) * radius, height + .12)
			trail = weight.lerp(trail, out)
			v.ribbon(trail, weight, .55, FLAME, .84 * a, 0, phase)
			v.ribbon(trail - spoke * .19 - U * .18, weight, .38, SCARLET, .76 * a, 6, phase)
			v.line(weight - tangent * .54, weight, .065, PEARL, .76 * a)
			if height < .66 and out >= .99:
				var scrape: Vector3 = v.ground(weight, .084)
				var strike := a * (1. - smoothstep(.31, .66, height))
				v.puff(scrape, 1.41, CLAY, strike * .76, 1, phase)
				v.line(scrape - tangent * 1.18 + U * .35, scrape, .059, SCARLET, strike)
				v.glow(scrape, .68, FLAME, strike)

func _gear_fence(v, e, u: float) -> void:
	if e.studio:
		_portrait_gears(v, e, u)
		return
	if e.phase == "cast":
		for j in 3:
			var axis := _radial(e, j * TAU / 3.0 + 1.48 * u)
			var p: Vector3 = e.hand + axis * (.63 - u * .33)
			v.item("gear", p, axis, .59, BRASS, _away(u), .21)
			v.line(p, e.hand, .041, FLAME, u)
	elif e.phase == "release":
		var push := _away(u * 5.1)
		var fall := smoothstep(.47, .95, u)
		var a := _fade(u, .61)
		var last: Vector3
		var hub: Vector3 = e.target + U * .24
		v.item("gear", hub, _radial(e, -push * 3.8), 2.86, BRASS, _fade(u * 1.75))
		v.puff(hub, .9 + 1.43 * push, GOLD, .74 * _fade(u * 2.5), 1, u)
		for j in 9:
			var angle := TAU * j / 8.0
			var axis := _radial(e, angle)
			var tangent := axis.cross(U)
			var wheel: Vector3 = v.ground(e.target + axis * e.r * (.38 + .55 * push), .22 + 1.05 * (1.0 - fall) * push)
			if j > 0:
				v.ribbon(last, wheel, .13, IRON, a, 0, u)
			last = wheel
			if j == 8:
				break
			var normal := (axis * (1.0 - fall) + U * fall).normalized()
			var spin := (push * 3.9 + u * 1.48) * (1.0 if j % 2 == 0 else -1.0)
			var spoke := tangent * cos(spin) + normal.cross(tangent) * sin(spin)
			_plate(v, "gear", wheel, spoke, normal, 2.24, BRASS if j % 2 == 1 else IRON, a)
			v.ribbon(hub + axis * .73 + tangent * .65, wheel - tangent * .37, .28, BRASS, .66 * _fade(u * 1.93), 0, u)
			v.puff(wheel - U * (.84 * (1.0 - fall) * push), 1.72, CLAY, a * .78, 1, u)
			if j % 2 == 0:
				v.line(wheel - tangent, wheel - tangent * 1.32 + U * .53, .091, FLAME, a * .83)
				v.glow(wheel - tangent * 1.08, .5, FLAME, a)

func _portrait_gears(v, e, u: float) -> void:
	if e.phase == "cast":
		for j in 3:
			var ray := _radial(e, TAU * j / 3.0 + 1.48 * u)
			var p: Vector3 = e.hand + ray * (.32 - .13 * u) - U * .18
			v.item("gear", p, ray, .22, BRASS, _away(u), .27)
			v.line(p, e.hand, .022, FLAME, u)
	elif e.phase == "release":
		var push := _away(u * 5.1)
		var fall := smoothstep(.47, .95, u)
		var a := _fade(u, .61)
		var hub: Vector3 = e.pos + STAGE_WING * .75 + U * .071
		v.item("gear", hub, _radial(e, -push * 3.8), .57, BRASS, _fade(u * 1.75))
		v.puff(hub, .29 + .47 * push, GOLD, .68 * _fade(u * 2.5), 1, u)
		var last: Vector3
		# 以落点为轴互相咬合，前低后高。翻倒时绕轮缘转，避免轮心悬空。
		for j in 9:
			var angle := TAU * j / 8.0 + .19
			var radial := STAGE_WING * cos(angle) + STAGE_BACK * sin(angle)
			var tangent := radial.cross(U)
			var radius := .174 + .029 * sin(angle)
			var normal := (radial * (1.0 - fall) - U * fall).normalized()
			var foot := hub - U * .039 + radial * (.29 + .17 * push)
			var wheel := foot + normal.cross(tangent).normalized() * -radius
			if j > 0:
				v.ribbon(last, wheel, .052, IRON, a, 0, u)
			last = wheel
			if j == 8:
				break
			var spin := (push * 3.9 + u * 1.48) * (1.0 if j % 2 == 0 else -1.0)
			var spoke := tangent * cos(spin) + normal.cross(tangent) * sin(spin)
			_plate(v, "gear", wheel, spoke, normal, radius * 2.0, BRASS if j % 2 == 1 else IRON, a)
			v.ribbon(hub + radial * .12 + tangent * .09, wheel, .062, BRASS, .69 * _fade(u * 1.93), 0, u)
			v.puff(foot + U * .038, .32, CLAY, a * .57, 1, u)
			if j % 2 == 0:
				var spark := wheel - tangent * radius
				v.line(spark, spark - tangent * .093 + U * .126, .032, FLAME, a * .83)
				v.glow(spark, .149, FLAME, a)

func _signal_cannon(v, e, u: float) -> void:
	var axis: Vector3 = (U + e.dir * .21).normalized()
	var size := .62 if e.studio else 1.0
	var plume := .35 if e.studio else 1.0
	var muzzle: Vector3 = e.origin + e.side * .72 + axis * 1.74
	if e.studio:
		axis = (U + STAGE_WING * .13).normalized()
		muzzle = e.pos + STAGE_WING * .93 + STAGE_BACK * .11 + axis * 1.74 * size
	var base: Vector3 = v.ground(muzzle - axis * 1.52 * size, .09 * size)
	var support: float = _away(u) if e.phase == "cast" else _fade(u)
	if not e.remote:
		v.item("gear", base, e.dir, .92 * size, IRON, support)
		for k: int in [-1, 1]:
			var foot: Vector3 = base + e.side * (.31 * k) * size
			v.line(foot, muzzle - axis * 1.02 * size, .084 * size, BRASS, support, .49)
	if e.phase == "cast":
		var fuse := muzzle - axis * 1.12 * size
		v.item("cannon", muzzle - axis * .76 * size, axis, 1.52 * size, IRON, _away(u))
		var ember: Vector3 = fuse + e.side * (.46 - u * .36) * size + U * (.63 - .61 * u) * size
		v.line(fuse, ember, .068 * size, BRASS, _away(u))
		v.glow(ember, .37 * size, GOLD, _away(u), 1.47)
		v.puff(ember + U * .19 * size, .43 * size, SMOKE, .76 * u, 1, u)
	elif e.phase == "release":
		var rise := _away(u * 2.45)
		if not e.remote:
			var kick := .21 * sin(PI * _away(u * 3.4)) * size
			var top := muzzle + axis * (1.08 + 3.78 * rise) * plume
			v.item("cannon", muzzle - axis * (.76 * size + kick), axis, 1.52 * size, IRON, _fade(u))
			v.ribbon(muzzle - axis * kick, top, (.84 - .45 * rise) * plume, FLAME, _fade(u * 1.77), 3, u)
			v.line(muzzle - axis * kick, top, .093 * plume, PEARL, _fade(u * 2.45), 1.4)
			v.glow(top, 1.35 * plume, SCARLET, _fade(u, .37), 1.54)
			for j in 4:
				var smoke := muzzle + axis * (.26 + j * .57 + u * u * 1.25) * plume + _radial(e, j * 2.39) * (.19 + .53 * u) * plume
				v.puff(smoke, (.5 + 1.45 * u) * plume, SMOKE, _fade(u, .38) * .62, 1, u)
		# 战场全图同时结算，落火朝向由各落点决定，不从炮口连出跨图弹道。
		for i in e.points.size():
			var hit: Vector3 = e.points[i]
			var slant := sin(hit.x * 2.61 + hit.z * .92)
			var landing := hit
			if e.studio:
				landing = e.pos + ((hit - e.pos) * .82 - STAGE_WING * .69 - STAGE_BACK * .51).limit_length(1.39)
			var sky: Vector3 = landing + axis * (3.24 + .79 * slant) * plume + e.side * slant * 1.15 * plume
			var chest := landing + U * .33 * plume if e.studio else Steel.chest(e, i)
			v.ribbon(sky, chest, .69 * plume, FLAME, _fade(u * 2.7), 3, u)
			if not e.studio:
				v.ribbon(chest, landing + U * .13, .34, GOLD, _fade(u * 4.), 3, u)
			v.puff(landing + U * (.46 + u) * plume, (1.02 + .7 * rise) * plume, SCARLET, .83 * _fade(u * 1.58), 3, u)
			v.puff(landing + U * (.47 + u * 2.32) * plume - e.dir * u * .78 * plume, (1.32 + .69 * rise) * plume, SMOKE, .61 * _fade(u, .43), 1, u)

func _haul_marks(v, e, a: float, size: float, u: float) -> void:
	if a < .01 or e.len < .05 or e.width < .01:
		return
	# 钩拉从出手点沿指定方向一次结算。宽度取整条带宽，端部按半宽外扩，不随收钩退回。
	var half: float = e.width * .5
	var span: float = e.len + 2.0 * half
	var dash := minf(.086 * span, 1.55 * size)
	for j in 3:
		var ahead: float = (span - dash) * (.5 * j) - half
		for k: int in [-1, 1]:
			var offset: Vector3 = e.origin + e.dir * ahead + e.side * (half * k)
			var start: Vector3 = v.ground(offset, .071 * size)
			var end: Vector3 = v.ground(offset + e.dir * dash, .071 * size)
			v.ribbon(start, end, .215 * size, FLAME if j == 2 else GOLD, a, 0, u)

func _haul_contacts(v, e, u: float) -> void:
	# 副爪只在本次真实命中处起屑。被障碍物挡住的敌人只有扣击，不在墙另一边刮出拖痕。
	for i in mini(4, e.origins.size()):
		var from: Vector3 = e.origins[i]
		var to: Vector3 = e.points[i]
		var slide := from.distance_to(to)
		var t := clampf((u - .014 * i) * 3.72, .0, 1.)
		if t <= .0 or t >= 1.:
			continue
		var chest: Vector3 = e.grips[i] + U * (e.heights[i] * .85)
		var a := 1. - t
		var side: Vector3 = e.side if i % 2 == 0 else -e.side
		var edge: Vector3 = chest + side * (.13 + t * .42) + U * (.17 * a)
		v.line(chest - side * .31 + U * .33, edge, .082, PEARL, a, 1.51)
		v.burst(edge, (e.dir + side * .61).normalized(), .63, GOLD, t, 3, 0)
		if slide < .14:
			continue
		var step: Vector3 = v.ground(from.lerp(to, t), .09)
		var skid: Vector3 = v.ground(from.lerp(to, maxf(.0, t - .24)), .08)
		v.ribbon(skid, step, .41, CLAY, .76 * a, 1, t)
		v.puff(step, .38 + .57 * t, CLAY, a * .53, 1, t)

func _haul(v, e, u: float) -> void:
	var casting: bool = e.phase == "cast"
	if not casting and e.phase != "release":
		return
	var size := .34 if e.studio else 1.0
	var hand: Vector3 = e.hand
	var caught: bool = e.longest_pull >= 0
	var haul := .0 if casting else smoothstep(.015, .33 if caught else .48, u)
	var slack := .0 if casting else smoothstep(.33, .91, u)
	var a := _away(u) if casting else _fade(u, .65)
	var markers := smoothstep(.26, .89, u) if casting else _fade(u / (.14 if caught else .48), .12)
	_haul_marks(v, e, .83 * markers, size, u)
	var reach: Vector3 = e.end + U * (e.aim_height if e.studio else 1.21)
	var stop: Vector3 = hand + (e.dir * 1.71 + e.side * .24) * size
	if caught:
		var h: float = e.heights[e.longest_pull] * .86
		reach = e.origins[e.longest_pull] + U * h
		stop = e.grips[e.longest_pull] + U * h
	var length := 1.94 * size
	var shaft: Vector3
	var eye: Vector3
	var bow: Vector3
	var roll: float
	var bite := .0
	if casting:
		var spin := 4.6 * u + 1.68
		var wind := 1.0 - smoothstep(.51, .94, u)
		var cast_out := smoothstep(.54, 1., u)
		shaft = (e.dir * (.96 - .43 * wind) + e.side * (sin(spin) * wind) + U * (.09 + .48 * cos(spin) * wind)).normalized()
		var wrist := hand + shaft * ((.51 + .37 * u) * size) + U * (.12 * size)
		var aim: float = clampf((e.target - e.origin).dot(e.dir), minf(e.len, 2.8 * size), e.len)
		var tip: Vector3 = v.ground(e.origin + e.dir * aim, 1.21 * size) - shaft * (.66 * length)
		eye = wrist.lerp(tip, cast_out) + U * (.44 * size * sin(PI * cast_out))
		bow = (e.side * (.11 * cos(spin)) - U * (.24 + .14 * cast_out)) * size
		roll = PI * .13 - 3.1 * (1.0 - u)
	else:
		# 范围拉拽为即刻结算。只携带兵器与旧位移轨迹，不改变敌人的模型位置或实际落点。
		var tension := sin(PI * haul)
		var cast_out := smoothstep(.0, .091, u)
		var hold := 1. if caught else .64 + .36 * cast_out
		var target := stop if caught else reach.lerp(stop, haul)
		var radial := hand.direction_to(target)
		if radial.is_zero_approx() or absf(radial.y) > .96:
			radial = e.dir
		shaft = (radial + U * (.09 - .17 * haul - .34 * slack) - e.side * (.46 * slack)).normalized()
		length = minf(length, maxf(1.06 * size, hand.distance_to(target) * .83))
		var rest: Vector3 = hand + (e.dir * .72 + e.side * (.23 + .23 * slack) - U * (.31 * slack)) * size
		var flight := target - shaft * (.66 * length)
		eye = rest.lerp(flight, hold * (1. - slack)) + e.side * (.18 * size * tension)
		var low: Vector3 = v.ground(eye + shaft * (.961 * length), .15 * size)
		eye.y = maxf(eye.y, low.y - shaft.y * (.961 * length))
		bow = (e.side * (.13 * tension + .28 * slack * sin(PI * 1.77 * slack)) - U * (.39 - .29 * tension + .23 * slack)) * size
		roll = PI * (.13 + .7 * haul + .21 * sin(PI * slack))
		if caught:
			bite = smoothstep(.017, .12, u) * (1. - slack)
			_haul_contacts(v, e, u)
		if slack > .0:
			var skim := 1.0 - smoothstep(.04 * size, .45 * size, eye.y + shaft.y * (.961 * length) - low.y)
			v.puff(low, (.84 + slack * .63) * size, CLAY, a * slack * skim * .62, 1, u)
	var gauge := minf(3.25 * size, 1.76 * length)
	var center := eye - Gaff.eye_at(Vector3.ZERO, shaft, length, gauge, roll)
	Gaff.chain(v, hand, eye, bow, size, roll, IRON, a)
	Gaff.head(v, center, shaft, length, gauge, BRASS, a, roll, bite, true)
	var blade := Gaff.flank(shaft, roll)
	var tip := eye + shaft * (.961 * length)
	v.glow(tip, .29 * size, PEARL, a * .81, 1.18)
	var speed := u if casting else sin(PI * haul)
	if speed > .01:
		for k: int in [-1, 1]:
			var side := blade * float(k)
			var root := eye + shaft * (.31 * length) + side * (.13 * size)
			var crest := eye + shaft * (.66 * length) + side * (.53 * size)
			v.ribbon(root, crest, .21 * size, SCARLET, a * speed * .68, 0, u)
			v.ribbon(crest, tip + side * (.23 * size), .12 * size, GOLD, a * speed, 0, u)


# 杨林 · 袖内十字镖和锦豹枪
func _dart_star(v, e, p: Vector3, angle: float, radius: float, a: float) -> void:
	for j in 4:
		var theta := angle + .5 * PI * j
		var across: Vector3 = (e.dir * .71 - e.side * .7).normalized()
		var off := across * sin(theta) + U * cos(theta)
		var tangent := across * cos(theta) - U * sin(theta)
		_shaft(v, "dart", p + off * radius * .47, off, radius * 1.85, radius * 1.22, SILVER, a, .4 * j)
		v.ribbon(p + off * radius, p + (off * .78 - tangent * .61) * radius, .22, ICE, a, 0, .41)
	v.glow(p, .31, PEARL, a)

func _cross_dart(v, e, u: float) -> void:
	if e.phase == "cast":
		var wrist: Vector3 = e.hand + e.dir * .11
		_dart_star(v, e, wrist, u * 4.8, .16 + .19 * u, _away(u))
		v.line(e.hand, wrist + U * .31 * u, .047, PEARL, _away(u))
	elif e.phase == "release":
		# 十字镖在飞行弧上旋转，尾迹只占已经经过的最后一段。落空时扎地，不弹甲。
		var strike: bool = e.studio or not e.points.is_empty()
		var target: Vector3 = e.target + U * (1.29 if strike else .1)
		var arrive := _away(u * 6.1)
		var kick := clampf((u - .164) / .836, .0, 1.0)
		var start: Vector3 = e.hand + e.dir * .11
		var p := start.lerp(target, arrive) + U * (1.81 * arrive * (1. - arrive))
		var radius := .35 + .29 * arrive
		if strike and kick > .0:
			# 受力后沿切线偏转，落地再弹一下，盘面随余速停转。
			var bounce := minf(1., kick / .79)
			var skip := maxf(.0, (kick - .79) / .21)
			p = target + (e.side * .91 + e.dir * .78) * (kick * (1.33 - .33 * kick))
			var soil: Vector3 = v.ground(p, .17)
			p.y = lerpf(target.y, soil.y, bounce * bounce) + .31 * (4. * bounce * (1. - bounce) + .46 * skip * (1. - skip))
		var tail := maxf(.0, arrive - .33)
		var last := start.lerp(target, tail) + U * (1.81 * tail * (1. - tail))
		if kick < .25:
			for j in range(1, 4):
				var f := lerpf(tail, arrive, j / 3.)
				var mark := start.lerp(target, f) + U * (1.81 * f * (1. - f))
				v.ribbon(last, mark, .17 + .041 * j, ICE, .74 * _fade(kick * 4.), 0, u)
				last = mark
		_dart_star(v, e, p, 4.8 + arrive * 5.7 + kick * (10.8 - 5.28 * kick), radius, _fade(u, .61))
		if arrive > .94:
			if strike:
				for k: int in [-1, 1]:
					Steel.cut(v, target, e.side * float(k) + U * .65, 1.46, .19, SILVER, kick * 2.81)
				v.puff(target, .87, ICE, .63 * _fade(kick * 2.4), 0, kick)
			else:
				v.puff(target + U * .19, .71 + .47 * kick, CLAY, .65 * _fade(kick * 1.76), 1, kick)

func _leopard(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var grip: Vector3 = e.hand
	var a := sin(PI * u)
	var width := .365 if e.studio else 1.0
	var muzzle: Vector3 = grip + e.dir * (.89 + 1.07 * a) + U * (.66 - u * .44)
	if e.studio:
		var hit: Vector3 = e.target + U * 1.18 + e.dir * (.11 * a)
		muzzle = grip.lerp(hit, .61 + .39 * a)
		var axis := (muzzle - grip).normalized()
		var length := grip.distance_to(muzzle) + .18
		_shaft(v, "spear", muzzle - axis * length * .5, axis, .99, length, IRON, a * .82)
	else:
		v.item("spear", muzzle - e.dir * 1.09, e.dir, 2.34, IRON, a * .82)
	if e.trigger == "bash":
		var buckle: Vector3 = e.target + U * lerpf(e.aim_height + .18, .19, u * u) + e.side * (.49 * u) * width
		v.item("scale", buckle, e.side, .43 * width, IRON, _fade(u, .69), u * 7.41)
		v.ribbon(muzzle if e.studio else e.target + U * (e.aim_height + .41), buckle, .16 * width, ICE, .81 * _fade(u), 0, u)
	elif e.trigger == "crit":
		muzzle = e.target + U * e.aim_height + e.dir * .26 * width
	for j in 3:
		var t := clampf(1.35 * u - .14 * j, 0.0, 1.0)
		var claw: Vector3 = muzzle + e.side * (.36 * j - .34) * width + U * (.44 - .72 * t - .15 * j) * sqrt(width)
		var tail: Vector3 = claw - e.dir * (1.68 - .23 * j) * width + U * (.87 - .13 * j) * width
		var bend: Vector3 = tail.lerp(claw, .63) + U * .21 * width
		v.ribbon(tail, bend, .29 * width, INK, sin(PI * t), 4, t)
		v.ribbon(bend, claw, .24 * width, SILVER, sin(PI * t), 0, t)
		v.glow(claw, .26 * sqrt(width), ICE, sin(PI * t))

func _stealth(v, e, u: float) -> void:
	var width := .335 if e.studio else 1.0
	if e.phase == "cast":
		for j in 4:
			var side := _radial(e, .5 * PI * j + u)
			var hem: Vector3 = e.pos + side * (1.13 - .76 * u) + U * .14
			v.ribbon(hem, e.pos + U * 1.48 - e.dir * .31, .46 * sqrt(width), INK, u * .84, 4, u)
			v.item("leaf", hem, side.cross(U), .39 * sqrt(width), SPRING, u, j + 4.1 * u)
	elif e.phase == "release":
		var a := _fade(u, .37)
		var old: Vector3 = e.origin + U * (2.41 - 1.73 * u)
		var lunge := _away(u * 5.2)
		var point: Vector3 = e.target + U * (1.43 - .67 * lunge)
		var axis: Vector3 = (e.dir + e.side * (.39 - .66 * lunge) - U * .19).normalized()
		var afterimage: Vector3 = e.origin
		if e.studio:
			afterimage = e.pos + (e.origin - e.pos).limit_length(.67)
			old = afterimage + U * (1.47 - .93 * u)
			point = e.pos + STAGE_WING * (.82 + .41 * lunge) + U * (1.31 - .57 * lunge)
			axis = (point - e.hand).normalized()
		if e.studio or e.origin.distance_squared_to(e.target) > .04:
			for j in 4:
				var hem: Vector3 = afterimage + e.side * (.59 * j - .79) * width - e.dir * (.94 + .94 * u + .31 * sin(j * 2.3)) * width + U * .19
				var waist: Vector3 = old.lerp(hem, .45) + e.dir * .51 * width + e.side * (.12 * j - .19) * width
				v.ribbon(old, waist, (.89 - .26 * u) * width, INK, a * .91, 4, u)
				v.ribbon(waist, hem, (1.16 - .35 * u) * width, INK, a * .81, 4, u)
			v.puff(old - U * .32 * width, 1.84 * width, INK, a * .63, 1, u)
			var last := old
			for j in range(1, 6):
				var f := j * .2
				var next: Vector3 = old.lerp(point, f) + e.side * sin(TAU * f) * .76 * width + U * (.71 * sin(PI * f)) * width
				v.ribbon(last, next, (.78 + .25 * f) * width, INK, .77 * _fade(u * 2.0), 4, u)
				last = next
		if e.studio:
			var length := point.distance_to(e.hand) + .27
			_shaft(v, "spear", point - axis * length * .5, axis, 1.23, length, SILVER, _fade(u * 1.62), u)
			v.line(e.hand, point + axis * .089, .028, SILVER, _fade(u * 2.3))
		else:
			v.item("spear", point + axis * (.45 + .71 * lunge), axis, 3.67, SILVER, _fade(u * 1.62), u)
			v.line(point - axis * 1.34, point + axis * 3.14, .084, SILVER, _fade(u * 2.3))
		for j in 7:
			var theta := j * 2.4 + 2.87 * u
			var ray := _radial(e, theta)
			var leaf: Vector3 = v.ground(e.target + ray * e.r * (.12 + .71 * _away(u * 1.38)), .23 + (1.81 + .58 * cos(j * 2.39)) * (1.0 - u * u))
			if e.studio:
				leaf = e.pos + ray * (.27 + .79 * _away(u * 1.38)) + U * (.13 + (.92 + .29 * cos(j * 2.39)) * (1.0 - u * u))
			v.item("leaf", leaf, ray.cross(U) - U * u, .88 * width, SPRING if j % 2 == 0 else IRON, _fade(u, .73), theta + 4.0 * u)
			v.ribbon(leaf - ray.cross(U) * 1.46 * width, leaf, .46 * width, INK, a * .78, 4, u)

# 旗面在局部 +X，杆轴位于包围盒中心偏左 .295 处。直接以杆轴定姿，
# 从竖起到向前倾倒都沿同一横轴，避免起手近乎竖直时旗面翻转。
func _held_banner(v, middle: Vector3, pole: Vector3, spread: Vector3, size: float, color: Color, a: float) -> void:
	var x := spread.slide(pole).normalized()
	var frame := Basis(x, pole.cross(x), pole).scaled(Vector3.ONE * size)
	v.prop("banner", middle + frame * Vector3(.295, -.012, .0), frame, color, a)

func _pursuit(v, e, u: float) -> void:
	if e.phase == "cast":
		var gesture: Vector3 = (U + e.dir * u).normalized()
		var scale := .43 if e.studio else 1.0
		var tip: Vector3 = e.hand + gesture * 1.41 * scale
		_held_banner(v, tip - gesture * .68 * scale, gesture, -e.side, 1.62 * scale, GOLD, _away(u))
		v.item("spear", e.hand + gesture * .62 * scale, gesture, 2.63 * scale, IRON, _away(u))
		v.ribbon(tip - e.dir * scale, tip, .35 * scale, GOLD, u, 6, u)
	elif e.phase == "release":
		var a := _fade(u, .54)
		var pole: Vector3 = (U + e.dir * (.28 + .76 * _away(u * 3.7))).normalized()
		var scale := .32 if e.studio else 1.0
		var tip: Vector3 = e.hand + pole * 2.49 * scale
		_held_banner(v, tip - pole * 1.18 * scale, pole, -e.side, 2.56 * scale, GOLD, a)
		v.item("spear", e.hand + pole * .91 * scale, pole, 3.54 * scale, IRON, a)
		v.glow(tip, .78 * scale, PEARL, a)
		for k: int in [-1, 1]:
			var prev: Vector3 = e.origin + U * .19
			for j in 5:
				var t := clampf((u - j * .056) * 1.39, 0.0, 1.0)
				if t <= .0:
					break
				var heading := .16 + j * .196
				var stride: Vector3 = e.dir * heading + e.side * float(k) * sin(PI * heading) * .61
				if e.studio:
					stride = STAGE_WING * heading * .87 + STAGE_BACK * float(k) * sin(PI * heading) * .57
				var p: Vector3 = v.ground(e.origin + stride * e.r * (.76 + .21 * _away(t * 3.3)), .18 + .84 * sin(PI * t) * scale)
				var direction := (p - prev).slide(U).normalized()
				var b := _away(t * 5.4) * _fade(t, .43)
				v.ribbon(prev, p, (.63 - .055 * j) * scale, GOLD, b * .79, 6, u)
				var side := direction.cross(U) * float(k)
				v.item("feather", p, direction + U * (.61 - .92 * t), 1.61 * scale, GOLD, b, k * .38)
				v.ribbon(p - direction * 1.47 * scale + side * .87 * scale, p + direction * .48 * scale, .41 * scale, PEARL, b, 0, t)
				v.ribbon(p - direction * 1.06 * scale - side * .64 * scale, p + direction * .48 * scale, .33 * scale, GOLD, b, 0, t)
				prev = p


# 吕方 · 重戟下压，双翎拖绸
func _sweep_rim(v, e, u: float, turn: float, size: float, a: float) -> void:
	# 实际结算覆盖以落点为心的整圆。各段的两端都在半径上，地痕不跟随戟尖转动。
	var marks := .51 * smoothstep(.17, .91, u) if e.phase == "cast" else .83 * _fade(u / .74, .39)
	for j in 6:
		var bearing := TAU * j / 6.0
		var angle := bearing - 1.65
		var crossed := turn - bearing
		if marks < .008 and crossed <= .0:
			continue
		var start: Vector3 = v.ground(e.target + _radial(e, angle - .119) * e.r, .081 * size)
		var end: Vector3 = v.ground(e.target + _radial(e, angle + .119) * e.r, .081 * size)
		var t := clampf(.28 * crossed + 1.78 * maxf(.0, u - .5), .0, 1.0) if crossed > .0 else .0
		var wave := _away(t * 6.4) * _fade(t, .37) * a
		v.ribbon(start, end, .256 * size, BRASS.lerp(GOLD, wave), maxf(marks, wave), 0, u)
		if wave < .008:
			continue
		var ray := _radial(e, angle)
		var foot := start.lerp(end, .5) - ray * (.32 * size)
		var dust := foot + (ray.cross(U) * (.74 * t) + U * (.28 + .56 * t)) * size
		var chip := foot + (ray * (.64 * t) + U * (3.7 * t * (1.0 - t))) * size
		v.puff(dust, (1.56 + 1.09 * t) * size, CLAY, wave * .86, 1, t)
		v.item("chunk", chip, ray + U * sin(j + t * 6.8), (.47 - .11 * t) * size, CLAY, wave, j + t * 7.2)

func _heavy_sweep(v, e, u: float) -> void:
	var size := .27 if e.studio else 1.0
	if e.phase == "cast":
		_sweep_rim(v, e, u, .0, size, _away(u))
		var scale := .36 if e.studio else 1.0
		var axis := (_radial(e, -1.21 - u * .94) + U * (.35 + .41 * u)).normalized()
		var blade: Vector3 = e.hand + axis * (2.39 * scale)
		v.item("halberd", e.hand + axis * (.81 * scale), axis, 3.16 * scale, BRASS, _away(u), .27)
		for k: int in [-1, 1]:
			var tail: Vector3 = blade + (e.dir * .83 + e.side * (.38 * k) - U * .43) * scale
			v.ribbon(blade - axis * (.41 * scale), tail, .18 * scale, RUBY, u, 6, u)
		v.glow(blade, .51 * scale, GOLD, u)
	elif e.phase == "release":
		var force := _away(u * 1.62)
		var a := _fade(u, .53)
		var turn := 4.81 * force
		var angle := -1.65 + turn
		var ray := _radial(e, angle)
		var radius: float = e.r * .9
		var axis := (ray + ray.cross(U) * (.15 - .23 * force) - U * (.06 + .33 * force)).normalized()
		var tip: Vector3 = v.ground(e.target + ray * radius, (.24 + 1.64 * (1.0 - force)) * size)
		var length := minf(5.54 * size, .91 * radius)
		_shaft(v, "halberd", tip - axis * (.5 * length), axis, 1.21 * length, length, GOLD, a, .46)
		# 反光只沿杆身至月牙根部，刃风沿切线落到戟尖。两笔不在尖端拼成直角。
		v.ribbon(tip - axis * (.91 * length), tip - axis * (.31 * length), .32 * size, BRASS, a * .56, 0, u)
		v.line(tip - axis * (.28 * length), tip, .105 * size, PEARL, a)
		v.puff(e.target + U * (.32 * size), (1.78 + 1.5 * force) * size, GOLD, .64 * _fade(u * 2.83), 1, u)
		var hub: Vector3 = e.target + U * (tip.y - e.target.y)
		var facing := atan2(ray.z, ray.x)
		v.arc(hub, facing, radius, GOLD, .17, a * .77, .91)
		v.arc(hub + U * (.12 * size), facing - .21, radius * .896, SCARLET, .12, a * .46, .72)
		var last := tip
		for j in range(16, -1, -1):
			var t := j / 16.0
			var dir := _radial(e, angle - 3.93 * t * (.64 + .36 * t))
			var point := hub + dir * radius * (1.0 - .29 * t * t) + U * (.91 * t * size)
			if j < 16:
				var width := .13 + smoothstep(.0, .23, t) * (.92 - .71 * t)
				var weight := (1.0 - smoothstep(.35, 1.04, t)) * a
				v.ribbon(last, point, width * size, GOLD, .82 * weight, 0, u)
			last = point
		v.glow(tip, .47 * size, PEARL, a, 1.34)
		_sweep_rim(v, e, u, turn, size, a)

func _drum_roll(v, e, u: float) -> void:
	if e.studio:
		_portrait_drum(v, e, u)
		return
	var drum: Vector3 = e.pos + e.side * 1.16 + e.dir * .72 + U * maxf(1.07, e.hand.y - e.pos.y - .4)
	if e.phase == "cast":
		var stick: Vector3 = (U + e.side * (.37 + u * .72)).normalized()
		v.item("drum", drum, U, 1.02, RUBY, _away(u))
		v.item("halberd", drum + stick * (2.38 - .35 * u), stick, 2.86, BRASS, _away(u))
		v.glow(drum + U * .49, .52, GOLD, u)
	elif e.phase == "release":
		var rebound := sin(PI * _away(u * 2.4))
		var a := _fade(u, .41)
		var face := drum + U * (.51 - .12 * rebound)
		var shaft: Vector3 = (U + e.side * (.23 - rebound * .34)).normalized()
		v.item("drum", drum - U * .1 * rebound, U, 1.02, RUBY, a)
		v.item("halberd", face + shaft * (1.43 + rebound * .73), shaft, 2.86, BRASS, a)
		v.puff(face, 1.64, SPRING, .86 * _fade(u * 2.22), 4, u)
		for j in 7:
			var t := clampf(u * 1.19 - j * .024, .0, 1.0)
			var dir := _radial(e, j * TAU / 7.0 + t * .34)
			var leaf: Vector3 = v.ground(e.origin + dir * e.r * (.08 + .86 * _away(t)), .31 + (1.37 + .41 * cos(j)) * sin(PI * t))
			var trail: Vector3 = leaf - dir * (1.08 + .72 * t) + U * (.24 + .24 * sin(j * 2.4 + 9.4 * t))
			var rolled := trail - dir * (1.41 + .51 * t) + dir.cross(U) * .86 - U * .58
			var b := _away(t * 5.0) * _fade(t, .51)
			v.item("leaf", leaf, dir + U * (.54 - t), 1.13, SPRING, b, j + 5.8 * t)
			v.ribbon(rolled, trail, .41, RUBY if j % 2 == 0 else SPRING, b * .74, 6, t)
			v.ribbon(trail, leaf, .53, RUBY if j % 2 == 0 else SPRING, b * .9, 6, t)
			v.glow(leaf, .43, PEARL, b)

func _portrait_drum(v, e, u: float) -> void:
	if e.phase not in ["cast", "release"]:
		return
	var center: Vector3 = e.pos + STAGE_WING * .81 + U * .37
	var raising: bool = e.phase == "cast"
	var rebound := .0 if raising else sin(PI * _away(u * 2.4))
	var face := center + U * (.32 - .041 * rebound)
	var butt := face + U * (.31 * (1.0 - u) if raising else .23 * rebound)
	var pole: Vector3 = (e.hand - butt).normalized()
	var length := butt.distance_to(e.hand) + .48
	var a := _away(u) if raising else _fade(u, .41)
	v.item("drum", center - U * .041 * rebound, U, .64, RUBY, a)
	_shaft(v, "halberd", butt + pole * length * .5, pole, 1.44, length, BRASS, a)
	if raising:
		v.glow(face, .23, GOLD, u)
	elif e.phase == "release":
		v.puff(face, .64, SPRING, .86 * _fade(u * 2.22), 4, u)
		for j in 7:
			var t := clampf(u * 1.19 - j * .024, .0, 1.0)
			var dir := _radial(e, j * TAU / 7.0 + t * .34)
			var leaf: Vector3 = face.lerp(e.pos + dir * 1.16 + U * .16, _away(t)) + U * (.45 + .17 * cos(j)) * sin(PI * t)
			var trail := leaf - dir * (.29 + .18 * t) + U * (.11 + .079 * sin(j * 2.4 + 9.4 * t))
			var rolled := trail - dir * (.31 + .076 * t) + dir.cross(U) * .22 - U * .17
			var b := _away(t * 5.0) * _fade(t, .51)
			v.item("leaf", leaf, dir + U * (.54 - t), .37, SPRING, b, j + 5.8 * t)
			v.ribbon(rolled, trail, .12, RUBY if j % 2 == 0 else SPRING, b * .74, 6, t)
			v.ribbon(trail, leaf, .16, RUBY if j % 2 == 0 else SPRING, b * .9, 6, t)
			v.glow(leaf, .15, PEARL, b)

func _blood_plumes(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var a := sin(u * PI)
	if e.studio:
		var wrist: Vector3 = e.hand + STAGE_WING * .11 + U * .042
		if e.trigger == "lifesteal":
			var bead: Vector3 = (e.target + U * 1.18).lerp(wrist, _away(u)) + U * .17 * a
			v.glow(bead, .14, RUBY, _fade(u))
			v.ribbon(bead, wrist, .054, WINE, a, 6, u)
		# 双翎从盔侧分开，血线先沿肩背下滑，再从前臂外侧归入虎口。
		for k: int in [-1, 1]:
			var side := STAGE_WING * float(k)
			var crown: Vector3 = e.pos + side * (.53 - .16 * u) + STAGE_BACK * .173 + U * (1.83 - .26 * u)
			var vane := (side * (.64 - u * .27) + U + STAGE_BACK * .31).normalized()
			v.item("feather", crown, vane, .45, RUBY, a, k * .47)
			var start := crown + vane * .19
			var elbow: Vector3 = e.pos + side * (.61 + .097 * a) + STAGE_BACK * .31 + U * (1.31 - .23 * u)
			var point := elbow.lerp(wrist, _away(u)) + side * .17 * a
			v.ribbon(start, elbow, .081, RUBY, a, 6, u)
			v.ribbon(elbow, point, .075, RUBY, a, 6, u)
			v.ribbon(point, wrist, .057, WINE, a, 6, u)
			v.glow(point, .138, SCARLET, a)
		return
	if e.trigger == "lifesteal":
		var point: Vector3 = (e.target + U * e.aim_height).lerp(e.hand, _away(u)) + U * .24 * a
		v.glow(point, .32, RUBY, _fade(u))
		v.ribbon(point, e.hand, .093, WINE, a, 6, u)
	for k: int in [-1, 1]:
		var side: Vector3 = e.side * float(k)
		var crown: Vector3 = e.pos + side * (.94 - u * .69) + U * (3.38 - .79 * u)
		var vane: Vector3 = (side * (.64 - u * .27) + U - e.dir * .31).normalized()
		v.item("feather", crown, vane, 1.58, RUBY, a, k * .47)
		var start := crown + vane * .69
		var p: Vector3 = start.lerp(e.hand, _away(u)) + side * .51 * a
		v.ribbon(start, p, .32, RUBY, a, 6, u)
		v.ribbon(p, e.hand, .23, WINE, a, 6, u)
		v.glow(p, .37, SCARLET, a)

func _duel(v, e, u: float) -> void:
	var ready: bool = e.phase == "cast"
	if not ready and e.phase != "release":
		return
	var wind := maxf(.001, float(e.fx.get("windup", .3)))
	var brace := .0 if ready else clampf(e.age / wind, .0, 1.0)
	var distance: float = .0 if ready else clampf((e.pos - e.origin).dot(e.dir), .0, e.len)
	var brake: float = wind + e.len / 35.0 if e.studio or e.span <= .0 else e.span
	var recover := .0 if ready else smoothstep(brake, brake + .32, e.age)
	var rush := _away(distance / 1.68) * (1.0 - recover)
	var a := _away(u) if ready else _fade(u, .69)
	# 骑手在冲刺中还会抬腕。戟影以实体刃尖为端点，不能沿马匹朝向另伸出一杆。
	var head: Vector3 = e.weapon_tip
	var grip: Vector3 = e.hand
	if not head.is_zero_approx() and head.distance_squared_to(grip) >= .04:
		var axis := (head - grip).normalized()
		var length := clampf(grip.distance_to(head) * 1.42, 1.54, 2.42)
		_shaft(v, "halberd", head - axis * length * .5, axis, 2.53, length, GOLD, a * .88, .28 + .47 * recover)
		v.line(head - axis * .42, head, .049, PEARL, a, 1.18)
		v.glow(head, .28 + .14 * brace + .16 * rush, SCARLET, a)
		v.ribbon(head - axis * .81, head, .23, GOLD, a * (.47 + .34 * brace), 0, u)
		if distance > .08:
			for k: int in [-1, 1]:
				var flare: Vector3 = e.side * float(k)
				var vane := head - axis * .31 + flare * .13
				v.ribbon(vane - axis * .68 + flare * .12, vane, .18, GOLD, a * rush * .79, 0, u)
	elif not e.landed:
		# 武器收起时只点亮手腕。刹停快照没有握点，只收束绸尾和马蹄余尘。
		v.ribbon(grip - e.dir * .21, grip + e.dir * .19, .13, GOLD, a, 0, u)
		v.glow(grip, .24, SCARLET, a)
	var crown: Vector3 = e.pos - e.dir * .15 + U * ((2.29 if e.studio else 2.98) - .093 * brace + .12 * recover)
	var time: float = (u - 1.0) * .36 if ready else e.age
	for k: int in [-1, 1]:
		var side: Vector3 = e.side * float(k)
		# 翎根贴盔后，绸带从翎梢延伸。两边错开波峰，末段连续削细至尖角。
		var root := crown + side * .11
		var flight: Vector3 = (U * (.81 - .49 * rush) - e.dir * (.68 + .47 * rush) + side * .21).normalized()
		var feather := .63 if k > 0 else .48
		v.item("feather", root + flight * feather * .48, flight, feather, RUBY, a * .86, k * .46)
		var knot := root + flight * feather * .91
		var prev := knot
		var reach := (.64 + .35 * brace + .98 * rush) * (1.0 if k > 0 else .69)
		for j in range(1, 9):
			var f := j / 8.0
			var wave := f * (5.8 + .61 * k) - time * 15.32 + 1.37 * k
			var flutter := f * (.14 + .09 * rush) * sin(wave)
			var drop := f * f * (.31 + .21 * recover - .19 * rush)
			var point: Vector3 = knot - e.dir * f * reach + side * f * (.26 + .081 * cos(wave)) + U * (flutter - drop)
			var width := .013 + (.286 if k > 0 else .207) * (1.0 - f * f) * (1.0 - .24 * f)
			v.ribbon(prev, point, width, RUBY, a * (.96 - .35 * f * f), 6, u)
			prev = point
		if ready:
			continue
		var rail: Vector3 = v.ground(e.pos + side * e.width * .35, .16)
		if e.landed and distance > .24 and not e.studio:
			# 刹停后马蹄向两侧搓开；遇障停在实际位置，不延伸到原计划终点。
			var skid: float = (e.age - brake - .024 * (k + 1)) / .24
			Steel.skid(v, rail - U * .16, side * .46 - e.dir * .89, CLAY, skid)
		v.puff(rail - e.dir * .32, .83 + .49 * brace, CLAY, a * (.22 + .44 * brace), 1, u)
		if distance > .08:
			v.ribbon(rail - e.dir * minf(distance, 2.26 + .29 * k), rail, .51, CLAY, a * .65, 1, u)


# 郭盛 · 白缨月牙戟，出手窄而快
func _pitch(v, e, u: float) -> void:
	if e.phase == "cast":
		var shaft: Vector3 = (e.dir + U * (.48 - .41 * u)).normalized()
		var grip: Vector3 = e.hand + U * .43 - e.dir * (.61 * u)
		v.item("halberd", grip + shaft * .58, shaft, 3.18, SILVER, _away(u), u * .58)
		for k: int in [-1, 1]:
			var barb: Vector3 = grip + shaft * 1.81 + e.side * (.23 * k)
			v.line(barb - shaft * u * 1.17, barb, .057, GOLD, u)
			v.glow(barb, .29, PEARL, u)
	elif e.phase == "release":
		var fly := _away(u * 5.02)
		var bury := _away(maxf(0.0, u - .12) * 4.4)
		var a := _fade(u, .59)
		var start: Vector3 = e.origin + U * 1.44
		var tip: Vector3 = start.lerp(e.end + U * (.95 - .98 * bury), fly)
		var axis: Vector3 = (e.dir - U * (.08 + .42 * bury + .15 * sin(20.0 * u) * (1.0 - u))).normalized()
		var roll := fly * TAU + .54
		v.item("halberd", tip - axis * 1.76, axis, 3.59, SILVER, a, roll)
		v.line(start, tip, .072, PEARL, .87 * _fade(u * 2.82), 1.37)
		for k: int in [-1, 1]:
			var last: Vector3 = start + e.side * (.29 * k)
			for j in range(1, 13):
				var t := float(j) / 12.0
				var radial: Vector3 = e.side * cos(t * roll) + U * sin(t * roll)
				var head: Vector3 = start.lerp(tip, t) + radial * float(k) * (.29 + .72 * sin(PI * t))
				v.ribbon(last, head, .26 + .23 * sin(PI * t), GOLD if k > 0 else SILVER, .88 * _fade(u * 1.77), 0, u)
				last = head
			v.item("feather", tip - axis * 1.21 + e.side * (.28 * k), -axis + e.side * (.32 * k), .79, SILVER, a, k * .54)
		if fly > .93:
			v.puff(e.end + U * .34, 1.58 + .96 * bury, CLAY, .82 * a, 1, u)
			v.burst(e.end + U * .21, e.dir + U, 1.34, GOLD, clampf((u - .12) / .88, 0.0, 1.0), 4)

func _counter(v, e, u: float) -> void:
	var half := deg_to_rad(float(e.fx.get("arc", 120.0))) * .5
	var reach := 1.52 if e.studio else float(e.fx.get("range", 120.0)) / 16.0
	var width := .36 if e.studio else 1.0
	var rise := .91 if e.studio else 1.58
	if e.phase == "cast":
		var axis := (_radial(e, half * u) - U * .34).normalized()
		var size := 3.08
		var edge: Vector3 = e.hand + axis * 2.05
		if e.studio:
			edge = v.ground(e.origin + _radial(e, half * u) * reach * .94, 1.16 - .94 * u)
			axis = (edge - e.hand).normalized()
			size = edge.distance_to(e.hand) + .32
		var middle: Vector3 = edge - axis * size * .5 if e.studio else e.hand + axis * .63
		v.item("halberd", middle, axis, size, SILVER, _away(u), .4)
		v.ribbon(edge + e.dir * .59 * width, edge, .21 * width, FLAME, u, 0, u)
		v.puff(v.ground(edge, .16), .94 * width, CLAY, u * .59, 1, u)
	elif e.phase == "release":
		var lift := _away(u * 2.12)
		var a := _fade(u, .49)
		var leading := half * (1.0 - 2.0 * lift)
		var aim := _radial(e, leading)
		var tip: Vector3 = v.ground(e.origin + aim * reach * .94, .22 + lift * rise)
		var axis: Vector3 = (tip - e.hand).normalized()
		# 人物志按握点到刃尖的实际距离留出戟尾，接力点与起手重合。
		var size := tip.distance_to(e.hand) + .32 if e.studio else 4.42
		v.item("halberd", tip - axis * (size * .5 if e.studio else 2.1), axis, size, SILVER, a, lift * 1.32)
		v.ribbon(e.hand, tip - axis * .83 * width, .34 * width, FLAME, a * .71, 0, u)
		v.glow(tip - axis * .62 * width, .62 * width, PEARL, a)
		var last := tip
		for j in range(1, 13):
			var f := float(j) / 12.0
			var dir := _radial(e, lerpf(leading, half, f))
			var p: Vector3 = v.ground(e.origin + dir * reach * (.94 - .075 * f), .23 + lift * (1.0 - f) * rise)
			v.ribbon(last, p, (.91 - .43 * f) * width, SILVER, a * (.97 - .53 * f), 0, u)
			if j % 3 == 1:
				var splinter: Vector3 = p - dir * (.46 + f) * width + U * (3.63 * u * (1.0 - u)) * width
				v.item("scale", splinter, dir + U * sin(f + u * 9.82), .49 * width, IRON, a, j + 7.0 * u)
				v.ribbon(splinter - U * .7 * width, splinter, .19 * width, FLAME, a, 3, u)
			last = p

func _lamellar(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var a := sin(PI * u)
	var pass_by := _away(u * 1.36)
	if e.studio:
		# 甲叶顺着前肩向手臂外翻，错开的上沿让擦过的寒光逐一照亮铆钉。
		var first: Vector3 = e.pos + STAGE_WING * (.42 + .095 * pass_by) + U * 1.66
		for j in 3:
			var normal := (-STAGE_BACK + STAGE_WING * (.29 * j - .21 + .25 * pass_by)).normalized()
			var p := first + STAGE_WING * (.216 * j) + STAGE_BACK * (.042 * j) - U * (.073 * j)
			_plate(v, "scale", p, U + STAGE_WING * .24, normal, .354 - .023 * j, IRON if j == 1 else SILVER, a)
			var gleam := clampf(u * 2.16 - .48 * j, .0, 1.0)
			v.line(p - U * .121 + normal * .041, p + U * .124 + normal * .059, .024, SPRING, sin(PI * gleam))
			v.glow(p + U * .134 + normal * .052, .129, SILVER, .83 * a)
		var rim := first + STAGE_WING * (.027 + .61 * pass_by) + U * (.18 - .19 * pass_by)
		v.ribbon(rim - STAGE_WING * .31 + U * .099, rim, .092, SILVER, a, 0, u)
		if e.trigger == "evade":
			var skid := first + STAGE_WING * (.26 + .27 * pass_by) + STAGE_BACK * (.37 * pass_by)
			v.line(first, skid, .022, SILVER, _fade(u * 1.76))
			v.glow(skid, .098, PEARL, _fade(u * 1.43))
		return
	# 双手平均高度估计肩线，避免步战时悬空，也不让一只高举的手把护甲提过头顶。
	var collar := clampf((e.hand.y + e.left.y) * .5 - e.pos.y + .41, 1.28, 2.32)
	var shoulder: Vector3 = e.pos + U * collar + e.dir * .52
	for j in 3:
		var p: Vector3 = shoulder + e.side * (.49 * j - .55 + .51 * pass_by) - U * (.16 * j) - e.dir * (.14 * j)
		var normal := _radial(e, -.18 + .42 * j + .68 * pass_by)
		_plate(v, "scale", p, U + normal * .31, normal, 1.12 - .11 * j, IRON if j == 1 else SILVER, a)
		var gleam := clampf(u * 2.16 - .48 * j, 0.0, 1.0)
		v.line(p - U * .43 + normal * .12, p + U * .42 + normal * .22, .079, SPRING, sin(PI * gleam))
		v.glow(p + U * .41 + normal * .21, .41, SILVER, .83 * a)
	var edge: Vector3 = shoulder + e.side * (1.98 * pass_by - .84)
	v.ribbon(edge - e.side * 1.28 + U * .09, edge, .33, SILVER, a, 0, u)
	if e.trigger == "evade":
		var skid: Vector3 = shoulder + e.side * (.34 + .55 * pass_by) - e.dir * (1.11 * pass_by)
		v.line(shoulder, skid, .044, SILVER, _fade(u * 1.76))
		v.glow(skid, .21, PEARL, _fade(u * 1.43))

func _arena(v, e, u: float) -> void:
	if e.studio:
		_portrait_arena(v, e, u)
		return
	if e.phase == "cast":
		v.item("halberd", e.hand + U * .87, U + e.dir * .23, 3.4, SILVER, _away(u), u * 3.14)
		for j in 6:
			var dir := _radial(e, j * TAU / 6.0)
			var anchor: Vector3 = v.ground(e.target + dir * e.r * .94, .13)
			v.line(anchor - dir * 1.16, anchor, .092, RUBY, u)
			v.item("feather", anchor + U * .44, U + dir * .42, .92, SILVER, u, .43 * j)
	elif e.phase == "release":
		var strike := _away(u * 7.3)
		var collapse := smoothstep(.56, .96, u)
		var a := _fade(u, .72)
		var last: Vector3
		var center: Vector3 = e.target + U * .28
		v.puff(center + U * .33, 1.45 + 2.5 * strike, RUBY, _fade(u * 3.9) * .73, 4, u)
		# 每两个戟尖间的绸带独立悬垂。奇偶戟齿错层，保持圆阵内侧可见。
		for j in 13:
			var dir := _radial(e, TAU * j / 12.0)
			var foot: Vector3 = v.ground(e.target + dir * e.r * (.53 + .39 * strike), .03)
			var tilt := -.35 + .84 * strike + .15 * sin(27.0 * u) * (1.0 - u)
			var axis := (U + dir * tilt).normalized()
			var length := (3.87 - .89 * (j % 2)) * (.53 + .47 * strike) * (1.0 - .83 * collapse)
			var tie := foot + axis * length * .71
			if j > 0:
				var mid := last.lerp(tie, .5) - U * (.27 + .63 * sin(PI * collapse) + .37 * (1.0 - strike))
				v.ribbon(last, mid, .33, RUBY, a * .88, 6, u)
				v.ribbon(mid, tie, .33, RUBY, a * .88, 6, u)
			last = tie
			if j == 12:
				break
			_shaft(v, "halberd", foot + axis * length * .5, axis, length * 1.55, length, SILVER, a, j * TAU / 12.0 + .44)
			if j % 2 == 0:
				v.glow(foot + axis * length, .61, PEARL, a * .9)
				v.puff(foot + U * .21, 1.17 + 1.52 * strike, CLAY, .76 * _fade(u * 1.59), 1, u)
				v.ribbon(center.lerp(foot, .47), foot, .41, SCARLET, .72 * _fade(u * 3.09), 4, u)

# 十二杆仍然合围。前排只及胫骨，后排高低相间，给居中的握手和脸部留出视线。
func _portrait_arena(v, e, u: float) -> void:
	var center: Vector3 = e.pos + STAGE_WING * .074 + STAGE_BACK * .094
	if e.phase == "cast":
		var shaft: Vector3 = (U + STAGE_WING * .71).normalized()
		v.item("halberd", e.hand + shaft * .21, shaft, 1.29, SILVER, _away(u) * .75, u * 2.6)
		for j in 6:
			var ray := _radial(e, TAU * j / 6.0)
			var foot := center + ray * 1.12
			v.ribbon(foot - ray * .32 + U * .054, foot + U * .054, .087, RUBY, u, 6, u)
			v.item("feather", foot + U * .19, U + ray * .32, .39, SILVER, u, .51 * j)
	elif e.phase == "release":
		var strike := _away(u * 7.3)
		var collapse := smoothstep(.56, .96, u)
		var a := _fade(u, .72)
		var last: Vector3
		v.puff(center + U * .16, .67 + .41 * strike, RUBY, _fade(u * 3.9) * .54, 4, u)
		for j in 13:
			var angle := TAU * j / 12.0 + PI / 12.0
			var ray := STAGE_WING * cos(angle) + STAGE_BACK * sin(angle)
			var rank := smoothstep(-.72, .61, sin(angle))
			var foot := center + ray * (.69 + .44 * strike)
			var tilt := -.17 + .31 * strike + .069 * sin(27.0 * u) * (1.0 - u)
			var axis := (U + ray * tilt).normalized()
			var height := (.48 + .67 * rank + .21 * cos(angle) * cos(angle) + .105 * (j % 2)) * (.53 + .47 * strike) * (1.0 - .83 * collapse)
			var tie := foot + axis * height * .69
			if j > 0:
				var dip := (.051 + .093 * sin(PI * collapse) + .039 * (1.0 - strike)) * (1.0 - .77 * collapse)
				var mid := last.lerp(tie, .5) - U * dip
				v.ribbon(last, mid, .079, RUBY, a * .88, 6, u)
				v.ribbon(mid, tie, .079, RUBY, a * .88, 6, u)
			last = tie
			if j == 12:
				break
			_shaft(v, "halberd", foot + axis * height * .5, axis, (.85 + rank * .53) * (1.0 - .53 * collapse), height, SILVER, a, angle + .38)
			if j % 2 == 0:
				v.glow(foot + axis * height, .16, PEARL, a * .84)
				v.puff(foot + U * .079, .27 + .19 * strike, CLAY, .57 * _fade(u * 1.59), 1, u)
				v.ribbon(foot - ray * .32 + U * .041, foot + U * .041, .12, SCARLET, .71 * _fade(u * 3.09), 4, u)


# 王英 · 掌焰、油壶与血脉
func _palm(v, e, u: float) -> void:
	var width := .277 if e.studio else 1.0
	if e.phase == "cast":
		for j in 5:
			var x := j - 2.0
			var finger: Vector3 = e.hand + (e.side * x * .096 + U * (.31 - x * x * .032) * u) * sqrt(width)
			v.ribbon(e.hand, finger + e.dir * .17 * sqrt(width), .13 * sqrt(width), SCARLET, _away(u), 3, u)
			v.glow(finger, .16 * sqrt(width), GOLD, u)
		v.puff(e.hand, .68 * sqrt(width), FLAME, u, 3, u)
	elif e.phase == "release":
		var strike := _away(u * 5.52)
		var a := _fade(u, .34)
		var palm: Vector3 = e.target + U * .63 - e.dir * .43
		if e.studio:
			palm = e.pos + STAGE_WING * .79 + U * .38
		v.ribbon(e.hand, palm, .51 * width, FLAME, .68 * _fade(u * 3.8), 3, u)
		v.puff(palm, (1.13 + 1.32 * strike) * width, SCARLET, .96 * _fade(u * 1.7), 3, u)
		v.glow(palm, 1.2 * width, PEARL, _fade(u * 3.37), 1.55)
		for j in 5:
			var x := j - 2.0
			var root: Vector3 = palm + e.side * .28 * x
			var outward: Vector3 = e.side * x * .31 + e.dir * (.66 - x * x * .08)
			var length := 2.17 - x * x * .23 + x * .12
			var tip: Vector3 = root + outward * e.r * .81 * strike + U * length * (.38 + .62 * strike)
			if e.studio:
				root = palm + STAGE_WING * x * .093
				outward = STAGE_WING * (.088 * x + .13) - STAGE_BACK * (.21 - .033 * x * x)
				tip = root + outward * strike + U * length * (.14 + .27 * strike)
			v.ribbon(root, tip, (.86 - x * x * .067) * width, SCARLET, a * .93, 3, u)
			v.ribbon(root, root.lerp(tip, .72), .29 * width, GOLD, .74 * a, 3, u)
			var wake := tip + U * (u * 1.46) * width - outward * (.39 * u)
			v.puff(wake, (.81 + 1.19 * u) * width, SMOKE, sin(PI * u) * .68, 1, u)
			v.glow(tip + outward * u * width, .28 * sqrt(width), GOLD, a)

func _oil(v, e, u: float) -> void:
	if e.phase == "cast":
		if not e.studio:
			_oil_swing(v, e, u)
			return
		var neck: Vector3 = (U + e.dir * (u * 1.72)).normalized()
		var grip := .47
		v.item("bottle", e.hand + neck * .19 * grip, neck, .91 * grip, BRASS, _away(u), -.6)
		v.line(e.hand + neck * .58 * grip, e.hand + neck * .89 * grip, .052 * grip, INK, _away(u))
		v.puff(e.hand + neck * .93 * grip, .37 * grip, FLAME, u, 3, u)
	elif e.phase == "release":
		var impact: Vector3 = e.target + U * .16
		var width := .31 if e.studio else 1.0
		if e.studio:
			impact = e.pos + STAGE_WING * .57 + STAGE_BACK * .14 + U * .084
		var crush := _away(u * 8.0)
		var drop := impact + U * (1.31 * (1.0 - crush))
		if e.studio:
			drop = e.hand.lerp(impact, crush) + U * .16 * sin(PI * crush)
		v.item("bottle", drop, -U + e.dir * .66, .43 if e.studio else 1.15, BRASS, _fade(u * 6.1), u * 5.8)
		v.puff(impact, 1.94 * width, FLAME, _fade(u * 2.25), 3, u)
		for j in 7:
			var t := clampf(u * 1.26 - j * .035, .0, 1.0)
			var dir := _radial(e, (j - 3.0) * .53)
			var spread: float = (.73 + .2 * sin(j * 2.67)) * e.r
			if e.studio:
				var angle := (j - 3.0) * .49
				dir = STAGE_WING * cos(angle) + STAGE_BACK * sin(angle)
				spread = .68 + .091 * sin(j * 2.67)
			var spill: Vector3 = v.ground(impact + dir * spread * _away(t * 1.94), .12 * width)
			var ignite := smoothstep(.06, .33, t)
			var a := _fade(t, .6)
			var shard: Vector3 = impact.lerp(spill, .54) + U * (4.0 * t * (1.0 - t)) * (.78 + j * .14) * width
			if t > .0 and t < 1.0:
				var stain := impact.lerp(spill, .54) + dir.cross(U) * (.39 * sin(j * 3.71)) * width
				if not e.studio:
					# 陶片抛出，油迹伏在坡面；火头经过中点才沿下半段烧过去。
					stain = v.ground(stain, .099)
					shard = stain + U * (.09 + 4. * t * (1. - t) * (.73 + j * .14))
				v.item("chunk", shard, dir + U * sin(j + t * 8.6), .39 * width, BRASS, a, 5.84 * t + j)
				v.ribbon(impact, stain, .47 * width, INK, .78 * a, 4, t)
				v.ribbon(stain, spill, .68 * width, SMOKE, .84 * a, 4, t)
				v.ribbon(impact, impact.lerp(stain, minf(1., ignite * 2.)), .33 * width, GOLD, .74 * a, 3, t)
				if ignite > .5:
					v.ribbon(stain, stain.lerp(spill, ignite * 2. - 1.), .39 * width, FLAME, .71 * a, 3, t)
				v.puff(spill + U * .28 * width, (.71 + .63 * ignite) * width, SCARLET, ignite * a * .83, 3, t)

func _oil_swing(v, e, u: float) -> void:
	# 臂外甩壶。提绳扣住壶把，双腹留在掌外，随腕部加速绕过马颈。
	var swing := smoothstep(.13, .98, u)
	var lift := sin(PI * swing)
	var tilt := -.23 + 1.18 * swing
	var neck: Vector3 = U * cos(tilt) + e.dir * sin(tilt)
	var toward: Vector3 = -e.side
	var frame := Basis(toward, neck.cross(toward), neck).scaled(Vector3.ONE * .594)
	var knot: Vector3 = e.hand + e.side * (.24 + .106 * lift) + e.dir * (.45 * swing - .126) + U * (.21 * swing - .061)
	var center := knot - frame * Vector3(.244, -.019, .198)
	var a := _away(u)
	v.prop("bottle", center, frame, BRASS, a)
	v.line(e.hand, knot, .044, BRASS, a)
	v.line(e.hand, center + frame * Vector3(.186, -.019, .32), .028, GOLD, a)
	var plug := center + neck * .287
	var wick: Vector3 = plug + neck * .129 + U * .073
	var fire: Vector3 = wick + U * .141 - e.dir * (.058 + .101 * lift)
	v.line(plug, wick, .048, INK, a)
	v.ribbon(wick, fire, .165, SCARLET, a, 3, u)
	v.puff(fire, .273, FLAME, u, 3, u)
	for j in 3:
		var t := fposmod(2.26 * u + j * .347, 1.0)
		var ember: Vector3 = fire + U * (.49 * t - .24 * t * t) - e.dir * (.16 + .37 * lift) * t + e.side * (.13 * t * (j - 1))
		v.line(ember, ember + U * .087 - e.dir * (.124 * lift), .028, GOLD, sin(PI * t) * a)

func _pulse(v, e, u: float) -> void:
	var heart: Vector3 = e.pos + U * maxf(1.94, e.hand.y - e.pos.y + .27) + e.dir * .26
	var width := .24 if e.studio else 1.0
	if e.studio:
		# 近景从双腕内侧起搏，波峰在掠过靴尖前落低，镜头上沿留给脸和枪缨。
		heart = e.pos + U * 1.18 + e.dir * .21
	if e.phase == "cast":
		for hand: Vector3 in [e.hand, e.left]:
			var bead: Vector3 = hand.lerp(heart, u)
			v.ribbon(hand, heart, .17 * sqrt(width), WINE, _away(u), 6, u)
			v.glow(bead, .33 * sqrt(width), SCARLET, _away(u))
		v.glow(heart, (.42 + .19 * cos(13.4 * u)) * sqrt(width), RUBY, u)
	elif e.phase == "release":
		var a := _fade(u, .65)
		var beat := .5 + .5 * cos(16.1 * u)
		v.glow(heart + U * .23 * width, (.76 + .51 * beat) * width, RUBY, a)
		for hand: Vector3 in [e.hand, e.left]:
			v.ribbon(heart, hand, (.35 + .29 * beat) * width, RUBY, a, 6, u)
			v.puff(hand, (.76 + .39 * beat) * width, SCARLET, a, 3, u)
		for j in 2:
			var t := clampf((u - .18 * j) / (.95 - .17 * j), 0.0, 1.0)
			if t <= .0 or t >= 1.0:
				continue
			var expand := _away(t * 1.09)
			# 每一搏只有三片波峰，后峰填入前峰的空隙。血浪从手腕处抛出并逐渐压低。
			for k in 3:
				var theta := TAU * k / 3.0 + .96 * j + .62 * t
				var last: Vector3
				for m in 6:
					var f := m * .2
					var ray := _radial(e, theta + f * 1.71)
					var crest := sin(PI * f)
					var height := .19 + (1.0 - t) * (1.69 - 1.36 * expand + .63 * crest)
					var p: Vector3 = v.ground(e.origin + ray * e.r * (.09 + (.78 + .11 * crest) * expand), height)
					if e.studio:
						height = .17 + (1.0 - t) * (.93 - .77 * expand + .27 * crest * expand)
						p = e.origin + ray * (.11 + (.89 + .098 * crest) * expand) + U * height
					if m > 0:
						v.ribbon(last, p, (.64 + .63 * crest) * width, RUBY if j == 0 else SCARLET, _fade(t, .34) * .86, 4, t)
					if m == 3:
						v.ribbon(p, p + U * (1.13 * (1.0 - t)) * width + ray * .87 * width, .41 * width, SCARLET, _fade(t, .48), 3, t)
						v.glow(p, .54 * width, RUBY, _fade(t, .48))
					last = p

func _luck(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var grip: Vector3 = e.hand
	if e.studio:
		var spark := grip + STAGE_WING * .122 + U * .098
		if e.trigger == "crit":
			var snap: Vector3 = e.target + U * .97
			v.puff(snap, .29, GOLD, _fade(u * 2.62), 3, u)
			v.line(snap - e.side * .22, snap + e.side * .22, .028, PEARL, _fade(u * 3.15))
		for j in 2:
			var t := clampf((u - .19 * j) / .81, .0, 1.0)
			var turn := TAU * t * 1.8
			var strength := sin(PI * t)
			var coin := spark + U * ((.34 + .12 * j) * 4.0 * t * (1.0 - t)) + STAGE_WING * ((.47 - .34 * j) * strength)
			var face := U * cos(turn) - STAGE_BACK * sin(turn)
			_plate(v, "coin", coin, STAGE_WING, face, .239, GOLD, strength)
			v.ribbon(spark, coin, .096, SCARLET if j == 1 else FLAME, .88 * strength, 3, t)
			v.glow(coin + U * .094, .128, PEARL, strength * .76)
		var lit := smoothstep(.42, .75, u) * _fade(u, .79)
		v.puff(spark + U * .041, .21, FLAME, lit, 3, u)
		v.glow(spark, .14, PEARL, lit, 1.3)
		return
	if e.trigger == "crit":
		var snap: Vector3 = e.target + U * e.aim_height
		Steel.cinder(v, snap, e.dir * .66, SCARLET, u * 1.96)
		v.puff(snap, .78, GOLD, _fade(u * 2.62), 3, u)
		v.line(snap - e.side * .57, snap + e.side * .57, .069, PEARL, _fade(u * 3.15))
	for j in 2:
		var t := clampf((u - .19 * j) / .81, .0, 1.0)
		var turn := TAU * t * 1.8
		var side: Vector3 = e.side * (1.0 if j == 0 else -1.0)
		var coin: Vector3 = grip + U * (1.47 * 4.0 * t * (1.0 - t)) + (side * .72 + e.dir * (.34 + .65 * j)) * sin(t * PI)
		var face: Vector3 = U * cos(turn) + (e.dir * .68 + e.side * .73) * sin(turn)
		_plate(v, "coin", coin, e.dir * .73 - e.side * .68, face, .79, GOLD, sin(PI * t))
		v.ribbon(grip, coin, .47, SCARLET if j == 1 else FLAME, .88 * sin(PI * t), 3, t)
		v.glow(coin + U * .31, .43, PEARL, sin(PI * t) * .76)
	var together := smoothstep(.42, .75, u) * _fade(u, .79)
	v.puff(grip + U * .17, .68, FLAME, together, 3, u)
	v.glow(grip, .39, PEARL, together, 1.3)


# 项充 · 盾后连珠镖
func _snare(v, e, u: float) -> void:
	if e.phase == "cast":
		for k: int in [-1, 1]:
			var motion: Vector3 = e.side * cos(TAU * u + .29) + U * sin(TAU * u + .29)
			var dart: Vector3 = e.hand + motion * (.41 + .43 * u) * float(k)
			v.item("dart", dart, motion.cross(e.dir) * float(k), .64, SPRING, _away(u), u * 2.5)
			v.cord(e.hand, dart, .074, BRASS, _away(u), u)
			v.glow(dart, .24, PEARL, u)
	elif e.phase == "release":
		var grip := _away(u * 2.07)
		var fall := smoothstep(.52, .98, u)
		var a := _fade(u, .68)
		var radius: float = e.r * (.97 - .61 * grip)
		var center: Vector3 = e.target + U * (.26 + .86 * (1.0 - fall))
		for k: int in [-1, 1]:
			var side: Vector3 = e.side * float(k)
			var stake: Vector3 = v.ground(e.target + side * e.r * .74 + e.dir * (.57 * k), .23)
			_shaft(v, "dart", stake + U * (.13 + 1.07 * (1.0 - _away(u * 7.2))), side * .69 - U, 2.12, 1.48, SILVER, a, k * .72)
			v.ribbon(e.hand, stake, .23, SPRING, .64 * _fade(u * 2.63), 0, u)
			v.puff(stake, 1.49, CLAY, .79 * _fade(u * 2.11), 1, u)
			v.glow(stake + U * .39, .49, GOLD, a)
			var last := stake
			for j in 16:
				var f := float(j) / 15.0
				var phi := .5 * PI + TAU * f + grip * PI * 1.5 * f
				var off := _radial(e, phi) * float(k)
				var p: Vector3 = center + off * radius * (1.0 - .19 * f) + U * ((f - .5) * k * 1.11 * (1.0 - fall))
				if fall > .0 and not e.studio:
					var floor_at: Vector3 = v.ground(p, .074 + .08 * f)
					p.y = lerpf(p.y, floor_at.y, fall)
				v.cord(last, p, .137 - f * .037, BRASS if k == 1 else SPRING, .94 * a, f)
				if j % 7 == 0:
					v.item("link", p, off.cross(U), .55, BRASS, a, phi)
				last = p

func _pierce(v, e, u: float) -> void:
	if e.phase != "cast" and e.phase != "release":
		return
	var ready: bool = e.phase == "cast"
	var bow: Vector3 = e.left + e.dir * .19
	var pull := _away(u) if ready else exp(-20. * u) * cos(49. * u)
	var nock := Steel.draw_bow(v, bow, e.dir, (U + e.side * .13).normalized(), pull, 1., BRASS, _away(u) if ready else _fade(u * 2.95))
	if ready:
		_shaft(v, "arrow", nock + e.dir * .86, e.dir, 2.74, 1.72, GOLD, _away(u))
		v.glow(nock + e.dir * 1.69, .28, PEARL, u)
		return
	# 放箭第一帧与拉满的箭同长同向。过阵后箭镞下压钉地，尾羽绕入土点减幅颤动。
	var fly := _away(u * 5.51)
	var bury := clampf((u - .124) / .245, .0, 1.)
	var seat := smoothstep(.0, 1., bury)
	var a := _fade(u, .61)
	var start: Vector3 = bow + e.dir * .86
	var tip := start.lerp(e.end + U * 1.13, fly)
	tip.y += .47 * fly * (1. - fly) - 1.19 * seat
	var after := maxf(.0, u - .34)
	var wobble := .13 * exp(-6.91 * after) * sin(59. * after)
	var axis: Vector3 = (e.dir - U * (.67 * seat + wobble) + e.side * .39 * wobble).normalized()
	var span := 1.72 + .49 * fly
	_shaft(v, "arrow", tip - axis * span * .5, axis, 2.74 + .94 * fly, span, GOLD, a, 5.6 * fly)
	if seat > .57:
		var stamp := maxf(.0, (u - .258) / .742)
		v.puff(e.end + U * (.13 + .41 * stamp), .66 + .56 * stamp, CLAY, .67 * _fade(stamp), 1, stamp)
		v.burst(e.end + U * .09, e.dir, .92, CLAY, stamp * 1.42, 3, 1)
	if u > .67:
		return
	var trail := _fade(u / .67, .19)
	var origin: Vector3 = e.origin + U * 1.29
	var air := start.lerp(e.end + U * 1.13, fly)
	var reach := minf(3.68, air.distance_to(start))
	v.ribbon(origin.lerp(air, seat * .57), air, .49, SILVER, .51 * trail, 4, u)
	v.ribbon(air - e.dir * reach, air, .32, PEARL, trail, 0, u)
	v.glow(air, .43, PEARL, .78 * trail)
	for j in 5:
		var angle := TAU * j / 5. + u * 1.29
		var radial: Vector3 = U * cos(angle) + e.side * sin(angle)
		var cone: Vector3 = air - e.dir * reach * .87 + radial * (.52 + .74 * u) * fly
		v.ribbon(cone, air, .31, SILVER, .71 * trail, 4, u)
		var vane: Vector3 = origin.lerp(air, .21 + .137 * j) + radial * (.34 + u * .47) + U * (u - 1.42 * u * u)
		v.item("feather", vane, -e.dir + radial * sin(u * 5.81 + j), .62, SILVER, trail * fly, angle + u * 3.43)

func _wind_step(v, e, u: float) -> void:
	if e.phase == "cast":
		for k: int in [-1, 1]:
			var ankle: Vector3 = e.pos + e.side * .31 * k + U * .15
			v.item("reed", ankle, e.dir + U * (.71 - .41 * u), .74, SPRING, _away(u), .37 * k)
			v.ribbon(ankle - e.dir * 1.13, ankle + U * .27, .34, SPRING, u, 4, u)
	elif e.phase == "release":
		var a := _fade(u, .44)
		var run: Vector3 = (e.pos - e.origin).slide(U)
		var ahead: Vector3 = e.dir if e.studio or run.length_squared() < .04 else run.normalized()
		var across := ahead.cross(U)
		for k: int in [-1, 1]:
			var origin: Vector3 = e.pos + across * .31 * k + U * .21
			if not e.studio:
				var step: Vector3 = e.origin + across * .26 * k
				Steel.skid(v, step, -ahead * 1.23, CLAY, u * 1.89)
			var prev := origin
			for j in range(1, 9):
				var f := float(j) / 8.0
				var twist := (f * 5.62 + u * 7.43) * k
				var swirl := across * cos(twist) + U * sin(twist)
				var p := origin - ahead * f * (1.46 + 2.04 * _away(u)) + swirl * (.34 + .36 * f) + U * (.28 + f * .76)
				v.ribbon(prev, p, .49 + .14 * f, SILVER if j == 1 else SPRING, a * (.97 - .34 * f), 4, u)
				if j == 3 or j == 7:
					v.item("reed", p, -ahead + swirl * .55, 1.17, SPRING, a, twist)
					v.glow(p, .34, SPRING, a * .79)
				prev = p
			v.puff(origin, 1.19, SILVER, .56 * a, 4, u)

func _eight_arms(v, e, u: float) -> void:
	var back: Vector3 = e.pos + U * 1.58 - e.dir * .54
	var reach: Vector3 = (e.side * .76 - e.dir * .65).normalized()
	var outward := reach.cross(U)
	var width := .36 if e.studio else 1.0
	var guard := .81 if e.studio else 1.61
	if e.studio:
		back = e.pos + STAGE_BACK * .37 + U * 1.18
		reach = STAGE_WING
		outward = -STAGE_BACK
	if e.phase == "cast":
		_plate(v, "shield", back, U, outward, guard, BRASS, _away(u))
		for j in 8:
			var angle := TAU * (j + .5) / 8.0
			var ray: Vector3 = reach * sin(angle) + U * cos(angle)
			var extent := .24 + .25 * u if e.studio else .34 + .44 * u
			v.item("dart", back + ray * extent, ray, .71 * sqrt(width), GOLD, _away(u), angle)
			v.glow(back + ray * (extent + .29 * sqrt(width)), .22 * sqrt(width), PEARL, u)
	elif e.phase == "release":
		var spread := _away(u * 4.83)
		var a := _fade(u, .56)
		_plate(v, "shield", back, U, outward, guard, BRASS, a)
		# 四对拟臂收向真实双手。此招只强化平攻，镖尖不会离手射向远端。
		for j in 8:
			var pair := j % 4
			var k := 1.0 if j < 4 else -1.0
			var hand: Vector3 = e.hand if k > 0.0 else e.left
			var t := smoothstep(.31 + .085 * pair, .65 + .098 * pair, u)
			var angle := PI * (pair + .5) / 4.0
			var ray: Vector3 = reach * (k * sin(angle)) + U * cos(angle) * (.82 if pair < 2 else .48)
			var elbow: Vector3 = back + ray * (.74 + .72 * spread) + reach * (.19 * k) - e.dir * .24
			var fist: Vector3 = back + ray * (.88 + 1.38 * spread) + e.dir * (.27 + .21 * spread)
			if e.studio:
				# 臂从盾后展开，最上面一对向外偏开冠顶，最低一对收到膝侧。
				ray = reach * k * (.19 + .85 * sin(angle)) + U * cos(angle) * (.83 if pair < 2 else .74)
				elbow = back + ray * (.32 + .26 * spread) + reach * (.091 * k) + STAGE_BACK * .09
				fist = back + ray * (.41 + .49 * spread) - STAGE_BACK * (.083 + .089 * spread)
			elbow = elbow.lerp(hand - e.dir * .48 * width, t)
			fist = fist.lerp(hand, t)
			var axis: Vector3 = (ray * (1.0 - t) + e.dir * (.35 + t)).normalized()
			var opacity := .96 * _fade(t, .84)
			v.ribbon(back, elbow, .38 * width, BRASS, opacity * .84, 6, u)
			v.ribbon(elbow, fist, .44 * width, GOLD, opacity, 0, u)
			v.item("scale", elbow, ray, .69 * width, BRASS, opacity, angle)
			_shaft(v, "dart", fist + axis * .31 * width, axis, 1.74 * width, 1.18 * width, SILVER, opacity, k * angle)
			v.glow(fist + axis * .86 * width, .43 * width, GOLD, opacity, 1.14)
			# 镖柄抵达掌心的那一拍，各自亮一下铜箍。八道虚臂收束后不再向外射出。
			if t > .61 and t < 1. and not e.studio:
				var click := sin(PI * (t - .61) / .39)
				v.item("link", fist, axis, .29, BRASS, click, k * angle)
				v.line(fist - axis * .17, fist + axis * .24, .056, PEARL, click, 1.31)
		v.puff(e.hand, .69 * width, GOLD, .7 * sin(PI * u), 0, u)
		v.puff(e.left, .69 * width, GOLD, .7 * sin(PI * u), 0, u)


# 李衮 · 火龙箭、斗星火与神雷
const DIPPER := [
	Vector2(-.81, .19), Vector2(-.49, .22), Vector2(-.24, .04),
	Vector2(.09, -.1), Vector2(.31, -.57), Vector2(.82, -.41), Vector2(.56, .07)
]

func _dragon(v, e, u: float) -> void:
	if e.studio:
		_portrait_dragon(v, e, u)
		return
	if e.phase == "cast":
		var shaft: Vector3 = e.hand + e.dir * .29
		v.item("arrow", shaft, e.dir, 1.84, BRASS, _away(u))
		for k: int in [-1, 1]:
			var fin: Vector3 = shaft + e.side * float(k) * (.34 - .21 * u)
			v.ribbon(fin - e.dir * .9, shaft + e.dir * .85, .24, SCARLET, u, 3, u)
			v.item("scale", fin, e.dir, .42, GOLD, u, .64 * k)
		v.puff(shaft + e.dir * .84, .58, FLAME, u, 3, u)
	elif e.phase == "release":
		var fly := _away(u * 5.21)
		var a := _fade(u, .45)
		var start: Vector3 = e.origin + U * 1.23
		var head: Vector3 = start.lerp(e.end + U * 1.13, fly)
		v.item("arrow", head - e.dir * 1.28, e.dir, 2.68, BRASS, a, .53)
		v.puff(head - e.dir * .48, 1.33, FLAME, .93 * a, 3, u)
		for k: int in [-1, 1]:
			var eye: Vector3 = head + e.side * (.31 * k) - e.dir * .46 + U * .21
			var brow: Vector3 = eye - e.dir * .43 + U * .17
			var horn: Vector3 = brow - e.dir * .94 + e.side * (.38 * k) + U * .52
			v.glow(eye, .31, PEARL, a, 1.62)
			v.line(brow, horn, .127, GOLD, a)
			v.line(brow.lerp(horn, .59), horn + U * .37 + e.dir * .41, .081, BRASS, a)
			v.ribbon(head, brow - e.dir * 1.53 + e.side * k * .67, .23, GOLD, a, 3, u)
		# 龙脊火舌顺头尾连续提交，鳞背与焰腹分别按自身方向采样。
		var last := head
		for j in range(1, 15):
			var t := j / 14.0
			var sway := 10.36 * t - 8.8 * u
			var spine: Vector3 = head.lerp(start, t) + e.side * sin(sway) * e.width * .32 * sin(PI * t) + U * (.39 * cos(sway) + .43 * u) * sin(PI * t)
			v.ribbon(last, spine, 1.38 - .79 * t, SCARLET, .91 * a, 3, u)
			v.ribbon(last - U * .16, spine - U * .16, .38, GOLD, a * .64, 0, u)
			if j % 2 == 1:
				var scale_pos: Vector3 = spine + U * (.46 + u * 1.42 - u * u * 2.6) + e.side * cos(j * 2.3) * u * 1.09
				v.item("scale", scale_pos, e.dir + U * sin(sway), .68 - .26 * t, BRASS, _fade(u, .6), sway)
			last = spine

func _portrait_dragon(v, e, u: float) -> void:
	var start: Vector3 = e.hand + SHIELD_WING * .11 - U * .162
	var end: Vector3 = e.origin + SHIELD_WING * 1.63 + SHIELD_FRONT * .37 + U * 1.04
	var axis := (end - start).normalized()
	var across := axis.cross(U).normalized()
	if e.phase == "cast":
		var shaft := start + axis * .14
		v.item("arrow", shaft, axis, .81, BRASS, _away(u))
		for k: int in [-1, 1]:
			var fin := shaft + across * float(k) * (.18 - .11 * u)
			v.ribbon(fin - axis * .28, shaft + axis * .39, .088, SCARLET, u, 3, u)
			v.item("scale", fin, axis, .164, GOLD, u, .64 * k)
		v.puff(shaft + axis * .38, .22, FLAME, u, 3, u)
	elif e.phase == "release":
		var fly := _away(u * 5.21)
		var a := _fade(u, .45)
		var head := start.lerp(end, fly) + axis * .53 * (1.0 - fly)
		v.item("arrow", head - axis * .39, axis, .81, BRASS, a, .53)
		v.puff(head - axis * .16, .33, FLAME, .93 * a, 3, u)
		for k: int in [-1, 1]:
			var eye := head + across * (.107 * k) - axis * .16 + U * .077
			var brow := eye - axis * .137 + U * .061
			var horn := brow - axis * .267 + across * (.142 * k) + U * .146
			v.glow(eye, .095, PEARL, a, 1.62)
			v.line(brow, horn, .036, GOLD, a)
			v.line(brow.lerp(horn, .59), horn + U * .123 + axis * .114, .023, BRASS, a)
			v.ribbon(head, brow - axis * .48 + across * k * .19, .072, GOLD, a, 3, u)
		var last := head
		for j in range(1, 15):
			var t := j / 14.0
			var sway := 10.36 * t - 8.8 * u
			var spine := head.lerp(start, t) + (across * sin(sway) * .116 + U * (.146 * cos(sway) + .108 * u)) * sin(PI * t)
			v.ribbon(last, spine, .363 - .245 * t, SCARLET, .91 * a, 3, u)
			v.ribbon(last - U * .059, spine - U * .059, .109, GOLD, a * .64, 0, u)
			if j % 2 == 1:
				var scale_pos := spine + U * (.153 + u * .46 - u * u * .88) + across * cos(j * 2.3) * u * .32
				v.item("scale", scale_pos, axis + U * sin(sway), .206 - .083 * t, BRASS, _fade(u, .6), sway)
			last = spine

func _dipper(v, e, u: float) -> void:
	var width := .214 if e.studio else 1.0
	if e.phase == "cast":
		for j in 7:
			var star: Vector2 = DIPPER[j]
			var point: Vector3 = e.hand + e.side * star.x + U * (.62 + star.y)
			if e.studio:
				point = e.hand + STAGE_WING * (.18 + .48 * star.x) + U * (.22 + .39 * star.y)
			var lit := smoothstep(.08 * j, .41 + .08 * j, u)
			v.glow(point, .28 * sqrt(width), GOLD, lit)
			v.line(point, point + U * .16 * sqrt(width), .039 * sqrt(width), SCARLET, lit)
	elif e.phase == "release":
		var a := _fade(u, .42)
		var base: Vector3
		var last: Vector3
		for j in 7:
			var star: Vector2 = DIPPER[j]
			var p: Vector3
			if e.studio:
				# 斗柄在前沿斜向靴外，斗口在刀下。七道焰柱各有自己的火种。
				p = e.pos + STAGE_WING * (.23 + 1.21 * star.x) - STAGE_BACK * (.52 + 1.32 * star.y) + U * .057
			else:
				p = v.ground(e.target + (e.side * star.x + e.dir * star.y) * e.r, .13)
			if j == 3:
				base = p
			if j > 0:
				v.ribbon(last, p, .32 * width, BRASS, .64 * a, 3, u)
			if j == 6:
				v.ribbon(p, base, .32 * width, BRASS, .64 * a, 3, u)
			last = p
			var t := clampf(u * 1.31 - .041 * j, 0.0, 1.0)
			var h := (.41 + 2.87 * _away(t * 3.6)) * (1.0 - .74 * t * t) * (.83 + .27 * cos(2.03 * j))
			if e.studio:
				h *= .15 + .14 * absf(star.x)
			var plume: Vector3 = p + U * h + e.dir * (.39 * sin(12.61 * t + j) + .29) * width + e.side * (.24 * cos(j)) * width
			var gust: Vector3 = plume + e.dir * (.56 + .38 * t) * width + U * (.34 + .67 * t) * width
			v.glow(p + U * .17 * width, .84 * width, PEARL, _fade(t), 1.29)
			v.ribbon(p, plume, (1.21 + .29 * cos(j * 2.79)) * width, SCARLET, _fade(t), 3, t)
			v.puff(p + U * .27 * width, (.97 + .28 * sin(j + t * 8.6)) * width, FLAME, .82 * _fade(t, .29), 3, t)
			v.puff(gust, (.96 + t * 1.32) * width, SMOKE, .76 * sin(PI * t), 1, t)
			v.ribbon(plume - U * .52 * width, gust, .34 * width, SMOKE, .51 * _fade(t), 1, t)

func _heart_fire(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	if e.studio:
		# 让火星顺臂甲下缘绕出，掌背与刀刃之间保持可见的间隙。
		var wrist: Vector3 = e.hand - STAGE_WING * .19 - U * .14
		var flame: Vector3 = e.hand + STAGE_WING * .32 - U * .091
		var heat := sin(PI * u)
		v.puff(wrist, .267 + .061 * sin(u * 13.49), SCARLET, .82 * heat, 3, u)
		v.glow(wrist, .159, GOLD, heat)
		for j in 3:
			var t := clampf(u * 1.56 - .23 * j, .0, 1.0)
			var travel := t * t
			var crest: Vector3 = e.hand - STAGE_BACK * (.136 * cos(j * 2.09)) - U * (.292 + .147 * sin(j * 2.09))
			var spark := wrist.lerp(crest, travel).lerp(crest.lerp(flame, travel), travel)
			v.ribbon(wrist, spark, .092, FLAME, sin(PI * t), 3, t)
			v.ribbon(spark, flame, .062, SCARLET, sin(PI * t), 6, t)
			v.glow(spark, .101, PEARL, sin(PI * t))
		return
	var shield: Vector3 = e.left + e.dir * .157 + U * .13
	var edge: Vector3 = e.hand + e.dir * .93 + U * .14
	var a := sin(PI * u)
	v.puff(shield, .53 + .11 * sin(u * 13.49), SCARLET, .81 * a, 3, u)
	v.glow(shield, .37, GOLD, a)
	# 盾缘到刀尖的三道弧线依次翻高、向前、扫低。只留火星刚刚走过的弧段。
	for j in 3:
		var t := clampf(u * 1.56 - .23 * j, 0.0, 1.0)
		if t <= .0 or t >= 1.0:
			continue
		var lane := j - 1.0
		var shoulder: Vector3 = shield + e.dir * (1.09 + .49 * j) - e.side * (.29 + .35 * lane) + U * (.79 - .63 * lane)
		var elbow: Vector3 = edge + e.dir * (1.15 - .47 * lane * lane) + e.side * (.34 + .51 * lane) + U * (.42 - .91 * lane)
		var strength := smoothstep(.0, .16, t) * _fade(t, .76)
		var tip := shield
		var last := tip
		for m in 7:
			var f := m / 6.0
			var s := lerpf(maxf(.0, t - .54), t, f)
			s *= .77 + .23 * s
			var inv := 1.0 - s
			tip = shield * (inv * inv * inv) + 3.0 * inv * s * (shoulder * inv + elbow * s) + edge * (s * s * s)
			if m > 0:
				v.ribbon(last, tip, .083 + .29 * f, SCARLET if j != 1 else FLAME, strength * (.35 + .58 * f), 3, t)
			if m == 6:
				v.line(last, tip, .067, PEARL, strength, 1.28)
			last = tip
		v.glow(tip, .385, GOLD if j != 1 else PEARL, strength, 1.56)
		v.puff(tip, .431, SCARLET, strength * .76, 3, t)
	var kindle := smoothstep(.44, .66, u) * _fade(u, .8)
	if e.trigger == "stance":
		var flick: Vector3 = e.dir * .61 - e.side * .23
		Steel.cinder(v, edge, flick, FLAME, (u - .43) / .57)
	v.ribbon(e.hand + e.dir * .24, edge, .26, GOLD, .87 * kindle, 3, u)
	v.glow(edge, .41, PEARL, kindle, 1.42)

func _thunderbolt(v, e, u: float) -> void:
	if e.studio:
		_portrait_thunderbolt(v, e, u)
		return
	if e.phase == "cast":
		var core: Vector3 = e.hand.lerp(e.left, .36) + U * (.51 + .39 * u)
		for j in 4:
			var angle := j * PI * .5 + u * 3.4
			var side: Vector3 = e.side * cos(angle) + e.dir * sin(angle)
			var contact: Vector3 = core + side * (1.36 - .91 * u) + U * (.38 * sin(j * 2.38))
			v.item("scale", contact, side.cross(U), .62, BRASS, _away(u), angle)
			v.ribbon(contact, core, .14, SILVER, u, 5, u)
		v.puff(core, .69 + .53 * u, SCARLET, _away(u), 3, u)
		v.glow(core, .59, PEARL, u, 1.71)
	elif e.phase == "release":
		var core: Vector3 = e.hand.lerp(e.left, .36) + U * .9
		v.ribbon(core - e.dir * .84, core + e.dir * .86, .76, SCARLET, _fade(u), 3, u)
		for k: int in [-1, 1]:
			var hand: Vector3 = e.hand if k > 0 else e.left
			v.ribbon(hand, core, .24, SILVER, .93 * (1.0 - u), 5, u)
			v.puff(hand - e.dir * u * .54, .67, SMOKE, .68 * (1.0 - u), 1, u)
	elif e.phase == "flight":
		var p: Vector3 = e.pos
		var angle: float = e.age * 25.4
		var span := _wake_span(e, 2.86)
		var spindle: Vector3 = e.side * cos(angle) + U * sin(angle)
		# 两块带铜钉的弧面相对铆合，火芯从赤道的窄缝和前顶的撞针透出。
		for k: int in [-1, 1]:
			var normal: Vector3 = e.dir * float(k)
			var cap := Basis(normal.cross(spindle), normal, spindle) * Basis.from_scale(Vector3(.943, 1.76, .943))
			v.prop("shield", p + normal * .239, cap, BRASS, 1.0)
		v.glow(p + e.dir * .506, .429, PEARL, .96, 1.58)
		v.puff(p - e.dir * .37, 1.14, SCARLET, .82, 3, u)
		if span > .33:
			v.ribbon(p - e.dir * .33, p - e.dir * span, .778, FLAME, .89, 3, u)
		for j in 3:
			var turn := angle + j * TAU / 3.0
			var off: Vector3 = e.side * cos(turn) + U * sin(turn)
			var tangent: Vector3 = e.side * sin(turn) - U * cos(turn)
			var contact: Vector3 = p + off * .528 - e.dir * .102
			_plate(v, "scale", contact, -e.dir + tangent * .67, off, .63, BRASS, .98)
			v.line(p + off * .41 + e.dir * .136, contact + off * .084, .068, GOLD, .97, 1.42)
			if span < .29:
				continue
			var knot: Vector3 = contact - e.dir * (.37 * span) + tangent * .318 + off * .15
			var fork: Vector3 = p - e.dir * (.61 * span) + off * .298 - tangent * .194
			var tail: Vector3 = p - e.dir * span * (.95 - j * .119) + tangent * .19
			v.ribbon(contact, knot, .249, ICE, .93, 5, u)
			v.ribbon(knot, fork, .196, SILVER, .91, 5, u)
			v.ribbon(fork, tail, .126, ICE, .77, 5, u)
			v.line(fork, fork + off * .296 - e.dir * (.14 * span), .041, SILVER, .81)
	elif e.phase == "impact":
		var p: Vector3 = e.pos
		var a := _fade(u, .36)
		var start: Vector3 = p + U * (6.27 - u * 1.64) - e.dir * .62
		var last := start
		# 主干在结算首帧贯通。侧叉都指向同一弹着点。
		for j in range(1, 8):
			var t := float(j) / 7.0
			var point: Vector3 = start.lerp(p, t) + e.side * (cos(j * 3.58 + 1.1 * u) * .77 * sin(t * PI))
			v.ribbon(last, point, .54 - t * .16, SCARLET, a, 5, u)
			v.line(last, point, .096, SILVER, a, 1.58)
			if j == 3 or j == 5:
				var fork: Vector3 = point + e.side * (.95 if j == 3 else -.97) + U * .29
				v.ribbon(fork, p, .17, ICE, .79 * a, 5, u)
			last = point
		v.ribbon(p, e.target + U * .07, .61, PEARL, a, 5, u)
		v.glow(p, 1.67, GOLD, _fade(u * 2.56), 1.68)
		v.puff(p + U * .62 * u, 1.5 + .68 * u, SCARLET, .91 * a, 3, u)
		for j in 6:
			var ray := _radial(e, j * TAU / 6.0)
			var f := clampf(u / (.68 + .029 * j), .0, 1.)
			var hop := maxf(.0, (u - .68 - .029 * j) / (.32 - .029 * j))
			var shell: Vector3 = p + ray * (u * (1.58 - .58 * u) * (1.18 + .37 * cos(j)))
			var soil: Vector3 = v.ground(shell, .08)
			shell.y = lerpf(p.y, soil.y, f * f) + (1.76 + .68 * cos(2.63 * j)) * f * (1. - f) + .61 * hop * (1. - hop)
			v.item("scale", shell, ray + U * sin(f * 6.37 + j), .46, BRASS, _fade(u, .81), 7.2 * f + hop + j)
			v.ribbon(shell - ray * .61 + U * .17, shell, .15, FLAME, _fade(f), 3, u)
			if j % 2 == 0 and hop > .0:
				v.glow(soil, .21, FLAME, _fade(hop), 1.15)


func _portrait_thunderbolt(v, e, u: float) -> void:
	# 蓄雷跟着刀手下移，抛出与落雷共用同一终点。收势只影响尚未飞完的那段。
	var core: Vector3 = e.hand + SHIELD_WING * .294 - U * .128
	var foot: Vector3 = e.origin + SHIELD_WING * 1.137 + SHIELD_FRONT * .26
	var hit := foot + U * .93
	if e.phase == "cast":
		core += U * (.14 * (1.0 - u))
		for j in 4:
			var angle := j * PI * .5 + u * 3.4
			var side := SHIELD_FRONT * cos(angle) + SHIELD_WING * sin(angle)
			var contact := core + side * (.389 - .251 * u) + U * (.117 * sin(j * 2.38))
			v.item("scale", contact, side.cross(U), .188, BRASS, _away(u), angle)
			v.ribbon(contact, core, .047, SILVER, u, 5, u)
		v.puff(core, .197 + .168 * u, SCARLET, _away(u), 3, u)
		v.glow(core, .165, PEARL, u, 1.71)
	elif e.phase == "release":
		v.ribbon(core - SHIELD_WING * .179, core + SHIELD_WING * .23, .19, SCARLET, _fade(u), 3, u)
		for k: int in [-1, 1]:
			var hand: Vector3 = e.hand if k > 0 else e.left
			var bend := hand.lerp(core, .46) - U * (.086 if k > 0 else .46)
			v.ribbon(hand, bend, .057, SILVER, .93 * (1.0 - u), 5, u)
			v.ribbon(bend, core, .069, SILVER, .93 * (1.0 - u), 5, u)
			v.puff(hand - U * (.09 + u * .146), .191, SMOKE, .68 * (1.0 - u), 1, u)
	elif e.phase == "flight":
		var p := core.lerp(hit, u) + U * (.109 * sin(PI * u))
		var angle: float = e.age * 25.4
		var shaft := (hit - core).normalized()
		var across := shaft.cross(U).normalized()
		var up := across.cross(shaft)
		var span := .21 + .53 * u
		v.puff(p, .382, SCARLET, .96, 3, u)
		v.glow(p, .163, PEARL, .97, 1.69)
		v.ribbon(p, p - shaft * span, .237, FLAME, .78, 3, u)
		for j in 3:
			var turn := angle + j * TAU / 3.0
			var off := across * cos(turn) + up * sin(turn)
			var contact := p + off * .182
			v.item("scale", contact, -shaft, .172, BRASS, .87, turn)
			var knot := contact - shaft * span * .41 - off * .119 + (across * sin(turn) - up * cos(turn)) * .139
			v.ribbon(contact, knot, .085, ICE, .87, 5, u)
			v.ribbon(knot, contact - shaft * span * .91 - off * .196, .054, SILVER, .78, 5, u)
	elif e.phase == "impact":
		var a := _fade(u, .36)
		var start := hit + U * (1.48 - .35 * u) - SHIELD_FRONT * .18
		var last := start
		for j in range(1, 8):
			var t := float(j) / 7.0
			var point := start.lerp(hit, t) + SHIELD_WING * (.175 * cos(j * 3.58 + 1.1 * u) * sin(t * PI))
			v.ribbon(last, point, .156 - t * .052, SCARLET, a, 5, u)
			v.line(last, point, .032, SILVER, a, 1.58)
			if j == 3 or j == 5:
				var fork := point + SHIELD_WING * (.184 if j == 3 else -.274) + U * .093
				v.ribbon(fork, hit, .053, ICE, .79 * a, 5, u)
			last = point
		v.ribbon(hit, foot + U * .059, .176, PEARL, a, 5, u)
		v.glow(hit, .423, GOLD, _fade(u * 2.56), 1.68)
		v.puff(hit + U * .182 * u, .43 + .19 * u, SCARLET, .91 * a, 3, u)
		for j in 6:
			var ray := _radial(e, j * TAU / 6.0)
			var shell := hit + ray * (_away(u) * (.282 + .061 * cos(j))) + U * ((.41 + .098 * cos(2.63 * j)) * u - 1.23 * u * u)
			v.item("scale", shell, ray, .145, BRASS, _fade(u, .72), 8.42 * u + j)
			v.ribbon(shell - ray * .185 + U * .047, shell, .046, FLAME, a, 3, u)


# 段景住 · 牧马弯刀，旋风始终从走过的路径卷回
func _recurve(v, e, u: float) -> void:
	if e.phase == "cast":
		var ready: Vector3 = (e.side * .74 - e.dir * u + U * (.42 - u * .29)).normalized()
		var tip: Vector3 = e.hand + ready * 1.58
		v.item("dao", e.hand + ready * .66, ready, 1.91, GOLD, _away(u), .21)
		v.line(e.hand, tip, .052, PEARL, u)
		v.ribbon(tip - e.dir * .64, tip, .27, CLAY, u, 1, u)
	elif e.phase == "release":
		var wind := maxf(.001, float(e.fx.get("windup", .3)))
		var brace := clampf(e.age / wind, 0.0, 1.0)
		var distance: float = clampf((e.pos - e.origin).dot(e.dir), 0.0, e.len)
		var sweep := clampf(distance / maxf(e.len, .1), .0, 1.0)
		var brake: float = wind + (e.len + e.lost_trail) / 35. if e.studio or e.span <= .0 else e.span
		var curl := smoothstep(brake - .05, brake + .34, e.age)
		var a := _fade(u, .75)
		var angle := 2.39 - 2.12 * sweep + .89 * curl
		var shaft := (_radial(e, angle) + U * (.14 - .37 * brace + .48 * curl)).normalized()
		var tip: Vector3 = e.hand + shaft * 2.03
		_shaft(v, "dao", e.hand + shaft * .91, shaft, 3.67, 2.37, GOLD, a, .21 + .94 * curl)
		v.ribbon(tip - shaft * 1.49, tip, .45, PEARL, a, 0, u)
		v.glow(tip, .49, GOLD, a)
		v.puff(v.ground(e.pos - e.dir * .49, .32), .81 + 1.14 * brace, CLAY, .75 * a, 1, u)
		# 仅在原地蓄势时卷向提刀一侧。冲锋未动前不会在前路画出假轨迹。
		if distance < 2.0:
			var pinch := 1.0 - smoothstep(.0, 2.0, distance)
			var previous := tip
			for j in range(1, 8):
				var t := j / 7.0
				var swing := _radial(e, angle + t * (1.53 + 1.13 * brace))
				var path: Vector3 = e.pos + swing * (2.04 + .36 * t) + U * (.26 + (1.0 - t) * (tip.y - e.pos.y - .26))
				var taper := 1.0 - smoothstep(.66, 1.0, t)
				v.ribbon(previous, path, .018 + (.7 - .34 * t) * taper, GOLD, pinch * brace * (.92 - .56 * t) * (.21 + .79 * taper), 4, u)
				if j % 2 == 1:
					v.item("leaf", path, swing.cross(U) + U * .34, .62, GOLD, pinch * brace * taper, t + u * 8.97)
				previous = path
		if distance < .05:
			return
		# 沿刚刚扫过的地面卷回。刃光与尘风的末四段合在同一点，不能留一截等宽的亮边。
		var last := tip
		var last_edge := tip
		var width: float = e.width * .37
		var reach := minf(distance, 5.94) * (1.0 - .39 * curl)
		for j in range(1, 13):
			var f := float(j) / 12.0
			var behind := reach * f
			var taper := 1.0 - smoothstep(2.0 / 3.0, 1.0, f)
			var fade := 1.0 - smoothstep(2.0 / 3.0, 1.0, f - 1.0 / 24.0)
			var twist := PI * (.31 + 1.14 * f + 1.39 * curl)
			var back: Vector3 = e.pos - e.dir * behind
			var crosswind: Vector3 = e.side * width * sin(twist)
			var ribbon: Vector3 = v.ground(back + crosswind, .71 + .53 * cos(twist))
			var edge := ribbon + U * (.11 * taper)
			var opacity := (.95 - .56 * f) * a * fade
			var ochre := GOLD.lerp(CLAY, smoothstep(.17, .73, f))
			v.ribbon(last, ribbon, .014 + (.92 - .37 * f) * taper, ochre, opacity, 4, u)
			v.ribbon(last_edge, edge, .009 + (.29 - .09 * f) * taper, PEARL, opacity * .66, 0, u)
			if j % 3 == 1:
				v.puff(v.ground(back + crosswind * .57, .24), .84 + .59 * f, CLAY, .62 * opacity, 1, u)
				v.item("leaf", ribbon, shaft.cross(U), .46 - .18 * f, BRASS, opacity, twist * 1.37)
			last = ribbon
			last_edge = edge

func _falcon(v, e, u: float) -> void:
	var width := .32 if e.studio else 1.0
	if e.phase == "cast":
		for k: int in [-1, 1]:
			var elbow: Vector3 = e.pos + e.side * k * (.53 + u * .54) + U * (1.09 + u * 1.13)
			if e.studio:
				elbow = e.pos + STAGE_BACK * .3 + STAGE_WING * k * (.32 + .37 * u) + U * (1.04 + u * .75)
			v.item("feather", elbow, U + e.side * k * .33, .97 * sqrt(width), GOLD, _away(u), k * .58)
			v.ribbon(e.hand, elbow, .18 * sqrt(width), BRASS, u, 6, u)
	elif e.phase == "release":
		var shaft: Vector3 = (e.dir + U * .53 - e.side * .14).normalized()
		var blade := .41 if e.studio else 1.0
		if e.studio:
			shaft = (STAGE_WING * .53 + U * .81 + e.dir * .09).normalized()
		v.item("dao", e.hand + shaft * .62 * blade, shaft, 1.76 * blade, SILVER, _fade(u, .67))
		for k: int in [-1, 1]:
			var side: Vector3 = e.side * float(k)
			var last: Vector3 = e.pos + U * 2.81
			if e.studio:
				side = STAGE_WING * float(k)
				last = e.pos + STAGE_BACK * .4 + U * 1.54
			for j in 4:
				var t := clampf((u - .061 * j) / .81, .0, 1.0)
				var dive := smoothstep(.13, .85, t)
				var reach := .75 + j * .42 + .39 * sin(t * PI)
				var feather: Vector3 = e.pos + side * reach + U * (3.47 - .16 * j + .49 * sin(j)) - e.dir * (.28 + .29 * j)
				if e.studio:
					reach = .46 + j * .19 + .117 * sin(t * PI)
					feather = e.pos + side * reach + U * (1.79 - .091 * j + .23 * sin(j)) + STAGE_BACK * (.31 + .048 * j)
				var edge: Vector3 = e.hand + shaft * (.48 + j * .26) * blade
				feather = feather.lerp(edge, dive) + U * sin(PI * dive) * .41 * sqrt(width)
				if e.studio and k < 0:
					# 远翼先绕到脑后，再擦着刀背归拢。
					feather += STAGE_BACK * (.69 * sin(PI * dive))
				var aim: Vector3 = (-U * (1.0 - dive) + shaft * dive + side * (.46 + j * .14) - e.dir * (.29 * (1.0 - dive))).normalized()
				var a := _fade(t, .81)
				v.ribbon(last, feather, .41 * width, BRASS, a * .82, 6, t)
				v.item("feather", feather, aim, (1.67 - j * .09) * width, GOLD, a, .64 * k)
				v.glow(feather + aim * .58 * width, .39 * width, PEARL, sin(PI * t))
				last = feather
		v.line(e.hand, e.hand + shaft * 1.49 * blade, .067 * width, GOLD, sin(PI * u))
		if not e.studio:
			# 隼羽合拢后，沿刀背前后两次走光，提示的是连击提速。
			for j in 2:
				var pass_t := (u - .29 - .17 * j) / .49
				if pass_t > .0 and pass_t < 1.:
					var edge: Vector3 = e.hand + shaft * (.29 + 1.19 * _away(pass_t))
					v.line(edge - shaft * .39, edge, .093, PEARL, sin(PI * pass_t), 1.27)

func _stirrup(v, e, u: float) -> void:
	if e.phase != "passive":
		return
	var a := sin(u * PI)
	var axis: Vector3 = (e.dir + e.side * .22 + U * (.71 - u * .49)).normalized()
	var tip: Vector3 = e.hand + axis * 1.96
	var swing: Vector3 = (-U + e.dir * (.76 * sin(10.73 * u) * (1.0 - u)) + e.side * .44).normalized()
	var iron: Vector3 = e.hand + swing * .83 + e.side * .49
	_shaft(v, "dao", e.hand + axis * .83, axis, 3.1, 2.29, IRON, a * .84)
	_plate(v, "link", iron, swing, e.side, .82, BRASS, a)
	v.line(iron + swing * .31 - e.dir * .21, iron + swing * .31 + e.dir * .21, .079, GOLD, a)
	v.ribbon(e.hand, iron - swing * .28, .19, BRASS, a, 6, u)
	var knot: Vector3 = e.hand.lerp(tip, _away(u)) + U * .061
	v.ribbon(knot - axis * .97 - U * (.24 * sin(15.29 * u)), knot, .34, RUBY, a, 6, u)
	v.glow(knot, .46, PEARL, a, 1.19)
	if e.trigger == "cavalry":
		var low: Vector3 = e.target + U * e.aim_height * .47
		v.ribbon(low - e.side * .79, low + e.side * .73, .2, GOLD, _fade(u * 1.71), 0, u)
		v.puff(e.target + U * .11, .78, CLAY, .59 * a, 1, u)
	elif e.trigger == "crit":
		var high: Vector3 = e.target + U * e.aim_height
		v.line(high + U * .37 - e.side * .53, high - U * .37 + e.side * .53, .083, PEARL, _fade(u * 2.6))

func _saber_dance(v, e, u: float) -> void:
	var width := .316 if e.studio else 1.0
	if e.phase == "cast":
		for k: int in [-1, 1]:
			var spoke := _radial(e, (.49 + .78 * u) * k)
			var hand: Vector3 = e.hand if k > 0 else e.left
			var tip := hand + spoke * 1.68 * width + U * .19 * width
			v.item("dao", hand + spoke * .74 * width, spoke + U * .12, 1.92 * width, GOLD, _away(u), k * .38)
			v.line(tip - spoke * .91 * width, tip, .072 * width, PEARL, u)
			v.ribbon(tip + e.dir * 1.23 * width, tip, .25 * width, CLAY, u, 4, u)
	elif e.phase == "release":
		var tick := maxf(.04, float(e.fx.get("tick", .5)))
		var beat: float = e.age / tick
		var spread := _away(beat * 1.31)
		var a := _fade(u, .936)
		var settle := smoothstep(.91, 1.0, u)
		for j in 4:
			var outer := j < 2
			var spin := 1.0 if outer else -1.0
			var t := fmod(beat + (.0 if outer else .5), 1.0)
			var pitch := sin(PI * t)
			var speed := 2.54 if outer else 3.36
			var angle := j * PI + (0.0 if outer else 1.57) + spin * (speed * beat + .14 * sin(TAU * beat))
			var radius: float = lerpf(1.31, e.r * ((.88 if outer else .51) + .043 * cos(TAU * t)), spread)
			var spoke := _radial(e, angle)
			var tangent := _radial(e, angle + PI * .5) * spin
			var height := .24 + pitch * (1.24 if outer else 1.51) + (1.0 - spread) * .84
			var skimming := height < .81 and spread >= .99
			if e.studio:
				radius = lerpf(.73, (1.075 if outer else .67) + .033 * cos(TAU * t), spread)
				height = .18 + pitch * ((.49 if outer else .78) + .21 * spoke.dot(STAGE_BACK)) + (1.0 - spread) * .19
			var point: Vector3 = v.ground(e.pos + spoke * radius, height)
			var axis := (tangent + spoke * (.33 - .31 * pitch) + U * (.46 * sin(TAU * t) + settle * .69)).normalized()
			var length := (2.91 if outer else 2.33) * width
			if e.studio:
				axis.y = minf(axis.y, (height - .071) / length)
				axis = axis.normalized()
			else:
				# 刀尖贴坡时也留出刀柄厚度。反向上坡时抬刀尾，不让刀身插入土里。
				var heel: Vector3 = v.ground(point - axis * length, .12)
				axis.y = minf(axis.y, (point.y - heel.y) / length)
				axis = axis.normalized()
			_shaft(v, "dao", point - axis * length * .48, axis, length * 1.61, length, GOLD if outer else IRON, a, spin * (.12 + pitch * .74))
			v.line(point - axis * length * .54, point, .071 * width, PEARL, .86 * a)
			v.glow(point, .53 * width, GOLD if outer else SILVER, .83 * a)
			var prev := point
			for m in range(1, 7):
				var f := float(m) / 6.0
				var past := _radial(e, angle - spin * f * 1.27)
				var lift := 1.28
				if e.studio:
					lift = (.49 if outer else .78) + .21 * past.dot(STAGE_BACK)
				var blade: Vector3 = e.pos + past * radius * (1.0 - .09 * f) + U * (.22 + lift * absf(sin(PI * (t - f * .31))))
				if not e.studio:
					blade.y += (point.y - height - e.pos.y) * (1. - f)
				v.ribbon(prev, blade, (.93 - .51 * f) * width, FLAME if outer else SILVER, a * (.98 - .52 * f), 0, t)
				prev = blade
			if skimming:
				var scrape: Vector3 = v.ground(point, .16)
				v.puff(scrape - tangent * .31 * width, 1.73 * width, CLAY, a * .78, 1, t)
				v.line(scrape - tangent * 1.23 * width + U * .16 * width, scrape, .049 * width, GOLD, a)
