extends OptionButton
## Choose the 3D buffer in physical pixels. UI and mouse coordinates stay at
## the window size. The same control can be staged in Advanced Graphics.
const Profile=preload("res://scripts/render_profile.gd")
const Phrases=preload("res://chronicle/front/phrases.gd")
const Surface=preload("res://chronicle/interface/desktop_skin.gd")
# Both native and TAAU are available when the player has selected FSR 2.
# They share the same renderer. A pixel cap must never switch AA by itself.
const OTHER_FSR_GRID:=1
signal fsr_grid_changed(aa:int)
var staged:=false
var height_limit:=0
var requested_aa:=0
var output:Control

func _init()->void:
	name="PCResolution"
	fit_to_longest_item=false
	Surface.action(self)
	add_theme_font_size_override("font_size",14)
	Surface.choices(get_popup())

func _ready()->void:
	get_window().size_changed.connect(_refresh,CONNECT_DEFERRED)
	Settings.pc_resolution_changed.connect(_refresh,CONNECT_DEFERRED)
	Localize.language_changed.connect(func(_locale:String)->void:_refresh())
	item_selected.connect(_pick)
	_refresh()

func _pick(i:int)->void:
	height_limit=get_item_id(i)
	if height_limit==OTHER_FSR_GRID:
		height_limit=0
		requested_aa=6 if requested_aa==7 else 7
		if staged:
			fsr_grid_changed.emit(requested_aa)
		else:
			var updated:=Settings.graphics.duplicate()
			updated.aa=requested_aa
			Settings.set_graphics(updated,0)
	elif not staged:Settings.set_pc_height(height_limit)
	_refresh.call_deferred()

func preview(limit:int,aa:int)->void:
	staged=true
	height_limit=limit
	requested_aa=aa
	if is_inside_tree():_refresh()

func _word(message:String)->String:
	return Phrases.localized(Localize,message)

static func dimensions(pixels:Vector2i)->String:
	return "%d × %d"%[pixels.x,pixels.y]

func _refresh()->void:
	if not is_inside_tree():return
	if not staged:
		height_limit=Settings.pc_height
		requested_aa=Settings.graphics.aa
	var pixels:=get_window().size
	if pixels.x<1 or pixels.y<1:return
	var aa:=requested_aa if RenderingServer.get_current_rendering_method()=="forward_plus" else 0
	var base:=Profile.pc_pixels(pixels,0,aa)
	var actual:=Profile.pc_pixels(pixels,height_limit,aa)
	var ui:="UI   "+dimensions(pixels)
	if output is Label:output.text=ui
	accessibility_name=_word("三维分辨率")
	tooltip_text=ui+"     3D   "+dimensions(actual)+"\n"+_word("仅限制三维画面高度，界面始终为原生分辨率。")
	clear()
	add_item(_word("原生")+"    "+dimensions(pixels),OTHER_FSR_GRID if aa==7 else 0)
	if aa in [6,7]:
		add_item("FSR 2  83%    "+dimensions(Profile.pc_pixels(pixels,0,7)),OTHER_FSR_GRID if aa==6 else 0)
	for h:int in Profile.PC_HEIGHTS:
		# A saved cap may exceed the current window. Keep it selected so
		# F11 or dragging the window back to a larger display restores it.
		var higher:=h>=base.y
		if h!=height_limit and (higher or h*3<pixels.y):continue
		var label:=dimensions(Profile.pc_pixels(pixels,h,aa))
		add_item(("%dp → "%h if higher else "")+label,h)
	select(maxi(0,get_item_index(height_limit)))
