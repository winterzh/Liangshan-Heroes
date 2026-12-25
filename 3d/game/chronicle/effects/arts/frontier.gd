extends RefCounted
## 山寨步军、桃花山、登云山与大名府诸将。所有余迹按同一演出时钟反求。
const BOOK := {
	"du_qian_q": [1.10, "双缨贴肩翻卷，抵枪蹬地时左右脚交替掀起土浪，碎泥低跳后散落"],
	"du_qian_w": [4.0, "两杆重枪随踏地节拍翻身倒插，错开的泥脊沿枪尖隆起"],
	"du_qian_e": [.61, "习得时扣甲，闪避压肩让锋，三片鳞甲逐层翻起卸开白风，回血时肋甲合光"],
	"du_qian_r": [1.05, "铁拳左右擂击绷紧的鼓面，首拳崩起石屑，鼓皮余震渐息"],
	"xue_yong_q": [.76, "卖艺棍花折出三重偏色棍影，棱光合回持棍手"],
	"xue_yong_w": [.40, "偏锋贴甲缝挑开两瓣薄甲，刀背漏出一线冷光"],
	"xue_yong_e": [.67, "起步压低紫烟，落脚反手斜挑，碎甲沿出刃方向飞散"],
	"xue_yong_r": [1.20, "四角机关翻起锯齿，灵纹交叉绷紧，锁扣沿斜索滑向阵心"],
	"li_zhong_q": [.93, "横枪推霜到墙根，两翼交错挑起冰牙，碎凌向外剥落"],
	"li_zhong_w": [1.09, "双股飞雪绕肩滚成雪球，后缘不断抛下松雪与冰粒"],
	"li_zhong_e": [.54, "两手寒气相接，命中处霜棱自两侧咬合后崩出冰屑"],
	"li_zhong_r": [.87, "虎纹护拳自下冲起，四道爪痕掀开霜壳，雪片沿击退方向炸散"],
	"zhou_tong_q": [.74, "枪芒引落斜月，银刃翻出暗青内弧，桃瓣沿月缺错落旋出"],
	"zhou_tong_w": [.44, "马侧银刀翻腕旋出，月牙宽腹收向双尖，冷蓝刃迹沿回程卷入掌中"],
	"zhou_tong_e": [.75, "马蹄下交错掠过四枚银色蹄印，枪缨向后扯出月白流苏"],
	"zhou_tong_r": [1.16, "月轮被暗影吞没，银箭沿真实弹射次序折转，逐支散出月屑"],
	"du_xing_q": [.86, "鬼面从暗烟中骤现，散符贴地倒卷，聚入面颊两侧"],
	"du_xing_w": [.58, "两道门缝一合一开，庄牌翻身穿过起落处，门影收成细线"],
	"du_xing_e": [.92, "铜铃斜荡，六面护盾随铃口的回响先后鼓起回弹"],
	"du_xing_r": [1.22, "长刀撕开星隙，落地震出错层星图，星芒沿断口逐节熄灭"],
	"zou_yuan_q": [.96, "竹影映入倾斜镜片，镜叶上下对照，镜脊向中心折拢"],
	"zou_yuan_w": [.92, "两道青色刀影从刀背分开，竹叶沿刃翻转，分身现形时各接一道刀光"],
	"zou_yuan_e": [.68, "肩后两枚弯角翻起，暗红鳞片沿持刀臂伸到锋前"],
	"zou_yuan_r": [1.27, "六片暗朱肋甲翻转，铜边逐层点燃，逆流从双肩错时弯成龙角，再随双腕压回胸侧"],
	"zou_run_q": [.74, "弓影在两手间张开，四支箭影逐支收拢搭弦，尾羽抖出短促风线"],
	"zou_run_w": [.43, "习得时举箭淬火，附伤时双钩金镞钉入击点，两缕阴火沿箭杆卷向尾羽"],
	"zou_run_e": [.83, "枯白脊骨和肋弓依次浮现，随脚边青风蜕成一串残骨"],
	"zou_run_r": [1.31, "骨弓在召出的弓手背后张开，火箭竖起，余烬从弓梢落下"],
	"cai_fu_q": [.86, "铁臂压地震断枷链，地缝两侧石板反向撬起后落回"],
	"cai_fu_w": [.75, "刑牌受敕翻面，白雷灌入朱印，分叉电弧沿地面迸开"],
	"cai_fu_e": [.68, "铸铁刑链逐节烧红，白电从链隙窜出，两半脚镣在各受击处一扣即断"],
	"cai_fu_r": [7.0, "两柄刑刀拖着镣链逆锋回旋，刀口随每次雷脉吐出红色电网"],
	"cai_qing_q": [.53, "扣弦吐出四棱长镞，镞下双缨翻卷，弦梢颤动，桃瓣沿箭路逐片剥落"],
	"cai_qing_w": [.42, "追命镞穿出四瓣花萼，紫黑焰尾随镞旋转，命中时花瓣向后翻开"],
	"cai_qing_e": [.39, "习得时簪花贴弦，附伤只闪一枚金镞，暴击时双镞残影交剪震落花瓣"],
	"cai_qing_r": [1.22, "花簪挑开肩后的绯色墨绡，两片裂帷先后迎风翻卷，花瓣随帷尾飘散"],
	"li_yun_q": [.45, "暗毒囊翻滚追敌，青色毒液从囊口甩落，破碎时双獠向内咬合"],
	"li_yun_w": [.87, "青眼虎在肩后抬眉睁目，啸纹由近及远断裂，逐段收声消隐"],
	"li_yun_e": [.67, "钩尖划出夜青薄光，身后虎趾印交替隐入暗烟"],
	"li_yun_r": [10.0, "夜幕随身铺开，虎瞳明灭，檐角透出青紫冷光，斜雨从檐下滑落"],
	"jiao_ting_q": [.82, "掌根带五指压入土层，扇形指沟推开，外围石片径向倾倒"],
	"jiao_ting_w": [1.06, "岩片攀臂护拳，碎石贴肋翻滚碾起细砂，停步时崩落在脚侧"],
	"jiao_ting_e": [.68, "两股手带绕臂反拧，铁环卡住左右受力点，沿实际拖行方向拽出碎屑"],
	"jiao_ting_r": [7.0, "岩印砸落后崩成两层逆转石磨，石底拖出弧形尘沟与火星"],
	"shi_yong_q": [.81, "长柄锤压低连旋，锤头卷起弯月形金砂，弧尾回卷胸前"],
	"shi_yong_w": [.62, "巨锤沿直线翻掷，头重柄轻，触地一侧擦出断续金屑"],
	"shi_yong_e": [.66, "习得时铜钱翻腕，暴击在落点迸开方孔金芒，吸血时光珠才穿钱回身"],
	"shi_yong_r": [1.44, "偏肩斜举重锤，锤首托起朝日，晨风掠过战阵，翻动家书和金色光尘"],
}

const Marks = preload("res://chronicle/effects/arts/strike_marks84.gd")
const UP := Vector3.UP
const IVORY := Color("fff1ca")
const BRASS := Color("d89a55")
const IRON := Color("87909e")
const SOIL := Color("956043")
const CLAY := Color("d49d62")
const EMBER := Color("ff7230")
const BLOOD := Color("ba2e2b")
const FROST := Color("d2f7ff")
const ICE := Color("74bae7")
const INK := Color("372b50")
const IRIS := Color("af8de5")
const LILAC := Color("efcbff")
const MINT := Color("9beacb")
const GOLD := Color("ffcc62")
const PEACH := Color("ff9c9b")
# 演武台正面略偏向持械侧。以下是台面上的固定方向，环视时不跟镜头转。
const STAGE_RIGHT := Vector3(.882948, 0., -.469472)
const STAGE_NEAR := Vector3(.469472, 0., .882948)

func draw(v, e, u:float) -> void:
	match e.id:
		"du_qian_q": _ram(v, e, u)
		"du_qian_w": _trample(v, e, u)
		"du_qian_e": _red_mail(v, e, u)
		"du_qian_r": _war_drum(v, e, u)
		"xue_yong_q": _prism(v, e, u)
		"xue_yong_w": _wedge(v, e, u)
		"xue_yong_e": _ambush(v, e, u)
		"xue_yong_r": _jaw_trap(v, e, u)
		"li_zhong_q": _ice_teeth(v, e, u)
		"li_zhong_w": _snow_roll(v, e, u)
		"li_zhong_e": _cold_grip(v, e, u)
		"li_zhong_r": _uppercut(v, e, u)
		"zhou_tong_q": _moon_drop(v, e, u)
		"zhou_tong_w": _moon_return(v, e, u)
		"zhou_tong_e": _hoofbeats(v, e, u)
		"zhou_tong_r": _eclipse(v, e, u)
		"du_xing_q": _ghost_face(v, e, u)
		"du_xing_w": _threshold(v, e, u)
		"du_xing_e": _resonance(v, e, u)
		"du_xing_r": _star_rift(v, e, u)
		"zou_yuan_q": _mirror_grove(v, e, u)
		"zou_yuan_w": _double_image(v, e, u)
		"zou_yuan_e": _horns(v, e, u)
		"zou_yuan_r": _reverse_blood(v, e, u)
		"zou_run_q": _rapid_nock(v, e, u)
		"zou_run_w": _sear(v, e, u)
		"zou_run_e": _shed_bones(v, e, u)
		"zou_run_r": _bone_archers(v, e, u)
		"cai_fu_q": _break_irons(v, e, u)
		"cai_fu_w": _edict(v, e, u)
		"cai_fu_e": _judgment(v, e, u)
		"cai_fu_r": _red_current(v, e, u)
		"cai_qing_q": _flower_shot(v, e, u)
		"cai_qing_w": _black_bud(v, e, u)
		"cai_qing_e": _double_nock(v, e, u)
		"cai_qing_r": _veil(v, e, u)
		"li_yun_q": _venom(v, e, u)
		"li_yun_w": _mute_roar(v, e, u)
		"li_yun_e": _night_track(v, e, u)
		"li_yun_r": _dark_canopy(v, e, u)
		"jiao_ting_q": _quake_palm(v, e, u)
		"jiao_ting_w": _boulder(v, e, u)
		"jiao_ting_e": _grappling(v, e, u)
		"jiao_ting_r": _grind(v, e, u)
		"shi_yong_q": _sun_swing(v, e, u)
		"shi_yong_w": _hammer_toss(v, e, u)
		"shi_yong_e": _lucky_coin(v, e, u)
		"shi_yong_r": _daybreak(v, e, u)
	Marks.draw(v, e)

func _tail(t:float, start:=.50) -> float:
	return 1.0 - smoothstep(start, 1.0, t)

func _out(t:float) -> float:
	var b := 1.0 - clampf(t, 0.0, 1.0)
	return 1.0 - b * b * b

func _jump(t:float) -> float:
	return maxf(0.0, 4.0 * t * (1.0 - t))

func _orient(e, angle:float) -> Vector3:
	return e.dir * cos(angle) + e.side * sin(angle)

# 在任意朝向上安放有正面的甲片、镜面和印记，保持右手坐标系。
func _panel(v, key:String, p:Vector3, face:Vector3, tip:Vector3, size:Vector3, tint:Color, alpha:float) -> void:
	var z := tip.normalized()
	var x := face.cross(z).normalized()
	if x.is_zero_approx(): return
	v.prop(key, p, Basis(x, z.cross(x), z).scaled_local(size), tint, alpha)

func _distance(e) -> float:
	return clampf((e.pos - e.origin).dot(e.dir), 0.0, e.len)

# 杜迁。抵枪时缨尾贴肩回折，脚下的砂土留在各自蹬地处。
func _ram(v, e, u:float) -> void:
	if e.studio:
		_ram_display(v, e, u)
		return
	var wind := float(e.fx.get("windup", .4))
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	if e.phase == "cast" or (e.phase == "release" and e.age < wind):
		var t:float = u * .3 if e.phase == "cast" else .3 + .7 * e.age / maxf(.01, wind)
		var aim := (d + UP * (1.3 - 1.39 * t)).normalized()
		var grip:Vector3 = e.hand - d * (.25 * t)
		v.item("spear", grip + aim * .47, aim, 2.96, BRASS, .83 * t)
		v.line(grip + aim * 1.35, grip + aim * 1.92, .075, IVORY, t)
		var socket := grip + aim * 1.36
		v.glow(socket, .32 + .58 * t, EMBER, t, 1.29)
		for i:float in [-1., 1.]:
			var fold := socket - d * (.39 + .67 * t) + s * i * .46 + UP * (.17 - .34 * i * t)
			var loose := fold - d * (.46 + .91 * t) + UP * (.29 * sin(t * 9.6 + i)) + s * i * .25
			v.ribbon(socket, fold, .33, EMBER, t, 6, t)
			v.ribbon(fold, loose, .23, BLOOD, .87 * t, 6, t)
			var foot:Vector3 = e.pos + s * i * .36 + UP * .09
			var scuff := foot - d * (.24 + t * .47) + s * i * .17
			v.ribbon(foot, scuff, .58, SOIL, .94 * t, 1, t)
			v.ribbon(scuff, scuff - d * (.43 + .59 * t) + UP * (.38 * t) + s * i * .27, .73, CLAY, .86 * t, 1, t)
			v.puff(scuff, .39 + t * 1.09, CLAY, .78 * t, 1, t)
			v.item("chunk", foot - d * (.18 + t) + UP * (.41 * _jump(t)), -d + UP * (1. - 2. * t), .29, SOIL, t, t * 3.)
		return
	if e.phase != "release": return
	var meters := _distance(e)
	var settle := Marks.stopped(e)
	var clipped := Marks.clipped(e)
	var a := _tail(settle, .42)
	var stride := 2.23
	var drive := _out((meters + clipped) / 2.37)
	var beat := sin(PI * (meters + clipped) / stride)
	if not e.landed:
		var shaft := (d - UP * (.09 + .064 * beat)).normalized()
		var hold:Vector3 = e.hand - d * (.25 - .37 * drive)
		var socket := hold + shaft * 1.36
		v.item("spear", hold + shaft * .47, shaft, 2.96, BRASS, .91)
		v.line(socket, hold + shaft * 1.92, .087, IVORY, .94, 1.26)
		v.glow(socket, .69 + .19 * beat, EMBER, .87, 1.25)
		for sign_v:float in [-1., 1.]:
			var side := s * sign_v
			var bend := socket - d * 1.06 + side * (.46 + drive * .23) + UP * (.17 - .34 * sign_v + .19 * beat)
			var tail := bend - d * (1.37 + drive * .36) + side * (.25 + beat * .19) + UP * (.29 * sin(9.6 + sign_v + .91 * meters))
			v.ribbon(socket, bend, .33, EMBER, .97, 6, u)
			v.ribbon(bend, tail, .25, BLOOD, .91, 6, u)
	# 每一脚只用一个已走过的位置。尘头追不上枪身，重土先落，细砂留在外沿。
	# 视野中断只截去看不见的脚印，不改变左右换步的相位。
	var step := floori((meters + clipped) / stride)
	for i in 4:
		var stamp := step - i
		if stamp < 0: break
		var behind := meters + clipped - stamp * stride
		if behind > meters: break
		var t := minf(1., behind / (stride * 4.) + settle * .87)
		if t >= 1.: continue
		var side := s if stamp%2 == 0 else -s
		var spread := .83 + .29 * sin(stamp * 4.12)
		var heel:Vector3 = v.ground(e.pos - d * behind + side * .28, .08)
		var out := _out(t)
		var plow:Vector3 = v.ground(heel + side * (spread * out) - d * (.19 + .64 * t), .13)
		var crest := plow + UP * (.12 + .46 * _jump(t))
		var billow := crest - d * (.61 + 1.13 * t) + side * (.37 + .56 * t) + UP * (.21 + .39 * t)
		var haze := a * _tail(t, .42)
		v.ribbon(heel, crest, .79 + .47 * out, SOIL, .93 * haze, 1, t)
		v.ribbon(crest, billow, 1.09 + .67 * t, CLAY, .89 * haze, 1, t)
		v.puff(plow + UP * .16, 1.21 + .97 * t, CLAY, .83 * haze, 1, t)
		for k in 3:
			var flight := minf(1., t * (1.49 - .22 * k))
			var grit := plow + side * (flight * (.39 + .27 * k)) - d * (.56 * k * flight)
			grit += UP * (_jump(flight) * (.37 + .19 * k + .13 * cos(stamp + k)))
			v.item("chunk", grit, side + UP * (1.1 - 2.3 * flight), .44 - .094 * k, SOIL if k != 1 else CLAY, a * _tail(flight, .67), stamp + flight * (4.1 + k))
	# 突然受阻，泥沿靴边向两旁翻开，余迹不会随转身向前延伸。
	if e.landed:
		for sign_v:float in [-1., 1.]:
			var sole:Vector3 = v.ground(e.pos + s * sign_v * (.29 + .77 * _out(settle)), .19)
			v.puff(sole, 1.12 + settle * .95, CLAY, a * .87, 1, settle)
			v.ribbon(sole, sole - d * (.56 + .87 * settle) + UP * (.63 * _jump(settle)), 1.01, SOIL, a * .76, 1, settle)

# 台上枪杆仍由人物握持。前手下方送出一道压低的枪影，双缨沿枪影折回，不绕到脸前。
func _ram_display(v, e, u:float) -> void:
	var cast:bool = e.phase == "cast"
	var wind := maxf(.01, float(e.fx.get("windup", .4)))
	var press:float = u * .48 if cast else .48 + .52 * minf(1., e.age / wind)
	var stride := .0 if cast else _distance(e)
	var push := _out(stride / .92)
	var stop := .0 if cast else smoothstep(.77, .99, u)
	var power := press * (1. - stop)
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var axis := (d + UP * (.96 - 1.05 * press - .08 * push)).normalized()
	var grip:Vector3 = e.hand + axis * (.13 + .11 * push) - UP * .044
	var socket := grip + axis * .924
	var point := grip + axis * 1.31
	v.item("spear", grip + axis * .655, axis, 1.31, BRASS, .75 * power)
	v.line(socket, point, .049, IVORY, power, 1.21)
	v.glow(socket, .29 + .17 * press, EMBER, power)
	for sign_v:float in [-1., 1.]:
		var flank := s * sign_v
		var bend := socket - axis * (.28 + .12 * press) + flank * .18 - UP * (.21 + .084 * sign_v)
		var wave := .074 * sin(6.2 * press + stride * 3.1 + sign_v)
		var fold := bend - d * (.21 + .15 * push) + flank * .12 - UP * (.105 + wave)
		var tip := fold - d * (.09 + .22 * push) + UP * (wave - .108 + .11 * sign_v)
		v.ribbon(socket, bend, .132, EMBER, .95 * power, 6, press)
		v.ribbon(bend, fold, .117, BLOOD, power, 6, u)
		v.ribbon(fold, tip, .084, BLOOD, .91 * power, 6, u)
		v.line(socket, bend, .013, GOLD, power, .84)
		# 台面只走两步，分开两次蹬地和收脚扬尘。
		var t := clampf((stride - (.0 if sign_v < .0 else .84)) / 1.37 + stop * .31, .0, 1.)
		var heel:Vector3 = e.pos + flank * .244 + UP * .062 - d * minf(.64, .11 * press + .63 * t)
		var drag := heel + flank * (.14 + .24 * t) - d * (.24 + .35 * t)
		var dust := power * (.64 + .36 * _jump(t))
		var ridge := drag + UP * (.107 + .27 * _jump(t))
		v.ribbon(heel, ridge, .35, SOIL, .87 * dust, 1, t)
		v.puff(ridge, .46 + .42 * t, CLAY, .85 * dust, 1, t)
		for i in 3:
			var flight := clampf(.28 * press + t * (1.13 - .23 * i), .0, 1.)
			var grit := drag + flank * (.099 * i) + UP * ((.21 + .09 * i) * _jump(flight))
			v.item("chunk", grit, flank + UP * (1. - 2. * flight), .147 - .022 * i, CLAY if i == 1 else SOIL, dust, i + flight * 4.7)

func _trample(v, e, u:float) -> void:
	if e.phase == "cast":
		for sign_v:float in [-1., 1.]:
			var grip:Vector3 = e.hand if sign_v > 0. else e.left
			v.item("spear", grip + UP * u * .55, UP + e.side * sign_v * (.6 - u), 2.43, BRASS, u * .8)
			v.puff(grip, .43, EMBER, u, 3, u)
		return
	if e.phase != "release": return
	var cycle:float = e.age / maxf(.08, float(e.fx.get("tick", .5)))
	var t := fposmod(cycle, 1.)
	var a := _tail(u, .966)
	var launch := smoothstep(0., .24, cycle)
	var turn := (floorf(cycle) + smoothstep(.06, .93, t)) * 1.27
	var flip := TAU * smoothstep(.01, .96, t) + PI * (1. - launch)
	for j in 2:
		var radial := _orient(e, turn + PI * j)
		var base:Vector3 = v.ground(e.pos + radial * (.48 + .22 * j) * e.r, .09)
		var grip:Vector3 = e.hand if j == 0 else e.left
		var hub := grip.lerp(base, launch) + UP * (.55 + .64 * launch + _jump(t) * 1.28)
		var shaft := (-UP * cos(flip) + radial * .13 + radial.cross(UP) * sin(flip)).normalized()
		var tip := hub + shaft * 1.19
		v.item("spear", hub, shaft, 2.38, BRASS, a)
		v.line(tip - shaft * .57, tip, .099, IVORY, a, 1.33)
		v.glow(tip, .91, EMBER, a * (.56 + .44 * absf(cos(t * PI))), 1.42)
		# 用前几刻的枪尖反推弯曲的残影，接地前枪锋先压进一团翻起的土尘。
		var last := tip
		for i in 4:
			var old_t := maxf(.0, t - .067 * (i + 1))
			var old_turn := (floorf(cycle) + smoothstep(.06, .93, old_t)) * 1.27 + PI * j
			var old_flip := TAU * smoothstep(.01, .96, old_t) + PI * (1. - launch)
			var old_n := _orient(e, old_turn)
			var old_hub:Vector3 = hub + (old_n - radial) * ((.48 + .22 * j) * e.r * launch) + UP * (1.28 * (_jump(old_t) - _jump(t)))
			var old_tip := old_hub + (-UP * cos(old_flip) + old_n.cross(UP) * sin(old_flip)) * 1.19 + old_n * .15
			v.ribbon(last, old_tip, .51 - .095 * i, EMBER if i < 2 else BLOOD, (.89 - .11 * i) * a, 3, t)
			last = old_tip
			if old_t <= .0: break
		var pressure := smoothstep(.63, .94, t)
		v.puff(base, 1.61 + .64 * pressure, CLAY, .85 * pressure * a, 1, t)
		if cycle < 1.: continue
		var strike := _orient(e, floorf(cycle) * 1.27 + PI * j)
		for k in 3:
			var heading := strike.rotated(UP, (k - 1) * .53)
			var travel := _out(t)
			var point:Vector3 = strike * (.48 + .22 * j)
			var ridge:Vector3 = v.ground(e.pos + point.lerp(heading * .94, travel) * e.r, .10)
			v.item("chunk", ridge + UP * _jump(t) * (.68 - k * .08), heading + UP * (1. - 1.7 * t), .83, SOIL, a * _tail(t), 2. * t)
			v.puff(ridge, 1.26 + t * .9, CLAY, .55 * a * _tail(t, .25), 1, t)
		# 余温只存在于击地后的短时段。两端分别取坡高，避免一端悬空一端埋地。
		if t < .81:
			var scar:Vector3 = e.pos + strike * e.r * (.48 + .22 * j)
			var rim := strike.cross(UP) * 1.29
			v.ribbon(v.ground(scar - rim, .139), v.ground(scar + rim, .139), .81, EMBER, .68 * a * _tail(t / .81, .03), 3, t)

