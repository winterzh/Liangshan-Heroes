extends VBoxContainer
## 同一组内只换上半行的档案和技能。下半行只显示本次选区真正可用的军令。
const Words = preload("res://chronicle/core/touch_hud_words.gd")
var detail := HBoxContainer.new()
var orders := HBoxContainer.new()
var scope := Label.new()
var facts := Control.new()
var owner_hud
var field_home: VBoxContainer
var numbers := PackedInt32Array()
var ordinal := ""
var recipient_count := 0
var combat_count := 0
var active := false
var _font_size := 14
var _language := ""
var _state := {}


func setup(h, info: VBoxContainer, command: ScrollContainer) -> void:
	name = "SelectionDeck"
	owner_hud = h
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override("separation", 5)
	detail.name = "MemberDetail"
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(detail)
	detail.add_child(info)
	detail.add_child(command)
	field_home = h._skill_bar.get_parent()
	facts.name = "MemberFacts"
	facts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.draw.connect(_draw_facts)
	detail.add_child(facts)
	facts.hide()
	orders.name = "GroupOrders"
	orders.add_theme_constant_override("separation", 7)
	orders.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orders.hide()
	add_child(orders)
	scope.name = "Recipients"
	scope.clip_text = true
	scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scope.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	scope.add_theme_color_override("font_color", UITheme.JADE)
	scope.add_theme_constant_override("line_spacing", 0)
	orders.add_child(scope)
	for node in [orders, detail, facts, self]:
		node.item_rect_changed.connect(h._bottom_panel.queue_redraw)


func layout(actor: SagaUnit, multi: bool, dense: bool, gap: float) -> void:
	var h = owner_hud
	var mobile: bool = h.touch_ui
	var field: GridContainer = h._field_bar
	var skills: GridContainer = h._skill_bar
	var info: VBoxContainer = h._info_box
	active = multi and field.visible and not h._bottom_collapsed and is_instance_valid(actor)
	detail.add_theme_constant_override("separation", int(gap))
	info.add_theme_constant_override("separation", 1 if active and mobile else 2 if active else 4)
	add_theme_constant_override("separation", 4 if active else 5)
	info.custom_minimum_size.y = (84. if mobile else 94.) if active else 0.
	if mobile and active:h._info_stats.add_theme_constant_override("line_spacing",-1)
	elif h._info_stats.has_theme_constant_override("line_spacing"):h._info_stats.remove_theme_constant_override("line_spacing")
	if not mobile:h._info_stats.custom_minimum_size.y = 0.
	orders.visible = active
	var destination: Container = orders if active else field_home
	if field.get_parent() != destination:
		field.reparent(destination, false)
	if not active:
		facts.hide()
		custom_minimum_size = Vector2.ZERO
		ordinal = ""
		field.size_flags_horizontal = Control.SIZE_FILL
		for button in field.get_children():
			button.set_scope(0, 0, false)
		return
	var all_movers: Array = h.battle.field_recipients("move")
	recipient_count = all_movers.size()
	combat_count = h.battle.field_recipients("hold").size()
	# At a fixed window size both rows have the same origin across heroes and troops.
	var safe: Vector4 = h._logical_safe_insets()
	var usable: float = h.get_viewport().get_visible_rect().size.x - safe.x - safe.z
	var nominal := 508.0 if mobile else (414.0 if dense else 616.0 + gap)
	if mobile and h.battle.economy and all_movers.any(func(u):return u.is_worker):
		nominal = maxf(nominal, info.custom_minimum_size.x + gap + 314.0)
	var room: float = usable - (20.0 + gap * 4.0 + h._minimap_slot.custom_minimum_size.x + h._info_dock.custom_minimum_size.x + 154.0)
	var width := floorf(minf(nominal, maxf(344.0, room)))
	custom_minimum_size = Vector2(width, 138)
	var row_height := 54 if mobile else 33
	_font_size = 16 if mobile else (12 if dense else 14)
	scope.add_theme_font_size_override("font_size", 16 if mobile else 12 if dense or Localize.is_wide_locale() else 13)
	scope.custom_minimum_size = Vector2(86 if mobile else (68 if dense else 106), row_height)
	field.columns = 6
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var visible_count := 0
	for button in field.get_children():
		var action: String = button.action
		var affected := combat_count if action in ["hold", "patrol"] else recipient_count
		var allowed := affected > 0
		if mobile:
			allowed = allowed and action in ["move", "hold", "patrol", "follow"]
		else:
			allowed = allowed and (action != "amove" or combat_count > 0)
		button.visible = allowed
		if allowed:visible_count += 1
		button.set_scope(affected, recipient_count, true)
	var across := maxi(1,visible_count)
	var cell := floorf((width - scope.custom_minimum_size.x - 7.0 - (across-1)*3.0)/float(across))
	for button in field.get_children():
		button.short = not mobile
		button.custom_minimum_size = Vector2(minf(98.,cell) if mobile else minf(93.,cell),row_height)
		button.queue_redraw()
	# Keep wheel scrolling in the tool pane. Never scroll the team commands out of view.
	var tools := 0
	for node in skills.get_children():
		if not node.is_queued_for_deletion():tools += 1
	var tool_room := width - info.custom_minimum_size.x - gap
	var scroll: ScrollContainer = h._command_scroll
	var facts_ok := not actor.is_worker and tools <= 1 and tool_room - float(tools)*82. >= 136.
	facts.visible = facts_ok
	if facts_ok and tools == 0:
		# Zero-area scroll is still the stable origin of the first hero command.
		scroll.custom_minimum_size = Vector2.ZERO
	if tools > 0:
		var compact: bool = mobile or dense or actor.is_worker
		var per_tool := 80 if mobile else (82 if not actor.is_worker else 68)
		var columns := maxi(1, floori((tool_room + 6.) / float(per_tool)))
		if tools > columns:
			columns = maxi(1, floori((tool_room - 10.) / float(per_tool)))
			skills.columns = columns
			scroll.custom_minimum_size = Vector2(maxf(1.,tool_room), 72 if mobile else 94)
			scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		else:
			skills.columns = tools
			scroll.custom_minimum_size = Vector2.ZERO
			scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			scroll.scroll_vertical = 0
		if compact:
			for item in skills.get_children():
				if not item.is_queued_for_deletion() and item.has_method("_measure"):
					item.compact = true
					item._measure()
	scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	field_home.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h._info_stats.max_lines_visible = 2
	h._info_stats.custom_minimum_size.y = 38.
	if mobile:
		h._info_name.add_theme_font_size_override("font_size",18)
		h._info_hp.add_theme_font_size_override("font_size",15)
		h._info_stats.add_theme_font_size_override("font_size",14)
		h._info_name.custom_minimum_size.x = info.custom_minimum_size.x-53.
		h._info_name.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	h._fit_info_name_font(dense, true)
	refresh(actor)
	h._bottom_panel.queue_redraw()


