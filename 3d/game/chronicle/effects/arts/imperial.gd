extends RefCounted
## 官军共用判定，各按出阵者的兵器与表演分拍。落箭、扫出的土和军阵留在结算地，
## 握处、甲衣与鼓掌的反光跟随人物。被动只在收到授予事件时显现。

const BOOK := {
	"guan_barrage": [3.0, "三将分用九宫箭列、扇射和交叉斜射，箭杆入土震颤并留下余烬"],
	"guan_charge": [.93, "高俅扬令列旗分尘，栾廷玉以双棒错臂压出两股土浪"],
	"guan_valor": [.86, "高俅玉牌垂下金穗，栾廷玉两腕分别扣紧铁箍"],
	"guan_rally": [1.58, "腰鼓两拍催动绛旗次第展开，金线沿旗面挑动向外传令"],
	"luan_smash": [.91, "双铁棒分走上下两道，重头卷尘扫地，横飞石块落地翻滚"],
	"guan_fury": [1.31, "栾廷玉挣断铁链，童贯翻印收令，朱红气流分循双臂和胸襟"],
	"jd_lance": [.95, "六将分用平枪、拖枪、双鞭、挑枪、腰刀与大刀，各按刃势扬起碎屑"],
	"jd_valor": [.91, "十节度、童贯和闻达各以兵器、冠饰或印绶显现宿将之威"],
	"jd_charge": [.98, "三骑分用平枪分风、回刀侧滑和俯枪犁地，尘墙与土沟各循枪势展开"],
	"tong_drums": [1.65, "两翼架鼓的鼓槌绕柄起落，两道声浪先后荡向四方军铃，吊钱滞后回摆"],
}

# 逐槽清单，供共享技能按角色展开。字段和战斗表保持相同的 key。
const SLOT_NOTES := {
	"gao_qiu": {
		"guan_barrage": "举玉令点定九宫，三排令箭直钉入土，箭尾红绸在余烬上翻动",
		"guan_charge": "令牌前指，两列绛旗向侧后翻卷，马蹄掀起八字尘道",
		"guan_valor": "玉令映出两缕金穗，玉坠随抬腕回摆收住",
		"guan_rally": "左掌击鼓，两拍间绛旗由近及远立起，绸尾沿阵缘展开",
	},
	"luan_tingyu": {
		"luan_smash": "双棒一高一低拧身横扫，低棒卷起土脊，石块沿切线翻滚",
		"guan_charge": "步战错臂压棒破阵，交锋火星迸出，两股尘浪向侧后分开",
		"guan_valor": "两腕的黑铁环交替扣紧，扣缝各迸出一缕铜色火星",
		"guan_fury": "双臂撑断横锁，断环旋落，赤流沿两腕回收到胸口",
	},
	"wang_huan": {
		"jd_lance": "红缨平枪稳腰横摆，银锋切风留下一道长痕，白翎随尾流翻飞",
		"jd_valor": "枪头红缨向护手收拢，白翎斜展后顺缨回落",
	},
	"xu_jing": {
		"jd_lance": "反向压枪，枪尖由高到低刨出弯沟，沿沟翻起铜鳞和砂土",
		"jd_valor": "三层铜鳞自下而上叠合，铆钉位置依次闪亮",
	},
	"wang_wende": {
		"jd_charge": "平枪自前手送出，银锋分开两道弧风，黄尘沿两翼向后逐段翻起",
		"jd_valor": "骑枪两道束带先后勒紧，短缨向马背一侧飘起",
	},
	"mei_zhan": {
		"jd_lance": "双钢鞭交剪开合，碰头处爆出铜星，鞭梢抖出两道短促余震",
		"jd_valor": "双手钢鞭并立，节节高光从握处跃至鞭尖",
	},
	"zhang_kai": {
		"guan_barrage": "弓身仰展，扇面羽箭错排插地，断翎被热风托起后飘落",
		"jd_valor": "三支雉翎随弓手抬腕依次张开，翎尖并回弓侧",
	},
	"yang_wen": {
		"jd_lance": "低位长枪向上挑穿尘幕，大小石片翻过枪背后依次落地",
		"jd_valor": "长枪挑带绕过前臂，枪尾铜坠在回腕时向下摆定",
	},
	"li_congji": {
		"jd_charge": "拔刀掠过鞍前，银白刃风切开侧滑蹄痕，珠坠荡回腕后",
		"jd_valor": "珠串沿持刀腕滑落，刀背接住珠光后逐点熄灭",
	},
	"xiang_yuanzhen": {
		"guan_barrage": "侧弓疾放，两翼长箭斜交成五对，灰烬和碎石沿中线交错飞起",
		"jd_valor": "一对羽箭交错贴弓，箭镞移过弓把时擦出冷光",
	},
	"jing_zhong": {
		"jd_lance": "反手抽腰刀从低位抹起，护甲碎片顺刃带出一溜火星",
		"jd_valor": "腰刀沿臂上提，三枚护腕甲叶侧翻锁住刀柄",
	},
	"duan_pengju": {
		"jd_charge": "骑枪斜压入土，枪缨随杆回弹，碎石从叉形土沟两边交错崩起",
		"jd_valor": "盔缨向后急摆，两片赤褐颊甲落下相扣",
	},
	"tong_guan": {
		"tong_drums": "腰鼓领拍，架鼓槌头绕柄回弹，两重金浪传到四方，军铃与吊钱错拍回摆",
		"guan_fury": "高举官印翻落，朱砂印痕压上胸襟，两条红绶贴身倒卷",
		"jd_valor": "铜印沿袖口徐落，两道印绶分向垂下再合拢",
	},
	"wen_da": {
		"jd_lance": "大刀从肩上斜劈至地，刃口划开长沟，大片石屑向两岸翻起",
		"jd_valor": "大刀虚影立于身侧，金色刃线从刀根推到刀尖",
	},
}

const Steel = preload("res://chronicle/effects/arts/steel_contacts.gd")
const UP := Vector3.UP
const GILT := Color("f6bc56")
const JADE := Color("b8e4c9")
const SCARLET := Color("d44729")
const WINE := Color("952d2a")
const SILVER := Color("d9edfa")
const PEARL := Color("fff1c8")
const BLUE_STEEL := Color("82aabd")
const COPPER := Color("cf8651")
const DUST := Color("bd9365")
const SOIL := Color("926542")
const SPARK := Color("ff7832")

# 演武台的左右翼与前沿按开场的二十八度摆放，转动镜头时整套陈设仍固定在台上。
const WING := Vector3(.883, .0, -.469)
const APRON := Vector3(.469, .0, .883)

func draw(v, e, u: float) -> void:
	if e.phase == "passive":
		if e.id == "jd_valor" or e.id == "guan_valor":
			_valor(v, e, u)
		return
	if e.phase != "cast" and e.phase != "release":
		return
	var ready: bool = e.phase == "cast"
	if not e.studio:
		if ready and (e.id == "guan_charge" or e.id == "jd_charge" or e.id == "luan_smash" or e.id == "jd_lance"):
			_pressure(v, e, u)
		elif not ready and e.age < .5 and not e.points.is_empty():
			_contacts(v, e)
	match e.id:
		"guan_barrage":
			_barrage(v, e, u, ready)
		"guan_rally":
			_war_beat(v, e, u, ready)
		"tong_drums":
			_marshal(v, e, u, ready)
		"luan_smash":
			_iron_wheel(v, e, u, ready)
		"guan_fury":
			if e.hero == "tong_guan":
				_red_seal(v, e, u, ready)
			else:
				_broken_chain(v, e, u, ready)
		"guan_charge":
			if e.hero == "luan_tingyu":
				_cross_guard(v, e, u, ready)
			else:
				_vanguard(v, e, u, ready)
		"jd_charge":
			match e.hero:
				"li_congji": _saddle_cut(v, e, u, ready)
				"duan_pengju": _plunge(v, e, u, ready)
				_: _level_charge(v, e, u, ready)
		"jd_lance":
			match e.hero:
				"xu_jing": _furrow(v, e, u, ready)
				"mei_zhan": _twin_whips(v, e, u, ready)
				"yang_wen": _rising_point(v, e, u, ready)
				"jing_zhong": _back_cut(v, e, u, ready)
				"wen_da": _great_blade(v, e, u, ready)
				_: _veteran(v, e, u, ready)

# 官军的两类“冲阵”实为原地发力。压住阵缘的脚印和横扫扬尘都在真实半径以内，
# 不在马头前画出不存在的冲锋路线；刀锋和蹄铁的预兆分别沿切向和径向出现。
func _pressure(v, e, u: float) -> void:
	if u < .27 or e.r < .32:
		return
	var stomp: bool = e.id == "jd_charge" or (e.id == "guan_charge" and e.hero != "luan_tingyu")
	var tight := _ease((u - .27) / .73)
	var a := .74 * smoothstep(.27, .8, u)
	for i in 6:
		var spoke := _dir(e, i * TAU / 6. + (.0 if stomp else .46 * (1. - tight)))
		var edge: Vector3 = v.ground(e.origin + spoke * e.r * .94, .085)
		var side := spoke.cross(UP)
		if stomp:
			var heel := edge - spoke * (.24 + .49 * tight)
			v.ribbon(heel, edge, .21, DUST, a, 4, u)
			v.line(edge - side * .16, edge + side * .16, .077, COPPER, a, 1.01)
		else:
			var cap := side * (.29 + .38 * tight)
			v.ribbon(edge - cap, edge + cap, .21, SOIL, a, 1, u)
			v.line(edge, edge + cap + UP * .11, .057, GILT if e.id == "luan_smash" else SILVER, a, 1.16)

func _contacts(v, e) -> void:
	var t: float = e.age / .46
	for i in mini(5, e.points.size()):
		var foot: Vector3 = e.points[i]
		var hit := Steel.chest(e, i)
		var out := Steel.outward(e, i)
		var sweep := out.cross(UP)
		var s := 1. if i % 2 == 0 else -1.
		match e.id:
			"guan_barrage":
				# 令箭的火星在实际挨箭处燃起，余烬落地，并不产生新的地面火圈。
				var force: Vector3 = out * .33 + e.dir * .32
				if e.hero == "xiang_yuanzhen":
					force = e.side * .63 * s - e.dir * .21
				elif e.hero == "zhang_kai":
					force = e.dir * .52 + e.side * .41 * s
				Steel.cut(v, hit, force - UP, 1.13, .18, PEARL, t * 2.47)
				Steel.cinder(v, hit, force, SPARK, t)
			"guan_charge", "jd_charge":
				if e.hero == "luan_tingyu":
					Steel.cut(v, hit, out + sweep * .61 * s, 1.31, .29, COPPER, t * 1.94)
					v.burst(hit, out, 1.14, SPARK, t * 1.43, 2)
				else:
					var rear := sweep if e.hero == "li_congji" else out
					Steel.skid(v, foot, rear * 1.13, DUST, t)
					Steel.chip(v, "chunk", foot, rear * 1.22, .48 + .09 * s, .25, SOIL, t)
			"luan_smash":
				Steel.cut(v, hit.lerp(foot, .32), sweep - UP * .21, 1.46, .33, COPPER, t * 1.71)
				Steel.skid(v, foot, sweep * 1.21, DUST, t)
			"jd_lance":
				# 共用一套判定。受力方向与各自刃势一致，击飞的是物件，不移动受击单位。
				match e.hero:
					"mei_zhan":
						Steel.cut(v, hit, sweep + UP * .46, 1.04, .21, GILT, t * 2.07)
						Steel.cut(v, hit, -sweep + UP * .46, 1.04, .21, COPPER, (t - .11) * 2.07)
					"xu_jing":
						Steel.skid(v, foot, sweep * 1.39, SOIL, t)
						Steel.chip(v, "scale", hit.lerp(foot, .47), sweep * .92, .47, .34, COPPER, t)
					"yang_wen":
						Steel.cut(v, hit, sweep * .67 + UP, 1.31, .24, GILT, t * 1.97)
						Steel.chip(v, "chunk", foot, out * .76, .93, .29, DUST, t)
					"jing_zhong":
						Steel.cut(v, hit, -sweep + UP * .39, 1.28, .18, SILVER, t * 2.08)
						v.burst(hit, -sweep, .81, SPARK, t, 2)
					"wen_da":
						Steel.cut(v, hit, -UP - sweep * .39, 1.77, .34, COPPER, t * 1.54)
						Steel.chip(v, "chunk", foot, out * 1.33, .63, .41, SOIL, t)
					_:
						Steel.cut(v, hit, -sweep, 1.53, .2, SILVER, t * 1.96)
						Steel.chip(v, "scale", hit, -sweep, .48, .31, BLUE_STEEL, t)
			"guan_rally", "tong_drums":
				if foot.distance_squared_to(e.origin) < .05:
					continue
				var mark := hit + sweep * .41 * s
				if e.id == "guan_rally":
					v.ribbon(mark - UP * .39, mark + UP * .58 * _ease(t), .19, JADE, _fade(t), 6, t)
					v.item("leaf", mark + UP * .59 * _ease(t), UP + sweep * s, .47, JADE, _fade(t), t * 5.3)
				else:
					var pulse := _beat(e.age)
					v.item("coin", mark + UP * pulse * .24, out, .31, GILT, _fade(t), 4.12 * t)
					v.glow(mark, .22 + .14 * pulse, JADE, pulse, 1.16)

func _dir(e, angle: float) -> Vector3:
	return e.dir * cos(angle) + e.side * sin(angle)

func _ease(t: float) -> float:
	var left := 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - left * left * left

func _fade(t: float, start: float = .54) -> float:
	return 1.0 - smoothstep(start, 1.0, t)

func _pole(e) -> Vector3:
	# 长兵双手承杆，模型切档或手部挂点重合时才退到面向。
	var gap: Vector3 = e.left - e.hand
	return gap.normalized() if gap.length_squared() > .008 else e.dir

func _tassel(v, root: Vector3, wind: Vector3, t: float, a: float, col: Color) -> void:
	var mid := root + wind * .44 - UP * .13
	var tail := root + wind + UP * (.16 * sin(t * TAU) - .29)
	v.ribbon(root, mid, .215, col, a, 6, t)
	v.ribbon(mid, tail, .16, col, a * .84, 6, t)
	v.glow(root, .23, PEARL, a, .81)

func _banner(v, foot: Vector3, mast: Vector3, wind: Vector3, height: float, opacity: float) -> void:
	# 旗面向局部 +X 展开，投影到杆身法平面上，近竖直时也不会因换轴翻面。
	var cloth := wind.slide(mast).normalized()
	var frame := Basis(cloth, mast.cross(cloth), mast)
	v.prop("banner", foot + mast * height * .5, frame.scaled(Vector3.ONE * height), SCARLET, opacity)

# 箭身原径只有全长的 1.8%，远景正低于一像素。加粗横截面，保持箭镞与入土点重合。
func _arrow(v, point: Vector3, axis: Vector3, size: float, col: Color, a: float, twist: float, shine: float = 1.0) -> void:
	var rib := UP.cross(axis).normalized().rotated(axis, twist)
	var thick := size * 1.51
	var frame := Basis(rib * thick, axis.cross(rib) * thick, axis * size)
	v.prop("arrow", point - axis * size * .5, frame, col, a)
	if shine > .0:
		var edge := point + rib * (thick * .009)
		v.line(edge - axis * (size * .18), edge - axis * (size * .87), .042, col, a * shine * .84, .51)

# 演武台上箭簇落在左前一块空地。共用战场的九宫、错排和两翼斜射次序。
func _studio_nock(v, e, u: float, ready: bool, ranks: bool, crossfire: bool, a: float) -> void:
	var palm: Vector3 = e.hand if ranks else e.left
	if not ready:
		var snap := minf(1., float(e.age) / .23)
		v.glow(palm, .214 - .12 * snap, JADE if ranks else SILVER, 1. - snap)
		if not ranks:
			v.ribbon(palm, palm + e.dir * (.36 + snap * .42) + UP * (.17 if crossfire else .29), .061, SILVER, 1. - snap, 4, snap)
		return
	if ranks:
		var tip: Vector3 = palm + e.dir * .133 + UP * .106
		v.item("tablet", tip, UP + e.dir * .27, .253, JADE, a * .66, .4)
		v.ribbon(tip, tip - UP * .31 + WING * (.12 * u), .061, SCARLET, a, 6, u)
		v.glow(tip, .173, JADE, a * .68, .89)
	else:
		var bow: Vector3 = (UP + e.side * (.31 if crossfire else -.32) - e.dir * .4).normalized()
		for s: float in [-1., 1.]:
			v.line(e.hand, palm + bow * (.51 * s), .011, SILVER, a * .67)
		v.line(e.hand, palm, .024, PEARL, a)
		if crossfire:
			v.ribbon(palm, palm + e.dir * .57 + UP * .19, .073, BLUE_STEEL, a, 4, u)
		else:
			for i in 3:
				v.item("feather", e.hand - e.dir * .17, e.side * (i - 1) - e.dir + UP * u, .223, COPPER, a, u)

