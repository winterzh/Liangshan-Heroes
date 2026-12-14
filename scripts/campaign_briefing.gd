extends ColorRect
## 极简一屏战前简报：仅呈现本幕主角/技能速览、核心目标、主要威胁、战败条件、
## 可选演义印与三档战役难度切换，不引入商店或成长树。

signal launch_requested(level_id: String)
signal cancelled

const DEFAULT_HEROES := {
	"level6": "lu_zhishen",
	"level1": "chao_gai",
	"level7": "wu_song",
	"level2": "li_kui",
	"level3": "song_jiang",
	"level4": "xu_ning",
	"level8": "lu_junyi",
	"level5": "song_jiang",
}

const DEFAULT_FAIL_CONDITIONS := {
	"level6": "鲁智深或林冲阵亡，或未能在水火棍落下前救下林冲。",
	"level1": "生辰纲被官军夺回或晁盖等关键好汉阵亡。",
	"level7": "武松在快活林交手中力竭倒下。",
	"level2": "宋江或戴宗遇害，或劫法场行动失败。",
	"level3": "宋江阵亡或梁山前营聚义厅失守。",
	"level4": "宋江阵亡或梁山中军大营失守。",
	"level8": "卢俊义、石秀遇害或梁山营寨失守。",
	"level5": "宋江阵亡或水寨忠义堂失守。",
}

var _level_id := ""
var _level_index := -1
var _diff_buttons: Dictionary = {}
var _diff_hint: Label
var _launch_btn: Button
var _back_btn: Button
var _launching := false
var _picker
var _opened_frame := 0
var _rendered_once := false
var _wait_accept_release := false


func setup(level_index: int) -> void:
	_level_index = level_index
	if level_index >= 0 and level_index < Campaign.LEVELS.size():
		_level_id = String(Campaign.LEVELS[level_index]["id"])


func _ready() -> void:
	name = "CampaignBriefing"
	theme = UITheme.shared()
	color = Color(0.035, 0.028, 0.022, 0.94)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_opened_frame = Engine.get_process_frames()
	_rendered_once = false
	_wait_accept_release = _is_accept_key_held()
	if DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(_on_first_frame_drawn, CONNECT_ONE_SHOT)
	_build()


func _is_accept_key_held() -> bool:
	return Input.is_action_pressed(&"ui_accept") or Input.is_key_pressed(KEY_ENTER) \
			or Input.is_key_pressed(KEY_KP_ENTER) or Input.is_key_pressed(KEY_SPACE)


func _on_first_frame_drawn() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_rendered_once = true
	if _is_accept_key_held():
		_wait_accept_release = true


func _process(_delta: float) -> void:
	if not _rendered_once and DisplayServer.get_name() == "headless" and Engine.get_process_frames() > _opened_frame + 1:
		_rendered_once = true
	if _wait_accept_release and not _is_accept_key_held():
		_wait_accept_release = false


func _accept_bleed_blocked() -> bool:
	var accept_held := _is_accept_key_held()
	if not _rendered_once and accept_held:
		_wait_accept_release = true
		return true
	if _wait_accept_release and accept_held:
		return true
	return Engine.get_process_frames() <= _opened_frame and accept_held


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _picker != null and _picker.is_open():
			_picker.close()
		else:
			_close()
	elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		get_viewport().set_input_as_handled()
		if _accept_bleed_blocked():
			return
		_confirm_launch()


func _close() -> void:
	cancelled.emit()
	queue_free()


func _confirm_launch() -> void:
	if _launching or _level_id.is_empty() or _accept_bleed_blocked() or (_picker != null and _picker.is_open()):
		return
	_launching = true
	var target := _level_id
	queue_free()
	launch_requested.emit(target)


func sortie_order() -> Dictionary:
	if _picker == null: return {}
	return {"level":_level_id, "choice":_picker.chosen, "owner":Campaign.cloud_owner, "remember":_picker.manual}


