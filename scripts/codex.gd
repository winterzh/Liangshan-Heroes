extends Control
## 英雄图鉴：左侧按类型列出所有单位（含战役登场），右侧大图展示
## 头像 / 移动动画 / 攻击动画，下方一段生平。从主菜单「📖 英雄图鉴」进入。

const TYPE_ORDER := ["英雄", "步兵", "远程", "骑兵", "工人", "建筑"]

var _cur := ""
var _name_lbl: Label
var _sub_lbl: Label
var _abil_title: Label
var _abil_cards: VBoxContainer
var _abil_lbl: Label
var _bio_lbl: Label
var _lore_source: Label
var _port: AnimBox
var _walk: AnimBox
var _atk: AnimBox
var _direction_picker: OptionButton
var _dir_prev_btn: Button
var _dir_next_btn: Button
var _direction_index := 0
const PREVIEW_DIRECTIONS := ["se", "sw", "ne", "nw"]
var _lore_root: ColorRect
var _lore_panel: Panel
var _lore_name: Label
var _lore_text: Label
var _lore_scroll: ScrollContainer
var _detail_scroll: ScrollContainer
var _list_scroll: ScrollContainer
var _search_edit: LineEdit
var _list_btns: Dictionary = {}
var _list_groups: Array = []
var _selected_btn_style: StyleBoxFlat

# 触屏：手指拖动滚动列表（原生 ScrollContainer 在密集小按钮上不跟手，这里显式接管）
var _touch := false
var _active_scroll: ScrollContainer = null
var _drag_amt := 0.0
var _dragging_list := false


## 触屏：手指拖动滚动左列表/右详情。在 _input 里接管（早于子按钮消费），
## 拖动超过阈值即标记 _dragging_list，使本次松手不触发选中（区分点选 vs 滚动）。
func _input(e: InputEvent) -> void:
	if not _touch:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			_drag_amt = 0.0
			_dragging_list = false
			var p: Vector2 = e.position
			if _lore_root != null and _lore_root.visible:
				# 详情面板打开时为模态：手指在面板上→滚正文；在暗区→不滚背后（松手由 gui_input 收起）
				_active_scroll = _lore_scroll if (_lore_panel != null and _lore_panel.get_global_rect().has_point(p)) else null
			elif _list_scroll != null and _list_scroll.get_global_rect().has_point(p):
				_active_scroll = _list_scroll
			elif _detail_scroll != null and _detail_scroll.get_global_rect().has_point(p):
				_active_scroll = _detail_scroll
			else:
				_active_scroll = null
		# 松手不复位 _dragging_list：留给紧随的按钮 release 判定，下次按下再清
	elif e is InputEventScreenDrag and _active_scroll != null:
		_drag_amt += absf(e.relative.y)
		if _drag_amt > 10.0:
			_dragging_list = true
		_active_scroll.scroll_vertical -= int(e.relative.y)


func _unhandled_input(e: InputEvent) -> void:
	# ESC：先关小作文浮层；没开则返回主菜单
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		if _lore_root != null and _lore_root.visible:
			_hide_lore()
		elif _search_edit != null and (_search_edit.has_focus() or not _search_edit.text.is_empty()):
			_search_edit.clear()
			_search_edit.release_focus()
		else:
			get_tree().change_scene_to_file.call_deferred("res://scenes/menu.tscn")
		get_viewport().set_input_as_handled()


