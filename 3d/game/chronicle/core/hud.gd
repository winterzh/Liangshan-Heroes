class_name SagaHUD
extends CanvasLayer
## 战斗界面：顶部状态、战报消息、剧情对话、开战按钮、胜负结算。

signal start_battle
signal intro_done
signal restart
signal to_menu
signal resume_game
signal quit_game

const SkillInfo = preload("res://chronicle/defense/skill_info.gd")
const NoticeInk = preload("res://chronicle/defense/notification_ink.gd")
const DesktopInk = preload("res://chronicle/interface/desktop_skin.gd")
const Tally = preload("res://chronicle/interface/tally90.gd")
const DesktopReport = preload("res://chronicle/interface/desktop_report.gd")
const Touch = preload("res://scripts/touch_shell.gd")
const TouchOrder = preload("res://chronicle/interface/order90.gd")
const TouchHUD = preload("res://chronicle/core/touch_hud_layout.gd")
const TouchCard = preload("res://chronicle/core/touch_hud_card.gd")
const TouchWords = preload("res://chronicle/core/touch_hud_words.gd")
const TouchFrameTimes = preload("res://chronicle/core/touch_frame_times.gd")
const SPEAKER_COLORS := {
	"宋江": UITheme.PAPER_DARK, "吴用": UITheme.COPPER_LIGHT, "林冲": UITheme.WARNING,
	"花荣": UITheme.COMPLETE, "高俅": UITheme.DANGER, "旁白": UITheme.PAPER,
	"军令": UITheme.COMPLETE,
}

var top_label: Label
var _defense_forecast: PanelContainer
var defense_watch
var _contextual_hint: PanelContainer
var _fps_label: Label       # 右上角实时帧率，独立于战场时钟。
var msg_box: VBoxContainer
var start_btn: Button
var battle = null

# 顶部资源条（仅自由「遭遇战」模式显示）
var _res_bar: PanelContainer
var _res_gold: Label
var _res_wood: Label
var _res_pop: Label
var _res_idle: Button     # 闲置喽啰徽标：显示闲置数，点击轮流选中（经典RTS式）
var _combat_stats_toggle: CheckButton
var _compact_combat_stats := false

# 底部指挥面板
var minimap: Minimap
var _minimap_slot: Control
var _bottom_panel: PanelContainer
var _bottom_margin: MarginContainer
var _bottom_row: HBoxContainer
var _command_scroll: ScrollContainer
var _field_bar: GridContainer
var _deck := preload("res://chronicle/core/selection_deck.gd").new()
var _order_hint: Label
var _order_hint_time := 0.0
var _order_hint_pending := false
var _selection_scroll: ScrollContainer
var _desktop_hero_dense := false
var _port_holder: Control
var _status_panel := preload("res://chronicle/interface/status_panel84.gd").new()
var _port_tex: TextureRect
var _port_fallback: ColorRect
var _port_char: Label
var _port_frame: Panel       # 多选时点亮的金色边框：标出面板里这位就是「活动单位」
var _delete_btn: Button      # 拆除按钮（选中己方单位/建筑时出现；亦可按 Delete）
var _info_box: VBoxContainer
var _info_name: Label
var _info_hp: Label
var _info_stats: Label
var _skill_bar: GridContainer      # 命令卡：英雄技能/工人建造/生产训练（生产时多列分两排）
var _queue_bar: VBoxContainer      # 生产队列专栏（仅生产建筑显示，与训练按钮分开，清晰可撤）
var _sel_grid: Control
var _roster: Panel
var _roster_slot: Control
var _roster_caption: Label
var _roster_active := 0
var _member_id := 0
var _member_release_ms := 0
var _member_pixel := Vector2.ZERO
var _active_fraction := 0.
var _sel_ref: Array = []
var _grid_keys: Array = []
var _skill_keys: Array = []
var _bottom_collapsed := false
var _bottom_hint: Label
var _panel_accum := 0.0
var _control_help: Label
var _control_help_panel: PanelContainer
var _control_help_toggle: CheckButton
var _info_dock: VBoxContainer
var _info_dock_reserve: Control

# 英雄物品栏：宽屏在右下信息按钮下方内嵌 6×1；触屏/窄屏折叠为按钮，点开 3×2 浮层。
var _inventory_dock: VBoxContainer
var _inventory_title: Label
var _inventory_inline: PanelContainer
var _inventory_grid: GridContainer
var _inventory_toggle: Button
var _inventory_popup: PanelContainer
var _inventory_popup_grid: GridContainer
var _inventory_popup_open := false
var _inventory_hero: SagaUnit = null

# 底栏最右信息区：上方展开/收起，下方桌面操作说明。
var _info_panel: PanelContainer
var _info_toggle: Button
var _info_scroll: ScrollContainer
var _info_log: VBoxContainer
var _info_latest: Button
var _info_count: Label
var _info_new := 0
var _info_expanded := false
var _info_unread := 0
var _message_log: Array = []
var _toast_layout_pending := false
var _info_scroll_pending := false
var _info_scroll_restore := Vector2i(-1, -1)
var _legacy_show_control_help := false
const INFO_LOG_CAP := 50

# 悬浮技能说明（鼠标移到命令卡/技能图标上即时浮现一张说明卡）
const StatusNote90=preload("res://chronicle/interface/status_note90.gd")
var _tip_panel: StatusNote90
var _tip_icon: TipPicture
var _tip_compact_key := ""
var _tip_title: Label
var _tip_body: Label
var _frame_pacing: RefCounted
var _tip_foot: Label
var _tip_warning: Label
var _tip_owner = null
var _tip_anchor := Rect2()

var _intro_root: ColorRect
var _intro_name: Label
var _intro_text: Label
var _intro_port_tex: TextureRect
var _intro_port_fallback: ColorRect
var _intro_port_char: Label
var _intro_lines: Array = []
var _translate_intro := true
var _intro_i := 0

var _end_root: ColorRect
var _end_title: Label
var _end_sub: Label
var _end_tally: Label     # 各路好汉战功（按英雄歼敌排行）
var _end_tally_scroll: ScrollContainer
var _desktop_report: DesktopReport
var _end_next: Button

var _pause_root: ColorRect
var _pause_options: VBoxContainer
var _pause_confirm: VBoxContainer
var _pause_confirm_title: Label
var _pause_confirm_text: Label
var _pause_confirm_button: Button
var _pause_cancel_button: Button
var _pause_resume_button: Button
var _pause_pending_action := ""

# AI友好模式·自动镜头按钮：左下角（全员托管后出现，点一下开/关自动镜头；开启时呼吸闪烁）
var _autocam_btn: Button
var _autocam_on := false
var _autocam_pulse := 0.0
var _responsive_layout_revision := 0
var _safe_layout_signature := ""

# 触屏布局：屏上操作栏 + 编队 chips（手机/网页或收到首个触摸事件时启用）
var touch_ui := false
var _touch_built := false
var _mobile: TouchHUD
var _frame_history: TouchFrameTimes
var _frame_details: TouchFrameTimes.Readout
var _touch_safe := Vector4.ZERO
var _touch_safe_frame := -1
var _touch_rail_age := 0.0
var _touch_actions: HBoxContainer
var _act_amove: TouchOrder
var _act_stop: TouchOrder
var _act_stance: TouchOrder
var _act_delete: TouchOrder
var _act_cancel: TouchOrder
var _act_eject: TouchOrder
var _act_auto: TouchOrder       # 托管：当前英雄自动放招/加点/进攻（开→显示「取消托管」）
var _act_allauto: TouchOrder    # 托管军：全军托管/取消（label 随全员状态变）
var _touch_groups: HBoxContainer
var _group_chips: Array = []
var _hero_bar: GridContainer
var _hero_keys: Array = []
var _skill_rail: VBoxContainer   # 右缘常驻技能轨（每英雄一行，免选直放）
var _skill_rail_keys: Array = []
const SKILL_RAIL_AVOID_GAP := 8.0
const SKILL_RAIL_MAX_WIDTH_RATIO := 0.25
var _skill_rail_cell := Vector2(64, 64)
var _touch_action_layout_signature := ""
var _intro_btn: Button
var _intro_skip_btn: Button
var _menu_btn: Button      # 触屏屏上「菜单」键（右上角）：等同安卓返回键，呼出暂停菜单
var _eject_float: Button   # 桌面：选中有驻军建筑时浮在面板上方的「出击」键（命令卡挤不下时的可靠入口）
var _hero_bar_last_units := -1
var _hero_bar_verify_accum := 0.0
var _eject_last_visible := false
var _eject_last_count := -1
var _eject_last_locale := ""
var _res_last_state: Array = []
var _res_pop_full_cached := -1


func _ready() -> void:
	layer = 10
	if DesktopHost.supports_frame_pacing() and Settings.get("auto_frame_pacing") is bool:
		_frame_pacing = preload("res://chronicle/core/battle_frame_pacing.gd").new()
		get_window().size_changed.connect(_recheck_pacing, CONNECT_DEFERRED)
		get_window().dpi_changed.connect(_recheck_pacing, CONNECT_DEFERRED)
		Settings.settings_applied.connect(_recheck_pacing, CONNECT_DEFERRED)
		Settings.pc_window_changed.connect(_recheck_pacing, CONNECT_DEFERRED)
		Settings.pc_resolution_changed.connect(_recheck_pacing, CONNECT_DEFERRED)
		if Settings.get("auto_frame_pacing"):
			_frame_pacing.prepare(get_window(), Settings.get("startup_display_sample"))
	process_mode = Node.PROCESS_MODE_ALWAYS   # 暂停时 UI（暂停菜单）仍可操作
	if not has_meta("_run_hud_prepared") and not Settings.keybinds_changed.is_connected(_on_keybinds_changed):
		Settings.keybinds_changed.connect(_on_keybinds_changed)
	if not Localize.language_changed.is_connected(_on_language_changed):
		Localize.language_changed.connect(_on_language_changed)

	top_label = Label.new()
	top_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_label.offset_left = 170.0
	top_label.offset_right = -128.0
	top_label.offset_top = 8.0
	top_label.offset_bottom = 42.0
	top_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top_label.max_lines_visible = 2
	top_label.clip_text = true
	top_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_style_label(top_label, 18)
	var top_sb := Tally.band()
	top_sb.content_margin_left = 21
	top_sb.content_margin_right = 21
	top_label.add_theme_constant_override("outline_size",0)
	top_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_label.add_theme_stylebox_override("normal", top_sb)
	add_child(top_label)

	_order_hint = Label.new()
	_style_label(_order_hint, 15)
	_order_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_order_hint.add_theme_color_override("font_color", UITheme.PAPER)
	var hint_box := top_sb.duplicate() as StyleBoxTexture
	hint_box.content_margin_top = 4.0
	hint_box.content_margin_bottom = 4.0
	_order_hint.add_theme_stylebox_override("normal", hint_box)
	_order_hint.hide()
	add_child(_order_hint)

	msg_box = VBoxContainer.new()
	msg_box.alignment = BoxContainer.ALIGNMENT_END
	msg_box.add_theme_constant_override("separation", 5)
	msg_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	msg_box.z_index = 89
	msg_box.clip_contents = true
	msg_box.visible = false
	add_child(msg_box)

	start_btn = Button.new()
	Localize.bind_render(start_btn, func() -> String: return Localize.text("⚔  开 战"))
	start_btn.add_theme_font_size_override("font_size", 24)
	start_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	start_btn.offset_left = -100.0
	start_btn.offset_right = 100.0
	start_btn.offset_top = -226.0
	start_btn.offset_bottom = -170.0
	start_btn.visible = false
	UITheme.action_style(start_btn,true)
	start_btn.pressed.connect(_on_start_pressed)
	add_child(start_btn)

	# 桌面「出击」浮动键：选中有驻军建筑时浮在底部面板上方，命令卡挤不下也照样能点驻军冲出
	_eject_float = Button.new()
	_eject_float.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_eject_float.offset_left = -90.0
	_eject_float.offset_right = 90.0
	_eject_float.offset_top = -206.0
	_eject_float.offset_bottom = -166.0
	_eject_float.focus_mode = Control.FOCUS_NONE
	_eject_float.add_theme_font_size_override("font_size", 20)
	var ejs := StyleBoxFlat.new()
	ejs.bg_color = Color(UITheme.WOOD, 0.96)
	ejs.border_color = UITheme.COPPER_LIGHT
	ejs.set_border_width_all(1)
	ejs.set_corner_radius_all(4)
	_eject_float.add_theme_stylebox_override("normal", ejs)
	_eject_float.add_theme_color_override("font_color", UITheme.PAPER)
	_eject_float.visible = false
	_eject_float.pressed.connect(func() -> void:
		if battle != null and battle.active_unit() != null:
			battle.ungarrison(battle.active_unit()))
	add_child(_eject_float)

	_build_resource_bar()
	_build_hero_bar()
	_build_bottom_panel()
	add_child(_status_panel)
	_status_panel.item_rect_changed.connect(_queue_toast_layout)
	_status_panel.visibility_changed.connect(_queue_toast_layout)
	_build_inventory_popup()
	_build_info_panel()
	_build_intro()
	_build_end()
	_build_pause()
	# The touch report and pause buttons depend on the installed battle. Building
	# them here loses both the drill's save controls and the defense rematch.
	if not DesktopHost.supported and not _touch_platform():
		_ensure_end_controls()
		_ensure_pause_controls()
	_build_skill_tip()
	_build_autocam_badge()
	_build_fps_label()   # 独立绘制层级，不依赖后来创建的触屏控件顺序。
	UITheme.apply_canvas_layer(self)
	if not has_meta("_run_hud_prepared"):
		get_viewport().size_changed.connect(_on_viewport_size_changed)
	refresh_inventory()
	_apply_safe_area()
	_apply_bottom_collapse()
	if has_meta("_run_hud_prepared"): _gate_run_prepared_ui()


func _touch_platform() -> bool:
	return Touch.battle_enabled()


func setup(p_battle) -> void:
	battle = p_battle
	minimap.battle = p_battle
	_res_bar.visible = battle != null and battle.economy
	if _touch_platform() or ("_touch_mode" in battle and battle._touch_mode):
		set_touch_ui(true)
	if is_instance_valid(battle.level) and battle.level.has_method("defense_report"):
		if not touch_ui:
			DesktopReport.prime_defense_text(_end_root)
		defense_watch=preload("res://chronicle/defense/watch.gd").new()
		add_child(defense_watch)
		defense_watch.setup(self)
		_sync_defense_help()
		_layout_control_help_panel.call_deferred()
	_refresh_pc_feedback_entries()
	# 经济模式左上有资源条，军情横幅让出其真实占位；战役模式则保持居中宽幅。
	top_label.offset_left = 322.0 if battle != null and battle.economy else 170.0
	refresh_inventory()
	_layout_top_status()
	call_deferred("_layout_top_status")
	if touch_ui and has_meta("_run_hud_prepared"):
		_gate_run_prepared_ui()


## 启用/刷新触屏布局（由 battle 收到首个触摸事件、或移动端启动时调用）
func set_touch_ui(v: bool) -> void:
	if touch_ui == v and (not v or _touch_built):
		return
	if _touch_built:
		_release_run_pointer_state()
	touch_ui = v
	_touch_safe_frame = -1
	if is_instance_valid(_intro_root) and _intro_root.visible:
		_update_intro_skip_button()
	if v and _frame_history == null:
		_frame_history = TouchFrameTimes.new()
	if not v and _frame_history != null:
		_frame_history.stop()
	if v and not _touch_built:
		_mobile = TouchHUD.new()
		_build_touch_controls()
		_mobile.install(self)
	if v:
		_apply_touch_fonts()
		_ensure_touch_info_dock_overlay()
	_mobile.switch_mode(self, v)
	# 首触时换用触控提示。正在计时的提示保留原文、计数、Tween 和顺序。
	if is_instance_valid(msg_box):
		for row in msg_box.get_children():
			var label := row.get_node("Text") as Label
			label.add_theme_font_size_override("font_size", 18 if touch_ui else 16)
			_bind_dispatch(label, str(row.get_meta("info_text")), int(row.get_meta("info_count", 1)))
		_refresh_info_log()
		_queue_toast_layout()
	_refresh_idle_worker_hint()
	_touch_action_layout_signature = ""
	_refresh_touch_controls()
	if v and battle != null:
		_refresh_skill_rail()
	_position_fps()   # 触屏布局启用 → FPS 与菜单同排，给技能轨让出下方区域。
	_update_info_panel_mode()
	if battle != null:
		_rebuild_command_card()
		_refresh_panel()
	_apply_bottom_collapse()   # _ready 先按桌面空选区折叠；切触屏必须恢复实际控件。
	refresh_inventory()
	_apply_safe_area()
	call_deferred("_layout_top_status")
	if has_meta("_run_hud_prepared"):
		_gate_run_prepared_ui()


## 手机上字太小 → 把「进图就看到」的关键文字整体放大：顶部目标条、剧情对话、开战钮、
## 资源条、面板标题、战报、结算。桌面端从不调用 → 零影响。
func _apply_touch_fonts() -> void:
	if top_label != null:
		# 横屏军情必须与资源条、菜单同排；18px 在 1280 逻辑宽仍清晰且不互压。
		top_label.add_theme_font_size_override("font_size", 18)
	if _intro_name != null:
		_intro_name.add_theme_font_size_override("font_size", 30)
	if _intro_text != null:
		_intro_text.add_theme_font_size_override("font_size", 24)
		_intro_text.custom_minimum_size = Vector2(620, 96)
	if _intro_btn != null:
		_intro_btn.add_theme_font_size_override("font_size", 24)
	if _intro_port_char != null:
		_intro_port_char.add_theme_font_size_override("font_size", 64)
	if start_btn != null:
		start_btn.add_theme_font_size_override("font_size", 30)
		start_btn.offset_left = -132.0
		start_btn.offset_right = 132.0
		start_btn.offset_top = -242.0
		start_btn.offset_bottom = -168.0
	for l in [_res_gold, _res_wood, _res_pop]:
		if l != null:
			l.add_theme_font_size_override("font_size", 24)
	if _res_idle != null:
		_res_idle.add_theme_font_size_override("font_size", 23)
	if _info_name != null:
		_info_name.add_theme_font_size_override("font_size", 26)
	if _end_sub != null:
		_end_sub.add_theme_font_size_override("font_size", 26)
	if _end_tally != null:
		_end_tally.add_theme_font_size_override("font_size", 22)
	if _end_next != null:
		_end_next.add_theme_font_size_override("font_size", 26)


## 触屏操作栏（右下·拇指区：攻击移动/停/姿态/拆 + 待指向时的取消）+ 编队 chips（左下）
func _build_touch_controls() -> void:
	_touch_built = true
	_touch_actions = HBoxContainer.new()
	_touch_actions.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_touch_actions.offset_right = -12.0
	_touch_actions.offset_bottom = -166.0
	_touch_actions.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_touch_actions.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_touch_actions.add_theme_constant_override("separation", 10)
	_touch_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_actions.visible = false
	add_child(_touch_actions)
	_act_amove = _mk_action_btn("⚔攻击", Color("c84a3a"), func() -> void:
		if battle != null: battle.arm_amove())
	_act_stop = _mk_action_btn("■停", Color("4a5a72"), func() -> void:
		if battle != null: battle._order_stop())
	_act_stance = _mk_action_btn("⛨姿态", Color("4a6a4a"), func() -> void:
		if battle != null: battle._cycle_stance())
	_act_delete = _mk_action_btn("✕拆", Color("7a2a22"), func() -> void:
		if battle != null: battle.delete_selected(false))
	_act_cancel = _mk_action_btn("⨯取消", Color("6a5a2a"), func() -> void:
		if battle != null: battle.cancel_armed())
	_act_cancel.visible = false
	# 出击键：选中有驻军的建筑（聚义厅/箭楼）时出现，让驻军冲出（触屏入口，桌面在命令卡也有）
	_act_eject = _mk_action_btn("🚪出击", Color("4a6a8a"), func() -> void:
		if battle != null and battle.active_unit() != null: battle.ungarrison(battle.active_unit()))
	_act_eject.visible = false
	# 托管：当前英雄自动放招 + 自动加点 + 进攻索敌（移动端省手核心）
	_act_auto = _mk_action_btn("🪄托管", Color("8a5ad0"), func() -> void:
		toggle_auto_selected())
	_act_auto.visible = false

	_touch_groups = HBoxContainer.new()
	_touch_groups.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_touch_groups.offset_left = 12.0
	_touch_groups.offset_bottom = -166.0
	_touch_groups.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_touch_groups.add_theme_constant_override("separation", 10)
	_touch_groups.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_groups.visible = false
	add_child(_touch_groups)
	for n in [1, 2, 3, 4]:
		var chip := TouchChip.new()
		chip.hud = self
		chip.num = n
		_touch_groups.add_child(chip)
		_group_chips.append(chip)
	# 「全军」一键：选中所有作战单位（轻操作式少微操）
	var allb := Button.new()
	Localize.bind_render(allb, func() -> String: return Localize.text("全军"))
	allb.custom_minimum_size = Vector2(72, 68)
	allb.focus_mode = Control.FOCUS_NONE
	allb.add_theme_font_size_override("font_size", 20)
	var asb := StyleBoxFlat.new()
	asb.bg_color = Color(UITheme.INK_SOFT, 0.95)
	asb.border_color = UITheme.COMPLETE
	asb.set_border_width_all(1)
	asb.set_corner_radius_all(4)
	allb.add_theme_stylebox_override("normal", asb)
	allb.add_theme_color_override("font_color", UITheme.COMPLETE)
	allb.pressed.connect(func() -> void:
		if battle != null: battle.select_all_army())
	_touch_groups.add_child(allb)
	# 托管全军：一键让全部在场英雄进入/退出托管
	_act_allauto = TouchOrder.new()
	_act_allauto.configure("🪄托管军", UITheme.COPPER, false)
	_act_allauto.pressed.connect(_toggle_all_auto)
	_touch_groups.add_child(_act_allauto)

	# 屏上「☰ 菜单」键（右上角）：安卓返回键之外的入口，点开暂停菜单（继续/重开/返回/退出）
	_menu_btn = Button.new()
	Localize.bind_render(_menu_btn, func() -> String: return Localize.text("☰ 菜单"))
	_menu_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_menu_btn.offset_right = -12.0
	_menu_btn.offset_top = 10.0
	_menu_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_menu_btn.custom_minimum_size = Vector2(104, 52)
	_menu_btn.focus_mode = Control.FOCUS_NONE
	_menu_btn.add_theme_font_size_override("font_size", 22)
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(UITheme.INK_SOFT, 0.95)
	msb.border_color = UITheme.COPPER
	msb.set_border_width_all(1)
	msb.set_corner_radius_all(4)
	_menu_btn.add_theme_stylebox_override("normal", msb)
	var msb2 := msb.duplicate()
	msb2.bg_color = UITheme.WOOD
	_menu_btn.add_theme_stylebox_override("pressed", msb2)
	_menu_btn.add_theme_color_override("font_color", UITheme.PAPER)
	_menu_btn.pressed.connect(func() -> void:
		if battle != null: battle._open_pause())
	add_child(_menu_btn)

	_build_skill_rail()


## 折叠屏展开/合拢时，窗口尺寸和系统安全区可能不在同一帧完成更新。
## 先立即排一次，再等两帧以最终数据收敛，修复 Pura X 类设备切屏后 SagaHUD 跳位。
func _on_viewport_size_changed() -> void:
	_responsive_layout_revision += 1
	var revision := _responsive_layout_revision
	_apply_safe_area()
	_settle_layout_after_resize(revision)


func _settle_layout_after_resize(revision: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if revision == _responsive_layout_revision and is_inside_tree():
		_apply_safe_area()


## DisplayServer 给的是屏幕物理像素，Control offset 用的是 canvas_items 拉伸后的逻辑画布单位。
## 返回 Vector4(left, top, right, bottom)。测试可用 LIANGSHAN_HUD_SAFE_AREA_TEST=wsW,wsH,x,y,w,h 注入物理安全区。
func _logical_safe_insets() -> Vector4:
	if not touch_ui:
		return Vector4.ZERO
	# Do not query Android's window service separately for every component.
	var frame := Engine.get_process_frames()
	if _touch_safe_frame != frame:
		_touch_safe_frame = frame
		_touch_safe = _read_safe_insets()
	return _touch_safe


func _read_safe_insets() -> Vector4:
	if Touch.enabled():
		var inset := Touch.safe(get_viewport())
		var extent := get_viewport().get_visible_rect().size
		if maxf(inset.x, inset.z) > extent.x * 0.20 or maxf(inset.y, inset.w) > extent.y * 0.20 \
				or inset.x + inset.z > extent.x * 0.35 or inset.y + inset.w > extent.y * 0.35:
			return Vector4.ZERO
		return inset
	var vp := get_viewport().get_visible_rect().size
	var ws := DisplayServer.window_get_size()
	var window_pos := DisplayServer.window_get_position()
	var sa := DisplayServer.get_display_safe_area()
	var injected := OS.get_environment("LIANGSHAN_HUD_SAFE_AREA_TEST")
	if injected != "":
		var parts := injected.split(",")
		if parts.size() == 6:
			ws = Vector2i(int(parts[0]), int(parts[1]))
			window_pos = Vector2i.ZERO
			sa = Rect2i(int(parts[2]), int(parts[3]), int(parts[4]), int(parts[5]))
	if ws.x <= 0 or ws.y <= 0 or vp.x <= 0.0 or vp.y <= 0.0 or sa.size.x <= 0 or sa.size.y <= 0:
		return Vector4(0, 0, 0, 0)
	var window_end := window_pos + ws
	var safe_end := sa.position + sa.size
	var inner_left := maxi(window_pos.x, sa.position.x)
	var inner_top := maxi(window_pos.y, sa.position.y)
	var inner_right := mini(window_end.x, safe_end.x)
	var inner_bottom := mini(window_end.y, safe_end.y)
	var inner_w := inner_right - inner_left
	var inner_h := inner_bottom - inner_top
	if inner_w <= 0 or inner_h <= 0:
		return Vector4(0, 0, 0, 0)
	var left_px := float(inner_left - window_pos.x)
	var top_px := float(inner_top - window_pos.y)
	var right_px := float(window_end.x - inner_right)
	var bottom_px := float(window_end.y - inner_bottom)
	# 折叠切换中若读到上一块屏的旧安全区，可见区会小得异常。
	# 这种数据宁可暂时当作无刘海，也不能把整套 SagaHUD 推到对角。
	var coverage_x := float(inner_w) / float(ws.x)
	var coverage_y := float(inner_h) / float(ws.y)
	var implausible := coverage_x < 0.65 or coverage_y < 0.65 \
		or left_px > float(ws.x) * 0.20 or right_px > float(ws.x) * 0.20 \
		or top_px > float(ws.y) * 0.20 or bottom_px > float(ws.y) * 0.20
	if implausible:
		return Vector4(0, 0, 0, 0)
	return Vector4(
		left_px * vp.x / float(ws.x),
		top_px * vp.y / float(ws.y),
		right_px * vp.x / float(ws.x),
		bottom_px * vp.y / float(ws.y))


## 部分 Android 厂商会先改变渲染窗口，随后才异步刷新刘海/手势安全区，
## 且后一步不一定再次触发 Viewport.size_changed。用原始物理量做签名，变化时补排 SagaHUD。
func _current_safe_layout_signature() -> String:
	if touch_ui and Touch.enabled():
		return "%s|%s" % [get_viewport().get_visible_rect().size, _logical_safe_insets()]
	return "%s|%s|%s|%s|%s" % [
		get_viewport().get_visible_rect().size,
		DisplayServer.window_get_size(),
		DisplayServer.window_get_position(),
		DisplayServer.get_display_safe_area(),
		touch_ui]


func _apply_safe_area() -> void:
	_touch_safe_frame = -1
	var safe := _logical_safe_insets()
	if touch_ui and _touch_built:
		_mobile.insets(self, safe)
		_layout_touch_action_buttons(true)
		if _res_bar != null:
			_res_bar.position = Vector2(10.0 + safe.x, 8.0 + safe.y)
	if _bottom_panel != null:
		# 背景继续铺到物理屏幕底边，但把实际内容抬到手势区之上。
		_bottom_panel.offset_top = -RTSCamera.PANEL_H - safe.w
	if _bottom_margin != null:
		_bottom_margin.add_theme_constant_override("margin_left", int(round(10.0 + safe.x)))
		_bottom_margin.add_theme_constant_override("margin_right", int(round(10.0 + safe.z)))
		_bottom_margin.add_theme_constant_override("margin_bottom", int(round(8.0 + safe.w)))
	_layout_info_panel()
	_layout_info_dock()
	_layout_inventory()
	_layout_desktop_hero()
	_layout_hero_bar()
	_layout_skill_rail()
	_layout_top_status()
	_position_fps()   # 安全区变化(横屏/刘海) → FPS 跟随菜单键
	_safe_layout_signature = _current_safe_layout_signature()


## 顶部军情条始终避让左侧资源与右侧菜单/FPS；字体或窗口二次排版后也可重复调用。
func _layout_top_status() -> void:
	if not is_inside_tree() or top_label == null:
		return
	var safe := _logical_safe_insets()
	_position_fps()
	if touch_ui and _res_bar != null and _res_bar.visible:
		_fit_touch_resource_fonts(safe)
	var left := 170.0 + safe.x
	if battle != null and battle.economy and _res_bar != null and _res_bar.visible:
		if not touch_ui:
			var wide := Localize.is_wide_locale()
			var res_fs := 16 if wide else 19
			var res_hb := _res_bar.get_child(0) as HBoxContainer
			if res_hb != null:
				res_hb.add_theme_constant_override("separation", 12 if wide else 20)
			for res_ctrl in [_res_gold, _res_wood, _res_pop, _res_idle]:
				if res_ctrl != null and res_ctrl.get_theme_font_size("font_size") != res_fs:
					res_ctrl.add_theme_font_size_override("font_size", res_fs)
			_res_bar.reset_size()
		var res_w := maxf(_res_bar.size.x, _res_bar.get_combined_minimum_size().x)
		left = maxf(322.0 + safe.x, _res_bar.position.x + res_w + 8.0)
	top_label.add_theme_font_size_override("font_size", 16 if Localize.is_wide_locale() else 18)
	if touch_ui:
		var vp := get_viewport().get_visible_rect().size
		var right := _fps_label.position.x - 8.0 if _fps_label != null else vp.x - safe.z - 128.0
		if is_instance_valid(defense_watch):
			right -= defense_watch.TOUCH_TIME_WIDTH + 8.0
		var available := maxf(0.0, right - left)
		var font: Font = top_label.get_theme_font("font")
		var text_width := 0.0
		for line in top_label.text.split("\n"):
			text_width = maxf(text_width, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, top_label.get_theme_font_size("font_size")).x)
		var width := minf(available, minf(680.0, text_width + 48.0))
		top_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
		top_label.position = Vector2(left + (available - width) * 0.5, 8.0 + safe.y)
		top_label.size = Vector2(width, 50.0)
	else:
		var vp := get_viewport().get_visible_rect().size
		var font := top_label.get_theme_font("font")
		var available := maxf(210.,vp.x-left-safe.z-135.)
		var length := 0.
		for line in top_label.text.split("\n"):
			length = maxf(length,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,top_label.get_theme_font_size("font_size")).x)
		var width := minf(available,maxf(214.,length+52.))
		var start := clampf((vp.x-width)*.5,left,vp.x-safe.z-width-120.)
		var multiline := length+48.>width or top_label.text.contains("\n")
		top_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
		top_label.position = Vector2(roundf(start),12.+safe.y)
		top_label.size = Vector2(roundf(width),62. if multiline else 40.)
	# The restored SagaHUD receives the installed mode after its initial setup.
	if not touch_ui and _defense_forecast == null and DesktopHost.supported and is_instance_valid(battle) \
			and not has_meta("_run_hud_prepared") \
			and _uses_defense_forecast():
		_defense_forecast = preload("res://chronicle/core/defense_wave_forecast.gd").new()
		add_child(_defense_forecast)
	if is_instance_valid(_defense_forecast):
		_defense_forecast.refresh(battle, top_label.get_rect(), not touch_ui)
	_refresh_contextual_hint()


func _contextual_hint_blocked() -> bool:
	if has_meta("_run_hud_prepared") or not is_inside_tree() or get_tree().paused:
		return true
	if _intro_root != null and _intro_root.visible:
		return true
	if _end_root != null and _end_root.visible:
		return true
	if _pause_root != null and _pause_root.visible:
		return true
	return false


func _refresh_contextual_hint() -> void:
	if not DesktopHost.supported or has_meta("_run_hud_prepared") or not is_instance_valid(battle) or top_label == null:
		return
	if _contextual_hint == null:
		_contextual_hint = preload("res://chronicle/core/battle_hint_policy.gd").new()
		add_child(_contextual_hint)
	var forecast_rect := _defense_forecast.get_rect() if (is_instance_valid(_defense_forecast) and _defense_forecast.visible) else Rect2()
	var objectives_rect := Rect2()
	if battle.mission != null and is_instance_valid(battle.mission._panel) and battle.mission._panel.is_visible_in_tree():
		objectives_rect = battle.mission._panel.get_global_rect()
	_contextual_hint.refresh(battle, touch_ui, _contextual_hint_blocked(), top_label.get_rect(),
			forecast_rect, objectives_rect, _logical_safe_insets())


func notify_contextual_hint_completed(hint_id: String) -> void:
	if is_instance_valid(_contextual_hint):
		_contextual_hint.notify_completed(hint_id)
	else:
		preload("res://chronicle/core/battle_hint_policy.gd").mark_dismissed(hint_id)


func _fit_touch_resource_fonts(safe: Vector4) -> void:
	# The translated worker counts must not consume the whole top band. Keep
	# a readable resource line and room for two clipped lines of battle status.
	var vp := get_viewport().get_visible_rect().size
	var right := _fps_label.position.x - 8.0 if _fps_label != null else vp.x - safe.z - 128.0
	if is_instance_valid(defense_watch):
		right -= defense_watch.TOUCH_TIME_WIDTH + 8.0
	var available := maxf(360.0, right - safe.x - 10.0 - maxf(220.0, vp.x * 0.18) - 8.0)
	var controls: Array = [_res_gold, _res_wood, _res_pop]
	if _res_idle != null and _res_idle.visible:
		controls.append(_res_idle)
	var font_size := 24
	while font_size > 18:
		var required := 40.0 + float(maxi(0, controls.size() - 1)) * 20.0
		for control in controls:
			var font: Font = control.get_theme_font("font")
			required += font.get_string_size(control.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if required <= available:
			break
		font_size -= 1
	for control in controls:
		if control.get_theme_font_size("font_size") != font_size:
			control.add_theme_font_size_override("font_size", font_size)
	# Unusually long translated counts may still exceed the band at 18 px.
	# Bound the actual child minima as a last resort, reserving a clipped
	# status field as well as FPS/menu rather than drawing underneath them.
	var widths: Array[float] = []
	var total_width := 0.0
	for control in controls:
		var font: Font = control.get_theme_font("font")
		var width := ceilf(font.get_string_size(control.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
		if control is Button:
			width += control.get_theme_stylebox("normal").get_minimum_size().x
		widths.append(width)
		total_width += width
	var content_budget := maxf(48.0, available - 48.0 - float(controls.size() - 1) * 20.0)
	var width_scale := minf(1.0, content_budget / maxf(1.0, total_width))
	for i in range(controls.size()):
		var control: Control = controls[i]
		if control is Label:
			control.clip_text = true
			control.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		elif control is Button:
			control.clip_text = true
		control.custom_minimum_size.x = floorf(widths[i] * width_scale)
	_res_bar.reset_size()


func _mk_action_btn(source: String, col: Color, cb: Callable) -> TouchOrder:
	var b := TouchOrder.new()
	b.configure(source,col)
	b.pressed.connect(cb)
	_touch_actions.add_child(b)
	return b


## 每帧/选区变化时刷新触屏控件显隐与文案
func _refresh_touch_controls() -> void:
	if not touch_ui or _touch_actions == null or battle == null:
		return
	var actions_were_visible := _touch_actions.visible
	var sel: Array = battle.selection
	var has_mover := false
	for u in sel:
		if is_instance_valid(u) and not u.is_building:
			has_mover = true
			break
	var au = battle.active_unit()
	# 建造选址态：屏上只留「取消」，其余作战键先收起，避免拖虚影时误触、也让取消更醒目
	var placing: bool = battle._build_armed != ""
	# 纯建筑选区也要能拆除。施工中的单座建筑另有全额返还按钮。
	var garrisoned_bld: bool = au != null and au.is_building and not au.passengers.is_empty()
	var can_delete := not sel.is_empty() and (sel.size() != 1 or not _offers_construction_cancel(au))
	_touch_actions.visible = has_mover or battle.is_armed() or garrisoned_bld or can_delete
	if actions_were_visible != _touch_actions.visible:
		_layout_skill_rail()
	_touch_groups.visible = true
	_mobile.cycle.visible = sel.size() > 1 and not placing
	if _act_amove != null:
		_act_amove.visible = has_mover and not placing
	if _act_stop != null:
		_act_stop.visible = has_mover and not placing
	_act_stance.visible = has_mover and au != null and not au.is_building and not placing
	if _act_stance.visible:
		match au.stance:
			SagaUnit.STANCE_DEFEND: _act_stance.change("⛨守备")
			SagaUnit.STANCE_HOLD: _act_stance.change("⛨据守")
			SagaUnit.STANCE_PASSIVE: _act_stance.change("⛨避战")
			_: _act_stance.change("⛨进攻")
	_act_delete.visible = can_delete and not placing
	_act_cancel.visible = battle.is_armed()
	if _act_cancel.visible:
		_act_cancel.change("⨯取消建造" if placing else "⨯取消")
	if _act_eject != null:
		_act_eject.visible = garrisoned_bld and not placing
		if garrisoned_bld:
			_act_eject.change("🚪出击 (%d)", au.passengers.size())
	var micro_on: bool = int(Settings.auto_micro_level) > 0   # 「无托管」档隐藏托管按钮
	var selected_heroes := _managed_heroes(false) if micro_on and has_mover else []
	if _act_auto != null:
		_act_auto.visible = micro_on and not selected_heroes.is_empty() and not placing
		if _act_auto.visible:
			var selected_all_on := _heroes_all_managed(selected_heroes)
			_act_auto.change("🚫取消托管" if selected_all_on else "🪄托管")
			_act_auto.add_theme_color_override("font_color", Color(1.0, 0.7, 0.6) if selected_all_on else Color(1, 0.96, 0.9))
	if _act_allauto != null:
		_act_allauto.visible = micro_on
		# 托管军：全员都在托管→显示「取消托管军」，否则「托管军」
		if micro_on:
			var all_on := _heroes_all_managed(_managed_heroes(true))
			_act_allauto.change("🚫取消托管军" if all_on else "🪄托管军")
	var action_layout_signature := "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [
		_touch_actions.visible, _act_amove.visible, _act_stop.visible, _act_stance.visible,
		_act_delete.visible, _act_cancel.visible, _act_eject.visible, _act_auto.visible,
		_act_allauto.visible, Localize.locale, _act_auto.text, _act_allauto.text, _act_stance.text, _act_eject.text, _act_cancel.text, _mobile.cycle.visible]
	if action_layout_signature != _touch_action_layout_signature:
		_touch_action_layout_signature = action_layout_signature
		_layout_touch_action_buttons(true)
		call_deferred("_layout_skill_rail")
		if _inventory_popup.visible:
			_layout_inventory.call_deferred()


func _touch_row_minimum(row: HBoxContainer) -> Vector2:
	var total := Vector2.ZERO
	var count := 0
	for control in row.get_children():
		if not control.visible:
			continue
		var minimum: Vector2 = control.get_combined_minimum_size()
		total.x += minimum.x
		total.y = maxf(total.y, minimum.y)
		count += 1
	total.x += float(maxi(0, count - 1) * row.get_theme_constant("separation"))
	return total


func _layout_touch_action_buttons(reset_fonts := false) -> void:
	if not touch_ui or _touch_actions == null or _touch_groups == null:
		return
	var safe := _logical_safe_insets()
	var vp := get_viewport().get_visible_rect().size
	if reset_fonts:
		for control in _touch_actions.get_children():
			_mobile.fit_button(control, 22, 92, 144)
		for control in _touch_groups.get_children():
			if control is Button and control != _mobile.cycle:
				_mobile.fit_button(control, 18 if control == _act_allauto else 20, 72, 152)
	var actions := _touch_row_minimum(_touch_actions)
	var groups := _touch_row_minimum(_touch_groups)
	if _touch_actions.visible and actions.x + groups.x + 32.0 > vp.x - safe.x - safe.z:
		var limit := floori((vp.x - safe.x - safe.z - 32.0 - 68.0 * 5.0 - 120.0) / 9.0)
		for control in _touch_actions.get_children():
			_mobile.fit_button(control, 18, 68, maxi(68, limit))
		for control in _touch_groups.get_children():
			if control is Button and control != _mobile.cycle:
				_mobile.fit_button(control, 16, 68, maxi(68, limit))
		actions = _touch_row_minimum(_touch_actions)
		groups = _touch_row_minimum(_touch_groups)
	var bottom := vp.y - safe.w - RTSCamera.PANEL_H_FULL - 8.0
	# HBox minimum size can lag a visibility change by a frame. Position from
	# visible child minima so stale parent bounds cannot push buttons off-screen.
	_touch_actions.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_touch_actions.position = Vector2(vp.x - safe.z - 12.0 - actions.x, bottom - actions.y)
	_touch_actions.size = actions
	_touch_groups.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_touch_groups.position = Vector2(safe.x + 12.0, bottom - groups.y)
	_touch_groups.size = groups
	_mobile.utility(self, safe, bottom)


## 文案与动作共用目标集：只操作仍存活的己方英雄，允许英雄与士兵混选。
func _managed_heroes(all_army: bool) -> Array:
	var out: Array = []
	if battle == null:
		return out
	var candidates: Array = battle.liang_heroes() if all_army else battle.selection
	for hero in candidates:
		if is_instance_valid(hero) and hero.is_hero and not hero.is_building \
			and hero.faction == SagaUnit.FACTION_LIANG and hero.hp > 0.0 and not out.has(hero):
			out.append(hero)
	return out


func _heroes_all_managed(heroes: Array) -> bool:
	if heroes.is_empty():
		return false
	for hero in heroes:
		if not hero.auto_micro:
			return false
	return true


## 托管「当前选中的英雄」：全开时取消，否则补齐整组选中英雄的托管。
func toggle_auto_selected() -> void:
	if battle == null:
		return
	if not battle.gameplay_rng_fault().is_empty(): return
	var hs := _managed_heroes(false)
	if hs.is_empty():
		var key:=Settings.key_label("auto")
		var tip:=Localize.text("先选中英雄再托管")
		if not touch_ui:tip+="    %s / Shift+%s %s"%[key,key,Localize.text("全军")]
		show_message(tip,1.4)
		return
	_apply_heroes_managed(hs, false)


## 托管全军：一键切换全部在场英雄的 auto_micro（已全开→全关，否则全开）。
func _toggle_all_auto() -> void:
	if battle == null:
		return
	if not battle.gameplay_rng_fault().is_empty(): return
	var hs := _managed_heroes(true)
	if hs.is_empty():
		return
	_apply_heroes_managed(hs, true)


func _apply_heroes_managed(heroes: Array, all_army: bool) -> void:
	var enabled := not _heroes_all_managed(heroes)
	var result: Dictionary = battle.set_heroes_managed(heroes, enabled)
	_refresh_touch_controls()
	if bool(result.get("exited_full_auto", false)):
		show_message(Localize.text("已退出全托管，经济与镜头改为手动"), 2.0)
	elif int(result.get("changed", 0)) > 0:
		var action := Localize.text("开启") if enabled else Localize.text("关闭")
		var message := "%s全军托管（%d 名英雄）" if all_army else "%s %d 名英雄托管"
		show_message(Localize.format_text(message, [action, int(result.changed)]), 1.2)


## 右缘常驻技能轨（仅触屏）：每个在场英雄一行，主动与被动技能全部显示。
## 主动免选英雄即可直接点放；纯被动不能施放，但独立「+」热区仍可升级。
func _build_skill_rail() -> void:
	_skill_rail = VBoxContainer.new()
	_skill_rail.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_skill_rail.offset_right = -10.0
	_skill_rail.offset_top = 70.0
	_skill_rail.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skill_rail.add_theme_constant_override("separation", 4)
	_skill_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_skill_rail)


## 技能轨刷新：英雄集合或技能槽数量变化时重排。
func _hero_roster_slots() -> Array:
	if battle == null:
		return []
	if battle.has_method("hero_roster_slots"):
		return battle.call("hero_roster_slots")
	var out: Array = []
	for h in battle.liang_heroes():
		out.append({"key": h.key, "hero": h, "name": h.display_name, "dead": false, "hotkey": ""})
	return out


func _refresh_skill_rail() -> void:
	if not touch_ui or _skill_rail == null or battle == null:
		return
	var heroes: Array = _hero_roster_slots()
	var sig: Array = []
	for entry in heroes:
		var h = entry.get("hero")
		sig.append(entry.get("key", ""))
		sig.append(h.get_instance_id() if is_instance_valid(h) else 0)
		sig.append(h.slot_count() if is_instance_valid(h) else 4)
	if sig == _skill_rail_keys:
		return
	_skill_rail_keys = sig
	var command_labels:=Settings.command_key_labels()
	for c in _skill_rail.get_children():
		_skill_rail.remove_child(c)
		c.queue_free()
	for entry in heroes:
		var h = entry.get("hero")
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.alignment = BoxContainer.ALIGNMENT_END
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.draw.connect(_draw_touch_skill_row.bind(row))
		var av := HeroChip.new()
		av.hud = self
		av.hero = h if is_instance_valid(h) else null
		av.roster_key = String(entry.get("key", ""))
		av.roster_hotkey = String(entry.get("hotkey", ""))
		av.custom_minimum_size = Vector2(56, 56)
		av.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(av)
		var ids: Array = Defs.UNITS.get(String(entry.get("key", "")), {}).get("abilities", [])
		var count: int = h.slot_count() if is_instance_valid(h) else ids.size()
		for i in range(count):
			var b := HeroSlotButton.new()
			b.hud = self
			b.hero = h if is_instance_valid(h) else null
			b.roster_ability_id = String(ids[i]) if i < ids.size() else ""
			b.slot = i
			b.hotkey = command_labels[i] if i < command_labels.size() else ""
			b.compact = true
			b.display_only = not is_instance_valid(h) or (bool(h.ability_slots[i]["passive"]) and not h.slot_has_active(i))
			row.add_child(b)
		# Keep a custom hero selectable even with an intentionally empty kit.
		_skill_rail.add_child(row)
	# Inventory also places the rail and the message stack. Reserve the new
	# width synchronously so an existing toast cannot hide a newly hired hero.
	_layout_inventory()
	call_deferred("_layout_inventory")


func _draw_touch_skill_row(row: HBoxContainer) -> void:
	# The same translucent wash remains readable over bright grass and water.
	# A custom hero without abilities uses only the occupied portion of a row.
	if not touch_ui or row.get_child_count() == 0:
		return
	var left: float = row.get_child(0).position.x
	var card := Rect2(left, 0.0, row.size.x - left, row.size.y)
	var current:bool = row.get_meta("current_member",false)
	Tally.plate(row,card.grow(2.5),true)
	if current:row.draw_line(Vector2(card.end.x-2.,9.),Vector2(card.end.x-2.,card.size.y-9.),UITheme.PAPER_DARK,3.)


## 技能轨右侧保留区的遮挡审计；只有实际可见的控件才参与。
## 部分常驻信息设为 MOUSE_FILTER_IGNORE，鼠标仍可从它们开始拖框。
## 键盘直接下令时不应穿过头像或任务条。用事件的画布点核对真实可见矩形，
## 不用上帧系统鼠标，也不把英雄栏下方、左上角空白处整片屏蔽。
func covers_order_point(point: Vector2) -> bool:
	for widget in [minimap, _res_bar, top_label, _defense_forecast, _fps_label, _info_panel,
			_inventory_popup, _bottom_panel, _status_panel, _control_help_panel]:
		if is_instance_valid(widget) and widget.is_visible_in_tree() and widget.get_global_rect().has_point(point):
			return true
	if is_instance_valid(_hero_bar) and _hero_bar.is_visible_in_tree() and _hero_bar.get_global_rect().has_point(point):
		for portrait in _hero_bar.get_children():
			if portrait is Control and portrait.visible and portrait.get_global_rect().has_point(point):
				return true
	return false


## 战场提示应避开看得见的界面，包括允许鼠标穿过的战报。每次战役绘制只收集一次。
func reserve_story_controls(rects: Array[Rect2]) -> void:
	for widget in [minimap, _res_bar, top_label, _fps_label, _info_toggle, _info_panel, msg_box,
			_inventory_popup, _bottom_panel, _status_panel, _control_help_panel, _contextual_hint,
			_menu_btn, _touch_actions, _touch_groups, _skill_rail]:
		if is_instance_valid(widget) and widget.is_visible_in_tree():
			var area: Rect2 = widget.get_global_rect()
			if area.has_area():
				rects.append(area.grow(5.0))
	if is_instance_valid(_hero_bar) and _hero_bar.is_visible_in_tree():
		for portrait in _hero_bar.get_children():
			if portrait is Control and portrait.visible:
				rects.append(portrait.get_global_rect().grow(4.0))


func _skill_rail_visible_blockers() -> Array:
	var out: Array = []
	var candidates := [
		{"name": "info_panel", "control": _info_panel},
		{"name": "toasts", "control": msg_box},
		{"name": "touch_actions", "control": _touch_actions},
		{"name": "menu", "control": _menu_btn},
		{"name": "fps", "control": _fps_label},
		{"name": "top_status", "control": top_label},
		{"name": "control_help", "control": _control_help_panel},
		{"name": "inventory_popup", "control": _inventory_popup},
	]
	for entry in candidates:
		var control = entry["control"]
		if control != null and is_instance_valid(control) and control.is_visible_in_tree():
			out.append(entry)
	return out


## 技能轨拥有固定右侧区域。消息和物品浮层避让它，不能反过来把技能推入战场。
func _layout_skill_rail() -> void:
	# 切关时旧 HUD 的延迟排版可能晚于场景退出，旧视口已失效。
	if not touch_ui or not is_inside_tree() or is_queued_for_deletion() or not is_instance_valid(_skill_rail):
		return
	_mobile.rail(self, _logical_safe_insets())


func _touch_float_right() -> float:
	var vp := get_viewport().get_visible_rect().size
	var right := vp.x - _logical_safe_insets().z - 12.0
	if touch_ui and is_instance_valid(_skill_rail) and _skill_rail.visible and _skill_rail.get_child_count() > 0:
		right = minf(right, _skill_rail.position.x - SKILL_RAIL_AVOID_GAP)
	return right


## 视觉回归契约：技能轨必须在安全区内，且与当前所有右侧浮层保持避让间距。
func _skill_rail_avoidance_contract() -> Dictionary:
	if _skill_rail == null or not _skill_rail.is_visible_in_tree():
		return {"avoids": true, "collisions": PackedStringArray(), "rect": Rect2()}
	var rail_rect := _skill_rail.get_global_rect()
	var collisions := PackedStringArray()
	for entry in _skill_rail_visible_blockers():
		var blocker := (entry["control"] as Control).get_global_rect()
		if rail_rect.grow(SKILL_RAIL_AVOID_GAP - 0.5).intersects(blocker):
			collisions.append(String(entry["name"]))
	return {"avoids": collisions.is_empty(), "collisions": collisions, "rect": rail_rect}


## 视觉回归钩子：确认移动端技能轨没有再漏掉纯被动，且纯被动都处于只读态。
func _skill_rail_contract() -> Dictionary:
	if _skill_rail == null or battle == null:
		return {"all_slots": false, "passives_read_only": false, "expected": 0, "actual": 0}
	var expected := 0
	for entry in _hero_roster_slots():
		var h = entry.get("hero")
		expected += h.slot_count() if is_instance_valid(h) else Defs.UNITS.get(String(entry.get("key", "")), {}).get("abilities", []).size()
	var actual := 0
	var passives_read_only := true
	for row in _skill_rail.get_children():
		for child in row.get_children():
			if child is HeroSlotButton:
				actual += 1
				if not is_instance_valid(child.hero):
					passives_read_only = passives_read_only and child.display_only
					continue
				var pure_passive: bool = bool(child.hero.ability_slots[child.slot]["passive"]) \
					and not child.hero.slot_has_active(child.slot)
				passives_read_only = passives_read_only and child.display_only == pure_passive
	return {
		"all_slots": actual == expected,
		"passives_read_only": passives_read_only,
		"expected": expected,
		"actual": actual,
	}


## 英雄快切栏（左缘竖排，轻操作式·桌面+触屏通用）：点头像=选中并居中该英雄；
## 驻军中的英雄标「驻」，点头像=出击。GridContainer 由 _layout_hero_bar 自适应缩放/分列，
## 顶部贴资源条下方、底部止于底部面板之上——不压住左下编队 chips。
func _build_hero_bar() -> void:
	_hero_bar = GridContainer.new()
	_hero_bar.columns = 1
	_hero_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_hero_bar.offset_left = 8.0
	_hero_bar.offset_top = 52.0
	_hero_bar.add_theme_constant_override("h_separation", 8)
	_hero_bar.add_theme_constant_override("v_separation", 8)
	_hero_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hero_bar)


## 英雄快切栏：英雄集合变化时重排头像 chips
func _refresh_hero_bar() -> void:
	if _hero_bar == null or battle == null:
		return
	if _hero_bar_verify_accum < 0.25 and not _hero_keys.is_empty() \
			and battle.has_method("hero_roster_matches_keys") \
			and battle.hero_roster_matches_keys(_hero_keys, _hero_bar_last_units):
		return
	_hero_bar_verify_accum = 0.0
	_hero_bar_last_units = battle.units.size() if "units" in battle else -1
	var heroes: Array = _hero_roster_slots()
	var keys: Array = []
	for entry in heroes:
		var h = entry.get("hero")
		keys.append([entry.get("key", ""), h.get_instance_id() if is_instance_valid(h) else 0])
	if keys == _hero_keys:
		return
	_hero_keys = keys
	for c in _hero_bar.get_children():
		_hero_bar.remove_child(c)
		c.queue_free()
	for entry in heroes:
		var chip := HeroChip.new()
		chip.hud = self
		chip.hero = entry.get("hero") if is_instance_valid(entry.get("hero")) else null
		chip.roster_key = String(entry.get("key", ""))
		chip.roster_hotkey = String(entry.get("hotkey", ""))
		chip.show_combat_stats = bool(battle.track_hero_combat_stats) and _compact_combat_stats
		_hero_bar.add_child(chip)
	_layout_hero_bar()


## 英雄栏自适应：把整列头像塞进「资源条下方 ~ 左下编队 chips 上方」这条竖带里。
## 英雄越多 / 屏幕越矮 → 头像越小，必要时分 2~3 列；保证永不压住左下「1 2 3 4」。
func _layout_hero_bar() -> void:
	if _hero_bar == null:
		return
	_hero_bar.visible = not touch_ui or _compact_combat_stats
	var n := _mobile.stats_page(_hero_bar) if touch_ui else _hero_bar.get_child_count()
	if n == 0:
		return
	# 一律在「逻辑视口坐标」里排布（canvas_items 拉伸后的空间，与控件 offset 同系）。
	var vp := get_viewport().get_visible_rect().size
	var safe := _logical_safe_insets()
	var band_top := 52.0 + safe.y                   # 让位给左上资源条
	if _res_bar != null and _res_bar.visible:
		band_top = maxf(band_top, _res_bar.position.y + maxf(_res_bar.size.y, _res_bar.get_combined_minimum_size().y) + 6.0)
	var band_bottom := vp.y - 250.0 - safe.w        # 让位给左下编队 chips
	if touch_ui and _autocam_btn.visible:
		band_bottom = minf(band_bottom, _autocam_btn.position.y - 8.0)
	var band_h := maxf(120.0, band_bottom - band_top)
	var sep := 8.0
	var cols := 1
	var chip := 72.0
	for c in [1, 2, 3]:
		var rows: int = int(ceil(float(n) / float(c)))
		chip = (band_h - float(rows - 1) * sep) / float(rows)
		cols = c
		if chip >= 46.0:
			break
	chip = clampf(chip, 40.0, 72.0)
	_hero_bar.columns = cols
	_hero_bar.offset_left = 8.0 + safe.x
	_hero_bar.offset_top = band_top
	for ch in _hero_bar.get_children():
		# 驻守战在头像右侧留三行小字；其他模式继续使用原方形头像。
		var stat_w := 104.0 if bool(ch.get("show_combat_stats")) else 0.0
		ch.custom_minimum_size = Vector2(chip + stat_w, chip)


## 英雄战绩紧凑数字：1000 起用 k，100 万起用 M，k/M 固定保留 1 位小数。
func campaign_objective_position() -> Vector2:
	# The hero rail may grow to two or three columns after a chapter redeployment.
	# Use its actual/minimum logical width, not a fixed one-column offset.
	var left := 12.0 + _logical_safe_insets().x if touch_ui else 84.0
	if is_instance_valid(_hero_bar) and _hero_bar.visible and _hero_bar.get_child_count() > 0:
		left = maxf(left, _hero_bar.position.x + maxf(_hero_bar.size.x, _hero_bar.get_combined_minimum_size().x) + 12.0)
	return Vector2(left, 78.0 + _logical_safe_insets().y)


func command_panel_top() -> float:
	# Wrapped unit information can grow beyond PANEL_H. Reserve the actual
	# container and its pending minimum, including before the next native sort.
	var vp := get_viewport().get_visible_rect().size
	var top := vp.y - RTSCamera.PANEL_H - _logical_safe_insets().w
	if is_instance_valid(_bottom_panel):
		top = minf(top, vp.y - _bottom_panel.get_combined_minimum_size().y)
		if _bottom_panel.size.y > 0: top = minf(top, _bottom_panel.get_global_rect().position.y)
	return maxf(0.0, top)


func _campaign_right_width(right_edge: float, preferred: float) -> float:
	var left := 12.0 + _logical_safe_insets().x
	if battle != null and battle.mission != null:
		var mission = battle.mission
		if mission._expanded and is_instance_valid(mission._panel) and mission._panel.is_visible_in_tree():
			left = maxf(left, mission._panel.get_global_rect().end.x + 12.0)
	return minf(preferred, maxf(0.0, right_edge - left))


func _format_combat_stat(value: float) -> String:
	var safe := maxf(0.0, value)
	if safe >= 1000000.0:
		var millions := floorf(safe / 100000.0 + 0.5) / 10.0
		return "%.1fM" % millions
	if safe >= 1000.0:
		var thousands := floorf(safe / 100.0 + 0.5) / 10.0
		return "%.1fk" % thousands
	return str(int(round(safe)))


## 顶部资源条：金 | 木 | 人口（经典RTS式，左上角常驻）
func _build_resource_bar() -> void:
	_res_bar = PanelContainer.new()
	_res_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_res_bar.offset_left = 10.0
	_res_bar.offset_top = 8.0
	_res_bar.visible = false
	var sb := Tally.band()
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	_res_bar.add_theme_stylebox_override("panel", sb)
	add_child(_res_bar)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	_res_bar.add_child(hb)
	_res_gold = _res_label(hb, Color("ffda8e"))
	Localize.bind_text(_res_gold, "黄金储量 · 当前采金喽啰数", &"tooltip_text")
	_res_wood = _res_label(hb, Color("a3e2c3"))
	Localize.bind_text(_res_wood, "木材储量 · 当前伐木喽啰数", &"tooltip_text")
	_res_pop = _res_label(hb, UITheme.PAPER_MUTED)
	# 闲置喽啰徽标（可点）：有闲置工人时高亮，点击轮流跳选（. 键同效）
	_res_idle = Button.new()
	_res_idle.flat = true
	_res_idle.focus_mode = Control.FOCUS_NONE
	_res_idle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var idle_sb := StyleBoxEmpty.new()
	idle_sb.content_margin_left = 4.0
	idle_sb.content_margin_right = 4.0
	idle_sb.content_margin_top = 0.0
	idle_sb.content_margin_bottom = 0.0
	for st in ["normal", "hover", "pressed", "focus"]:
		_res_idle.add_theme_stylebox_override(st, idle_sb)
	_res_idle.add_theme_font_size_override("font_size", 19)
	_res_idle.add_theme_color_override("font_color", UITheme.WARNING)
	_res_idle.add_theme_color_override("font_hover_color", UITheme.PAPER)
	_res_idle.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_res_idle.add_theme_constant_override("outline_size", 0)
	_res_idle.visible = false
	_refresh_idle_worker_hint()
	_res_idle.pressed.connect(func() -> void:
		if battle != null:
			battle._cycle_idle_worker(DesktopHost.supported and Input.is_key_pressed(KEY_SHIFT)))
	hb.add_child(_res_idle)


func _res_label(parent: Control, col: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 0)
	parent.add_child(l)
	return l


## 悬浮技能说明卡：一张漂浮在按钮上方的小面板，鼠标一移上去就即时显示（不等系统 tooltip 那 0.5 秒）。
# Include population reserved by queues in every allied production building.
# Also used by the keyboard order path when a command is refused.
func defense_shortage(kind:String, key:String, cg:int, cw:int) -> String:
	if not is_instance_valid(battle) or not battle.outposts:return ""
	var needs:=PackedStringArray()
	var gold_needed:=maxi(0,cg-int(battle.gold))
	var wood_needed:=maxi(0,cw-int(battle.wood))
	if gold_needed:needs.append(Localize.format_text("%d 金",gold_needed))
	if wood_needed:needs.append(Localize.format_text("%d 木",wood_needed))
	if kind=="train":
		var pop:Dictionary=battle.population_summary()
		var amount:=int(battle._defs.get(key,{}).get("pop",1))
		var extra:=maxi(0,int(pop.active)+int(pop.queued)+amount-int(pop.cap))
		if extra:needs.append(Localize.format_text("%d 人口",extra))
	return "" if needs.is_empty() else Localize.text("还差")+" "+" · ".join(needs)


# 状态说明沿用头像栏的圆形裁切，物品与普通指令仍按原始长宽比完整显示。
class TipPicture extends Control:
	var texture: Texture2D
	var seal := false

	func _draw() -> void:
		if texture == null:
			return
		var center := size * 0.5
		if not seal:
			var fit := size / texture.get_size()
			var extent := texture.get_size() * minf(fit.x, fit.y)
			draw_texture_rect(texture, Rect2(center - extent * 0.5, extent), false)
			return
		var radius := minf(center.x, center.y)
		draw_circle(center+Vector2(.0,1.28),radius+.9,Color("021114b6"),true,-1.,true)
		draw_circle(center, radius, UITheme.INK, true, -1.0, true)
		UITheme.disk(self, texture, Rect2(center - Vector2.ONE * (radius - 2.0), Vector2.ONE * (radius - 2.0) * 2.0))
		Tally.rim(self,center,radius+.79)


func _build_skill_tip() -> void:
	_tip_panel = StatusNote90.new()
	_tip_panel.visible = false
	_tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_panel.z_index = 200
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UITheme.INK_SOFT, 0.97)
	sb.border_color = UITheme.COPPER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 9
	sb.content_margin_bottom = 9
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 6
	_tip_panel.add_theme_stylebox_override("panel", sb)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(head)
	_tip_panel.arrange(vb, head, sb)
	_tip_icon = TipPicture.new()
	_tip_icon.custom_minimum_size = Vector2(34, 34)
	_tip_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_tip_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_icon.visible = false
	head.add_child(_tip_icon)
	_tip_title = Label.new()
	_tip_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tip_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tip_title.custom_minimum_size.x = 278
	_tip_title.add_theme_font_size_override("font_size", 17)
	head.add_child(_tip_title)
	_tip_body = Label.new()
	_tip_body.add_theme_font_size_override("font_size", 14)
	_tip_body.add_theme_color_override("font_color", UITheme.PAPER)
	_tip_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_body.custom_minimum_size = Vector2(320, 0)
	vb.add_child(_tip_body)
	_tip_foot = Label.new()
	_tip_foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_foot.custom_minimum_size.x = 320
	_tip_foot.add_theme_font_size_override("font_size", 12)
	_tip_foot.add_theme_color_override("font_color", UITheme.COMPLETE)
	vb.add_child(_tip_foot)
	_tip_warning = Label.new()
	_tip_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_warning.custom_minimum_size.x = 320
	_tip_warning.add_theme_font_size_override("font_size", 15)
	_tip_warning.add_theme_color_override("font_color", Color("ffbd91"))
	_tip_warning.visible = false
	vb.add_child(_tip_warning)
	if not touch_ui:
		sb.border_color=Color("89bc9d56")
		sb.border_width_left=3
		sb.shadow_color=Color("06161669")
		sb.shadow_size=10
		sb.bg_color=Color("112d30f9")
		_tip_body.custom_minimum_size.x=376.
		_tip_body.add_theme_font_size_override("font_size",16)
		_tip_body.add_theme_constant_override("line_spacing",3)
		_tip_foot.custom_minimum_size.x=376.
		_tip_title.add_theme_font_size_override("font_size",19)
		_tip_title.custom_minimum_size.x=332.
	add_child(_tip_panel)


# 同一次悬停只排版一次。醉酒的数值来回变化，预留额外字宽以免提示框跟着跳。
func _fit_status_tip(compact: bool, title: String) -> void:
	var key := _status_panel._tip_id + "/" + title + str(touch_ui) if compact else ""
	if key == _tip_compact_key:
		return
	_tip_compact_key = key
	var width := 470.0 if touch_ui else 376.0
	var head := 422.0 if touch_ui else 332.0
	if compact:
		var preferred := 171.0 if touch_ui else 119.0
		for label: Label in [_tip_title, _tip_body, _tip_foot]:
			var font := label.get_theme_font("font")
			var points := label.get_theme_font_size("font_size")
			var pad := 7.0
			if label == _tip_body and _status_panel._tip_id == "wu_wine":
				var longest := Localize.text("醉酒") + " · " + Localize.text("移速") + " +88.8% · " + Localize.text("攻速") + " +88.8%"
				preferred=maxf(preferred,font.get_string_size(longest,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x+2.)
			for line in label.text.split("\n"):
				preferred = maxf(preferred, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x + pad)
		width = minf(ceilf(preferred), 367.0 if touch_ui else 289.0)
		head = width
	_tip_title.custom_minimum_size.x = head
	_tip_body.custom_minimum_size.x = width
	_tip_foot.custom_minimum_size.x = width
	_tip_warning.custom_minimum_size.x = width if touch_ui else 320.0


## 显示说明卡：owner=触发的按钮（用于 exit 时只关自己那张），anchor=按钮全局矩形（卡浮在其上方）。
func show_skill_tip(owner, anchor: Rect2, title: String, body: String, foot: String, col: Color, icon: Texture2D = null, warning: String = "") -> void:
	if _tip_panel == null:
		return
	if (_pause_root and _pause_root.visible) or (_end_root and _end_root.visible) or (touch_ui and (_intro_root.visible or get_tree().paused)):
		hide_skill_tip(null)
		return
	_tip_owner = owner
	_tip_anchor = anchor
	if _tip_icon != null:
		if _tip_icon.texture != icon or _tip_icon.seal != (owner == _status_panel):
			_tip_icon.texture = icon
			_tip_icon.seal = owner == _status_panel
			_tip_icon.queue_redraw()
		_tip_icon.visible = icon != null
	Localize.bind_text(_tip_title, title)
	# 有些招式的阵营色是深褐或藏青，深色底上的标题需要提亮。
	var title_ink := col if col.a > 0.0 else UITheme.PAPER_DARK
	if title_ink.srgb_to_linear().get_luminance() < .38:
		title_ink = title_ink.lerp(UITheme.PAPER, .63)
	_tip_title.add_theme_color_override("font_color", title_ink)
	Localize.bind_text(_tip_body, body)
	Localize.bind_text(_tip_foot, foot)
	_tip_foot.visible = foot != ""
	_tip_warning.text=warning
	_tip_warning.visible=not warning.is_empty()
	_tip_foot.add_theme_font_size_override("font_size", 16 if touch_ui else 14)
	_tip_foot.add_theme_color_override("font_color",Color("a9c6c1") if owner==_status_panel else UITheme.COMPLETE)
	_tip_panel.format_as_status(owner == _status_panel, _tip_icon, touch_ui, title_ink)
	_fit_status_tip(owner == _status_panel, title)
	_tip_panel.visible = true
	_tip_panel.reset_size()
	_position_tip()


func hide_skill_tip(owner) -> void:
	if _tip_panel == null:
		return
	if owner == null or _tip_owner == owner:
		_tip_panel.visible = false
		_tip_owner = null


func _position_tip() -> void:
	if _tip_panel == null or not _tip_panel.visible:
		return
	var sz := _tip_panel.size
	var vp := get_viewport().get_visible_rect().size
	var safe := _logical_safe_insets()
	var x := clampf(_tip_anchor.position.x + _tip_anchor.size.x * 0.5 - sz.x * 0.5,
		8.0 + safe.x, maxf(8.0 + safe.x, vp.x - safe.z - sz.x - 8.0))
	if touch_ui and _skill_rail != null:
		x = maxf(safe.x + 8.0, minf(x, _touch_float_right() - sz.x))
	var edge:=_tip_anchor.position.y
	if _tip_owner is CmdButton and not touch_ui and is_instance_valid(battle) and battle.outposts:
		edge=minf(edge,command_panel_top())
	var y := edge - sz.y - 8.0
	if y < 8.0 + safe.y:
		y = _tip_anchor.end.y + 8.0
	y = minf(y, maxf(8.0 + safe.y, vp.y - safe.w - sz.y - 8.0))
	_tip_panel.position = Vector2(x, y).round()


func _recheck_pacing() -> void:
	if _frame_pacing and is_inside_tree(): _frame_pacing.recheck(get_window())


func _exit_tree() -> void:
	if _frame_pacing != null:
		_frame_pacing.release()


func _notification(what: int) -> void:
	if touch_ui and what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT] \
			and is_inside_tree() and is_instance_valid(_tip_panel):
		_release_run_pointer_state()
		if _frame_history != null:
			_frame_history.stop()


func _process(delta: float) -> void:
	# 对瞄准点附近的旧战报让位，移开鼠标即恢复。提示计时和历史记录保持原样。
	if msg_box and msg_box.visible and battle and battle.overlay:
		var aiming:bool=battle.is_armed() and not battle._touch_mode
		var obscured:bool=aiming and msg_box.get_global_rect().grow(42.).has_point(battle.overlay.pointer)
		msg_box.modulate.a=.08 if obscured else 1.
	if _frame_pacing != null:
		_frame_pacing.update(get_window(), Settings.get("auto_frame_pacing"),
			battle != null and not get_tree().paused and battle.phase == battle.Phase.FIGHT)
	if _order_hint != null and _order_hint.visible:
		_order_hint_time -= delta
		if _order_hint_time <= 0.0 or (_order_hint_pending and not battle.is_armed()) or get_tree().paused:
			_order_hint.hide()
		else:
			_order_hint.modulate.a = minf(1.0, _order_hint_time * 6.0)
	# Deferred message scrolling belongs to the SagaHUD clock, so the save barrier
	# freezes it together with input and toast animation.
	if _info_scroll_restore.x >= 0:
		_info_scroll.scroll_horizontal = _info_scroll_restore.x
		_info_scroll.scroll_vertical = _info_scroll_restore.y
		_info_scroll_restore = Vector2i(-1, -1)
		_update_info_latest()
	if _info_scroll_pending:
		_info_scroll_pending = false
		_info_scroll.scroll_vertical = int(_info_scroll.get_v_scroll_bar().max_value)
	# 自动镜头按钮：已开启时轻微呼吸闪烁，提示镜头正自动接管；未开启则常亮（提示「点我」）
	if _autocam_btn != null and _autocam_btn.visible:
		if _autocam_on:
			_autocam_pulse += delta * 3.2
			_autocam_btn.modulate.a = 0.80 + 0.20 * sin(_autocam_pulse)
		elif _autocam_btn.modulate.a != 1.0:
			_autocam_btn.modulate.a = 1.0
	if _tip_panel != null and _tip_panel.visible:
		_position_tip()   # 面板尺寸在内容变更后一帧才定，逐帧重定位以贴准按钮上方
	if touch_ui:
		if _frame_history != null:
			if battle != null and not get_tree().paused and battle.phase == battle.Phase.FIGHT and not _pause_root.visible:
				_frame_history.record(Time.get_ticks_usec(), get_window().size, get_viewport().scaling_3d_scale)
			else:
				_frame_history.stop()
		_refresh_touch_controls()
		_touch_rail_age += delta
		if _touch_rail_age >= 0.15 or (battle != null and _hero_bar_last_units != battle.units.size()):
			_touch_rail_age = 0.0
			_refresh_skill_rail()
	_hero_bar_verify_accum += delta
	_refresh_hero_bar()   # 英雄快切栏：桌面与触屏都要刷新（含驻军英雄出击标记）
	var au: SagaUnit = battle.active_unit() if battle != null else null
	_status_panel.sync(au, delta)
	if battle != null:
		_rebuild_command_card_for(au)   # 逐帧按签名比对：生产/研究队列一变(下单/完成)即刷新命令卡与队列栏，无需重选建筑
	# 桌面「出击」浮动键：选中有驻军的己方建筑时显示（命令卡可能挤不下，这个一定看得见）
	if _eject_float != null:
		var show_ej: bool = not touch_ui and au != null and au.is_building and not au.passengers.is_empty()
		if show_ej != _eject_last_visible:
			_eject_last_visible = show_ej
			_eject_float.visible = show_ej
		if show_ej:
			var pcount: int = au.passengers.size()
			if pcount != _eject_last_count or Localize.locale != _eject_last_locale:
				_eject_last_count = pcount
				_eject_last_locale = Localize.locale
				_eject_float.text = Localize.format_text("🚪 出击 (%d)", pcount)
	_panel_accum += delta
	if _panel_accum >= 0.25:
		_panel_accum = 0.0
		if touch_ui and _current_safe_layout_signature() != _safe_layout_signature:
			_apply_safe_area()
		elif touch_ui:
			# Android 厂商字体/窗口可能在首帧之后再次整理 Control；低频重申关键矩形，防止锚点回到左上。
			_layout_info_panel()
			_layout_info_dock()
		_layout_hero_bar()   # 兜底重排（窗口缩放时；桌面端 _apply_safe_area 不跑）
		_refresh_contextual_hint()
		_refresh_resource_values()
		_layout_top_status()
		_layout_info_panel()
		if not _sel_ref.is_empty():
			_refresh_panel()


## 经典RTS式底部指挥面板：小地图 | 头像 | 属性 | 编队 | 操作提示
# 眩晕与沉默影响整个人，只在生命数值旁报一次。取其实际字宽，
# 字多时先保护生命数字，状态图标与悬停说明始终保留。
var _control_label: String = ""

func _show_control_line(prim: SagaUnit) -> void:
	var label := ""
	if prim and prim.is_hero and battle:
		var state := _hero_skill_state(prim,0)
		if state.get("state","")=="controlled":
			label = state.label
	if label!=_control_label:
		_control_label=label
		_info_hp.queue_redraw()


func _draw_control_line() -> void:
	if _control_label.is_empty() or _info_hp.text.is_empty():return
	var font := _info_hp.get_theme_font("font")
	var pixels := _info_hp.get_theme_font_size("font_size")
	var used := ceilf(font.get_string_size(_info_hp.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x)
	var spare := _info_hp.size.x-used-21.
	var px := mini(pixels,14)
	var w := ceilf(font.get_string_size(_control_label,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)+15.
	var h := minf(_info_hp.size.y,px+5.)
	if spare<minf(w*.741,54.) or h<13.:return
	w=minf(w,spare)
	var box:=Rect2(Vector2(_info_hp.size.x-w-8.,(_info_hp.size.y-h)*.5).round(),Vector2(w,h))
	UITheme.surface(_info_hp,box,Color("471f1ad0"),3,0,Color("c67757af"))
	UITheme.draw_compact_label(_info_hp,font,box.position+Vector2(3.,floorf(h*.5+.35*px)),_control_label,w-6.,px,Color("ffae86"))


func _draw_portrait_disc() -> void:
	if not is_instance_valid(_port_tex):
		return
	var mid := _port_holder.size*.5
	var radius := minf(mid.x,mid.y)-4.
	_port_holder.draw_circle(mid,radius,Color("294b4a"),true,-1.,true)
	if _port_tex.visible and _port_tex.texture:
		UITheme.disk(_port_holder,_port_tex.texture,Rect2(mid-Vector2.ONE*radius,Vector2.ONE*radius*2.))
	Tally.rim(_port_holder,mid,radius+3.1)


func _draw_docks() -> void:
	if not is_instance_valid(minimap) or not is_instance_valid(_info_dock):
		return
	var origin := _bottom_panel.get_global_rect().position
	var map_rect := minimap.get_global_rect()
	map_rect.position -= origin
	Tally.plate(_bottom_panel,map_rect.grow(5.),true)
	if _bottom_collapsed or (touch_ui and _bottom_hint.visible):
		var hint := _bottom_hint.get_global_rect()
		hint.position -= origin
		var hint_width := _bottom_hint.get_combined_minimum_size().x
		if touch_ui:
			hint_width = _bottom_hint.get_theme_font("font").get_string_size(_bottom_hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		hint.size.x = minf(hint.size.x, hint_width + 6.0)
		UITheme.surface(_bottom_panel,hint.grow_individual(7,2,10,2),Color("122e31d3"),12,3)
	else:
		# 编队、成员和军令共用一块底板。只有头像网格和过长的工具列表可以滚动。
		var card := _deck.get_global_rect()
		if _roster.visible:card=card.merge(_roster.get_global_rect())
		if _port_holder.visible:
			card = card.merge(_port_holder.get_global_rect())
		var commands := _command_scroll.get_global_rect()
		var has_commands := _command_scroll.is_visible_in_tree() and commands.has_area()
		if has_commands:
			card = card.merge(commands)
		card.position -= origin
		Tally.plate(_bottom_panel,card.grow_individual(7,6,6,6))
		var gap := _bottom_row.get_theme_constant("separation")*.5
		if _roster.visible:
			var seam := _deck.get_global_rect().position.x-origin.x-gap
			Tally.rule(_bottom_panel,seam,card.position.y+5.,card.end.y-5.)
		if _deck.active:
			var line := _deck.orders.get_global_rect()
			var top := line.position-origin-Vector2(0,3.)
			_bottom_panel.draw_line(top,top+Vector2(line.size.x,0),Color("9fc7ab42"))
			var vertical := _info_box.get_global_rect().end.x-origin.x+gap
			Tally.rule(_bottom_panel,vertical,card.position.y+9.,top.y-6.)
		elif has_commands:
			var divide := commands.position.x-origin.x-gap
			Tally.rule(_bottom_panel,divide,card.position.y+4.,card.end.y-4.)
		if _roster.visible and _deck.active and not _deck.ordinal.is_empty():
			var title := _info_name.get_global_rect()
			var spot := Vector2(_info_box.get_global_rect().end.x-origin.x-53.,title.get_center().y-origin.y+5.)
			_bottom_panel.draw_string(UITheme.locale_font(),spot,_deck.ordinal,HORIZONTAL_ALIGNMENT_RIGHT,50,14,UITheme.PAPER_DARK)
		var health := _info_hp.get_global_rect()
		if health.has_area() and not _info_hp.text.is_empty():
			Tally.health(_bottom_panel,Rect2(health.position-origin-Vector2(0,4),Vector2(health.size.x-8.,4)),_active_fraction)
		var queue := _queue_bar.get_parent() as Control
		if queue.is_visible_in_tree() and queue.size.x>5. and queue.size.y>5.:
			var r := queue.get_global_rect()
			r.position -= origin
			Tally.plate(_bottom_panel,r.grow(6.))
	if _info_dock.visible:
		var side := _info_dock.get_global_rect()
		side.position -= origin
		Tally.plate(_bottom_panel,side.grow(6.))


func _settle_bottom_width() -> void:
	if not is_instance_valid(_bottom_margin) or not is_inside_tree():return
	var room:=_bottom_margin.size.x-_bottom_margin.get_theme_constant("margin_left")-_bottom_margin.get_theme_constant("margin_right")
	if _bottom_row.size.x>room+.5 and _bottom_row.get_combined_minimum_size().x<=room+.5:
		_bottom_margin.queue_sort()


func _build_bottom_panel() -> void:
	_bottom_panel = PanelContainer.new()
	_bottom_panel.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bottom_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom_panel.offset_top = -RTSCamera.PANEL_H
	_bottom_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_bottom_panel.draw.connect(_draw_docks)
	add_child(_bottom_panel)

	_bottom_margin = MarginContainer.new()
	_bottom_margin.add_theme_constant_override("margin_left", 10)
	_bottom_margin.add_theme_constant_override("margin_right", 10)
	_bottom_margin.add_theme_constant_override("margin_top", 8)
	_bottom_margin.add_theme_constant_override("margin_bottom", 8)
	_bottom_panel.add_child(_bottom_margin)

	var hbox := HBoxContainer.new()
	_bottom_row = hbox
	hbox.add_theme_constant_override("separation", 16)
	_bottom_margin.add_child(hbox)
	# 工具由单行改排两行后，父容器也要收回首次测量时的多余宽度。
	hbox.resized.connect(_settle_bottom_width, CONNECT_DEFERRED)

	minimap = Minimap.new()
	Localize.bind_text(minimap, "左键移镜 · 右键下令　瞄准时左键施放 · 右键移镜", &"tooltip_text")
	# 只让底栏预留宽度。空选折叠和队列换行都不会移动地图的点击区域。
	_minimap_slot = Control.new()
	_minimap_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_minimap_slot)
	# 直接锚定视口。首选英雄时属性栏还在等容器重排，不能让它临时盖住小地图。
	add_child(minimap)
	minimap.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	minimap.grow_vertical = Control.GROW_DIRECTION_BEGIN

	_bottom_hint = Label.new()
	Localize.bind_render(_bottom_hint, _empty_hint)
	_bottom_hint.add_theme_font_size_override("font_size", 16)
	_bottom_hint.add_theme_color_override("font_color", Color(0.86, 0.82, 0.72))
	_bottom_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bottom_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bottom_hint.visible = false
	hbox.add_child(_bottom_hint)

	var port_holder := Control.new()
	port_holder.custom_minimum_size = Vector2(118, 118)
	_port_holder = port_holder
	Tally.portrait(port_holder)
	port_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	port_holder.draw.connect(_draw_portrait_disc)
	hbox.add_child(port_holder)
	_port_fallback = ColorRect.new()
	_port_fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_port_fallback.color = Color.TRANSPARENT
	port_holder.add_child(_port_fallback)
	_port_char = Label.new()
	_port_char.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_port_char.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_port_char.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_port_char.add_theme_font_size_override("font_size", 48)
	_port_char.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	_port_fallback.add_child(_port_char)
	_port_tex = TextureRect.new()
	_port_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_port_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_port_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_port_tex.self_modulate = Color.TRANSPARENT
	port_holder.add_child(_port_tex)
	# 活动单位金框（多选时点亮）：和世界里那位的金环呼应
	_port_frame = Panel.new()
	_port_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_port_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0, 0, 0, 0)
	fsb.set_border_width_all(2)
	fsb.border_color = Color(UITheme.COPPER_LIGHT, 0.98)
	fsb.set_corner_radius_all(59)
	_port_frame.add_theme_stylebox_override("panel", fsb)
	_port_frame.visible = false
	port_holder.add_child(_port_frame)
	# 拆除按钮：头像右上角小红「✕」。点击拆除选中的己方单位/建筑（防卡位）；快捷键 Delete。
	_delete_btn = Button.new()
	_delete_btn.text = "✕"
	_delete_btn.tooltip_text=Localize.text("拆除选中单位或建筑（%s）")%Settings.key_label("demolish")
	_delete_btn.custom_minimum_size = Vector2(24, 24)
	_delete_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_delete_btn.offset_left = -24
	_delete_btn.offset_bottom = 24
	_delete_btn.add_theme_font_size_override("font_size", 14)
	_delete_btn.focus_mode = Control.FOCUS_NONE
	var dsb := UITheme.glass(Color("68332fd9"),12,1,Color("da938958"))
	_delete_btn.add_theme_stylebox_override("normal", dsb)
	var dsb2 := dsb.duplicate()
	dsb2.bg_color = Color(0.82, 0.2, 0.16, 1.0)
	_delete_btn.add_theme_stylebox_override("hover", dsb2)
	_delete_btn.add_theme_color_override("font_color", Color(1, 0.92, 0.9))
	_delete_btn.visible = false
	_delete_btn.pressed.connect(func() -> void:
		if battle != null:
			battle.delete_selected(not battle.outposts or Input.is_key_pressed(KEY_SHIFT)))
	port_holder.add_child(_delete_btn)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	info.custom_minimum_size = Vector2(248, 0)
	# 固定信息栏宽度上限：内部长文字（建筑提示/施工进度）自动折行，不再把命令卡与提示推出屏幕右缘
	info.clip_contents = true
	_info_box = info
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(_deck)
	_info_name = Label.new()
	_info_name.add_theme_font_size_override("font_size", 22)
	_info_name.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	_info_name.custom_minimum_size = Vector2(248, 0)
	_info_name.mouse_filter = Control.MOUSE_FILTER_PASS
	info.add_child(_info_name)
	_info_hp = Label.new()
	_info_hp.add_theme_color_override("font_color",UITheme.JADE)
	_info_hp.add_theme_font_size_override("font_size", 15)
	_info_hp.custom_minimum_size = Vector2(248, 0)
	info.add_child(_info_hp)
	_info_hp.draw.connect(_draw_control_line)
	_info_stats = Label.new()
	_info_stats.add_theme_font_size_override("font_size", 13)
	_info_stats.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	_info_stats.custom_minimum_size = Vector2(248, 0)
	_info_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_stats.mouse_filter = Control.MOUSE_FILTER_PASS
	info.add_child(_info_stats)

	# 命令卡（英雄技能 / 工人建造 / 生产训练）。GridContainer：生产建筑设多列→训练按钮分两排，
	# 其余设大列数→单排。get_index 顺序不变，键盘 Q/W/E/R 经 train_menu/build_menu 索引派发，不受影响。
	_skill_bar = GridContainer.new()
	_skill_bar.columns = 99
	_skill_bar.add_theme_constant_override("h_separation", 6)
	_skill_bar.add_theme_constant_override("v_separation", 2)
	_skill_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_command_scroll = ScrollContainer.new()
	_command_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_command_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_command_scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var command_stack := VBoxContainer.new()
	command_stack.add_theme_constant_override("separation", 4)
	command_stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_command_scroll.add_child(command_stack)
	command_stack.add_child(_skill_bar)
	_field_bar = GridContainer.new()
	_field_bar.add_theme_constant_override("h_separation", 3)
	_field_bar.add_theme_constant_override("v_separation", 4)
	_field_bar.visible = false
	command_stack.add_child(_field_bar)
	for spec in [["move", "移动", "93dda5"], ["amove", "攻击移动", "f49370"], ["stop", "停止", "eaca86"],
			["hold", "原地据守", "88cbea"], ["patrol", "巡逻", "6be2ec"], ["follow", "跟随", "d5bbef"]]:
		_field_bar.add_child(FieldOrderButton.new(self, spec[0], spec[1], Color(spec[2])))

	_deck.setup(self,info,_command_scroll)

	# 生产队列专栏：标题「队列 N」+ 一排小图标（队首=训练中带进度，点击撤单退资源）。仅生产建筑显示。
	_queue_bar = VBoxContainer.new()
	_queue_bar.add_theme_constant_override("separation", 2)
	_queue_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_queue_bar.visible = false
	var queue_scroll := ScrollContainer.new()
	queue_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	queue_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	queue_scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	queue_scroll.visible = false
	hbox.add_child(queue_scroll)
	queue_scroll.add_child(_queue_bar)

	# 多选单位图标网格（经典RTS式）：每个图标含头像/精灵 + 血条，点击单选
	var grid_wrap := MarginContainer.new()
	# 由滚动区的实际宽度决定每行图标数，避免多选把右侧信息挤到窗外。
	grid_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(grid_wrap)
	# 多选时只替换大头像，右侧保留当前子组档案与命令。
	_roster_slot = Control.new()
	_roster_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roster_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_roster_slot.hide()
	hbox.add_child(_roster_slot)
	hbox.move_child(_roster_slot,_deck.get_index())
	_roster = Panel.new()
	_roster.name = "FormationRoster"
	_roster.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	_roster.hide()
	_roster_slot.add_child(_roster)
	_roster_caption = Label.new()
	_roster_caption.name = "Membership"
	_roster_caption.add_theme_font_size_override("font_size",14)
	_roster_caption.add_theme_color_override("font_color",UITheme.PAPER_DARK)
	_roster_caption.clip_text = true
	_roster_caption.position = Vector2(9,3)
	_roster_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roster.add_child(_roster_caption)
	_sel_grid = Control.new()
	_sel_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_selection_scroll = ScrollContainer.new()
	# 宽度只取决于当前编队。旧网格的最小宽度不能在子菜单打开后把滚动条推到属性文字上。
	_selection_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_selection_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_roster.add_child(_selection_scroll)
	_selection_scroll.add_child(_sel_grid)
	_bottom_panel.item_rect_changed.connect(_layout_selection_grid,CONNECT_DEFERRED)


	# 最右固定区：「展开/收起」按钮由 _build_info_panel 插到第一行，英雄物品栏紧随其下。
	_info_dock = VBoxContainer.new()
	_info_dock.custom_minimum_size = Vector2(330, 0)
	_info_dock.add_theme_constant_override("separation", 2)
	_info_dock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(_info_dock)

	_inventory_dock = VBoxContainer.new()
	_inventory_dock.custom_minimum_size = Vector2(304, 0)
	_inventory_dock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_inventory_dock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_inventory_dock.add_theme_constant_override("separation", 2)
	_info_dock.add_child(_inventory_dock)
	_inventory_title = Label.new()
	Localize.bind_render(_inventory_title, func() -> String: return Localize.text("英雄物品"))
	_inventory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inventory_title.add_theme_font_size_override("font_size", 13)
	_inventory_title.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	_inventory_dock.add_child(_inventory_title)
	_inventory_inline = PanelContainer.new()
	_inventory_inline.add_theme_stylebox_override("panel", _inventory_panel_style())
	_inventory_dock.add_child(_inventory_inline)
	_inventory_grid = _make_inventory_grid(false)
	_inventory_inline.add_child(_inventory_grid)
	_inventory_toggle = Button.new()
	Localize.bind_render(_inventory_toggle, func() -> String: return Localize.text("▦ 物品"))
	_inventory_toggle.custom_minimum_size = Vector2(92, 70)
	_inventory_toggle.focus_mode = Control.FOCUS_NONE
	_inventory_toggle.add_theme_font_size_override("font_size", 17)
	Localize.bind_render(_inventory_toggle, func() -> String: return Localize.text("打开当前英雄的六格物品栏"), &"tooltip_text")
	_inventory_toggle.pressed.connect(func() -> void:
		_inventory_popup_open = not _inventory_popup_open
		if _inventory_popup_open and touch_ui and is_instance_valid(defense_watch):
			defense_watch.dismiss_report()
		_layout_inventory())
	_inventory_dock.add_child(_inventory_toggle)
	_combat_stats_toggle = CheckButton.new()
	Localize.bind_text(_combat_stats_toggle, "战绩")
	_combat_stats_toggle.focus_mode = Control.FOCUS_NONE
	_combat_stats_toggle.add_theme_font_size_override("font_size", 14)
	_combat_stats_toggle.toggled.connect(func(on: bool) -> void:
		_compact_combat_stats = on
		_hero_keys.clear()
		_refresh_hero_bar()
		_layout_hero_bar())
	_info_dock.add_child(_combat_stats_toggle)
	for dock in [_command_scroll,_info_box,_info_dock,queue_scroll,_port_holder,minimap]:
		dock.item_rect_changed.connect(_bottom_panel.queue_redraw)
		dock.visibility_changed.connect(_bottom_panel.queue_redraw)

	# 操作提示不再常驻底栏；按信息抽屉里的开关显示为右下纯文字，避免挤占命令区。
	_control_help_panel = PanelContainer.new()
	_control_help_panel.visible = false
	_control_help_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_control_help_panel.z_index = 88
	var help_sb := StyleBoxFlat.new()
	help_sb.bg_color = Color.TRANSPARENT
	help_sb.border_color = Color.TRANSPARENT
	help_sb.set_border_width_all(0)
	help_sb.content_margin_left = 0
	help_sb.content_margin_right = 0
	help_sb.content_margin_top = 0
	help_sb.content_margin_bottom = 0
	_control_help_panel.add_theme_stylebox_override("panel", help_sb)
	add_child(_control_help_panel)
	if not DesktopHost.supported:
		_build_control_help_label()


func _build_control_help_label() -> void:
	_control_help = Label.new()
	_control_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_control_help.text = _key_help_text()
	_control_help.add_theme_font_size_override("font_size", 11)
	_control_help.add_theme_color_override("font_color", Color(0.91, 0.91, 0.85))
	_control_help.add_theme_color_override("font_outline_color", Color(0.025, 0.025, 0.02, 0.98))
	_control_help.add_theme_constant_override("outline_size", 4)
	_control_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_control_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_control_help.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_control_help.custom_minimum_size = Vector2(388, 104)
	_control_help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_control_help_panel.add_child(_control_help)
	_sync_defense_help()


func _empty_hint() -> String:
	return TouchWords.text("empty") if touch_ui else Localize.text("未选中 · 点选单位或建筑后展开指挥面板")


func _sync_defense_help() -> void:
	# The UI can be prepared before the battle is attached, or enabled mid-game.
	if not is_instance_valid(battle) or not battle.outposts or not is_instance_valid(_control_help):return
	var bg:=UITheme.glass(Color("0a212adb"),7,1,Color("73988b68"))
	bg.content_margin_left=12
	bg.content_margin_right=12
	bg.content_margin_top=7
	bg.content_margin_bottom=7
	_control_help_panel.add_theme_stylebox_override("panel",bg)
	_control_help.add_theme_font_size_override("font_size",14)
	_control_help.add_theme_constant_override("outline_size",1)
	_control_help.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	_control_help.text=_key_help_text()


func _inventory_panel_style() -> StyleBoxFlat:
	var sb := UITheme.glass(Color("09202693"),9,0,Color.TRANSPARENT)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _make_inventory_grid(popup: bool) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 3 if popup else 6
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	for i in range(HeroInventory.SLOT_COUNT):
		var slot_btn := InventorySlotButton.new()
		slot_btn.hud = self
		slot_btn.slot = i
		slot_btn.popup_size = popup
		slot_btn.custom_minimum_size = Vector2(58, 58) if popup else Vector2(46, 48)
		grid.add_child(slot_btn)
	return grid


func _build_inventory_popup() -> void:
	_inventory_popup = PanelContainer.new()
	_inventory_popup.visible = false
	_inventory_popup.z_index = 130
	var frame:=_inventory_panel_style()
	frame.bg_color=Color("0c2527fa")
	frame.border_color=Color("719590a8")
	frame.set_border_width_all(1)
	_inventory_popup.add_theme_stylebox_override("panel",frame)
	_inventory_popup_grid = _make_inventory_grid(true)
	_inventory_popup.add_child(_inventory_popup_grid)
	add_child(_inventory_popup)


func _inventory_display_hero() -> SagaUnit:
	if battle == null:
		return null
	var active = battle.active_unit()
	if active != null and is_instance_valid(active) and active.is_hero:
		return active
	if _sel_ref.size() == 1:
		var inspected = _sel_ref[0]
		if inspected != null and is_instance_valid(inspected) and inspected.is_hero:
			return inspected
	return null


func refresh_inventory() -> void:
	_update_inventory_slots()
	_layout_inventory()


func _update_inventory_slots() -> void:
	_inventory_hero = _inventory_display_hero()
	for grid in [_inventory_grid, _inventory_popup_grid]:
		if grid == null:
			continue
		for child in grid.get_children():
			if child is InventorySlotButton:
				if touch_ui and child.hero != _inventory_hero:
					child.cancel_touch()
				child.hero = _inventory_hero
				child.queue_redraw()


func _layout_inventory() -> void:
	if not is_inside_tree() or _inventory_dock == null or _inventory_popup == null:
		return
	var has_hero := _inventory_hero != null and is_instance_valid(_inventory_hero) \
		and _inventory_hero.inventory != null
	_inventory_dock.visible = has_hero
	if _combat_stats_toggle != null:
		_combat_stats_toggle.visible = battle != null and bool(battle.track_hero_combat_stats)
	var narrow := touch_ui or get_viewport().get_visible_rect().size.x < 1400.0
	_inventory_dock.custom_minimum_size.x = 92.0 if narrow else 304.0
	_inventory_title.visible = has_hero and not narrow
	_inventory_inline.visible = has_hero and not narrow
	_inventory_toggle.visible = has_hero and narrow
	if touch_ui:
		_layout_info_dock()
	if not has_hero or not narrow:
		_inventory_popup_open = false
	_inventory_popup.visible = has_hero and narrow and _inventory_popup_open
	if touch_ui and not _inventory_popup.visible and _tip_owner is InventorySlotButton:
		hide_skill_tip(null)
	Localize.bind_render(_inventory_toggle, func() -> String: return (Localize.text("▾ 收起") if _inventory_popup_open else Localize.text("▦ 物品")))
	if not _inventory_popup.visible:
		_layout_skill_rail()
		_layout_info_panel()
		return
	_inventory_popup.reset_size()
	var vp := get_viewport().get_visible_rect().size
	var safe := _logical_safe_insets()
	var anchor := _inventory_toggle.get_global_rect()
	var popup_size := _inventory_popup.get_combined_minimum_size()
	var x := clampf(anchor.position.x + anchor.size.x * 0.5 - popup_size.x * 0.5,
		8.0 + safe.x, maxf(8.0 + safe.x, vp.x - safe.z - popup_size.x - 8.0))
	var y := maxf(8.0 + safe.y, anchor.position.y - popup_size.y - 8.0)
	# 移动端右下还有一排战斗按钮：物品弹窗要整体越过它，不能挡住攻击/停止/姿态/拆除。
	if touch_ui and _touch_actions != null and _touch_actions.visible:
		var action_rect := _touch_actions.get_global_rect()
		y = minf(y, action_rect.position.y - popup_size.y - 8.0)
		y = maxf(8.0 + safe.y, y)
	if touch_ui:
		_layout_skill_rail()
		x = maxf(safe.x + 8.0, _touch_float_right() - popup_size.x)
	_inventory_popup.position = Vector2(x, y)
	_inventory_popup.size = popup_size
	_layout_skill_rail()
	_layout_info_panel()


func _item_tip_data(hero: SagaUnit, slot: int) -> Dictionary:
	if hero == null or not is_instance_valid(hero) or hero.inventory == null:
		return {}
	var item: Dictionary = hero.inventory.slot_item(slot)
	var idef: Dictionary = hero.inventory.slot_def(slot)
	if item.is_empty() or idef.is_empty():
		return {"title": Localize.text("空物品栏"), "body": Localize.text("可放置主动或被动物品。"), "foot": Localize.text("共 6 格"), "color": Color("8f8267")}
	var lines: Array[String] = []
	var stat_names := {"hp": Localize.text("生命"), "attack": Localize.text("攻击"), "defense": Localize.text("防御"), "range": Localize.text("射程"),
		"speed": Localize.text("移速"), "attack_speed": Localize.text("攻速"), "evasion": Localize.text("闪避"), "regen": Localize.text("每秒回血"), "lifesteal": Localize.text("吸血")}
	for key_v in (idef.get("stats", {}) as Dictionary):
		var key := String(key_v)
		lines.append("%s %+g" % [String(stat_names.get(key, key)), float(idef["stats"][key])])
	for key_v in (idef.get("stats_pct", {}) as Dictionary):
		var key := String(key_v)
		lines.append("%s %+.0f%%" % [String(stat_names.get(key, key)), float(idef["stats_pct"][key]) * 100.0])
	var desc := String(idef.get("description", idef.get("desc", "")))
	if desc != "":
		lines.append(Localize.text(desc))
	var active: Dictionary = idef.get("active", {})
	if not active.is_empty():
		var active_desc := String(active.get("description", active.get("desc", Localize.text("主动使用"))))
		lines.append(Localize.text("主动：") + Localize.text(active_desc))
		var detail: Array[String] = []
		if active.has("cooldown"):
			detail.append(Localize.format_text("冷却 %.1fs", float(active["cooldown"])))
		if active.has("range"):
			detail.append(Localize.format_text("距离 %d", int(active["range"])))
		if float(active.get("cast_time", 0.0)) > 0.0:
			detail.append(Localize.format_text("施法 %.1fs", float(active["cast_time"])))
		if not detail.is_empty():
			lines.append(" · ".join(detail))
	var passive_raw = idef.get("passive", [])
	var passives: Array = [passive_raw] if passive_raw is Dictionary else (passive_raw if passive_raw is Array else [])
	for passive_v in passives:
		if passive_v is Dictionary:
			var passive_desc := String(passive_v.get("description", passive_v.get("desc", "")))
			if passive_desc != "":
				lines.append(Localize.text("被动：") + Localize.text(passive_desc))
	var hotkeys := _item_key_labels_compat()
	var foot := Localize.text("只读查看") if hero.faction != SagaUnit.FACTION_LIANG else \
		(Localize.text("短按使用 · 长按说明/拖动") if touch_ui else Localize.format_text("%s 使用 · 拖动换位/转交", hotkeys[slot]))
	return {"title": Localize.text(String(idef.get("name", item.get("id", "物品")))),
		"body": "\n".join(lines), "foot": foot, "color": idef.get("color", Color("d9bd75"))}


## 底栏信息抽屉：按钮与操作说明同在最右区域，展开后向上弹出可滚动历史。
func _build_info_panel() -> void:
	_info_panel = PanelContainer.new()
	_info_panel.z_index = 90
	_info_panel.mouse_force_pass_scroll_events = false
	var sb := UITheme.glass(Color("0b252af7"), 12, 6, Color("85b4a94c"))
	sb.content_margin_left = 11
	sb.content_margin_right = 11
	sb.content_margin_top = 9
	sb.content_margin_bottom = 9
	_info_panel.add_theme_stylebox_override("panel", sb)
	add_child(_info_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	_info_panel.add_child(root)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 8)
	root.add_child(heading)
	heading.add_child(NoticeInk.Seal.new())
	var log_title := Label.new()
	Localize.bind_render(log_title, func() -> String: return Localize.text("最近消息"))
	log_title.add_theme_font_size_override("font_size", 18)
	log_title.add_theme_color_override("font_color", UITheme.PAPER)
	log_title.clip_text = true
	log_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	log_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(log_title)
	_info_count = Label.new()
	_info_count.add_theme_font_size_override("font_size", 14)
	_info_count.add_theme_color_override("font_color", Color("90b9b0"))
	heading.add_child(_info_count)
	_info_latest = NoticeInk.TitleButton.new()
	_info_latest.text = "↓"
	Localize.bind_render(_info_latest,func() -> String: return "↓ " + Localize.text("最近消息"), &"tooltip_text")
	_info_latest.pressed.connect(_scroll_info_to_bottom)
	_info_latest.visible = false
	heading.add_child(_info_latest)
	var close := NoticeInk.TitleButton.new()
	close.text = "×"
	Localize.bind_render(close,func() -> String: return Localize.text("▼ 收起信息"), &"tooltip_text")
	close.pressed.connect(_set_info_expanded.bind(false))
	heading.add_child(close)
	_info_scroll = ScrollContainer.new()
	_info_scroll.custom_minimum_size = Vector2(390, 184)
	_info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_info_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_info_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_info_scroll)
	_info_scroll.mouse_force_pass_scroll_events = false
	_info_scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _update_info_latest())
	_info_log = VBoxContainer.new()
	_info_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_log.add_theme_constant_override("separation", 0)
	_info_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_scroll.add_child(_info_log)

	_control_help_toggle = CheckButton.new()
	Localize.bind_render(_control_help_toggle, func() -> String: return Localize.text("在主界面显示操作提示"))
	Localize.bind_render(_control_help_toggle, func() -> String: return Localize.text("显示在右下角即时信息的上方；移动端不显示键盘操作提示"), &"tooltip_text")
	_control_help_toggle.focus_mode = Control.FOCUS_NONE
	_control_help_toggle.clip_text = true
	_control_help_toggle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_control_help_toggle.add_theme_font_size_override("font_size", 15)
	_control_help_toggle.add_theme_color_override("font_color", Color("c2dbce"))
	_control_help_toggle.button_pressed = _show_control_help_enabled()
	_control_help_toggle.toggled.connect(func(on: bool) -> void:
		_set_show_control_help_enabled(on)
		_update_control_help_visibility())
	root.add_child(_control_help_toggle)

	# 按钮插入底栏最右区域的第一行，英雄物品栏紧随其下。
	_info_toggle = Button.new()
	_info_toggle.focus_mode = Control.FOCUS_NONE
	_info_toggle.custom_minimum_size = Vector2(0, 31)
	_info_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_toggle.clip_text = true
	_info_toggle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_info_toggle.add_theme_font_size_override("font_size", 15)
	_info_toggle.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	_info_toggle.add_theme_color_override("font_hover_color", UITheme.PAPER)
	var tsb := UITheme.glass(Color("34605d98"),9,0,Color.TRANSPARENT)
	_info_toggle.add_theme_stylebox_override("normal", tsb)
	var thover := tsb.duplicate()
	thover.bg_color = UITheme.WOOD
	_info_toggle.add_theme_stylebox_override("hover", thover)
	_info_toggle.add_theme_stylebox_override("pressed", thover)
	_info_toggle.pressed.connect(func() -> void: _set_info_expanded(not _info_expanded))
	_info_dock.add_child(_info_toggle)
	_info_dock.move_child(_info_toggle, 0)
	_refresh_info_log()
	_update_info_panel_mode()
	_set_info_expanded(false)


func _set_info_expanded(v: bool) -> void:
	if _info_expanded and not v and _info_new > 0:
		_info_unread = mini(INFO_LOG_CAP, _info_unread + _info_new)
		_info_new = 0
	_info_expanded = v
	if _info_panel != null:
		_info_panel.visible = v
	if v:
		_info_unread = 0
		_info_new = 0
		_refresh_info_log()
		_clear_info_toasts()
		_scroll_info_to_bottom()
	_update_info_toggle()
	_update_control_help_visibility()


func _update_info_toggle() -> void:
	if _info_toggle == null:
		return
	var unread_text := "%d+" % INFO_LOG_CAP if _info_unread >= INFO_LOG_CAP else str(_info_unread)
	var badge := " (%s)" % unread_text if _info_unread > 0 and not _info_expanded else ""
	Localize.bind_render(_info_toggle, func() -> String: return (Localize.text("▼ 收起信息") if _info_expanded else Localize.text("▲ 展开信息")) + badge)
	_info_toggle.tooltip_text = _info_toggle.text


func _update_info_panel_mode() -> void:
	var compact_dock := touch_ui or get_viewport().get_visible_rect().size.x < 1400.0
	var dock_width := TouchHUD.DOCK_WIDTH if touch_ui else (132.0 if compact_dock else 330.0)
	if _info_dock != null:
		_info_dock.custom_minimum_size.x = dock_width
	if _info_dock_reserve != null:
		_info_dock_reserve.custom_minimum_size.x = dock_width
	_update_control_help_visibility()
	_update_info_toggle()
	_layout_info_dock()


## 触屏把最右信息区从底栏 HBox 中取出，单独钉在安全区内；原位置留等宽占位，命令卡不会钻到其下方。
## 部分 Android 机型会在字体/窗口稳定后重排 HBox，直接把信息区挤出屏幕，独立浮层可避开该时序。
func _ensure_touch_info_dock_overlay() -> void:
	if not touch_ui or _info_dock == null or _info_dock.get_parent() == self:
		return
	var old_parent := _info_dock.get_parent() as Control
	if old_parent == null:
		return
	var old_index := _info_dock.get_index()
	_info_dock_reserve = Control.new()
	_info_dock_reserve.name = "InfoDockReserve"
	_info_dock_reserve.custom_minimum_size = Vector2(TouchHUD.DOCK_WIDTH, 0)
	_info_dock_reserve.size_flags_vertical = Control.SIZE_EXPAND_FILL
	old_parent.add_child(_info_dock_reserve)
	old_parent.move_child(_info_dock_reserve, old_index)
	old_parent.remove_child(_info_dock)
	add_child(_info_dock)
	_info_dock.z_index = 20
	_info_dock.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_layout_info_dock()


## 移动端底栏右侧信息按钮/物品栏使用逻辑视口绝对坐标，不依赖厂商晚到的 Container 排版。
func _layout_info_dock() -> void:
	if _info_dock == null or not touch_ui or _info_dock.get_parent() != self:
		return
	_mobile.dock(self, _logical_safe_insets())


func _update_control_help_visibility() -> void:
	var show_help := _show_control_help_enabled()
	if _control_help_toggle != null:
		_control_help_toggle.visible = not touch_ui
		_control_help_toggle.set_pressed_no_signal(show_help)
	_apply_control_help_visibility(show_help)
	# 操作提示是右下方最靠底的一层；开关变化时同步让消息/信息抽屉向上避让。
	if _info_panel != null:
		_layout_info_panel()
	else:
		_layout_control_help_panel()


func _message_margins(right_gap:float)->Vector2:
	var bottom_gap := get_viewport().get_visible_rect().size.y - command_panel_top() + (96.0 if touch_ui else 8.0)
	if not touch_ui and is_instance_valid(_inventory_popup) and _inventory_popup.visible:
		# Both the active toast stack and the help card share this exclusion.
		var dims:=get_viewport().get_visible_rect().size
		if _inventory_popup.position.y>=390.:
			bottom_gap=maxf(bottom_gap,dims.y-_inventory_popup.position.y+8.)
		else:
			right_gap=maxf(right_gap,dims.x-_inventory_popup.position.x+8.)
	return Vector2(right_gap,bottom_gap)


func _layout_control_help_panel() -> void:
	if not is_inside_tree() or _control_help_panel == null:
		return
	var safe := _logical_safe_insets()
	var right_gap := 8.0 + safe.z
	var reserved:=_message_margins(right_gap)
	right_gap=reserved.x
	var bottom_gap:=reserved.y
	var width := 420.0
	if touch_ui:
		var float_right := _touch_float_right()
		if _inventory_popup != null and _inventory_popup.visible:
			float_right = minf(float_right, _inventory_popup.position.x - SKILL_RAIL_AVOID_GAP)
		right_gap = get_viewport().get_visible_rect().size.x - float_right
		width = minf(width, maxf(220.0, float_right - safe.x - 12.0))
	width = _campaign_right_width(get_viewport().get_visible_rect().size.x-right_gap,width)
	# 固定贴右、贴近底栏；消息和展开信息由 _layout_info_panel() 向上避让它。
	var height := maxf(118.0, _control_help_panel.get_combined_minimum_size().y)
	_control_help_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_control_help_panel.offset_right = -right_gap
	_control_help_panel.offset_left = -right_gap - width
	_control_help_panel.offset_bottom = -bottom_gap
	_control_help_panel.offset_top = -bottom_gap - height


## 提示行、计数和动画仍即时更新，连续到达的消息只排一次最终矩形。
func _queue_toast_layout() -> void:
	if _toast_layout_pending:
		return
	_toast_layout_pending = true
	_flush_toast_layout.call_deferred()


func _flush_toast_layout() -> void:
	_toast_layout_pending = false
	_layout_info_panel()


# 战役短笺靠右收窄，避免“+20%”一类尾字单独占去一整行。
# 只在字形、语言或可用栏宽变化后测量。原文和可滚动军报不改行、不截字。
func _story_notice_width(row: Control, offered: float) -> float:
	if offered < 208. or not is_instance_valid(battle) or battle.mission == null:
		return offered
	var label := row.get_node("Text") as Label
	var font := label.get_theme_font("font")
	var px := label.get_theme_font_size("font_size")
	var text := label.text
	if text.is_empty() or text.contains("\n"): return offered
	var margin := row.get_theme_stylebox("panel").get_minimum_size().x + 3.
	var key := [text, font, px, offered, margin]
	if row.get_meta(&"story_wrap", []) == key:
		return float(row.get_meta(&"story_width"))
	var room := offered - margin
	var length := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var width := offered
	if length > room and length < room * 2.6:
		var full := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, room, px).y
		var lines := clampi(roundi(full / font.get_height(px)), 2, 3)
		var snug := maxf(163., ceilf(length / lines + px * 1.3))
		# Make room for the complete last word in every language.
		while snug < room - px:
			if font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, snug, px).y <= full + .5:
				width = minf(offered, ceilf(snug + margin + 3.))
				break
			snug += px
	elif length <= room:
		width = minf(offered, maxf(183., ceilf(length + margin + 4.)))
	row.set_meta(&"story_wrap", key)
	row.set_meta(&"story_width", width)
	return width


func _layout_info_panel() -> void:
	# A restart removes the old scene before its queued toast layouts drain.
	if not is_inside_tree() or _info_panel == null or _info_toggle == null:
		return
	var safe := _logical_safe_insets()
	var right_gap := 12.0 + safe.z
	# 展开面板向上弹出；触屏再多让出一排拇指操作键。
	var reserved:=_message_margins(right_gap)
	right_gap=reserved.x
	var bottom_gap:=reserved.y
	var width := 430.0 if touch_ui else 420.0
	var height := 306.0
	var vp := get_viewport().get_visible_rect().size
	var help_lift := 0.0
	if touch_ui:
		_layout_skill_rail()
		var float_right := _touch_float_right()
		if _inventory_popup != null and _inventory_popup.visible:
			float_right = minf(float_right, _inventory_popup.position.x - SKILL_RAIL_AVOID_GAP)
		right_gap = vp.x - float_right
		width = minf(width, maxf(220.0, float_right - safe.x - 12.0))
	width = _campaign_right_width(vp.x-right_gap,width)
	if _control_help_panel != null and _control_help_panel.visible:
		help_lift = maxf(118.0, _control_help_panel.get_combined_minimum_size().y) + 8.0
	var top := 78.0 + safe.y
	if is_instance_valid(top_label): top = maxf(top,top_label.get_global_rect().end.y+8.0)
	var available := maxf(0.0,vp.y-bottom_gap-help_lift-top)
	height = minf(height,available)
	# The log is scrollable; fixed 390x184 minima used to force it over other UI.
	_info_log.custom_minimum_size.x = 0
	var log_root := _info_scroll.get_parent() as VBoxContainer
	var chrome := _info_panel.get_theme_stylebox("panel").get_minimum_size().y + float(log_root.get_theme_constant("separation"))*2.0
	chrome += log_root.get_child(0).get_combined_minimum_size().y + _control_help_toggle.get_combined_minimum_size().y
	_info_scroll.custom_minimum_size = Vector2(0,maxf(0.0,height-chrome))
	var panel_rect := Rect2(Vector2(vp.x - right_gap - width, vp.y - bottom_gap - help_lift - height),
		Vector2(width, height))
	# 绝对矩形比 BottomRight 锚点更能抵抗 Android 首帧之后的字体/窗口二次排版。
	_info_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_info_panel.position = panel_rect.position
	_info_panel.size = panel_rect.size
	# Keep full strings/history intact. Fit newest previews in the remaining
	# battlefield area; overflowing text uses an ellipsis, never a raw crop.
	if msg_box.get_child_count() == 1:
		width = _story_notice_width(msg_box.get_child(0), width)
	# 新到的战报不应盖住持续时间和翻页键。只把可见消息向上排，
	# 不改变信息面板的尺寸，否则状态栏与信息面板会彼此挤动。
	if _status_panel.is_visible_in_tree():
		var ribbon:=_status_panel.get_global_rect()
		var edge:=vp.x-right_gap
		if ribbon.end.x+7.>edge-width and ribbon.position.x<edge:
			bottom_gap=maxf(bottom_gap,vp.y-ribbon.position.y+9.-help_lift)
			available=maxf(.0,vp.y-bottom_gap-help_lift-top)
	var rows := msg_box.get_children()
	var line_height := 20.0
	if not rows.is_empty():
		var first_label := rows[0].get_node("Text") as Label
		line_height = first_label.get_theme_font("font").get_height(first_label.get_theme_font_size("font_size")) + first_label.get_theme_constant("line_spacing")
	var gap := float(msg_box.get_theme_constant("separation"))
	var visible_count := mini(rows.size(), maxi(0,int((available+gap)/(line_height+12.0+gap))))
	if width < 120.0: visible_count = 0
	var lines := clampi(int(((available-gap*maxi(0,visible_count-1))/maxi(1,visible_count)-12.0)/line_height),1,3)
	for i in range(rows.size()):
		rows[i].visible = i >= rows.size()-visible_count
		var label := rows[i].get_node("Text") as Label
		label.max_lines_visible = lines
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var toast_height := minf(available,maxf(0.0,msg_box.get_combined_minimum_size().y))
	var toast_rect := Rect2(Vector2(vp.x - right_gap - width, vp.y - bottom_gap - help_lift - toast_height),
		Vector2(width, toast_height))
	msg_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	msg_box.position = toast_rect.position
	msg_box.size = toast_rect.size
	_layout_control_help_panel()
	_layout_skill_rail()


func _append_info_message(text: String, quiet_in_full_auto := false, history_only := false) -> void:
	if text == "":
		return
	var follow := _info_expanded and (_info_scroll_pending or _info_is_latest())
	if not _message_log.is_empty() and String(_message_log[-1].get("text", "")) == text:
		_message_log[-1]["count"] = int(_message_log[-1].get("count", 1)) + 1
	else:
		_message_log.append({"text": text, "count": 1})
	if _message_log.size() > INFO_LOG_CAP:
			_message_log.pop_front()
			if _info_expanded and not follow and _info_log.get_child_count() > 0:
				# Keep the same letter in view after the oldest entry rolls off.
				_info_scroll.scroll_vertical = maxi(0,_info_scroll.scroll_vertical - roundi(_info_log.get_child(0).size.y))
	var quiet_observer_message: bool = _is_quiet_ai_observer_message(text) or (quiet_in_full_auto \
		and battle != null and battle.has_method("_full_auto") and bool(battle.call("_full_auto")))
	# 孟州的抬手、命中和绝招常在同一次结算，重复技能名留在完整军报。
	var duel_skill := quiet_in_full_auto and _in_mengzhou()
	if not _info_expanded and not quiet_observer_message and not duel_skill and not history_only:
		var previous_unread := _info_unread
		_info_unread = mini(INFO_LOG_CAP, _info_unread + 1)
		_show_info_toast(text)
		if _info_unread != previous_unread:
			_update_info_toggle()
	if _info_expanded:
		_refresh_info_log()
		if follow:
			_scroll_info_to_bottom()
		else:
			_info_new = mini(INFO_LOG_CAP,_info_new+1)
			_update_info_latest()


## 全托管观战会由多名英雄同时放招；技能名仍写入完整战报，但不再抢占即时提示和未读徽标。
## 波次、科技、建筑、遇袭等带正文的消息保持原显示，不会漏掉需要玩家注意的战况。
func _is_quiet_ai_observer_message(text: String) -> bool:
	if battle == null or not battle.has_method("_full_auto") or not bool(battle.call("_full_auto")):
		return false
	var clean := text.strip_edges()
	if not clean.begins_with("【"):
		return false
	var close := clean.find("】")
	return close == clean.length() - 1 or clean.contains(Localize.text("剩余能量"))


func _in_mengzhou() -> bool:
	return is_instance_valid(battle) and is_instance_valid(battle.get("level")) and battle.level.id() == "level7"


func _show_info_toast(text: String) -> void:
	# 同文案在屏上时只更新计数并重置 3 秒，不重复占行。
	for child in msg_box.get_children():
		if String(child.get_meta("info_text", "")) == text:
			_renew_dispatch(child, text, int(child.get_meta("info_count", 1)) + 1, false)
			_queue_toast_layout()
			return
	var observer: bool = battle != null and battle.has_method("_full_auto") and bool(battle.call("_full_auto"))
	var toast_cap := 2 if observer else 3
	# 在八幕战役只弹最新的即时军令，特别是单挑时不盖住右侧对手。
	# 每封原文和计数仍留在完整军报，驻守、观战和自定义地图保持原来的容量。
	if not observer and is_instance_valid(battle) and is_instance_valid(battle.get("level")) \
			and battle.level.id() in ["level1", "level2", "level3", "level4", "level5", "level6", "level7", "level8"]:
		toast_cap = 1
	while msg_box.get_child_count() > toast_cap:
		_discard_info_toast(msg_box.get_child(0))

	if msg_box.get_child_count() == toast_cap:
		# 同一帧的连发只换信笺内容。保留控件和主题，重置计数、时间和入场动画。
		_renew_dispatch(msg_box.get_child(0), text, 1, true)
	else:
		_arm_info_toast(_make_info_toast(text, 1), true)
	_sync_help_dim_for_toasts()
	_queue_toast_layout()


func _renew_dispatch(row: NoticeInk.Dispatch, text: String, count: int, fresh: bool) -> void:
	row.set_meta("info_text", text)
	row.set_meta("info_count", count)
	if row != msg_box.get_child(-1):
		msg_box.get_child(-1).latest = false
		msg_box.move_child(row, -1)
		row.latest = true
	_bind_dispatch(row.get_node("Text") as Label, text, count)
	_arm_info_toast(row, fresh)


func _bind_dispatch(label: Label, text: String, count: int) -> void:
	var suffix := "  ×%d" % count if count > 1 else ""
	if touch_ui:
		Localize.bind_render(label, func() -> String: return TouchWords.message(Localize.current_text(text), battle) + suffix)
	else:
		Localize.bind_text(label, text, &"text", suffix)


func _make_info_toast(text: String, count: int) -> PanelContainer:
	var row := NoticeInk.Dispatch.new()
	row.set_meta("info_text", text)
	row.set_meta("info_count", count)
	if msg_box.get_child_count() > 0:
		msg_box.get_child(-1).latest = false
	var label := Label.new()
	label.name = "Text"
	_bind_dispatch(label, text, count)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 18 if touch_ui else 16)
	label.add_theme_color_override("font_color", UITheme.PAPER)
	row.add_child(label)
	msg_box.add_child(row)
	msg_box.visible = true
	_layout_skill_rail()
	return row


func _arm_info_toast(row: Control, fade_in: bool, restored_hold := -1.0) -> void:
	var old_tw = row.get_meta("toast_tween") if row.has_meta("toast_tween") else null
	if old_tw is Tween and old_tw.is_valid():
		old_tw.kill()
	# 替换旧信笺时继承透明度。即使同一物理帧收满三条，也不会让三行全灭后重亮。
	var renewed := old_tw is Tween
	row.modulate.a = (maxf(row.modulate.a, .64) if renewed else 0.) if fade_in else 1.
	var tw := create_tween()
	row.set_meta("toast_tween", tw)
	var observer: bool = battle != null and battle.has_method("_full_auto") and bool(battle.call("_full_auto"))
	var hold: float = (1.60 if observer else 2.60) if fade_in else (1.75 if observer else 2.75)
	if restored_hold >= 0.0: hold = restored_hold
	row.set_meta("toast_fade_in", fade_in)
	row.set_meta("toast_hold", hold)
	if fade_in:
		tw.tween_property(row, "modulate:a", 1.0, 0.15)
	tw.tween_interval(hold)
	tw.tween_property(row, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func() -> void: _remove_info_toast(row, false))


func _remove_info_toast(row: Control, kill_tween := true) -> void:
	if row == null or not is_instance_valid(row):
		return
	_discard_info_toast(row, kill_tween)
	_sync_remaining_toasts()


## 换行或清空时，先逐行停止动画并移出控件，整组变更后再同步帮助和技能栏。
func _discard_info_toast(row: Control, kill_tween := true) -> void:
	if kill_tween:
		var tw = row.get_meta("toast_tween") if row.has_meta("toast_tween") else null
		if tw is Tween and tw.is_valid():
			tw.kill()
	if row.get_parent() == msg_box:
		msg_box.remove_child(row)
	row.queue_free()


func _sync_remaining_toasts() -> void:
	if msg_box.get_child_count() > 0:
		msg_box.get_child(-1).latest = true
	msg_box.visible = msg_box.get_child_count() > 0 and not _info_expanded
	_sync_help_dim_for_toasts()
	_layout_skill_rail()
	_queue_toast_layout()


func _clear_info_toasts() -> void:
	for child in msg_box.get_children():
		_discard_info_toast(child)
	_sync_remaining_toasts()


## Toast fade-out is translucent; fully hide keybind help while any toast is on
## screen so the two right-side layers do not read as overlapping ghost text.
func _sync_help_dim_for_toasts() -> void:
	_apply_control_help_visibility(_show_control_help_enabled())


func _apply_control_help_visibility(show_help: bool) -> void:
	if _control_help_panel == null:
		return
	var has_toast := msg_box != null and msg_box.visible and msg_box.get_child_count() > 0
	var visible_help := not touch_ui and show_help and not has_toast and not _info_expanded
	if visible_help and _control_help == null:
		_build_control_help_label()
		if has_meta("_run_hud_prepared"):
			_gate_run_prepared_ui()
	_control_help_panel.visible = visible_help
	_control_help_panel.modulate.a = 0.0 if has_toast else 1.0


func _info_is_latest() -> bool:
	var bar := _info_scroll.get_v_scroll_bar()
	return bar.value + bar.page >= bar.max_value - 2.0


func _update_info_latest() -> void:
	if not _info_expanded:
		return
	var latest := _info_is_latest()
	if latest:
		_info_new = 0
	_info_latest.visible = not latest
	_info_latest.text = ("↓ %d" % _info_new) if _info_new > 0 else "↓"


func _scroll_info_to_bottom() -> void:
	if _info_scroll != null and is_inside_tree():
		_info_scroll_pending = true
		_info_new = 0
		_info_latest.visible = false


func _refresh_info_log() -> void:
	if _info_log == null or not _info_expanded:
		return
	_info_count.text = "%d / %d" % [_message_log.size(), INFO_LOG_CAP]
	var needed := maxi(1, _message_log.size())
	while _info_log.get_child_count() < needed:
		_info_log.add_child(NoticeInk.Entry.new())
	for index in _info_log.get_child_count():
		var entry := _info_log.get_child(index) as NoticeInk.Entry
		entry.visible = index < needed
		if not entry.visible:
			continue
		if _message_log.is_empty():
			entry.render(Localize.text("暂无消息"), false)
			continue
		var row: Dictionary = _message_log[index]
		var count := int(row.get("count", 1))
		var value := Localize.current_text(String(row.get("text", "")))
		if touch_ui:
			value = TouchWords.message(value, battle)
		entry.render(value + ("  ×%d" % count if count > 1 else ""), index == needed - 1)


func _key_help_text() -> String:
	var ck := Settings.command_key_labels()
	var ik := _item_key_labels_compat()
	if is_instance_valid(battle) and battle.outposts and Localize.locale.begins_with("zh"):
		var auto:=Settings.key_label("auto")
		var delegation:="托管关闭" if Settings.auto_micro_level<=0 else "%s 托管选将　Shift+%s 全将"%[auto,auto]
		return "\n".join(PackedStringArray([
			"左键点选 / 框选　双击或 Ctrl 点同类　Shift 增减",
			"右键移动 / 攻击 / 采集 / 维修 / 续建　Alt 右键进驻",
			"Ctrl/Shift+数字编队/追加　%s 切人　Shift 反向　Ctrl+%s 跳兵种"%[Settings.key_label("subgroup"),Settings.next_type_key_label()],
			"%s 攻击移动　%s 只移动　%s 跟随　%s 巡逻　Shift 排队"%[Settings.key_label("amove"),Settings.key_label("move"),Settings.key_label("follow"),Settings.key_label("patrol")],
			"%s 停止　%s 据守　%s 姿态　%s 拆除　%s 找闲工"%[Settings.key_label("stop"),Settings.key_label("hold"),Settings.key_label("stance"),Settings.key_label("demolish"),Settings.key_label("idle_worker")],
			"%s 命令或技能　%s 物品"%["/".join(ck),"/".join(ik)],
			"F1–F8 选英雄　"+delegation,
			"%s 选基地　%s 跳警报或基地　Esc 取消指令 / 清空选择 / 暂停"%[Settings.key_label("base"),Settings.key_label("alert")]
		]))
	var help := Localize.format_text("左键 选取·框选·双击选同类\n右键 移动/攻击/采集/修理/续建/进驻\n%s攻击移动 %s待命 %s据守 %s巡逻 %s切姿态 %s托管\n%s拆除 Shift排队 %s命令 %s切单位\n%s物品\n%s选闲置 Ctrl/Shift+数字编队\n%s回基地 Esc取消/清选/暂停", [
		Settings.key_label("amove"), Settings.key_label("stop"), Settings.key_label("hold"),
		Settings.key_label("patrol"), Settings.key_label("stance"), Settings.key_label("auto"),
		Settings.key_label("demolish"), "/".join(ck), Settings.key_label("subgroup"),
		"/".join(ik), Settings.key_label("idle_worker"), Settings.key_label("base")])
	help+=" · "+Settings.key_label("alert")+" "+Localize.text("警报")
	if Settings.key_for("move") != KEY_NONE:
		help += "\n" + Localize.format_text("%s 只移动　%s 跟随　Shift+%s 上一人　Ctrl+%s 下一兵种", [
			Settings.key_label("move"), Settings.key_label("follow"), Settings.key_label("subgroup"), Settings.next_type_key_label()])
		help += "\n" + Localize.text("Ctrl+左键选同类 · Alt+右键让工人进驻")
	return help


## 安卓内容补丁在 APK 启动后才挂载；旧 APK 的 Settings Autoload 已经实例化，不能假定
## 它拥有后来新增的物品键位和操作提示字段。所有新 SagaHUD 接口都从这里做能力检测，
## 避免 _build_bottom_panel/_build_info_panel 中途报错后留下左上角的半成品面板。
func _item_key_labels_compat() -> Array:
	if Settings.has_method("item_key_labels"):
		var labels = Settings.call("item_key_labels")
		if labels is Array and labels.size() >= 6:
			return labels
	return ["Z", "X", "C", "V", "B", "N"]


func _show_control_help_enabled() -> bool:
	if "show_control_help" in Settings:
		return bool(Settings.get("show_control_help"))
	return _legacy_show_control_help


func _set_show_control_help_enabled(on: bool) -> void:
	if "show_control_help" in Settings:
		Settings.set("show_control_help", on)
		Settings.save()
	else:
		# 旧 APK 没有可持久化字段；本次运行仍保持开关行为，移动端始终会隐藏键盘提示。
		_legacy_show_control_help = on


func _on_language_changed(_locale: String) -> void:
	if not is_instance_valid(top_label):
		return
	_on_keybinds_changed()
	_refresh_panel()
	_refresh_resource_values()
	_update_info_toggle()
	_refresh_info_log()
	if is_instance_valid(battle) and battle.level != null and battle.phase == battle.Phase.FIGHT:
		set_top(battle.level.top_status(battle))
	elif is_instance_valid(battle) and battle.level != null and battle.phase == battle.Phase.INTRO:
		set_top(Localize.format_text("%s · %s", [battle.level.display_title(), battle.level.display_subtitle()], false))
	if is_instance_valid(_intro_root) and _intro_root.visible and not _intro_lines.is_empty():
		_show_intro_line()
	if is_instance_valid(battle):
		for unit in battle.units:
			if is_instance_valid(unit):
				unit.queue_redraw()
	_layout_top_status.call_deferred()
	_layout_info_panel.call_deferred()
	hide_skill_tip(null)
	if touch_ui:
		_refresh_touch_controls()
		_apply_safe_area.call_deferred()


func _refresh_idle_worker_hint() -> void:
	if touch_ui:
		Localize.unbind(_res_idle, &"tooltip_text")
		_res_idle.tooltip_text = ""
	elif DesktopHost.supported:
		Localize.bind_format(_res_idle, "点击或按 %s 逐个定位闲置工人，按住 Shift 可全选", Settings.key_label("idle_worker"), &"tooltip_text", false)
	else:
		Localize.bind_text(_res_idle, "点击轮流选中并定位闲置喽啰（快捷键 .）", &"tooltip_text")


func _on_keybinds_changed() -> void:
	_skill_rail_keys.clear()
	if is_instance_valid(_delete_btn):
		_delete_btn.tooltip_text=Localize.text("拆除选中单位或建筑（%s）")%Settings.key_label("demolish")
	if _field_bar != null:
		for button: FieldOrderButton in _field_bar.get_children():
			button.refresh_label()
	if is_instance_valid(_res_idle):
		_refresh_idle_worker_hint()
	if is_instance_valid(_control_help):
		_control_help.text = _key_help_text()
		_layout_control_help_panel.call_deferred()
	refresh_command()
	refresh_inventory()


func update_selection_panel(sel: Array) -> void:
	# 己方选区为空但正在「查看」敌方单位 → 面板显示该敌信息（命令卡因 active_unit 为空而自动留空=不可操作）
	if sel.is_empty() and battle != null and battle._inspect_unit != null and is_instance_valid(battle._inspect_unit) and battle._inspect_unit.hp > 0.0:
		_sel_ref = [battle._inspect_unit]
	else:
		_sel_ref = sel
	_rebuild_grid()
	_rebuild_command_card()
	_refresh_panel()
	if not touch_ui and _bottom_panel != null and minimap != null:
		# The bottom bar lays out the inventory once at its new height.
		_update_inventory_slots()
	else:
		refresh_inventory()
	_apply_bottom_collapse()
	if touch_ui:
		_refresh_touch_controls()
		_layout_info_dock()
	_status_panel.sync(battle.active_unit() if battle != null else null)
	_refresh_contextual_hint()


## Keep desktop commands, production queues and right-hand controls inside a narrow window.
## Existing buttons, their order, learn hit areas and inventory actions remain.
func _fit_info_name_font(dense: bool, multi := false) -> void:
	if _info_name == null:
		return
	if touch_ui:
		_mobile.name_font(self)
		return
	var chosen_fs := 18 if dense or multi else 22
	var txt := _info_name.text
	if txt != "":
		var max_name_w := _info_name.custom_minimum_size.x
		var nf: Font = _info_name.get_theme_font("font")
		if nf != null and max_name_w > 0.0:
			while chosen_fs > 13 and nf.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, chosen_fs).x > max_name_w - 2.0:
				chosen_fs -= 1
	if _info_name.get_theme_font_size("font_size") != chosen_fs:
		_info_name.add_theme_font_size_override("font_size", chosen_fs)


## 头像只用命令和信息区之间的剩余空间。先换行，必要时缩小图标，极窄时允许竖滚。
func _layout_selection_grid() -> void:
	if not is_instance_valid(_roster) or not is_inside_tree():
		return
	var icons := _sel_grid.get_children().filter(func(c): return not c.is_queued_for_deletion() and is_instance_valid(c.unit))
	_roster.visible = icons.size()>1 and not _bottom_collapsed
	_roster_slot.visible = _roster.visible
	var detail := not _bottom_collapsed and (not touch_ui or not _sel_ref.is_empty())
	_port_holder.visible = detail and not _roster.visible
	_info_box.visible = detail
	if touch_ui:
		_bottom_hint.visible = not detail
	if not _roster.visible:
		return
	# 锁定同一支部队的头像区，切到短命令卡时不重排。长建筑菜单另留队列宽度。
	var gap := _bottom_row.get_theme_constant("separation")
	var insets := _logical_safe_insets()
	var space := get_viewport().get_visible_rect().size.x-20.-insets.x-insets.z-5.*gap
	space -= _minimap_slot.custom_minimum_size.x+_info_box.custom_minimum_size.x+_info_dock.custom_minimum_size.x
	var queue := _queue_bar.get_parent() as Control
	if queue.visible:
		space -= queue.get_combined_minimum_size().x+gap
	var reserve := maxf(404.,_command_scroll.get_combined_minimum_size().x)
	if _deck.active:
		reserve = maxf(0.,_deck.custom_minimum_size.x-_info_box.custom_minimum_size.x-gap)
	var available := clampf(space-reserve,124.,404.)
	var cap := 106.
	var ordinary := 46 if touch_ui else 32
	if icons.size()<=2: ordinary=52 if touch_ui else 38
	var scroll_width := 0.
	var points := []
	var extent := Vector2.ZERO
	var chosen: Control
	# 先排一遍，不让大头像把普通士兵所在的每一列都撑大。
	while true:
		var cursor := Vector2.ZERO
		var height := 0.
		extent = Vector2.ZERO
		points.clear()
		for icon in icons:
			var side := ordinary+12 if icon.unit.is_hero else ordinary
			if cursor.x>0. and cursor.x+side>available-16.-scroll_width:
				cursor.x = 0.
				cursor.y+=height+2.
				height = 0.
			points.append(Rect2(cursor,Vector2.ONE*side))
			cursor.x+=side+2.
			height = maxf(height,side)
			extent.x = maxf(extent.x,cursor.x-2.)
			extent.y = cursor.y+height
		if extent.y<=cap or scroll_width>0.:
			break
		if ordinary>(44 if touch_ui else 28):
			ordinary-=2
		else:
			scroll_width = maxf(12.,_selection_scroll.get_v_scroll_bar().get_combined_minimum_size().x)
	# 英雄排在前，统一每排的底边，使大小头像的血条对齐。
	var row_bottom:={}
	for box:Rect2 in points:
		row_bottom[box.position.y]=maxf(box.end.y,row_bottom.get(box.position.y,.0))
	var active = battle.active_unit() if battle else null
	for i in icons.size():
		var icon: Control = icons[i]
		var cell: Rect2 = points[i]
		cell.position.y=row_bottom[cell.position.y]-cell.size.y
		icon.custom_minimum_size = cell.size
		icon.position = cell.position
		icon.size = cell.size
		if icon.unit==active:
			chosen = icon
		if _roster_active!=0 and (_roster_active==icon.unit.get_instance_id() or icon.unit==active):
			icon.queue_redraw()
	# 有英雄时保留单选的技能起点，避免加入第二人后鼠标落到另一个技能上。
	var min_width := 124. if touch_ui else 96.
	if icons.any(func(icon):return icon.unit.is_hero):min_width=154.
	var w := minf(available,maxf(min_width,extent.x+16.+scroll_width))
	var h := cap+28.
	_roster_slot.custom_minimum_size = Vector2(w,h)
	_roster.position = Vector2.ZERO
	_roster.size = Vector2(w,h)
	_roster_caption.size.y = 21.
	_roster_caption.add_theme_font_size_override("font_size",15 if touch_ui else 14)
	var reflow := _sel_grid.custom_minimum_size!=extent
	_sel_grid.custom_minimum_size = extent
	_sel_grid.size = extent
	var short_row := extent.y<=65.
	var inset := floorf((w-extent.x)*.5) if short_row else 8.
	# 短队列只留编队名与个人血条。标题随头像居中，切人时不挪动指令。
	var top := floorf((h-extent.y+25.)*.5) if short_row else 23.
	_roster_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if short_row else HORIZONTAL_ALIGNMENT_LEFT
	_roster_caption.position = Vector2(8., top-23.)
	_selection_scroll.position = Vector2(inset, top)
	_selection_scroll.size = Vector2(w-inset*2.,extent.y if short_row else h-28.)
	_update_roster_caption()
	if chosen and (reflow or _roster_active!=chosen.unit.get_instance_id()):
		_roster_active = chosen.unit.get_instance_id()
		_reveal_member.call_deferred(weakref(chosen))


func _reveal_member(member: WeakRef) -> void:
	var icon := member.get_ref() as Control
	if is_instance_valid(icon) and not icon.is_queued_for_deletion() and icon.is_visible_in_tree() and is_instance_valid(icon.get("unit")) and icon.get("unit").get_instance_id()==_roster_active:
		_selection_scroll.ensure_control_visible(icon)


func _update_roster_caption() -> void:
	if not is_instance_valid(_roster) or not _roster.visible:
		return
	var ids := {}
	var n := 0
	for u in _sel_ref:
		if not is_instance_valid(u) or u.hp<=0.: continue
		n+=1
		for g in u.group_nums:
			ids[g] = 1+int(ids.get(g,0))
	var common := PackedStringArray()
	var sorted := ids.keys()
	sorted.sort()
	for g in sorted:
		if ids[g]==n and battle.group_size(g)==n: common.append(str(g))
	var id_text := "·".join(common)
	var count_area := _roster.size.x-16.
	var caption := Localize.text("已选")+" "+str(n)
	if not common.is_empty():
		caption = Localize.text("编队")+" "+id_text
		if _roster.size.x>=227.:
			caption = Localize.text("编队")+"  ["+id_text+"]  "+TouchWords.text("order_count")%n
	var font := _roster_caption.get_theme_font("font")
	var font_size := _roster_caption.get_theme_font_size("font_size")
	if font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > count_area:
		caption = ("["+id_text+"]" if not common.is_empty() else "")+"×"+str(n)
		if font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > count_area:
			caption = "×"+str(n)
	if _roster_caption.text!=caption:
		_roster_caption.text = caption
	_roster_caption.size.x = count_area


func _layout_field_orders(actor: SagaUnit, dense: bool) -> void:
	var show_actions := not touch_ui and not _bottom_collapsed and actor != null and not actor.is_building \
		and not actor.is_captive and not actor.is_resource and actor.story_outcome == ""
	_field_bar.visible = show_actions
	if not show_actions: return
	var short := (actor.is_hero and actor.slot_count() > 0) or actor.is_worker
	_field_bar.columns = 6 if short else 3
	for button: FieldOrderButton in _field_bar.get_children():
		button.visible = (not actor.is_worker or button.action in ["move", "stop", "follow"]) \
			and Settings.key_for(button.action) != KEY_NONE
		button.short = short
		if short:
			button.custom_minimum_size = Vector2(40 if dense else 59, 33)
		else:
			button.custom_minimum_size = Vector2(64 if dense else 86, 64)
		button.queue_redraw()


func _layout_desktop_hero() -> void:
	if not is_inside_tree() or _bottom_row == null or _command_scroll == null or _selection_scroll == null:
		return
	var actor = battle.active_unit() if battle != null else null
	var narrow_limit := 1100.0 if _grid_keys.size()>1 or (actor != null and actor.is_hero) else 1150.0
	if _queue_bar.visible: narrow_limit = 1520.0
	var dense: bool = not touch_ui and not _bottom_collapsed and get_viewport().get_visible_rect().size.x < narrow_limit \
		and actor != null
	_desktop_hero_dense = dense
	var compact_bar := not touch_ui and get_viewport().get_visible_rect().size.x < 1600.0
	_bottom_row.add_theme_constant_override("separation", 8 if dense or compact_bar else 16)
	var side := 96.0 if not touch_ui and get_viewport().get_visible_rect().size.x < 1150.0 else 132.0
	_minimap_slot.custom_minimum_size.x = side
	minimap.custom_minimum_size = Vector2.ONE * side
	var safe := _logical_safe_insets()
	minimap.offset_left = roundf(10.0 + safe.x)
	minimap.offset_right = minimap.offset_left + side
	minimap.offset_bottom = -roundf(8.0 + safe.w)
	minimap.offset_top = minimap.offset_bottom - side
	_port_holder.custom_minimum_size = Vector2(76, 76) if dense else Vector2(118, 118)
	if touch_ui:
		_mobile.panel(self, actor, _grid_keys.size() > 1, safe)
		_deck.layout(actor, _grid_keys.size()>1, false, _bottom_row.get_theme_constant("separation"))
		_layout_selection_grid()
		return
	var info_width := 156.0 if dense else (220.0 if compact_bar else 248.0)
	var multi := _grid_keys.size()>1
	if multi and not dense:
		info_width = 212.
	_info_box.custom_minimum_size.x = info_width
	for label in [_info_name, _info_hp, _info_stats]:
		label.custom_minimum_size.x = info_width
	_info_name.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if multi and not touch_ui else Control.SIZE_FILL
	if multi and not touch_ui:
		_info_name.custom_minimum_size.x -= 50.
	# A translated group title must not enlarge the whole command bar. Keep
	# its complete current-unit/count/Tab hint available on hover.
	_info_name.clip_text = not touch_ui
	_info_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if not touch_ui else TextServer.OVERRUN_NO_TRIMMING
	_info_hp.clip_text = dense or multi
	_fit_info_name_font(dense,multi)
	_info_hp.add_theme_font_size_override("font_size", 14 if dense else 16)
	_info_stats.add_theme_font_size_override("font_size", 13 if dense else 14 if multi else 15)
	_info_stats.max_lines_visible = 3 if multi else -1
	_layout_field_orders(actor, dense)
	var has_commands := _field_bar.visible or _skill_bar.get_children().any(func(c): return not c.is_queued_for_deletion())
	_command_scroll.custom_minimum_size = Vector2(258 if actor != null and actor.is_hero else 212, 138) if dense and has_commands else Vector2.ZERO
	_command_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if dense else ScrollContainer.SCROLL_MODE_DISABLED
	var many_tools: bool = multi and actor!=null and actor.is_worker and not touch_ui and _skill_bar.get_children().filter(func(c):return not c.is_queued_for_deletion()).size()>5
	for button in _skill_bar.get_children():
		if button.is_queued_for_deletion():continue
		if button is HeroSlotButton:
			button.desktop_dense = dense
		elif button is CmdButton:
			if not button.has_meta("desktop_wide_compact"):
				button.set_meta("desktop_wide_compact", button.compact)
			button.compact = dense or many_tools or bool(button.get_meta("desktop_wide_compact"))
	if dense:
		_skill_bar.columns = 3
	elif actor != null and actor.is_building and (actor.setup_def.has("produces") or actor.setup_def.has("researches")):
		var count := _skill_bar.get_children().filter(func(c): return not c.is_queued_for_deletion()).size()
		_skill_bar.columns = maxi(1, int(ceil(count / 2.0)))
	else:
		_skill_bar.columns = 99
	var queue_scroll := _queue_bar.get_parent() as ScrollContainer
	queue_scroll.visible = _queue_bar.visible and not _bottom_collapsed
	var narrow_queue := not touch_ui and get_viewport().get_visible_rect().size.x<1850.
	var queue_count: int = actor._train_queue.size() if is_instance_valid(actor) and actor.is_building else 0
	var queue_columns := 2 if dense else 3 if narrow_queue else 8
	var scroll_queue := queue_count>queue_columns and queue_scroll.visible
	queue_scroll.custom_minimum_size = Vector2(65*queue_columns+16,138) if scroll_queue else Vector2.ZERO
	queue_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if scroll_queue else ScrollContainer.SCROLL_MODE_DISABLED
	for child in _queue_bar.get_children():
		if child is GridContainer and not child.is_queued_for_deletion():
			child.columns = queue_columns
	_deck.layout(actor,multi,dense,_bottom_row.get_theme_constant("separation"))
	_layout_selection_grid()


## 无选中时把底部指挥栏收成矮条（小地图+提示），选中后恢复完整高度。
## 触屏始终展开；两种模式走同一恢复路径，避免沿用桌面初始化时的隐藏状态。
func _apply_bottom_collapse() -> void:
	if _bottom_panel == null or minimap == null:
		return
	var show_detail := false
	for u in _sel_ref:
		if is_instance_valid(u) and u.hp > 0.0:
			show_detail = true
			break
	if not show_detail and battle != null and battle._inspect_unit != null \
			and is_instance_valid(battle._inspect_unit) and battle._inspect_unit.hp > 0.0:
		show_detail = true
	var collapsed := not touch_ui and not show_detail
	_bottom_collapsed = collapsed
	_bottom_panel.queue_redraw()
	var h := RTSCamera.PANEL_H_COLLAPSED if collapsed else RTSCamera.PANEL_H_FULL
	RTSCamera.PANEL_H = h
	var safe := _logical_safe_insets()
	_bottom_panel.offset_top = -h - safe.w
	if _port_holder != null:
		_port_holder.visible = not collapsed and _grid_keys.size()<2
	if _info_box != null:
		_info_box.visible = not collapsed
	if _skill_bar != null:
		_skill_bar.visible = not collapsed
	if _queue_bar != null and collapsed:
		_queue_bar.visible = false
	if _sel_grid != null and _sel_grid.get_parent() != null:
		_sel_grid.get_parent().visible = not collapsed
	# On a ready desktop SagaHUD, the inventory owns its visibility and updates
	# the info panel after the final controls are in place.
	var inventory_updates_info := not touch_ui and _inventory_dock != null and _inventory_popup != null
	if _inventory_dock != null and not inventory_updates_info:
		_inventory_dock.visible = not collapsed
	if _bottom_hint != null:
		_bottom_hint.visible = collapsed
	if _bottom_margin != null:
		_bottom_margin.add_theme_constant_override("margin_top", 6 if collapsed else 8)
	if not inventory_updates_info:
		_layout_info_panel()
	_layout_info_dock()
	_layout_inventory()
	_layout_desktop_hero()
	_layout_hero_bar()
	_layout_skill_rail()


## 情境命令卡（按当前活动单位 active_unit / Tab 子组）：英雄→技能槽；工人→建造；生产建筑→训练
func _rebuild_command_card() -> void:
	_rebuild_command_card_for(battle.active_unit() if battle != null else null)


## 在队内用 Tab 切将时沿用相同的按键格。鼠标停在 Q 上也能直接对比两人的 Q。
func _retarget_desktop_skills(au: SagaUnit) -> bool:
	if touch_ui or _sel_ref.size() < 2 or _skill_keys.size() != 4 or _skill_keys[0] != "hero" or _skill_keys[3]:
		return false
	var count := au.slot_count()
	if _skill_bar.get_child_count() != count+1:
		return false
	for i in count:
		var button = _skill_bar.get_child(i)
		if not button is HeroSlotButton or button.is_queued_for_deletion() or button.slot != i:
			return false
	var last = _skill_bar.get_child(count)
	if not last is CmdButton or last.is_queued_for_deletion() or last.spec.get("kind") != "garrison":
		return false
	for i in count:
		var card: HeroSlotButton = _skill_bar.get_child(i)
		card.hero = au
		card._draw_sig = null
		card.queue_redraw()
		if _tip_owner == card:
			card._on_hover_in()
	return true


func _rebuild_command_card_for(au: SagaUnit) -> void:
	var eco: bool = battle != null and battle.economy
	var has_eject: bool = au != null and au.is_building and not au.passengers.is_empty()
	var ej_n: int = au.passengers.size() if has_eject else 0
	var sk := _skill_keys
	var sk_n := sk.size()
	var ej_extra := 2 if has_eject else 0
	# 零分配快速比对：每帧 99% 签名未变，直接跳过 Array 分配与比较。
	if not has_eject or (sk_n >= 2 and sk[sk_n - 2] == "eject" and sk[sk_n - 1] == ej_n):
		var base_n := sk_n - ej_extra
		if au != null and au.is_hero and au.slot_count() > 0:
			if base_n == 4 and sk[0] == "hero" and sk[1] == au.get_instance_id() and sk[2] == au.melee_mode and sk[3] == touch_ui:
				return
		elif _offers_construction_cancel(au):
			if base_n == 2 and sk[0] == "construction" and sk[1] == au.get_instance_id():
				return
		elif au != null and au.is_worker and eco:
			if base_n == 2 and sk[0] == "build" and sk[1] == battle._worker_cat:
				return
		elif au != null and au.is_building and not au.is_constructing and (au.setup_def.has("produces") or au.setup_def.has("researches")) and eco:
			if base_n == 7 and sk[0] == "train" and sk[1] == au.get_instance_id() and sk[2] == au._train_queue.size() \
					and sk[3] == au._research_key and sk[4] == battle._tech_done.size() and sk[5] == battle.current_age and sk[6] == battle._hall_page:
				return
		elif au != null and au.is_building and not au.is_constructing and au.setup_def.has("trades") and eco:
			if base_n == 2 and sk[0] == "trade" and sk[1] == au.get_instance_id():
				return
		elif base_n == 0:
			return
	var sig: Array
	if au != null and au.is_hero and au.slot_count() > 0:
		sig = ["hero", au.get_instance_id(), au.melee_mode, touch_ui]   # 触屏由右轨统一施法/升级
	elif _offers_construction_cancel(au):
		sig = ["construction", au.get_instance_id()]
	elif au != null and au.is_worker and eco:
		sig = ["build", battle._worker_cat]   # 分类页切换 → 重建命令卡
	elif au != null and au.is_building and not au.is_constructing and (au.setup_def.has("produces") or au.setup_def.has("researches")) and eco:
		sig = ["train", au.get_instance_id(), au._train_queue.size(), au._research_key,
			battle._tech_done.size(), battle.current_age, battle._hall_page]   # 生产/研究/时代/翻页变化 → 重建
	elif au != null and au.is_building and not au.is_constructing and au.setup_def.has("trades") and eco:
		sig = ["trade", au.get_instance_id()]
	else:
		sig = []
	# 驻军建筑：签名加上当前驻军数 → 驻军变化时强制重建（出击按钮随之出现/更新）
	if has_eject:
		sig.append("eject")
		sig.append(ej_n)
	if sig == _skill_keys:
		return
	if sig.size() == 4 and sig[0] == "hero" and _retarget_desktop_skills(au):
		_skill_keys = sig
		return
	_skill_keys = sig
	for c in _skill_bar.get_children():
		if c is Control: c.hide()
		c.queue_free()
	for c in _queue_bar.get_children():
		if c is Control: c.hide()
		c.queue_free()
	_queue_bar.visible = false
	_skill_bar.columns = 99   # 默认单排；生产建筑下面会改成多列分两排
	if au == null:
		return
	if au.is_hero and au.slot_count() > 0:
		var hotkeys := Settings.command_key_labels()
		for i in range(0 if touch_ui else au.slot_count()):
			var b := HeroSlotButton.new()
			b.hud = self
			b.hero = au
			b.slot = i
			b.hotkey = hotkeys[i] if i < hotkeys.size() else ""
			_skill_bar.add_child(b)
	elif _offers_construction_cancel(au):
		var cb := CmdButton.new()
		cb.hud = self
		cb.spec = {"kind": "cancel_construction", "label": "取消施工",
			"sub": "全额退还资源", "bld": au}
		_skill_bar.add_child(cb)
	elif au.is_worker and eco:
		var wcat: String = battle._worker_cat
		if wcat == "build" or wcat == "tower":
			for spec in battle.build_menu_cat(wcat):
				var cb := CmdButton.new(); cb.hud = self; cb.spec = spec
				_skill_bar.add_child(cb)
			_add_worker_back()
		elif wcat == "trap":
			for spec in battle.trap_menu():
				var cb := CmdButton.new(); cb.hud = self
				cb.spec = {"kind": "trap", "key": spec["key"], "label": spec["label"],
					"cost_g": spec["cost_g"], "cost_w": spec["cost_w"], "affordable": spec["affordable"],
					"sub": Localize.text("左键选址布置（一次性机关）")}
				_skill_bar.add_child(cb)
			_add_worker_back()
		else:
			# 根页：Q 建筑　W 塔　E 陷阱　R 维修
			for cdef in [{"cat": "build", "label": Localize.text("建筑"), "sub": Localize.text("兵营/民居/仓库/集市/作坊")},
					{"cat": "tower", "label": Localize.text("塔"), "sub": Localize.text("箭楼/霹雳炮/五雷法坛/拒马")},
					{"cat": "trap", "label": Localize.text("陷阱"), "sub": Localize.text("滚木/陷坑/火油（一次性）")}]:
				var cb := CmdButton.new(); cb.hud = self
				cb.spec = {"kind": "cat", "cat": cdef["cat"], "label": cdef["label"],
					"cost_g": 0, "cost_w": 0, "affordable": true, "sub": cdef["sub"]}
				_skill_bar.add_child(cb)
			# 维修键：点亮后再点己方建筑即派工人修。
			var rp := CmdButton.new(); rp.hud = self
			rp.spec = {"kind": "repair", "label": Localize.text("维修"), "cost_g": 0, "cost_w": 0,
				"sub": Localize.text("点亮后点选受损的己方建筑修缮")}
			_skill_bar.add_child(rp)
	elif au.is_building and not au.is_constructing and (au.setup_def.has("produces") or au.setup_def.has("researches")) and eco:
		# 生产建筑：训练/研究按钮更小、分两排（多列）；键盘 Q/W/E/R 仍按 train_menu 顺序派发。
		var prod: Array = []
		for spec in battle.train_menu(au):
			var cb := CmdButton.new(); cb.hud = self; cb.spec = spec; cb.compact = true
			prod.append(cb)
		for spec in battle.research_menu(au):
			var rb := CmdButton.new(); rb.hud = self; rb.spec = spec; rb.compact = true
			prod.append(rb)
		# 有驻军 → 出击键并入这张两排网格(同样紧凑)，免得单独成第三排溢出底栏
		if not au.passengers.is_empty():
			var eb := CmdButton.new(); eb.hud = self; eb.compact = true
			eb.spec = {"kind": "eject", "label": Localize.format_text("出击 (%d)", au.passengers.size()),
				"cost_g": 0, "cost_w": 0, "affordable": true, "sub": Localize.text("驻军全部冲出"), "bld": au}
			prod.append(eb)
		_skill_bar.columns = maxi(1, int(ceil(prod.size() / 2.0)))   # 分两排
		for b in prod:
			_skill_bar.add_child(b)
		# 生产队列专栏（与训练按钮分开，清楚显示在册项；队首=训练中带进度，点击撤单退资源）
		_rebuild_queue_bar(au)
	elif au.is_building and not au.is_constructing and au.setup_def.has("trades") and eco:
		for spec in battle.trade_menu(au):
			var tb := CmdButton.new()
			tb.hud = self
			tb.spec = spec
			_skill_bar.add_child(tb)
	# 英雄「驻扎」键：取代右键自动驻扎——点亮后左键点己方箭楼/聚义厅即进驻
	if au.is_hero:
		var gb := CmdButton.new()
		gb.hud = self
		gb.spec = {"kind": "garrison", "label": Localize.text("驻扎"), "cost_g": 0, "cost_w": 0,
			"affordable": true, "sub": Localize.text("左键点选箭楼或忠义堂进驻" if battle.outposts else "点亮后左键点选箭楼/聚义厅进驻")}
		_skill_bar.add_child(gb)
	# 出击按钮：有驻军的非生产建筑（如箭楼）显示在此（生产建筑的出击键已并入上面的两排网格）
	if au.is_building and not au.passengers.is_empty() \
			and not (au.setup_def.has("produces") or au.setup_def.has("researches")):
		var eb := CmdButton.new()
		eb.hud = self
		eb.spec = {"kind": "eject", "label": Localize.format_text("出击 (%d)", au.passengers.size()),
			"cost_g": 0, "cost_w": 0, "affordable": true, "sub": Localize.text("驻军全部冲出"), "bld": au}
		_skill_bar.add_child(eb)
	call_deferred("_layout_desktop_hero")


func _offers_construction_cancel(au: SagaUnit) -> bool:
	return (touch_ui or DesktopHost.supported) and is_instance_valid(au) and au.is_building \
		and au.is_constructing and au.faction == SagaUnit.FACTION_LIANG


## 喽啰分类子页的「返回」键（也可 Esc/右键返回）。
func _add_worker_back() -> void:
	var bb := CmdButton.new()
	bb.hud = self
	bb.spec = {"kind": "back", "label": Localize.text("返回"), "cost_g": 0, "cost_w": 0,
		"affordable": true, "sub": Localize.text("回上一层（Esc / 右键也可）")}
	_skill_bar.add_child(bb)


## 生产队列专栏：标题「生产队列 N」+ 紧凑小图标网格（队首=训练中带剩余秒数，点击撤单退资源）。
## 空队列则隐藏。与训练按钮分开摆放，使在册项一目了然、便于逐项取消。
func _rebuild_queue_bar(bld) -> void:
	if not is_instance_valid(bld) or bld._train_queue.is_empty():
		_queue_bar.visible = false
		return
	_queue_bar.visible = true
	var title := Label.new()
	title.text = Localize.format_text("生产队列  %d", bld._train_queue.size())
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	_queue_bar.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 8   # 队列过长时自动换行，不再挤成一长条
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	_queue_bar.add_child(grid)
	for qi in range(bld._train_queue.size()):
		var qkey: String = bld._train_queue[qi]
		var qb := CmdButton.new()
		qb.hud = self
		qb.compact = true
		qb.spec = {"kind": "cancel_train", "key": qkey, "bld": bld, "index": qi,
			"label": String(battle._defs.get(qkey, {}).get("name", qkey)),
			"cost_g": 0, "cost_w": 0, "sub": Localize.text("左键点击 = 取消该项生产（资源退还）")}
		grid.add_child(qb)


## 科技研究改变菜单后强制重建命令卡
func refresh_command() -> void:
	_skill_keys = []
	if not _sel_ref.is_empty():
		_rebuild_command_card()


func _on_skill_clicked(hero) -> void:
	if battle != null and is_instance_valid(hero):
		battle.cast_ability(hero, 0, true)


## 选区成员变化时重建图标网格（成员不变只刷新血条由图标自身完成）
func _rebuild_grid() -> void:
	var alive: Array = _sel_ref.filter(func(u) -> bool: return is_instance_valid(u) and u.hp > 0.0)
	var keys: Array = alive.map(func(u) -> int: return u.get_instance_id())
	if keys == _grid_keys:
		return
	_grid_keys = keys
	_roster_active = 0
	_member_id = 0
	_selection_scroll.scroll_vertical = 0
	for c in _sel_grid.get_children():
		if c is Control: c.hide()
		c.queue_free()
	if alive.size()<2:
		_roster.hide()
		_place_order_hint()
		return
	for u in alive:
		var icon := UnitIcon.new()
		icon.unit = u
		icon.members = [u]
		icon.count = 1
		icon.hud = self
		_sel_grid.add_child(icon)
	call_deferred("_layout_desktop_hero")


func _on_member_tap(u: SagaUnit, pixel: Vector2) -> void:
	# Some Android backends never flag double_click on emulated mouse
	# buttons. Compare two complete taps on the same live member instead.
	if not is_instance_valid(u) or not is_instance_valid(battle) or not battle.selection.has(u):
		_member_id = 0
		return
	var now := Time.get_ticks_msec()
	var id := u.get_instance_id()
	var double := _member_id == id and now - _member_release_ms < 360 and _member_pixel.distance_to(pixel) < 56.0
	_member_id = 0 if double else id
	_member_release_ms = now
	_member_pixel = pixel
	_on_icon_clicked(u, false, false, double)


func _on_icon_clicked(u, additive: bool, same_type := false, double := false) -> void:
	if battle != null and is_instance_valid(u):
		if same_type:
			battle.select_same_in_selection(u)
		elif additive:
			battle.select_single(u,true)
		elif double:
			battle.select_single(u,false)
		else:
			battle.activate_member(u)


func _refresh_panel() -> void:
	_update_roster_caption()
	var alive: Array = _sel_ref.filter(func(u) -> bool: return is_instance_valid(u) and u.hp > 0.0)
	# 拆除按钮：选区里有己方非资源单位/建筑时才显示（触屏隐藏小✕——操作栏已有大「拆」键）
	if _delete_btn != null:
		_delete_btn.tooltip_text=Localize.text("拆除选中单位或建筑（%s）")%Settings.key_label("demolish")
		_delete_btn.visible = not touch_ui and alive.any(func(u) -> bool:
			return u.faction == SagaUnit.FACTION_LIANG and not u.is_resource)
	if alive.is_empty():
		_info_name.text = ""
		_info_name.tooltip_text = ""
		_info_hp.text = ""
		_info_stats.text = ""
		if _port_tex.visible:
			_port_tex.visible = false
			_port_holder.queue_redraw()
		_port_char.text = ""
		return
	var prim: SagaUnit = battle.active_unit() if battle != null else null
	if prim == null or not is_instance_valid(prim):
		prim = alive[0]
		for u in alive:
			if u.is_hero:
				prim = u
				break
	_show_control_line(prim)
	var ptex: Texture2D = prim.ui_portrait_texture()
	_port_char.visible = ptex==null
	if _port_tex.texture!=ptex or _port_tex.visible!=(ptex!=null):
		_port_tex.texture = ptex
		_port_holder.queue_redraw()
	if ptex != null:
		_port_tex.visible = true
	else:
		_port_tex.visible = false
		_port_char.text = Localize.text(prim.display_name).substr(0, 1)
	var multi := alive.size() > 1
	_port_frame.visible = multi          # 多选时点亮金框，标出面板这位即活动单位
	var title := Localize.text(prim.display_name)
	if prim.is_hero and prim._hero_leveled:
		title += "  Lv%d" % prim.hero_level
	if multi:
		_info_name.tooltip_text = "" if touch_ui else "%s   %d/%d"%[title,alive.find(prim)+1,alive.size()]
	else:
		_info_name.tooltip_text = title
	_info_name.text = title
	_fit_info_name_font(_desktop_hero_dense, multi)
	var fraction := clampf(prim.hp/maxf(1.,prim.max_hp),0.,1.)
	if not is_equal_approx(fraction,_active_fraction):
		_active_fraction = fraction
		_info_hp.add_theme_color_override("font_color",UITheme.health_color(fraction))
		_bottom_panel.queue_redraw()
	_info_hp.text = Localize.format_text("生命  %d / %d", [ceili(prim.hp), ceili(prim.max_hp)])
	if prim.is_building:
		if prim.is_constructing:
			var pct: int = int(prim.build_progress / maxf(prim.build_time, 0.1) * 100.0)
			if multi:
				_info_hp.text = "%d / %d   ·   %d%%" % [ceili(prim.hp),ceili(prim.max_hp),pct]
			else:
				_info_hp.text = Localize.format_text("施工  %d%%   （生命 %d / %d）", [pct, ceili(prim.hp), ceili(prim.max_hp)])
			var hint := ""
			if prim.faction == SagaUnit.FACTION_LIANG:
				hint = "选中工人后右键续建" if _offers_construction_cancel(prim) else "右键工地续建 · 空选取消退资源"
				if touch_ui:
					hint = TouchWords.text("site")
			Localize.bind_text(_info_stats, hint)
		elif prim.setup_def.has("produces") and prim.faction == SagaUnit.FACTION_GUAN:
			Localize.unbind(_info_stats)
			_info_stats.text = ""
		elif prim.setup_def.has("produces"):
			var q: int = prim._train_queue.size()
			var producers: Array[SagaUnit] = []
			if multi and not touch_ui and DesktopHost.supported:
				producers = battle._selected_producers_for(prim)
			if touch_ui and not prim.production_blocked:
				var rally := TouchWords.text("water" if bool(prim.setup_def.get("requires_shore",false)) else "rally")
				var queue_time := Localize.format_text("生产队列  %d", q) + " · " + str(ceili(prim._train_t)) + "s\n" if q > 0 else ""
				_info_stats.text = queue_time + rally
			elif producers.size() > 1:
				var queued := 0
				for producer in producers:
					queued += producer._train_queue.size()
				_info_stats.text = Localize.format_text("%d 座同类建筑 · 已排队 %d 名", [producers.size(), queued])
			elif q > 0:
				_info_stats.text = Localize.format_text("队列 %d · %s，请清开出口", [q,prim.production_wait_label()]) if prim.production_blocked else Localize.format_text("队列 %d · 剩 %d 秒 · 右键设集结点", [q, int(ceil(prim._train_t))])
			else:
				_info_stats.text = Localize.text("右键水面设集结点 · 留出下水口") if bool(prim.setup_def.get("requires_shore",false)) else Localize.text("右键设集结点 · 资源上=自动采")
		elif prim.fortification_regular_damage_mult() < 1.0:
			# 城防倍率读取实际结算入口，敌方查看与己方选中共用；箭楼仍展示攻击和射程。
			Localize.unbind(_info_stats)
			_info_stats.text = Localize.format_text("攻 %d  防 %d  射程 %d", [int(round(prim.atk * prim.buff_atk)), _eff_def(prim), int(prim.atk_range)]) if prim.atk > 0.0 else Localize.format_text("城防 · 防 %d", _eff_def(prim))
			_info_stats.text += "\n" + Localize.format_text("武器/技能承伤%d%%；撞车/投石车豁免", int(round(prim.fortification_regular_damage_mult() * 100.0)))
		elif prim.atk > 0.0:
			_info_stats.text = Localize.format_text("箭楼 · 攻 %d  射程 %d  自动御敌", [int(prim.atk), int(prim.atk_range)])
		else:
			Localize.bind_render(_info_stats, func() -> String: return Localize.text("守住此处，便是守住梁山"))
		if prim.garrison_cap > 0 and not prim.is_constructing:
			var joiner:="\n" if battle.outposts and "\n" not in _info_stats.text else " · "
			_info_stats.text += joiner+Localize.format_text("驻军 %d/%d", [prim.passengers.size(), prim.garrison_cap])
	elif prim.is_hero and prim._hero_leveled:
		# 攻显示「有效攻击」= atk×buff_atk（含科技/光环加成）；否则研究攻击科技后数字不变，看着像没生效
		# 防显示「有效防御」= defense − 削甲(_def_down)；每点防约减 5% 普攻伤害
		if battle.outposts or multi:
			# The HP row already includes maximum life. Keep growth on its
			# own line, so narrow command bars never split the level label.
			var stats:=Localize.format_text("攻 %d  防 %d   %s",[int(round(prim.atk*prim.buff_atk)),_eff_def(prim),_stance_tag(prim)])
			if prim.hero_level>=SagaUnit.HERO_MAX_LEVEL:
				stats+="\n"+Localize.format_text("已满级    技能点 %d",prim.skill_points)
			else:
				stats+="\n"+Localize.format_text("经验 %d/%d    技能点 %d",[int(prim.hero_xp),int(prim.xp_to_next()),prim.skill_points])
			_info_stats.text=stats
		else:
			_info_stats.text = Localize.format_text("攻 %d  防 %d  生命 %d  ｜ 经验 %d/%d  技能点 %d  ｜ %s", [
				int(round(prim.atk * prim.buff_atk)), _eff_def(prim), int(prim.max_hp), int(prim.hero_xp), int(prim.xp_to_next()), prim.skill_points, _stance_tag(prim)])
	elif prim.is_worker:
		_info_stats.text = _worker_status_text(prim)
	else:
		_info_stats.text = Localize.format_text("攻 %d    防 %d    射程 %d    移速 %d", [
			int(round(prim.atk * prim.buff_atk)), _eff_def(prim), int(prim.atk_range), int(prim.base_speed)])
		if multi:
			_info_stats.text = _info_stats.text.replace("    ","  ")
		_info_stats.text += "\n" + _stance_tag(prim)
	# Optional chapter feedback uses the same predicate as combat. Other modes
	# retain their normal panel; inspecting an enemy never creates an order.
	if battle != null and battle.level != null and battle.level.has_method("unit_tactical_hint"):
		var tactical: String = battle.level.unit_tactical_hint(battle, prim)
		if not tactical.is_empty():
			Localize.unbind(_info_stats)
			_info_stats.text = tactical if _info_stats.text.is_empty() else _info_stats.text + "\n" + tactical

	if multi:
		_deck.refresh(prim)
		if _deck.active and _deck.facts.visible and not prim.is_hero and not prim.is_worker:
			var state := _stance_tag(prim)
			if _info_stats.text.get_slice_count("\n")>2:
				state+="\n"+_info_stats.text.get_slice("\n",2)
			_info_stats.text=state
		elif _deck.active and _deck.facts.visible and prim.is_hero and _info_stats.text.contains("\n"):
			_info_stats.text=_stance_tag(prim)+"\n"+_info_stats.text.substr(_info_stats.text.find("\n")+1)
	_info_stats.tooltip_text = _info_stats.text if multi and not touch_ui else ""


## 有效防御值（含双戒刀削甲 _def_down）；每点防约减 5% 普攻伤害。
func _eff_def(u) -> int:
	return int(round(maxf(0.0, u.defense - u._def_down)))


func _worker_status_text(u: SagaUnit) -> String:
	var job := Localize.text("闲置")
	match u._state:
		SagaUnit.ST_MOVE: job = Localize.text("移动中")
		SagaUnit.ST_AMOVE, SagaUnit.ST_CHASE: job = Localize.text("战斗中")
		SagaUnit.ST_GATHER: job = Localize.text("采集中")
		SagaUnit.ST_RETURN: job = Localize.text("运回资源")
		SagaUnit.ST_BUILD: job = Localize.text("建造中")
		SagaUnit.ST_REPAIR: job = Localize.text("修理中")
		SagaUnit.ST_GARRISON: job = Localize.text("进驻中")
		SagaUnit.ST_FOLLOW: job = Localize.text("跟随")
	var kind := Localize.text("金") if u._carry_kind == "gold" else Localize.text("木")
	var carry := Localize.format_text("携带 %s %d/%d", [kind, int(u._carry_amt), int(SagaUnit.GATHER_CAP)]) if u._carry_amt > 0.0 else Localize.text("未携带资源")
	return "%s · %s" % [job, carry]


func _hero_skill_state(hero: SagaUnit, slot: int) -> Dictionary:
	if battle == null or not is_instance_valid(hero):
		return {"state": "dead", "label": Localize.text("阵亡")}
	if battle.has_method("hero_command_state"):
		return battle.call("hero_command_state", hero, slot)
	if hero._stun_t > 0.0:
		return {"state": "controlled", "label": Localize.text("眩晕")}
	if hero._silence_t > 0.0:
		return {"state": "controlled", "label": Localize.text("沉默")}
	if battle.is_cast_pending(hero, slot):
		return {"state": "casting", "label": Localize.text("施法中")}
	if battle._ability_caster == hero and battle._ability_slot == slot and battle._ability_armed != "":
		return {"state": "aiming", "label": Localize.text("瞄准中")}
	return {"state": "ready", "label": ""}


func _stance_tag(u) -> String:
	if touch_ui:
		match u.stance:
			SagaUnit.STANCE_DEFEND: return Localize.text("姿态 守备")
			SagaUnit.STANCE_HOLD: return Localize.text("姿态 据守")
			SagaUnit.STANCE_PASSIVE: return Localize.text("姿态 避战")
			_: return Localize.text("姿态 进攻")
	var key := Settings.key_label("stance")
	match u.stance:
		SagaUnit.STANCE_DEFEND: return Localize.format_text("姿态 守备(%s)", key)
		SagaUnit.STANCE_HOLD: return Localize.format_text("姿态 据守(%s)", key)
		SagaUnit.STANCE_PASSIVE: return Localize.format_text("姿态 避战(%s)", key)
		_: return Localize.format_text("姿态 进攻(%s)", key)


func _style_label(l: Label, size: int) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 5)


## FPS 显示：桌面贴右上角；触屏移到右上角「☰ 菜单」键左侧。逐 0.25s 在 _process 里刷新。
func _build_fps_label() -> void:
	_fps_label = NoticeInk.Meter.new()
	_fps_label.z_index = 250
	add_child(_fps_label)
	_position_fps()


## FPS 与触屏菜单同排；军情/资源条从它的左缘计算可用宽度。
func _position_fps() -> void:
	if _fps_label == null:
		return
	_fps_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	if touch_ui:
		var safe := _logical_safe_insets()
		_fps_label.add_theme_font_size_override("font_size", 16)
		var vp := get_viewport().get_visible_rect().size
		var menu_size := Vector2(104, 52)
		if _menu_btn != null:
			menu_size = _menu_btn.size.max(_menu_btn.get_combined_minimum_size())
		var label_size := _fps_label.get_combined_minimum_size().max(Vector2(74, 24))
		_fps_label.size = label_size
		_fps_label.position = Vector2(vp.x - safe.z - 12.0 - menu_size.x - 8.0 - label_size.x,
			10.0 + safe.y + (menu_size.y - label_size.y) * 0.5)
	else:
		var inset := _logical_safe_insets()
		var corner := get_viewport().get_visible_rect().size.x - inset.z - 14.0
		_fps_label.size = _fps_label.get_combined_minimum_size()
		_fps_label.position = Vector2(corner - _fps_label.size.x, 12.0 + inset.y)


func _build_intro() -> void:
	_intro_root = ColorRect.new()
	_intro_root.color = Color("041b2170")
	_intro_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_intro_root.visible = false
	add_child(_intro_root)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_root.add_child(cc)

	var panel := PanelContainer.new()
	var paper := UITheme.glass(Color("102c30f6"),21,18,Color("a2c9b85c"))
	paper.set_content_margin_all(15.)
	panel.add_theme_stylebox_override("panel",paper)
	cc.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	margin.add_child(hbox)

	var port_holder := Control.new()
	port_holder.custom_minimum_size = Vector2(146,146)
	port_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	port_holder.draw.connect(_draw_story_portrait.bind(port_holder))
	hbox.add_child(port_holder)
	_intro_port_fallback = ColorRect.new()
	_intro_port_fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	port_holder.add_child(_intro_port_fallback)
	_intro_port_char = Label.new()
	_intro_port_char.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_port_char.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_port_char.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_intro_port_char.add_theme_font_size_override("font_size", 52)
	_intro_port_char.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	_intro_port_fallback.add_child(_intro_port_char)
	_intro_port_tex = TextureRect.new()
	_intro_port_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_port_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_intro_port_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_intro_port_tex.self_modulate = Color.TRANSPARENT
	port_holder.add_child(_intro_port_tex)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	hbox.add_child(vbox)

	_intro_name = Label.new()
	_intro_name.add_theme_font_size_override("font_size", 28)
	vbox.add_child(_intro_name)

	_intro_text = Label.new()
	_intro_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_text.custom_minimum_size = Vector2(650,96)
	_intro_text.add_theme_font_size_override("font_size",21)
	_intro_text.add_theme_constant_override("line_spacing",5)
	vbox.add_child(_intro_text)

	var btn := Button.new()
	Localize.bind_render(btn, func() -> String: return Localize.text("继续 ▸"))
	btn.custom_minimum_size = Vector2(178,48)
	UITheme.action_style(btn,true)
	btn.add_theme_font_size_override("font_size", 18)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	btn.pressed.connect(_advance_intro)
	vbox.add_child(btn)
	_intro_btn = btn


func _update_intro_skip_button() -> void:
	var available: bool = (DesktopHost.supported or touch_ui) and _intro_lines.size() > 1 \
		and battle != null and battle._official_context.get("mode", "") == "campaign"
	if available and _intro_skip_btn == null:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_END
		row.add_theme_constant_override("separation", 10)
		_intro_btn.get_parent().add_child(row)
		_intro_skip_btn = Button.new()
		Localize.bind_text(_intro_skip_btn, "跳过对话")
		_intro_skip_btn.add_theme_font_size_override("font_size", 18)
		_intro_skip_btn.pressed.connect(_advance_intro.bind(true))
		row.add_child(_intro_skip_btn)
		_intro_btn.reparent(row, false)
		Localize.bind_render(_intro_btn, func() -> String: return Localize.text("继续 ▸"))
	if _intro_skip_btn != null:
		_intro_skip_btn.visible = available
		if touch_ui:
			_intro_skip_btn.custom_minimum_size = Vector2(164, 62)
			UITheme.action_style(_intro_skip_btn)


func _build_end() -> void:
	_end_root = ColorRect.new()
	_end_root.color = Color("031a20a1")
	_end_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_root.mouse_filter = Control.MOUSE_FILTER_STOP
	# Mission panels are attached to the SagaHUD after it is built. Keep settlement
	# above those late children so objectives and notifications cannot cover it.
	_end_root.z_index = 300
	_end_root.visible = false
	add_child(_end_root)


## Settlement was applied once to the in-memory ledger. Keep the battle
## report readable and let the user repair the disk and retry just the write.
func hold_defense_result(save_result:Callable)->void:
	_ensure_end_controls()
	var menu:=_end_next.get_parent() as HBoxContainer
	var box:=menu.get_parent()
	if box.get_node_or_null("PendingResult"):return
	menu.hide()
	var panel:=HBoxContainer.new()
	panel.name="PendingResult"
	panel.alignment=BoxContainer.ALIGNMENT_CENTER
	panel.add_theme_constant_override("separation",16)
	box.add_child(panel)
	box.move_child(panel,menu.get_index())
	var warning:=Label.new()
	warning.name="Note"
	warning.custom_minimum_size=Vector2(512,50)
	warning.add_theme_font_size_override("font_size",17)
	warning.add_theme_color_override("font_color",Color("ffbf87"))
	warning.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	warning.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	Localize.bind_text(warning,"战绩尚未写入磁盘，请检查剩余空间和目录权限。")
	panel.add_child(warning)
	var retry:=Button.new()
	retry.name="RetryTerminal"
	retry.custom_minimum_size=Vector2(165,45)
	Localize.bind_text(retry,"重试结算")
	UITheme.action_style(retry,true)
	panel.add_child(retry)
	var later:=Button.new()
	later.name="KeepInMemory"
	later.custom_minimum_size=Vector2(165,45)
	Localize.bind_text(later,"暂不保存")
	UITheme.action_style(later)
	panel.add_child(later)
	later.pressed.connect(func()->void:
		menu.show()
		later.hide()
		Localize.bind_text(warning,"本局战绩只留在内存里，退出游戏可能丢失。"))
	retry.pressed.connect(func()->void:
		if not save_result.is_valid() or not save_result.call():
			Localize.bind_text(warning,"仍未能保存战绩，检查磁盘后可再次重试。")
			Sfx.play("cant")
			return
		menu.show()
		panel.hide()
		panel.queue_free()
		Sfx.play("click"))
	retry.grab_focus.call_deferred()


## Called on the main thread while the terminal record is being verified.
## show_end remains the only place that makes the result visible.
func prepare_defense_report() -> void:
	if not is_instance_valid(_end_root) or _end_root.visible:
		return
	_ensure_end_controls()
	if not touch_ui and is_instance_valid(_desktop_report):
		_desktop_report.prepare_defense(battle)

func _ensure_end_controls() -> void:
	if _end_title != null:
		return
	var cc := MarginContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.offset_left = 60; cc.offset_right = -60
	cc.offset_top = 20; cc.offset_bottom = -20
	_end_root.add_child(cc)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 21)
	vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vbox.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.custom_minimum_size = Vector2(962,236)
	if touch_ui:
		vbox.draw.connect(UITheme.sheet.bind(vbox,37.))
	else:
		vbox.draw.connect(DesktopInk.sheet.bind(vbox,28.,false))
		vbox.add_theme_constant_override("separation",14)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(vbox)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 52)
	vbox.add_child(_end_title)

	_end_sub = Label.new()
	_end_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_sub.add_theme_font_size_override("font_size", 20)
	vbox.add_child(_end_sub)

	# 各路好汉战绩：逐将列出总战绩、主动技能及显式统计的伤害型被动；英雄多时固定高度滚动。
	_end_tally_scroll = ScrollContainer.new()
	_end_tally_scroll.custom_minimum_size = Vector2(920, 160)
	_end_tally_scroll.add_theme_stylebox_override("panel",UITheme.panel_style(Color("1d4041"),Color.TRANSPARENT,0,12))
	_end_tally_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_end_tally_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_tally_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if not touch_ui:
		_desktop_report=DesktopReport.new()
		vbox.add_child(_desktop_report)
		_desktop_report.setup(_end_tally_scroll)
		_desktop_report.hide()
		_end_tally_scroll.add_theme_stylebox_override("panel",DesktopInk.box(Color("193a3b")))
	vbox.add_child(_end_tally_scroll)

	_end_tally = Label.new()
	_end_tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_end_tally.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_tally.custom_minimum_size = Vector2(880, 0)
	_end_tally.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_tally.add_theme_font_size_override("font_size", 18)
	_end_tally.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	if not touch_ui:
		_end_tally.add_theme_color_override("font_color",DesktopInk.PAPER)
		_end_tally.add_theme_font_size_override("font_size",17)
		_end_tally.add_theme_constant_override("line_spacing",4)
	_end_tally_scroll.add_child(_end_tally)

	var replay:=Button.new()
	replay.name="ReplayEpilogue"
	UITheme.action_style(replay)
	replay.custom_minimum_size=Vector2(212,62) if touch_ui else Vector2(196,38)
	if touch_ui:replay.add_theme_font_size_override("font_size",20)
	replay.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	replay.hide()
	Localize.bind_text(replay,"重看尾声")
	replay.pressed.connect(func():
		var outcome:String=replay.get_meta("outcome","")
		_show_epilogue(outcome,replay))
	vbox.add_child(replay)

	var row := HBoxContainer.new()
	row.name = "EndActions"
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(row)

	_end_next = Button.new()
	Localize.bind_render(_end_next, func() -> String: return Localize.text("下一关 ▸"))
	_end_next.add_theme_font_size_override("font_size", 20)
	_end_next.pressed.connect(func() -> void: battle.next_campaign_chapter())
	row.add_child(_end_next)

	var rbtn := Button.new()
	rbtn.name = "RetryChapter"
	Localize.bind_render(rbtn, func() -> String: return Localize.text("重打本关"))
	rbtn.add_theme_font_size_override("font_size", 20)
	rbtn.pressed.connect(func() -> void: restart.emit())
	row.add_child(rbtn)

	var lbtn := Button.new()
	lbtn.name = "LowerDifficultyRetry"
	lbtn.add_theme_font_size_override("font_size", 20)
	lbtn.visible = false
	lbtn.pressed.connect(func() -> void:
		var lower := Campaign.lower_campaign_difficulty(Campaign.campaign_difficulty)
		if lower != "":
			Campaign.campaign_difficulty = lower
			# Commit the new difficulty after the first loading frame.
			Campaign.save_prefs(DesktopHost.supported and DisplayServer.get_name() != "headless")
			restart.emit())
	row.add_child(lbtn)

	var adjust := Button.new()
	adjust.name = "AdjustSupport"
	Localize.bind_text(adjust, "调整支援")
	adjust.add_theme_font_size_override("font_size", 17)
	adjust.hide()
	adjust.pressed.connect(func() -> void:
		if battle != null and battle._official_context.get("mode") == "campaign":
			battle._begin_campaign_reentry(String(battle.level.id()), true))
	row.add_child(adjust)

	if battle != null and battle.level.id() in ["skirmish","custom_defense"]:
		Localize.bind_text(rbtn, "原阵再战")
		Localize.bind_text(rbtn,"保留上局配置与随机种子，从开局重新挑战",&"tooltip_text")
		var choose := Button.new()
		choose.name="DefenseOptions"
		Localize.bind_text(choose,"调整驻守")
		choose.pressed.connect(battle.defense_options)
		row.add_child(choose)

	var mbtn := Button.new()
	Localize.bind_render(mbtn, func() -> String:
		var is_campaign: bool = battle != null and battle._official_context.get("mode") == "campaign"
		if _studio_test():return Localize.text("返回编辑器")
		if _training_run():return Localize.text("结束演武")
		return Localize.text("战役地图" if is_campaign else "返回主菜单"))
	mbtn.add_theme_font_size_override("font_size", 20)
	mbtn.pressed.connect(func() -> void:
		if battle != null and battle._official_context.get("mode") == "campaign":
			Campaign.set_meta(&"open_story_map_on_menu", true)
		to_menu.emit())
	row.add_child(mbtn)
	for button: Button in row.get_children():
		UITheme.action_style(button,button==_end_next)
		button.custom_minimum_size = Vector2(168,62) if touch_ui else Vector2(124,49)
		button.add_theme_font_size_override("font_size",17 if Localize.is_wide_locale() else 19)
	_refresh_pc_feedback_entries()


func _refresh_pc_feedback_entries() -> void:
	if not _pc_campaign_feedback_available():
		return
	if _pause_options != null and not _pause_options.has_node("CopyBattleFeedback"):
		_pause_options.add_theme_constant_override("separation", 10)
		_add_feedback_button(_pause_options, false)
	if _end_title != null:
		var actions := _end_root.find_child("EndActions", true, false) as Container
		if not actions.has_node("CopyBattleFeedback"):
			_add_feedback_button(actions, true)


func _pc_campaign_feedback_available() -> bool:
	return not touch_ui and DesktopHost.supported and battle != null and battle._official_context.get("mode") == "campaign"


func _add_feedback_button(container: Container, debrief: bool) -> void:
	var button := Button.new()
	button.name = "CopyBattleFeedback"
	button.custom_minimum_size.y = 49 if debrief else 44
	UITheme.action_style(button)
	button.add_theme_font_size_override("font_size", 18)
	Localize.bind_text(button, "复制本局信息")
	button.pressed.connect(func() -> void:
		var text := _battle_feedback_text(debrief)
		if text.is_empty():
			return
		DisplayServer.clipboard_set(text)
		# Another app can hold the clipboard during a copy.
		var copied := DisplayServer.clipboard_get().replace("\r\n", "\n") == text.replace("\r\n", "\n")
		Localize.bind_text(button, "已复制本局信息" if copied else "复制失败，点此重试"))
	container.add_child(button)


func _battle_feedback_text(debrief: bool) -> String:
	if not _pc_campaign_feedback_available() or battle.mission == null:
		return ""
	var mission = battle.mission
	var edition := "3D"
	var version := str(ProjectSettings.get_setting("application/config/version",""))
	var title := Localize.format_text("水浒英雄传 · Windows %s", edition + " " + version)
	var lines: Array[String] = [title.replace("Windows", "macOS") if DesktopHost.mac else title]
	lines.append(Localize.format_text("章节 · %s", Localize.text(battle.level.title())))
	var phase := Localize.text("结算" if debrief else "暂停")
	lines.append(Localize.format_text("战役阶段 · %s · %s", [phase, Localize.current_text(mission.stage_title)]))
	lines.append(Localize.format_text("本局时间 · %d 秒", floori(mission.elapsed)))
	if not mission.report.is_empty():
		lines.append(Localize.text("最近战报"))
		for row: String in mission.report.slice(-5):
			lines.append(Localize.current_text(row).strip_edges().left(240))
	return "\n".join(lines)


func show_intro(lines: Array, translate_content := true) -> void:
	_translate_intro = translate_content
	_refresh_resource_values()
	if lines.is_empty():
		_intro_root.hide()
		intro_done.emit()
		return
	_intro_lines = lines
	_intro_i = 0
	_intro_root.visible = true
	if touch_ui:
		_release_run_pointer_state()
		_intro_root.move_to_front()
	_update_intro_skip_button()
	_show_intro_line()
	if _intro_skip_btn != null and _intro_skip_btn.visible:
		_intro_btn.grab_focus()


func _draw_story_portrait(holder: Control) -> void:
	var p := holder.size*.5
	var r := p.x-6.
	holder.draw_circle(p,r,Color("294e4c"),true,-1.,true)
	if _intro_port_tex.visible and _intro_port_tex.texture:
		UITheme.disk(holder,_intro_port_tex.texture,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.))
	else:
		holder.draw_circle(p,r-11.,Color("173539"),true,-1.,true)
	holder.draw_arc(p,r+3.,-PI*.8,PI*.8,70,UITheme.COPPER_LIGHT,1.8,true)


func _show_intro_line() -> void:
	var line: Dictionary = _intro_lines[_intro_i]
	var who: String = line.get("who", "旁白")
	var color: Color = SPEAKER_COLORS.get(who, Color.WHITE)
	_intro_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_intro_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if _translate_intro:
		Localize.bind_format(_intro_name, "【%s】", who)
		Localize.bind_text(_intro_text, String(line.get("text", "")))
	else:
		Localize.unbind(_intro_name)
		Localize.unbind(_intro_text)
		_intro_name.text = "【%s】" % who
		_intro_text.text = String(line.get("text", ""))
	_intro_name.add_theme_color_override("font_color", color)
	_intro_port_fallback.get_parent().queue_redraw()
	var portrait_key := String(line.get("key", "narrator"))
	var actor = battle.find_unit(portrait_key) if battle != null else null
	var tex: Texture2D
	if is_instance_valid(actor) and actor.visual_art_variant() != "":
		tex = actor.ui_portrait_texture()
	else:
		tex = Art.portrait_texture(portrait_key)
	if tex != null:
		_intro_port_tex.texture = tex
		_intro_port_tex.visible = true
		_intro_port_fallback.visible = false
	else:
		_intro_port_tex.visible = false
		_intro_port_fallback.visible = true
		_intro_port_fallback.color = Color.TRANSPARENT
		_intro_port_char.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_intro_port_char.text = (Localize.text(who) if _translate_intro else who).substr(0, 1)


func _advance_intro(skip := false) -> void:
	if not _intro_root.visible:
		return
	if skip and (_intro_skip_btn == null or not _intro_skip_btn.is_visible_in_tree()):
		return
	_intro_i = _intro_lines.size() if skip else _intro_i + 1
	if _intro_i >= _intro_lines.size():
		_intro_root.visible = false
		intro_done.emit()
	else:
		_show_intro_line()


func show_deploy() -> void:
	start_btn.visible = true
	if touch_ui:
		_layout_touch_action_buttons()


func hide_deploy() -> void:
	start_btn.visible = false


func _on_start_pressed() -> void:
	start_btn.visible = false
	start_battle.emit()


## 键鼠重复下令只覆盖一条短提示，避免操作确认挤掉任务、受袭和生产消息。
func _place_order_hint() -> void:
	if not is_instance_valid(_order_hint) or not _order_hint.visible or not is_inside_tree():
		return
	var x := (get_viewport().get_visible_rect().size.x-_order_hint.size.x)*.5
	var y := command_panel_top()-_order_hint.size.y-8.
	_order_hint.position = Vector2(x,y).round()


func show_order_hint(text: String, duration: float, targeting := false) -> void:
	if touch_ui or _order_hint == null:
		show_message(text, duration)
		return
	# Ctrl+数字已经由队列栏反馈，不再在战场上重复同一段队号和人数。
	if is_instance_valid(_roster) and _roster.visible and not _sel_ref.is_empty() and is_instance_valid(_sel_ref[0]):
		for number in _sel_ref[0].group_nums:
			if text==Localize.format_text("编队 [%d]：%d 个单位",[number,_sel_ref.size()]):
				_update_roster_caption()
				_order_hint.hide()
				return
	_order_hint.text = text
	_order_hint.reset_size()
	_order_hint_time = duration
	_order_hint_pending = targeting
	_order_hint.modulate.a = 1.0
	_order_hint.show()
	_place_order_hint()


func record_message(text: String) -> void:
	_append_info_message(text,false,true)


func show_message(text: String, _dur := 3.5, quiet_in_full_auto := false) -> void:
	_append_info_message(text, quiet_in_full_auto)


func _uses_defense_forecast() -> bool:
	return is_instance_valid(battle.level) and battle.level.id() in ["skirmish","custom_defense"] \
		and battle.level.has_method("next_wave_forecast")


func shows_defense_forecast() -> bool:
	return is_instance_valid(_defense_forecast) and _defense_forecast.visible and not touch_ui


func set_top(text: String) -> void:
	var previous := top_label.text
	Localize.bind_text(top_label, text)
	top_label.visible=not top_label.text.strip_edges().is_empty()
	if previous!=top_label.text:
		_layout_top_status()


## AI友好模式·自动镜头按钮：左下角（命令面板上方）。全员托管后出现，点一下开/关自动镜头。
func _build_autocam_badge() -> void:
	_autocam_btn = Button.new()
	_autocam_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_autocam_btn.offset_left = 12.0
	_autocam_btn.offset_right = 12.0 + 156.0
	_autocam_btn.offset_bottom = -(RTSCamera.PANEL_H + 12.0)   # 浮在底部指挥面板之上
	_autocam_btn.offset_top = _autocam_btn.offset_bottom - 40.0
	_autocam_btn.focus_mode = Control.FOCUS_NONE
	_autocam_btn.add_theme_font_size_override("font_size", 16)
	_autocam_btn.visible = false
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(UITheme.INK_SOFT, 0.93) if st == "normal" else Color(UITheme.WOOD, 0.97)
		sb.border_color = UITheme.COPPER_LIGHT
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(4)
		_autocam_btn.add_theme_stylebox_override(st, sb)
	_autocam_btn.add_theme_color_override("font_color", UITheme.PAPER)
	_autocam_btn.add_theme_color_override("font_hover_color", UITheme.PAPER_DARK)
	Localize.bind_render(_autocam_btn, func() -> String: return Localize.text("自动镜头"))
	_autocam_btn.pressed.connect(func() -> void:
		if battle != null and battle.has_method("toggle_autocam"):
			battle.toggle_autocam())
	add_child(_autocam_btn)


## 自动镜头按钮：show=全员托管才显示；on=当前是否已开启（开启时换文案+高亮，并在 _process 呼吸闪烁）。
func set_autocam_button(show: bool, on: bool) -> void:
	if _autocam_btn == null:
		return
	if _autocam_on == on and _autocam_btn.visible == show:
		return
	_autocam_on = on
	_autocam_btn.visible = show
	if not show:
		return
	Localize.bind_render(_autocam_btn, func() -> String: return Localize.text("自动镜头 · 开") if on else Localize.text("自动镜头"))
	if touch_ui:
		_layout_touch_action_buttons()
		_layout_hero_bar()
	_autocam_btn.add_theme_color_override("font_color",
		UITheme.COMPLETE if on else UITheme.PAPER)
	if not on:
		_autocam_btn.modulate.a = 1.0


func _end_campaign_text(victory: bool, campaign_result: Dictionary) -> String:
	# Display only: the caller already froze the result and awarded its seal.
	var campaign_line := ""
	if not campaign_result.is_empty():
		campaign_line = Localize.format_text("\n基础通关：%s", (Localize.text("完成") if victory else Localize.text("未完成")))
		var total := int(campaign_result.get("story_total", 0))
		if total > 0:
			campaign_line += Localize.format_text("\n演义复现：%d/%d", [int(campaign_result.get("story_done", 0)), total])
			if bool(campaign_result.get("story_complete", false)):
				campaign_line += " · %s" % (Localize.text("首次获得演义印") if bool(campaign_result.get("new_story_seal", false)) else Localize.text("演义印已收录"))
			elif victory:
				campaign_line += Localize.text(" · 演义印未收录（可重打补齐）")
				var missed_labels: Array[String] = []
				var result_goals: Variant = campaign_result.get("goals", [])
				if result_goals is Array:
					for raw_goal in result_goals:
						if raw_goal is Dictionary and String(raw_goal.get("state", "")) == "missed":
							var missed_label := String(raw_goal.get("label", "")).strip_edges()
							if missed_label != "": missed_labels.append(Localize.current_text(missed_label))
				if not missed_labels.is_empty():
					# Keep settlement compact beside the fixed-height battle report. One
					# concrete missing goal plus the remaining count is enough to guide replay.
					var preview: Array[String] = missed_labels.slice(0, 1)
					campaign_line += Localize.text("\n待补演义：") + "；".join(preview)
					if missed_labels.size() > preview.size():
						campaign_line += Localize.format_text("；另%d项", (missed_labels.size() - preview.size()))
	return campaign_line


func show_end(victory: bool, line: String, kills: int, has_next := false, hero_tally := "", campaign_result: Dictionary = {}, report_renderer: Callable = Callable()) -> void:
	_ensure_end_controls()
	var saved_result: Dictionary = campaign_result.duplicate(true)
	var is_campaign: bool = battle != null and battle.level != null and battle._official_context.get("mode") == "campaign"
	var level_id: String = String(battle.level.id()) if is_campaign else ""
	var chronicle_script = load("res://chronicle/core/campaign_chronicle.gd") if is_campaign else null
	var title_source: String = chronicle_script.chapter_victory_title(level_id, saved_result) if (victory and chronicle_script != null) else ("旗开得胜！" if victory else "功败垂成……")
	var bridge_source: String = chronicle_script.chapter_bridge_text(level_id, saved_result) if (victory and chronicle_script != null) else ""
	var defense := saved_result.has("defense")
	var desktop := not touch_ui and is_instance_valid(_desktop_report)
	var wide := Localize.is_wide_locale()
	_end_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Bind text once at its final size. The desktop report has its own scale.
	_end_title.begin_bulk_theme_override()
	_end_sub.begin_bulk_theme_override()
	if desktop:
		_end_title.add_theme_font_override("font",DesktopInk.Ink.face(0))
		_end_title.add_theme_font_size_override("font_size",29 if wide else 34)
		_end_sub.add_theme_color_override("font_color",DesktopInk.SOFT)
		_end_sub.add_theme_font_size_override("font_size",16 if wide else 17)
		_end_sub.add_theme_constant_override("line_spacing",2)
	else:
		_end_title.add_theme_font_size_override("font_size", (32 if wide else 40) if (victory and is_campaign) else (44 if wide else 52))
		_end_sub.add_theme_font_size_override("font_size", 15 if wide else 18)
	_end_title.add_theme_color_override("font_color", UITheme.PAPER_DARK if victory else UITheme.DANGER)
	_end_title.end_bulk_theme_override()
	_end_sub.end_bulk_theme_override()
	Localize.bind_render(_end_title, func() -> String: return Localize.text(title_source))
	Localize.bind_render(_end_sub, func() -> String:
		var bridge_line := ("\n" + Localize.text(bridge_source)) if not bridge_source.is_empty() else ""
		return Localize.format_text("%s\n此役歼灭敌军 %d 人。%s",
			[Localize.current_text(line), kills, _end_campaign_text(victory, saved_result)], false) + bridge_line)
	# SagaBattle already built this defense report immediately before show_end.
	# bind_render calls the renderer synchronously. Consume only that first
	# binding, then let every language refresh render from the frozen result.
	var first_report: Array[String] = []
	if defense and not hero_tally.is_empty():
		first_report.append(hero_tally)
	Localize.bind_render(_end_tally, func() -> String:
		var body: String = hero_tally
		if not first_report.is_empty():
			body = first_report.pop_back()
		elif report_renderer.is_valid():
			body = report_renderer.call()
		var heading := Localize.text("驻守战报")+"\n" if defense else (Localize.text("⚔ 各路好汉战绩 ⚔\n") if touch_ui else "")
		return (heading + body) if body != "" else "")
	_end_tally.visible = hero_tally != ""
	_end_tally_scroll.visible = hero_tally != ""
	_end_tally_scroll.custom_minimum_size.y = clampf(50.+27.*hero_tally.get_slice_count("\n"),85.,193.)
	_end_tally_scroll.scroll_vertical = 0
	_end_next.visible = victory and has_next
	UITheme.action_style(_end_next.get_parent().get_node("RetryChapter"),not victory)
	var adjust := _end_root.find_child("AdjustSupport", true, false) as Button
	if adjust != null:
		adjust.visible = is_campaign and (touch_ui or DesktopHost.supported) and preload("res://chronicle/core/campaign_support.gd").available(level_id).size() > 1
	var lower_btn := _end_root.find_child("LowerDifficultyRetry", true, false) as Button
	if lower_btn != null:
		var lower_diff := Campaign.lower_campaign_difficulty(Campaign.campaign_difficulty)
		var can_lower := (not victory) and battle != null and battle.mission != null and lower_diff != ""
		lower_btn.visible = can_lower
		if can_lower:
			Localize.bind_render(lower_btn, func() -> String:
				var next_diff := Campaign.lower_campaign_difficulty(Campaign.campaign_difficulty)
				return Localize.format_text("降低难度重试（%s）", Localize.text(Campaign.campaign_difficulty_label(next_diff))) if next_diff != "" else "")
	_end_root.visible = true
	if touch_ui:
		_release_run_pointer_state()
		_mobile.insets(self, _logical_safe_insets())
		_mobile.end_actions(self)
		_end_root.move_to_front()
	var replay:=_end_root.find_child("ReplayEpilogue",true,false) as Button
	if is_instance_valid(replay):
		replay.visible=(touch_ui or DesktopHost.supported) and victory and level_id=="level5" and not saved_result.is_empty()
		if replay.visible:
			var outcome:String=preload("res://chronicle/core/campaign_epilogue.gd").route(battle.level,saved_result)
			replay.set_meta("outcome",outcome)
			if not _end_root.has_meta("ending_shown") and DisplayServer.get_name()!="headless":
				_end_root.set_meta("ending_shown",true)
				_show_epilogue.call_deferred(outcome,replay)
	if desktop:
		hide_skill_tip(null)
		_desktop_report.refresh(battle,hero_tally,defense)
		_end_tally_scroll.custom_minimum_size.y=263. if _desktop_report.visible else clampf(32.+29.*hero_tally.get_slice_count("\n"),71.,261.)
		var actions:=_end_next.get_parent()
		actions.add_theme_constant_override("separation",10)
		var retry:=actions.get_node("RetryChapter") as Button
		var primary:Button=_end_next if _end_next.visible else retry
		if victory and not has_next and _training_run():primary=actions.get_child(actions.get_child_count()-1)
		# The controls are already in the tree. Publish each complete button
		# style once instead of invalidating its layout for every property.
		for child in actions.get_children():
			if child is Button:
				child.begin_bulk_theme_override()
				DesktopInk.action(child,child==primary)
				child.add_theme_font_size_override("font_size",16 if Localize.is_wide_locale() else 18)
				child.end_bulk_theme_override()
				child.custom_minimum_size=Vector2(131.,40.)
		replay.begin_bulk_theme_override()
		DesktopInk.action(replay)
		replay.end_bulk_theme_override()
		_end_root.move_to_front()


func _show_epilogue(outcome:String, replay:Button) -> void:
	if outcome=="" or not is_instance_valid(replay) or not replay.is_visible_in_tree() or _end_root.has_node("CampaignEpilogue"):return
	var page:=preload("res://chronicle/core/campaign_epilogue.gd").new()
	page.play(_end_root,outcome,replay)


## 暂停菜单（Esc 呼出）：继续 / 重打 / 返回主菜单 / 退出
func _build_pause() -> void:
	_pause_root = ColorRect.new()
	_pause_root.z_index = 300  # Above battle toasts, inventory and skill tips.
	_pause_root.color = Color("031a2091")
	_pause_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_root.visible = false
	add_child(_pause_root)


func _studio_test()->bool:
	return is_instance_valid(battle) and battle.has_meta(&"studio_test")

func _training_run()->bool:
	return is_instance_valid(battle) and battle.level!=null and battle.level.id()=="wind_exercise"

func _pause_exercise_entry(vb:VBoxContainer)->void:
	var save:=Button.new()
	save.name="SaveExercise"
	save.text=Localize.text("保存演武")+("" if touch_ui else "    Ctrl + S")
	save.tooltip_text=Localize.text("只更新演武专用进度。")
	var read:=Button.new()
	read.name="LoadExercise"
	read.text=Localize.text("接续演武")+("" if touch_ui else "    F9")
	save.pressed.connect(func():
		var result:Dictionary=battle.request_run_capture()
		save.text=result.message
		save.tooltip_text=result.message
		read.disabled=not preload("res://chronicle/exercise/record.gd").exists())
	read.pressed.connect(_request_pause_action.bind("exercise_load"))
	vb.add_child(save)
	vb.add_child(read)
	vb.move_child(save,2)
	vb.move_child(read,3)

func _ensure_pause_controls() -> void:
	if _pause_options != null:
		return
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(cc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.custom_minimum_size.x = 318. if touch_ui else 252.
	if touch_ui:vb.draw.connect(UITheme.sheet.bind(vb,32.))
	else:vb.draw.connect(DesktopInk.sheet.bind(vb,23.,true))
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(vb)
	_pause_options = vb

	var t := Label.new()
	Localize.bind_render(t, func() -> String: return Localize.text("暂停"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 36)
	t.custom_minimum_size.y = 62.
	t.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	vb.add_child(t)

	var back_to:="返回编辑器  F5" if _studio_test() else ("结束演武" if _training_run() else "返回主菜单")
	if touch_ui and _studio_test():
		back_to = "返回编辑器"
	for spec in [["继续" if touch_ui else "继续 (Esc)", "resume"], ["重新开始本局", "restart"], [back_to, "menu"], ["退出游戏", "quit"]]:
		if _studio_test() and spec[1]=="quit":continue
		var b := Button.new()
		Localize.bind_text(b, String(spec[0]))
		b.add_theme_font_size_override("font_size", 22)
		b.custom_minimum_size = Vector2(240, 48)
		var action := String(spec[1])
		if action == "resume":
			_pause_resume_button = b
			b.pressed.connect(func() -> void: resume_game.emit())
		else:
			b.pressed.connect(func() -> void: _request_pause_action(action))
		vb.add_child(b)

	var continue_flow := get_node_or_null("/root/ContinueFlow")
	if _training_run():_pause_exercise_entry(vb)
	elif continue_flow != null and not _studio_test():continue_flow.add_save_entry(vb,self)
	# 设置（与主菜单同一套面板）：先收起暂停菜单，关闭设置后再弹回；SagaHUD 为 ALWAYS，暂停态可操作
	var setb := Button.new()
	Localize.bind_render(setb, func() -> String: return Localize.text("⚙ 设置"))
	setb.add_theme_font_size_override("font_size", 22)
	setb.custom_minimum_size = Vector2(240, 48)
	setb.pressed.connect(func() -> void:
		hide_pause()
		var sp = preload("res://chronicle/core/settings_panel.gd").new()
		sp.on_close = show_pause
		add_child(sp))
	vb.add_child(setb)

	# 全屏切换（亦可 F11 / Alt+Enter）
	var fsb := Button.new()
	fsb.add_theme_font_size_override("font_size", 20)
	fsb.custom_minimum_size = Vector2(240, 44)
	var scr := get_node_or_null("/root/Settings")
	Localize.bind_render(fsb, func() -> String: return (Localize.text("⛶ 退出全屏 (F11)") if (scr != null and scr.is_fullscreen()) else Localize.text("⛶ 全屏 (F11)")))
	fsb.pressed.connect(func() -> void:
		if scr != null:
			scr.toggle_fullscreen()
			Localize.bind_render(fsb, func() -> String: return Localize.text("⛶ 退出全屏 (F11)") if scr.is_fullscreen() else Localize.text("⛶ 全屏 (F11)")))
	vb.add_child(fsb)
	if touch_ui:
		fsb.hide()
	for button in vb.get_children():
		if button is Button:
			UITheme.action_style(button,button==_pause_resume_button)
			if touch_ui:
				button.custom_minimum_size = Vector2(312, 62)
				button.add_theme_font_size_override("font_size", 22)
			else:
				button.add_theme_font_size_override("font_size",20 if button==_pause_resume_button else 18)

	_pause_confirm = VBoxContainer.new()
	_pause_confirm.custom_minimum_size.x = 458.0
	if touch_ui:_pause_confirm.draw.connect(UITheme.sheet.bind(_pause_confirm,34.))
	else:_pause_confirm.draw.connect(DesktopInk.sheet.bind(_pause_confirm,26.,true))
	_pause_confirm.add_theme_constant_override("separation", 18)
	_pause_confirm.hide()
	cc.add_child(_pause_confirm)
	_pause_confirm_title = Label.new()
	_pause_confirm_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_confirm_title.add_theme_font_size_override("font_size", 30)
	_pause_confirm_title.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	_pause_confirm.add_child(_pause_confirm_title)
	_pause_confirm_text = Label.new()
	_pause_confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_confirm_text.custom_minimum_size.x = 360.0
	_pause_confirm_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_confirm_text.add_theme_color_override("font_color", UITheme.PAPER_MUTED)
	_pause_confirm_text.add_theme_font_size_override("font_size", 20)
	_pause_confirm.add_child(_pause_confirm_text)
	_pause_cancel_button = Button.new()
	Localize.bind_render(_pause_cancel_button, func() -> String: return Localize.text("取消" if touch_ui else "取消 · 留在本局 (Esc)"))
	_pause_cancel_button.custom_minimum_size.y = 48.0
	_pause_cancel_button.add_theme_font_size_override("font_size", 22)
	_pause_cancel_button.pressed.connect(show_pause)
	_pause_confirm.add_child(_pause_cancel_button)
	_pause_confirm_button = Button.new()
	_pause_confirm_button.custom_minimum_size.y = 48.0
	_pause_confirm_button.add_theme_font_size_override("font_size", 22)
	_pause_confirm_button.pressed.connect(_confirm_pause_action)
	_pause_confirm.add_child(_pause_confirm_button)
	UITheme.action_style(_pause_cancel_button)
	UITheme.action_style(_pause_confirm_button,true)
	if touch_ui:
		_pause_confirm_button.custom_minimum_size.y = 64.0
		_pause_cancel_button.custom_minimum_size.y = 64.0
	_refresh_pc_feedback_entries()
	if not touch_ui:
		DesktopInk.menu(vb,t,_pause_resume_button,setb,fsb)
		DesktopInk.confirm(_pause_confirm,_pause_confirm_title,_pause_confirm_text,_pause_cancel_button,_pause_confirm_button)
	# A paused restore may construct these controls after the initial SagaHUD gate.
	if has_meta("_run_hud_prepared"):
		_gate_run_prepared_ui()


func _request_pause_action(action: String) -> void:
	var flow := get_node_or_null("/root/ContinueFlow")
	# The paused installer restores presentation while ContinueFlow is busy.
	# This exception cannot open player input or execute a pending departure.
	var restoring_pause: bool = get_meta("_run_hud_prepared", false) == true \
		and is_inside_tree() and get_tree().paused \
		and process_mode == Node.PROCESS_MODE_DISABLED and is_blocking_signals()
	if flow != null and flow.busy() and not restoring_pause: return
	if not _pause_root.visible or not action in ["restart", "menu", "quit", "save_exit","exercise_load"]: return
	if action=="exercise_load" and not _training_run():return
	if action=="save_exit" and (flow==null or not flow.classic_available(self)):return
	if action=="menu" and _studio_test():
		to_menu.emit()
		return
	_pause_pending_action = action
	if action=="exercise_load" or (action=="menu" and _training_run()):
		var load_drill:=action=="exercise_load"
		Localize.bind_text(_pause_confirm_title,"读取演武进度？" if load_drill else "结束演武？")
		Localize.bind_text(_pause_confirm_text,"未保存的演武进度会丢失。战役和驻守的存档不受影响。")
		Localize.bind_text(_pause_confirm_button,"确认读取" if load_drill else "结束演武")
		_pause_options.hide()
		_pause_confirm.show()
		_pause_cancel_button.grab_focus()
		return
	Localize.bind_render(_pause_confirm_title, func() -> String: return {"restart": Localize.text("重新开始本局？"), "menu": Localize.text("返回主菜单？"), "quit": Localize.text("退出游戏？"), "save_exit":"保存并退出游戏？"}[action])
	Localize.bind_render(_pause_confirm_button, func() -> String: return {"restart": Localize.text("确认重新开始"), "menu": Localize.text("确认返回主菜单"), "quit": Localize.text("确认退出游戏"), "save_exit":"保存并退出"}[action])
	Localize.bind_render(_pause_confirm_text, func() -> String:
		if action=="save_exit":
			return "保存到经典 30 波专用续玩槽。原来的续玩记录会转为备份，校验成功后退出游戏。\n\n快速存档和三个手动位置保持不变。"
		var message := Localize.text("本局的战斗进度不会保存，之后需从本局开头重新开始。")
		if battle != null and battle.level.id().begins_with("level"):
			message += Localize.text("\n\n已获得的章节解锁和通关记录会保留。")
		return message)
	_pause_options.hide()
	_pause_confirm.show()
	# Opening the question never focuses the destructive action.
	if not has_meta("_run_hud_prepared"): _pause_cancel_button.grab_focus()


func _confirm_pause_action() -> void:
	var flow := get_node_or_null("/root/ContinueFlow")
	if flow != null and flow.busy(): return
	if not _pause_root.visible or not _pause_confirm.visible: return
	var action := _pause_pending_action
	_pause_pending_action = ""
	match action:
		"restart": restart.emit()
		"exercise_load":
			show_pause()
			battle.change_page.emit("load_exercise",{})
		"menu": to_menu.emit()
		"quit": quit_game.emit()
		"save_exit":
			var saved:Dictionary=flow.save_slot("classic")
			if saved.ok:
				quit_game.emit()
			else:
				_pause_pending_action="save_exit"
				Localize.bind_text(_pause_confirm_title,"暂未保存")
				Localize.bind_text(_pause_confirm_text,str(saved.message)+"\n战局仍在暂停中，可以重试或取消。")
				Localize.bind_text(_pause_confirm_button,"重试保存")
				_pause_cancel_button.grab_focus()


func pause_back() -> void:
	if _frame_details != null and _frame_details.is_visible_in_tree() and _frame_details.collapse():
		return
	if _pause_confirm != null and _pause_confirm.visible:
		show_pause()
	else:
		resume_game.emit()


func _sync_frame_details() -> void:
	if _frame_details == null:
		return
	_frame_details.visible = touch_ui and _pause_options.visible
	if not _pause_options.is_visible_in_tree():
		_frame_details.collapse()


func show_pause() -> void:
	_ensure_pause_controls()
	if touch_ui and _frame_history != null:
		_frame_history.stop()
		if _frame_details == null:
			_frame_details = TouchFrameTimes.Readout.new(_frame_history)
			_pause_root.add_child(_frame_details)
			_pause_options.visibility_changed.connect(_sync_frame_details)
	if _frame_details != null:
		_frame_details.collapse()
		_sync_frame_details()
	if touch_ui:
		if not has_meta("_run_hud_prepared"):
			_release_run_pointer_state()
		_mobile.insets(self, _logical_safe_insets())
	else:
		hide_skill_tip(null)
	_pause_pending_action = ""
	_pause_confirm.hide()
	_pause_options.show()
	if _training_run() and _pause_options.has_node("SaveExercise"):
		_pause_options.get_node("SaveExercise").text=Localize.text("保存演武")+("" if touch_ui else "    Ctrl + S")
		_pause_options.get_node("LoadExercise").disabled=not preload("res://chronicle/exercise/record.gd").exists()
	var feedback := _pause_options.get_node_or_null("CopyBattleFeedback") as Button
	if feedback != null:
		Localize.bind_text(feedback, "复制本局信息")
	_pause_root.visible = true
	_pause_root.move_to_front()  # Also block mouse/touch input to later-created SagaHUD controls.
	if not has_meta("_run_hud_prepared"): _pause_resume_button.grab_focus()


func hide_pause() -> void:
	_pause_pending_action = ""
	if _pause_confirm != null:
		_pause_confirm.hide()
	_pause_root.visible = false


func _input(event: InputEvent) -> void:
	if _member_id and ((event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed):
		if not _selection_scroll.get_global_rect().has_point(event.position):
			_member_id = 0
	var flow := get_node_or_null("/root/ContinueFlow")
	if flow != null and flow.busy(): return
	if touch_ui and _tip_owner is InventorySlotButton and not _tip_owner._held and event is InputEventMouseButton and event.pressed:
		hide_skill_tip(null)
	if _end_root and _end_root.visible and not touch_ui and event is InputEventKey and event.pressed and not event.echo and not _end_root.has_node("CampaignEpilogue"):
		if event.keycode==KEY_TAB and event.ctrl_pressed and is_instance_valid(_desktop_report) and _desktop_report.visible:
			_desktop_report.toggle(not _end_tally_scroll.visible)
			get_viewport().set_input_as_handled()
			return
		if event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN] and _end_tally_scroll and _end_tally_scroll.visible:
			_end_tally_scroll.scroll_vertical+=int((_end_tally_scroll.size.y-24.)*(1 if event.keycode==KEY_PAGEDOWN else -1))
			get_viewport().set_input_as_handled()
			return
	# Esc first cancels a pending departure, then resumes from the pause menu.
	if _pause_root != null and _pause_root.visible \
			and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		pause_back()
		get_viewport().set_input_as_handled()


## 小地图：地形底图（取贴图平均色）+ 敌我光点 + 视野框，点击/拖拽跳转视角
class Minimap extends Control:
	const CastMap = preload("res://chronicle/interface/map_cast85.gd")
	const Relief = preload("res://chronicle/interface/relief90.gd")
	var _relief: Relief
	var field_guide
	const DOT_SIZE := Vector2(3, 3)
	const COL_LIANG := Color("67e58a")
	const COL_GUAN := Color("ff5544")
	const COL_GOLD := Color("ffd34d")
	const COL_WOOD := Color("5fbf62")
	const COL_BLD_LIANG := Color("7be0ff")
	const COL_BLD_GUAN := Color("e75b52")
	const COL_BLD_GUAN_FOG := Color("793b38")
	const COL_HERO_LIANG := Color("ffe066")
	const COL_HERO_GUAN := Color("ff4055")
	const COL_HERO_OUTLINE := Color(0.05, 0.04, 0.03, 0.95)
	var battle = null
	var _bg: Texture2D
	var _accum := 0.0
	var _drag_camera := false
	var touch_aim := Vector2.INF
	var _view:=preload("res://chronicle/interface/view_frame.gd").new()
	var _frame_size:=Vector2.ZERO
	var _map_extent:=Vector2.ZERO
	var _frame_lines:Array[PackedVector2Array]=[]

	func _init() -> void:
		custom_minimum_size = Vector2(132, 132)
		clip_contents = true

	func viewport_frame_mode() -> String:
		return "camera_frustum"

	func _process(delta: float) -> void:
		_accum += delta
		if _accum >= 0.1:
			_accum = 0.0
			queue_redraw()

	func install_relief(field) -> void:
		if is_instance_valid(_relief):
			remove_child(_relief)
			_relief.queue_free()
		_relief=Relief.new()
		add_child(_relief, false, Node.INTERNAL_MODE_FRONT)
		_relief.setup(field,battle.map)
		_bg=null
		queue_redraw()

	func _build_bg() -> void:
		var map: GameMap = battle.map
		var img := Image.create(map.w, map.h, false, Image.FORMAT_RGBA8)
		var palette: Dictionary[int, Color] = {}
		for y in range(map.h):
			for x in range(map.w):
				var terrain := map.t_at(x, y)
				if not palette.has(terrain):
					palette[terrain] = Color(GameMap.INFO[terrain].color).lerp(Color("225148"),.11)
				img.set_pixel(x, y, palette[terrain])
		_bg = ImageTexture.create_from_image(img)

	func _ws() -> Vector2:
		return Vector2(battle.map.w * GameMap.CELL, battle.map.h * GameMap.CELL)

	func resource_marker_at(logic_pos: Vector2) -> SagaUnit:
		var scale_to_map := size / _ws()
		var point := logic_pos * scale_to_map
		# Later dots are drawn on top when resources overlap.
		for i in range(battle.units.size() - 1, -1, -1):
			var unit: SagaUnit = battle.units[i]
			if not is_instance_valid(unit) or not unit.is_resource or unit.res_left <= 0.0 or unit.hp <= 0.0:
				continue
			if battle.fog and not battle.is_explored_world(unit.position):
				continue
			var center := unit.position * scale_to_map
			if Rect2(center - DOT_SIZE * 0.5, DOT_SIZE).has_point(point):
				return unit
		return null

	func _draw_rally_flags(ws: Vector2) -> void:
		var drawn := {}
		for building: SagaUnit in battle.selection:
			if not is_instance_valid(building) or not building.is_building or not building.has_rally:
				continue
			if drawn.has(building.rally) or (battle.fog and not battle.is_explored_world(building.rally)):
				continue
			drawn[building.rally] = true
			var foot := building.rally / ws * size
			draw_line(foot, foot - Vector2(0, 8), UITheme.INK, 3.0)
			draw_line(foot, foot - Vector2(0, 8), Color.WHITE, 1.0)
			draw_colored_polygon(PackedVector2Array([foot - Vector2(0, 9), foot + Vector2(6, -7),
				foot - Vector2(0, 4)]), Color("ffdf83"))

	# 视域四角各需多次沿地形射线求交。地表在本局不会变形，只缓存裁剪后的线段；
	# 迷雾、标记、告警与指令仍逐次读取最新状态，缩放和转动镜头后立即重新求交。
	func _camera_lines(ws:Vector2)->Array[PackedVector2Array]:
		var bridge=battle.viewport_bridge
		if bridge is Camera3D and not _view.changed(bridge) and size==_frame_size and ws==_map_extent:
			return _frame_lines
		_frame_size=size if bridge is Camera3D else Vector2.ZERO
		_map_extent=ws
		_frame_lines.clear()
		var bounds:=PackedVector2Array()
		for corner in bridge.footprint():
			bounds.append(corner/ws*size)
		var region:=PackedVector2Array([Vector2.ZERO,Vector2(size.x,0),size,Vector2(0,size.y)])
		for area in Geometry2D.intersect_polygons(region,bounds):
			if area.size()<3:continue
			area.append(area[0])
			_frame_lines.append(area)
		return _frame_lines

	func _draw() -> void:
		if battle == null:
			return
		if is_instance_valid(_relief):
			_relief.draw_landmarks(self)
		else:
			if _bg == null:
				_build_bg()
			draw_texture_rect(_bg, Rect2(Vector2.ZERO, size), false)
		# 小地图与主视野使用同一张探索/驻留遮罩；未探索地形不再提前泄露。
		if battle.fog and battle._fog_tex != null:
			draw_texture_rect(battle._fog_tex, Rect2(Vector2.ZERO, size), false)
			# 仅在原本的迷雾层之上统一着色，未探索地形及隐藏单位仍不可见。
			draw_rect(Rect2(Vector2.ZERO,size),Color("23585952"))
		var ws := _ws()
		var scale_to_map := size / ws
		if is_instance_valid(battle.hud.defense_watch):battle.hud.defense_watch.draw_grid(self)
		var hero_marks: Array = []
		var icons:=clampf(size.x/152.,.91,1.34)
		if battle.viewport_bridge!=null:
			for area in _camera_lines(ws):
				draw_polyline(area,Color(.06,.08,.07,.79),3.2,true)
				draw_polyline(area,Color(1.,.962,.798,.914),1.23,true)
		for u in battle.units:
			if not is_instance_valid(u) or u.hp <= 0.0 or u.garrisoned:
				continue   # 驻军单位藏在建筑里，小地图不另外画点
			if u.faction==SagaUnit.FACTION_GUAN and (u._invis_t>0. or u.hidden_in_reeds):continue
			if u.story_assistance_hidden() or u.story_outcome in ["retreated","embarked"]:continue
			if battle.fog:
				if u.is_resource and not battle.is_explored_world(u.position):
					continue
				if u.faction == SagaUnit.FACTION_GUAN and not battle.is_visible_world(u.position):
					# 普通敌人离开真实视野立即消失；探明建筑只留记忆点。
					if not (u.is_building and battle.is_explored_world(u.position)):
						continue
			var p: Vector2 = u.position * scale_to_map
			if u.key=="tavern" and u.art_variant=="roadside_tavern" and "taverns" in battle.level:
				var available:=false
				for stop:Dictionary in battle.level.taverns:
					if stop.u==u:
						available=not stop.drunk and battle.level.st==battle.level.ROAD
						break
				Relief.roof(self,p,icons*1.383,available)
				continue
			if u.is_hero and not u.is_building:
				hero_marks.append([p, COL_HERO_LIANG if u.faction == SagaUnit.FACTION_LIANG else COL_HERO_GUAN, u.selected])
				continue
			var col := COL_LIANG if u.faction == SagaUnit.FACTION_LIANG else COL_GUAN
			if u.is_resource:
				col = COL_GOLD if u.res_kind == "gold" else COL_WOOD
			elif u.is_building:
				col = COL_BLD_LIANG if u.faction == SagaUnit.FACTION_LIANG else COL_BLD_GUAN
				if u.faction == SagaUnit.FACTION_GUAN and battle.fog and not battle.is_visible_world(u.position):
					col = COL_BLD_GUAN_FOG   # 阴影中的敌方建筑记忆
			draw_rect(Rect2(p - DOT_SIZE * 0.5, DOT_SIZE), col)
		# 英雄压在普通兵点之上，以暗边菱形高亮，团战中一眼定位己方与敌方主将。
		for hm in hero_marks:
			var hp: Vector2 = hm[0]
			var hcol: Color = hm[1]
			var k:=icons*(1.14 if hm[2] else 1.)
			var dx:=Vector2.RIGHT*k
			var dy:=Vector2.DOWN*k
			var rim:=PackedVector2Array([hp-dy*4.1,hp+dx*4.1,hp+dy*4.1,hp-dx*4.1,hp-dy*4.1])
			draw_colored_polygon(PackedVector2Array([hp-dy*4.5,hp+dx*4.5,hp+dy*4.5,hp-dx*4.5]),COL_HERO_OUTLINE)
			draw_colored_polygon(PackedVector2Array([hp-dy*2.904,hp+dx*2.904,hp+dy*2.904,hp-dx*2.904]),hcol)
			if hm[2]:
				draw_polyline(rim,Color("fff3d4"),1.,true)
				draw_circle(hp,.973*k,Color("ffffed"))
		if is_instance_valid(battle.hud.defense_watch):
			battle.hud.defense_watch.draw_map(self,scale_to_map)
		if DesktopHost.supported:
			_draw_rally_flags(ws)
		if battle._click_fx_t > 0.0:
			var point: Vector2 = battle.to_logic(battle._click_fx_pos) / ws * size
			var color: Color = battle.order_feedback_color()
			color.a = minf(1.0, battle._click_fx_t * 3.2)
			var radius: float = 3.0 + battle._click_fx_t * 10.0
			draw_arc(point, radius, 0.0, TAU, 20, Color(0.04, 0.06, 0.07, color.a), 3.6, true)
			draw_arc(point, radius, 0.0, TAU, 20, color, 1.8, true)
		# 遭袭告警：红框闪烁 + 红点
		if battle._alert_t > 0.0:
			var fl := 0.5 + 0.5 * sin(battle._alert_t * 18.0)
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.2, 0.15, fl), false, 3.0)
			var ap: Vector2 = battle._alert_pos / ws * size
			draw_circle(ap, 3.0 + 2.0 * fl, Color(1.0, 0.25, 0.2, fl))
		_draw_spell_aim(scale_to_map)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.85), false, 1.5)

	func contains_pixel(pixel: Vector2) -> bool:
		return is_visible_in_tree() and get_global_rect().has_point(pixel)

	func cast_pixel(pixel: Vector2) -> void:
		var pt := get_global_transform().affine_inverse() * pixel
		var world := _ws()
		var at := (pt / size * world).clamp(Vector2.ZERO, world - Vector2.ONE * 0.01)
		battle.aim_from_minimap(at, size / world)
		queue_redraw()

	func _get_tooltip(_at: Vector2) -> String:
		return "" if is_instance_valid(battle) and battle.pointing_spell() else tooltip_text

	func preview_drag(pixel := Vector2.INF) -> void:
		# A skill owns GUI focus until release. Hover alone therefore
		# cannot describe a finger sliding over the chart.
		var local: Vector2 = get_global_transform().affine_inverse() * pixel if pixel.is_finite() else Vector2.INF
		if local != touch_aim:
			touch_aim = local
			queue_redraw()

	func _draw_spell_aim(scale_to_map: Vector2) -> void:
		if not battle.pointing_spell():return
		var captured := touch_aim.is_finite()
		if not captured and get_viewport().gui_get_hovered_control() != self:return
		var at := touch_aim if captured else get_local_mouse_position()
		if not Rect2(Vector2.ZERO, size).has_point(at):return
		CastMap.paint(self, at, scale_to_map, captured)

	func _gui_input(event: InputEvent) -> void:
		if battle == null:
			return
		var jump := false
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_drag_camera = false
			if not event.pressed or event.canceled:
				return
			if battle.pointing_spell():
				cast_pixel(get_global_transform() * event.position)
				accept_event()
				return
			var logic: Vector2 = event.position / size * _ws()
			if battle.confirm_armed_march(battle.to_screen(logic), event.shift_pressed):
				accept_event()
				return
			_drag_camera = true
			jump = true
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_drag_camera = false
			if event.canceled: return
			if battle.pointing_spell():
				battle._release_cast_key = KEY_NONE
				jump = true
			elif battle.is_armed():
				battle.cancel_armed()
			else:
				var order_logic: Vector2 = event.position / size * _ws()
				battle.minimap_order(order_logic, false, event.shift_pressed)
			accept_event()
		elif event is InputEventMouseMotion:
			if battle.pointing_spell(): queue_redraw()
			jump = _drag_camera and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		if jump:
			var uv: Vector2 = (event.position / size).clamp(Vector2.ZERO, Vector2.ONE)
			battle.camera.hold_manual_view()
			battle.camera.position = battle.to_screen(uv * _ws())
			if battle.camera.has_method("clamp_to_limits"):
				battle.camera.clamp_to_limits()
			accept_event()


## 编队头像单击切换活动成员，双击单选，Shift 增减，Ctrl 同类。
class UnitIcon extends Control:
	var unit: SagaUnit = null
	var members: Array = []
	var count := 1
	var hud = null
	var _redraw_accum := 0.0
	var _finger := Vector2.INF
	var _scroll_at_press := 0
	var _swiped := false
	var _tip_name := ""
	var _tip_count := -1
	var _tip_hp := -1
	var _tip_max_hp := -1
	var _tip_locale := ""
	var _tip_groups := ""
	var _group_ids: Array = []
	var _draw_sig: Variant = null

	func _init() -> void:
		Tally.portrait(self)
		custom_minimum_size = Vector2(44, 44)
		tooltip_text = ""
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _process(delta: float) -> void:
		_redraw_accum += delta
		if _redraw_accum < 0.1:
			return
		_redraw_accum = 0.0
		var valid := is_instance_valid(unit) and unit.hp > 0.0
		if is_instance_valid(unit):
			var cur_hp := int(ceil(unit.hp)) if count <= 1 else -1
			var cur_max := int(ceil(unit.max_hp)) if count <= 1 else -1
			if unit.display_name != _tip_name or count != _tip_count or cur_hp != _tip_hp or cur_max != _tip_max_hp or Localize.locale != _tip_locale or _group_ids!=unit.group_nums:
				if _group_ids!=unit.group_nums:
					_group_ids = unit.group_nums.duplicate()
					_tip_groups = "·".join(_group_ids.map(func(n): return str(n)))
				_tip_name = unit.display_name
				_tip_count = count
				_tip_hp = cur_hp
				_tip_max_hp = cur_max
				_tip_locale = Localize.locale
				tooltip_text = Localize.format_text("%s · 生命 %d/%d", [Localize.text(_tip_name), cur_hp, cur_max])
				if _tip_groups!="": tooltip_text+="    ["+_tip_groups+"]"
				if hud!=null and hud.touch_ui:
					tooltip_text=""
		var hp_pct := int(round(clampf(unit.hp / maxf(unit.max_hp, 1.0), 0.0, 1.0) * 100.0)) if valid else -1
		var multi: bool = hud != null and hud._sel_ref.size() > 1
		var act: bool = valid and multi and unit.is_active
		var sig := [valid,hp_pct,act,_tip_groups,unit.art_variant if valid else "",size,Localize.locale]
		if sig != _draw_sig:
			_draw_sig = sig
			queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(unit) or unit.hp <= 0.0:
			return
		var tex: Texture2D = unit.ui_portrait_texture()
		var r := minf(size.x,size.y)*.5-2.5
		var p := size*.5-Vector2(0,1.)
		var multi: bool = hud!=null and hud._sel_ref.size()>1
		var active: bool = multi and unit.is_active
		var border := UITheme.PAPER_DARK if active else Color("89bfa7") if unit.is_hero else Color("66968f")
		if not active and unit.hp<=unit.max_hp*.23:
			border = UITheme.DANGER
		if not active and get_viewport().gui_get_hovered_control()==self and not hud.touch_ui:
			border = UITheme.PAPER
		draw_circle(p,r,Color("335755"),true,-1.,true)
		if tex:
			UITheme.disk(self,tex,Rect2(p-Vector2.ONE*r,Vector2.ONE*(2.*r)))
		else:
			var col := UITheme.PAPER_DARK if unit.faction==SagaUnit.FACTION_LIANG else UITheme.DANGER
			draw_string(ThemeDB.fallback_font,Vector2(0,p.y+6.),Localize.text(unit.display_name).left(1),HORIZONTAL_ALIGNMENT_CENTER,size.x,21,col)
		Tally.rim(self,p,r+2.12,active)
		draw_arc(p,r+.056,0.,TAU,52,border,2.11 if active else .94,true)
		if active:
			draw_colored_polygon(PackedVector2Array([Vector2(p.x-5,0),Vector2(p.x+5,0),Vector2(p.x,6)]),UITheme.PAPER_DARK)
		var bar_h := 5. if unit.is_hero else 4.
		Tally.health(self,Rect2(2,size.y-bar_h-1,size.x-4,bar_h),unit.hp/maxf(.1,unit.max_hp))

	func _gui_input(event: InputEvent) -> void:
		if hud != null and hud.touch_ui:
			# A raw contact and its emulated button refer to the same tap.
			# Let the button alone own tap, swipe and double-tap recognition.
			if event is InputEventScreenTouch or event is InputEventScreenDrag:
				accept_event()
				return
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					_finger = event.global_position
					_scroll_at_press = hud._selection_scroll.scroll_vertical
					_swiped = false
				else:
					var tap: bool = _finger.is_finite() and not _swiped and not event.canceled \
						and _finger.distance_to(event.global_position) < 12.0
					_finger = Vector2.INF
					if tap and not get_tree().paused and is_instance_valid(unit):
						hud._on_member_tap(unit, event.global_position)
					else:
						hud._member_id = 0
				accept_event()
			elif event is InputEventMouseMotion and _finger.is_finite():
				if _finger.distance_to(event.global_position) >= 12.0:
					_swiped = true
				if _swiped:
					hud._member_id = 0
					hud._selection_scroll.scroll_vertical = _scroll_at_press + roundi(_finger.y - event.global_position.y)
				accept_event()
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if hud != null:
				if count > 1 and hud.battle != null:
					hud.battle.select_members(members, event.shift_pressed)
				else:
					hud._on_icon_clicked(unit, event.shift_pressed, event.ctrl_pressed or event.meta_pressed, event.double_click)
			accept_event()


## 技能按钮：名称 + 说明 + 冷却倒计时遮罩；点击施放
class SkillButton extends Control:
	var hero: SagaUnit = null
	var hud = null
	var adef := {}
	var hotkey := ""
	var _redraw_accum := 0.0
	var _tip_locale := ""
	var _tip_hotkey := ""

	func _init() -> void:
		custom_minimum_size = Vector2(150, 100)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _process(delta: float) -> void:
		_redraw_accum += delta
		if _redraw_accum < 0.066:
			return
		_redraw_accum = 0.0
		if is_instance_valid(hero):
			if Localize.locale != _tip_locale or hotkey != _tip_hotkey:
				_tip_locale = Localize.locale
				_tip_hotkey = hotkey
				tooltip_text = "%s（%s）" % [Localize.text(String(adef.get("name", ""))), hotkey]
			queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(hero):
			return
		var f := ThemeDB.fallback_font
		var col: Color = adef.get("color", Color.WHITE)
		var rdy := hero.ability_ready()
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.10, 0.07))
		draw_rect(Rect2(0, 0, 5, size.y), col)
		draw_string(f, Vector2(13, 23), Localize.text(String(adef.get("name", ""))), HORIZONTAL_ALIGNMENT_LEFT, size.x - 28, 18, Color("ffd866"))
		# 右上角热键键帽
		if hotkey != "":
			draw_rect(Rect2(size.x - 25, 6, 18, 18), Color(0.05, 0.04, 0.03, 0.9))
			draw_rect(Rect2(size.x - 25, 6, 18, 18), Color(0.5, 0.45, 0.3), false, 1.0)
			draw_string(f, Vector2(size.x - 21, 20), hotkey, HORIZONTAL_ALIGNMENT_LEFT, 16, 14, Color("ffe9a8"))
		draw_multiline_string(f, Vector2(13, 44), Localize.text(String(adef.get("desc", ""))), HORIZONTAL_ALIGNMENT_LEFT, size.x - 18, 12, -1, Color(0.82, 0.82, 0.78))
		# 冷却遮罩 + 倒计时秒数（自下而上填充）
		if not rdy:
			var frac := hero.ability_cd_frac()
			draw_rect(Rect2(0, 0, size.x, size.y), Color(0, 0, 0, 0.5))
			draw_rect(Rect2(0, size.y * (1.0 - frac), size.x, size.y * frac), Color(0.2, 0.3, 0.5, 0.4))
			if Settings.show_cooldown:
				var secs := int(ceil(frac * hero.ability_cd))
				draw_string(f, Vector2(0, size.y * 0.5 + 12.0), str(secs), HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color(1, 1, 1, 0.92))
		var bc := col if rdy else Color(0.32, 0.32, 0.32)
		draw_rect(Rect2(Vector2.ZERO, size), bc, false, 2.0 if rdy else 1.0)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if hud != null and is_instance_valid(hero):
				hud._on_skill_clicked(hero)
			accept_event()


## 桌面通用命令。英雄与工人的专用命令保留原来的槽位顺序。
class FieldOrderButton extends BaseButton:
	var hud
	var action: String
	var caption: String
	var accent: Color
	var short := false
	var _lit := false
	var grouped := false
	var recipients := 0
	var total := 0
	var running := 0
	var _label := ""
	var _key := ""

	func set_scope(affected: int, movers: int, on: bool) -> void:
		if grouped==on and total==movers and recipients==affected:return
		grouped=on
		recipients=affected
		total=movers
		running=0
		refresh_label()

	func set_running(count: int) -> void:
		if running==count:return
		running=count
		queue_redraw()

	func _init(owner_hud, kind: String, title: String, color: Color) -> void:
		hud = owner_hud
		action = kind
		caption = title
		accent = color
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		refresh_label()

	func refresh_label() -> void:
		_label = Localize.text(caption)
		_key = Settings.key_label(action)
		if hud.touch_ui:
			tooltip_text = ""
			queue_redraw()
			return
		tooltip_text = _label if _key.is_empty() else "%s  [%s]" % [_label, _key]
		if grouped:
			tooltip_text += "   ·   "+TouchWords.text("order_count")%recipients
			if action=="follow":tooltip_text+="\n"+TouchWords.text("leader")
		if action in ["move", "amove", "follow", "patrol"]:
			tooltip_text += "\n" + Localize.text("Shift 追加指令 · 右键取消")
		queue_redraw()

	func _pressed() -> void:
		var b = hud.battle
		if not is_instance_valid(b) or get_tree().paused or b.phase != b.Phase.FIGHT or b._run_capture_input_closed(): return
		match action:
			"move", "follow": b.arm_field_order(action)
			"amove": b.arm_amove()
			"stop": b._order_stop()
			"hold": b._order_hold_position()
			"patrol": b.arm_patrol()

	func _process(_delta: float) -> void:
		if not is_visible_in_tree() or not is_instance_valid(hud.battle): return
		var b = hud.battle
		var lit: bool = b._field_order_armed == action or (action == "amove" and b._amove_armed) \
			or (action == "patrol" and b._patrol_armed)
		if not b.is_armed() and grouped:
			lit = recipients>0 and running>=recipients
		elif not b.is_armed():
			var u: SagaUnit = b.active_unit()
			if u != null:
				match action:
					"move": lit = u._state == SagaUnit.ST_MOVE
					"amove": lit = not u._patrolling and (u._state == SagaUnit.ST_AMOVE or u._resume_amove)
					"hold": lit = u._hold_order_active
					"patrol": lit = u._patrolling
					"follow": lit = u._state == SagaUnit.ST_FOLLOW
		if _lit != lit:
			_lit = lit
			queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var hot := is_hovered() or is_pressed()
		Tally.keycap(self,rect,accent,_lit,hot,is_pressed())
		var f := ThemeDB.fallback_font
		if grouped and running>0 and running<recipients:
			draw_line(Vector2(4.,size.y-2.),Vector2(4.+(size.x-8.)*running/recipients,size.y-2.),accent,2.)
		var key_w := clampf(f.get_string_size(_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 8, 16, size.x * 0.55)
		var key_box := Rect2(size.x - key_w - 4, (size.y - 18.0) * 0.5 if short else 4.0, key_w, 18)
		if not hud.touch_ui and not _key.is_empty():
			UITheme.cap(self,key_box,_key,Color("f1e4ca"),12,Color("0b161ab0"))
		var title := _label
		if grouped and Localize.locale in ["zh_CN","zh_TW"]:
			if action=="amove":title=Localize.text("攻移")
			if action=="hold":title=Localize.text("据守")
		if grouped and short and Localize.locale=="en":
			title={"move":"Move","amove":"Atk","stop":"Stop","hold":"Hold","patrol":"Patrol","follow":"Follow"}.get(action,title)
		if grouped and recipients<total:title+="·"+str(recipients)+("人" if hud.touch_ui and Localize.locale in ["zh_CN","zh_TW"] else "")
		if not short:
			UITheme.draw_compact_label(self, UITheme.locale_font(), Vector2(2, size.y - 7), title, size.x - 4, 16 if hud.touch_ui else 14, Color("f4e6c4"))
		var c := Vector2(key_box.position.x * 0.5, size.y * 0.5) if short else Vector2(size.x * 0.45, 21)
		if hud.touch_ui:
			c.x = size.x * 0.5
		var r := minf(9, key_box.position.x * 0.36) if short else 12.0
		if grouped:
			if not short:
				c.y=16.
				r=10.
			elif size.x>=71. and key_box.position.x>=47.:
				c.x=13.
				r=6.5
				var label_width := key_box.position.x - 23.
				var no_icon := UITheme.locale_font().get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x > label_width
				if no_icon:
					UITheme.draw_compact_label(self,UITheme.locale_font(),Vector2(1.,size.y*.5+5.),title,key_box.position.x-2.,13,UITheme.PAPER)
					return
				UITheme.draw_compact_label(self,UITheme.locale_font(),Vector2(22.,size.y*.5+5.),title,label_width,13,UITheme.PAPER)
			elif recipients<total:
				draw_string(f,Vector2(2,12),str(recipients),HORIZONTAL_ALIGNMENT_LEFT,20.,11,UITheme.PAPER)
		Tally.stamp(self,action,c+Vector2(1. if short and not grouped else .0,1. if is_pressed() else .0),r,hot or _lit)


## 命令卡通用按钮（建造菜单用）：标题 + 花费 + 可负担态；点击施放 spec.action
class CmdButton extends Control:
	const Emblems=preload("res://chronicle/interface/command_art90.gd")
	const NON_SLOT_COMMANDS := ["eject", "weapon", "back", "garrison", "cancel_train", "cancel_construction", "research", "train_page"]
	var hud = null
	var spec := {}
	var compact := false:
		set(value):
			compact = value
			_measure()
	var _press_ms := 0
	var _held := false
	var _tip_shown := false
	var _press_pos := Vector2.ZERO   # 触屏：按下位置（判定是否「拖出按钮」）
	var _aiming := false
	var _touch_dragging := false
	var _redraw_accum := 0.0
	var _draw_sig: Variant = null

	func _blocked_reason() -> String:
		if hud == null or hud.battle == null:
			return ""
		var kind:=String(spec.get("kind",""))
		if kind=="research" and hud.battle.outposts:
			var source=spec.get("bld")
			if not is_instance_valid(source):return ""
			if source._research_key!="":return Localize.text("正在研究科技")
			if not source._train_queue.is_empty():return Localize.text("训练中")
		if kind!="train":return ""
		if hud.battle.has_method("train_block_reason"):
			return String(hud.battle.call("train_block_reason", spec.get("bld"), String(spec.get("key", ""))))
		return String(spec.get("blocked", ""))

	func _wait_label(short:bool) -> String:
		var source=spec.get("bld")
		if not is_instance_valid(source):return ""
		if source._research_key!="":
			var seconds:=maxi(1,ceili(source._research_t))
			if short:return Localize.format_text("研究 %ds",seconds)
			var name_text:=Localize.text(String(Defs.TECHS.get(source._research_key,{}).get("name","科技")))
			return Localize.format_text("正在研究%s，剩余 %d 秒",[name_text,seconds])
		if spec.get("kind")=="research" and not source._train_queue.is_empty():
			if source.production_blocked:return Localize.text(source.production_wait_label())
			var left:=maxi(1,ceili(hud.battle._queued_training_seconds(source)))
			if short:return Localize.format_text("训练 %ds",left)
			return Localize.format_text("本营训练剩余 %d 秒，可取消排队后研究",left)
		return ""

	func _defense_warning(blocked:String) -> String:
		var kind:=String(spec.get("kind","build"))
		if kind not in ["train","research","build","trap","trade"]:return ""
		var wait_text:="" if blocked=="" else _wait_label(false)
		if wait_text.is_empty() and not blocked.is_empty() and blocked!=Localize.text("资源不足") and blocked!=Localize.text("人口已预占，需建民居"):
			return blocked
		var shortage:String=hud.defense_shortage(kind,String(spec.get("key","")),int(spec.get("cost_g",0)),int(spec.get("cost_w",0)))
		if wait_text=="":return shortage
		return wait_text if shortage=="" else wait_text+"\n"+shortage

	func _exit_tree() -> void:
		if is_instance_valid(hud) and is_instance_valid(hud._tip_panel) and hud._tip_owner==self:
			hud.hide_skill_tip(self)

	# 下单、撤单和翻页会在指针下重建指令卡。首帧就使用最终尺寸，避免连续点击落空。
	func _enter_tree() -> void:
		if hud != null and hud.touch_ui and spec.get("kind", "build") in ["cat", "repair", "garrison", "weapon"]:
			set_meta("desktop_wide_compact", compact)
			compact = true
		_measure()

	func _measure() -> void:
		var touch: bool = hud!=null and hud.touch_ui
		var target := (Vector2(74,68) if touch else Vector2(62,68)) if compact else (Vector2(88,104) if touch else Vector2(76,88))
		if custom_minimum_size!=target:
			custom_minimum_size = target

	func _init() -> void:
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(76, 88)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(_on_hover_in)
		mouse_exited.connect(_on_hover_out)

	func _process(delta: float) -> void:
		if _held and hud != null and hud.touch_ui:
			TouchCard.held(self)
		_redraw_accum += delta
		if _redraw_accum < 0.05:
			return
		_redraw_accum = 0.0
		var _t: bool = hud != null and hud.touch_ui
		var b = hud.battle if hud != null else null
		var bld = spec.get("bld", null)
		var bld_ok := is_instance_valid(bld)
		var q_sz: int = int(bld._train_queue.size()) if bld_ok else 0
		var tr_i := int(ceil(bld._train_t)) if (bld_ok and q_sz > 0) else 0
		var rs_key := String(bld._research_key) if bld_ok else ""
		var rs_i := int(ceil(bld._research_t)) if (bld_ok and rs_key != "") else 0
		var pb := bool(bld.production_blocked) if bld_ok else false
		var aff: bool = b != null and bool(b.can_afford(int(spec.get("cost_g", 0)), int(spec.get("cost_w", 0))))
		var blocked:=_blocked_reason()
		var sig := [aff, blocked, q_sz, tr_i, rs_key, rs_i, pb, get_index(), compact, _t, size, Localize.locale, Settings.command_key_labels(), Emblems.active(spec,b)]
		if sig != _draw_sig:
			_draw_sig = sig
			queue_redraw()
		# Only query reserved population for the hovered order. Update the
		# warning in place as supplies arrive, even while it remains unaffordable.
		if b!=null and b.outposts and hud._tip_owner==self:
			var warning:=_defense_warning(blocked)
			if warning!=hud._tip_warning.text:
				hud._tip_warning.text=warning
				hud._tip_warning.visible=not warning.is_empty()
				hud._tip_panel.reset_size()

	func _on_hover_in() -> void:
		queue_redraw()
		if hud == null or (hud.touch_ui and not _tip_shown):
			return
		var cg := int(spec.get("cost_g", 0))
		var cw := int(spec.get("cost_w", 0))
		var kind := String(spec.get("kind", "build"))
		var sub := Localize.text(String(spec.get("sub", "")))
		if sub == "":
			match kind:
				"train": sub = Localize.text("左键训练")
				"build": sub = Localize.text("左键选址放置")
				"research": sub = Localize.text("左键研究科技")
				"trade": sub = Localize.text("左键交易")
				"eject": sub = Localize.text("驻军全部冲出")
		if hud.touch_ui:
			match kind:
				"train":
					if sub in [Localize.text("左键训练"), Localize.text("左键训练（Shift 排队）")]:
						sub = ""
				"build": sub = Localize.text("拖动选址 → 松手建造（点「取消」放弃）")
				"trap": sub = Localize.text("拖动选址 → 松手布置（点「取消」放弃）")
				"back": sub = Localize.text("返回")
				"cancel_train": sub = Localize.text("排队·点撤单") + " · " + Localize.text("全额退还资源")
				"garrison": sub = Localize.text("点选建筑")
				"research":
					if sub == Localize.text("左键研究科技"):
						sub = Localize.text("研究")
		var _hide_cost: bool = false
		var foot := ""
		if (cg > 0 or cw > 0) and not _hide_cost:
			foot = Localize.format_text("花费　金 %d　木 %d", [cg, cw])
		var defense:=is_instance_valid(hud.battle) and hud.battle.outposts!=null
		var warning:=_defense_warning(_blocked_reason()) if defense else ""
		if defense and kind in ["train","research"]:
			var id:=String(spec.get("key",""))
			var detail:=""
			if kind=="train":
				var pop:=int(hud.battle._defs.get(id,{}).get("pop",1))
				detail=Localize.format_text("人口 %d　训练 %d 秒",[pop,ceili(hud.battle.train_time_for(id))])
			else:
				detail=Localize.format_text("研究 %d 秒",ceili(float(Defs.TECHS.get(id,{}).get("time",25.))))
			foot+=("　" if foot!="" else "")+detail
		# 点将悬浮卡：训练英雄时附上该英雄 4 技能速览（名字·kind·一句说明），点将前先看清 kit
		if kind == "train":
			var key := String(spec.get("key", ""))
			var source = spec.get("bld")
			if not hud.touch_ui and is_instance_valid(source) and hud.battle._can_batch_train(key) \
					and hud.battle._selected_producers_for(source, key).size() > 1:
				sub = Localize.text("Shift 点击 · 同类建筑各训练一名")
			var blocked := _blocked_reason()
			if not defense and blocked != "":
				foot += ("\n" if foot != "" else "") + Localize.text(blocked)
			var kit := _train_kit_summary(String(spec.get("key", "")))
			if kit != "":
				sub = (sub + "\n" + kit) if sub != "" else kit
		var tip_key := String(spec.get("key", ""))
		var tip_icon: Texture2D = Emblems.icon(spec)
		if kind == "train" or kind == "cancel_train": tip_icon = Art.ui_portrait_texture(tip_key)
		elif kind == "build": tip_icon = Art.building_texture(tip_key)
		elif kind == "trap": tip_icon = Art.trap_texture(tip_key)
		hud.show_skill_tip(self, get_global_rect(), Localize.text(String(spec.get("label", ""))), sub, foot, Color("ffd866"), tip_icon, warning)

	func _on_hover_out() -> void:
		queue_redraw()
		if hud != null and (not hud.touch_ui or not _held):
			hud.hide_skill_tip(self)

	const KIND_LABEL := {
		"smite": "范围", "line_nuke": "直线", "sector_nuke": "扇形", "bolt": "单体弹", "hook": "钩", "pull": "拉",
		"swap": "换位", "blink": "闪现", "charge": "冲锋", "channel": "引导", "invis": "隐身", "transform": "变身",
		"summon": "召唤", "ward": "立桩", "shield": "护盾", "rally": "鼓舞", "haste": "加速", "heal_wave": "治疗",
		"passive": "被动", "chrono": "定身", "fire_dot": "灼烧", "fire_line": "火线", "black_rain": "黑雨",
			"global_nuke": "全图", "chain_nuke": "连锁", "atkspeed": "狂暴", "self_buff": "自强", "knockback": "击退",
			"weapon_toggle": "换武", "drag": "拖拽", "fissure": "地裂", "echo": "回响", "orbit_axes": "环刃",
			"hua_pin_target": "五连射", "hua_snipe": "狙杀",
		"drunk_buff": "醉拳", "drunk_god": "醉神", "slow_aura": "减速环", "ice_wall": "冰墙", "debuff": "削弱",
		"lin_guard": "反刺", "lin_duel": "点将",
	}

	## 点将悬浮卡：某英雄 4 技能速览——每行「Q/W/E/R 技能名〔类别〕」。非英雄/无 abilities → 空串。
	func _train_kit_summary(key: String) -> String:
		var d: Dictionary = Defs.UNITS.get(key, {})
		var abils: Array = d.get("abilities", [])
		if abils.is_empty():
			return ""
		var slots := Settings.command_key_labels()
		var lines := PackedStringArray()
		for i in range(abils.size()):
			var ad: Dictionary = Defs.ABILITIES.get(String(abils[i]), {})
			if ad.is_empty():
				continue
			var kd := String(ad.get("effect", {}).get("kind", ""))
			var kl: String = Localize.text(KIND_LABEL.get(kd, kd))
			var slot: String = slots[i] if i < slots.size() else "·"
			if hud != null and hud.touch_ui:
				slot = str(i + 1)
			var pas := Localize.text("·被动") if bool(ad.get("passive", false)) and kl!=Localize.text("被动") else ""
			lines.append("%s %s〔%s%s〕" % [slot, Localize.text(String(ad.get("name", ""))), kl, pas])
		return "\n".join(lines)

	## 返回按钮矢量图标：左指箭头（无专属美术，画干净的几何图标而非汉字）
	func _draw_back_icon(r: Rect2, col: Color) -> void:
		var c := r.position + r.size * 0.5
		var w := r.size.x * 0.30
		var h := r.size.y * 0.24
		var th := maxf(2.5, r.size.x * 0.09)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(-w, 0), c + Vector2(-w * 0.05, -h), c + Vector2(-w * 0.05, h)]), col)  # 三角箭头
		draw_line(c + Vector2(-w * 0.05, 0), c + Vector2(w, 0), col, th)                        # 箭杆

	## 维修按钮矢量图标：锤子（斜柄 + 锤头）
	func _draw_repair_icon(r: Rect2, col: Color) -> void:
		var c := r.position + r.size * 0.5
		var s := minf(r.size.x, r.size.y)
		var th := maxf(2.5, s * 0.11)
		var grip0 := c + Vector2(s * 0.22, s * 0.28)     # 柄尾(右下)
		var grip1 := c + Vector2(-s * 0.08, -s * 0.06)   # 柄端(近锤头)
		draw_line(grip0, grip1, col, th)                 # 锤柄
		var dir := (grip1 - grip0).normalized()
		var perp := dir.rotated(PI * 0.5) * s * 0.20
		var along := dir * s * 0.13
		draw_colored_polygon(PackedVector2Array([        # 锤头(矩形块)
			grip1 + perp - along, grip1 - perp - along, grip1 - perp + along, grip1 + perp + along]), col)

	func _draw() -> void:
		var f := UITheme.locale_font()
		var b = hud.battle if hud != null else null
		var cg := int(spec.get("cost_g", 0))
		var cw := int(spec.get("cost_w", 0))
		var aff: bool = b != null and b.can_afford(cg, cw)
		var blocked := _blocked_reason()
		aff = aff and blocked == ""
		var kind := String(spec.get("kind", "build"))
		var key := String(spec.get("key", ""))
		var accent := Color(0.55, 0.42, 0.22)
		var glyph := Localize.text("建")
		var emblem:=Emblems.icon(spec)
		var tex: Texture2D = emblem
		if kind == "train":
			accent = Color(0.45, 0.55, 0.32); glyph = Localize.text("练"); tex = Art.ui_portrait_texture(key)   # 有头像优先用头像(干净)，无则退回走图
		elif kind == "build":
			tex = Art.building_texture(key)
		elif kind == "trap":
			accent = Color(0.6, 0.45, 0.25); glyph = String(spec.get("label", Localize.text("陷"))).substr(0, 1); tex = Art.trap_texture(key)
		elif kind == "back":
			accent = Color(0.4, 0.4, 0.42); glyph = Localize.text("返")
		elif kind == "research":
			accent = Color(0.45, 0.4, 0.62); glyph = Localize.text("研")
		elif kind == "train_page":
			accent = Color(0.4, 0.42, 0.5); glyph = Localize.text("页")
		elif kind == "trade":
			accent = Color(0.6, 0.5, 0.2); glyph = Localize.text("易")
		elif kind == "eject":
			accent = Color(0.6, 0.3, 0.25); glyph = Localize.text("出")
		elif kind == "repair":
			accent = Color(0.3, 0.55, 0.62); glyph = Localize.text("修")
		elif kind == "weapon":
			accent = Color(0.42, 0.5, 0.62); glyph = Localize.text("刀") if bool(spec.get("melee", false)) else Localize.text("弓")
		elif kind == "garrison":
			accent = Color(0.42, 0.45, 0.72); glyph = Localize.text("驻")
		elif kind == "cancel_construction":
			accent = Color(0.66, 0.28, 0.24)
			glyph = "×"
		elif kind == "cancel_train":
			accent = Color(0.66, 0.28, 0.24); glyph = "×"; tex = Art.ui_portrait_texture(key)   # 队列图标同样优先用头像
		if get_viewport().gui_get_hovered_control()==self:
			UITheme.surface(self,Rect2(Vector2.ZERO,size),Color("478e7c56"),10)
		var big: bool = hud != null and hud.touch_ui
		var ir: Rect2
		if compact:
			var isz := minf(size.x-8.,size.y-33.)
			ir = Rect2(roundf((size.x-isz)*.5),1.,isz,isz)
		else:
			ir = Rect2(14, 6, 60, 60) if big else Rect2(12, 5, 52, 52)
		var gsc := ir.size.x / 52.0
		draw_circle(ir.get_center(),ir.size.x*.5,Color("224548").lerp(accent,.3 if aff else .12),true,-1.,true)
		if tex != null:
			UITheme.disk(self,tex,ir,Color.WHITE if aff else Color("827d76"))
		else:
			var icol := UITheme.PAPER if aff else Color("96aba2")
			if kind == "back":
				_draw_back_icon(ir, icol)        # 返回：左箭头矢量图标
			elif kind == "repair":
				_draw_repair_icon(ir, icol)      # 维修：锤子矢量图标
			elif kind == "research":
				var center := ir.get_center()
				for dir in [-1,1]:
					var spread := Vector2(dir*ir.size.x*.29,0)
					var half := Vector2(0,ir.size.x*.192)
					var far := center+spread-Vector2(0,2.4)
					draw_colored_polygon(PackedVector2Array([center-half,far-half,far+half,center+half]),icol)
					for line in [-1,0,1]:
						var offset := Vector2(0,line*ir.size.x*.09)
						draw_line(center.lerp(far,.24)+offset,center.lerp(far,.8)+offset,Color("304549"),1.,true)
				draw_line(center-Vector2(0,6.),center+Vector2(0,7.),Color("466560"),1.,true)
			else:
				draw_string(f, Vector2(ir.position.x, ir.position.y + ir.size.y * 0.71), glyph, HORIZONTAL_ALIGNMENT_CENTER, ir.size.x, int(30 * gsc), icol)
		# 名称（y 随按钮高度，desktop 88→69、touch 104→85）
		var caption:=Localize.text(String(spec.get("label","")))
		if kind=="research" and key=="tech_age3" and not Localize.is_wide_locale() and size.x<92:
			caption=Localize.text("替天行道")
		UITheme.draw_compact_label(self, f, Vector2(3, size.y - 18), caption, size.x - 6, (12 if compact else (15 if big else 13)),
			UITheme.PAPER if aff else Color("94ac9e"))
		# 底行：花费；生产/研究中则显示进度。竞技场沙盒资源无限 → 隐藏金木花费（信息噪声）。
		var _hide_cost: bool = false
		var info := ""
		if cg > 0 and not _hide_cost:
			info += Localize.format_text("金%d ", cg)
		if cw > 0 and not _hide_cost:
			info += Localize.format_text("木%d", cw)
		var price_text:=info
		if kind == "eject":
			info = Localize.text("驻军全出")
		elif kind == "cancel_construction":
			info = Localize.text("全额退还资源")
		elif kind == "repair":
			info = Localize.text("修受损建筑")
		elif kind == "weapon":
			info = Localize.text("+10%吸血") if bool(spec.get("melee", false)) else Localize.text("可拔刀")
		elif kind == "garrison":
			info = Localize.text("点选建筑")
		elif kind == "cat":
			info = Localize.text("▸ 展开")
		elif kind == "back":
			info = Localize.text("◂ 返回")
		elif kind == "train_page":
			info = Localize.text(String(spec.get("label", "")))
		elif kind == "trap":
			info = "" if _hide_cost else ((Localize.format_text("金%d ", cg) if cg > 0 else "") + (Localize.format_text("木%d", cw) if cw > 0 else ""))
		elif kind == "research":
			var rb = spec.get("bld", null)
			if is_instance_valid(rb) and rb._research_key != "":
				info = Localize.format_text("研究 剩%ds", int(ceil(rb._research_t)))
		elif kind == "cancel_train":
			var cb = spec.get("bld", null)
			if int(spec.get("index", -1)) == 0 and is_instance_valid(cb):
				info = cb.production_wait_label() if cb.production_blocked else "%d s"%ceili(cb._train_t)
			else:
				info = Localize.text("排队·点撤单")
		if blocked != "":
			info = Localize.text(blocked)
			if b!=null and b.outposts:
				var waiting:=_wait_label(true)
				if waiting!="":info=waiting
				elif blocked==Localize.text("资源不足"):info=price_text
				elif blocked==Localize.text("人口已预占，需建民居"):info=Localize.text("人口不足")
				elif blocked==Localize.text("已达英雄数量上限"):info=Localize.text("英雄已满")
				elif blocked==Localize.text("生产队列已满"):info=Localize.text("队列已满")
		# 撤单图标：右上角红 × 角标，提示「点我取消」
		if kind == "cancel_train":
			var bdg := Rect2(ir.position.x + ir.size.x - 17, ir.position.y, 17, 17)
			draw_rect(bdg, Color(0.72, 0.14, 0.11, 0.92))
			draw_string(f, Vector2(bdg.position.x + 3, bdg.position.y + 14), "×", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1))
		var price_pixels:=11 if compact else (13 if big else 12)
		if not price_text.is_empty() and info==price_text and b!=null and b.outposts:
			_price(f,cg,cw,price_pixels,b)
		else:
			UITheme.draw_compact_label(self, f, Vector2(1, size.y - 3), info, size.x - 2, price_pixels,
				UITheme.PAPER_DARK if aff else UITheme.DANGER)
		# 快捷键键帽（Q/W/E/R，与 _command_hotkey 槽位一致）。非槽位命令不画键帽。
		var slot := get_index()
		if slot < 4 and kind not in NON_SLOT_COMMANDS and not (hud != null and hud.touch_ui):
			var keyc:=Settings.keycap_label("command_"+str(slot))
			var key_width:=clampf(f.get_string_size(keyc,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+8.,21.,minf(51.,size.x-2.))
			UITheme.cap(self,Rect2(size.x-key_width,0,key_width,19),keyc,UITheme.PAPER,13)
		if emblem:
			Emblems.surround(self,ir,aff,Emblems.active(spec,b),String(spec.get("give","")))
		else:
			draw_arc(ir.get_center(),ir.size.x*.5,0.,TAU,48,Color(UITheme.JADE,.51 if aff else .2),1.1,true)

	# Preserve every digit, including when both prices have three figures.
	func _price(f:Font,g:int,w:int,px:int,match_host:SagaBattle)->void:
		var wide:=Localize.is_wide_locale()
		var first:=(("G" if wide else Localize.text("金"))+str(g)) if g>0 else ""
		var second:=(("W" if wide else Localize.text("木"))+str(w)) if w>0 else ""
		var gap:=3. if g>0 and w>0 else 0.
		var left:=0.
		var total:=0.
		while true:
			left=f.get_string_size(first,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
			total=left+gap+f.get_string_size(second,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
			if total<=size.x-1. or px<=9:break
			px-=1
		var base:=Vector2(roundf((size.x-total)*.5),size.y-3)
		if g>0:draw_string(f,base,first,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("f1d38f") if match_host.can_afford(g,0) else UITheme.DANGER)
		if w>0:draw_string(f,base+Vector2(left+gap,0),second,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("a4dbbc") if match_host.can_afford(0,w) else UITheme.DANGER)

	func _execute(batch_requested := false) -> void:
		if hud == null or hud.battle == null:
			return
		var kind := String(spec.get("kind", "build"))
		if kind == "train":
			hud.battle.queue_train_multi(spec.get("bld", null), String(spec.get("key", "")), batch_requested)
		elif kind == "research":
			hud.battle.queue_research(spec.get("bld", null), String(spec.get("key", "")))
			hud.refresh_command()
		elif kind == "trade":
			hud.battle.do_trade(String(spec.get("give", "wood")))
		elif kind == "eject":
			hud.battle.ungarrison(spec.get("bld", null))
		elif kind == "repair":
			hud.battle.arm_repair()
		elif kind == "garrison":
			hud.battle.arm_garrison()
		elif kind == "weapon":
			hud.battle.toggle_hero_melee(spec.get("hero", null))
		elif kind == "cancel_construction":
			var site = spec.get("bld")
			if hud._offers_construction_cancel(site) and hud.battle.active_unit() == site:
				hud.battle.cancel_construction(site)
		elif kind == "cancel_train":
			hud.battle.cancel_train(spec.get("bld", null), int(spec.get("index", -1)))
		elif kind == "cat":
			hud.battle._open_worker_cat(String(spec.get("cat", "")))
		elif kind == "back":
			hud.battle._worker_back()
		elif kind == "trap":
			hud.battle.arm_trap(String(spec.get("key", "")))
		elif kind == "train_page":
			hud.battle.hall_page_turn(int(spec.get("dir", 1)))
		else:
			hud.battle.arm_build(String(spec.get("key", "")))

	func _gui_input(event: InputEvent) -> void:
		var is_btn: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
		if hud == null or not hud.touch_ui:
			if is_btn and event.pressed:   # 桌面：按下即执行（hover 出说明；建造/陷阱随后点地图）
				_execute(event.shift_pressed)
			if is_btn:
				accept_event()
			return
		TouchCard.input(self, event, false)


## PC-only inspection. Pin the spell identity, not a transient command button,
## a hotkey or a gameplay order. A different card can temporarily preview its
## own reach. A later selection can still find the original hero and skill.
var _pinned_caster := 0
var _pinned_spell := ""

func spell_pinned(unit: SagaUnit, aid: String) -> bool:
	return _pinned_caster != 0 and not touch_ui and Settings.show_range_rings \
		and is_instance_valid(unit) and unit.get_instance_id() == _pinned_caster and aid == _pinned_spell

func measure_reach(unit: SagaUnit, slot: int) -> float:
	if touch_ui or not Settings.show_range_rings or not is_instance_valid(unit) \
			or unit != battle._active or not unit.selected or unit.hp <= 0.0 or unit.garrisoned \
			or slot < 0 or slot >= unit.slot_count() or unit.faction != SagaUnit.FACTION_LIANG:
		return 0.0
	var skill: Dictionary = unit.ability_slots[slot]
	if int(skill.rank) < 1 or (bool(skill.passive) and not unit.slot_has_active(slot)):
		return 0.0
	var limit: float = battle.ability_cast_range(unit, battle.ability_def(skill.id))
	return limit if is_finite(limit) and limit > 0.0 and limit <= 7500.0 else 0.0

func toggle_reach(unit: SagaUnit, slot: int) -> void:
	if measure_reach(unit, slot) <= 0.0 or battle._touch_mode or get_tree().paused:
		return
	var aid: String = unit.ability_slots[slot].id
	if spell_pinned(unit, aid):
		_pinned_caster = 0
		_pinned_spell = ""
	else:
		_pinned_caster = unit.get_instance_id()
		_pinned_spell = aid
	# The other icon loses its mark immediately, including while cooling.
	for cell in _skill_bar.get_children():
		if cell is HeroSlotButton: cell.queue_redraw()

func card_reach() -> float:
	if touch_ui or not Settings.show_range_rings or not visible or battle._touch_mode \
			or battle.is_armed() or get_tree().paused or is_instance_valid(battle._inspect_unit):
		return 0.0
	var current: SagaUnit = battle._active
	if not is_instance_valid(current):
		return 0.0
	if is_instance_valid(_tip_owner) and _tip_owner is HeroSlotButton and _tip_owner.hero == current \
			and _tip_owner.is_visible_in_tree() and get_viewport().gui_get_hovered_control() == _tip_owner:
		var preview := measure_reach(current, _tip_owner.slot)
		if preview > 0.0:
			return preview
	if _pinned_caster == current.get_instance_id():
		for i in current.slot_count():
			if current.ability_slots[i].id == _pinned_spell:
				return measure_reach(current, i)
	return 0.0

## 英雄技能槽按钮：名称 + 等级点 + 冷却 + 学习(+)；点击施放/学习
const SkillBadge = preload("res://chronicle/interface/skill_badge.gd")
class HeroSlotButton extends SkillBadge:
	var hud = null
	var hero: SagaUnit = null
	var slot := 0
	var hotkey := ""
	var compact := false      # 右侧技能轨用紧凑尺寸
	var desktop_dense := false
	var display_only := false # 纯被动本体只读；独立「+」热区仍允许学习
	var roster_ability_id := "" # 阵亡固定槽的只读技能图标
	var _press_ms := 0
	var _held := false
	var _tip_shown := false
	var _press_pos := Vector2.ZERO
	var _aiming := false
	var _touch_dragging := false

	var _redraw_accum := 0.0
	var _draw_sig: Variant = null
	# 弧线按像素精度前进，说明只在文字或技能状态变化时刷新。
	var _arc_sample := -1

	func _init() -> void:
		# 紧凑技能图标：色块徽记 + 技能名；等级/冷却/被动叠在图标上，详细说明走「悬浮说明卡」
		custom_minimum_size = Vector2(76, 88)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(_on_hover_in)
		mouse_exited.connect(_on_hover_out)

	func _process(delta: float) -> void:
		if _held and hud != null and hud.touch_ui:
			TouchCard.held(self)
		_redraw_accum += delta
		var cadence := 1./30. if _arc_sample>=0 else .05
		if _redraw_accum < cadence:
			return
		_redraw_accum = fmod(_redraw_accum,cadence)
		var target_cursor := Control.CURSOR_ARROW if display_only else Control.CURSOR_POINTING_HAND
		if mouse_default_cursor_shape != target_cursor:
			mouse_default_cursor_shape = target_cursor
		var target_sz: Vector2 = (hud._skill_rail_cell if compact else Vector2(88, 104)) if (hud != null and hud.touch_ui) else (Vector2(76, 68) if desktop_dense else Vector2(76, 88))
		if custom_minimum_size != target_sz:
			custom_minimum_size = target_sz
		var valid := is_instance_valid(hero) and slot < hero.slot_count()
		var sig: Array
		var arc_sample := -1
		if valid:
			var s_d: Dictionary = hero.ability_slots[slot]
			var cd_l := float(s_d["cd_t"])
			var cd_i := int(ceil(cd_l)) if cd_l > 0.0 else 0
			var max_ch := hero.slot_max_charges(slot)
			var ch := hero.slot_charges(slot) if max_ch > 0 else 0
			var recharge := hero.slot_recharge_left(slot) if max_ch>0 and ch<=0 else 0.
			var rch_i := ceili(recharge)
			if (cd_l>0. or recharge>0.) and is_visible_in_tree():
				var full := hero.slot_cd(slot) if cd_l>0. else hero.slot_charge_recovery(slot)
				arc_sample = roundi(192.*clampf((cd_l if cd_l>0. else recharge) / maxf(.01,full),0.,1.))
			var cmd_st: Dictionary = hud._hero_skill_state(hero, slot) if (hud != null and hud.battle != null) else {}
			if cmd_st.get("state","")=="casting" and is_visible_in_tree():
				arc_sample=roundi(192.*_wind_progress(cmd_st))
			sig = [true, String(s_d["id"]), int(s_d["rank"]), cd_i, ch, rch_i,
				hero.slot_cast_sequence(slot) if max_ch > 0 else 0, hero.can_learn(slot),
				hud.battle.is_cast_pending(hero, slot) if (hud != null and hud.battle != null) else false,
				String(cmd_st.get("state", "")), String(cmd_st.get("label", "")),
				hotkey, compact, desktop_dense, display_only, size, Localize.locale, Settings.show_cooldown, hero.training_ready(slot),
				hud != null and hud.spell_pinned(hero, s_d.id)]
		else:
			sig = [false, roster_ability_id, hotkey, size, Localize.locale]
		if arc_sample != _arc_sample:
			_arc_sample = arc_sample
			queue_redraw()
		if sig != _draw_sig:
			_draw_sig = sig
			queue_redraw()
			if hud!=null and hud._tip_owner==self:
				if valid:_on_hover_in()
				else:hud.hide_skill_tip(self)

	func _exit_tree() -> void:
		if is_instance_valid(hud) and is_instance_valid(hud._tip_panel) and hud._tip_owner == self:
			hud.hide_skill_tip(self)

	func _on_hover_in() -> void:
		queue_redraw()
		if hud == null or (hud.touch_ui and not _tip_shown) or hud.battle == null or not is_instance_valid(hero) or slot >= hero.slot_count():
			return
		var s: Dictionary = hero.ability_slots[slot]
		var ad: Dictionary = hud.battle.ability_def(String(s["id"]))
		var passive := bool(s["passive"])
		var has_active: bool = hero.slot_has_active(slot)
		var rank := int(s["rank"])
		var cd := SkillInfo.numeric(hero.slot_cd(slot))
		var max_charges := hero.slot_max_charges(slot)
		var foot := ""
		if rank <= 0:
			foot = Localize.text("未学习 · 点图标右下「＋」学习（消耗技能点）")
		elif passive and not has_active:
			foot = Localize.text("常驻被动 · 无需施放")
			if s.id == "guan_sheng_w":
				foot = Localize.text("被动") + " · " + Localize.text("冷却") + " " + cd + " s"
		elif max_charges > 0:
			var variants: Array = ad.get("effect", {}).get("banner_variants", [])
			var next_kind := String(variants[hero.slot_cast_sequence(slot) % variants.size()]) if not variants.is_empty() else ""
			var next_label := Localize.text("忠") if next_kind == "loyalty" else (Localize.text("义") if next_kind == "righteous" else "")
			var period:=0. if hero.training_ready(slot) else hero.slot_charge_recovery(slot)
			foot = Localize.format_text("每 %s 秒恢复 1 点", SkillInfo.numeric(period)) if period>0. else Localize.text("立即恢复")
			if hud.touch_ui:
				foot += " · %d/%d · " % [hero.slot_charges(slot), max_charges] + Localize.format_text("等级 %d", rank) + "/3"
			else:
				foot += " · "+Localize.format_text("当前 %d/%d · 等级 %d/3 · 热键 %s",[hero.slot_charges(slot),max_charges,rank,hotkey])
			if next_label!="":foot+=Localize.text(" · 下一面「%s」") % next_label
		else:
			foot = Localize.format_text("冷却 %s 秒 · 等级 %d/3 · 热键 %s", [cd, rank, hotkey])
			if hud.touch_ui:
				foot = Localize.text("冷却") + " " + cd + "s · " + Localize.format_text("等级 %d", rank) + "/3"
			if passive and has_active:foot=Localize.text("常驻被动 + 主动")+" · "+foot
		var aid:=String(s["id"])
		var body:=SkillInfo.parameters(aid,ad,Defs.ABILITIES.get(aid,{})) if Campaign.custom_defense else ""
		if body.is_empty():
			body=Defs.ability_desc(aid,rank,ad)
			var detail := SkillInfo.defense_levels(aid, ad) if hud.battle.outposts != null else Defs.ability_levels(aid, ad)
			if detail!="":
				body+=Localize.text("\n〔1/2/3级〕")+detail
		hud.show_skill_tip(self, get_global_rect(), Localize.text(String(ad.get("name", ""))),
			body, foot, ad.get("color", Color.WHITE), _ability_art_icon(String(s["id"])))

	func _on_hover_out() -> void:
		queue_redraw()
		if hud != null and (not hud.touch_ui or not _held):
			hud.hide_skill_tip(self)

	func _draw() -> void:
		if not is_instance_valid(hero):
			_draw_roster_empty()
			return
		if hud == null or hud.battle == null or slot >= hero.slot_count():
			return
		var f := ThemeDB.fallback_font
		var s: Dictionary = hero.ability_slots[slot]
		var ad: Dictionary = hud.battle.ability_def(String(s["id"]))
		var col: Color = ad.get("color", Color.WHITE)
		var passive: bool = bool(s["passive"])
		var rank: int = int(s["rank"])
		var learned := rank > 0
		var max_charges := hero.slot_max_charges(slot)
		var charges := hero.slot_charges(slot) if max_charges > 0 else 0
		var recharge_left := hero.slot_recharge_left(slot) if max_charges > 0 else 0.0
		var nm := Localize.text(String(ad.get("name", "")))
		var big: bool = hud.touch_ui
		var ir := _icon_rect()
		var mid := ir.get_center()
		var radius := ir.size.x*.5
		var ds := ir.size.x/52.
		var ability_id := String(s["id"])
		var art_tex := _ability_art_icon(ability_id)
		var castable: bool = (not passive) or hero.slot_has_active(slot)
		var cd_left := float(s["cd_t"])
		var pending: bool = hud.battle.is_cast_pending(hero,slot)
		var command_state: Dictionary = hud._hero_skill_state(hero,slot)
		var state_name := String(command_state.get("state","ready"))
		var state_label := Localize.text(String(command_state.get("label","")))
		var charge_empty := max_charges>0 and charges<=0
		var cooling := (castable or ability_id=="guan_sheng_w") and learned and (pending or cd_left>0. or charge_empty)
		var selected := state_name in ["aiming","approaching","casting"]
		var hover := get_viewport().gui_get_hovered_control()==self
		var tone := UITheme.JADE if learned else Color("86a49b")
		if passive:
			tone = UITheme.PAPER_DARK
		if selected or hover:
			var finger := Color("edc587") if selected else Color("97dec8")
			draw_circle(mid,radius+4.,Color(finger,.139),true,-1.,true)
			draw_circle(mid,radius+2.96,Color(finger,.218),true,-1.,true)
			tone = UITheme.WARNING if selected else UITheme.PAPER
		draw_circle(mid,radius+2.,Color("04191de0"),true,-1.,true)
		var under := Color("24504e").lerp(col,.2 if learned else .06)
		draw_circle(mid,radius,under,true,-1.,true)
		if art_tex:
			UITheme.disk(self,art_tex,ir.grow(-1.),Color.WHITE if learned else Color("c4c7c1ce"))
		else:
			var token := String(ICON_TOKENS.get(ability_id,""))
			if token=="":
				token = String(KIND_ICON.get(String(ad.get("effect",{}).get("kind","")),""))
			if token!="":
				_draw_ability_icon(token,ir.grow(-4.),col,learned)
			else:
				draw_string(f,Vector2(ir.position.x,mid.y+9.*ds),nm.left(1),HORIZONTAL_ALIGNMENT_CENTER,ir.size.x,int(27*ds),tone)
		Tally.rim(self,mid,radius+1.94,selected or hover or passive,Color.WHITE if learned or hover else Color("99a7a3"))
		if selected or hover:
			draw_arc(mid,radius+1.41,0.,TAU,60,tone,1.33 if selected else 1.03,true)
		# 前摇与引导用金环走完一周。冷却用较冷的银青环，数字只在图标内出现一次。
		# 命令面板的绘制只读物理步，不推进计时器，也不会重新发出指令。
		var single_line := big and compact and size.y<62.
		var casting := state_name=="casting" and castable and learned
		if not learned:
			draw_circle(mid,radius-.65,Color("0a181826") if hero.can_learn(slot) or hover else Color("0a181855"),true,-1.,true)
		elif casting:
			draw_arc(mid,radius-.23,.0,TAU,72,Color("102022"),3.64*ds,true)
			draw_circle(mid,radius-1.85*ds,Color("300f1131"),true,-1.,true)
			var phase := _wind_progress(command_state)
			_dial(mid,radius-.67,phase,Color("ffc35e"),3.05*ds)
			if single_line:
				draw_circle(mid,radius-2.,Color("060e144f"),true,-1.,true)
				UITheme.draw_compact_label(self,f,Vector2(ir.position.x,mid.y+5.*ds),state_label,ir.size.x,roundi(14.*ds),UITheme.PAPER)
		elif cooling:
			var remaining := cd_left if cd_left>0. else recharge_left
			var full := hero.slot_cd(slot) if cd_left>0. else hero.slot_charge_recovery(slot) if max_charges>0 else 1.
			var progress := 1.-clampf(remaining/maxf(.01,full),0.,1.)
			var arc := 1.5*PI-TAU*(1.-progress)
			# 余下时间是暗扇面，已经走过的部分显出原画。
			draw_circle(mid,radius-.3,Color("04131956"),true,-1.,true)
			if progress<.998:
				draw_arc(mid,radius*.5,arc,PI*1.5,maxi(4,ceili(64.*(1.-progress))),Color("030a0fc2"),radius-.1,true)
			_dial(mid,radius-.65,progress,Color("aad8cf"),2.27*ds)
			if Settings.show_cooldown:
				var value := str(ceili(remaining))
				var number_size := roundi((20. if value.length()>2 else 23.)*ds)
				var at := Vector2(ir.position.x,mid.y+number_size*.36).round()
				draw_string_outline(f,at,value,HORIZONTAL_ALIGNMENT_CENTER,ir.size.x,number_size,4,Color("061012df"))
				draw_string(f,at,value,HORIZONTAL_ALIGNMENT_CENTER,ir.size.x,number_size,UITheme.PAPER)
		if castable and learned and state_name=="controlled":
			draw_circle(mid,radius,Color("5e120858"),true,-1.,true)
			draw_arc(mid,radius-.55,.0,TAU,64,Color("fa8966a6"),1.3*ds,true)
			if single_line and not cooling:
				UITheme.draw_compact_label(self,f,Vector2(ir.position.x,mid.y+5.),state_label,ir.size.x,14,UITheme.WARNING)
		elif state_name=="busy":
			draw_circle(mid,radius,Color("0c1a248c"),true,-1.,true)
		if max_charges>0 and learned:
			for ci in max_charges:
				var cp := mid+Vector2(-radius+2.,(float(ci)-float(max_charges-1)*.5)*9.*ds)
				draw_circle(cp,4.7*ds,Color("0a1818"),true,-1.,true)
				draw_circle(cp,3.4*ds,UITheme.WARNING if ci<charges else Color("537067"),true,-1.,true)
			var variants: Array = ad.get("effect",{}).get("banner_variants",[])
			if not variants.is_empty():
				var next_kind := String(variants[hero.slot_cast_sequence(slot)%variants.size()])
				UITheme.cap(self,Rect2(0,2,18,18),Localize.text("忠" if next_kind=="loyalty" else "义"),UITheme.PAPER_DARK,12)
		if learned and not big and hud.spell_pinned(hero, ability_id):
			var mark := mid + Vector2(-.71, -.71) * radius
			var ink := Color("89ddf7")
			draw_circle(mark, 6.2 * ds, Color("0b232b"), true, -1., true)
			draw_arc(mark, 4.3 * ds, 0., TAU, 20, ink, 1.4, true)
			draw_circle(mark, 1.55 * ds, ink, true, -1., true)
		var name_y := size.y-(3. if single_line else 15. if compact or desktop_dense else 17.)
		var name_px := 11 if desktop_dense or compact else 15 if big else 14
		# PC 格间距各借 1 像素，留下 4 像素间隙，不改变选取框。
		var inset := -1. if not big else 2.
		var caption_width := size.x-inset*2.
		var caption:=DesktopInk.short_skill(nm,floori(caption_width/11.))
		var name_ink := UITheme.PAPER if learned else UITheme.PAPER_MUTED
		UITheme.draw_compact_label(self,f,Vector2(inset,name_y),caption,caption_width,name_px,name_ink)
		# 说明文字与三枚等级钉共享同一行。瞄准或施法不会把钉子移到图标上，
		# 四个槽也不再逐个重复沉默。冷却基准留在悬停/长按的技能说明中。
		var st := ""
		if castable and learned and state_name in ["aiming","approaching","casting"]:
			st = state_label
		elif not learned and hero.can_learn(slot):
			st = Localize.text("可学 +").trim_suffix("+").strip_edges()
		elif not learned:
			st = Localize.text("未学")
		elif max_charges>0:
			st = Localize.format_text("能量 %d/%d",[charges,max_charges])
		if not single_line and not st.is_empty():
			var status_ink := UITheme.WARNING if selected or hero.can_learn(slot) else UITheme.PAPER_MUTED
			UITheme.draw_compact_label(self,f,Vector2(1,size.y-2.),st,size.x-2.,10 if compact else 11 if desktop_dense else 12,status_ink)
		# 仅当原本就缺少说明行时，等级固定嵌入图标底沿。
		var wrap := single_line or max_charges>0
		if wrap or st.is_empty():
			var pin_scale := ds if wrap else minf(1.,ds*1.12)
			var pin_y := mid.y+radius-2.5*ds if wrap else size.y-(6.5 if compact or desktop_dense else 7.5)
			for i in 3:
				var pos := Vector2(mid.x+(i-1)*9.*pin_scale,pin_y)
				draw_circle(pos,3.74*pin_scale,Color("070f12"),true,-1.,true)
				draw_circle(pos,2.42*pin_scale,UITheme.PAPER_DARK if i<rank else Color("405553"),true,-1.,true)
				if i<rank:draw_circle(pos+Vector2(-.4,-.69)*pin_scale,1.22*pin_scale,Color("fff1c7"),true,-1.,true)
		if not castable and not single_line:
			var inherent := Localize.text("被动")
			var box := Rect2(maxf(.0,size.x-33.),1.,33.,16.)
			UITheme.cap(self,box,inherent,UITheme.PAPER_DARK,10)
		if hotkey!="" and castable and not big:
			var width := clampf(f.get_string_size(hotkey,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+9.,20.,40.)
			UITheme.cap(self,Rect2(size.x-width,0,width,19),hotkey,UITheme.PAPER,13)
		if hero.can_learn(slot):
			var pc := _learn_plus_center()
			var pr := _learn_plus_radius()
			draw_circle(pc,pr+1.,Color("0a2226"),true,-1.,true)
			draw_circle(pc,pr,UITheme.WARNING,true,-1.,true)
			draw_line(pc-Vector2.RIGHT*pr*.55,pc+Vector2.RIGHT*pr*.55,UITheme.INK,2.,true)
			draw_line(pc-Vector2.UP*pr*.55,pc+Vector2.UP*pr*.55,UITheme.INK,2.,true)

	static func _wind_progress(state: Dictionary) -> float:
		return 1.-clampf(float(state.get("remaining",0.))/maxf(.001,float(state.get("span",0.))),0.,1.)

	func _dial(mid: Vector2, radius: float, phase: float, color: Color, pen: float) -> void:
		if phase<=.001:return
		var angle := -PI*.5+TAU*phase
		var head := mid+Vector2.from_angle(angle)*radius
		var steps := maxi(4,ceili(72.*phase))
		draw_arc(mid,radius,-PI*.5,angle,steps,Color("04151ecf"),pen+1.57,true)
		draw_arc(mid,radius,-PI*.5,angle,steps,color,pen,true)
		draw_circle(head,pen*1.51,Color(color,.25),true,-1.,true)
		draw_circle(head,pen*.712,Color("fffae2"),true,-1.,true)

	func _draw_roster_empty() -> void:
		var f := ThemeDB.fallback_font
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.07, 0.05, 0.92))
		var tex := _ability_art_icon(roster_ability_id)
		var ad: Dictionary = hud.battle.ability_def(roster_ability_id) if hud != null and hud.battle != null else {}
		var nm := Localize.text(String(ad.get("name", "")))
		if UITheme.is_sigil(tex):
			UITheme.disk(self,tex,_icon_rect(),Color(.35,.35,.35))
		elif tex != null:
			draw_texture_rect(tex, _icon_rect(), false, Color(0.35, 0.35, 0.35))
		else:
			var ir := _icon_rect()
			draw_string(f, Vector2(ir.position.x, ir.position.y + ir.size.y * 0.72), nm.substr(0, 1), HORIZONTAL_ALIGNMENT_CENTER, ir.size.x, 20, Color("968a78"))
		if hud == null or not hud.touch_ui:
			draw_string(f, Vector2(3, 13), hotkey, HORIZONTAL_ALIGNMENT_LEFT, size.x - 6, 11, Color("b5a78b"))
		UITheme.draw_compact_label(self, f, Vector2(3, size.y - 14), nm, size.x - 6, 10, Color("968a78"))
		draw_string(f, Vector2(0, size.y - 3), Localize.text("阵亡"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, Color("968a78"))

	## 绘制、按下瞄准和松手加点共用几何，紧凑技能轨缩放后热区仍贴着「+」。
	func _icon_rect() -> Rect2:
		var touch: bool = hud != null and hud.touch_ui
		if desktop_dense and not touch:
			var side := minf(size.x - 8.0, size.y - 30.0)
			return Rect2((size.x - side) * 0.5, 3, side, side)
		if compact:
			var side := minf(size.x - 8.0, size.y - (17.0 if touch and size.y<62. else 29.0))
			return Rect2((size.x - side) * 0.5, 2, side, side) if touch else Rect2(10, 6, 58, 58)
		return Rect2(14, 6, 60, 60) if touch else Rect2(12, 5, 52, 52)

	func _learn_plus_center() -> Vector2:
		if compact and hud != null and hud.touch_ui:
			return Vector2(size.x - 14.0, _icon_rect().end.y - 13.0)
		return _icon_rect().end - Vector2(9.0, 9.0)

	func _learn_plus_radius() -> float:
		return (13.0 if compact else 18.0) if (hud != null and hud.touch_ui) else 9.0

	func _is_learn_hit(pos: Vector2) -> bool:
		var tolerance := 4.0 if (hud != null and hud.touch_ui) else 1.0
		var radius := _learn_plus_radius() + tolerance
		if compact and hud != null and hud.touch_ui:
			radius = minf(radius, _learn_plus_center().x - size.x * 0.5 - 2.0)
		return pos.distance_to(_learn_plus_center()) <= radius

	func _execute(pos: Vector2) -> void:
		if hud == null or hud.battle == null or not is_instance_valid(hero) or slot >= hero.slot_count():
			return
		if hero.can_learn(slot) and (_is_learn_hit(pos) or int(hero.ability_slots[slot]["rank"]) == 0):
			if display_only and not _is_learn_hit(pos):
				return
			hud.battle.learn_slot(hero, slot)
			if hud._tip_owner==self and not hud.touch_ui:_on_hover_in()
		elif not display_only and (not bool(hero.ability_slots[slot]["passive"]) or hero.slot_has_active(slot)) and int(hero.ability_slots[slot]["rank"]) > 0:
			# cast_ability 会对抬手/冷却/空能量分别提示；快速二连不再静默丢掉第二次操作。
			hud.battle.cast_ability(hero, slot, true)

	## 该槽此刻是否「指向技能、可直接瞄准施放」（用于触屏：按下技能即拖动瞄准、松手放招）。
	## 学习「+」热区 / 非指向技 / 未学 / 冷却中 → 返回 false，走普通 _execute(学习 / 即放 / 提示)。
	func _can_aim_cast() -> bool:
		if hud == null or hud.battle == null or not is_instance_valid(hero) or slot >= hero.slot_count():
			return false
		var s: Dictionary = hero.ability_slots[slot]
		if int(s["rank"]) <= 0:
			return false
		if bool(s["passive"]) and not hero.slot_has_active(slot):
			return false
		if hero.can_learn(slot) and _is_learn_hit(_press_pos):
			return false   # 按在「+」上 → 是学习，不是施放
		var ad: Dictionary = hud.battle.ability_def(String(s["id"]))
		if not bool(ad.get("targeted", false)):
			return false   # 非指向技：松手即放(走 _execute)，无需瞄准
		return hud.battle.can_command_spell(hero, slot)

	func _gui_input(event: InputEvent) -> void:
		if hud == null or not hud.touch_ui:
			if hud != null and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT \
					and event.alt_pressed and event.device != InputEvent.DEVICE_ID_EMULATION:
				if event.pressed and not display_only:
					hud.toggle_reach(hero, slot)
				accept_event()
				return
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				_execute(event.position)   # 桌面：按下即执行（指向技会进入 armed，再点地图）
				accept_event()
			return
		TouchCard.input(self, event, true)


## 六格英雄物品按钮。桌面按下使用、悬停说明、拖动换位；触屏短按使用、长按说明后可拖动。
class InventorySlotButton extends Control:
	var hud = null
	var hero: SagaUnit = null
	var slot := 0
	var popup_size := false
	var _held := false
	var _press_ms := 0
	var _press_pos := Vector2.ZERO
	var _tip_shown := false
	var _drag_started := false
	var _draw_acc := 0.0
	var _icon_id := ""
	var _icon_tex: Texture2D = null
	var _tip_item := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(_on_hover)
		mouse_exited.connect(_on_hover_out)

	func _valid_inventory() -> bool:
		return hero != null and is_instance_valid(hero) and hero.inventory != null

	func cancel_touch() -> void:
		_held = false
		_tip_shown = false
		_drag_started = false
		if is_instance_valid(hud):
			hud.hide_skill_tip(self)

	func _editable() -> bool:
		return _valid_inventory() and hud != null and hud.battle != null \
			and hero.faction == SagaUnit.FACTION_LIANG

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_draw_acc += delta
		if _draw_acc >= 0.1:
			_draw_acc = 0.0
			queue_redraw()
		if hud!=null and hud._tip_owner==self:
			var item:String=String(hero.inventory.slot_item(slot).get("id","")) if _valid_inventory() else ""
			if item.is_empty() and not _tip_item.is_empty():hud.hide_skill_tip(self)
			elif item!=_tip_item and item==_icon_id:_show_tip()
		if _held and hud != null and hud.touch_ui and not _tip_shown and not _drag_started \
				and Time.get_ticks_msec() - _press_ms >= 400:
			_tip_shown = true
			_show_tip()

	func _show_tip() -> void:
		if hud == null:
			return
		_tip_item=String(hero.inventory.slot_item(slot).get("id","")) if _valid_inventory() else ""
		var tip: Dictionary = hud._item_tip_data(hero, slot)
		if tip.is_empty():
			return
		hud.show_skill_tip(self, get_global_rect(), String(tip.get("title", Localize.text("物品"))),
			String(tip.get("body", "")), String(tip.get("foot", "")), tip.get("color", Color("d9bd75")), _icon_tex if not _tip_item.is_empty() else null)

	func _on_hover() -> void:
		if hud != null and not hud.touch_ui:
			_show_tip()

	func _on_hover_out() -> void:
		if hud != null and (not hud.touch_ui or not _held):
			hud.hide_skill_tip(self)

	func _execute() -> void:
		if not _editable() or hero.inventory.slot_item(slot).is_empty():
			return
		if hero.inventory.is_active(slot):
			hud.battle.cast_item(hero, slot, true)
		else:
			_show_tip()

	func _drag_payload() -> Dictionary:
		return {"kind": "hero_item", "hero": hero, "slot": slot}

	func _drag_preview() -> Control:
		var label := Label.new()
		var idef: Dictionary = hero.inventory.slot_def(slot) if _valid_inventory() else {}
		Localize.bind_render(label, func() -> String: return Localize.text(String(idef.get("name", "物品"))))
		label.custom_minimum_size = Vector2(78, 34)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", idef.get("color", Color("ffe9a8")))
		return label

	func _get_drag_data(_at_position: Vector2):
		if hud == null or hud.touch_ui or not _editable() or hero.inventory.slot_item(slot).is_empty():
			return null
		_drag_started = true
		set_drag_preview(_drag_preview())
		return _drag_payload()

	func _can_drop_data(_at_position: Vector2, data) -> bool:
		return _editable() and data is Dictionary and String(data.get("kind", "")) == "hero_item" \
			and data.get("hero") == hero and int(data.get("slot", -1)) != slot

	func _drop_data(_at_position: Vector2, data) -> void:
		if _can_drop_data(_at_position, data):
			hud.battle.swap_hero_items(hero, int(data.get("slot", -1)), slot)
			hud.refresh_inventory()

	func _gui_input(event: InputEvent) -> void:
		if not (event is InputEventMouseButton or event is InputEventMouseMotion):
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if hud != null and hud.touch_ui and (event.canceled or get_tree().paused):
				cancel_touch()
				accept_event()
				return
			if event.pressed:
				_held = true
				_press_ms = Time.get_ticks_msec()
				_press_pos = event.position
				_tip_shown = false
				_drag_started = false
			else:
				if not _held:
					accept_event(); return # Ignore release after a cancelled save gesture.
				_held = false
				if _tip_shown:
					hud.hide_skill_tip(self)
					_tip_shown = false
				elif not _drag_started and (not hud.touch_ui or (Time.get_ticks_msec() - _press_ms < TouchCard.HOLD_MS \
						and Rect2(Vector2.ZERO, size).has_point(event.position))):
					_execute()
			accept_event()
		elif event is InputEventMouseMotion and _held and hud != null and hud.touch_ui \
				and not _drag_started and Time.get_ticks_msec() - _press_ms >= 350 \
				and _press_pos.distance_to(event.position) > 12.0 \
				and _editable() and not hero.inventory.slot_item(slot).is_empty():
			_drag_started = true
			hud.hide_skill_tip(self)
			force_drag(_drag_payload(), _drag_preview())
			accept_event()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var hot := get_viewport().gui_get_hovered_control()==self
		UITheme.surface(self,rect,Color("355a59") if hot else Color("21413fba"),8,0,Color("6b988a61"))
		var f := ThemeDB.fallback_font
		var hotkeys: Array = hud._item_key_labels_compat() if hud != null else ["Z", "X", "C", "V", "B", "N"]
		var item: Dictionary = hero.inventory.slot_item(slot) if _valid_inventory() else {}
		if item.is_empty():
			if hud != null and not hud.touch_ui:
				UITheme.draw_compact_label(self,f,Vector2(1,size.y*.61),hotkeys[slot],size.x-2.,15,Color("aac1b8"))
			else:
				draw_string(f,Vector2(0,size.y*.61),str(slot+1),HORIZONTAL_ALIGNMENT_CENTER,size.x,15,Color("aac1b8"))
			return
		var idef: Dictionary = hero.inventory.slot_def(slot)
		var item_id := String(item.get("id", ""))
		var col: Color = idef.get("color", Color("d9bd75"))
		if item_id != _icon_id:
			_icon_id = item_id
			_icon_tex = null
			var icon_path := String(idef.get("icon", ""))
			if icon_path != "" and ResourceLoader.exists(icon_path):
				_icon_tex = load(icon_path)
		var inner := rect.grow(-4.0)
		if _icon_tex != null:
			draw_texture_rect(_icon_tex, inner, false, Color.WHITE if _editable() else Color(0.62, 0.62, 0.62))
		else:
			draw_rect(inner, Color(col.r * 0.24, col.g * 0.24, col.b * 0.24, 1.0))
			draw_circle(inner.get_center(), minf(inner.size.x, inner.size.y) * 0.27, Color(col.r, col.g, col.b, 0.28))
			draw_string(f, Vector2(inner.position.x, inner.position.y + inner.size.y * 0.66),
				Localize.text(String(idef.get("name", item_id))).substr(0, 1), HORIZONTAL_ALIGNMENT_CENTER,
				inner.size.x, 24 if popup_size else 21, col)
		if hud != null and not hud.touch_ui:
			UITheme.cap(self,Rect2(0,0,18,17),hotkeys[slot],UITheme.PAPER,12)
		var mark := Localize.text("主") if not idef.get("active", {}).is_empty() else Localize.text("被")
		draw_rect(Rect2(size.x - 18, 2, 16, 15), Color(0, 0, 0, 0.72))
		draw_string(f, Vector2(size.x - 16, 14), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
		var count := int(item.get("count", 1))
		if count > 1:
			draw_string(f, Vector2(2, size.y - 4), str(count), HORIZONTAL_ALIGNMENT_RIGHT,
				size.x - 5, 13, Color.WHITE)
		var cd := hero.inventory.cooldown_left(item_id)
		if cd > 0.0:
			var frac := hero.inventory.cooldown_frac(slot)
			draw_rect(Rect2(2, 2, size.x - 4, (size.y - 4) * frac), Color(0, 0, 0, 0.66))
			draw_string(f, Vector2(0, size.y * 0.62), "%.1f" % cd, HORIZONTAL_ALIGNMENT_CENTER,
				size.x, 16, Color.WHITE)
		elif hud != null and hud.battle != null and hud.battle.is_item_cast_pending(hero, slot):
			draw_rect(rect.grow(-2.0), Color(0.18, 0.12, 0.02, 0.58))
			draw_string(f, Vector2(0, size.y * 0.61), Localize.text("施"), HORIZONTAL_ALIGNMENT_CENTER,
				size.x, 18, Color("ffd866"))
		if hud != null and hud.battle != null and hud.battle._item_caster == hero \
				and hud.battle._item_slot == slot and hud.battle._item_armed != "":
			draw_rect(rect.grow(-1.0), Color("fff0a0"), false, 3.0)


## 触屏英雄快切 chip（左缘竖排）：点头像 = 选中并居中该英雄（轻操作式随时跳到英雄放招走位）。
class HeroChip extends Control:
	var hud = null
	var hero: SagaUnit = null
	var roster_key := ""
	var roster_hotkey := ""
	var show_combat_stats := false
	var _redraw_accum := 0.0
	var _last_drawn_art_variant := ""
	var _last_drawn_portrait_path := ""
	var _draw_sig: Variant = null

	func _init() -> void:
		Tally.portrait(self)
		custom_minimum_size = Vector2(72, 72)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(_on_hover_in)
		mouse_exited.connect(_on_hover_out)

	func _ready() -> void:
		if is_instance_valid(hero):
			hero.appearance_changed.connect(_on_appearance_changed)

	func _on_appearance_changed(changed: SagaUnit) -> void:
		# 解枷、乔装等事件立即换头像；血条与战绩仍保留10Hz常规刷新。
		_draw_sig = null
		queue_redraw()
		if hud != null and hud._sel_ref.has(changed):
			hud._refresh_panel()

	func _process(delta: float) -> void:
		# 头像原本每帧重绘；10Hz 脏状态比对，静态时跳过重复重绘与文字排版。
		_redraw_accum += delta
		if _redraw_accum < 0.1:
			return
		_redraw_accum = 0.0
		var valid := is_instance_valid(hero)
		var sig: Array
		if valid:
			var hp_pct := int(round(clampf(hero.hp / maxf(hero.max_hp, 1.0), 0.0, 1.0) * 100.0))
			var sel: bool = hud != null and hud.battle != null and bool(hud.battle.selection.has(hero))
			var rec: Dictionary = hud.battle.hero_combat_stat(hero.key) if (show_combat_stats and hud != null and hud.battle != null) else {}
			sig = [true, hp_pct, sel, hero.is_active, hero.garrisoned, hero.auto_micro, hero.art_variant, _spy_cover_state(),
				show_combat_stats, int(rec.get("damage", 0)), int(rec.get("taken", 0)), int(rec.get("kills", 0)),
				roster_hotkey, size, Localize.locale]
		else:
			var rev_i := int(ceil(hud.battle.hero_revive_left(roster_key))) if (hud != null and hud.battle != null and hud.battle.has_method("hero_revive_left")) else -1
			sig = [false, maxi(rev_i, -1), _awaiting_rescue(), roster_hotkey, size, Localize.locale]
			if rev_i<0 and hud!=null and hud._tip_owner==self and hud.battle.outposts:
				sig.append_array([hud.battle.gold,hud.battle.wood])
		if sig != _draw_sig:
			_draw_sig = sig
			queue_redraw()
			if hud!=null and hud._tip_owner==self and hud.battle.outposts:_on_hover_in()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			var cover := _spy_cover_state()
			if cover in [&"suspicious", &"exposed"] and hud.battle.level.retreat_spy_to_safehouse(hud.battle, hero):
				accept_event()
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if hud != null and hud.battle != null and is_instance_valid(hero):
				if hero.garrisoned:
					hud.battle.sortie_unit(hero)   # 驻军英雄 → 点头像出击
				elif (not hud.touch_ui and event.shift_pressed) \
						or (hud.battle.selection.size()>1 and hud.battle.selection.has(hero)):
					# 桌面 Shift 增减成员也包括队外英雄和最后一人，复用队列头像规则，不跳镜头。
					if hud.touch_ui:hud._on_member_tap(hero,event.global_position)
					else:hud._on_icon_clicked(hero,event.shift_pressed,event.ctrl_pressed or event.meta_pressed,event.double_click)
				else:
					hud.battle.focus_unit(hero)    # 编队外英雄 → 选中并居中
			elif hud!=null and is_instance_valid(hud.battle) and hud.battle.outposts and not _awaiting_rescue():
				hud.battle.focus_unit(hud.battle.main_base())
				hud.battle.msg(hud.battle.defense_revival_notice(roster_key),2.1)
				hud.hide_skill_tip(self)
			accept_event()

	func _can_drop_data(_at_position: Vector2, data) -> bool:
		return hud != null and hud.battle != null and is_instance_valid(hero) \
			and hero.faction == SagaUnit.FACTION_LIANG and data is Dictionary \
			and String(data.get("kind", "")) == "hero_item" and data.get("hero") != hero

	func _drop_data(_at_position: Vector2, data) -> void:
		if _can_drop_data(_at_position, data):
			hud.battle.transfer_hero_item(data.get("hero"), int(data.get("slot", -1)), hero)
			hud.refresh_inventory()

	func _on_hover_in() -> void:
		if hud == null or hud.touch_ui or hud.battle == null:
			return
		var hk := (" (%s)" % roster_hotkey) if roster_hotkey != "" else ""
		if is_instance_valid(hero):
			var title := Localize.text(hero.display_name) + hk
			var body := Localize.format_text("生命 %d/%d · 等级 %d", [int(ceil(hero.hp)), int(ceil(hero.max_hp)), hero.hero_level])
			var foot := Localize.text("左键选中并居中 · 可拖放物品至此")
			var accent := Color("ffd866")
			if hero.garrisoned:
				body += "\n" + Localize.text("状态：驻军中（点击头像出击）")
				foot = Localize.text("左键点击立即出击")
				accent = Color("7f9bff")
			elif hero.auto_micro:
				body += "\n" + Localize.text("状态：AI 托管中")
				accent = Color(0.42, 0.85, 0.48)
			var cover := _spy_cover_state()
			if cover != &"":
				body += "\n" + String(hud.battle.level.spy_cover_hint(hud.battle, hero))
				if cover != &"recovering":
					foot = Localize.text("左键选中 · 右键退回蔡福家")
			hud.show_skill_tip(self, get_global_rect(), title, body, foot, accent, hero.ui_portrait_texture())
		else:
			var name_src := String(hud.battle._defs.get(roster_key, {}).get("name", roster_key))
			var title := Localize.text(name_src) + hk
			if _awaiting_rescue():
				hud.show_skill_tip(self, get_global_rect(), title, Localize.text("待营救"), "", Color("d9a84e"), Art.ui_portrait_texture(roster_key))
				return
			var rev_left: float = hud.battle.hero_revive_left(roster_key) if hud.battle.has_method("hero_revive_left") else -1.0
			var body := Localize.format_text("正在祭坛复活 · 剩余 %d 秒", int(ceil(rev_left))) if rev_left > 0.0 else Localize.text("已阵亡 · 可在聚义厅或祭坛复活")
			var foot := Localize.text("英雄复活后将自动回到原槽位")
			if hud.battle.outposts:
				body=hud.battle.defense_revival_notice(roster_key)
				foot=Localize.text("左键前往忠义堂 · 复活后回到本槽")
				if rev_left<0.:
					var stats:Dictionary=hud.battle._defs.get(roster_key,{})
					var warning:String=hud.defense_shortage("train",roster_key,int(stats.get("cost_gold",0)),int(stats.get("cost_wood",0)))
					if not warning.is_empty():body+="\n"+warning
			hud.show_skill_tip(self, get_global_rect(), title, body, foot, Color("d9a84e") if rev_left > 0.0 else UITheme.PAPER_MUTED, Art.ui_portrait_texture(roster_key))

	func _on_hover_out() -> void:
		if hud != null:
			hud.hide_skill_tip(self)

	func _awaiting_rescue() -> bool:
		return hud != null and hud.battle != null and hud.battle.hero_awaiting_rescue(roster_key)

	func _spy_cover_state() -> StringName:
		if not DesktopHost.supported or hud == null or hud.touch_ui or not is_instance_valid(hero) or not hero.has_meta(&"daming_covered") \
				or hud.battle == null or hud.battle.level == null or not hud.battle.level.has_method("spy_cover_state"):
			return &""
		return hud.battle.level.spy_cover_state(hero)

	func _draw_spy_cover(avatar_w: float) -> void:
		var cover := _spy_cover_state()
		if cover == &"": return
		var label := ""
		var background := Color("76521d")
		match cover:
			&"suspicious":
				label = Localize.text("盘查")
			&"exposed":
				label = Localize.text("暴露")
				background = Color("8d3228")
			&"recovering":
				label = Localize.text("复装")
				background = Color("2e6050")
		draw_rect(Rect2(3, size.y - 27, avatar_w - 6, 15), background)
		draw_string(ThemeDB.fallback_font, Vector2(3, size.y - 15), label, HORIZONTAL_ALIGNMENT_CENTER,
			avatar_w - 6, 11, Color("fff1d5"))

	func _draw() -> void:
		if not is_instance_valid(hero):
			var f := ThemeDB.fallback_font
			var avatar_w := minf(size.x, size.y)
			var rev_left: float = hud.battle.hero_revive_left(roster_key) if (hud!=null and hud.battle!=null and hud.battle.has_method("hero_revive_left")) else -1.
			var reviving := rev_left>0. or (rev_left==0. and hud.battle.outposts!=null)
			var center := Vector2(avatar_w*.5,avatar_w*.5)
			var radius := avatar_w*.5-3.
			draw_circle(center,radius+2.,UITheme.GLASS,true,-1.,true)
			var tex := Art.ui_portrait_texture(roster_key)
			if tex:
				UITheme.disk(self,tex,Rect2(Vector2(3,3),Vector2.ONE*radius*2.),Color("bdb1a1") if reviving else Color("827e76"))
			draw_arc(center,radius,0.,TAU,52,UITheme.WARNING if reviving else Color("accac5ab"),1.6,true)
			var status_txt := Localize.text("待营救") if _awaiting_rescue() else Localize.text("阵亡")
			if reviving:
				status_txt = Localize.format_text("复活 %ds",ceili(rev_left)) if rev_left>0. else Localize.text("等待出口")
			UITheme.cap(self,Rect2(2,size.y-19,avatar_w-4,19),status_txt,UITheme.WARNING if reviving else UITheme.PAPER,12)
			if roster_hotkey!="" and (hud==null or not hud.touch_ui):
				UITheme.cap(self,Rect2(0,0,24,19),roster_hotkey,UITheme.PAPER,12)
			return
		var f := ThemeDB.fallback_font
		var garr: bool = hero.garrisoned
		var sel: bool = hud!=null and hud.battle!=null and hud.battle.selection.has(hero)
		var avatar_w := minf(size.x,size.y)
		var mid := Vector2(avatar_w*.5,avatar_w*.5)
		var radius := avatar_w*.5-3.
		var current: bool = sel and hero.is_active
		var border := UITheme.PAPER_DARK if current else UITheme.JADE if sel else Color("8da79e")
		if garr:
			border = Color("8fb4ff")
		elif hero.auto_micro and not current:
			border = UITheme.JADE
		var ir := Rect2(Vector2(3,3),Vector2.ONE*radius*2.)
		var tex: Texture2D = hero.ui_portrait_texture()
		_last_drawn_art_variant = hero.art_variant
		_last_drawn_portrait_path = tex.resource_path if tex!=null else ""
		draw_circle(mid,radius+3.,UITheme.GLASS,true,-1.,true)
		if tex:
			UITheme.disk(self,tex,ir,Color("a3b1d1") if garr else Color.WHITE)
		else:
			draw_string(f,Vector2(0,size.y*.62),Localize.text(hero.display_name).left(1),HORIZONTAL_ALIGNMENT_CENTER,avatar_w,28,UITheme.PAPER_DARK)
		Tally.rim(self,mid,radius+2.94,current)
		draw_arc(mid,radius-.31,0.,TAU,64,border,1.92 if sel or garr or hero.auto_micro else .87,true)
		if current:
			var p := mid+Vector2(radius+3.,0)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-1,-5),p+Vector2(4,0),p+Vector2(-1,5),p+Vector2(-5,0)]),UITheme.PAPER_DARK)
		if garr:
			UITheme.cap(self,Rect2(7,size.y-30,avatar_w-14,18),Localize.text("▶出击"),Color("dbedff"),12,Color("2c4464ea"))
		if hero.auto_micro:
			UITheme.cap(self,Rect2(avatar_w-33,0,33,18),Localize.text("托管"),UITheme.PAPER,12,Color("22634eed"))
		Tally.health(self,Rect2(8,size.y-7,avatar_w-16,5.),hero.hp/maxf(hero.max_hp,.1))
		_draw_spy_cover(avatar_w)
		if roster_hotkey!="" and hud!=null and not hud.touch_ui:
			UITheme.cap(self,Rect2(0,0,24,19),roster_hotkey,UITheme.PAPER,12)
		if show_combat_stats and hud != null and hud.battle != null:
			var rec: Dictionary = hud.battle.hero_combat_stat(hero.key)
			var stat_x := avatar_w + 4.0
			var stat_w := maxf(1.0, size.x - stat_x)
			draw_rect(Rect2(stat_x, 2, stat_w, size.y - 4), Color(0.055, 0.05, 0.04, 0.92))
			draw_line(Vector2(stat_x, 3), Vector2(stat_x, size.y - 3), Color(0.48, 0.40, 0.24, 0.75), 1.0)
			var font_size := 10 if size.y < 50.0 else 12
			var line_h := size.y / 3.0
			var labels := [
				[Localize.text("伤害 ") + hud._format_combat_stat(float(rec.get("damage", 0.0))), Color("ffbf75")],
				[Localize.text("承伤 ") + hud._format_combat_stat(float(rec.get("taken", 0.0))), Color("9fcfff")],
				[Localize.format_text("击杀 %d", int(rec.get("kills", 0))), Color("ffe48a")],
			]
			for i in range(3):
				var baseline := float(i) * line_h + line_h * 0.69
				draw_string(f, Vector2(stat_x + 6, baseline), String(labels[i][0]),
					HORIZONTAL_ALIGNMENT_LEFT, stat_w - 8, font_size, labels[i][1])


## 触屏编队 chip：点=调出该队，长按(≥450ms)=把当前选中设为该队。点亮=该队有兵。
class TouchChip extends Control:
	var hud = null
	var num := 1
	var _down := false
	var _press_ms := 0
	var _redraw_accum := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(68, 68)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _process(d: float) -> void:
		_redraw_accum += d
		if _redraw_accum >= 0.1:
			_redraw_accum = 0.0
			queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if _down and event is InputEventMouseMotion and not Rect2(Vector2.ZERO, size).grow(8.0).has_point(event.position):
			_down = false
			queue_redraw()
		if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
			return
		if event.pressed:
			_down = true
			_press_ms = Time.get_ticks_msec()
		elif _down:
			_down = false
			if hud != null and hud.battle != null and not event.canceled and not get_tree().paused \
					and Rect2(Vector2.ZERO, size).grow(4.0).has_point(event.position):
				var held := Time.get_ticks_msec() - _press_ms
				if held >= 450:
					hud.battle._assign_group(num)    # 长按 = 把当前选中设为该队
				else:
					hud.battle._recall_group(num)    # 点 = 调出该队
		accept_event()

	func _draw() -> void:
		var n := 0
		if hud != null and hud.battle != null:
			n = hud.battle.group_size(num)
		var lit := n > 0
		UITheme.surface(self, Rect2(Vector2.ZERO, size), Color("2a5152f0") if lit else Color("112c2fd6"), 10, 0,
			UITheme.COPPER_LIGHT if lit else Color("75988c80"))
		if _down:
			var progress := clampf(float(Time.get_ticks_msec() - _press_ms) / 450.0, 0.0, 1.0)
			draw_rect(Rect2(6, 3, (size.x - 12.0) * progress, 4), UITheme.WARNING)
		var f := ThemeDB.fallback_font
		draw_string(f, Vector2(0, size.y * 0.58), str(num), HORIZONTAL_ALIGNMENT_CENTER, size.x, 32,
			Color("ffe9a8") if lit else UITheme.PAPER_MUTED)
		if lit:
			draw_string(f, Vector2(0, size.y - 6), Localize.format_text("%d兵", n), HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(0.8, 0.85, 0.7))


func _refresh_resource_values() -> void:
	if battle != null and battle.economy and _res_bar.visible:
		var gold_w := 0
		var wood_w := 0
		var idle := 0
		for u in battle.units:
			if not is_instance_valid(u) or not u.is_worker or u.faction != SagaUnit.FACTION_LIANG or u.hp <= 0.0:
				continue
			if u._state == SagaUnit.ST_GATHER or u._state == SagaUnit.ST_RETURN:
				var kind: String = u._gather_node.res_kind if is_instance_valid(u._gather_node) else u._carry_kind
				if kind == "gold":
					gold_w += 1
				elif kind == "wood":
					wood_w += 1
			elif u.is_idle_worker():
				idle += 1
		var pop:Dictionary
		if battle.has_method("population_summary"):
			pop = battle.call("population_summary")
		else:
			pop = {"active":battle.used_pop(),"queued":0,"cap":battle.pop_cap}
		var pop_active := int(pop.active)
		var pop_queued := int(pop.queued)
		var pop_cap := int(pop.cap)
		var up:=pop_active + pop_queued
		var state := [battle.gold, gold_w, battle.wood, wood_w, pop_active, pop_queued, pop_cap, idle, Localize.locale]
		if state != _res_last_state:
			_res_last_state = state
			Localize.bind_text(_res_gold, Localize.format_text("金 %d · %d工", [battle.gold, gold_w]))
			Localize.bind_text(_res_wood, Localize.format_text("木 %d · %d工", [battle.wood, wood_w]))
			Localize.bind_text(_res_pop, Localize.format_text("人口 %d+%d / %d", [pop_active, pop_queued, pop_cap]))
			Localize.bind_text(_res_pop, "现役 + 排队 / 人口上限", &"tooltip_text")
			var prev_idle_vis := _res_idle.visible
			_res_idle.visible = idle > 0
			if idle > 0:
				Localize.bind_text(_res_idle, Localize.format_text("⚒ 闲置 %d", idle))
			if prev_idle_vis != _res_idle.visible:
				_layout_top_status()
				_layout_hero_bar()
		# 人口已满 → 标红提示（该造民居/聚义厅扩人口了）
		var pop_full := 1 if (up >= battle.pop_cap and battle.pop_cap > 0) else 0
		if pop_full != _res_pop_full_cached:
			_res_pop_full_cached = pop_full
			_res_pop.add_theme_color_override("font_color",
				UITheme.DANGER if pop_full == 1 else UITheme.PAPER_MUTED)

func _release_run_pointer_state() -> void:
	_member_id = 0
	_status_panel.dismiss()
	if get_viewport().gui_is_dragging(): get_viewport().gui_cancel_drag()
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus != null and is_ancestor_of(focus): focus.release_focus()
	_tip_panel.hide(); _tip_owner = null; _tip_anchor = Rect2()
	var stack: Array = [self]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is CmdButton or node is HeroSlotButton:
			if touch_ui and node._aiming:
				TouchCard.interrupt(node, node is HeroSlotButton)
			node._held = false; node._press_ms = 0; node._tip_shown = false
			node._press_pos = Vector2.ZERO; node._aiming = false
			node._touch_dragging = false
		elif node is InventorySlotButton:
			node._held = false; node._press_ms = 0; node._tip_shown = false
			node._press_pos = Vector2.ZERO; node._drag_started = false
		elif node is TouchChip:
			node._down = false; node._press_ms = 0
		elif node is UnitIcon:
			node._finger = Vector2.INF
		stack.append_array(node.get_children(true))


func _gate_run_prepared_ui() -> void:
	# Record original flags once, including widgets added later by setup/touch
	# layout. Repeated gating must not replace desired flags with DISABLED.
	var plan: Dictionary = get_meta("_run_hud_activation", {})
	var stack: Array = [self]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if not plan.has(node): plan[node] = {"mode": node.process_mode, "blocked": node.is_blocking_signals()}
		node.process_mode = Node.PROCESS_MODE_DISABLED; node.set_block_signals(true)
		stack.append_array(node.get_children(true))
	set_meta("_run_hud_activation", plan)


func _open_run_prepared_ui() -> void:
	var plan: Dictionary = get_meta("_run_hud_activation")
	for node: Node in plan:
		if not is_instance_valid(node) or node.is_queued_for_deletion(): continue
		node.process_mode = plan[node].mode; node.set_block_signals(plan[node].blocked)
	if not Settings.keybinds_changed.is_connected(_on_keybinds_changed): Settings.keybinds_changed.connect(_on_keybinds_changed)
	if not get_viewport().size_changed.is_connected(_on_viewport_size_changed): get_viewport().size_changed.connect(_on_viewport_size_changed)
	remove_meta("_run_hud_activation"); remove_meta("_run_hud_prepared")
