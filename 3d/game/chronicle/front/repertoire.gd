extends RefCounted
## 展示层只选取骨架上确有的动作。技能名与实际技能定义共用；演示动作另列。
const Actor = preload("res://scripts/actor.gd")
const BASE := {
	"Idle":"待机","Walk":"行走","Run":"奔跑","Attack":"攻击","Hurt":"受击","Fall":"倒地","Cast":"施法",
	"Attack2":"普攻二式","BasicStrike":"实战普攻","Earthstrike":"倒拔垂杨","ZenCharge":"运禅蓄力","MountainSlam":"禅杖回音",
	"SpearCounter":"架枪反击","SpearFinish":"收枪追击",
	"MineGold":"采金","FellTree":"伐木","Build":"建造","Repair":"维修",
	"CarryOre":"负矿行进","HoldOre":"负矿待命","CarryTimber":"负木行进","HoldTimber":"负木待命"
}
const TITLES := {
	"SpearRush":"破阵突刺","SpearGuard":"回马枪","Challenge":"点将","DrunkenGod":"醉闹快活林",
	"HalberdArc":"画戟横扫","MountainSlam":"禅杖回音"
}
const LEADS := {"lu_zhishen_q":"Earthstrike","lu_zhishen_w":"ZenCharge","lu_zhishen_r":"MountainSlam"}
static var _skills:Dictionary = {}
static var _forms:Dictionary = {}

static func skills() -> Dictionary:
	if _skills.is_empty():
		_skills = load("res://chronicle/core/defs.gd").get_script_constant_map().get("ABILITIES",{})
		_forms = Actor.DEFENSE_FORMS.duplicate()
		_forms.merge(LEADS,true)
	return _skills

static func ability(clip:String) -> String:
	skills()
	return str(_forms.find_key(clip)) if _forms.values().has(clip) else ""

static func clip_for(id:String) -> String:
	skills()
	return _forms.get(id,"")

static func title(clip:String, brief:=false) -> String:
	if brief and TITLES.has(clip):
		return TITLES[clip]
	if BASE.has(clip):
		return BASE[clip]
	var key:=ability(clip)
	return skills().get(key,{}).get("name",clip)

static func ordered(available:Array) -> Array:
	# 兼容最初的 1–7 和林冲、鲁智深的 8、9、0、减号。
	var order:=available.duplicate()
	if order.size()>8 and "BasicStrike" in order:
		order.erase("BasicStrike")
		order.append("BasicStrike")
	return order

static func actor_for(key:String) -> String:
	return {"gongsun":"gongsun_sheng","linchong":"lin_chong","liutang":"liu_tang"}.get(key,key)