func _red_mail(v, e, u:float) -> void:
	if e.phase != "passive": return
	if e.trigger == "evade":
		# 闪避只报自身。压肩时先让上片，后两片从扣眼向外翻，风贴着甲缘改道。
		var t := minf(1., u * 1.69) if e.studio else u
		var a := _tail(t, .755)
		var d:Vector3 = STAGE_NEAR if e.studio else e.dir
		var side:Vector3 = STAGE_RIGHT if e.studio else (e.side if e.seed < .5 else -e.side)
		var size := .65 if e.studio else 1.
		var press := smoothstep(.0, .21, t) * _tail(t / .85, .39)
		var shoulder:Vector3 = e.pos + UP * (1.47 - .23 * press) + side * (.38 + .16 * press * size) - d * (.21 * press)
		for i in 3:
			var k := clampf((t - .062 * i) / .87, .0, 1.)
			var lift := smoothstep(.0, .26, k) * (1. - smoothstep(.43, .91, k))
			var turn := .46 + lift * (1.08 + .19 * i)
			var face := d * cos(turn) + side * sin(turn)
			var hinge := shoulder + (side * (.12 + .063 * i) - d * (.15 * i) - UP * (.23 * i)) * size
			var fall := (face * (.11 + .97 * lift) - UP - d * (.35 * lift)).normalized()
			var p := hinge + fall * (.24 * size)
			var rim := face.cross(fall).normalized()
			var steel := Color("acc7d7").lerp(IRON, .24 * i)
			_panel(v, "scale", p, face + UP * .48, fall, Vector3(1.19 - .13 * i, .94, .64 - .075 * i) * size, steel, a)
			var lip := p + (fall * .18 + face * .09 + UP * (.06 * lift)) * size
			v.line(lip + rim * (.21 * size), lip - rim * (.19 * size) + fall * (.055 * size), .061 * size, IVORY, a * (.48 + .49 * lift), 1.21)
			v.glow(lip, (.26 + .23 * lift) * size, FROST, a * lift, 1.18)
		# 两道风线先后擦过肩外，前段下压，尾段卷向身后；回肩时只剩细梢。
		for i in 2:
			var k := clampf((t - .083 * i) / .91, .0, 1.)
			var head := minf(1., .26 + 1.19 * k)
			var tail := smoothstep(.18, 1., k) * .98
			var opacity := a * smoothstep(.0, .094, k) * _tail(k, .73)
			var prev := Vector3.ZERO
			for j in 7:
				var f := lerpf(tail, head, float(j) / 6.)
				var bow := sin(PI * f)
				var p := shoulder + (d * (1.55 - 3.43 * f - .19 * i) + side * (.24 + .48 * bow + .26 * f + .14 * i)
					+ UP * (.16 - .29 * i - .38 * bow + .24 * f * f)) * size
				if j > 0:
					var width := sin(PI * (j - .5) / 6.) * size
					v.ribbon(prev, p, (.41 - .1 * i) * width, Color("dff6ff"), .9 * opacity, 4 if i == 0 else 0, k)
					if i == 0: v.line(prev, p, .081 * width, Color.WHITE, opacity, 1.24)
				prev = p
		return
	if e.trigger == "regen":
		var a := smoothstep(.0, .17, u) * _tail(u, .69)
		var chest:Vector3 = e.pos + UP * 1.27 + e.dir * .34
		var flow := smoothstep(.0, .86, u)
		for sign_v:float in [-1., 1.]:
			var side:Vector3 = e.side * sign_v
			var seam:Vector3 = chest + side * .42 - UP * .49 - e.dir * .24
			var ember := seam.lerp(chest, flow) + side * (.11 * _jump(flow))
			var pulse := _jump(flow)
			var plate:Vector3 = seam.lerp(chest, .52) + side * (.094 * pulse)
			_panel(v, "scale", plate, e.dir + side * (.63 + .37 * pulse), UP - side * .29, Vector3(.62, .57, .51), BLOOD.lerp(EMBER, .58 * pulse), .69 * a)
			v.ribbon(seam, ember, .13, EMBER, .66 * a, 6, u)
			v.glow(ember, .26, GOLD, a, 1.03)
		v.glow(chest, .45, IVORY, .72 * flow * a, 1.12)
		return
	# 学得时只展示护甲闭合，不演受击或治疗。
	for i in 3:
		var t := clampf((u - .07 * i) / .86, 0., 1.)
		var a := smoothstep(0., .15, t) * _tail(t)
		for sign_v:float in [-1., 1.]:
			var p:Vector3 = e.pos + e.dir * .31 + e.side * sign_v * (.19 + .49 * (1. - _out(t * 2.))) + UP * (.79 + i * .25)
			_panel(v, "scale", p, e.dir + e.side * .58 * sign_v, UP + e.side * sign_v * .23, Vector3(.56, .42, .43), BLOOD, a)
			v.line(p + UP * .11 + e.side * sign_v * .15, p + e.dir * .05 - UP * .04, .05, EMBER, a * (1. - t))

# 用四瓣指甲、护腕和拇甲组织拳头，支持竖砸与斜上勾两种受力方向。
func _gauntlet(v, tip:Vector3, push:Vector3, side:Vector3, size:float, color:Color, a:float) -> void:
	var n := side.cross(push).normalized()
	var wrist := tip - push * size * .76
	_panel(v, "link", wrist, push, side, Vector3(.76, .98, .96) * size, BRASS, a)
	_panel(v, "scale", wrist + push * size * .33, n, push, Vector3(1.39, 1.52, .74) * size, color, a)
	for i in 4:
		var finger := tip + side * (i - 1.5) * size * .245 - push * (.045 * (i - 1.) * (i - 1.) * size)
		_panel(v, "scale", finger, push, n - push * .19, Vector3(.36, .86, .57) * size, color, a)
		v.line(finger + n * .21 * size, finger - n * .14 * size, .036 * size, IVORY, .76 * a)
	_panel(v, "scale", tip - side * size * .50 - push * size * .28, -side, push + n * .73, Vector3(.45, .75, .61) * size, BRASS, a)

func _war_drum(v, e, u:float) -> void:
	if e.phase == "cast":
		for i in 2:
			var fist:Vector3 = e.hand if i == 0 else e.left
			v.item("link", fist, e.side, .51, BRASS, u)
			v.ribbon(fist + UP * (.38 + u * (1. - .35 * i)), fist, .36, BLOOD, u, 6, u)
		v.item("drum", e.target + UP * .21, UP, 1.53 * u, BLOOD, u * .61)
		return
	if e.phase != "release": return
	var t := minf(2.999, u * 4.14)
	var k := floori(t)
	var beat := t - k
	var side:Vector3 = e.side if k%2 == 0 else -e.side
	var hit:Vector3 = e.target + UP * (.96 - .15 * k) + side * .27
	var a := _tail(u, .64)
	var mass := 1.39 - .16 * k
	var slam := _out(beat * 2.9)
	var fist_pos:Vector3 = hit + (UP * 1.99 + side * 1.1 - e.dir * .48) * (1. - slam + .67 * smoothstep(.44, .99, beat))
	var compression := _jump(clampf((beat - .13) * 2.49, .0, 1.)) * (1. - .24 * k)
	_panel(v, "drum", e.target + UP * (.24 - .07 * compression), e.dir, UP, Vector3(1.81, 1.81, .99 - .26 * compression), BLOOD, .76 * a)
	if u < .72:
		_gauntlet(v, fist_pos, -UP, side, mass, Color("91402d"), a * _tail(beat, .76))
		v.ribbon(fist_pos + UP * 1.63 + side * .95, fist_pos, .63, EMBER, .64 * a * _tail(beat, .41), 3, beat)
		v.glow(hit, 1.62 * mass, IVORY, .89 * _jump(clampf(beat * 1.94, 0., 1.)), 1.5)
		if beat > .71 and k < 2:
			var lift := smoothstep(.71, 1., beat)
			var other:Vector3 = e.target + UP * (2.17 - .15 * k + .63 * lift) - side * (1.93 - .56 * lift) - e.dir * .48
			_gauntlet(v, other, -UP, -side, mass - .16, Color("91402d"), lift * a)
			v.ribbon(other + UP * 1.63 - side * .95, other, .63, EMBER, .64 * lift * a, 3, lift)
	for i in 7:
		var rad := _orient(e, i * TAU / 7. + .24 * sin(i * 5.))
		var foot:Vector3 = v.ground(e.target + rad * e.r * (.21 + (.59 + .15 * cos(i * 2.4)) * _out(u * 1.54)), .11)
		v.item("chunk", foot + UP * _jump(minf(1., u * 1.34)) * (.71 + .55 * sin(2. * i)), rad + UP * (1. - 3. * u), .38 + .16 * cos(i * 3.), SOIL, _tail(u, .57), i + u * 5.)
		v.puff(foot, 1.27 + .66 * u, CLAY, .81 * _tail(u, .3), 1, u)
		var crack:Vector3 = foot.lerp(e.target, .39) + rad.cross(UP) * (.48 * cos(i * 4.1)) + UP * .06
		v.ribbon(crack, foot, .41, SOIL, .87 * _tail(u, .22), 1, u)
		v.ribbon(foot, foot + rad.cross(UP) * (.83 + .51 * cos(i)), .52, CLAY, .79 * _tail(u, .3), 1, u)
		if i%2 == 0: v.line(crack, foot, .036, EMBER, _tail(u, .24) * (.47 + .17 * cos(beat * TAU)))

# 薛永。棍花、偏锋和机关都保留卖艺时近手换势的重心。
func _prism(v, e, u:float) -> void:
	var spun:float
	var spread:float
	var a:float
	if e.phase == "cast":
		spun = u * 2.48
		spread = .18 * u
		a = u
	elif e.phase == "release":
		spun = 2.48 + _out(u) * 5.43
		spread = .18 * (1. - u) + .89 * sin(u * PI)
		a = _tail(u, .68)
	else: return
	var pivot:Vector3 = e.hand.lerp(e.left, .42) + e.dir * .41 + UP * .27
	var across:Vector3 = (e.side * .66 + e.dir).normalized()
	for i in range(-1, 2):
		var tint := Color("51c5fe") if i < 0 else (IRIS if i > 0 else FROST)
		var angle := spun + spread * i * .91
		var shaft := across * cos(angle) + UP * sin(angle)
		var p:Vector3 = pivot + e.dir * (.36 * spread * absf(i)) + e.side * i * spread * 1.13
		# 贴合时只画一根主棍，分身离开后才逐渐显形，避免同轴模型互相闪烁。
		var visible := a if i == 0 else a * smoothstep(.025, .19, spread)
		if visible < .008: continue
		v.item("club", p, shaft, 2.54, tint, (.86 - .19 * absf(i)) * visible)
		v.line(p - shaft * 1.18, p + shaft * 1.18, .049, tint, .83 * visible, 1.04)
		var tip := p + shaft * 1.27
		v.item("crystal", tip, shaft + e.dir * .4, .51, tint, .96 * visible, spun)
		v.glow(tip, .58, tint, visible)
		for j in 3:
			var speed := 1. if e.phase == "cast" else 1. - smoothstep(.29, .79, u)
			var old := angle - .44 * (j + 1) * speed
			var prev := p + (across * cos(old) + UP * sin(old)) * 1.27
			v.ribbon(tip, prev, .43 - .09 * j, tint, spread * (.91 - .17 * j) * visible, 0, u)
			tip = prev

func _wedge(v, e, u:float) -> void:
	if e.phase != "passive": return
	var p:Vector3 = e.target + UP * e.aim_height if e.trigger == "on_hit" else e.hand + e.dir * .54
	var a := _tail(u, .37)
	var cut:Vector3 = (e.dir - e.side * .36 + UP * .43).normalized()
	var point := p + cut * (1.12 * _out(u * 1.82) - .07)
	v.item("dagger", point - cut * .49, cut, .98, ICE, .77 * a, 1.19)
	v.line(point - cut * 1.48, point, .065, FROST, a, 1.4)
	v.ribbon(point - cut * 1.88, point, .31, ICE, .82 * a, 0, u)
	v.glow(p - cut * .32, .62, ICE, .93 * _tail(u, .21), 1.31)
	for sign_v:float in [-1., 1.]:
		var plate:Vector3 = p - e.dir * (.33 - .49 * u) + e.side * sign_v * (.17 + _out(u) * .54) + UP * (_jump(u) * .28 - u * u * .64)
		_panel(v, "scale", plate, -e.dir + UP * .67, UP + e.side * sign_v * u * 1.8, Vector3(.67, .56, .65), IRON, a)
		v.line(plate, plate + cut * .39 + UP * .19, .048, ICE, a)

func _ambush(v, e, u:float) -> void:
	if e.studio:
		_ambush_display(v, e, u)
		return
	if e.phase == "cast":
		var tuck:Vector3 = e.pos + UP * (1.34 - .99 * u)
		v.item("dagger", e.hand + e.dir * .18, e.dir - UP * (.23 + u), .79, IRIS, u)
		v.ribbon(e.left, tuck - e.dir * .66, .44, INK, .76 * u, 4, u)
		v.puff(tuck, 1.21 * u, IRIS, .54 * u, 4, u)
		return
	if e.phase != "release": return
	var a := _tail(u, .29)
	var at:Vector3 = e.target + UP * .73
	var stroke:Vector3 = (-e.side * .62 + UP * 1.12 + e.dir * .77).normalized()
	var knife := at + stroke * (2.02 * _out(u * 2.2) - .55)
	var low:Vector3 = e.origin.lerp(at, .58) - UP * .19 - e.side * (.43 * _jump(u))
	v.puff(e.origin + UP * (.56 + u), 1.46 + u * 1.34, INK, .83 * a, 1, u)
	v.ribbon(e.origin + UP * .63, low, .57, INK, .82 * _tail(u, .05), 4, u)
	v.ribbon(low, at - stroke * .69, .39, IRIS, .67 * _tail(u, .05), 4, u)
	v.ribbon(at - stroke * 1.07, knife + stroke * .53, .61, IRIS, .89 * a, 0, u)
	v.item("dao", knife, stroke, 1.21, IRON, a, 1.42)
	v.line(at - stroke * .6, knife + stroke * .58, .085, LILAC, a, 1.44)
	for i in 5:
		var rad := _orient(e, .21 + i * 1.23)
		var p:Vector3 = v.ground(e.target + rad * (e.r * .71 * _out(u)), .09) + UP * ((1. - u) * .64 + _jump(u) * (.57 + .21 * i))
		v.item("scale", p, rad + UP * (1. - 2. * u), .31 + .06 * i, IRON, _tail(u, .66), i + 7. * u)
		v.ribbon(p - stroke * (.26 + .1 * i), p, .12, IRIS, .68 * a, 4, u)

# 伏击的旧身位在台后，墨烟先低伏在地，起身的刀光向外挑离双手和棍身。
func _ambush_display(v, e, u:float) -> void:
	var flank := Vector3(.529919, .0, -.848048)
	var near_side := Vector3(.848048, .0, .529919)
	if e.phase == "cast":
		var edge := (-flank * .73 - UP + near_side * .18).normalized()
		var start:Vector3 = e.hand + edge * .112
		var tuck:Vector3 = e.pos + flank * .51 - near_side * .22 + UP * (1.11 - .79 * u)
		v.item("dagger", start + edge * .215, edge, .43, IRIS, u)
		v.ribbon(e.left - UP * .134, e.pos - flank * .32 + UP * .43, .112, INK, .64 * u, 4, u)
		v.puff(tuck, .39 + .28 * u, IRIS, .62 * u, 4, u)
		return
	if e.phase != "release": return
	var a := _tail(u, .33)
	var heel:Vector3 = e.target + flank * .435 + UP * .39
	var slip:Vector3 = e.origin.lerp(heel, .58) + UP * .038 - near_side * .17
	var blade := (flank * .64 + UP + near_side * .16).normalized()
	var reach := _out(u * 2.24)
	var knife := heel + blade * (.29 + 1.01 * reach)
	var strike := heel + blade * .756
	v.puff(e.origin + UP * (.32 + .34 * u), .91 + .37 * u, INK, .76 * a, 1, u)
	v.ribbon(e.origin + UP * .24, slip, .29, INK, .85 * a, 4, u)
	v.ribbon(slip, heel, .21, IRIS, .82 * a, 4, u)
	v.ribbon(heel, knife + blade * .31, .261, IRIS, .91 * a, 0, u)
	v.item("dao", knife, blade, .67, IRON, a, 1.42)
	v.line(heel + blade * .15, knife + blade * .33, .042, LILAC, a, 1.24)
	for i in 5:
		var t := clampf((u - .024 * i) * 1.15, .0, 1.)
		var fly := flank * (.32 * sin(i * 2.31) + .17) + near_side * (.33 * cos(i * 2.31))
		var p := strike + fly * _out(t) + UP * ((.31 + .167 * i) * _jump(t) - .86 * t * t)
		v.item("scale", p, fly + UP * (.34 - t), .187 + .017 * i, IRON, _tail(t, .62), i + 7. * t)
		v.ribbon(p - blade * (.154 + .021 * i), p, .058, IRIS, .72 * a, 4, t)

func _jaw_trap(v, e, u:float) -> void:
	var releasing:bool = e.phase == "release"
	if not releasing and e.phase != "cast": return
	var phase_open := _out(u * 4.1) if releasing else 0.
	var tension := _out(u * 2.15) if releasing else 0.
	var a := _tail(u, .61) if releasing else u * .68
	var hub:Vector3 = e.target + UP * (.18 + phase_open * .67)
	v.item("gear", hub, _orient(e, -tension * 2.81), 1.41 + .54 * tension, BRASS, .96 * a)
	v.glow(hub + UP * .23, .83 + 1.45 * phase_open, LILAC, .87 * a * (1. - tension), 1.5)
	for i in 4:
		var n := _orient(e, PI * .25 + i * PI * .5)
		var tangent := n.cross(UP)
		var corner:Vector3 = v.ground(e.target + n * e.r * .89, .19)
		var next:Vector3 = v.ground(e.target + tangent * e.r * .89, .19)
		v.item("gear", corner, n.rotated(UP, -tension * 3.41), 1.54, BRASS, a)
		var cleat := corner.lerp(next, .48) + (n + tangent) * (.36 * (1. - tension)) + UP * .14
		v.ribbon(corner, cleat, .15, BRASS, .86 * a, 6, u)
		v.ribbon(cleat, next, .14, BRASS, .82 * a, 6, u)
		v.item("link", cleat, tangent - n, .79, IRON, a)
		var lead := corner.lerp(hub, .06 + .76 * tension)
		v.ribbon(corner, lead, .22, IRIS, .89 * a, 6, u)
		v.line(lead, hub, .051, LILAC, a, 1.26)
		v.item("link", lead, n, .91, IVORY, a, .23 + tension * PI)
		v.glow(lead, .73, IRIS, .88 * a, 1.35)
		if not releasing: continue
		var jaw := UP * sin(phase_open * 1.16) - n * cos(phase_open * 1.16)
		var pivot := corner.lerp(hub, .31 * tension)
		for k in range(-1, 2):
			var tooth := pivot + tangent * k * .71
			var length := 2.08 - .54 * absf(k)
			v.item("dagger", tooth + jaw * length * .44, jaw - n * .31, length, IRIS, a, PI * .5)
		v.item("club", pivot, tangent, 2.21, BRASS, a)
		v.ribbon(pivot - tangent, pivot + tangent, .25, LILAC, .89 * a, 0, u)
		v.puff(corner + UP * u, 1.38 + u * 1.51, CLAY, a * .79, 1, u)

# 李忠。枪杆横压墙根，滚雪由飞雪绕身成团，虎拳从霜甲里破出。
func _ice_teeth(v, e, u:float) -> void:
	if e.phase == "cast":
		var bar:Vector3 = e.hand.lerp(e.left, .50) + e.dir * (.55 * u)
		v.item("spear", bar, e.side + UP * (.83 - .83 * u), 2.92, ICE, u)
		for sign_v:float in [-1., 1.]:
			var heel:Vector3 = v.ground(e.target + e.side * sign_v * e.len * .42, .16)
			v.ribbon(bar + e.side * sign_v * .91, heel, .22, FROST, .46 * u, 7, u)
		return
	if e.phase != "release": return
	var a := _tail(u, .27)
	v.ribbon(e.origin + UP * .8, e.target + UP * .24, .77, ICE, .76 * _tail(u, .04), 7, u)
	for i in range(-4, 5):
		var t := clampf((u - .022 * absf(i)) / .91, 0., 1.)
		if t <= .0 and i != 0: continue
		var base:Vector3 = v.ground(e.target + e.side * e.len * (.119 * i), .2)
		var axis:Vector3 = (UP + e.side * i * .13 - e.dir * (.23 * cos(i * 2.54))).normalized()
		var h := (.26 + 1.61 * _out(t * 2.71)) * (1. - .18 * cos(i * 3.))
		v.item("crystal", base + axis * (.47 * h), axis, h, ICE, _tail(t, .48), i * .74)
		v.line(base, base + axis * h, .071, FROST, a, 1.23)
		var land:Vector3 = v.ground(base + e.dir * (.94 * cos(i * PI)), .08)
		var shard:Vector3 = (base + axis * h).lerp(land, t) + UP * (_jump(t) * (.87 + .33 * cos(i)))
		v.item("crystal", shard, axis + e.dir * (1. - 2. * t), .3 + .14 * sin(i), FROST, _tail(t, .73), t * 6.2)
		if i%2 == 0: v.puff(base, 1.26 + t * 1.24, FROST, .53 * a, 7, t)

func _snow_roll(v, e, u:float) -> void:
	var stage:float
	var meters:float
	var a:float
	var brake := Marks.stopped(e)
	var clipped := Marks.clipped(e)
	if e.phase == "cast":
		stage = u * .23
		meters = 0.
		a = u * .42
	elif e.phase == "release":
		stage = .23 + .77 * smoothstep(.0, maxf(.02, float(e.fx.get("windup", .3))), e.age)
		meters = _distance(e)
		a = _tail(u, .77)
	else: return
	var center:Vector3 = e.pos + UP * (1.28 - .23 * stage - .76 * brake * brake)
	var spin := (meters + clipped) / 1.21 + stage * 3.27 + .49 * _out(brake * 1.16)
	for j in 2:
		var side:Vector3 = e.side * (-1. if j == 0 else 1.)
		var prev := center
		for k in 6:
			var turn := spin + j * PI - k * .64
			var radial:Vector3 = e.dir * sin(turn) + UP * cos(turn)
			var point := center + radial * (.48 + .67 * stage) + side * (.16 + .58 * k / 5. + .42 * brake)
			if brake > .0:
				point.y = lerpf(point.y, e.pos.y + .14, brake * brake)
			if k > 0:
				v.ribbon(prev, point, (.84 - .071 * k) * stage, FROST if j == 0 else ICE, .81 * a, 7, u)
			else:
				v.puff(point, .97 * stage, FROST, a, 7, u)
			if k%2 == 1: v.item("crystal", point, radial + side * .42, .29, FROST, .91 * a, spin)
			prev = point
		if meters < .2: continue
		for k in 2:
			var carried := fposmod((meters + clipped) * .31 + .28 * j + .51 * k, 1.)
			var lag := minf(1., carried + brake)
			if lag >= 1.: continue
			var snow:Vector3 = v.ground(e.pos - e.dir * minf(meters, carried * 5.43) + side * (.45 + .87 * lag), .21)
			v.puff(snow, .88 + lag * 1.06, FROST, a * .55 * _tail(lag), 1, lag)
			v.item("crystal", snow + UP * (_jump(lag) * 1.05), side + UP * (1. - lag * 2.), .27, FROST, a * _tail(lag), lag * 7.)