func _studio_arrow(v, e, u: float, ready: bool, i: int, offset: Vector3, shaft: Vector3,
		dye: Color, sec: float, scatter: float, a: float, ranks: bool, crossfire: bool) -> void:
	var flank := 1. if i % 2 == 0 else -1.
	var foot: Vector3 = v.ground(e.pos - WING * .932 + APRON * .26 + offset * .51, .023)
	if ready:
		v.ribbon(foot - Vector3(shaft.x, 0., shaft.z) * .53, foot + UP * .024, .077, dye, a * .61, 4, u)
		if sec < -.105:
			return
	var after := maxf(.0, sec)
	var spring := exp(-after * 10.) * sin(after * 64.) * .14
	var axis: Vector3 = (shaft + (e.side * flank + e.dir * .2) * spring).normalized()
	var point := foot - axis * (maxf(.0, -sec) * (4.3 if crossfire else 7.6) - .057 * _ease(after * 27.))
	var size := (.778 if crossfire else .721) + .043 * scatter
	var opacity := a * smoothstep(-.105, -.065, sec)
	var shine := smoothstep(.08, .17, after) * _fade(after / 1.22, .39)
	_arrow(v, point, axis, size, dye, opacity, i * 2.4 + spring, shine * .54)
	if sec < .12:
		v.ribbon(point - axis * .91, point - axis * .14, .074, SILVER, opacity * _fade(after / .12, .07), 0, after / .12)
	if ready or sec < .0:
		return
	if sec >= .11:
		var nock := point - axis * (size * .87)
		var flutter := sin(11.5 * after + i) * .047
		var lit := opacity * smoothstep(.11, .19, sec)
		if ranks:
			v.ribbon(nock, nock - e.dir * .21 + e.side * flutter - UP * (.075 + flutter), .079, SCARLET, lit, 6, u)
		elif crossfire:
			v.line(nock + axis * .093, nock - axis * .069, .019, SILVER, lit * .77, .75)
		else:
			v.item("feather", nock - axis * .05, -axis + e.side * flutter, .228, PEARL, lit * .86, .32 + flutter)
	if sec < .32:
		var kick := sec / .32
		v.puff(foot + UP * kick * .14, .24 + kick * .29, DUST, _fade(kick) * .62, 1, kick)
		if sec < .11:
			v.glow(foot + UP * .05, .21 - .08 * kick, PEARL, 1. - kick * 2.9, 1.12)
	var burning := (i % 4 == 0 or i % 4 == 3) if crossfire else i % 2 == 0
	if burning and sec >= .18:
		var ember := fmod(after * 1.51 + i * .342, 1.)
		v.puff(foot + UP * .092, .28 + scatter * .054, SPARK, a * (.76 + .12 * sin(after * 16. + i)), 3, ember)
		if sec >= .32 and i % 3 != 0:
			v.glow(foot + UP * (.093 + ember * .36) - e.dir * (.119 * ember), .079, GILT, a * sin(ember * PI), .91)
	if crossfire and sec < .52 and not burning:
		var skip := sec / .52
		var pebble: Vector3 = foot + e.side * (flank * skip * .28) + UP * absf(sin(skip * 5.7)) * (.25 - skip * .216)
		v.item("stone", pebble, axis, .11, SOIL, _fade(skip), skip * 7.3)
	elif not ranks and not crossfire and sec < 1.09 and i % 3 == 1:
		var drift := sec / 1.09
		var quill: Vector3 = foot + e.side * (.16 * sin(drift * 5.)) + UP * (.51 + drift * .43 - .82 * drift * drift) - e.dir * (.33 * drift)
		v.item("feather", quill, _dir(e, drift * 4.8 + i) + UP * scatter, .30, PEARL, _fade(drift), drift * 5.5)

# 箭根先咬地，随后只有箭尾余振。三种落点都固定在判定圆内，续灼期间不再落箭。
func _barrage(v, e, u: float, ready: bool) -> void:
	var ranks: bool = e.hero != "zhang_kai" and e.hero != "xiang_yuanzhen"
	var crossfire: bool = e.hero == "xiang_yuanzhen"
	var a := smoothstep(.02, .61, u) if ready else _fade(u, .85)
	if e.studio:
		_studio_nock(v, e, u, ready, ranks, crossfire, a)
	elif ready:
		if ranks:
			var tip: Vector3 = e.hand + UP * .29
			_tassel(v, tip, -e.dir * (.26 + .58 * u) - e.side * .22, u, a, SCARLET)
			v.line(e.hand, tip + UP * (.74 * u), .065, JADE, a)
			v.item("tablet", tip + UP * .22, UP + e.dir * .27, .56, JADE, a * .67, .4)
		else:
			var bow_up: Vector3 = (UP + e.side * (.31 if crossfire else -.32) - e.dir * .4).normalized()
			for s in [-1.0, 1.0]:
				v.line(e.hand, e.left + bow_up * (.59 * s), .019, SILVER, a * .78)
			v.line(e.hand, e.left, .042, PEARL, a)
			if crossfire:
				v.ribbon(e.left, e.left + e.dir * 1.26 + UP * .44, .18, BLUE_STEEL, a, 4, u)
			else:
				for i in 3:
					v.item("feather", e.hand - e.dir * .25, e.side * (i - 1) - e.dir + UP * u, .55, COPPER, a, u)
	elif e.age < .23:
		var snap: float = e.age / .23
		var hand: Vector3 = e.hand if ranks else e.left
		v.glow(hand, .54 - .39 * snap, JADE if ranks else SILVER, 1.0 - snap)
		if not ranks:
			v.ribbon(hand, hand + (e.dir + UP * (.4 if crossfire else .62)) * (1.1 + snap), .13, SILVER, 1.0 - snap, 4, snap)
	var count := 10 if crossfire else 9
	for i in count:
		var n := float(i)
		var flank := 1.0 if i % 2 == 0 else -1.0
		var scatter: float = sin(n * 9.17 + e.seed * 3.6)
		var offset: Vector3
		var shaft: Vector3
		var delay: float
		var dye: Color
		if ranks:
			var row := floorf(n / 3.0)
			offset = e.dir * ((row - 1.0) * .58) + e.side * ((i % 3 - 1) * .59 + scatter * .029)
			shaft = (e.dir * .21 - UP * 1.3 + e.side * scatter * .045).normalized()
			delay = row * .037 + .009 * (i % 3)
			dye = SCARLET
		elif crossfire:
			var lane := floorf(n * .5)
			# 两翼各五支。镞尖与箭尾分跨中线，前后错开半个拳距，杆身交而不穿。
			offset = e.dir * ((lane - 2.0) * .35 + flank * .009) + e.side * flank * (.104 + .018 * scatter)
			shaft = (e.side * flank * 1.18 + e.dir * .39 - UP * 1.04).normalized()
			delay = .019 * lane + .011 * (i % 2)
			dye = BLUE_STEEL
		else:
			var spread := float(i % 5) - (2.0 if i < 5 else 1.5)
			offset = e.side * spread * (.396 if i < 5 else .32) + e.dir * ((.49 if i < 5 else -.26) - .09 * spread * spread)
			shaft = (e.side * spread * .49 + e.dir * 1.08 - UP * 1.37).normalized()
			delay = .025 * absf(spread) + (.0 if i < 5 else .048)
			dye = GILT
		# 前摇末端给落区短影和来向，松手时最前一支立即入土。
		var sec: float = (u - 1.0) * e.duration - delay if ready else e.age - delay
		if e.studio:
			_studio_arrow(v, e, u, ready, i, offset, shaft, dye, sec, scatter, a, ranks, crossfire)
			continue
		var foot: Vector3 = v.ground(e.target + offset * e.r, .045)
		if ready:
			v.ribbon(foot - Vector3(shaft.x, 0, shaft.z) * 1.18, foot + UP * .04, .18, dye, a * .61, 4, u)
			if sec < -.105:
				continue
		var after := maxf(0.0, sec)
		var spring := exp(-after * 10.0) * sin(after * 64.0) * .14
		var axis: Vector3 = (shaft + (e.side * flank + e.dir * .2) * spring).normalized()
		var point := foot - axis * (maxf(0.0, -sec) * 36.0 - .14 * _ease(after * 27.0))
		var size := (2.04 if crossfire else 1.79) + .11 * scatter
		var opacity := a * smoothstep(-.105, -.065, sec)
		var shine := smoothstep(.08, .17, after) * _fade(after / 1.22, .39)
		_arrow(v, point, axis, size, dye, opacity, n * 2.4 + spring, shine)
		if sec < .12:
			v.ribbon(point - axis * (3.19 + scatter * .4), point - axis * .29, .22, SILVER, opacity * _fade(after / .12, .07), 0, after / .12)
		if ready or sec < 0.0:
			continue
		if sec >= .11:
			var nock := point - axis * (size * .87)
			var flutter: float = sin(11.5 * after + n) * .11
			var lit := opacity * smoothstep(.11, .19, sec)
			if ranks:
				v.ribbon(nock, nock - e.dir * .52 + e.side * flutter - UP * (.18 + flutter), .21, SCARLET, lit, 6, u)
			elif not crossfire:
				v.item("feather", nock - axis * .12, -axis + e.side * flutter, .65, PEARL, lit * .91, .32 + flutter)
			else:
				v.line(nock + axis * .25, nock - axis * .18, .069, SILVER, lit * .77, .75)
		if sec < .32:
			var kick := sec / .32
			v.puff(foot + UP * kick * .36, .69 + kick * .86, DUST, _fade(kick) * .83, 1, kick)
			if sec < .11:
				v.glow(foot + UP * .12, .61 - kick * .24, PEARL, 1.0 - kick * 2.9, 1.24)
		var burning := (i % 4 == 0 or i % 4 == 3) if crossfire else i % 2 == 0
		if burning:
			var ember := fmod(after * 1.51 + n * .342, 1.0)
			if sec >= .18:
				var flame := .72 + scatter * .1 + .08 * sin(after * 14.0 + n)
				v.puff(foot + UP * .24, flame, SPARK, a * (.71 + .12 * sin(after * 16.0 + n)), 3, ember)
			if sec >= .32 and i % 3 != 0:
				v.glow(foot + UP * (.24 + ember * .92) - e.dir * (.33 * ember), .19, GILT, a * sin(ember * PI), .91)
		if crossfire and sec < .52 and not burning:
			var skip := sec / .52
			var pebble: Vector3 = foot + e.side * (flank * skip * 1.12) + UP * absf(sin(skip * 5.7)) * (.65 - skip * .58)
			v.item("stone", pebble, axis, .29, SOIL, _fade(skip), skip * 7.3)
		elif not ranks and not crossfire and sec < 1.09 and i % 3 == 1:
			var drift := sec / 1.09
			var quill: Vector3 = foot + e.side * (.48 * sin(drift * 5.0)) + UP * (1.24 + drift * .94 - 2.04 * drift * drift) - e.dir * drift
			v.item("feather", quill, _dir(e, drift * 4.8 + n) + UP * scatter, .83, PEARL, _fade(drift), drift * 5.5)

# 蹄铁前沿圆，跟部开口。扬尘与后蹬相反，蹄印留在原来的地面上。
func _hoof(v, p: Vector3, d: Vector3, t: float, skid: float, col: Color) -> void:
	var side := d.cross(UP)
	var toe := p + d * .16
	var a := _fade(t, .32)
	v.ribbon(toe - side * .18, toe + side * .18, .19, col, .94 * a, 4, t)
	for s in [-1.0, 1.0]:
		var heel: Vector3 = toe + side * (s * .18)
		var end: Vector3 = v.ground(heel - d * (.38 + skid * _ease(t * 3.4)), .058)
		v.ribbon(heel, end, .16, col, a, 4, t)
	var tail: Vector3 = v.ground(p - d * (.22 + skid + t), .1 + t * .44)
	v.puff(tail, .73 + t * 1.28, DUST, a * .78, 1, t)

# 石质碎块先抛后跳，第二跳仅留少量高度，落地后滚转减慢。
func _clod(v, p: Vector3, travel: Vector3, height: float, size: float, t: float, col: Color) -> void:
	var hop := t / .69 if t < .69 else (t - .69) / .31
	var rise := height * 4.0 * hop * (1.0 - hop) * (1.0 if t < .69 else .18)
	var scale := size * 1.31
	if scale < .004 or t >= 1.:
		return
	var at: Vector3 = v.ground(p + travel * (t * (1.34 - .34 * t)), rise + scale * .39)
	if size >= .28 and t >= .69 and t < .84:
		var kick := (t - .69) / .15
		var bounce: Vector3 = v.ground(p + travel * (.69 * (1.34 - .34 * .69)), .074)
		v.puff(bounce, .24 + kick * .38, DUST, .49 * _fade(kick), 1, kick)
	var spin := (t * 8.8 - t * t * 2.8) * (1.12 + size)
	var axis := travel.normalized() * cos(spin) + UP * sin(spin)
	v.item("chunk", at, axis, scale, col, _fade(t, .73), spin * 1.22)
	if size >= .28 and t < .65:
		var edge := at + UP * scale * .14
		v.line(edge - axis * scale * .31, edge + axis * scale * .34, .038, COPPER, .76 * _fade(t / .65), .53)

# 演武台展示高俅的步姿。令穗随手，双旗从脚后向两侧翻开，台前留给衣摆与腰鼓。
func _studio_order(v, e, u: float, ready: bool) -> void:
	var a := smoothstep(.0, .54, u) if ready else _fade(u, .43)
	var send := .0 if ready else _ease(u * 2.74)
	var cue: Vector3 = e.hand + e.dir * .24
	var knot: Vector3 = cue - UP * .09 - e.dir * .06
	var tassel: Vector3 = knot - UP * .19 + e.side * (.048 + .13 * send) - e.dir * (.05 + .09 * send)
	v.ribbon(cue, knot, .063, GILT, .76 * a, 6, u)
	v.ribbon(knot, tassel, .078, SCARLET, .84 * a, 6, u)
	v.glow(cue, .15, JADE, .61 * a, .73)
	if ready:
		v.line(e.hand, cue, .013, JADE, .54 * a, .67)
		return
	if u < .24:
		v.glow(cue, .29, PEARL, .71 * _fade(u / .24), .86)
	for s: float in [-1.0, 1.0]:
		var side: Vector3 = e.side * s
		var foot: Vector3 = v.ground(e.target + side * e.r * (.47 + .07 * send) - e.dir * .43, .009)
		var mast: Vector3 = (UP + side * .13 - e.dir * (.09 + .22 * send)).normalized()
		var wind: Vector3 = side * .87 - e.dir * (.31 + .16 * sin(9.1 * u + s))
		var height := .41 + .49 * send
		var head := foot + mast * height
		var cloth := a * smoothstep(.0, .13, u)
		_banner(v, foot, mast, wind, height, .83 * cloth)
		v.ribbon(head, head + wind * .53 + UP * (.064 * sin(9.0 * u + s)), .073, GILT, .72 * cloth, 6, u)
		var heel: Vector3 = e.target + side * .47 + UP * .037
		v.ribbon(heel, foot + side * .21 + UP * .08, .31, DUST, .39 * _fade(u, .17), 1, u)

# 近景直接保留模型的两根铁棒。铜星只出现于错臂交锋处，两股薄尘从靴外沿分开。
func _studio_guard(v, e, u: float, ready: bool) -> void:
	var contact: Vector3 = e.target + e.dir * .95 + UP * 1.42
	var spread := .0 if ready else _ease(u * 2.52)
	var edge := smoothstep(.0, .62, u) if ready else _fade(u * 1.73, .31)
	for s: float in [-1.0, 1.0]:
		var palm: Vector3 = e.hand if s > .0 else e.left
		var side: Vector3 = e.side * s
		var wrist: Vector3 = palm + side * .073 + e.dir * .064
		v.glow(wrist, .137, GILT, .56 * edge, .77)
		if ready:
			var guard := contact + side * (.49 * (1.0 - u)) - UP * (.19 * (1.0 - u) * s)
			v.ribbon(wrist, guard, .056, COPPER, .55 * edge, 0, u)
			continue
		var flick: Vector3 = wrist + side * (.22 + .28 * spread) + e.dir * .17 + UP * (.14 * s)
		v.ribbon(flick, wrist, .092, COPPER, .68 * edge, 0, u)
		var bank: Vector3 = v.ground(e.target + side * .59 - e.dir * .04, .046)
		var rim: Vector3 = bank + side * (.34 + .67 * spread) - e.dir * .32 + UP * (.12 * spread)
		v.ribbon(bank, rim, .37, DUST, .45 * _fade(u, .32), 1, u)
		for i in 2:
			var base: Vector3 = bank + side * (.19 * i) + e.dir * (.17 - .31 * i)
			_clod(v, base, side * (.56 + .13 * i) - e.dir * .26, .21 + .14 * i, .073 + .028 * i, u, SOIL)
	if not ready and u < .47:
		v.burst(contact, e.dir + UP * .17, .56, GILT, u / .47, 3, 0)
		v.glow(contact, .23, SPARK, .74 * _fade(u / .31), .89)

# 冲阵和踏阵均在原地作一次范围结算。旗帜、蹄印、扬尘只标记这一次受力。
func _vanguard(v, e, u: float, ready: bool) -> void:
	if e.studio:
		_studio_order(v, e, u, ready)
		return
	var a := smoothstep(.0, .46, u) if ready else _fade(u)
	var send := .0 if ready else _ease(u * 2.7)
	var cue: Vector3 = e.hand + e.dir * .3
	_tassel(v, cue, -e.dir * (.34 + .38 * u) + e.side * .23, .0 if ready else u, a, GILT)
	for s in [-1.0, 1.0]:
		var axis: Vector3 = e.side * s
		if ready:
			var rein: Vector3 = e.pos + e.dir * .97 + axis * .28 + UP * 1.46
			v.line(e.left, rein, .04, JADE, u * .76)
			v.ribbon(cue, cue - e.dir * (1.53 * u) + axis * .54, .29, SCARLET, a * .7, 6, u)
			continue
		var foot: Vector3 = v.ground(e.target + e.dir * .72 + axis * .34, .062)
		_hoof(v, foot, e.dir, u, .44, COPPER)
		for i in 3:
			var lane := .24 + .255 * i
			var anchor: Vector3 = v.ground(e.target + (axis * lane + e.dir * (.38 - .32 * i)) * e.r * (.63 + .37 * send), .05)
			var lift := 1.81 - .21 * i
			var mast: Vector3 = (UP - e.dir * (.17 + .51 * send) + axis * .18).normalized()
			var head := anchor + mast * lift
			v.ribbon(foot, anchor, 1.17 - .11 * i, DUST, a * .77, 1, u)
			v.puff(anchor + UP * (.16 + u * .65), 1.14 + u, DUST, a * .7, 1, u)
			_banner(v, anchor, mast, -e.dir + axis * .21, lift, a * (.96 - .088 * i))
			v.ribbon(head, head - e.dir * (1.6 - .21 * i) + UP * (.23 * sin(9.0 * u + i)), .26, GILT, a * .81, 6, u)
	if not ready and u < .35:
		v.glow(cue, .69, PEARL, _fade(u / .35), 1.22)

