extends RefCounted
## Numeric captions are shared with the local defense designer.
const FIELDS := {
	"hp":"生命","atk":"攻击","defense":"护甲","range":"攻击距离","cd":"攻击间隔（秒）","speed":"移速",
	"radius":"范围","damage":"伤害","dmg":"伤害","duration":"持续时间","dur":"持续时间","heal":"治疗",
	"pct":"比例","stun":"眩晕时间","bonus":"加成","count":"数量","slow":"减速","mult":"倍率",
	"delay":"延时","dist":"距离","width":"宽度","dps":"每秒伤害","amount":"数值","chance":"概率",
	"lifesteal":"吸血","atk_mult":"攻击倍率","speed_mult":"速度倍率","armor":"护甲","shield":"护盾",
	"amp":"增幅","amp_dur":"增幅时长","arc":"弧度","atk_add":"增加攻击","atk_cd_mult":"攻速间隔倍率",
	"atkspeed":"攻速","atkspeed_add":"增加攻速","axe_chance":"掷斧概率","axe_radius":"飞斧范围",
	"bash_chance":"击晕概率","bash_dur":"击晕时间","beast_count":"兽群数量","blind":"致盲",
	"bonus_cav":"克骑","cav_bonus":"克骑","buff_dur":"增益时间","cavalry_stacks":"骑兵层数",
	"charge_recovery":"充能间隔","counter_push":"反击击退","counter_radius":"反击范围",
	"crit_chance":"暴击概率","crit_mult":"暴击倍率","dash_gap":"冲刺间距","def_down":"削减护甲",
	"def_down_dur":"破甲时长","disarm":"缴械","dot_dur":"持续伤害时长","dot_tick":"伤害间隔",
	"dot_total":"持续总伤害","drop":"地火间隔（秒）","echo":"回响","evasion":"闪避","falloff":"衰减",
	"hex":"变形","hp_add":"增加生命","hp_mult":"生命倍率","jump":"跳跃距离","jumps":"跳跃次数",
	"len":"长度","lock_shots":"锁定次数","max_charges":"最大充能","max_stacks":"最大层数",
	"on_hit_dmg":"命中伤害","on_hit_slow":"命中减速","on_hit_slow_dur":"命中减速时长",
	"tide_bonus":"水刀每级加攻","tide_reach":"水刀距离","tide_angle":"水刀角度",
	"patch_dur":"地面持续时间","patch_r":"地面范围","proj_speed":"弹速","proj_speed_mult":"弹速倍率",
	"pull_dist":"牵引距离","pulse":"脉冲间隔","push":"击退","push_range":"击退距离",
	"range_add":"增加射程","ranged_reach":"远程距离","regen":"回血","root":"定身",
	"self_atk":"自身攻击","self_dur":"自身增益时长","self_lifesteal":"自身吸血",
	"self_lifesteal_dur":"自身吸血时长","self_reduction":"自身减伤","self_reduction_dur":"自身减伤时长",
	"self_shield":"自身护盾","self_shield_dur":"自身护盾时长","silence":"沉默","slow_dur":"减速时长",
	"stack_dur":"层数持续时间","strike_bonus":"攻击加成","taunt":"嘲讽","tick":"间隔",
	"wall_dur":"屏障时长","ward_dur":"守卫时长","ward_radius":"守卫范围","windup":"蓄力",
	"active_heal":"主动治疗","attack_miss":"攻击落空","attack_slow":"降低攻速","aura_power":"光环强度",
	"cleave":"溅射","copy_atk_mult":"分身攻击倍率","copy_hp_mult":"分身生命倍率","copy_mult":"分身倍率",
	"counter_dmg":"反击伤害","counter_stun":"反击眩晕","heal_frac":"治疗比例","heal_pct":"治疗百分比",
	"hero_burst":"英雄爆发","hero_dot":"英雄持续伤害","hero_reduction":"英雄减伤","hi":"上限",
	"visual_scale":"外观倍率","radius_growth":"范围增幅","cast_range_growth":"施法距离增幅","len_growth":"长度增幅",
	"cast_range":"施法距离","width_growth":"宽度增幅","lo":"下限","move":"移动","reduction":"减伤","speed_aura":"移速光环","troop_reduction":"士卒减伤"
}

