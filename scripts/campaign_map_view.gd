extends ColorRect
## 八幕战役章回事件路线舆图（C4）：
## 1280x720 北宋水墨舆图画卷 + 固定尺寸头像徽章节点（8 语绝对零重叠）+ 宽幅底部章回卷宗栏。

signal chapter_selected(level_index: int)
signal card_grid_requested(selected_slot: int)
signal closed

const Chronicle := preload("res://scripts/campaign_chronicle.gd")
const NODE_SIZE := Vector2(86, 86)

var _menu_owner: Node = null
var _recommended_idx := 0
var _selected_story_slot := 0
var _node_buttons: Array[Button] = []
var _map_content: MarginContainer
var _canvas: Control
var _dossier_portrait: TextureRect
var _dossier_title: Label
var _dossier_meta: Label
var _dossier_goal: Label
var _launch_btn: Button
var _goal_cache: Dictionary = {}


func setup(menu_owner: Node, recommended_idx: int, selected_idx := -1) -> void:
	_menu_owner = menu_owner
	_recommended_idx = recommended_idx
	var initial_idx := selected_idx if selected_idx >= 0 else recommended_idx
	var initial_id := String(Campaign.LEVELS[initial_idx]["id"]) if (initial_idx >= 0 and initial_idx < Campaign.LEVELS.size()) else Campaign.STORY_ORDER[0]
	var slot := Campaign.STORY_ORDER.find(initial_id)
	_selected_story_slot = slot if slot >= 0 else 0


func _ready() -> void:
	name = "CampaignMapView"
	theme = UITheme.shared()
	color = Color(0.04, 0.033, 0.025, 0.97)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_select_slot(_selected_story_slot)


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if not is_visible_in_tree() or focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED or get_node_or_null("CampaignChronicle") != null:
		return
	match event.keycode:
		KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_close()
		KEY_LEFT:
			get_viewport().set_input_as_handled()
			_select_slot((_selected_story_slot + Campaign.STORY_ORDER.size() - 1) % Campaign.STORY_ORDER.size())
		KEY_RIGHT:
			get_viewport().set_input_as_handled()
			_select_slot((_selected_story_slot + 1) % Campaign.STORY_ORDER.size())
		KEY_ENTER, KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			_open_selected_briefing()


func _close() -> void:
	closed.emit()
	queue_free()


func _open_selected_briefing() -> void:
	var lid: String = Campaign.STORY_ORDER[_selected_story_slot]
	var idx := Campaign.index_for_id(lid)
	if idx >= 0:
		chapter_selected.emit(idx)


func selected_focus_control() -> Control:
	if _selected_story_slot >= 0 and _selected_story_slot < _node_buttons.size():
		var btn: Button = _node_buttons[_selected_story_slot]
		if is_instance_valid(btn):
			return btn
	return _launch_btn if is_instance_valid(_launch_btn) else null


func _open_chronicle(opener: Button) -> void:
	if get_node_or_null("CampaignChronicle") != null:
		return
	var ch = Chronicle.new()
	if OS.get_name() == "Windows":
		_map_content.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		ch.closed.connect(func() -> void:
			_map_content.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
			opener.grab_focus())
	add_child(ch)