func _cross_guard(v, e, u: float, ready: bool) -> void:
	if e.studio:
		_studio_guard(v, e, u, ready)
		return
	var contact: Vector3 = e.target + e.dir * 1.24 + UP * 1.38
	var spread := .0 if ready else _ease(u * 2.27)
	for s in [-1.0, 1.0]:
		var palm: Vector3 = e.hand if s > 0.0 else e.left
		var side: Vector3 = e.side * s
		if ready:
			var guard: Vector3 = contact + side * (.84 * (1.0 - u)) + UP * (.58 * s * (u - 1.0))
			v.line(palm, guard, .072, COPPER, u)
			v.item("link", palm.lerp(guard, .64), guard - palm, .22, GILT, u, s * u)
			v.ribbon(guard + side * .57 - e.dir * .46, guard, .24, SOIL, u * .75, 4, u)
			continue
		var shove: Vector3 = (e.dir * .87 - side * .59 + UP * (.16 * s)).normalized()
		var end: Vector3 = contact + e.dir * (1.39 * spread) - side * (1.72 * spread) + UP * s * .26
		v.item("club", end - shove * 1.04, shove, 2.26, COPPER, _fade(u * 1.61), u * s)
		v.ribbon(palm, end, .38, GILT, _fade(u * 1.79), 0, u)
		v.ribbon(contact + side * 1.09, end, .59, COPPER, _fade(u * 1.88), 4, u)
		v.line(end - shove * .59, end, .084, PEARL, _fade(u * 1.94), .89)
		for i in 4:
			var off: Vector3 = side * (.48 + i * .104) + e.dir * (.47 - .315 * i)
			var bank: Vector3 = v.ground(e.target + off * e.r * .73, .13)
			var rim: Vector3 = bank + side * (1.68 * spread) + UP * (.46 * spread)
			v.ribbon(bank - side * 1.21 + e.dir * .56, rim, 1.28, DUST, .82 * _fade(u), 1, u)
			_clod(v, bank, side * (1.36 + i * .14) - e.dir * 1.14, .49 + i * .21, .17 + i * .04, u, SOIL)
	if not ready and u < .49:
		v.burst(contact, e.dir + UP * .37, 1.72, GILT, u / .49, 5, 0)
		v.glow(contact, .51, SPARK, _fade(u / .39), 1.2)

# 蹄印在演武台外沿止步。平枪是两道向后的短印，回刀多出前后两排侧滑。
func _studio_hoof(v, base: Vector3, path: Vector3, u: float, skid: float, dye: Color) -> void:
	var toe := base + path * .074
	var rim := path.cross(UP) * .082
	var a := _fade(u, .32)
	v.ribbon(toe - rim, toe + rim, .063, dye, .92 * a, 4, u)
	for s: float in [-1., 1.]:
		var edge := toe + rim * s
		v.ribbon(edge, edge - path * (.141 + skid * _ease(u * 3.4)), .058, dye, a, 4, u)
	var kick := base - path * (.091 + skid + .13 * u) + UP * (.051 + .16 * u)
	v.puff(kick, .31 + .21 * u, DUST, a * .61, 1, u)

# 王文德和段鹏举的实体长枪同用 Ritual。手腕夹角在送枪时会变，枪锋和缨根按
# 实际握点至枪尖的长度取样。武器未加载或退入雾中时，地面仍保留原地踏痕。
func _charge_steel(v, e, u: float, ready: bool, plunge: bool) -> bool:
	if not ready and u * 1.61 >= 1.:return false
	if not "art" in v or not is_instance_valid(v.art):return false
	if e.studio:
		var study: Node = v.art.get_parent()
		var studio = study.get("studio") if study else null
		if not studio or studio.active != e:return false
		e.polearm(studio._rig, v.art.scale.x)
	else:
		if not is_instance_valid(e.actor) or e.actor.hp <= .0 or not v.art.host.in_sight(e.actor):
			return false
		var rider = v.art.stage.people.get(e.actor.entity_id)
		if not is_instance_valid(rider) or rider.u != e.actor or not rider.visible or not rider.body:
			return false
		e.polearm(rider.body.rig)
	if e.weapon_tip == Vector3.ZERO:return false
	if not e.studio and (not v.art.host.seen(e.planar(e.weapon_tip)) or not v.art.host.seen(e.planar(e.weapon_grip))):
		return false
	var tip: Vector3 = e.weapon_tip
	var shaft: Vector3 = tip - e.weapon_grip
	var lit := smoothstep(.06, .87, u) if ready else _fade(u * 1.61, .32)
	var size := .48 if e.studio else 1.
	v.glow(tip, .244 * size, GILT if plunge else SILVER, .73 * lit, .93)
	v.line(tip - shaft * .182, tip, .046 * size, PEARL, .83 * lit, .91)
	if plunge:
		var knot := tip - shaft * .255
		var recoil := .0 if ready else exp(-u * 4.3) * sin(18. * u - .51)
		var silk := knot - shaft * .126 + UP * ((.08 - .32 * recoil) * size)
		v.ribbon(knot, silk, .107 * size, SCARLET, .82 * lit, 6, u)
	return true

# 银锋分风的起笔压在枪刃上。左右两股风沿锋口错开，战场上再向施法方向卷出。
func _level_wind(v, e, u: float, ready: bool) -> void:
	if not _charge_steel(v, e, u, ready, false):return
	var tip: Vector3 = e.weapon_tip
	var axis: Vector3 = e.weapon_grip.direction_to(tip)
	var flank := axis.cross(UP if absf(axis.y) < .98 else Vector3.RIGHT).normalized()
	var rush := u * u if ready else _ease(u * 2.77)
	var flash := u if ready else _fade(u * 1.68, .31)
	var size := .48 if e.studio else 1.
	for s: float in [-1., 1.]:
		var side := flank * s
		var wake := tip - axis * .49 + side * ((.09 + .19 * rush) * size)
		var bend := tip - axis * .19 + side * ((.052 + .115 * rush) * size)
		v.ribbon(wake, bend, .081 * size, BLUE_STEEL, .59 * flash, 0, u)
		v.ribbon(bend, tip, .143 * size, SILVER, .79 * flash, 0, u)
	if ready or e.studio or flash <= .0:return
	# 回枪后只让已送出的风继续前行，避免骑者转身时扯回整条风痕。
	var leave := smoothstep(.23, .48, u)
	var start := tip.lerp(e.target + e.dir * (e.r * .44) + UP * 1.47, leave)
	var front: Vector3 = e.target + e.dir * e.r * (.51 + .4 * rush) + UP * (1.66 - .37 * rush)
	var lead := axis.lerp(e.dir, .56 + .44 * leave)
	# 长风沿枪势扬起，短风低掠入尘。两条弧各自收尖，短风先散。
	for branch in 2:
		var long_arc := branch == 0
		var light := flash if long_arc else _fade(u * 2.04, .28)
		if light <= .0:continue
		var side: Vector3 = e.side
		var bow: Vector3
		var sweep: Vector3
		var end: Vector3
		if long_arc:
			bow = start + lead * (.58 + .78 * rush) - side * (.16 + .21 * rush) + UP * (.23 + .32 * rush)
			sweep = start.lerp(front, .55) - side * (.69 + 1.26 * rush) + UP * (.19 + .27 * rush)
			end = front - side * (.41 + .89 * rush) + UP * .15
		else:
			bow = start + lead * (.44 + .48 * rush) + side * (.11 + .19 * rush) - UP * (.06 + .18 * rush)
			sweep = start.lerp(front, .45) + side * (.56 + .91 * rush) - UP * (.18 + .36 * rush)
			end = start.lerp(front, .67) + side * (.46 + .77 * rush) - UP * (.04 + .19 * rush)
		var steps := 6 if long_arc else 5
		var prev := start
		for i in steps:
			var t := (i + .5) / steps
			var crest := 6.75 * t * (1. - t) * (1. - t)
			var width := .054 + .158 * crest if long_arc else .039 + .092 * crest
			var alpha := .16 + .63 * crest if long_arc else .12 + .43 * crest
			var point := start.bezier_interpolate(bow, sweep, end, (i + 1.) / steps)
			v.ribbon(prev, point, width, SILVER if long_arc else BLUE_STEEL, alpha * light, 0, u)
			prev = point

func _studio_level_charge(v, e, u: float) -> void:
	for s: float in [-1., 1.]:
		var side: Vector3 = e.side * s
		var hoof: Vector3 = v.ground(e.pos + side * .42 - e.dir * .07, .031)
		_studio_hoof(v, hoof, e.dir, u, .26, SOIL)
		for i in 3:
			var t := (u - i * .047) / (1. - i * .047)
			if t < .0:
				continue
			var lift := 1. if i == 0 else smoothstep(.0, .054, t)
			var foot: Vector3 = v.ground(e.pos + WING * s * (.63 + .1 * i) + APRON * (.38 - .29 * i), .028)
			var spray := WING * s * (.19 + .064 * i) - APRON * .31
			var peak := foot + spray * _ease(t * 2.77) + UP * ((.49 - .076 * i) * sin(PI * t))
			v.ribbon(foot, peak, .29 + .043 * i, DUST, .63 * _fade(t) * lift, 1, t)
			if i != 1:
				v.puff(peak, .38 + .21 * t, SOIL, .34 * _fade(t) * lift, 1, t)
			_clod(v, foot, spray, .41 - .073 * i, .087 * lift, t, DUST)

func _level_charge(v, e, u: float, ready: bool) -> void:
	_level_wind(v, e, u, ready)
	if ready:return
	if e.studio:
		_studio_level_charge(v, e, u)
		return
	for s in [-1.0, 1.0]:
		var side: Vector3 = e.side * s
		var hoof: Vector3 = v.ground(e.target - e.dir * .91 + side * .36, .054)
		_hoof(v, hoof, e.dir, u, .91, SOIL)
		for i in 4:
			var t := (u - i * .042) / (1. - i * .042)
			if t < .0:
				continue
			var lift := 1. if i == 0 else smoothstep(.0, .054, t)
			var bend: Vector3 = e.dir * (.67 - .404 * i) + side * (.13 + .096 * i)
			var bank: Vector3 = v.ground(e.target + bend * e.r, .11)
			var rise: Vector3 = bank + side * ((.08 + .073 * i) * e.r * _ease(t * 2.77)) + UP * ((1.21 - .18 * i) * sin(PI * t)) - e.dir * .74
			v.ribbon(bank + e.dir * .94 - side * .59, rise, 1.09 + .14 * i, DUST, .79 * _fade(t) * lift, 1, t)
			if i != 2:
				v.puff(rise, .91 + t, SOIL, .43 * _fade(t) * lift, 1, t)
			if i % 2 == 0:
				_clod(v, bank, side * (1.21 + .4 * i) - e.dir * .76, 1.07 - .21 * i, .19 * lift, t, DUST)

# 刀风在内圈横切，外圈的土痕从第一拍就在实际踏阵半径上。后蹄向侧后方
# 蹬出较深的半月印，受光的尘土依次扬起。蹄印本身始终留在释放时的地面。
func _saddle_rim(v, e, u: float) -> void:
	const STEPS := 20
	var radius: float = e.r
	if radius < .1:return
	var small: bool = e.studio
	var scale := .24 if small else 1.
	var lift := .029 if small else .076
	var sweep := _fade(u, .43) * (.68 + .32 * smoothstep(.0, .094, u))
	if sweep < .01:return
	var sight = null
	if not small and "art" in v and is_instance_valid(v.art) and v.art.host.battle.fog:
		sight = v.art.host
	var last: Vector3 = v.ground(e.target + e.dir * radius, lift)
	var seen: bool = not sight or sight.seen(e.planar(last))
	for i in range(1, STEPS + 1):
		var angle := TAU * i / STEPS
		var radial := _dir(e, angle)
		var foot: Vector3 = v.ground(e.target + radial * radius, lift)
		var open: bool = not sight or sight.seen(e.planar(foot))
		if seen and open:
			var rear := .5 - .5 * cos(angle)
			var gleam := .5 + .5 * sin(angle * 3. + 7.1 * u)
			var tint := DUST.lerp(PEARL, .16 + .39 * gleam)
			var width := (.184 + .107 * rear + .042 * gleam) * scale
			v.ribbon(last, foot, width, tint, sweep * (.57 + .26 * rear), 4, u)
			if i % 4 == 2:
				var t := clampf((u - .026 * (1. - rear)) * 1.07, .0, 1.)
				var kick := (radial * .62 + radial.cross(UP) * .79).normalized()
				var heel: Vector3 = v.ground(foot - radial * (.38 * scale), lift)
				if small:
					v.puff(heel + UP * (.029 + .081 * t), .23 + .11 * t, DUST, .43 * sweep, 1, t)
				elif not sight or sight.seen(e.planar(heel)):
					_hoof(v, heel, kick, t, .32 + .36 * rear, SOIL.lerp(COPPER, gleam * .48))
					var plume := heel - kick * (.32 + .79 * _ease(t * 3.1)) + UP * (.22 + .39 * sin(PI * t))
					v.ribbon(heel, plume, .79 + .41 * rear, tint, sweep * (.41 + .34 * rear), 1, t)
		last = foot
		seen = open

func _studio_saddle_cut(v, e, u: float, ready: bool) -> void:
	var a := smoothstep(.0, .53, u) if ready else _fade(u, .46)
	var knot: Vector3 = e.hand - WING * .066 - UP * .046
	var bead := knot - UP * .197 + WING * (.117 * sin(u * TAU))
	v.ribbon(knot, bead, .029, WINE, a, 6, u)
	v.item("coin", bead, APRON, .108, PEARL, a, 2.1 * u)
	v.glow(bead, .117, SILVER, a, .69)
	var slash := .0 if ready else _ease(u * 2.65)
	var high := .43 * (1. - u) if ready else -.085 * slash
	var blade := (-WING * (.48 + .42 * slash) + APRON * (.86 - .52 * slash) + UP * high).normalized()
	var guard: Vector3 = e.hand + blade * .26
	var tip := guard + blade * .69
	var edge := u if ready else _fade(u * 1.47)
	v.ribbon(guard, tip, .067, PEARL, edge * .68, 0, u)
	if ready:
		return
	var echo := (blade - UP * (.23 * slash)).normalized()
	v.item("dao", guard + echo * .205, echo, .972, SILVER, .25 * _fade(u * 1.77, .28), -1.49)
	var last := tip
	for i in 9:
		var t := float(i + 1) / 9.
		var p := tip + WING * (t * t * .91) + APRON * (.31 * t) - UP * (.41 * sin(1.81 * t))
		v.ribbon(last, p, .071 + .121 * sin(t * PI), SILVER, (.84 - .43 * t) * edge, 0, u)
		last = p
	v.glow(tip, .17, PEARL, _fade(u * 1.63), .92)
	for i in 4:
		var s := 1. if i % 2 == 0 else -1.
		var foot: Vector3 = v.ground(e.pos + APRON * (.47 if i < 2 else -.32) + WING * (.566 * s), .035)
		var skid := (-WING + APRON * (.58 - .21 * i)).normalized()
		_studio_hoof(v, foot, skid, u, .32 + .036 * i, BLUE_STEEL)
		v.ribbon(foot, foot - skid * (.21 + .29 * slash) + UP * (.22 * u), .276, DUST, .45 * a, 1, u)

func _saddle_cut(v, e, u: float, ready: bool) -> void:
	if not ready:_saddle_rim(v, e, u)
	if e.studio:
		_studio_saddle_cut(v, e, u, ready)
		return
	var a := smoothstep(.0, .53, u) if ready else _fade(u, .46)
	var bead: Vector3 = e.hand - e.dir * .15 + e.side * (.16 * sin(u * TAU)) - UP * .29
	v.ribbon(e.hand, bead, .059, WINE, a, 6, u)
	v.item("coin", bead, e.dir, .2, PEARL, a, 2.1 * u)
	v.glow(bead, .24, SILVER, a, .69)
	if ready:
		var cut: Vector3 = e.hand + _dir(e, 1.52 - 1.69 * u * u) * .91 + UP * (.71 - .81 * u)
		v.line(e.hand, cut, .054, PEARL, a)
		v.ribbon(cut + e.side * .85 + UP * .76, cut, .38, SILVER, u, 0, u)
		return
	var slash := _ease(u * 2.65)
	var curve := -.17 - 1.67 * slash
	var tip := _dir(e, curve)
	var tail: Vector3 = e.target + e.side * .21 + UP * (1.47 - .62 * slash)
	var edge := (tip - UP * .2).normalized()
	v.item("dao", tail + edge * 1.51, edge, 2.42, PEARL, _fade(u * 1.67), .31)
	var last: Vector3 = e.target + _dir(e, curve + 2.63) * e.r * .44 + UP * 1.57
	for i in 15:
		var h := 1.0 - float(i + 1) / 15.0
		var p: Vector3 = e.target + _dir(e, curve + h * 2.63) * e.r * (.74 - .3 * h) + UP * (.57 + h)
		v.ribbon(last, p, (.67 - h * .51) * (1.0 - u * .63), SILVER, (1.0 - h * .58) * _fade(u * 1.47), 0, u)
		last = p
	v.glow(last, .45, PEARL, _fade(u * 1.63), .92)
	for i in 4:
		var sign_side := 1.0 if i % 2 == 0 else -1.0
		var skid: Vector3 = v.ground(e.target + e.dir * (.86 if i < 2 else -.78) + e.side * (.39 * sign_side), .064)
		var skid_dir := _dir(e, .82 + .2 * i)
		_hoof(v, skid, skid_dir, u, 1.2 + .21 * i, BLUE_STEEL)
		v.ribbon(skid - skid_dir * .38, skid - skid_dir * (e.r * (.35 + .41 * slash)) + UP * (.61 * u), .89 + .16 * i, DUST, a * .77, 1, u)

