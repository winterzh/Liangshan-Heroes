extends RefCounted
## 水军。水线取落脚地形，刃口跟手，离体的浪、残片和绳索留在结算点。
const BOOK := {
	"ruan_brother_q": [1.15, "压刀分水，两道白浪沿脚下冲程后掠，刹停时尾浪先合、刀缝随后收沫"],
	"ruan_brother_w": [.79, "两掌把船首水楔压向落点，两舷错开翻卷，断苇被水推起又顺流伏下"],
	"ruan_brother_e": [.96, "双踵引碧流交错攀腕，两滴绯珠先后沿腕弯回胸前"],
	"ruan_brother_r": [1.12, "金刃贴水翻起，分身两侧水帘错身裂开，飞沫在帘外落地"],
	"zhang_shun_q": [.83, "肩头墨浪分成五股，鞭梢轮番抽地，沿切向甩出紫墨水痕"],
	"zhang_shun_w": [1.06, "背鳍拖出单侧海青卷浪，刹步时碎沫沿来路回落，摊开一层白水"],
	"zhang_shun_e": [.54, "青紫双丝错时牵回两滴水珠，入胸时隐现一抹翠光"],
	"zhang_shun_r": [1.63, "两尾银鱼错时破水，转体剪尾后一高一低交错扎入水面，入水处分开白沫与气泡"],
	"zhang_drag": [.91, "反手下捞，旋流裹着漂苇沉入水眼，成功拖向岸边时分出两道泡沫尾流"],
	"shan_tinggui_q": [.92, "落雷掀起向外翻卷的环浪，分叉电弧沿起伏浪脊扩张后沉落"],
	"shan_tinggui_w": [.64, "两手间蓄起电隙，水线引出折雷，交接处炸出短促支流"],
	"shan_tinggui_e": [.62, "双踵交替拖出青电，电弧沿腿侧折上腕甲，迸出短促火星"],
	"shan_tinggui_r": [6.0, "三柄钢叉随身绕行牵动低云，叉尖按雷暴节拍接地放电"],
	"li_jun_q": [.85, "急流挺起浪脊越顶砸落，冲面崩出甲片，两侧白沫沿地面倒卷"],
	"li_jun_w": [.75, "鲨鳞循两肋交叠扣紧，铜光逐片擦过外凸的鳞脊"],
	"li_jun_e": [.88, "铁链从松弛到绷紧，双爪锚横扫四次掠地，铁屑顺势翻滚，回收时链腹迟摆"],
	"li_jun_r": [1.52, "引水沉腕，三道江浪错峰砸落，铜鳞掠脊，断竹抛离浪头后随回水卷回裂口"],
	"zhang_heng_q": [1.04, "镜光循两股浅水分流，水沿倒影袍角升肩，肩后白沫坠回双涡"],
	"zhang_heng_w": [.99, "湿网旋张，八个坠子分先后触地弹起水珠，网兜迟落，菱眼沿地面向心收束"],
	"zhang_heng_e": [.82, "双岸礁前浪脚拍合，浪尖后翻，回流把剥落的铁甲卷回岸边"],
	"zhang_heng_r": [5.0, "朱绳悬起铜铃，铃舌错拍轻叩，睡莲随声波俯仰，花瓣落水漂开"],
	"ruan_xiaowu_q": [.61, "朴刀压膝横截，四丛苇秆随刀锋依次断开，斜倒后留下半截苇根"],
	"ruan_xiaowu_w": [.54, "刀锋斜劈挑开泥水，湿泥低抛回落，飞沫越过泥团在切口外摊开"],
	"ruan_xiaowu_e": [.48, "双踵错步，岸边溅水、旱地蹭开泥沙，榴花旋落肩后"],
	"ruan_xiaowu_r": [.64, "沉腕压刀，厚刃骤停回颤，铜光从掌根滑过刀尖"],
	"ruan_xiaoqi_q": [.51, "枪尖平刺分水，红缨随劲滞后、急停反摆，串珠沿枪尖两侧错落溅开"],
	"ruan_xiaoqi_w": [.89, "前手送枪、后手追握，两次抢攻轻重有别，红缨慢半拍折回"],
	"ruan_xiaoqi_e": [.78, "麻绳贴肋交叉绞紧，肩结回弹，青苇随后舒展"],
	"ruan_xiaoqi_r": [.93, "斜枪钉地后杆颤缨跳，硬泥短滚、裂竹高翻，收枪才离开刺点"],
	"tong_wei_q": [1.03, "水柱拧出双角蛟首，鳞背破浪上扬，长须与浪沫随势折落"],
	"tong_wei_w": [.89, "紫雾中符纸夹旋收拢，交叉缄口线把散乱妖气压回符下"],
	"tong_wei_e": [.95, "两枚弯牙合噬，绯色气流分股回旋入掌，在指间凝成暗珠"],
	"tong_wei_r": [.88, "指尖收成猩红细束直贯落点，暗印裂开，断丝抽回两侧"],
	"tong_meng_q": [.72, "水雷在掌前鼓胀，贴水掀起折返电浪，碎泡从下往上迸散"],
	"tong_meng_w": [1.1, "上下两片蜃壳扣拢，翻出的紫烟收成眨眼蜃影再散开"],
	"tong_meng_e": [.94, "两块铁枷夹合，交错锁链拉直坠地，锁眼蹦出火星"],
	"tong_meng_r": [1.34, "四股蛇行水脉从脚边分流，鳞首分别探出，苇丛摇开落水"],
	"meng_kang_q": [3.0, "火箭错时绕身盘飞，尾焰牵出弯曲硝烟，射尽后余烬飘散"],
	"meng_kang_w": [.95, "追命火弹拖烟俯冲，弹头撞碎，震起飞旋铁皮与分层烟尘"],
	"meng_kang_e": [.53, "短促炮焰向上散成扇形炽弹，热屑各自划弧冷却"],
	"meng_kang_r": [6.0, "多列火矢错落斜坠，地面火斑先亮，着地火舌被气流推开"],
	"shan_flood": [1.18, "浑浊洪峰裹着碎沫横推泥水，漂木打转，退水露出泥沙和伏苇"],
}

# 两个剧情关借用数值的近身招式。保持刀枪的实际动作，剥离法术演出。
const SLOT_NOTES := {
	"zhang_shun": {
		"ruan_xiaoqi_q": "枪影贴水上挑，枪头离水时拖出一弯飞沫",
		"ruan_xiaoqi_w": "湿缨随枪横扫留下一弯碎水，收枪后水珠沿切向飞出落地",
		"ruan_xiaoqi_e": "吸气挺胸，肩侧水珠错开滑落，在脚边摊成几点浅沫",
	},
	"zhang_heng": {
		"ruan_xiaowu_q": "借撑篙的反腕劲向内收，刀光从半腰横过，带起一扇飞水",
		"ruan_xiaowu_w": "双手下压，刀光斜劈急收，刃边甩出水珠与破碎木屑",
		"ruan_xiaowu_e": "脚踵侧滑甩开一线泥水，腰间三枚网坠由轻到重错开回摆",
	},
	"ruan_xiaoer": {
		"ruan_xiaowu_q": "架刀拦截后屈肘卸力，火屑沿迎敌一面飞落，脚下蹭开两股黄土",
		"ruan_xiaowu_w": "反手斜削挑起碎石和干苇，石块先回弹停住，苇梢随后翻落",
	},
	"gongsun_sheng": {
		"ruan_xiaowu_w": "压袖藏刀后直劈收腕，刀痕窄直，扬尘带动两片枯叶",
	},
}

const Impact = preload("res://chronicle/effects/arts/impact84.gd")
const UP := Vector3.UP
const FOAM := Color("e3fff9")
const CLEAR := Color("7acbd5")
const JET := Color("358999")
const DEEP := Color("225569")
const JADE := Color("74e4b3")
const MILK := Color("fff4d3")
const IRON := Color("90abb7")
const BRASS := Color("e6ac56")
const RUST := Color("a36a3f")
const LOAM := Color("8e6c52")
const STRAW := Color("bca572")
const ROSE := Color("da3f33")
const SHADE := Color("50396e")
const LILAC := Color("b18bbe")
const STORM := Color("52617f")
const FLASH := Color("bbe9ff")
const HOT := Color("ffb54e")
const FIRE := Color("ef5926")
const SMOKE := Color("735e59")
# 人物志水军默认以 28° 展示。用台面上的横轴和纵轴排景，转动镜头时景物仍留在原处。
const STAGE_RIGHT := Vector3(.882948,.0,-.469472)
const STAGE_NEAR := Vector3(.469472,.0,.882948)

func draw(v, e, u:float)->void:
	match e.id:
		"ruan_brother_q": _wave_cut(v,e,u)
		"ruan_brother_w": _water_prow(v,e,u)
		"ruan_brother_e": _liquid_grip(v,e,u)
		"ruan_brother_r": _single_image(v,e,u)
		"zhang_shun_q": _ink_whip(v,e,u)
		"zhang_shun_w": _fish_leap(v,e,u)
		"zhang_shun_e": _return_soul(v,e,u)
		"zhang_shun_r": _silver_shoal(v,e,u)
		"zhang_drag": _drag(v,e,u)
		"shan_tinggui_q": _thunder_tide(v,e,u)
		"shan_tinggui_w": _conductor(v,e,u)
		"shan_tinggui_e": _galvanize(v,e,u)
		"shan_tinggui_r": _eye(v,e,u)
		"li_jun_q": _crusher(v,e,u)
		"li_jun_w": _shark_armor(v,e,u)
		"li_jun_e": _weigh_anchor(v,e,u)
		"li_jun_r": _maelstrom(v,e,u)
		"zhang_heng_q": _double_image(v,e,u)
		"zhang_heng_w": _fishing_net(v,e,u)
		"zhang_heng_e": _shore(v,e,u)
		"zhang_heng_r": _lullaby(v,e,u)
		"ruan_xiaowu_q":
			match e.hero:
				"zhang_heng": _oarsman_slice(v,e,u)
				"ruan_xiaoer": _guard_intercept(v,e,u)
				_: _low_cut(v,e,u)
		"ruan_xiaowu_w":
			match e.hero:
				"zhang_heng": _oarsman_chop(v,e,u)
				"ruan_xiaoer": _guard_backhand(v,e,u)
				"gongsun_sheng": _traveller_chop(v,e,u)
				_: _close_chop(v,e,u)
		"ruan_xiaowu_e":
			if e.hero=="zhang_heng":_oarsman_slip(v,e,u)
			else:_sidestep(v,e,u)
		"ruan_xiaowu_r": _heavy_grip(v,e,u)
		"ruan_xiaoqi_q":
			if e.hero=="zhang_shun":_diver_thrust(v,e,u)
			else:_level_thrust(v,e,u)
		"ruan_xiaoqi_w":
			if e.hero=="zhang_shun":_diver_grip(v,e,u)
			else:_change_grip(v,e,u)
		"ruan_xiaoqi_e":
			if e.hero=="zhang_shun":_diver_breath(v,e,u)
			else:_corded_ribs(v,e,u)
		"ruan_xiaoqi_r": _stake(v,e,u)
		"tong_wei_q": _breach(v,e,u)
		"tong_wei_w": _muzzle(v,e,u)
		"tong_wei_e": _consume(v,e,u)
		"tong_wei_r": _death_finger(v,e,u)
		"tong_meng_q": _water_mine(v,e,u)
		"tong_meng_w": _mirage(v,e,u)
		"tong_meng_e": _stocks(v,e,u)
		"tong_meng_r": _snakes(v,e,u)
		"meng_kang_q": _rocket_wheel(v,e,u)
		"meng_kang_w": _fire_shell(v,e,u)
		"meng_kang_e": _scatter(v,e,u)
		"meng_kang_r": _rain(v,e,u)
		"shan_flood": _inundation(v,e,u)
	if Impact.visible(e) and e.kind in ["smite", "atkspeed"]:
		_water_contacts(v, e)

# 主浪留在法术中心。水脚、断甲和束身的渔绳只跟随结算表中可见的中招位置。
func _water_contacts(v, e) -> void:
	var t:float = e.age / Impact.SECONDS
	var a := _fade(t, .39)
	var kick := _out(t * 1.75)
	var personal:bool = e.kind == "atkspeed" and not e.fx.get("allies", false)
	for i in mini(e.points.size(), Impact.LIMIT):
		var foot:Vector3 = e.pos if personal else e.points[i]
		var h := Impact.height(e, i)
		var at := foot + UP * h
		var d := Impact.radial(foot, e.target, e.dir)
		var s := d.cross(UP)
		match e.id:
			"ruan_brother_w":
				# 船首犁开两股水线，到人脚下再分成两舷。
				for j in 2:
					var side := s * _side(j)
					var jet := foot + UP * (.17 + (.75 + .28 * j) * sin(PI * t)) + side * .61 * kick
					v.ribbon(foot + UP * .13 - d * .49, jet + d * t, .32, CLEAR, .91 * a, 2, t)
					v.line(jet + d * t, jet + d * t + side * .29 - UP * (.46 * t), .071, FOAM, a)
			"zhang_shun_q":
				var curl := s * (.83 - 1.66 * kick) + UP * (.79 - .92 * t)
				Impact.cut(v, at, s - UP * .37, t, LILAC, SHADE)
				v.ribbon(at, at + curl, .27, SHADE, a, 6, t)
				v.puff(at + curl, .33, SHADE, a, 1, t)
			"shan_tinggui_q":
				var contact := foot + UP * .14
				var knee := contact + s * (.22 * cos(20. * t)) + UP * .41
				v.line(at, knee, .079, FLASH, _fade(t * 1.7), 1.28)
				v.line(knee, contact, .063, CLEAR, a)
				_spray(v, contact, d, .71, .69, t, 1, FLASH)
			"li_jun_q", "li_jun_e", "zhang_heng_e":
				# 腐甲由浪推走、被锚侧剥、向内卷回三种方向分开。
				var kick_dir := s if e.id == "li_jun_e" else (-d if e.id == "zhang_heng_e" else d)
				var source := at - kick_dir * .24
				Impact.chip(v, source, kick_dir * 1.08, t, "scale", .41, BRASS if e.id == "li_jun_q" else IRON, .57)
				if e.id == "li_jun_e":
					Impact.cut(v, source, s - UP * .18, t, MILK, BRASS)
				else:
					_spray(v, foot + UP * .28, kick_dir, 1.11, .77, t, 2, CLEAR)
			"zhang_heng_w", "tong_meng_e":
				var iron:bool = e.id == "tong_meng_e"
				var lock := foot + UP * (h * (.48 if iron else .26) + .17 * kick)
				Impact.cuff(v, lock, d, s, t, IRON if iron else STRAW, iron)
				if iron:
					v.line(lock + s * .36, lock + s * (.43 + .63 * kick) - UP * (.35 * t), .065, HOT, _fade(t * 2.), 1.27)
				else:
					v.item("stone", lock + d * .39 - UP * (.21 * t), -UP + d * .23, .22, RUST, a)
			"ruan_xiaowu_q", "ruan_xiaowu_w":
				var low:bool = e.id == "ruan_xiaowu_q"
				var edge := foot + UP * h * (.43 if low else .81)
				Impact.cut(v, edge, s + UP * .13 if low else UP - s * .56, t, MILK, IRON)
				Impact.chip(v, edge, (s if low else d) * .76, t, "chunk", .16, LOAM, .23)
			"ruan_xiaoqi_q", "ruan_xiaoqi_r":
				var spear:Vector3 = e.dir if e.id == "ruan_xiaoqi_q" else (d - UP).normalized()
				Impact.cut(v, at, spear, t, FOAM, BRASS)
				_spray(v, foot + UP * (.34 * h), d, .84, .67, t, 2, FOAM)
			"tong_wei_q":
				var rise := foot + UP * (.43 + h * kick) + d * (.49 * t)
				v.ribbon(foot + UP * .07, rise, .49, JET, a, 2, t)
				v.puff(rise, .77, FOAM, a, 2, t)
				v.item("scale", rise + s * .13, UP + d * t, .36, JADE, a, 6.2 * t)
			"tong_wei_w":
				var throat := at + UP * (.29 * h)
				Impact.cut(v, throat, s + UP * .57, t, LILAC, SHADE)
				Impact.cut(v, throat, s - UP * .57, t, MILK, SHADE)
				v.item("paper", throat - d * .33, -UP + s * .26, .48, LILAC, a, t * .43)
			"tong_wei_r":
				var exit_pt:Vector3 = at + e.dir * (.61 + .39 * kick)
				v.line(at - e.dir * .41, exit_pt, .091, HOT, _fade(t * 1.8), 1.41)
				for j in 2:
					var thread:Vector3 = exit_pt + s * _side(j) * .68 * kick - UP * .61 * t * t
					v.ribbon(at.lerp(exit_pt,t), thread, .16, ROSE, a, 6, t)
			"tong_meng_w":
				for j in 2:
					var wing := s * _side(j)
					var lip := at + wing * (.24 + .69 * (1. - kick)) + UP * (.28 * sin(t * PI))
					v.item("scale", lip, UP + wing * (1. - kick), .77, LILAC, a, .71 * _side(j))
				v.puff(at + UP * .41 * t, 1.12, SHADE, .71 * a, 1, t)
			"meng_kang_w":
				Impact.chip(v, at, d * 1.56, t, "chunk", .28, HOT.lerp(IRON, kick), .51)
				Impact.ember(v, at, d, t, MILK, FIRE, SMOKE)
			"shan_flood":
				var base := foot + UP * .21
				_spray(v, base, e.dir, 1.19, .61, t, 2, STRAW)
				v.ribbon(base - e.dir * .31, base + e.dir * (.41 + t), .48, LOAM, .83 * a, 1, t)
			"zhang_shun_r":
				for j in 2:
					var slip:Vector3 = foot + e.side * _side(j) * .39 + UP * .19
					v.ribbon(slip - e.dir * (1.08 * kick), slip + e.dir * .31 + UP * (.51 * t), .23, FOAM if j == 0 else JADE, a, 2, t)
			"ruan_xiaoqi_w":
				Impact.cut(v, at + s * .29, d + UP * .33, t, MILK, ROSE)
				Impact.cut(v, at - s * .29, d - UP * .28, t, MILK, BRASS)

func _out(t:float)->float:
	var s := 1. - clampf(t,0.,1.)
	return 1. - s*s*s

func _fade(t:float, start:=.48)->float:
	return 1. - smoothstep(start,1.,t)

func _side(n:int)->float:
	return -1. if n%2==0 else 1.

# 波腹透青，背光的卷舌先抬起再越过腹部。起止点是贴地的浪脚。
func _curl(v, a:Vector3, b:Vector3, d:Vector3, h:float, t:float, alpha:float, c:=JET)->void:
	if alpha<.008:return
	var base := UP*(.27*h)
	var middle := a.lerp(b,.52)+UP*(.76*h)+d*h*(.19+.28*t)
	var lip := a.lerp(b,.24)+UP*(.52*h)-d*h*.19
	var arc := a.lerp(b,.83)+UP*(.54*h)+d*h*.13
	v.ribbon(a+base,b+base,h*1.46,c,alpha*.94,1,t)
	v.ribbon(a+base,middle,h*.91,DEEP,alpha*.87,4,t)
	v.ribbon(middle,b+base,h*.76,c,alpha*.89,4,t)
	v.ribbon(lip,arc,h*.46,CLEAR,alpha*.64,2,t)
	v.puff(middle,h*.72,FOAM,alpha*.64,1,t)
func _spray(v, p:Vector3, d:Vector3, reach:float, h:float, t:float, n:int, c:=FOAM, strength:=1., size:=1.)->void:
	if t>=1. or t<0. or strength<.005:return
	for j in n:
		var f := fposmod(.33+j*.618,1.)
		var q := t/(.74+.26*f)
		if q>=1.:continue
		var drift := d.rotated(UP,_side(j)*(.09+.96*f))*reach*(1.2-.6*f)
		var top := h*(.37+.63*f)
		var at := p+drift*q+UP*(.1+top*4.*q*(1.-q))
		var vel := drift+UP*(4.*top*(1.-2.*q))
		var fade := strength*_fade(q,.7)
		v.line(at-vel*.099,at,(.069+.046*f)*clampf(h,.87,1.66)*size,c,fade,1.04)
		if j%2==0:v.glow(at,(.17+.13*f)*size,c,.83*fade,1.06)

func _chip(v, key:String, p:Vector3, d:Vector3, span:float, h:float, t:float, size:float, tint:Color, spin:float)->void:
	if t<0. or t>=1.:return
	var drift := d*span*t*(1.23-.23*t)
	var at := p+drift+UP*(.08+4.*h*t*(1.-t))
	var angle := spin*(.23+t)
	v.item(key,at,d*cos(angle)+UP*sin(angle),size,tint,_fade(t,.74),spin*t*.76)

# 起飞点和落点由各招固定在世界里。尾丝取同一条抛物线稍前的一点，
# 低处接一笔沿动量摊开的水纹，复用空中那笔的预算。失去高度后不发光。
func _spindrift(v, root:Vector3, end:Vector3, rise:float, age:float, gauge:float, tint:Color, opacity:=1.)->void:
	if age<=.0 or age>=1. or opacity<.01:return
	var u := age/.82
	if u>=1.:
		var settle := (age-.82)/.18
		var slide := end-root
		slide.y = .0
		var tail := end-slide*.068
		var front := end+slide*(.19*settle)
		if tint==HOT:
			v.line(tail,front,gauge*.64,HOT,opacity*(1.-settle),.66)
		else:
			v.ribbon(tail,front,gauge*(1.4+1.8*settle),tint,.71*opacity*(1.-settle),2,settle)
		return
	var back := maxf(.0,u-.087)
	var at := root.lerp(end,u)+UP*(4.*rise*u*(1.-u))
	var tail := root.lerp(end,back)+UP*(4.*rise*back*(1.-back))
	var alpha := opacity*smoothstep(.0,.074,u)
	v.line(tail,at,gauge*(1.-.27*u),tint,alpha,.84)
	if u<.94 and gauge>.052:
		v.glow(at,gauge*1.93,tint,.72*alpha*_fade(u/.94,.64),.89)

# 采样出发点和落脚处。斜落时按长轴抬高质心，第一次着地后转为
# 短跳和平滚，最后让长物平伏在落点，避免细长的断竹半截扎进泥里。
func _flung(v,key:String,root:Vector3,end:Vector3,rise:float,age:float,size:float,tint:Color,spin:float,opacity:=1.)->void:
	if age<.0 or age>=1. or opacity<.01:return
	var flat := end-root
	flat.y = .0
	if flat.length_squared()<.0001:return
	var axis := flat.normalized()
	var u := minf(1.,age/.76)
	var bounce := maxf(.0,(age-.76)/.24)
	var angle := .18*spin
	var flip := lerpf(angle,roundf(spin*1.18/PI)*PI,u*(1.26-.26*u))
	var bearing := axis.rotated(UP,.24*sin(spin)+bounce*.19)
	var rot := bearing*cos(flip)+UP*sin(flip)
	var lift := 4.*rise*(u*(1.-u)+.064*bounce*(1.-bounce))
	var center := root.lerp(end,u)+UP*lift
	center.y+=size*absf(rot.y)*.32*smoothstep(.42,.97,u)
	v.item(key,center,rot,size,tint,opacity*_fade(age,.78),flip*.73+.29*bounce)

# 借真实冲锋位移截断水迹，受阻时不给墙后留下冲线。
func _dash_length(e)->float:
	var delta:Vector3 = e.pos-e.origin
	return clampf(delta.dot(e.dir),0.,e.len)

# 阮氏好汉 · 刀锋、船首与水镜
func _wave_cut(v,e,u:float)->void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var p:Vector3 = e.pos
	var hand:Vector3 = e.hand
	var wait_s := float(e.fx.get("windup",.3))
	var cast:bool = e.phase=="cast"
	var t:float = .5*u if cast else .5+.5*clampf(e.age/maxf(.01,wait_s),0.,1.)
	if cast or (e.phase=="release" and e.age<wait_s):
		var aim := (s*(1.-.65*t)+d*t+UP*(.7-1.25*t)).normalized()
		v.ribbon(hand,hand+aim*1.1,.21,IRON,.31+.53*t,0,t)
		for i in 2:
			var span := s*_side(i)
			var tail := p+span*(1.57-.73*t)-d*1.19+UP*.19
			var tip := p+span*.22+d*(.3+.48*t)+UP*.18
			var curl := tail.lerp(tip,.51)+span*.21+UP*.23
			v.ribbon(tail,curl,.51+.38*t,JET,.43+.48*t,4,t)
			v.ribbon(curl,tip,.33+.42*t,CLEAR,.37+.51*t,2,t)
			_spray(v,curl,-d,.67,.31,t*.64,3)
			v.line(tail+UP*.12,tip,.046,FOAM,t,.76)
		return
	if e.phase!="release":return
	var run := _dash_length(e)
	var brake:float = wait_s+(e.len+e.lost_trail)*16./SagaUnit.CHARGE_SPEED
	var stop := clampf((e.age-brake)/(.18 if e.studio else maxf(.01,e.duration-brake)),.0,1.)
	var alpha := _fade(stop,.42)
	var aim := (d+s*.62+UP*(-.33+.42*stop)).normalized()
	v.ribbon(hand,hand+aim*1.23,.28,IRON,alpha*.81,0,u)
	var edge := hand+aim*1.16
	# 过坡时刀风的旧端随经过的坡面升降，不能贴着当前手高横穿斜坡。
	var trail := minf(run,3.9)*(1.-stop)
	var back_edge:Vector3 = v.ground(edge-d*trail,maxf(.18,edge.y-p.y)) if trail>.01 else edge
	v.ribbon(back_edge,edge,.28,FOAM,alpha,0,u)
	if run<.12:return
	# 白边沿实际冲程后掠。停步时先合尾部，两侧翅浪再倒回刀缝。
	var half:float = maxf(.48,e.width*.5)
	var flow := minf(run,10.84)*(1.-.43*stop)
	var power := smoothstep(.0,1.18,run)
	var steps := clampi(ceili(flow/2.59),2,4)
	var fall := smoothstep(.0,1.,stop)
	for i in 2:
		var wing := s*_side(i)
		var prev := p+UP*.116
		var old_lip := prev+UP*(.385*power*(1.-fall))
		for j in steps:
			var f := (j+1.)/steps
			var settle := smoothstep(.12-.11*f,1.-.43*f,stop)
			var flare := half*(.11+1.22*sqrt(f))*power*(1.-.87*settle)
			var at:Vector3 = v.ground(p-d*(flow*f)+wing*flare,.064)
			var lift := (.129+.86*(1.-f))*power*(1.-settle)
			var lip := at+UP*lift+wing*(lift*(.28+.18*f))
			var show := alpha*(1.-.58*f)
			v.ribbon(prev,at,.23+.85*lift,DEEP,.84*show,4,u)
			v.ribbon(prev.lerp(old_lip,.53),at.lerp(lip,.53),.17+.83*lift,JET,show,1,u)
			v.ribbon(old_lip,lip,.095+.34*lift,FOAM,show*(1.-settle),2,u)
			prev = at
			old_lip = lip
		# 刹停后才沿来路抛水。短程碰壁时，落点不越过实际冲程。
		var age := (stop-.073*i)*1.14
		if age<=.0 or age>=1.:continue
		var back := minf(run,.31+.17*i)
		var launch:Vector3 = v.ground(p-d*back+wing*.22*power,.19)
		var land:Vector3 = v.ground(p-d*minf(run,1.32)+wing*half*1.42*power,.063)
		_spindrift(v,launch,land,.63*power,age,.086,FOAM,power)
	var tail:Vector3 = v.ground(p-d*flow,.091)
	v.ribbon(tail,p+UP*.14,.28*(1.-stop),CLEAR,.49*alpha,2,u)

