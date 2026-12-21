extends RefCounted
## 只采纳现有单位和技能所用的数据类型。JSON 不提供资源名、脚本或加载方法。
## 合并粒度沿用 Defs.merge_into，给定 effect 即替换整段效果。
const Check=preload("res://chronicle/scenarios/checks.gd")
const Limits=preload("res://chronicle/defense/skill_limits.gd")
static var _units:Dictionary={}
static var _abilities:Dictionary={}
static var _effects:Dictionary={}
static var _forms:Dictionary={}

static func _learn(fields:Dictionary,row:Dictionary)->void:
	for field in row:
		var sample:Variant=row[field]
		if not fields.has(field):fields[field]={}
		var types:Dictionary=fields[field]
		if sample is String:
			if not types.has(TYPE_STRING):types[TYPE_STRING]={}
			types[TYPE_STRING][sample]=true
		elif sample is Array:
			if not types.has(TYPE_ARRAY):types[TYPE_ARRAY]={}
			types[TYPE_ARRAY][sample.size()]=true
		else:
			types[typeof(sample)]=true

static func _templates()->void:
	if not _units.is_empty():return
	for k in Defs.UNITS:_learn(_units,Defs.UNITS[k])
	_learn(_units,{"defense":0.,"melee_switch":false,"is_resource":false})
	# 编辑器允许取消光环、弹道或训练地点。巨石和以下两种技能仍有战斗分支，
	# 但当前预设中没有使用它们的样本。
	_learn(_units,{"aura":"","proj_kind":""})
	_learn(_units,{"proj_kind":"boulder"})
	_effects["slow_aura"]={}
	_learn(_effects["slow_aura"],{"kind":"slow_aura","slow":.1})
	_effects["weapon_toggle"]={}
	_learn(_effects["weapon_toggle"],{"kind":"weapon_toggle"})
	# 单体技能换成点地效果时，用战斗中原有的 point 覆写原来的 unit。
	_learn(_abilities,{"target":"point"})
	for k in Defs.ABILITIES:
		var spell:Dictionary=Defs.ABILITIES[k]
		_learn(_abilities,spell)
		var effect:Dictionary=spell.get("effect",{})
		var kind:String=effect.get("kind","")
		if kind.is_empty():continue
		if not _effects.has(kind):_effects[kind]={}
		_learn(_effects[kind],effect)
		if effect.has("form"):_learn(_forms,effect.form)

static func _scalar(key:String,v:Variant)->bool:
	match key:
		"garrison_cap":return Check.number(v,0.,Limits.GROUP,true)
		"jumps","count","beast_count","max_charges","max_stacks":
			return Check.number(v,1.,Limits.GROUP,true)
		"min_age":return Check.number(v,1.,3.,true)
		"sight":return Check.number(v,0.,128.,true)
		"hp":return Check.number(v,.01,100000.) # 林木、金矿和酒望的原值
		"hp_mult","charge_recovery","proj_speed","atk_cd_mult","tick","pulse","drop","dot_tick":
			return Check.number(v,.01)
		"range","cast_range","radius","len","dist","splash","width","ward_radius","patch_r","aura_r":
			return Check.number(v,0.,4096.)
		"speed":return Check.number(v,0.,2048.)
		"star","train_time","build_time","res_amount","cost_gold","cost_wood","pop","provides_pop":
			return Check.number(v,0.,99999.,key not in ["build_time","train_time"])
	return Check.number(v)

static func _color(v:Variant)->Variant:
	if v is Color:
		for component in [v.r,v.g,v.b,v.a]:
			if not Check.number(component,0.,4.):return null
		return v
	if not v is String or v.length()>96:return null
	if Color.html_is_valid(v):return Color.html(v)
	# Godot's JSON representation of a Color is "(r, g, b, a)".
	if not v.begins_with("(") or not v.ends_with(")"):return null
	var parts:=String(v).substr(1,v.length()-2).split(",")
	if parts.size()!=4:return null
	var tint:=Color()
	for i in 4:
		var part:=parts[i].strip_edges()
		if not part.is_valid_float() or not Check.number(part.to_float(),0.,4.):return null
		tint[i]=part.to_float()
	return tint

