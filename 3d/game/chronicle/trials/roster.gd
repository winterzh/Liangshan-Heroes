extends RefCounted

# 键用于局内状态，姓名和绰号只供选将页与战斗界面显示。
const ROSTER := {
	"lin_chong":["林冲","豹子头"], "hua_rong":["花荣","小李广"],
	"lu_zhishen":["鲁智深","花和尚"], "gongsun_sheng":["公孙胜","入云龙"],
	"wu_song":["武松","行者"], "li_kui":["李逵","黑旋风"],
	"hu_sanniang":["扈三娘","一丈青"], "qin_ming":["秦明","霹雳火"],
	"song_jiang":["宋江","及时雨"], "wu_yong":["吴用","智多星"]
}

const LEVELS:=["试锋","破阵","绝境"]
const RULES:=["简单 · 熟悉敌阵，试试不同的符文组合","普通 · 斩先锋夺粮，借敌军的炮火破阵","困难 · 每波都有先锋，巨将收招更快"]

# 选将名册只讲基础招式的操作要点。局内提示再按当前阶和变招说明具体效果。
const PREVIEW:={
	"lin_thrust":"长枪直刺，击退步卒，削弱骑兵和武将的护甲。",
	"lin_sweep":"架枪减伤，首次近身受击时反刺，击退并震晕。",
	"lin_predator":"连续普攻同一人积攒枪势，满三层重击并回血。",
	"lin_chrono":"突进单挑敌将。期间对手阵亡，回血并刷新前两招。",
	"hua_blink":"朝指定位置闪身，短暂提高移速和闪避率。",
	"hua_rain":"箭雨减速范围内的敌人，钉地箭簇持续灼烧。",
	"hua_pin":"远射定身，随后五次普攻可无视距离追射目标。",
	"hua_blade":"蓄力射杀小兵，命中武将则重创并使其流血。",
	"lu_zhishen_q":"向前劈出地裂，震晕沿途敌人，筑起石墙封路。",
	"lu_zhishen_w":"凝神运杖，五秒内提高自身攻击力。",
	"lu_zhishen_e":"普攻有两成几率震晕目标。",
	"lu_zhishen_r":"震晕并减速近敌。命中的敌人越多，伤害越高。",
	"gong_blackrain":"黑雨持续伤敌。雨中敌人攻速降低，普攻易落空。",
	"gong_icewall":"在落点横起冰墙封路，伤害并减速命中的敌人。",
	"gong_slow":"驱使兽群沿直线奔袭，击退并减速沿途敌人。",
	"gong_dragon":"唤出金龙助战十五秒。龙焰会溅射到目标周围。",
	"wu_tigers":"唤出双虎助战十六秒。再次施放会替换原有虎群。",
	"wu_wine":"饮酒后进入醉态，移速和攻速分别随机起落。",
	"wu_blades":"双刀横扫，削弱近敌护甲，使其三秒内普攻落空。",
	"wu_drunkgod":"普攻可分裂。主动挡下物理伤害，一半转为气血。",
	"li_axes":"双斧绕身，劈伤并减速近敌，自身减伤一半。",
	"li_charge":"蓄力冲锋，减速沿途敌人，期间免疫物理伤害。",
	"li_brawn":"提高气血和攻击，普攻吸血且有机会向周围掷斧。",
	"li_fury":"暴走五秒，攻击提高，普攻大量吸血。",
	"hu_sanniang_q":"飞索罩住落点，杀伤并震晕范围内的敌人。",
	"hu_sanniang_w":"套住一名敌人，将其击晕并削弱护甲。",
	"hu_sanniang_e":"双刀蓄势，常驻提高自身攻击力。",
	"hu_sanniang_r":"与敌人或友军换位。换入敌人时将其击伤并震晕。",
	"qin_ming_q":"先劈离落点最近的敌人，再逐个弹射，伤害递减。",
	"qin_ming_w":"召下一道焦雷，劈伤并击晕落点的敌人。",
	"qin_ming_e":"电光缠绕狼牙棒，每次普攻命中时追加伤害。",
	"qin_ming_r":"引天雷轰击全场敌人，造成伤害并减速。",
	"song_rally":"为周围友军回血并提升攻击，与大招共用一段冷却。",
	"song_banner":"交替立旗减伤。忠旗回血，义旗提高攻速。",
	"song_fire":"在指定位置放火，持续灼烧踏入火场的敌人。",
	"song_lead":"周围友军移速提高。主动为全场好汉回血并解控。",
	"wu_yong_q":"沿线放出智珠，穿透敌阵，伤害并减速沿途敌人。",
	"wu_yong_w":"在身边放出迷雾，伤害近敌并使其暂时无法施法。",
	"wu_yong_e":"身形难测，有机会闪避敌人的普攻。",
	"wu_yong_r":"在落点布下连环锁阵，阵内敌人持续眩晕。"
}

static func challenge(request:Dictionary)->int:
	return clampi(int(request.get("challenge",1)),0,LEVELS.size()-1)

static func party(request:Dictionary)->Array:
	var heroes:Array=[]
	for key in request.get("heroes",[]):
		if ROSTER.has(key) and key not in heroes:heroes.append(key)
		if heroes.size()==2:break
	if heroes.is_empty():heroes.append("lin_chong")
	return heroes

static func caption(heroes:Array)->String:
	var names:=PackedStringArray()
	for key in heroes:names.append(ROSTER[key][0])
	return "  ·  ".join(names)