func _water_prow(v,e,u:float)->void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var p:Vector3 = e.target
	var r:float = e.r
	var scale_m := 1.
	if e.studio:
		d=STAGE_NEAR*.8-STAGE_RIGHT*.6
		s=-UP.cross(d)
		p=e.origin-STAGE_RIGHT*.98-STAGE_NEAR*.34
		r=.62
		scale_m=.47
	if e.phase=="cast":
		var tip:Vector3 = e.hand.lerp(p+UP*.67,u*u)+UP*(1.9*u*(1.-u)*scale_m)
		for i in 2:
			var palm:Vector3 = e.hand if i==0 else e.left
			var bow := tip+s*_side(i)*(.26+.44*u)*scale_m-d*.71*scale_m
			v.ribbon(palm,bow,.36*scale_m,CLEAR,.28+.52*u,2,u)
			_curl(v,bow,tip,d,.51*scale_m,u,.31+.66*u)
		return
	if e.phase!="release":return
	# 船首先压低，随后两条舷浪被迫分开，断苇顺着撞击方向飞出。
	var drive := _out(2.53*u)
	var push := smoothstep(.085,.52,u)
	var crash := smoothstep(.06,.31,u)
	var alpha := _fade(u,.49)
	var front:Vector3 = v.ground(p+d*lerpf(-.18*scale_m,.83*r,drive),.071)
	var stern:Vector3 = v.ground(p-d*r*(1.-.47*drive),.073)
	var prow := front+UP*((.84-.55*crash)*scale_m*(1.-.82*push))
	v.ribbon(stern,front,1.15*scale_m,DEEP,alpha*.77,1,u)
	v.ribbon(stern+UP*.09,prow,.38*scale_m,FOAM,.82*alpha,2,u)
	for i in 2:
		var wing := s*_side(i)
		var delayed := smoothstep(.028*i,.364+.089*i,u)
		var broad:Vector3 = v.ground(p+wing*r*(.28+.6*delayed)-d*.44*scale_m,.062)
		var height := (.69+.54*sin(PI*delayed)-.38*push)*scale_m*alpha
		var knuckle := broad.lerp(prow,.36)+UP*height+wing*(.17*scale_m*push)
		v.ribbon(broad,front,.74*scale_m,JET,.84*alpha,4,u)
		v.ribbon(stern,broad,.55*scale_m,DEEP,.76*alpha,4,u)
		v.ribbon(broad,knuckle,.21*scale_m+.51*height,CLEAR,.85*alpha,1,u)
		v.ribbon(knuckle,prow,.18*scale_m+.41*height,FOAM,.86*alpha,2,u)
		v.puff(broad+UP*height*.31,.94*scale_m,CLEAR,.81*alpha*crash,1,u)
		var root:Vector3 = v.ground(p+wing*.31*scale_m+d*.16*r,.115)
		for j in 4:
			var age := (u-.056-.027*j-.024*i)/(.59+.053*j)
			if age<=.0 or age>=1.:continue
			var end:Vector3 = v.ground(root+(wing*(.58+.104*j)+d*(.53-.31*j))*r,.053)
			_spindrift(v,root,end,(1.15-.21*j+.12*i)*scale_m,age,(.095-.013*j)*scale_m,FOAM)
		var foot:Vector3 = v.ground(root+wing*r*.73+d*r*(.39-.32*i),.077*scale_m)
		_flung(v,"reed",root,foot,.84*scale_m,(u-.041*i-.079)*1.14,.79*scale_m,STRAW,5.6*_side(i))

# 两道水流沿斜对角抽起。尾端离地后沿着同一条弯道追上手，红珠借回水送入胸前。
func _liquid_grip(v,e,u:float)->void:
	var casting:bool = e.phase=="cast"
	if not casting and e.phase!="release":return
	var p:Vector3 = e.pos
	var d:Vector3 = e.dir
	var t := .0 if casting else u
	var length_m := .79 if e.studio else 1.
	var segments := 4 if e.studio else 7
	for i in 2:
		var k := -_side(i)
		var side:Vector3 = e.side*k
		var wrist:Vector3 = e.hand if i==0 else e.left
		var chest := p+UP*1.24+side*.093+d*.19
		var heel:Vector3 = v.ground(p+(side*.54-d*k*.49)*length_m,.066)
		var pulse := t*7.8+i*.98
		var bow := (side*(.48+.16*cos(pulse))-d*k*(.42+.14*sin(pulse)))*length_m
		var rise := _out(.16+.84*u) if casting else 1.
		var drain := smoothstep(.18+.09*i,.73+.07*i,t)
		var alpha := .45+.55*u if casting else _fade(t,.79)
		var arrival := .53+.111*i
		var bead := smoothstep(.071*i,arrival,t)
		var last := heel
		var drop := wrist
		var tangent := UP
		for j in segments+1:
			var f := lerpf(drain,rise,float(j)/segments)
			var arch := sin(PI*f)
			var at := heel.lerp(wrist,f)+bow*arch+UP*(arch*(.26-.31*cos(f*PI)))
			at += d*(.16*sin(f*TAU-pulse)*arch)
			if j>0:
				var w := (.131+.23*arch)*(.46+.54*alpha)*length_m
				v.ribbon(last,at,w,JET.lerp(JADE,f),.93*alpha,2,t)
				if j%3==1:v.line(last,at,.043,FOAM,.59*alpha,.91)
				if not casting and j==1+floori(bead*segments):
					drop = last.lerp(at,bead*segments-j+1.)
					tangent = last.direction_to(at)
			last = at
		if casting:continue
		if bead>=1.:
			var q := smoothstep(arrival,.86+.08*i,t)
			var middle := wrist.lerp(chest,.5)+side*.12+UP*.14
			drop = wrist.lerp(middle,q).lerp(middle.lerp(chest,q),q)
			tangent = wrist.lerp(middle,q).direction_to(middle.lerp(chest,q))
			v.ribbon(wrist,drop,.179,JADE,.76*alpha,2,t)
		v.glow(drop,.218,ROSE,alpha,1.06)
		v.item("crystal",drop,tangent,.23*length_m,ROSE,alpha,4.1*t,.81)
		v.line(drop-tangent*.139,drop,.062,ROSE,alpha,.98)
		if drain<.72 and not e.studio:
			var tail:Vector3 = v.ground(heel+side*(.56-.49*drain)+d*k*.24,.061)
			v.ribbon(tail,heel,.24,CLEAR,.68*_fade(drain/.72),2,t)

func _single_image(v,e,u:float)->void:
	# 起手顺着召唤的第一候选方向剖水，落地后只认已显形的那一人。
	var d:Vector3 = v.axis(.6)
	var s := d.cross(UP)
	var origin:Vector3 = v.ground(e.origin,.085)
	if e.phase=="cast":
		var edge:Vector3 = v.ground(origin+d*(1.5*_out(u)),.085)
		v.ribbon(origin,edge,.61,DEEP,.91,2,u)
		v.line(origin+UP*.036,edge+UP*.04,.064,BRASS,.86)
		for i in 2:
			var cut:Vector3 = v.ground(edge+s*_side(i)*u-d*.29,.063)
			v.ribbon(edge,cut,.32,FOAM,.7*u,2,u)
		return
	if e.phase!="release" or e.points.is_empty():return
	var p:Vector3 = v.ground(e.points[0],.077)
	var gap := p-origin
	gap.y=.0
	if gap.length_squared()>.05:
		d = gap.normalized()
		s = d.cross(UP)
	var t := smoothstep(.0,.52,u)
	var alpha := _fade(u,.63)
	var scale_m := .77 if e.studio else clampf(Impact.height(e,0)/1.12,.83,1.18)
	# 刃背绕固定横轴翻出，越过竖直方向时金边不会突然换面。
	var pitch := .09+1.93*t-.13*smoothstep(.56,.78,u)
	var blade := d*cos(pitch)+UP*sin(pitch)
	var hilt := p+(-d*.39+UP*(.07+.62*t))*scale_m
	var broad := -s.rotated(blade,.76*t)
	var frame := Basis(broad,blade.cross(broad),blade)
	v.prop("dao",hilt+blade*(.54*scale_m),frame.scaled(Vector3.ONE*(1.67*scale_m)),BRASS,alpha*.83)
	v.line(hilt,hilt+blade*(1.33*scale_m),.054,MILK,alpha,.91)
	if u<.32:
		var seam:Vector3 = v.ground(origin.lerp(p,.56),.079)
		var gleam := .77*_fade(u/.32,.29)
		v.ribbon(origin,seam,.24,BRASS,gleam,0,u)
		v.ribbon(seam,p,.27,BRASS,gleam,0,u)
	for i in 2:
		var flank := s*_side(i)
		var q := clampf((u-.057*i)*1.09,.0,1.)
		var sweep := smoothstep(.02,.42,q)
		var fall := smoothstep(.41,.89,q)
		var foot:Vector3 = v.ground(p+flank*(.42*scale_m),.061)
		var landing:Vector3 = v.ground(p+(flank*1.3-d*.21)*scale_m,.063)
		var prev := foot
		for j in 5:
			var f := (j+1.)*.2
			var curl := .39*sin(f*PI)-.27*f*f
			var at := foot.lerp(landing,fall*f)
			at += (flank*curl+d*(.29*f-.16*sin(PI*f))+UP*(2.16*f))*scale_m*sweep*(1.-fall)
			var flow := alpha*(.92-.24*f)*_fade(fall,.49)
			v.ribbon(prev,at,(.72-.39*f)*scale_m,JET,flow,4,u)
			v.ribbon(prev+UP*.032,at+UP*.032,(.19-.074*f)*scale_m,JADE,.72*flow,2,u)
			prev = at
		# 水帘最高点分离的三滴按不同射程落回地面，保持与刀锋错拍。
		for j in 3:
			var age := (q-.39-.031*j)/(.53+.037*j)
			if age<=.0 or age>=1.:continue
			var cap := foot+(flank*(.12-.096*j)+d*.21+UP*(1.87+.13*j))*scale_m
			var end:Vector3 = v.ground(landing+(flank*(.19*j)+d*(.49-.56*j))*scale_m,.051)
			_spindrift(v,cap,end,(.32+.068*j)*scale_m,age,.068-.013*j,FOAM,.91)

# 张顺 · 墨鞭在空中断开，白条以尾叉摆动推进。
func _ink_whip(v,e,u:float)->void:
	var p:Vector3 = e.origin
	var seed:float = e.seed*TAU
	if e.phase=="cast":
		for i in 2:
			var prev:Vector3 = e.pos+v.axis(seed+i*PI)*.62+UP*.14
			for j in 5:
				var f := (j+1.)/5.
				var a := seed+i*PI+f*(1.+4.6*u)
				var at:Vector3 = e.pos+v.axis(a)*(.68-.27*u)+UP*(.12+1.52*f)
				v.ribbon(prev,at,.27,SHADE,.49+.43*u,4,u)
				if j>2:v.line(prev,at,.041,LILAC,u,.89)
				prev = at
		return
	if e.phase!="release":return
	var r:float = e.r
	# 五股墨流从左右肩相继抽出。外梢稍迟甩到最大半径，水痕留在
	# 触地点，鞭腹先耗尽张力，避免整朵墨花一起匀速旋转。
	var scale_m := .62 if e.studio else 1.
	for i in 5:
		var order := float((i*3)%5)
		var age := (u-.033*order)/(1.-.033*order)
		if age<.0:continue
		var swing := _out(2.27*age)
		var snap := smoothstep(.07,.45,age)
		var open := smoothstep(.0,.26,age)
		var drain := smoothstep(.43,.91,age)
		var alpha := _fade(age,.62)
		var a := seed+TAU*i/5.+1.69
		var arm:Vector3 = v.axis(a)
		var impact:Vector3 = v.ground(p+arm*(r*(.947+.028*sin(2.51*i))),.065)
		var root := p+(arm*.22-arm.cross(UP)*.49)*scale_m+UP*(1.46*scale_m)
		var tail := root.lerp(impact,.71*drain)
		var tangent := arm.cross(UP)
		for j in 5:
			var f := (j+1.)*.2
			var radial := lerpf(.41*scale_m,r*(.22+.74*open),f)
			var lead := 1.69*(1.-lerpf(swing,snap,f))
			var bend := a-lead-1.41*(1.-f*f)
			var lift := ((1.-f)*1.34+sin(PI*f)*(.57+.31*swing)+.09)*scale_m
			var tip:Vector3 = p+v.axis(bend)*radial
			tip.y=lerpf(p.y,impact.y,f)+lift
			tip=tip.lerp(impact,drain*(.74-.41*f)+snap*f*f*f*.72)
			if j==4:tip=tip.lerp(impact,snap)
			var width := (.31+.71*sin(PI*f))*scale_m*(1.-.59*drain)
			v.ribbon(tail,tip,width,SHADE if j<4 else LILAC,.94*alpha,4,age)
			if j==3:v.ribbon(tail,tip,.092*scale_m,LILAC,.64*alpha,0,age)
			tail = tip
		if age<.37:continue
		var splash := (age-.37)/.63
		var drag := impact-tangent*(.31*scale_m)
		v.ribbon(drag,impact+tangent*(scale_m*(.27+1.23*_out(splash))),.74*scale_m,SHADE,.88*alpha,1,splash)
		var end:Vector3 = v.ground(impact+(tangent*1.13-arm*.42)*scale_m,.049)
		_spindrift(v,impact,end,(.54+.09*order)*scale_m,splash,.083*scale_m,LILAC,alpha)

func _fish_leap(v,e,u:float)->void:
	var p:Vector3 = e.pos
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var wait_s := float(e.fx.get("windup",.2))
	var cast:bool = e.phase=="cast"
	var scale_m := .64 if e.studio else 1.
	if cast or (e.phase=="release" and e.age<wait_s):
		var t:float = .43*u if cast else .43+.57*clampf(e.age/maxf(wait_s,.01),0.,1.)
		var tuck := smoothstep(.76,1.,t)
		var toe := p+UP*(.14+.31*(1.-t))*scale_m
		var spine := toe.lerp(p+(-d*.54+s*(.39-.31*t)+UP*(.21+.33*t))*scale_m,1.-tuck)
		var flick := spine+(-d*.52-s*(.13+.44*t)-UP*.13)*scale_m*(1.-tuck)
		v.ribbon(toe,spine,.45*scale_m,JET,(.4+.37*t)*(1.-tuck),4,t)
		v.ribbon(spine,flick,.28*scale_m,CLEAR,.62*t*(1.-tuck),2,t)
		v.item("scale",spine,(-d+UP*(.42+t)+s*.22).normalized(),(.28+.27*t)*scale_m,FLASH,.78*t*(1.-tuck),PI*.5)
		v.puff(toe,(.37+t*.55)*scale_m,CLEAR,.74*t,2,t)
		return
	if e.phase!="release":return
	var run := _dash_length(e)
	# 墙边的 e.len 已裁到可达路程。演武台沿用同一段刹停时钟，只压缩收尾时间。
	var brake:float = wait_s+(e.len+e.lost_trail)*16./SagaUnit.CHARGE_SPEED
	var rest := maxf(.0,float(e.age)-brake)
	var stop := clampf(rest/(.18 if e.studio else maxf(.01,e.duration-brake)),.0,1.)
	var alpha := _fade(stop,.35)
	var fold := smoothstep(.0,.61,stop)
	var kick := smoothstep(.0,.91*scale_m,run)
	var toe := p+UP*(.14*scale_m)
	if e.studio:
		v.puff(toe,(.92+.34*fold)*scale_m,CLEAR,.74*alpha,2,u)
	else:
		var pad := minf(run*.39,.47)
		v.puff(toe-d*pad,maxf(.19,1.92*pad),CLEAR,.74*alpha,2,u)
	if stop>.0:
		# 刹停时只沿原路向后溅。紧贴墙面起步则没有纵向射程，几滴水直接回落。
		for j in 4:
			var f := clampf((stop-j*.05)/(.59+.053*j),.0,1.)
			if f<=.0 or f>=1.:continue
			# 沫尾在落点后再铺开 19%，留足这段距离，前后都不越过可见冲程。
			var drift := s*_side(j)*(.16+.12*j)*scale_m-d*minf(run*.83,(.36+.18*j)*scale_m)
			var top := (.24+.39*kick)*(.98-.11*j)*scale_m
			var end:Vector3 = v.ground(toe+drift,.045)
			_spindrift(v,toe,end,top,f,.085*scale_m,FOAM,alpha)
	# 鳍尖从后跟挑起，浪头一直贴在脚边。原地受阻时只留下回沉的水沫。
	if run<.025:return
	if not e.studio:
		# 从当前可见冲程取样。背鳍向脚后昂起，迎水边压出白线，鳍尾没进水脊。
		var wing := -s
		var sea := Color("116679")
		var surge := Color("219ba1")
		var froth := Color("cff6eb")
		var surge_weight := kick*alpha
		var lift := 1.-fold
		var sway := sin(run*.81)
		var size := minf(run*.36,1.22)*lift
		var back := minf(.45*run,1.23)
		var heel:Vector3 = v.ground(p-d*back+wing*(.14+.081*sway),.092)
		var peak := heel+(UP*(.92+.11*sway)-d*.45+wing*.14)*size
		var prow := heel+d*(.35*size)
		var rear := heel-d*(.72*size)
		if size>.015:
			var axis := heel.direction_to(peak)
			var rib := wing.cross(axis).normalized()
			v.prop("scale",heel.lerp(peak,.45),Basis(rib*size*1.24,axis.cross(rib)*size*.67,peak-heel),DEEP,.91*surge_weight)
			# 鳍尖急刹后仍有惯性，沿已走过的短水道回弹。
			if rest > .0:
				var bend := sin(29. * rest) * exp(-7.4 * rest)
				var spur := peak + wing * (.27 * bend) - d * (.21 * size)
				v.ribbon(heel, spur, .13 * size, surge, surge_weight, 2, u)
				v.line(spur, rear, .041 * size, froth, surge_weight)
			v.ribbon(prow,peak,.23*size,surge,.94*surge_weight,4,u)
			v.ribbon(peak,rear,.38*size,sea,.89*surge_weight,2,u)
			v.line(prow,prow.lerp(peak,.77),.035*size,froth,.84*surge_weight,.73)
		# 横向卷起的浪面长轴平行冲锋线。前后均留出飞沫余量，雾中截断后从短浪重新起卷。
		var crest := smoothstep(3.72,5.78,run)
		if crest>.001:
			var width := minf(1.82,(run-2.48)*.5)
			var reach := 1.24+width
			var hub:Vector3 = v.ground(p-d*reach+wing*(.57+.21*fold),.08)
			var high := (.29+(1.22+.12*sway)*lift)*crest
			var show := surge_weight*crest*(1.-.46*fold)
			v.tides.breaker(hub,wing,width,.79,high,.094*width,e.age,e.seed*TAU,Color("147e8d"),show)
			v.used += 1
			# 仅在卷浪唇边拉断沫线，飞滴和海青色浪腹朝同一侧翻落。
			var last := hub+d*width*.76+UP*high*.37
			for j in 6:
				var x := (j+1.)/6.
				var q := .76-1.52*x
				var lobe := .82+.12*sin(3.1*j+run*.39)
				var lip := hub+d*(width*q)+wing*(.17-.094*width*q*q)+UP*(high*lobe*(1.-.71*q*q))
				if j!=3:v.ribbon(last,lip,.29-.074*q,froth,show*.86,2,u)
				last = lip
				var age := fposmod(float(e.age)*3.87+.32*j,1.)
				var arc := 4.*age*(1.-age)
				var end:Vector3 = v.ground(lip+wing*.81,.053)
				var bead := lip.lerp(end,age*age)+wing*(.81*age*(1.-age))+UP*(.47*arc*lift)
				var drift := wing*.81+UP*(1.88*(1.-2.*age)*lift+2.*age*(end.y-lip.y))
				v.line(bead-drift*minf(.083,age),bead,.051,froth,sin(PI*age)*show,.86)
		# 同一条回弯的水脊分成深色水腹和向外散开的半透明薄层，停步后只横向摊开。
		var wake := minf(run,9.83)
		var start := minf(wake*.29,.67)
		var lower:Vector3 = v.ground(p-d*start,.07)
		var upper := lower+UP*.12
		for j in range(1,11):
			var k := j*.1
			var dist := lerpf(start,wake,k)
			var bend := sin(k*TAU*1.29-.41+.23*sway)
			var spread := (.23+.74*smoothstep(.09,.63,k))*bend*kick
			var flat:Vector3 = v.ground(p-d*dist+wing*(spread+.14*fold),.078)
			var rise := (.14+.48*sin(PI*k)*(.72+.28*cos(k*13.+run*.19)))*lift
			var ridge := flat+wing*(.11+.27*k+.26*fold)+UP*rise
			var weight := surge_weight*_fade(k,.61)*(1.-.34*fold)
			var thick := minf(.49*run,1.18+.36*k+.37*fold)
			v.ribbon(lower,flat,thick,sea,.87*weight,4,u)
			v.ribbon(upper,ridge,thick*.71,surge.lerp(CLEAR,k*.67),.91*weight,2,u)
			if j%3!=1:v.ribbon(upper,ridge,.247,froth,.64*weight,2,u)
			lower = flat
			upper = ridge
		return
	# 演武台沿用近景的短浪与小鳍，给手臂和脸部留出空隙。
	var sway := sin(run*2.14)
	var lift := (.54+kick*(.24+.14*sway))*(1.-fold)
	var back := minf(run*.62,1.12*scale_m)
	var keel:Vector3 = v.ground(p-d*back+s*(.19*sway*scale_m),.07)
	var nape := keel+UP*(lift*scale_m)
	var chin := toe.lerp(nape,.48)+UP*(.11*kick*scale_m)
	v.ribbon(nape,chin,.63*scale_m,JET,.72*alpha*kick,4,u)
	v.ribbon(chin,toe,.45*scale_m,CLEAR,.74*alpha*kick,2,u)
	v.line(chin,chin.lerp(toe,.43),.049*scale_m,FOAM,alpha*kick,.91)
	var fin := (-d+UP*(.91+.37*kick-.84*fold)+s*(.21*sway)).normalized()
	v.item("scale",nape,fin,(.54+.22*kick)*scale_m,FLASH,.82*alpha*kick*(1.-fold),PI*.5+.32*sway)
	# 一道窄浪沿背鳍向侧面翻折。等脚后留出一段已过的路程，才展开浪腹。
	var crest := smoothstep(1.47,2.08,run/scale_m)
	if crest>.01:
		var flow := (s-d*.32).normalized()
		v.tides.breaker(keel,flow,.82*scale_m,.47*scale_m,(.14+.84*lift)*scale_m,
			(.18+.1*sway)*scale_m,e.age,e.seed*TAU,JET,alpha*crest*(.87-.46*fold))
	# 按经过的足迹交错留下碎浪。各段有自己的起跳与落水时刻，停步后不会整条平移。
	var stride := .59
	var index := floori(run/stride)
	for j in range(maxi(0,index-4),index+1):
		var w := sin(j*2.37+.83)
		var start := stride*(j+.065+.049*w)
		if start>=run:continue
		var span := stride*(.62+.087*w)
		var age := (run-start)/(stride*4.73)+stop*1.31
		if age>=1.:continue
		var fill := minf(1.,(run-start)/span)
		var wing := s*_side(j)
		var wet := alpha*smoothstep(.0,.48,fill)*_fade(age,.37)
		var drift := (.12+.43*age)*scale_m
		var base:Vector3 = v.ground(e.origin+d*start+wing*drift,.083)
		var lip:Vector3 = v.ground(e.origin+d*(start+span*fill)-wing*(.11*scale_m),.09)
		var peak := 4.*age*(1.-age)
		var shoulder := base.lerp(lip,.56)+(wing*.19+UP*(.14+.38*peak))*scale_m
		v.ribbon(base,shoulder,.68*scale_m,JET,.68*wet,1,age)
		v.ribbon(shoulder,lip,.43*scale_m,CLEAR,.74*wet,2,age)
		v.ribbon(shoulder,shoulder.lerp(lip,.52),.158*scale_m,FOAM,.65*wet,2,age)
		v.puff(base+UP*.09,(.44+.37*age)*scale_m,CLEAR,.61*wet,2,age)
		var drop := base+(wing*.47*age+UP*(.78+.26*w)*peak)*scale_m
		v.line(drop,drop-(wing*.065+UP*.21*(1.-2.*age))*scale_m,.078*scale_m,FOAM,.93*wet,1.08)
		v.glow(drop,.128*scale_m,FOAM,.68*wet,.95)

func _return_soul(v,e,u:float)->void:
	if e.phase!="passive":return
	var chest:Vector3 = e.pos+UP*1.24+e.dir*.19
	var source:Vector3 = e.target+UP*e.aim_height
	if e.trigger!="lifesteal" or source.distance_squared_to(chest)<.24:
		source = e.hand+e.side*.33+UP*.12
	var reach := clampf(chest.distance_to(source)*.28,.19,.63)
	for i in 2:
		var age := (u-.124*i)/.805
		if age<=.0 or age>=1.:continue
		var q := age*(.54+.46*age)
		var bend:Vector3 = (e.side*_side(i)*.86+UP*(.95-.91*i))*reach
		var tail := maxf(0.,q-.36)
		var a := source.lerp(chest,tail)+bend*sin(tail*PI)
		var b := source.lerp(chest,q)+bend*sin(q*PI)
		var mid := (tail+q)*.5
		var joint := source.lerp(chest,mid)+bend*sin(mid*PI)
		var c := JADE if i==0 else LILAC
		var alpha := smoothstep(.0,.08,age)*_fade(age,.86)
		v.ribbon(a,joint,.129,c,.57*alpha,4,q)
		v.ribbon(joint,b,.086,c,.91*alpha,2,q)
		v.glow(b,.184,c,.91*alpha,.89)
		if e.trigger=="lifesteal":
			var drop := b - joint
			v.item("crystal", b, drop, .21 * sin(PI * age), c, alpha, age * 3.4, .72)
	var absorb := smoothstep(.64,.82,u)*_fade(u,.89)
	v.glow(chest,.31,JADE,absorb*.77,.91)