func _ready() -> void:
	theme = UITheme.shared()
	_touch = OS.has_feature("mobile") or OS.has_feature("web") or OS.get_environment("TOUCH_UI") == "1"
	var bg := ColorRect.new()
	bg.color = UITheme.INK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# 顶栏
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 18; top.offset_top = 12; top.offset_right = -18
	add_child(top)
	var title := Label.new()
	title.text = Localize.text("📖  英雄图鉴 · 水浒英雄传")
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	top.add_child(title)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(sp)
	var back := Button.new()
	back.text = Localize.text("返回主菜单")
	back.add_theme_font_size_override("font_size", 20)
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file.call_deferred("res://scenes/menu.tscn"))
	top.add_child(back)

	# 主体：左列表 + 右详情
	var body := HBoxContainer.new()
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_left = 18; body.offset_top = 58; body.offset_right = -18; body.offset_bottom = -16
	body.add_theme_constant_override("separation", 16)
	add_child(body)

	# 左：快捷检索框 + 分组单位列表（触屏或宽体欧语加宽，便于完整展示单位名）
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(340 if _touch or Localize.is_wide_locale() else 232, 0)
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 6)
	body.add_child(left_col)
	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "🔍"
	_search_edit.clear_button_enabled = true
	_search_edit.custom_minimum_size = Vector2(0, 38 if _touch else 30)
	_search_edit.add_theme_font_size_override("font_size", 18 if _touch else 15)
	_search_edit.text_changed.connect(_on_search_changed)
	left_col.add_child(_search_edit)
	_selected_btn_style = StyleBoxFlat.new()
	_selected_btn_style.bg_color = Color(0.24, 0.18, 0.10, 0.96)
	_selected_btn_style.border_color = UITheme.COPPER_LIGHT
	_selected_btn_style.set_border_width_all(2)
	_selected_btn_style.set_corner_radius_all(3)
	_selected_btn_style.content_margin_left = 6
	_selected_btn_style.content_margin_right = 6
	_selected_btn_style.content_margin_top = 3
	_selected_btn_style.content_margin_bottom = 3
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_col.add_child(scroll)
	_list_scroll = scroll
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5 if _touch else 3)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	# 一百单八将（天罡地煞）排在最前，按座次；其余按类型分组。
	var stars: Array = []
	var by_type := {}
	for key in Defs.UNITS:
		var d: Dictionary = Defs.UNITS[key]
		if bool(d.get("building", false)):
			# 建筑统一进「建筑」组：收可建造的 + 主基地(聚义厅)，跳过资源点/装饰/内容包占位
			if not (bool(d.get("buildable", false)) or key == "hall"):
				continue
		elif not CustomConfig.is_combat_unit(d):
			continue
		if Bios.star_rank(key) < 9999:
			stars.append(key)
		else:
			var t := _utype(d)
			if not by_type.has(t):
				by_type[t] = []
			(by_type[t] as Array).append(key)
	# 图鉴专条：STAR 名册里尚无战斗单位条目的一百单八将（新补的天罡/地煞）也列入「天罡地煞」。
	for sk in Bios.STAR:
		if not Defs.UNITS.has(sk):
			stars.append(sk)
	var first := ""
	stars.sort_custom(func(a, b): return Bios.star_rank(a) < Bios.star_rank(b))
	if not stars.is_empty():
		first = stars[0]
		_add_group(list, Localize.text("天罡地煞 · 梁山一百单八将"), stars)
	for t in TYPE_ORDER:
		if not by_type.has(t):
			continue
		var ks: Array = by_type[t]
		ks.sort_custom(func(a, b): return String(Defs.UNITS[a].get("name", a)) < String(Defs.UNITS[b].get("name", b)))
		if first == "":
			first = ks[0]
		_add_group(list, t, ks)

	# 右：详情（放进竖向滚动容器——4 技能英雄的技能详情很长，否则会把「生平」挤出屏幕外看不到）
	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(detail_scroll)
	_detail_scroll = detail_scroll
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 10)
	detail_scroll.add_child(detail)

	_name_lbl = Label.new()
	_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_lbl.add_theme_font_size_override("font_size", 34)
	_name_lbl.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	detail.add_child(_name_lbl)
	var edition := Label.new()
	edition.text = Localize.text("生平依据一百二十回本《水浒全传》；技能、数值及扩展兵种为游戏设计。")
	edition.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	edition.add_theme_font_size_override("font_size", 14)
	edition.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	detail.add_child(edition)
	_sub_lbl = Label.new()
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_lbl.add_theme_font_size_override("font_size", 17)
	_sub_lbl.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	detail.add_child(_sub_lbl)

	# 三大图：头像 / 移动 / 攻击
	# The existing vertical detail scroller can show wrapped rows in narrow
	# windows; fixed three-column minima clipped the attack preview at 960px.
	var imgs := HFlowContainer.new()
	imgs.add_theme_constant_override("h_separation", 18)
	imgs.add_theme_constant_override("v_separation", 18)
	detail.add_child(imgs)
	_port = _img_col(imgs, Localize.text("头像"))
	_walk = _img_col(imgs, Localize.text("移动动画"))
	_atk = _img_col(imgs, Localize.text("攻击动画"))
	var direction_row := HBoxContainer.new()
	direction_row.add_theme_constant_override("separation", 10)
	detail.add_child(direction_row)
	var direction_label := Label.new()
	direction_label.text = Localize.text("动作朝向")
	direction_row.add_child(direction_label)
	_dir_prev_btn = Button.new()
	_dir_prev_btn.text = "◀"
	_dir_prev_btn.focus_mode = Control.FOCUS_NONE
	_dir_prev_btn.custom_minimum_size = Vector2(36 if _touch else 30, 0)
	_dir_prev_btn.pressed.connect(func() -> void: _on_direction_selected(posmod(_direction_index - 1, PREVIEW_DIRECTIONS.size())))
	direction_row.add_child(_dir_prev_btn)
	_direction_picker = OptionButton.new()
	for direction_name in ["东南", "西南", "东北", "西北"]:
		_direction_picker.add_item(Localize.text(direction_name))
	_direction_picker.item_selected.connect(_on_direction_selected)
	direction_row.add_child(_direction_picker)
	_dir_next_btn = Button.new()
	_dir_next_btn.text = "▶"
	_dir_next_btn.focus_mode = Control.FOCUS_NONE
	_dir_next_btn.custom_minimum_size = Vector2(36 if _touch else 30, 0)
	_dir_next_btn.pressed.connect(func() -> void: _on_direction_selected(posmod(_direction_index + 1, PREVIEW_DIRECTIONS.size())))
	direction_row.add_child(_dir_next_btn)

	# 技能数值（仅有技能组的英雄显示，配青铜技能徽章卡片）
	_abil_title = Label.new()
	_abil_title.add_theme_font_size_override("font_size", 20)
	_abil_title.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	detail.add_child(_abil_title)
	_abil_cards = VBoxContainer.new()
	_abil_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_abil_cards.add_theme_constant_override("separation", 8)
	detail.add_child(_abil_cards)
	_abil_lbl = Label.new()
	_abil_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_abil_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_abil_lbl.add_theme_font_size_override("font_size", 16)
	_abil_lbl.add_theme_color_override("font_color", UITheme.PAPER)
	_abil_lbl.visible = false
	detail.add_child(_abil_lbl)

	var bio_head := HBoxContainer.new()
	bio_head.add_theme_constant_override("separation", 14)
	detail.add_child(bio_head)
	var bd_title := Label.new()
	bd_title.text = Localize.text("生平")
	bd_title.add_theme_font_size_override("font_size", 20)
	bd_title.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	bio_head.add_child(bd_title)
	var more := Button.new()
	more.text = Localize.text("详细 ▸")
	more.add_theme_font_size_override("font_size", 16)
	more.focus_mode = Control.FOCUS_NONE
	more.pressed.connect(_show_lore)
	bio_head.add_child(more)
	_bio_lbl = Label.new()
	_bio_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bio_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bio_lbl.add_theme_font_size_override("font_size", 19)
	_bio_lbl.add_theme_color_override("font_color", UITheme.PAPER)
	detail.add_child(_bio_lbl)

	_build_lore_overlay()

	if first != "":
		_select(first)