func _build() -> void:
	var info: Dictionary = Campaign.LEVELS[_level_index] if (_level_index >= 0 and _level_index < Campaign.LEVELS.size()) else {}
	var level_script: Script = load(String(info.get("script", ""))) if not String(info.get("script", "")).is_empty() else null
	var level = level_script.new() if level_script != null else null
	var briefing: Dictionary = level.campaign_briefing() if (level != null and level.has_method("campaign_briefing")) else {}

	var wide := Localize.is_wide_locale()
	var scroll := ScrollContainer.new()
	scroll.name = "BriefingScroll"
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 24
	scroll.offset_right = -24
	scroll.offset_top = 12 if wide else 18
	scroll.offset_bottom = -74 if wide else -82
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "BriefingCard"
	panel.custom_minimum_size = Vector2(1080 if wide else 960, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UITheme.INK_SOFT, 0.98)
	sb.border_color = UITheme.COPPER
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 22 if wide else 24
	sb.content_margin_right = 22 if wide else 24
	sb.content_margin_top = 12 if wide else 16
	sb.content_margin_bottom = 12 if wide else 16
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 8 if wide else 12)
	panel.add_child(root_box)

	# 顶部标题与副标题
	var header := VBoxContainer.new()
	header.add_theme_constant_override("separation", 2)
	root_box.add_child(header)

	var chap_num := Campaign.story_number(_level_index) if _level_index >= 0 else 1
	var chap_title: String = level.title() if level != null else String(info.get("title", ""))
	var chap_sub: String = level.subtitle() if level != null else String(info.get("sub", ""))

	var title_lbl := Label.new()
	title_lbl.name = "BriefingTitle"
	Localize.bind_format(title_lbl, "第 %d 幕 · %s", [chap_num, chap_title])
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 22 if Localize.is_wide_locale() else 26)
	title_lbl.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	header.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.name = "BriefingSubtitle"
	Localize.bind_text(sub_lbl, chap_sub)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", 14 if Localize.is_wide_locale() else 15)
	sub_lbl.add_theme_color_override("font_color", UITheme.COPPER_LIGHT)
	header.add_child(sub_lbl)

	root_box.add_child(HSeparator.new())

	# 中部双列：左=主角与技能速览，右=目标/威胁/败因/演义印
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	root_box.add_child(body)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(290 if wide else 310, 0)
	left.add_theme_constant_override("separation", 8 if wide else 10)
	body.add_child(left)

	var hero_key := String(briefing.get("hero_key", DEFAULT_HEROES.get(_level_id, "song_jiang")))
	var partner_key := String(briefing.get("partner_key", ""))
	var role_tag := String(briefing.get("role_tag", ""))
	var abilities_preview: Dictionary = Defs.ABILITIES.duplicate(true)
	if level != null and level.has_method("apply_overrides"):
		var defs_preview: Dictionary = Defs.UNITS.duplicate(true)
		level.apply_overrides(defs_preview, abilities_preview)
	_build_hero_column(left, hero_key, partner_key, role_tag, briefing, abilities_preview)

	var vsep := VSeparator.new()
	body.add_child(vsep)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.custom_minimum_size = Vector2(700 if wide else 540, 0)
	right.add_theme_constant_override("separation", 5 if wide else 8)
	body.add_child(right)

	var core_text := String(briefing.get("core_goal", level.campaign_core_goal() if level != null else ""))
	var threat_text := String(briefing.get("threat", level.deploy_hint() if level != null else ""))
	var fail_text := String(briefing.get("fail_condition", DEFAULT_FAIL_CONDITIONS.get(_level_id, "")))
	var story_goals: Array = level.campaign_story_goals() if level != null else []

	_add_dossier_section(right, "核心目标", core_text, UITheme.COMPLETE)
	if not threat_text.is_empty():
		_add_dossier_section(right, "主要威胁与战机", threat_text, Color("ff9a7a"))
	if not fail_text.is_empty():
		_add_dossier_section(right, "战败条件", fail_text, Color("e8b87d"))
	if not story_goals.is_empty():
		_add_story_seals_section(right, story_goals)

	root_box.add_child(HSeparator.new())

	# 战役三档难度选择
	var diff_row := HBoxContainer.new()
	diff_row.alignment = BoxContainer.ALIGNMENT_CENTER
	diff_row.add_theme_constant_override("separation", 10)
	root_box.add_child(diff_row)

	var diff_lbl := Label.new()
	Localize.bind_text(diff_lbl, "战役难度")
	diff_lbl.add_theme_font_size_override("font_size", 15)
	diff_lbl.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	diff_row.add_child(diff_lbl)

	for diff_id in Campaign.CAMPAIGN_DIFFICULTIES:
		var btn := Button.new()
		btn.name = "BriefingDiff_" + diff_id
		btn.custom_minimum_size = Vector2(88, 34)
		btn.add_theme_font_size_override("font_size", 15)
		btn.focus_mode = Control.FOCUS_ALL
		Localize.bind_text(btn, Campaign.campaign_difficulty_label(diff_id))
		btn.pressed.connect(_select_difficulty.bind(diff_id))
		diff_row.add_child(btn)
		_diff_buttons[diff_id] = btn

	_diff_hint = Label.new()
	_diff_hint.name = "BriefingDiffHint"
	_diff_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_diff_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_diff_hint.add_theme_font_size_override("font_size", 13)
	_diff_hint.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	diff_row.add_child(_diff_hint)
	_refresh_difficulty_ui()

	# Keep the primary actions reachable even when the briefing scrolls.
	var actions := HBoxContainer.new()
	actions.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	actions.offset_top = -64 if wide else -70
	actions.offset_bottom = -14 if wide else -18
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 24)
	add_child(actions)

	_back_btn = Button.new()
	_back_btn.name = "BriefingBack"
	Localize.bind_text(_back_btn, "← 返回选关")
	_back_btn.custom_minimum_size = Vector2(184, 42)
	_back_btn.add_theme_font_size_override("font_size", 16)
	_back_btn.pressed.connect(_close)
	actions.add_child(_back_btn)

	if OS.get_name() == "Windows" and not preload("res://scripts/campaign_support.gd").available(_level_id).is_empty():
		_picker = preload("res://scripts/campaign_tactic_picker.gd").new()
		actions.add_child(_picker)
		_picker.setup(self, _level_id)
		actions.offset_top = -88
		actions.offset_bottom = -14
		scroll.offset_bottom = -94
		_back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	_launch_btn = Button.new()
	_launch_btn.name = "BriefingLaunch"
	Localize.bind_text(_launch_btn, "⚔ 立即出征")
	_launch_btn.custom_minimum_size = Vector2(220, 42)
	_launch_btn.add_theme_font_size_override("font_size", 18)
	_launch_btn.add_theme_color_override("font_color", UITheme.COMPLETE)
	if _picker != null: _launch_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_launch_btn.pressed.connect(_confirm_launch)
	actions.add_child(_launch_btn)
	_launch_btn.grab_focus()


