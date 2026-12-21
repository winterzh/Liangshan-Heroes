extends RefCounted
## 编辑器的事务只包含单位、技能和外观映射。不写入 Defs 或 Art，不要求地图已经可玩。
const Rules = preload("res://chronicle/scenarios/overrides.gd")
const Check = preload("res://chronicle/scenarios/checks.gd")
const Limits = preload("res://chronicle/defense/skill_limits.gd")
const UNITS := "units"
const SPELLS := "abilities"
const ALIAS := "sprite_alias"
const HISTORY := 96
const FALLBACK := {"hp":100,"atk":10,"cd":1.,"range":24,"speed":70,"aura_r":170,"aura_p":1.,"min_age":1,
	"bonus_cav":1.,"bonus_hero":1.,"vs_building":1.,"vs_hero":1.,"vs_tower":1.}
# _do_ability 和弹道结算会直接取这些值，不能在表单上清空为缺失字段。
const ESSENTIAL := {
	"rally":["heal","dur"],"haste":["speed_mult","dur"],"debuff":["slow","atk_mult","dur"],
	"smite":["dmg"],"drag":["dmg"],"charge":["dmg"],"sector_nuke":["dmg"],"orbit_axes":["dmg"],
	"bolt":["dmg","proj_speed"],"hook":["dmg","proj_speed"],"fissure":["dmg"],"knockback":["dmg"],
	"blink":["dmg"],"channel":["dmg"],"summon":["unit","count"]}
var data:Dictionary
var initial:Dictionary
var units:Array = []
var spells:Array = []
var usage := {}
var owners := {}
var _unit_rows := {}
var _spell_rows := {}
var _examples := {}
var undo:Array = []
var redo:Array = []
var error := ""


func setup(source:Dictionary) -> void:
	data = source.duplicate(true)
	initial = {}
	undo.clear()
	redo.clear()
	error = ""
	Rules._templates()
	for field in [UNITS,SPELLS,ALIAS]:
		if data.has(field) and data[field] is Dictionary:initial[field] = data[field].duplicate(true)
	_examples = {"slow_aura":{"effect":{"kind":"slow_aura","slow":.1},"passive":true,"targeted":false},
		"weapon_toggle":{"effect":{"kind":"weapon_toggle"},"targeted":false}}
	for id in Defs.ABILITIES:
		var effect:Dictionary = Defs.ABILITIES[id].effect
		if not _examples.has(effect.kind):_examples[effect.kind] = Defs.ABILITIES[id]
	usage.clear()
	_used(data.get("deploy"),Localize.text("开场"))
	if data.get("waves") is Array:
		for i in data.waves.size():
			var wave:Variant = data.waves[i]
			if not wave is Dictionary:continue
			_used(wave.get("groups"),Localize.text("第 %d 波") % (i+1))
			if wave.get("reinforce") is Dictionary:
				_used(wave.reinforce.get("units"),Localize.text("第 %d 波增援") % (i+1))
	_reindex()


func _used(rows:Variant, at:String) -> void:
	if not rows is Array:return
	for row in rows:
		if row is Dictionary and row.get("key") is String and not usage.has(row.key):
			usage[row.key] = at


func _reindex() -> void:
	_unit_rows = Defs.UNITS.duplicate()
	_spell_rows = Defs.ABILITIES.duplicate()
	for section in [UNITS,SPELLS]:
		var rows:Dictionary = _unit_rows if section==UNITS else _spell_rows
		var edits:Variant = data.get(section,{})
		if not edits is Dictionary:continue
		for key in edits:
			if Check.name_key(key) and edits[key] is Dictionary:
				rows[key] = rows.get(key,{}).merged(edits[key],true)
	units.clear()
	spells = _spell_rows.keys()
	owners.clear()
	for key in _unit_rows:
		var u:Dictionary = _unit_rows[key]
		if not u.has("res_kind"):units.append(key)
		for id in bound(key):
			if not owners.has(id):owners[id]=[]
			owners[id].append(key)
	units.sort_custom(_before)


func _before(a:String, b:String) -> bool:
	var i := rank_of(a)
	var j := rank_of(b)
	return i<j if i!=j else a<b


func rank_of(key:String) -> int:
	return int(Bios.STAR[key][0]) if key in Bios.STAR else 999


func bound(key:String) -> Array:
	var unit := row(UNITS,key)
	var result := []
	if unit.get("abilities") is Array:
		for id in unit.abilities:
			if id is String and id!="" and id not in result:result.append(id)
	var primary:Variant = unit.get("ability","")
	if primary is String and primary!="" and primary not in result:result.append(primary)
	return result


func owner(id:String, preferred:="") -> String:
	var keys:Array = owners.get(id,[])
	if preferred in keys:return preferred
	for key in keys:
		if key in usage:return key
	return keys[0] if keys else ""


