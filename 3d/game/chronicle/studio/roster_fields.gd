extends RefCounted
## 表单和运行时共用效果白名单。数组的长度和可选值由实际技能决定。
const Book = preload("res://chronicle/studio/roster_book.gd")
const Rules = preload("res://chronicle/scenarios/overrides.gd")
const UNIT_PAGES := ["战斗属性","生产与营造","技能配置","立绘与模型"]
const SPELL_PAGES := ["基本属性","效果参数","所属单位"]
const COMBAT := [
	["军力",["hp","atk","defense","cd","range","speed","radius","sight"]],
	["身份与兵器",["hero","ranged","cavalry","worker","melee_switch","proj_kind"]],
	["战法",["bonus_cav","splash","aura","aura_r","aura_p","bonus_hero"]]]
const ECONOMY := [
	["训练",["trained_at","train_time","cost_gold","cost_wood","pop","min_age","hero_trainable","provides_pop"]],
	["营造",["building","buildable","build_order","build_time","garrison_cap","drop_off","is_main_base","is_altar"]]]
const BASICS := ["cd","radius","targeted","weak_global","passive","color"]
const LABELS := {
	"name":"名称","hp":"生命","atk":"攻击","defense":"护甲","cd":"攻击间隔","range":"攻击距离","speed":"移速",
	"radius":"体型半径","sight":"视野格数","hero":"英雄","ranged":"远程","cavalry":"骑兵","worker":"工人",
	"melee_switch":"可拔刀","proj_kind":"弹道","bonus_cav":"克骑倍率","splash":"溅射半径","bonus_hero":"克将倍率",
	"aura":"光环","aura_r":"光环半径","aura_p":"光环倍率","trained_at":"训练地点","train_time":"训练耗时",
	"cost_gold":"造价·金","cost_wood":"造价·木","pop":"占用人口","min_age":"时代门槛","hero_trainable":"可招募英雄",
	"building":"建筑","buildable":"可建造","provides_pop":"提供人口","build_order":"建造顺序","build_time":"建造耗时",
	"garrison_cap":"驻军容量","drop_off":"卸货点","is_main_base":"主基地","is_altar":"祭坛",
	"ability":"主技能","abilities":"技能组","targeted":"指定目标","weak_global":"弱托管全屏","passive":"被动",
	"color":"技能颜色","desc":"技能说明","cast_windup":"施法前摇","charge_recovery":"蓄能用时","max_charges":"蓄能上限",
	"combat_only":"仅战斗中","stats_damage":"统计伤害","hero_only":"限英雄","unit_team":"目标阵营","target":"目标方式",
	"kind":"效果类型","dmg":"伤害","heal":"治疗","dur":"持续时间","slow":"减速系数","slow_dur":"减速时长",
	"stun":"眩晕时长","self_atk":"自身攻倍","self_dur":"自身时长","lifesteal":"吸血","atk_mult":"攻击倍率",
	"atk_add":"攻击加成","hp_add":"生命加成","range_add":"射程加成","speed_mult":"移速倍率","dot_total":"持续伤害",
	"dot_dur":"伤害时长","len":"长度","width":"宽度","unit":"召唤单位","count":"召唤数量","active_heal":"主动治疗",
	"active_kind":"主动方式","allies":"影响友军","along_path":"沿途生效","amp":"伤害增幅","amp_dur":"增幅时长",
	"arc":"扇形夹角","atkspeed":"攻速","atkspeed_add":"攻速加成","attack_miss":"落空概率","attack_slow":"降低攻速",
	"aura_power":"光环强度","axe_art":"飞斧外观","axe_chance":"飞斧概率","axe_radius":"飞斧范围",
	"banner_variants":"军旗样式","bash_chance":"重击概率","bash_dur":"重击时长","beast_count":"兽群数量",
	"blind":"致盲时长","bolt_art":"飞弹外观","bonus":"额外倍率","buff_dur":"增益时长","cast_range":"施法距离",
	"cast_range_growth":"施法距离成长","cav_bonus":"克骑加成","cavalry_stacks":"骑兵叠层","cleanse_command_control":"解除控制",
	"cleave":"横扫倍率","copy_atk_mult":"分身攻击倍率","copy_caster":"复制施法者","copy_hp_mult":"分身生命倍率",
	"copy_mult":"分身倍率","counter_dmg":"反击伤害","counter_push":"反击击退","counter_radius":"反击范围",
	"counter_stun":"反击眩晕","crit_chance":"暴击概率","crit_mult":"暴击倍率","dash_gap":"突进间隔",
	"def_down":"降低护甲","def_down_dur":"破甲时长","disarm":"缴械时长","dispel":"驱散","dist":"位移距离",
	"dot_tick":"伤害间隔","dps":"每秒伤害","drop":"地火间隔","echo":"回响","evasion":"闪避","falloff":"衰减倍率",
	"fixed_geometry":"固定形状","follow":"跟随","heal_frac":"治疗比例","heal_pct":"回血比例","hero_burst":"英雄爆发",
	"hero_dot":"英雄灼伤","hero_reduction":"英雄减伤","heroes_only":"限英雄","hex":"变形时长","hi":"上限","lo":"下限",
	"homing":"追踪","jump":"跳跃距离","jumps":"弹射次数","lin_break":"破阵","lin_spear":"枪法专精",
	"lock_shots":"锁定箭数","max_stacks":"层数上限","move":"移动速度","on_hit_dmg":"命中伤害","on_hit_slow":"命中减速",
	"tide_bonus":"水刀每级加攻","tide_reach":"水刀距离","tide_angle":"水刀角度",
	"on_hit_slow_dur":"命中减速时长","orbit_art":"环刃外观","patch_dur":"地火时长","patch_r":"地火半径",
	"phys_immune":"物理免疫","proj_speed":"弹速","proj_speed_mult":"弹速倍率","pull_dist":"拖拽距离","pulse":"脉冲间隔",
	"push":"击退距离","push_range":"击退范围","radius_growth":"半径成长","ranged_reach":"远程射程",
	"reduction":"减伤","regen":"恢复","replace_existing":"替换旧召唤","root":"定身时长","scale_cast_range":"施法距离成长",
	"scale_len":"长度成长","scale_radius":"半径成长","self_lifesteal":"自身吸血","self_lifesteal_dur":"吸血时长",
	"self_reduction":"自身减伤","self_reduction_dur":"减伤时长","self_shield":"自身护盾","self_shield_dur":"护盾时长",
	"shield":"护盾","silence":"沉默时长","speed_aura":"移速光环","stack_dur":"叠层时长","strike_bonus":"首击加成",
	"summon_kind":"召唤类型","taunt":"嘲讽时长","tick":"生效间隔","troop_reduction":"士兵减伤",
	"visual_scale":"外观倍率","wall_dur":"阻挡时长","ward_dur":"阵法时长","ward_mode":"阵法方式","ward_radius":"阵法半径",
	"ward_style":"阵法样式","width_growth":"宽度成长","windup":"前摇时长","atk_cd_mult":"攻速间隔倍率",
	"hp_mult":"生命倍率","tint":"变身颜色"}