func _build_hero_column(parent: VBoxContainer, hero_key: String, partner_key: String, role_tag: String, briefing: Dictionary, abilities_map: Dictionary = Defs.ABILITIES) -> void:
	var hero_def: Dictionary = Defs.UNITS.get(hero_key, {})
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	parent.add_child(top)

	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(72, 72)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture = Art.portrait_texture(hero_key)
	top.add_child(portrait)

	var meta := VBoxContainer.new()
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_theme_constant_override("separation", 4)
	top.add_child(meta)

	var hname := Label.new()
	Localize.bind_text(hname, String(hero_def.get("name", hero_key)))
	hname.add_theme_font_size_override("font_size", 18)
	hname.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	hname.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta.add_child(hname)

	if not role_tag.is_empty():
		var rlbl := Label.new()
		Localize.bind_text(rlbl, role_tag)
		rlbl.add_theme_font_size_override("font_size", 13)
		rlbl.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
		rlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		meta.add_child(rlbl)

	if not partner_key.is_empty():
		var pdef: Dictionary = Defs.UNITS.get(partner_key, {})
		var prow := HBoxContainer.new()
		prow.add_theme_constant_override("separation", 10)
		parent.add_child(prow)
		var ptex := TextureRect.new()
		ptex.custom_minimum_size = Vector2(44, 44)
		ptex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ptex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ptex.texture = Art.portrait_texture(partner_key)
		prow.add_child(ptex)
		var plbl := Label.new()
		Localize.bind_format(plbl, "同战好汉 · %s", String(pdef.get("name", partner_key)))
		plbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		plbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		plbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		plbl.add_theme_font_size_override("font_size", 14)
		plbl.add_theme_color_override("font_color", UITheme.PAPER)
		prow.add_child(plbl)

	var skill_ids: Array = briefing.get("skills", [])
	if skill_ids.is_empty():
		skill_ids = hero_def.get("abilities", [])
	if not skill_ids.is_empty():
		var sh := Label.new()
		Localize.bind_text(sh, "核心技能速览")
		sh.add_theme_font_size_override("font_size", 14)
		sh.add_theme_color_override("font_color", UITheme.COPPER_LIGHT)
		parent.add_child(sh)
		var keys := ["Q", "W", "E", "R"]
		var count := mini(skill_ids.size(), 4)
		for i in range(count):
			var aid := String(skill_ids[i])
			var adef: Dictionary = abilities_map.get(aid, Defs.ABILITIES.get(aid, {}))
			var sname := String(adef.get("name", aid))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			row.mouse_filter = Control.MOUSE_FILTER_STOP
			var desc_tip := Defs.ability_desc(aid, 1)
			var lv_tip := Defs.ability_levels(aid)
			row.tooltip_text = desc_tip + ("\n" + lv_tip if not lv_tip.is_empty() else "")
			var icon_path := Art.ability_icon_path(aid)
			var icon_tex: Texture2D = Art.ability_icon_texture(icon_path) if not icon_path.is_empty() else null
			if icon_tex != null:
				var itex := TextureRect.new()
				itex.custom_minimum_size = Vector2(22, 22)
				itex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				itex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				itex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				itex.texture = icon_tex
				itex.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(itex)
			var slbl := Label.new()
			slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			slbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			Localize.bind_render(slbl, func() -> String:
				return "[%s] %s" % [keys[i], Localize.text(sname)])
			slbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			slbl.add_theme_font_size_override("font_size", 13)
			slbl.add_theme_color_override("font_color", UITheme.PAPER)
			row.add_child(slbl)
			parent.add_child(row)


