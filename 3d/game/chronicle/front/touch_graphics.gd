extends "res://chronicle/front/touch_dialog.gd"
## Shared by the front end and paused battles. The draft is deliberately local
## so Android Back and Cancel leave all graphics settings unchanged.
const Profile = preload("res://scripts/render_profile.gd")
const MOBILE_AA := [0,2,3,4,5,8]
const MOBILE_KEYS := ["aa","mobile_scale","ev","glow","relief","water"]
var draft: Dictionary
var values := {}
var options := {}

func _ready() -> void:
	draft = Settings.graphics.duplicate()
	# A desktop-only temporal mode resolves to FXAA on the mobile renderer.
	if int(draft.aa) not in MOBILE_AA:draft.aa = 2
	super()

func build() -> void:
	heading = words("高级画面")
	subheading = words("仅限制三维画面高度，界面始终为原生分辨率。")
	button("Back","取消",Rect2(1338,56,172,67),_close)
	_choice("mobile_scale","三维分辨率",153.,["原生","≤ 1440p","≤ 1080p","≤ 900p"],[0,1,2,3])
	_choice("aa","抗锯齿",248.,["跟随画质","FXAA","MSAA 2×","MSAA 4×","MSAA 8×","已关闭"],MOBILE_AA)
	_slider_row("ev","曝光补偿",343.)
	_slider_row("glow","高光泛光",438.)
	for i in 2:
		_choice("relief" if i==0 else "water","视差遮挡" if i==0 else "水面平面反射",
			533.+i*95.,["跟随画质","已开启","已关闭"],[0,1,2])
	button("Default","恢复画面默认",Rect2(93,755,350,72),_reset)
	button("Apply","应用画面",Rect2(1114,755,392,72),_apply,"red")

func paint() -> void:
	footer_line()

func _choice(key: String, title: String, y: float, names: Array, choices: Array) -> void:
	label(title,Rect2(96,y,318,72),26)
	options[key] = choices
	var captions := []
	for caption in names:captions.append(words(caption))
	var widths := line_widths(captions,1072.-(names.size()-1)*8.,24,2)
	var x := 432.
	for i in choices.size():
		var id := key+str(i)
		button(id,names[i],Rect2(x,y,widths[i],72),_select.bind(key,choices[i]),"tab",choices[i]==draft[key])
		x += widths[i]+8.

func _select(key: String, v: int) -> void:
	draft[key] = v
	var choices: Array = options[key]
	for i in choices.size():choose(key+str(i),choices[i]==v)

func _slider_row(key: String, title: String, y: float) -> void:
	label(title,Rect2(96,y,318,72),26)
	values[key] = label("",Rect2(1352,y,152,72),25,GOLD,2,HORIZONTAL_ALIGNMENT_RIGHT)
	var control := slider(key,draft[key],Profile.MINIMUM.get(key,0),Profile.MAXIMUM[key],
		1 if key=="ev" else 5,Rect2(432,y,900,72),_slide.bind(key))
	control.accessibility_name = words(title)
	_slide(control.value,key)

func _slide(value: float, key: String) -> void:
	draft[key] = roundi(value)
	values[key].text = ("%+.1f EV"%(value*.1)) if key=="ev" else ("%d%%"%roundi(value))

func _reset() -> void:
	for key in MOBILE_KEYS:
		var value: int = Profile.preset(Settings.quality)[key]
		if options.has(key):_select(key,value)
		else:
			at(key).value = value
			_slide(value,key)

func _apply() -> void:
	# Do not overwrite settings only exposed by the desktop renderer.
	var next: Dictionary = Settings.graphics.duplicate()
	for key in MOBILE_KEYS:next[key] = draft[key]
	Settings.set_graphics(next)
	_close()