func exists(section:String, key:String) -> bool:
	return key in (_unit_rows if section==UNITS else _spell_rows)


func row(section:String, key:String) -> Dictionary:
	# 调用方只读。实际编辑每次复制被修改的一行。
	return (_unit_rows if section==UNITS else _spell_rows).get(key,{})


func title(section:String, key:String) -> String:
	var text := str(row(section,key).get("name",""))
	if text=="":return key
	if data.get(section,{}).get(key,{}).has("name"):return text
	return Localize.text(text)


func group(key:String) -> String:
	var r := rank_of(key)
	if r<=36:return "天罡"
	if r<=108:return "地煞"
	var unit := row(UNITS,key)
	if unit.get("building",false):return "建筑"
	if unit.get("hero",false):return "英雄·大将"
	return "兵卒"


func model(key:String) -> String:
	var a:Variant = data.get(ALIAS,{}).get(key,key)
	return a if a is String and a in Defs.UNITS else ""


func edited(section:String, key:String) -> bool:
	return key in data.get(section,{}) or (section==UNITS and key in data.get(ALIAS,{}))


func changes(section:String) -> Array:
	var result:Array = data.get(section,{}).keys()
	if section==UNITS:
		for key in data.get(ALIAS,{}):
			if key not in result:result.append(key)
	result.sort()
	return result


func get_value(section:String, key:String, path:String) -> Variant:
	if path==ALIAS:return model(key)
	var item := row(section,key)
	if section==UNITS:
		if path=="defense":return Defs.armor_for(key,item)
		if path=="radius" and not item.has(path):return 13 if item.get("hero",false) else 11
		if path=="proj_kind" and key=="siege_cata" and not item.has(path):return "boulder"
		if not item.has(path):return FALLBACK.get(path,null)
	elif path=="target":return item.get(path,"point")
	elif path=="unit_team":return item.get(path,"enemy")
	var value:Variant = item
	for part in path.split("."):
		if not value is Dictionary:return null
		value = value.get(part)
	return value


func _snapshot(section:String,key:String) -> Dictionary:
	var changes := {"section":section,"key":key}
	for kind in [section,ALIAS] if section==UNITS else [section]:
		if key in data.get(kind,{}):changes[kind] = data[kind][key]
	return changes


func _install(snapshot:Dictionary) -> void:
	var key:String = snapshot.key
	for kind in [snapshot.section,ALIAS] if snapshot.section==UNITS else [snapshot.section]:
		if snapshot.has(kind):
			if not data.has(kind):data[kind]={}
			data[kind][key] = snapshot[kind]
		elif data.has(kind):
			data[kind].erase(key)
			if data[kind].is_empty() and not initial.has(kind):data.erase(kind)
	# A copied skill and its optional loadout change are one undo entry.
	if snapshot.has("loadout"):_install(snapshot.loadout)


func _record(change:Dictionary, loadout:Dictionary={}) -> bool:
	var before := _snapshot(change.section,change.key)
	if not loadout.is_empty():
		before["loadout"] = _snapshot(UNITS,loadout.key)
		change["loadout"] = loadout
	if before==change:return true
	for item in [change,loadout]:
		for kind in [UNITS,SPELLS,ALIAS]:
			if item.has(kind) and not data.get(kind,{}).has(item.key) and data.get(kind,{}).size()>=512:
				error = "这一类已达 512 条上限。"
				return false
	# 记录均为只读快照，下一次写入重新复制单行，避免拖着整张地图进撤销栈。
	undo.append([before,change])
	if undo.size()>HISTORY:undo.pop_front()
	redo.clear()
	_install(change)
	_reindex()
	return true


func step(forward:bool) -> Dictionary:
	var source := redo if forward else undo
	var dest := undo if forward else redo
	if source.is_empty():return {}
	var entry:Array = source.pop_back()
	var change:Dictionary = entry[1 if forward else 0]
	_install(change)
	dest.append(entry)
	error = ""
	_reindex()
	return change


func _issue(section:String,key:String,fields:Dictionary,path:String) -> String:
	if fields.has("name") and (not Check.prose(fields.name,128) or fields.name.strip_edges().is_empty()):
		return "名称须为 1 至 128 字的纯文本。"
	var is_unit := section==UNITS
	if not Rules._row(fields,Rules._units if is_unit else Rules._abilities,data,"unit" if is_unit else "ability"):
		match path.get_slice(".",path.count(".")):
			"hp":return "生命须大于 0，最多 100000。"
			"speed":return "移速须在 0 至 2048 之间。"
			"min_age":return "时代只能选 1、2 或 3。"
			"garrison_cap":return "驻军容量须为 0 至 200 的整数。"
			"range","radius","splash","aura_r","cast_range","width","len","dist":return "距离须在 0 至 4096 之间。"
			"ability","abilities":return "请选择已有技能，按 Q、W、E、R 排列，最多四个。"
			"color","tint":return "请输入合法的十六进制色值或四个颜色分量。"
			"slow":
				if fields.get("effect",{}).get("kind","")=="slow_aura":return "减速光环每级至多减速三分之一。"
		return "请检查取值、等级数和引用。不可使用资源路径。"
	if not is_unit:
		var full:Dictionary = Defs.ABILITIES.get(key,{}).merged(fields,true)
		var problem := Limits.diagnose(key,full)
		if problem:return str(problem.error)
	return ""