# 两侧碎石交替崩出，左右第一块仍在枪头落地的同一步起跳。
func _ridge_time(u: float, i: int, s: float) -> float:
	var lag := i * .035 + (.017 if i > 0 and (i % 2 == 0) == (s < .0) else .0)
	return (u - lag) / (1. - lag)

# 俯枪只留铜色下掠弧。凿痕从落地起固定，提腕时余迹从枪尖向泥土收尽。
func _plunge_trace(v, e, u: float, ready: bool, point: Vector3) -> void:
	if not _charge_steel(v, e, u, ready, true):return
	var tip: Vector3 = e.weapon_tip
	var axis: Vector3 = e.weapon_grip.direction_to(tip)
	var size := .39 if e.studio else 1.
	if ready:
		v.ribbon(tip - axis * .15 + UP * (.56 * size * u), tip, .136 * size, COPPER, u * .81, 4, u)
		return
	var fade := _fade(u * 2.27)
	if fade <= .0:return
	var swing := tip.lerp(point, .38) + axis * (.42 * size)
	var knee := tip.lerp(point, .74) + axis * (.27 * size) + UP * (.15 * size)
	var tail := tip.lerp(swing, smoothstep(.09, .38, u))
	v.ribbon(tail, swing, .144 * size, COPPER, .67 * fade, 0, u)
	v.ribbon(swing, knee, .221 * size, COPPER, .73 * fade, 0, u)
	v.ribbon(knee, point, .351 * size, GILT, .83 * fade, 0, u)

func _studio_plunge(v, e, u: float, ready: bool) -> void:
	var dent: Vector3 = v.ground(e.pos + WING * .69 + APRON * .57, .043)
	var rebound := .14 * exp(-u * 6.1) * sin(17. * u)
	var point := dent + UP * maxf(.0, rebound)
	_plunge_trace(v, e, u, ready, point)
	if ready:
		for s: float in [-1., 1.]:
			v.puff(dent + WING * (.37 - .31 * u) * s, .21, DUST, u * .54, 1, u)
		return
	v.glow(point + UP * .06, .26, GILT, _fade(u * 2.31), 1.16)
	v.puff(dent + UP * .12, .44 + u * .35, DUST, .62 * _fade(u), 1, u)
	if u < .52:
		v.burst(dent, UP - APRON * .42, .56, SPARK, u / .52, 4, 0)
	for s: float in [-1., 1.]:
		var back := -APRON * .86 + WING * (.46 * s)
		var last := dent
		for i in 4:
			var t := _ridge_time(u, i, s)
			if i > 0 and t <= .0:
				continue
			var lift := 1. if i == 0 else smoothstep(.0, .043, t)
			var foot := dent + back * (.101 + .149 * i)
			var spray := back * .21 + WING * s * .181
			v.ribbon(last, last.lerp(foot, lift), .156 - i * .022, SOIL, _fade(t), 4, t)
			last = foot
			v.ribbon(foot, foot + spray * _ease(t * 3.21) + UP * (.13 + .19 * t), .263, DUST, .61 * _fade(t) * lift, 1, t)
			_clod(v, foot, spray, .45 - .085 * i, (.128 - .021 * i) * lift, t, SOIL)

func _plunge(v, e, u: float, ready: bool) -> void:
	if e.studio:
		_studio_plunge(v, e, u, ready)
		return
	var dent: Vector3 = v.ground(e.target + e.dir * e.r * .4, .094)
	var rebound := .32 * exp(-u * 6.1) * sin(17.0 * u)
	var point := dent + UP * maxf(0.0, rebound)
	_plunge_trace(v, e, u, ready, point)
	if ready:
		for s in [-1.0, 1.0]:
			v.puff(dent + e.side * (1.14 - .96 * u) * s, .46, DUST, u * .56, 1, u)
		return
	v.puff(dent + UP * .32, 1.32 + u * 1.89, DUST, .87 * _fade(u), 1, u)
	v.glow(dent + UP * .14, .56, GILT, _fade(u * 2.31), 1.2)
	if u < .52:
		v.burst(dent, UP - e.dir * .61, 1.82, SPARK, u / .52, 4, 0)
	for s: float in [-1.0, 1.0]:
		var back: Vector3 = -e.dir * .78 + e.side * s * .6
		var last := dent
		for i in 4:
			var t := _ridge_time(u, i, s)
			if i > 0 and t <= .0:
				continue
			var lift := 1. if i == 0 else smoothstep(.0, .043, t)
			var tooth := 1. if i % 2 == 0 else -1.
			var trail: Vector3 = v.ground(dent + (back * (.22 + .252 * i) + e.side * tooth * .029) * e.r, .054)
			var ridge: Vector3 = trail + (e.dir * .24 + e.side * (.76 * s)) * (1.55 - .13 * i) * _ease(t * 3.21)
			v.ribbon(last, last.lerp(trail, lift), .52 - i * .074, SOIL, _fade(t), 4, t)
			last = trail
			v.ribbon(trail, ridge + UP * (.14 + .59 * t), .94, DUST, .83 * _fade(t) * lift, 1, t)
			if s == tooth:
				v.puff(ridge + UP * (.19 + .77 * t), .96 + .89 * t, DUST, .77 * _fade(t) * lift, 1, t)
			_clod(v, trail, back * (.91 + i * .17) + e.side * s * .57, 1.24 - .23 * i + .13 * tooth * s, (.37 - .059 * i) * lift, t, SOIL)

# 栾廷玉的两根铁棒一高一低向同侧扫。短影从各自握点外翻，只有下棒卷土。
func _studio_iron_wheel(v, e, u: float, ready: bool) -> void:
	var flash := u if ready else _fade(u * 1.72, .21)
	for i in 2:
		var low := i == 1
		var palm: Vector3 = e.left if low else e.hand
		var axis := Vector3(-.29, -.14, 1.) if low else Vector3(-.54, .014, .85)
		if ready:
			var high := Vector3(.75, .417, .412) if low else Vector3(.667, -.072, .809)
			axis = high.lerp(axis, smoothstep(.485, 1., u))
		else:
			var follow := Vector3(-.793, -.218, .449) if low else Vector3(-.928, .281, .18)
			axis = axis.lerp(follow, smoothstep(.0, .46, u))
		axis = axis.normalized()
		var tip := palm + axis * .86
		v.line(tip - axis * .31, tip, .027, GILT, flash)
		if ready:
			v.item("link", palm + axis * .26, axis, .127, COPPER, u, u * PI)
			v.ribbon(tip + WING * .32 - APRON * .21, tip, .093, SOIL, u, 4, u)
			continue
		var turn := _ease(u * (1.91 if low else 2.43))
		var echo := (axis + APRON * (.21 * turn)).normalized()
		v.item("club", palm + echo * .47, echo, .811, BLUE_STEEL, flash * .24)
		var last := tip
		for j in 7:
			var t := float(j + 1) / 7.
			var arc := tip + WING * (.61 * t * t) + APRON * (.41 * t) - UP * (.13 * sin(t * PI) + (.44 if low else .14) * t)
			v.ribbon(last, arc, .077 + .127 * sin(t * PI), SOIL if low else COPPER, flash * (.84 - .38 * t), 1 if low else 0, u)
			last = arc
		if not low:
			v.glow(tip, .142, PEARL, flash, .97)
			continue
		for j in 5:
			var foot: Vector3 = v.ground(e.pos - WING * (.37 + .164 * j) + APRON * (.63 - .12 * j), .038)
			var kick := -WING * (.31 - .023 * j) - APRON * (.052 * j)
			v.puff(foot + UP * (.068 + u * .14), .37 + .19 * u, SOIL, .57 * _fade(u), 1, u)
			_clod(v, foot, kick, .181 + j * .057, .138 - .014 * j, u, SOIL)

# 铁棒横扫的两只手同向跟进，重棒靠外，收在腰下。土块被棒头沿切线带走。
func _iron_wheel(v, e, u: float, ready: bool) -> void:
	if e.studio:
		_studio_iron_wheel(v, e, u, ready)
		return
	for i in 2:
		var low := i == 1
		var palm: Vector3 = e.left if low else e.hand
		var height := .45 if low else 1.51
		var reach: float = e.r * (.82 if low else .58)
		if ready:
			var path := _dir(e, (-1.91 if low else -.83) + 1.37 * u * u)
			var cap := palm + path * .77 + UP * ((.42 - .64 * u) if low else .03)
			v.line(palm, cap, .077, GILT, u)
			v.item("link", cap, path, .26, COPPER, u, u * PI)
			v.ribbon(cap - e.side * .81 - e.dir * .4, cap, .28, SOIL, u, 4, u)
			continue
		var turn := _ease(u * (1.91 if low else 2.43))
		var angle := (-.54 if low else .54) + 2.14 * turn
		var rod := (_dir(e, angle) + UP * (-.29 if low else .17)).normalized()
		var drive: Vector3 = e.target + UP * 1.13 + rod * 1.68
		var flash := _fade(u * 1.72, .21)
		v.item("club", drive, rod, 2.29, BLUE_STEEL, flash)
		v.line(drive + rod * .57, drive + rod * 1.17, .093, GILT, flash)
		var steps := 8 if low else 16
		var start := angle - (3.07 if low else 2.74)
		var last: Vector3 = v.ground(e.target + _dir(e, start) * reach, height + .18 * sin(start))
		for j in steps:
			var t := float(j + 1) / steps
			var k := lerpf(start, angle, t)
			var edge: Vector3 = v.ground(e.target + _dir(e, k) * reach, height + .18 * sin(k))
			if low:
				v.ribbon(last, edge, .68 + .57 * t, DUST, .76 * _fade(u, .37), 1, u)
			else:
				v.ribbon(last, edge, .19 + .53 * t, COPPER, flash * (.26 + .74 * t), 0, u)
			last = edge
		if not low:
			v.glow(last, .41, PEARL, flash, .97)
			continue
		# 棒的尾迹继续扫动，石块离开棒头以后按接触时的切线飞出。
		for j in 6:
			var contact := _dir(e, .56 - .59 * j)
			var base: Vector3 = v.ground(e.target + contact * reach, .085)
			var tangent := contact.cross(UP)
			v.puff(base + UP * (.17 + u * .43), 1.16 + .87 * u, SOIL, .65 * _fade(u), 1, u)
			_clod(v, base, tangent * (1.46 - .14 * j), .45 + j * .12, .37 - .027 * j, u, SOIL)

# 人物志已有实枪与红缨。枪风从前手以外的锋下收向缨尾，翎羽只在下缘打旋。
func _studio_spear_wake(v, e, u: float, ready: bool) -> void:
	var shaft := _pole(e)
	var wind := shaft.cross(UP).normalized()
	var point: Vector3 = e.left + shaft * 1.23
	var gleam := smoothstep(.31, .89, u) if ready else _fade(u * 1.51, .24)
	v.glow(point, .14, PEARL, .57 * gleam, .89)
	v.ribbon(point - shaft * .32 - UP * .035, point, .064, SILVER, .81 * gleam, 0, u)
	if ready:
		return
	var sweep := _ease(u * 2.83)
	var wake := smoothstep(.0, .12, u) * _fade(u * 1.35, .34)
	# 枪影从前手外一掌处起，掠动时比实枪稍迟，到定势前先消去。
	var echo := (shaft + wind * (.16 * sweep) - UP * (.062 * sweep)).normalized()
	var speed := smoothstep(.0, .12, u) * _fade(u / .47, .37)
	v.item("spear", point - shaft * 1.04 + echo * .52, echo, 1.04, SILVER, .21 * speed)
	var last := point
	for i in 8:
		var t := float(i + 1) * .125
		var curl := t * sweep
		var edge := point + wind * (.86 * curl) - shaft * (.43 * curl * curl) - UP * (.52 * curl - .11 * curl * curl)
		v.ribbon(last, edge, .054 + .096 * sin(PI * t), BLUE_STEEL, wake * (.91 - .54 * t), 0, u)
		last = edge
	for i in 3:
		var drift := clampf((u - .053 * i) * 1.32, .0, 1.)
		var lift := sin(PI * drift)
		var flight := _ease(drift)
		var feather := point + wind * ((.49 + .22 * i) * flight) - shaft * (.12 + .095 * i) * flight
		feather -= UP * (.13 + (.22 + .093 * i) * lift + .37 * drift * drift)
		var plume := (wind - shaft * .42 + UP * (.47 * sin(7.3 * drift + i) - .21)).normalized()
		var light := smoothstep(.0, .19, drift) * _fade(drift, .38)
		v.item("feather", feather, plume, .276 - .042 * i, PEARL, .78 * light, .58 + i * .91 + drift * 2.38)
		v.ribbon(feather - plume * .33, feather, .063, SILVER, .52 * light, 4, u)

# 王焕  腰平枪，枪缨先甩过枪背，翎羽随切风越过侧肩。
func _veteran(v, e, u: float, ready: bool) -> void:
	if e.studio and e.hero == "wang_huan":
		_studio_spear_wake(v, e, u, ready)
		return
	if ready:
		var haft := _pole(e)
		var head: Vector3 = e.hand + haft * 1.46
		v.line(e.hand, head, .053, SILVER, u)
		_tassel(v, head - haft * .22, e.side * .83 - haft * .28, u, u, SCARLET)
		v.ribbon(head + e.side * (u * 1.43), head, .26, PEARL, u, 4, u)
		return
	var a := _fade(u * 1.57, .32)
	var ang := -.25 - 2.39 * _ease(u * 2.15)
	var pole := _dir(e, ang)
	var waist: Vector3 = e.target + UP * 1.25
	var cap := waist + pole * 3.61
	v.item("spear", cap - pole * 1.94, pole, 3.88, SILVER, a)
	v.line(cap - pole * .91, cap, .069, PEARL, a)
	_tassel(v, cap - pole * .69, pole.cross(UP) * 1.61, u, a, SCARLET)
	# 长枪平切，枪风由缨下展开，领先端向外圆甩出。连续交点让刃纹贯穿整笔。
	var last: Vector3 = waist + _dir(e, ang + 3.87) * e.r * .61
	for i in 21:
		var t := float(i + 1) / 21.0
		var k := ang + 3.87 * (1.0 - t)
		var edge: Vector3 = waist + _dir(e, k) * e.r * (.61 + .22 * smoothstep(.0, .67, t))
		v.ribbon(last, edge, .16 + .39 * t, BLUE_STEEL, (.25 + .74 * t) * a, 0, u)
		last = edge
	v.ribbon(cap, last, .26, SILVER, a * .79, 4, u)
	for i in 5:
		var drift := _dir(e, 1.26 * i - PI * .62)
		var wind := -drift.cross(UP)
		var feather: Vector3 = waist + drift * e.r * (.32 + .38 * u) + wind * (u * 1.36) + UP * (sin(u * PI) * (.57 + .2 * i) - u)
		v.item("feather", feather, wind + UP * sin(9.4 * u + i), .81, PEARL, _fade(u), i + u * 4.2)
		v.ribbon(feather - wind * 1.42, feather, .19, SILVER, .67 * a, 4, u)

# 徐京  左转压腕，枪头从上方拖到脚侧，沟缘的碎鳞竖起后逐片翻落。
func _studio_furrow(v, e, u: float, ready: bool) -> void:
	var tip := _studio_tip(v, e, u, ready, UP * .18 + WING * .14, COPPER)
	var low: Vector3 = v.ground(tip, .058)
	if ready:
		v.ribbon(tip + UP * (.35 * u), tip, .093, DUST, u * .63, 4, u)
		v.puff(low, .18 + .18 * u, SOIL, .48 * u, 1, u)
		return
	var last: Vector3 = v.ground(e.pos + APRON * .66 + WING * .61, .031)
	for i in 10:
		var angle := .71 - .231 * (i + 1)
		var radial := APRON * cos(angle) + WING * sin(angle)
		var bank: Vector3 = v.ground(e.pos + radial * (.89 + .021 * i), .031)
		var flick := clampf(u * 1.15 - i * .014, .0, 1.)
		var lift := smoothstep(.0, .052, flick)
		v.ribbon(last, bank, .147 - .008 * i, SOIL, _fade(u) * lift, 4, u)
		var rise := bank + radial * (.18 + .14 * u) + UP * (.12 + .15 * u)
		v.ribbon(bank, rise, .24 + .12 * u, DUST, .61 * _fade(u, .42) * lift, 1, u)
		var chip := bank + radial * flick * .29 + UP * (.052 + (.18 + i * .028) * sin(PI * flick))
		v.item("scale", chip, radial, .149 + .021 * (i % 3), COPPER, _fade(flick, .64) * lift, flick * 9.1 + i)
		last = bank
	v.glow(last, .219, GILT, _fade(u * 1.94), 1.13)
	v.ribbon(tip, last, .077, GILT, _fade(u * 1.82), 0, u)

