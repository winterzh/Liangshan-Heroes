extends RefCounted
## 驻守战出征参数。判定只读已选参数，不访问关卡的随机出兵表。
const TRIALS = preload("res://chronicle/core/trial_challenges.gd")
const PREFS := ["defense_waves","defense_random","defense_rand_waves","defense_interval","defense_rotation",
	"scale_on","enemy_mult","hero_mult","hero_mult_touched","ai_friendly","auto_camera","reveal_map"]
const MULTIPLIERS := ["scale_on","enemy_mult","hero_mult","hero_mult_touched"]

static func active(options:Dictionary)->bool:
	return options.get("id","") in ["skirmish","custom_defense"]

static func trial(config:Dictionary)->bool:
	if config.get("trial_id","") != TRIALS.TWIN_SHOALS_ID:return false
	var fixed:Dictionary=TRIALS.twin_shoals_config()
	# 名称或一组波次相同，不代表经济、数值与英雄限制也相同。
	for k in ["waves","start_gold","start_wood","hero_cap","pop_cap","units","abilities","fixed_scale"]:
		if config.get(k)!=fixed[k]:return false
	return true

static func bracket(options:Dictionary)->String:
	match options.get("id",""):
		"skirmish":
			if options.get("defense_random",false):return "random"
			return "classic"+str(int(options.get("defense_waves",30)))
		"custom_defense":return "trial" if trial(options.get("custom_config",{})) else "custom"
	return ""

static func caption(options:Dictionary)->String:
	match bracket(options):
		"classic20":return "速战"
		"classic30":return "经典"
		"classic60":return "史诗"
		"random":return "随机驻守"
		"trial":return "双滩告急"
		"custom":return str(options.get("custom_config",{}).get("name","自定义据守"))
	return ""

static func remember(options:Dictionary)->Dictionary:
	if not active(options):return {}
	var result:={"id":options.id}
	for k in PREFS+["fixed_scale","custom_config","auto_micro_level"]:
		if options.has(k):result[k]=options[k]
	# 再战使用上局设置。指定种子仅用于当场重试、读档和显式复盘。
	return result.duplicate(true)

static func defaults(previous:Dictionary,options:Dictionary)->Dictionary:
	var p:=previous.duplicate(true)
	var fixed:bool=bool(options.get("fixed_scale",false)) or bool(options.get("custom_config",{}).get("fixed_scale",false))
	for key in PREFS:
		if key in MULTIPLIERS and fixed:continue
		if key.begins_with("defense_") and options.get("id")!="skirmish":continue
		if options.has(key):p[key]=options[key]
	return p

static func slot_note(b)->String:
	var name:=caption(b.options)
	var total:=int(b.level.presence_wave_total())
	var wave:=int(b.level.presence_wave())
	var hall=b.level.hall
	var percent:=preload("res://chronicle/defense/chronology.gd").health(hall)
	var text:="%s  %d/%d 波  忠义堂 %d%%"%[name,wave,total,clampi(percent,0,100)]
	if wave<total:text+="  下波 %d 秒"%ceili(maxf(0.,b.level._wave_t))
	else:text+="  清剿残敌"
	return text