func _change_kind(fields:Dictionary, base:Dictionary, kind:String) -> void:
	var sample:Dictionary = _examples[kind]
	fields["effect"] = sample.effect.duplicate(true)
	# 同时替换目标规则，避免从林冲单挑切到鼓舞后仍要指定敌方英雄。
	var fallback := {"passive":false,"targeted":false,"target":"point","unit_team":"enemy","hero_only":false,"combat_only":false}
	for key in fallback:
		var want:Variant = sample.get(key,fallback[key])
		if want==base.get(key,fallback[key]):fields.erase(key)
		else:fields[key]=want
	if not base.has("targeted") and not fields.has("targeted"):fields["targeted"]=false


func _tune_effect(effect:Dictionary,edited:String) -> bool:
	var kind:String = effect.get("kind","")
	var valid:bool = effect.has_all(ESSENTIAL.get(kind,[]))
	if kind=="black_rain":valid = effect.has("dmg") or effect.has("dps_ranks")
	if kind=="fire_dot":valid = effect.has("dmg") or effect.has("dps")
	if kind=="line_nuke":valid = effect.has("dmg") or effect.has("dmg_ranks")
	if not valid:
		error = "该参数参与战斗结算，不能清空。"
		return false
	var paired := {}
	if kind=="smite":paired={"self_atk":["self_dur",5.],"self_lifesteal":["self_lifesteal_dur",4.]}
	if kind=="sector_nuke":paired={"slow":["slow_dur",1.5]}
	for key in paired:
		var duration:String = paired[key][0]
		if effect.get(key,0.)>0. and not effect.has(duration):
			if edited==duration:
				error = "请先清除配套效果，再移除持续时间。"
				return false
			effect[duration]=paired[key][1]
	return true


func edit(section:String, key:String, path:String, value:Variant) -> bool:
	error = ""
	if not exists(section,key):
		error = "没有找到这条记录。"
		return false
	var next := _snapshot(section,key)
	if path==ALIAS:
		if section!=UNITS or not value is String or (value!="" and value not in Defs.UNITS):
			error = "仅能借用原有单位的外观。"
			return false
		if value==key or value=="":next.erase(ALIAS)
		else:next[ALIAS] = value
		return _record(next)
	var fields:Dictionary = next.get(section,{}).duplicate(true)
	var defaults:Dictionary = (Defs.UNITS if section==UNITS else Defs.ABILITIES).get(key,{})
	if path=="effect.kind":
		if value not in _examples:
			error = "未收录的效果类型。"
			return false
		if value==get_value(section,key,path):return true
		_change_kind(fields,defaults,value)
	elif path.begins_with("effect."):
		# 游戏按顶层字段覆盖。编辑单个效果参数时保留所有未展示参数和三级数组。
		var effect:Dictionary = row(section,key).get("effect",{}).duplicate(true)
		var target := effect
		if path.begins_with("effect.form."):
			if not effect.has("form"):effect["form"] = {}
			target = effect.form
		var leaf := path.get_slice(".",path.count("."))
		if value==null:target.erase(leaf)
		else:target[leaf] = value
		if not _tune_effect(effect,leaf):return false
		fields["effect"] = effect
	elif value==null or (defaults.has(path) and defaults[path]==value):fields.erase(path)
	else:fields[path] = value
	if fields.has("effect") and fields.effect==defaults.get("effect",{}):fields.erase("effect")
	if section==SPELLS and defaults.is_empty():
		# 跨版本导入的自建技能可能只提供了旧表要求的 name、cd 和 effect。
		fields.merge({"color":Color("eeca87"),"targeted":false,"radius":100.})
	error = _issue(section,key,fields,path)
	if error!="":return false
	if fields.is_empty():next.erase(section)
	else:next[section] = fields
	return _record(next)


func clone_unit(key:String) -> String:
	error = ""
	var base := row(UNITS,key).duplicate(true)
	if base.is_empty() or base.has("res_kind"):
		error = "请选择可布置的单位。"
		return ""
	var i := 1
	while exists(UNITS,"custom_%d" % i):i+=1
	var next := "custom_%d" % i
	base["name"] = str(base.get("name",key)).left(126)+"·改"
	base["defense"] = Defs.armor_for(key,base)
	if key=="siege_cata" and not base.has("proj_kind"):base["proj_kind"]="boulder"
	error = _issue(UNITS,next,base,"")
	if error!="":return ""
	var change := {"section":UNITS,"key":next,"units":base}
	var source := model(key)
	if source!="":change[ALIAS] = source
	return next if _record(change) else ""


