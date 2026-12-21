extends ColorRect
## Read-only coda. No writes, RNG, unlocks or calls back into combat.
const TERRACE := "忠义堂"
const SHORE := "水泊岸边"
const CARDS := {
	"seal":["zhang_shun","张顺",SHORE,"海鳅船停了！人已接到我船上，靠岸交给兄弟们。"],
	"deliver":["song_jiang","宋江",TERRACE,"张顺接俘，岸军一路押到堂前。今日有功的弟兄，都记下了。"],
	"look":["lin_chong","林冲",TERRACE,"林冲望着堂前的高俅，半晌不语，握紧了拳头。"],
	"afloat":["zhang_shun","张顺",SHORE,"高俅在船上。靠稳了，岸上兄弟接手！"],
	"ashore":["wu_yong","吴用",SHORE,"人已上岸。余下这程，由寨中弟兄护送到堂前。"],
	"relief":["wu_yong","吴用",SHORE,"原先的接应断了，另一路水军沿港汊追上，把高俅带回山寨。"],
	"later":["wu_yong","吴用",SHORE,"收兵后水军搜遍港汊，拿住了高俅，已押到堂前。"],
	"courtesy":["song_jiang","宋江",TERRACE,"太尉请上座。取衣来换，再摆酒压惊。"],
	"release":["gao_qiu","高俅",TERRACE,"宋江以礼相待，遣人送高俅回京。堂外，水泊渐归平静。"],
}
var beats: Array = []
var index := 0
var age := 0.0
var duration := 5.0
var panel: PanelContainer
var portrait: TextureRect
var kicker: Label
var speaker: Label
var line: Label
var next: Button
var skip: Button
var return_focus: Control
var complete := false
var touch := preload("res://scripts/touch_shell.gd").enabled()


static func route(level, result: Dictionary) -> String:
	if not result.get("core_cleared",false):return ""
	if result.get("done_ids",[]).has("gao_capture"):return "personal"
	if level.capture_lost:return "interrupted"
	if level.landed:return "shore"
	if level.recovered:return "boat"
	return "regular"


static func sequence(outcome:String) -> Array:
	match outcome:
		"personal":return ["seal","deliver","look","courtesy","release"]
		"boat":return ["afloat","ashore","courtesy","release"]
		"shore":return ["ashore","courtesy","release"]
		"interrupted":return ["relief","courtesy","release"]
		"regular":return ["later","courtesy","release"]
	return []


func play(host:Control, outcome:String, replay:Control) -> void:
	if not is_instance_valid(host) or host.has_node("CampaignEpilogue"):return
	beats=sequence(outcome)
	if beats.is_empty():return
	name="CampaignEpilogue"
	process_mode=Node.PROCESS_MODE_ALWAYS
	theme=UITheme.shared()
	color=Color("101e22")
	mouse_filter=Control.MOUSE_FILTER_STOP
	z_index=8
	return_focus=replay
	host.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel=PanelContainer.new()
	panel.name="StoryPanel"
	add_child(panel)
	var frame:=StyleBoxFlat.new()
	frame.bg_color=Color("211e19")
	frame.border_color=Color("b09056")
	frame.set_border_width_all(2)
	frame.set_content_margin_all(26.0)
	panel.add_theme_stylebox_override("panel",frame)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",28)
	panel.add_child(row)
	portrait=TextureRect.new()
	portrait.name="Portrait"
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size=Vector2(228,228)
	row.add_child(portrait)
	var column:=VBoxContainer.new()
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	column.alignment=BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation",10)
	row.add_child(column)
	kicker=_label(column,"Location",16,Color("bfa26e"))
	speaker=_label(column,"Speaker",32,Color("f0d397"))
	line=_label(column,"Dialogue",21,Color("f4ebd9"))
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	line.size_flags_vertical=Control.SIZE_EXPAND_FILL
	line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var actions:=HBoxContainer.new()
	actions.alignment=BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation",14)
	column.add_child(actions)
	skip=_control(actions,"SkipEpilogue","跳过尾声",_close)
	next=_control(actions,"NextBeat","继续",_advance)
	resized.connect(_layout)
	_layout()
	_present()
	next.grab_focus()


func _label(parent:Control, id:String, pts:int, ink:Color) -> Label:
	var item:=Label.new()
	item.name=id
	item.add_theme_font_size_override("font_size",pts)
	item.add_theme_color_override("font_color",ink)
	parent.add_child(item)
	return item