func _furrow(v, e, u: float, ready: bool) -> void:
	if e.studio:
		_studio_furrow(v, e, u, ready)
		return
	if ready:
		var point: Vector3 = e.hand + _pole(e) * 1.58
		var low: Vector3 = v.ground(point, .085)
		v.ribbon(e.left, point, .18, COPPER, u, 0, u)
		v.ribbon(point + UP * (1.13 * u), point, .39, DUST, u * .71, 4, u)
		v.puff(low, .39 + .52 * u, SOIL, .58 * u, 1, u)
		return
	var ang := -.66 + 2.35 * _ease(u * 2.17)
	var ray := _dir(e, ang)
	var toe: Vector3 = v.ground(e.target + ray * 3.19, .089)
	var shaft := (ray - UP * .35).normalized()
	v.item("spear", toe - shaft * 1.75, shaft, 3.5, COPPER, _fade(u * 1.67))
	v.glow(toe, .62, GILT, _fade(u * 1.94), 1.23)
	v.ribbon(toe - ray.cross(UP) * 1.69 + UP * .39, toe, .27, GILT, _fade(u * 1.82), 0, u)
	var last: Vector3 = v.ground(e.target + _dir(e, -2.21) * e.r * .65, .068)
	for i in 10:
		var radial := _dir(e, -2.21 + .39 * (i + 1))
		var bank: Vector3 = v.ground(e.target + radial * e.r * (.67 + i * .025), .068)
		var curl := bank + radial * (.71 + .42 * u) + UP * (.36 + .55 * u)
		var flick := clampf(u * 1.15 - i * .014, .0, 1.0)
		var lift := smoothstep(.0, .052, flick)
		v.ribbon(last, bank, .59 - .028 * i, SOIL, _fade(u) * lift, 4, u)
		v.ribbon(bank, curl, .97 + .55 * u, DUST, .81 * _fade(u, .42) * lift, 1, u)
		var flake := bank + radial * flick * .84 + UP * (.11 + (.5 + i * .056) * sin(PI * flick))
		v.item("scale", flake, radial, .47 + .06 * (i % 3), COPPER, _fade(flick, .64) * lift, flick * 9.1 + i)
		if i % 2 == 0:
			v.line(flake - radial * .24, flake + radial * .21, .046, GILT, lift * _fade(flick * 1.51), .79)
		last = bank

func _studio_whips(v, e, u: float, ready: bool) -> void:
	var cross: Vector3 = (e.hand + e.left) * .5 + e.dir * .59
	for s: float in [-1., 1.]:
		var palm: Vector3 = e.hand if s > .0 else e.left
		var side := WING * s
		var dye := GILT if s > .0 else SILVER
		if ready:
			var speed := u * u if s > .0 else u
			var guard := cross - side * (.53 * (1. - speed)) + UP * s * (.26 * (1. - speed))
			for j in 4:
				v.glow(palm.lerp(guard, .26 + j * .22), .065 + .013 * j, COPPER, speed * .78)
			v.ribbon(palm, guard, .054, PEARL, u, 0, u)
			continue
		var open := _ease(u * (2.23 if s > .0 else 1.85))
		var ring := sin(31. * u) * exp(-u * 6.8)
		var end := Vector3(.869, -.14, .41) if s > .0 else Vector3(.938, .206, .244)
		var rod := palm.direction_to(cross).lerp(end, open).normalized()
		var tip := palm + rod * .871 + UP * (.103 * ring * s)
		var heat := _fade(u * 1.48, .27)
		v.item("whip", palm + rod * .43, rod, .868, COPPER, heat * .29, u * s)
		v.line(tip - rod * .21, tip, .023, GILT, heat)
		var last := cross
		for i in 7:
			var t := float(i + 1) / 7.
			var knot := cross.lerp(tip, t) + (side * .15 - UP * s * .24) * sin(t * PI)
			v.ribbon(last, knot, .062 + .074 * sin(t * PI), dye, heat * .83, 0, u)
			last = knot
	if not ready and u < .52:
		v.glow(cross, .24, PEARL, _fade(u / .4), 1.09)
		v.burst(cross, UP + e.dir * .38, .61, SPARK, u / .52, 6, 0)

# 梅展  一手先动一手后压，合击只在交点溅火，末段是鞭梢弹震。
func _twin_whips(v, e, u: float, ready: bool) -> void:
	if e.studio:
		_studio_whips(v, e, u, ready)
		return
	var cross: Vector3 = e.target + e.dir * 1.67 + UP * 1.32
	for s in [-1.0, 1.0]:
		var palm: Vector3 = e.hand if s > 0.0 else e.left
		var side: Vector3 = e.side * s
		if ready:
			var speed := u * u if s > 0.0 else u
			var rod: Vector3 = cross + side * (1.28 * (1.0 - speed)) + UP * s * (.62 * (1.0 - speed))
			for j in 4:
				v.glow(palm.lerp(rod, .26 + j * .22), .12 + .044 * j, COPPER, speed * .88)
			v.ribbon(palm, rod, .12, PEARL, u, 0, u)
			continue
		var open := _ease(u * (2.23 if s > 0.0 else 1.85))
		var ring := sin(31.0 * u) * exp(-u * 6.8)
		var angle: float = -s * (.23 + 1.7 * open)
		var shaft: Vector3 = (_dir(e, angle) + UP * (s * (.19 + .28 * ring))).normalized()
		var grip: Vector3 = e.target + UP * 1.27 + side * (.29 - .76 * open)
		var cap := grip + shaft * 2.24
		var heat := _fade(u * 1.48, .27)
		v.item("whip", grip + shaft * 1.03, shaft, 2.42, COPPER, heat, u * s)
		v.line(cap - shaft * .57, cap, .074, GILT, heat)
		var dye := GILT if s > .0 else SILVER
		var last: Vector3 = cross + side * 1.19 - UP * (.43 * s)
		for i in 11:
			var t := float(i + 1) / 11.0
			var cut: float = angle * t + s * .61 * (1.0 - t)
			var r: float = lerpf(2.05, e.r * .68, t)
			var p: Vector3 = e.target + _dir(e, cut) * r + UP * (1.32 + s * (1.24 * t - .43 + ring * .33 * t))
			v.ribbon(last, p, .19 + .44 * sin(t * 2.26), dye, heat, 0, u)
			if i == 5 or i == 9:
				v.puff(p - UP * .45, .91 + u * .92, DUST, .57 * _fade(u), 1, u)
			last = p
		v.ribbon(cap, last, .19, dye, .72 * heat, 4, u)
	if not ready and u < .52:
		v.glow(cross, .61, PEARL, _fade(u / .4), 1.19)
		v.burst(cross, UP + e.dir * .38, 1.68, SPARK, u / .52, 6, 0)

# 人物志保留模型的完整长柄，短影只从前手外沿实枪延伸。反挑与下压的余影方向相反。
func _studio_tip(v, e, u: float, ready: bool, lag: Vector3, metal: Color, key := "spear") -> Vector3:
	var axis := _pole(e)
	var tip: Vector3 = e.left + axis * 1.08
	var gleam := smoothstep(.16, .83, u) if ready else _fade(u * 1.59, .32)
	v.glow(tip, .138, metal, .61 * gleam, .86)
	v.line(tip - axis * .26, tip, .022, PEARL, .86 * gleam, .89)
	if not ready:
		var after := (axis + lag * _ease(u * 3.1)).normalized()
		var fade := smoothstep(.0, .093, u) * _fade(u * 1.92, .29)
		v.item(key, tip - axis * .94 + after * .47, after, .94, metal, fade * .24, -1.08)
		v.ribbon(tip - axis * .94 + after * .58, tip, .12, metal, fade * .75, 0, u)
	return tip

func _studio_rising_point(v, e, u: float, ready: bool) -> void:
	var tip := _studio_tip(v, e, u, ready, -UP * .21 - WING * .08, GILT)
	var bank: Vector3 = v.ground(e.pos + WING * .74 + APRON * .48, .05)
	if ready:
		v.ribbon(bank, bank.lerp(tip, .31), .21, DUST, u * .52, 1, u)
		for j in 3:
			v.item("stone", bank + WING * (.142 * (j - 1)) + UP * (.03 + .064 * j * u), e.dir, .079, SOIL, u, j * u)
		return
	var lift := _ease(u * 2.18)
	var last := bank
	for i in 9:
		var t := float(i + 1) / 9.
		var edge := bank.lerp(tip, t) + WING * (.24 * sin(PI * t)) - UP * (.32 * sin(PI * t))
		v.ribbon(last, edge, .059 + .113 * sin(PI * t), GILT, _fade(u * 1.59) * (.57 + .36 * t), 0, u)
		last = edge
	for i in 6:
		var ridge := bank + WING * (i * .091 - .114) - APRON * (.114 * (i % 3))
		var rise := .61 + .411 * cos(3.93 * i)
		var scatter := WING * (.08 + .162 * sin(3.27 * i)) + APRON * (.29 * cos(2.34 * i))
		var curl := ridge + scatter * lift + UP * (rise * lift * (.69 - .49 * u))
		v.ribbon(ridge, curl, .24 + .093 * lift, DUST, _fade(u) * .54, 1, u)
		v.puff(curl, .29 + .17 * u, SOIL, _fade(u) * .38, 1, u)
		_clod(v, ridge, scatter, rise, .073 + .028 * (i % 3), minf(1., u * (1.46 - .18 * rise)), SOIL)

# 杨温  挑枪，地面的砂土贴着上挑路径掀开，落石只走各自的抛物线。
func _rising_point(v, e, u: float, ready: bool) -> void:
	if e.studio:
		_studio_rising_point(v, e, u, ready)
		return
	if ready:
		var head: Vector3 = e.hand + _pole(e) * 1.5
		var start: Vector3 = v.ground(e.pos + e.dir * 2.11 + e.side * .62, .079)
		v.line(e.left, head, .059, GILT, u)
		v.ribbon(start, head, .34, DUST, u * .72, 1, u)
		for j in 3:
			v.item("stone", start + e.side * (j - 1) * .39 + UP * (.11 + .14 * j * u), e.dir, .17, SOIL, u, j * u)
		return
	var toss := _ease(u * 2.18)
	var angle := -.21 - toss * 1.52
	var shaft := (_dir(e, angle) + UP * (.11 + .64 * toss)).normalized()
	var tip: Vector3 = e.target + UP * .94 + shaft * 3.3
	v.item("spear", tip - shaft * 1.86, shaft, 3.72, GILT, _fade(u * 1.53))
	v.line(tip - shaft * .81, tip, .079, PEARL, _fade(u * 1.53))
	# 枪挑起时留下一道贴地起、陡然向上收尖的弯钩。土幕只在枪尖下方跟进。
	var last: Vector3 = v.ground(e.target + _dir(e, .7) * 2.98, .12)
	for i in 11:
		var t := float(i + 1) / 11.0
		var radius := lerpf(2.98, 3.3 * sqrt(maxf(.0, 1.0 - shaft.y * shaft.y)), t) + .59 * sin(PI * t)
		var edge: Vector3 = e.target + _dir(e, lerpf(.7, angle, t)) * radius + UP * (.12 + (.82 + shaft.y * 3.3) * t * t)
		v.ribbon(last, edge, .26 + .49 * sin(PI * t), GILT, _fade(u * 1.59) * (.47 + .51 * t), 0, u)
		last = edge
	for i in 8:
		var radial := _dir(e, .43 * i - 2.2)
		var tangent := -radial.cross(UP)
		var ridge: Vector3 = v.ground(e.target + radial * e.r * (.46 + .24 * sin(i * 2.48)), .056)
		var high := 1.59 + .81 * cos(3.93 * i)
		var curl := ridge + tangent * 1.46 * toss + UP * (high * toss * (1.0 - .8 * u))
		v.ribbon(ridge - tangent * .51, curl, .81 + .24 * toss, DUST, _fade(u) * .76, 1, u)
		v.puff(curl, .83 + 1.02 * u, SOIL, _fade(u) * .61, 1, u)
		_clod(v, ridge, tangent * 1.34 + radial * 1.11, high, .19 + .09 * (i % 3), minf(1.0, u * (1.46 - .18 * high)), SOIL)

# 人物志沿 GovernorArc 的蓄势、出刀、挑腕三段刀向收光，起点始终跟右腕。
func _studio_dao_edge(v, e, u: float, ready: bool) -> void:
	var axis := Vector3(-.327, .197, .944)
	if ready:
		axis = Vector3(.693, -.16, .721).lerp(axis, smoothstep(.436, 1., u))
	else:
		axis = axis.lerp(Vector3(-.923, .344, .316), smoothstep(.0, .45, u))
	axis = axis.normalized()
	var guard: Vector3 = e.hand + axis * .33 - UP * .032
	var glint := smoothstep(.42, .96, u) if ready else _fade(u * 1.52, .33)
	v.glow(guard, .128, GILT, glint * .71, .93)
	var draw_out := .0 if ready else _ease(u * 2.68)
	var last := guard
	for i in 8:
		var t := float(i + 1) * .125
		var edge := guard + axis * (.87 * t) + UP * (.115 * t * t * t - (.063 + .13 * draw_out) * sin(PI * t))
		v.ribbon(last, edge, .057 + .11 * sin(PI * t) * draw_out, SILVER, .81 * glint, 0, u)
		last = edge
	if ready:
		return
	# 刀影护盘在本地轴的 -.21 处。绕实刀的护手翻出短影，与刀锋同时收住。
	var echo := (axis - UP * (.17 * draw_out)).normalized()
	var speed := smoothstep(.0, .11, u) * _fade(u / .45, .36)
	v.item("dao", guard + echo * .224, echo, 1.068, SILVER, .23 * speed, -1.47)
	# 三片铜鳞依次擦过护手、刀腹、刃尖。外翻时从各自擦点带出短火星。
	for i in 3:
		var fall := clampf((u - .055 * i) * 1.37, .0, 1.)
		var slip := _ease(fall)
		var root := guard + axis * (.042 + .257 * i) - UP * .058
		var ray: Vector3 = axis * (.09 + .05 * i) + e.dir * (.106 + .044 * i)
		var chip := root + ray * slip - UP * ((.151 + .074 * i) * slip + .48 * fall * fall)
		var heat := smoothstep(.0, .1, fall) * _fade(fall, .35)
		var turn := (axis * .53 - UP * (.85 - .29 * sin(fall * TAU + i))).normalized()
		v.item("scale", chip, turn, .244 - .041 * i, COPPER, .83 * heat, .62 + .84 * i + 5.7 * fall)
		v.ribbon(root, chip, .049, SPARK, .79 * heat, 0, u)
		v.line(root, root + (chip - root) * .58 + axis * .059, .016, GILT, .86 * heat, 1.06)

# 荆忠  短刀反挑。前手护住胸口，亮刃贴腰向外挑，甲片从外缘擦过。
func _back_cut(v, e, u: float, ready: bool) -> void:
	if e.studio:
		_studio_dao_edge(v, e, u, ready)
		return
	if ready:
		var back: Vector3 = e.hand + _dir(e, -.86 + 1.19 * u) * .91 + UP * (.42 * u - .23)
		v.ribbon(back - e.side * .36 - UP * .59, back, .24, COPPER, u, 4, u)
		v.line(e.hand, back, .071, SILVER, u)
		v.item("scale", e.left + UP * .11, UP + e.dir * .51, .39, COPPER, u * .84, .93)
		return
	var rise := _ease(u * 2.72)
	var ang := -.26 + 2.39 * rise
	var arm := (_dir(e, ang) + UP * (.19 + .21 * rise)).normalized()
	var waist: Vector3 = e.target + UP * .92
	var bright := _fade(u * 1.61, .14)
	v.item("dao", waist + arm * 1.26, arm, 1.78, SILVER, bright, -.61)
	v.arc(waist, atan2(arm.z, arm.x), 2.48, BLUE_STEEL, -.32, bright * .48, .61)
	var last: Vector3 = waist + _dir(e, ang - 1.94) * 2.14 - UP * .34
	for i in 10:
		var t := float(i + 1) * .1
		var edge := waist + _dir(e, ang - 1.94 * (1.0 - t)) * (2.14 + .39 * sin(t * PI)) + UP * (1.07 * t * t - .34)
		v.ribbon(last, edge, .19 + .28 * t, SILVER, bright, 0, u)
		last = edge
	for i in 8:
		var ray := _dir(e, .487 * i - 1.52)
		var slide := ray.cross(UP)
		var glint: Vector3 = waist + ray * (1.78 + .29 * sin(i * 1.5)) + UP * (.11 * i - .52)
		var fall := minf(1.0, u * (1.06 + .14 * sin(i * 2.1)))
		var falloff := _fade(fall) * _fade(u)
		var curl: Vector3 = glint + (slide * 2.28 + ray * (e.r * .49)) * _ease(fall) + UP * (fall * (3.13 - fall * (3.44 + .11 * i)))
		v.item("scale", curl, slide + UP * sin(8.2 * u + i), .41, COPPER, falloff, 9.71 * u + i)
		v.ribbon(glint, curl + slide * .09, .13, SPARK, bright, 0, u)
		v.line(curl - slide * (.29 + .28 * sin(PI * u)), curl, .058, GILT, falloff, 1.13)

# 闻达  大刀斜下截住去路，刀背砸到停点以后只余砂土向两边翻落。
func _studio_great_blade(v, e, u: float, ready: bool) -> void:
	var tip := _studio_tip(v, e, u, ready, UP * .21 - WING * .18, COPPER, "glaive")
	var groove: Vector3 = v.ground(e.pos + APRON * .547, .042)
	if ready:
		for s: float in [-1., 1.]:
			v.ribbon(groove + WING * s * (1.19 - .69 * u), groove, .071, SOIL, u * .71, 4, u)
		return
	var bite := _ease(u * 4.1)
	var lip := groove + WING * .91
	var last := tip
	for j in 7:
		var t := float(j + 1) / 7.
		var edge := tip.lerp(lip, t) + WING * (.23 * sin(PI * t))
		v.ribbon(last, edge, .073 + .153 * t, COPPER, _fade(u * 2.1, .33) * (.42 + .49 * t), 0, u)
		last = edge
	v.glow(lip, .27, GILT, _fade(u * 2.23), 1.13)
	for i in 9:
		var base := groove + WING * (.234 * (i - 4)) - APRON * (.009 * (i - 4) * (i - 4))
		var normal := APRON * (1. if i % 2 == 0 else -1.)
		var ridge := base + normal * (.128 + .237 * bite) + UP * (.079 + .18 * u)
		if i > 0:
			v.ribbon(last, base, .164 - .014 * absf(i - 4), SOIL, _fade(u), 4, u)
		last = base
		v.ribbon(base, ridge, .291 + .17 * u, DUST, .59 * _fade(u), 1, u)
		_clod(v, base, normal * (.37 + .12 * sin(i * 2.7)) - WING * .14, .496 - .051 * absf(i - 4), .161 - .016 * absf(i - 4), u, SOIL)