# 鳃、背、尾柄依次滞后。用鱼背的局部上下方向做转体，鱼头扎水时尾鳍仍举在水上。
func _minnow(v,head:Vector3,aim:Vector3,t:float,phase:float,alpha:float,k:float,studio:bool)->void:
	if alpha<.006:return
	var side := aim.cross(UP).normalized()
	var dorsal := side.cross(aim)
	var roll := .37*sin(phase-.86)
	side=side.rotated(aim,roll)
	dorsal=side.cross(aim)
	var gill := head-aim*.421*k
	var belly := head+(-aim*.847+side*(.123*sin(phase-.54)))*k
	var root := head+(-aim*1.384+side*(.249*sin(phase-1.31)))*k
	var fork := root+(-aim*.49+side*(.267*sin(phase-2.46)))*k
	v.ribbon(root,belly,.41*k,JET,.99*alpha,4,t)
	v.ribbon(belly,gill,.64*k,CLEAR,alpha,1,t)
	v.ribbon(gill,head,.43*k,FOAM,.89*alpha,2,t)
	v.line(root,gill+dorsal*.092*k,.072*k,FOAM,.77*alpha,.76)
	v.ribbon(belly,belly+(-aim*.237+dorsal*.339)*k,.218*k,CLEAR,.8*alpha,2,t)
	if studio:
		for j in 3:
			var at := gill.lerp(belly,.5*j)+dorsal*.091*k
			v.item("scale",at,aim,(.49-.058*j)*k,IRON,.92*alpha,roll+.09*j)
	else:
		v.item("scale",gill.lerp(belly,.57)+dorsal*.074*k,aim,.92*k,IRON,.96*alpha,roll)
	for j in 2:
		var sign_f := _side(j)
		var fin := fork+(side*.198+dorsal*.307)*sign_f*k
		v.ribbon(root,fin,.314*k,FOAM,alpha,0,t)
		v.glow(head+(-aim*.149+side*(.138*sign_f))*k,.136*k,MILK,.86*alpha,.81)
		var paddle := side*sign_f*(.47-.09*cos(phase))-.34*aim
		v.ribbon(gill,gill+paddle*k,.207*k,CLEAR,.94*alpha,2,t)

# 破水与入水各画一次，空中的鱼不会在正下方拖一团跟随移动的水花。
func _shoal_splash(v,at:Vector3,flow:Vector3,age:float,k:float,dive:bool)->void:
	if age<.0 or age>=1.:return
	var advance := _out(age*1.44)
	var show := _fade(age,.43)
	var wing := flow.cross(UP)
	var mouth:Vector3 = v.ground(at+flow*(k*.527*advance),.062)
	for j in 2:
		var side := wing*_side(j)
		var trail:Vector3 = v.ground(at+(side*(.123+.48*advance)-flow*(.32+.81*advance))*k,.053)
		v.ribbon(trail,mouth,k*(.46-.14*advance),JET,.93*show,4,age)
		v.ribbon(trail+UP*(k*.23*(1.-advance)),mouth,k*.169,FOAM,.79*show,2,age)
		var end:Vector3 = v.ground(at+(side*(.41+.21*j)+flow*(.62-.346*j))*k,.047)
		_spindrift(v,at,end,k*(.57-.14*j),age*(1.+.13*j),.074*k,CLEAR)
	v.puff(mouth,k*(.43+advance*.48),CLEAR,.65*show,2,age)
	if dive:
		for j in 2:
			var t := (age-.094*j)*1.42
			if t<=.0 or t>=1.:continue
			var bubble := at+flow*(.31+.17*j)*k+wing*(.13*sin(3.7*j))*k+UP*(.05+.26*t*t)*k
			v.glow(bubble,(.149-.037*j)*k,FOAM,.73*sin(PI*t),.77)

func _silver_shoal(v,e,u:float)->void:
	var p:Vector3 = e.pos
	var d:Vector3 = STAGE_NEAR if e.studio else e.dir
	var s:Vector3 = STAGE_RIGHT if e.studio else e.side
	for i in 2:
		var wing := s*_side(i)
		var k := (.322 if e.studio else 1.39)*(1.-.138*i)
		var takeoff:Vector3 = v.ground(p+wing*(1.18 if e.studio else 1.72)-d*(.52 if e.studio else .92),.079)
		if e.phase=="cast":
			var tip := takeoff-d*(.46*k*(1.-u))
			v.ribbon(tip-d*1.25*k,tip,.41*k,JET,.44+.52*u,2,u)
			for j in 2:v.line(tip+wing*.213*k*_side(j)-d*.53*k,tip,.069*k,FOAM,u)
			v.puff(tip,.56*k,CLEAR,.66*u,2,u)
			continue
		if e.phase!="release":continue
		# 前后两次鱼跃的高度、入水时刻均不同。水面落点独立采样，
		# 朝向取抛物线切线；越顶后侧收愈快，入水时先没头，再没尾。
		var launch := .117*i
		var flight := .664-.042*i
		var t := (u-launch)/flight
		if t<.0:
			v.puff(takeoff,.56*k,CLEAR,.66,2,u)
			continue
		var end:Vector3 = v.ground(p+d*(.45 if e.studio else 3.67)-wing*(.28 if e.studio else 1.47),.078)
		var inward := 1.46 if e.studio else 3.19
		var lift := (.917-.172*i) if e.studio else (2.38-.719*i)
		var travel := end-takeoff
		var curve := wing*inward*(1. if e.studio else .384)
		var arc := curve+UP*(4.*lift)
		var aim := travel+arc*(1.-2.*t)
		if t<1.19:
			var at := takeoff+travel*t+arc*t*(1.-t)
			var size := k*(.64+.36*smoothstep(.0,.26,t))
			var show := 1.-smoothstep(.97,1.19,t)
			_minnow(v,at,aim.normalized(),t,t*16.83+i,show,size,e.studio)
		if t<.49:
			_shoal_splash(v,takeoff,-d,t/.49,k,false)
		if t>.965:
			var run := travel-curve
			run.y=.0
			var splash := (u-launch-flight*.965)/(1.-launch-flight*.965)
			_shoal_splash(v,end,run.normalized(),splash,k,true)

# 小漩涡沉入脚下水眼。

func _drag(v,e,u:float)->void:
	var p:Vector3 = e.target
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	if e.phase=="cast":
		var knuckles:Vector3 = e.hand.lerp(e.left,u)
		for i in 3:
			var reach := knuckles+d*(.31+u*.47)+s*(i-1.)*.21
			v.line(knuckles,reach,.044,CLEAR,.78,.85)
			v.ribbon(reach,reach-UP*(.3+.62*u),.15,JET,.39+u*.59,2,u)
		return
	if e.phase!="release":return
	var r:float = e.r
	var t := _out(u*1.16)
	var alpha := _fade(u,.49)
	# 小涡的水眼直接下陷，三股细流拖着断苇顺漏斗壁下沉。
	var reach := r*(1.-.41*t)
	var height := .43+.97*(1.-t)
	v.tides.eddy(p,v.axis(3.1*t),reach,height,true,e.age,e.seed*TAU,Color("24738a"),alpha)
	v.used += 1
	for i in 3:
		var a := i*TAU/3.+3.1*t
		var lip:Vector3 = v.ground(p+v.axis(a)*reach*.93,.17)
		for j in 7:
			var f := (j+1.)/7.
			var angle := a+2.98*f
			var radius := .93-.84*f
			var h := height*.88*smoothstep(.055,.59,radius)*(1.-smoothstep(.64,1.,radius))
			var next:Vector3 = p+v.axis(angle)*reach*radius+UP*(.12+h)
			v.ribbon(lip,next,.43-.26*f,CLEAR if j<4 else JET,.73*alpha,2,u)
			if j==3:
				var lean:Vector3 = (v.axis(angle+1.2)*(1.-t)-UP*t).normalized()
				v.item("reed",next,lean,1.34,STRAW,_fade(u,.57),a)
			lip = next
	v.puff(p+UP*.12,1.24,DEEP,.91*alpha,1,u)
	_spray(v,p,s,.84,.87,u,5)
	# 近水且路径畅通才有拖向岸边的白浪。没有发生位移时，水花只在脚下翻开。
	for i in mini(4,e.origins.size()):
		var start:Vector3=e.origins[i]
		var stop:Vector3=e.points[i]
		var age:=clampf(e.age/.39,.0,1.)
		if age>=1.:break
		var crest:=1.-smoothstep(.32,1.,age)
		var drift:Vector3=(stop-start).slide(UP)
		if drift.length_squared()>.04:
			var outward:=drift.normalized().cross(UP)
			for k:float in [-1.,1.]:
				var stem:Vector3=v.ground(start.lerp(stop,age),.12)
				var froth:Vector3=v.ground(stop+outward*(k*.26),.16)
				var curl:Vector3=v.ground(stem.lerp(froth,.5)+outward*(k*(.47-.26*age)),.29)
				v.ribbon(stem,curl,.32,JET,.82*crest,2,age)
				v.ribbon(curl,froth,.26,FOAM,.88*crest,2,age)
			_spray(v,stop,drift.normalized(),.77,.69,age,3)
		else:
			_spray(v,stop,s,.53,.51,age,2)

# 单廷珪 · 雷沿着有阻力的水脊分叉，每次放电都有承接点。
func _forked(v, a:Vector3, b:Vector3, s:Vector3, width:float, strength:float, t:float, seed:float)->void:
	if strength<.01:return
	var delta := b-a
	var bend := clampf(delta.length()*.083,.08,.86)
	var jitter := s*bend*(.73+.19*cos(t*21.+seed))
	var tip := a.lerp(b,.42)+jitter
	var notch := a.lerp(b,.72)-jitter*.61
	v.ribbon(a,b,width*4.,FLASH,strength*.53,5,t)
	v.line(a,tip,width,FOAM,strength,1.37)
	v.line(tip,notch,width*.9,FLASH,strength,1.28)
	v.line(notch,b,width*.75,FOAM,strength,1.22)
	v.line(tip,tip+delta*.21+jitter*.86,width*.51,FLASH,strength*.68,1.09)

func _thunder_tide(v,e,u:float)->void:
	if e.studio:
		_stage_thunder(v,e,u)
		return
	var p:Vector3 = e.target
	var s:Vector3 = e.side
	var seed:float = e.seed*TAU
	if e.phase=="cast":
		var focus := p+UP*(4.42-2.77*u)
		v.puff(focus,.9+u*.91,STORM,.32+.39*u,4,u)
		for i in 3:
			var at:Vector3 = focus+v.axis(seed+i*2.09)*(1.51-.74*u)+UP*.43
			v.ribbon(at,focus,.23,FLASH,.78*u,5,u)
		v.line(focus,focus-UP*(.9*u),.055,FOAM,u)
		return
	if e.phase!="release":return
	var r:float = e.r
	var t := _out(u*1.82)
	var alpha := _fade(u,.46)
	_forked(v,p+UP*4.86,p+UP*.12,s,.137,_fade(u*2.6,.13),u,seed)
	v.puff(p+UP*.36,2.39,CLEAR,.68*_fade(u*2.,.2),1,u)
	for j in 3:
		var split:Vector3 = v.axis(seed+j*2.09)*(.47+1.86*t)
		var spark := p+split+UP*.09
		v.ribbon(p+UP*(2.71+.24*j),spark,.56,FLASH,alpha*.79,5,u)
		v.puff(spark,.87,FLASH,alpha*.68,5,u)
	var radius := r*(.21+t*.747)
	v.tides.surge(p,radius,1.47-.41*u,.21+.83*alpha,e.age,seed,Color("357da3"),alpha)
	v.used += 1
	var prev:Vector3
	for i in 13:
		var a := seed+i*TAU/12.+u*.62
		var crest := .5+.5*sin(a*5.+t*3.1)
		var tip:Vector3 = v.ground(p+v.axis(a)*(radius+.13),.18+(.21+.46*crest)*alpha)
		if i>0:
			v.ribbon(prev+UP*.18,tip+UP*.18,.49+.28*crest,FLASH,.91*alpha,5,u)
			if i%3==0:
				var inward:Vector3 = -v.axis(a)
				var twitch := sin(i*2.83+u*18.)
				var fork := UP.cross(inward)*(.56+.23*twitch)*_side(i)
				var strike := tip+inward*(.98+.055*r+.44*twitch)+fork*.72-UP*(.26*alpha)
				var joint := tip.lerp(strike,.46)+UP*alpha*(.55+.27*twitch)-fork*.49
				var thorn := joint+fork*.68+inward*.32
				v.ribbon(tip,joint,.29,FLASH,.9*alpha,5,u)
				v.ribbon(joint,thorn,.21,FOAM,.89*alpha,5,u)
				v.ribbon(thorn,strike,.24,FLASH,.84*alpha,5,u)
				v.line(joint,joint+inward*.63-fork*.48,.036,FLASH,.84*alpha,.97)
				v.puff(tip,.83,FOAM,.57*alpha,2,u)
		prev = tip

# 雷环落在枪尾下方一侧，从雷心分流，末端沿同一条涌浪逐段跳火。
func _stage_thunder(v,e,u:float)->void:
	var p:Vector3 = e.origin-STAGE_RIGHT*1.07-STAGE_NEAR*.23
	var seed:float = e.seed*TAU
	var crown := p-STAGE_RIGHT*.14-STAGE_NEAR*.12+UP*2.34
	if e.phase=="cast":
		var focus := crown-UP*.27*(1.-u)
		v.puff(focus,.61+.22*u,STORM,.32+.43*u,4,u)
		for i in 3:
			var at:Vector3 = focus+v.axis(seed+i*2.09)*(.54-.23*u)+UP*.12
			v.ribbon(at,focus,.11,FLASH,.78*u,5,u)
		_forked(v,focus,focus-UP*(.13+.86*u),STAGE_RIGHT,.047,u,u,seed)
		return
	if e.phase!="release":return
	var t := _out(u*1.82)
	var alpha := _fade(u,.46)
	var radius := .19+.48*t
	var height := .12+.34*alpha
	_forked(v,crown,p+UP*.13,STAGE_RIGHT,.071,_fade(u*2.6,.13),u,seed)
	v.puff(crown,.83,STORM,.67*_fade(u,.31),4,u)
	v.puff(p+UP*.25,.87,CLEAR,.74*_fade(2.*u,.2),1,u)
	v.tides.surge(p,radius,.26,height,e.age,seed,Color("357da3"),alpha)
	v.used += 1
	var prev:Vector3
	for i in 13:
		var a := seed+i*TAU/12.+u*.62
		var crest := .5+.5*sin(a*5.+t*3.1)
		var radial:Vector3 = v.axis(a)
		var tip := p+radial*radius+UP*(.08+height*(.57+.45*crest))
		if i>0:
			v.ribbon(prev,tip,.11+.034*crest,FLASH,.83*alpha,5,u)
			if i%4==0:
				var split := crown.lerp(p,.23+.015*i)+radial*.14
				v.ribbon(crown,split,.11,FLASH,alpha*.54,5,u)
				_forked(v,split,tip,radial.cross(UP),.038,alpha*.88,u,seed+i)
				v.puff(tip,.29,FLASH,.63*alpha,5,u)
			if i%3==0:
				var spark := tip-radial*radius*.62+UP*(.12*alpha)
				_forked(v,tip,spark,UP,.034,alpha,u,a)
				v.puff(tip,.31,FOAM,.58*alpha,2,u)
		prev=tip

func _conductor(v,e,u:float)->void:
	if e.studio:
		_stage_chain(v,e,u)
		return
	var s:Vector3 = e.side
	var d:Vector3 = e.dir
	if e.phase=="cast":
		var contact:Vector3 = e.hand+d*(.37+.43*u)+UP*.21
		_forked(v,e.left,contact,s,.058,.55+.44*u,u,.6)
		v.ribbon(e.hand,contact,.25,CLEAR,.66,2,u)
		v.glow(contact,.21+.33*u,FLASH,.38+.53*u,1.2)
		return
	if e.phase!="release":return
	var alpha := _fade(u,.33)
	v.glow(e.hand,.62,FLASH,alpha,1.05)
	v.puff(e.hand,.79,FLASH,.73*alpha,5,u)
	if e.points.is_empty():return
	var prev:Vector3 = e.hand
	var falloff := clampf(float(e.fx.get("falloff", .85)), .0, 1.)
	for i:int in e.points.size():
		var point:Vector3 = e.points[i]
		var at := point+UP*Impact.height(e,i)
		var power := pow(falloff,i)*alpha
		var bend := (at-prev).cross(UP).normalized()
		if bend.length_squared()<.1:bend = s
		# 结算时所有落点已有折雷，沿导电路径逐跳擦亮一小段，末端不再重复击中。
		if i>0 or prev.distance_squared_to(at)<900.:
			_forked(v,prev,at,bend*_side(i),maxf(.04,.112-.011*i),power,u,i*1.72)
			v.ribbon(prev-UP*.21,at-UP*.24,maxf(.16,.56-.05*i),JET,.75*power,4,u)
			var travel := u * 5.1 - .53 * i
			if travel > .0 and travel < 1.:
				var tip := prev.lerp(at,travel) + bend * (.21 * sin(travel * TAU))
				v.ribbon(prev.lerp(at,maxf(0.,travel-.26)),tip,.23,MILK,power,5,travel)
		v.puff(at,maxf(.49,1.52-.13*i),FLASH,.92*power,5,u)
		v.line(at,point+bend*.38+UP*.1,.075,CLEAR,power,1.2)
		v.puff(point+UP*.19,.93,CLEAR,power*.64,2,u)
		prev = at

# 折雷起点跟握枪手同步移动。先借指下水线导出，再在掌外起白弧。
func _stage_chain(v,e,u:float)->void:
	var hand:Vector3 = e.hand
	var spark := hand-STAGE_RIGHT*.21-UP*.18+STAGE_NEAR*.033
	if e.phase=="cast":
		var left:Vector3 = e.left+STAGE_RIGHT*.092-UP*.16
		var low := left.lerp(spark,.5)-UP*(.36+.13*u)
		v.ribbon(e.left,left,.051,CLEAR,.41+.36*u,2,u)
		v.ribbon(hand,spark,.052,CLEAR,.58+.29*u,2,u)
		_forked(v,left,low,STAGE_NEAR,.027,.49+.33*u,u,.6)
		_forked(v,low,spark,STAGE_NEAR,.034,.54+.38*u,u,1.24)
		v.glow(spark,.12+.09*u,FLASH,.38+.53*u,1.16)
		return
	if e.phase!="release":return
	var alpha := _fade(u,.33)
	v.ribbon(hand.lerp(spark,.32),spark,.071,CLEAR,.72*alpha,2,u)
	v.glow(spark,.217,FLASH,.87*alpha,1.05)
	v.puff(spark,.234,FLASH,.47*alpha,5,u)
	var prev := spark
	for i:int in e.points.size():
		var point:Vector3 = e.points[i]
		var at := point+UP*(.85-.12*i)
		var power := pow(.85,i)*alpha
		var bend := (at-prev).cross(UP).normalized()
		if bend.length_squared()<.1:bend=STAGE_RIGHT
		_forked(v,prev,at,bend*_side(i),.049-.005*i,power,u,i*1.72)
		v.ribbon(prev-UP*.09,at-UP*.11,.184-.022*i,JET,.72*power,4,u)
		v.puff(at,.47-.056*i,FLASH,.7*power,5,u)
		var base := point+bend*.127+UP*.071
		_forked(v,at,base,STAGE_RIGHT,.033,power*.78,u,i+.33)
		v.line(at,base,.026,CLEAR,power,1.06)
		v.puff(point+UP*.12,.39,CLEAR,.62*power,2,u)
		prev=at

# 交错蹬地。电痕先拖在脚后，折返膝外再上腕，不向前蹿出枪尖。
func _heel_lightning(v,e,u:float)->void:
	var p:Vector3 = e.pos
	var d:Vector3 = e.dir
	var blue := Color("459ded")
	for i in 2:
		var t := (u-.27*i)/.73
		if t<0. or t>=1.:continue
		var side:Vector3 = -e.side*_side(i)
		var arm:Vector3 = e.hand if i==0 else e.left
		var alpha := _fade(t,.46)
		var kick := _out(t*3.5)
		var heel := p+side*.19-d*.085+UP*.145
		var wake:Vector3 = v.ground(heel-d*(.14+.77*kick)+side*(.18+.12*kick),.09)
		var flare := 1.-smoothstep(.34,.79,t)
		var heel_arc := wake.lerp(heel,.55)+side*.16+UP*.06
		v.ribbon(wake,heel_arc,.18,blue,flare*.85,5,t)
		v.ribbon(heel_arc,heel,.23,blue,flare,5,t)
		v.glow(heel,.26,CLEAR,.74*flare,.85)
		var knee := heel+side*(.33+.19*kick)-d*(.12+.23*kick)+UP*(.35+.29*kick)
		var reach := smoothstep(.08,.53,t)
		var tip := knee.lerp(arm,reach)+UP*(.21*sin(PI*reach))
		_forked(v,heel.lerp(knee,smoothstep(.42,.84,t)),knee,side-d*.51,.046,alpha*.76,t,i)
		v.ribbon(knee,tip,.284,blue,alpha,5,t)
		v.line(knee,knee.lerp(tip,.26)+UP*.095,.038,FLASH,.73*alpha,1.06)
		v.glow(tip,.21,FLASH,.87*alpha)
		var spark := smoothstep(.42,.82,t)
		v.line(tip,tip+(side*.22+UP*.17-d*.08)*spark,.047,MILK,alpha,1.23)
		v.line(tip,tip-(side*.14+UP*.23)*spark,.035,HOT,.86*alpha,1.07)

func _galvanize(v,e,u:float)->void:
	if e.phase!="passive":return
	if not e.studio:
		if e.trigger == "stance":
			# 攻速被动在普攻中只显手腕弧，不重复习得时的整身引雷。
			var root:Vector3 = e.hand - e.dir * .21 + UP * .23
			var spark:Vector3 = e.hand + e.dir * (.24 + .47 * _out(u*2.41))
			_forked(v,root,spark,e.side,.052,_fade(u,.27),u,e.seed)
			v.puff(spark,.43,FLASH,.59 * _fade(u,.13),5,u)
			return
		_heel_lightning(v,e,u)
		return
	for i in 2:
		var t := clampf(1.35*u-i*.35,0.,1.)
		if t<=0. or t>=1.:continue
		var away:Vector3 = e.side*_side(i)
		var arm:Vector3 = e.hand if i==0 else e.left
		var foot:Vector3 = e.pos+away*.48+UP*.11
		var b := foot.lerp(arm,_out(t*1.34))+away*sin(t*PI)*.39
		_forked(v,foot.lerp(b,t*t),b,away,.069,.91*_fade(t,.51),t,i)
		v.puff(b,.64,FLASH,.89*_fade(t,.63),5,t)
		v.glow(b,.33,BRASS,.87*_fade(t,.68))
		v.line(b-away*.093,b+away*.18,.047,MILK,_fade(t,.51))

func _eye(v,e,u:float)->void:
	if e.studio:
		_stage_storm(v,e,u)
		return
	var p:Vector3 = e.pos
	var seed:float = e.seed*TAU
	if e.phase=="cast":
		for i in 3:
			var spoke:Vector3 = v.axis(seed+i*TAU/3.+u*1.65)
			var root := p+spoke*(.56+.67*u)+UP*(1.1+1.2*u)
			v.item("fork",root,(spoke+UP*1.6).normalized(),1.53,IRON,.47+.51*u,i*.52)
			v.ribbon(root,root+UP*.97-spoke*.31,.62,STORM,.64*u,4,u)
			v.line(root,root+spoke*.36+UP*.72,.058,FLASH,.84*u)
		return
	if e.phase!="release":return
	var tick := maxf(.1,float(e.fx.get("tick",.8)))
	var beat:float = fposmod(e.age,tick)/tick
	var beat_id := floori(e.age/tick)
	var charge := smoothstep(.66,.99,beat)
	var spark := _fade(beat*3.7,.09) if beat_id>0 else 0.
	var alpha := _fade(u,.93)
	var reach:float = lerpf(1.21,e.r*.86,_out(e.age*2.72))
	var a:float = seed+1.65+e.age*2.58
	for i in 3:
		var angle := a+TAU*i/3.
		var spoke:Vector3 = v.axis(angle)
		var back:Vector3 = v.axis(angle-.67)
		var across := spoke.cross(UP)
		var active := i==beat_id%3
		var next_charge := charge if i==(beat_id+1)%3 else .0
		var strike := spark if active else 0.
		var cloud:Vector3 = v.ground(p+spoke*reach*.67,3.52+.31*sin(angle*2.))
		var second := cloud+back*2.84-spoke*1.51+UP*.34
		var at:Vector3 = v.ground(p+spoke*reach,1.79+.34*sin(angle*2.)-.62*strike)
		var tip := (across+spoke*.28-UP*(.46+1.3*strike)).normalized()
		var right := UP.cross(tip).normalized().rotated(tip,angle*.47)
		v.prop("fork",at,Basis(right*4.1,tip.cross(right)*3.67,tip*2.51),IRON,alpha)
		v.puff(cloud,3.12,STORM,(.79+.17*charge)*alpha,1,u)
		v.ribbon(second,cloud,2.74,DEEP,alpha*.74,4,beat)
		v.ribbon(second+UP*.27,cloud+UP*.19,.41,FLASH,alpha*(.19+.47*charge),5,beat)
		v.ribbon(at-across*2.29,at-tip*.48,.46,CLEAR,.68*alpha,4,beat)
		v.ribbon(cloud,at-tip*.96,.56,FLASH,(.53+.41*charge)*alpha,5,beat)
		var bolt := at+tip*1.21
		v.line(at-tip*1.18,bolt,.072,FLASH,.81*alpha,1.03)
		# 即将下一拍接地的叉尖先聚电，另外两柄仍随云低速掠过。
		v.glow(bolt,.46+.48*next_charge,FLASH,alpha*.87)
		if next_charge>.02:
			var bridge := bolt + across * (.31 + .17 * sin(36. * beat))
			v.line(bolt - tip * .41, bridge, .057, FLASH, next_charge * alpha)
			v.line(bridge, bolt, .043, FOAM, next_charge * alpha)
		for j in 2:
			var rain:float = fposmod(e.age*2.15+j*.42+i*.38,1.)
			var drop := cloud.lerp(at-UP*1.17,rain)+across*(j-.5)
			v.line(drop,drop-UP*.69+across*.16,.057,CLEAR,.72*alpha,.89)
		if strike>.01:
			var contact:Vector3 = v.ground(bolt,.11)
			_forked(v,cloud,bolt,across,.119,strike*alpha,beat,angle)
			v.line(bolt,contact,.138,FOAM,strike*alpha,1.41)
			v.puff(contact,1.33,FLASH,strike*alpha,2,beat)
			_spray(v,contact,spoke,.91,.78,beat*3.7,4)