## 「详细」生平：从右侧推出约半屏的古朴卷轴面板（点左侧暗区 / ✕ / ESC 收起）。
## 修复点：每次打开滚动回顶（不再「共享」上一位的位置）；面板自占半屏、拖动不再误触关闭。
func _build_lore_overlay() -> void:
	_lore_root = ColorRect.new()
	_lore_root.color = Color(0, 0, 0, 0.5)
	_lore_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lore_root.mouse_filter = Control.MOUSE_FILTER_STOP   # 模态：自己接点击、挡住背后图鉴
	_lore_root.visible = false
	# 收起只认「暗区上的明确点击/轻点」：左键单击 或 触屏轻点。
	# 关键：滚轮(WHEEL_*)也是 InputEventMouseButton——正文滚到底时滚轮事件会冒泡到此，
	# 必须按 button_index 过滤掉，否则「滚到底就直接关了」。滚动绝不触发收起。
	_lore_root.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_hide_lore()
		elif e is InputEventScreenTouch and e.pressed:
			_hide_lore())
	add_child(_lore_root)

	# 古朴宋体（系统字，零打包）：宋体/明体/思源宋体/Noto Serif CJK，找不到退回衬线
	var serif := UITheme.locale_font()

	# 右侧推出的卷轴面板（Panel=自由定位，便于滑入动画）
	_lore_panel = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.91, 0.85, 0.71)          # 米黄宣纸
	sb.border_color = Color(0.42, 0.30, 0.16)       # 深褐装订边
	sb.border_width_left = 5
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 16
	_lore_panel.add_theme_stylebox_override("panel", sb)
	_lore_root.add_child(_lore_panel)

	var cv := VBoxContainer.new()
	cv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cv.offset_left = 38; cv.offset_top = 26; cv.offset_right = -30; cv.offset_bottom = -26
	cv.add_theme_constant_override("separation", 14)
	_lore_panel.add_child(cv)

	# 标题行：名号（朱砂印色）+ ✕
	var head := HBoxContainer.new()
	cv.add_child(head)
	_lore_name = Label.new()
	_lore_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore_name.add_theme_font_override("font", serif)
	_lore_name.add_theme_font_size_override("font_size", 33)
	_lore_name.add_theme_color_override("font_color", Color(0.46, 0.13, 0.10))   # 朱砂
	_lore_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_lore_name)
	var close := Button.new()
	close.text = "✕"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_font_size_override("font_size", 26)
	close.add_theme_color_override("font_color", Color(0.35, 0.24, 0.14))
	close.add_theme_color_override("font_hover_color", Color(0.6, 0.18, 0.12))
	close.pressed.connect(_hide_lore)
	head.add_child(close)

	# 朱栏分隔线
	var rule := ColorRect.new()
	rule.color = Color(0.42, 0.30, 0.16, 0.55)
	rule.custom_minimum_size = Vector2(0, 2)
	cv.add_child(rule)

	# 正文滚动区（横向滚动关→正文按面板宽自动换行）
	_lore_scroll = ScrollContainer.new()
	_lore_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_lore_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lore_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(_lore_scroll)
	_lore_text = Label.new()
	_lore_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lore_text.add_theme_font_override("font", serif)
	_lore_text.add_theme_font_size_override("font_size", 22)
	_lore_text.add_theme_color_override("font_color", Color(0.15, 0.10, 0.05))   # 墨色
	_lore_text.add_theme_constant_override("line_spacing", 13)
	_lore_scroll.add_child(_lore_text)
	_lore_source = Label.new()
	_lore_source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore_source.add_theme_font_size_override("font_size", 14)
	_lore_source.add_theme_color_override("font_color", Color(0.35, 0.24, 0.14))
	cv.add_child(_lore_source)