func _control(parent:Control,id:String, source:String,cb:Callable) -> Button:
	var button:=Button.new()
	button.name=id
	button.custom_minimum_size=Vector2(192,64) if touch else Vector2(134,39)
	button.add_theme_font_size_override("font_size",20 if touch else 16)
	Localize.bind_text(button,source)
	button.pressed.connect(cb)
	parent.add_child(button)
	return button


func _layout() -> void:
	if not is_instance_valid(panel):return
	var safe := preload("res://scripts/touch_shell.gd").safe(get_viewport()) if touch else Vector4.ZERO
	var room := size - Vector2(safe.x + safe.z, safe.y + safe.w)
	var w:=minf(1000.0,room.x-96.0)
	var h:=minf(448.0 if touch else 420.0,room.y-86.0)
	panel.size=Vector2(w,h)
	panel.position=Vector2(safe.x,safe.y)+(room-panel.size)*0.5
	portrait.custom_minimum_size.x=clampf(w*0.22,120.0,230.0)


func _present() -> void:
	age=0.0
	var card:Array=CARDS[beats[index]]
	portrait.texture=Art.portrait_texture(card[0])
	kicker.text=Localize.text(card[2])+"    ·    %02d / %02d" % [index+1,beats.size()]
	speaker.text=Localize.text(card[1])
	line.text=Localize.text(card[3])
	duration=clampf(2.0+line.text.length()*(0.062 if Localize.is_wide_locale() else 0.14),5.0,11.5)
	panel.modulate.a=0.0
	queue_redraw()


func _process(delta:float) -> void:
	if complete or beats.is_empty():return
	age+=minf(delta,0.12)
	panel.modulate.a=clampf(age*4.5,0.0,1.0)
	if age>=duration:_advance()
	else:queue_redraw()


func _advance() -> void:
	if complete or age<0.2:return
	index+=1
	if index>=beats.size():_close()
	else:_present()


func _close() -> void:
	if complete:return
	complete=true
	hide()
	if is_instance_valid(return_focus) and return_focus.is_visible_in_tree():return_focus.grab_focus()
	queue_free()


func _input(event:InputEvent) -> void:
	if complete or not event is InputEventKey:return
	if event.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo and age>=0.2:
			if event.keycode==KEY_ESCAPE or skip.has_focus():_close()
			else:_advance()


func _draw() -> void:
	if complete or beats.is_empty() or not is_instance_valid(panel):return
	var water:bool=CARDS[beats[index]][2]==SHORE
	var border:=Color("c4a169")
	var bg:=Color("10252a") if water else Color("261811")
	draw_rect(Rect2(Vector2.ZERO,size),bg)
	if water:
		var moon:=Vector2(size.x*0.76,size.y*0.19)
		draw_circle(moon,64,Color("c9bb95"))
		for row in 13:
			var y:=size.y*(0.7+0.026*row)
			for col in 9:
				var span:=size.x/8.0
				var x:=span*(col-0.65+0.12*sin(age*0.8+row*2.7))
				var shimmer:=absf(x+span*0.25-moon.x)<span*0.85
				draw_line(Vector2(x,y),Vector2(x+span*(0.31+0.13*sin(row+col)),y),Color("877b55") if shimmer else Color("2a484c"),1.5,true)
	else:
		for side in [0.09,0.91]:
			var top:=Vector2(size.x*side,0)
			draw_line(top,top+Vector2(0,size.y),Color("542919"),28,true)
			for h in [0.09,0.91]:
				var p:=Vector2(top.x,size.y*h)
				draw_line(p-Vector2(16,0),p+Vector2(16,0),border,4,true)
		for n in 3:
			var y:=size.y*0.10+n*10
			draw_line(Vector2(0,y),Vector2(size.x,y),Color("63311f"),4,true)
	draw_rect(Rect2(Vector2(27,27),size-Vector2(54,54)),Color("785f3c"),false,1.0)
	var a:=panel.position+Vector2(1,panel.size.y+12)
	var part:float=(panel.size.x-2.0)/beats.size()
	for i in beats.size():
		var from:=a+Vector2(part*i,0)
		draw_line(from,from+Vector2(part-6,0),Color("574733"),3)
		var progress:=1.0 if i<index else (clampf(age/duration,0,1) if i==index else 0.0)
		if progress>0:draw_line(from,from+Vector2((part-6)*progress,0),border,3)