func _build() -> void:
	var margin := MarginContainer.new()
	_map_content = margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 20
	margin.offset_right = -20
	margin.offset_top = 12
	margin.offset_bottom = -12
	add_child(margin)

	var root_box := VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 8)
	margin.add_child(root_box)

	# 顶部导航栏
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	root_box.add_child(top_bar)

	var title_lbl := Label.new()
	Localize.bind_text(title_lbl, "八幕战役 · 山河舆图")
	title_lbl.add_theme_font_size_override("font_size", 19 if Localize.is_wide_locale() else 23)
	title_lbl.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(title_lbl)

	var cleared_n := 0
	for lid in Campaign.STORY_ORDER:
		if bool(Campaign.level_record(lid).get("cleared", false)):
			cleared_n += 1
	var prog_lbl := Label.new()
	Localize.bind_format(prog_lbl, "已通 %d/8 幕", cleared_n)
	prog_lbl.add_theme_font_size_override("font_size", 13 if Localize.is_wide_locale() else 14)
	prog_lbl.add_theme_color_override("font_color", UITheme.COPPER_LIGHT)
	prog_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(prog_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spacer)

	var btn_fs := 13 if Localize.is_wide_locale() else 15
	var chron_btn := Button.new()
	chron_btn.name = "OpenChronicleBtn"
	Localize.bind_text(chron_btn, "📜 梁山聚义录")
	chron_btn.custom_minimum_size = Vector2(0, 36)
	chron_btn.add_theme_font_size_override("font_size", btn_fs)
	chron_btn.add_theme_color_override("font_color", UITheme.COMPLETE)
	chron_btn.pressed.connect(_open_chronicle.bind(chron_btn))
	top_bar.add_child(chron_btn)

	var grid_btn := Button.new()
	grid_btn.name = "ToggleCardGridBtn"
	Localize.bind_text(grid_btn, "▦ 卡片总览")
	grid_btn.custom_minimum_size = Vector2(0, 36)
	grid_btn.add_theme_font_size_override("font_size", btn_fs)
	grid_btn.pressed.connect(func() -> void: card_grid_requested.emit(_selected_story_slot))
	top_bar.add_child(grid_btn)

	var back_btn := Button.new()
	back_btn.name = "MapBackBtn"
	Localize.bind_text(back_btn, "← 返回主菜单")
	back_btn.custom_minimum_size = Vector2(0, 36)
	back_btn.add_theme_font_size_override("font_size", btn_fs)
	back_btn.pressed.connect(_close)
	top_bar.add_child(back_btn)

	# 若存在有效中途继续槽，保留置顶一行入口
	if _menu_owner != null:
		var flow := get_node_or_null("/root/ContinueFlow")
		if flow != null:
			var cont_host := VBoxContainer.new()
			cont_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			flow.add_campaign_continue_entry(cont_host, _menu_owner)
			if cont_host.get_child_count() > 0:
				root_box.add_child(cont_host)
			else:
				cont_host.queue_free()

	# 中部北宋水墨路线画卷
	var map_frame := PanelContainer.new()
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.custom_minimum_size = Vector2(0, 340)
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.085, 0.072, 0.056, 0.98)
	msb.border_color = UITheme.COPPER
	msb.set_border_width_all(2)
	msb.set_corner_radius_all(4)
	msb.content_margin_left = 8
	msb.content_margin_right = 8
	msb.content_margin_top = 8
	msb.content_margin_bottom = 8
	map_frame.add_theme_stylebox_override("panel", msb)
	root_box.add_child(map_frame)

	_canvas = _InkRouteCanvas.new()
	_canvas.owner_map = self
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.resized.connect(_layout_nodes)
	map_frame.add_child(_canvas)

	_node_buttons.clear()
	for slot in range(Campaign.STORY_ORDER.size()):
		var lid: String = Campaign.STORY_ORDER[slot]
		var btn := _make_node_button(slot, lid)
		_canvas.add_child(btn)
		_node_buttons.append(btn)

	# 底部宽幅章回卷宗栏（所有本地化长文本集中于此，节点上零长文案，8语零重叠）
	var dossier := PanelContainer.new()
	dossier.name = "MapDossier"
	dossier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dossier.custom_minimum_size = Vector2(0, 166)
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(UITheme.INK_SOFT, 0.98)
	dsb.border_color = UITheme.COPPER
	dsb.set_border_width_all(2)
	dsb.set_corner_radius_all(4)
	dsb.content_margin_left = 18
	dsb.content_margin_right = 18
	dsb.content_margin_top = 12
	dsb.content_margin_bottom = 12
	dossier.add_theme_stylebox_override("panel", dsb)
	root_box.add_child(dossier)

	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 16)
	dossier.add_child(drow)

	var port_wrap := CenterContainer.new()
	drow.add_child(port_wrap)
	_dossier_portrait = TextureRect.new()
	_dossier_portrait.custom_minimum_size = Vector2(86, 86)
	_dossier_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dossier_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	port_wrap.add_child(_dossier_portrait)

	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 4)
	drow.add_child(mid)

	_dossier_title = Label.new()
	_dossier_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dossier_title.add_theme_font_size_override("font_size", 17 if Localize.is_wide_locale() else 20)
	_dossier_title.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	mid.add_child(_dossier_title)

	_dossier_meta = Label.new()
	_dossier_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dossier_meta.add_theme_font_size_override("font_size", 13 if Localize.is_wide_locale() else 14)
	_dossier_meta.add_theme_color_override("font_color", UITheme.COPPER_LIGHT)
	mid.add_child(_dossier_meta)

	_dossier_goal = Label.new()
	_dossier_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dossier_goal.max_lines_visible = 3
	_dossier_goal.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_dossier_goal.add_theme_font_size_override("font_size", 12 if Localize.is_wide_locale() else 13)
	_dossier_goal.add_theme_color_override("font_color", UITheme.PAPER)
	mid.add_child(_dossier_goal)

	var right_col := VBoxContainer.new()
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	right_col.add_theme_constant_override("separation", 6)
	drow.add_child(right_col)

	_launch_btn = Button.new()
	_launch_btn.name = "MapLaunchBtn"
	Localize.bind_text(_launch_btn, "⚔ 查看简报并出征")
	_launch_btn.custom_minimum_size = Vector2(210, 46)
	_launch_btn.add_theme_font_size_override("font_size", 15 if Localize.is_wide_locale() else 17)
	_launch_btn.add_theme_color_override("font_color", UITheme.COMPLETE)
	_launch_btn.pressed.connect(_open_selected_briefing)
	right_col.add_child(_launch_btn)

	var nav_hint := Label.new()
	Localize.bind_text(nav_hint, "点选舆图节点 · 回车查看简报")
	nav_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav_hint.add_theme_font_size_override("font_size", 11 if Localize.is_wide_locale() else 12)
	nav_hint.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	right_col.add_child(nav_hint)

	_layout_nodes.call_deferred()