func _show_lore() -> void:
	if _cur == "" or _lore_root == null:
		return
	var d: Dictionary = Defs.UNITS.get(_cur, {})
	var sl: String = _localized_star_label(_cur)
	_lore_name.text = _disp_name(_cur) + ("　〔%s〕" % sl if sl != "" else "")
	_lore_text.text = Bios.get_lore(_cur, _utype(d))
	var chapters: Array = LoreData.CHAPTERS.get(_cur, [])
	var chapter_labels := PackedStringArray()
	for chapter in chapters:
		chapter_labels.append(str(chapter))
	_lore_source.text = Localize.format_text("原著依据：第 %s 回（一百二十回本）", ", ".join(chapter_labels)) if not chapters.is_empty() else Localize.text("人物与单位说明；战斗能力为游戏设计。")
	var vp: Vector2 = get_viewport_rect().size
	var pw: float = clampf(vp.x * 0.54, 360.0, 760.0)   # 约半屏多一点，限个上下界
	_lore_panel.size = Vector2(pw, vp.y)
	_lore_panel.position = Vector2(vp.x, 0.0)            # 起始：屏幕右外
	_lore_root.visible = true
	_lore_scroll.scroll_vertical = 0                     # 每次打开回到开头（修共享滚动）
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_lore_panel, "position:x", vp.x - pw, 0.22)   # 从右推出


func _hide_lore() -> void:
	if _lore_root == null or not _lore_root.visible:
		return
	var vp: Vector2 = get_viewport_rect().size
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(_lore_panel, "position:x", vp.x, 0.16)        # 滑回右外
	tw.tween_callback(func() -> void: _lore_root.visible = false)