func _cold_grip(v, e, u:float) -> void:
	if e.phase != "passive": return
	if e.studio:
		_cold_grip_display(v, e, u)
		return
	var a := _tail(u, .41)
	var bridge:Vector3 = e.left.lerp(e.hand, .5) + e.dir * .43
	for j in 2:
		var p:Vector3 = e.left if j == 0 else e.hand
		var grip := p.lerp(bridge, _out(u * 1.76) * .66)
		v.ribbon(p, bridge, .23, ICE, a, 7, u)
		for i in 3:
			var prong:Vector3 = e.dir + UP * (i - .86) * .55 + e.side * (.37 if j == 0 else -.37)
			v.item("crystal", grip + prong * .24, prong, .42 + .24 * _jump(u), FROST, .9 * a, j * PI)
	v.glow(bridge, .82, FROST, _jump(u), 1.29)
	# 实际施加或刷新了减速时上报 slow，附伤且未刷新减速时才上报 on_hit。
	if e.trigger not in ["on_hit", "slow"]: return
	var mark:Vector3 = e.target + UP * e.aim_height - e.dir * .27
	for sign_v:float in [-1., 1.]:
		var pinch:Vector3 = (e.side * .77 - UP).normalized() * sign_v
		var split := smoothstep(.26, .78, u)
		var edge:Vector3 = mark + pinch * (.23 + .51 * (1. - _out(u * 3.91)) + .57 * split) + UP * (.32 * _jump(split) - split * split)
		v.item("crystal", edge, -pinch + e.dir * split * .83, .81 - .49 * split, ICE, a, sign_v * u * 5.)
		v.ribbon(mark + pinch * .92, edge, .27, FROST, .82 * a, 7, u)
	v.glow(mark, .78, FROST, _tail(u, .19), 1.26)
	if e.trigger == "slow":
		var frost := _out(u * 4.1)
		var foot:Vector3 = e.target + UP * .117
		for sign_v:float in [-1., 1.]:
			var tip:Vector3 = foot + e.side * sign_v * (.27 + .26 * frost)
			v.ribbon(mark, mark.lerp(tip, frost), .127, ICE, _tail(u, .31), 7, u)
			v.item("crystal", tip, UP + e.side * sign_v * .61, .41 * frost, FROST, a, u * .41)

# 枪头和空手各凝一列冰棱。两股冷气在身后交会，握杆处留白。
func _cold_grip_display(v, e, u:float) -> void:
	var a := _tail(u, .51)
	var spread := _out(u * 1.86)
	var breakaway := smoothstep(.41, .91, u)
	var bridge:Vector3 = e.pos - STAGE_NEAR * .53 + UP * (.67 + .14 * _jump(u))
	for sign_v:float in [-1., 1.]:
		var side := STAGE_RIGHT * sign_v
		var hand:Vector3 = e.hand if sign_v < .0 else e.left
		var lateral:float = (hand - e.pos).dot(side)
		var wrist := hand + side * (clampf(lateral, .42, .696) - lateral + .094) - UP * .135
		var bend:Vector3 = e.pos + side * .48 - STAGE_NEAR * .32 + UP * .655
		v.ribbon(bridge, bend, .096, ICE, .52 * a, 7, u)
		v.ribbon(bend, wrist, .127, ICE, .74 * a, 7, u)
		for i in 3:
			var tilt := (i - 1) * .51
			var prong := (side * .74 + STAGE_NEAR * .29 - UP * (.58 + tilt)).normalized()
			var root := wrist - UP * (.067 * i) + STAGE_NEAR * (.056 * i)
			var length := (.124 + .16 * spread + (.067 if i == 1 else .0)) * (1. - .37 * breakaway)
			var shard := root + prong * (.5 * length + .091 * breakaway)
			shard += UP * (.086 * _jump(breakaway) - (.191 + .073 * i) * breakaway)
			v.item("crystal", shard, prong, length, FROST if i == 1 else ICE, .97 * a, tilt + sign_v * u)
			v.line(shard, shard + prong * (.52 * length), .018, FROST, a, .97)
		v.glow(wrist, .193 + .116 * spread, FROST, .73 * a, 1.12)

func _uppercut(v, e, u:float) -> void:
	if e.phase == "cast":
		var grip:Vector3 = e.hand - e.dir * u * .33
		v.item("link", grip, e.side, .61, BRASS, u)
		for i in 4:
			v.item("crystal", grip + e.side * .14 * (i - 1.5), e.dir + UP * u * .6, .46, FROST, u, i)
		v.ribbon(e.left, grip, .24, EMBER, u * .85, 3, u)
		return
	if e.phase != "release": return
	var a := _tail(u, .36)
	var lift := _out(u * 1.59)
	var push:Vector3 = (e.dir * .74 + UP).normalized()
	var hit:Vector3 = e.target + UP * .68 + push * (2.91 * lift)
	_gauntlet(v, hit, push, e.side, 1.68, EMBER, a)
	for i in 3:
		var stripe:Vector3 = hit - push * (.41 + .27 * i) + push.cross(e.side) * .22
		v.ribbon(stripe - e.side * (.62 - .09 * i), stripe + e.side * .57 + push * .19, .13, GOLD, .82 * a, 6, u)
	for i in 4:
		var claw:Vector3 = e.target + e.side * (i - 1.5) * .43 + UP * .18
		var high:Vector3 = hit + e.side * (i - 1.5) * (.44 + .41 * lift) + push * .76
		v.ribbon(claw - e.dir * .96, high, .22, EMBER, a, 3, u)
		v.line(claw, high, .069, IVORY, a, 1.26)
		v.item("dagger", high, push + e.side * (i - 1.5) * .21, .74, GOLD, a, 1.51)
	for i in 8:
		var n := _orient(e, i * PI * .25)
		var land:Vector3 = v.ground(e.target + n * e.r * (.2 + .79 * _out(u)), .13)
		var frost := land + UP * (_jump(u) * (1.06 + .18 * i))
		v.item("crystal", frost, n + UP * cos(i + 5. * u), .33 + .17 * cos(i * 2.49), ICE, _tail(u, .65), 5. * u)
		v.ribbon(frost - n * .79, frost, .21, FROST, a * .64, 7, u)
	v.puff(e.target + UP * .57, 2.8, GOLD, .82 * _tail(u, .06), 3, u)

# 桃花山。以枪锋、花雨和马蹄把四种月相分开。
func _crescent(v, center:Vector3, along:Vector3, high:Vector3, radius:float, a:float, t:float) -> void:
	var prev := center - along * radius
	for i in range(1, 9):
		var q := (i - 4.) / 4.
		var p := center + (along * q - high * (.54 * (1. - q * q))) * radius
		var width := (.059 + .235 * sin((i - .5) * PI / 8.)) * radius
		v.ribbon(prev, p, width, ICE, a, 0, t)
		if i%2 == 0: v.line(prev, p, .033 * radius, FROST, .88 * a, 1.43)
		prev = p

func _moon_drop(v, e, u:float) -> void:
	var cast:bool = e.phase == "cast"
	if not cast and e.phase != "release": return
	var d:Vector3 = -STAGE_RIGHT if e.studio else e.dir
	var side:Vector3 = STAGE_NEAR if e.studio else e.side
	var high := (UP - side * (.41 if e.studio else .89)).normalized()
	var size := .35 if e.studio else 1.
	var drop := .0 if cast else _out(u * 4.)
	var roll := .38 + .21 * drop + (.0 if cast else .29 * smoothstep(.1, .85, u))
	var half_arc := 1.33
	var radius := (1.49 + .69 * drop) * size
	var contact:Vector3 = e.target + (UP * .32 + side * .16) * size
	if e.studio: contact += STAGE_RIGHT * .16 - STAGE_NEAR * .47
	var low := contact + (high * 2.86 - d * .87) * ((1. - drop) * size)
	if cast:
		var chord := d * cos(roll) + high * sin(roll)
		var open := high * cos(roll) - d * sin(roll)
		var focus := low + (high - open * cos(half_arc)) * radius + high * ((1. - u) * .67 * size)
		var point:Vector3 = e.hand + (d + UP * .36) * (.97 * size)
		v.line(point, point + chord * (.74 * size), .046 * size, FROST, u, 1.22)
		_crescent(v, focus, chord, open * 1.39, radius * sin(half_arc) * (.43 + .57 * u), u, u)
		return
	# 月腹最低处擦地，长尖继续向上翻。内弧退入刃背，外弧留一线银口，两尖收在同一点。
	var a := _tail(u, .46)
	var edge := d.cross(high).normalized()
	var first := roll - half_arc
	var tip := low + (d * sin(first) + high * (1. - cos(first))) * radius
	for layer in 3:
		var prev := tip
		for i in range(1, 13):
			var f := float(i) / 12.
			var angle := first + 2. * half_arc * f
			var inward := high * cos(angle) - d * sin(angle)
			var weight := maxf(.0, sin(PI * f))
			var swell := sin(PI * (i - .5) / 12.)
			var p := low + (high - inward) * radius
			if layer == 0:
				p += (inward * .183 - edge * .053) * (weight * radius)
				v.ribbon(prev, p, (.029 + .351 * swell) * radius, Color("196076"), .97 * a, 4, u)
			elif layer == 1:
				p += inward * (.056 * weight * radius)
				v.ribbon(prev, p, (.041 + .49 * swell) * radius, Color("9bd5ef"), a, 0, u)
			else:
				p += (edge * .027 - inward * .042) * (weight * radius)
				v.line(prev, p, (.013 + .015 * swell) * radius, FROST, .84 * a, 1.15)
			prev = p
	# 枪芒顺短尖的切线一闪即退，月缺始终透空。
	var tangent := d * cos(first) + high * sin(first)
	var flash := 1. - smoothstep(.09, .41, u)
	v.line(tip - tangent * (1.05 * size * flash), tip, .048 * size, FROST, flash, 1.39)
	v.glow(contact, (1.08 + .32 * drop) * size, FROST, drop * _tail(u, .17), 1.23)
	for i in 7:
		var t := clampf((u - .083 - .023 * i) / (.75 + .035 * (i%3)), .0, 1.)
		if t <= .0 or t >= 1.: continue
		var angle := -.21 - .19 * i if i < 3 else .66 + .32 * (i - 3)
		var radial := d * sin(angle) - high * cos(angle)
		var root := contact + (high + radial * .83) * (2.18 * size)
		var toss := (d * signf(angle) * (.82 + .31 * cos(i * 2.17)) + side * (.77 * sin(2.46 * i + .64))) * size
		var land:Vector3 = v.ground(root + toss, .12 * size)
		var p := root + toss * _out(t) + UP * ((land.y - root.y) * t * t + size * (.48 + .33 * cos(i * 3.7)) * _jump(t))
		var leaf := toss.normalized() + UP * cos(7.1 * t + i)
		v.item("petal", p, leaf, (.35 + .15 * cos(2.1 * i)) * size, PEACH, smoothstep(.0, .07, t) * _tail(t, .71), i * 2.61 + t * (4.5 + .41 * i))

func _moon_return(v, e, u:float) -> void:
	if e.phase != "passive": return
	if e.studio:
		_moon_display(v, e, u)
		return
	# 银刀从近侧出、远侧收。用薄弧的宽腹表现月刃，月缺内只留刀身和空隙。
	var a := _tail(u, .72)
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var goal:Vector3 = d * 1.14 + UP * .32
	if e.trigger == "crit":
		var hit:Vector3 = e.target + UP * e.aim_height
		goal = (hit - e.hand).limit_length(2.35) * .84
		var glint := _tail(u * 1.67, .16)
		var crescent := hit + s * (.51 + .21 * _out(u * 4.))
		v.ribbon(hit - UP * .59, crescent, .227, ICE, glint, 0, u)
		v.ribbon(crescent, hit + UP * .51, .117, FROST, glint, 0, u)
		v.glow(hit, .34, FROST, glint, 1.21)
	var last := Vector3.ZERO
	for j in 7:
		var t := maxf(.0, u - .034 * j)
		var turn := TAU * (t - .227)
		var arc := sin(PI * t)
		var cradle:Vector3 = e.hand + goal * arc + s * (.87 * sin(TAU * t) + .27 * arc) + UP * (.41 * arc)
		var tilt := (UP * (.37 + .19 * sin(turn)) - s).normalized()
		var rim := d * cos(turn) + tilt * sin(turn)
		var tangent := tilt * cos(turn) - d * sin(turn)
		var radius := .49 + .43 * _out(arc)
		var belly := cradle + rim * (.47 * radius)
		if j == 0:
			var frame := Basis(rim, tangent.cross(rim), tangent)
			v.prop("dao", cradle + rim * (.174 * radius), frame.scaled_local(Vector3(2.12, 1.37, 1.43) * radius), FROST, a)
			var start := cradle - (tangent + rim * .42) * radius
			var bevel := start
			for i in range(1, 11):
				var f := .2 * i - 1.
				var next := cradle + (tangent * f + rim * (.47 - .89 * f * f)) * radius
				var width := (.055 + .366 * sin((i - .5) * PI / 10.)) * radius
				var edge := next + rim * (.102 * radius * (1. - f * f))
				v.ribbon(start, next, width, ICE, a, 0, u)
				v.line(bevel, edge, .038, FROST, .89 * a, 1.09)
				start = next
				bevel = edge
			v.glow(start, .171, FROST, .81 * a)
		else:
			var wake := 1. - .135 * j
			v.ribbon(last, belly, .245 * wake, Color("589cd6"), .79 * wake * a, 4, u)
		last = belly
		if t <= .0: break

func _moon_display(v, e, u:float) -> void:
	# 月刀从真手翻到红缨下方再回转。刃尖余迹与刀柄取同一个时刻的朝向。
	var a := _tail(u, .7)
	var last := Vector3.ZERO
	var inner := Vector3.ZERO
	for i in 9:
		var t := maxf(0., u - .041 * i)
		var turn := t * TAU
		var away := sin(PI * t)
		var cradle:Vector3 = e.pos - STAGE_RIGHT * (.958 + .104 * sin(turn)) + STAGE_NEAR * .23 + UP * (.804 + .163 * cos(turn))
		var grip:Vector3 = e.hand.lerp(cradle, _out(away)) + UP * (.13 * sin(turn))
		var blade := (STAGE_RIGHT * cos(turn + .18) + UP * sin(turn + .18) + STAGE_NEAR * (.22 * sin(2. * turn))).normalized()
		var tip := grip + blade * .525
		var bevel := grip + blade * .444 - STAGE_NEAR * .018
		if i == 0:
			v.item("dao", grip + blade * .203, blade, .681, FROST, a, 1.31 + t * .62)
			v.glow(tip, .24, ICE, .91 * a, 1.34)
		else:
			var wake := 1. - i * .101
			v.ribbon(last, tip, .053 + .103 * wake, ICE, a * wake, 0, u)
			v.ribbon(inner, bevel, .033 + .053 * wake, FROST, .85 * a * wake, 7, u)
		last = tip
		inner = bevel
		if t <= .0: break

func _hoofbeats(v, e, u:float) -> void:
	if e.phase != "passive": return
	for i in 4:
		var t := clampf((u - .13 * i) / .6, 0., 1.)
		if t == 0. or t == 1.: continue
		# 蹄印自后向前落地，落地以后只淡出。将士接着跑时不会拖着印迹滑行。
		var foot:Vector3 = v.ground(e.origin - e.dir * (2.12 - .57 * i) + e.side * (.34 if i%2 == 0 else -.34), .085)
		var toe:Vector3 = foot + e.dir * .19
		for sign_v:float in [-1., 1.]:
			var mid:Vector3 = foot + e.side * .239 * sign_v
			var knee:Vector3 = toe + e.side * .163 * sign_v - e.dir * .038
			v.line(toe, knee, .084, FROST, _tail(t), 1.31)
			v.line(knee, mid, .074, FROST, _tail(t), 1.23)
			v.ribbon(mid, mid - e.dir * .31, .116, ICE, _tail(t), 7, t)
		v.puff(foot + UP * (.19 * t), .54, CLAY, .43 * _tail(t, .21), 1, t)
	var knot:Vector3 = e.hand + e.dir * .64 + UP * .19
	for i in 3:
		var bend:Vector3 = knot - e.dir * .89 + UP * .24 * sin(11. * u + i) + e.side * .16 * i
		v.ribbon(knot, bend, .141, ICE, .86 * _tail(u), 6, u)
		v.ribbon(bend, bend - e.dir * (1.17 + .29 * i) + UP * .27 * sin(11. * u + i + 2.), .091, FROST, .88 * _tail(u), 6, u)

func _eclipse(v, e, u:float) -> void:
	var opening:bool = e.phase == "cast"
	if not opening and e.phase != "release": return
	var across:Vector3 = (e.side * .71 + e.dir * .71).normalized()
	var high:Vector3 = (UP * .65 + e.dir * .54 - e.side * .54).normalized()
	var disc:Vector3 = e.origin + UP * 3.92 - e.dir * .89
	var a := u if opening else _tail(u, .39)
	var eclipse := u * .44 if opening else .44 + _out(u * 1.82) * .56
	var normal := across.cross(high)
	_panel(v, "shield", disc, normal, high, Vector3(2.71, .42, 2.71), INK, a * .64)
	# 暗影沿月盘自右向左推移，两端随弦长收拢。
	var offset := 1.35 * (1. - 1.75 * eclipse)
	var chord := sqrt(maxf(0., 1.35 * 1.35 - offset * offset))
	var shadow := disc + normal * .18 + across * offset
	v.ribbon(shadow - high * chord, shadow + high * chord, 1.46, INK, a * .83, 4, eclipse)
	v.line(shadow - high * chord, shadow + high * chord, .068, FROST, a * .75)
	for i in 12:
		var angle := (i + .33) * TAU / 12.
		var next := angle + TAU / 12.
		var p := disc + (across * cos(angle) + high * sin(angle)) * 1.43
		var q := disc + (across * cos(next) + high * sin(next)) * 1.43
		var brightness := .18 + .82 * smoothstep(eclipse * 1.9 - 1.13, eclipse * 1.9 - .67, cos(angle))
		v.line(p, q, .128, FROST, brightness * a, 1.36)
	if opening:
		for i in 4:
			v.item("arrow", disc + e.side * (i - 1.5) * .48, -UP + e.side * (i - 1.5) * .31, 1.72, ICE, a)
		return
	# 所有跳点均已结算。先点亮落点，再让银光逐段衰减。
	var prev := disc
	for i:int in e.points.size():
		var hit:Vector3 = e.points[i] + UP * Marks.high(e, i, .92)
		var t := clampf((u - .012 * i) / .84, 0., 1.)
		var fall := Marks.strength(e, i)
		var fade := _tail(t, .26) * fall
		var stem:Vector3 = hit + UP * 3.9 - e.dir if i == 0 and prev.distance_to(hit) > 18. else prev
		var arc_height := minf(2.43 * fall, stem.distance_to(hit) * .53)
		var old := stem
		var arrow := stem.direction_to(hit)
		for j in 5:
			var f := (j + 1.) * .2
			var point := stem.lerp(hit, f) + UP * (_jump(f) * arc_height)
			var width := (.17 + .24 * f) * fall
			v.ribbon(old, point, width, ICE, fade * (.43 + .47 * f), 0, t)
			if j == 4:
				arrow = old.direction_to(point)
				v.line(old, hit, .057 * fall, FROST, fade, 1.37)
			old = point
		# 镞尖进体后箭尾微摆。衰减控制余光，不能把末跳的箭杆压成细线。
		if not e.studio:
			arrow = (arrow + e.side * (.096 * sin(t * 28. + i) * exp(-4.2 * t))).normalized()
		v.item("arrow", hit - arrow * (.68 + .39 * (1. - _out(t * 4.))), arrow, 1.74, ICE, fade, i * .42)
		v.glow(hit, 1.47 * fall, FROST, fade, 1.48)
		var shard:Vector3 = hit + e.side * (.76 * t * cos(i * PI)) + UP * (_jump(t) - t * .71)
		v.item("crystal", shard, arrow + e.side * .57, .47 * fall, FROST, _tail(t, .61), t * 5.)
		prev = hit

# 杜兴。鬼面、庄门和铜铃都具有可辨认的实体，星界只在起落点撕裂。
func _ghost_face(v, e, u:float) -> void:
	if e.studio:
		_mask_display(v, e, u)
		return
	if e.phase == "cast":
		for sign_v:float in [-1., 1.]:
			v.item("paper", e.hand + e.side * sign_v * .38, UP + e.side * sign_v * u, .67, IRIS, u)
			v.ribbon(e.hand, e.target + e.side * sign_v + UP * .52, .13, INK, .39 * u, 4, u)
		return
	if e.phase != "release": return
	var a := _tail(u, .57)
	var width:Vector3 = (e.side * .68 + e.dir * .73).normalized()
	var brow:Vector3 = (UP * .61 + e.dir * .54 - e.side * .58).normalized()
	var face := width.cross(brow).normalized()
	var p:Vector3 = e.target + UP * (2.51 - 1.28 * u)
	v.puff(p - face * .34, 3.57 - 1.39 * u, INK, a * .92, 1, u)
	for sign_v:float in [-1., 1.]:
		var side := width * sign_v
		var cheek := p + side * (.49 + .39 * (1. - _out(u * 3.)))
		_panel(v, "scale", cheek, face + side * .31, brow + side * .27, Vector3(1.81, .96, 1.96), INK, .94 * a)
		var eye := cheek + brow * .19 + face * .29
		v.line(eye - side * .29, eye + side * .37 + brow * .23, .099, LILAC, a, 1.52)
		v.glow(eye, .43, IRIS, .92 * a, 1.44)
		v.ribbon(eye - side * .38, eye + side * .59 + brow * .39, .44, INK, a, 4, u)
		v.item("dagger", cheek - brow * .61 + face * .24, -brow - side * .41, .95, IVORY, a)
		v.ribbon(cheek - brow * .32 + face * .26, cheek - brow * 1.04 - side * .26 + face * .27, .17, IVORY, .82 * a, 0, u)
	for i in 6:
		var n := _orient(e, TAU * i / 6. + _out(u) * 1.17)
		var t := clampf(u * 1.4 - .05 * i, 0., 1.)
		var source:Vector3 = v.ground(e.target + n * e.r * .84, .21)
		var tag := source.lerp(p, _out(t)) + UP * (_jump(t) * .41)
		v.item("paper", tag, n + UP * sin(t * 6.), .84, IRIS, _tail(t, .57), i + 5. * t)
		var wake := source.lerp(tag, .51) - n.cross(UP) * (1.31 * _jump(t))
		v.ribbon(source.lerp(wake, _out(t)), wake, .37, INK, .87 * a, 4, t)
		v.ribbon(wake, tag, .45, IRIS, .75 * a, 4, t)
	_panel(v, "scale", p - brow * .75 + face * .14, face, -brow, Vector3(.91, .7, .64), IRIS, a)

