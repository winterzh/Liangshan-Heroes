extends RefCounted
## 只从本作脚本或宿主给出的快照取数。序号是叙事顺序，不是文件编号。
const ORDER := ["level6","level1","level7","level2","level3","level4","level8","level5"]
const ORDINAL := ["一","二","三","四","五","六","七","八"]
const LOCATIONS := ["野猪林","黄泥冈","快活林","江州城","祝家庄","卧牛坡","翠云楼","梁山泊"]
const MODELS := {
	"gongsun_sheng":"gongsun","lin_chong":"linchong","liu_tang":"liutang",
	"liang_dao":"guard","guan_dao":"imperial","gongsun":"gongsun","linchong":"linchong",
	"liutang":"liutang","guard":"guard","imperial":"imperial"
}
const ROUTES := [
	["大闹野猪林","沧州道","lu_zhishen","鲁智深","林冲被押往沧州，行至密林深处，两个公人起了歹心。","护送林冲脱险。","林冲或鲁智深阵亡，或救援不及。","林冲脱险，沧州路远。东溪村里，晁盖正与众人商量一桩大事。"],
	["智取生辰纲","济州境","chao_gai","晁盖","七星聚在黄泥冈。日头正盛，杨志押着生辰纲来到松林。","夺下生辰纲，护送车辆离岗。","生辰纲遭夺回或关键好汉阵亡。","七星得手，同投梁山。孟州城外，施恩向武松说起快活林的旧事。"],
	["醉打蒋门神","孟州道","wu_song","武松","蒋门神强占快活林，施恩向武松求助。","击败蒋门神，替施恩讨还快活林。","武松力竭倒地。","武松替施恩讨回快活林。浔阳楼上一首反诗，又将江州搅得风云激荡。"],
	["劫江州法场","浔阳江","li_kui","李逵","宋江与戴宗被押赴法场。众好汉藏在江州城中，等候动手的时机。","救下宋江与戴宗，护送二人登船。","宋江或戴宗遇害，或未能劫下法场。","众人离开江州。时迁被扣在祝家庄，宋江领兵赶往独龙冈。"],
	["三打祝家庄","独龙冈","song_jiang","宋江","祝家庄地势险要，时迁等人身陷庄中。","攻下祝家庄，救出被扣的兄弟。","宋江阵亡或梁山前营失守。","祝家庄破，兄弟团聚。呼延灼率连环马来势汹汹，徐宁赶来助阵。"],
	["大破连环马","梁山北","xu_ning","徐宁","连环马压向中军，徐宁奉命传授钩镰之法。","破官军铁骑，攻下大营。","宋江阵亡或梁山中军失守。","官军铁骑溃散。大名府中，卢俊义蒙冤，梁山众人约定元宵夜入城。"],
	["智取大名府","北京大名府","lu_junyi","卢俊义","元宵灯火照满大名府。城内城外的好汉分头接应。","救出卢俊义与石秀。","两人遇害或梁山营寨失守。","卢俊义和石秀回到梁山。高太尉亲领官军，战船已抵水泊。"],
	["三败高太尉","八百里","song_jiang","宋江","官军水陆并进，梁山水寨迎来最后一场大战。","守住忠义堂，击退官军。","宋江阵亡或忠义堂失守。","梁山泊重归宁静。回看聚义录，可重走旧路，补齐尚缺的演义印。"]
]
const SUPPORT_ORDER := ["naval_ambush","fire_wind","shi_scout","pincer","flank_supply","disguise","chao_rally","old_friends","south_camp"]
var data: Dictionary
var levels := {}
var records: Dictionary
var slots: Array
var units: Dictionary
var abilities: Dictionary
var items: Dictionary
var stars: Dictionary
var lore: Dictionary
var support_labels: Dictionary
var history: Dictionary
var rewards: Dictionary
var scripts := {}
var chapter_definitions := {}
var display_meshes := {}

func local(id: String) -> Script:
	if not scripts.has(id):
		var path := "res://chronicle/core/"+id+".gd"
		scripts[id] = load(path) if ResourceLoader.exists(path) else null
	return scripts[id]

func constant(id: String, key: String) -> Dictionary:
	var script := local(id)
	if script==null:
		return {}
	var values: Dictionary = script.get_script_constant_map()
	return values.get(key,{}) if values.get(key) is Dictionary else {}

