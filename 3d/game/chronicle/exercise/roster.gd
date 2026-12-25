extends RefCounted
## 人物志与演武共用战斗数据。装束只影响模型，战斗身份由人物本身决定。
const Diorama = preload("res://chronicle/front/diorama.gd")
const Rep = preload("res://chronicle/front/repertoire.gd")
const Keys := ["Q","W","E","R"]
const CODES := [KEY_Q, KEY_W, KEY_E, KEY_R]
const DEF := "res://chronicle/core/defs.gd"
const STORY_HEROES := ["gongsun_sheng", "liu_tang"]
static var _defs: Dictionary = {}
static var _abilities: Dictionary = {}
static var _choices: Array[String] = []

static func _index() -> void:
	if not _defs.is_empty():
		return
	var atlas: Dictionary = load(DEF).get_script_constant_map()
	_defs = atlas.UNITS.duplicate(true)
	_abilities = atlas.ABILITIES.duplicate(true)
	load("res://chronicle/core/ability_visuals.gd").apply(_defs, _abilities)
	Diorama.roles()

static func identity(model: String) -> String:
	_index()
	var key := Diorama.character(Rep.actor_for(model))
	# 生辰纲中的阮小二是剧情装束；战役和驻守战以阮氏好汉为战斗身份。
	return "ruan_brother" if key=="ruan_xiaoer" else key

static func definition(model: String) -> Dictionary:
	var key := identity(model)
	return _defs.get(key, {})

static func combatant(model: String) -> bool:
	var unit := definition(model)
	return unit.get("hero",false) or unit.get("hero_trainable",false)

## 只列战斗身份，同一人的剧情装束共用一个位置。梁山座次在前，其他大将在后。
static func candidates() -> Array[String]:
	_index()
	if _choices.is_empty():
		for key: String in _defs:
			if key not in STORY_HEROES and identity(key)==key and combatant(key):
				_choices.append(key)
		_choices.sort_custom(func(a: String,b: String) -> bool:
			var first := Bios.star_rank(a)
			var second := Bios.star_rank(b)
			return a<b if first==second else first<second)
	return _choices.duplicate()

## Keep the loading card, companion and combat data in agreement, including
## portraits without playable abilities and alternate costumes.
static func guest(model: String) -> String:
	var key := identity(model)
	return key if key not in STORY_HEROES and combatant(key) else "lin_chong"

static func skills(model: String) -> Array:
	var unit := definition(model)
	var slots: Array = unit.get("abilities",[])
	if slots.is_empty() and unit.get("ability","")!="":
		slots = [str(unit.ability)]
	var kit := []
	for i in mini(slots.size(), Keys.size()):
		var aid := str(slots[i])
		var data: Dictionary = _abilities.get(aid,{})
		if data.is_empty():
			continue
		kit.append({"id":aid,"key":Keys[i],"slot":i,"data":data,
			"passive":bool(data.get("passive",false)), "clip":Rep.clip_for(aid)})
	return kit

static func motion(entry: Dictionary, clips: Array) -> String:
	if entry.clip in clips:
		return entry.clip
	if entry.passive:
		return "BasicStrike" if "BasicStrike" in clips else "Attack"
	if entry.id in preload("res://chronicle/ensemble/casting78.gd").SKILLS and "Cast" in clips:
		return "Cast"
	var kind := str(entry.data.get("effect",{}).get("kind",""))
	if kind in ["cleave","dash","charge","strike","shot","bash","crit","multi_attack","echo"]:
		return "Attack"
	return "Cast"