func _make_node_button(slot: int, lid: String) -> Button:
	var meta: Dictionary = Chronicle.chapter_meta(lid)
	var rec: Dictionary = Campaign.level_record(lid)
	var is_cleared: bool = bool(rec.get("cleared", false))
	var full_story: bool = bool(rec.get("story_complete", false))
	var idx := Campaign.index_for_id(lid)
	var is_rec := idx == _recommended_idx

	var btn := Button.new()
	btn.name = "MapNode_" + lid
	btn.custom_minimum_size = NODE_SIZE
	btn.size = NODE_SIZE
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var info: Dictionary = Campaign.LEVELS[idx] if idx >= 0 else {}
	Localize.bind_format(btn, "第 %d 幕 · %s", [slot + 1, String(info.get("title", lid))], &"tooltip_text")

	var tex := TextureRect.new()
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.offset_left = 5
	tex.offset_right = -5
	tex.offset_top = 5
	tex.offset_bottom = -5
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex.texture = Art.portrait_texture(String(meta.get("hero_key", "song_jiang")))
	tex.modulate = Color.WHITE if (is_cleared or is_rec) else Color(0.76, 0.72, 0.66, 0.92)
	btn.add_child(tex)

	var num_bg := ColorRect.new()
	num_bg.color = Color(0.06, 0.05, 0.04, 0.88)
	num_bg.position = Vector2(4, 4)
	num_bg.size = Vector2(22, 20)
	num_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(num_bg)

	var num_lbl := Label.new()
	num_lbl.text = str(slot + 1)
	num_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num_lbl.add_theme_font_size_override("font_size", 13)
	num_lbl.add_theme_color_override("font_color", UITheme.COMPLETE if is_rec else UITheme.PAPER_DARK)
	num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_bg.add_child(num_lbl)

	var glyph_bg := ColorRect.new()
	glyph_bg.color = Color(0.06, 0.05, 0.04, 0.88)
	glyph_bg.position = Vector2(NODE_SIZE.x - 26, NODE_SIZE.y - 24)
	glyph_bg.size = Vector2(22, 20)
	glyph_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(glyph_bg)

	var glyph_lbl := Label.new()
	glyph_lbl.text = "★" if full_story else ("✓" if is_cleared else ("▶" if is_rec else "·"))
	glyph_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glyph_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph_lbl.add_theme_font_size_override("font_size", 13)
	glyph_lbl.add_theme_color_override("font_color",
		Color("ffd866") if full_story else (UITheme.COMPLETE if (is_cleared or is_rec) else UITheme.PAPER_MUTED))
	glyph_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph_bg.add_child(glyph_lbl)

	btn.pressed.connect(func() -> void:
		if _selected_story_slot == slot:
			_open_selected_briefing()
		else:
			_select_slot(slot))
	return btn