func setup(snapshot: Dictionary) -> void:
	data = snapshot
	chapter_definitions.clear()
	records = data.get("records",{})
	history = data.get("history",{})
	rewards = constant("campaign_tactics","REWARDS")
	slots = data.get("slots",[]).duplicate(true)
	var classic:Variant=data.get("defense_continue")
	if classic is Dictionary and not classic.is_empty() and classic.get("valid",true):
		var exists:=slots.any(func(row):return row is Dictionary and str(row.get("slot",""))=="classic")
		if not exists:
			var entry:Dictionary=classic.duplicate(true)
			entry.slot="classic"
			slots.append(entry)
	var entries: Variant = data.get("levels",{})
	if entries.is_empty() and local("campaign"):
		entries = local("campaign").get_script_constant_map().get("LEVELS",[])
	var index: Dictionary = {}
	var story := constant("campaign_chronicle","CHAPTER_DATA")
	if entries is Array:
		for entry in entries:
			if entry is Dictionary:
				index[entry.get("id","")] = entry
	elif entries is Dictionary:
		index = entries
	for i in ORDER.size():
		var id: String = ORDER[i]
		var row: Array = ROUTES[i]
		var level := {
			"id":id,"title":row[0],"region":row[1]+" · "+LOCATIONS[i],"hero_key":row[2],
			"hero_name":row[3],"sub":row[4],"core_goal":row[5],"fail_condition":row[6],
			"epilogue":row[7],"threat":"","story_goals":[],"unlocked":true,"heroes":[]
		}
		var given: Dictionary = index.get(id,{})
		if story.has(id):
			level.merge(story[id],true)
		if id=="level8" and level.region=="北京府 · 大名城":
			# 统一采用蔡福、蔡庆等人物小传中的地名，并点出当幕地标。
			level.region = row[1]+" · "+LOCATIONS[i]
		level.merge(given,true)
		var path := str(given.get("script",""))
		if path.begins_with("res://chronicle/core/levels/") and ResourceLoader.exists(path):
			var chapter = load(path).new()
			if chapter.has_method("campaign_briefing"):
				level.merge(chapter.campaign_briefing(),true)
			if chapter.has_method("campaign_story_goals"):
				level.story_goals = chapter.campaign_story_goals()
			if chapter.has_method("intro_lines"):
				level.intro_lines = chapter.intro_lines()
			if chapter.has_method("campaign_enemy_hp_mult") and chapter.has_method("campaign_enemy_atk_mult"):
				level.scaling = {}
				for mode in ["easy","normal","hard"]:
					level.scaling[mode] = [roundi(100.*chapter.campaign_enemy_hp_mult(mode)),roundi(100.*chapter.campaign_enemy_atk_mult(mode))]
		if given.get("briefing") is Dictionary:
			level.merge(given.briefing,true)
		if given.has("story_goals"):
			level.story_goals = given.story_goals
		levels[id] = level
	units = data.get("units",{}) if data.has("units") else constant("defs","UNITS")
	abilities = data.get("abilities",{}) if data.has("abilities") else constant("defs","ABILITIES")
	items = data.get("items",{}) if data.has("items") else constant("defs","ITEMS")
	stars = data.get("stars",{}) if data.has("stars") else constant("bios","STAR")
	lore = data.get("lore",{}) if data.has("lore") else constant("lore_data","CHAPTERS")
	support_labels = data.get("support_labels",{}) if data.has("support_labels") else constant("campaign_support","LABELS")

func record(id: String) -> Dictionary:
	return records.get(id,{})

func chapter_data(id: String) -> Dictionary:
	# 各幕可改技能、替换技能槽、加入战船。隔离副本，避免翻阅后改变常规图鉴和实战数据。
	if chapter_definitions.has(id):
		return chapter_definitions[id]
	var people:=units.duplicate()
	var methods:=abilities.duplicate()
	var path:=str(levels.get(id,{}).get("script",""))
	if path.begins_with("res://chronicle/core/levels/") and ResourceLoader.exists(path):
		var chapter=load(path).new()
		if chapter.has_method("apply_overrides"):
			var actors:=constant("defs","UNITS").duplicate(true)
			var abilities_copy:=constant("defs","ABILITIES").duplicate(true)
			chapter.apply_overrides(actors,abilities_copy)
			for key in actors:
				if actors[key]!=people.get(key):people[key]=actors[key]
			for key in abilities_copy:
				if abilities_copy[key]!=methods.get(key):methods[key]=abilities_copy[key]
	var page:={"units":people,"skills":methods}
	chapter_definitions[id]=page
	return page

func chapter_skills(id: String) -> Dictionary:
	var level: Dictionary = levels[id]
	if level.has("skill_rows"):
		return level.skill_rows
	var source:Dictionary=chapter_data(id).skills
	var rows:={}
	for key in level.get("skills",[]):
		rows[key] = source.get(key,{})
	level.skill_rows = rows
	return rows

func skill_owner(id:String,ability:String) -> Dictionary:
	# 黄泥冈简报列出四位好汉的技能，序号不等于实战键位。
	var level:Dictionary=levels[id]
	var people:Dictionary=chapter_data(id).units
	var preferred:Array=[level.get("hero_key",""),level.get("partner_key","")]
	preferred.append_array(level.get("heroes",[]))
	# 同幕可有多人同会一招，优先显示技能所属武将，并核对其实际槽位。
	for key in people:
		if ability.begins_with(str(key)+"_"):
			preferred.push_front(key)
	preferred.append_array(people.keys())
	for key in preferred:
		var person:Dictionary=people.get(key,{})
		var slots_in_use:Array=person.get("abilities",[])
		var slot:=slots_in_use.find(ability)
		if slot<0 and slots_in_use.is_empty() and person.get("ability","")==ability:
			slot=0
		if slot>=0:
			return {"owner":key,"slot":slot}
	return {}