## 列表分组：一个标题 + 若干单位按钮
func _add_group(list: VBoxContainer, title: String, keys: Array) -> void:
	var hd := Label.new()
	hd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hd.text = "【%s】%d" % [Localize.text(title), keys.size()]
	hd.add_theme_font_size_override("font_size", 18 if _touch else 15)
	hd.add_theme_color_override("font_color", UITheme.COPPER_LIGHT)
	list.add_child(hd)
	var entries: Array = []
	for k in keys:
		var b := Button.new()
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var sl: String = _localized_star_label(k)
		b.text = "  " + _disp_name(k) + ("　" + sl.split(" · ")[1] if sl != "" else "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 22 if _touch else 17)
		if _touch:
			b.custom_minimum_size = Vector2(0, 54)   # 触屏：加高便于手指点选
		b.focus_mode = Control.FOCUS_NONE
		var key: String = k
		b.pressed.connect(func() -> void:
			if _dragging_list:   # 拖动滚动中误触 → 不选中
				return
			_select(key))
		list.add_child(b)
		_list_btns[key] = b
		var raw_name := String(Defs.UNITS.get(key, {}).get("name", key))
		var hay := (b.text + " " + raw_name + " " + key).to_lower()
		entries.append({"btn": b, "hay": hay})
	_list_groups.append({"header": hd, "entries": entries})


func _on_search_changed(query: String) -> void:
	var q := query.strip_edges().to_lower()
	for grp in _list_groups:
		var any_vis := false
		for entry in grp["entries"]:
			var show_btn: bool = q.is_empty() or String(entry["hay"]).find(q) != -1
			(entry["btn"] as Button).visible = show_btn
			if show_btn:
				any_vis = true
		(grp["header"] as Label).visible = any_vis
	if _list_scroll != null:
		_list_scroll.scroll_vertical = 0


## 一列：标题 + 动画框
func _img_col(parent: Container, cap: String) -> AnimBox:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	parent.add_child(col)
	var box := AnimBox.new()
	col.add_child(box)
	var lb := Label.new()
	lb.text = cap
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.custom_minimum_size = Vector2(232, 0)
	lb.add_theme_font_size_override("font_size", 16)
	lb.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	col.add_child(lb)
	return box


func _select(key: String) -> void:
	var prev_key := _cur
	_cur = key
	if _list_btns.has(prev_key):
		var pb: Button = _list_btns[prev_key]
		if is_instance_valid(pb):
			pb.remove_theme_stylebox_override("normal")
			pb.remove_theme_color_override("font_color")
	if _list_btns.has(key) and _selected_btn_style != null:
		var cb: Button = _list_btns[key]
		if is_instance_valid(cb):
			cb.add_theme_stylebox_override("normal", _selected_btn_style)
			cb.add_theme_color_override("font_color", Color("ffe8a3"))
	if _detail_scroll != null:
		_detail_scroll.scroll_vertical = 0   # 切换武将→右侧详情回到顶部（修「共享滚动」）
	var d: Dictionary = Defs.UNITS.get(key, {})
	var t := _utype(d)
	var sl: String = _localized_star_label(key)
	_name_lbl.text = _disp_name(key) + ("　〔%s〕" % sl if sl != "" else "")
	if d.is_empty():
		_sub_lbl.text = Localize.text("梁山一百单八将 · 图鉴专条")   # 无战斗单位条目者：不显血攻射程
	else:
		_sub_lbl.text = _stat_block(d, t)
	_bio_lbl.text = Bios.get_bio(key, t)
	if key == "ruan_brother":
		_bio_lbl.text = Localize.text("阮小二，号「立地太岁」，石碣村渔人，阮氏三兄弟中的长兄。参与智取生辰纲，入梁山后为水军头领。\n\n本条记阮小二生平；战斗单位「阮氏好汉」合并表现阮氏兄弟。")
	# 技能（1/2/3 级数值）：有技能组的英雄；战役单将退回单技能
	var abil: Array = d.get("abilities", [])
	if abil.is_empty() and String(d.get("ability", "")) != "":
		abil = [d["ability"]]
	for c in _abil_cards.get_children():
		c.queue_free()
	if abil.is_empty():
		_abil_title.text = ""
		_abil_title.visible = false
		_abil_cards.visible = false
		_abil_lbl.text = ""
		_abil_lbl.visible = false
	else:
		_abil_title.text = Localize.text("技能（数值＝1级 / 2级 / 3级）")
		_abil_title.visible = true
		_abil_cards.visible = true
		_abil_lbl.visible = false
		var slots := Settings.command_key_labels()
		var txt := ""
		for i in abil.size():
			var aid: String = abil[i]
			var a: Dictionary = Defs.ABILITIES.get(aid, {})
			if a.is_empty():
				continue
			var head: String = (slots[i] if i < slots.size() else "·") + " " + Localize.text(String(a.get("name", aid)))
			var eff_d: Dictionary = a.get("effect", {})
			var is_passive := bool(a.get("passive", false))
			var has_active: bool = eff_d.has("active_kind")
			if is_passive and not has_active:
				head += Localize.text("（被动）")
			else:
				if int(a.get("max_charges", 0)) > 0:
					head += Localize.format_text("　%d点充能·每%ss恢复1点", [int(a["max_charges"]), str(a.get("charge_recovery", 0.0))])
				else:
					var cr: Array = a.get("cd_ranks", [])
					if cr.size() == 3:
						head += "　cd%s/%s/%ss" % [str(cr[0]), str(cr[1]), str(cr[2])]
					else:
						head += "　cd%ss" % str(a.get("cd", 0.0))
				if is_passive and has_active:
					head += Localize.text("（被动+主动）")
			# 技能详情：说明文字 + 各级数值速览
			var raw_desc := Defs.ability_desc(aid, 1)
			var desc_txt := raw_desc.replace("\n", "\n    ")
			var lv_txt := Defs.ability_levels(aid)
			txt += head + "\n    " + desc_txt + ("\n    " + lv_txt if lv_txt != "" else "") + "\n\n"
			_add_ability_card(aid, head, raw_desc, lv_txt)
		_abil_lbl.text = txt.strip_edges()
	# 塔：图鉴展示「旋转」——头像=中心格底座；移动/攻击框=循环塔自带的 8 向帧（已脚底对齐→塔身不跳、只武器转）
	if bool(d.get("building", false)) and bool(d.get("ranged", false)) and Art.tower_sheet(key) != null:
		_port.set_frames([Art.tower_dir_texture(key, Vector2i(1, 1))])
		var ring := [Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2),
			Vector2i(1, 2), Vector2i(0, 2), Vector2i(0, 1), Vector2i(0, 0)]   # 顺时针一圈
		# tower_sheet 已非空 → tower_dir_texture 各格必非空，无需逐格判空
		var tf: Array = []
		for rc in ring:
			tf.append(Art.tower_dir_texture(key, rc))
		_walk.set_frames(tf)
		_atk.set_frames(tf)
		_direction_picker.disabled = true
		if _dir_prev_btn != null: _dir_prev_btn.disabled = true
		if _dir_next_btn != null: _dir_next_btn.disabled = true
		return
	# 头像：肖像 → 头像图标 → 立绘
	var ptex: Texture2D = Art.ui_portrait_texture(key)
	if ptex == null:
		ptex = Art.unit_texture(key)
	_port.set_frames([ptex] if ptex != null else [])
	_refresh_animations()