# 三叉沿倾斜的轨迹绕行。近处从膝前掠过，远处从身后升起。云下的雷先在
# 人物背后降至叉柄高度，再接上绕到身前的叉尖，避免劈过脸和握枪的双手。
func _stage_storm(v,e,u:float)->void:
	var p:Vector3 = e.pos
	var seed:float = e.seed*TAU
	var cast:bool = e.phase=="cast"
	if not cast and e.phase!="release":return
	var tick := maxf(.1,float(e.fx.get("tick",.8)))
	var beat:float = fposmod(e.age,tick)/tick
	var beat_id := floori(e.age/tick)
	var charge := u if cast else smoothstep(.66,.99,beat)
	var spark := _fade(beat*3.7,.09) if beat_id>0 and not cast else .0
	var alpha := .47+.53*u if cast else _fade(u,.93)
	var turn:float = u*1.65 if cast else 1.65+e.age*2.58
	var spread := lerpf(.63,1.,_out(u)) if cast else 1.
	for i in 3:
		var a := seed+turn+TAU*i/3.
		var high := .5-.5*sin(a)
		var strike := spark if i==beat_id%3 else .0
		var radial := STAGE_RIGHT*cos(a)+STAGE_NEAR*sin(a)
		var tangent := STAGE_NEAR*cos(a)-STAGE_RIGHT*sin(a)
		var at := p+(STAGE_RIGHT*1.47*cos(a)+STAGE_NEAR*.91*sin(a))*spread
		at += UP*(.61+2.01*high-.17*strike)*spread
		var tip := (tangent+radial*.16-UP*(.18+.29*high+.44*strike)).normalized()
		var right := UP.cross(tip).normalized().rotated(tip,.31*sin(a))
		var bolt := at+tip*.442
		var heel := at-tip*.41
		v.prop("fork",at,Basis(right*1.56,tip.cross(right)*1.43,tip*.92),IRON,alpha)
		v.line(heel,bolt,.026,FLASH,.57*alpha,.88)
		v.glow(bolt,.14+.09*charge,FLASH,.91*alpha)
		var cloud := p+STAGE_RIGHT*(1.33*cos(a))-STAGE_NEAR*(.85+.28*high)+UP*(3.04+.13*sin(a*2.))
		var second := p+STAGE_RIGHT*(1.38*cos(a-.94))-STAGE_NEAR*.83+UP*(3.14+.16*cos(a))
		var bridge := Vector3(heel.x,at.y+.31,heel.z)-STAGE_NEAR*(1.+.91*sin(a))
		var mist := alpha*(u if cast else 1.)
		v.puff(cloud,1.21,STORM,(.71+.11*charge)*mist,1,u)
		v.ribbon(second,cloud,.78,DEEP,.67*mist,4,beat)
		v.ribbon(second+UP*.066,cloud,.13,FLASH,(.29+.41*charge)*mist,5,beat)
		v.ribbon(heel-tangent*.46,heel,.17,CLEAR,.71*alpha,4,beat)
		v.ribbon(cloud,bridge,.165,FLASH,(.43+.32*charge)*mist,5,beat)
		v.ribbon(bridge,heel,.124,FLASH,(.38+.42*charge)*mist,5,beat)
		if cast:continue
		for j in 2:
			var rain:float = fposmod(e.age*2.15+j*.42+i*.38,1.)
			var drop := cloud.lerp(bridge-UP*.37,rain)+STAGE_RIGHT*(j-.5)*.39
			v.line(drop,drop-UP*.29+tangent*.063,.021,CLEAR,.73*alpha,.89)
		if strike>.01:
			var contact:Vector3 = v.ground(bolt,.09)
			_forked(v,cloud,bridge,tangent,.055,strike*alpha,beat,a)
			_forked(v,bridge,bolt,radial,.041,strike*alpha,beat,a)
			_forked(v,bolt,contact,tangent,.063,strike*alpha,beat,a)
			v.puff(contact,.52,FLASH,strike*alpha,2,beat)
			_spray(v,contact,radial,.34,.38,beat*3.7,4,CLEAR,.91,.41)

func _inundation(v,e,u:float)->void:
	var p:Vector3 = e.target
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var r:float = e.r
	if e.phase=="cast":
		var source := p-d*r*.78+UP*.17
		for i in 3:
			var a := source+s*(i-1.)*r*.36
			v.ribbon(a-d*u,a+UP*(1.4*u+.1),1.12,DEEP,.64*u,2,u)
			v.item("reed",a+UP*.47,(UP+d*u).normalized(),1.22,STRAW,.73)
		return
	if e.phase!="release":return
	var t := _out(u*1.3)
	var alpha := _fade(u,.61)
	var crest := p+d*r*(-.44+1.21*t)
	v.tides.breaker(crest,d,r*.94,r*.37,2.16*(1.-u)+.27,r*.29*(2.*t-1.),e.age,e.seed*TAU,Color("678369"),alpha)
	v.used += 1
	for i in 5:
		var f := (i-2.)/2.
		var bound := r*sqrt(1.-f*f*.67)*(.92+.078*sin(i*5.73+u*6.))
		var foot := p+s*r*.73*f
		var at:Vector3 = v.ground(foot+d*bound*(-.48+1.31*t),.11)
		var wake:Vector3 = v.ground(foot-d*bound*(.79-.46*t),.07)
		var lift := (.36+1.56*(1.-u))*(1.-f*f*.37)
		v.ribbon(wake+s*sin(i*3.37)*.72,at,r*.55,Color("576a4c"),.63*alpha,1,u)
		v.puff(wake,1.33+.91*u,LOAM,.74*alpha,1,u)
		if i%2==0:
			v.item("bamboo",at+UP*lift*.37,s.rotated(UP,u*3.9+f),1.48,STRAW,alpha,u*4.)
			_spray(v,at,d,1.14,lift,u,2,Color("c2d6b3"))
		elif u>.24:
			var bend := d*t+UP*(1.-t)
			v.item("reed",wake+UP*.19,bend.normalized(),1.52,STRAW,alpha,u)

# 李俊 · 锚链承重，破甲碎片有各自的翻滚轴。
# 李俊 · 浪胸先冲抵目标，浪唇才越过浪脚砸下。破甲碎片从冲击面按受力
# 方向飞出，回沫则沿两侧逆流返身。人物志只收窄横纵尺度，沿用同一节拍。
func _crusher(v,e,u:float)->void:
	var p:Vector3 = e.target
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var r:float = e.r
	var k := 1.
	if e.studio:
		d=STAGE_NEAR*.866025-STAGE_RIGHT*.5
		s=UP.cross(d)
		p=e.origin-STAGE_RIGHT*.93-STAGE_NEAR*.39
		r=.76
		k=.41
	if e.phase=="cast":
		var reach:Vector3 = e.hand.lerp(p-d*(.67*k)+UP*(2.38*k),u)
		reach+=UP*(3.1*k*u*(1.-u))
		v.ribbon(e.hand,reach,.67*k,JET,.73*u,2,u)
		for i in 3:
			var lip := reach+s*(i-1.)*u*.71*k
			v.ribbon(lip-(d*.64+UP*.61)*k,lip,.7*k,CLEAR,.34+.58*u,2,u)
			v.ribbon(lip,lip+(d*.41-UP*u*.44)*k,.34*k,FOAM,u,2,u)
		return
	if e.phase!="release":return
	var drive := _out(2.83*u)
	var alpha := _fade(u,.54)
	var plunge := smoothstep(.075,.413,u)
	var runout := smoothstep(.29,.76,u)
	var ridge:Vector3 = v.ground(p+d*lerpf(-.67*k,.43*r,drive))
	var height := k*(2.38+.46*sin(PI*drive)-1.87*plunge-.36*runout)
	var span := r*(.52+.37*drive)
	var breadth := k*(1.34+.58*plunge)
	var curve := r*(.269+.135*drive)
	if alpha>.008:
		v.tides.breaker(ridge,d,span,breadth,height,curve,e.age,e.seed*TAU,Color("2e88a9"),alpha)
		v.used+=1
	for i in 2:
		var wing := s*_side(i)
		var impact:Vector3 = v.ground(p+(d*.37+wing*.26)*r,.075)
		# 前缘的断口随浪舌落下，白沫从着地点反冲，砸落前不绘制回流。
		var lip := ridge+wing*(span*.51)-d*(curve*.26)+UP*(height*.79)
		v.ribbon(lip,lip-wing*(span*.43)+d*(.13*breadth),.31*k,FOAM,.81*alpha*(1.-plunge),2,u)
		var back := clampf((u-.182-.043*i)/.69,.0,1.)
		var jet := _out(back)
		if back>.0 and back<1.:
			var elbow:Vector3 = v.ground(impact+(wing*.413-d*.114)*r*jet,.11)
			var outlet:Vector3 = v.ground(impact+(wing*.379-d*.897)*r*jet,.067)
			var froth := elbow+UP*(k*(.13+.69*sin(PI*sqrt(back))))
			var wash := smoothstep(.0,.17,back)*_fade(back,.55)
			v.ribbon(impact,elbow,.83*k,JET,wash,1,back)
			v.ribbon(elbow,outlet,.64*k,DEEP,.86*wash,4,back)
			v.ribbon(impact,froth,.46*k,CLEAR,.84*wash,2,back)
			v.ribbon(froth,outlet,.26*k,FOAM,.94*wash,2,back)
			v.puff(elbow,.71*k,CLEAR,.77*wash,2,back)
		for j in 4:
			var age := (u-.167-.036*i-.034*j)/(.646+.019*j)
			if age<=.0 or age>=1.:continue
			var end:Vector3 = v.ground(impact+(wing*(.43+.082*j)+d*(.31-.239*j))*r,.052)
			_spindrift(v,impact,end,(1.45-.25*j)*k,age,(.088-.013*j)*k,Color("bcf3f1"),.88)
		for j in 2:
			var age := (u-.013-.073*j-.021*i)/(.96-.14*j)
			if age<.0 or age>=1.:continue
			var hit:Vector3 = v.ground(p+wing*.18*r,.27*k)
			var end:Vector3 = v.ground(hit+(wing*(.52+.134*j)+d*(.39-.515*j))*r,.067*k)
			_flung(v,"scale",hit,end,(1.92-.67*j)*k,age,(.64-.17*j)*k,IRON,_side(i)*(5.91+j))

func _shark_armor(v,e,u:float)->void:
	if e.phase!="passive":return
	var p:Vector3 = e.pos
	var s:Vector3 = e.side
	var d:Vector3 = e.dir
	# 回血只游过已扣紧的鳞脊，避免每次恢复都重播八片铠甲的入场。
	if e.trigger == "regen" and not e.studio:
		for i in 2:
			var flank := s * _side(i)
			var ridge := p + flank * .34 + d * .29 + UP * (.87 + .52 * u)
			v.ribbon(ridge - UP * .26, ridge, .13, JADE, .81 * sin(PI * u), 2, u)
			v.item("scale", ridge, -UP + flank * .19, .34, IRON, .82 * sin(PI * u), .34 * _side(i))
		return
	for j in 4:
		for i in 2:
			var q := (u-.083*j-.036*i)/.714
			if q<=0. or q>=1.:continue
			var flank := s*_side(i)
			var lock := smoothstep(.0,.34,q)
			var seat := sin(PI*smoothstep(.28,.5,q))
			var alpha := smoothstep(.0,.12,q)*_fade(q,.51)
			var at := p+flank*(.274+.041*j+.29*(1.-lock)-.033*seat)
			at += UP*(.73+.167*j+.128*lock)+d*(.25+.068*(1.-lock))
			# 长轴沿肋骨斜下，凸脊朝外。相邻甲片叠住上沿，扣紧一瞬才露出铜线。
			var normal := (d*.69+flank*(.45+.12*j)).normalized()
			var spine := (normal*(.42-.35*lock)+flank*.17-UP).normalized()
			var across := normal.cross(spine).normalized()
			var face := spine.cross(across)
			var length_m := .414+.021*j
			v.prop("scale",at,Basis(across*.55,face*.46,spine*length_m),IRON,alpha)
			var glint := smoothstep(.123,.33,q)*_fade(q,.37)
			if glint>.03:
				var ridge := at+face*.062
				v.line(ridge-spine*.099,ridge+spine*(.12*lock),.041,BRASS,.81*glint,.86)
				if j%2==0:v.puff(ridge,.184,MILK,seat*alpha*.75,0,q)

func _anchor(v, pivot:Vector3, reach:Vector3, length_m:float, alpha:float, spin:float)->void:
	var across := reach.cross(UP).normalized()
	var shaft := pivot-reach*(.64*length_m)
	var cap := pivot-reach*(.33*length_m)
	v.item("link",shaft,reach,.30*length_m,IRON,alpha,spin)
	v.item("club",shaft.lerp(pivot,.52),reach,.74*length_m,IRON,alpha,spin)
	v.item("club",shaft+reach*.26*length_m,across,.69*length_m,BRASS,alpha)
	for i in 2:
		var arm := across*_side(i)
		# 钩镰的侧爪伸在模型 +X，双爪共用锚杆，将爪宽拉到横档的量级。
		var frame := Basis(arm*2.81,reach.cross(arm)*1.61,reach*.79)
		v.prop("hook",cap+arm*.012,frame.scaled(Vector3.ONE*length_m),IRON,alpha)
		var point := cap+arm*.34*length_m+reach*.17*length_m
		v.item("dagger",pivot.lerp(point,.61),(point-pivot).normalized(),.59*length_m,IRON,alpha,PI*i)
		v.line(pivot,point,.092,IRON,alpha*.79,.74)
		v.line(point,point+reach*.062*length_m-arm*.17*length_m,.054,MILK,alpha*.74,.72)

# 回看锚尖真实走过的轨迹，不能用当前半径反推前几帧的弧线。
func _anchor_arm(d:Vector3,s:Vector3,u:float)->Vector3:
	var swing := clampf(u/.63,.0,1.)
	var a := -2.314+6.87*swing*(1.41-.41*swing)+.48*smoothstep(.63,.98,u)
	return d*cos(a)+s*sin(a)

func _line_out(r:float,k:float,u:float)->float:
	return lerpf(1.86*k,.95*r,smoothstep(.0,.141,u))*(1.-.76*smoothstep(.613,.978,u))

func _weigh_anchor(v,e,u:float)->void:
	var origin:Vector3 = e.origin
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var hand:Vector3 = e.hand
	var k := .51 if e.studio else 1.
	if e.phase=="cast":
		var at := origin+(-s*(1.81-.44*u)-d*(.2+1.06*u)+UP*(.27+.76*u))*k
		var arm := (-s-d*.92*u).normalized()
		_anchor(v,at,arm,1.56*k,.41+.58*u,u*.39)
		v.ribbon(hand,at-arm*.998*k,.12*k,IRON,.69,0,u)
		v.puff(at,.88*k,LOAM,.39*_fade(u),1,u)
		return
	if e.phase!="release":return
	var r:float = e.r
	var alpha := _fade(u,.74)
	var extend := smoothstep(.0,.141,u)
	var retract := smoothstep(.613,.978,u)
	var reach := _anchor_arm(d,s,u)
	var tangent := reach.cross(UP)
	var length_m := k*(1.56+.99*extend-.69*retract)
	var radius := _line_out(r,k,u)
	# 锚爪四次掠低，承重一瞬链条拉直，离地时链腹稍迟于锚头。
	var skip := sin(PI*clampf((u-.112)/.149,.0,3.))
	var lift := .166+.363*skip*skip+.864*(1.-smoothstep(.0,.112,u))+.71*retract
	var center:Vector3 = v.ground(origin+reach*radius,k*lift)
	var pull := (reach-tangent*(.19*extend)+UP*(.048*extend-.132*retract)).normalized()
	_anchor(v,center,pull,length_m,alpha,.39+2.01*u)
	var end_link := center-pull*(.64*length_m)
	var tension := hand.distance_to(end_link)
	var n := clampi(ceili(tension/(.54*k)),2,12)
	var bow := (-UP*(.066+.284*retract)-tangent*(.19+.27*skip*skip)*extend*(1.-retract))*minf(k,tension*.151)
	for j in n:
		var f := (j+.5)/float(n)
		var at := hand.lerp(end_link,f)+bow*sin(PI*f)
		var tilt := end_link-hand+bow*(PI*cos(PI*f))
		v.item("link",at,tilt,tilt.length()/n*1.25,IRON,alpha,j*PI*.5)
	var prev := center
	var streak := alpha*smoothstep(.012,.108,u)*(1.-retract)
	if streak>.008:
		for j in 6:
			var sample_u := maxf(.0,u-.024*(j+1.))
			var point := origin+_anchor_arm(d,s,sample_u)*_line_out(r,k,sample_u)
			var at:Vector3 = v.ground(point,.135*k)
			v.ribbon(prev,at,(.81-.082*j)*k,JET,(.91-.111*j)*streak,4,u)
			if j<4:v.ribbon(prev+UP*.087*k,at+UP*.087*k,(.28-.032*j)*k,FOAM,(.68-.107*j)*streak,2,u)
			prev=at
			if sample_u<=.0:break
	for j in 4:
		var hit := .112+.149*j
		var q := (u-hit)/.438
		if q<=.0 or q>=1.:continue
		var radial := _anchor_arm(d,s,hit)
		var at:Vector3 = v.ground(origin+radial*_line_out(r,k,hit),.112*k)
		var drift := radial.cross(UP)
		var end:Vector3 = v.ground(at+(drift*1.53+radial*.21)*k,.067*k)
		_flung(v,"scale",at,end,1.09*k,q,.45*k,IRON,6.72*_side(j))
		_spindrift(v,at,end,.64*k,q,.093*k,FOAM)
		var broad:Vector3 = v.ground(at+(drift*.83-radial*.71)*k,.053*k)
		_spindrift(v,at,broad,.88*k,q*1.21,.054*k,CLEAR)

# 三道浪共用时钟，依次展宽、竖起、越顶、倒灌。返回外展、峰高、转角与弯曲量，
# 木片脱离的瞬间也采这一式，避免着水点跟着下一帧的浪脊漂走。
func _tide_frame(u:float,lane:int)->Vector4:
	var t := clampf((u-.059*lane)/(1.-.059*lane),.0,1.)
	var front := _out(3.21*t)
	var shoulder := smoothstep(.03,.327,t)
	var fall := smoothstep(.343,.581,t)
	var draw := smoothstep(.438,.968,t)
	var span := (.675+.325*front)*(1.-.67*draw)
	var rise := (.47+.53*shoulder-.56*fall)*(1.-draw)
	var yaw := 2.41*t+1.36*front+.37*draw
	return Vector4(span,rise,yaw,3.29+.52*shoulder+.64*draw)

func _maelstrom(v,e,u:float)->void:
	var p:Vector3 = e.origin
	var r:float = e.r
	var seed:float = e.seed*TAU
	var river := smoothstep(2.48,10.,r)
	var swell := lerpf(.36,1.,river)
	var debris := lerpf(.129,1.,river)
	if e.phase=="cast":
		var haul := smoothstep(.0,.84,u)
		var heave := smoothstep(.51,1.,u)
		for i in 3:
			var a := seed+i*TAU/3.-(1.-haul)*2.51
			var ray:Vector3 = v.axis(a)
			var outer := (1.34+(.49-.26*haul)*r)*lerpf(.63,1.,river)
			var tail:Vector3 = v.ground(p+v.axis(a-1.)*outer,.084)
			var mid:Vector3 = v.ground(p+v.axis(a-.51)*lerpf(outer,.94,.57),.117+.36*swell*haul)
			var front := p+ray*.94+UP*(.153+swell*(.24*haul+1.14*heave))
			var width := (.62+haul*.73)*lerpf(.38,1.,river)
			v.ribbon(tail,mid,width,JET,.28+.49*u,2,u)
			v.ribbon(mid,front,width*.64,CLEAR,.36+.52*u,2,u)
			if i==0:v.item("scale",front,front-mid,1.12*debris,BRASS,.72*haul,a)
		return
	if e.phase!="release" or u>.993:return
	var draw := smoothstep(.467,.972,u)
	var spin := seed+u*2.89
	var alpha := _fade(u,.634)
	var bed := r*(.886+.114*_out(3.6*u))*(1.-.61*draw)
	var suction := smoothstep(.29,.718,u)
	# 填缝浅流逐渐抬高内缘，晚于浪头回落。仍为一张涡面、三张螺旋网格。
	v.tides.eddy(p,v.axis(spin),bed,(.17+.31*suction)*swell*(1.-draw),false,e.age,seed,Color("226175"),alpha*(.31+.29*suction))
	v.used+=1
	for i in 3:
		var first := seed+i*TAU/3.
		var radial_m := r*(.974-.051*i)
		var peak_m := (3.31-.302*i)*swell
		var frame := _tide_frame(u,i)
		var reach := radial_m*frame.x
		var height := peak_m*frame.y+.081*swell
		var breadth := r*(.216-.014*i)*frame.x*lerpf(1.29,1.,river)
		var tint := Color("247e92") if i!=1 else Color("258e95")
		var start := first+frame.z
		v.tides.whorl(p,v.axis(start),reach,breadth,height,frame.w,e.age,seed+3.8*i,tint,alpha)
		v.used+=1
		# 头浪只露三片铜鳞，沿真正的螺旋切线起伏；后两浪各托起一截断竹。
		var release := .344+.059*i
		var hurl := maxf(.0,u-release)
		if i>0 and hurl>.0:
			frame=_tide_frame(release,i)
			start=first+frame.z
			reach=radial_m*frame.x
			height=peak_m*frame.y+.081*swell
		var count := 3 if i==0 else 1
		for j in count:
			var f := .36+.081*j+.087*draw if i==0 else .744-.081*i
			var radial:Vector3 = v.axis(start-frame.w*f)
			var radius := reach*(.078+.922*f)
			var tangent := (radial*reach*.922+UP.cross(radial)*frame.w*radius).normalized()
			var slope := smoothstep(.0,.23,f)*(1.-smoothstep(.72,1.,f))
			var phase := (u if i==0 else minf(u,release))*float(e.duration)
			var travel := reach*lerpf(.64,1.,river)*lerpf(2.65,1.,river)*f*(.95+1.29*f)
			var roll := phase*4.1+seed+3.8*i+travel*1.35
			var h := height*(.23+.77*slope)*(.79+.12*sin(roll))
			var base:Vector3 = v.ground(p+radial*radius,.077)
			if i==0:
				var show := _fade(u/.791,.47)*(.78+.14*sin(roll))
				v.item("scale",base+UP*(h+.073*debris),tangent,(1.26-.09*j)*debris,BRASS,show,-.26+.23*sin(roll))
				continue
			var crest := base+UP*h*.77
			var arc := clampf(hurl/(.217+.027*i),.0,1.)
			var return_u := smoothstep(.219+.027*i,.52,hurl)
			var flow := radial.cross(UP)
			var yaw := phase*1.45+f+arc*3.18+return_u*1.28
			var wood := crest
			if hurl>.0:
				# 抛出阶段切向前移。落地冲出一小股水后，漂木才转向水眼。
				var landing := base+(flow*.166-radial*.104)*r
				var foam:Vector3 = v.ground(landing,.075)
				var seat := foam
				if return_u>.0:
					var back := (landing-p).rotated(UP,-.74*return_u)*(1.-.58*return_u)
					seat=v.ground(p+back,.075)
				wood=crest.lerp(seat,arc)+UP*(3.34*swell*arc*(1.-arc))
				if arc>=1.:
					var splash := clampf((hurl-.217-.027*i)/.241,.0,1.)
					v.puff(foam+UP*(.11*swell),1.14*debris,CLEAR,.81*_fade(splash,.14),2,splash)
					v.ribbon(foam,seat,.53*debris,FOAM,.81*alpha*_fade(splash,.48),2,splash)
					if splash < 1.:
						_spray(v,foam,flow,.63*debris,.47*swell,splash,2,FOAM,alpha,debris)
			var axis := tangent.rotated(UP,yaw)+UP*(.73*sin(TAU*arc))
			v.item("bamboo",wood,axis,1.43*debris,STRAW,alpha,yaw*.94)

# 张横 · 水沿两道倒影出水，渔网由交叉绳索和八枚坠石担形。
func _double_image(v,e,u:float)->void:
	var origin:Vector3 = v.ground(e.origin,.047)
	var seed:float = e.seed*TAU
	var cast:bool = e.phase=="cast"
	if not cast and e.phase!="release":return
	var gather := _out(u) if cast else 1.-smoothstep(.0,.23,u)
	if gather>.01:
		v.tides.eddy(origin,e.dir,.37+.54*gather,.067,false,e.age,seed,Color("2c8ba4"),.76*gather)
		v.used += 1
	if cast:
		for k in 2:
			var side:Vector3 = e.side*_side(k)
			var prev:Vector3 = origin+e.dir*.39+UP*.067
			for j in 4:
				var turn := (j+1.)*(.24+.42*gather)
				var at:Vector3 = origin+e.dir*.39*cos(turn)+side*(.48+.17*gather)*sin(turn)
				at += UP*(.067+.056*sin(turn*2.+2.6*u))
				v.ribbon(prev,at,.18-.018*j,CLEAR,.64*gather,2,u)
				prev=at
		return
	# 只画看得见的倒影。按两个脚点连线定朝向，不用未显形的分身推断另一侧的位置。
	if e.points.is_empty():return
	var across:Vector3 = e.side
	if e.points.size()==2:
		var gap:Vector3 = e.points[1]-e.points[0]
		gap.y=.0
		if gap.length_squared()>.001:across=gap.normalized()
	var front := across.cross(UP)
	for i:int in e.points.size():
		var p:Vector3 = v.ground(e.points[i],.067)
		var phase := seed+2.73*i
		var t := clampf(u-.039*i,.0,1.)
		var shoulder := 1.53 if e.studio else 1.32 * Impact.height(e, i)
		if t<.28:
			var slide := smoothstep(.0,.21,t)
			var seam:Vector3 = v.ground(origin.lerp(p,slide)+front*(.36*sin(PI*slide)),.061)
			var tail:Vector3 = v.ground(origin.lerp(p,slide*.54),.063)
			var wet := _fade(t/.28,.57)
			v.ribbon(origin,tail,.26,JET,.69*wet,4,t)
			v.ribbon(tail,seam,.22,CLEAR,.84*wet,2,t)
			v.line(tail,seam,.036,FOAM,.61*wet,.77)
		var emerge := smoothstep(.076,.33,t)
		var settle := smoothstep(.59,.96,t)
		var alpha := smoothstep(.021,.153,t)*_fade(u,.72)
		if alpha<.009:continue
		var radius := .41+.27*emerge+.14*settle
		v.tides.eddy(p,front,radius,.073+.083*sin(PI*emerge),false,e.age,phase,Color("247e9c"),.88*alpha)
		v.used += 1
		for k in 2:
			var flank := across*_side(k)
			var flow := alpha*(.91 if i==k else .68)
			var last := p+flank*.17+front*.29
			var fall := smoothstep(.34+.061*k,.78,t)
			var crest := emerge*(1.-fall)
			var hem:Vector3 = v.ground(p+flank*.68-front*.18,.058)
			# 袍角起水、腰间内收，肩后的水滑落时薄层摊回脚边。
			for j in 5:
				var f := (j+1.)*.2
				var edge := .27+.14*sin(f*PI*2.6)+.17*f-.22*smoothstep(.84,1.,f)
				var sway := .041*sin(phase+f*5.7-t*9.3+k*2.41)
				var at := p+flank*(edge+sway)+front*(.29*cos(f*PI)-.14*f+sway)
				at = at.lerp(hem,fall*f)+UP*(shoulder*f*crest)
				var strength := flow*(1.-.43*fall)*(.94-.35*f)
				v.ribbon(last,at,.34-.193*f,CLEAR.lerp(FOAM,f*.57),strength,2,t)
				last=at
			for j in 2:
				var q := (t-.31-.047*j-.037*k)/(.43+.069*j)
				if q<=.0 or q>=1.:continue
				var root := p+flank*.35-front*.43+UP*(shoulder-.09*j)
				var end:Vector3 = v.ground(hem+flank*(.027+.21*j)+front*(.27-.42*j),.047)
				_spindrift(v,root,end,.29-.077*j,q,.065-.014*j,FOAM,flow)

