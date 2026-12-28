extends RefCounted

# 键用于局内状态，姓名和绰号只供选将页与战斗界面显示。
const ROSTER:=preload("res://chronicle/trials/stars/catalog.gd").ROSTER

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
	"wu_yong_r":"在落点布下连环锁阵，阵内敌人持续眩晕。",
	"lu_junyi_w":"立下金创桩，持续为附近友军恢复气血。再次立桩可转移阵地。",
	"lu_junyi_r":"刀光重创落点周围的敌人并短暂震晕，随后普攻吸血三秒。",
	"hu_yanzhuo_q":"砸落双鞭，短暂震晕范围内的敌人，缴械 2.5 秒。",
	"li_ying_w":"掀起罡风，击伤并推开落点附近的敌人，眩晕一秒。",
	"dong_ping_r":"召出三个双枪分身。分身继承的战力随招式等级提高。",
	"zhang_qing_q":"向前掷出神石，击伤并震晕路径上的第一名敌人。",
	"li_jun_r":"以自身为中心震起波涛。附近敌人越多，回响伤害越高。",
	"ruan_xiaowu_r":"普攻有机会重击。暴击概率和暴击倍率随技能等级提高。",
	"zhang_shun_w":"沿直线踏浪突进，伤害并减速沿途敌人。",
	"ruan_xiaoqi_e":"额外气血上限随招式进阶增加，最高 240 点。",
	"yang_xiong_r":"判令重创并沉默落点附近的敌人，地面业火持续灼烧。",
	"shi_xiu_w":"挥出斧风，伤害并致盲近敌。致盲期间普攻必定落空。",
	"shi_xiu_r":"提高自己与附近友军攻速，自己额外提高攻击，持续七秒。",
	"yan_qing_q":"撒出迷烟，伤害、减速并沉默敌人。致盲使普攻落空。",
	"yan_qing_r":"隐身八秒，普攻或施法会现身。破隐的普攻造成额外伤害。",
	"peng_qi_q":"向前甩钩，击伤并拉回钩中的第一名敌人，使其踉跄。",
	"peng_qi_r":"钩镰交剪，伤害并震晕周围敌人两秒，自身普攻吸血三秒。",
	"wei_dingguo_q":"向落点泼油，击伤并减速敌人，地面油火持续灼烧。",
	"yan_shun_r":"化身猛虎十四秒，提高普攻伤害、攻速与移速。",
	"ling_zhen_q":"原地引导，每半秒炮击一次并减速。眩晕、沉默会中断。",
	"ling_zhen_r":"在落点架设一门神炮，连续轰击最近的敌人。",
	"an_daoquan_w":"为范围内的友军施加护盾，并解除控制。",
	"an_daoquan_e":"先治疗自己，再弹向附近将士。遇敌造成伤害，遇友回复气血。",
	"wang_ying_w":"向落点泼洒火油，火场持续灼烧五秒。",
	"tong_meng_w":"击伤一名敌人，使其变形、沉默、缴械并大幅减速。",
	"tao_zongwang_w":"沿线掘地，伤害并震晕敌人，土垄阻路 3.5 秒。",
	"tang_long_q":"向前甩出钩镰，钩中首名敌人后将其拉回身前。",
	"zhu_fu_r":"墨链在敌人间弹射，每击震晕，伤害逐跳递减。",
	"zhang_qing_cai_r":"引爆身边的毒云，伤害周围敌人，原地留下持续毒雾。",
	"shi_qian_q":"向前投出短刃，伤害并缠住沿线敌人。被缠者仍可攻击。",
	"shi_qian_e":"隐身七秒，普攻或施法会现身。破隐的普攻造成额外伤害。"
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