const KINDS := {
	"smite":"范围打击","rally":"鼓舞","haste":"疾行","fire_dot":"烈焰灼烧","self_buff":"自身强化",
	"summon":"召唤","debuff":"削弱","drag":"拖入水中","passive":"被动增益","sector_nuke":"扇形打击",
	"blink_shot":"跃射","charge":"冲锋","orbit_axes":"环刃","chrono":"时停","black_rain":"黑雨",
	"ice_wall":"冰墙","slow_aura":"减速光环","drunk_buff":"醉拳","drunk_god":"醉神","lin_guard":"架枪反击",
	"lin_duel":"单挑","weapon_toggle":"切换武器","path":"关卡事件","atkspeed":"攻速增益","beast_stampede":"群兽践踏",
	"blink":"瞬移","bolt":"飞弹","chain_nuke":"连锁打击","channel":"引导","echo":"回响","fire_line":"地火",
	"fire_trail":"火径","fissure":"裂地","global_nuke":"全图打击","heal_wave":"治疗波","hook":"钩索",
	"hua_pin_target":"锁定目标","hua_snipe":"狙击","invis":"隐身","knockback":"击退","line_nuke":"直线打击",
	"pull":"牵引","shield":"护盾","swap":"换位","transform":"变身","ward":"阵法"}