func _add_ability_card(aid: String, head: String, desc_txt: String, lv_txt: String) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.15, 0.12, 0.08, 0.52)
	csb.border_color = Color(0.66, 0.50, 0.25, 0.70)
	csb.border_width_left = 3
	csb.border_width_top = 1
	csb.border_width_right = 1
	csb.border_width_bottom = 1
	csb.corner_radius_top_left = 4
	csb.corner_radius_top_right = 4
	csb.corner_radius_bottom_left = 4
	csb.corner_radius_bottom_right = 4
	csb.content_margin_left = 10
	csb.content_margin_right = 10
	csb.content_margin_top = 8
	csb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", csb)
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var icon_path: String = Art.ability_icon_path(aid)
	var icon_tex: Texture2D = Art.ability_icon_texture(icon_path) if not icon_path.is_empty() else null
	if icon_tex != null:
		var holder := CenterContainer.new()
		holder.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var frame := PanelContainer.new()
		var fsb := StyleBoxFlat.new()
		fsb.bg_color = Color(0.08, 0.07, 0.05, 0.92)
		fsb.border_color = Color(0.84, 0.67, 0.36, 0.92)
		fsb.set_border_width_all(2)
		fsb.set_corner_radius_all(4)
		fsb.set_content_margin_all(2)
		frame.add_theme_stylebox_override("panel", fsb)
		var tr := TextureRect.new()
		tr.texture = icon_tex
		tr.custom_minimum_size = Vector2(36, 36)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		frame.add_child(tr)
		holder.add_child(frame)
		row.add_child(holder)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	row.add_child(col)
	var h_lbl := Label.new()
	h_lbl.text = head
	h_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_lbl.add_theme_font_size_override("font_size", 17)
	h_lbl.add_theme_color_override("font_color", Color("ffe8a3"))
	col.add_child(h_lbl)
	var d_lbl := Label.new()
	d_lbl.text = desc_txt
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_lbl.add_theme_font_size_override("font_size", 15)
	d_lbl.add_theme_color_override("font_color", UITheme.PAPER)
	col.add_child(d_lbl)
	if not lv_txt.is_empty():
		var l_lbl := Label.new()
		l_lbl.text = lv_txt
		l_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l_lbl.add_theme_font_size_override("font_size", 14)
		l_lbl.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
		col.add_child(l_lbl)
	_abil_cards.add_child(card)


func _on_direction_selected(index: int) -> void:
	if index < 0 or index >= PREVIEW_DIRECTIONS.size(): return
	_direction_index = index
	_direction_picker.select(index)
	_refresh_animations()


func _preview_frames(key: String, state: String, direction: String) -> Array:
	var frames: Array = Art.unit_anim_frames(key, state, direction)
	if frames.is_empty() and state == "attack":
		frames = Art.unit_anim_frames(key, "walk", direction)
	if frames.is_empty():
		var texture: Texture2D = Art.unit_texture(key, "", direction)
		if texture != null: frames = [texture]
	return frames


