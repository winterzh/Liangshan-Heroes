extends RefCounted
## 外观只从这一局的纯数据读取，不反向改写单位身份、寻路、数值或全局 Art。
## 运行中不跟随别名链。切图时图层和局部表一同释放。
static func active(game)->bool:
	return is_instance_valid(game) and "options" in game and game.options.get("id","")=="scenario"

static func table(game)->Dictionary:
	if not active(game):return {}
	return game.options.get("scenario_data",{}).get("sprite_alias",{})

static func model(unit,aliases:Dictionary)->String:
	var key:String=unit.key
	if not aliases.has(key) or unit.art_variant!="":return key
	var source:String=aliases[key]
	var base:Dictionary=Defs.UNITS.get(source,{})
	# A factory, passenger, mine and foot soldier have different transform owners.
	# Incompatible assignments keep their own renderer, including after a form swap.
	if base.is_empty() or base.has("res_kind") or unit.is_resource:return key
	if bool(base.get("building",false))!=unit.is_building:return key
	if source.ends_with("_bound") and not unit.is_captive:return key
	if unit.is_bound_person() and not source.ends_with("_bound"):return key
	if unit.is_cavalry and source in ["siege_cata","siege_ram","guan_zhanchuan"]:return key
	return source

static func person(unit)->bool:
	return unit.is_bound_person() or (unit.is_captive and of(unit).ends_with("_bound"))

static func of(unit)->String:
	return model(unit,table(unit.battle))