func _great_blade(v, e, u: float, ready: bool) -> void:
	if e.studio:
		_studio_great_blade(v, e, u, ready)
		return
	var r: float = e.r
	var groove: Vector3 = v.ground(e.target + e.dir * r * .29, .067)
	if ready:
		var high: Vector3 = e.hand + _pole(e) * 1.73
		v.line(e.left, high, .093, GILT, u)
		v.ribbon(high + e.side * .67 + UP * 1.23, high, .43, SILVER, u, 0, u)
		for s in [-1.0, 1.0]:
			v.ribbon(groove + e.side * s * (3.18 - 1.68 * u), groove, .21, SOIL, u * .78, 4, u)
		return
	var bite := _ease(u * 4.1)
	var hilt: Vector3 = e.target + UP * 1.21
	var ray: Vector3 = (e.dir * .76 - e.side * (.54 + bite * .37) - UP * (.24 + .21 * bite)).normalized()
	var metal := _fade(u * 1.61, .39)
	v.item("glaive", hilt + ray * 1.36, ray, 4.05, COPPER, metal, -1.13)
	var tip := hilt + ray * 3.38
	v.ribbon(hilt + ray * 2.16, tip, .28, PEARL, metal, 0, u)
	var last: Vector3 = groove + e.side * 3.72 + UP * 3.19
	for j in 7:
		var t := float(j + 1) / 7.0
		var sweep: Vector3 = (groove + e.side * 3.72 + UP * 3.19).lerp(tip, t) + UP * (.72 * sin(t * PI))
		v.ribbon(last, sweep, .26 + .81 * t, COPPER, _fade(u * 2.1, .33) * (.32 + .65 * t), 0, u)
		last = sweep
	v.glow(tip, .71, GILT, _fade(u * 2.23), 1.17)
	for i in 11:
		var side: Vector3 = e.side * (.171 * (i - 5))
		var normal: Vector3 = e.dir * (1.0 if i % 2 == 0 else -1.0)
		var base: Vector3 = v.ground(groove + (side - e.dir * (.007 * (i - 5) * (i - 5))) * r, .065)
		var ridge := base + normal * (.39 + 1.09 * bite) + UP * (.15 + .56 * u)
		if i > 0:
			v.ribbon(last, base, .61 - .053 * absf(i - 5), SOIL, _fade(u), 4, u)
		last = base
		v.ribbon(base, ridge, 1.04 + .49 * u, DUST, .82 * _fade(u), 1, u)
		_clod(v, base, normal * (1.49 + .51 * sin(i * 2.7)) - e.side * .81, 1.31 - .13 * absf(i - 5), .51 - .046 * absf(i - 5), u, SOIL)

# WarBeat 和 MarshalOrder 的掌心在动作第 10、18 帧触及模型腰鼓。
# 两拍只驱动鼓皮、旗绸和铃舌，实际治疗与强化都在首拍一次结算。
func _beat(sec: float, second_force := .82) -> float:
	var first := maxf(0.0, 1.0 - sec / .21)
	var second := maxf(0.0, 1.0 - absf(sec - 8.0 / 30.0) / .18)
	return maxf(first * first, second * second * second_force)

# 两声鼓响，后排高旗先展，前排小旗随后向外翻开。中间留给鼓掌和朱袍。
func _studio_war_beat(v, e, u: float, ready: bool) -> void:
	var a := smoothstep(.12, .74, u) if ready else _fade(u, .59)
	var pulse := u * u if ready else _beat(e.age)
	var cue: Vector3 = e.hand - WING * .21 + UP * .046
	v.glow(cue, .143, JADE, a * .69, .93)
	v.ribbon(cue, cue - WING * .13 - UP * (.23 + .056 * pulse), .061, GILT, a, 6, u)
	v.glow(e.left, .116 + .14 * pulse, PEARL, pulse, 1.07)
	for s: float in [-1., 1.]:
		var wing := WING * s
		for row in 2:
			var outer := row == 1
			var foot: Vector3 = v.ground(e.pos + wing * (.97 if outer else .64) + APRON * (.29 if outer else -.58), .012)
			var delay := (.019 if s > .0 else .0) + (8.0 / 30.0 if outer else .0)
			var sec: float = (u - 1.0) * e.duration - delay if ready else e.age - delay
			var crest := clampf((sec + .12) / .43, .0, 1.)
			var start: Vector3 = foot - wing * .46 + UP * (.26 if outer else .51)
			var edge := start.lerp(foot, _ease(crest))
			v.ribbon(start.lerp(foot, crest * .61), edge, .082, JADE, sin(PI * crest) * .76, 0, u)
			if sec < .0:
				continue
			var rise := _ease(sec / .23)
			var height := (.61 if outer else 1.08) * (.32 + .68 * rise)
			var mast := (UP + wing * (.26 - .18 * rise) - APRON * .065).normalized()
			var fold := sin(sec * 8.56 + row + s) * .21
			var wind := (wing - APRON * (.46 + fold)).normalized()
			var head := foot + mast * height
			var knot := head + wind * (.27 * height) + UP * (.059 * fold)
			var tail := head + wind * (.66 * height) + UP * (.17 * fold - .053)
			var lit := a * smoothstep(.0, .07, sec)
			_banner(v, foot, mast, wind, height, lit * .93)
			v.ribbon(head, knot, .073, SCARLET, lit, 6, u)
			v.ribbon(knot, tail, .051, SCARLET, lit * .85, 6, u)
			v.line(knot, tail, .014, PEARL, lit * .61, .72)
			v.glow(edge + UP * .037, .18, GILT, sin(PI * crest), .93)
			v.puff(foot + UP * .091, .43, DUST, lit * _fade(sec / .58) * .49, 1, sec / .58)

func _war_beat(v, e, u: float, ready: bool) -> void:
	if e.studio:
		_studio_war_beat(v, e, u, ready)
		return
	if ready:
		var plume: Vector3 = e.hand + UP * (.15 + .43 * u)
		v.line(e.hand, plume, .062, JADE, u)
		_tassel(v, plume, -e.dir * .53 - e.side * (.14 + .42 * u), u, u, GILT)
		for s in [-1.0, 1.0]:
			var cloth: Vector3 = e.left + e.side * s * (.78 - .56 * u) - e.dir * .61
			v.ribbon(cloth + UP * (.51 + .48 * u), e.left, .21, WINE, u, 6, u)
			v.item("banner", cloth, UP - e.dir * .38, .91, SCARLET, .72 * u, s * .78)
		return
	var pulse := _beat(e.age)
	var a := _fade(u, .59)
	if pulse > .0:
		v.glow(e.left, .55 + pulse * .38, PEARL, pulse, 1.17)
		for s in [-1.0, 1.0]:
			v.ribbon(e.left, e.left + e.side * s * (1.39 - .71 * pulse) + UP * .4, .23, GILT, pulse, 4, u)
	# 内四旗先接令，外八旗随第二拍接力。每个旗脚独立贴地，旗面沿切向展开。
	for i in 12:
		var inner := i < 4
		var n := i if inner else i - 4
		var angle := (PI * .5 * n + PI * .25) if inner else (PI * .25 * n + PI * .125)
		var d := _dir(e, angle)
		var wind := d.cross(UP)
		var delay := (.018 * n) if inner else (8.0 / 30.0 + .019 * n)
		var sec: float = e.age - delay
		var rise := _ease(maxf(0.0, sec) / .23)
		var base: Vector3 = v.ground(e.target + d * e.r * (.39 if inner else .89), .06)
		if sec < .0:
			var lead := clampf((sec + .33) / .33, .0, 1.0)
			if lead > .0:
				v.ribbon(base - d * (3.19 - 2.81 * lead), base, .13, GILT, lead * .82, 4, u)
			continue
		var height := (2.23 if inner else 1.76) * (.32 + .68 * rise)
		var pole := (UP + d * (.41 - .35 * rise) - wind * .096).normalized()
		var head := base + pole * height
		var fold := sin(sec * 8.56 + n) * .35
		var flutter := (wind + d * (fold + .27)).normalized()
		var knot := head + flutter * (.79 * rise) + UP * (.13 * fold)
		var end := head + wind * ((.91 + rise) * (1.0 if inner else .82)) + UP * (fold - .32)
		var lit := a * smoothstep(.0, .07, sec)
		_banner(v, base, pole, flutter, height, lit * .92)
		if inner:
			v.line(base, head, .042, GILT, lit * .74, .79)
			# 两拍依次传到旗脚，青玉色的亮边与绛红旗面分开，不盖住骑者。
			var crest := sec * 3.75 if sec < 8.0 / 30.0 else (sec - 8.0 / 30.0) / .52
			if crest < 1.0:
				var start: Vector3 = e.target + UP * 1.53 + d * .89
				var to := base + UP * .33
				var edge := start.lerp(to, _ease(crest))
				v.ribbon(start.lerp(to, crest * .57), edge, .41, JADE, .79 * sin(crest * PI), 0, crest)
				v.glow(edge, .39, GILT, sin(crest * PI), .93)
		v.ribbon(head, knot, .39 - .12 * u, SCARLET, lit * .93, 6, u)
		v.ribbon(knot, end, .29 - .12 * u, SCARLET, lit * .87, 6, u)
		v.line(knot + UP * .056, end + UP * .046, .037, PEARL, lit * .71, .77)
		if sec < .58 and n % 2 == 0:
			v.puff(base + UP * (.11 + rise * .17), 1.08, DUST, lit * _fade(sec / .58) * .48, 1, sec / .58)

# 短木架使用长棍的包铜两端。按实物杆径缩放横截面，鼓脚收短时仍能看清交叉处。
func _drum_wood(v, start: Vector3, end: Vector3, diameter: float, hue: Color, a: float) -> void:
	var spine := end - start
	var axis := spine.normalized()
	var x := (UP if absf(axis.y) < .99 else Vector3.RIGHT).cross(axis).normalized()
	var width := diameter / .032
	v.prop("club", start.lerp(end, .5), Basis(x * width, axis.cross(x) * width, spine), hue, a)

# 第二拍从相反方向补一次力，随后自然衰减。吊钱迟于铃口，不与铃身焊死在同一条轴上。
func _bell_swing(sec: float) -> float:
	if sec <= .0:
		return .0
	var next := maxf(.0, sec - 8. / 30.)
	return .76 * sin(sec * 12.6) * exp(-3.6 * sec) - .64 * sin(next * 12.6) * exp(-3.6 * next)

# 每面架鼓后设一根横梁，两枚小铃下悬。鼓槌朝前，铃在后，错开腰鼓和双手。
func _studio_marshal(v, e, u: float, ready: bool) -> void:
	var pulse := u * u if ready else _beat(e.age)
	var strike := u * u if ready else _beat(e.age, 1.)
	var a := smoothstep(.0, .53, u) if ready else _fade(u)
	var swing := .0 if ready else _bell_swing(e.age - .06)
	var lag := .0 if ready else _bell_swing(e.age - .102)
	if ready:
		v.item("tablet", e.hand + e.dir * .15, e.dir - UP * .39, .27, GILT, u * .58, u * .48)
	else:
		v.glow(e.left, .16 + .14 * pulse, GILT, pulse, 1.07)
	for s: float in [-1., 1.]:
		var wing := WING * s
		var size := .534 if s < .0 else .47
		var base: Vector3 = v.ground(e.pos + wing * 1.026 + APRON * .14, .016)
		var face := (UP * .78 - wing * .32 + APRON * .54).normalized()
		var drum := base + UP * (size * .89 + .021 * pulse)
		var skin := drum + face * (size * .498)
		var head := skin + face * (.05 + .18 * (1. - strike))
		var stick := (-wing * .72 + UP * (.21 + .29 * (1. - strike)) + APRON * .39).normalized()
		var post := base - APRON * .42
		var beam := post + UP * (.72 + size * 1.1)
		v.item("club", post.lerp(beam, .5), UP, post.distance_to(beam), COPPER, a)
		v.item("club", beam, wing, .78, COPPER, a)
		v.item("drum", drum, face, size, WINE, a)
		_drum_wood(v, head, head + stick * .387, .021, GILT, a)
		v.item("stone", head, face, .122, COPPER, a, s * .19)
		v.ribbon(head + stick * .24, head + stick * .37 - UP * .13, .054, SCARLET, a, 6, u)
		v.glow(skin, .23, PEARL, a * (.18 + pulse * .82), 1.05)
		for j: float in [-1., 1.]:
			var foot := base + wing * (j * .181)
			var mount := drum - wing * (j * .137)
			_drum_wood(v, foot, mount, .031, COPPER, a)
			var ring := beam + wing * (.217 * j)
			var axis := (UP + wing * (.54 * swing)).normalized()
			var clapper := ring - axis * .31 + wing * (.102 * (swing - lag))
			v.item("bell", ring - axis * .124, axis, .254, GILT, a, .32 * j)
			v.line(ring - axis * .188, clapper, .013, COPPER, a, .59)
			v.item("coin", clapper, APRON, .059, COPPER, a, u * 8.2)
		if ready:
			continue
		var elapsed: float = e.age - 8.0 / 30.0 if e.age >= 8.0 / 30.0 else e.age
		var echo := minf(1., elapsed * 3.75)
		v.arc(skin + face * (.053 + echo * .19), atan2(wing.z, wing.x) + .88, .18 + echo * .23, GILT, .39, .72 * sin(PI * echo), .73)
		var peak := base + APRON * (.21 + .31 * _ease(u * 1.61)) + UP * (.082 + .17 * sin(PI * u))
		for j: float in [-1., 1.]:
			var end := peak + wing * (.389 * j) - APRON * .25
			v.ribbon(end, peak, .113, GILT, .78 * a, 0, u)
			var fleck := peak.lerp(end, .62) + UP * (.11 + sin(PI * u) * (.29 + .13 * j))
			v.item("scale", fleck, wing + UP * sin(u * TAU + j), .103, GILT, a, u * 6.7 + j)
			v.glow(fleck, .11, PEARL, a * .72, .88)

func _marshal(v, e, u: float, ready: bool) -> void:
	if e.studio:
		_studio_marshal(v, e, u, ready)
		return
	var pulse := u * u if ready else _beat(e.age)
	# 次拍亮度稍弱，槌头仍要触到鼓面。
	var strike := u * u if ready else _beat(e.age, 1.)
	var a := smoothstep(.0, .53, u) if ready else _fade(u)
	var origin: Vector3 = e.pos if ready else e.target
	if ready:
		v.line(e.hand + UP * (u * 1.08), e.hand, .074, PEARL, u)
		v.item("tablet", e.hand + e.dir * .29, e.dir - UP * .39, .54, GILT, u * .72, u * .48)
	else:
		v.glow(e.left, .46 + .53 * pulse, GILT, pulse, 1.3)
	# 侧鼓朝内上方。掌落时槌头贴近鼓面，随鼓皮回弹。高低鼓错开音色的视觉重心。
	for s: float in [-1.0, 1.0]:
		var lateral: Vector3 = e.side * s
		var size := 1.34 if s > .0 else 1.09
		var face: Vector3 = (UP * .78 - lateral * .37 + e.dir * .44).normalized()
		var base: Vector3 = v.ground(origin + lateral * 1.96 - e.dir * (.53 + s * .84), .045)
		var drum := base + UP * (size * .96 + (.17 * (u - 1.0) if ready else -.041 * pulse))
		var skin := drum + face * (size * .498)
		# 槌柄末端为支点。起落时槌头走圆弧，触皮时只压进半指。
		var tangent: Vector3 = (lateral * .53 - e.dir * (.8 * s)).slide(face).normalized()
		var length := .96 + .13 * size
		var anchor := skin + face * .146 + (tangent * cos(.29) + face * sin(.29)) * length
		var pitch := .29 - (.49 + .046 * s) * (1. - strike)
		var stick := tangent * cos(pitch) + face * sin(pitch)
		var head := anchor - stick * length
		# 鼓脚用交叉木架承托，鼓面回弹时两只脚仍贴地。
		for leg: float in [-1.0, 1.0]:
			var foot: Vector3 = base + e.dir * (.57 * leg * size)
			var mount: Vector3 = drum - e.dir * (.43 * leg * size)
			_drum_wood(v, foot, mount, .099, COPPER, a)
		v.item("drum", drum, face, size, WINE, a)
		_drum_wood(v, head, anchor, .077, GILT, a)
		v.item("stone", head, face, .354, COPPER, a, s * .19)
		var knot := head + stick * .157
		v.ribbon(knot, knot + lateral * .49 - UP * (.33 + .23 * (1. - pulse)), .206, SCARLET, a, 6, u)
		v.glow(skin, .71, PEARL, a * (.16 + pulse * .84), 1.05)
		if not ready and pulse > .0:
			v.ribbon(skin, skin + face * (.73 + .77 * (1.0 - pulse)), .73, GILT, pulse * .57, 4, u)
		if not ready:
			var elapsed: float = e.age - 8.0 / 30.0 if e.age >= 8.0 / 30.0 else e.age
			var echo := minf(1.0, elapsed * 3.75)
			var back := skin + face * (.24 + echo * .81)
			v.arc(back, atan2(lateral.z, lateral.x) + .88, .52 + echo * .71, GILT, .39, .58 * sin(PI * echo), .73)
	if ready:
		return
	# 声浪走到 .73 倍半径时才带动军铃。第二道浪从第二拍起步，在首道浪后方收掉。
	var duration := maxf(.001, e.duration)
	var arrival := duration * (1. - pow(1. - (.73 - .14) / .77, 1. / 3.)) / 1.61
	var swing := _bell_swing(e.age - arrival)
	var lag := _bell_swing(e.age - arrival - .052)
	var wave := _ease(u * 1.61)
	var follow: float = (e.age - 8. / 30.) / duration
	var answer := _ease(follow * 1.61)
	var echo_alpha := smoothstep(.0, .07, follow) * _fade(follow / .59, .46)
	for i in 4:
		var d := _dir(e, PI * .5 * i + .69)
		var tang := d.cross(UP)
		var root: Vector3 = v.ground(e.target + d * e.r * .73, 1.77)
		var axis := (UP + tang * swing).normalized()
		var bell := root - axis * .52
		var clapper := root - axis * 1.19 + tang * (.38 * (swing - lag))
		v.item("bell", bell, axis, 1.13, GILT, a, .31 * i)
		v.line(bell - axis * .36, clapper, .038, COPPER, a, .59)
		v.item("coin", clapper, d, .25, COPPER, a, u * 8.2)
		v.ribbon(root, root - d * 1.51 + UP * (.24 + .25 * swing) - tang * (.52 * lag), .22, WINE, a, 6, u)
		var peak: Vector3 = v.ground(e.target + d * e.r * (.14 + wave * .77), .24 + .46 * sin(PI * u))
		var span := .69 + 1.92 * wave
		v.ribbon(peak - tang * span - d * .41, peak, .51, GILT, .76 * a, 0, u)
		v.ribbon(peak, peak + tang * span - d * .41, .51, GILT, .76 * a, 0, u)
		if echo_alpha > .0:
			var rear: Vector3 = v.ground(e.target + d * e.r * (.14 + answer * .77), .31)
			var curl := tang * (.54 + answer * 1.47)
			v.ribbon(rear - curl - d * .34, rear, .28, PEARL, .67 * echo_alpha, 0, follow)
			v.ribbon(rear, rear + curl - d * .34, .28, PEARL, .67 * echo_alpha, 0, follow)
		for j: float in [-1., 1.]:
			var dust := peak + tang * (j * span * .64) + UP * (.25 + sin(PI * u) * (1.12 + .28 * j))
			v.item("scale", dust, d + UP * sin(u * TAU + j), .35 + .04 * j, GILT, a, u * 6.7 + j)

