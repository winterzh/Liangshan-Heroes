extends OptionButton
## PC 选单与暂停面板共用。高级画面只编辑草稿，按“应用”前不写入设置。
const Profile=preload("res://scripts/render_profile.gd")
const Surface=preload("res://chronicle/interface/desktop_skin.gd")
const Phrases=preload("res://chronicle/front/phrases.gd")
signal custom_requested
signal preview_requested(id:int)
var staged:=false
var _shown:=-1

func _init()->void:
	name="GraphicsQuality"
	fit_to_longest_item=false
	allow_reselect=true
	Surface.action(self)
	add_theme_font_size_override("font_size",14)
	Surface.choices(get_popup())

func _ready()->void:
	item_selected.connect(_pick)
	if not staged:Settings.pc_resolution_changed.connect(_sync)
	Localize.language_changed.connect(func(_locale:String)->void:_translate())
	_translate()

func _translate()->void:
	clear()
	accessibility_name=Phrases.localized(Localize,"三维画质")
	for id in [2,1,0,Profile.CUSTOM]:
		add_item(Phrases.localized(Localize,Profile.NAMES[id]),id)
	show_profile(_shown if staged and _shown>=0 else Settings.selected_profile())

func show_profile(id:int)->void:
	_shown=id
	select(get_item_index(id))

func _sync()->void:
	show_profile(Settings.selected_profile())

func _pick(index:int)->void:
	var id:=get_item_id(index)
	if staged:
		preview_requested.emit(id)
		return
	if id==Profile.CUSTOM and (Settings.selected_profile()==id or Settings.custom_profile.is_empty()):
		_sync()
		custom_requested.emit()
		return
	Settings.set_preset(id)
	_sync()