# 八个铅坠各自计时。先触地的网边不再跟着兜顶转，只有收绳时才向心滑动。

func _fishing_net(v,e,u:float)->void:
	var p:Vector3 = e.target
	var s:Vector3 = e.side
	var d:Vector3 = e.dir
	var cast:bool = e.phase=="cast"
	if not cast and e.phase!="release":return
	var r:float = maxf(.93,e.r*.92)
	var scale := .67 if e.studio else 1.
	var hemp := Color("503922")
	var wet := Color("775537")
	var twine := Color("936c46")
	var open := smoothstep(.09,1.,u) if cast else 1.
	var settle := .0 if cast else smoothstep(.097,.383,u)
	var cinch := .0 if cast else smoothstep(.183,.76,u)
	var flare := lerpf(.18*scale,r,open)*(1.-.54*cinch)
	var spin := lerpf(-1.23,.48,_out(.68*u)/_out(.68)) if cast else .48
	var alpha := .22+.78*smoothstep(.0,.32,u) if cast else _fade(u,.73)
	var gauge := scale*(.69+.31*open)
	var center := p
	if cast:
		center = e.hand.lerp(p,u)+UP*(5.52*scale*u*(1.-u))
	# 网缘比兜顶先飞到。收口牵绳留一点回摆，兜顶落到肩下，网眼间能看到受缚者。
	var crown := .14+2.04*u if cast else 2.18-.81*settle-.26*cinch
	var drift := (-d*(.34-.22*settle+.19*cinch)+s*(.14-.19*cinch))*scale*open
	var knot := center+drift+UP*(crown*scale)
	var rim := PackedVector3Array()
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	var bag := PackedVector3Array()
	# 相邻两层的结点错开半眼。用同一对径向、切向轴偏转全部结点，
	# 兜顶迟一步下沉，贴地的菱眼张紧后沿地表拉进。
	for i in 8:
		var bias := sin(i*2.36+.67)
		var hit := .128+.021*bias+.016*cos(i*PI*.25)
		var t := .0 if cast else minf(1.,u/hit)
		var recoil := .0 if cast else clampf((u-hit)/.085,.0,1.)
		var hang := (.576+.094*bias)*(u if cast else 1.-t*(.79+.21*t))
		var angle := spin+TAU*i/8.+.138*t*(2.-t)
		var radial := d*cos(angle)+s*sin(angle)
		var tangent := radial.cross(UP)
		var rad := flare*(.97+.029*bias)
		var sink := center+radial*rad+UP*((.074+hang)*scale)
		if not cast:
			var ground:Vector3 = v.ground(sink,(.074+hang+.203*recoil*(1.-recoil))*scale)
			sink.y=lerpf(sink.y,ground.y,smoothstep(.0,.91,t))
		var rise := knot.y-sink.y
		var bow := scale*open*(.042*sin(angle*3.)-.072*(1.-settle))
		var root := Vector3(center.x,sink.y,center.z)
		# 纲绳扭角为 π/8，余下两道分别向后错 .027 与 .065 弧度。
		rim.append(sink)
		low.append(root+drift*.13+(radial*.92388+tangent*.38268)*(rad*.93)+UP*(rise*.246+bow))
		high.append(root+drift*.37+(radial*.99964-tangent*.027)*(rad*.73)+UP*(rise*.532+bow*.72))
		bag.append(root+drift*.68+(radial*.94679+tangent*.32186)*(rad*.416)+UP*(rise*.804+bow*.46))
		v.item("stone",sink,radial,(.231+.027*cos(3.*angle))*gauge,LOAM,alpha,angle+.64*settle)
		if i%2==1:continue
		if cast:
			var fly := (u-.471-.021*i)/.395
			if fly<=.0 or fly>=1.:continue
			var jet := radial+tangent*.37
			var droplet := sink+jet*(.33*fly)*scale+UP*(1.47*fly*(1.-fly))*scale
			v.line(droplet-jet*.072*scale,droplet,.033*gauge,CLEAR,sin(PI*fly)*alpha,.68)
		elif u>hit and u<hit+.37:
			var bead:Vector3 = v.ground(p+radial*(r*(.97+.029*bias)),.071*scale)
			var land:Vector3 = v.ground(bead+(radial*.51+tangent*.29)*scale,.046*scale)
			_spindrift(v,bead,land,(.24+.08*bias)*scale,(u-hit)/.37,.061*scale,CLEAR,alpha)
	for i in 8:
		var j := (i+1)%8
		var tension := (.93+.08*sin(i*1.71))*gauge
		# 粗纲压住坠子，两向麻线在结点交替压上、穿下，最上层透出肩背。
		var flash := u*.54 + i*.326
		var thread := tension*(.71 if e.studio else 1.)
		v.cord(rim[i],rim[j],.106*thread,hemp,alpha,flash)
		v.cord(rim[i],low[i],.076*thread,twine,alpha,flash+.02)
		v.cord(rim[j],low[i],.068*thread,hemp,alpha,flash+.5)
		v.cord(low[i],high[j],.069*thread,wet,.97*alpha,flash+.28)
		v.cord(low[i],high[i],.076*thread,twine,.94*alpha,flash+.11)
		v.cord(high[i],bag[i],.064*thread,twine,.89*alpha,flash+.16)
		v.cord(high[j],bag[i],.059*thread,hemp,.85*alpha,flash+.34)
		v.cord(knot,bag[i],.049*thread,wet,.72*alpha,flash+.23)

	if cast:
		v.line(e.left,knot,.027*gauge,wet,alpha,.14)
	else:
		var loop := knot+(s*.083-d*.12+UP*.126)*scale
		v.line(knot,loop,.039*gauge,hemp,alpha,.09)
		v.line(loop,loop-d*.18*scale-UP*(.06+.18*settle)*scale,.028*gauge,wet,alpha,.11)

func _shore(v,e,u:float)->void:
	var studio:bool = e.studio
	var p:Vector3 = e.origin-STAGE_NEAR*.17 if studio else e.origin
	var d:Vector3 = STAGE_NEAR if studio else e.dir
	var s:Vector3 = STAGE_RIGHT if studio else e.side
	var r:float = 1.72 if studio else maxf(1.,e.r)
	var size := .41 if studio else 1.
	if e.phase=="cast":
		for i in 2:
			var palm:Vector3 = e.left if i==0 else e.hand
			var reach := .59+.61*u if studio else .91+.69*u
			var footing:Vector3 = v.ground(p+s*_side(i)*reach,.085)
			v.ribbon(palm,footing,.32*size,JET,.76,2,u)
			v.puff(footing,(.32+.64*u)*size,CLEAR,.62,2,u)
			v.line(footing-d*(.83*size),footing+d*(.83*size),.079*size,FOAM,u)
		return
	if e.phase!="release":return
	var alpha := _fade(u,.64)
	var span := .69 if studio else .71*r
	var back := .52 if studio else .28*r
	var breadth := .32 if studio else .248*r
	for i in 2:
		var flank := s*_side(i)
		var t := clampf(u-.036*i,.0,1.)
		var rush := smoothstep(.0,.389,t)
		var impact := sin(PI*smoothstep(.237,.536,t))
		var returning := smoothstep(.407,.969,t)
		# 浪脚先合，尖端随即翻过来，退潮时只剩低矮的水背。
		var gap := r*(.72-.683*rush+.62*returning)
		var ridge:Vector3 = v.ground(p+flank*gap,.069)
		var lift := (.71+.67*rush+.73*impact)*(1.-returning)+.17
		if studio:lift*=.422
		var crest_alpha := alpha*(.52+.48*smoothstep(.0,.127,t))
		v.tides.breaker(ridge,-flank,span,breadth,lift,back,e.age,e.seed*TAU+2.8*i,Color("3e969f"),crest_alpha)
		v.used += 1
		for j in 3:
			var f := j-1.
			var edge := r*(.82-absf(f)*(.093+.047*f*_side(i)))
			var rock:Vector3 = v.ground(p+d*f*r*(.27-.034*f)+flank*edge,.065)
			var tilt := (d+UP*(.46+f*.23)-flank*.31).normalized()
			v.item("stone",rock,tilt,(1.16+.32*f)*size,LOAM,alpha,j+i*.59)
			var foot:Vector3 = v.ground(ridge+d*(span*.62*f)+flank*(.3844*back*f*f),.094)
			var wake:Vector3 = v.ground(rock.lerp(foot,.39)+d*(.37*size*sin(i*3.1+j*4.7)),.081)
			var pull := alpha*(.49+.34*returning)
			v.ribbon(rock,wake,1.02*size,Color("478b90"),pull,2,t)
			v.ribbon(wake,foot,1.17*size,Color("579a9f"),pull,2,t)
			if j!=1:
				v.ribbon(rock-d*(.22*size),rock-flank*(.67*size)+d*(f*.42*size),.23*size,FOAM,pull,2,t)
			# 两股水相拍才剥落铁片。铠片跟着回水外翻，轻沫比铁片落得稍迟。
			var age := (t-.33-.041*absf(f))/.592
			if age<=.0 or age>=1.:continue
			var root:Vector3 = v.ground(p+d*(f*span*.46)+flank*(r*.045),.093)
			var end:Vector3 = v.ground(p+d*(f*span*.53)+flank*(r*(.61-.093*f)),.062)
			_flung(v,"scale",root,end,(.94+.49*f*f)*size,age,.579*size,IRON,6.4*_side(j),alpha)
			var water:Vector3 = v.ground(root+flank*(r*(.23+.046*f))+d*(f*.47*size),.047)
			_spindrift(v,root+UP*(.77*size),water,(1.52-.39*f*f)*size,age*.956,.084*size,FOAM,alpha)

# 铃身沿本地 Z 轴，吊耳在 +.372，铜唇在 -.322。以绳结为支点，
# 吊环和铜身一起摆动，舌下铜坠在换向后才追上来。
func _song_bell(v, pivot:Vector3, across:Vector3, near_side:Vector3, size:float, t:float, alpha:float)->void:
	var beat := TAU*.62*t
	var decay := exp(-maxf(.0,t)*.28)
	var swing := -.59*sin(beat)*decay
	var axis := (UP-across*swing-near_side*(.24+.14*decay*cos(beat-.63))).normalized()
	var front := across.cross(axis).normalized()
	var right := axis.cross(front)
	var center := pivot-axis*(.63*size)
	var breadth := size*.91
	v.prop("bell",center,Basis(right*breadth,-front*breadth,axis*size),Color("9b9261"),alpha)
	var loop_side := (right*.79+front*.61).normalized()
	v.prop("link",pivot-axis*(.104*size),Basis(loop_side*(.64*size),
		axis.cross(loop_side)*(.55*size),axis*(.43*size)),BRASS,alpha)
	var knot := pivot+axis*(.052*size)
	v.puff(knot,.37*size,Color("cc4a35"),alpha,6,.22+.07*sin(beat))
	for j in 2:
		var side := _side(j)
		var span := right*side
		var shoulder := knot+(span*.23+front*.065-axis*.055)*size
		var flutter := sin(beat-.72+j*.81)
		var end := knot+(span*(.43+.077*flutter)-axis*(.32+.072*side)+front*.09)*size
		var fringe := end+(span*.087+front*(.13*flutter)-axis*(.22+.11*side))*size
		v.ribbon(knot,shoulder,size*.087,ROSE,alpha,6,.12)
		v.ribbon(shoulder,end,size*.12,Color("aa3343"),alpha,6,.12)
		v.ribbon(end,fringe,size*.016,Color("c46957"),alpha*.83,6,.12)
	var throat := center+right*(.03*breadth)-axis*(.386*size)
	# 铃舌有惯性，过中线时碰唇再回摆。用同一拍子驱动铜唇反射和两股声弧。
	var strike := cos(beat)
	var knock := strike*pow(absf(strike),5.)
	var lag := swing+decay*(.66*strike-.13*knock)
	var drop := (UP-across*lag-near_side*.28).normalized()
	var tongue := throat-drop*(.29*size)
	v.cord(throat,tongue,size*.044,Color("963e2d"),alpha,.33)
	var face := drop.cross(right).normalized()
	v.prop("coin",tongue,Basis(face.cross(drop),face,drop).scaled(Vector3.ONE*(.18*size)),BRASS,alpha)
	var shine := absf(knock)*decay
	v.glow(tongue,.26*size,MILK,alpha*(.26+.64*shine),1.05)
	# 短反光贴住外翻的一段铜唇，沿着倾角左右移动，保留背光面的铜绿。
	var rim := center-axis*(.322*size)
	var previous := Vector3.ZERO
	for i in 4:
		var a := (i-1.5)*.39-.64*swing
		var mark := rim+(front*cos(a)+right*sin(a))*(.397*breadth)
		if i>0:v.ribbon(previous,mark,(.044 if i==2 else .014)*size,MILK,alpha*(.46+.52*shine),0,.5)
		previous=mark

# 大范围时每两节弧取一次地高，避免长弧在岸边和坡地上空悬或埋地。
func _song_wave(v, p:Vector3, radius:float, angle:float, age:float, q:float, alpha:float, studio:bool)->void:
	var lift := .077 if studio else .26
	var width := .145 if studio else .86
	var prev:Vector3 = v.ground(p+v.axis(angle)*radius,lift)
	var start_y := prev.y
	for i in 3:
		var a := angle+(.68*i)
		var edge:Vector3 = v.ground(p+v.axis(a+.68)*radius,lift)
		var mid:Vector3 = p+v.axis(a+.34)*radius
		mid.y = (start_y+edge.y)*.5+lift*.23*sin(3.*a+age*2.)
		if i<2:edge.y+=lift*.17*sin(3.*a+age*2.+1.)
		var body := sin(PI*(i+.25)/3.)
		var tail := sin(PI*(i+.75)/3.)
		v.ribbon(prev,mid,width*(.033+.967*body*body*body),Color("ce9fe1"),alpha*(.42+.56*body),4,q)
		v.ribbon(mid,edge,width*(.033+.967*tail*tail*tail),Color("ce9fe1"),alpha*(.42+.56*tail),4,q)
		prev = edge
		start_y = edge.y

func _song_lily(v,p:Vector3,radial:Vector3,scale_m:float,age:float,alpha:float,i:int,arrival:float)->void:
	var phase := age*1.72+i*1.87
	var across := UP.cross(radial)
	var elapsed := age*.62-arrival
	var pulse := .0
	if elapsed>.0:
		var t := fposmod(elapsed,.5)*2.
		pulse = sin(TAU*t)*_fade(t,.21)*exp(-.26*age)
	var nod := .082*sin(phase)+.06+.31*pulse
	var normal := UP*cos(nod)+radial*sin(nod)
	var at:Vector3 = v.ground(p,.025)
	var pad := at-radial*((.24-.069*pulse)*scale_m)+UP*((.058+.032*pulse)*scale_m)
	var frame := Basis(across,normal,across.cross(normal))
	v.prop("leaf",pad,Basis(across*2.13,UP*.54,radial*.91).scaled(Vector3.ONE*scale_m),JET,alpha)
	var flower := at+UP*((.206+.021*sin(phase)+.055*pulse)*scale_m)+radial*(.081*pulse*scale_m)
	v.prop("lotus",flower,frame.scaled(Vector3.ONE*scale_m),Color("f4bfdb"),alpha)
	v.glow(flower+normal*(.11*scale_m),.28*scale_m,Color("ffc879"),alpha*(.39+.34*absf(pulse)),.8)
	if elapsed<=.0:return
	# 每隔一次回响才翻出一瓣，先被托起，再受重落回水面随波滑开。
	var q := fposmod(elapsed,1.)
	var twist := TAU*q+i*1.37
	var drift := radial*(.71*q)+across*(.17*sin(twist)*sin(PI*q))
	var slide := minf(1.,q/.73)
	var end:Vector3 = v.ground(at+drift*scale_m,.054)
	var falling := end+UP*((.18*(1.-slide)+2.16*slide*(1.-slide))*scale_m)
	var stem := radial.rotated(UP,twist*.76)
	var edge := UP.cross(stem)
	var pitch := (.8*sin(twist*2.)-.28)*(1.-smoothstep(.51,.76,q))
	var petal := Basis(edge*.61,UP*cos(pitch)-stem*sin(pitch),stem*cos(pitch)+UP*sin(pitch))
	v.prop("petal",falling,petal.scaled(Vector3.ONE*(.32*scale_m)),LILAC,alpha*smoothstep(.0,.11,q)*_fade(q,.71))

func _lullaby(v,e,u:float)->void:
	var studio:bool = e.studio
	var d:Vector3 = STAGE_RIGHT if studio else e.dir
	var s:Vector3 = STAGE_NEAR if studio else e.side
	if e.phase=="cast":
		var hand:Vector3 = e.left
		var tie := hand+d*(.18+.31*u)+UP*(.09+.21*u)
		v.cord(hand,tie,.045,ROSE,.78+.22*u,.21)
		_song_bell(v,tie,d,s,.56 if studio else .73,(u-1.)*.39,.56+.44*u)
		return
	if e.phase!="release":return
	var p:Vector3 = e.origin if studio else e.target
	var r:float = 1.87 if studio else maxf(1.,e.r)
	var age:float = e.age
	var alpha := _fade(u,.83)
	# 悬点偏到目标后侧，声弧仍以施法落点为心。人物志改用台面右侧。
	var pivot := p+d*1.37-s*(.24 if studio else .72)+UP*((2.45 if studio else 4.25)+.066*cos(age*2.16))
	_song_bell(v,pivot,d,s,1.05 if studio else 1.52,age,alpha)
	if not studio:
		# 收铃时把最后一圈未散的水纹压回法术半径。
		var fall := smoothstep(.77, .97, u)
		if fall > .0 and fall < 1.:
			var width := minf(.67, .11 * r)
			v.tides.surge(p, (r-width) * (1.-.18*fall), width, .17*(1.-fall), age, e.seed, CLEAR, .46*sin(fall*PI))
			v.used += 1
	for j in 2:
		var beat := age*.62-.5*j
		if beat<.0:continue
		var q := fposmod(beat,1.)
		var radius := r*(.073+.91*q)
		var wash := alpha*sin(PI*q)
		if wash<.006:continue
		for i in 2:
			_song_wave(v,p,radius,.43+i*PI+u*1.39+j*.52,age,q,wash,studio)
	for i in 5:
		var a := i*TAU/5.+.48
		var radial:Vector3 = v.axis(a)
		var point := p+radial*r*(.42+.31*(i%2))
		var size := 1.38+.13*sin(i*2.37)
		if studio:
			a=PI*.5+i*TAU/5.
			radial=STAGE_RIGHT*cos(a)+STAGE_NEAR*sin(a)
			point=p+radial*1.53
			size*=.43
		var arrival := clampf((p.distance_to(point)/r-.073)/.91,.0,1.)
		_song_lily(v,point,radial,size,age,alpha,i,arrival)

# 阮小五 · 泥、刃、断苇、榴花，不给步法叠加幻身。
func _pudao(v, grip:Vector3, aim:Vector3, roll:float, alpha:float, length_m:float)->Vector3:
	var z := aim.normalized()
	var center := grip+z*length_m*.31
	var crosscut := UP.cross(z).normalized().rotated(z,roll)
	var tip := center+z*length_m*.47-crosscut*length_m*.054
	v.item("dao",center,z,length_m,IRON,alpha*.39,roll)
	v.ribbon(grip,tip,.25,IRON,alpha*.66,0,.46)
	v.line(center-z*length_m*.17+crosscut*.053,tip,.044,MILK,alpha*.91,.86)
	return tip

func _low_cut(v,e,u:float)->void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var hand:Vector3 = e.hand
	var p:Vector3 = e.origin
	if e.phase=="cast":
		var ready := -s*.81-d*.39*u-UP*(.06+.27*u)
		var edge := _pudao(v,hand,ready,PI-.11,.47+.45*u,1.87)
		v.ribbon(edge,edge+d*.54,.17,STRAW,u*.69,0,u)
		v.puff(p-s*.44+UP*.12,.51,LOAM,.43*u,1,u)
		return
	if e.phase!="release":return
	var alpha := _fade(u,.53)
	var t := _out(u*2.72)
	var a := -1.93+3.89*t-.39*smoothstep(.52,.96,u)
	var reach := d*cos(a)+s*sin(a)-UP*(.29+.15*t)
	var tip := _pudao(v,hand,reach,PI-.11,alpha,1.87)
	var radius:float = minf(e.r,.54+hand.distance_to(tip)*.83)
	var prev := tip
	var cut := _fade(u*1.81,.36)
	if cut>.01:
		for j in 8:
			var f := (j+1.)*.125
			var trail := a-2.26*f*minf(1.,t+.09)
			var at := p+(d*cos(trail)+s*sin(trail))*radius+UP*(.37+.27*f)
			v.ribbon(prev,at,.51-.26*f,IRON,cut*(1.-f*.64),0,u)
			if j<5:v.ribbon(prev-UP*.11,at-UP*.11,.22,BRASS,cut*(.87-.49*f),4,u)
			prev = at
	# 反解刀锋到各丛芦苇的时刻。未切到的上半截保持竖立；切断后留根。
	for i in 4:
		var x := 1.51+.13*(i%2)
		var z := (i-1.5)*.72
		var foot:Vector3 = v.ground(p+d*x+s*z,.043)
		var hit := (1.-pow(1.-(atan2(z,x)+1.93)/3.89,1./3.))/2.72
		var q := (u-hit)/(.79+.028*(i%2))
		var lean := (UP+d*(.24+.16*i)).normalized()
		var stump := foot+lean*.23
		var crown := foot+lean*.74
		v.item("reed",stump,lean,.72,STRAW,alpha,i)
		if q<=.0:
			v.item("reed",crown,lean,1.03,STRAW,1.,i)
			continue
		if q>=1.:continue
		var fling := (s*x-d*z).normalized()
		var end:Vector3 = v.ground(foot+fling*(1.26+.19*cos(i*2.14)),.069)
		var turn := q*(1.38-.38*q)
		var angle := turn*1.5*PI
		var axis := lean*cos(angle)+fling*sin(angle)
		var torn := crown.lerp(end,q)+UP*(1.36*q*(1.-q))
		torn.y+=absf(axis.y)*.33*smoothstep(.49,.96,q)
		v.item("reed",torn,axis,1.03,STRAW,_fade(q,.69),i+turn*3.47)
		var path := foot.lerp(end,minf(q*1.58,1.))
		v.ribbon(foot,path,.43,LOAM,.74*_fade(q,.36),1,q)
		if i%2==0:_flung(v,"chunk",foot,end,.37,q,.16,LOAM,6.4)

# 从肩外向近脚带刀。真实朴刀随手收回，只画刃尖切下的水迹。
func _mud_chop(v,e,u:float)->void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var hand:Vector3 = e.hand
	var tip := hand+d*1.01-s*.71+UP*.35
	if e.phase=="cast":
		var grip := hand.lerp(tip,.43)
		var press := _out(u)
		v.ribbon(grip,grip.lerp(tip,press),.166,IRON,.89*press,0,u)
		v.line(tip,tip+UP*(.18*u)-s*(.16*u),.064,CLEAR,.97*press)
		v.ribbon(e.left,hand,.11,RUST,.58*u,6,u)
		return
	if e.phase!="release":return
	var p:Vector3 = e.origin
	var cut:Vector3 = v.ground(p+d*1.04+s*.72,.091)
	var start:Vector3 = v.ground(p+d*1.54-s*.24,.068)
	var alpha := _fade(u,.45)
	var drive := _out(.09+u*4.45)
	var tail := smoothstep(.118,.58,u)
	var sharp := _fade(u*1.74,.32)
	var prev := tip
	if sharp>.01:
		# 击中后施术者可以移动。刃痕跟随持刀动作的高度，落点仍在原地。
		tip += p-e.pos
		for j in 7:
			var f := lerpf(tail,drive,j/6.)
			var at := tip.lerp(cut,f)+(d*.42+UP*.11)*sin(f*PI)
			if j>0:
				v.ribbon(prev,at,.137+.24*f,IRON.lerp(CLEAR,f),sharp*(.54+.43*f),0,u)
				v.ribbon(prev+d*.084,at+d*.084,.12+.27*f,JET,.81*sharp,2,u)
			prev = at
	var wet := smoothstep(.018,.15,u)*alpha
	var split := start.lerp(cut,.58)+d*.17
	v.ribbon(start,split,.29,LOAM,.84*wet,4,u)
	v.ribbon(split,cut,.36,LOAM,.9*wet,4,u)
	var curl := sin(PI*clampf(u*1.14,.0,1.))
	var lip := split+(d*.23+s*.12+UP*.39)*curl
	var end := cut+(s*.37+UP*.14)*curl
	v.ribbon(start+UP*.04,lip,.38,CLEAR,.88*wet,2,u)
	v.ribbon(lip,end,.49,JET,.96*wet,2,u)
	v.puff(lip,.54,CLEAR,.78*wet,2,u)
	_chop_flecks(v,start,cut,d,s,u,1.)

# 切口从刀根扫向刃尖。较重的湿泥先贴地滚停，亮水滴越过泥团后落回切面外。
func _chop_flecks(v,start:Vector3,cut:Vector3,d:Vector3,s:Vector3,u:float,k:float)->void:
	for j in 4:
		var q := (u-.062-.026*j)/(.72+.043*j)
		if q<=.0 or q>=1.:continue
		var at := start.lerp(cut,(j+.45)*.25)
		var fling := (s*(.53+.19*j)+d*(.72-.26*j)).normalized()
		var mud:Vector3 = v.ground(at+fling*(.56+.093*j)*k,.085*k)
		_flung(v,"chunk",at,mud,(.33+.12*(j%3))*k,q*1.16,(.27-.018*j)*k,LOAM,7.48*_side(j))
		var end:Vector3 = v.ground(at+fling*(.96+.114*j)*k,.042*k)
		_spindrift(v,at,end,(.84-.116*j)*k,q,(.102-.012*j)*k,FOAM if j%2 else CLEAR)
		if j%2==0:_spindrift(v,at,mud,.49*k,q*1.1,.049*k,CLEAR)