# A custom set may replace the numbers embedded in authored prose. Use its
# values directly, without parsing the original language or altering a replay.
const ACTIONS := {
	"song_rally":"周围友军回血并提升攻击，与 R 的主动效果共享冷却。",
	"song_banner":"依次插下忠旗与义旗。两旗均可减伤，忠旗回血，义旗加快攻击。",
	"song_fire":"在指定区域持续灼烧敌军。",
	"song_lead":"常驻属性与全军移速增益。主动为全图友方英雄回血、解除控制，与 Q 共享冷却。",
	"lin_thrust":"向前突刺，击退普通步卒，削弱骑兵和敌将的护甲。",
	"lin_sweep":"短时减伤，首次近身受伤时反击、击退并眩晕攻击者。",
	"lin_predator":"连续攻击同一目标积层，触发时追加伤害并回复生命。",
	"lin_chrono":"突进至敌将身旁决斗。目标战死则恢复生命并刷新 Q/W。",
	"hua_blink":"闪至目标位置，短时提高闪避和移速。",
	"hua_rain":"箭雨立即命中并减速，箭簇落地后继续灼伤。",
	"hua_pin":"指定单体定身，后续攻击无视距离追射。",
	"hua_blade":"蓄力射杀普通兵，敌将按最大生命受伤并持续流血。",
	"li_axes":"飞斧环绕自身，持续打击并减速敌人，自身减伤。",
	"li_charge":"蓄力向前冲锋，撞击并减速沿途敌军。",
	"li_brawn":"提高生命、攻击与吸血，普通攻击有机会向周围敌人掷斧。",
	"li_fury":"短时提高攻击与吸血。",
	"gong_blackrain":"在指定区域降下黑雨，持续伤敌，降低攻速和命中。",
	"gong_icewall":"筑起阻路冰墙并伤害、减速敌军。",
	"gong_slow":"召来兽群向前奔袭，击退并减速敌人。",
	"gong_dragon":"召来金龙助战，生命和攻击取决于召唤者。",
	"wu_tigers":"召来猛虎助战，继承施法者的生命和攻击。",
	"wu_wine":"饮酒后，移速和攻速各自在上下限之间随机变化。",
	"wu_blades":"双刀横扫附近敌军，削弱护甲并致盲。",
	"wu_drunkgod":"普攻常驻溅射。主动期间免疫物理伤害，命中叠加攻击，结束时将挡下的部分伤害转为生命。"
}

# Retain fields in round trips with the classic designer. Dim a fallback
# when a ranked or another explicit value takes precedence in this version.
static func inactive(id:String, field:String, values:Dictionary)->bool:
	var kind:String=values.get("kind","")
	match field:
		"cd":return kind=="passive" and str(values.get("active_kind","")).is_empty() and id!="guan_sheng_w"
		"width":return id=="hua_blink" and not values.has("dmg")
		"dmg":return kind in ["fire_dot","black_rain"] and (values.has("dps") or values.has("dps_ranks"))
		"dur":return values.has("dur_ranks")
		"atk","hp":return kind=="summon" and values.get("copy_caster",false)
	return false

static func caption(key:String)->String:
	if key=="range":return "距离上限"
	return String(FIELDS.get(key,key))

static func numeric(value:Variant) -> String:
	if value is float or value is int:return String.num(float(value),3).trim_suffix(".0")
	if not value is Array:return ""
	var parts:=PackedStringArray()
	for n in value:
		if not (n is float or n is int):return ""
		parts.append(String.num(float(n),3).trim_suffix(".0"))
	return "/".join(parts)

static func parameters(id:String, data:Dictionary, base:Dictionary) -> String:
	if base.is_empty():return ""
	var effect:Dictionary=data.get("effect",{})
	var old:Dictionary=base.get("effect",{})
	var modified:=PackedStringArray()
	var rest:=PackedStringArray()
	for key in ["radius","charge_recovery"]:
		var amount:=numeric(data.get(key,0))
		if amount!=numeric(base.get(key,0)):
			modified.append(Localize.text(FIELDS[key])+" "+amount)
	for key in old:
		if inactive(id,key,effect):continue
		var amount:=numeric(effect.get(key))
		if amount=="":continue
		var changed:=amount!=numeric(old[key])
		if key=="atk_add" and data.get("passive",false):amount=numeric(Defs.passive_attack(id,effect))
		var stem:=String(key).trim_suffix("_ranks")
		var item:=Localize.text(caption(stem))+" "+amount
		if changed:modified.append(item)
		else:rest.append(item)
	if modified.is_empty():return ""
	modified.append_array(rest)
	var body:=Localize.text("本局基础值")+"  "+" · ".join(modified)
	var action:=String(ACTIONS.get(id,""))
	if action!="":
		var translated:=Localize.text(action)
		if Localize.locale.begins_with("zh") or translated!=action:
			body=translated+"\n"+body
	return body


# 原驻守提示按整点列三档，秒数保留数据中的小数位。只格式化本局数据，
# 绝不把显示值传回技能表。自定义属性走 parameters，图鉴继续用详细摘要。
static func _active_steps(value: float) -> String:
	return "%d/%d/%d" % [roundi(value), roundi(value * 1.4), roundi(value * 1.8)]