func _refresh_animations() -> void:
	var has_direction := false
	for direction in PREVIEW_DIRECTIONS:
		for state in ["idle", "walk", "attack"]:
			if Art.unit_anim_uses_directional_source(_cur, state, direction):
				has_direction = true
	_direction_picker.disabled = not has_direction
	if _dir_prev_btn != null: _dir_prev_btn.disabled = not has_direction
	if _dir_next_btn != null: _dir_next_btn.disabled = not has_direction
	var direction: String = PREVIEW_DIRECTIONS[_direction_index] if has_direction else ""
	# One fit envelope for both actions and all views prevents body-size changes
	# when a larger padded attack frame or a different facing is selected.
	var fit_frames: Array = []
	if has_direction:
		for facing in PREVIEW_DIRECTIONS:
			for state in ["walk", "attack"]:
				fit_frames.append_array(_preview_frames(_cur, state, facing))
	_walk.set_frames(_preview_frames(_cur, "walk", direction), has_direction, fit_frames)
	_atk.set_frames(_preview_frames(_cur, "attack", direction), has_direction, fit_frames)


## 图鉴优先使用星将本名；合并战斗单位的名称另在说明中交代。
func _disp_name(key: String) -> String:
	if Bios.STAR.has(key):
		return Localize.text(Bios.star_name(key))
	if Defs.UNITS.has(key):
		return Localize.text(String(Defs.UNITS[key].get("name", key)))
	return key


## 详细数值条：血量/攻击/攻击间隔/射程/移速/造价/人口/建造·训练/特性——建筑与英雄/单位通用。
## 本作无独立「护甲」数值（减伤靠护甲科技），故以血量代表耐久；攻击间隔=出手冷却(cd)。
func _stat_block(d: Dictionary, t: String) -> String:
	var p: Array = []
	if int(d.get("hp", 0)) > 0:
		p.append(Localize.format_text("血量 %d", int(d.get("hp", 0))))
	var atk := int(d.get("atk", 0))
	if atk > 0:
		p.append(Localize.format_text("攻击 %d", atk))
		var cd := float(d.get("cd", 0.0))
		if cd > 0.0:
			p.append(Localize.format_text("攻击间隔 %.2fs", cd))
		var rng := int(d.get("range", 0))
		if rng > 0:
			p.append(Localize.format_text("射程 %d", rng))
	var spd := int(d.get("speed", 0))
	if spd > 0:
		p.append(Localize.format_text("移速 %d", spd))
	var cg := int(d.get("cost_gold", 0))
	var cw := int(d.get("cost_wood", 0))
	if cg > 0 or cw > 0:
		p.append(Localize.format_text("造价 金%d/木%d", [cg, cw]))
	if int(d.get("pop", 0)) > 0:
		p.append(Localize.format_text("占人口 %d", int(d.get("pop", 0))))
	if int(d.get("provides_pop", 0)) > 0:
		p.append(Localize.format_text("供给人口 +%d", int(d.get("provides_pop", 0))))
	if int(d.get("build_time", 0)) > 0:
		p.append(Localize.format_text("建造 %ds", int(d.get("build_time", 0))))
	if int(d.get("train_time", 0)) > 0:
		p.append(Localize.format_text("训练 %ds", int(d.get("train_time", 0))))
	if int(d.get("garrison_cap", 0)) > 0:
		p.append(Localize.format_text("可驻军 %d", int(d.get("garrison_cap", 0))))
	if float(d.get("splash", 0.0)) > 0.0:
		p.append(Localize.format_text("溅射半径 %d", int(d.get("splash", 0.0))))
	if float(d.get("bonus_cav", 1.0)) > 1.0:
		p.append(Localize.format_text("克骑兵 ×%.1f", float(d.get("bonus_cav", 1.0))))
	if float(d.get("bonus_hero", 1.0)) > 1.0:
		p.append(Localize.format_text("克英雄 ×%.1f", float(d.get("bonus_hero", 1.0))))
	if float(d.get("slow_mult", 1.0)) < 1.0:
		p.append(Localize.format_text("减速 %d%%·%.1fs", [int(round((1.0 - float(d.get("slow_mult", 1.0))) * 100.0)), float(d.get("slow_dur", 0.0))]))
	if String(d.get("aura", "")) != "":
		var an: String = {"atk": Localize.text("攻击"), "speed": Localize.text("移速"), "def": Localize.text("防御")}.get(String(d.get("aura", "")), String(d.get("aura", "")))
		p.append(Localize.format_text("光环·%s ×%.2f(半径%d)", [an, float(d.get("aura_p", 1.0)), int(d.get("aura_r", 0))]))
	var head := Localize.text(t)
	return head + "　|　" + "　".join(p)


func _utype(d: Dictionary) -> String:
	if bool(d.get("building", false)): return "建筑"
	if bool(d.get("hero", false)): return "英雄"
	if bool(d.get("worker", false)): return "工人"
	if bool(d.get("cavalry", false)): return "骑兵"
	if bool(d.get("ranged", false)): return "远程"
	return "步兵"