func _close_chop(v,e,u:float)->void:
	if not e.studio:
		_mud_chop(v,e,u)
		return
	var p:Vector3 = e.origin
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var hand:Vector3 = e.hand
	if e.phase=="cast":
		var raised := (d*(.56-.67*u)+UP*(.28+u)+s*.31).normalized()
		var tip := _pudao(v,hand,raised,-PI*.5,.54+.46*u,1.77)
		v.line(tip-UP*.36,tip,.056,BRASS,.73*u)
		v.ribbon(e.left,hand,.11,RUST,.58*u,6,u)
		return
	if e.phase!="release":return
	var alpha := _fade(u,.49)
	var drive := _out(5.5*u)
	var spring := sin(maxf(0.,u-.19)*11.)*exp(-3.7*u)
	var a := .86-1.54*drive+.34*spring+.56*smoothstep(.56,.97,u)
	var blade := (d*cos(a)+UP*sin(a)+s*(.3-.49*drive)).normalized()
	var edge := _pudao(v,hand,blade,-PI*.5,alpha,1.77)
	var strike:Vector3 = v.ground(p+d*1.36-s*.17,.08)
	var trail := _fade(u*1.88,.34)
	var prev := edge
	for j in 6:
		var f := (j+1.)/6.
		var turn := a+f*(.49+1.13*drive)
		var at := hand+(d*cos(turn)+UP*sin(turn))*(1.36-.19*f)+s*(.53*f-.16)
		v.ribbon(prev,at,.59-.21*f,IRON,trail*(.94-.34*f),0,u)
		if j<4:v.ribbon(prev+s*.13,at+s*.13,.27,RUST,trail*.77,4,u)
		prev = at
	var press := smoothstep(.03,.127,u)
	var root:Vector3 = v.ground(strike-d*.37,.08)
	var end:Vector3 = v.ground(strike+d*.41,.08)
	v.ribbon(root,end,.21,RUST,press*.86*alpha,4,u)
	v.puff(strike+UP*(.17*press),.89,LOAM,.91*alpha*press,1,u)
	_chop_flecks(v,root,end,d,s,u,.88)

func _sidestep(v,e,u:float)->void:
	if e.phase!="passive":return
	var d:Vector3 = STAGE_NEAR if e.studio else e.dir
	var s:Vector3 = -STAGE_RIGHT if e.studio else e.side
	var p:Vector3 = e.pos
	var scale_m := .53 if e.studio else 1.
	if e.trigger == "evade":
		# 闪避只在原地留一条被掀开的衣襟和两枚扣绳，不暗示伤害。
		var collar:Vector3 = e.origin + UP * 1.41 - s * (.47 * _out(u * 2.6))
		var hem:Vector3 = e.origin + UP * (.76 + .29 * sin(PI * u)) - s * (.46 + .81 * u)
		v.ribbon(collar, hem, .17, RUST, _fade(u,.22), 6, u)
		v.cord(collar, hem + d * .23, .051, STRAW, .88 * _fade(u,.19), u)
		v.cord(collar, hem - d * .16, .037, STRAW, .71 * _fade(u,.18), u)
	for i in 2:
		var t := (u-.24*i)/.727
		if t<=0. or t>=1.:continue
		# 扬起的泥沙留在踏脚处。水线附近只溅湿痕，台面保留步法里的干尘。
		var foot:Vector3 = v.ground(e.origin+s*_side(i)*.21+d*(.14-.28*i))
		var wet := .0 if e.studio else 1.-smoothstep(.019,.146,foot.y)
		foot.y+=.053
		var slide := _out(t*1.36)
		var scuff:Vector3 = v.ground(foot+(-s*(.15+.96*slide)+d*(.136*sin(PI*slide)))*scale_m,.054)
		var alpha := _fade(t,.42)
		v.ribbon(foot,scuff,.27*scale_m,LOAM.lerp(JET,wet),.81*alpha,2 if wet>.49 else 1,t)
		var end:Vector3 = v.ground(foot+(-s*.81+d*_side(i)*.27)*scale_m,.042)
		if wet>.65:
			_spindrift(v,foot,end,.27*scale_m,t,.063,CLEAR,.86)
		else:
			v.puff(scuff+UP*(.17*t*scale_m),(.49+.29*t)*scale_m,STRAW.lerp(LOAM,wet),(.57-.38*wet)*alpha,1,t)
			_flung(v,"stone",foot,end,.19*scale_m,t,.105*scale_m,LOAM,5.11-i)
	var start := p+s*.17-d*.11+UP*1.68
	var drift := -s*(.97*u)-d*(.44*sin(PI*u))
	var petal := start+drift*scale_m+UP*(.49*u-.92*u*u+.067*sin(u*TAU))
	var spin := 6.8*u+.59*sin(PI*u)
	var stem := (d+UP*(.73*sin(spin))-s*.34).normalized()
	var alpha := _fade(u,.65)
	v.ribbon(petal+stem*.19,petal,.099,ROSE,.56*alpha,6,u)
	v.item("petal",petal,stem,.33*scale_m,ROSE,alpha,spin)

func _heavy_grip(v,e,u:float)->void:
	if e.phase!="passive":return
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var hand:Vector3 = e.hand
	var press := smoothstep(.03,.304,u)
	var settle := smoothstep(.47,.94,u)
	var lag := maxf(.0,u-.304)
	var recoil := sin(lag*34.)*exp(-8.6*lag)
	var blade := (d*.91-s*(.23-.19*press)+UP*(.67-.53*press+.16*settle+.13*recoil)).normalized()
	var roll := -1.09+.32*press+.093*recoil
	var edge := UP.cross(blade).normalized().rotated(blade,roll)
	var alpha := _fade(u,.58)
	var tip := _pudao(v,hand,blade,roll,alpha,1.86)
	if e.trigger == "crit":
		var strike:Vector3 = e.target + UP * e.aim_height
		Impact.cut(v, strike, s * .38 - UP, u, MILK, BRASS)
		Impact.chip(v, strike, d * .71 - s * .43, u, "scale", .27, IRON)
	# 厚背先压下，震颤由刃根传到刀尖。反光只占三分之一的刃长。
	var q := smoothstep(.149,.628,u)
	var at := hand.lerp(tip,q)-edge*(.087*sin(PI*q))
	var shine := sin(PI*q)
	v.ribbon(hand.lerp(tip,maxf(.0,q-.32)),at,.127,BRASS,.92*shine,0,q)
	v.line(at-edge*.067,at+edge*.086,.038,MILK,.83*shine,.96)
	v.puff(at,.25,HOT,.61*shine,0,u)
	v.ribbon(e.left,hand,.079,RUST,.68*alpha,6,u)

# 阮小七 · 由前手限位，红缨对枪杆的反向摆动显示速度。
func _shaft(v, grip:Vector3, aim:Vector3, length_m:float, lag:Vector3, alpha:float, t:float)->Vector3:
	var z := aim.normalized()
	var mid := grip+z*length_m*.261
	var root := mid+z*length_m*.267
	var tip := mid+z*length_m*.496
	var back := root-z*length_m*.12+lag
	v.item("spear",mid,z,length_m,BRASS,alpha*.43,.11)
	v.ribbon(grip,tip,.22,BRASS,alpha*.76,0,t)
	v.line(root,tip,.052,MILK,.73*alpha,1.04)
	v.ribbon(root,back,.21,ROSE,.89*alpha,6,t)
	v.ribbon(root,back+z.cross(UP)*.23-UP*.16,.14,ROSE,alpha*.68,6,t)
	return tip

func _level_thrust(v,e,u:float)->void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var hand:Vector3 = e.hand
	if e.phase=="cast":
		var grip := hand-d*.51*u
		var end_tip := _shaft(v,grip,d+UP*(.37-.29*u),2.44,d*.17-UP*.21,.55+.45*u,u)
		v.line(end_tip,end_tip+d*.31,.056,MILK,u)
		return
	if e.phase!="release":return
	var t := _out(6.43*u)
	var draw_back := smoothstep(.34,.88,u)
	var grip := hand+d*(-.47+.72*t-.46*draw_back)
	var bend := .08-.094*t+.19*draw_back
	var alpha := _fade(u,.56)
	# 红缨先沿枪杆滞后，枪尖骤停时越过缨座，再跟着回抽反摆。
	var whip := maxf(.0,u-.137)
	var whip_lag := sin(whip*24.)*exp(-5.91*whip)
	var lag := d*(.17-.58*t+.71*draw_back+.44*whip_lag)+s*(.163*whip_lag)-UP*(.21-.08*t)
	var puncture:Vector3 = v.ground(e.origin+d*minf(e.r*.89,2.24),1.12)
	# 近身是范围判定。只取枪杆正前方的撞点微调手腕，不让后方敌人反拧枪身。
	var axis := d + UP * bend
	var best := .73
	if not e.studio:
		for i in mini(e.points.size(), Impact.LIMIT):
			var candidate:Vector3 = e.points[i] + UP * Impact.height(e, i)
			var approach:Vector3 = candidate - e.origin - UP * 1.12
			var align := approach.normalized().dot(d)
			if align > best:
				best = align
				puncture = candidate
		if best > .73 and grip.direction_to(puncture).dot(d) > .4:
			var press := t * _fade(u / .52, .49)
			axis = axis.lerp(grip.direction_to(puncture), press)
			grip += axis * clampf(grip.distance_to(puncture) - 1.847, -.16, .21) * press
	var tip := _shaft(v,grip,axis,2.44,lag,alpha,u)
	v.ribbon(tip-d*(.28+1.34*t),tip,.31,IRON,.92*_fade(u*1.78,.23),0,u)
	v.line(tip-d*.82,tip+d*.23,.071,FOAM,.83*_fade(u,.27),1.13)
	var hit := (u-.098)/.87
	if hit<=.0 or hit>=1.:return
	for i in 2:
		var wing := s*_side(i)
		var part := puncture+wing*(.08+.74*_out(hit*2.62))-d*.26
		v.ribbon(puncture,part,.17,CLEAR,.79*_fade(hit*1.77,.21),2,hit)
		for j in 3:
			var q := (hit-.061*j-.027*i)*(.99+.14*(2-j))
			if q<=.0 or q>=1.:continue
			var end:Vector3 = v.ground(puncture+wing*(.35+.21*j)+d*(.86-.27*j),.043)
			_spindrift(v,puncture,end,.19+.097*j,q,.077-.011*j,FOAM)

func _change_grip(v,e,u:float)->void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var hand:Vector3 = e.hand
	if e.phase=="cast":
		var lift := smoothstep(.03,.95,u)
		var aim := d*(1.-lift*.62)+UP*(.26+.68*lift)
		var tip := _shaft(v,hand,aim,2.41,-s*lift*.21-UP*.14,.37+.61*u,u)
		v.ribbon(tip-aim*.43,tip,.103,BRASS,.61*u,0,u)
		return
	if e.phase!="release":return
	# 第一把前手送枪，第二把后手追握。枪头减速后红缨才折回。
	var first := smoothstep(.0,.221,u)-smoothstep(.22,.47,u)
	var second := smoothstep(.376,.559,u)-smoothstep(.571,.887,u)
	var drive := first+.78*second
	var twist := first-.87*second
	var rebound := sin(19.2*u)*exp(-1.92*u)
	var grip:Vector3 = hand.lerp(e.left,.29*drive+.14*first)
	var axis := (d*(.38+.41*drive)+UP*(.94-.21*drive)+s*(.26*twist)).normalized()
	var alpha := _fade(u,.66)
	var lag := -s*(.21+.32*rebound-.19*second)-d*(.24*drive+.26*rebound)-UP*(.14+.12*drive)
	var tip := _shaft(v,grip,axis,2.41,lag,alpha,u)
	var q := clampf(u/.38 if u<.38 else (u-.38)/.46,.0,1.)
	var glint := grip.lerp(tip,_out(q*1.12))
	var flash := sin(q*PI)*alpha
	v.line(glint,glint-axis*.31,.052,BRASS,.94*flash,.98)
	v.glow(glint,.21,MILK,.78*flash,.91)
	v.ribbon(hand,grip+axis*(.19+.13*drive),.105,ROSE,alpha*.76,6,q)
	v.ribbon(e.left,grip,.069,RUST,alpha*.63,6,q)

# 肩绳略向前后错开。绳结处一上一下压住绳头，草叶从结眼向两侧散开。
func _corded_ribs(v,e,u:float)->void:
	if e.phase!="passive":return
	var d:Vector3 = e.dir
	var p:Vector3 = e.pos
	var alpha := _fade(u,.63)
	if e.trigger == "stance" and not e.studio:
		# 常驻筋骨只留贴肋呼吸，不让两侧苇叶反复长出遮挡兵器。
		for i in 2:
			var brace:Vector3 = e.side * _side(i)
			var lock := p + brace * (.32 + .057 * sin(PI*u)) + UP * 1.21
			v.cord(p - brace * .32 + UP * .86 + d * .23, lock + d * .19, .081, STRAW, alpha, u)
			v.line(lock + d * .19, lock + d * .34 + UP * .12, .053, MILK, sin(PI*u))
		return
	var length_m := .74 if e.studio else 1.
	for i in 2:
		var k := _side(i)
		var side:Vector3 = e.side*k
		var pull := smoothstep(.031*i,.34+.041*i,u)
		var fold := sin(PI*pull)
		var settle := maxf(.0,u-.31-.041*i)
		var swing := .16*sin(21.*settle)*exp(-4.7*settle)
		var knot := p+side*(.41+.14*fold)-d*k*.124+UP*(.87+.44*pull+.061*swing)
		var waist := p-side*.28+d*.11+UP*.74
		var rib := p+d*(.46-.14*pull)+UP*(.76+.28*pull)
		v.cord(waist,rib,.089,STRAW,.97*alpha,pull)
		v.cord(rib,knot,.092,STRAW,.97*alpha,pull)
		var along := (d*k-UP*.41)*(.201+.076*fold)*length_m
		var last := knot+side*.043
		for j in 8:
			var a := TAU*(j+1.)/8.
			var eye := knot+along*sin(a)+UP*(.114*length_m*sin(2.*a))+side*(.043*cos(a))
			v.cord(last,eye,.071,Color("ddbb79") if j<4 else STRAW,alpha,pull)
			last = eye
		var release := smoothstep(.16,.53,u-.048*i)
		var stalk := (side*.52-d*k*.41+UP*(.13+.87*release+swing)).normalized()
		v.item("reed",knot+stalk*(.29*length_m),stalk,.71*length_m,STRAW,.87*alpha,k*.35)
		for j in 2:
			var rise := -.41+.66*release+.52*j+swing
			var leaf := (side*(.41+.29*j)-d*k*(.91-.68*j)+UP*rise).normalized()
			var span := (.49+.17*release-.097*j)*(.81+.19*pull)*length_m
			v.item("leaf",knot+leaf*(span*.45),leaf,span,Color("88ad72"),alpha,k*(.52-.84*j+swing))

func _stake(v,e,u:float)->void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var hand:Vector3 = e.hand
	var p:Vector3 = e.origin
	if e.phase=="cast":
		var aim := (d+UP*(.81-.99*u)+s*.18*(1.-u)).normalized()
		var tip := _shaft(v,hand-d*.54*u,aim,2.87,d*.16*u-UP*.17,.62+.38*u,u)
		v.ribbon(tip-UP*(.52*u),tip,.19,BRASS,u,0,u)
		v.puff(p-d*.45+UP*.16,.72,LOAM,.41*u,1,u)
		return
	if e.phase!="release":return
	var impact := .104
	var t := _out(u/impact)
	var retrieve := smoothstep(.55,.94,u)
	var at:Vector3 = v.ground(p+d*minf(2.23,e.r*.84),.073)
	var after := maxf(.0,u-impact)
	var flex := sin(after*39.)*exp(-6.72*after)
	# 定住的是枪尖，杆身与缨尾在冲击后沿法向回振。拔枪时才离开落点。
	var tip := at-d*(.76*(1.-t)+.66*retrieve)+UP*(.71*(1.-t)+.88*retrieve)
	var axis := (tip-hand+s*.29*flex+UP*.14*flex).normalized()
	var alpha := _fade(u,.76)
	var lag := d*(.16-.64*t+.78*retrieve)-UP*.14+s*.44*flex
	_shaft(v,tip-axis*(2.88*.757),axis,2.88,lag,alpha,u)
	v.ribbon(hand+d*.19,tip,.51,BRASS,_fade(u*2.23,.28),0,u)
	if u<impact:return
	var q := after/(1.-impact)
	var rush := _out(q*3.51)
	v.puff(at+UP*.104,.86,LOAM,.92*_fade(q*2.12,.3),1,q)
	v.glow(at,.42,MILK,.82*_fade(q*5.91,.12),1.13)
	for i in 2:
		var wing := s*_side(i)
		var skid:Vector3 = v.ground(at+(wing*(1.18+.23*i)-d*.67)*rush,.049)
		v.ribbon(at,skid,.51,LOAM,.82*alpha,4,q)
		v.line(at,skid+UP*.085,.054,STRAW,.73*_fade(q,.25),.76)
		v.puff(skid,(.71+.42*rush),LOAM,.69*alpha,1,q)
		for j in 4:
			var age := (q-.021*j-.011*i)*(1.+.081*j)
			if age<=.0 or age>=1.:continue
			var drift := (wing+d*(j*.49-.97)).normalized()
			var splinter := j%2==0
			var size := .93-.157*j if splinter else .317-.046*j
			var end:Vector3 = v.ground(at+drift*(1.13+j*.29),(.076 if splinter else .085))
			var height := (.71+.21*j) if splinter else (.37+.083*j)
			_flung(v,"bamboo" if splinter else "chunk",at,end,height,age if splinter else age*1.26,size,STRAW if splinter else LOAM,7.14*_side(i))
			if splinter:_spindrift(v,at,end,height*.62,age*1.31,.063,CLEAR)

# 童威 · 双角长须的出洞蛟、纸符、吞噬与断丝。
func _breach(v,e,u:float)->void:
	if e.studio:
		_stage_dragon(v,e,u)
		return
	var p:Vector3 = e.target
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var r:float = e.r
	if e.phase=="cast":
		var chin := p-d*(1.61-u*.81)+UP*.14
		for i in 2:
			var side := s*_side(i)
			var a := chin+side*(.32+.23*u)
			v.ribbon(a-d*1.64,a,.49,DEEP,.73*u,2,u)
			v.item("scale",a,(d+UP*u).normalized(),.57,JADE,.48+.46*u)
			v.glow(a+UP*.18,.19,BRASS,u)
		return
	if e.phase!="release":return
	var rise := _out(2.3*u)
	var dive := smoothstep(.39,1.,u)
	var alpha := _fade(u,.63)
	var aim := (d*(.31+.87*rise)+UP*(1.-1.82*dive)).normalized()
	var snout := p+d*(-.36+2.28*rise+1.03*dive)+UP*(.66+3.29*(rise-dive))
	var brow := snout-aim*.93
	var nape := brow-aim*.91+UP*.19
	var last := nape
	for j in 8:
		var f := (j+1.)*.125
		var at := nape.lerp(p-d*1.63+UP*.16,f)
		at += s*sin(1.43*PI*f+u*5.86)*sin(PI*f)*.73-d*sin(PI*f)*1.41
		var tangent := (last-at).normalized()
		v.ribbon(last,at,1.66-.68*f,DEEP,.96*alpha,4,u)
		v.item("scale",at.lerp(last,.51)+UP*.24,tangent,1.16-.42*f,JADE,.92*alpha,-.39+.62*f)
		if j%2==0:v.ribbon(last+UP*.31,at+UP*.34,.47,CLEAR,.74*alpha,2,u)
		last = at
	v.ribbon(nape,brow,1.42,JET,.96*alpha,1,u)
	v.ribbon(brow,snout,1.09,CLEAR,.91*alpha,4,u)
	v.puff(brow,1.28,JADE,alpha*.72,1,u)
	v.item("scale",brow+UP*.21,aim,1.21,JADE,alpha)
	for i in 2:
		var flank := s*_side(i)
		var eye := brow+flank*.43+UP*.13
		var horn := (-d*.71+UP*.72+flank*.42).normalized()
		v.glow(eye,.42,HOT,alpha,1.31)
		v.item("dagger",eye+horn*.47,horn,1.47,BRASS,alpha,_side(i)*.47)
		var lip := snout+flank*.19
		var prev := lip
		for j in 4:
			var f := (j+1.)*.25
			var whisker := lip+flank*(.97*sin(2.16*f))-d*(1.69*f*f)+UP*(.27*sin(4.7*f)-.42*f)
			v.ribbon(prev,whisker,.146-.063*f,MILK,.87*alpha,6,u)
			prev = whisker
		var foot := p-d*.71+flank*(.44+.12*r*rise)+UP*.18
		var surge := p+flank*r*(.31+.39*rise)+d*.97+UP*.12
		_curl(v,foot,surge,flank,1.31-.62*dive,u,alpha)
		_spray(v,foot,flank,r*.49,2.11,u,3)

# 蛟在持刀手对侧出水，昂首时露出双角、金瞳和下颚，身段沿外肩盘成一道弯。
func _stage_dragon(v,e,u:float)->void:
	var p:Vector3 = e.origin+STAGE_RIGHT*.98-STAGE_NEAR*.27
	var near_axis := (STAGE_NEAR*.94-STAGE_RIGHT*.34).normalized()
	var side := UP.cross(near_axis)
	var cast:bool = e.phase=="cast"
	if not cast and e.phase!="release":return
	var rise := .0 if cast else _out(2.3*u)
	var dive := .0 if cast else smoothstep(.39,1.,u)
	var alpha := .38+.62*u if cast else _fade(u,.63)
	var swell := rise-dive
	v.tides.eddy(p,near_axis,.47+.16*swell,.08+.13*swell,false,e.age,e.seed*TAU,Color("287f86"),.88*alpha)
	v.used += 1
	if cast:
		for i in 2:
			var end := p+side*_side(i)*(.29-.12*u)+UP*(.13+.19*u)
			var tail := end-near_axis*(.39+.24*u)
			v.ribbon(tail,end,.17,DEEP,.76*u,2,u)
			v.item("scale",end,(near_axis+UP*u).normalized(),.236,JADE,alpha)
			v.glow(end+UP*.086,.112,BRASS,u)
		return
	var brow := p+STAGE_RIGHT*(.04+.13*swell)+near_axis*(.067+.19*rise+.26*dive)+UP*(.36+1.52*swell)
	var aim := (near_axis+UP*(.84-.93*rise-1.05*dive)).normalized()
	var snout := brow+aim*.39
	var nape := brow-aim*.27-UP*(.12+.067*rise)
	var last := nape
	for j in 8:
		var f := (j+1.)*.125
		var bend := sin(PI*f)*swell
		var at := nape.lerp(p-STAGE_RIGHT*.33+UP*.085,f)
		at += STAGE_RIGHT*(.31*sin(1.83*PI*f+u*2.97)*bend)-STAGE_NEAR*(.34*bend)
		var tangent := (last-at).normalized()
		var ridge := STAGE_RIGHT*(.09+.034*cos(f*4.72))+UP*.041
		v.ribbon(last,at,.54-.26*f,DEEP,.95*alpha,4,u)
		v.ribbon(last+ridge,at+ridge,.23-.13*f,CLEAR,.74*alpha,2,u)
		v.item("scale",at.lerp(last,.51)+ridge,tangent,.36-.16*f,JADE,.91*alpha,-.43+.83*f)
		last=at
	v.ribbon(nape,brow,.49,JET,.96*alpha,1,u)
	v.ribbon(brow,snout,.32,CLEAR,.89*alpha,4,u)
	v.puff(brow,.51,JADE,.72*alpha,1,u)
	v.item("scale",brow+UP*.069,aim,.43,JADE,alpha)
	var jaw := snout-UP*(.07+.077*swell)-aim*.033
	v.ribbon(brow-UP*.077,jaw,.15,DEEP,alpha,4,u)
	for i in 2:
		var flank := side*_side(i)
		var eye := brow+flank*.133+UP*.047+aim*.094
		var horn := (-near_axis*.43+UP*.86+flank*.41).normalized()
		var root := eye-aim*.109+UP*.035
		v.item("dagger",root+horn*.191,horn,.48,BRASS,alpha,_side(i)*.47)
		v.line(brow+flank*.06+UP*.117,root+flank*.091,.052,JADE,alpha)
		v.glow(eye,.166,HOT,alpha,1.33)
		var lip := snout+flank*.066
		v.line(lip-aim*.047,lip-aim*.047-UP*(.06+.028*swell),.023,MILK,alpha)
		var prev := lip
		for j in 5:
			var f := (j+1.)*.2
			var whisker := lip+flank*(.34*sin(2.16*f))-near_axis*(.54*f*f)
			whisker += UP*(.11*sin(4.7*f+.46*u)-.18*f)
			v.ribbon(prev,whisker,.048-.024*f,MILK,.9*alpha,6,u)
			prev=whisker
		var foot := p+flank*.21+UP*.087
		var surge := p+flank*(.29+.15*rise)+near_axis*.38+UP*.06
		_curl(v,foot,surge,flank,.39-.19*dive,u,alpha)
		_spray(v,foot,flank,.29,.83,u,3,CLEAR,.89,.42)

func _muzzle(v,e,u:float)->void:
	var p:Vector3 = e.target
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var focus := p+UP*1.51
	if e.phase=="cast":
		for i in 2:
			var start:Vector3 = e.hand if i==0 else e.left
			var flank := s*_side(i)
			var slip := start.lerp(focus+flank*1.23,u*u)+UP*sin(PI*u)
			v.item("paper",slip,(UP+flank*(1.-u)).normalized(),.82,LILAC,.72+.26*u,u*2.71)
			v.ribbon(start,slip,.21,SHADE,.71*u,4,u)
		return
	if e.phase!="release":return
	var t := _out(u*2.79)
	var alpha := _fade(u,.68)
	var r:float = e.r
	for i in 4:
		var a := i*PI*.5+u*2.68
		var far:Vector3 = v.ground(p+v.axis(a)*r*(.92-.54*t),.21)
		var near:Vector3 = focus+v.axis(a+.87)*(.47+.49*(1.-t))
		var bend:Vector3 = far.lerp(near,.42)+v.axis(a+1.68)*.53
		v.ribbon(far,bend,.59,SHADE,alpha*.83,4,u)
		v.ribbon(bend,near,.64,LILAC,alpha*.84,4,u)
		v.puff(far,.96,LILAC,.58*alpha,4,u)
		v.item("paper",near,(UP+s*_side(i)*.71).normalized(),.88,LILAC,alpha,a)
	for i in 2:
		var flank := s*_side(i)
		var a := focus+flank*(1.23-.62*t)+UP*.31+d*.24
		var b := focus-flank*(1.23-.62*t)-UP*.32+d*.24
		v.ribbon(a,b,.29,SHADE,.95*alpha,6,u)
		v.line(a,b,.086,BRASS,.91*alpha,.96)
	v.item("seal",focus+d*.35,UP,.47,BRASS,alpha,PI*.25)
	v.puff(focus,.91,LILAC,.46*_fade(u,.28),4,u)