func _node_center_for_slot(slot: int, canvas_size: Vector2) -> Vector2:
	var lid: String = Campaign.STORY_ORDER[slot]
	var norm: Vector2 = Chronicle.chapter_meta(lid).get("map_pos", Vector2(0.1 + slot * 0.11, 0.5))
	var pad_x := NODE_SIZE.x * 0.5 + 16.0
	var pad_y := NODE_SIZE.y * 0.5 + 14.0
	var usable_w := maxf(10.0, canvas_size.x - pad_x * 2.0)
	var usable_h := maxf(10.0, canvas_size.y - pad_y * 2.0)
	return Vector2(pad_x + norm.x * usable_w, pad_y + norm.y * usable_h)


func _layout_nodes() -> void:
	if _canvas == null or _node_buttons.size() != Campaign.STORY_ORDER.size():
		return
	var sz := _canvas.size
	if sz.x < 100.0 or sz.y < 100.0:
		sz = Vector2(1200.0, 380.0)
	for slot in range(_node_buttons.size()):
		var c := _node_center_for_slot(slot, sz)
		var btn: Button = _node_buttons[slot]
		btn.size = NODE_SIZE
		btn.position = c - NODE_SIZE * 0.5
	_canvas.queue_redraw()


func _select_slot(slot: int) -> void:
	_selected_story_slot = clampi(slot, 0, Campaign.STORY_ORDER.size() - 1)
	var lid: String = Campaign.STORY_ORDER[_selected_story_slot]
	var idx := Campaign.index_for_id(lid)
	var info: Dictionary = Campaign.LEVELS[idx] if idx >= 0 else {}
	var meta: Dictionary = Chronicle.chapter_meta(lid)
	var rec: Dictionary = Campaign.level_record(lid)

	for i in range(_node_buttons.size()):
		var b: Button = _node_buttons[i]
		var active := i == _selected_story_slot
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.18, 0.14, 0.08, 0.98) if active else Color(0.09, 0.08, 0.06, 0.94)
		sb.border_color = Color("ffd866") if active else UITheme.COPPER
		sb.set_border_width_all(3 if active else 1)
		sb.set_corner_radius_all(6)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)

	_dossier_portrait.texture = Art.portrait_texture(String(meta.get("hero_key", "song_jiang")))
	Localize.bind_render(_dossier_title, func() -> String:
		return "%s · %s  —  %s" % [
			Localize.format_text("第 %d 幕", _selected_story_slot + 1),
			Localize.text(String(info.get("title", lid))),
			Localize.text(String(meta.get("region", ""))),
		])

	var cleared: bool = bool(rec.get("cleared", false))
	var full_story: bool = bool(rec.get("story_complete", false))
	var b_done: int = int(rec.get("best_done", 0))
	var b_total: int = int(rec.get("story_total", 0))
	var core_goal := ""
	if not _goal_cache.has(lid) and idx >= 0:
		var scr: Script = load(String(info["script"]))
		if scr != null:
			var inst = scr.new()
			_goal_cache[lid] = {"goal": inst.campaign_core_goal(), "total": inst.campaign_story_goals().size()}
	if _goal_cache.has(lid):
		core_goal = String(_goal_cache[lid]["goal"])
		if b_total <= 0:
			b_total = int(_goal_cache[lid]["total"])

	Localize.bind_render(_dossier_meta, func() -> String:
		var status_txt := Localize.text("★ 演义印全收录") if full_story else (Localize.text("✓ 已通关") if cleared else Localize.text("▶ 待出征"))
		return "%s  ·  %s  ·  %s" % [
			Localize.text(String(info.get("sub", ""))),
			status_txt,
			Localize.format_text("演义印 %d/%d", [b_done, b_total]),
		])
	Localize.bind_text(_dossier_goal, core_goal)
	if _canvas != null:
		_canvas.queue_redraw()