func next_skill_id() -> String:
	var i := 1
	while exists(SPELLS,"custom_skill_%d" % i):i+=1
	return "custom_skill_%d" % i


func skill_id_issue(id:String) -> String:
	if not Check.name_key(id):return "代号限 1 至 80 字，可用文字、数字、短线和下划线。"
	if exists(SPELLS,id):return "此技能代号已被使用。"
	if data.get(SPELLS,{}).size()>=512:return "这一类已达 512 条上限。"
	return ""


## Slot 0 is the independent main ability. Slots 1–4 index Q/W/E/R.
## Never replace a different skill just because a unit was previously selected.
func skill_slots(unit:String,source:String) -> Array[int]:
	var result:Array[int] = []
	if source=="" or unit not in units:return result
	var spec := row(UNITS,unit)
	if spec.get("ability","")==source:result.append(0)
	var ids:Array = spec.get("abilities",[])
	for index in mini(4,ids.size()):
		if ids[index]==source:result.append(index+1)
	return result


func clone_skill(source:String, id:String, label:String, unit:="", slots:Array=[]) -> bool:
	error = skill_id_issue(id)
	if error!="":return false
	if not exists(SPELLS,source):
		error = "没有找到这条记录。"
		return false
	var skill := row(SPELLS,source).duplicate(true)
	skill["name"] = label.strip_edges()
	# A new ID has no locale entry. Start with the description the author saw.
	# Explicit descriptions in the source file are always copied verbatim.
	if skill.has("desc") and not data.get(SPELLS,{}).get(source,{}).has("desc"):
		var displayed := Localize.text(str(skill.desc))
		if Check.prose(displayed):skill["desc"]=displayed
	error = _issue(SPELLS,id,skill,"name")
	if error!="":return false
	var copy := {"section":SPELLS,"key":id,"abilities":skill}
	var linked := {}
	if not slots.is_empty():
		var available := skill_slots(unit,source)
		for index in slots:
			if not index is int or not available.has(index):
				error = "技能位已变动，请重新选择。"
				return false
			available.erase(index)
		linked = _snapshot(UNITS,unit)
		if not linked.has(UNITS) and data.get(UNITS,{}).size()>=512:
			error = "这一类已达 512 条上限。"
			return false
		var edit_unit:Dictionary = linked.get(UNITS,{}).duplicate(true)
		var equipped:Array = row(UNITS,unit).get("abilities",[]).duplicate()
		for index in slots:
			if index==0:edit_unit["ability"]=id
			else:
				equipped[index-1]=id
				edit_unit["abilities"]=equipped
		linked[UNITS] = edit_unit
	# Validate the pair together without ever exposing a dangling skill ID.
	# The validator may normalize imported color values, so use private tables.
	var candidate := _tables()
	if not candidate.has(SPELLS):candidate[SPELLS]={}
	candidate[SPELLS][id]=skill
	if not linked.is_empty():
		if not candidate.has(UNITS):candidate[UNITS]={}
		candidate[UNITS][unit]=linked[UNITS]
	if not Rules.validate(candidate):
		error = "本关仍有不兼容的单位或技能，请在已修改中检查。"
		return false
	return _record(copy,linked)


func _references(section:String, key:String) -> String:
	if section==SPELLS:
		var user := owner(key)
		return title(UNITS,user) if user!="" else ""
	if key in usage:return str(usage[key])
	if data.get("intro") is Array:
		for speech in data.intro:
			if speech is Dictionary and speech.get("key")==key:return Localize.text("开场对白")
	for unit in _unit_rows:
		if unit==key:continue
		var who:Dictionary = _unit_rows[unit]
		if who.get("trained_at")==key or key in who.get("produces",[]):return title(UNITS,unit)
	for id in _spell_rows:
		if _spell_rows[id].get("effect",{}).get("unit")==key:return title(SPELLS,id)
	return ""


func restore(section:String,key:String) -> bool:
	error = ""
	if key not in (Defs.UNITS if section==UNITS else Defs.ABILITIES):
		var ref := _references(section,key)
		if ref!="":
			error = Localize.text("「%s」仍在使用，请先解除关联。") % ref
			return false
	return _record({"section":section,"key":key})


func _tables() -> Dictionary:
	var tables := {}
	for section in [UNITS,SPELLS,ALIAS]:
		if data.has(section):tables[section]=data[section].duplicate(true)
	return tables


func valid() -> bool:
	if Rules.validate(_tables()):
		error = ""
		return true
	error = "本关仍有不兼容的单位或技能，请在已修改中检查。"
	return false
