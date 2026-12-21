extends OptionButton
## Right-hand selector beside the 3D buffer. Changes the game window and UI
## only on explicit selection. Keep F11 and the fullscreen shortcut in sync.
const Desktop=preload("res://chronicle/core/desktop_window.gd")
const Phrases=preload("res://chronicle/front/phrases.gd")
const DesktopStyle=preload("res://chronicle/interface/desktop_skin.gd")
const CURRENT:=99
const FIRST:=100
var _screen:=-1

func _init()->void:
	name="PCWindow"
	fit_to_longest_item=false
	DesktopStyle.action(self)
	add_theme_font_size_override("font_size",14)
	DesktopStyle.choices(get_popup())

func _ready()->void:
	get_window().size_changed.connect(refresh,CONNECT_DEFERRED)
	Settings.pc_window_changed.connect(refresh,CONNECT_DEFERRED)
	Localize.language_changed.connect(func(_locale:String)->void:refresh())
	mouse_entered.connect(_check_screen)
	focus_entered.connect(_check_screen)
	item_selected.connect(_pick)
	refresh()

func _check_screen()->void:
	if get_window().current_screen!=_screen:refresh()

func _word(key:String)->String:
	return Phrases.localized(Localize,key)

func _dimensions(size_px:Vector2i)->String:
	return "%d × %d"%[size_px.x,size_px.y]

func _pick(index:int)->void:
	var id:=get_item_id(index)
	if id==0:
		Settings.set_fullscreen(true)
		Settings.save()
	elif id>=FIRST and id<FIRST+Desktop.SIZES.size():
		Settings.select_pc_window(Desktop.SIZES[id-FIRST])
	refresh.call_deferred()

func refresh()->void:
	if not is_inside_tree():return
	var win:=get_window()
	if win.mode==Window.MODE_MINIMIZED or win.size.x<1 or win.size.y<1:return
	_screen=win.current_screen
	var area:=DisplayServer.screen_get_usable_rect(_screen)
	var full:=Settings.is_fullscreen()
	var current:=0 if full else CURRENT
	clear()
	var monitor:=DisplayServer.screen_get_size(_screen)
	add_item(_word("全屏")+"   "+_dimensions(monitor),0)
	var sizes:=Desktop.options(area,Desktop.border(win))
	if not sizes.is_empty() or not full:add_separator(_word("窗口大小"))
	for preset:Vector2i in sizes:
		var id:=Desktop.SIZES.find(preset)+FIRST
		add_item(_dimensions(preset),id)
		if not full and win.mode==Window.MODE_WINDOWED and win.size==preset:current=id
	if current==CURRENT:add_item(_word("当前")+"   "+_dimensions(win.size),CURRENT)
	select(get_item_index(current))
	accessibility_name=_word("窗口大小")
	tooltip_text=_word(Phrases.DISPLAY_HELP)+"\nUI   "+_dimensions(win.size)
	# Use the full localized descriptions in the popup and a short readout
	# in narrow rows. Preserve the pixel count in every language.
	var caption:=_word("全屏" if full else "窗口")+"   "+_dimensions(win.size)
	var font:=get_theme_font("font")
	if font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>133.:
		caption="UI   "+_dimensions(win.size)
	text=caption
