extends RefCounted
## 每个格子只建立一次 AtlasTexture。头像的圆形裁切和提示框共用这张图。
const SHEETS := [
	"res://chronicle/cards/atlases/boons89.png",
	"res://chronicle/cards/atlases/afflictions89.png",
	"res://chronicle/cards/atlases/tactics89.png",
]
# 三张图分别从 0、16、32 开始。优先识别具名状态，避免所有增益都用同一个箭头。
const SPECIFIC := {
	"wine_fierce": 0, "wine_guard": 1, "wine_agile": 2, "shi_cheer": 3, "wine_steady": 4,
	"regen": 6, "wu_wine": 3, "wu_drunkgod": 14, "li_fury": 13,
	"garrison_heal": 35, "shield": 9, "stun": 16, "silence": 17, "root": 18, "disarm": 19,
	"blind": 21, "armor_down": 22, "vulnerable": 23, "taunt": 24, "hex": 25,
	"miss": 21, "invis": 30, "reeds": 34, "duel_target": 31,
	"haste_aura": 36, "attack_aura": 37, "ward_attack": 38, "slow_aura": 39,
	"mengzhou_step": 40, "lin_predator": 41, "hua_pin": 42, "li_axes": 43,
	"lin_chrono": 44, "channel": 45, "charge": 46, "form": 47,
}
const GENERIC := {
	"attack": 7, "defense": 8, "shield": 9, "immune": 14, "lifesteal": 11, "heal": 15,
	"evade": 12, "damage": 26, "blind": 21, "stun": 16, "silence": 17, "root": 18,
	"disarm": 19, "taunt": 24, "invis": 30, "form": 47, "channel": 45, "lock": 23,
	"wine": 3, "rage": 13, "summon": 29, "passive": 14
}
static var _cells := {}
static var _sheets: Array[Texture2D] = []


# 首次克隆时编辑器会先编译自动加载再导入 PNG。把取图放在 HUD 初始化阶段。
static func prepare() -> void:
	if _sheets.is_empty():
		for path in SHEETS:
			_sheets.append(load(path) as Texture2D)


static func cell(index: int) -> AtlasTexture:
	if not _cells.has(index):
		prepare()
		var source := _sheets[index >> 4]
		if not source:
			return null
		var sprite := AtlasTexture.new()
		var side := source.get_size() * 0.25
		var origin := Vector2(index % 4, (index >> 2) % 4) * side
		sprite.atlas = source
		sprite.region = Rect2(origin, side).grow(-side.x * 0.035)
		sprite.filter_clip = true
		_cells[index] = sprite
	return _cells[index]


static func icon(row: Dictionary) -> Texture2D:
	var id := String(row.id)
	if SPECIFIC.has(id):
		return cell(SPECIFIC[id])
	if id.begins_with("bleed:"):
		return cell(27)
	if id == "terrain":
		return cell(32 if row.positive else 33)
	if SPECIFIC.has(row.skill) and (row.positive or row.skill != "li_axes"):
		return cell(SPECIFIC[row.skill])
	# 已绘制专属原画的技能继续与命令卡对应。
	if row.skill != "":
		var path := Art.ability_icon_path(row.skill)
		if not path.is_empty():
			var art := Art.ability_icon_texture(path)
			if art:
				return art
	if row.kind == "speed":
		return cell(5 if row.positive else 20)
	if row.kind == "attack_speed":
		return cell(10 if row.positive else 28)
	return cell(GENERIC.get(row.kind, 14 if row.positive else 26))
