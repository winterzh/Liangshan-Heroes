extends "res://chronicle/front/touch_dialog.gd"
## Keep the Android IME above the original form. Avoid moving the page and
## accidentally activating a different button when the keyboard disappears.
var target: Control
var editor: Control

func _center() -> void:
	var zone := safe_area().grow(-8.)
	var s := minf(1.1,zone.size.x/1380.)
	body.scale = Vector2.ONE*s
	body.position = Vector2(zone.get_center().x-690.*s,zone.position.y)
	body.size = Vector2(1380,296 if target is TextEdit else 214)
	body.queue_redraw()

func _base() -> void:
	folio_wash(Rect2(Vector2.ZERO,body.size),Color("203c3d"),Color("102a2e"))
	Ink.type_in(body,heading,Rect2(30,13,651,78),fit(heading,650,29,0),GOLD,0,HORIZONTAL_ALIGNMENT_LEFT)

func build() -> void:
	button("Back","取消",Rect2(907,16,201,72),_close)
	button("Apply","确定",Rect2(1123,16,232,72),_accept,"red")
	if target is TextEdit:
		var text := TextEdit.new()
		text.text = target.text
		text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		text.add_theme_font_size_override("font_size",24)
		text.add_theme_color_override("font_color",PAPER)
		text.add_theme_color_override("caret_color",GOLD)
		body.add_child(text)
		Ink.at(text,Rect2(24,107,1332,164))
		editor = text
		button("Paste","粘贴",Rect2(689,16,198,72),_paste)
	else:
		var field := input("Text",target.text,Rect2(24,107,1332,82),target.placeholder_text,body,target.max_length)
		field.virtual_keyboard_type = target.virtual_keyboard_type
		field.text_submitted.connect(_accept.unbind(1))
		editor = field
	_focus_editor.call_deferred()

func _focus_editor() -> void:
	if not is_inside_tree() or finished:return
	editor.grab_focus()
	if editor is LineEdit:
		editor.edit()
		editor.select_all()

func _paste() -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):return
	var text := DisplayServer.clipboard_get()
	if text.is_empty():return
	editor.text = text
	editor.grab_focus()

func _close() -> void:
	if is_instance_valid(editor):editor.release_focus()
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()
	super()

func _accept() -> void:
	if finished or not is_instance_valid(target) or not target.editable:return
	var value := str(editor.text)
	_close()
	if target is LineEdit:
		if target.text!=value:
			target.text = value
			target.text_changed.emit(value)
		target.text_submitted.emit(value)
	elif target is TextEdit and target.text!=value:
		target.text = value
		# Programmatic replacement emits text_set, not the user-edit signal
		# used by the import form to invalidate a previously checked code.
		target.text_changed.emit()
