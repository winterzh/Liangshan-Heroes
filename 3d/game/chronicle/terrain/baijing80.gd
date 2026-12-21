extends CanvasLayer
## 只供内置《水泊百景》使用。地点是编辑器格心，游览从不移动或派遣单位。
const Ink=preload("res://ui/ink.gd")
const Touch=preload("res://scripts/touch_shell.gd")
const Words=preload("res://chronicle/terrain/tour_words80.gd")
const ID:="shuibo_baijing"
const PLACES:=[
	["翠云灯市",70,38,36.,35.,19.],
	["大名城关",80,26,32.,34.,-20.],
	["江州府衙",92,50,28.,35.,17.],
	["忠义山寨",22,17,36.,37.,-16.],
	["松崖山门",43,18,29.,30.,24.],
	["竹溪渡",16,53,29.,31.,-24.],
	["稻香村",19,71,34.,32.,25.],
	["临湖船坞",65,70,34.,32.,146.],
	["点将校场",93,36,28.,41.,-12.],
]
const SKY:=[
	["晴昼",Vector4(36.,-68.,.062,.53),.0],
	["斜阳",Vector4(17.,-114.,.213,.71),.0],
	["夜灯",Vector4(32.,-54.,.816,.60),.0],
	["烟雨",Vector4(27.,-87.,.285,.85),.782],
]
var stage
var battle:SagaBattle
var current:=0
var lighting:=0
var bar:Control
var chooser:Panel
var point:Button
var weather:Button
var prev:Button
var next_button:Button
var lens:Button
var resume:Button
var keys:Array[Button]=[]
var clean:=false
var touch:=false
var manual_light:=false
var initial_hud:=true
var initial_marks:=true
var last_size:=Vector2.ZERO

static func pose(index:int)->Dictionary:
	var row:Array=PLACES[posmod(index,PLACES.size())]
	return {"x":float(row[1])*2.+1.,"z":float(row[2])*2.+1.,"dist":row[3],"pitch":row[4],"yaw":row[5]}

func _button(host:Control,label:String,title:String,r:Rect2,press:Callable,size_px:int)->Button:
	var b:=Ink.button(host,title,r,press,size_px,2)
	b.name=label
	b.mouse_filter=Control.MOUSE_FILTER_STOP
	b.clip_text=true
	b.mouse_force_pass_scroll_events=false
	for pair in [["normal","112d2ef1"],["hover","214c47ff"],["pressed","0c1c20ff"]]:
		b.add_theme_stylebox_override(pair[0],Ink.box(Color(pair[1]),Color("c09f695c"),1,3))
	b.add_theme_color_override("font_color",Color("efe4c7"))
	return b

func setup(host)->void:
	layer=6
	name="Baijing80"
	process_mode=Node.PROCESS_MODE_ALWAYS
	stage=host
	battle=host.battle
	touch=battle.hud.touch_ui
	bar=Control.new()
	bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	prev=_button(bar,"Previous","‹",Rect2(0,0,34,34),go.bind(-1),25)
	point=_button(bar,"Place","",Rect2(36,0,145,34),toggle,16)
	next_button=_button(bar,"Next","›",Rect2(183,0,34,34),go.bind(1),25)
	weather=_button(bar,"Weather","",Rect2(224,0,62,34),change_light,15)
	lens=_button(bar,"Clear","净景",Rect2(288,0,58,34),set_clean.bind(true),15)
	bar.size=Vector2(346.,34.)
	chooser=Ink.panel(bar,Rect2(0,39,346,134),Color("0f2527fa"),Color("dbc28b80"),1)
	chooser.mouse_filter=Control.MOUSE_FILTER_STOP
	for i in PLACES.size():
		var title:=str(PLACES[i][0])
		var b:=_button(chooser,"Stop%d"%i,title,Rect2(7.+(i%3)*111.,7.+floori(i/3.)*41.,109.,38.),visit.bind(i),15)
		keys.append(b)
	chooser.hide()
	resume=_button(bar,"Resume","返回",Rect2(0,0,63,37),set_clean.bind(false),15)
	resume.hide()
	var saved:Variant=stage.view_data.get("tour")
	if saved is Dictionary:
		current=_bounded_index(saved.get("place"),PLACES.size())
		lighting=_bounded_index(saved.get("sky"),SKY.size())
		manual_light=true
	Localize.language_changed.connect(_language)
	_language()
	_position()
	if not stage.args.has("night") and not stage.args.has("rain"):
		stage.season.start=SKY[lighting][1]
		if manual_light:stage.season.forced_rain=SKY[lighting][2]

func _bounded_index(value:Variant,limit:int)->int:
	return clampi(int(value),0,limit-1) if value is int or value is float else 0

func bookmark()->Dictionary:
	return {"place":current,"sky":lighting}