func _add_dossier_section(parent: VBoxContainer, heading: String, content: String, head_col: Color) -> void:
	var h := Label.new()
	Localize.bind_text(h, heading)
	h.add_theme_font_size_override("font_size", 14)
	h.add_theme_color_override("font_color", head_col)
	parent.add_child(h)

	var b := Label.new()
	Localize.bind_text(b, content)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 13 if Localize.is_wide_locale() else 14)
	b.add_theme_color_override("font_color", UITheme.PAPER)
	parent.add_child(b)


func _add_story_seals_section(parent: VBoxContainer, goals: Array) -> void:
	var h := Label.new()
	Localize.bind_text(h, "可选演义印")
	h.add_theme_font_size_override("font_size", 14)
	h.add_theme_color_override("font_color", UITheme.COPPER_LIGHT)
	parent.add_child(h)

	var rec: Dictionary = Campaign.level_record(_level_id)
	var earned_ids: Array = rec.get("best_goal_ids", [])
	for g in goals:
		var gid := String(g.get("id", ""))
		var glabel := String(g.get("label", ""))
		var done := gid in earned_ids
		var row := Label.new()
		Localize.bind_render(row, func() -> String:
			return ("✓ " if done else "◆ ") + Localize.text(glabel))
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_theme_font_size_override("font_size", 12 if Localize.is_wide_locale() else 13)
		row.add_theme_color_override("font_color", UITheme.COMPLETE if done else UITheme.PAPER_MUTED)
		parent.add_child(row)


func _select_difficulty(diff_id: String) -> void:
	Campaign.campaign_difficulty = Campaign.normalize_campaign_difficulty(diff_id)
	Campaign.save_prefs()
	_refresh_difficulty_ui()


func _refresh_difficulty_ui() -> void:
	var cur := Campaign.normalize_campaign_difficulty(Campaign.campaign_difficulty)
	for diff_id: String in _diff_buttons:
		var btn: Button = _diff_buttons[diff_id]
		var active: bool = (diff_id == cur)
		btn.add_theme_color_override("font_color", UITheme.COMPLETE if active else UITheme.PAPER_MUTED)
		btn.flat = not active
	if _diff_hint != null:
		match cur:
			"easy":
				Localize.bind_text(_diff_hint, "敌军攻血降低，适合轻松体验演义剧情。")
			"hard":
				Localize.bind_text(_diff_hint, "敌军攻血强化，更考验技能衔接与走位。")
			_:
				Localize.bind_text(_diff_hint, "标准敌军攻血，按原定演义节奏推进。")