# 人物志的断环以当帧两手中点为断口，赤流沿各自小臂收回，不横越脸部。
func _studio_chain(v, e, u: float, ready: bool) -> void:
	var middle: Vector3 = (e.hand + e.left) * .5 + APRON * .07
	if ready:
		for i in 9:
			var t := float(i) * .125
			var ring: Vector3 = e.left.lerp(e.hand, t) + APRON * (.07 * sin(t * PI)) - UP * ((1. - u) * sin(t * PI) * .19)
			v.item("link", ring, e.hand - e.left, .162, BLUE_STEEL, smoothstep(.0, .43, u), PI * .5 * (i % 2))
		v.line(e.left, e.hand, .017, SPARK, u * u)
		v.glow(middle, .153, GILT, u * u)
		return
	if u < .43:
		v.burst(middle, UP + e.dir, .52, SPARK, u / .43, 4, 0)
	var gather := _ease((u - .13) * 1.32)
	for s: float in [-1., 1.]:
		var palm: Vector3 = e.hand if s < .0 else e.left
		var wing := WING * s
		for i in 4:
			var t := minf(1., u * (1.47 + .115 * i))
			var ring := middle + wing * (.089 + .094 * i + t * (.77 - .064 * i)) + APRON * ((.19 - .13 * i) * t)
			ring.y += t * (.88 - .23 * i) - t * t * (1.56 - .23 * i)
			v.item("link", ring, wing + UP * sin(t * 8. + i), .172, BLUE_STEEL, _fade(t), i * PI * .5 + t * 9.)
			if i % 2 == 0:
				v.ribbon(ring - wing * .23 + UP * (.21 * t - .13), ring, .064, GILT, _fade(t), 0, u)
		var cuff: Vector3 = palm - e.dir * .21 + wing * .092
		var last: Vector3 = palm
		for j in 8:
			var t := float(j + 1) / 8.
			var angle := s * (t * TAU + u * 7.)
			var coil: Vector3 = palm.lerp(cuff, t) + (UP * sin(angle) + wing * cos(angle)) * (.176 - .081 * gather)
			v.ribbon(last, coil, .104 - t * .037, SCARLET, _fade(u, .73), 3, u)
			last = coil
		v.glow(cuff, .167, SPARK, _fade(u), .86)

# 困兽死战是自身强化。来回的两股气只沿施法者双臂收束，不向敌人牵线。
func _broken_chain(v, e, u: float, ready: bool) -> void:
	if e.studio:
		_studio_chain(v, e, u, ready)
		return
	var chest: Vector3 = e.pos + UP * 1.31 + e.dir * .22
	var middle: Vector3 = (e.hand + e.left) * .5 + e.dir * .12 if ready else e.origin + UP * 1.54 + e.dir * .37
	if ready:
		for i in 9:
			var w := i * .125
			var link: Vector3 = e.left.lerp(e.hand, w) + e.dir * (.12 * sin(w * PI)) - UP * ((1.0 - u) * sin(w * PI) * .33)
			v.item("link", link, e.hand - e.left, .32, BLUE_STEEL, smoothstep(.0, .43, u), PI * .5 * (i % 2))
		v.line(e.left, e.hand, .04, SPARK, u * u)
		v.glow(middle, .32, GILT, u * u)
		return
	if u < .43:
		v.burst(middle, UP + e.dir, 1.39, SPARK, u / .43, 4, 0)
	var draw_in := _ease((u - .13) * 1.32)
	for s in [-1.0, 1.0]:
		var palm: Vector3 = e.hand if s > .0 else e.left
		var side: Vector3 = e.side * s
		var arm: Vector3 = palm - chest + side * (.92 - .72 * draw_in) + e.dir * .33
		for i in 4:
			var t := minf(1.0, u * (1.47 + .115 * i))
			if t >= 1.:
				continue
			var f := minf(t / .74, 1.)
			var hop := maxf(.0, (t - .74) / .26)
			var ring: Vector3 = middle + side * (.18 + .23 * i + t * (2.04 - .19 * i)) + e.dir * ((.51 - .34 * i) * t)
			var ground: Vector3 = v.ground(ring, .084)
			ring.y = lerpf(middle.y, ground.y, f * f) + f * (1. - f) * (2.97 - .91 * i) + .69 * hop * (1. - hop)
			v.item("link", ring, side + UP * sin(t * 8.0 + i), .43, BLUE_STEEL, _fade(t, .8), i * PI * .5 + f * 8.3 + hop * 1.1)
			if i % 2 == 0 and t < .74:
				v.ribbon(ring - side * .61 + UP * (t - .31), ring, .17, GILT, _fade(f), 0, u)
			elif i % 2 == 1 and hop > .0:
				v.line(ground, ground + side * .46 + UP * .11, .039, SPARK, _fade(hop))
		var last := chest
		for j in 9:
			var t := float(j) / 8.0
			var w := (1.0 - .76 * draw_in) * (1.0 - t) + .03
			var angle: float = s * (t * TAU + u * 7.0)
			var coil: Vector3 = chest + arm * w + (UP * sin(angle) + e.dir * cos(angle)) * (.27 + .28 * w)
			if j > 0:
				v.ribbon(last, coil, .37 - t * .14, SCARLET, _fade(u, .73), 3, u)
			if j % 3 == 0:
				v.glow(coil, .24, SPARK, _fade(u), .97)
			last = coil
		v.line(palm, palm + (side + e.dir) * .57, .077, GILT, _fade(u))
	v.puff(chest, .72 + .49 * draw_in, WINE, _fade(u, .71) * .66, 3, u)

func _studio_seal(v, e, u: float, ready: bool) -> void:
	var breast: Vector3 = e.pos + UP * 1.426 + e.dir * .393
	var lift: Vector3 = e.hand + UP * .22 + e.dir * .14
	var press := .0 if ready else _ease(u * 3.6)
	var crown := lift.lerp(breast + APRON * .074, press)
	var gold := smoothstep(.0, .68, u) if ready else _fade(u * 1.87, .48)
	var seal := Basis(-e.side, UP, e.dir).rotated(-e.side, press * 1.13)
	v.prop("seal", crown, seal.scaled(Vector3.ONE * .367), GILT, gold)
	for s: float in [-1., 1.]:
		var wing := WING * s
		var palm: Vector3 = e.left if s > .0 else e.hand
		if ready:
			v.ribbon(crown, crown + wing * .13 - UP * (.34 * u), .076, SCARLET, gold, 6, u)
			v.item("paper", crown + wing * (.19 - .07 * u), UP + wing * .29, .244, PEARL, gold, .49 * s)
			continue
		var sweep := sin(PI * _ease(u * .96))
		var hem: Vector3 = e.pos + wing * (.41 + .41 * sweep) + UP * (.81 + u * .36)
		var fold := hem + APRON * (.28 + .11 * sin(u * TAU)) + UP * (.12 * s)
		var crest := fold + UP * (.42 - .23 * u) - wing * .12
		var silk := _fade(u, .66)
		v.ribbon(palm, hem, .096, WINE, silk, 6, u)
		v.ribbon(hem, fold, .153, SCARLET, silk, 6, u)
		v.ribbon(fold, crest, .137, SCARLET, silk, 6, u)
		v.ribbon(crest, breast, .089, WINE, silk, 6, u)
		v.line(hem + UP * .049, fold + UP * .049, .019, GILT, silk, .84)
		for i in 3:
			var t := fmod(u * 1.37 + float(i) / 3., 1.)
			var fleck := crest.lerp(breast, t) + wing * (.068 * sin(t * TAU + i))
			v.glow(fleck, .092, SPARK, silk * sin(PI * t), .93)
	if ready:
		return
	var mark := _fade(u, .75) * smoothstep(.12, .25, u)
	var width := .177 + .043 * exp(-u * 7.1) * sin(u * 29.8)
	var across: Vector3 = e.side * width
	var up := -seal.z * width
	for s: float in [-1., 1.]:
		v.line(breast - across + up * s, breast + across + up * s, .029, SCARLET, mark, 1.09)
		v.line(breast + across * s + up, breast + across * s - up, .029, SCARLET, mark, 1.09)
	v.line(breast - across * .77, breast + across * .77, .024, SPARK, mark)
	v.line(breast - up * .67, breast + up * .67, .025, GILT, mark)
	v.puff(breast, .45, WINE, mark * .49, 3, u)

func _red_seal(v, e, u: float, ready: bool) -> void:
	if e.studio:
		_studio_seal(v, e, u, ready)
		return
	var breast: Vector3 = e.pos + UP * 1.31 + e.dir * .59
	var angle := .0 if ready else _ease(u * 3.6) * 1.13
	var lift: Vector3 = e.hand + UP * .89 + e.dir * .26
	var crown: Vector3 = lift if ready else lift.lerp(breast + e.dir * .17 + UP * .08, _ease(u * 3.6))
	var gold := smoothstep(.0, .68, u) if ready else _fade(u * 1.87, .48)
	# 印底在局部 -Y，翻掌后斜压向胸襟，印面和朱印沿同一斜面交替显露。
	var face: Vector3 = -e.side
	var seal := Basis(face, UP, e.dir).rotated(face, angle)
	v.prop("seal", crown, seal.scaled(Vector3.ONE * .91), GILT, gold)
	for s in [-1.0, 1.0]:
		var side: Vector3 = e.side * s
		var palm: Vector3 = e.left if s < .0 else e.hand
		if ready:
			v.ribbon(crown, crown + side * .37 - UP * (.79 * u), .19, SCARLET, gold, 6, u)
			v.item("paper", crown + side * (.43 - .17 * u), UP + side * .29, .61, PEARL, gold, .49 * s)
			continue
		var sweep := sin(PI * _ease(u * .96))
		var hem: Vector3 = e.pos + side * (.59 + .91 * sweep) + UP * (.56 + u * .61)
		var fold: Vector3 = hem + e.dir * (.64 + .28 * sin(u * TAU)) + UP * (.31 * s)
		var crest: Vector3 = fold + UP * (.86 - .47 * u) - side * .29
		var silk := _fade(u, .66)
		v.ribbon(palm, hem, .31, WINE, silk, 6, u)
		v.ribbon(hem, fold, .42, SCARLET, silk, 6, u)
		v.ribbon(fold, crest, .39, SCARLET, silk, 6, u)
		v.ribbon(crest, breast, .28, WINE, silk, 6, u)
		v.line(hem + UP * .12, fold + UP * .12, .048, GILT, silk, .84)
		for i in 4:
			var t := fmod(u * 1.37 + .25 * i, 1.0)
			var fleck := crest.lerp(breast, t) + side * (.14 * sin(t * TAU + i))
			v.glow(fleck, .22, SPARK, silk * sin(PI * t), 1.12)
	if ready:
		return
	var mark := _fade(u, .75) * smoothstep(.12, .25, u)
	var width := .43 + .11 * exp(-u * 7.1) * sin(u * 29.8)
	var vertical := -seal.z
	var left: Vector3 = breast - e.side * width
	var right: Vector3 = breast + e.side * width
	for s in [-1.0, 1.0]:
		v.line(left + vertical * width * s, right + vertical * width * s, .076, SCARLET, mark, 1.19)
		v.line(breast + e.side * width * s + vertical * width, breast + e.side * width * s - vertical * width, .076, SCARLET, mark, 1.19)
	v.line(left + e.side * .09, right - e.side * .09, .073, SPARK, mark)
	v.line(breast - vertical * .27, breast + vertical * .27, .073, GILT, mark)
	v.puff(breast, 1.12, WINE, mark * .61, 3, u)

# 薄片在俯视时需看见正面。局部 Y 轴指向外上方，Z 轴沿物件脊线立起。
func _plate(v, key: String, center: Vector3, front: Vector3, tilt: float, size: float, dye: Color, a: float) -> void:
	var z := (UP - front * tilt).normalized()
	var y := (front + UP * tilt).normalized()
	v.prop(key, center, Basis(y.cross(z), y, z).scaled(Vector3.ONE * size), dye, a)