func _mask_display(v, e, u:float) -> void:
	# 符从刀下落到台面，三块面甲和两枚短獠在符心合拢，留出刀背和腕口。
	var center:Vector3 = e.target + UP * (1.14 - .27 * u) - STAGE_NEAR * .086
	if e.phase == "cast":
		for sign_v:float in [-1., 1.]:
			var drift := STAGE_RIGHT * sign_v * .17
			var tag:Vector3 = e.hand.lerp(center + drift, u) - UP * .12 * _jump(u)
			v.item("paper", tag, UP + drift, .215, IRIS, u, sign_v * u)
			v.ribbon(e.hand, tag, .061, IRIS, .61 * u, 4, u)
		return
	if e.phase != "release": return
	var a := _tail(u, .57)
	var face := (STAGE_NEAR + UP * .21).normalized()
	var brow := face.cross(STAGE_RIGHT)
	v.puff(center - face * .15, 1.08 - .29 * u, INK, .76 * a, 4, u)
	for sign_v:float in [-1., 1.]:
		var side := STAGE_RIGHT * sign_v
		var cheek := center + side * (.147 + .127 * (1. - _out(u * 3.)))
		_panel(v, "scale", cheek, face + side * .42, brow + side * .3, Vector3(.482, .29, .51), INK, .95 * a)
		var eye := cheek + brow * .038 + face * .073
		v.line(eye - side * .086, eye + side * .091 + brow * .065, .035, LILAC, a, 1.39)
		v.glow(eye, .161, IRIS, .95 * a, 1.52)
		v.ribbon(eye - side * .113 + brow * .03, eye + side * .135 + brow * .142, .109, INK, a, 4, u)
		var jaw := cheek - brow * .191 + face * .076
		v.item("dagger", jaw, -brow - side * .39, .269, IVORY, a)
		v.ribbon(jaw + brow * .092, jaw - brow * .12 - side * .067, .042, IVORY, .78 * a, 0, u)
	for i in 6:
		var angle := TAU * i / 6. + _out(u) * 1.17
		var n := STAGE_RIGHT * cos(angle) + STAGE_NEAR * sin(angle)
		var t := clampf(u * 1.4 - .05 * i, 0., 1.)
		var source:Vector3 = e.target + n * .339 + UP * .234 - STAGE_NEAR * .087
		var tag := source.lerp(center - face * .105, _out(t)) + n * (.29 * _jump(t))
		var wake := source.lerp(tag, .49) - n.cross(UP) * (.264 * _jump(t))
		v.item("paper", tag, n + UP * sin(t * 6.), .187, IRIS, _tail(t, .57), i + 5. * t)
		v.ribbon(source.lerp(wake, _out(t)), wake, .084, INK, .81 * a, 4, t)
		v.ribbon(wake, tag, .091, IRIS, .74 * a, 4, t)
	_panel(v, "scale", center - brow * .158 + face * .065, face, -brow, Vector3(.291, .134, .188), IRIS, a)

func _threshold(v, e, u:float) -> void:
	if e.phase == "cast":
		v.item("tablet", e.left, UP + e.side * (.91 - u), .58, BRASS, u)
		v.ribbon(e.left, e.pos + UP * 2.01, .18, ICE, u, 4, u)
		return
	if e.phase != "release": return
	var fold := _out(u * 1.84)
	var a := _tail(u, .45)
	for i in 2:
		var foot:Vector3 = e.origin if i == 0 else e.target
		var width := .04 + .97 * (1. - fold if i == 0 else _jump(u * 1.22))
		var across:Vector3 = (e.side + e.dir * .83).normalized()
		var height := 2.51 * (1. - .34 * u)
		for sign_v:float in [-1., 1.]:
			var jamb := foot + across * sign_v * width
			v.line(jamb, jamb + UP * height, .071, FROST, a, 1.21)
			v.ribbon(jamb - e.dir * .21, jamb + UP * height + e.dir * .29, .38, INK, .82 * a, 4, u)
			v.item("link", jamb + UP * (height * .61), UP, .48, BRASS, .92 * a, sign_v * .61)
		v.line(foot - across * width + UP * height, foot + across * width + UP * height, .096, ICE, a)
		v.puff(foot + UP * .29, 1.03 + .74 * width, ICE, a * .62, 1, u)
	var tag:Vector3 = e.origin.lerp(e.target, fold) + UP * (1.1 + .54 * _jump(fold))
	v.item("tablet", tag, UP + e.dir * sin(PI * fold), .62, BRASS, a, fold * TAU)
	v.ribbon(tag - e.dir * minf(1.62, e.origin.distance_to(tag)), tag, .19, FROST, a, 6, u)

func _resonance(v, e, u:float) -> void:
	if e.studio:
		_bell_display(v, e, u)
		return
	if e.phase == "cast":
		var pre:Vector3 = (UP + e.side * (.94 - u * 1.38)).normalized()
		v.item("bell", e.left - pre * .29, pre, .68, BRASS, u)
		v.line(e.hand, e.left, .069, FROST, u)
		return
	if e.phase != "release": return
	# 提环固定在左手，铃舌相对铜铃滞后半拍，撞上内壁时才起音纹。
	var swing := (-.44 * cos(u * 17.) - .61 * sin(u * 17.)) * _tail(u, .02)
	var shaft:Vector3 = (UP + e.side * swing).normalized()
	var bell:Vector3 = e.left - shaft * .29
	var rattle := sin(u * 17. - .58) * _tail(u, .04)
	var clapper:Vector3 = bell - shaft * .34 + e.side * .16 * rattle
	var pulse := smoothstep(.43, .83, absf(rattle))
	v.item("bell", bell, shaft, .68, BRASS, _tail(u))
	v.line(bell, clapper, .038, BRASS, _tail(u), .71)
	v.item("stone", clapper, shaft, .17, GOLD, _tail(u), u)
	v.glow(clapper, .58, ICE, pulse, 1.3)
	for i in 6:
		var n := _orient(e, i * PI / 3.)
		var t := clampf((u - .024 * i) / .88, 0., 1.)
		var a := _tail(t, .57)
		var expand := .61 + .52 * _out(t * 3.) + .19 * sin(17. * t) * a + .11 * pulse
		var p:Vector3 = e.pos + n * expand + UP * 1.16
		_panel(v, "shield", p, n, UP - n * .26, Vector3(1.11, .58, 1.51), ICE, .72 * a)
		v.ribbon(p - UP * .62, p + UP * .62 + n * .11, .24, FROST, .85 * a, 7, t)
		var rim := p + UP * .73 - n * .17
		v.ribbon(rim - n.cross(UP) * .46, rim + n.cross(UP) * .46, .17, FROST, .91 * a, 0, t)
		v.line(p + n * .11, p + n * (.22 + .59 * pulse), .044, ICE, a)

func _bell_display(v, e, u:float) -> void:
	# 铜铃悬于真实左手下方。前盾护胫，侧盾护腰，后盾沿肩后错开。
	var winding:bool = e.phase == "cast"
	if not winding and e.phase != "release": return
	var swing := lerpf(-.64, 1., u) if winding else cos(u * 17.) * _tail(u, .02)
	var axis := (UP - STAGE_RIGHT * (.38 * swing) - STAGE_NEAR * .18).normalized()
	var bell:Vector3 = e.left - axis * .246
	var alpha := u if winding else _tail(u)
	v.item("bell", bell, axis, .332, BRASS, alpha)
	v.line(e.left, bell + axis * .129, .023, GOLD, alpha)
	v.glow(bell - axis * .14, .25, ICE, absf(swing) * alpha, 1.14)
	if winding: return
	for i in 6:
		var flank := STAGE_RIGHT * (-1. if i % 2 == 0 else 1.)
		var row := floorf(i * .5)
		var t := clampf((u - .024 * i) / .88, 0., 1.)
		var a := _tail(t, .57)
		var n := (flank + STAGE_NEAR * (.9 - .69 * row)).normalized()
		var pulse := .135 * _out(t * 3.) + .076 * sin(17. * t) * a
		var p:Vector3 = e.pos + flank * (.57 + .119 * row) + STAGE_NEAR * (.59 - .65 * row) + n * pulse + UP * (.44 + .368 * row)
		var crest := (UP - n * .19).normalized()
		var face := (n + STAGE_NEAR * .68).normalized()
		_panel(v, "shield", p, face, crest, Vector3(.468, .222, .548), ICE, .79 * a)
		var rim := p + crest * .26 + face * .027
		var tangent := face.cross(UP) * .164
		v.ribbon(p - crest * .186 + face * .077, rim, .085, FROST, .85 * a, 7, t)
		v.ribbon(rim - tangent, rim + tangent, .064, FROST, .91 * a, 0, t)
		v.line(p + face * .077, p + face * (.112 + .149 * absf(swing)), .018, ICE, a)

func _star_rift(v, e, u:float) -> void:
	if e.studio:
		_rift_display(v, e, u)
		return
	var slant:Vector3 = (e.side - e.dir * .56 - UP * .83).normalized()
	if e.phase == "cast":
		v.item("dao", e.hand + slant * .42, slant, 1.52, IRIS, u)
		v.line(e.hand - slant * .55, e.hand + slant * 1.33, .093, LILAC, u)
		for i in 4:
			v.glow(e.hand + _orient(e, i * PI * .5 + u * PI) * (1.34 - u) + UP * u, .37, LILAC, u)
		return
	if e.phase != "release": return
	var a := _tail(u, .37)
	var split := _out(u * 3.81)
	var seam:Vector3 = e.target + UP * 1.36
	var hilt := seam + slant * (split * 2.6 - 1.61)
	v.item("dao", hilt + slant * .54, slant, 1.91, IRIS, a, u * 2.2)
	v.ribbon(e.origin + UP * 1.19, seam, .49, INK, .78 * _tail(u, .06), 4, u)
	v.line(seam - slant * 2.61, seam + slant * 2.53, .18, LILAC, a, 1.58)
	for sign_v:float in [-1., 1.]:
		var edge:Vector3 = seam + (e.dir + UP * .48 + e.side * .95) * sign_v * .81 * _jump(u)
		v.ribbon(seam - slant * 2.76, edge, .88, INK, a, 4, u)
		v.ribbon(edge, seam + slant * 2.76, .88, IRIS, .83 * a, 4, u)
	var previous := seam
	for i in 9:
		var n := _orient(e, i * TAU / 9. + .13 * sin(i * 7.))
		var t := clampf((u - .014 * i) / .88, 0., 1.)
		var fade := _tail(t, .29 + .041 * i)
		var p:Vector3 = v.ground(e.target + n * e.r * (.66 + .23 * cos(i * 2.7)) * (.62 + .38 * split), .14)
		p += UP * (_jump(t) * (.47 + .29 * (i%3)))
		v.item("crystal", p, n + UP * cos(i + u * 4.), .61 + .29 * cos(i * 2.), IRIS, fade, u * 4.7 + i)
		v.glow(p, .42 + .46 * _jump(t) * absf(cos(i)), FROST, fade, 1.42)
		# 星隙牵动三组断续的星宿，连接处留出负空间。
		if i%3 != 0:
			v.ribbon(previous, p, .117, IRIS, fade * .85, 6, t)
		else:
			var fracture:Vector3 = p.lerp(seam, .45) + n.cross(UP) * .83
			v.ribbon(p, fracture, .53, INK, a, 4, t)
			v.ribbon(fracture, seam, .34, IRIS, a * .84, 4, t)
			v.line(p - n * .11, p + n * .54, .054, LILAC, fade)
		previous = p

func _rift_display(v, e, u:float) -> void:
	# 突进前的空位在武将身后。将星隙立在该处，刀的残影沿裂边落下，
	# 三组星宿才沿地面抵达落脚点，给人物手中的实体刀让出整块上方空间。
	var right := Vector3(.529919, 0., -.848048)
	var near := Vector3(.848048, 0., .529919)
	var slant := (right * .344 - UP).normalized()
	var seam:Vector3 = e.target.lerp(e.origin, .687) + UP * 1.273
	if e.phase == "cast":
		for i in 4:
			var orbit := i * PI * .5 + u * PI
			var mote:Vector3 = e.hand + (right * cos(orbit) + near * sin(orbit)) * (.321 - .21 * u) - UP * .066
			v.glow(mote, .155, LILAC, u)
			v.ribbon(mote, e.hand, .037, IRIS, .57 * u, 4, u)
		return
	if e.phase != "release": return
	var a := _tail(u, .37)
	var split := _out(u * 3.81)
	var hilt := seam + slant * (split * .971 - .681)
	v.item("dao", hilt + slant * .183, slant, .646, IRIS, .82 * a, u * 2.2)
	v.ribbon(e.origin + UP * 1.19, seam, .203, INK, .78 * _tail(u, .06), 4, u)
	var top := seam - slant * .942
	var base := seam + slant * .93
	v.line(top, base, .042, LILAC, .85 * a, 1.39)
	for sign_v:float in [-1., 1.]:
		var lip := right * sign_v * .325 * _jump(u)
		var edge := seam + lip + near * .112
		v.ribbon(top, edge - slant * .26, .116, INK, a, 4, u)
		v.ribbon(edge - slant * .26, edge + slant * .19, .211, INK, a, 4, u)
		v.ribbon(edge + slant * .19, base, .148, IRIS, .87 * a, 4, u)
	var previous := seam
	for i in 9:
		var angle := i * TAU / 9. + .13 * sin(i * 7.)
		var n := right * cos(angle) + near * sin(angle)
		var t := clampf((u - .014 * i) / .88, 0., 1.)
		var fade := _tail(t, .29 + .041 * i)
		var p:Vector3 = e.target + n * (.93 + .118 * cos(i * 2.7)) * (.62 + .38 * split) + UP * (.147 + _jump(t) * (.157 + .134 * (i % 3)))
		v.item("crystal", p, n + UP * cos(i + u * 4.), .214 + .069 * cos(i * 2.), IRIS, fade, u * 4.7 + i)
		v.glow(p, .13 + .146 * _jump(t) * absf(cos(i)), FROST, fade, 1.28)
		if i % 3 != 0:
			v.ribbon(previous, p, .053, IRIS, fade * .87, 6, t)
		else:
			var fracture := p.lerp(base, .46) + n.cross(UP) * .195
			v.ribbon(p, fracture, .138, INK, a, 4, t)
			v.ribbon(fracture, base, .097, IRIS, a * .84, 4, t)
			v.line(p - n * .04, p + n * .166, .025, LILAC, fade)
		previous = p

# 登云山叔侄。出林龙以竹叶、鳞镜和刀为主，独角龙则以箭羽和骨弓成形。
func _mirror_grove(v, e, u:float) -> void:
	if e.studio:
		_bamboo_display(v, e, u)
		return
	if e.phase == "cast":
		for i in 3:
			var leaf:Vector3 = e.left + UP * u * .48 + e.side * (i - 1) * .27
			v.item("leaf", leaf, UP + e.side * (i - 1) * .51, .73, MINT, u)
			v.line(e.hand, leaf, .047, IRIS, u)
		return
	if e.phase != "release": return
	var a := _tail(u, .57)
	var fold := smoothstep(.21, .93, u)
	var hub:Vector3 = e.target + UP * .77
	v.puff(hub, 2.65 - u, INK, .75 * a, 1, u)
	for i in 6:
		var n := _orient(e, i * TAU / 6. + .14 * sin(i * 3.8))
		var s := n.cross(UP)
		var root:Vector3 = v.ground(e.target + n * e.r * (.69 + .18 * sin(i * 2.78) - fold * .37), .19)
		var tilt := .61 + 1.61 * fold + .21 * sin(i * 2.37)
		var tip := (UP - n * tilt + s * .27).normalized()
		var normal := (-n - UP * tilt).normalized()
		var mirror := root + tip * 1.18
		var branch := root + s * .92
		v.item("bamboo", branch + tip, tip, 2.54, MINT, a)
		_panel(v, "scale", mirror, normal, tip, Vector3(3.23, .51, 2.88), IRIS, .79 * a)
		var ridge := mirror - normal * .22
		v.line(ridge - tip * .91, ridge + tip * .99, .067, LILAC, .85 * a, 1.22)
		var curl := root.lerp(hub, .47) + s * (1.41 - .74 * fold) + UP * .51
		v.ribbon(root, curl, .58, INK, .77 * a, 4, u)
		v.ribbon(curl, curl.lerp(hub, .36 + .64 * fold), .43, IRIS, .77 * a, 4, u)
		var reflection := curl.lerp(hub, .44 + .37 * fold) - UP * .16
		v.item("leaf", reflection, s + UP * sin(9.31 * u + i), 1.12, MINT, a, 5.73 * u + i)
		for sign_v:float in [-1., 1.]:
			var leaf := mirror + s * (.54 - 1.58 * u) + tip * sign_v * (.4 + .51 * _jump(u))
			v.item("leaf", leaf, s + tip * sign_v * .78, .91, MINT if sign_v > 0. else LILAC, a, sign_v * u * 5.7)

func _bamboo_display(v, e, u:float) -> void:
	if e.phase == "cast":
		for i in 3:
			var drift := (i - 1) * .141
			var leaf:Vector3 = e.left + STAGE_RIGHT * drift - UP * (.109 + .17 * u)
			v.item("leaf", leaf, UP + STAGE_RIGHT * (drift * 3.), .241, MINT, u)
			v.line(e.left, leaf, .019, IRIS, u)
		return
	if e.phase != "release": return
	var a := _tail(u, .57)
	var fold := smoothstep(.21, .93, u)
	var hub:Vector3 = e.target + UP * .442
	v.puff(hub, .81 - .23 * u, INK, .62 * a, 4, u)
	# 近处短竹、远处高竹。镜片成对向内翻，正叶和镜中叶隔着镜脊相对。
	for i in 6:
		var tier := floorf(i * .5)
		var flank := STAGE_RIGHT * (-1. if i % 2 == 0 else 1.)
		var spread := .652 + tier * .257 - .202 * fold
		var root:Vector3 = e.pos + flank * spread + STAGE_NEAR * (.568 - .561 * tier) + UP * .141
		var tilt := .276 - .64 * fold + .092 * sin(i * 2.37)
		var tip := (UP + flank * tilt - STAGE_NEAR * .165).normalized()
		var normal := (STAGE_NEAR - flank * (.17 + .56 * fold) + UP * .21).normalized()
		var mirror := root + tip * (.266 + .079 * tier)
		var branch := root + flank * .074 - STAGE_NEAR * .15
		var shoot := (UP + flank * (.25 - .39 * fold) - STAGE_NEAR * .14).normalized()
		var height := .633 + .219 * tier
		v.item("bamboo", branch + shoot * (.5 * height), shoot, height, MINT, a, i * 1.76)
		_panel(v, "scale", mirror, normal, tip, Vector3(.53, .18, .517 + .094 * tier), IRIS, .77 * a)
		var ridge := mirror + normal * .032
		v.line(ridge - tip * .183, ridge + tip * .227, .027, LILAC, .91 * a, 1.17)
		var curl := root.lerp(hub, .36) + flank * (.243 - .174 * fold) + UP * .153
		v.ribbon(root, curl, .131, INK, .72 * a, 4, u)
		v.ribbon(curl, curl.lerp(hub, .36 + .64 * fold), .084, IRIS, .74 * a, 4, u)
		var reflection := curl.lerp(hub, .44 + .37 * fold) - UP * .052
		v.item("leaf", reflection, flank + UP * sin(9.31 * u + i), .227, MINT, a, 5.73 * u + i)
		for sign_v:float in [-1., 1.]:
			var leaf := ridge + flank * (.131 - .34 * u) + tip * sign_v * (.084 + .097 * _jump(u))
			v.item("leaf", leaf, flank + tip * sign_v * .78, .213, MINT if sign_v > 0. else LILAC, a, sign_v * u * 5.7)

func _double_image(v, e, u:float) -> void:
	if e.phase == "cast":
		if not e.studio:
			_split_sabres(v, e, u)
			return
		for sign_v:float in [-1., 1.]:
			var axis:Vector3 = (UP + e.side * sign_v * u).normalized()
			v.item("dao", e.hand + axis * .46, axis, 1.34, MINT, .71 * u, sign_v * .66)
			v.line(e.hand, e.hand + axis * 1.15, .058, FROST, u)
		return
	if e.phase != "release": return
	for i:int in e.points.size():
		var at:Vector3 = e.points[i] + UP * Marks.high(e, i, 1.05)
		var origin:Vector3 = e.origin + UP * 1.07
		var direction := origin.direction_to(at)
		if direction.is_zero_approx(): direction = _orient(e, i * PI)
		var wing := direction.cross(UP).normalized()
		var a := _tail(u, .53)
		var t := _out(u * 2.24)
		var pommel := origin.lerp(at, t) + UP * (.66 * _jump(t))
		var edge := (UP * cos(t * 1.78) + direction * sin(t * 1.78)).normalized()
		v.item("dao", pommel + edge * .44, edge, 1.58, MINT, a, i * PI)
		var wake := origin.lerp(pommel, .53) + UP * .68 + wing * .59
		v.ribbon(origin, wake, .27, MINT, a * .68, 6, t)
		v.ribbon(wake, pommel, .44, MINT, a * .85, 6, t)
		v.puff(at, 1.48 + .64 * t, MINT, .67 * a, 1, u)
		for k in 4:
			var phase_v := u * 4.71 + k * PI * .5
			var offset := wing * cos(phase_v) + direction * sin(phase_v)
			var leaf := at + offset * (.39 + .64 * t) + UP * (1.21 - u * 1.96 + .34 * sin(phase_v))
			v.item("leaf", leaf, offset - UP * .52, .89, MINT, _tail(u, .72), k + 6.2 * u)
			v.ribbon(leaf + UP * .62 - offset.cross(UP) * .84, leaf, .24, FROST, a * .89, 4, u)

# 真刀居中，两侧虚刃的角度和青叶相反，蓄力末段才完全分开。
func _split_sabres(v, e, u:float) -> void:
	var open := smoothstep(.0, .93, u)
	var light := _out(u * 1.56)
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var root:Vector3 = e.hand + d * .189
	for sign_v:float in [-1., 1.]:
		var flank := (s * .86 - UP * .48) * sign_v
		var grip := root + flank * (.12 + .397 * open)
		var axis := (d + flank * (.23 + .43 * open) + UP * (.32 + .35 * open)).normalized()
		var size := 1.16 + .29 * open
		var tip := grip + axis * (.8 * size)
		var curve := grip.lerp(tip, .54) - UP * .103
		_panel(v, "dao", grip + axis * (.3 * size), UP + s * .53, axis, Vector3(2.01, 1.12, size), MINT, .76 * light)
		v.ribbon(root, grip, .141, IRIS, .73 * light, 4, u)
		v.ribbon(grip, curve, .204, MINT, .65 * light, 0, u)
		v.ribbon(curve, tip, .253, MINT, .86 * light, 0, u)
		var leaf := grip.lerp(tip, .22 + .57 * open) + flank * (.117 + .17 * _jump(u))
		v.item("leaf", leaf, axis + flank * (.73 - u), .52, MINT, light, sign_v * (1.16 + 3.94 * u))
		v.ribbon(leaf - axis * .37, leaf, .098, FROST, .71 * light, 4, u)

func _horns(v, e, u:float) -> void:
	if e.phase != "passive": return
	var a := _tail(u, .52)
	var grow := _out(u * 1.54)
	for sign_v:float in [-1., 1.]:
		var root:Vector3 = e.pos + UP * 1.41 + e.side * sign_v * .36 - e.dir * .26
		var hook:Vector3 = (-e.dir * .51 + UP * grow + e.side * sign_v * .71).normalized()
		var bend := root + hook * (1.14 * grow)
		var point:Vector3 = bend + (UP * .51 + e.dir * .38) * grow
		v.item("hook", root.lerp(bend, .53), hook, .61 + 1.04 * grow, BLOOD, a, sign_v * 1.19)
		v.ribbon(root, bend, .39, BLOOD, .92 * a, 3, u)
		v.ribbon(bend, point, .21, EMBER, .94 * a, 3, u)
		v.line(bend, point, .045, GOLD, .89 * a)
	for i in 5:
		var lift := _out((u - .051 * i) * 2.67)
		if lift <= .0: break
		var p:Vector3 = e.hand + e.dir * (.32 * i - .24) + UP * (.1 + .15 * _jump(lift))
		v.item("scale", p, e.dir * lift + UP * (.91 - .12 * i), .49 * lift, BLOOD, a * lift, .18 * i)
		v.glow(p + UP * .09, .17, EMBER, .81 * a * lift)