func refresh(actor: SagaUnit) -> void:
	if not active or not is_instance_valid(actor):return
	var h = owner_hud
	var members: Array = h._sel_ref
	var index := members.find(actor)
	var next := "%d/%d" % [index+1,members.size()] if index>=0 else ""
	if ordinal!=next:
		ordinal=next
		h._bottom_panel.queue_redraw()
	if facts.visible:
		var values := PackedInt32Array([roundi(actor.atk*actor.buff_atk),h._eff_def(actor),int(actor.atk_range),int(actor.base_speed)])
		if numbers!=values or _language!=Localize.locale:
			numbers=values
			_language=Localize.locale
			facts.queue_redraw()
	# One pass for the entire selection, rather than one scan per button per render.
	_state.clear()
	for u: SagaUnit in members:
		if not is_instance_valid(u) or u.is_building or u.garrisoned or u.hp<=0. or u.story_outcome!="":continue
		var state:=""
		if u._hold_order_active:state="hold"
		elif u._patrolling:state="patrol"
		elif u._state==SagaUnit.ST_FOLLOW:state="follow"
		elif u._state==SagaUnit.ST_MOVE:state="move"
		elif u._state==SagaUnit.ST_AMOVE or u._resume_amove:state="amove"
		if not state.is_empty():_state[state]=int(_state.get(state,0))+1
	for button in h._field_bar.get_children():
		if button.visible:button.set_running(_state.get(button.action,0))
	var field_order: String = h.battle._field_order_armed
	if h.battle._patrol_armed:field_order="patrol"
	if h.battle._amove_armed:field_order="amove"
	var amount := combat_count if field_order in ["hold","patrol"] else recipient_count
	var phrase := Words.text("squad")
	for button in h._field_bar.get_children():
		if button.action==field_order:phrase=Localize.text(button.caption)
	var amount_text := Words.text("order_count")%amount
	var label := phrase+"  "+amount_text
	var font:Font=scope.get_theme_font("font")
	if h.touch_ui or font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,scope.get_theme_font_size("font_size")).x>scope.custom_minimum_size.x:
		label=phrase+"\n"+amount_text
	if scope.text!=label:scope.text=label


func _draw_facts()->void:
	if numbers.size()!=4 or not facts.visible:return
	var font := UITheme.locale_font()
	var width := floorf(facts.size.x*.5)
	var head := [Localize.text("攻击"), Localize.text("防御"), Localize.text("射程"), Localize.text("移速")]
	var size_px:=mini(_font_size, 13 if width < 100. else 17)
	var line := minf(32.,facts.size.y*.5)
	for i in 4:
		if width>=132.:
			var quarter := floorf(facts.size.x*.25)
			var top := floorf(facts.size.y*.5)
			var start := quarter*i
			if i: facts.draw_line(Vector2(start,top-19.),Vector2(start,top+19.),Color("a9cab52d"))
			facts.draw_string(font,Vector2(start,top-7.),head[i],HORIZONTAL_ALIGNMENT_CENTER,quarter,size_px,UITheme.PAPER_MUTED)
			facts.draw_string(font,Vector2(start,top+16.),str(numbers[i]),HORIZONTAL_ALIGNMENT_CENTER,quarter,size_px+4,UITheme.PAPER)
			continue
		var x := (i%2)*width
		var y := floorf(facts.size.y*.5 + (float(i/2)-.5)*line + size_px*.35)
		UITheme.draw_compact_label(facts,font,Vector2(x+1.,y),head[i],width-34.,size_px,UITheme.PAPER_MUTED)
		facts.draw_string(font,Vector2(x+1.,y),str(numbers[i]),HORIZONTAL_ALIGNMENT_RIGHT,width-12.,size_px+1,UITheme.PAPER)