func _consume(v,e,u:float)->void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var center:Vector3 = e.hand.lerp(e.left,.37)+d*.31
	if e.phase=="cast":
		for i in 2:
			var side := s*_side(i)
			var tooth := center+side*.52+UP*(.12+.19*u)
			v.item("hook",tooth,(UP+side*.58).normalized(),.79,IRON,.42+.56*u,i*PI)
			v.ribbon(tooth,center,.24,ROSE,.68*u,4,u)
		return
	if e.phase!="release":return
	var alpha := _fade(u,.61)
	var close := _out(2.07*u)
	var latch := maxf(.0, u - .36)
	var rebound := sin(31. * latch) * exp(-9. * latch)
	for i in 2:
		var side := s*_side(i)
		var tilt := (UP+side*(.58-1.31*close+.29*rebound)).normalized()
		var tooth := center+side*(.52-.16*close+.063*rebound)+UP*(.31-.18*close)
		v.item("hook",tooth,tilt,lerpf(.79,1.24,close),IRON,alpha,i*PI)
		var last := center
		for j in 5:
			var f := (j+1.)/5.
			var a := f*3.36+u*5.71
			var radius := f*(1.39-.57*close)
			var at := center+(side*cos(a)+UP*sin(a))*radius+d*(f*(1.-close))
			v.ribbon(last,at,.52-.24*f,ROSE if i==0 else SHADE,.96*alpha,4,u)
			if j%2==0:v.ribbon(last,at,.17,ROSE,.91*alpha,6,u)
			if j==3:v.glow(at,.31,HOT,.82*alpha,1.02)
			last = at
	v.puff(center,.41+.56*close,SHADE,alpha,4,u)
	v.glow(center,.24+.39*close,ROSE,alpha,1.24)
	v.item("stone",center,d,.39*close,ROSE,alpha,7.3*u)

func _death_finger(v,e,u:float)->void:
	if e.studio:
		_stage_finger(v,e,u)
		return
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var hand:Vector3 = e.hand
	var p:Vector3 = e.target
	var point := p+UP*1.19
	var fingertip := hand+d*.19
	if e.phase=="cast":
		for i in 3:
			var a := TAU*i/3.+u*2.44
			var off := (UP*sin(a)+s*cos(a))*(.61-.56*u)
			v.ribbon(hand-d*.49+off,fingertip,.15,ROSE,.54+.44*u,4,u)
		v.glow(fingertip,.47-.21*u,HOT,.58+.39*u,1.44)
		v.line(fingertip,fingertip.lerp(point,u*u),.028,ROSE,.73*u,.89)
		return
	if e.phase!="release":return
	var flash := _fade(u*1.89,.27)
	var alpha := _fade(u,.54)
	var snap := _out(3.1*u)
	var retract := smoothstep(.18,.48,u)
	var lead := fingertip.lerp(point,retract)
	v.ribbon(lead,point,.84,SHADE,.94*flash,4,u)
	v.ribbon(lead,point,.39,ROSE,.99*flash,6,u)
	v.puff(fingertip,.67,ROSE,flash,0,u)
	v.puff(point,1.68,ROSE,.88*flash,0,u)
	v.line(lead,point,.076,HOT,flash,1.23)
	v.line(point-d*.26,point+d*.82,.061,HOT,.93*_fade(u*2.18,.2),1.3)
	v.glow(point,1.26,ROSE,.93*flash,1.42)
	v.item("seal",point,UP,.93,ROSE,_fade(u*2.58,.26),u*4.1)
	for i in 2:
		var wing := s*_side(i)
		var joint := point+wing*(.27+.77*snap)+UP*(.24+1.19*sin(PI*u))+d*_side(i)*.49
		var loose := point+wing*1.54*snap-UP*(.13+.71*u*u)-d*_side(i)*.43
		v.ribbon(point+wing*snap*.13,joint,.48,SHADE,.94*alpha,4,u)
		v.ribbon(joint,loose,.27,ROSE,.88*alpha,6,u)
		v.line(joint,loose,.063,ROSE,.96*alpha,1.22)
		v.line(joint,point+UP*.67+wing*.11,.049,HOT,.84*alpha)
		v.item("paper",joint,(UP-wing*(.26+u)).normalized(),.54,ROSE,alpha,8.24*u)
		for j in 3:
			var aim := (wing+d*(j-1.)*.61).normalized()
			_chip(v,"chunk",p+UP*(.94*(1.-u)),aim,.82+.23*j,.52+.36*j,u,.23-.032*j,ROSE,_side(i)*(7.3+j))
		_spray(v,p+UP*.18,wing,1.37,1.41,u,4,HOT)
	v.puff(p+UP*.16,2.41,SHADE,.68*alpha,1,u)

# 刀仍握在右手。朱丝从摊开的左手指端点向台左低处，断开的符印向外翻折。
func _stage_finger(v,e,u:float)->void:
	var p:Vector3 = e.origin-STAGE_RIGHT*1.22-STAGE_NEAR*.094
	var point := p+UP*.938
	var palm:Vector3 = e.left
	var beam := (point-palm).normalized()
	var fingertip := palm+beam*.183
	if e.phase=="cast":
		var along := beam.cross(STAGE_NEAR).normalized()
		for i in 3:
			var a := TAU*i/3.+u*2.44
			var off := (along*sin(a)+STAGE_NEAR*cos(a))*(.17-.15*u)
			v.ribbon(palm+beam*.08+off,fingertip,.047,ROSE,.54+.44*u,4,u)
		v.glow(fingertip,.19-.063*u,HOT,.58+.39*u,1.24)
		v.line(fingertip,fingertip.lerp(point,u*u),.018,ROSE,.73*u,.89)
		return
	if e.phase!="release":return
	var flash := _fade(u*1.89,.27)
	var alpha := _fade(u,.54)
	var snap := _out(3.1*u)
	var lead := fingertip.lerp(point,smoothstep(.18,.48,u))
	v.ribbon(lead,point,.26,SHADE,.94*flash,4,u)
	v.ribbon(lead,point,.115,ROSE,.99*flash,6,u)
	v.puff(fingertip,.18,ROSE,flash,0,u)
	v.puff(point,.69,ROSE,.87*flash,0,u)
	v.line(lead,point,.031,HOT,flash,1.23)
	v.line(point-beam*.11,point+beam*.37,.032,HOT,.93*_fade(u*2.18,.2),1.3)
	v.glow(point,.47,ROSE,.91*flash,1.29)
	v.item("seal",point,STAGE_NEAR,.42,ROSE,_fade(u*2.58,.26),u*4.1)
	for i in 2:
		var wing := STAGE_RIGHT*_side(i)
		var joint := point+wing*(.094+.246*snap)+UP*(.094+.36*sin(PI*u))+STAGE_NEAR*_side(i)*.088
		var loose := point+wing*.54*snap-UP*(.14+.39*u*u)-STAGE_NEAR*_side(i)*.16
		var kink := joint.lerp(loose,.48)+wing*(.12*sin(PI*u))
		v.ribbon(point+wing*snap*.069,joint,.18,SHADE,.93*alpha,4,u)
		v.ribbon(joint,kink,.094,ROSE,.89*alpha,6,u)
		v.ribbon(kink,loose,.061,ROSE,.86*alpha,6,u)
		v.line(joint,kink,.026,ROSE,.89*alpha,1.22)
		v.line(joint,point+UP*.23+wing*.056,.021,HOT,.84*alpha)
		v.item("paper",joint,(UP-wing*(.26+u)).normalized(),.26,ROSE,alpha,8.24*u)
		for j in 3:
			var aim := (wing+STAGE_NEAR*(j-1.)*.61).normalized()
			_chip(v,"chunk",p+UP*(.83*(1.-u)),aim,.35+.11*j,.24+.11*j,u,.108-.013*j,ROSE,_side(i)*(7.3+j))
		_spray(v,p+UP*.083,wing,.56,.66,u,4,HOT,.91,.47)
	v.puff(p+UP*.096,.89,SHADE,.62*alpha,1,u)

# 童猛 · 水雷走低，先贴水再上翻。所有跳点、蛇阵落点都取结算快照。
func _water_mine(v,e,u:float)->void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var hand:Vector3 = e.hand
	if e.phase=="cast":
		var charge := hand+d*.37+UP*.14
		v.puff(charge,.28+.61*u,JET,.48+.5*u,2,u)
		v.glow(charge,.14+.16*u,FOAM,.93*u)
		for i in 4:
			var a := u*3.47+i*PI*.5
			var pin := charge+(s*cos(a)+UP*sin(a))*(.52-.19*u)
			v.line(pin,charge,.054,JADE,.84*u)
			v.glow(pin,.14,CLEAR,.81*u)
		return
	if e.phase!="release":return
	var prev := hand
	var alpha := _fade(u,.53)
	v.puff(prev,.51,CLEAR,alpha*.72,2,u)
	var falloff := clampf(float(e.fx.get("falloff", .8)), .0, 1.)
	for i:int in e.points.size():
		var p:Vector3 = e.points[i]
		var power := pow(falloff,i)
		var skirt := p+UP*.18
		var offset := (skirt-prev).cross(UP).normalized()*_side(i)
		if offset.is_zero_approx():offset = s
		# 跳数削弱水柱余势，命中处仍升到该目标的胸甲高度。
		var pulse := clampf((u - i * .086) * 2.37, .0, 1.)
		var peak := p + UP * (Impact.height(e, i) + (.36 + .74 * sin(pulse * PI)) * power) + offset * .23
		if i>0 or prev.distance_squared_to(skirt)<900.:
			var trough:Vector3 = v.ground(prev.lerp(skirt,.61)+offset*.42,.16)
			var swell := prev.lerp(trough,.59)+UP*.43
			v.ribbon(prev,swell,.71*power,JET,.89*alpha,4,u)
			v.ribbon(swell,trough,.89*power,JADE,.89*alpha,4,u)
			v.ribbon(trough,skirt,.92*power,DEEP,.92*alpha,4,u)
			v.ribbon(trough,skirt,.43*power,JADE,.87*alpha,5,u)
		v.puff(skirt,(1.61+u*.74)*power,JET,.91*alpha,1,u)
		v.ribbon(skirt,peak,.76*power,JADE,.92*alpha,5,u)
		var knee := skirt.lerp(peak,.48) + offset * (.13 + .11 * cos(19. * u + i))
		v.line(skirt,knee,.077*power,JADE,alpha,1.32)
		v.line(knee,peak,.056*power,FOAM,alpha,1.23)
		v.glow(peak,.34*power,FOAM,.84*alpha)
		_spray(v,skirt,offset,.83,1.68*power,u,2)
		prev = skirt+UP*.21

func _shells(v, p:Vector3, d:Vector3, s:Vector3, open:float, alpha:float)->void:
	for i in 2:
		var axis := (d+UP*_side(i)*open).normalized()
		var normal := axis.cross(-s).normalized()
		var center := p-d*.61+axis*.77
		var shell := Basis(-s*2.41,normal*.91,axis*1.69)
		v.prop("scale",center,shell,LILAC,alpha)
		for j in 3:
			var rib := s*(j-1.)*.33
			v.line(center-axis*.63,center+axis*.72+rib,.043,BRASS,alpha*.73,.84)

func _mirage(v,e,u:float)->void:
	var p:Vector3 = e.target
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var center := p+UP*.94
	if e.phase=="cast":
		_shells(v,center,d,s,.16+1.03*u,.61*u)
		v.ribbon(e.left,center,.26,SHADE,.67*u,4,u)
		v.puff(center,.51+u*.66,LILAC,.42*u,4,u)
		return
	if e.phase!="release":return
	var t := _out(u*4.)
	var alpha := _fade(u,.66)
	var pop := smoothstep(.14,.42,u)
	_shells(v,center,d,s,1.19-.97*t+.38*pop,_fade(u*1.8,.44))
	var blob := center+UP*(.64*sin(PI*pop)-.21*pop)+d*.46
	v.puff(blob,1.59+.51*t,SHADE,.97*alpha,1,u)
	v.puff(blob+UP*.27,1.39,LILAC,.68*alpha,4,u)
	for i in 2:
		var side := s*_side(i)
		var lid := blob+side*.34+d*.47+UP*.17
		var blink := 1.-.97*exp(-pow((u-.59)*28.,2.))
		v.line(lid-UP*.14*blink,lid+UP*.14*blink,.121,MILK,alpha*t,1.13)
		v.line(lid-side*.12,lid+side*.11,.055,BRASS,alpha*t,.82)
		var rim := blob+side*(.66+.16*sin(PI*u*4.))
		var turn := rim-d*(.49+.17*t)+UP*(.38+.41*u)
		v.ribbon(blob,rim,.46,SHADE,.74*alpha,4,u)
		v.ribbon(rim,turn,.31,LILAC,.64*alpha,4,u)
		v.puff(turn,.51,LILAC,.49*alpha,4,u)
	v.ribbon(p+UP*.12,blob,.76,DEEP,.63*alpha,4,u)

func _stocks(v,e,u:float)->void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var p:Vector3 = e.target
	var r:float = e.r
	var scale_m := 1.
	if e.studio:
		# 台上正对锁眼，链条从左右枷板交叉落向两枚独立坠石。
		d=STAGE_NEAR
		s=STAGE_RIGHT
		p=e.origin-STAGE_RIGHT*1.08-STAGE_NEAR*.31
		r=.76
		scale_m=.447
	var center := p+UP*(.994 if e.studio else 1.31)
	if e.phase=="cast":
		for i in 2:
			var side := s*_side(i)
			var begin:Vector3 = e.hand if i==0 else e.left
			var plate := begin.lerp(center+side*1.29*scale_m,u*u)+UP*(1.48*sin(u*PI))*scale_m
			v.item("tablet",plate,d,1.52*scale_m,IRON,.46+.54*u,PI*(1.-u))
			v.ribbon(begin,plate,.14*scale_m,BRASS,.64*u,0,u)
		return
	if e.phase!="release":return
	var t := _out(u*6.8)
	var drop := smoothstep(.17,.61,u)
	var alpha := _fade(u,.71)
	var clank := sin(maxf(u-.14,0.)*34.)*exp(-u*6.)
	for i in 2:
		var side := s*_side(i)
		var plate := center+side*(1.29-.84*t+.12*clank)*scale_m-UP*.28*drop*scale_m
		v.item("tablet",plate,d,1.52*scale_m,IRON,alpha,clank*.41)
		v.line(plate-d*.53*scale_m,plate+d*.53*scale_m,.066*scale_m,BRASS,alpha*.87,.79)
		var anchor:Vector3 = v.ground(p-side*r*.68+d*(.86+.92*i)*scale_m,.11)
		var start := plate+d*.42*scale_m
		var delta := anchor-start
		var size := delta.length()*.231
		var last := start
		for j in 6:
			var f := (j+1.)/6.
			var sag := sin(PI*f)*(.36-.83*t+.89*drop)*scale_m
			var at := start.lerp(anchor,f)-UP*sag
			v.item("link",last.lerp(at,.5),at-last,maxf(size,(at-last).length()*1.28),IRON,alpha,PI*.5*j)
			v.line(last,at,.038*scale_m,BRASS,.77*alpha,.67)
			last = at
		v.item("stone",anchor,d,.83*scale_m,LOAM,alpha,i*.68)
		v.puff(anchor,.96*scale_m,LOAM,alpha*(.42+.31*drop),1,u)
	var bolt := center+d*.58*scale_m-UP*(.28*drop)*scale_m
	v.item("link",bolt,UP,.77*scale_m,BRASS,alpha,PI*.5)
	v.item("seal",bolt-UP*.22*scale_m,d,.65*scale_m,BRASS,alpha)
	if u>.059:_spray(v,bolt-UP*(u*u)*scale_m,s,1.26*scale_m,.62*scale_m,(u-.059)*2.3,6,HOT,1.,scale_m)

func _snakes(v,e,u:float)->void:
	if e.studio:
		_stage_snakes(v,e,u)
		return
	var p:Vector3 = e.origin
	if e.phase=="cast":
		for i in 4:
			var a := .6+PI*.5*i
			var d:Vector3 = v.axis(a)
			var head := p+d*(.42+1.04*u)+UP*.18
			v.ribbon(p+UP*.09,head,.41,DEEP,.31+.58*u,2,u)
			v.item("scale",head,d,.52,JADE,.56*u)
			v.line(head,head+d*.33,.046,BRASS,.74*u)
		return
	if e.phase!="release":return
	for i:int in e.points.size():
		var foot:Vector3 = e.points[i]
		var d := Impact.radial(foot,p,e.dir)
		var s := d.cross(UP).normalized()
		if s.is_zero_approx():s = e.side
		var t := clampf(1.22*u-i*.071,0.,1.)
		var alpha := _fade(t,.61)
		var rear := _out(3.1*t)
		var last := p+UP*.11
		for j in 8:
			var f := (j+1.)/8.
			var wave := s*sin(1.71*PI*f+t*5.37+i*.48)*sin(PI*f)
			var at := p.lerp(foot,f)+wave*.82+UP*(.19+.31*f*rear)
			v.ribbon(last,at,.43+.46*f,JET if j<4 else JADE,.93*alpha,4,t)
			if j==2 or j==5:v.ribbon(last+UP*.13,at+UP*.14,.21,FOAM,.71*alpha,2,t)
			last = at
		var arch := sin(PI*t)
		var head := foot+s*.44*arch*_side(i)+UP*(.24+rear*1.74*(1.-t))+d*(.37*t)
		var bend := (d+UP*(1.16-2.31*t)).normalized()
		var neck := last.lerp(head,.53)-d*.39
		v.ribbon(last,neck,.71,JET,alpha,4,t)
		v.ribbon(neck,head,.58,JADE,alpha,4,t)
		v.item("scale",head,bend,.94,JADE,alpha,.21*_side(i))
		# 分叉的信子沿头部切向快速伸缩；每条蛇的节拍随展开次序各自偏移。
		var flick := sin(PI * clampf((t - .17) / .44, .0, 1.))
		var lip := head + bend * .39 - UP * .047
		var fork := lip + bend * (.41 * flick)
		v.line(lip, fork, .053, ROSE, alpha * flick)
		for j in 2:
			var flank := s*_side(j)
			v.line(fork, fork + (bend * .17 + flank * .11) * flick, .039, ROSE, alpha * flick)
			v.glow(head+flank*.187+UP*.16+d*.17,.18,HOT,.83*alpha)
			var reed := (UP*(1.-t)+flank*(.17+.91*arch)).normalized()
			v.item("reed",foot+flank*.52+reed*.29,reed,1.07,STRAW,.74*alpha,t)
		v.puff(foot+UP*.23,1.32,CLEAR,.66*alpha,2,t)

# 四条真蛇已经入场。水脉贴台面绕到尾后，在外侧抬起一片鳞和一对芦苇，
# 让蛇首与吐信前方留空。每条水脉都从当前蛇位反推，重放和慢放时仍随步游走。
func _stage_snakes(v,e,u:float)->void:
	var p:Vector3 = e.origin
	if e.phase=="cast":
		for i in 4:
			var d := (STAGE_RIGHT*_side(i)+STAGE_NEAR*(.29 if i<2 else -.67)).normalized()
			var head := p+d*(.27+.39*u)+UP*.071
			v.ribbon(p+UP*.051,head,.112,DEEP,.31+.58*u,2,u)
			v.item("scale",head,d,.169,JADE,.56*u)
			v.line(head,head+d*.13,.018,BRASS,.74*u)
		return
	if e.phase!="release":return
	for i:int in e.points.size():
		var foot:Vector3 = e.points[i]
		var wing := STAGE_RIGHT*(1. if (foot-p).dot(STAGE_RIGHT)>.0 else -1.)
		var t := clampf(1.22*u-i*.071,0.,1.)
		var alpha := _fade(t,.61)
		var rear := _out(3.1*t)
		var bend := sin(t*PI)
		var tail := foot-STAGE_NEAR*.235
		var last := p+wing*.16+UP*.037
		for j in 8:
			var f := (j+1.)/8.
			var ripple := sin(1.71*PI*f+t*5.37+i*.48)*sin(PI*f)
			var at := p.lerp(tail,f)+STAGE_NEAR*.103*ripple+UP*(.036+.018*f*rear)
			v.ribbon(last,at,.058+.041*f,JET if j<4 else JADE,.82*alpha,4,t)
			if j==2 or j==5:v.ribbon(last+UP*.018,at+UP*.019,.028,FOAM,.69*alpha,2,t)
			last=at
		var lift := .055+.171*rear*(1.-t)
		var lip := foot+wing*(.227+.086*bend)-STAGE_NEAR*.133+UP*lift
		var arch := tail+wing*.18+UP*(lift*.76)
		v.ribbon(last,arch,.097,JET,.92*alpha,4,t)
		v.ribbon(arch,lip,.076,JADE,.94*alpha,4,t)
		v.item("scale",lip,(wing+UP*(1.16-2.31*t)).normalized(),.126,JADE,alpha,.21*_side(i))
		for j in 2:
			var stem := foot+wing*(.25+.112*j)-STAGE_NEAR*(.194-.079*j)
			var reed := (UP*(1.-t)+wing*(.21+.37*bend)+STAGE_NEAR*_side(j)*.33).normalized()
			v.item("reed",stem+reed*.096,reed,.276-.045*j,STRAW,.81*alpha,t)
			v.glow(lip+STAGE_NEAR*_side(j)*.061+UP*.045,.058,HOT,.72*alpha)
		v.puff(tail+UP*.036,.249,CLEAR,.44*alpha,2,t)

# 孟康 · 木箭的飞行轴取路径切线。火药先有短亮芯，再有随风扩开的硝烟。
func _rocket(v, at:Vector3, aim:Vector3, length_m:float, exhaust:Vector3, alpha:float, q:float, detailed:=true, spark:=.39)->void:
	if aim.is_zero_approx():return
	var back := at-aim*length_m*.39
	var normal := Vector3.FORWARD if absf(aim.y)>.984 else UP
	var wing := normal.cross(aim).normalized().rotated(aim,q*3.4)
	v.prop("arrow",at,Basis(wing*2.31,aim.cross(wing)*2.31,aim).scaled(Vector3.ONE*length_m),BRASS,alpha)
	v.line(back,at+aim*.44*length_m,.065,BRASS,alpha*.82,.78)
	v.ribbon(back,exhaust,.31*length_m,FIRE,alpha*.91,3,q)
	v.line(back-aim*spark,back,.091,HOT,alpha,1.31)
	if detailed:
		v.item("bamboo",at-aim*length_m*.21,aim,length_m*.45,RUST,alpha,q*3.4)
		v.glow(back,.32,HOT,alpha*.84,1.18)

func _rocket_wheel(v,e,u:float)->void:
	var p:Vector3 = e.pos
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	if e.phase=="cast":
		for i in 4:
			var rack:Vector3 = e.hand+s*(i-1.5)*.17
			var aim := (d+UP*(.3+.43*u)+s*(i-1.5)*.16*u).normalized()
			v.item("arrow",rack+aim*.36,aim,1.41,BRASS,.52+.48*u)
			v.glow(rack-aim*.19,.18,FIRE,u*.89)
			v.line(rack-aim*.19,rack-aim*.31-UP*.2,.036,HOT,u)
		return
	if e.phase!="release":return
	var age:float = e.age
	var interval := maxf(.12,float(e.fx.get("tick",.35)))
	var r:float = e.r
	var alpha := _fade(u,.91)
	var expanding := _out(age/.28)
	var rate := TAU / (4. * interval)
	var expand_rate := 3. / .28 * pow(maxf(.0,1. - age / .28), 2.)
	for i in 4:
		var a:float = e.seed*TAU+age*4.75+i*PI*.5
		var phase := fposmod(age/(4.*interval)+i*.25,1.)
		var pulse := .5-.5*cos(TAU*phase)
		var radial:Vector3 = v.axis(a)
		var tangent := radial.cross(UP)
		var radius := (.56+.32*pulse)*r*expanding+.46*(1.-expanding)
		var h := .81+.74*sin(phase*TAU)+.27*expanding
		var at:Vector3 = v.ground(p+radial*radius,h)
		# 箭头取半径、方位角与高度的一阶导。刚离手时向外展开，不能横着绕身平移。
		var outward := .16 * rate * sin(phase * TAU) * r * expanding + ((.56 + .32 * pulse) * r - .46) * expand_rate
		var climb := .74 * rate * cos(phase * TAU) + .27 * expand_rate
		var velocity := (tangent * (4.75 * radius) + radial * outward + UP * climb).normalized()
		var tail := _wheel_wake(v,p,a,phase,age,.124,rate,r)
		var old := _wheel_wake(v,p,a,phase,age,.265,rate,r)
		_rocket(v,at,velocity,1.63,tail,alpha,phase,false)
		v.ribbon(old,tail,.91,SMOKE,alpha*.73,1,phase)
		if phase<.51:
			var ember := sin(phase*PI/.51)
			v.puff(old,1.03,SMOKE,alpha*.61*ember,1,phase)
			var coal := old-radial*.46+UP*phase*.28
			v.line(coal,coal-tangent*.26,.047,HOT,alpha*.71*ember,1.16)
	# 最后一阵硝烟熄灭时只有余烬继续外飘。
	if u>.79:
		for j in 6:
			var q := (u-.79)/.21
			var dir:Vector3 = v.axis(j*TAU/6.+.17)
			var coal := p+dir*r*(.71+.27*q)+UP*(.51+q*.61)
			v.ribbon(coal-dir*.18,coal,.091,HOT,sin(PI*q),3,q)

func _wheel_wake(v,p:Vector3,angle:float,phase:float,age:float,lag:float,rate:float,r:float)->Vector3:
	var past := minf(lag,age)
	var phi := phase * TAU - rate * past
	var spread := _out((age - past) / .28)
	var radius := lerpf(.46, (.72 - .16 * cos(phi)) * r, spread)
	return v.ground(p + v.axis(angle - 4.75 * past) * radius, .81 + .74 * sin(phi) + .27 * spread + past * 1.1)