func _reverse_blood(v, e, u:float) -> void:
	var winding:bool = e.phase == "cast"
	if not winding and e.phase != "release": return
	var a := smoothstep(.0, .87, u) if winding else _tail(u, .83)
	var d:Vector3 = STAGE_NEAR if e.studio else e.dir
	var size := .57 if e.studio else 1.
	var lacquer := Color("761523")
	var ruby := Color("de2737")
	# 每侧三片逆鳞。铜扣是各片的横轴，下片翻过半周后，上一片才露出内衬。
	for j in 2:
		var s:Vector3 = -STAGE_RIGHT if e.studio else e.side
		if j == 1: s = -s
		var hand:Vector3 = e.hand if j == 0 else e.left
		var t := .0 if winding else clampf((u - .073 * j) / (1. - .073 * j), .0, 1.)
		var rise := smoothstep(.0, .29, t)
		var fold := smoothstep(.57, .806, t)
		var press := smoothstep(.775, .966, t)
		var stretch := rise * (1. - fold)
		var hem:Vector3 = e.pos + s * .41 - d * (.054 + .14 * stretch) + UP * (.758 if e.studio else .58)
		var shoulder:Vector3 = e.pos + s * (.48 + .14 * size * stretch) - d * (.09 + .16 * stretch) + UP * (1.62 if e.studio else 1.46)
		var chest:Vector3 = e.pos + d * .245 + s * .184 + UP * (1.34 if e.studio else 1.19)
		var outside := (s - d * .43).normalized()
		for i in 3:
			var start := .084 * i
			var turn := smoothstep(start, start + .216, t) * (1. - smoothstep(.746 - .043 * i, .955 - .043 * i, t))
			var angle := (.12 + 2.91 * turn)
			var tip := outside * sin(angle) - UP * cos(angle)
			var face := outside * cos(angle) + UP * sin(angle)
			var hinge := face.cross(tip).normalized()
			var hot := smoothstep(start + .03, start + .16, t) * (1. - press)
			var spark := 1. - smoothstep(.0, .137, absf(t - start - .132))
			var at := hem.lerp(shoulder, .14 + i * .341) + outside * ((.086 + .17 * sin(angle) + .055 * i) * size)
			var broad := (.91 + .118 * i) * size
			var length := (.59 + .068 * i) * size
			_panel(v, "scale", at, face, tip, Vector3(broad, .76 * size, length), lacquer.lerp(ruby, turn), a)
			var ridge := at + face * ((.084 - .15 * turn) * size)
			var socket := ridge - tip * (.31 * length)
			var point := ridge + tip * (.39 * length)
			v.ribbon(socket, point, .29 * broad, lacquer.lerp(ruby, hot), .83 * a, 6, turn)
			var corner := socket + hinge * (.224 * broad)
			var copper := BRASS.lerp(EMBER, hot).lerp(IVORY, spark)
			v.line(socket - hinge * (.224 * broad), corner, .063 * size, copper, (.37 + .62 * hot) * a, 1.19)
			v.line(corner, point, .047 * size, copper, (.22 + .73 * hot) * a, 1.27)
			v.glow(corner, (.23 + .58 * spark) * size, GOLD, a * (.29 * hot + .7 * spark), 1.25)
		# 脉光贴着衬里从腰际直逼肩背，流头起角，露在袖外的部分后收。
		var vein := hem.lerp(shoulder, .52) + s * (.104 * size) - d * .075
		var pulse := hem.lerp(shoulder, rise) + s * (.16 * sin(PI * rise) * size)
		var bright := a * (.43 + .52 * stretch) * (1. - press)
		v.ribbon(hem, vein, .31 * size, lacquer, bright, 6, rise)
		v.ribbon(vein, shoulder, .36 * size, ruby, bright, 6, rise)
		v.glow(pulse, (.26 + .53 * _jump(rise)) * size, EMBER, bright, 1.31)
		var elbow := shoulder.lerp(hand, .42) + s * (.159 * size) - UP * .16
		var cuff := hand.lerp(elbow, .29) + s * .041 - UP * .06
		if winding:
			v.ribbon(cuff, elbow, .124 * size, ruby, .81 * a, 6, u)
			v.ribbon(elbow, shoulder, .183 * size, BLOOD, .89 * a, 6, u)
			continue
		# 角根向后沉，角尖向前内扣。双角各只有一条收尖的血流，不在胸前横拉整幅光带。
		var grow := smoothstep(.135, .46, t)
		if grow <= .0: continue
		var previous := shoulder.lerp(cuff, fold * press)
		for k in range(1, 10):
			var f := float(k) / 9.
			var h := f * grow
			var arc := sin(PI * h)
			var horn := shoulder + (s * (.74 * arc + .235 * h) - d * (.83 * arc + .27 * h - .59 * h * h)
				+ UP * (h * (1.59 - .13 * j) - .19 * arc)) * size
			var sleeve := shoulder.lerp(elbow, f).lerp(elbow.lerp(cuff, f), f)
			var back := cuff.lerp(chest, f) + (s * .12 - UP * .174) * sin(PI * f)
			var p := horn.lerp(sleeve.lerp(back, press), fold)
			var width := (.63 - .55 * f) * size * (.38 + .62 * grow) * (1. - .61 * fold)
			var flare := 1. - smoothstep(.0, .27, absf(f - (t - .146) * 2.85))
			v.ribbon(previous, p, width, lacquer.lerp(ruby, .34 + .66 * f), .95 * a, 6, t)
			v.ribbon(previous, p, width * .48, ruby.lerp(EMBER, flare), .76 * a, 3, t)
			if k == 9:
				v.glow(p, (.31 + .48 * flare + .22 * press) * size, EMBER, a * grow, 1.28)
			previous = p

func _rapid_nock(v, e, u:float) -> void:
	var a:float
	var close:float
	if e.phase == "cast":
		a = u
		close = u * .19
	elif e.phase == "release":
		a = _tail(u, .68)
		close = .19 + .81 * smoothstep(.0, .64, u)
	else: return
	var draw_point:Vector3 = e.hand - e.dir * (.44 * close)
	var handle:Vector3 = e.left + e.dir * .57
	var limb := UP
	if e.studio:
		for sign_v:float in [-1., 1.]:
			var bow_knee:Vector3 = handle + UP * sign_v * .64 - e.dir * (.03 + .09 * close)
			var bow_tip:Vector3 = bow_knee + UP * sign_v * .42 - e.dir * (.24 + .26 * close)
			v.ribbon(handle, bow_knee, .17, BRASS, a, 6, u)
			v.ribbon(bow_knee, bow_tip, .13, GOLD, a, 6, u)
			v.line(bow_tip, draw_point, .047, IVORY, a)
	else:
		# 使用带弦槽和皮握的实体角弓。四个箭尾沿实际弓弦收拢，不发射额外弹体。
		var span := 1.92
		limb = (UP + e.side * (.42 - .25 * close)).normalized()
		handle = e.left + e.dir * .13
		draw_point = handle - e.dir * (.2 * span)
		_panel(v, "hornbow", handle, e.dir, limb, Vector3.ONE * span, GOLD, a)
		for sign_v:float in [-1., 1.]:
			var notch := draw_point + limb * (.5 * span * sign_v)
			v.glow(notch, .19, GOLD, a)
			v.ribbon(notch, draw_point, .057, GOLD, a * close, 0, u)
	for i in 4:
		var delay := clampf(close * 1.3 - i * .10, 0., 1.)
		var arrow:Vector3 = (_orient(e, (.56 - .37 * i) * (1. - delay)) + UP * (i - 1.5) * .29 * (1. - delay)).normalized()
		var nock := draw_point + limb * ((i - 1.5) * (.12 + .17 * (1. - delay)))
		v.item("arrow", nock + arrow * .96, arrow, 1.92, GOLD, a, i * 1.6)
		v.line(nock + arrow * .68, nock + arrow * 1.89, .043, GOLD, a)
		v.item("feather", nock + UP * .088, -arrow, .57, IVORY, a, u * 1.76 + i)
		v.ribbon(nock - arrow * (.67 + .71 * absf(sin(u * 11. + i))), nock, .18, GOLD, a * .89, 4, u)

func _sear(v, e, u:float) -> void:
	if e.phase != "passive": return
	if not e.studio:
		_fire_barb(v, e, u)
		return
	var a := _tail(u, .43)
	var head:Vector3 = e.target + UP * 1.12 - e.dir * .24 if e.trigger == "on_hit" else e.hand + e.dir * .91
	v.item("arrow", head - e.dir * .58, e.dir, 1.23, EMBER, a, u * 1.68)
	v.glow(head, .56, GOLD, a, 1.46)
	for i in 3:
		var flame:Vector3 = UP * cos(i * TAU / 3. + u * 4.) + e.side * sin(i * TAU / 3. + u * 4.)
		var thorn:Vector3 = head - e.dir * .47 + flame * .36
		v.ribbon(head, thorn, .32, EMBER, a, 3, u)
		v.ribbon(thorn, thorn - e.dir * .37 + UP * .49 * _jump(u), .21, BLOOD, a, 3, u)
		var spark:Vector3 = head - e.dir * (u * 1.73) + flame * (.13 + u * .47) + UP * (.43 * u)
		v.line(spark, spark + e.dir * .26, .047, EMBER, a, 1.32)

# 附伤只在接触时显出淬火的箭影，镞尖钉住落点，火舌从倒钩后方沿箭杆反卷。
func _fire_barb(v, e, u:float) -> void:
	var impact:bool = e.trigger == "on_hit"
	var a := _tail(u, .53)
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var axis := (d - UP * (.22 if impact else -.31)).normalized()
	if impact:
		axis = (axis + s * (.092 * sin(28. * u) * exp(-3.4 * u))).normalized()
	var wing := (UP - s * .73).slide(axis).normalized()
	var face := axis.cross(wing)
	var tip:Vector3 = e.target + UP * e.aim_height - d * (.37 - .18 * _out(7. * u)) if impact else e.hand + axis * 1.09
	var collar := tip - axis * .298
	var length := 1.48 if impact else 1.19
	_panel(v, "arrow", tip - axis * (.5 * length), face, axis, Vector3(2.61, 1.85, length), GOLD, a)
	v.line(tip, collar, .061, IVORY, .84 * a, 1.15)
	v.glow(collar, .244, EMBER, a, 1.21)
	for sign_v:float in [-1., 1.]:
		var side := wing * sign_v
		var hook := collar + side * .164
		var flame := .68 + .32 * sin(10.7 * u + sign_v)
		var fold := hook - axis * (.27 + .106 * flame) + side * (.087 + .065 * flame)
		var tail := fold - axis * (.51 + .32 * flame) + UP * (.31 * u) - side * (.13 * flame)
		v.ribbon(tip, hook, .114, GOLD, a, 0, u)
		v.line(hook, collar + axis * .071, .044, EMBER, a)
		v.ribbon(hook, fold, .273, EMBER, .96 * a, 3, u)
		v.ribbon(fold, tail, .194, BLOOD, .85 * a, 3, u)
		v.ribbon(tail, tail - axis * (.39 * flame) + UP * .159, .137, EMBER, a, 3, u)
		for i in 2:
			var t := clampf((u - .13 * i) * 1.28, .0, 1.)
			var spark := hook - axis * (1.59 * t) + side * (.33 + .27 * i) * _jump(t) + UP * (.46 * t)
			v.line(spark, spark + axis * (.19 - .108 * t), .037, GOLD, a * _jump(t), 1.21)

# 邹润的椎骨和反曲弓自带骨质、骨缝与缠线的颜色。
const BONE := Color.WHITE