func _position()->void:
	var vp:=get_viewport().get_visible_rect().size
	var p:Vector2=battle.hud.campaign_objective_position()
	var inset:=Touch.safe(get_viewport())
	var left:=inset.x+12.
	var right:=vp.x-inset.z-(224. if touch else 130.)
	if not battle.level.top_status(battle).is_empty():
		left=p.x
		right=vp.x-inset.z-15.
	else:p.y=inset.y+(10. if touch else 12.)
	var factor:=minf(1.42 if touch else 1.,(right-left)/bar.size.x)
	bar.scale=Vector2.ONE*clampf(factor,.78,1.42)
	bar.position=Vector2(clampf(vp.x*.5-bar.size.x*bar.scale.x*.5,left,right-bar.size.x*bar.scale.x),p.y).round()
	# The clean view leaves a thumb-sized way back at the edge, off the scene's focus.
	resume.position=((Vector2(inset.x+14.,inset.y+14.)-bar.position)/bar.scale).round() if touch else Vector2.ZERO
	resume.self_modulate=Color(1,1,1,.75) if touch else Color.WHITE
	last_size=vp

func _caption(b:Button,title:String,px:int)->void:
	var font:=b.get_theme_font("font")
	while px>12 and font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>b.size.x-6.:
		px-=1
	b.add_theme_font_size_override("font_size",px)
	b.text=title

func _language(_locale: String="")->void:
	for i in keys.size():_caption(keys[i],Words.text(PLACES[i][0]),15)
	_caption(lens,Words.text("净景"),15)
	_caption(resume,Words.text("返回"),15)
	if not touch:
		point.tooltip_text=Words.text("展开九处景观")
		prev.tooltip_text=Words.text("上一景  Page Up")
		next_button.tooltip_text=Words.text("下一景  Page Down")
		weather.tooltip_text=Words.text("切换晴昼、斜阳、夜灯、烟雨")
		lens.tooltip_text=Words.text("暂收界面  F10   ·   再按 F10 或 Esc 返回")
	_refresh()

func _refresh()->void:
	_caption(point,"%02d %s ▾"%[current+1,Words.text(PLACES[current][0])],16)
	_caption(weather,Words.text(SKY[lighting][0]),15)
	for i in keys.size():
		keys[i].add_theme_color_override("font_color",Color("f7c474") if i==current else Color("efe4c7"))

func toggle()->void:
	chooser.visible=not chooser.visible

func go(step:int)->void:
	visit(current+step)

func visit(index:int)->void:
	current=posmod(index,PLACES.size())
	battle.camera.hold_manual_view()
	stage.eye._stop_watch()
	stage.eye.recall(pose(current))
	chooser.hide()
	_refresh()

func change_light()->void:
	lighting=(lighting+1)%SKY.size()
	manual_light=true
	chooser.hide()
	_refresh()

func set_clean(value:bool)->void:
	if value==clean:return
	clean=value
	chooser.hide()
	if clean:
		initial_hud=battle.hud.visible
		initial_marks=stage.layer.visible
	battle.hud.visible=initial_hud and not clean
	stage.layer.visible=initial_marks and not clean
	for child in bar.get_children():
		if child is Button:child.visible=(child==resume) if clean else (child!=resume)
	resume.visible=clean and touch

func _input(event:InputEvent)->void:
	if not visible or not is_instance_valid(stage) or stage.released:return
	if clean and not touch and event is InputEventMouseMotion:
		resume.visible=Rect2(bar.position-Vector2(9,9),Vector2(96,67)).has_point(event.position)
	if event is InputEventMouseButton and event.pressed and chooser.visible:
		if not chooser.get_global_rect().has_point(event.position) and not point.get_global_rect().has_point(event.position):
			chooser.hide()
	if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.ctrl_pressed or event.meta_pressed:return
	if event.keycode==KEY_ESCAPE and (clean or chooser.visible):
		chooser.hide()
		set_clean(false)
	elif Settings.keybinds.values().has(event.keycode):return
	elif event.keycode==KEY_F10:set_clean(not clean)
	elif event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:go(1 if event.keycode==KEY_PAGEDOWN else -1)
	else:return
	get_viewport().set_input_as_handled()

func _process(delta:float)->void:
	if not is_instance_valid(stage) or stage.released or not is_instance_valid(battle):return
	visible=battle.phase==SagaBattle.Phase.FIGHT and not get_tree().paused and not stage.args.has("clean")
	if not visible:
		if clean:set_clean(false)
		return
	if last_size!=get_viewport().get_visible_rect().size or touch!=battle.hud.touch_ui:
		touch=battle.hud.touch_ui
		_position()
	if manual_light:
		var mix_by:=1.-exp(-4.6*delta/maxf(.05,Engine.time_scale))
		var old:Vector4=stage.season.start
		stage.season.start=old.lerp(SKY[lighting][1],mix_by)
		stage.season.forced_night=-1.
		stage.season.forced_rain=lerpf(stage.season.rain,float(SKY[lighting][2]),mix_by)