## 动画框：>1 帧时按 fps 循环播放（塔=循环 8 向帧即转向动画），否则静态展示。
class AnimBox extends Control:
	var frames: Array = []
	var fps := 6.0
	var _t := 0.0
	var _i := 0
	var _anchored := false
	var _fit_bounds := Rect2()

	func _init() -> void:
		custom_minimum_size = Vector2(232, 232)
		clip_contents = true

	func set_frames(fr: Array, anchored := false, fit_frames: Array = []) -> void:
		frames = fr; _i = 0; _t = 0.0
		_anchored = anchored
		fps = 4.0 if anchored else 6.0
		var first := true
		for texture in (fit_frames if not fit_frames.is_empty() else frames):
			if texture == null: continue
			var geometry := _frame_geometry(texture)
			var content: Rect2 = geometry.content_rect
			_fit_bounds = content if first else _fit_bounds.merge(content)
			first = false
		queue_redraw()

	# Unit's authored rectangle in a normalized logical space (body size = 1).
	# Atlas margins are transparent, so only the sampled content affects fitting.
	func _frame_geometry(tex: Texture2D) -> Dictionary:
		var ts := tex.get_size()
		var body_scale := 1.0
		var scale_meta: Variant = tex.get_meta("draw_scale", 1.0)
		if (scale_meta is float or scale_meta is int) and is_finite(float(scale_meta)):
			body_scale = clampf(float(scale_meta), 0.25, 4.0)
		var offset := Vector2.ZERO
		var offset_meta: Variant = tex.get_meta("draw_offset_px", Vector2.ZERO)
		if offset_meta is Vector2 and offset_meta.is_finite(): offset = offset_meta
		var rect := Rect2(Vector2(-0.5, -0.82) * body_scale + offset * body_scale / maxf(ts.y, 1.0), Vector2.ONE * body_scale)
		var content := rect
		if tex is AtlasTexture and ts.x > 0 and ts.y > 0:
			content = Rect2(rect.position + tex.margin.position / ts * rect.size, tex.region.size / ts * rect.size)
		return {"rect": rect, "content_rect": content}

	func frame_layout(index: int) -> Dictionary:
		if frames.is_empty(): return {}
		var tex: Texture2D = frames[posmod(index, frames.size())]
		if tex == null or tex.get_width() <= 0 or tex.get_height() <= 0: return {}
		if not _anchored:
			var factor := minf((size.x - 16.0) / tex.get_width(), (size.y - 16.0) / tex.get_height())
			var rect := Rect2((size - tex.get_size() * factor) * 0.5, tex.get_size() * factor)
			return {"rect": rect, "content_rect": rect, "ground": size * 0.5, "scale": factor, "authored": false}
		var horizontal := maxf(absf(_fit_bounds.position.x), absf(_fit_bounds.end.x))
		var above := maxf(-_fit_bounds.position.y, 0.0)
		var below := maxf(_fit_bounds.end.y, 0.0)
		var factor := minf((size.x * 0.5 - 8.0) / maxf(horizontal, 0.001), (size.y - 24.0) / maxf(above + below, 0.001))
		factor = maxf(factor, 0.001)
		# Reserve space for authored content below the logical feet. A fixed near-
		# bottom anchor would shrink every frame to fit a few pixels of clearance.
		var ground := Vector2(size.x * 0.5, size.y - 12.0 - below * factor)
		var geometry := _frame_geometry(tex)
		var rect: Rect2 = geometry.rect
		var content: Rect2 = geometry.content_rect
		return {"rect": Rect2(ground + rect.position * factor, rect.size * factor), "content_rect": Rect2(ground + content.position * factor, content.size * factor), "ground": ground, "scale": factor, "authored": true}

	func _process(delta: float) -> void:
		if frames.size() > 1:
			_t += delta * fps
			if _t >= 1.0:
				_t -= 1.0
				_i = (_i + 1) % frames.size()
				queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.10, 0.07))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.45, 0.37, 0.24), false, 2.0)
		if frames.is_empty():
			draw_string(ThemeDB.fallback_font, Vector2(0, size.y * 0.52), "—", HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color(0.5, 0.45, 0.4))
			return
		var tex: Texture2D = frames[_i % frames.size()]
		if tex == null:
			return
		var layout := frame_layout(_i)
		if not layout.is_empty(): draw_texture_rect(tex, layout.rect, false)


func _localized_star_label(key: String) -> String:
	var parts := Bios.star_label(key).split(" · ")
	for i in parts.size():
		parts[i] = Localize.text(parts[i])
	return " · ".join(parts)
