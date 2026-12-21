extends Node
## Attached only to the temporary, unrecorded preview. It also works while paused.
signal requested
const Touch=preload("res://scripts/touch_shell.gd")
const Ink=preload("res://ui/ink.gd")
var button:Button

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	if not Touch.enabled():return
	var layer:=CanvasLayer.new()
	layer.layer=80
	add_child(layer)
	button=Button.new()
	button.name="StudioReturn"
	button.focus_mode=Control.FOCUS_NONE
	button.clip_text=true
	button.mouse_filter=Control.MOUSE_FILTER_STOP
	button.add_theme_font_override("font",Ink.face(2))
	for state in ["normal","hover","pressed"]:
		var base:=Color("123536f4") if state=="normal" else Color("31615d")
		button.add_theme_stylebox_override(state,Ink.box(base,Color("bb9b6c"),1,4))
		button.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",Color("f7e4b9"))
	layer.add_child(button)
	button.pressed.connect(requested.emit)
	get_viewport().size_changed.connect(_place)
	var hud=get_parent().battle.hud
	for label in [hud.top_label,hud._fps_label]:
		if is_instance_valid(label):
			label.item_rect_changed.connect(_place)
			label.visibility_changed.connect(_place)
	if not Localize.language_changed.is_connected(_place):
		Localize.language_changed.connect(_place)
	_place()

func _place(_language:Variant=null)->void:
	if not is_inside_tree() or not is_instance_valid(button):return
	var hud=get_parent().battle.hud
	if not is_instance_valid(hud):return
	var safe:=Touch.safe(get_viewport())
	var right:=get_viewport().get_visible_rect().size.x-safe.z-212.
	var left:=safe.x+340.
	if is_instance_valid(hud._fps_label) and hud._fps_label.visible and hud._fps_label.position.x>0.:
		right=minf(right,hud._fps_label.position.x-9.)
	if is_instance_valid(hud.top_label) and hud.top_label.visible:
		left=maxf(left,hud.top_label.get_rect().end.x+9.)
	var width:=clampf(right-left,128.,192.)
	var y:=safe.y+10.
	# A long scenario title may occupy the top row. Keep the return action
	# below it and to the left of the right-edge skill controls in that case.
	if right-left<128.:
		right=get_viewport().get_visible_rect().size.x-safe.z-380.
		width=192.
		y+=62.
	var text:=Localize.text("返回编辑器")
	var px:=20
	while px>14 and Ink.face(2).get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width-10.:px-=1
	button.text=text
	button.add_theme_font_size_override("font_size",px)
	Ink.at(button,Rect2(right-width,y,width,52.))

func _input(e:InputEvent)->void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F5:
		get_viewport().set_input_as_handled()
		requested.emit()