func _fire_shell(v,e,u:float)->void:
	if e.studio:
		_stage_shell(v,e,u)
		return
	var p:Vector3 = e.target
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var r:float = e.r
	if e.phase=="cast":
		var hand:Vector3 = e.hand
		var head := hand.lerp(p+UP*.47,u)+UP*(14.*u*(1.-u))
		var velocity := (p+UP*.47-hand+UP*14.*(1.-2.*u)).normalized()
		var body := head-velocity*.57
		var tail := body-velocity*1.93
		_rocket(v,body,velocity,1.83,tail,.53+.47*u,u)
		v.item("stone",head,velocity,.53,IRON,.92,u*2.74)
		v.item("link",head-velocity*.21,velocity,.48,BRASS,.96,PI*.5)
		v.ribbon(tail,tail-velocity*1.23+UP*.14,.61,SMOKE,.61*u,1,u)
		return
	if e.phase!="release":return
	var t := _out(u*2.46)
	var alpha := _fade(u,.46)
	var flash := _fade(3.23*u,.17)
	var pitch := (d-UP*.84).normalized()
	var blast := p+UP*.34
	v.ribbon(blast-pitch*2.37,blast,.41,FIRE,.92*flash,3,u)
	v.item("stone",blast+UP*.18,pitch,.61,IRON,flash)
	v.glow(blast,1.66,MILK,.94*flash,1.56)
	v.puff(blast+UP*t*.66,1.31+.92*t,HOT,.88*_fade(u*1.9,.22),3,u)
	for j in 5:
		var a := TAU*j/5.+.34+.23*cos(j*3.47)
		var outwards := d*cos(a)+s*sin(a)
		var reach := r*(.54+.31*(j%2)+.08*sin(j*2.66))
		var at:Vector3 = v.ground(p+outwards*reach*t,.17)
		var mushroom := at+UP*(.39+u*(1.46+.33*j))+d*.46*u
		var tongue := blast.lerp(mushroom,.41+.071*j)+UP*(.47+.36*sin(j*2.22))
		v.ribbon(blast,tongue,1.02+.46*cos(j*4.43),FIRE,.87*_fade(u*1.69,.23),3,u)
		v.puff(tongue,1.06+.34*sin(j*2.31),FIRE,.83*_fade(u*1.38,.24),3,u)
		v.puff(mushroom,1.26+u*1.27,SMOKE,.81*alpha,1,u)
		v.ribbon(mushroom-UP*.73,mushroom,.61,RUST,.71*alpha,1,u)
		_chip(v,"scale",p,outwards,reach,1.41+.46*(j%3),u*(1.+.06*j),.47-.05*j,IRON,7.4*_side(j))
		_spray(v,p+UP*.12,outwards,reach,1.18,u,2,HOT)

# 从真实握点向台左抛出，先见铁壳和箍，朝外折下后炸成五股不同高度的烟焰。
func _stage_shell(v,e,u:float)->void:
	var p:Vector3 = e.origin-STAGE_RIGHT*1.12-STAGE_NEAR*.17
	var blast := p+UP*.19
	if e.phase=="cast":
		var hand:Vector3 = e.hand
		var head := hand.lerp(blast,u)+UP*(2.61*u*(1.-u))-STAGE_RIGHT*.36*sin(PI*u)
		var velocity := (blast-hand+UP*2.61*(1.-2.*u)-STAGE_RIGHT*.36*PI*cos(PI*u)).normalized()
		var body := head-velocity*.216
		var tail := body-velocity*.62
		_rocket(v,body,velocity,.66,tail,.53+.47*u,u,true,.154)
		v.item("stone",head,velocity,.205,IRON,.92,u*2.74)
		v.item("link",head-velocity*.081,velocity,.19,BRASS,.96,PI*.5)
		v.ribbon(tail,tail-velocity*.39+UP*.046,.27,SMOKE,.61*u,1,u)
		return
	if e.phase!="release":return
	var t := _out(u*2.46)
	var alpha := _fade(u,.46)
	var flash := _fade(3.23*u,.17)
	var pitch := (STAGE_RIGHT*.23-UP).normalized()
	v.ribbon(blast-pitch*.87,blast,.18,FIRE,.92*flash,3,u)
	v.item("stone",blast+UP*.074,pitch,.23,IRON,flash)
	v.glow(blast,.77,MILK,.94*flash,1.56)
	v.puff(blast+UP*t*.26,.51+.42*t,HOT,.88*_fade(u*1.9,.22),3,u)
	for j in 5:
		var a := TAU*j/5.+.34+.23*cos(j*3.47)
		var outwards := STAGE_RIGHT*cos(a)+STAGE_NEAR*sin(a)
		var reach := .33+.19*(j%2)+.056*sin(j*2.66)
		var at := p+outwards*reach*t+UP*.08
		var plume := at+UP*(.18+u*(.74+.21*j))-STAGE_RIGHT*.14*u
		var tongue := blast.lerp(plume,.41+.071*j)+UP*(.22+.16*sin(j*2.22))
		v.ribbon(blast,tongue,.44+.19*cos(j*4.43),FIRE,.87*_fade(u*1.69,.23),3,u)
		v.puff(tongue,.46+.19*sin(j*2.31),FIRE,.83*_fade(u*1.38,.24),3,u)
		v.puff(plume,.52+u*.49,SMOKE,.68*alpha,1,u)
		v.ribbon(plume-UP*.31,plume,.27,RUST,.61*alpha,1,u)
		_chip(v,"scale",p,outwards,reach,.68+.19*(j%3),u*(1.+.06*j),.19-.021*j,IRON,7.4*_side(j))
		_spray(v,p+UP*.069,outwards,reach,.56,u,2,HOT,.91,.52)

func _scatter(v,e,u:float)->void:
	if e.phase!="passive":return
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var p:Vector3 = e.hand+d*.18
	var learn:bool = e.trigger!="on_hit"
	if not learn:p = e.target+UP*e.aim_height
	var bloom := _out(1.93*u)
	var alpha := _fade(u,.51)
	v.puff(p,.51+.46*bloom,HOT,.86*_fade(u*1.88,.21),3,u)
	v.puff(p+UP*(.21+.54*u),.69+.51*u,SMOKE,.68*alpha,1,u)
	for i in 5:
		var f := (i-2.)*.5
		var aim := (d*(.47+.19*absf(f))+s*f).normalized()
		var len_m := .61 if learn else 1.44
		var at := p+aim*len_m*bloom+UP*(1.23*u*(1.-u)+.36*u)
		var velocity := aim*len_m+UP*(1.59-2.46*u)
		v.ribbon(at-velocity*.36,at,.16,FIRE,alpha*.79,3,u)
		v.line(at-velocity*.227,at,.078,HOT,.89*alpha,1.18)
		v.glow(at,.21,FIRE.lerp(HOT,1.-u),.84*alpha,1.07)
		if not learn and i % 2 == 0:
			v.item("chunk", at, velocity, .17, HOT.lerp(SMOKE, u), alpha, u * 11. + i)

func _rain(v,e,u:float)->void:
	if e.studio:
		_stage_rain(v,e,u)
		return
	var p:Vector3 = e.target
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var r:float = e.r
	if e.phase=="cast":
		for i in 3:
			var high := (UP+d*.34+s*(i-1.)*.19).normalized()
			var at:Vector3 = e.hand+high*(.56+u*u*3.21)
			_rocket(v,at,high,1.54,at-high*1.48,.43+.57*u,u)
		v.puff(e.hand,.91,SMOKE,.51*u,1,u)
		return
	if e.phase!="release":return
	var age:float = e.age
	var span:float = e.duration
	var seed:float = e.seed*TAU
	var alpha := _fade(u,.94)
	# 每一列有独立飞行时钟，触地前的暗红着火点只落在真实范围内。
	for i in 5:
		var clock := age*1.14+i/5.+.53
		var wave := floori(clock)
		var t := fposmod(clock,1.)
		var a := seed+TAU*i/5.+wave*2.39
		var distance_m := (.19+.71*fposmod(i*.47+wave*.36,.999))*r
		var foot:Vector3 = v.ground(p+v.axis(a)*distance_m,.09)
		var across := d*.39+s*(.13*sin(i*2.31))
		var axis := (across-UP).normalized()
		if t<.61:
			if age+(.61-t)/1.14>span:continue
			var q := t/.61
			var height := (1.-q*q)*8.19
			var at := foot+(UP-across)*height-axis*.79
			var tail := at-axis*(1.63+1.16*q)
			_rocket(v,at,axis,1.61,tail,alpha*q,q,false)
			v.ribbon(tail-axis*1.73,tail,.81,SMOKE,.76*q*alpha,1,q)
			v.puff(foot+UP*.11,.96+q*.71,ROSE,q*q*alpha*.81,3,q)
		else:
			var q := (t-.61)/.39
			var flash := _fade(q,.31)*alpha
			var side := s*_side(i)
			var top := foot+UP*(.49+1.46*q)+across*(2.11*q)
			# 保留斜插的焦杆。镞尖为支点，尾部惯性摆过中轴后才被焰流吞没。
			var spike := (axis + side * (.18 * sin(25. * q) * exp(-6. * q))).normalized()
			var remains := 1.61 * (1. - .51 * smoothstep(.29,.94,q))
			v.item("arrow", foot - spike * (.5 * remains - .053), spike, remains, BRASS.lerp(SMOKE,q), alpha * _fade(q,.57), 3.4, 2.26)
			v.ribbon(foot,top,1.21-.46*q,FIRE,.96*flash,3,q)
			v.glow(foot+UP*.21,.91,HOT,.87*flash,1.31)
			v.puff(top,1.03+.81*q,SMOKE,.72*flash,1,q)
			v.puff(foot+UP*.31,1.53,ROSE,.73*flash,3,q)
			for j in 2:
				var coal := foot+side*_side(j)*q*1.21+UP*(.28+3.72*q*(1.-q))
				v.line(coal,coal-side*_side(j)*.28,.064,HOT,flash,1.23)

# 先从手中举起三支火矢，在同一轮的五个节拍落向空着的一侧台面。
func _stage_rain(v,e,u:float)->void:
	if e.phase=="cast":
		for i in 3:
			var high := (UP-STAGE_RIGHT*(.36+.25*i)+STAGE_NEAR*(i-1.)*.24).normalized()
			var at:Vector3 = e.hand+high*(.29+u*u*.71)
			_rocket(v,at,high,.56,at-high*.52,.43+.57*u,u,true,.14)
		v.puff(e.hand,.34,SMOKE,.49*u,1,u)
		return
	if e.phase!="release":return
	var age:float = e.age
	var seed:float = e.seed*TAU
	var p:Vector3 = e.origin+STAGE_RIGHT*1.13-STAGE_NEAR*.19
	var alpha := _fade(u,.94)
	for i in 5:
		var clock := age*1.14+i/5.+.53
		var wave := floori(clock)
		var t := fposmod(clock,1.)
		var a := seed+TAU*i/5.+wave*2.39
		var radius := .15+.45*fposmod(i*.47+wave*.36,.999)
		var foot := p+(STAGE_RIGHT*cos(a)+STAGE_NEAR*sin(a))*radius+UP*.057
		var across := STAGE_RIGHT*(.19+.065*sin(i*2.31))+STAGE_NEAR*.094
		var axis := (across-UP).normalized()
		if t<.61:
			if age+(.61-t)/1.14>e.duration:continue
			var q := t/.61
			var at := foot+(UP-across)*((1.-q*q)*1.56)-axis*.287
			var tail := at-axis*(.44+.22*q)
			_rocket(v,at,axis,.586,tail,alpha*q,q,false,.15)
			v.ribbon(tail-axis*.26,tail,.29,SMOKE,.73*q*alpha,1,q)
			v.puff(foot+UP*.059,.43+q*.27,ROSE,q*q*alpha*.81,3,q)
		else:
			var q := (t-.61)/.39
			var flash := _fade(q,.31)*alpha
			var side := STAGE_RIGHT*_side(i)
			var top := foot+UP*(.24+.72*q)+across*(.81*q)
			v.ribbon(foot,top,.56-.24*q,FIRE,.96*flash,3,q)
			v.glow(foot+UP*.096,.39,HOT,.87*flash,1.31)
			v.puff(top,.42+.34*q,SMOKE,.72*flash,1,q)
			v.puff(foot+UP*.17,.63,ROSE,.73*flash,3,q)
			for j in 2:
				var coal := foot+side*_side(j)*q*.42+UP*(.14+1.68*q*(1.-q))
				v.line(coal,coal-side*_side(j)*.12,.03,HOT,flash,1.23)

# 江州。借用的枪刀保留对应技能判定，动作着重水手的握法和湿衣的惯性。
func _diver_thrust(v,e,u:float)->void:
	var p:Vector3 = e.origin
	var hand:Vector3 = e.hand
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var foot:Vector3 = v.ground(p+d*1.34-s*.26,.09)
	if e.phase=="cast":
		var angle := (foot-hand).normalized()
		var point := _shaft(v,hand-d*.24*u,d.lerp(angle,u),2.43,-UP*.16,.47+.52*u,u)
		v.line(point,point-d*.46,.056,IRON,u,.78)
		v.puff(foot,.42+.31*u,CLEAR,.47*u,2,u)
		return
	if e.phase!="release":return
	var t := _out(u*3.93)
	var recover := smoothstep(.44,.94,u)
	var alpha := _fade(u,.54)
	var axis := (d+UP*(-.71+.92*t-.39*recover)-s*.12*(1.-t)).normalized()
	var grip := hand+d*(-.24+.59*t-.49*recover)
	var point := _shaft(v,grip,axis,2.43,-UP*(.19+.26*t)+s*.12,alpha,u)
	var bend := foot+d*.62+UP*.34
	v.ribbon(foot,bend,.42,JET,alpha*.86,2,u)
	v.ribbon(bend,point,.29,FOAM,.83*_fade(u,.33),2,u)
	v.line(bend+s*.04,point,.056,FOAM,.74*_fade(u,.31),1.03)
	_spray(v,foot,d,1.03,1.16,u,7)
	_spray(v,foot,-s,.83,.61,u,3)

func _diver_grip(v,e,u:float)->void:
	var hand:Vector3 = e.hand
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	if e.phase=="cast":
		var axis := (d*(.61-.41*u)+s*(.44+.57*u)+UP*(.51-.24*u)).normalized()
		var tip := _shaft(v,hand,axis,2.28,-UP*.21,.39+.58*u,u)
		v.ribbon(tip,tip-d*.31,.13,IRON,u,0,u)
		var stream := tip+d*.32-UP*(.58*u)
		v.ribbon(tip,stream,.26,CLEAR,.83*u,2,u)
		v.glow(stream,.21,FOAM,u,.93)
		return
	if e.phase!="release":return
	var sweep := smoothstep(.0,.397,u)
	var tuck := smoothstep(.21,.57,u)
	var alpha := _fade(u,.63)
	var aim := (s*(1.01-.65*sweep)+d*(.2+.79*sweep)+UP*(.27-.31*sin(PI*u))).normalized()
	var grip:Vector3 = hand.lerp(e.left,.36*tuck)-aim*.55*tuck
	var lag := s*(.41*sin(PI*sweep)-.19*sin(PI*tuck))-UP*.21
	var point := _shaft(v,grip,aim,2.28,lag,alpha,u)
	v.line(e.left,grip+aim*.66,.051,STRAW,alpha*.7,.71)
	# 湿缨甩过身前，沿已扫过的角度回溯残痕。松开的水珠不再跟随收枪。
	var last := point-aim*.26
	for i in 5:
		var f := (i+1.)/5.
		var angle := maxf(.0,sweep-.71*f)
		var arc := (s*(1.01-.65*angle)+d*(.2+.79*angle)+UP*(aim.y-.11*f)).normalized()
		var lip := grip+arc*1.46+UP*(.22*sin(PI*f)*sweep)
		v.ribbon(last,lip,.25-.14*f,CLEAR,.83*_fade(u,.49)*(1.-.37*f),2,u)
		if i==1 or i==3:v.line(last+UP*.052,lip+UP*.04,.045,FOAM,_fade(u,.43),.84)
		last=lip
	for i in 7:
		var age := (u-.101-.031*i)/(.62+.013*i)
		if age<=.0 or age>=1.:continue
		var f := fposmod(.37+i*.618,1.)
		var angle := smoothstep(.0,.397,.101+.031*i)
		var ray := (s*(1.01-.65*angle)+d*(.2+.79*angle)).normalized()
		var root:Vector3 = e.origin+UP*(1.42-.38*angle)+s*.29+ray*1.43
		var tangent := d*ray.dot(s)-s*ray.dot(d)
		var end:Vector3 = v.ground(root+tangent*(.89+.57*f)+ray*(.23+.57*f),.044)
		_spindrift(v,root,end,.41+.25*f,age,.059+.014*f,FOAM,alpha)

func _diver_breath(v,e,u:float)->void:
	if e.phase!="passive":return
	var p:Vector3 = e.pos
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var inhale := smoothstep(.0,.28,u)-smoothstep(.33,.91,u)
	for i in 2:
		var side := s*_side(i)
		var shoulder := p+side*(.36+.087*inhale)+UP*(1.33+.11*inhale)
		var chest := p+d*(.26+.076*inhale)+UP*1.18
		v.ribbon(chest,shoulder,.089,IRON,inhale*.66,0,u)
		for j in 3:
			var q := (u-.19-.071*i-.053*j)/.617
			if q<=.0 or q>=1.:continue
			var root:Vector3 = e.origin+side*(.39+.046*j)+UP*1.428
			var end:Vector3 = v.ground(root+side*(.29+.063*j)+d*(.14-.127*j),.044)
			_spindrift(v,root,end,.18-.024*j,q,.056 if j==1 else .042,CLEAR,.83)

func _oarsman_slice(v,e,u:float)->void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var hand:Vector3 = e.hand
	var p:Vector3 = e.origin
	if e.phase=="cast":
		var axis := (s+d*(.71-.86*u)+UP*.23).normalized()
		var tip := _pudao(v,hand,axis,.11,.52+.46*u,1.83)
		v.line(tip,tip-d*.31,.051,IRON,u,.78)
		v.ribbon(e.left,hand,.087,STRAW,.59*u,6,u)
		return
	if e.phase!="release":return
	var t := _out(u*2.63)
	var angle := 1.72-2.76*t+.27*smoothstep(.58,1.,u)
	var axis := d*cos(angle)+s*sin(angle)+UP*(.23-.58*t)
	var alpha := _fade(u,.54)
	var tip := _pudao(v,hand,axis,.11,alpha,1.83)
	var prev := tip
	for i in 4:
		var f := (i+1.)*.25
		var a := angle+f*(.21+1.52*t)
		var at := p+(d*cos(a)+s*sin(a))*(1.86-.26*f)+UP*(.74+.41*f)
		v.ribbon(prev,at,.31-.17*f,CLEAR,.69*alpha,2,u)
		v.line(prev+UP*.09,at+UP*.08,.061,FOAM,.76*alpha,.86)
		prev = at
	_spray(v,p+d*1.27+UP*(.81*(1.-u*u)),-s,1.44,.56,u,7)

func _oarsman_chop(v,e,u:float)->void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var grip:Vector3 = e.hand.lerp(e.left,.46)
	var foot:Vector3 = v.ground(e.origin+d*1.34+s*.42,.09)
	if e.phase=="cast":
		var edge := _pudao(v,grip,d*.43-s*.54+UP*u,.93,.34+.62*u,1.94)
		v.line(e.hand,e.left,.062,RUST,u,.76)
		v.ribbon(edge,edge-UP*.43,.13,IRON,u,0,u)
		return
	if e.phase!="release":return
	var t := _out(u*4.1)
	var alpha := _fade(u,.54)
	var recoil := smoothstep(.37,.85,u)
	var axis := (d*(.43+.46*t)+s*(-.54+.89*t)+UP*(1.-1.73*t+.33*recoil)).normalized()
	var edge := _pudao(v,grip-d*.31*recoil,axis,.93,alpha,1.94)
	v.line(e.hand,e.left,.059,RUST,alpha,.79)
	v.ribbon(grip-s*.72+UP*.91,edge,.34,IRON,.83*_fade(u*1.96,.26),0,u)
	v.puff(foot,.76,STRAW,alpha*.53,1,u)
	for i in 4:
		var drift := (s+d*(i*.67-1.06)).normalized()
		_chip(v,"bamboo",foot,drift,.86+i*.12,.68-.11*i,u,.41-.046*i,RUST,6.24*_side(i))
	_spray(v,foot,-s,.79,.61,u,6)

func _oarsman_slip(v,e,u:float)->void:
	if e.phase!="passive":return
	var p:Vector3 = e.pos
	var s:Vector3 = e.side
	var d:Vector3 = e.dir
	var t := smoothstep(.0,.35,u)
	var alpha := _fade(u,.58)
	var heel:Vector3 = v.ground(e.origin-d*.37-s*.39,.056)
	var scuff:Vector3 = v.ground(heel+s*(.49+.69*t),.057)
	var damp := 1. if e.studio else 1.-smoothstep(.076,.23,heel.y)
	v.ribbon(heel,scuff,.19,LOAM.lerp(JET,damp),alpha*.73,2,u)
	for i in 3:
		var q := (u-.068*i)/.756
		if q>.0 and q<1.:
			var end:Vector3 = v.ground(heel-s*(.29+.14*i)+d*(.21-.19*i),.041)
			_spindrift(v,heel,end,.22-.039*i,q,.073-.014*i,STRAW.lerp(CLEAR,damp),.82)
		var root := p-s*.38+d*(i-1.)*.16+UP*.91
		var age := maxf(.0,u-.037*i)
		var rope := .274+.081*i
		var tilt := (.76+.09*i)*sin(age*(8.19-.57*i))*exp(-1.62*age)
		var at := root-(UP*cos(tilt)+s*sin(tilt))*rope
		v.cord(root,at,.036,STRAW,alpha,.33)
		v.item("stone",at,d,.14,LOAM,alpha,tilt)

# 黄泥冈。枯叶、干苇与黄土回应商旅装束，公孙胜此处同样只用近身刀法。
func _guard_intercept(v,e,u:float)->void:
	var p:Vector3 = e.origin
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var hand:Vector3 = e.hand
	if e.phase=="cast":
		var aim := (d*(.26+.39*u)-s+UP*(.16+.53*u)).normalized()
		_pudao(v,hand,aim,PI*.55,.58+.41*u,1.96)
		v.line(e.left,hand+aim*.29,.068,RUST,u,.74)
		v.puff(p+d*.42+UP*.12,.64,LOAM,.46*u,1,u)
		return
	if e.phase!="release":return
	var t := _out(4.83*u)
	var alpha := _fade(u,.57)
	var q := (u-.107)/.71
	var recoil := sin(maxf(q,.0)*22.6)*exp(-maxf(.0,q)*5.47)
	var axis := (d*(.65+.34*t)-s*(1.-.49*t)+UP*(.69-.53*t+.31*recoil)).normalized()
	var grip := hand+d*(.31*t-.17*recoil)
	var tip := _pudao(v,grip,axis,PI*.55,alpha,1.96)
	var contact := grip.lerp(tip,.78)
	v.line(e.left,grip+axis*.31,.067,RUST,alpha,.72)
	v.ribbon(contact-d*.57+UP*.32,contact,.19,BRASS,.77*_fade(u,.28),0,u)
	if q>.0 and q<1.:
		v.glow(contact,.29,MILK,_fade(q*4.3,.14),1.12)
		# 阮小二架刀格挡。火屑离刃后落在迎敌一面，不追着刀往回弹。
		var root:Vector3 = p+d*1.23-s*.34+UP*1.34
		for j in 5:
			var drift := d*(.73+.117*j)+s*((j-2.)*.41)
			var end:Vector3 = v.ground(root+drift,.043)
			_spindrift(v,root,end,.123+.091*(j%3),q*(1.+.041*j),.043,HOT)
	for i in 2:
		var foot:Vector3 = v.ground(p+s*_side(i)*.27,.083)
		var back:Vector3 = v.ground(foot-d*(.29+.65*_out(maxf(.0,q))),.058)
		v.ribbon(foot,back,.34,LOAM,.68*alpha,1,u)
		v.puff(foot,.34+.37*u,STRAW,.42*alpha,1,u)

func _guard_backhand(v,e,u:float)->void:
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var grip:Vector3 = e.hand.lerp(e.left,.24)
	var foot:Vector3 = v.ground(e.origin+d*1.17-s*.46,.11)
	if e.phase=="cast":
		var aim := (d-s*(.22+.41*u)-UP*(.31+.38*u)).normalized()
		var point := _pudao(v,grip,aim,PI*.81,.51+.48*u,1.81)
		v.line(point,point+d*.23,.049,IRON,.81*u,.73)
		return
	if e.phase!="release":return
	var t := _out(3.72*u)
	var alpha := _fade(u,.48)
	var axis := (d+s*(-.63+1.36*t)+UP*(-.69+1.27*t)).normalized()
	var edge := _pudao(v,grip-d*.26*t,axis,PI*.81,alpha,1.81)
	var mid := foot+d*.34+s*.51+UP*.74
	v.ribbon(foot,mid,.29,STRAW,.69*alpha,1,u)
	v.ribbon(mid,edge,.26,IRON,.84*_fade(u,.31),0,u)
	v.line(mid-d*.06,edge,.056,MILK,.72*_fade(u,.37),.89)
	for j in 4:
		var drift := (s+d*(.47*j-.8)).normalized()
		var q := (u-.046-.031*j)/.808
		if q<=.0 or q>=1.:continue
		var reed:Vector3 = v.ground(foot+drift*(1.14+.21*j),.077)
		var stone:Vector3 = v.ground(foot+drift*(.68+.17*j),.078)
		_flung(v,"reed",foot,reed,.83+.13*j,q,.72-.067*j,STRAW,6.57+j)
		_flung(v,"stone",foot,stone,.22+.073*j,q*1.36,.18-.017*j,LOAM,5.24+j)
	v.puff(foot+s*.57*t,.61+.51*u,LOAM,.53*alpha,1,u)

func _traveller_chop(v,e,u:float)->void:
	var p:Vector3 = e.origin
	var d:Vector3 = e.dir
	var s:Vector3 = e.side
	var hand:Vector3 = e.hand
	var cuff:Vector3 = e.left
	if e.phase=="cast":
		var aim := (d*(.46-.67*u)+UP*.81-s*.13).normalized()
		_pudao(v,hand,aim,-PI*.5,.21+.63*u,1.61)
		v.ribbon(cuff,hand+UP*.24,.28,STRAW,.67*u,6,u)
		return
	if e.phase!="release":return
	var t := _out(u*5.27)
	var angle := 1.82-2.54*t+.72*smoothstep(.43,.86,u)
	var alpha := _fade(u,.46)
	var axis := (d*cos(angle)+UP*sin(angle)-s*.13).normalized()
	var tip := _pudao(v,hand,axis,-PI*.5,alpha,1.61)
	var at:Vector3 = v.ground(p+d*1.17-s*.13,.09)
	v.ribbon(cuff,hand+UP*.19,.23,STRAW,.58*alpha,6,u)
	v.line(at,at+UP*1.91,.066,MILK,.68*_fade(u,.17),1.01)
	v.ribbon(at+UP*1.84,tip,.19,IRON,.87*_fade(u,.29),0,u)
	v.ribbon(at-d*.34,at+d*.69,.26,LOAM,alpha*.63,1,u)
	for j in 2:
		var side := s*_side(j)
		var q := clampf((u-j*.09)*1.11,0.,1.)
		var leaf := at+side*(.16+.76*q)+UP*(.16+2.91*q*(1.-q))+d*.21*sin(PI*q)
		v.item("leaf",leaf,(d+side*cos(q*6.4)).normalized(),.37,STRAW,_fade(q,.62),q*7.81)
		v.puff(at+side*t*.51,.48+.31*u,LOAM,.41*alpha,1,u)
