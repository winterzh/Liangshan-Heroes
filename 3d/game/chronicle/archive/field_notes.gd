extends RefCounted
## 只记录可见的军报和浏览位置。不能把鼠标按键、暂停确认或拖拽状态带进新窗口。
static func capture(hud)->Dictionary:
	var toasts:=[]
	for row in hud.msg_box.get_children():
		if not row.has_meta("info_text"):continue
		var hold:=float(row.get_meta("toast_hold",0.))
		var tween=row.get_meta("toast_tween",null)
		if tween is Tween and tween.is_valid():
			hold-=tween.get_total_elapsed_time()
			if row.get_meta("toast_fade_in",false):hold+=.15
		if hold<=.05:continue
		toasts.append({"text":str(row.get_meta("info_text")),"count":int(row.get_meta("info_count",1)),"hold":hold})
	var scroll:=Vector2i.ZERO
	if is_instance_valid(hud._info_scroll):
		scroll=Vector2i(hud._info_scroll.scroll_horizontal,hud._info_scroll.scroll_vertical)
	return {"history":hud._message_log.duplicate(true),"open":hud._info_expanded,"unread":hud._info_unread,
		"compact_stats":hud._compact_combat_stats,
		"scroll":scroll,"inventory":hud._inventory_popup_open,"toasts":toasts}

## 老档没有这一项。非布尔值不得隐式转换为已勾选。
static func compact_stats(state:Dictionary)->bool:
	var value:Variant=state.get("compact_stats",false)
	return value if value is bool else false

static func restore(hud,state:Dictionary)->void:
	if state.is_empty() or not state.get("history") is Array:return
	var enabled:=compact_stats(state) and bool(hud.battle.track_hero_combat_stats)
	hud._compact_combat_stats=enabled
	hud._combat_stats_toggle.set_pressed_no_signal(enabled)
	hud._hero_keys.clear()
	hud._refresh_hero_bar()
	hud._layout_hero_bar()
	hud._clear_info_toasts()
	hud._message_log.clear()
	for row in state.history.slice(-hud.INFO_LOG_CAP):
		if not row is Dictionary or not row.get("text") is String:continue
		hud._message_log.append({"text":row.text,"count":maxi(1,int(row.get("count",1)))})
	hud._info_unread=clampi(int(state.get("unread",0)),0,hud.INFO_LOG_CAP)
	hud._refresh_info_log()
	hud._set_info_expanded(bool(state.get("open",false)))
	if hud._info_expanded and state.get("scroll") is Vector2i:
		hud._info_scroll_pending=false
		hud._info_scroll_restore=state.scroll
	elif state.get("toasts") is Array:
		for spec in state.toasts.slice(-3):
			if not spec is Dictionary or not spec.get("text") is String:continue
			var toast=hud._make_info_toast(spec.text,maxi(1,int(spec.get("count",1))))
			hud._arm_info_toast(toast,false,clampf(float(spec.get("hold",1.)),.05,3.))
	hud._inventory_popup_open=bool(state.get("inventory",false))
	hud.refresh_inventory()
	hud._sync_help_dim_for_toasts()
	hud._layout_info_panel.call_deferred()
