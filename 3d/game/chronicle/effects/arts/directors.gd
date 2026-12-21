extends RefCounted
## Matching is explicit. Legacy aliases, vanguard heroes and the officers
## sharing a command each retain their own occurrence and weapon treatment.
const Chapter = preload("res://chronicle/effects/arts/chapters.gd")
const TEAMS := [
	Chapter,
	preload("res://chronicle/effects/arts/chief.gd"),
	preload("res://chronicle/effects/arts/pilgrims.gd"),
	preload("res://chronicle/effects/arts/river.gd"),
	preload("res://chronicle/effects/arts/vanguard.gd"),
	preload("res://chronicle/effects/arts/archers.gd"),
	preload("res://chronicle/effects/arts/imperial.gd"),
	preload("res://chronicle/effects/arts/legends.gd"),
	preload("res://chronicle/effects/arts/guild.gd"),
	preload("res://chronicle/effects/arts/riders.gd"),
	preload("res://chronicle/effects/arts/furies.gd"),
	preload("res://chronicle/effects/arts/frontier.gd"),
	preload("res://chronicle/effects/arts/shadow.gd"),
]
const SIX := ["song_jiang", "lin_chong", "hua_rong", "gongsun_sheng", "li_kui", "wu_song"]
const EMPLACEMENTS := ["lu_junyi_w", "hou_jian_r", "zhang_qing_cai_e", "ling_zhen_r"]
const ARRIVALS := ["chain_nuke", "heal_wave", "global_nuke", "summon"]
var artists := {}
var chapter := Chapter.new()

func _init() -> void:
	for team in TEAMS:
		var director = team.new()
		for id: String in team.BOOK:
			assert(not artists.has(id), "Duplicate ability artwork " + id)
			artists[id] = director

func handles(id: String, data: Dictionary) -> bool:
	if not artists.has(id):
		return false
	if Chapter.KINDS.has(id):
		return data.get("effect", {}).get("kind") == Chapter.KINDS[id]
	var original: Dictionary = Defs.ABILITIES.get(id, {})
	if original.is_empty():
		return false
	var stock: Dictionary = original.get("effect", {})
	var current: Dictionary = data.get("effect", {})
	# A scenario can reassign a spell or change its numerical ranks. When a
	# mod replaces the mechanic, let the old data-driven renderer handle it.
	return stock.get("kind", "") == current.get("kind", "") and stock.get("active_kind", "") == current.get("active_kind", "")

func seconds(id: String) -> float:
	if Chapter.BOSS.has(id):
		return float(Chapter.BOSS[id][0])
	return float(artists[id].BOOK[id][0])
