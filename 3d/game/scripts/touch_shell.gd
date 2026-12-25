extends RefCounted
## All touch controls share the same visible canvas. Desktop previews set
## LS_TOUCH=phone/tablet and optionally LS_TOUCH_SAFE=l,t,r,b (physical px).
static var _preview:=OS.get_environment("LS_TOUCH") if OS.has_feature("editor") else ""
static var _legacy_preview:=OS.has_feature("editor") and OS.get_environment("TOUCH_UI")=="1"

static func preview(window:Window)->void:
	# A QA window can exceed the private Windows desktop's initial work area.
	# Explicitly request the device pixel grid after Godot has created the window.
	if _preview not in ["phone","tablet"] or DisplayServer.get_name()=="headless":return
	var sizes:=OS.get_environment("LS_TOUCH_SIZE").split("x")
	if sizes.size()!=2:return
	var px:=Vector2i(sizes[0].to_int(),sizes[1].to_int())
	if px.x<960 or px.y<540 or px.x>4800 or px.y>3200:return
	window.borderless=true
	window.position=Vector2i.ZERO
	window.size=px

static func enabled()->bool:
	return DesktopHost.mobile or _preview=="phone" or _preview=="tablet"

# 旧版网页输入和编辑器调试开关仅供战斗层使用。桌面发行包忽略预览环境变量。
static func battle_enabled()->bool:
	return enabled() or DesktopHost.platform==DesktopHost.Platform.WEB or _legacy_preview

static func phone()->bool:
	if not DesktopHost.mobile:return _preview=="phone"
	var physical:=DisplayServer.screen_get_size()
	var small:=mini(physical.x,physical.y)
	var long:=maxi(physical.x,physical.y)
	var density:=DisplayServer.screen_get_dpi()
	# Android's 600 dp breakpoint also accommodates foldable displays.
	if small<=0:return true
	if density>0 and small*160./density<600.:return true
	return float(long)/small>=1.95

static func safe(viewport:Viewport)->Vector4:
	if not enabled() or not is_instance_valid(viewport):return Vector4.ZERO
	var window:=viewport.get_window()
	if not is_instance_valid(window):return Vector4.ZERO
	var px:=Vector2(window.size)
	if px.x<=0. or px.y<=0.:return Vector4.ZERO
	var padding:=Vector4.ZERO
	if DesktopHost.mobile:
		var screen:=Rect2i(DisplayServer.window_get_position(),window.size)
		var usable:=DisplayServer.get_display_safe_area().intersection(screen)
		if usable.has_area():
			var lo:=usable.position-screen.position
			var hi:=screen.end-usable.end
			padding=Vector4(lo.x,lo.y,hi.x,hi.y)
	elif OS.has_feature("editor"):
		var raw:=OS.get_environment("LS_TOUCH_SAFE").split_floats(",",false)
		if raw.size()==4:padding=Vector4(raw[0],raw[1],raw[2],raw[3])
	var units:=viewport.get_visible_rect().size/px
	return Vector4(ceilf(maxf(0.,padding.x)*units.x),ceilf(maxf(0.,padding.y)*units.y),
		ceilf(maxf(0.,padding.z)*units.x),ceilf(maxf(0.,padding.w)*units.y))

static func scene_scale(viewport:Viewport,choice:int)->float:
	if not enabled() or choice<=0:return 1.
	var height:=viewport.get_window().size.y
	if height<1:return 1.
	var cap:float=[0.,1440.,1080.,900.][clampi(choice,1,3)]
	return clampf(cap/height,.25,1.)

static func back(window:Window)->void:
	# Close the keyboard before navigating away from a half-edited field.
	var text_field:=window.gui_get_focus_owner()
	if text_field is LineEdit or text_field is TextEdit:
		if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) and DisplayServer.virtual_keyboard_get_height()>0:
			DisplayServer.virtual_keyboard_hide()
			text_field.release_focus()
			return
	for pressed in [true,false]:
		var key:=InputEventKey.new()
		key.keycode=KEY_ESCAPE
		key.physical_keycode=KEY_ESCAPE
		key.pressed=pressed
		window.push_input(key,true)