class _InkRouteCanvas extends Control:
	var owner_map = null

	func _draw() -> void:
		if owner_map == null:
			return
		var sz := size
		if sz.x < 100.0 or sz.y < 100.0:
			return
		# 柔和北宋舆图底纹：远山墨线与水泊柔波（纯背景装饰，低饱和不抢前景）
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.095, 0.082, 0.064, 1.0))
		# 梁山水泊柔和湖影（右缘）
		draw_circle(Vector2(sz.x * 0.90, sz.y * 0.62), minf(sz.x, sz.y) * 0.24, Color(0.10, 0.16, 0.20, 0.36))
		# 远山写意折线
		var ridge := PackedVector2Array([
			Vector2(0, sz.y * 0.18), Vector2(sz.x * 0.16, sz.y * 0.08),
			Vector2(sz.x * 0.34, sz.y * 0.16), Vector2(sz.x * 0.56, sz.y * 0.07),
			Vector2(sz.x * 0.78, sz.y * 0.15), Vector2(sz.x, sz.y * 0.10),
		])
		draw_polyline(ridge, Color(0.28, 0.24, 0.19, 0.32), 2.0, true)
		# 黄河/大运河写意弧线
		var river := PackedVector2Array([
			Vector2(0, sz.y * 0.84), Vector2(sz.x * 0.24, sz.y * 0.88),
			Vector2(sz.x * 0.48, sz.y * 0.80), Vector2(sz.x * 0.72, sz.y * 0.84),
			Vector2(sz.x, sz.y * 0.68),
		])
		draw_polyline(river, Color(0.14, 0.24, 0.30, 0.45), 5.0, true)

		# 8 幕章回连线（已通路径呈暖金，待推进路径呈铜灰）
		var pts: Array[Vector2] = []
		for slot in range(Campaign.STORY_ORDER.size()):
			pts.append(owner_map._node_center_for_slot(slot, sz))
		for i in range(pts.size() - 1):
			var lid: String = Campaign.STORY_ORDER[i]
			var cleared: bool = bool(Campaign.level_record(lid).get("cleared", false))
			var col := Color(0.86, 0.68, 0.30, 0.85) if cleared else Color(0.42, 0.35, 0.26, 0.55)
			draw_line(pts[i], pts[i + 1], col, 3.5 if cleared else 2.2, true)
		# 当前选中节点外环
		var sel: int = owner_map._selected_story_slot
		if sel >= 0 and sel < pts.size():
			draw_arc(pts[sel], 52.0, 0.0, TAU, 36, Color(1.0, 0.84, 0.38, 0.72), 2.5, true)