const CHOICES := {
	"aura":{"":"无","atk":"攻击光环","speed":"移速光环"},
	"proj_kind":{"":"默认","arrow":"弓箭","fireball":"火球","boulder":"巨石","bomb":"炸弹","magic":"雷球"},
	"min_age":{1:"一阶",2:"二阶",3:"三阶"},
	"target":{"point":"点地","unit":"单位"},"unit_team":{"enemy":"敌方","any":"任意"}}


static func caption(unit:bool, path:String) -> String:
	var part := path.get_slice(".",path.count("."))
	if not unit:
		if part=="radius":return "效果半径" if path.contains(".") else "技能范围"
		if part=="range":return "作用距离"
		if part=="cd" or part=="cd_ranks":return "冷却时间"
	var field := part.trim_suffix("_ranks")
	return LABELS.get(field,field)


static func types(book:Book, section:String, key:String, path:String) -> Dictionary:
	if section==Book.UNITS:return Rules._units.get(path,{})
	if path.begins_with("effect.form."):return Rules._forms[path.get_slice(".",2)]
	if path.begins_with("effect."):
		var kind:String = book.get_value(section,key,"effect.kind")
		return Rules._effects[kind].get(path.get_slice(".",1),{})
	return Rules._abilities.get(path,{})


static func spell_fields(d:Dictionary) -> Array:
	var result := BASICS.duplicate()
	result.append_array(["target","unit_team"])
	for key in d:
		if key not in result and key not in ["name","desc","effect"]:result.append(key)
	return result


static func effects(d:Dictionary) -> Array:
	var effect:Dictionary = d.get("effect",{})
	var kind := str(effect.get("kind",""))
	var result := []
	# 先展示该技能实际携带的数值，再列出同类技能允许的附加属性。
	for source in [effect,Rules._effects.get(kind,{})]:
		for key in source:
			if key=="kind":continue
			if key=="form":
				for part in Rules._forms:
					var field:String = "effect.form."+part
					if field not in result:result.append(field)
			elif "effect."+key not in result:result.append("effect."+key)
	return result


static func display(value:Variant) -> String:
	if value==null:return ""
	if value is Color:
		if maxf(value.r,maxf(value.g,value.b))>1.:return str(value)
		return "#"+value.to_html(not is_equal_approx(value.a,1.))
	if value is Array:
		var components := PackedStringArray()
		for v in value:components.append(display(v))
		return ", ".join(components)
	if value is float:return String.num(value,6)
	return str(value)


static func parse(path:String, raw:String, allowed:Dictionary) -> Dictionary:
	var s := raw.strip_edges()
	var part := path.get_slice(".",path.count("."))
	if path=="name" or path=="desc":return {"value":s}
	if part in ["color","tint"]:
		var c:Variant = Rules._color(s)
		return {"value":c} if c is Color else {"error":"色值可用 #RRGGBB、#RRGGBBAA 或四个分量。"}
	if path=="abilities" or allowed.has(TYPE_ARRAY) and (s.contains(",") or s.contains("，") or not (allowed.has(TYPE_INT) or allowed.has(TYPE_FLOAT))):
		var parts := s.replace("，",",").split(",")
		var list := []
		for piece in parts:
			var token := piece.strip_edges()
			if path=="abilities":
				if token!="":list.append(token)
			elif part=="banner_variants":list.append(token)
			elif token.is_valid_float():list.append(token.to_float())
			else:return {"error":"请用逗号分隔每一级数值。"}
		if path!="abilities" and not allowed[TYPE_ARRAY].has(list.size()):
			return {"error":Localize.text("请按等级输入 %s 个数值。") % str(allowed[TYPE_ARRAY].keys()[0])}
		return {"value":list}
	if allowed.has(TYPE_FLOAT) or allowed.has(TYPE_INT):
		if not s.is_valid_float():return {"error":"请填写有效数字。"}
		var n := s.to_float()
		if not is_finite(n) or n<0. or n>100000.:return {"error":"数值超出可用范围。"}
		if allowed.has(TYPE_INT) and not allowed.has(TYPE_FLOAT):
			if n!=floorf(n):return {"error":"请填写整数。"}
			return {"value":int(n)}
		return {"value":n}
	return {"value":s}