func recommended() -> String:
	for criterion in ["cleared","story_complete",""]:
		for id in ORDER:
			if levels[id].unlocked and not record(id).get(criterion,false):
				return id
	return ORDER[0]

func chapter_name(id: String) -> String:
	var i := ORDER.find(id)
	return "第"+ORDINAL[i]+"幕  "+levels[id].title if i>=0 else str(id)

func stats(id: String) -> Array:
	var result := record(id)
	var ids: Array = result.get("best_goal_ids",[])
	var total := int(result.get("story_total",0))
	if total<=0:
		total = levels[id].story_goals.size()
	var done := int(result.get("best_done",ids.size()))
	return [done,total]

func joined() -> Array:
	var names := []
	for id in ORDER:
		if not record(id).get("cleared",false):
			continue
		for key in levels[id].get("heroes",[]):
			if key not in names:
				names.append(key)
	return names

func goal_name(id: String, key: String) -> String:
	for goal in levels[id].story_goals:
		if goal is Dictionary and goal.get("id","")==key:
			return goal.get("label",goal.get("text",key))
	return key

func rewards_for(id: String) -> Array:
	if not rewards.has(id):
		return []
	var target: Dictionary = rewards[id]
	var rec := record(id)
	return [
		{"key":target.clear,"target":target.target,"condition":"通关本幕","earned":rec.get("cleared",false)},
		{"key":target.special,"target":target.destination,"condition":goal_name(id,target.goal),"earned":rec.get("cleared",false) and rec.get("earned_tactic","")==target.special}
	]

func support_sources(id:String)->Dictionary:
	var found:={}
	for origin in ORDER:
		for reward in rewards_for(origin):
			if reward.target==id:
				found[reward.key]=reward.merged({"origin":origin})
	return found

func time_label(seconds: int) -> String:
	if seconds<=0:
		return "—"
	return "%d:%02d"%[floori(seconds/60.),seconds%60]

func mode_name(id: String) -> String:
	if id in ORDER:
		return chapter_name(id)
	return {"skirmish":"驻守战","skirmish_ai":"1v1 对战","custom_defense":"自定义据守","scenario":"自定义关卡","twin_shoals_trial":"双滩告急"}.get(id,id)

func difficulty_label(value: String) -> String:
	return {"easy":"简单","normal":"普通","hard":"困难","":"—"}.get(value,value)

func support(id: String) -> Array:
	if data.get("support",{}).has(id):
		return data.support[id]
	var tactics := local("campaign_tactics")
	if tactics and tactics.has_method("options"):
		return tactics.call("options",id,records)
	return []

func preferred(id: String, choice := "") -> String:
	var list := support(id)
	if list.is_empty():
		return ""
	for item in [choice,data.get("remembered",{}).get(id,"")]+SUPPORT_ORDER:
		if item in list:
			return item
	return list[0]

func describe(key: String) -> Array:
	var detail: Variant = support_labels.get(key,[key,""])
	if detail is Dictionary:
		return [detail.get("title",key),detail.get("description","")]
	return detail

func display(key: String) -> String:
	if stars.has(key):
		var bios := local("bios")
		if bios and bios.has_method("star_name"):
			return str(bios.call("star_name",key))
		if stars[key] is Dictionary:
			return stars[key].get("name",key)
	for row in ROUTES:
		if key==row[2] and not units.has(key):
			return row[3]
	return str(units.get(key,{}).get("name",key))

func slot_title(slot: Dictionary) -> String:
	var id := str(slot.get("id",""))
	if str(slot.get("slot",""))=="classic":return "经典驻守 · 专属进度"
	if slot.has("title"):
		return slot.title
	if id in ORDER:
		return chapter_name(id)
	return {"skirmish":"驻守战","skirmish_ai":"两军对战","custom_defense":"自定义据守","scenario":"自定义关卡"}.get(id,"续战存档")

func slot_note(slot: Dictionary, detailed:=true) -> String:
	var lines := PackedStringArray()
	for key in (["stamp","note"] if detailed else ["stamp"]):
		if not str(slot.get(key,"")).is_empty():
			lines.append(str(slot[key]))
	if slot.has("elapsed"):
		var seconds := maxi(0,int(slot.elapsed))
		var duration:="%02d:%02d"%[floori(seconds/60.),seconds%60]
		if seconds>=3600:duration="%d:%02d:%02d"%[floori(seconds/3600.),floori(seconds/60.)%60,seconds%60]
		lines.append(duration)
	if slot.get("backup",false):
		lines.append("备份")
	if not slot.get("valid",true):
		lines.append("暂不可读")
	return "    ·    ".join(lines)