static func defense_levels(id: String, data: Dictionary) -> String:
	var e: Dictionary = data.get("effect", {})
	if id not in ACTIONS or e != Defs.ABILITIES.get(id, {}).get("effect", {}):
		return Defs.ability_levels(id, data)
	match id:
		"song_rally":
			var mults := PackedStringArray()
			for m in e.atk_mult_ranks:
				mults.append(String.num(float(m), 3))
			return Localize.format_text("回血 %s　攻×%s/%ss(固定)", [_active_steps(e.heal), "/".join(mults), str(e.dur)])
		"song_lead":
			return Localize.format_text("攻+%s　", Defs._l3p(Defs.passive_attack(id,e))) + Localize.format_text("血+%s　", Defs._l3p(e.hp_add)) + Localize.format_text("回血+%s/s　", Defs._l3p(e.regen))
		"lin_sweep":
			var reduction: Array = e.reduction_ranks
			var damage: Array = e.counter_dmg_ranks
			var stun: Array = e.counter_stun_ranks
			return Localize.format_text("架枪%ss·减伤%d/%d/%d%%·首次近身反刺%d/%d/%d伤·晕%s/%s/%ss", [
				str(e.dur), int(reduction[0] * 100.), int(reduction[1] * 100.), int(reduction[2] * 100.),
				int(damage[0]), int(damage[1]), int(damage[2]), str(stun[0]), str(stun[1]), str(stun[2])])
		"lin_chrono":
			var duration: Array = e.dur_ranks
			var reduction: Array = e.reduction_ranks
			var speed: Array = e.atkspeed_ranks
			var heal: Array = e.heal_pct_ranks
			return Localize.format_text("只点敌将·%d范围·%d/%d/%ds·减伤%d/%d/%d%%·攻速+%d/%d/%d%%·阵亡回%d/%d/%d%%并刷新Q/W", [
				int(e.cast_range), int(duration[0]), int(duration[1]), int(duration[2]),
				int(reduction[0] * 100.), int(reduction[1] * 100.), int(reduction[2] * 100.),
				int((speed[0] - 1.) * 100.), int((speed[1] - 1.) * 100.), int((speed[2] - 1.) * 100.),
				int(heal[0] * 100.), int(heal[1] * 100.), int(heal[2] * 100.)])
		"hua_blink", "hua_pin", "hua_blade":
			return "" # 行内原说明已包含这三招的分级信息
		"hua_rain", "li_charge", "wu_blades":
			var suffix := ""
			if e.has("dot_total"):
				suffix += Localize.format_text("　续 %ss 共 %s", [str(e.dot_dur), _active_steps(e.dot_total)])
			if e.has("def_down"):
				suffix += Localize.format_text("　削甲 %d/%d/%d", [int(e.def_down[0]), int(e.def_down[1]), int(e.def_down[2])])
			if e.has("blind"):
				suffix += Localize.format_text("　致盲 %ss(攻击必失)", str(e.blind))
			return Localize.format_text("伤害 %s%s", [_active_steps(e.dmg), suffix])
		"li_axes":
			return Localize.format_text("每跳 %s ×%ss", [_active_steps(e.dmg), str(e.dur)]) + Localize.format_text("·减伤%d%%/%ss", [int(e.self_reduction * 100.), str(e.self_reduction_dur)])
		"li_fury":
			return Localize.format_text("攻+%s　吸血%d%%/%ss(固定)", [_active_steps(e.atk_add), int(e.lifesteal * 100.), str(e.dur)])
		"wu_tigers":
			var hp: Array = e.copy_hp_mult
			var attack: Array = e.copy_atk_mult
			var stats := Localize.format_text("血=本体%d/%d/%d%%·攻=本体%d/%d/%d%%", [
				int(hp[0] * 100.), int(hp[1] * 100.), int(hp[2] * 100.), int(attack[0] * 100.), int(attack[1] * 100.), int(attack[2] * 100.)])
			return Localize.format_text("召%d只·%s·持续%s", [int(e.count), stats, "%ds" % int(e.dur)])
		"wu_wine":
			return Localize.format_text("移/攻速随机 ×%.1f~%.1f / ×%.1f~%.1f / ×%.1f~%.1f　%ss", [
				e.lo[0], e.hi[0], e.lo[1], e.hi[1], e.lo[2], e.hi[2], str(e.dur)])
		"wu_drunkgod":
			var cleave: Array = e.cleave_ranks
			var duration: Array = e.dur_ranks
			return Localize.format_text("被动分裂%d/%d/%d%%·主动物免%s/%s/%ss·每击+%d/%d/%d攻(最多%d层)·结束挡伤50%%转血", [
				int(cleave[0] * 100.), int(cleave[1] * 100.), int(cleave[2] * 100.),
				str(duration[0]), str(duration[1]), str(duration[2]), int(e.bonus[0]), int(e.bonus[1]), int(e.bonus[2]), int(e.max_stacks)])
	return Defs.ability_levels(id, data)