func _shed_bones(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var side:Vector3 = e.side
	if e.phase == "cast":
		var spine:Vector3 = e.pos - d * .25 + UP * .74
		var crest:Vector3 = e.pos - d * .409 + UP * 1.78
		v.ribbon(spine, spine.lerp(crest, u), .24, MINT, .84 * u, 4, u)
		_panel(v, "vertebra", crest, -d, UP + d * (.88 - .52 * u), Vector3(.326, .32, .23), BONE, u)
		return
	if e.phase != "release": return
	# 从颈端往下衔接。局部 +Z 指向上一节，+Y 的背棘朝外，两侧肋根随横突一起转。
	var peel := clampf(u / .82, .0, 1.)
	var joint:Vector3 = e.pos - d * (.374 + 1.79 * peel * peel) + UP * (1.877 - .68 * peel)
	for i in 5:
		var t := clampf((u - .043 * i) / .82, 0., 1.)
		var fade := _tail(t, .57)
		var row := float(i) - 2.
		var arch := 1. - .25 * row * row
		var wave := sin(4.3 * t - .71 * i)
		var z := (UP - d * (.18 * row + .21 * t) + side * (.22 * wave * _jump(t))).normalized()
		var x := (-d + side * (.23 * wave * t)).cross(z).normalized()
		var y := z.cross(x)
		var step := .207 + .023 * arch + .051 * smoothstep(.49, .96, t)
		var p := joint - z * (.5 * step)
		joint -= z * step
		var width := .326 + .079 * arch - .009 * i
		var size := Vector3(width, .32 + .079 * arch, .23 + .024 * arch)
		v.prop("vertebra", p, Basis(x, y, z).scaled_local(size), BONE, fade)
		var spread := .348 + .238 * arch + .28 * t
		for sign_v:float in [-1., 1.]:
			var wing := x * sign_v
			var socket := p + wing * (.34 * width)
			var elbow := p + wing * spread - y * (.142 + .109 * arch) - z * (.036 + .057 * t)
			var tip := elbow - wing * (.11 + .085 * arch) - d * (.09 * t) + d * (.36 + .136 * arch)
			tip.y = maxf(e.pos.y + .046, tip.y - .117 - .31 * t)
			v.line(socket, elbow, .057 + .014 * arch, IVORY, .81 * fade, .78)
			v.ribbon(elbow, tip, .103 + .028 * arch, MINT, fade, 4, t)
	var drift:Vector3 = e.pos - e.dir * (1. + 1.78 * u) + UP * .29
	v.puff(drift, 1.54, MINT, _tail(u) * .72, 1, u)
	v.ribbon(e.pos + UP * .46, drift - e.dir * .69 + UP * .24, .43, MINT, _tail(u) * .88, 4, u)

func _bone_archers(v, e, u:float) -> void:
	if e.studio:
		_embers_display(v, e, u)
		return
	if e.phase == "cast":
		for i in 4:
			var n := _orient(e, i * PI * .5 + u * 1.14)
			var tip:Vector3 = e.hand + n * .54 + UP * (1.08 * u)
			v.item("arrow", tip - UP * .68, UP, 1.36, IVORY, u)
			v.puff(tip, .47, EMBER, u, 3, u)
		return
	if e.phase != "release": return
	for i:int in e.points.size():
		var t := clampf((u - .021 * i) / .92, 0., 1.)
		var a := _tail(t, .55)
		var rise := _out(t * 2.17)
		var p:Vector3 = e.points[i]
		var radial:Vector3 = (p - e.origin) * Vector3(1., 0., 1.)
		if radial.is_zero_approx(): radial = e.dir
		radial = radial.normalized()
		var side := radial.cross(UP)
		var grip := p + UP * (.35 + Marks.high(e, i, 1.24) * rise) - radial * .34
		# 整弓沿本地 Z 轴竖起，+Y 朝外。余烬从两端的弦槽落下，弓弦随模型一起翻转。
		var limb := (UP + side * (1. - rise)).normalized()
		var span := 2.36
		var nock := grip - radial * (.20 * span)
		v.puff(p + UP * .22, 1.48 + .73 * t, BLOOD, .71 * a, 3, t)
		_panel(v, "hornbow", grip, radial, limb, Vector3.ONE * span, BONE, a)
		for sign_v:float in [-1., 1.]:
			var tip := nock + limb * (.5 * span * sign_v)
			var coal := tip - UP * (t * t * 1.31) + radial * .24 * sin(t * 4.1)
			coal.y = maxf(coal.y, p.y + .06)
			v.glow(coal, .32, EMBER, a, 1.41)
		var shaft := grip + radial.cross(limb) * .117 + radial * .088
		var head := shaft + limb * .84
		v.item("arrow", shaft, limb, 1.87, BRASS, a, i)
		v.ribbon(shaft + limb * .32, head + UP * (.63 + .23 * sin(14. * t + i)), .44, EMBER, a, 3, t)

func _embers_display(v, e, u:float) -> void:
	if e.phase == "cast":
		for i in 4:
			var shaft := (UP + STAGE_RIGHT * (.31 * (i - 1.5)) + STAGE_NEAR * (.147 * sin(i * 2.4))).normalized()
			var tip:Vector3 = e.hand + shaft * (.149 + .272 * u)
			v.item("arrow", tip - shaft * .24, shaft, .48, IVORY, u)
			v.puff(tip, .153, EMBER, u, 3, u)
		return
	if e.phase != "release": return
	# 骷髅携带实弓。两枚小椎骨从脚边翻起，露出背棘和两翼。
	for i:int in e.points.size():
		var t := clampf((u - .021 * i) / .92, 0., 1.)
		var a := _tail(t, .55)
		var rise := _out(t * 2.17)
		var p:Vector3 = e.points[i]
		var bed := p + UP * .076
		v.puff(bed, .388 + .146 * t, BLOOD, .62 * a, 3, t)
		for sign_v:float in [-1., 1.]:
			var flank := STAGE_RIGHT * sign_v
			var ankle := bed + flank * (.11 + .092 * rise)
			var spall := ankle + UP * (.074 + .098 * _jump(t)) - STAGE_NEAR * .044
			v.line(bed, ankle, .019, IVORY, a, .87)
			var turn := -.51 + 2.68 * _out(t * 1.45) + .26 * sign_v
			var axis := flank * cos(turn) + UP * sin(turn)
			var ridge := (UP * cos(turn) - flank * sin(turn)) * .74 + STAGE_NEAR * .68
			_panel(v, "vertebra", ankle.lerp(spall, .5), ridge, axis, Vector3(.13, .131, .114), BONE, a)
			v.ribbon(ankle, spall, .087, EMBER, .86 * a, 3, t)
			var coal := spall + UP * (.285 * _jump(t)) + flank * (.062 * sin(t * 4.1))
			v.glow(coal, .124, EMBER, a, 1.31)
		var arrow:Vector3 = bed + STAGE_RIGHT * (.231 if p.dot(STAGE_RIGHT) > .0 else -.231)
		var head := arrow + UP * (.147 + .208 * rise)
		v.item("arrow", arrow.lerp(head, .5), UP, .324, BRASS, a, i)
		v.ribbon(head - UP * .041, head + UP * (.143 + .051 * sin(14. * t + i)), .107, EMBER, a, 3, t)

# 蔡福。押狱的镣、刑牌与刀，分别承担地裂、引雷与续发脉冲。
func _break_irons(v, e, u:float) -> void:
	if e.phase == "cast":
		for i in 4:
			v.item("link", e.hand + UP * i * .21, UP + e.dir * (1. - u), .34, IRON, u, i * PI * .5)
		v.line(e.hand, e.target + UP * .18, .067, EMBER, u * .72)
		return
	if e.phase != "release": return
	var a := _tail(u, .44)
	var spread := _out(u * 2.54)
	v.ribbon(e.target + UP * 2.94, e.target, .73, EMBER, _tail(u, .04), 3, u)
	v.puff(e.target + UP * .27, 2.4 + .66 * u, CLAY, a * .78, 1, u)
	for sign_v:float in [-1., 1.]:
		var last:Vector3 = e.target + UP * .08
		for i in 5:
			var n:Vector3 = e.side * sign_v
			var skew:Vector3 = e.dir * (.64 * cos(3.7 * i + sign_v))
			var p:Vector3 = v.ground(e.target + n * e.r * ((i + 1.) * .191) * (.51 + .49 * spread) + skew, .1)
			v.ribbon(last, p, .54 - i * .057, SOIL, a, 1, u)
			v.line(last, p, .16 - i * .017, EMBER, a, 1.31)
			var side:Vector3 = e.dir * (1. if i%2 == 0 else -1.)
			var board := p + side * (.33 + .12 * sin(i)) + UP * (_jump(u) * (.14 + .57 * cos(1.7 * i) * cos(1.7 * i)))
			_panel(v, "chunk", board, UP - side * (1.13 * _jump(u)), n + side * .24 * cos(i), Vector3(1.62, 1.09, 1.99 + .45 * sin(i * 4.1)), SOIL, _tail(u, .66))
			v.puff(p - side * .21, 1.68 + .38 * sin(i), CLAY, .81 * a, 1, u)
			last = p
		for i in 3:
			var link:Vector3 = e.target + e.side * sign_v * (.58 + .41 * i + spread * 1.57) + UP * (.17 + _jump(u) * (1.57 - .31 * i))
			v.item("link", link, e.side + UP * (.97 - 1.88 * u), .59, IRON, _tail(u, .68), i * 1.57 + u * 8.)

func _edict(v, e, u:float) -> void:
	if e.phase == "cast":
		var order:Vector3 = e.hand + UP * u * .67
		v.item("tablet", order, UP - e.dir * (1. - u), .96, BRASS, u, u * 2.41)
		v.line(e.left, order, .047, ICE, u)
		v.ribbon(order, order + UP * 2.27, .17, FROST, u * .82, 5, u)
		return
	if e.phase != "release": return
	var a := _tail(u, .31)
	var flip := _out(u * 2.65)
	var seal_at:Vector3 = e.origin + UP * .29
	var tablet:Vector3 = e.origin + UP * (2.27 + _jump(u) * .74)
	v.item("tablet", tablet, UP - e.dir * .52, 1.39, BLOOD, a, flip * PI)
	v.item("seal", seal_at, e.dir, 1.94, BLOOD, a)
	v.ribbon(tablet + UP * 2.84, seal_at, .43, FROST, .94 * a, 5, u)
	v.glow(tablet, 1.57, FROST, a, 1.45)
	for i in 6:
		var n := _orient(e, TAU * i / 6. + .17 + .26 * sin(i * 4.3))
		var elbow:Vector3 = v.ground(e.origin + n * e.r * (.42 + .09 * sin(i * 2.7)) + n.cross(UP) * 1.77 * cos(i * 7.36), .36)
		var end_at:Vector3 = v.ground(e.origin + n * e.r * (.78 + .16 * flip), .27)
		var fork := elbow.lerp(end_at, .51) + n.cross(UP) * 1.48 - UP * .09
		v.ribbon(seal_at, elbow, .41, ICE, .86 * a, 5, u)
		v.glow(elbow, .89, ICE, a, 1.38)
		v.ribbon(elbow, end_at, .26, FROST, .91 * a, 5, u)
		v.ribbon(elbow, fork, .17, ICE, .69 * a, 5, u)
		v.puff(end_at, .89 + .42 * u, ICE, .51 * a, 1, u)

func _judgment(v, e, u:float) -> void:
	var size:float = .43 if e.studio else 1.
	if e.phase == "cast":
		# 刀沿用人物的持械动作，柄下三节链条由下垂到逐节甩直。
		var hinge:Vector3 = e.hand
		for k in 3:
			var pull := smoothstep(.09 * k, .76 + .1 * k, u)
			var axis:Vector3 = (e.dir * (.08 + .89 * pull) + e.side * (.27 - .16 * pull) - UP * (1. - .83 * pull)).normalized()
			var end_link := hinge + axis * (.32 * size)
			v.item("link", hinge.lerp(end_link, .5), axis, .413 * size, IRON.lerp(EMBER, pull), _out(u), 1.57 * k + .37 * pull)
			v.glow(hinge, .23 * size, EMBER, pull, 1.27)
			hinge = end_link
		v.ribbon(e.hand, hinge, .21 * size, FROST, .76 * u, 5, u)
		return
	if e.phase != "release": return
	var prev:Vector3 = e.hand
	v.item("link", prev, e.dir - UP * .17, .46 * size, BLOOD, _tail(u, .21), .39 + u * 1.23)
	v.glow(prev, .46 * size, EMBER, _tail(u, .08), 1.26)
	# 只取本帧仍可见的命中序列，人物志也按台上给定的三个点演示。
	# 每跳火头走完再引下一节。四跳最后一段在 .309 + .69 时收完。
	for i:int in e.points.size():
		var t := u - .103 * i
		if t < .0: break
		var hit:Vector3 = e.points[i] + UP * (.31 * size)
		if i == 0 and e.origin.distance_to(e.points[i]) > 16.: prev = hit + UP * 3.68
		var side := (hit - prev).cross(UP).normalized()
		if side.is_zero_approx(): side = e.side
		var weight := (.67 + .33 * Marks.strength(e, i)) * size
		_judgment_chain(v, prev, hit, side, weight, t)
		if t < .45:
			_judgment_cuff(v, hit, side, weight, t)
		prev = hit

func _judgment_chain(v, start:Vector3, hit:Vector3, side:Vector3, size:float, t:float) -> void:
	var span := start.distance_to(hit)
	if span < .15 * size or t >= .69: return
	var fade := 1. - smoothstep(.31, .69, t)
	var count := clampi(ceili(span / (.91 * size)), 2, 9)
	var lift := minf(.46 * size, span * .16) * (1. - .83 * smoothstep(.08, .39, t))
	var a := start
	for k in count:
		var f := float(k + 1) / count
		var b := start.lerp(hit, f) + UP * (_jump(f) * lift)
		var axis := (b - a).normalized()
		var pulse := t - .091 * f
		var heat := smoothstep(-.041, .012, pulse) * (1. - smoothstep(.13, .46, pulse))
		var across := side.rotated(axis, PI * .5 * (k % 2) + .32 * heat)
		var normal := axis.cross(across)
		var pitch := a.distance_to(b)
		var width := minf(1.19 * size, pitch * 1.28)
		var frame := Basis(across, normal, axis).scaled_local(Vector3(width, width, pitch * 1.27))
		var center := a.lerp(b, .5)
		v.prop("link", center, frame, IRON.lerp(EMBER, heat), fade)
		# 火沿铁环长边走，保留中孔和交替垂直的暗边。火头越过焊口才跳出白电。
		var weld := center - across * (.199 * width) + normal * (.071 * width)
		var edge := axis * (.32 * pitch)
		v.line(weld - edge, weld + edge, .092 * width, Color(1., .21, .08), heat * fade, 1.42)
		if pulse > .0 and pulse < .155 and (k % 2 == 0 or k == count - 1):
			var spark := pulse / .155
			var fork := b + (UP + side * (.82 if k % 4 == 0 else -.82)) * (width * (.19 + .59 * _jump(spark)))
			v.ribbon(b, fork, .24 * width, FROST, 1. - spark, 5, spark)
		a = b

func _judgment_cuff(v, hit:Vector3, side:Vector3, size:float, t:float) -> void:
	# 脚镣在原落点短促相扣后向两侧崩开，不跟随目标，不留下持续束缚圈。
	var shut := smoothstep(.014, .103, t)
	var split := clampf((t - .16) / .29, .0, 1.)
	var recoil := _out(split)
	var gap := (.64 * (1. - shut) + .83 * recoil) * size
	var flash := shut * (1. - smoothstep(.16, .26, t))
	var a := _tail(split, .19) * _out(t * 16.)
	var forward := UP.cross(side)
	for sign_v:float in [-1., 1.]:
		var flank := side * sign_v
		var pivot := hit + flank * gap + UP * size * (.32 * _jump(split) - .16 * split)
		var outer := flank.rotated(forward, sign_v * (.18 * (1. - shut) - 1.34 * recoil))
		for k in 3:
			var angle := (k - 1) * PI / 3.
			var face := outer * cos(angle) + forward * sin(angle)
			var tangent := forward * cos(angle) - outer * sin(angle)
			_panel(v, "scale", pivot + face * (.51 * size), face + UP * .32, tangent, Vector3(.42, .69, .77) * size, IRON.lerp(BLOOD, flash), a)
		var latch := pivot + forward * (.59 * size)
		v.ribbon(latch, latch + (UP + flank * .74) * (.79 * size), .22 * size, FROST, flash, 5, t)
	v.glow(hit + forward * (.59 * size), .84 * size, EMBER, flash, 1.47)

func _red_current(v, e, u:float) -> void:
	if e.phase == "cast":
		for i in 2:
			var hand:Vector3 = e.hand if i == 0 else e.left
			v.item("dao", hand + UP * .5, UP + e.side * (.77 - i * 1.54), 1.81, BLOOD, u)
			v.ribbon(hand, e.pos + UP * .14, .18, EMBER, .84 * u, 5, u)
		return
	if e.phase != "release": return
	var cycle:float = e.age / maxf(.09, float(e.fx.get("tick", .6)))
	var t := fposmod(cycle, 1.)
	var pulse := (1. - t) * (1. - t) if cycle >= 1. else 0.
	var a := _tail(u, .97)
	var expand := smoothstep(0., .52, cycle) * (.75 + pulse * .12)
	var chest:Vector3 = e.pos + UP * 1.09
	for j in 2:
		var angle := PI * j + cycle * 2.34 + .22 * sin(TAU * t)
		var n := _orient(e, angle)
		var tangent := n.cross(UP)
		var hilt:Vector3 = v.ground(e.pos + n * e.r * expand, 1.04 + .47 * cos(angle))
		var blade := (tangent + n * .42 + UP * (.43 - .86 * pulse)).normalized()
		var end_at := hilt + blade * 1.67
		v.item("dao", hilt + blade * .69, blade, 2.04, BLOOD, a, 1.37 + .63 * pulse)
		v.line(hilt + blade * .49, end_at, .091, IVORY, a, 1.21)
		v.glow(end_at, .74 + .53 * pulse, EMBER, .91 * a, 1.47)
		var drag := hilt - tangent * 1.21 - n * .16
		v.ribbon(drag - tangent * 1.28 - n * .68 + UP * .31, drag, .49, BLOOD, .77 * a, 3, t)
		v.ribbon(drag, end_at, .53, EMBER, .82 * a, 3, t)
		# 近身收链时只展开需要的几节。跨度拉大则按节距控制环长，避免断链。
		var chain := chest
		var count := clampi(ceili(chest.distance_to(hilt) / .78), 2, 9)
		for k in range(1, count + 1):
			var f := float(k) / count
			var shackle := chest.lerp(hilt, f) - (UP * .27 + tangent * .56) * (_jump(f) * (1. - pulse))
			var length := maxf(.03, chain.distance_to(shackle) * 1.27)
			v.item("link", chain.lerp(shackle, .5), shackle - chain, length, BRASS, .96 * a, k * PI * .5 + .41 * sin(TAU * t), clampf(.81 / length, .47, 1.12))
			if k%2 == 0: v.ribbon(chain, shackle, .22 + .22 * pulse, EMBER, (.59 + .39 * pulse) * a, 5, t)
			chain = shackle
		if pulse < .075: continue
		var last := end_at
		for k in 5:
			var spoke := _orient(e, angle + (k + 1) * .54)
			var root:Vector3 = v.ground(e.pos + spoke * e.r * (.52 + .44 * _out(t * 1.74)), .21 + .63 * pulse * (k%2))
			v.ribbon(last, root, .28 + .21 * pulse, BLOOD, pulse * a, 5, t)
			if k%2 == 0:
				v.line(root, last, .065, IVORY, pulse * a, 1.17)
				v.glow(root, .69, EMBER, a * pulse, 1.49)
			last = root

# 蔡庆。沿用弓手的扣弦位置，以长镞、簪花和帷幕区分四式。
func _flower_shot(v, e, u:float) -> void:
	var drawing:bool = e.phase == "cast"
	if not drawing and e.phase != "release": return
	var d:Vector3 = e.dir
	var side:Vector3 = e.side
	var size := .53 if e.studio else 1.
	var bow:Vector3 = e.left
	var pull := smoothstep(.0, .89, u) if drawing else 1.
	var nock:Vector3 = bow.lerp(e.hand, .58 + .42 * pull) - d * (.164 * pull)
	var tension := u if drawing else _tail(u * 2.31, .12)
	# 左手托弓，右手扣弦。弦心先追过弓把，再以逐次缩短的振幅回弹。
	if tension > .0:
		var flex := .0 if drawing else sin(45. * u) * exp(-8. * u)
		var joint := nock if drawing else nock.lerp(bow - d * .115, _out(u * 13.)) + d * (.296 * flex)
		for sign_v:float in [-1., 1.]:
			var limb := bow + (UP + side * .13) * (.61 * sign_v) - d * (.11 - .039 * flex)
			v.line(limb, joint, .028, IVORY, .91 * tension, 1.14)
			if not drawing:
				var slip := limb.lerp(joint, .52) + d * (.11 + .58 * u) + side * (.17 * flex)
				v.ribbon(limb, slip, .073, PEACH, .82 * tension, 4, u)
				v.ribbon(slip, joint + d * (.23 + u), .041, IVORY, .67 * tension, 4, u)
	var t := .0 if drawing else clampf(u * 3.35, .0, 1.)
	var long_axis := .96 if e.studio else 1.23
	var length := lerpf(long_axis, .99 if e.studio else 2.48, smoothstep(.0, .26, t))
	var start:Vector3 = e.origin + UP * (1.53 if e.studio else 1.14)
	var finish:Vector3 = e.end + UP * (1.41 if e.studio else 1.07)
	# 保留起止点与到达时刻。箭脱弦后匀速掠过，尾羽和红缨仅沿箭身拖曳。
	var tip := (nock + d * long_axis).lerp(start + d * long_axis, smoothstep(.0, .19, t)).lerp(finish, t)
	var axis := d if drawing else (d + UP * ((finish.y - start.y) / maxf(.1, float(e.len)))).normalized()
	var turn := .62 if drawing else .62 + 3.21 * t
	var face := UP * cos(turn) + side * sin(turn)
	var a := u if drawing else _tail(u * 1.55, .49)
	var ferrule := tip - axis * (length * .227)
	_panel(v, "bolt", tip - axis * (.5 * length), face, axis, Vector3(length * 1.48, length * 1.28, length), BRASS, a)
	v.line(tip - axis * (.19 * length), tip, .042 * size, IVORY, .95 * a, 1.28)
	v.glow(ferrule, .392 * size, GOLD, .87 * a, 1.19)
	for sign_v:float in [-1., 1.]:
		var flutter := .37 * sign_v + t * 6.87 + u * 4.24
		var radial := (side * (.8 + .17 * sin(flutter)) + UP * (.55 + .37 * cos(flutter))) * sign_v
		var spread := .13 + .18 * smoothstep(.0, .17, t)
		var knot := ferrule + radial * (.032 * length)
		var fold := knot + (radial * spread - axis * .26 - UP * (.15 * (1. - t))) * length
		var end := fold + (radial * (.11 * sin(flutter)) - axis * (.36 + .082 * sign_v) + UP * (.07 * cos(flutter))) * length
		v.ribbon(knot, fold, .143 * length, Color("ed3433"), a, 6, u)
		v.ribbon(fold, end, .084 * length, BLOOD, .96 * a, 6, u)
		if drawing:
			v.item("petal", fold, end - fold, .31 * size, PEACH, a, sign_v * .83)
	if drawing: return
	# 桃瓣按镞经过的位置依次脱落，近弓稠、远端疏。每瓣只带一小截卷起的气流。
	var count := 5 if e.studio else 9
	for i in count:
		var f := (.53 + i + .16 * sin(3.63 * i)) / count
		f *= .72 + .28 * f
		if f > t: break
		var lag := clampf((u - f / 3.35) / (1. - f / 3.35), .0, 1.)
		var angle := f * TAU * 1.68 + 2.1 * lag + .37 * sin(i * 2.41)
		var radial := side * cos(angle) + UP * sin(angle)
		var tangent := UP * cos(angle) - side * sin(angle)
		var swirl := .14 + (.41 + .17 * sin(i * 1.73)) * _out(lag * 3.8)
		var p := start.lerp(finish, f) + (radial * swirl + d * (.66 * _out(lag * 2.7)) - UP * (.67 * lag * lag)) * size
		var ink := PEACH if i % 3 != 1 else Color("f65e72")
		v.item("petal", p, radial + d * (.81 - lag), (.43 - .13 * cos(i * 2.31)) * size, ink, _tail(lag), angle + lag * 5.)
		var curl := p - (d * (.95 - .42 * lag) + tangent * (.31 + lag * .26)) * size
		v.ribbon(curl, p, (.133 + .047 * sin(i * 2.31)) * size, ink, .82 * _tail(lag * 1.69, .11), 6, lag)

func _black_bud(v, e, u:float) -> void:
	if e.phase == "cast":
		v.item("bolt", e.hand + e.dir * .41, e.dir, .98, IRIS, u)
		for i in 4:
			var n:Vector3 = e.side * cos(i * PI * .5) + UP * sin(i * PI * .5)
			v.item("petal", e.hand + e.dir * .83 + n * (.44 - .31 * u), e.dir + n * (1. - u), .58, IRIS, u, i * 1.57)
	elif e.phase == "release":
		v.ribbon(e.left - e.dir * .39, e.left + e.dir * .84, .28, INK, _tail(u), 3, u)
		v.puff(e.hand - e.dir * u * .73, .72 + u * .63, IRIS, .59 * _tail(u), 4, u)
	elif e.phase == "flight":
		if not e.studio:
			_bud_flight(v, e, u)
			return
		var turn:float = e.age * 13.
		v.item("bolt", e.pos, e.dir, 1.13, INK, 1., turn)
		for i in 4:
			var angle := turn + i * PI * .5
			var n:Vector3 = e.side * cos(angle) + UP * sin(angle)
			var base:Vector3 = e.pos + n * .18
			v.item("petal", base, e.dir + n * .44, .73, IRIS, .93, angle)
			v.ribbon(base - e.dir * minf(2.21, e.age * 25.) - n * .43, base, .28, INK if i%2 == 0 else IRIS, .87, 3, u)
		v.glow(e.pos + e.dir * .46, .46, LILAC, .92, 1.21)
	elif e.phase == "impact":
		var a := _tail(u, .39)
		if not e.studio:
			# 保留追命箭的镞和一小段箭尾。花萼围绕同一根轴从命中处炸开。
			var shaft:Vector3 = (e.dir + e.side * (.13 * sin(31. * u) * exp(-4.6 * u)) - UP * .13).normalized()
			v.item("bolt", e.pos - shaft * .44, shaft, 1.16, IRON, a, u * .53)
			v.line(e.pos - shaft * .97, e.pos - shaft * .21, .057, LILAC, _tail(u, .19), 1.29)
		v.puff(e.pos, 1.34 + u * .81, INK, .86 * a, 3, u)
		v.glow(e.pos, 1.06, LILAC, a, 1.41)
		for i in 6:
			var angle := i * TAU / 6. + .71 * u
			var n:Vector3 = e.side * cos(angle) + UP * sin(angle)
			var p:Vector3 = e.pos + n * (.19 + .68 * _out(u)) - e.dir * (u * u * .84)
			if not e.studio:
				p += UP * (.28 * _jump(u) - .46 * u * u) + e.side * (.17 * sin(angle + 6.9 * u) * u)
			v.item("petal", p, n - e.dir * (2. * u), .63, IRIS, a, angle)
			v.ribbon(e.pos, p, .18, IRIS, a, 3, u)

# 花托贴着镞根。瓣尖朝后张开，露出透甲头，两股紫焰绕着暗色尾流转动。
func _bud_flight(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var turn:float = e.age * 13.
	var tip:Vector3 = e.pos + d * .592
	var neck:Vector3 = e.pos + d * .212
	var length := minf(2.23, e.age * 25.)
	var face := UP * cos(turn) + s * sin(turn)
	_panel(v, "bolt", e.pos, face, d, Vector3(1.98, 1.83, 1.184), IRIS, 1.)
	v.line(tip, neck, .043, LILAC, .87, 1.23)
	v.glow(neck, .238, LILAC, .84, 1.11)
	v.ribbon(e.pos - d * length, e.pos, .491, INK, .95, 4, u)
	for i in 4:
		var angle := turn + i * PI * .5
		var outward := s * cos(angle) + UP * sin(angle)
		var curl := UP * cos(angle) - s * sin(angle)
		var petal := (-d + outward * (.41 + .064 * sin(turn * 2.)) + curl * .18).normalized()
		var base := neck + outward * .063
		var end := base + petal * .672
		_panel(v, "petal", base.lerp(end, .5), outward, petal, Vector3(.49, .62, .672), IRIS, .95)
		if i % 2 != 0: continue
		var span := maxf(.0, length - .419)
		var bend := end - d * (.42 * span) - curl * (.18 * span)
		var tail := bend - d * (.58 * span) - outward * (.22 * span)
		v.ribbon(end, bend, .237, IRIS, .85, 3, u)
		v.ribbon(bend, tail, .153, IRIS, .75, 3, u)

func _double_nock(v, e, u:float) -> void:
	if e.phase != "passive": return
	var a := _tail(u, .55)
	var hit:Vector3 = e.target + UP * (1.07 if e.studio else e.aim_height)
	if e.trigger == "on_hit":
		# 普攻箭已经命中。只在接触面留一段箭头和一瓣脱落的花。
		var recoil:Vector3 = (e.dir + e.side * (.149 * sin(26. * u) * exp(-4.4 * u))).normalized()
		var nock:Vector3 = hit - recoil * (.29 + .31 * (1. - _out(u * 3.7)))
		v.item("bolt", nock, recoil, .63, GOLD, .83 * a, .91)
		v.line(nock, hit + e.dir * .16, .056, IVORY, a, 1.13)
		v.glow(hit, .43, GOLD, _tail(u, .12), 1.28)
		var loose:Vector3 = hit - e.dir * (.31 * u) + e.side * (.48 * _out(u)) + UP * (.23 * _jump(u) - .57 * u * u)
		v.item("petal", loose, e.side + UP * (.81 - u), .32, PEACH, a, 6.2 * u)
		return
	if e.trigger == "crit":
		# 一次暴击的两道交剪残影，同一拍穿过同一个命中点。
		if e.studio:
			_double_nock_display(v, e, u)
			return
		var snap := _out(u * 2.69)
		for sign_v:float in [-1., 1.]:
			var cut:Vector3 = (e.dir + (-e.side * .63 + UP * .81) * sign_v).normalized()
			var tip := hit + cut * (snap * 1.27 - .12)
			v.item("bolt", tip - cut * .43, cut, .91, GOLD, a, u * 4.51 * sign_v)
			v.ribbon(hit - cut * 1.14, tip, .27, GOLD, a, 0, u)
			v.line(hit - cut * .91, tip, .062, IVORY, a, 1.37)
			for i in 2:
				var drift:Vector3 = e.side * sign_v * (.56 + .28 * i) + e.dir * (.28 - .53 * i)
				var p := hit + drift * _out(u) + UP * ((.43 + .28 * i) * _jump(u) - .39 * u * u)
				v.item("petal", p, drift - UP * u, .36, PEACH, _tail(u, .69), sign_v * (i + u * 6.2))
		v.glow(hit, .93, IVORY, _tail(u, .11), 1.58)
		return
	var grip:Vector3 = e.left.lerp(e.hand, .45) + e.dir * .26
	v.item("bolt", grip + e.dir * .33, e.dir, .84, BRASS, a, .65)
	for i in 4:
		var n:Vector3 = e.side * cos(i * PI * .5) + UP * sin(i * PI * .5)
		v.item("petal", grip + n * (.12 + .25 * (1. - _out(u))), n, .29, PEACH, a, i * 1.57)
	v.glow(grip, .37, GOLD, a * _jump(u))

# 弓外的交点略向台内收。四瓣分成上下两股随镞翻飞，箭尾不越过弓弦。
func _double_nock_display(v, e, u:float) -> void:
	var hit:Vector3 = e.target - STAGE_RIGHT * .126 - STAGE_NEAR * .281 + UP * 1.063
	var snap := _out(u * 2.69)
	var a := _tail(u, .55)
	for sign_v:float in [-1., 1.]:
		var cut := (-STAGE_RIGHT * .741 + STAGE_NEAR * .18 + UP * (.63 * sign_v)).normalized()
		var tip := hit + cut * (.609 * snap - .062)
		v.item("bolt", tip - cut * .272, cut, .572, GOLD, a, sign_v * u * 4.51)
		v.ribbon(hit - cut * .542, tip, .138, GOLD, .93 * a, 0, u)
		v.line(hit - cut * .43, tip, .026, IVORY, a, 1.17)
		for i in 2:
			var t := clampf((u - .068 * i) * 1.11, .0, 1.)
			var drift := STAGE_RIGHT * (.28 - .526 * i) + STAGE_NEAR * (.167 * sign_v)
			var lift := sign_v * (.231 + .137 * i) * _jump(t) - .23 * t * t
			var p := hit + drift * _out(t) + UP * lift
			v.item("petal", p, drift + UP * (.34 * sign_v - t), .163 + .04 * i, PEACH, _tail(t, .67), sign_v * (i + t * 5.43))
	v.glow(hit, .467, GOLD, _tail(u, .13), 1.24)

func _veil(v, e, u:float) -> void:
	var crown:Vector3 = e.pos + UP * 2.18 - e.dir * .59
	if e.phase == "cast":
		var hairpin:Vector3 = e.hand.lerp(crown, u) + (e.side * .42 + UP * .23) * _jump(u)
		v.item("needle", hairpin, e.side + UP * .34, .63, BRASS, u)
		for i in 4:
			var n := _orient(e, i * PI * .5 + u)
			v.item("petal", hairpin + n * .14, n, .23, PEACH, u, i)
		return
	if e.phase != "release": return
	var pluck := _out(u * 2.89)
	var pin:Vector3 = crown - e.dir * (.46 * pluck) + e.side * (.54 * pluck) + UP * (.17 * _jump(pluck) - .22 * pluck)
	v.item("needle", pin, e.side + UP * (.34 - pluck), .63, BRASS, _tail(u * 2.39, .38))
	v.glow(pin, .31, PEACH, .76 * _tail(u * 3.4, .21), 1.12)
	# 裂口从簪头传到下摆，两边始终朝身后走。弓梢回花留给真实吸血时刻。
	var crimson := Color("db3451")
	for j in 2:
		var s:Vector3 = e.side * (1. if j == 0 else -1.)
		var last := crown
		var last_hem := crown
		for k in 9:
			var f := k / 8.
			var t := maxf(0., u - .16 * f - .041 * j)
			var rip := _out(t * 2.92)
			var wind := sin(6.81 * f - 10.7 * t + 1.69 * j)
			var curl := smoothstep(.59, 1., f) * smoothstep(.0, .33, t)
			var spread := .08 + .27 * f + rip * (.36 + .74 * sin(f * 2.37) + .16 * wind) - .36 * curl
			var back := .14 * f + rip * (.21 + .96 * f + .13 * wind) + .57 * t * t
			var drop := 1.77 * f - rip * (.14 * wind + .32 * f) - curl * (.71 + .19 * j) + .28 * t * t
			var edge:Vector3 = crown + s * spread - e.dir * back - UP * drop
			var hem:Vector3 = edge + s * (.09 + .08 * wind) - UP * (.055 + .07 * cos(f * 5.6 - t * 8.))
			if k == 0:
				last = edge
				last_hem = hem
				continue
			var a := _tail(u, .34 + .31 * f) * (.61 + .39 * rip)
			var width := (.105 + .23 * sin(PI * (f - .055))) * (1. - .43 * curl)
			v.ribbon(last, edge, width, crimson, .48 * a, 6, u)
			v.ribbon(last_hem, hem, width * .73, INK, .36 * a, 4, u)
			if k == 2 or k == 5 or k == 8:
				var drift := smoothstep(.05 + .16 * f, .91, t)
				var petal:Vector3 = edge + s * (.37 * drift) - e.dir * (.68 * drift) + UP * (.28 * _jump(drift) - .58 * drift * drift)
				if not e.studio:
					petal += s * (.093 * sin(12. * drift + f * PI) * sin(PI * drift))
					var ground:Vector3 = v.ground(petal, .064)
					petal.y = maxf(ground.y, petal.y)
				var flutter:Vector3 = s + UP * wind - e.dir * drift
				if k == 8:
					v.item("petal", petal, flutter, .17, PEACH, rip * _tail(u, .74), u * 7.3 + j)
				else:
					var index := j * 2 + (1 if k == 5 else 0)
					var bud := _orient(e, index * PI * .5 + 1.)
					var blown := (crown + bud * .14).lerp(petal, rip)
					v.item("petal", blown, bud.lerp(flutter, rip), .23, PEACH, _tail(u, .71), index + 6.1 * t)
			last = edge
			last_hem = hem

# 沂水都头。钩镰、药囊和一对收缩的青瞳，黑夜中仍留足兵阵的可读空间。
func _venom(v, e, u:float) -> void:
	if e.phase == "cast":
		var tilt:Vector3 = UP - e.dir * u * .72
		var held:Vector3 = e.hand + tilt * .19
		v.item("bottle", held, tilt, .62, INK, u)
		v.glow(held + tilt * .31, .26, MINT, u, 1.41)
		v.ribbon(e.left, held, .17, INK, u, 4, u)
	elif e.phase == "release":
		v.ribbon(e.hand - e.dir * (.37 + u), e.hand + e.dir * .31, .26, MINT, .79 * _tail(u), 4, u)
		v.puff(e.hand - e.dir * u * .67, .82, INK, _tail(u), 4, u)
	elif e.phase == "flight":
		if not e.studio:
			_venom_flight(v, e, u)
			return
		var roll:float = e.age * 16.34
		var axis:Vector3 = UP * cos(roll) + e.dir * sin(roll)
		var spout:Vector3 = e.pos + axis * .53
		var length := minf(2.24, e.age * 26.)
		v.item("bottle", e.pos, axis, 1.07, INK, 1., roll * .57)
		v.glow(spout, .56, MINT, .95, 1.44)
		v.ribbon(e.pos - e.dir * length, e.pos, .76, INK, .97, 4, u)
		var trickle:Vector3 = spout - e.dir * (length * .46) + UP * .27 * cos(roll - .73)
		v.ribbon(spout, trickle, .25, MINT, .92, 2, u)
		v.ribbon(trickle, e.pos - e.dir * length - UP * .36, .17, MINT, .78, 2, u)
		for i in 4:
			var lag := fposmod(roll * .21 + .25 * i, 1.)
			var droplet:Vector3 = e.pos - e.dir * (length * lag) + e.side * (.21 * sin(i * 2.71 + roll)) + UP * (.22 * cos(roll - lag * 5.29) - lag * lag * .48)
			v.glow(droplet, .28 - .13 * lag, MINT, _tail(lag), 1.28)
	elif e.phase == "impact":
		var a := _tail(u, .48)
		var bite := _out(u * 2.46)
		v.puff(e.pos, 1.39 + .81 * bite, INK, .91 * a, 4, u)
		v.glow(e.pos, .94, MINT, .89 * _tail(u, .14), 1.43)
		for sign_v:float in [-1., 1.]:
			var fang:Vector3 = e.pos + e.side * sign_v * (.92 - .66 * bite) + UP * (.42 - .29 * bite)
			v.item("dagger", fang, -UP - e.side * sign_v * .63, .92, MINT, a, sign_v * 1.34)
			v.ribbon(fang + UP * .51 + e.side * sign_v * .33, fang - UP * .41, .21, MINT, a, 4, u)
		for i in 5:
			var n := _orient(e, i * TAU / 5.)
			var glass:Vector3 = e.pos + n * _out(u) * 1.02 + UP * (_jump(u) * (.38 + .18 * cos(i)) - u * .85)
			v.item("chunk", glass, n + UP * (1. - u * 2.), .22, INK, _tail(u, .7), 6.2 * u + i)
			# 瓶壁先碎，毒液沿碎片惯性随后飞出，落点留给现有减速与眩晕反馈。
			if not e.studio and i % 2 == 0:
				var t := clampf((u - .025 * i) * 1.46, .0, 1.)
				var splash:Vector3 = e.pos + n * (.83 * t) + UP * (.37 * _jump(t) - .77 * t * t)
				var velocity := n * .83 + UP * (1.48 - 4.5 * t)
				v.ribbon(splash - velocity * .12, splash, .094, MINT, _tail(t, .41), 2, t)
				v.glow(splash, .17, MINT, _tail(t, .39), 1.16)

# 正身翻滚，囊口放出的液滴按各自离口时的角度甩向后方。只描当前弹身附近的短尾。
func _venom_flight(v, e, u:float) -> void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var roll:float = e.age * 16.34 - atan(.72)
	var axis := UP * cos(roll) + d * sin(roll)
	var spout:Vector3 = e.pos + axis * .526
	var speed := maxf(.01, float(e.fx.get("proj_speed", 480.)) / 16.)
	var span := minf(minf(.074, 2.24 / speed), e.age)
	var flow := smoothstep(.0, .042, span)
	v.item("bottle", e.pos, axis, 1.07, INK, 1., roll * .57)
	v.glow(spout, .346, MINT, .91, 1.29)
	v.ribbon(e.pos - d * (span * speed), e.pos, .746, INK, .94, 4, u)
	var prev := spout
	for i in range(1, 7):
		var t := i / 6.
		var lag := span * t
		var angle := roll - 16.34 * lag
		var drip := UP * cos(angle) + d * sin(angle)
		var sweep := d * cos(angle) - UP * sin(angle)
		var p:Vector3 = e.pos - d * (lag * speed) + drip * .526 + sweep * (lag * 4.12)
		p += (s * (.178 * sin(roll + t * 3.2) * t) - UP * (.362 * t * t)) * flow
		v.ribbon(prev, p, .202 - .103 * t, MINT, .94 - .41 * t, 2, u)
		if i % 2 == 0:
			var drop := p + s * (.133 * sin(angle * 3.71)) - UP * (.116 + .29 * t)
			v.glow(drop, .219 - .083 * t, MINT, .87 * flow, 1.26)
		prev = p

func _tiger_eyes(v, e, p:Vector3, size:float, opening:float, a:float) -> void:
	# 眉骨近水平展开，瞳孔沿同一根竖轴收缩。俯视时也留出两眼之间的空隙。
	var across:Vector3 = STAGE_RIGHT if e.studio else (e.dir * .87 - e.side * .49).normalized()
	var lift:Vector3 = (UP - across.cross(UP) * .43).normalized()
	for sign_v:float in [-1., 1.]:
		var side := across * sign_v
		var eye := p + side * .52 * size
		var inner := eye - side * .32 * size
		var outer := eye + (side * .48 + lift * .19) * size
		var lower := eye + lift * (.076 - .224 * opening) * size
		v.ribbon(inner - side * .09 * size, outer + lift * .076 * size, .46 * size, INK, a, 4, opening)
		v.line(inner, outer, .063 * size, MINT, a, 1.16)
		v.line(inner, lower, .038 * size, MINT, a)
		v.line(lower, outer, .038 * size, MINT, a)
		v.glow(eye, (.064 + .114 * opening) * size, FROST, a, 1.27)
		v.ribbon(eye + lift * .094 * size, lower, .078 * size, INK, a * opening, 4, opening)

func _mute_roar(v, e, u:float) -> void:
	var back:Vector3 = -STAGE_NEAR if e.studio else (e.side * -.87 - e.dir * .49).normalized()
	var size := .61 if e.studio else 1.
	var h := 2.47 if e.studio else 2.89
	if e.phase == "cast":
		var brow:Vector3 = e.pos + UP * (h - .28 * (1. - u)) + back * .65
		_tiger_eyes(v, e, brow, size * (.52 + .48 * u), u, u)
		v.ribbon(e.left, e.hand, .17, INK, .74 * u, 4, u)
		return
	if e.phase != "release": return
	var a := _tail(u, .43)
	var glare:Vector3 = e.origin + UP * (h + .23 * size * _jump(u)) + back * .65
	v.puff(glare + back * .13, 1.84 * size, INK, a * .51, 4, u)
	_tiger_eyes(v, e, glare, size * (1. + .37 * _out(u * 4.1)), _tail(u, .18), a)
	for i in 9:
		var t := clampf((u - .033 * (i%3)) / .92, 0., 1.)
		var n := _orient(e, i * TAU / 9. + .12)
		var tangent := n.cross(UP)
		var radius:float = e.r * (.2 + .74 * _out(t * 1.54))
		var p:Vector3 = v.ground(e.origin + n * radius, size * (.54 + .51 * (1. - t)))
		var reach := radius * .31 * (1. - .82 * t)
		var fade := _tail(t, .21) * a
		var knee := p + UP * (.72 * size * (1. - t) * sin(i * 5.6))
		v.ribbon(p - tangent * reach, knee, .33 * size, IRIS, .74 * fade, 4, t)
		v.ribbon(knee, p + tangent * reach, .21 * size, INK, .83 * fade, 4, t)
		v.line(p - tangent * (.14 * size), knee, .089 * size, MINT, .77 * fade)

func _night_track(v, e, u:float) -> void:
	if e.phase != "passive": return
	var a := _tail(u, .43)
	var blade:Vector3 = e.hand + e.dir * .64
	v.item("hook", blade, e.dir + UP * .29, 1.64, INK, .69 * a, 1.31)
	var point:Vector3 = blade + e.dir * .74
	v.line(point, point - e.dir * .38 + UP * .38, .071, MINT, a, 1.28)
	v.ribbon(blade - e.dir * .58, point, .22, INK, .94 * a, 4, u)
	v.ribbon(point - e.dir * .91 - UP * .41, point, .17, MINT, .89 * a, 0, u)
	for i in 3:
		var t := clampf((u - .11 * i) / .77, 0., 1.)
		var p:Vector3 = v.ground(e.origin - e.dir * (1.96 - i * .64) + e.side * (.24 if i%2 == 0 else -.24), .09)
		v.puff(p, .82, INK, _tail(t), 1, t)
		v.glow(p, .26, MINT, _tail(t) * .68)
		for j in range(-1, 2):
			var pad:Vector3 = p + e.side * (.19 * j) + e.dir * (.31 - absf(j) * .06)
			v.glow(pad, .17, MINT, _tail(t) * .96)
			v.line(pad, pad + e.dir * (.21 - .054 * absf(j)), .041, MINT, _tail(t, .17))

func _dark_canopy(v, e, u:float) -> void:
	var size := .413 if e.studio else 1.
	var height := 2.07 if e.studio else 3.41
	if e.phase == "cast":
		var lift:Vector3 = (UP - STAGE_RIGHT * .84).normalized() if e.studio else (UP + e.dir * .46).normalized()
		var hook:Vector3 = e.hand + lift * (.74 * size)
		v.item("hook", hook, lift, 2.01 * size, IRON, u, .81)
		for sign_v:float in [-1., 1.]:
			v.ribbon(hook + lift * (.87 * size), e.pos + e.side * sign_v * ((1.55 + u) * size) + UP * height, .59 * size, INK, u, 4, u)
		return
	if e.phase != "release": return
	var open := _out(e.age * 1.83)
	var a := _tail(u, .966)
	var blink := .5 + .5 * cos(e.age * 3.17)
	var eye:Vector3 = e.pos + UP * 2.87 - e.dir * .45 - e.side * .56
	if e.studio: eye = e.pos + UP * 2.54 - STAGE_NEAR * .52
	_tiger_eyes(v, e, eye, .83 if e.studio else 1.37, blink, a * (.42 + .47 * blink))
	var first:float = .16 * e.age + e.seed
	var radius:float = (.21 + .68 * open) * e.r
	var corner_dir := _orient(e, first)
	var p:Vector3 = v.ground(e.pos + corner_dir * radius, height + .56 * size * sin(3. * first + u))
	# 演武台的天空压缩在肩后，前檐垂向台阶，留出人物的脸和持枪手。
	if e.studio: p -= UP * (1.66 * smoothstep(-.27, .74, corner_dir.dot(STAGE_NEAR)))
	for i in 8:
		var angle:float = TAU * i / 8. + first
		var n := _orient(e, angle)
		var next := _orient(e, angle + PI * .25)
		var t := fposmod(.37 * i + e.age * 1.81, 1.)
		var q:Vector3 = v.ground(e.pos + next * radius, height + .56 * size * sin(3. * (angle + PI * .25) + u))
		if e.studio: q -= UP * (1.66 * smoothstep(-.27, .74, next.dot(STAGE_NEAR)))
		var arch := p.lerp(q, .5) + (n + next) * (.024 * radius) + UP * size * (.65 + .43 * sin(i * 4.8))
		var width := (.99 + .34 * sin(1.7 * i)) * size
		# 檐背保持暗色，只有风揭开的半边檐口透光，雨丝自暗面飘出。
		var edge := .5 + .5 * sin(1.51 * e.age - i * PI * .5)
		var tint := IRIS.lerp(FROST, .28 + .47 * edge)
		v.ribbon(p, arch, width, Color("201836"), .81 * a, 4, u)
		v.ribbon(arch, q, .87 * width, Color("46315e"), .77 * a, 4, u)
		var lip := arch.lerp(q, .16 - .14 * edge) - UP * (.14 * width)
		var corner := q + (UP * (.11 + .08 * edge) + next * .087) * size
		v.ribbon(lip, corner, (.139 + .109 * edge) * size, tint, (.58 + .29 * edge) * a, 6, u)
		var drip := p.lerp(arch, .48 + .31 * cos(i * 4.5))
		var fall := (UP * 3.17 + n * 1.27) * size
		if e.studio: fall *= clampf((drip.y - .09) / fall.y, .0, 1.)
		# 雨滴离檐后逐渐加速，落在当前坡面上。远处的雾仍与檐口共用批次。
		if not e.studio:
			fall = drip - v.ground(drip - fall, .094)
		var distance := t * (.49 + .51 * t)
		var drop := drip - fall * distance
		v.ribbon(drop + fall * minf(.14 + .23 * t, distance), drop, .28 * size, tint, .92 * _jump(t) * a, 4, t)
		if i%2 == 0: v.puff(p, 1.81 * size, INK, .57 * a, 4, u)
		p = q

# 焦挺。相扑用掌根、抱身与拧腕，岩石的翻滚以真实走距为轴角。
func _quake_palm(v, e, u:float) -> void:
	if e.phase == "cast":
		for i in 5:
			var finger:Vector3 = e.hand + e.side * (i - 2) * .087
			v.line(finger, finger + UP * (.29 - .037 * absf(i - 2.)) + e.dir * .17 * u, .05, CLAY, u)
		v.ribbon(e.left, e.hand, .16, SOIL, u, 1, u)
		return
	if e.phase != "release": return
	var press := _out(u * 4.63)
	var a := _tail(u, .49)
	var heel:Vector3 = e.target - e.dir * .79 + UP * (.25 + .96 * (1. - press))
	_panel(v, "stone", heel, UP, e.dir, Vector3(2.35, .59, 1.85), SOIL, .92 * a)
	v.puff(heel, 2.37 + .7 * u, CLAY, a * .67, 1, u)
	for i in 5:
		var n := _orient(e, (i - 2.) * .32 - (.33 if i == 0 else 0.))
		var knuckle:Vector3 = heel + e.side * (i - 2) * .42 + e.dir * .65
		var length := 1.78 - .19 * absf(i - 2.) - (.39 if i == 0 else 0.)
		var tip := knuckle + n * length
		_panel(v, "stone", knuckle.lerp(tip, .5), UP, n, Vector3(.51, .53, length * .93), CLAY, a)
		var trench:Vector3 = v.ground(e.target + n * e.r * (.48 + .39 * press), .16)
		var knot := tip.lerp(trench, .42) + n.cross(UP) * (.14 * cos(i * 3.73))
		v.ribbon(tip, knot, .51, SOIL, .97 * a, 1, u)
		v.ribbon(knot, trench, .69, CLAY, .89 * a, 1, u)
		v.item("chunk", knot + UP * (.29 * _jump(u)), n + UP * (.63 - u), .54 + .21 * sin(i * 2.7), SOIL, a, u * 5.)
	for i in 8:
		var n := _orient(e, i * PI * .25)
		var p:Vector3 = v.ground(e.target + n * e.r * (.31 + .65 * _out(u * 1.62)), .14)
		p += UP * _jump(u) * (.79 + .39 * cos(i * 2.12))
		v.item("chunk", p, n + UP * (1.24 - 2.36 * u), .84 + .21 * sin(i * 4.89), SOIL, _tail(u, .68), 1.66 * u)
		v.puff(p - UP * .16, 1.27, CLAY, a * .48, 1, u)

func _boulder(v, e, u:float) -> void:
	var gather:float
	var meters:float
	var a:float
	var drop := .0
	if e.phase == "cast":
		gather = .21 * u
		meters = 0.
		a = u * .61
	elif e.phase == "release":
		gather = .21 + .79 * smoothstep(.0, maxf(.01, float(e.fx.get("windup", .4))), e.age)
		meters = _distance(e)
		if e.landed: drop = clampf((e.age - e.span) / maxf(.01, e.duration - e.span), .0, 1.)
		a = _tail(drop, .59)
	else: return
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var spin := (meters + Marks.clipped(e)) / .86
	var pressure := absf(sin(spin * 1.7))
	var waist:Vector3 = e.pos + UP * (.83 + .059 * pressure)
	# 压低身侧重心，露出头、躯干和膝部。拳腕上的厚石跟随真手，不在身前堆一整块。
	if not e.landed:
		for sign_v:float in [-1., 1.]:
			var side := s * sign_v
			var fist:Vector3 = e.hand if sign_v > .0 else e.left
			var shoulder := waist + UP * .51 + side * .39
			var forearm := shoulder.lerp(fist, .64) + side * .13
			var knuckle := fist + side * .07
			var upstroke := (knuckle - shoulder).normalized()
			if upstroke.length_squared() < .01:
				upstroke = UP + d * (.37 * sign_v - .41 * pressure)
			elif absf(upstroke.dot(side)) > .96:
				upstroke = (upstroke + UP * .39).normalized()
			_panel(v, "chunk", forearm, side, upstroke, Vector3(.61, .57, .83) * (.47 + .53 * gather), SOIL, a)
			v.item("stone", knuckle, d + side * .41, .34 + .17 * gather, CLAY, a, sign_v * pressure)
			v.ribbon(shoulder, forearm, .34, CLAY, a * gather * .74, 1, u)
	# 两列岩片按实走距离交替碾地。上翻时贴肋变薄，落到靴侧时棱角翻出。
	for i in 8:
		var angle := spin + TAU * i / 8.
		var n := d * sin(angle) + UP * cos(angle)
		var roll := d * cos(angle) - UP * sin(angle)
		var side := s if i%2 == 0 else -s
		var weight := clampf(.51 - .49 * n.y, .0, 1.)
		var start:Vector3 = e.pos + side * (1.09 + .31 * sin(3.1 * i)) + d * (.96 * cos(i * 1.83)) + UP * .12
		var guard := waist + n * (.51 + .16 * weight) + side * (.32 + .13 * sin(i * 2.6))
		var p := start.lerp(guard, gather)
		if e.landed:
			var rest:Vector3 = v.ground(guard + side * (.59 + .27 * sin(i)) - d * (.77 + .36 * cos(i)), .09)
			p = guard.lerp(rest, drop * drop) + UP * (.18 * _jump(drop))
		var size := Vector3(.62 + .15 * weight, .49, .68 + .19 * weight) * (.91 + .12 * cos(i * 2.47))
		_panel(v, "chunk", p, n + side * .66, roll + side * (.27 * cos(i) + drop), size, CLAY if i%3 == 0 else SOIL, a)
		if n.y > -.53 or meters < .08: continue
		var heel:Vector3 = v.ground(p - d * .19, .09)
		var ridge := heel - d * .37 + side * .26 + UP * .27
		var spray := ridge - d * (.63 + .37 * weight) + side * .31 + UP * (.24 * pressure)
		v.ribbon(heel, ridge, .56, SOIL, a, 1, u)
		v.ribbon(ridge, spray, .83, CLAY, .86 * a, 1, u)
		v.puff(heel + UP * .13, 1.32, CLAY, .91 * a, 1, u)
	# 翻滚后的砂砾在半步外落地，再小跳一次。停步后只余原地滚落的碎屑。
	if meters < .08: return
	var spacing := 1.35
	var step := floori(meters / spacing)
	for i in 4:
		var mark := step - i
		if mark < 0: break
		var behind := meters - mark * spacing
		var t := minf(1., behind / (4. * spacing) + drop)
		if t >= 1.: continue
		var side := s if mark%2 == 0 else -s
		var base:Vector3 = v.ground(e.pos - d * behind + side * (.36 + .77 * _out(t)), .09)
		var rise := _jump(t / .69) if t < .69 else .23 * _jump((t - .69) / .31)
		var fade := a * _tail(t, .69)
		var pebble := base + UP * (rise * (.48 + .21 * sin(mark * 2.8)))
		v.item("stone", pebble, side + UP * (1. - 2. * t), .33, SOIL, fade, t * 6.1)
		v.item("chunk", pebble + side * (.43 * t) - d * (.71 * t), side - UP * t, .21, CLAY, fade, t * 9.4)
		v.puff(base, .87 + .54 * t, SOIL, .73 * fade, 1, t)

func _grappling(v, e, u:float) -> void:
	if e.phase == "cast":
		for i in 2:
			var wrist:Vector3 = e.hand if i == 0 else e.left
			v.item("link", wrist, e.side, .43, BRASS, u)
			v.ribbon(wrist, wrist + e.dir * (1.31 * u) - UP * .25, .23, CLAY, u, 6, u)
		return
	if e.phase != "release": return
	var pull := _out(u * 1.83)
	var a := _tail(u, .46)
	var catch_point:Vector3 = e.end + UP * .94
	var impact:Vector3 = e.hand.lerp(e.left, .5) + e.dir * .54
	if e.longest_pull >= 0:
		var h:float = e.heights[e.longest_pull] * .86
		catch_point = e.origins[e.longest_pull] + UP * h
		impact = e.grips[e.longest_pull] + UP * h
	for j in 2:
		var wrist:Vector3 = e.hand if j == 0 else e.left
		var side:Vector3 = e.side if j == 0 else -e.side
		var far:Vector3 = catch_point + side * (.47 if e.longest_pull >= 0 else e.width * .29)
		var turn := PI * smoothstep(.04, .66, u)
		var lock:Vector3 = side * (.34 * cos(turn)) + UP * (.27 * sin(turn) * (1. - 2. * j))
		var grip := impact + lock if e.longest_pull >= 0 else far.lerp(impact + lock, pull)
		var middle := wrist.lerp(grip, .49) - side * (.54 + .23 * pull) + UP * .24
		v.ribbon(wrist, middle, .19, BRASS, a, 6, u)
		v.ribbon(middle, grip, .21, CLAY, a, 6, u)
		v.cord(wrist, middle, .069, IRON, a, u)
		v.cord(middle, grip, .074, BRASS, a, u)
		var last := grip + (far - grip).limit_length(.53) * (1. - pull) if e.longest_pull >= 0 else far
		var wake := grip.lerp(last, .38) + side * .31 - UP * .18
		v.ribbon(last, wake, .24, IRON, .46 * a, 4, u)
		v.ribbon(wake, grip, .34, IRON, .81 * a, 4, u)
		_panel(v, "link", grip, UP + side * .39, side + UP * (.94 - pull), Vector3(1.44, 1.34, .91), BRASS, a)
		v.glow(grip, .39, GOLD, .72 * a, 1.18)
		for i in 4:
			var f := minf(1., .09 + .16 * i + pull * .52)
			var filing := last.lerp(wrist, f) + side * .38 * sin(9. * f) - UP * .31 * cos(6. * f)
			v.item("link", filing, e.dir, .39 + .09 * sin(i), IRON, a * _tail(f, .87), i * 1.62 + u * 5.2)
	# 踩地拧身。金属边在两腕交错的一瞬掠过，反向飞出的碎甲按原位移切线抛起。
	if e.age > .31:return
	var t:float = e.age / .31
	for i in mini(3, e.origins.size()):
		var skid:Vector3 = (e.origins[i] - e.points[i]).slide(UP)
		var foot:Vector3 = e.points[i] + UP * .12
		var center:Vector3 = e.grips[i] + UP * (.12 + e.heights[i] * .72)
		var push:Vector3 = e.dir if skid.length_squared() < .04 else skid.normalized()
		for k:float in [-1.,1.]:
			var flank:Vector3 = e.side * k * (.41 - .21 * t)
			var chip := center + flank + push * (.94 * t) + UP * (.27 * _jump(t) - .67 * t)
			v.item("scale", chip, push, .29, IRON, _tail(t), t * 6.1 * k)
			v.line(center + flank, chip, .051, GOLD, _tail(t) * .74, 1.15)
		if skid.length_squared() > .04:
			if t < .68:
				var start:Vector3 = v.ground(e.origins[i].lerp(e.points[i], smoothstep(.0, .68, t)), .08)
				v.ribbon(start, foot, .22, CLAY, (1. - t / .68) * .56, 1, t)
			v.puff(foot + push * (.24 * t), .56 + .36 * t, CLAY, _tail(t) * .42, 1, t)

func _grind(v, e, u:float) -> void:
	if e.studio:
		_mill_display(v, e, u)
		return
	if e.phase == "cast":
		var stamp:Vector3 = e.left.lerp(e.hand, .5) + UP * (.91 * u)
		v.item("seal", stamp, e.dir, .73 + .41 * u, BRASS, u)
		for i in 4:
			var edge := _orient(e, i * PI * .5)
			v.item("chunk", stamp + edge * (.92 - u * .47), edge, .43, SOIL, u)
		return
	if e.phase != "release": return
	var begin := _out(e.age * 2.29)
	var a := _tail(u, .964)
	if e.age < .88:
		var hit:float = e.age / .88
		v.item("seal", e.pos + UP * (2.86 - 2.61 * _out(hit * 3.)), e.dir, 1.91, BRASS, _tail(hit, .42))
		v.puff(e.pos + UP * .28, 1.36 + begin * 2.43, CLAY, _tail(hit), 1, hit)
	for layer in 2:
		var turn:float = e.age * (.73 if layer == 0 else -1.18) + layer * .87
		for i in 5:
			var angle := turn + i * TAU / 5.
			var n := _orient(e, angle)
			var tangent := n.cross(UP)
			var spin:float = e.age * 4.26 + i * 2.31 + layer
			var phase_v := fposmod(spin / TAU, 1.)
			var radius:float = e.r * (.83 - .36 * layer + .058 * cos(spin)) * begin
			# 岩印刚触地时分批起石，半径不足时不把十块岩片叠在掌下。
			var reveal := smoothstep(.04 + .073 * layer, .41 + .173 * layer, begin)
			if reveal < .01: continue
			var opacity := a * reveal
			var floor_height := .31 + .54 * layer + .19 * sin(spin)
			var p:Vector3 = v.ground(e.pos + n * radius, floor_height)
			var stone:Vector3 = p + UP * _jump(phase_v) * (.21 + .33 * layer)
			var size := .92 + .18 * sin(i * 3.74 + layer)
			_panel(v, "chunk", stone, UP + n * (.57 * sin(spin)), tangent + UP * (.23 * cos(spin)), Vector3(1.57, 1.56, 2.23 - layer * .48) * size, SOIL, opacity)
			var turn_back := .54 if layer == 0 else -.66
			var tail:Vector3 = v.ground(e.pos + _orient(e, angle - turn_back) * radius, floor_height - .08)
			var bend := p + (_orient(e, angle - turn_back * .46) - n) * radius
			bend.y = lerpf(p.y, tail.y, .46) + .11
			v.ribbon(tail, bend, 1.24, SOIL, opacity * .65, 1, phase_v)
			v.ribbon(bend, p, .98, CLAY, opacity * .87, 1, phase_v)
			var grit := p.lerp(bend, .57) + UP * (.68 * _jump(phase_v)) + n * .49
			v.item("chunk", grit, n + UP * (1. - phase_v * 2.), .49 * size, CLAY, opacity * _tail(phase_v), spin)
			v.ribbon(p, grit, .19, EMBER, .71 * opacity * _jump(phase_v), 3, phase_v)
			if layer == 0 and phase_v < .53:
				var spark := p + tangent * (.73 + .52 * phase_v) + UP * .24
				v.line(p, spark, .071, EMBER, opacity, 1.43)
				v.glow(p, .55, GOLD, opacity)

func _mill_display(v, e, u:float) -> void:
	# 掌下岩印落在脚边。前缘略抬，让碎石绕过台唇；高低两层各留出石缝。
	var grip:Vector3 = e.left.lerp(e.hand, .5) - UP * .234
	if e.phase == "cast":
		var stamp := grip - UP * (.244 * (1. - u))
		v.item("seal", stamp, e.dir, .32 + .155 * u, BRASS, u)
		for i in 4:
			var edge := _orient(e, i * PI * .5)
			v.item("chunk", stamp + edge * (.412 - u * .13), edge, .137, SOIL, u)
		return
	if e.phase != "release": return
	var begin := _out(e.age * 2.29)
	var a := _tail(u, .964)
	if e.age < .88:
		var hit:float = e.age / .88
		var foot:Vector3 = e.pos - STAGE_RIGHT * .55 + STAGE_NEAR * .244 + UP * .183
		v.item("seal", grip.lerp(foot, _out(hit * 3.)), e.dir, .475, BRASS, _tail(hit, .42))
		v.puff(foot, .47 + begin * .651, CLAY, .68 * _tail(hit), 1, hit)
	for layer in 2:
		var turn:float = e.age * (.73 if layer == 0 else -1.18) + layer * .87
		for i in 5:
			var angle := turn + i * TAU / 5.
			var n := _orient(e, angle)
			var tangent := n.cross(UP)
			var spin:float = e.age * 4.26 + i * 2.31 + layer
			var phase_v := fposmod(spin / TAU, 1.)
			var front := maxf(0., n.dot(STAGE_NEAR))
			var radius := (.63 + .37 * begin) * (1.311 - .33 * layer + .059 * cos(spin))
			var height := .225 + .393 * layer + .077 * sin(spin) + front * (.171 - .131 * layer)
			var p:Vector3 = e.pos + n * radius + UP * height
			var stone := p + UP * _jump(phase_v) * (.083 + .061 * layer)
			var size := (.86 + .16 * sin(i * 3.74 + layer)) * (.53 + .47 * begin)
			_panel(v, "chunk", stone, UP + n * (.57 * sin(spin)), tangent + UP * (.23 * cos(spin)), Vector3(.434, .541, .658 - layer * .133) * size, SOIL, a)
			var turn_back := .54 if layer == 0 else -.66
			var bend := p + (_orient(e, angle - turn_back * .46) - n) * radius + UP * .029
			var tail := p + (_orient(e, angle - turn_back) - n) * radius - UP * .032
			v.ribbon(tail, bend, .287, SOIL, a * .58, 1, phase_v)
			v.ribbon(bend, p, .239, CLAY, a * .72, 1, phase_v)
			var grit := p.lerp(bend, .57) + UP * (.277 * _jump(phase_v)) + n * .136
			v.item("chunk", grit, n + UP * (1. - phase_v * 2.), .151 * size, CLAY, a * _tail(phase_v), spin)
			v.ribbon(p, grit, .068, EMBER, .81 * a * _jump(phase_v), 3, phase_v)
			if layer == 0 and phase_v < .53:
				var spark := p + tangent * (.26 + .232 * phase_v) + UP * .093
				v.line(p, spark, .027, EMBER, a, 1.27)
				v.glow(p, .218, GOLD, a)

# 石勇。锤以锤头为重心。铜钱呼应旧日赌徒，家书由晨风托起。
func _sun_swing(v, e, u:float) -> void:
	if e.phase == "cast":
		var direction:Vector3 = (UP * (1.12 - .89 * u) - e.side).normalized()
		v.item("hammer", e.hand + direction * .62, direction, 2.11, BRASS, u, 1.51)
		v.glow(e.hand + direction * 1.47, .68, GOLD, u)
		v.puff(e.pos + e.side * .56 + UP * .09, .84 * u, SOIL, u, 1, u)
		return
	if e.phase != "release": return
	var a := _tail(u, .6)
	var sweep := -1.57 + 10.21 * (1. - (1. - u) * (1. - u))
	var radial := _orient(e, sweep)
	var shaft := (radial + UP * (.23 - .58 * sin(u * PI))).normalized()
	var grip:Vector3 = e.origin + radial * .48 + UP * 1.16
	var head := grip + shaft * (.74 + .335 * 2.53)
	v.item("hammer", grip + shaft * .74, shaft, 2.53, BRASS, a, 1.41 + .46 * sin(sweep))
	v.glow(head, .93, GOLD, a, 1.48)
	var last := head
	for i in range(1, 14):
		var f := i / 13.
		var trail := _orient(e, sweep - f * (3.81 - u * 1.69))
		var extent:float = lerpf(2.06, e.r * .88, sin(f * PI * .72))
		var p:Vector3 = v.ground(e.origin + trail * extent, .63 + .51 * cos(f * 3.12 + sweep))
		var strength := (1. - f * f * .87) * a
		v.ribbon(last, p, .93 - f * .68, GOLD, strength, 0, u)
		if i < 5: v.line(last, p, .061, IVORY, strength, 1.26)
		if i%2 == 0:
			v.puff(p, 1.31 + .37 * f, CLAY, .78 * strength, 1, u)
			var grit := p + trail * (.24 + .59 * f) + UP * (.45 * _jump(f))
			v.ribbon(grit + trail.cross(UP) * .62, grit, .17, EMBER, strength, 3, u)
		last = p
	var heart:Vector3 = e.pos + UP * 1.16
	var return_at:Vector3 = last.lerp(heart, .48) - _orient(e, sweep - (3.81 - u * 1.69)).cross(UP) * 1.31 + UP * .61
	v.ribbon(last, return_at, .26, MINT, .61 * _jump(u), 4, u)
	v.ribbon(return_at, heart, .19, MINT, .73 * _jump(u), 4, u)
	v.glow(heart, .63, MINT, _jump(u), 1.24)

func _hammer_toss(v, e, u:float) -> void:
	if e.phase == "cast":
		var axis:Vector3 = (UP - e.dir * u * 1.47).normalized()
		v.item("hammer", e.hand + axis * .71, axis, 2.54, GOLD, u, 1.53)
		v.ribbon(e.hand, e.hand + axis * 1.57, .19, GOLD, u, 0, u)
		return
	if e.phase != "release": return
	var a := _tail(u, .49)
	var start:Vector3 = e.origin + UP * 1.23
	var finish:Vector3 = e.end + UP * .92
	var travel := _out(u * 1.74)
	var spin := -1.01 + travel * 16.61
	var axis:Vector3 = e.dir * sin(spin) + UP * cos(spin)
	var mass := start.lerp(finish, travel) + UP * (.41 * _jump(travel))
	var head := mass + axis * .51
	v.item("hammer", head - axis * (.335 * 2.68), axis, 2.68, BRASS, a, 1.46)
	v.glow(head, 1.29, GOLD, a, 1.39)
	v.ribbon(start, mass, .52, CLAY, .81 * _tail(u, .18), 1, u)
	var prev := head
	for i in range(1, 6):
		var f := maxf(0., travel - .036 * i)
		var angle := -1.01 + 16.61 * f
		var p:Vector3 = start.lerp(finish, f) + UP * (.41 * _jump(f)) + (e.dir * sin(angle) + UP * cos(angle)) * .51
		v.ribbon(prev, p, .49 - .061 * i, GOLD, a * .89, 3, u)
		v.line(prev, p, .066, IVORY, a, 1.28)
		prev = p
	for i in 7:
		var spot := .17 + floorf(i / 2.5) * .36 + .031 * (i%3)
		var t := clampf((u - .27 * spot) / .73, 0., 1.)
		if t <= 0. or spot > travel: continue
		var side:Vector3 = e.side * cos(i * PI)
		var spark:Vector3 = v.ground(start.lerp(finish, spot) + e.dir * (.94 * t) + side * (1.14 * t), .13)
		spark += UP * _jump(t) * (.42 + .25 * sin(i))
		v.line(spark - e.dir * .49, spark, .072, GOLD, _tail(t), 1.37)
		v.item("chunk", spark, side + UP * (1. - t), .21, BRASS, _tail(t), i + 6. * t)

func _lucky_coin(v, e, u:float) -> void:
	if e.phase != "passive": return
	var a := _tail(u, .58)
	if e.trigger == "crit":
		var t := minf(1., u * 1.42)
		var fade := _tail(t, .44)
		var hit:Vector3 = e.target + UP * (1.08 if e.studio else e.aim_height)
		var across:Vector3 = (e.side * .53 + e.dir * .85).normalized()
		var lift:Vector3 = (UP * .68 + e.dir * .39 - e.side * .62).normalized()
		var normal := across.cross(lift)
		var kicked:Vector3 = hit + e.dir * (.48 * _out(t)) + UP * (.46 * _jump(t) - .37 * t)
		_panel(v, "coin", kicked, normal + lift * t * 1.17, across, Vector3.ONE * 1.13, GOLD, fade)
		for i in 4:
			var corner_angle := PI * (.25 + i * .5)
			var n := across * cos(corner_angle) + lift * sin(corner_angle)
			var corner := hit + n * (.13 + .23 * _out(t))
			v.line(corner, hit + n * (.49 + .83 * _out(t)), .076, IVORY, fade, 1.48)
			v.glow(corner + n * .34, .26, GOLD, .89 * fade)
		v.glow(hit, .85, GOLD, _tail(t, .11), 1.51)
		return
	if e.trigger == "lifesteal":
		var chest:Vector3 = e.pos + UP * 1.24 + e.dir * .13
		var wrist:Vector3 = e.hand + UP * .16
		var source:Vector3 = wrist + (e.target + UP * (1.07 if e.studio else e.aim_height) - wrist).limit_length(2.48)
		var pull := smoothstep(.0, .48, u)
		var return_flow := smoothstep(.48, .91, u)
		var bead := source.lerp(wrist, pull).lerp(chest, return_flow) + UP * (.24 * _jump(pull) + .11 * _jump(return_flow))
		var toward:Vector3 = (e.dir + UP * .55).normalized()
		_panel(v, "coin", wrist, toward, e.side, Vector3.ONE * .55, BRASS, a)
		v.ribbon(source.lerp(wrist, pull * pull), bead, .15, GOLD, a * (1. - pull), 6, u)
		if u >= .48: v.ribbon(wrist, bead, .14, IVORY, a, 6, u)
		v.glow(bead, .34, GOLD, _tail(u, .82), 1.23)
		v.glow(chest, .51, MINT, _tail(u, .89) * return_flow, 1.14)
		return
	var angle := u * 8.53
	var face:Vector3 = (UP * cos(angle) + e.dir * sin(angle)).normalized()
	var coin:Vector3 = e.hand + UP * (.13 + .69 * _jump(u)) + e.side * (.21 * cos(angle))
	_panel(v, "coin", coin, face, e.side, Vector3.ONE * .52, BRASS, a)
	v.line(coin - face * .34, coin + face * .49, .052, IVORY, .84 * a, 1.41)
	v.glow(coin, .61, GOLD, a * .74, 1.27)

# 握把落在锤柄局部 -.34，锤心在 +.335。两端打击面沿上扬弧的切线，
# 起手、举过肩、落腕始终绕同一只手转，不让竖柄从胸口穿到额前。
func _lift_dawn_hammer(v, e, u:float, winding:bool, a:float) -> Vector3:
	var reach:Vector3 = -STAGE_RIGHT if e.studio else (e.dir * .91 - e.side * .42).normalized()
	var size := .932 if e.studio else 2.16
	var elevation := .48 * smoothstep(.0, 1., u) if winding else .48 + .32 * _out(u * 3.7) - .39 * smoothstep(.56, 1., u)
	var angle := .119 + elevation * (.64 if e.studio else 1.)
	var lift := reach * cos(angle) + UP * sin(angle)
	var tangent := UP * cos(angle) - reach * sin(angle)
	var grip:Vector3 = e.hand
	var axes := Basis(tangent, lift.cross(tangent), lift)
	var center := grip + lift * (.34 * size)
	v.prop("hammer", center, axes.scaled_local(Vector3(.91, .85, 1.) * size), BRASS, a)
	return center + lift * (.335 * size)

func _daybreak(v, e, u:float) -> void:
	if e.studio:
		_dawn_display(v, e, u)
		return
	var winding:bool = e.phase == "cast"
	if not winding and e.phase != "release": return
	var a := u if winding else _tail(u, .57)
	var head := _lift_dawn_hammer(v, e, u, winding, a)
	if winding:
		v.glow(head + UP * .39, .93 * u, GOLD, u, 1.36)
		for i in 3:
			var paper:Vector3 = e.left + UP * (.24 * u - .23) + e.side * (.24 * (i - 1)) + e.dir * (.33 + .21 * u)
			v.item("paper", paper, UP + e.side * (.53 * (i - 1)), .51, IVORY, u, i * .36)
		return
	var rise := _out(u * 1.84)
	var sun:Vector3 = head + UP * (.39 + .67 * rise) + (e.dir - e.side * .39) * (.27 * rise)
	v.glow(sun, 1.43 + .86 * rise, GOLD, .77 * a, 1.36)
	v.glow(sun, .96, IVORY, a, 1.61)
	v.ribbon(head + UP * .21, sun, .32, GOLD, .68 * a, 6, u)
	for i in 10:
		var angle := .13 + i * TAU / 10. + .24 * sin(i * 4.6)
		var n := _orient(e, angle)
		var ray := n + UP * (.22 + .47 * cos(2. * i))
		var tip := sun + ray * (.66 + (.43 + .28 * cos(i * PI)) * rise)
		v.ribbon(sun, tip, .31 - .11 * cos(i * 2.4), GOLD, .81 * a, 0, u)
		var t := clampf((u - (i%3) * .05) / .89, 0., 1.)
		var reach:float = e.r * (.11 + (.63 + .19 * sin(i * 4.11)) * _out(t * 1.84))
		var outer:Vector3 = v.ground(e.origin + n * reach, .39 + .51 * _jump(t))
		var shoulder := outer + (_orient(e, angle - .31) * .83 - n) * reach + UP * (.39 + .69 * _jump(t))
		var curl := outer + (_orient(e, angle - .62) * .61 - n) * reach + UP * (.17 + .3 * cos(i))
		v.ribbon(curl, shoulder, .61, GOLD, a * .77, 4, t)
		v.ribbon(shoulder, outer, .44, MINT, a * .76, 4, t)
		v.glow(outer, .86 + .23 * sin(i), GOLD, a * _jump(t), 1.26)
		if i%2 != 0: continue
		var wind := n.cross(UP) * sin(t * 6.13 + i)
		var letter := shoulder + UP * (_out(t) * (1.24 + .91 * _jump(t))) + wind * .61
		v.item("paper", letter, UP + wind * .93, 1.23, IVORY, _tail(t, .63), t * 5.37 + i)
		v.glow(letter - UP * .26, .72, MINT, .74 * _tail(t, .36), 1.14)

func _dawn_display(v, e, u:float) -> void:
	var winding:bool = e.phase == "cast"
	if not winding and e.phase != "release": return
	var a := u if winding else _tail(u, .57)
	var head := _lift_dawn_hammer(v, e, u, winding, a)
	if winding:
		v.glow(head + UP * .14, .349, GOLD, a, 1.22)
		for i in 3:
			var paper:Vector3 = e.left - UP * (.321 - u * .099) + STAGE_RIGHT * (.141 * (i - 1))
			v.item("paper", paper, UP + STAGE_RIGHT * (.53 * (i - 1)), .218, IVORY, u, i * .36)
		return
	var rise := _out(u * 1.84)
	var sun := head + UP * (.14 + .29 * rise) - STAGE_NEAR * (.33 * rise)
	v.glow(sun, .64 + .211 * rise, GOLD, .84 * a, 1.41)
	v.glow(sun, .35, IVORY, a, 1.57)
	v.ribbon(head + UP * .092, sun, .132, GOLD, .49 * a, 6, u)
	for i in 10:
		var angle := .13 + i * TAU / 10. + .127 * sin(i * 4.6)
		var ray := STAGE_RIGHT * cos(angle) + UP * sin(angle) + STAGE_NEAR * (.189 * sin(2. * i))
		var tip := sun + ray * (.166 + (.106 + .072 * cos(i * PI)) * rise)
		v.ribbon(sun + ray * .091, tip, .103 - .031 * cos(i * 2.4), GOLD, .88 * a, 0, u)
		var t := clampf((u - (i % 3) * .05) / .89, 0., 1.)
		var n := STAGE_RIGHT * cos(angle) + STAGE_NEAR * sin(angle)
		var reach := .316 + (.737 + .123 * sin(i * 4.11)) * _out(t * 1.84)
		var outer:Vector3 = e.origin + n * reach + UP * (.171 + .206 * _jump(t))
		var shoulder := outer - n.cross(UP) * .27 + UP * (.137 + .259 * _jump(t))
		var curl := shoulder - n.cross(UP) * .232 - UP * (.082 + .066 * cos(i))
		v.ribbon(curl, shoulder, .167, GOLD, a * .76, 4, t)
		v.ribbon(shoulder, outer, .115, MINT, a * .78, 4, t)
		v.glow(outer, .261 + .074 * sin(i), GOLD, a * _jump(t), 1.18)
		if i % 2 != 0: continue
		var flank := STAGE_RIGHT * (-1. if i % 4 == 0 else 1.)
		var wind := n.cross(UP) * sin(t * 6.13 + i)
		var drift:Vector3 = e.origin + flank * (.695 + .053 * i) + STAGE_NEAR * (.173 * (i - 4)) + wind * .116
		var letter := drift + UP * (.31 + _out(t) * (.733 + .061 * i + .26 * _jump(t)))
		v.item("paper", letter, UP + wind * .93, .261, IVORY, _tail(t, .63), t * 5.37 + i)
		v.glow(letter - UP * .085, .208, MINT, .74 * _tail(t, .36), 1.07)