static func _reference(v:Variant,defaults:Dictionary,extra:Dictionary)->bool:
	return Check.name_key(v) and (v in defaults or v in extra)

static func _unit_links(k:String,v:Variant,data:Dictionary)->bool:
	var spells:Dictionary=data.get("abilities",{})
	var units:Dictionary=data.get("units",{})
	match k:
		"trained_at":return v is String and (v=="" or _reference(v,Defs.UNITS,units))
		"ability":return v is String and (v=="" or _reference(v,Defs.ABILITIES,spells))
		"abilities","produces","researches":
			if not Check.items(v,4 if k=="abilities" else 128):return false
			for item in v:
				if not item is String:return false
				if k=="abilities" and item!="" and not _reference(item,Defs.ABILITIES,spells):return false
				if k=="produces" and not _reference(item,Defs.UNITS,units):return false
				if k=="researches" and not _reference(item,Defs.TECHS,{}):return false
			return true
	return false

static func _row(row:Variant,fields:Dictionary,data:Dictionary,scope:String)->bool:
	if not row is Dictionary or row.size()>fields.size():return false
	for k in row:
		if not k is String or not fields.has(k):return false
		var v:Variant=row[k]
		var types:Dictionary=fields[k]
		if k in ["name","desc"]:
			if not Check.prose(v,128 if k=="name" else 2048):return false
		elif scope=="unit" and k in ["trained_at","ability","abilities","produces","researches"]:
			if not _unit_links(k,v,data):return false
		elif k=="effect" and scope=="ability":
			if not v is Dictionary or not Check.name_key(v.get("kind")) or not _effects.has(v.kind):return false
			# 减速量按等级相乘，三级时不能出现负移速。
			if v.kind=="slow_aura" and not Check.number(v.get("slow",.1),0.,1./3.):return false
			if not _row(v,_effects[v.kind],data,"effect"):return false
		elif k=="form" and scope=="effect":
			if not _row(v,_forms,data,"form"):return false
		elif k=="unit" and scope=="effect":
			if not _reference(v,Defs.UNITS,data.get("units",{})):return false
		elif types.has(TYPE_COLOR):
			var tint:Variant=_color(v)
			if tint==null:return false
			row[k]=tint
		elif v is String and types.has(TYPE_STRING):
			if not types[TYPE_STRING].has(v):return false
		elif v is Array and types.has(TYPE_ARRAY):
			if not types[TYPE_ARRAY].has(v.size()):return false
			for value in v:
				if k=="banner_variants":
					if not value is String or value not in ["loyalty","righteous"]:return false
				elif not _scalar(k,value):return false
		elif v is bool and types.has(TYPE_BOOL):
			continue
		elif types.has(TYPE_INT) or types.has(TYPE_FLOAT):
			if not _scalar(k,v):return false
		else:return false
	return true

static func validate(data:Dictionary)->bool:
	for field in ["units","abilities","sprite_alias"]:
		var table:Variant=data.get(field,{})
		if not table is Dictionary or table.size()>512:return false
		for key in table:
			if not Check.name_key(key):return false
	var custom:Dictionary=data.get("units",{})
	var spells:Dictionary=data.get("abilities",{})
	var aliases:Dictionary=data.get("sprite_alias",{})
	if custom.is_empty() and spells.is_empty() and aliases.is_empty():return true
	_templates()
	for key in aliases:
		# Resolve once into a genuine asset key, never through another alias.
		if not _reference(key,Defs.UNITS,custom) or not _reference(aliases[key],Defs.UNITS,{}):return false
	for key in custom:
		if not _row(custom[key],_units,data,"unit"):return false
		if key not in Defs.UNITS and not custom[key].has_all(["name","hp"]):return false
	for key in spells:
		if not _row(spells[key],_abilities,data,"ability"):return false
		var spell:Dictionary=Defs.ABILITIES.get(key,{}).merged(spells[key],true)
		if not spell.has_all(["name","cd","effect"]) or not Limits.diagnose(key,spell).is_empty():return false
	return true
