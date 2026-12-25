extends RefCounted

## 表现只读取战斗事件。长柄兵器按握点或锤头定位，弹道的击中段只在实际命中时绘制。
const BOOK := {
	"chai_jin_q": [.94, "锤面加速翻转，双股幽焰沿锤头拖曳，落地回震两次，紫火循裂缝追出弹起的碎土"],
	"chai_jin_w": [.55, "两股血线一高一低收向掌根，血珠先后抵腕，再由腕侧回补心口"],
	"chai_jin_e": [.38, "刃上一线金芒滑向刀尖交闪，只有暴击才在命中点溅出两束弧落的火星"],
	"chai_jin_r": [1.54, "龟钮印落券回弹，六片铁券错时翻合，朱绳穿过实物扣环，受力回颤后收进魂甲"],
	"zhu_tong_q": [.82, "龙颚压低送焰，中段先扑地两翼再翻卷，余烬沿抛物线回落，焦烟逆焰上飘"],
	"zhu_tong_w": [.34, "金鳞逐节甩成尾鞭，命中时翠鳍侧拍回抽，余鳞沿鞭梢翻落并滑散"],
	"zhu_tong_e": [.74, "青玉脊鳞从背脊到龙角逐节翻亮，龙须轻颤，颔下暖珠回入心口"],
	"zhu_tong_r": [1.69, "脚边鳞圈连续拔起，抬脊从尾部传到龙首，须梢滞后回摆，收鳞附身"],
	"suo_chao_q": [.9, "双斧相击，七瓣声浪掀起碎砾，落地低跳，回流的尘气推起护胁，甲片扣紧回颤"],
	"suo_chao_w": [.89, "热痕顺坡由斧尖烧向两翼，双钩咬合稍稍反震，火屑弹起再冷却落下"],
	"suo_chao_e": [.48, "斧背压低再反挑，金痕随真实刃路加速拉长，翻腕收斧时褪成暗铜"],
	"suo_chao_r": [.38, "过肩掷斧，刃光随斧翻转，斜劈触地后斧柄回震，甲片向前迸飞再弹落"],
	"shi_jin_q": [.66, "三对铜箍依次撞合回颤，棍头受力回弹，碎土向两侧滚开后再低跳一次"],
	"shi_jin_w": [.76, "铜箍棍尾抵地蓄势，借力翻身挑起碎土，落步擦出两道叶浪，空中风痕逐段消散"],
	"shi_jin_e": [.57, "双箍外滑扣紧时闪白，暴击只在击处擦出金线，吸血则将赤珠带回握棍手"],
	"shi_jin_r": [1.32, "旋棍分为四影，依可见分身脚点翻落，棍尾轻顿反弹，红绸滞后下垂"],
	"mu_hong_q": [1.05, "巨岩砸裂，两瓣岩壳向外翻倒，侧石回跳滚停，碎砾在贴地尘浪里二次弹落"],
	"mu_hong_w": [.72, "双手探扣，劲风向掌心抽回，双脚沿真实拖行路径犁出刹痕，落点碎石朝身后抛起"],
	"mu_hong_e": [.86, "拔根时泥块从坑边掀起，竹节受弯后逐枝折断，重枝先落，轻叶打旋飘回地面"],
	"mu_hong_r": [1.12, "石肩、曲肘、拳节分拍嵌合，橙光随落锁游过石隙，石臂逐节缩回手腕"],
	"lei_heng_q": [.64, "双斧一高一低交错横旋，刃痕追随斧口，沿途芦苇依次倒伏再回弹"],
	"lei_heng_w": [1.08, "两兽落爪分开竹苇，爪痕沿坡刨开，叶片翻落，柔苇回弹晚于竹枝"],
	"lei_heng_e": [.58, "三道虎纹错时沿臂涌向手背，金线在腕侧折回，回血时只留轻脉"],
	"lei_heng_r": [1.04, "虎啸合颚时压眉伏耳，獠牙咬合反震，两侧尘浪抛起砂砾后下落"],
	"yang_xiong_q": [.92, "赤焰旋入胸口，铁环滞后缩回，血线绕腕沿行刑刀外刃上行并在刀尖闪亮"],
	"yang_xiong_w": [10.0, "双刀掠地刻出由亮转暗的弧沟，按灼烧节拍翻起火舌和余烬，烟气贴地散开"],
	"yang_xiong_e": [.5, "刀背由金转白，熔珠凝聚后加速坠地冷却冒烟，仅在震晕时冲出双股热浪"],
	"yang_xiong_r": [1.52, "六根狱柱分对破土，两道垂链交叉绞紧判令，锁印受力回震，业火卷起判纸"],
	"xie_zhen_q": [.85, "双蛇先交颈，霜蛇贴地先喷，火蛇随后上扬，交汇腾汽，碎冰落下再滑跳"],
	"xie_zhen_w": [.95, "双蛇循冰脊分游，脊鳞逐节翻起，蛇首在两端回探，碎晶顺两侧斜抛沾地化霜"],
	"xie_zhen_e": [1.06, "蛇涎离手拉丝，落地向外溅射，丝线受拉断开，黏液鼓泡破裂后冒出绿雾"],
	"xie_zhen_r": [1.34, "两条火蛇沿地火交缠推进，背鳞逐段烧亮，蛇首先后俯冲，尾焰向两侧迸出"],
	"xie_bao_q": [1.05, "双钩先压地再刨土，沿真实冲锋足迹掀起错列土脊，土片回扣，石屑沿坡弹落"],
	"xie_bao_w": [5.0, "高低双钩卷起两层沙幕，按沙暴节拍收紧风眼，碎砾螺旋跌入后向外低弹"],
	"xie_bao_e": [.52, "蝎尾逐节传力，针尖聚珠拉丝后滴落，仅在减速生效时紫涎缠绕脚踝"],
	"xie_bao_r": [1.2, "地龙沿线拱出错齿石脊，末端双镰抵地翻挑后回扣，两侧碎石沿坡弹落"],
	"zhu_wu_q": [.49, "三点经络在指端并作一针，命中时一缕青气沿折线回补掌心"],
	"zhu_wu_w": [.79, "七星依斗柄连成步迹，旧阵消隐，四张纸符随落脚处星芒收拢"],
	"zhu_wu_e": [1.18, "八方阵旗依次翻立，阴阳爻线随方位合拢成八面护罡"],
	"zhu_wu_r": [1.27, "算筹合围锁定命门，铜轮交错咬合引下分叉雷霆，筹片震离阵心"],
}

const Impact = preload("res://chronicle/effects/arts/impact84.gd")
const UP := Vector3.UP
const GOLD := Color("ffbf56")
const IVORY := Color("fff2cd")
const BRASS := Color("c6863f")
const STEEL := Color("aec5da")
const IRON := Color("4f5568")
const FLAME := Color("ff7021")
const RED := Color("d13320")
const SOOT := Color("5a3e3a")
const SAND := Color("cda46c")
const EARTH := Color("926641")
const LEAF := Color("8da457")
const JADE := Color("55c7ac")
const MINT := Color("baf7d6")
const FROST := Color("87d4ff")
const INDIGO := Color("6646a6")
const LILAC := Color("cba6ff")
const INK := Color("373043")
const SIDES := [-1., 1.]

func draw(v, e, u:float) -> void:
	match e.id:
		"chai_jin_q": _wraith_hammer(v, e, u)
		"chai_jin_w": _blood_thread(v, e, u)
		"chai_jin_e": _fatal_edge(v, e, u)
		"chai_jin_r": _iron_charter(v, e, u)
		"zhu_tong_q": _dragon_breath(v, e, u)
		"zhu_tong_w": _scale_lash(v, e, u)
		"zhu_tong_e": _dragon_blood(v, e, u)
		"zhu_tong_r": _dragon_ascent(v, e, u)
		"suo_chao_q": _battle_cry(v, e, u)
		"suo_chao_w": _pursuit_brand(v, e, u)
		"suo_chao_e": _reverse_axe(v, e, u)
		"suo_chao_r": _headsman(v, e, u)
		"shi_jin_q": _boundless_staff(v, e, u)
		"shi_jin_w": _pole_vault(v, e, u)
		"shi_jin_e": _golden_bands(v, e, u)
		"shi_jin_r": _monkey_kings(v, e, u)
		"mu_hong_q": _rockfall(v, e, u)
		"mu_hong_w": _heave(v, e, u)
		"mu_hong_e": _uproot(v, e, u)
		"mu_hong_r": _stone_giant(v, e, u)
		"lei_heng_q": _wild_axes(v, e, u)
		"lei_heng_w": _beast_call(v, e, u)
		"lei_heng_e": _instinct(v, e, u)
		"lei_heng_r": _tiger_roar(v, e, u)
		"yang_xiong_q": _devour(v, e, u)
		"yang_xiong_w": _scorched_earth(v, e, u)
		"yang_xiong_e": _infernal_edge(v, e, u)
		"yang_xiong_r": _sentence(v, e, u)
		"xie_zhen_q": _twin_breath(v, e, u)
		"xie_zhen_w": _frost_snake(v, e, u)
		"xie_zhen_e": _venom(v, e, u)
		"xie_zhen_r": _twin_pyres(v, e, u)
		"xie_bao_q": _burrow(v, e, u)
		"xie_bao_w": _sandstorm(v, e, u)
		"xie_bao_e": _stinger(v, e, u)
		"xie_bao_r": _earth_dragon(v, e, u)
		"zhu_wu_q": _pressure_point(v, e, u)
		"zhu_wu_w": _dipper_step(v, e, u)
		"zhu_wu_e": _eight_gates(v, e, u)
		"zhu_wu_r": _thunder_engine(v, e, u)
	if Impact.visible(e) and e.kind in ["smite", "line_nuke", "sector_nuke", "shield", "blink"]:
		_legend_contacts(v, e)

func _legend_contacts(v, e) -> void:
	var t:float = e.age / Impact.SECONDS
	var a := _fade(t, .43)
	var kick := _lift(.5 * minf(1., 1.91 * t))
	var personal:bool = e.kind == "shield" and not e.fx.get("allies", false)
	var line:bool = e.kind == "line_nuke"
	for i in mini(Impact.LIMIT, e.points.size()):
		var foot:Vector3 = e.pos if personal else e.points[i]
		var h := Impact.height(e, i)
		var at := foot + UP * h
		var center:Vector3 = e.origin if e.kind == "sector_nuke" else e.target
		var d:Vector3 = e.dir if line else Impact.radial(foot, center, e.dir)
		var s := d.cross(UP)
		match e.id:
			"chai_jin_q":
				# 受锤面向下的冲力压低，紫火从甲缝中上窜。
				var seam := at - UP * (.41 * kick)
				Impact.ember(v, seam, d, t, IVORY, INDIGO, SOOT)
				Impact.chip(v, seam, d * .76, t, "scale", .27, STEEL, .16)
			"chai_jin_r":
				for k:float in SIDES:
					var clasp := at + s * k * (.86 - .45 * kick) + d * .29
					v.item("link", clasp, s + UP * (.31 * k), .34, BRASS, a, k * PI * .23)
					v.cord(clasp, clasp - s * k * .42 - UP * .13, .076, RED, a, t)
			"zhu_tong_q":
				Impact.ember(v, at - UP * .38, d, t, IVORY, FLAME, SOOT)
				var cinder := at + d * (.74 * t) + UP * (.39 * _lift(t)) + s * (.27 * sin(9. * t))
				v.line(cinder, cinder - d * .28, .073, GOLD, a, 1.21)
			"suo_chao_q":
				# 叱喝引起仇恨。两枚斧背形的尖角回指索超，不提示真实位移。
				var lead := at - d * (.31 + .42 * kick)
				for k:float in SIDES:
					var tail := lead + d * .53 + s * k * .39 + UP * .17
					v.ribbon(tail, lead, .19, RED, a, 6, t)
					v.line(tail, lead, .047, GOLD, a)
			"suo_chao_w":
				var lock := foot + UP * .21
				for k:float in SIDES:
					var jaw := lock + s * k * (.62 - .34 * kick)
					v.item("hook", jaw, d - s * k * .43, .73, BRASS, a, k * PI * .5)
					v.ribbon(jaw - d * .34, jaw + UP * (.26 + t * .51), .27, RED, a, 3, t)
			"shi_jin_q":
				var offset:Vector3 = foot - e.origin
				var edge := s * (-1. if offset.dot(s) < .0 else 1.)
				# 棍身到实击点之间只留短促的横向气震，侧边目标和正中目标方向不同。
				var joint:Vector3 = at - edge * minf(2.34, absf(offset.dot(s)))
				v.ribbon(joint.lerp(at, kick), at, .23, BRASS, .87 * a, 4, t)
				Impact.cut(v, at, d + edge * .18, t, IVORY, GOLD)
				Impact.chip(v, at, d * 1.07 + edge * .39, t, "chunk", .21, IRON, .31)
			"shi_jin_w":
				var land := foot + UP * .17
				var leaf := land + d * .91 * kick + UP * (.79 * _lift(t))
				v.item("leaf", leaf, d + UP * sin(t * 8.7), .61, LEAF, a, 7.1 * t)
				v.ribbon(land, leaf, .31, SAND, .61 * a, 1, t)
			"mu_hong_q":
				var gravel := at + UP * .17
				Impact.chip(v, gravel, d * .81 + s * .49, t, "stone", .43, EARTH, .36)
				v.puff(gravel - UP * t * .54, .66 + .41 * t, SAND, .79 * a, 1, t)
			"mu_hong_e":
				Impact.chip(v, at, d * .28 - s * 1.04, t, "bamboo", .71, BRASS, .38)
				var leaf := at - s * kick + UP * (.68 * _lift(t) + .17 * sin(t * 11.3))
				v.item("leaf", leaf, s + UP * sin(t * 8.3), .62, LEAF, a, 7.2 * t)
				v.ribbon(at, leaf, .21, SAND, .54 * a, 4, t)
			"lei_heng_q":
				var offset:Vector3 = foot - e.origin
				var right := 1. if offset.dot(s) > .0 else -1.
				var blade := s * right + d * .49 - UP * (.29 * right)
				Impact.cut(v, at, blade, t, IVORY, BRASS)
				Impact.chip(v, at, blade * .76, t, "scale", .28, STEEL, .43)
			"lei_heng_r":
				var ear := at + UP * h * .39
				for k:float in SIDES:
					var shock := ear + d * .38 * kick + s * k * (.29 + .36 * kick)
					v.ribbon(ear + s * k * .28, shock, .28, SAND, a, 4, t)
					v.puff(shock + UP * .27 * t, .41, GOLD, .71 * a, 0, t)
			"yang_xiong_r":
				Impact.cuff(v, at + UP * h * .21, d, s, t, IRON, true)
				var seal_pt := at - d * .39
				v.item("paper", seal_pt, -UP + s * .17, .71, GOLD.lerp(RED,t), a, .47 * t)
				v.ribbon(seal_pt, seal_pt + UP * .66, .42, FLAME, a, 3, t)
			"xie_zhen_q":
				var ankle := foot + UP * .23
				Impact.chip(v, ankle, s * .81, t, "crystal", .48, FROST, .56)
				var steam := ankle + d * .31 + UP * (.49 + .67 * t)
				v.ribbon(ankle, steam, .33, FLAME, .89 * a, 3, t)
				v.puff(steam, .73 + t * .58, MINT, .62 * _lift(t), 1, t)
			"xie_zhen_e":
				var wet := at + d * (.41 * kick) - UP * ((h - .17) * t * t)
				v.ribbon(at.lerp(wet,t*t), wet, .13, JADE, a, 2, t)
				v.glow(wet, .19, MINT, a, .93)
				v.puff(wet + UP * .21, .56 + .31 * t, LEAF, .63 * _lift(t), 1, t)
			"xie_bao_r":
				var slab := (UP * .91 + d * .51).normalized()
				var rise := .17 + h * .73 * kick
				v.item("stone", foot + slab * (rise * .43), slab, rise, EARTH, a, .63, .57)
				v.line(foot + UP * .16, foot + slab * rise, .073, SAND, a)
				Impact.chip(v, at, d * .89, t, "chunk", .29, BRASS, .67)
			"zhu_wu_w":
				var paper := at + s * (.71 * kick) + UP * .47 * _lift(t)
				v.item("paper", paper, d + UP * cos(t * 6.8), .54, GOLD, a, .71 + 5. * t)
				v.line(foot + UP * .17, paper, .059, FROST, a, 1.17)
			"zhu_wu_e":
				for k:float in SIDES:
					var glyph := at - d * .32 + UP * k * .17
					var shard := s * (.23 + .19 * kick)
					v.line(glyph - shard, glyph + shard, .081, GOLD, a)
					v.ribbon(glyph - shard, glyph - shard * .19, .19, MINT, a, 4, t)
			"zhu_wu_r":
				var crown := at + UP * 1.12
				var joint := at + UP * .43 + s * (.21 * cos(t * 28.))
				v.line(crown, joint, .077, MINT, _fade(t*1.73), 1.28)
				v.line(joint, at, .062, IVORY, _fade(t*1.73), 1.34)
				Impact.chip(v, at, d * .71 + s * .26, t, "bamboo", .49, BRASS, .49)

func _progress(t:float, start:float, finish:float) -> float:
	return clampf((t - start) / (finish - start), 0., 1.)

func _fade(t:float, start:float = .55) -> float:
	return 1. - smoothstep(start, 1., t)

func _lift(t:float) -> float:
	return 4. * t * (1. - t)

func _turn(d:Vector3, s:Vector3, angle:float) -> Vector3:
	return d * cos(angle) + s * sin(angle)

## 给定尖端方向和刃向，处理兵器自转。转轴垂直地面时也有明确的刃向。
func _weapon(v, key:String, center:Vector3, tip:Vector3, edge:Vector3, length:float, tint:Color, a:float) -> void:
	var z := tip.normalized()
	var y := z.cross(edge).normalized()
	v.prop(key, center, Basis(y.cross(z), y, z).scaled_local(Vector3(1.19, 1.41, 1.) * length), tint, a)