# 人物志上的挂件随手腕、刀根和盔缨转动。长兵的余影向外侧斜出，留出上沿。
func _studio_valor(v, e, hero: String, u: float, lift: float, a: float) -> void:
	match hero:
		"gao_qiu":
			var plaque: Vector3 = e.hand + UP * (.073 + .11 * lift) + e.dir * (.119 + .16 * lift)
			_plate(v, "tablet", plaque, _dir(e, .42 + .47 * lift), .37, .421, JADE, a)
			v.glow(plaque + UP * .14, .14, JADE, a * lift, .94)
			for s: float in [-1., 1.]:
				var knot: Vector3 = plaque + e.side * (.063 * s) - UP * .113
				var bead: Vector3 = knot - UP * (.18 + lift * .076) + e.side * (s * .077 + sin(u * 8.72) * .107 * a)
				v.ribbon(knot, bead, .054, GILT, a, 6, u)
				v.item("coin", bead, e.dir, .087, JADE, a, .63 + s * lift)
				v.glow(bead, .11, PEARL, a, .83)
		"luan_tingyu":
			for i in 2:
				var palm: Vector3 = e.hand if i == 0 else e.left
				var wing := WING * (-1. if i == 0 else 1.)
				var lock := clampf((u - .14 * i) * 2.67, .0, 1.)
				var cuff: Vector3 = palm + wing * (.22 - .14 * _ease(lock)) - e.dir * .104
				var clasp := cuff + wing * .093 + UP * .07
				v.item("link", cuff, e.side, .36 - .11 * _ease(lock), BLUE_STEEL, a, 1.17)
				v.item("link", cuff + e.dir * .057, e.side, .247, COPPER, a, 1.68)
				v.glow(clasp, .156, GILT, a * sin(PI * lock), .91)
				v.ribbon(clasp, clasp + wing * (.09 + .14 * lock) + UP * .14, .069, SPARK, a * sin(PI * lock), 0, lock)
		"wang_huan":
			var root: Vector3 = e.hand + _pole(e) * (.81 - .64 * smoothstep(.08, .86, u))
			var shaft: Vector3 = (UP * (.51 - u * .91) - e.dir * .37 + e.side * .24).normalized()
			v.ribbon(root, root - e.dir * (.34 - .18 * u) + e.side * .18 - UP * .13, .088, SCARLET, a, 6, u)
			v.item("feather", root + shaft * .18, shaft, .399, PEARL, a, lift)
			v.ribbon(root, root + shaft * .31, .077, SILVER, .73 * a * lift, 0, u)
		"xu_jing":
			for i in 3:
				var seat := _ease((u - i * .127) * 2.71)
				var plate: Vector3 = e.pos + e.dir * (.36 - .026 * i) + UP * (1.1 + .114 * i - .19 * (1. - seat))
				_plate(v, "scale", plate, _dir(e, .24 + .51 * (1. - seat)), .58, .307, COPPER, a * seat)
				var rivet: Vector3 = plate + e.dir * .064
				v.line(rivet - e.side * .067, rivet + e.side * .067, .022, COPPER, a * seat, .63)
				v.glow(rivet, .124, GILT, a * seat, .93)
		"wang_wende":
			var haft := _pole(e)
			for i in 2:
				var tighten := _ease((u - i * .21) * 2.55)
				var band: Vector3 = e.left + haft * (.136 + .21 * i)
				var end: Vector3 = band - haft * (.22 + .14 * lift) + UP * (.26 * lift - .14 * i) + e.side * .14
				v.item("link", band, e.side, .29 - .127 * tighten, GILT, a, 1.52)
				v.ribbon(band, end, .083, SCARLET, a, 6, u)
				v.line(band + UP * .023, end + UP * .023, .014, GILT, a * .69, .64)
				v.glow(band, .113, PEARL, a * tighten, .94)
		"mei_zhan":
			for s: float in [-1., 1.]:
				var fist: Vector3 = e.hand if s > .0 else e.left
				var rod: Vector3 = (UP * .61 + e.side * s * (.92 - .27 * lift) + e.dir * .42).normalized()
				v.item("whip", fist + rod * .22, rod, .643, COPPER, .54 * a)
				v.ribbon(fist, fist + rod * .55, .081, GILT, a * .69, 0, u)
				for i in 4:
					var flicker := maxf(.0, 1. - absf(u * 5.8 - i - .93) * .83)
					v.glow(fist + rod * (.124 + i * .13), .127, GILT, a * flicker)
		"zhang_kai":
			# 从弓把外缘横向开扇，三支翎尖都留在持弓手外侧，给弓弦与瞄准线让位。
			var tie: Vector3 = e.left - WING * .082 - UP * .023
			var root := tie - WING * .083 + APRON * .018
			v.ribbon(tie, root - UP * .043, .036, SCARLET, a, 6, u)
			v.line(tie, root, .011, GILT, a * .84, .69)
			for i in 3:
				var unfurl := sin(PI * clampf((u - i * .09) * 1.23, .0, 1.))
				var angle := .183 + (i - 1) * .581 * unfurl
				var shaft := (-WING * cos(angle) + UP * sin(angle) + APRON * (.083 * (i - 1))).normalized()
				var length := .462 if i == 1 else .386
				var tip := root + shaft * length
				v.item("feather", root.lerp(tip, .5), shaft, length, COPPER if i != 1 else PEARL, a * unfurl, -1.38 + .23 * sin(u * TAU + i))
				v.line(root, root.lerp(tip, .83), .012, GILT, a * unfurl, .74)
				v.glow(tip, .069, PEARL, a * unfurl, .7)
		"yang_wen":
			var last: Vector3 = e.left
			for i in 7:
				var t := float(i + 1) / 7.
				var turn := TAU * (u + t - .23)
				var knot: Vector3 = e.hand.lerp(e.left, 1. - t) + (UP * cos(turn) + e.side * sin(turn)) * (.083 + .136 * t) - e.dir * (.21 * t)
				v.ribbon(last, knot, .086, WINE if i < 3 else SCARLET, a, 6, u)
				last = knot
			var weight: Vector3 = last - UP * .211 - e.dir * (.093 + .096 * lift)
			v.ribbon(last, weight, .063, SCARLET, a, 6, u)
			v.item("coin", weight, e.side, .166, COPPER, a, u * 5.59)
			v.glow(weight, .126, GILT, a * lift, .84)
		"li_congji":
			var edge: Vector3 = (e.dir - UP * .18 + e.side * .29).normalized()
			var wrist: Vector3 = e.hand + e.side * .093
			v.line(wrist, wrist + edge * .62, .028, SILVER, a * lift, .73)
			var last := wrist
			for i in 6:
				var slip := clampf((u - .044 * i) * 1.89, .0, 1.)
				var bead: Vector3 = wrist + edge * (.093 * i) + e.side * (.096 * sin(i * .85)) + UP * (.278 * (1. - _ease(slip)))
				v.ribbon(last, bead, .026, COPPER, a, 6, u)
				v.item("stone", bead, edge, .076, PEARL, a, i)
				v.glow(bead, .09, PEARL, a * _fade(slip, .48), .87)
				last = bead
		"xiang_yuanzhen":
			for s: float in [-1., 1.]:
				var shaft: Vector3 = (e.dir * .71 + e.side * s + UP * .69).normalized()
				var arrow: Vector3 = e.left + e.dir * .21 + UP * .093 + shaft * (u * .469 - .16)
				_arrow(v, arrow + shaft * .34, shaft, .68, BLUE_STEEL, a, s * u, .42)
				v.item("feather", arrow - shaft * .27, -shaft, .179, BLUE_STEEL, a, s * .73)
				v.glow(arrow + shaft * .31, .112, SILVER, a * _fade(u * 1.46), .93)
		"jing_zhong":
			var blade: Vector3 = (e.dir + UP * (.17 + .37 * lift) + e.side * .39).normalized()
			var hilt: Vector3 = e.hand + e.side * .077
			v.item("dao", hilt + blade * .24, blade, .643, SILVER, a * .49, -.74)
			v.ribbon(hilt + blade * .18, hilt + blade * .557, .082, SILVER, a * .76, 0, u)
			for i in 3:
				var lock := _ease((u - i * .081) * 2.34)
				var guard: Vector3 = hilt - blade * (.07 * i) + e.side * (.257 - lock * .178)
				v.item("scale", guard, blade, .175, COPPER, a, PI * .76 * lock)
				v.glow(guard, .089, GILT, a * lock, .76)
		"duan_pengju":
			var brow: Vector3 = e.pos + e.dir * .09
			brow.y = (e.left.y + e.hand.y) * .5 + .512
			var plume: Vector3 = (UP * .28 - e.dir * (.28 + .67 * _ease(u * 2.38))).normalized()
			v.item("feather", brow + plume * .31, plume, .573, SCARLET, a, .23 * lift)
			v.ribbon(brow, brow + plume * .56, .102, SCARLET, a, 6, u)
			for s: float in [-1., 1.]:
				var cheek: Vector3 = brow + e.side * s * (.341 - .141 * _ease(u * 2.29)) - UP * (.123 * lift)
				_plate(v, "scale", cheek, _dir(e, s * 1.19), .28, .211, COPPER, a)
				v.glow(cheek - UP * .093, .098, GILT, a * lift)
		"tong_guan":
			var stamp: Vector3 = e.left + UP * (.386 - .321 * smoothstep(.09, .87, u)) + e.dir * .254
			v.item("seal", stamp, e.dir, .303, GILT, a, .32 * lift)
			v.glow(stamp + UP * .086, .138, GILT, a * lift, .88)
			for s: float in [-1., 1.]:
				var tail: Vector3 = stamp - UP * .35 + e.side * s * (.226 * lift)
				v.ribbon(stamp, tail, .089, WINE, a, 6, u)
				v.line(tail, tail - UP * .067, .022, GILT, .83 * a)
		"wen_da":
			var haft: Vector3 = (UP * .57 + e.dir * (.69 - .22 * lift) + e.side * .61).normalized()
			var pommel: Vector3 = e.hand + e.side * .211 + e.dir * .178
			var blade := pommel + haft * .71
			v.item("glaive", pommel + haft * .22, haft, .98, GILT, a * .64, -.56)
			v.ribbon(pommel + haft * .36, blade, .111, GILT, a * lift, 0, u)
			v.glow(pommel + haft * (.36 + _ease(u * 1.47) * .35), .139, GILT, a, .91)

# 宿将之威。只显出个人装具的细节，主体范围控制在手、胸甲与盔缨附近。
func _valor(v, e, u: float) -> void:
	var a := smoothstep(.0, .14, u) * _fade(u, .61)
	var lift := sin(u * PI)
	var chest: Vector3 = e.pos + e.dir * .51
	chest.y += clampf(.5 * (e.left.y + e.hand.y) - e.pos.y + .17, 1.16, 1.98)
	var hero: String = e.hero
	if hero.is_empty():
		hero = "gao_qiu" if e.id == "guan_valor" else "wang_huan"
	if e.studio:
		_studio_valor(v, e, hero, u, lift, a)
		return
	match hero:
		"gao_qiu":
			var plaque: Vector3 = e.hand + UP * (.41 + .37 * lift) + e.dir * (.29 + .46 * lift)
			_plate(v, "tablet", plaque, _dir(e, .42 + .47 * lift), .37, 1.06, JADE, a)
			v.glow(plaque + UP * .34, .34, JADE, a * lift, .94)
			for s: float in [-1.0, 1.0]:
				var knot: Vector3 = plaque + e.side * (.16 * s) - UP * .26
				# 两块玉坠用等长金绳，错开半拍再逐步停摆，不能随抬手把绳子拉长。
				var swing := .32 * s + .64 * sin(u * 9.42 - s * .35) * exp(-2.13 * u)
				var bead: Vector3 = knot + (e.side * sin(swing) - UP * cos(swing)) * .55
				v.cord(knot, bead, .069, GILT, a, u)
				v.item("coin", bead, e.dir, .22, JADE, a, .63 + swing)
				v.glow(bead, .23, PEARL, a, .83)
		"luan_tingyu":
			for i in 2:
				var palm: Vector3 = e.hand if i == 0 else e.left
				var side: Vector3 = e.side * (1.0 if i == 0 else -1.0)
				var lock := clampf((u - .14 * i) * 2.67, .0, 1.0)
				var snap := maxf(.0, lock - .41)
				var kick := sin(21.4 * snap) * exp(-6.3 * snap)
				var cuff: Vector3 = palm + side * (.58 - .44 * _ease(lock) + .09 * kick) + UP * .13
				var clasp := cuff + side * .23 + UP * .14
				v.item("link", cuff, e.side, .91 - .29 * _ease(lock), BLUE_STEEL, a, 1.17)
				v.item("link", cuff + e.dir * .14, e.side, .59, COPPER, a, 1.68)
				v.line(cuff, clasp, .069, GILT, a * sin(lock * PI))
				v.glow(clasp, .35, GILT, a * sin(PI * lock), .91)
				v.ribbon(clasp, clasp + side * (.21 + .41 * lock) + UP * .31, .16, SPARK, a * sin(PI * lock), 0, lock)
		"wang_huan":
			var root: Vector3 = e.hand + e.dir * (1.61 - 1.26 * smoothstep(.08, .86, u)) + UP * (.23 + .22 * lift)
			_tassel(v, root, -e.dir * (.83 - .44 * u) + e.side * .35, u, a, SCARLET)
			var shaft: Vector3 = (UP * (1.21 - u * 2.07) - e.dir * .61 + e.side * .43).normalized()
			v.item("feather", root + shaft * .43, shaft, .99, PEARL, a, lift)
			v.ribbon(root, root + shaft * .77, .18, SILVER, .73 * a * lift, 0, u)
		"xu_jing":
			for i in 3:
				var seat := _ease((u - i * .127) * 2.71)
				var plate: Vector3 = chest + UP * (.244 * i - .26 - .46 * (1.0 - seat)) - e.dir * .072 * i
				_plate(v, "scale", plate, _dir(e, .24 + .51 * (1.0 - seat)), .58, .71, COPPER, a * seat)
				var rivet: Vector3 = plate + e.dir * .16
				v.line(rivet - e.side * .16, rivet + e.side * .16, .052, COPPER, a * seat, .63)
				v.glow(rivet, .29, GILT, a * seat, .93)
		"wang_wende":
			var haft: Vector3 = (e.dir + UP * .13).normalized()
			for i in 2:
				var tighten := _ease((u - i * .21) * 2.55)
				var band: Vector3 = e.hand + haft * (.69 + .49 * i) + e.side * .19
				var end: Vector3 = band - e.dir * (.61 + .34 * lift) + UP * (.65 * lift - .34 * i) + e.side * .33
				v.item("link", band, e.side, .69 - .32 * tighten, GILT, a, 1.52)
				v.ribbon(band, end, .19, SCARLET, a, 6, u)
				v.line(band + UP * .056, end + UP * .056, .032, GILT, a * .69, .64)
				v.glow(band, .27, PEARL, a * tighten, .94)
		"mei_zhan":
			for s in [-1.0, 1.0]:
				var fist: Vector3 = e.hand if s > .0 else e.left
				var rod: Vector3 = (UP + e.side * s * (.64 - .29 * lift) + e.dir * .43).normalized()
				v.item("whip", fist + rod * .54, rod, 1.53, COPPER, .91 * a)
				v.ribbon(fist, fist + rod * 1.29, .19, GILT, a * .69, 0, u)
				for i in 4:
					var flicker := maxf(.0, 1.0 - absf(u * 5.8 - i - .93) * .83)
					v.glow(fist + rod * (.29 + i * .31), .29, GILT, a * flicker)
		"zhang_kai":
			var root: Vector3 = e.left + e.dir * .38 + UP * .13
			for i in 3:
				var unfurl := sin(PI * clampf((u - i * .09) * 1.23, .0, 1.0))
				var shaft: Vector3 = (UP + _dir(e, 1.04) * ((i - 1) * 1.19 * unfurl) - e.dir * .16).normalized()
				var plume := root + shaft * .58
				v.item("feather", plume, shaft, 1.21, COPPER if i != 1 else PEARL, a * unfurl, i * .37 + u)
				v.line(root, plume + shaft * .47, .042, GILT, a * unfurl, .83)
				v.glow(plume + shaft * .43, .21, PEARL, a * unfurl, .77)
		"yang_wen":
			var last: Vector3 = e.left
			for i in 7:
				var t := float(i + 1) / 7.0
				var turn := TAU * (u + t - .23)
				var knot: Vector3 = e.hand.lerp(e.left, 1.0 - t) + (UP * cos(turn) + e.side * sin(turn)) * (.16 + .37 * t) - e.dir * (.47 * t)
				v.ribbon(last, knot, .21, WINE if i < 3 else SCARLET, a, 6, u)
				last = knot
			var weight: Vector3 = last - UP * .46 - e.dir * (.23 + .23 * lift)
			v.ribbon(last, weight, .16, SCARLET, a, 6, u)
			v.item("coin", weight, e.side, .39, COPPER, a, u * 5.59)
			v.glow(weight, .29, GILT, a * lift, .84)
		"li_congji":
			var edge: Vector3 = (e.dir - UP * .18 + e.side * .29).normalized()
			var wrist: Vector3 = e.hand + e.side * .24
			v.line(wrist, wrist + edge * 1.38, .069, SILVER, a * lift, .73)
			var last := wrist
			for i in 6:
				var slip := clampf((u - .044 * i) * 1.89, .0, 1.0)
				var bead: Vector3 = wrist + edge * (.21 * i) + e.side * (.24 * sin(i * .85)) + UP * (.69 * (1.0 - _ease(slip)))
				v.ribbon(last, bead, .063, COPPER, a, 6, u)
				v.item("stone", bead, edge, .17, PEARL, a, i)
				v.glow(bead, .21, PEARL, a * _fade(slip, .48), .87)
				last = bead
		"xiang_yuanzhen":
			for s in [-1.0, 1.0]:
				var shaft: Vector3 = (e.dir * .71 + e.side * s + UP * .69).normalized()
				var arrow: Vector3 = e.left + e.dir * .53 + UP * .31 + shaft * (u * 1.18 - .41)
				_arrow(v, arrow + shaft * .84, shaft, 1.68, BLUE_STEEL, a, s * u)
				v.item("feather", arrow - shaft * .66, -shaft, .42, BLUE_STEEL, a, s * .73)
				v.glow(arrow + shaft * .74, .27, SILVER, a * _fade(u * 1.46), .93)
		"jing_zhong":
			var blade: Vector3 = (e.dir + UP * (.27 + .79 * lift)).normalized()
			var hilt: Vector3 = e.hand + e.side * .19
			v.item("dao", hilt + blade * .56, blade, 1.51, SILVER, a * .87, -.74)
			v.ribbon(hilt + blade * .42, hilt + blade * 1.31, .21, SILVER, a * .76, 0, u)
			for i in 3:
				var lock := _ease((u - i * .081) * 2.34)
				var guard: Vector3 = hilt - blade * (.16 * i) + e.side * (.61 - lock * .42)
				v.item("scale", guard, blade, .42, COPPER, a, PI * .76 * lock)
				v.glow(guard, .21, GILT, a * lock, .76)
		"duan_pengju":
			# 骑姿的头部参考双手平均高度，避免用地面高度推算坐骑的鞍座。
			var brow: Vector3 = e.pos + e.dir * .15
			brow.y = (e.left.y + e.hand.y) * .5 + .64
			var dip := maxf(.0, u - .24)
			var plume: Vector3 = (UP * (.53 + .23 * sin(18. * dip) * exp(-4.2 * dip)) - e.dir * (.22 + .88 * _ease(u * 2.38))).normalized()
			v.item("feather", brow + plume * .68, plume, 1.24, SCARLET, a, .23 * lift)
			v.ribbon(brow, brow + plume * 1.24, .25, SCARLET, a, 6, u)
			for s in [-1.0, 1.0]:
				var cheek: Vector3 = brow + e.side * s * (.67 - .33 * _ease(u * 2.29)) - UP * (.24 * lift)
				_plate(v, "scale", cheek, _dir(e, s * 1.19), .28, .49, COPPER, a)
				v.glow(cheek - UP * .2, .23, GILT, a * lift)
		"tong_guan":
			var stamp: Vector3 = e.left + UP * (.91 - .78 * smoothstep(.09, .87, u)) + e.dir * .62
			v.item("seal", stamp, e.dir, .69, GILT, a, .32 * lift)
			v.glow(stamp + UP * .21, .31, GILT, a * lift, .88)
			for s in [-1.0, 1.0]:
				var tail: Vector3 = stamp - UP * .83 + e.side * s * (.55 * lift)
				var knot: Vector3 = stamp.lerp(tail, .47) - e.dir * .22 * sin(8.3 * u + s * .48)
				v.ribbon(stamp, knot, .21, WINE, a, 6, u)
				v.ribbon(knot, tail, .16, WINE, a, 6, u)
				v.line(tail, tail - UP * .16, .051, GILT, .83 * a)
		"wen_da":
			var haft: Vector3 = (UP + e.dir * (.59 - .31 * lift)).normalized()
			var pommel: Vector3 = e.hand + e.side * .53 + e.dir * .42
			var blade := pommel + haft * 1.78
			v.item("glaive", pommel + haft * .55, haft, 2.46, GILT, a * .91, -.56)
			v.ribbon(pommel + haft * .89, blade, .27, GILT, a * lift, 0, u)
			v.glow(pommel + haft * (.89 + _ease(u * 1.47) * .89), .31, GILT, a, .91)