# 柴进。锤的旋转轴在重心附近，头朝下着地，手柄在锤头回弹时轻颤。
func _wraith_hammer(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var foot:Vector3 = e.target
	if e.phase == "cast":
		var t := _progress(u, .28, 1.)
		var cock := 2.38 - .83 * smoothstep(0., .28, u)
		var pitch := cock - (TAU + 1.747) * t * (.68 + .32 * t)
		var axis := _turn(d, UP, pitch)
		var grip:Vector3 = e.hand + _turn(d, UP, cock) * .56
		# 以锤面而非柄尾对齐出手与触地两端，余焰沿上一段真实锤头轨迹拖曳。
		var stop := foot + UP * .67 - _turn(d, UP, -.197) * .81
		var mid := grip.lerp(stop, t)
		mid += UP * (_lift(t) * 3.22)
		var head := mid + axis * (.683 + .127 * t)
		_weapon(v, "hammer", mid, axis, _turn(d, UP, pitch - PI * .5), 2.04 + .38 * t, STEEL, smoothstep(0., .2, u))
		for k:float in SIDES:
			var lag := maxf(.0, t - (.086 + k * .017))
			var prior := _turn(d, UP, cock - (TAU + 1.747) * lag * (.68 + .32 * lag))
			var tail := grip.lerp(stop, lag) + UP * (3.22 * _lift(lag)) + prior * (.683 + .127 * lag)
			tail += s * (.24 * k) + UP * (.49 * (1. - t))
			v.ribbon(tail, head + s * (.22 * k), .48, INDIGO, .78 * smoothstep(.0, .21, u), 3, u)
			v.glow(head + s * (.31 * k), .26, LILAC, u)
		v.puff(head, 1.18, INDIGO, .58, 3, u)
	elif e.phase == "release":
		var a := _fade(u, .37)
		# 打击面着地，锤柄反弹至斜上方。锤心靠近来向，给受击者留出轮廓。
		var strike := _progress(u, .0, .397)
		var rebound := _progress(u, .397, .581)
		var recoil := _lift(strike) + .182 * _lift(rebound)
		var pitch := -.197 - .81 * recoil + sin(u * 31.) * .13 * _fade(u * 2.6, .09)
		var axis := _turn(d, UP, pitch)
		var head := foot + UP * (.67 + .36 * recoil) - d * (1.02 * recoil) + s * (.46 * recoil)
		_weapon(v, "hammer", head - axis * .81, axis, _turn(d, UP, pitch - PI * .5), 2.42, STEEL, _fade(u, .34))
		v.puff(head, 1.58, LILAC, .82 * _fade(u * 3.), 0, u)
		v.ribbon(head + d * .61, head - d * .54 + UP * 1.24, .93, INDIGO, .71 * a, 3, u)
		for j in 5:
			var ray:Vector3 = v.axis(j * 2.4 + e.seed * 3.)
			var dist:float = e.r * (.59 + .21 * sin(2.8 * j))
			var lag := .012 * j
			var t := _progress(u, lag, .23 + .026 * j)
			if t <= .0:continue
			var elbow:Vector3 = v.ground(foot + ray * (dist * t * .39) - ray.cross(UP) * (.49 * t), .14)
			var end_pt:Vector3 = v.ground(foot + ray * (dist * t), .15)
			var hook := end_pt + (ray.cross(UP) * .64 - ray * .56) * t
			v.ribbon(foot + UP * .13, elbow, .69, INK, .82 * a, 4, u)
			v.ribbon(elbow, end_pt, .43, INDIGO, .68 * a, 4, u)
			v.ribbon(elbow, hook, .24, LILAC, .8 * a, 5, u)
			var plume := hook + UP * (.39 + .79 * _lift(u) + .34 * cos(j * 2.17))
			v.puff(hook + UP * .36, 1.48 + .47 * cos(j), INDIGO, .69 * a, 1, u)
			v.ribbon(hook, plume, .68, INDIGO, .69 * a, 3, u)
			v.glow(plume + UP * u, .19, LILAC, a)
			# 碎土从裂口内沿起跳，触地后只余一次低弹，不能随裂纹前缘平移。
			var hop := _progress(u, .071 + lag, .48 + lag)
			var roll := _progress(u, .48 + lag, .77 + lag)
			if hop > .0 and roll < 1.:
				var ground:Vector3 = v.ground(foot + ray * dist * (.24 + .59 * hop + .094 * roll), .093)
				var chip := ground + UP * ((1.13 - j * .13) * _lift(hop) + .125 * _lift(roll))
				v.item("chunk", chip, ray + UP * (.55 - hop), .49 + .12 * sin(j), EARTH, _fade(roll), hop * 7. + roll * 1.93)

func _blood_thread(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var palm:Vector3 = e.hand
	var heart:Vector3 = e.pos + UP * 1.26 + e.dir * .16
	var source:Vector3 = palm + e.dir * .86 + UP * .37
	var drain:bool = e.trigger == "lifesteal"
	if drain:
		source = e.target + UP * e.aim_height
	# 两条血线的首尾先后离开伤口，血珠越过掌根才点亮心口。习得时只在手边示意。
	var size := .74 if drain else 1.
	for k:float in SIDES:
		var head := _progress(u, .037 * (k + 1.), .713 + .056 * k)
		if head <= .0:continue
		var pull := smoothstep(.0, 1., head)
		var tail := smoothstep(.21, 1., head)
		var arch:Vector3 = UP * (.37 + .21 * k) + e.side * (.47 * k)
		var last := source.lerp(palm, tail) + arch * _lift(tail)
		for i in 4:
			var f := (i + 1.) * .25
			var t := lerpf(tail, pull, f)
			var bead := source.lerp(palm, t) + arch * _lift(t)
			v.ribbon(last, bead, (.053 + .109 * f) * size, RED, .89 * _fade(head, .7), 6, u)
			last = bead
		v.glow(last, (.16 + .122 * pull) * size, Color("ff6241"), _lift(head), 1.14)
		if drain:
			v.item("crystal", last, palm - source + arch * (4. - 8. * pull), .21 * _lift(head), RED, .84, k * u, .63)
	var return_t := smoothstep(.57, .96, u)
	var pulse := _lift(_progress(u, .54, .94))
	var vein := palm.lerp(heart, return_t) - UP * (.073 * pulse)
	v.puff(palm, .42 * size, RED, .56 * pulse, 6, u)
	v.line(palm.lerp(heart, return_t * return_t), vein, .072 * size, RED, pulse)
	v.glow(vein, .28 * size, Color("ff7565"), return_t * _fade(u, .84))

func _fatal_edge(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var h:Vector3 = e.hand
	var edge:Vector3 = (e.dir * .86 + UP * .5 - e.side * .23).normalized()
	var flash := smoothstep(0., .43, u)
	var flare:Vector3 = h + edge * (1.18 * flash) + e.side * (.072 * _lift(flash))
	var spark := _lift(_progress(u, .23, .98))
	v.ribbon(h + edge * (.86 * flash * flash), flare, .25, GOLD, _fade(u, .43), 0, u)
	v.line(flare - edge * .35, flare + edge * .23, .064, IVORY, _fade(u), 1.35)
	for k:float in SIDES:
		var ray:Vector3 = (UP * .64 - e.dir * .39 + e.side * k).normalized()
		v.line(flare - ray * (.27 * spark), flare + ray * (.51 * spark), .058, IVORY, spark, 1.5)
	v.glow(flare, .52 * spark, GOLD, spark)
	v.puff(flare, 1.17, GOLD, .69 * spark, 0, u)
	if e.trigger == "crit":
		var contact:Vector3 = e.target + UP * e.aim_height
		Impact.chip(v, contact, e.side * .68 + e.dir * .29, u, "scale", .28, STEEL, .47)
		# 只有实暴击在命中点析出两道火星，向刃口退出方向减速下坠。
		for k:float in SIDES:
			var t := _progress(u, .0, .66 + .11 * k)
			var drift:Vector3 = e.side * (.53 * k) - e.dir * .26
			var cut := contact + drift * t + UP * (.21 * _lift(t) - .37 * t * t)
			v.line(cut - drift * .103 + UP * (.08 * t), cut, .039, GOLD, _fade(t), 1.22)
		v.ribbon(contact + UP * .54 - e.side * .36, contact - UP * .36 + e.side * .21, .25, GOLD, _fade(u, .14), 0, u)
		v.glow(contact, .44, IVORY, _fade(u, .14), 1.27)

func _iron_charter(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var chest:Vector3 = e.pos + UP * 1.32 + d * .59
	# 演武台上按掌中铁券的尺寸做六片小甲。扣环和丹绳也跟券面缩放。
	var close_up:bool = e.studio
	var plate := .37 if close_up else 1.
	if e.phase == "cast":
		var open := smoothstep(0., .54, u)
		var press := smoothstep(.59, 1., u)
		var page:Vector3 = e.left.lerp(chest, open)
		var stamp:Vector3 = e.hand.lerp(chest + UP * ((1.15 - .894 * press * press) * plate), open)
		v.item("tablet", page, -d, 1.21 * plate, IRON, open)
		v.item("seal", stamp, d, .72 * plate, GOLD, open)
		for k:float in SIDES:
			var edge := page + s * (.26 * k * plate)
			v.ribbon(edge - d * (.43 * plate), edge + d * (.43 * plate), .055 * plate, RED, open, 6, u)
		v.glow(page + UP * (.12 * plate), .68 * plate, RED, press)
	elif e.phase == "release":
		var lock := smoothstep(.12, .46, u)
		var absorb := smoothstep(.69, 1., u)
		var a := _fade(u, .76)
		var spring := _lift(_progress(u, .0, .114))
		var seal := chest + UP * (.256 + .23 * spring + 1.51 * smoothstep(.061, .29, u) - absorb)
		var stamp_alpha := _fade(u, .42)
		if close_up:
			var recoil := smoothstep(0., .32, u)
			seal = chest + UP * ((.256 + .113 * spring) * plate + .21 * _lift(recoil)) - d * (.31 * recoil)
			stamp_alpha = 1. - smoothstep(.14, .36, u)
		v.item("seal", seal, d, (.72 + .21 * smoothstep(.0, .17, u)) * plate, GOLD, stamp_alpha)
		v.puff(chest, 1.24 * plate, RED, _fade(u * 3.), 6, u)
		var first := Vector3.ZERO
		var previous := Vector3.ZERO
		var tension := (.73 * lock if close_up else smoothstep(.031, .26, u)) * a
		var seal_ray := .74 * _fade(u, .39)
		for j in 6:
			var offset := mini(j, 6 - j) * .015
			var t := smoothstep(offset, .22 + offset, u)
			var caught := _progress(u, .31 + offset, .59 + offset)
			var tremor := sin(11.4 * caught) * (1. - caught) * (1. - caught)
			var theta := TAU * j / 6. + .49 * _lift(t) * (1. - lock)
			var n := _turn(d, s, theta)
			var tangent := n.cross(UP)
			var rad := (1.84 - .52 * lock - .74 * absorb - .12 * tremor) * (.65 if close_up else 1.)
			var face:Vector3 = e.pos + n * rad + UP * (1.02 + absorb * .16 + .44 * plate * _lift(t))
			var p := chest.lerp(face, t)
			# 券面向外，朱砂沿长边显出。翻起时以各自的铰轴为轴。
			var z := _turn(-n, UP, t * 1.32 + .19 * tremor)
			var normal := z.cross(tangent)
			var b := Basis(tangent * (1.21 + 1.12 * t), normal * 1.22, z * (1.21 + .56 * t))
			v.prop("tablet", p, b.scaled(Vector3.ONE * plate), IRON, a if j == 0 else a * t)
			var ink := p + normal * (.118 * plate)
			v.ribbon(ink - z * (.48 * plate), ink + z * (.48 * plate), .15 * plate, RED, t * a, 6, u)
			# 顶环位于器物局部 +Z .388。按本帧各券的铰点穿绳，翻转时也能合围。
			var hinge := p + b.z * (.388 * plate)
			if j == 0:
				first = hinge
			elif tension > .005:
				v.cord(previous, hinge, .166 * plate, RED, tension, u)
			previous = hinge
			v.item("link", hinge, tangent, .39 * plate, BRASS, t * a, PI * .5 + tremor * .3)
			if close_up:
				# 近景沿扣环依次亮起，留出双臂与脸部的剪影。
				var snap := _progress(u, .24 + offset, .44 + offset)
				v.glow(hinge, .135, GOLD, .73 * _lift(snap), .84)
			else:
				v.line(ink + z * .26 - tangent * .23, ink + z * .26 + tangent * .23, .055, GOLD, lock * a)
				v.line(ink - tangent * .14, ink + tangent * .14, .043, GOLD, lock * a)
				v.ribbon(seal, hinge, .11, LILAC, t * seal_ray, 6, u)
		if tension > .005:
			v.cord(previous, first, .166 * plate, RED, tension, u)

# 朱仝。颚骨在吐息时向上掀，飞行中的龙尾按真实弹道的切线摆动。
func _low_dragon_breath(v, e, u:float) -> void:
	# 枪下探出龙颚，短焰离口后再扇形铺开，焦烟和火星顺势离开握枪的双手。
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var muzzle:Vector3 = e.origin + UP * 1.09 + d * .97
	var nose := muzzle + d * .133 - UP * .047
	if e.phase == "cast":
		var gape := smoothstep(.14, .93, u)
		for k:float in SIDES:
			var cheek := muzzle - d * .125 + s * (.108 * k)
			v.item("scale", cheek, d + UP * .26, .343, JADE, gape, k * 1.08)
			v.line(cheek + UP * .056, muzzle + UP * (.049 + gape * .102) + s * (k * .068), .021, GOLD, gape)
			var nostril := muzzle + s * (.058 * k)
			v.ribbon(nostril + d * (.52 - .33 * u) + s * (.16 * k), nostril, .116, SOOT, .45 * gape, 4, u)
			v.glow(cheek + d * .085 + UP * .089, .073, GOLD, u)
		v.puff(muzzle, .136 + u * .217, FLAME, gape, 3, u)
	elif e.phase == "release":
		var reach:float = e.len
		var half := deg_to_rad(float(e.fx.get("arc", 50.)) * .5)
		var jet := _fade(u, .28)
		v.ribbon(muzzle, nose + d * .48 - UP * .35, .168, GOLD, .83 * jet, 3, u)
		for k:float in SIDES:
			var jaw := muzzle + s * k * .121
			v.item("scale", jaw, (d - UP * .35).normalized(), .354, JADE, jet, 1.13 * k)
			v.glow(jaw + UP * .073, .09, GOLD, jet)
		for j in 5:
			var off := .5 * (j - 2)
			var ray := _turn(d, s, off * half * .92)
			var tangent := ray.cross(UP)
			var front := smoothstep(.0, .147 + .062 * absf(off), u)
			var shift := .025 * sin(j * 4.8 + u * 6.)
			var shoulder:Vector3 = v.ground(e.origin + ray * (reach * (.617 + shift)), .74 + .093 * cos(j * 4. + u * 7.))
			var billow:Vector3 = v.ground(e.origin + ray * (reach * (.751 - shift)), .541)
			var far:Vector3 = v.ground(e.origin + ray * (reach * (.882 + .079 * _lift(u))), .26)
			shoulder = nose.lerp(shoulder, .27 + .73 * front)
			billow = nose.lerp(billow, .22 + .78 * front)
			far = nose.lerp(far, .2 + .8 * front)
			var heat := .5 + .44 * sin(j * 2.42 + u * 11.)
			var vent := shoulder.lerp(billow, .58) + tangent * (.111 * cos(j * 4.81)) + UP * (.219 * heat)
			var smoke := far.lerp(billow, .42) + UP * (.159 + u * .37)
			v.ribbon(nose, shoulder, .163 - .073 * absf(off), FLAME, .59 * jet, 3, u)
			v.puff(shoulder, .269 + .181 * heat, FLAME, .54 * jet, 3, u)
			v.ribbon(shoulder, billow, .31, RED, .59 * jet, 1, u)
			v.ribbon(vent - ray * .183, vent + ray * .179 + UP * (.205 * heat), .189 + .203 * heat, RED, .54 * jet, 3, u)
			v.puff(smoke, .37 + .197 * heat, SOOT, .47 * _lift(u), 1, u)
			v.ribbon(billow + ray * .07, far + UP * (.129 + .33 * heat), .34 + .231 * heat, FLAME, .65 * jet, 3, u)
			var loft := _progress(u, .14 + .039 * absf(off), .90 + .037 * sin(j))
			var ember := billow.lerp(far, loft) + UP * (_lift(loft) * (.34 + .078 * j))
			v.glow(ember, .069, GOLD, _lift(loft), 1.32)

func _dragon_breath(v, e, u:float) -> void:
	if e.studio:
		_low_dragon_breath(v, e, u)
		return
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var muzzle:Vector3 = e.origin + UP * 1.89 + d * .81
	if e.phase == "cast":
		var gape := smoothstep(.14, .93, u)
		for k:float in SIDES:
			var cheek := muzzle - d * .42 + s * (.34 * k)
			v.item("scale", cheek, d + UP * .26, 1.08, JADE, gape, k * 1.08)
			v.line(cheek + UP * .17, muzzle + UP * (.16 + gape * .34) + s * (k * .21), .098, GOLD, gape)
			var nostril := muzzle + s * (.17 * k)
			v.ribbon(nostril + d * (1.6 - u) + s * (.5 * k), nostril, .38, SOOT, .45 * gape, 4, u)
			v.glow(cheek + d * .28 + UP * .26, .19, GOLD, u)
		v.puff(muzzle, .42 + u * .65, FLAME, gape, 3, u)
	elif e.phase == "release":
		var reach:float = e.len
		var half := deg_to_rad(float(e.fx.get("arc", 50.)) * .5)
		var jet := _fade(u, .28)
		var nose := muzzle + d * .57 + UP * .14
		var gape := _fade(u, .21)
		# 鳞片向后张开形成上下颚。角根在眼后，热气从两颚之间压向地面。
		for k:float in SIDES:
			var jaw := nose - d * .13 + s * k * .32
			var eye := jaw + UP * .31 + s * k * .12 - d * .19
			v.item("scale", jaw + UP * .13, d + UP * (.09 + .21 * gape) - s * k * .29, 1.24, JADE, jet, 1.07 * k)
			v.item("scale", jaw - UP * (.07 + .16 * gape), d - UP * (.12 + .39 * gape) - s * k * .23, .94, BRASS, jet, 2.13 * k)
			v.ribbon(eye, eye - d * .61 + s * k * .23 + UP * .37, .21, GOLD, .91 * jet, 0, u)
			v.glow(eye, .247, GOLD, jet, 1.38)
		var throat := nose + d * 1.02 - UP * .21
		v.ribbon(nose - d * .29, throat + d * .86 - UP * .34, .89, GOLD, .87 * jet, 3, u)
		v.puff(throat, 1.12, FLAME, .57 * jet, 3, u)
		# 七个浪尖中间隔取三个，直接接到俯冲的焰心与两侧卷流。浪尖之间横向翻卷。
		var prior := throat
		var lift := _lift(u)
		for j in 7:
			var off := float(j - 3) / 3.
			var ray := _turn(d, s, half * off * .942)
			var heat := .5 + .5 * sin(j * 2.51 - u * 9.)
			# 喉口压焰后由中央先送出，外瓣稍迟。烟灰从已经过焰的部位上卷。
			var front := smoothstep(.0, .137 + .089 * absf(off), u)
			var depth := (.816 + .12 * lift + .064 * heat) * (.27 + .73 * front)
			var top:Vector3 = v.ground(e.origin + ray * (reach * depth), .47 + heat * .81)
			if j % 2 == 1:
				var bank := float(j - 3) * .5
				var curl := sin((bank + 1.) * 4.7 - u * 8.4)
				var pulse := .5 + .5 * cos((bank + 1.) * 4.7 - u * 8.4)
				var wind := ray.cross(UP)
				var near_pt:Vector3 = e.origin + ray * (reach * (.293 + .036 * curl)) + wind * (.34 * curl - .31 * bank)
				var far_pt:Vector3 = e.origin + ray * (reach * (.561 + .057 * pulse)) + wind * (.92 * bank - .38 * curl)
				var dip:Vector3 = v.ground(near_pt, .65 + .16 * pulse)
				var roll:Vector3 = v.ground(far_pt, .47 + .42 * pulse)
				dip = throat.lerp(dip, .39 + .61 * front)
				roll = throat.lerp(roll, .34 + .66 * front)
				v.ribbon(throat - d * .38, dip, 1.08 - .37 * absf(bank), GOLD, .72 * jet, 3, u)
				v.ribbon(dip, roll, 2.09 + .56 * pulse, FLAME, .62 * jet, 3, u)
				v.ribbon(roll, top, 3.14 + .71 * pulse, RED, .53 * jet, 3, u)
				v.puff(roll + UP * .49, 1.63 + .86 * pulse, FLAME, .58 * jet, 3, u)
				var loft := _progress(u, .114 + .048 * absf(off), 1.)
				var ash := roll.lerp(top, .29 + .49 * loft) + UP * (.58 + 1.58 * loft)
				v.puff(ash + wind * curl, 2.53 + pulse, SOOT, .49 * _lift(loft), 1, u)
				v.glow(dip.lerp(top, loft) + UP * (1.84 * _lift(loft)), .22, GOLD, _lift(loft), 1.31)
			if j > 0:
				v.ribbon(prior, top, 1.86 + .97 * heat, FLAME, (.36 + .15 * heat) * jet, 3, u)
			prior = top
			v.puff(top + UP * (.23 + .59 * heat), 1.24 + 1.39 * heat, RED, .62 * jet, 3, u)
			if j % 2 == 0:
				var skip := _progress(u, .17 + .05 * absf(off), .92 + .04 * cos(j))
				var ember := top - ray * (.96 * skip) + UP * ((1.32 + heat) * _lift(skip))
				v.glow(ember, .18, GOLD, _lift(skip), 1.2)
				v.line(ember, ember + ray * .19 + UP * ((skip - .5) * .6), .047, FLAME, .78 * _lift(skip))

func _scale_lash(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	if e.phase == "cast":
		var anchor:Vector3 = e.hand
		var last := anchor
		var coil := smoothstep(.0, .55, u)
		var snap := smoothstep(.55, 1., u)
		for i in 6:
			var t := float(i + 1) / 6.
			var sweep := sin(3.8 * t - 1.67 * coil - 2.32 * snap) * (1.73 - .31 * snap)
			var p := anchor + (s * sweep + d * (-.51 - .93 * coil + 2.81 * snap) + UP * (.72 + .29 * coil - .81 * snap)) * t
			v.ribbon(last, p, .34 * t + .12, JADE, .6 * u, 6, u)
			v.item("scale", p, (p - last).normalized(), .44 + .29 * t, GOLD, smoothstep(.0, t, u), t)
			last = p
		v.glow(last, .56, GOLD, u)
	elif e.phase == "release":
		# 接住上一段末节的坐标，余力向外甩开时真弹体已交给 flight。
		var sweep:Vector3 = e.hand + d * (1.37 + 1.23 * u) + s * (-.268 + 1.13 * _lift(u)) + UP * (.2 * (1. - u))
		v.ribbon(e.hand, sweep, .61, JADE, _fade(u, .14), 4, u)
		for i in 3:
			var fleck := sweep - d * (.34 * i) + UP * (u * (.41 + .37 * i))
			v.item("scale", fleck, d, .33, GOLD, _fade(u, .2), i * 1.8 + 6. * u)
	elif e.phase == "flight":
		var tip:Vector3 = e.pos
		var last := tip
		var drift:Vector3 = tip - e.origin
		var length := minf(3.37, .36 + drift.slide(UP).length())
		var bend := .39 + .61 * smoothstep(.36, 2.61, length)
		for i in 7:
			var t := float(i + 1) / 7.
			var swing:float = float(e.age) * 19. - t * 5.32
			var p := tip - d * (length * t) + (s * (.83 * sin(swing)) + UP * (.44 * cos(swing))) * (t * bend)
			v.ribbon(last, p, .91 - .63 * t, JADE, .91, 6, u)
			v.item("scale", last.lerp(p, .38), (last - p).normalized(), 1.03 - .57 * t, GOLD, 1., sin(swing) * .92)
			if i % 2 == 0:
				v.glow(p + UP * (.21 - .12 * t), .28 - t * .13, MINT, .87)
			last = p
		for k:float in SIDES:
			var undulate:float = .12 * sin(e.age * 19. + .44 * k)
			var fin := tip - d * .31 + s * (.34 * k) + UP * undulate
			v.item("scale", fin, (d - s * (.74 * k) - UP * undulate * 2.).normalized(), 1.16, JADE, 1., .61 * k + undulate)
			v.line(fin - s * (.19 * k), tip + d * .14, .053, GOLD, .91)
	elif e.phase == "impact":
		var p:Vector3 = e.pos
		# 两瓣尾鳍接在真实命中点，横拍过肩旋回。脱落的鳞不随尾梢折返。
		var lash := _lift(_progress(u, .0, .31) * .5)
		var whip := smoothstep(.31, .86, u)
		var axis := _turn(d, s, 1.63 * lash - 2.07 * whip)
		var across := axis.cross(UP)
		var end := p + s * (1.32 * lash - 1.91 * whip) - d * (.21 * lash + .97 * whip) + UP * (.57 * whip - .26 * lash)
		var follow := _fade(u * 1.29, .46)
		if follow > .005:
			v.ribbon(p - s * 1.6 + UP * .43, end, .73, GOLD, follow, 0, u)
			for k:float in SIDES:
				var fin := end - axis * .31 + across * (.34 * k)
				v.item("scale", fin, axis - across * (.74 * k), 1.16, JADE, follow, k * (.61 + .71 * lash))
		var height:float = maxf(.0, p.y - e.target.y - .061)
		for j in 6:
			var t := _progress(u, .029 * j, .78 + .044 * j)
			if t <= .0 or t >= 1.:continue
			var n := _turn(s, d, -.74 + .415 * j)
			var fly := _progress(t, .0, .77)
			var offset := n * ((.89 + .14 * j) * _lift(.5 * t)) + s * (.21 * j)
			var chip:Vector3 = v.ground(p + offset, .061)
			chip.y += height * (1. - fly * fly) + (.67 + .29 * cos(j * 2.03)) * _lift(fly)
			var vein := _turn(n, UP, .48 - 1.37 * fly + .89 * _progress(t, .77, 1.))
			v.item("scale", chip, vein, .47 - .032 * j, JADE if j % 2 else GOLD, _fade(t, .73), 7. * t + j)
			if j % 3 and fly < .91:
				v.line(chip - vein * .36, chip, .059, IVORY, _fade(fly * 1.1, .25))

func _dragon_blood(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var flank := -s if s.z < .0 else s
	if e.studio:
		# 让角尖与后肩同处焦面，龙颚从肩外探出，再向心口回收。
		flank = (-s - d * .63).normalized()
	var grip:float = (e.hand.y + e.left.y) * .5 - e.pos.y
	# 人物志步战，实战骑乘。把脊线的起点提到鞍后，肩头的龙角越过披挂。
	var height := clampf(grip + .08, 1.27, 1.43) if e.studio else clampf(grip + .17, 2.13, 2.38)
	var size := .557 if e.studio else 1.
	var spine:Vector3 = e.pos + UP * height
	var heart := spine + d * (.39 * size)
	var rise := smoothstep(.0, .36, u)
	var fold := smoothstep(.52, .865, u)
	var tail := smoothstep(.31, .85, u)
	# 学会时升龙。平时回血只从鞍侧亮起三片小鳞，收尾随暖珠沉入心口。
	if e.trigger == "regen" and not e.studio:
		for i in 3:
			var step := _progress(u, .071 * i, .78 + .081 * i)
			var start := spine + flank * (.46 - .13 * i) - UP * (.29 + .13 * i)
			var plate := start.lerp(heart, step) + UP * (.31 * _lift(step))
			v.item("scale", plate, -UP + d * step, .31, JADE.lerp(MINT, step), _lift(step), i * .34)
		v.glow(heart, .26, GOLD, _lift(_progress(u, .47, .97)), .89)
		return
	var a := smoothstep(.0, .113, u) * (1. - smoothstep(.62, .88, u))
	var last := spine
	for i in 7:
		var t := i / 6.
		var along := lerpf(tail, 1., t) * rise
		var curve := along * 1.87
		var sweep := flank * (1.17 * sin(curve)) - d * (.73 * cos(curve))
		sweep += UP * (-.24 + .984 * along + .173 * sin(PI * along))
		var p := spine + sweep * size
		p = p.lerp(heart, fold) + d * (.31 * _lift(fold) * size)
		if i > 0:
			var axis := (p - last).normalized()
			var pulse := _lift(_progress(u, .044 * i, .257 + .044 * i))
			var plate := (.31 + .19 * t) * size * (.29 + .71 * rise) * (1. - .63 * fold)
			v.ribbon(last, p, plate * .69, JADE, .91 * a, 6, u)
			v.item("scale", last.lerp(p, .61), axis, plate, JADE.lerp(MINT, .69 * pulse), a, .67 * sin(curve) + .34 * pulse)
			if i % 2 == 0:
				var edge := UP * (plate * .127)
				v.ribbon(last + edge, p + edge, plate * .138, MINT, .81 * a, 0, u)
		last = p
	var show := smoothstep(.115, .335, u)
	var head := size * show * (1. - .73 * fold)
	var facing := (d - UP * (.12 + .78 * fold)).normalized()
	var snout := last + facing * (.48 * head)
	v.item("scale", last, facing, .61 * head, JADE, a)
	v.item("scale", snout - facing * (.083 * head), facing, .382 * head, BRASS, a)
	for k:float in SIDES:
		var brow := last + (s * (.164 * k) + UP * .103) * head
		var bend := brow + (s * (.18 * k) - d * .177 + UP * .326) * head
		var tip := bend + (s * (.095 * k) - d * .205 + UP * .235) * head
		var tine := bend + (d * .126 + UP * .167) * head
		v.line(brow, bend, .057 * head, GOLD, a)
		v.line(bend, tip, .041 * head, IVORY, a)
		v.line(brow.lerp(bend, .63), tine, .036 * head, GOLD, a)
		v.glow(brow + facing * (.116 * head), .139 * head, GOLD, a, 1.14)
		var whisker := snout + (s * (.392 * k) + UP * (.092 + .075 * sin(11. * u + k))) * head
		v.ribbon(snout, whisker, .063 * head, GOLD, a, 6, u)
		v.ribbon(whisker, whisker - (d * .49 + UP * .14) * head, .048 * head, MINT, .81 * a, 6, u)
	var beat := _lift(smoothstep(.61, 1., u))
	v.ribbon(snout, heart, .163 * size, JADE, _lift(fold), 4, u)
	var pearl := snout.lerp(heart, smoothstep(.51, .82, u))
	v.glow(pearl, .142 * size, MINT, _lift(fold))
	v.glow(heart, (.21 + .21 * beat) * size, GOLD, beat, .9)

# 人物志已有带须角的实体龙。小鳞从脚边同一圈延续到腾身，最高处回到身后。
func _molting_scales(v, e, u:float) -> void:
	var gather := u if e.phase == "cast" else 1.
	var travel := u if e.phase == "release" else 0.
	var flow := gather * .32 + travel * .68
	var rise := smoothstep(0., .54, travel)
	var fold := smoothstep(.55, 1., travel)
	var a := smoothstep(0., .59, gather) * _fade(travel, .59)
	var spin := -2.68 + 1.32 * gather + 4.36 * rise + .58 * fold
	var last:Vector3 = e.pos
	for i in 17:
		var f := i / 16.
		var ray := _turn(e.dir, e.side, spin - (1. - f) * 5.84)
		var crest := _lift(_progress(travel, .016 * i, .34 + .016 * i))
		var radius := (1.13 - .28 * gather + .18 * sin(PI * f) * rise + .078 * crest) * (1. - .74 * fold)
		var y := .18 + .22 * gather + f * (.13 * gather + 1.06 * rise - .61 * fold)
		var p:Vector3 = e.pos + ray * radius + UP * (y + .076 * sin(TAU * f))
		if i > 0:
			var strength := a * (.38 + .45 * f)
			v.ribbon(last, p, .042 + .049 * f, JADE, .58 * strength, 6, flow)
			if i % 2 == 0:
				var tangent := (p - last).normalized()
				var size := (.159 + .117 * f) * (1. - .43 * fold)
				var hue := GOLD if i % 6 == 0 else JADE.lerp(MINT, .56 * crest)
				v.item("scale", p, tangent, size, hue, strength, .41 + .67 * sin(7. * f + spin) + .36 * crest)
				v.ribbon(p - tangent * size, p, .019, GOLD, .63 * strength, 0, flow)
		last = p

func _dragon_ascent(v, e, u:float) -> void:
	if e.studio:
		if e.phase == "cast" or e.phase == "release":
			_molting_scales(v, e, u)
		return
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var base:Vector3 = e.pos
	if e.phase == "cast":
		for j in 8:
			var t := float(j) / 8.
			var ray := _turn(d, s, TAU * t + 1.46 * u)
			var p := base + ray * (1.97 - .57 * u) + UP * (.18 + .76 * u * u)
			v.item("scale", p, (UP - ray * (1.3 - u)).normalized(), .83, JADE, u, t * TAU)
			v.ribbon(p, p - ray * .49 + UP * (.46 * u), .23, GOLD, u * .72, 6, u)
	elif e.phase == "release":
		var rise := smoothstep(0., .51, u)
		var fold := smoothstep(.62, 1., u)
		var a := _fade(u, .79)
		var spin := (1.46 - TAU) * (1. - rise) + .47 * fold
		var head := base
		var last := base
		# 一整条螺旋脊线。鳞距向尾端缩短，须角接在最后一片颈甲上。
		for i in 13:
			var f := i / 12.
			var ray := _turn(d, s, spin - (1. - f) * 6.28)
			# 从上一拍脚边的鳞环拔起，抬脊按尾至首依次传力。
			var pulse := _lift(_progress(u, .023 * i, .358 + .023 * i))
			var radius := (1.4 + (.77 + .37 * sin(PI * f)) * rise + .237 * pulse) * (1. - .76 * fold)
			var y := lerpf(.94, .53 + f * (4.1 - 2.2 * fold) + .23 * sin(f * TAU), rise) + .22 * pulse
			var p := base + ray * radius + UP * y
			var size := lerpf(.83, .74 + .86 * f, rise) * (1. - .47 * fold)
			if i > 0:
				v.ribbon(last, p, .43 + .87 * f, JADE, .95 * a, 6, u)
				v.item("scale", p.lerp(last, .25), (p - last).normalized(), size, GOLD if i % 3 == 0 else JADE, a, .63 + .49 * cos(8. * f) + .48 * pulse)
				if i % 2 == 0:
					v.item("dagger", p + UP * (.31 * size), (UP + ray * .38).normalized(), size * .65, BRASS, a)
			last = p
			head = p
		var facing := _turn(d, s, spin + .46 * (1. - rise))
		var crossway := facing.cross(UP)
		var snout := head + facing * 1.32 + UP * (.36 - .54 * fold)
		# 鳞脊升到顶点时张颚，随后下颚回合、獠牙错开。两侧须角仍挂上颌。
		var gape := _lift(_progress(u, .26, .79))
		var mandible := snout - UP * (.19 + .56 * gape) - facing * (.23 + .09 * gape)
		v.item("scale", mandible, facing - UP * (.36 * gape), 1.11, JADE, a, PI)
		v.ribbon(head - UP * .16, mandible, .42, BRASS, a, 6, u)
		v.ribbon(head, snout, 1.04, JADE, a, 6, u)
		v.item("scale", snout - facing * .24, facing, 1.38, GOLD, a)
		v.item("scale", head + UP * .23, (facing + UP * .15).normalized(), 1.68, JADE, a)
		for k:float in SIDES:
			var brow := head + crossway * (.47 * k) + UP * .31
			var antler := brow - facing * .55 + UP * (.39 + .55 * rise) + crossway * (.38 * k)
			v.line(brow, antler, .118, GOLD, a)
			v.line(antler, antler - facing * .54 + UP * .24, .086, IVORY, a)
			v.line(brow.lerp(antler, .58), antler + facing * .17 + UP * .24, .078, GOLD, a)
			v.glow(brow + facing * .39, .39, GOLD, a, 1.52)
			var root := snout + crossway * (.16 * k)
			var knot := root + crossway * (1.14 * k) + UP * (.34 * sin(12. * u + k) - .42 * fold)
			var whisker_tip := knot - facing * (1.62 * rise) + crossway * (.54 * k) - UP * (.4 + .32 * sin(12. * u + k - 1.13))
			v.ribbon(root, knot, .157, GOLD, a, 6, u)
			v.ribbon(knot, whisker_tip, .119, IVORY, a, 6, u)
			v.ribbon(brow, brow - facing * 1.43 + UP * .27 + crossway * k * .31, .44, GOLD, .64 * a, 4, u)
			v.item("dagger", root - UP * .22, (facing * .4 - UP).normalized(), .58, IVORY, a)

# 索超。抡斧、飞斧均锁定刃向，重斧在竖直平面内翻转。
func _battle_cry(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	if e.studio:
		_armor_clasp(v, e, u)
		return
	var middle:Vector3 = e.pos + UP * 1.35 + d * .45
	if e.phase == "cast":
		var clash := smoothstep(.37, 1., u)
		for k:float in SIDES:
			var hand:Vector3 = e.hand if k > 0. else e.left
			var tip := middle + s * (k * (1.37 - 1.29 * clash)) + UP * (.49 - .18 * clash)
			var z := (tip - hand).normalized()
			_weapon(v, "axe", tip - z * .52, z, d, 1.42, GOLD, smoothstep(.0, .35, u))
			v.ribbon(tip + s * k * (.59 + .32 * clash), tip, .28, RED, clash, 0, u)
		v.glow(middle + UP * .31, .58, IVORY, clash)
	elif e.phase == "release":
		var front := 1. - pow(1. - _progress(u, .0, .61), 2.2)
		var back := smoothstep(.17, .79, u)
		var a := _fade(u, .38)
		var radius:float = (.11 + .89 * front) * e.r
		var lift := _lift(u)
		# 斧背的震波比刃口短，刃跟高、刃尖低。碎石沿刃口飞开，尘土随后折返。
		for j in 7:
			var n := _turn(d, s, TAU * j / 7.)
			var tangent := n.cross(UP)
			var beat := .5 + .5 * sin(j * 4.1 + 7. * u)
			var p:Vector3 = v.ground(e.origin + n * radius, .29 + .88 * (1. - front))
			var heel := p - n * (radius * .178) - tangent * (radius * .294) + UP * (.36 + .42 * beat)
			var toe := p - n * (radius * .111) + tangent * (radius * .369) - UP * .13
			v.ribbon(heel, p, 1.02 + .32 * beat, RED, .72 * a, 4, u)
			v.ribbon(p, toe, .61, RED, .79 * a, 4, u)
			v.ribbon(heel - n * .14, p + tangent * .37, .23, GOLD, .86 * a, 0, u)
			var mote:Vector3 = v.ground(e.origin + n * (radius * (1. - .69 * back)), .19)
			v.ribbon(mote + n * (1.41 * back) + tangent * .77, mote - tangent * 1.52 + UP * (.25 + .43 * beat), 1.68, SAND, .85 * lift, 1, u)
			if j % 2 == 0:
				# 波峰把地表掀起，碎砾落地后沿切线滚走，不随回流的尘幕倒飞。
				var lag := .017 * j
				var hop := _progress(u, lag, .53 + lag)
				var skid := _progress(u, .53 + lag, .84 + lag)
				var grit:Vector3 = v.ground(e.origin + n * (e.r * (.11 + .69 * hop + .07 * skid)) - tangent * (.26 + .61 * hop), .092)
				grit += UP * ((.73 + .29 * sin(j)) * _lift(hop) + .12 * _lift(skid))
				v.item("chunk", grit, tangent + UP * (.68 - hop), .37 + .12 * cos(j), EARTH, smoothstep(.0, .08, hop) * _fade(skid), j + 6. * hop + 2.3 * skid)
		var strike := middle + UP * .31
		var kick := 1. - pow(1. - _progress(u, .0, .46), 2.1)
		var flash := _fade(u / .46, .33)
		var lock := smoothstep(.09, .55, u)
		# 两道弧刃从交击点向两边弹开。收甲限于腰胁，露出手中双斧和面部。
		for k:float in SIDES:
			var side := s * k
			var blade := strike + side * (1.13 * kick) + d * (.48 * kick) + UP * (.29 * _lift(kick))
			var spark := blade + side * (.43 * kick) - d * .11 + UP * (.43 - .69 * kick)
			v.ribbon(strike + side * (.43 * kick), blade, .45, BRASS, flash, 0, u)
			v.ribbon(blade, spark, .28, IVORY, flash, 0, u)
			v.glow(spark, .24, GOLD, flash, 1.34)
			var plate:Vector3 = e.pos + d * .21 + side * (.35 + .68 * (1. - lock)) + UP * (.89 + .17 * (1. - lock))
			var seat := _lift(_progress(u, .51, .69))
			plate += side * (.036 * seat) + UP * (.076 * _lift(lock))
			var z := (UP + side * (.24 + .43 * (1. - lock) - .19 * seat) - d * .12).normalized()
			var x := (d * .59 + side * .81).cross(z).normalized()
			v.prop("scale", plate, Basis(x * .84, z.cross(x) * .69, z * .71), GOLD, (.51 + .49 * lock) * _fade(u, .7))
			v.ribbon(plate - d * .24 + side * (.43 - .24 * lock), plate + z * .25, .29, RED, a, 6, u)
			v.glow(plate + z * .18, .26, GOLD, .62 * _lift(lock) + .48 * seat, .89)
		v.puff(strike, 1.09, GOLD, _fade(u * 4.), 0, u)

# 近看保留手里的两柄真斧。刃光先相撞，外圈七瓣音浪折回时，左右护胁才沿腰收紧。
func _armor_clasp(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var buckle:Vector3 = e.pos + d * .32 + UP * 1.11
	if e.phase == "cast":
		var clash := smoothstep(.37, 1., u)
		var strike:Vector3 = (e.hand + e.left) * .5 + d * .31 + UP * .23
		for k:float in SIDES:
			var hand:Vector3 = e.hand if k > 0. else e.left
			var tip:Vector3 = hand.lerp(strike, clash) + s * (k * .19 * _lift(clash))
			v.ribbon(hand, tip, .055, RED, .73 * u, 6, u)
			v.ribbon(tip - d * .15, tip + UP * .14, .07, GOLD, u, 0, u)
		v.glow(strike, .24, IVORY, clash, .95)
	elif e.phase == "release":
		var front := 1. - pow(1. - _progress(u, .0, .61), 2.2)
		var back := smoothstep(.17, .79, u)
		var a := _fade(u, .38)
		var radius := (.11 + .89 * front) * 1.18
		for j in 7:
			var n := _turn(d, s, TAU * j / 7.)
			var tangent := n.cross(UP)
			var p:Vector3 = e.origin + n * radius + UP * (.19 + .68 * (1. - front))
			var wing := p - n * (.13 * radius) + UP * .065
			v.ribbon(wing - tangent * (.33 * radius), p, .13, RED, .83 * a, 4, u)
			v.ribbon(p, wing + tangent * (.33 * radius), .105, GOLD, .79 * a, 4, u)
			var mote:Vector3 = e.origin + n * (radius * (1. - .68 * back)) + UP * .11
			v.puff(mote, .39, EARTH, .48 * _lift(u), 1, u)
			v.ribbon(p, mote + tangent * .085, .17, SAND, .58 * _lift(u), 1, u)
			var rise := mote.lerp(buckle, back) + tangent * (.14 * _lift(back))
			v.ribbon(mote, rise, .062, GOLD, .66 * _lift(back), 4, u)
		for k:float in SIDES:
			for i in 3:
				var lock := smoothstep(.04 * i, .35 + .04 * i, u)
				var plate := buckle + s * k * (.27 + .082 * i + .43 * (1. - lock))
				plate += UP * (.095 * i - .06 + .16 * (1. - lock)) - d * (.055 * i)
				var seat := _lift(_progress(u, .35 + .04 * i, .49 + .04 * i))
				plate += s * (.019 * k * seat)
				var z := (UP + s * ((.37 + .49 * (1. - lock) - .23 * seat) * k) - d * .21).normalized()
				var x := d.cross(z).normalized()
				v.prop("scale", plate, Basis(x * .37, z.cross(x) * .32, z * .34), GOLD, lock * _fade(u, .7))
				v.glow(plate + z * .12, .105, IVORY, .61 * _lift(lock) + .59 * seat, .74)
			var knot := buckle + s * k * .25
			v.ribbon(knot + s * k * .24 + UP * .22, knot, .056, RED, a, 6, u)
			v.ribbon(knot, buckle, .027, GOLD, a * back, 0, u)
		v.puff(buckle, .36, GOLD, _fade(u * 4.), 0, u)

func _pursuit_brand(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	if e.phase == "cast":
		var edge:Vector3 = e.hand + d * .57 + UP * (.74 - u * .39)
		for k:float in SIDES:
			var tooth := edge + s * (k * .42)
			v.line(tooth, edge - UP * .36, .091, GOLD, u)
			v.ribbon(tooth - d * (.39 * u) + UP * .26, tooth, .21, FLAME, u, 3, u)
		v.glow(edge, .58, RED, u)
	elif e.phase == "release":
		var p:Vector3 = e.target + UP * .085
		var snap := smoothstep(.0, .23, u)
		var a := _fade(u, .6)
		var tip:Vector3 = v.ground(p + d * .79, .087)
		for k:float in SIDES:
			var wing:Vector3 = v.ground(p - d * .56 + s * (1.06 * k), .086)
			var bite := _lift(_progress(u, .207, .39))
			var claw:Vector3 = v.ground(p + s * k * (1.47 - .72 * snap + .112 * bite), .371 + .13 * (1. - snap) + .045 * bite)
			var bevel := (d - s * ((.051 + .319 * snap) * k) - UP * (.17 * bite)).normalized()
			_weapon(v, "hook", claw, bevel, -s * k, 1.74, BRASS.lerp(GOLD, bite), a)
			v.ribbon(wing, tip, .36, SOOT, a, 4, u)
			var iron := tip.lerp(wing, smoothstep(.0, .174, u))
			v.ribbon(iron, tip, .23, FLAME.lerp(RED, smoothstep(.29, .76, u)), a, 0, u)
			v.ribbon(wing, wing + UP * (1.3 - .53 * u) - d * .32, .41, FLAME, .71 * a, 3, u)
			v.ribbon(wing + UP * .19, claw + UP * .47, .23, RED, .79 * a, 6, u)
			v.puff(claw, .89, SOOT, .48 * a, 1, u)
			for j in 3:
				var t := _progress(u, .18 + .059 * j, .72 + .109 * j)
				if t <= .0 or t >= 1.:continue
				var coal := tip.lerp(wing, .35 * j) + (s * k * .29 - d * .13) * t
				coal += UP * (.071 + (1.04 - .17 * j) * _lift(t))
				v.glow(coal, .19, GOLD.lerp(RED, t * t), _fade(t, .73))
		v.puff(tip + UP * .22, 1.12, GOLD, _fade(u * 3.), 3, u)

func _reverse_axe(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var s:Vector3 = e.side
	var h:Vector3 = e.hand
	var d:Vector3 = e.dir
	if e.studio:
		# 真斧由骨架带动。反旋的残刃从持斧手外侧压下，翻回时擦过斧背。
		var out := (d * .8 + s * .6).normalized()
		var away := s * .8 - d * .6
		var sweep := smoothstep(.12, .79, u)
		var pitch := -.88 - .26 * smoothstep(.0, .12, u) + 2.04 * sweep
		var haft := (_turn(out, UP, pitch) + away * .17).normalized()
		var bevel := _turn(out, UP, pitch + PI * .5)
		var strength := smoothstep(.0, .18, u) * _fade(u, .71)
		_weapon(v, "axe", h + haft * .316 + away * .071, haft, bevel, .69, GOLD, .45 * strength)
		var blade := h + haft * .553 + bevel * .159
		v.glow(blade, .121, GOLD, strength)
		for i in 6:
			var part := (i + 1.) / 6.
			var past := maxf(.0, u - .38 * part)
			var trail := -.88 - .26 * smoothstep(.0, .12, past) + 2.04 * smoothstep(.12, .79, past)
			var arc := h + _turn(out, UP, trail) * (.581 - .109 * part) + away * (.069 + .13 * part)
			v.ribbon(blade, arc, .124 - .085 * part, GOLD, .89 * strength, 0, u)
			blade = arc
		if e.trigger == "crit":
			var strike:Vector3 = e.target + UP * .89
			v.ribbon(strike + out * .23 - UP * .147, strike - out * .191 + UP * .161, .092, IVORY, _fade(u * 1.87), 0, u)
		return
	var rot := 1.09 + .35 * smoothstep(0., .12, u) - 2.73 * smoothstep(.12, .79, u)
	var z := (_turn(d, s, rot) + UP * (1.21 * u - .43)).normalized()
	var edge := _turn(d, s, rot - PI * .5)
	var a := smoothstep(.0, .18, u) * _fade(u, .71)
	_weapon(v, "axe", h + z * .54, z, edge, 1.62, GOLD, a)
	var last := h + z * 1.08 + edge * .39
	v.glow(last, .36, GOLD, a)
	for i in 4:
		var f := float(i + 1) / 4.
		# 刃痕按往前四个时间采样点还原。压腕时痕短，反挑加速才拉开。
		var earlier := maxf(.0, u - f * .39)
		var past_rot := 1.09 + .35 * smoothstep(0., .12, earlier) - 2.73 * smoothstep(.12, .79, earlier)
		var haft := (_turn(d, s, past_rot) + UP * (1.21 * earlier - .43)).normalized()
		var p := h + haft * 1.08 + _turn(d, s, past_rot - PI * .5) * .39
		v.ribbon(last, p, .41 * (1.14 - f * .78), IVORY.lerp(BRASS, f), a * .79, 0, u)
		last = p
	if e.trigger == "crit":
		var hit:Vector3 = e.target + UP * e.aim_height
		v.ribbon(hit + s * .69 - UP * .31, hit - s * .67 + UP * .38, .35, IVORY, _fade(u * 1.87), 0, u)
		Impact.chip(v, hit, d * .46 - s * .73, u, "scale", .32, BRASS, .61)

func _headsman(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var vertical := (UP + s * .63).normalized()
	if e.phase == "cast":
		var t := smoothstep(.52, 1., u)
		var angle := 1.2 + 1.48 * smoothstep(.0, .52, u) - 2.18 * t
		var axis := _turn(d, vertical, angle)
		var edge := _turn(d, vertical, angle - PI * .5)
		var blade:Vector3 = e.hand + axis * 1.14 + edge * .23
		_weapon(v, "axe", e.hand + axis * .59, axis, edge, 1.94, GOLD, smoothstep(.0, .23, u))
		v.ribbon(blade - edge * (.69 + t * 1.38), blade, .52, RED, u, 6, u)
		v.line(blade - axis * .37, blade + axis * .36, .1, IVORY, u, 1.41)
	elif e.phase == "release":
		# 弹身交给 flight，手中只剩松脱的红缨和惯性扬尘。
		for j in 4:
			var p:Vector3 = e.hand + d * u * (1.22 + j * .34) + s * (.32 * sin(j + 5. * u))
			v.ribbon(p - UP * (.19 * j) - d * .56, p, .21 - j * .03, RED, _fade(u, .11), 6, u)
		v.puff(e.hand - d * .18, 1.05, SAND, .43 * _fade(u, .08), 4, u)
	elif e.phase == "flight":
		var p:Vector3 = e.pos
		var age:float = e.age
		var angle := .5 - age * 26.4
		var axis := _turn(d, vertical, angle)
		var edge := _turn(d, vertical, angle - PI * .5)
		# 离手前三帧从握点过渡到飞行重心。斧口、刃痕与柄端缨结共用同一坐标系。
		var release := smoothstep(.0, .058, age)
		var length_m := lerpf(1.94, 2.53, release)
		var pivot := p + axis * lerpf(.59, -.19, release)
		_weapon(v, "axe", pivot, axis, edge, length_m, GOLD, 1.)
		var last := pivot + (axis * .34 + edge * .324) * length_m
		v.line(last - axis * .35, last + axis * .32, .066, IVORY, .87, 1.34)
		v.glow(last, .57, GOLD, .79)
		v.puff(p - d * .43, 1.99, RED, .46, 4, u)
		# 弹体只从当前可见中心反推短弧，近射时刃痕不得越过出手位置。
		var trail := minf(.088, age)
		var speed := float(e.fx.get("proj_speed", 560.)) / 16.
		var distance := speed * trail
		for j in 5:
			var f := (j + 1.) / 5.
			var before := smoothstep(.0, .058, age - trail * f)
			var shaft := _turn(d, vertical, angle + 26.4 * trail * f)
			var bevel := _turn(d, vertical, angle + 26.4 * trail * f - PI * .5)
			var q := p - d * distance * f + shaft * lerpf(.59, -.19, before)
			q += (shaft * .34 + bevel * .324) * lerpf(1.94, 2.53, before)
			v.ribbon(last, q, .69 - .38 * f, GOLD if j < 2 else RED, .9 - .47 * f, 0, u)
			last = q
		var tassel := pivot - axis * (.466 * length_m)
		var knot := tassel - d * minf(1.17, .43 + distance) + s * .31
		v.ribbon(tassel, knot, .37, RED, .91, 6, u)
		v.ribbon(knot, knot.lerp(p - d * 3.62 + UP * .27, smoothstep(.0, .088, age)), .19, RED, .73, 6, u)
	elif e.phase == "impact":
		var p:Vector3 = e.pos
		# 仅在真实命中时接刃。以刃口而非斧身中心为支点，先劈入，再震柄。
		var floor_hit:Vector3 = v.ground(p + d * .42 - s * .49, .065)
		var height:float = maxf(.0, p.y - e.target.y - .074)
		var hit := _lift(_progress(u, .0, .24) * .5)
		var recoil := _progress(u, .24, .84)
		var tooth := p.lerp(floor_hit, hit) + UP * (.115 * _lift(_progress(recoil, .0, .48)))
		var pitch := -.09 - .75 * hit + .22 * sin(10.7 * recoil) * (1. - recoil) * (1. - recoil)
		var axis := _turn(d, vertical, pitch)
		var edge := _turn(d, vertical, pitch - PI * .5)
		_weapon(v, "axe", tooth - axis * .86 - edge * .82, axis, edge, 2.53, GOLD, _fade(u, .38))
		var a := _fade(u * 1.69, .16)
		if a > .005:
			var start := p + vertical * 1.65 - d * .49
			v.ribbon(start, tooth, .81, RED, a, 0, u)
			v.line(start, tooth, .143, IVORY, a, 1.57)
			v.puff(p, 1.21, GOLD, _fade(u * 2.2), 0, u)
		if u > .17:
			var dust := _progress(u, .17, 1.)
			v.puff(floor_hit + d * (.36 * dust) + UP * .16, .62 + 1.49 * dust, EARTH, .7 * _lift(dust), 1, u)
		for j in 8:
			var t := _progress(u, .0, .72 + .04 * j)
			if t >= 1.:continue
			var n := _turn(d, s, 1.17 * cos(2.69 * j) - .12)
			var fly := _progress(t, .0, .69)
			var bounce := _progress(t, .69, 1.)
			var chip:Vector3 = v.ground(p + n * ((1.61 + j * .13) * _lift(t * .5)), .074)
			chip.y += height * (1. - fly) + (.41 + .27 * sin(2.29 * j)) * _lift(fly) + .11 * _lift(bounce)
			var tangent := _turn(n, UP, .51 - 1.37 * fly + .86 * bounce)
			v.item("scale", chip, tangent, .18 + .032 * j, BRASS if j % 3 else STEEL, _fade(t, .66), j + 11. * t)
			if j % 3 and a > .005:
				v.line(chip - tangent * .37, chip, .062, GOLD, a)

# 史进。金箍孔轴对齐棍身，横推、撑跳和分身各有独立的握点。
func _collar(v, center:Vector3, axis:Vector3, normal:Vector3, diameter:float, a:float) -> void:
	var x := axis.cross(normal).normalized()
	var b := Basis(x * diameter, axis * (diameter * 1.91), x.cross(axis) * diameter)
	v.prop("coin", center, b, GOLD, a)

func _boundless_staff(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	if e.phase == "cast":
		var axis := _turn(d, UP, 1.62 * (1. - smoothstep(.21, 1., u)))
		var grip:Vector3 = e.hand.lerp(e.left, .47) - d * (.47 * _lift(u))
		v.item("club", grip + axis * .31, axis, 2.44, BRASS, u)
		for k:float in SIDES:
			var end_pt := grip + axis * (.31 + k * 1.05)
			_collar(v, end_pt, axis, s, .23, u)
			v.ribbon(end_pt + UP * (.75 * k * u), end_pt, .29, GOLD, u, 0, u)
	elif e.phase == "release":
		var a := _fade(u, .26)
		var recoil := smoothstep(.11, .58, u)
		var root:Vector3 = e.origin + UP * 1.12 + d * .44
		var stop:Vector3 = v.ground(e.end, .95)
		var shudder := (.079 if e.studio else .21) * sin(u * 34.) * a * exp(-4.7 * u)
		var tip := root.lerp(stop, 1. - recoil * .83) + UP * shudder
		var axis := (tip - root).normalized()
		var thickness := 5.43 if e.studio else 7.62
		var shaft := Basis(-s * thickness, axis.cross(-s) * thickness, axis * root.distance_to(tip))
		v.prop("club", root.lerp(tip, .5), shaft, BRASS, a)
		if not e.studio:
			_staff_shock(v, e, u, root, tip, stop, a)
			return
		# 人物志里整支棍身已压缩到台面内，保留原来的短距箍位与握点。
		v.ribbon(root, tip, .41, GOLD, .49 * a, 0, u)
		for i in 3:
			var ratchet := smoothstep(.025 * i, .136 + .025 * i, u)
			var joint := root.lerp(tip, .14 + .23 * i)
			_collar(v, joint, axis, s, .42, a)
			_collar(v, joint + axis * (.21 + .176 * (1. - ratchet)), axis, s, .31, a)
			var flick := (s if i % 2 == 0 else -s) + UP * sin(i + 9. * u)
			v.ribbon(joint + axis * .27, joint - axis * 1.54 + flick * .43, .33, GOLD, .72 * a, 0, u)
		for j in 3:
			_collar(v, tip - axis * (.29 + j * .38), axis, s, .53 - .049 * j, a)
		v.puff(stop, 2.36, IVORY, .88 * _fade(u * 2.9), 4, u)
		for j in 5:
			var f := .19 + .19 * j
			var hop := _progress(u, .016 * j, .69 + .073 * j)
			for k:float in SIDES:
				var p:Vector3 = v.ground(root.lerp(stop, f) + s * k * e.width * (.094 + .39 * _lift(hop * .5)), .13)
				v.ribbon(p - d * 1.86, p + d * .72 + UP * .33, 1.15, SAND, .66 * _fade(hop, .37), 1, u)
				v.item("chunk", p + UP * (_lift(hop) * (.55 + .14 * cos(j * 2.))), d, .39 + .09 * k, EARTH, _fade(hop), 8. * hop)

func _staff_shock(v, e, u:float, root:Vector3, tip:Vector3, stop:Vector3, a:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var axis := (tip - root).normalized()
	var up := s.cross(axis)
	var drift := 1. - .73 * smoothstep(.29, .58, u)
	# 延长的木棍只在铜箍处闪光。每对箍先滑行一小段后相撞，抖出一缕绕棍的气流。
	for i in 3:
		var lock := smoothstep(.027 * i, .103 + .027 * i, u)
		var joint := root.lerp(tip, .149 + .217 * i)
		var click := _lift(_progress(u, .103 + .027 * i, .199 + .027 * i))
		var slide := (1. - lock) * .73 + .081 * click
		var theta := 2.39 * i + u * 8.3
		var outward := s * cos(theta) + up * sin(theta)
		var tangent := up * cos(theta) - s * sin(theta)
		_collar(v, joint + axis * .16, axis, s, .49, a)
		_collar(v, joint - axis * (.05 + slide), axis, s, .39, a)
		var rim := joint + outward * .223
		var eddy := joint + (-axis * .61 + outward * .46 + tangent * .51) * drift
		var wake := joint + (-axis * 1.42 - outward * .29 + tangent * (.68 + u * .31)) * drift
		var flick := lock * _fade(u, .27)
		v.ribbon(rim, eddy, .33, GOLD, .83 * flick, 4, u)
		v.ribbon(eddy, wake, .49, SAND, .64 * flick, 4, u)
		v.glow(rim, .25 + .116 * click, GOLD.lerp(IVORY, click), flick, 1.13)
	# 端头用短而粗的包头，棍杆回弹时仍能从轮廓看清受力的一端。
	var cap := Basis(-s * 11.3, up * 11.3, axis * .96)
	v.prop("club", tip - axis * .48, cap, GOLD, a)
	_collar(v, tip - axis * .097, axis, s, .62, a)
	_collar(v, tip - axis * .79, axis, s, .53, a)
	v.puff(stop, 2.36, IVORY, .88 * _fade(u * 2.9), 4, u)
	# 全程同拍受力，近远两侧用不同的抛物线和横向速度，始终限制在棍气带内。
	for j in 5:
		var hop := _progress(u, .014 * j, .55 + .052 * j)
		var bounce := _progress(u, .55 + .052 * j, .708 + .052 * j)
		var drift_out := .86 * hop + .14 * bounce
		for k:float in SIDES:
			var grain := .5 + .5 * sin(j * 4.19 + k * 1.67)
			var f := .126 + j * .189 + .054 * grain
			var lateral:float = e.width * (.067 + (.339 + .088 * grain) * _lift(drift_out * .5))
			var side := s * k
			var p:Vector3 = v.ground(root.lerp(stop, f) + side * lateral, .115)
			var chip := p + UP * ((_lift(hop) + .137 * _lift(bounce)) * (.37 + .62 * grain))
			var dust := p - d * (.61 + .87 * grain) - side * (.26 + .54 * hop)
			var flare := p + d * .47 + side * .16 + UP * (.14 + .37 * grain)
			v.ribbon(dust, flare, 1.13 + .54 * grain, SAND, .74 * _fade(hop, .37), 1, u)
			v.item("chunk", chip, side + d * (.23 + grain), .29 + .27 * grain, EARTH, smoothstep(.0, .118, hop) * _fade(bounce), (8. + grain * 5.) * k * drift_out)
			if j % 2 == 1:
				v.puff(p - side * .32, 1.42, EARTH, .57 * _fade(hop, .24), 1, u)

func _pole_vault(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var heel:Vector3 = v.ground(e.origin + d * .66 + s * .21, .027)
	if e.phase == "cast":
		var plant := smoothstep(.06, .47, u)
		var compress := _progress(u, .47, 1.)
		var foot:Vector3 = (e.hand - UP * .41).lerp(heel, plant) - UP * (.063 * _lift(compress))
		var axis := _turn(UP, d, -.87 + .38 * plant - .13 * _lift(compress) + .54 * compress * compress)
		v.item("club", foot + axis * 1.22, axis, 2.44, EARTH, smoothstep(0., .22, u))
		_collar(v, foot + axis * .18, axis, s, .23, plant)
		if compress > .0:
			v.puff(heel - d * (.21 * compress), .41 + .56 * compress, SAND, .57 * _lift(compress), 1, u)
			for k:float in SIDES:
				var ray := s * k - d * .56
				var chip:Vector3 = v.ground(heel + ray * (.34 * compress), .054)
				v.item("chunk", chip + UP * ((.26 + .11 * k) * _lift(compress)), ray, .19, EARTH, _fade(compress), k * compress * 5.2)
	elif e.phase == "release":
		var landing:Vector3 = e.target
		# 位移在释放帧已完成。不可见的起跳点会被上游折到落点，不能补画棍影。
		if u < .69 and not landing.is_equal_approx(e.origin):
			var h := minf(4.18, heel.distance_to(landing) * .31 + .57)
			var last := heel
			for i in 7:
				var t := float(i + 1) / 7.
				var point := heel.lerp(landing, t) + UP * (_lift(t) * h)
				var trace := _fade(_progress(u, .0, .16 + .4 * t), .12)
				if trace > .01:
					v.ribbon(last, point, .32 + .28 * _lift(t), MINT, .68 * trace, 4, u)
				if i % 2 == 1:
					var leaf := point + (d * .47 + s * sin(i)) * u - UP * (1.72 * u * u)
					v.item("leaf", leaf, d + s * sin(i), .56, LEAF, _fade(u * 1.47), i + u * 6.)
				last = point
			if u < .42:
				var spring := _progress(u, .0, .42)
				var axis := _turn(UP, d, .05 + .86 * _lift(.5 * spring))
				v.item("club", heel + axis * 1.22, axis, 2.44, BRASS, _fade(spring))
				_collar(v, heel + axis * .18, axis, s, .23, _fade(spring))
			v.puff(heel + UP * .2 - d * (.63 * u), 1.17, EARTH, .61 * _fade(u * 1.8), 1, u)
		# 落脚即掀起鞋尖前的叶片，两侧叶浪略迟，叶脉随下落摊平。
		for j in 7:
			var k := -1. if j % 2 else 1.
			var hop := _progress(u, .013 * j, .71 + .047 * j)
			if hop <= .0 or hop >= 1.:continue
			var ray := _turn(d, s, (.06 + .27 * j) * k)
			var dist:float = e.r * (.62 + .12 * sin(2.4 * j) - .038 * j) * _lift(hop * .5)
			var start := landing + s * k * .16
			var at:Vector3 = v.ground(start + ray * dist, .076)
			var pitch := (1.39 - .14 * j) * _lift(hop)
			v.ribbon(start + UP * .14, at, .48 + .47 * hop, SAND, .56 * _fade(hop, .16), 1, u)
			v.item("leaf", at + UP * pitch, ray + UP * (pitch * sin(j + hop * 7.)), .71, LEAF, _fade(hop, .67), j + k * hop * 7.)
		v.puff(landing + UP * .19, 1.84, IVORY, .69 * _fade(u * 2.61), 4, u)

func _golden_bands(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var s:Vector3 = e.side
	var axis:Vector3 = (e.dir * .91 + UP * .25 - s * .15).normalized()
	var grip:Vector3 = e.hand
	var t := smoothstep(.0, .54, u)
	var a := _fade(u, .59)
	v.item("club", grip, axis, 2.48, BRASS, a)
	for k:float in SIDES:
		var lock := _lift(_progress(u, .51, .74))
		var p := grip + axis * k * (.27 + .78 * t - .065 * lock)
		_collar(v, p, axis, s, .39 + .14 * (1. - t), a)
		var spiral := _turn(s, axis.cross(s), k * u * 11.)
		var strand := p.lerp(grip, smoothstep(.39, 1., u)) + spiral * (.16 * _lift(u))
		v.glow(p, .319 + .09 * lock, GOLD.lerp(IVORY, lock), _lift(_progress(u, .13, .87)))
		v.ribbon(grip + spiral * .21, p, .21, GOLD, .77 * a, 0, u)
		if e.trigger == "lifesteal":
			var return_t := smoothstep(.0, .79, u)
			var source:Vector3 = e.target + UP * e.aim_height
			var bead := source.lerp(strand, return_t) + spiral * (.37 * _lift(return_t))
			var tail := source.lerp(strand, return_t * return_t) + spiral * (.29 * _lift(return_t * return_t))
			v.ribbon(tail, bead, .098, RED, a, 6, u)
			v.glow(bead, .161, RED, a)
		elif e.trigger == "crit":
			var ray:Vector3 = (s * k + UP * .53).normalized()
			var center:Vector3 = e.target + UP * e.aim_height
			if k > .0:Impact.cut(v, center, e.dir * .83 + UP * .19, u, IVORY, BRASS)
			v.line(center + ray * (.73 * t), center + ray * (.55 + .36 * t) - UP * (.23 * t * t), .06, GOLD, _fade(t), 1.18)
		else:
			v.ribbon(p, strand, .092, BRASS, a, 6, u)

func _monkey_kings(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var close_up:bool = e.studio
	var staff := .34 if close_up else 1.
	var center:Vector3 = e.origin + UP * (.98 if close_up else 1.37) + d * (.33 if close_up else .0)
	if e.phase == "cast":
		for j in 4:
			var axis := _turn(s, UP, u * 5.37 - .48 * j * (1. - u))
			var grip:Vector3 = e.hand.lerp(center, u)
			v.item("club", grip, axis, 2.62 * staff, GOLD, u * (1. - j * .2))
			for k:float in SIDES:
				var end_pt := grip + axis * (1.14 * k * staff)
				v.glow(end_pt, .31 * staff, GOLD, u)
				v.ribbon(end_pt - d * ((.42 + j * .25) * staff), end_pt, .18 * staff, RED, u * .67, 6, u)
	elif e.phase == "release":
		# 分身已落位。每个可见的猴身各接一根棍，不用规则四角覆盖吸附后的真实位置。
		var n := mini(4, e.points.size())
		for j in n:
			var foot:Vector3 = e.points[j]
			var ray:Vector3 = foot - e.origin
			ray.y = 0.
			ray = d if ray.is_zero_approx() else ray.normalized()
			var sideway := ray.cross(UP)
			var t := _progress(u, .017 * j, .43 + .017 * j)
			var a := _fade(u, .6 + .035 * j)
			# 着棍的节拍以可见脚点为准，棍尾先顿，红绸滞后一拍再垂落。
			var land := _progress(u, .43 + .017 * j, .63 + .017 * j)
			var settle := smoothstep(.44 + .017 * j, .76 + .017 * j, u)
			var impulse := _lift(land)
			var tilt := -1.17 + 4.63 * t + .18 * sin(22. * u) * (1. - t) - .192 * impulse
			var axis := _turn(UP, sideway, tilt)
			var crown := foot + ray * .51 + UP * (Impact.height(e,j) + .13)
			if close_up:
				# 四根短棍各自停在猴身外侧，棍梢向外张，红绸往身后甩。
				crown = foot + ray * .236 + UP * .613
				axis = _turn(UP, sideway, tilt + .24 * t)
			var p := center.lerp(crown, t) + UP * (staff * (1.42 * _lift(t) + .135 * impulse))
			var b := Basis(ray * 4.89, axis.cross(ray) * 4.89, axis * 2.83).scaled(Vector3.ONE * staff)
			v.prop("club", p, b, GOLD, a)
			for k:float in SIDES:
				var end_pt := p + axis * (k * 1.22 * staff)
				_collar(v, end_pt, axis, sideway.cross(UP), .39 * staff, a)
				var drag := -ray * (.81 + _lift(t) - .48 * settle) + sideway * sin(k * 1.6 + 7. * u) * .46
				var silk := end_pt + (drag + UP * (.19 * impulse - .48 * settle)) * staff
				v.ribbon(end_pt, silk, .29 * staff, RED, .93 * a, 6, u)
				v.glow(end_pt, .33 * staff, GOLD, a)
			var wing := sideway * (1.19 * _lift(u * .5) + .38 * settle)
			for k:float in SIDES:
				var cloud := .21 if close_up else 1.
				var puff := foot + (wing * k + UP * (.23 + .49 * _lift(u) + .284 * impulse)) * cloud
				v.puff(puff, (1.94 - u * .51) * cloud, SAND, (.4 if close_up else .76) * a, 1, u)
				v.ribbon(foot + UP * (.22 * cloud), puff + (UP * .34 - ray * .43) * cloud, .59 * cloud, GOLD, .67 * a, 4, u)
			var arc := p.lerp(crown, .5) + sideway * (.53 * staff)
			v.ribbon(p, arc, .33 * staff, GOLD, .64 * _fade(t), 4, u)
			v.ribbon(arc, crown, .49 * staff, GOLD, .66 * _fade(t), 4, u)

# 穆弘。每块岩体分别就地取高，分裂后的碎块保留母岩的水平动量。
func _rockfall(v, e, u:float) -> void:
	var p:Vector3 = e.target
	var remain := _fade(u, .62)
	var burst := _fade(u, .32)
	var slide := _lift(u * .5)
	for j in 6:
		if e.phase == "cast" and u <= j * .044:continue
		var n:Vector3 = v.axis(2.4 * j + e.seed * 5.)
		var size := 2.71 if j == 0 else 1.24 + .55 * sin(j * 2.59)
		var spread := .0 if j == 0 else .47 + .17 * cos(j * 2.83)
		var land:Vector3 = p + UP * .09 if j == 0 else v.ground(p + n * (spread * e.r), .09)
		if e.phase == "cast":
			var lean := (UP + n * .36).normalized()
			var t := _progress(u, j * .044, 1.)
			var at := land + lean * ((1. - t * t) * (6.49 + .67 * j)) + UP * (size * .37)
			v.item("stone", at, lean, size, EARTH, smoothstep(0., .43, t), j + 2.8 * t)
			v.ribbon(at + lean * (size + 1.59 * t), at, .65 * size, SAND, .49 * t, 1, u)
			v.puff(land, size * 1.63, SOOT, .36 * t, 4, u)
		elif e.phase == "release":
			var crosswise := n.cross(UP)
			if j == 0:
				# 两瓣沿固定断面侧翻。页岩的长轴是 Z，厚度是 Y，接地后保留实体厚度。
				for k:float in SIDES:
					var outward:Vector3 = e.dir * k
					var t := _progress(u, .0, .39 + .045 * k)
					var bounce := _lift(_progress(u, .39 + .045 * k, .59 + .045 * k))
					var angle := 1.54 * (.58 * t + .42 * t * t) - .13 * bounce
					var axis := _turn(UP, outward, angle)
					var x := UP.cross(outward)
					var slab := Basis(x * 1.63, axis.cross(x) * 1.91, axis * 2.38)
					var off := .43 + (1.32 + .19 * k) * _lift(.5 * t) + .17 * bounce
					var half_rock:Vector3 = v.ground(p + outward * off, 1.09 * axis.y + .22 * sin(angle))
					v.prop("chunk", half_rock, slab, EARTH, remain)
					v.puff(half_rock + axis * .67, 1.17 + .92 * t, SOOT, (.41 + .28 * bounce) * remain, 1, u)
			else:
				var hop := _lift(_progress(u, .0, .42 - .097 * size))
				var roll := _lift(.5 * _progress(u, .0, .71 - .13 * size))
				var travel := -n * (.86 - .22 * size) + crosswise * (.41 * cos(j * 2.1))
				var body:Vector3 = v.ground(land + travel * roll, size * .37 + .09 * (1. - roll) + (.75 - .28 * size) * hop)
				v.item("stone", body, _turn(UP, n, .346 + 1.22 * roll), size, EARTH, remain, j + 2.8 + .74 * roll)
			v.puff(land + UP * (.29 + .45 * slide), size * (1.12 + .61 * slide), SAND, .72 * burst, 1, u)
			# 两条地表痕迹直接用各自砾石正下方的采样点，避免另算尘带高度。
			var distance:float = e.r * (.82 - spread) * slide
			for k:float in SIDES:
				var weight := size * (.26 + k * .074)
				var dust:Vector3 = v.ground(land + n * distance + crosswise * k * slide * (1.29 + .14 * j), .094)
				if k > .0:
					v.ribbon(land + UP * .21, dust, size * 1.15, EARTH, .68 * remain, 1, u)
				else:
					v.ribbon(land + UP * .11, dust, .39, SOOT, .67 * remain, 4, u)
				var t := _progress(u, .0, .86 + .09 * k)
				if t >= 1.:continue
				var hop := _lift(_progress(t, .0, .64)) + .17 * _lift(_progress(t, .64, .91))
				var chip := dust + UP * (weight * .15 - .094 + (.63 + size * .74 + k * .28) * hop)
				v.item("chunk", chip, n, weight, SAND, _fade(t, .79), k * (t - 1.) * (6.78 + j * .49))

func _heave(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	if e.phase == "cast":
		var reach := smoothstep(.0, .65, u)
		var curl := smoothstep(.56, 1., u)
		for k:float in SIDES:
			var hand:Vector3 = e.hand if k > 0. else e.left
			var knuckle := hand + d * (.21 + .67 * reach - .29 * curl)
			for i in 3:
				var finger := knuckle + UP * (.14 * i) + s * ((.33 - .18 * curl) * k)
				var claw := finger + d * (.42 - .52 * curl) - s * k * (.11 + .29 * curl) - UP * (.11 * curl)
				v.line(finger, claw, .066, GOLD, u)
				v.ribbon(hand, finger, .114, SAND, u, 4, u)
	elif e.phase == "release":
		# 只有出手的风压走完整条判定线。手劲与脚下刹痕取实际前后两个脚点。
		var grip:Vector3 = e.origin + d * .82 + UP * .87
		var reach:float = minf(e.len, float(e.fx.get("pull_dist", 200.)) / 16.)
		var outer:Vector3 = e.end
		var stop:Vector3 = outer - d * reach
		if e.longest_pull >= 0:
			outer = e.origins[e.longest_pull]
			stop = e.points[e.longest_pull]
			grip = e.grips[e.longest_pull] + UP * (.71 * e.heights[e.longest_pull])
		var half_lane := .27 * float(e.width)
		var a := _fade(u * 1.24, .38)
		var clutch := smoothstep(.0, .19 if e.longest_pull >= 0 else .69, u)
		var clamp_down := _lift(_progress(u, .39, .77))
		for i in mini(3, e.origins.size()):
			var from:Vector3 = e.origins[i]
			var mat:Vector3 = e.points[i]
			var step := smoothstep(.0, .38, u)
			var shade := _fade(u * 1.71, .33)
			if shade < .01:break
			for k:float in SIDES:
				var toe := s * k * .16
				var foot:Vector3 = v.ground(mat + toe, .095)
				var mark:Vector3 = v.ground(from.lerp(mat, step) + toe, .072)
				var slap:Vector3 = e.grips[i] + toe + UP * (.095 + e.heights[i] * (.81 - .47 * step)) + s * k * .27
				v.ribbon(slap + d * .29 + UP * .31, slap, .19, IVORY, shade * .87, 4, u)
				if from.distance_squared_to(mat) > .04:
					v.ribbon(mark, foot, .25, EARTH, shade, 1, u)
					v.puff(mark, .57, SAND, .57 * shade, 1, u)
				var chip := foot + (d * .81 + toe * 2.) * step + UP * (.53 * _lift(step))
				v.item("chunk", chip, s, .19, EARTH, shade, 8.6 * k * step)
		for k:float in SIDES:
			if a > .005:
				var near := grip + s * k * (.48 - .32 * clutch)
				var end_pt:Vector3 = v.ground(outer.lerp(stop, clutch) + s * k * (.38 * e.width) * (1. - .71 * clutch), .51)
				var curve := end_pt.lerp(near, .42) + UP * (.72 + .68 * _lift(clutch)) + s * k * .72
				var palm := near + d * (1.51 - clutch) + s * k * (.66 - .39 * clutch) + UP * (.43 * k)
				var crook := palm.lerp(curve, .52) + s * (.47 * k) + UP * (.51 * k)
				v.ribbon(end_pt, curve, 1.09, SAND, .67 * a, 1, u)
				v.ribbon(curve, crook, .52, IVORY, .68 * a, 4, u)
				v.ribbon(crook, palm, .78, SAND, .86 * a, 4, u)
				v.ribbon(palm, near, .67, BRASS, .84 * a, 4, u)
				v.puff(palm - d * .34, 1.43, EARTH, (.29 + .47 * clamp_down) * a, 1, u)
			# 近石先刹住，远石的位移受实际拉距限制。最后一程贴地拖行，留短土痕。
			for j in 4:
				var scatter := sin(j * 4.9 + k * 2.83 + e.seed * 2.31)
				var offset:float = minf(e.len, outer.distance_to(e.origin)) * (.31 + .21 * j + .077 * scatter)
				var t := _progress(u, .018 * (3 - j), .58 + .083 * j + k * .024)
				var advance := smoothstep(.0, 1., t)
				var dist := offset - advance * clampf(offset - (1.09 + .57 * j), .0, reach)
				var width := (half_lane + .41 * scatter) * (1. - .61 * advance)
				var size := .34 + .18 * sin(j * 2.71 + 1.27 * scatter)
				var land:Vector3 = v.ground(e.origin + d * dist + s * k * width, size * .15)
				var hop := _lift(_progress(t, .0, .67)) + .12 * _lift(_progress(t, .67, .85))
				var stone := land + UP * (hop * (.46 + .11 * j + .31 * scatter))
				var fade := _fade(u, .52 + j * .083)
				v.item("chunk", stone, -d, size, EARTH, fade, (advance - 1.) * k * (6.7 + j * .39))
				var streak := land + d * (.34 + 1.62 * _lift(t * .63)) + s * k * .14 + UP * (.09 + .42 * hop)
				v.ribbon(streak, stone, .31 + .27 * t, SAND, .73 * fade, 1, u)
		v.puff(grip - UP * .57 + d * (.71 - .32 * clutch), 1.21 + 1.27 * clutch, EARTH, .74 * clamp_down, 1, u)

func _tree(v, root:Vector3, tip:Vector3, side:Vector3, a:float, breakage:float) -> void:
	var z := (tip - root).normalized()
	var y := z.cross(side).normalized()
	var x := y.cross(z)
	var length := tip.distance_to(root)
	var flex := _lift(breakage)
	var hinge := root.lerp(tip, .56) - x * (.43 * breakage + .169 * flex) + y * (.196 * flex)
	var low := (hinge - root).normalized()
	var high := (tip - hinge).normalized()
	v.prop("bamboo", root.lerp(hinge, .5), Basis(y.cross(low) * 3.52, y * 4.19, low * length * .56), EARTH, a)
	v.prop("bamboo", hinge.lerp(tip, .5), Basis(y.cross(high) * 2.31, y * 2.82, high * length * .44), LEAF, a)
	v.item("stone", root, z, 1.05, SOOT, a, .53)
	for i in 5:
		var n := _turn(x, y, i * 1.256)
		var twig := (n - z * .64).normalized()
		var tilt := twig.cross(n).normalized()
		var knot := Basis(tilt * .35, twig.cross(tilt) * .58, twig * 1.24)
		v.prop("chunk", root + twig * .51, knot, EARTH, a)
		var fork := (n * (1. - .47 * breakage) + z * (.79 - .62 * breakage)).normalized()
		# 枝条根端钉在弯折后的实际竹节，梢端延迟脱开，不能整枝悬空。
		var joint := .29 + .153 * i
		var socket := root.lerp(hinge, joint / .56) if joint < .56 else hinge.lerp(tip, (joint - .56) / .44)
		var snap := smoothstep(.36 + .09 * i, .64 + .09 * i, breakage)
		var branch := (fork + x * (.32 * flex) - UP * (.39 * snap)).normalized()
		var reach := 2.29 - .36 * i * snap
		v.item("bamboo", socket + branch * (.5 * reach), branch, reach, LEAF, a, i * 2.46)
		v.item("leaf", socket + branch * (.87 * reach), n, .74, LEAF, a, i + snap * 4.93)

func _uproot(v, e, u:float) -> void:
	var s:Vector3 = e.side
	var d:Vector3 = e.dir
	if e.phase == "cast":
		var pull := smoothstep(.14, .89, u)
		var bed:Vector3 = v.ground(e.origin + s * .89, .014)
		var root:Vector3 = bed.lerp(e.hand, pull) + UP * (.32 * _lift(pull))
		var axis := _turn(UP, d, 1.56 * pull * pull)
		_tree(v, root, root + axis * (4.42 + 2.43 * pull), s, smoothstep(0., .35, u), .0)
		v.puff(bed + UP * (.14 + .36 * pull), 1.89, EARTH, .74 * _lift(pull), 1, u)
		for k:float in SIDES:
			var tear := _progress(u, .192, .941)
			var clod := bed + (d * .36 + s * (.39 * k)) * tear + UP * (.063 + .63 * _lift(tear))
			v.item("chunk", clod, s + UP * k, .276, EARTH, _lift(tear), 5.73 * k * tear)
	elif e.phase == "release":
		var t := smoothstep(.0, .33, u)
		var a := _fade(u, .28)
		var root:Vector3 = e.origin + UP * 1.11 - s * .31
		var tip:Vector3 = v.ground(e.end + s * e.width * (.29 - .61 * t), .57 + .65 * (1. - t))
		_tree(v, root, tip, s, a, t)
		for j in 7:
			var f := .19 + .119 * j
			var snap := .024 + .022 * j
			var hop := _progress(u, snap, .511 + .038 * j)
			if hop <= .0:continue
			var flutter := _progress(u, snap, .879 + .016 * j)
			var scatter := sin(3.77 * j)
			var p:Vector3 = v.ground(root.lerp(tip, f) - s * (_lift(hop * .5) * 1.27), .17)
			var twig := p + UP * (_lift(hop) * (.61 + .63 * f)) + d * (.36 * hop * f)
			var leaf := p + UP * (_lift(flutter) * (1.37 + .56 * f))
			leaf += d * (.56 * flutter + .236 * sin(11. * flutter + j)) - s * (.27 * flutter * scatter)
			v.ribbon(p + s * (e.width * .47), p - s * .39, .97, SAND, .59 * a, 1, u)
			v.item("leaf", leaf, s + UP * sin(j + u * 12.), .71 + .18 * f, LEAF, _fade(flutter, .68), 8. * flutter + j)
			v.item("bamboo", twig, d + UP * (.47 - hop), .68 + .37 * f, EARTH, _fade(hop, .74), j * 2.78 + hop * (7.9 + scatter))

func _giant_arms(v, e, u:float) -> void:
	# 石肩从人后展开，石拳悬在腕外。双臂沿各自一侧翻起，退去时分节收回。
	var right:Vector3 = -e.side * .883 - e.dir * .469
	var front:Vector3 = e.dir * .883 - e.side * .469
	var a := _fade(u, .64)
	for k:float in SIDES:
		var hand:Vector3 = e.hand if k < 0. else e.left
		var side := right * k
		var foot:Vector3 = e.pos + side * .656 - front * .19 + UP * .058
		var shoulder:Vector3 = e.pos + side * .488 - front * .302 + UP * 1.485
		var elbow:Vector3 = e.pos + side * .789 - front * .317 + UP * 1.187
		var height := clampf(hand.y - foot.y - .206, .765, 1.014)
		var fist:Vector3 = e.pos + side * .833 + front * .035 + UP * height
		var last := foot
		for j in 4:
			var t := smoothstep(.048 * j, .31 + .048 * j, u)
			var f := j / 3.
			var joint := shoulder.lerp(elbow, f * 2.) if f < .5 else elbow.lerp(fist, f * 2. - 1.)
			var seat := _lift(_progress(u, .31 + .048 * j, .438 + .048 * j))
			var boulder := foot.lerp(joint, t) + side * (.147 * _lift(t)) - UP * (.032 * seat)
			var retract := smoothstep(.62 + .035 * f, .96, u)
			boulder = boulder.lerp(hand + side * .103 - front * .113, retract)
			var size := (.408 - .143 * sin(PI * f)) * (.43 + .57 * t) * (1. - .85 * retract)
			var axis := (UP + side * (.51 - f) + front * (.39 + .49 * f)).normalized()
			v.item("stone", boulder, axis, size, EARTH, a, j + 2.97 * t)
			var vein := boulder + front * (.34 * size)
			v.ribbon(last, vein, .067, FLAME, t * a, 4, u)
			v.glow(vein, .11, GOLD, (.46 * t + .54 * seat) * a)
			if j == 3:
				for n in 3:
					var knuckle := vein + right * ((n - 1) * size * .236) + UP * (size * .119)
					v.item("chunk", knuckle, front, size * .282, BRASS, t * a, .39 * n)
			last = vein
		v.puff(foot + UP * .113, .441, SAND, .57 * _lift(u), 1, u)
		v.glow(last, .177, GOLD, _lift(u))

func _stone_giant(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	if e.studio:
		_giant_arms(v, e, u)
		return
	var s:Vector3 = e.side
	var d:Vector3 = e.dir
	var a := _fade(u, .64)
	if e.trigger == "stance":
		# 常驻攻击只带动拳峰，习得才演出从地面升起的完整岩臂。
		for k:float in SIDES:
			var grip:Vector3 = e.hand if k < .0 else e.left
			var punch := grip + d * .21 + s * .14 * k
			v.item("stone", punch, d + UP * .39, .56, EARTH, a, .71 * k)
			for j in 3:
				var finger := punch + d * .21 + s * (.124 * (j - 1.)) + UP * .063
				v.item("chunk", finger, d, .19, BRASS, a, .43 * j)
			v.line(grip, punch + d * .31, .061, GOLD, _lift(u))
		return
	for k:float in SIDES:
		var hand:Vector3 = e.hand if k < 0. else e.left
		var foot:Vector3 = v.ground(e.pos + s * (.69 * k), .078)
		var shoulder:Vector3 = e.pos + UP * 1.71 + s * (.89 * k)
		var fist := hand + s * (.61 * k) + d * .48
		var elbow := shoulder.lerp(fist, .49) + s * (.27 * k) - d * .41 - UP * .21
		var last := foot
		for j in 4:
			var t := smoothstep(.048 * j, .31 + .048 * j, u)
			var f := j / 3.
			var socket := shoulder.lerp(elbow, f * 2.) if f < .5 else elbow.lerp(fist, f * 2. - 1.)
			var seat := _lift(_progress(u, .31 + .048 * j, .438 + .048 * j))
			var retract := smoothstep(.625 + .053 * f, .976, u)
			var boulder := foot.lerp(socket, t) + s * k * (.63 * _lift(t)) - UP * (.085 * seat)
			boulder = boulder.lerp(hand, retract)
			var size := (.96 - .39 * sin(PI * f)) * (.37 + .63 * t) * (1. - .79 * retract)
			v.item("stone", boulder, UP + d * .47, size, EARTH, a, j + 2.97 * t)
			if j == 3:
				for n in 3:
					var knuckle := boulder + d * (.28 * size) + s * ((n - 1.) * .224 * size) + UP * (.082 * size)
					v.item("chunk", knuckle, d, .29 * size, BRASS, t * a, n * .43)
			v.ribbon(last + d * .19, boulder + d * .19, .21, FLAME, t * a, 4, u)
			v.glow(boulder + s * k * .23, .26, GOLD, (.45 * t + .55 * seat) * a)
			last = boulder
		v.puff(foot + UP * .23, 1.29, SAND, .52 * _lift(u), 1, u)
		v.glow(last, .56, GOLD, _lift(u))

# 雷横两枚野斧共用各自的出手坐标和时钟反推刃痕，离手后路径固定在战场。
func _axe_path(hand:Vector3, start:Vector3, stop:Vector3, s:Vector3, k:float, u:float) -> Vector3:
	var t := _lift(_progress(u, .0, .39) * .5)
	var center := start.lerp(stop, t) + s * (.93 * k * cos(PI * t))
	center += UP * (.149 * k + (.317 + .163 * k) * _lift(t) - .19 * u)
	var offset := hand - (start + s * (.93 * k) + UP * (.149 * k))
	return center + offset * (1. - smoothstep(.0, .16, u))

func _wild_axes(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	if e.phase == "cast":
		for k:float in SIDES:
			var h:Vector3 = e.hand if k > 0. else e.left
			var axis := _turn(d, s, k * (2.76 - 2.2 * smoothstep(.38, 1., u)))
			var edge := axis.cross(UP) * -k
			_weapon(v, "axe", h + axis * .29, axis, edge, 1.09, STEEL, u)
			v.line(h + axis * .63, h + axis * .77 + edge * .31, .074, GOLD, u)
	elif e.phase == "release":
		var t := _lift(_progress(u, .0, .39) * .5)
		var a := _fade(u, .29)
		var stop:Vector3 = v.ground(e.end, .54)
		var start:Vector3 = e.origin + UP * .91
		for k:float in SIDES:
			var drift := maxf(.0, u - .39)
			var spin := minf(u, .39) * 18.73 + 2.47 * (1. - exp(-7.58 * drift))
			var axis := _turn(d, s, k * (.56 - spin))
			var edge := axis.cross(UP) * -k
			var wrist:Vector3 = e.hand if k > .0 else e.left
			var hand := wrist + _turn(d, s, k * .56) * .29
			var center := _axe_path(hand, start, stop, s, k, u)
			var size := lerpf(1.09, 1.79, smoothstep(.0, .12, u))
			var lead := center + (axis * .302 + edge * .235) * size
			_weapon(v, "axe", center, axis, edge, size, STEEL, a)
			var last := lead
			for i in 5:
				# 逐段回看真实飞过的斧口，刚出手时不在远端画满横向风痕。
				var f := (i + 1.) / 5.
				var past := maxf(.0, u - .152 * f)
				var q := _axe_path(hand, start, stop, s, k, past)
				var angle := minf(past, .39) * 18.73 + 2.47 * (1. - exp(-7.58 * maxf(.0, past - .39)))
				var z := _turn(d, s, k * (.56 - angle))
				var blade := q + (z * .302 - z.cross(UP) * (.235 * k)) * lerpf(1.09, 1.79, smoothstep(.0,.12,past))
				v.ribbon(last, blade, .39 - .22 * f, IVORY.lerp(BRASS, f), .89 * a, 0, u)
				last = blade
			v.ribbon(lead - d * 1.45 - edge * .42, lead, .42, STEEL, a, 0, u)
			for j in 4:
				var along := .19 + j * .24
				var lag := u - .39 * (1. - sqrt(1. - along))
				if lag <= .0 or lag >= .62:continue
				var bend := smoothstep(.0, .079, lag) - .83 * smoothstep(.126, .53, lag)
				var push := smoothstep(.0, .053, lag) * _fade(lag / .62, .47)
				var p:Vector3 = v.ground(start.lerp(stop, along) + s * k * (.29 + .53 * cos(PI * along)), .09)
				var stalk := (UP * (1. - .86 * bend) + d * (.25 + bend) + s * k * .3).normalized()
				v.item("reed", p + stalk * .43, stalk, .93, LEAF, push, j)
				v.ribbon(p, p + d * 1.05 + UP * .19, .71, SAND, .58 * push, 1, u)
		var cross_flash := _lift(_progress(t, .27, .73))
		v.glow(start.lerp(stop, t) + UP * .31, .46, IVORY, cross_flash, 1.24)

func _beast_call(v, e, u:float) -> void:
	var s:Vector3 = e.side
	var d:Vector3 = e.dir
	if e.phase == "cast":
		var spread := .44 if e.studio else 1.
		var mouth:Vector3 = e.pos + UP * 1.53 + d * .27
		for k:float in SIDES:
			var last := mouth
			for i in 4:
				var t := u * (i + 1.) / 4.
				var p := mouth + (s * k * 2.37 * t + d * .97 * t + UP * (.45 * sin(4.34 * t))) * spread
				v.ribbon(last, p, .137 * spread, MINT, .69 * u, 4, u)
				last = p
			v.item("leaf", last, s * k, .43 * spread, LEAF, u, 5.39 * u * k)
	elif e.phase == "release":
		# 两兽各按实际可见落点拨开竹苇。错拍取决于方位，另一只进雾时仍沿原方向运动。
		var tuft := .21 if e.studio else 1.
		var a := _fade(u, .48)
		for j in mini(2, e.points.size()):
			var foot:Vector3 = e.points[j]
			var outward:Vector3 = (foot - e.origin).slide(UP)
			var flank := signf(outward.dot(s))
			var run := d if e.studio else (d + outward.normalized() * .52).normalized()
			var side := run.cross(UP)
			var local := _progress(u, .024 * (1. + flank), 1.)
			var reach := _lift(_progress(local, .0, .44) * .5)
			for k:float in SIDES:
				var away := side * k
				for i in 3:
					var root:Vector3 = v.ground(foot + (away * (.51 + i * .22) + run * (.43 - i * .55)) * tuft)
					var reed := i == 1
					var press := smoothstep(i * .041, .24 + i * .041, local)
					var spring := _progress(local, .43 if reed else .33, .96)
					var angle := .19 + 1.13 * press - .86 * spring - .23 * sin(9. * spring) * (1. - spring)
					var stalk := (_turn(UP, away, angle) + run * (.17 + .11 * i)).normalized()
					var length := (1.91 - i * .19) * tuft
					var tangent := run.cross(stalk).normalized()
					var x := _turn(tangent, stalk.cross(tangent), i + k * .47)
					var frame := Basis(x, stalk.cross(x), stalk)
					# 芦苇的根部在局部 (-.047, 0, -.5)，竹节居中。风倒时根始终留在地表。
					var stem := root + (stalk * .5 + x * (.047 if reed else .0)) * length
					v.prop("reed" if reed else "bamboo", stem, frame.scaled(Vector3.ONE * length), LEAF, a)
				var land:Vector3 = v.ground(foot + (away * (1.46 * reach) - run * (.64 * local)) * tuft, .047 * tuft)
				v.puff(land + UP * (.2 * tuft), (.74 + 1.07 * reach) * tuft, SAND, .62 * a, 1, u)
				var hop := _lift(_progress(local, .0, .76 + k * .08))
				v.item("leaf", land + UP * (hop * 1.42 * tuft), away + UP * (.51 * hop), .71 * tuft, LEAF, a, 8.72 * local * k)
			for i in 3:
				var claw:Vector3 = v.ground(foot + (side * (.32 * (i - 1)) + run * (.43 - .1 * absf(i - 1.))) * tuft, .027 * tuft)
				if e.studio:
					claw += d * .38
				var scrape:Vector3 = v.ground(claw, .075 * tuft)
				var dig := .17 + .83 * _lift(.5 * _progress(local, .0, .19 + .034 * i))
				var rake := run * (1.87 - .34 * i) - side * ((i - 1) * .17)
				var base:Vector3 = v.ground(scrape - rake * (dig * tuft), .075 * tuft)
				v.ribbon(base, scrape, .33 * tuft, SOOT, .9 * a, 4, u)
				if local < .46:
					v.ribbon(base, base.lerp(scrape, .39) + UP * (.17 * tuft), .154 * tuft, GOLD, _fade(local * 2.2), 0, u)

func _instinct(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var s:Vector3 = e.side
	var d:Vector3 = e.dir
	var arm:Vector3 = e.pos + UP * 1.36 + s * .38
	var regen:bool = e.trigger == "regen" and not e.studio
	var gain := .61 if regen else 1.
	for i in 3:
		var t := _progress(u, i * .08, .78 + i * .11)
		var surge := smoothstep(.0, .67, t)
		var pulse := _lift(t) * gain
		var mid:Vector3 = arm.lerp(e.hand, .13 * i + (.93 - .13 * i) * surge)
		if regen:
			# 恢复沿腕回肩，激励沿臂向外。保留虎纹形状，两者不再只是亮度有别。
			mid = e.hand.lerp(arm, surge)
		mid += d * (.118 + .076 * i) + s * (.093 * sin(t * TAU))
		var spur := mid + s * (.123 + .27 * pulse) + UP * ((.28 - .061 * i) * (1. - .73 * surge))
		v.ribbon(mid - UP * .17, spur, .194, BRASS, pulse, 4, u)
		v.ribbon(spur, mid + d * .18, .119, GOLD, pulse, 0, u)
		v.glow(mid + d * .18, .146, MINT if regen else GOLD, pulse * surge)

func _tiger_roar(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var throat:Vector3 = e.origin + UP * 1.54 + d * .38
	if e.phase == "cast":
		var breath := .39 if e.studio else 1.
		for k:float in SIDES:
			var jaw := throat + s * k * ((.41 + .23 * u) * breath)
			v.ribbon(jaw + (-d * 1.34 + UP * .46) * breath, jaw, .57 * breath, BRASS, .79 * u, 4, u)
			v.line(jaw + d * (.38 * breath), throat - UP * (.29 * breath), .11 * breath, GOLD, u)
			v.glow(jaw + UP * (.23 * breath), .33 * breath, IVORY, u)
		v.puff(throat, .97 * breath, RED, .53 * u, 4, u)
	elif e.phase == "release":
		# 虎面倾斜朝天，俯视镜头下仍能看到额纹、虎目和收紧的上下颚。
		var upstage := (Vector3.FORWARD + UP * .61 - d * .24).normalized()
		var mask := .257 if e.studio else 1.
		if e.studio:
			# 近景正看虎面，额纹在持刃手下方，合颚时仍对准吼声落点。
			upstage = (UP - (d * .6 - s * .8) * .19).normalized()
		s = upstage.cross(UP).normalized()
		var normal := s.cross(upstage)
		s *= mask
		upstage *= mask
		normal *= mask
		var seat := _lift(_progress(u, .39, .55))
		var bite := smoothstep(.07, .39, u) - .097 * seat
		var a := _fade(u, .48)
		var p:Vector3 = e.target + UP * (2.61 - .87 * bite) + d * (.41 * bite)
		if e.studio:
			p = e.target + UP * (1.39 - .30 * bite)
		var crown := p + upstage * 1.33
		var roar := throat.lerp(p, .64)
		v.ribbon(throat, roar, .92 * mask, SAND, .66 * _fade(u * 2.31), 4, u)
		v.ribbon(roar, p, 1.46 * mask, GOLD, .48 * _fade(u * 2.31), 4, u)
		v.puff(p - normal * .34, 3.98 * mask, SOOT, .67 * a, 1, u)
		v.line(crown + upstage * .41, crown - upstage * .52, .071 * mask, GOLD, a)
		for j in 3:
			var stripe := crown + upstage * (.39 - .44 * j)
			var reach := .48 + j * .19
			v.ribbon(stripe - s * reach, stripe + s * reach, .19 * mask, GOLD, a, 6, u)
		for k:float in SIDES:
			var eye := p + s * k * (.78 - .077 * bite) + upstage * (.49 - .062 * bite)
			var ear := p + s * k * (1.61 + .153 * bite) + upstage * (1.48 - .233 * bite)
			var cheek := p + s * k * 1.48 - upstage * (.57 - bite * .49)
			var lip := p + s * k * .47 - upstage * .11
			v.ribbon(crown + s * .89 * k, ear, .53 * mask, BRASS, a, 4, u)
			v.ribbon(ear, cheek, .69 * mask, GOLD, a, 4, u)
			var brow := eye + upstage * .23
			v.ribbon(brow - s * k * .46 - upstage * .17, brow + s * k * .57 + upstage * .28, .41 * mask, INK, a, 4, u)
			v.ribbon(eye - s * k * .31 - upstage * .13, eye + s * k * .51 + upstage * .19, .28 * mask, FLAME, a, 0, u)
			v.item("scale", cheek - s * k * .18, (upstage + s * k * .68).normalized(), 1.01 * mask, BRASS, a, .47 * k)
			v.glow(eye, (.33 + .079 * _lift(bite)) * mask, GOLD, a, 1.37)
			v.ribbon(cheek, lip, .39 * mask, BRASS, a, 4, u)
			v.line(lip, p + normal * .29, .079 * mask, GOLD, a)
			var fang := lip - upstage * (.51 - .22 * bite) + normal * .15
			v.item("dagger", fang, (-upstage - s * (.14 * k)).normalized(), 1.22 * mask, IVORY, a)
			var lower := p + s * k * .32 - upstage * (1.21 - bite * .68)
			v.ribbon(lower, cheek, .37 * mask, GOLD, a, 4, u)
			for i in 2:
				v.line(lip - upstage * (.14 * i), cheek + s * k * .51 - upstage * (.31 * i), .029 * mask, IVORY, .71 * a)
			var roll := _progress(u, .24, .94)
			var wing:Vector3 = v.ground(e.target + s * k * (e.r * (.37 + .57 * _lift(roll * .5))), .21)
			v.ribbon(p, wing, 1.04 * mask, SAND, .45 * a, 1, u)
			v.puff(wing, 1.61 * mask, EARTH, .61 * _lift(roll), 1, u)
			if roll > .0 and roll < 1.:
				var grit := wing + UP * (.62 * mask * _lift(roll))
				v.item("chunk", grit, d + s * k, .34 * mask, EARTH, _lift(roll), 8.1 * k * roll)

# 杨雄。吞气给刀开锋，焦土的刀每半圈拖出一段沟槽，审判以狱柱与铁锁围住一处。
func _devour(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var chest:Vector3 = e.pos + UP * 1.24 + d * .29
	var breath := .478 if e.studio else 1.
	if e.phase == "cast":
		for j in 5:
			var ray := _turn(d, s, j * 1.28 + .73 * u)
			var p := chest + (ray * (1.83 - u * .45) + UP * (.55 * sin(j + u * 4.2))) * breath
			v.puff(p, .67 * breath, BRASS, .47 * u, 4, u)
			v.line(p + ray * (.41 * breath), p, .078 * breath, FLAME, u)
	elif e.phase == "release":
		for j in 5:
			var t := _progress(u, .017 * j, .39 + .047 * j)
			var ray := _turn(d, s, j * 1.28 + .73 + t * 1.17)
			# 释放沿用吸气末帧的半径。铁环比焰芯迟半拍拐弯，在胸前缩入。
			var p := chest + (ray * 1.38 + UP * (.55 * sin(j + 4.2))) * ((1. - t) * breath)
			var wake := p + (ray * (.41 + .39 * _lift(t)) - ray.cross(UP) * (.34 * _lift(t))) * ((1. - t * t) * breath)
			v.ribbon(wake, p, .54 * breath, BRASS, .83 * _fade(t, .42), 4, u)
			v.glow(p, .31 * breath, GOLD, _fade(t, .72))
			v.item("link", wake, ray.cross(UP), (.42 - .167 * t) * breath, IRON.lerp(BRASS, t), _lift(t), j + t * 4.2)
		var wrist:Vector3 = e.hand
		var axis := (d + UP * .53 - s * .41).normalized()
		var tip := wrist + axis * (1.26 * smoothstep(.21, .69, u))
		var draw_in := smoothstep(.11, .39, u)
		var a := _fade(u, .71)
		var flare := _lift(_progress(u, .39, .899))
		if e.studio:
			# 余烬先绕过掌根，再贴外刃上行。刀影只从护手以上出现。
			var out := s * .883 + d * .469
			axis = (UP * .913 + out * .408).normalized()
			var heel := wrist + axis * .173 + out * .052
			var channel := wrist + UP * -.126 - out * .056
			tip = heel + axis * (.574 * smoothstep(.21, .69, u))
			v.puff(chest, .316, RED, .58 * _lift(_progress(u, .09, .69)), 3, u)
			v.ribbon(chest, chest.lerp(channel, draw_in), .077, RED, a, 6, u)
			v.ribbon(channel, wrist + out * .088, .051, GOLD, .86 * draw_in * a, 6, u)
			_weapon(v, "dao", heel + axis * .191, axis, out, .427, BRASS, .37 * draw_in * a)
			v.ribbon(heel, tip, .107, FLAME, draw_in * a, 3, u)
			v.line(heel, tip + out * .064, .021, IVORY, draw_in * a)
			v.glow(tip, .095, GOLD, flare)
			return
		v.puff(chest, .73, RED, .63 * _lift(_progress(u, .09, .69)), 3, u)
		v.ribbon(chest, chest.lerp(wrist, draw_in), .21, RED, a, 6, u)
		_weapon(v, "dao", wrist + axis * .46, axis, s, 1.52, BRASS, draw_in * a)
		v.ribbon(wrist + axis * .16, tip, .22, FLAME, draw_in * a, 3, u)
		v.line(wrist, tip + s * .064, .073, IVORY, draw_in * a)
		v.glow(tip, .238, GOLD, flare)
		if flare > .01:
			var sparks := _progress(u,.43,.89)
			var ember := tip + axis * .29 * sparks + UP * (.34 * _lift(sparks))
			v.item("chunk", ember, axis, .16, GOLD.lerp(RED,sparks), flare, sparks * 8.71)

func _scorched_earth(v, e, u:float) -> void:
	var p:Vector3 = e.pos
	var r:float = e.r
	if e.phase == "cast":
		for k:float in SIDES:
			var hand:Vector3 = e.hand if k > 0. else e.left
			var axis:Vector3 = (-UP + e.side * (.36 * k)).normalized()
			var point := hand + axis * (.52 + u * .6)
			v.item("dao", hand + axis * .48, axis, 1.66, RED, u, k * .79)
			v.ribbon(hand, point, .25, FLAME, u, 3, u)
			v.puff(v.ground(point, .16), .91, SOOT, u * .54, 1, u)
	elif e.phase == "release":
		var time:float = e.age
		var interval := maxf(.08, float(e.fx.get("tick", .5)))
		var beat := fmod(time / interval, 1.)
		# 由现有灼烧时钟驱动，半拍后火头回缩，风化的刀痕随之暗下。
		var pulse := _lift(_progress(beat, .0, .64)) if time >= interval else .0
		var ignite := smoothstep(.0, .23, time)
		var a := smoothstep(.0, .33, float(e.duration) - time)
		var spin := time * 3.24 + float(e.seed) * TAU
		for i in 2:
			var theta := spin + PI * i
			var ray:Vector3 = v.axis(theta)
			var tangent := ray.cross(UP)
			var radius := r * (.17 + ignite * (.57 + .13 * i))
			var point:Vector3 = v.ground(p + ray * radius, .09)
			var axis := (tangent * (.61 - .13 * pulse) - UP + ray * .28).normalized()
			_weapon(v, "dao", point - axis * .83, axis, tangent + ray * .78, 2.18, RED, a)
			v.ribbon(point - axis * .83, point, .24, FLAME, a, 3, beat)
			var last := point
			for j in 3:
				var lag := minf(time, (.31 / 3.24) * (j + 1))
				if lag <= .0:break
				var n:Vector3 = v.axis(theta - 3.24 * lag)
				var previous := r * (.17 + smoothstep(.0, .23, time - lag) * (.57 + .13 * i))
				var track:Vector3 = v.ground(p + n * previous, .081)
				var ember := FLAME.lerp(RED, j * .43)
				v.ribbon(last, track, .84, INK.lerp(SOOT, pulse * .36), .87 * a, 4, beat)
				var plume := last.lerp(track, .51) + UP * (.54 + .41 * sin(theta + j * 4.) + .59 * pulse)
				v.ribbon(track + UP * .07, plume - tangent * .22, .68, ember, (.81 - j * .14) * a, 3, beat)
				if lag >= time:break
				last = track
			v.puff(point - tangent * .43 + UP * .37, 1.09, RED, .59 * a, 3, beat)
		for i in 4:
			var ray:Vector3 = v.axis(spin * .23 + i * 1.571)
			var vent:Vector3 = v.ground(p + ray * r * (.23 + .21 * (i % 2)), .074)
			var flicker := .52 + .77 * pulse + .19 * sin(time * 13. + i * 2.43)
			v.puff(vent + UP * .16, 1.62, SOOT, .59 * a, 1, beat)
			v.ribbon(vent - ray * .94, vent + ray * .57, .46, RED, a, 4, beat)
			v.ribbon(vent, vent + UP * flicker + ray * .18, .72, FLAME, .66 * a, 3, beat)
			if i % 2 == 0 and pulse > .0:
				var cinder := vent + UP * (1.69 * _lift(beat)) + ray * (.57 * beat)
				v.item("chunk", cinder, ray + UP * (1. - beat * 2.), .21, GOLD.lerp(SOOT, beat), pulse * a, beat * 13.)
				v.line(cinder, cinder - ray * .11 - UP * (.29 * (1. - beat * 2.)), .053, GOLD, pulse * a)

func _infernal_edge(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var hand:Vector3 = e.hand
	var axis:Vector3 = (e.dir + UP * .29 + e.side * .28).normalized()
	var tip := hand + axis * 1.18
	var a := _fade(u, .64)
	var heat := smoothstep(.04, .48, u)
	v.ribbon(hand, tip, .27, RED, a, 3, u)
	v.line(hand + axis * .28, (hand + axis * .28).lerp(tip, heat), .052, GOLD.lerp(IVORY, heat), a * heat, 1.24)
	v.ribbon(tip, tip + UP * .61 - axis * (.37 + u * .32), .51, SOOT, .69 * _lift(u), 1, u)
	if e.trigger == "bash":
		var hit:Vector3 = e.target + UP * e.aim_height
		for k:float in SIDES:
			v.ribbon(hit, hit + UP * .39 + e.side * k * (.73 + .46 * u), .37, FLAME, _fade(u, .26), 3, u)
		Impact.cut(v, hit, e.side - UP * .61, u, IVORY, FLAME)
	elif e.trigger == "on_hit":
		var mark:Vector3 = e.target + UP * e.aim_height
		Impact.ember(v, mark, e.dir, u, GOLD, RED, SOOT)
	for i in 3:
		var t := _progress(u, .12 + i * .106, .76 + i * .119)
		if t <= .0 or t >= 1.:continue
		var bead := hand.lerp(tip, .48 + .26 * i)
		var fall := _progress(t, .21, 1.)
		var drop := bead + axis * (.243 * fall)
		var deck:Vector3 = v.ground(drop, .054)
		drop.y = lerpf(bead.y, deck.y, fall * fall)
		var hue := GOLD.lerp(RED, fall * fall)
		v.line(drop + UP * (.048 + .21 * fall), drop, .045, hue, _lift(t))
		v.glow(drop, .163 + .068 * _lift(t), hue, _lift(t))
		if fall > .84:
			v.puff(deck, .31, SOOT, .51 * _lift(_progress(fall, .84, 1.)), 1, t)

func _sentence_stage(v, e, u:float) -> void:
	# 由持刀手向台侧落令，正面留给火印。六柱错开，后高前低，链条从两侧向印心扣合。
	var front:Vector3 = (e.dir * .6 - e.side * .8).normalized()
	var right := UP.cross(front)
	var p:Vector3 = e.target - front * .74
	var tablet := Basis(-right, front, UP).scaled(Vector3.ONE * .487)
	if e.phase == "cast":
		var t := smoothstep(.16, 1., u)
		var writ:Vector3 = e.hand.lerp(p + UP * 1.33, t) - right * (.18 * _lift(t))
		writ += UP * (.167 * _lift(t))
		var turn := Basis(UP, 2.57 * (t - 1.))
		v.prop("tablet", writ, turn * tablet, RED, smoothstep(.0, .21, u))
		for k:float in SIDES:
			var tail := writ + right * (.119 * k) + (UP * .196 - front * .093) * t
			v.ribbon(tail, writ, .071, INDIGO, .8 * t, 3, u)
			v.item("paper", tail, UP, .142, IVORY, t, k * u * 3.36)
	elif e.phase == "release":
		var steel := _fade(u, .67)
		var shut := smoothstep(.035, .31, u)
		var rise := smoothstep(.0, .16, u)
		var lock := p + UP * (1.33 - .194 * rise) + front * (.039 * shut)
		var stamp := lock - UP * .293 + front * .087
		v.prop("tablet", lock, tablet, RED, steel)
		v.prop("seal", stamp, Basis(right, -front, UP).scaled(Vector3.ONE * .188), GOLD, shut * steel)
		v.puff(stamp + front * .062, .206, FLAME, .64 * steel, 3, u)
		var radius := .485 - .073 * shut
		for j in 6:
			var angle := PI * (j + .25) / 3.
			var ray := _turn(right, front, angle)
			var root:Vector3 = v.ground(p + ray * radius, .064)
			var axis := (UP - ray * (.112 * shut)).normalized()
			var size := .193 + (.495 - .123 * sin(angle)) * rise
			_weapon(v, "jian", root + axis * (.46 * size), axis, ray, size, INK, steel)
			var next := _turn(right, front, angle + PI / 3.)
			var near := p + next * radius + UP * .087
			v.ribbon(root + UP * .023, near, .089, INK, steel, 4, u)
			v.ribbon(root, root + UP * (.31 + .103 * sin(j + u * 8.27)) - ray * .079, .192, INDIGO, .59 * steel, 3, u)
			v.puff(root + UP * .131, .284, INDIGO, .53 * steel, 1, u)
			var drift := root + ray * (.181 * u) + UP * (.127 + .583 * u + .104 * sin(j * 2.47 + u * 3.14))
			v.item("paper", drift, axis, .166 * (1. - .81 * u), BRASS, steel, j + u * 7.39)
			v.puff(drift + UP * .059, .121, FLAME, _lift(u), 3, u)
		for k:float in SIDES:
			var chain := (right * (.817 * k) + UP * .577).normalized()
			var mid := stamp - front * (.071 + .017 * k) + right * (.157 * k * (1. - shut))
			var link_frame := Basis(front.cross(chain), front, chain).scaled(Vector3.ONE * .139)
			for i in 7:
				var link := mid + chain * ((i - 3) * .092)
				var twist := Basis(Vector3.BACK, i * PI * .5 + .317)
				v.prop("link", link, link_frame * twist, STEEL, steel)
		v.glow(stamp + front * .077, .142, LILAC, _lift(_progress(u, .13, .57)), 1.19)

# 在两根狱柱之间按下垂曲线的切向穿七环，跨距变了仍保持相邻环交扣。
func _shackle(v, start:Vector3, end:Vector3, lock:Vector3, shut:float, shock:float, a:float) -> void:
	var span := end - start
	var sag := (lock - start.lerp(end, .5)) * shut - UP * (.46 * (1. - shut) + .043)
	for i in 7:
		var t := (i + .5) / 7.
		var link := start + span * t + sag * _lift(t)
		var tangent := span + sag * (4. - 8. * t)
		var length := maxf(.47, tangent.length() * .21)
		var twist := i * PI * .5 + .21 + shock * (.41 - .13 * absf(i - 3.))
		v.item("link", link, tangent, length, STEEL, a, twist, .7 / length)

func _sentence(v, e, u:float) -> void:
	if e.studio:
		_sentence_stage(v, e, u)
		return
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var p:Vector3 = e.target
	if e.phase == "cast":
		var t := smoothstep(.16, 1., u)
		var writ:Vector3 = e.hand.lerp(p + UP * 2.71, t) + UP * (_lift(t) * 2.56)
		v.item("tablet", writ, -UP, 1.67, RED, smoothstep(.0, .21, u), 2.57 * t)
		for k:float in SIDES:
			var tail := writ + s * (k * .22) - d * (.72 * t) + UP * (1.21 * t)
			v.ribbon(tail, writ, .31, INDIGO, .8 * t, 3, u)
			v.item("paper", tail, UP, .72, IVORY, t, k * u * 3.36)
	elif e.phase == "release":
		var steel := _fade(u, .67)
		var shut := smoothstep(.035, .31, u)
		var recoil := _progress(u, .31, .61)
		var shock := sin(14.2 * recoil) * (1. - recoil) * (1. - recoil)
		var lock := p + UP * (2.71 - .62 * shut - .14 * shock) + d * (.057 * shut)
		v.item("tablet", lock, -UP, 1.67, RED, steel, 2.57 + shut * .48 + .14 * shock)
		v.item("seal", lock + d * .17, UP, .83, GOLD, shut * steel, 1.54)
		v.puff(lock + d * .12, .81, FLAME, .64 * steel, 3, u)
		var first := Vector3.ZERO
		var previous := Vector3.ZERO
		var hook_a := Vector3.ZERO
		var hook_b := Vector3.ZERO
		var chain_alpha := steel * smoothstep(.04, .17, u)
		for j in 6:
			var ray := _turn(d, s, PI * (j + .5) / 3.)
			var root:Vector3 = v.ground(p + ray * (.76 * e.r), .045)
			var delay := float(j % 3) * .027
			var rise := smoothstep(delay, .154 + delay, u)
			var axis := (UP - ray * (.28 - .21 * shut + .046 * shock)).normalized()
			var size := .61 + 2.27 * rise + .19 * _lift(_progress(u, .126 + delay, .23 + delay))
			_weapon(v, "jian", root + axis * (.46 * size), axis, ray, size, INK, steel)
			var base := root + UP * .07
			if j == 0:
				first = base
			else:
				v.ribbon(previous, base, .46, INK, steel, 4, u)
			previous = base
			# 0、3 和 2、5 各成一对，挂点随柱顶受力，交叉处上下错开半个环。
			var hook := root + axis * (size * (.84 if j < 3 else .63))
			if j == 0:hook_a = hook
			elif j == 2:hook_b = hook
			elif chain_alpha > .005:
				if j == 3:_shackle(v, hook_a, hook, lock + UP * .13, shut, shock, chain_alpha)
				elif j == 5:_shackle(v, hook_b, hook, lock - UP * .13, shut, -shock, chain_alpha)
			v.ribbon(root, root + UP * (1.23 + .41 * sin(j + u * 8.27)) - ray * .31, .87, INDIGO, .52 * steel, 3, u)
			v.puff(root + UP * .54, 1.34, INDIGO, .56 * steel, 1, u)
			var drift := root + ray * (.87 * u) + UP * (.23 + 2.46 * u + .54 * _lift(u) * sin(j * 2.47 + u * 3.14))
			v.item("paper", drift, axis, .82 * (1. - .81 * u), BRASS, steel, j + u * 7.39)
			v.puff(drift + UP * .26, .44, FLAME, _lift(u), 3, u)
		v.ribbon(previous, first, .46, INK, steel, 4, u)
		v.glow(lock + d * .3, .57, LILAC, _lift(_progress(u, .13, .57)), 1.49)

# 解珍。两头蛇由一对窄鳞、亮眼及下钩的牙组成。冰径的蛇从墙中央向两端分行。
func _snake_head(v, snout:Vector3, forward:Vector3, side:Vector3, size:float, c:Color, a:float) -> void:
	v.item("scale", snout, forward, size, c, a)
	for k:float in SIDES:
		var jaw := snout + side * (.18 * k * size)
		v.glow(jaw + UP * (.11 * size), .17 * size, IVORY, a, 1.27)
		v.item("dagger", jaw + forward * (.26 * size) - UP * (.14 * size), (forward * .51 - UP).normalized(), .43 * size, c, a)

func _forked_breath(v, e, u:float) -> void:
	# 从两手各引一蛇，在弓弭下方交颈，霜屑走远侧、火星走近侧。
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var root:Vector3 = e.origin + d * .46 + UP * .97
	var cross_pt := root + d * .36
	var half := deg_to_rad(float(e.fx.get("arc", 60.)) * .5)
	var a := _fade(u, .29)
	if e.phase == "release":
		v.puff(cross_pt + UP * (.05 + .36 * u), .39 + .14 * u, MINT, .57 * _lift(u), 1, u)
	for k:float in SIDES:
		var cold := k < 0.
		var c := FROST if cold else FLAME
		var start := root + s * (.21 * k) + UP * (.12 * k)
		var facing := (d - s * (.34 * k) - UP * (.18 + .11 * k)).normalized()
		if e.phase == "cast":
			var hand:Vector3 = e.hand if k > 0. else e.left
			var head := hand.lerp(start, u) + s * (.17 * k * _lift(u))
			var turn := hand.lerp(head, .5) + d * (.22 * u)
			v.ribbon(hand, turn, .061, c, .77 * u, 7 if cold else 3, u)
			v.ribbon(turn, head, .128, c, .86 * u, 7 if cold else 3, u)
			_snake_head(v, head, facing, s, .246, c, u)
		elif e.phase == "release":
			var fork := cross_pt + d * .39 - s * (.27 * k) - UP * (.151 * k)
			var head := start.lerp(fork, smoothstep(.0, .19, u))
			var turn := start.lerp(cross_pt, smoothstep(.0, .15, u))
			v.ribbon(start, turn, .145, c, .89 * a, 6, u)
			v.ribbon(turn, head, .18, c, .83 * a, 6, u)
			_snake_head(v, head, facing, s, .246, c, a)
			var open := smoothstep(.055 if cold else .092, .225 if cold else .262, u)
			var snout := head + facing * .107
			for j in 3:
				var ray := _turn(d, s, -half * k * (.12 + .39 * j))
				var reach:float = e.len * (.86 + .035 * sin(2.26 * j + u * 4.))
				var stop:Vector3 = v.ground(e.origin + ray * reach, .54 if cold else .34)
				stop = snout.lerp(stop, open)
				var wave := snout.lerp(stop, .47) + UP * (.145 * sin(j * 4.27 + 6.2 * u) * open)
				var spray_time := _progress(u, .144 + .03 * j, .79 + .061 * j)
				var fleck := wave.lerp(stop, spray_time) + UP * (_lift(spray_time) * (.44 - .09 * j))
				var spray := a * open
				if cold:
					v.ribbon(snout, wave, .143, FROST, .91 * spray, 4, u)
					v.ribbon(wave, stop, .31, FROST, .77 * spray, 1, u)
					v.puff(wave, .24 + j * .05, MINT, .66 * spray, 7, u)
					v.item("crystal", fleck, ray + UP * (.61 - spray_time), .225, FROST, _fade(spray_time) * open, j + 6. * spray_time)
					v.ribbon(fleck - ray * .187, fleck, .072, MINT, spray, 7, u)
				else:
					v.ribbon(snout, wave, .17, RED, .71 * spray, 3, u)
					v.puff(wave + UP * .041, .31 + .067 * j, FLAME, .69 * spray, 3, u)
					v.ribbon(wave, stop, .29, RED, .58 * spray, 1, u)
					v.ribbon(stop - ray * .265, stop + UP * (.42 - .085 * j), .193 + j * .054, FLAME, .73 * spray, 3, u)
					v.glow(fleck + UP * (.23 * spray_time), .069, GOLD, _lift(spray_time) * open)

func _twin_breath(v, e, u:float) -> void:
	if e.studio:
		_forked_breath(v, e, u)
		return
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var chest:Vector3 = e.origin + UP * 1.26
	var half := deg_to_rad(float(e.fx.get("arc", 60.)) * .5)
	if e.phase == "cast":
		for k:float in SIDES:
			var c := FROST if k < 0. else FLAME
			var head := chest + d * (.87 * u) + s * (.67 * k * u) + UP * (.38 * k * u)
			var neck:Vector3 = e.hand if k > 0. else e.left
			v.ribbon(neck, head, .48, c, .81 * u, 7 if k < 0. else 3, u)
			_snake_head(v, head, d, s, .83, c, u)
	elif e.phase == "release":
		var a := _fade(u, .29)
		var cross_pt:Vector3 = chest + d * (e.len * .25)
		var steam := _progress(u, .079, .898)
		v.puff(cross_pt + UP * (.21 + 1.19 * steam), 1.31 + steam, MINT, .62 * _lift(steam), 1, u)
		for k:float in SIDES:
			var c := FROST if k < 0. else FLAME
			var head := chest + d * .87 + s * (.67 * k) + UP * (.38 * k)
			var fork:Vector3 = cross_pt + d * (.12 * e.len) - s * (k * 1.01) + UP * (.31 * k)
			if k < 0.:
				# 冰蛇先压低下颚，扇面中段让出受击者的头肩。火蛇仍仰头送焰。
				fork = v.ground(cross_pt + d * (.074 * e.len) + s * .81, .67)
			var facing := (fork - cross_pt).normalized()
			var extend := smoothstep(.0, .135, u)
			var throat := head.lerp(cross_pt, smoothstep(.0, .079, u))
			fork = head.lerp(fork, extend)
			v.ribbon(head, throat, .53, c, .78 * a, 6, u)
			v.ribbon(throat, fork, .72, c, .77 * a, 6, u)
			_snake_head(v, fork, d.lerp(facing, extend).normalized(), s, .83 + .38 * extend, c, a)
			for j in 3:
				var ray := _turn(d, s, -half * k * (.12 + .39 * j))
				var stop:Vector3 = v.ground(e.origin + ray * e.len * (.87 + .09 * sin(2.26 * j + u * 4.)), .31)
				# 霜气先压地，火焰迟半拍向上翻。蛇头不瞬移到扇面交点。
				var onset := (.064 if k < 0. else .097) + .009 * j
				if u <= onset:continue
				var spray := smoothstep(onset, onset + .123, u)
				stop = fork.lerp(stop, spray)
				var wave := fork.lerp(stop, .47) + UP * (.64 * sin(j * 4.27 + 6.2 * u) * spray)
				var fleck := wave.lerp(stop, u) + UP * (_lift(u) * (1.39 - .35 * j))
				if k < 0.:
					var split:Vector3 = v.ground(fork.lerp(stop, .21) + s * ((j - 1) * .27), .242 + j * .039)
					wave = v.ground(wave, .32 + .126 * sin(j * 4.27 + 6.2 * u))
					var hop := _progress(u, .147 + .02 * j, .652 + .08 * j)
					var skid := _progress(u, .652 + .08 * j, .809 + .079 * j)
					fleck = wave.lerp(stop, .88 * hop + .12 * skid)
					fleck += UP * ((_lift(hop) + .113 * _lift(skid)) * (1.19 - .31 * j))
					v.ribbon(fork, split, .337, c, .66 * a, 4, u)
					v.ribbon(split, wave, .483, c, .72 * a, 4, u)
					v.ribbon(wave, stop, 1.13, FROST, .63 * a, 1, u)
					v.puff(wave, .71 + j * .19, MINT, .69 * a, 7, u)
					v.item("crystal", fleck, ray + UP * (.61 - hop), .97, FROST, spray * _fade(skid), j + 5. * hop + 1.13 * skid)
					v.ribbon(fleck - ray * .83, fleck, .31, MINT, spray * a, 7, u)
				else:
					v.ribbon(fork, wave, .69, RED, .57 * a, 3, u)
					v.puff(wave + UP * .17, 1.42 + .37 * j, FLAME, .69 * a, 3, u)
					v.ribbon(wave, stop, 1.27, RED, .54 * a, 1, u)
					v.ribbon(stop - ray * 1.36, stop + UP * ((1.73 - .34 * j) * spray), .91 + j * .27, FLAME, .69 * a * spray, 3, u)
					v.glow(fleck + UP * u, .22, GOLD, _fade(u))

func _frost_snake(v, e, u:float) -> void:
	var p:Vector3 = e.target
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var ice := .303 if e.studio else 1.
	if e.studio:
		# 让近端蛇头朝外游，远端的冰棱低于弓弭。两翼仍从同一落点分出。
		s = (s * .91 + d * .415).normalized()
		d = UP.cross(s).normalized()
	if e.phase == "cast":
		var frost:Vector3 = e.left.lerp(p + UP * .29, u) + UP * (.57 * ice * _lift(u))
		for k:float in SIDES:
			var trace := frost + s * (.14 * k * ice)
			v.item("crystal", trace, d, .78 * ice, MINT, u, u * 7.3 * k)
			v.ribbon(trace + (-d * .73 + UP * (.21 * k)) * ice, trace, .38 * ice, FROST, u, 7, u)
		v.puff(frost, .76 * ice, FROST, .51 * u, 7, u)
	elif e.phase == "release":
		var t := _lift(_progress(u, .0, .53) * .5)
		var a := _fade(u, .52)
		var dip := smoothstep(.53, .92, u)
		var nose_height := (.29 if e.studio else .37) + ice * (1.82 * smoothstep(.03, .31, u) - .86 * dip)
		var breadth:float = e.len * (.298 if e.studio else .5)
		for k:float in SIDES:
			var last := p + UP * nose_height
			var forward := s * k
			for j in 5:
				# 蛇首只越过一次各个脊节。已游过的鳞留在原位翻起，免得整排冰棱滑行。
				if j > 0 and t <= .2 * j:break
				var f := .2 * (j + 1)
				var place := minf(f, t)
				var wave := place * 7.36 - u * 8.21
				var local := u - .53 * (1. - sqrt(maxf(.0, 1. - f)))
				var flip := smoothstep(-.034, .095, local)
				var ground:Vector3 = v.ground(p + forward * (breadth * place), .085)
				var segment := ground + UP * (nose_height + ice * (.24 * cos(wave) - .39 * flip)) + d * (.38 * ice * sin(wave))
				v.ribbon(last, segment, (.54 + .34 * place) * ice, FROST, .77 * a, 6, u)
				last = segment
				# 阻路的冰墙由战斗格独立绘制。这里只剥离短暂的脊鳞，空格不补冰柱。
				var hop := _progress(local, .065, .42 + .051 * sin(j * 2.91))
				if hop >= 1.:continue
				var tooth := _turn(UP, forward, .97 - .82 * flip + 2.96 * hop)
				var shard := segment - tooth * (.23 * ice)
				if hop > .0:
					var flank := d * (k if j % 2 else -k)
					var outward := flank * (1.07 + .18 * sin(j)) + forward * .32
					shard += outward * ice * _lift(.5 * hop)
					var foot:Vector3 = v.ground(shard, .06 * ice)
					shard.y = lerpf(shard.y, foot.y, hop * hop) + .54 * ice * _lift(hop)
				var size := (.81 + .35 * sin(j * 2.36)) * ice * (1. - .74 * hop)
				var melt := a * _fade(hop, .77)
				v.item("crystal", shard, tooth, size, MINT, melt, j * .87 + k * (u + 4.2 * hop))
				if j % 2 == 0 and local > .0:
					v.puff(shard + UP * (.19 * ice), (.43 + .59 * hop) * ice, FROST, .62 * a * _lift(hop), 7, u)
					if hop > .73:
						var skid := _progress(hop,.73,1.)
						var base:Vector3 = v.ground(shard,.073 * ice)
						v.ribbon(base - forward * .41 * ice, base + forward * (.31 * ice * skid), .21 * ice, MINT, a * _lift(skid), 7, skid)
				v.glow(shard + tooth * (.46 * size), .18 * ice, FROST, melt)
			_snake_head(v, last, _turn(forward, UP, .18 - .92 * dip), d, 1.27 * ice, MINT, a)

func _venom(v, e, u:float) -> void:
	var p:Vector3 = e.target
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var poison := Color("c4e948")
	var slime := Color("44864e")
	if e.phase == "cast":
		var t := _progress(u, .19, 1.)
		var sac:Vector3 = e.hand.lerp(p + UP * .29, t) + UP * (_lift(t) * 1.87)
		v.puff(sac, .59 + .47 * u, slime, .86 * u, 2, u)
		v.glow(sac + UP * .18, .32, poison, u)
		for j in 3:
			var lag := maxf(.0, t - .037 * (j + 1.))
			var bead:Vector3 = e.hand.lerp(p + UP * .29, lag) + UP * (1.87 * _lift(lag))
			bead += s * (.126 * (j - 1))
			v.ribbon(bead, sac, .14, JADE, u, 2, u)
			v.glow(bead, .17, poison, u)
	elif e.phase == "release":
		var a := _fade(u, .59)
		v.puff(p + UP * .24, 1.57, poison, .61 * _fade(u * 2.63), 2, u)
		v.puff(p + UP * .37, 2.52, slime, .69 * a, 1, u)
		for j in 7:
			var ray := _turn(d, s, 2.4 * j + .17)
			var t := _progress(u, 0., .43 + .052 * j)
			var land:Vector3 = v.ground(p + ray * (e.r * (.73 + .18 * sin(2.46 * j))), .08)
			var lag := maxf(.0, t - .19)
			var height := 1.41 + .59 * cos(j * 4.21)
			var drop := p.lerp(land, t) + UP * (.12 * (1. - t) + height * _lift(t))
			var trail := p.lerp(land, lag) + UP * (.12 * (1. - lag) + height * _lift(lag))
			var snap := smoothstep(.39, .84, t)
			var bubble := _progress(u, .43 + .052 * j, .81 + .029 * j)
			var slick := p.lerp(land, t * t) + UP * (.093 * (1. - t))
			v.ribbon(p + UP * .11, slick, .76 + .197 * snap, slime, .83 * a, 4, u)
			v.ribbon(trail, drop, .23 - .15 * snap, poison, .88 * a * (1. - snap), 6, u)
			v.glow(drop, .28 + .14 * t, poison, .98 * a * _fade(bubble), .94)
			if bubble > .0:
				var burst := _lift(bubble)
				v.glow(land + UP * (.23 * burst), .16 + .136 * burst, MINT, .59 * a * burst)
				v.puff(land + UP * (.17 + .61 * bubble), 1.13 + .62 * bubble, slime, .69 * a * bubble, 1, u)
				v.ribbon(land - ray * (.51 * bubble), land + ray * (.23 * bubble), .49, poison, .68 * a * burst, 2, u)

func _coiled_pyres(v, e, u:float) -> void:
	# 弓下留一整圈螺旋。火头一高一低，火星沿两侧鳞背掠过，最后一起扎入火线。
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var root:Vector3 = e.origin + d * .47
	var casting:bool = e.phase == "cast"
	var rush := .13 + .87 * smoothstep(.0, .67, u)
	var a := _fade(u, .68)
	var crest := .76 if casting else .76 + .31 * sin(6.1 * u)
	for k:float in SIDES:
		var dive := smoothstep(.57 + .041 * k, .84 + .041 * k, u)
		var c := GOLD if k > 0. else FLAME
		var start := root + s * (.19 * k * cos(crest)) + UP * (.93 + .221 * k * sin(crest))
		if casting:
			var hand:Vector3 = e.hand if k > 0. else e.left
			var head := hand.lerp(start, u) + s * k * (.28 * _lift(u))
			var arch := hand.lerp(head, .59) + s * (.287 * k * u) + UP * (.16 * u)
			v.ribbon(hand, arch, .095, RED, .73 * u, 3, u)
			v.ribbon(arch, head, .147, c, .84 * u, 3, u)
			_snake_head(v, head, d, s, .273, c, u)
		elif e.phase == "release":
			var last := start
			for j in 10:
				var f := (j + 1.) / 10.
				var phase := crest + TAU * f
				var reach := f * (.187 + .744 * rush)
				var weave := s * k * lerpf(.19 * cos(phase), .087, dive * f)
				var ground := root + d * reach + UP * .18
				var neck := .75 - .089 * f + .221 * k * sin(phase)
				var head := ground + weave + UP * (neck * (1. - dive * f))
				var turn := (head - last).normalized()
				v.ribbon(last, head, .109 + .077 * f, c, .87 * a, 6, u)
				var spark := last.lerp(head, .5) + UP * (.033 + .057 * sin(j + 11. * u))
				v.ribbon(spark - turn * .086, spark + turn * .043 + UP * .155, .11 + .065 * f, FLAME, .69 * a, 3, u)
				if j % 2 == 0:
					v.item("scale", head, turn, .132 + .031 * f, BRASS, a, .87 + k * sin(phase))
					# 落地的余焰只在火头经过的地面铺开，两蛇共用一条火线。
					if k > 0.:
						v.puff(ground, .29, RED, .64 * _lift(u), 1, u)
						var tip := ground + UP * (.15 + .065 * sin(j + u * 17.))
						v.ribbon(ground - d * .11, tip + d * .097, .191, FLAME, .81 * _lift(u), 3, u)
				last = head
			_snake_head(v, last, (d - UP * dive).normalized(), s, .273, c, a)
			v.puff(last - d * .131, .259, FLAME, .57 * a, 3, u)
			var spark := _lift(_progress(u, .718 + .041 * k, .96 + .037 * k))
			v.glow(last + (s * (.201 * k) + UP * .246) * spark, .078, GOLD, spark)

func _twin_pyres(v, e, u:float) -> void:
	if e.studio:
		_coiled_pyres(v, e, u)
		return
	var p:Vector3 = e.origin
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	if e.phase == "cast":
		for k:float in SIDES:
			var c := GOLD if k > 0. else FLAME
			var head := p + d * (.89 + .43 * u) + s * (k * 1.21) + UP * (.78 + u * 1.43)
			var neck:Vector3 = e.hand if k > 0. else e.left
			var arch := p - d * .63 + s * k * 1.52 + UP * 1.27
			v.ribbon(neck, arch, .62, RED, .73 * u, 3, u)
			v.ribbon(arch, head, .84, c, .84 * u, 3, u)
			_snake_head(v, head, d, s, 1.23, c, u)
	elif e.phase == "release":
		# 地火由战斗层铺满全程。成对的火蛇沿已点燃的火线游走，收尾钻入地面。
		var rush := .13 + .87 * smoothstep(.0, .67, u)
		var a := _fade(u, .68)
		var radius := maxf(.0, float(e.fx.get("patch_r", e.r * 16.)) / 16.)
		for k:float in SIDES:
			var c := GOLD if k > 0. else FLAME
			var dive := smoothstep(.57 + .041 * k, .84 + .041 * k, u)
			var last := p + d * 1.32 + s * k * 1.21 + UP * 2.21
			var facing := d
			for j in 7:
				var f := (j + 1.) / 7.
				var frac := lerpf(minf(.12, 1.32 / maxf(1., float(e.len))), rush, f)
				var phase := frac * 11.76 - 2.91 * u
				var pulse := _lift(_progress(u, .073 * j, .328 + .073 * j))
				var weave:float = k * radius * (.23 + .22 * f) * cos(phase) * (1. - dive)
				var q:Vector3 = v.ground(p + d * (frac * e.len) + s * weave, .19)
				var head := q + UP * ((1.56 + k * .89 * sin(phase)) * (1. - dive * f))
				var turn := (head - last).normalized()
				if j == 6 and not turn.is_zero_approx():
					facing = (d + turn * .67 - UP * dive * 1.61).normalized()
				v.ribbon(last, head, .43 + .57 * f, c, .71 * a, 4, u)
				var flame := last.lerp(head, .57) + UP * (.18 + .29 * sin(j + 11. * u))
				v.ribbon(flame - turn * .73, flame + turn * .58 + UP * .64, .86 + .41 * f, FLAME, .64 * a, 3, u)
				if j % 2 == 0:
					v.item("scale", head, turn, .71 + .24 * f, BRASS.lerp(GOLD, pulse), a, .87 + k * sin(phase))
					v.puff(q + UP * .46, 1.67, RED, .54 * _lift(u), 1, u)
				last = head
			_snake_head(v, last, facing, facing.cross(UP).normalized(), 1.85, c, a)
			v.puff(last - d * .71, 1.34, FLAME, .53 * a, 3, u)
			var jet := _progress(u, .698 + .041 * k, .951 + .037 * k)
			if jet > .0 and jet < 1.:
				var spark := last + s * (.93 * jet * k) - d * (.56 * jet) + UP * (1.09 * _lift(jet))
				v.ribbon(last, spark, .31, GOLD, .74 * _lift(jet), 3, u)
				v.glow(spark, .21, FLAME, _lift(jet))

# 解宝。第一招贴着角色已经走过的路绘制，受阻时不会在墙后预演破土。
func _burrow(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var p:Vector3 = e.origin
	if e.phase == "cast":
		for k:float in SIDES:
			var h:Vector3 = e.hand if k > 0. else e.left
			var axis := _turn(d, UP, 1.43 - 1.91 * u)
			_weapon(v, "hook", h + axis * .43, axis, s * -k, 1.47, BRASS, u)
			v.ribbon(h + UP * .39, h + axis * .81, .17, SAND, u, 4, u)
	elif e.phase == "release":
		var wind := float(e.fx.get("windup", .4))
		var t := smoothstep(0., maxf(.02, wind), float(e.age))
		var dist := clampf((e.pos - p).dot(d), 0., e.len)
		var rest := maxf(0., float(e.age) - wind - (float(e.len) + e.lost_trail) * 16. / SagaUnit.CHARGE_SPEED)
		var lift := smoothstep(.0, .19, rest)
		var settle := _lift(_progress(rest, .084, .22))
		var load_blade := smoothstep(.39, .96, t)
		var a := _fade(u, .69)
		for k:float in SIDES:
			var h:Vector3 = e.hand if k > 0. else e.left
			var flank := s * k
			var point:Vector3 = v.ground(e.pos + d * (.83 + .09 * k - .28 * lift) + flank * (.91 - .29 * t), .075)
			# 以握柄为支点求压刃角，刃尖压地时柄尾也跟着手腕，不钻进土里。
			var planar := (point - h).slide(UP)
			planar += d * maxf(.0, .28 - planar.dot(d))
			var drop := h.y - point.y - .61 * (1. - t) - (.67 + .11 * k) * lift + .097 * settle
			var pitch := clampf(drop / 1.51, -.86, .97)
			var axis := planar.normalized() * sqrt(1. - pitch * pitch) - UP * pitch
			var tip := h + axis * 1.51
			point = v.ground(tip, .075)
			_weapon(v, "hook", h + axis * .53, axis, -flank, 1.96, BRASS, a)
			v.puff(point, .88 + .68 * t, EARTH, .71 * a * load_blade * (1. - lift), 1, u)
			v.ribbon(tip - axis * .34, tip, .13, GOLD, .78 * a, 0, u)
			if dist < .72:
				var heel := point - d * dist
				var curl := heel - d * .82 + s * k * (.21 + .77 * t)
				var barb := curl + UP * (.41 + 1.17 * t) - d * .34
				var brace := load_blade * a * (1. - lift) * (1. - smoothstep(.0, .72, dist))
				v.ribbon(curl, heel, .78, SAND, .76 * brace, 1, u)
				v.ribbon(curl, barb, .68, EARTH, .87 * brace, 4, u)
				v.ribbon(barb, tip + UP * .06, .35, GOLD, .81 * brace, 4, u)
				for i in 3:
					var f := _progress(t, .38 + .089 * i, .813 + .089 * i)
					var q := curl.lerp(heel, i * .29 + .096 * f) + UP * ((.47 - .085 * i) * _lift(f))
					v.item("chunk", q, d + flank * cos(i + k), .23 + .08 * i, EARTH, brace, k * (i + 3. * f))
				v.glow(point, .28, GOLD, brace)
			if dist < .018:
				continue
			_burrow_ridge(v, e, k, dist, rest, a, u)

func _burrow_ridge(v, e, k:float, dist:float, rest:float, a:float, u:float) -> void:
	var d:Vector3 = e.dir
	var flank:Vector3 = e.side * k
	var width := clampf(float(e.width) * .19, .45, .82)
	# 从起点按固定间距取土，左右刃错开。短台按宽度缩紧间距，撞墙截程时旧土脊不换位。
	var step_m := clampf(float(e.width) * .45, .63, 1.72)
	var last:Vector3 = e.origin + flank * width + UP * .074
	for j in range(ceili(dist / step_m)):
		var seed := float(e.seed) * TAU + j * 2.4 + k * 1.37
		var along := (j + .47 + .29 * sin(seed)) * step_m
		if along > dist:
			break
		var age := (dist - along) * 16. / SagaUnit.CHARGE_SPEED + rest
		var q:Vector3 = v.ground(e.origin + d * along + flank * width * (1. + .21 * cos(seed * 1.73)), .072)
		var size := (.59 + .17 * sin(seed * 2.14)) * clampf(step_m, .67, 1.)
		var turn := _progress(age, .0, .21 + .04 * sin(seed))
		var pry := _lift(turn)
		var settle := _lift(_progress(age, .21 + .04 * sin(seed), .319 + .04 * sin(seed)))
		var tilt := (.18 + .81 * pry - .143 * settle) * k
		var rise := smoothstep(.0, .048, age)
		v.ribbon(last, q, .44 + .21 * pry, SOOT, .79 * a, 4, u)
		# 主土片的一侧始终埋在沟沿，翘起后压回。细屑脱离外缘，有一次低跳。
		var plate := q + flank * size * (.16 + .28 * rise + .051 * settle) + UP * (size * (.18 * pry + .032 * settle - .03) - .045)
		var grain := d + flank * (.74 * cos(seed)) + UP * (.21 * pry)
		v.item("chunk", plate, grain, size, SOOT.lerp(EARTH, .67 + .26 * cos(seed)), a * rise, tilt)
		var f := _progress(age, .0, .18 + .054 * cos(seed))
		var bounce := _progress(age, .18 + .054 * cos(seed), .27 + .054 * cos(seed))
		if bounce < 1. and sin(seed * 1.47) > -.42:
			var slide := f + .16 * bounce
			var height := (.31 + .14 * sin(seed)) * _lift(f) + .067 * _lift(bounce)
			# 只沿已通过的沟沿向外滑；停在坡面时按实际落点高度回弹。
			var back := minf(.25 * slide, along)
			var chip:Vector3 = v.ground(q + flank * width * (.19 + .89 * slide) - d * back, .071 + height)
			v.item("chunk", chip, flank + d * sin(seed) + UP * (.5 - f), size * .41, EARTH.lerp(SAND, .69), a * (1. - bounce), seed + k * slide * 6.7)
		elif turn < 1.:
			v.puff(plate + UP * (.16 + .13 * pry), .73 + .86 * turn, SAND, .66 * a * (1. - turn), 1, turn)
		last = q
	var foot:Vector3 = e.pos + flank * width + UP * .074
	v.ribbon(last, foot, .41, SOOT, .79 * a, 4, u)

func _sandstorm(v, e, u:float) -> void:
	var p:Vector3 = e.pos
	var s:Vector3 = e.side
	var d:Vector3 = e.dir
	if e.phase == "cast":
		for k:float in SIDES:
			var ray := _turn(d, s, k * PI * .5 + 2.37 * u)
			var point := p + ray * (1.37 + .61 * u) + UP * .23
			v.ribbon(point - ray.cross(UP) * 1.34, point, .74, SAND, .61 * u, 1, u)
			v.item("hook", point, (ray.cross(UP) - UP * .27).normalized(), 1.37, BRASS, u, k)
			v.puff(point + UP * (.61 * u), .81, EARTH, .56 * u, 1, u)
	elif e.phase == "release":
		var time:float = e.age
		var interval := maxf(.08, float(e.fx.get("tick", .5)))
		var beat := fmod(time / interval, 1.)
		var gust := _lift(_progress(beat, .0, .83)) if time >= interval else .0
		var spin := time * 4.69 + float(e.seed) * TAU
		var r:float = e.r
		var spread := .27 + .73 * smoothstep(.0, .31, time)
		var a := smoothstep(.0, .37, float(e.duration) - time)
		for i in 2:
			var theta := spin + PI * i
			var ray:Vector3 = v.axis(theta)
			var tangent := ray.cross(UP)
			var height := .61 + 1.36 * i + .31 * sin(theta * 2.) + (.14 + .16 * i) * gust
			var tip:Vector3 = v.ground(p + ray * (r * spread * (.87 - .23 * i)), height)
			var axis := (tangent + ray * .59 - UP * .31).normalized()
			_weapon(v, "hook", tip - axis * .43, axis, ray, 2.23, BRASS, a)
			v.ribbon(tip - axis * .41, tip + axis * .62, .19, GOLD, .91 * a, 0, u)
			v.puff(tip + ray * .39, 1.59, EARTH, .66 * a, 1, u)
			var last := tip
			for j in 4:
				var f := .25 * (j + 1)
				var n:Vector3 = v.axis(theta - f * (2.21 + .261 * gust))
				var radius := r * spread * (.87 - .23 * i - (.19 + .072 * gust) * f)
				var q:Vector3 = v.ground(p + n * radius, height + f * (1.27 - .93 * i))
				v.ribbon(last, q, 1.93 - .59 * f, SAND if i == 0 else EARTH, (.78 - .23 * f) * a, 1, u)
				if j % 2 == 0:
					v.ribbon(q, q - n * 1.18 + UP * 1.09, 1.21, SAND, .64 * a, 4, fmod(time, 1.))
					v.ribbon(last - UP * .29, q + UP * .41, .23, GOLD, .39 * a, 4, u)
				last = q
		for j in 6:
			var t := fmod(.619 * j + time * 1.17, 1.)
			var inward := smoothstep(.21, .92, t)
			var n:Vector3 = v.axis(spin + 2.4 * j + inward * 1.63)
			var hop := _progress(t, .0, .79)
			var bounce := _progress(t, .79, 1.)
			var height := (.17 + (2.19 + .42 * cos(j * 1.71) + .41 * gust) * _lift(hop) + .168 * _lift(bounce))
			var grit:Vector3 = v.ground(p + n * r * spread * (.75 - .61 * inward + .053 * bounce - .12 * gust * _lift(hop)), height)
			if bounce > .0:
				v.puff(grit - UP * .07, .34 + .42 * bounce, SAND, .54 * a * _lift(bounce), 1, bounce)
			v.item("chunk", grit, n + UP * (.61 - hop), .27 + .15 * cos(4.31 * j), EARTH.lerp(SAND, _lift(hop)), a * smoothstep(.0, .14, t) * _fade(bounce), spin + j + 1.8 * inward)

func _stinger(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var s:Vector3 = e.side
	var d:Vector3 = e.dir
	var a := _fade(u, .61)
	var scale := .64 if e.studio else .87
	var last:Vector3 = e.hand
	var axis := d
	for j in 5:
		var lag := maxf(.0, u - .025 * j)
		var flick := smoothstep(.07, .389, lag) - .77 * smoothstep(.431, .883, lag)
		axis = _turn(d, UP, 2.21 - j * (.48 + .169 * flick))
		var next := last + (axis * (.34 - .021 * j) + s * .026) * scale
		v.item("scale", last.lerp(next, .5), axis, (.47 - .034 * j) * scale, INDIGO.lerp(LILAC, .32 * flick), a, .74 + j * .11)
		v.ribbon(last, next, .22 * scale, INDIGO, .93 * a, 6, u)
		last = next
	var tip := last + axis * (.56 * scale)
	v.item("needle", last + axis * (.29 * scale), axis, .73 * scale, LILAC, a)
	var fall := _progress(u, .43, .971)
	var thread := smoothstep(.23, .72, fall)
	var drop := tip + (d * (.117 * fall) - UP * (.84 * fall * fall)) * scale
	v.glow(drop, (.17 + .106 * _lift(u)) * scale, LILAC, a, 1.15)
	v.ribbon(tip, drop, (.124 - .091 * thread) * scale, INDIGO, a * (1. - thread), 2, u)
	if e.trigger == "slow":
		var ankle:Vector3 = e.target + UP * .13
		# 只在减速事件被确认时绕踝一周，针尖的视觉滴液不产生第二次命中。
		var bead := ankle + _turn(s, d, 5.73 * u) * .274 + UP * (.47 * u)
		var tail := ankle + _turn(s, d, 5.73 * u - 1.18) * .279 + UP * (.32 * u)
		v.ribbon(tail, bead, .196, INDIGO, a, 6, u)
		v.glow(bead, .17, LILAC, a)
	elif e.trigger == "on_hit":
		# 本次只结算附伤，针口留一滴毒液，不缠踝冒充减速。
		var strike:Vector3 = e.target + UP * e.aim_height
		var drip := strike - d * (.24 * u) - UP * (.57 * u * u)
		v.ribbon(strike, drip, .107, INDIGO, a, 2, u)
		v.glow(drip, .17, LILAC, a)

func _earth_dragon(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var root:Vector3 = e.origin
	var ridge := .235 if e.studio else 1.
	if e.phase == "cast":
		for k:float in SIDES:
			var anchor:Vector3 = v.ground(root + s * k * .84 + d * .43, .043)
			var curve := anchor + UP * (1.47 * (1. - u * u) + .41) + d * (.74 * u)
			if e.studio:
				anchor = root + s * k * .237 + d * .68
				curve = anchor + UP * (.217 + .79 * (1. - u)) + d * (.39 * u)
			v.item("hook", curve, (d * u - UP).normalized(), 1.62 * ridge, BRASS, u, k)
			for j in 3:
				var chip := anchor + (s * k * (.17 * j) + d * (.43 * j) + UP * (.17 + .57 * u * u)) * ridge
				v.item("chunk", chip, s, (.42 - .061 * j) * ridge, EARTH, u, 3.5 * u + j)
			v.ribbon(anchor, curve, .41 * ridge, GOLD, u, 4, u)
	elif e.phase == "release":
		var a := _fade(u, .59)
		var last := root + UP * .07
		if e.studio:
			last += d * .34
		for j in 8:
			var f := (j + 1.) / 8.
			var k := 1. if j % 2 == 0 else -1.
			var along := .167 + .833 * f if e.studio else f
			var ground:Vector3 = v.ground(root + d * (e.len * along) + s * ((.41 + .27 * cos(j * 3.62)) * k * ridge), .085)
			# 裂缝首帧即铺满实际判定线。齿脊沿线依次拱起，近端先翻倒归土。
			var t := _progress(u, .183 * f, .72 + .26 * f)
			var rise := _lift(.5 * _progress(t, .0, .22))
			var fall := smoothstep(.34, .88, t)
			var rock := _lift(_progress(t, .18, .37))
			var angle := .31 + rise * (.79 + .24 * sin(j * 4.)) + .17 * rock - fall * .68
			var axis := (_turn(d, UP, angle) + s * (.42 * k + .57 * k * fall)).normalized()
			var size := (1.47 + f * .97 + .48 * sin(j * 3.46)) * (.34 + .66 * rise) * ridge
			var spine := ground + axis * ((.38 - .21 * fall) * size) - UP * (.18 * fall * ridge)
			var chord := ground - last
			var root_axis := chord.normalized()
			var flank := UP.cross(root_axis).normalized()
			var mound := Basis(flank * (1.67 + .69 * rise), root_axis.cross(flank) * (1.42 + 1.57 * rise), chord * 1.27)
			if e.studio:
				mound.x *= .186
				mound.y *= .115
			v.prop("chunk", last.lerp(ground, .51) - UP * .04, mound, SOOT, _fade(t, .63))
			v.ribbon(last + UP * (.17 * ridge), ground + UP * (.24 * ridge), .87 * ridge, EARTH, .86 * a, 1, u)
			v.ribbon(ground, spine - s * k * (.24 * ridge), .29 * ridge, FLAME, .68 * _fade(t, .28), 3, u)
			v.item("chunk", spine, axis, size, EARTH, _fade(t, .78), k * (.27 + fall))
			v.item("scale", spine + axis * (.31 * size), axis, size * .58, BRASS, _fade(t, .68), k * 1.26)
			if t > .0 and t < 1.:
				var offset := (s * k * (1.23 + .36 * f) + d * (.58 - .42 * f)) * ridge
				var hop := _lift(_progress(t, .0, .64)) + .18 * _lift(_progress(t, .64, .91))
				var chip := (.36 + .13 * f) * ridge
				var fragment:Vector3 = v.ground(ground + offset * _lift(t * .5), chip * .36)
				fragment.y += (1.67 + .57 * f) * hop * ridge
				v.item("stone", fragment, s, chip, SAND, _fade(t, .79), 7.38 * _lift(t * .5) * k)
			v.puff(ground + UP * (.31 * ridge), (2.09 + .46 * f) * ridge, SAND, .71 * _fade(t, .37), 1, u)
			last = ground
		for k:float in SIDES:
			var thrust := smoothstep(.127 + .022 * k, .346 + .022 * k, u)
			var recoil := _lift(_progress(u, .346 + .022 * k, .497 + .022 * k))
			var close := smoothstep(.48, .94, u)
			var axis := (_turn(d, UP, .32 + 1.08 * thrust + .18 * recoil - .52 * close) - s * k * (.14 * thrust)).normalized()
			var socket:Vector3 = v.ground(e.end - d * 1.31 + s * k * .91, .061)
			var tip := socket + axis * (-1.28 + 3.05 * thrust - 2.36 * close)
			if e.studio:
				# 双镰沿石脊前后错开，碎石只翻到膝边，镰尖给手里的长枪让路。
				thrust = smoothstep(.0, .24, u)
				tip = e.end - d * (.17 + .141 * k) + s * k * (.26 - .092 * thrust) + UP * (.218 + .411 * thrust)
				axis = _turn(d, UP, .29 + (1.27 + .133 * k) * thrust)
				socket = tip - (d * 1.89 + UP * 1.09) * ridge
			_weapon(v, "hook", tip, axis, -s * k, 3.79 * ridge, GOLD, a)
			v.ribbon(socket, tip + axis * (1.71 * ridge), .39 * ridge, GOLD, .74 * _fade(u, .29), 0, u)

# 朱武。以点、斗柄、八卦和算筹分别指示单体、换位、护身以及雷击阵心。
func _pressure_point(v, e, u:float) -> void:
	if e.phase != "passive":
		return
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var start:Vector3 = e.hand + d * .24
	var hit:bool = e.trigger in ["on_hit", "lifesteal"]
	var at:Vector3 = e.target + UP * e.aim_height if hit else start + d * .64 + UP * .16
	var close := smoothstep(.07, .61, u)
	var a := _fade(u, .38)
	for i in 3:
		var ray := _turn(s, UP, i * TAU / 3. + .45 * close)
		var knot := at + ray * (.61 - .54 * close)
		v.glow(knot, .26, MINT, a, 1.21)
		v.ribbon(knot + ray * .27, at, .13, JADE, a, 6, u)
	v.item("needle", at - d * (.46 - .42 * close), d, 1.17, STEEL, a)
	if e.trigger == "lifesteal":
		var t := smoothstep(.23, .94, u)
		var turn := at.lerp(start, .54) + UP * .43 - s * .31
		var bead := at.lerp(turn, minf(1., t * 2.)).lerp(start, maxf(0., t * 2. - 1.))
		v.ribbon(at, bead if t < .5 else turn, .17, JADE, .78 * a, 4, u)
		if t > .5:
			v.ribbon(turn, bead, .087, MINT, .81 * a, 4, u)
		v.glow(bead, .29, MINT, _lift(t))

const DIPPER := [
	Vector2(0., 0.), Vector2(.17, .096), Vector2(.35, .079), Vector2(.55, .23),
	Vector2(.59, -.063), Vector2(.91, -.176), Vector2(1., .0)
]

func _dipper_step(v, e, u:float) -> void:
	var origin:Vector3 = e.origin
	var land:Vector3 = e.target
	var s:Vector3 = e.side
	var d:Vector3 = e.dir
	var dist := clampf(origin.distance_to(land), 1.78, 9.4)
	if e.phase == "cast":
		var last := origin + UP * .17
		for j in 7:
			var coord:Vector2 = DIPPER[j]
			var p := origin + d * ((coord.x - .5) * 1.84) + s * (coord.y * 2.78) + UP * .17
			var a := smoothstep(.054 * j, .44 + .054 * j, u)
			v.glow(p, .17, FROST, a)
			if j > 0:
				v.line(last, p, .053, STEEL, .83 * a)
			last = p
		v.item("fan", e.left + d * .31, d, .87, STEEL, u, .36 * u)
	elif e.phase == "release":
		var last := origin
		var hub := land
		for j in 7:
			var coord:Vector2 = DIPPER[j]
			var a := _fade(_progress(u, j * .039, .51 + .073 * j), .21)
			var p:Vector3 = v.ground(origin.lerp(land, coord.x) + s * (coord.y * dist), .18)
			if j == 3:
				hub = p
			if j > 0:
				v.ribbon(last, p, .109, FROST, .87 * a, 6, u)
			v.glow(p, .34 if j < 6 else .58, IVORY, a, 1.47)
			v.puff(p + UP * .09, .79 if j < 6 else 1.29, FROST, .84 * a, 0, u)
			last = p
		v.ribbon(hub, last, .11, FROST, .78 * _fade(u * 1.36), 6, u)
		var settle := smoothstep(.17, .78, u)
		for j in 4:
			var ray := _turn(d, s, j * PI * .5 + settle * .78)
			var corner:Vector3 = land + ray * e.r * (.87 - .62 * settle) + UP * .17
			var fold := corner - ray * .32 + ray.cross(UP) * .51
			v.item("paper", corner, (fold - corner).normalized(), .69, GOLD, _fade(u, .69), .69 * u)
			v.ribbon(fold, land + UP * .21, .23, FROST, .78 * _fade(u, .59), 0, u)
		v.puff(land + UP * .37, 1.61, FROST, .73 * _fade(u * 2.78), 4, u)

func _eight_gates(v, e, u:float) -> void:
	var foot:Vector3 = e.pos
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var close_up:bool = e.studio
	var paper := .41 if close_up else 1.
	var fan:Vector3 = e.left + d * (.32 * paper)
	if e.phase == "cast":
		for i in 4:
			var ray := _turn(d, s, i * PI * .5 + .78 * u)
			var p := foot + ray * ((.46 + u) * (.63 if close_up else 1.)) + UP * .22
			var tangent := ray.cross(UP)
			v.item("paper", p, ray, .72 * paper, GOLD, u, .35 * u)
			v.line(p - tangent * (.44 * paper), p + tangent * (.44 * paper), .081 * paper, IVORY, u)
		v.item("fan", fan, d, .89 * paper, BRASS, u, -u * .43)
	elif e.phase == "release":
		var a := _fade(u, .72)
		var close := smoothstep(.51, .94, u)
		v.item("fan", fan, d, .89 * paper, BRASS, _fade(u * 2.), -.43 - u)
		for j in 8:
			var t := smoothstep(.015 * j, .17 + .015 * j, u)
			var n := _turn(d, s, PI * .25 * j + .37 * (1. - t))
			var sideway := n.cross(UP)
			var radial := n * (1.93 - .83 * close)
			var axis := _turn(n, UP, PI * .5 * t)
			var pole := foot + radial + axis * .84
			var across := axis.cross(sideway).normalized()
			var frame := Basis(sideway * 1.54, across * 1.46, axis * 1.79)
			if close_up:
				# 倒旗先从内圈翻起，立稳才到八方。旗脚彼此接成一圈护罡。
				radial = n * (.66 + .38 * t - .23 * close)
				var socket := foot + radial + UP * .145
				pole = socket + axis * .274
				frame = frame.scaled(Vector3(.306, .306, .306))
				var next := foot + radial.rotated(UP, -PI * .25) + UP * .145
				v.ribbon(socket, next, .035, GOLD, .73 * a * t, 6, u)
				v.glow(socket, .082, GOLD, a * t, .77)
			v.prop("banner", pole, frame, BRASS, a * t)
			# 三爻分别按位取阴阳，八个门面互不重复。
			for i in 3:
				var bar := foot + radial * 1.13 + UP * (.18 + (.52 + .26 * i) * t)
				var width := .51 - .18 * close
				var gap := .069
				if close_up:
					# 爻线展开在旗面下沿和护罡之间，留出旗心的菱纹。
					bar = foot + radial * 1.04 + sideway * .147 + UP * (.18 + (.023 + .048 * i) * t)
					width = .119 - .025 * close
					gap = .021
				if (j & (1 << i)) != 0:
					v.line(bar - sideway * width, bar + sideway * width, .012 if close_up else .054, GOLD, a * t)
				else:
					for k:float in SIDES:
						v.line(bar + sideway * (gap * k), bar + sideway * (width * k), .012 if close_up else .053, MINT, a * t)

func _thunder_engine(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var p:Vector3 = e.target
	var r:float = e.r
	if e.phase == "cast":
		var fan:Vector3 = e.hand + d * .36
		v.item("fan", fan, d, 1.22, IVORY, u, -u * .87)
		for i in 6:
			var ray := _turn(d, s, i * PI / 3. + (1. - u) * 1.21)
			var t := smoothstep(.0, .48 + i * .076, u)
			var target := p + ray * (.67 * r) + UP * .13
			var rod := fan.lerp(target, t) + UP * (1.71 * _lift(t))
			v.item("club", rod, (ray + UP * (1. - t)).normalized(), 1.14, BRASS, t, 2.47 * t)
			v.ribbon(rod - ray * .46, rod + ray * .46, .15, GOLD, t, 0, u)
	elif e.phase == "release":
		var fall := smoothstep(.23, .84, u)
		var a := _fade(u, .59)
		var flash := _fade(_progress(u, .0, .42), .04)
		var hub := p + UP * (.31 + .57 * _lift(u))
		# 同模数十二齿铜轮，错开半齿以同样的转速反向卸力。
		for k:float in SIDES:
			var radius := 1.37
			var theta := k * (u + fall * 1.57) * 1.49 + (PI / 12. if k < 0. else 0.)
			var center := hub + s * (.91 * radius * k) - UP * .12
			var z := _turn(d, s, theta)
			var x := UP.cross(z)
			var basis := Basis(x * (radius * 2.), UP * .82, z * (radius * 2.))
			v.prop("gear", center, basis, BRASS, a)
			v.glow(center + UP * .19, .46, LILAC, a)
			v.ribbon(center, hub, .21, LILAC, a, 5, u)
		for j in 6:
			var ray := _turn(d, s, j * PI / 3.)
			var t := _progress(u, .14, .78 + .034 * j)
			var q:Vector3 = v.ground(p + ray * r * (.67 - .31 * sin(PI * t) + .24 * t), .13)
			var rod := q + UP * (_lift(t) * (1.71 + .41 * sin(j)))
			var axis := _turn(ray, UP, 7.32 * t)
			v.item("club", rod, axis, 1.14, BRASS, _fade(t, .64), j * .74)
			v.ribbon(rod - axis * .51, rod + axis * .51, .184, GOLD, a, 6, u)
			v.ribbon(hub, rod, .34, LILAC, .93 * flash, 5, u)
			v.item("coin", rod + axis * (.62 + t * .39), ray, .42, GOLD, _fade(t, .6), j + t * 9.82)
		if flash > .01:
			var last := p + UP * 7.69 - d * 1.41
			for i in 5:
				var t := (i + 1.) / 5.
				var q := hub + UP * (7.33 * (1. - t)) + (s * sin(4.17 * i + 9.71 * u) - d * .47) * (1. - t) * 1.61
				v.ribbon(last, q, .79 - .27 * t, LILAC, flash, 5, u)
				v.line(last, q, .052, IVORY, .81 * flash, 1.44)
				if i == 2:
					for k:float in SIDES:
						v.ribbon(q, hub + s * (1.43 * k), .46, FROST, .91 * flash, 5, u)
				last = q
			v.puff(hub, 2.04, IVORY, .76 * flash, 5, u)
