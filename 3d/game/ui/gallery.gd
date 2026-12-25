extends Control
## The controls share a design space with the battle HUD. Empty space passes drag input to the camera.
const Ink = preload("res://ui/ink.gd")
const Actor = preload("res://scripts/actor.gd")
const Diorama = preload("res://chronicle/front/diorama.gd")
const ThemeArt = preload("res://chronicle/core/ui_theme.gd")
const Handset=preload("res://scripts/touch_shell.gd")
var _hand:=Handset.enabled()
var _rows:=3 if Handset.enabled() else 5
var _badge:TextureRect
var _imprint_label:Label
const LIST_PITCH := 45.
const ORIGINAL := {"linchong":"lin_chong","liutang":"liu_tang","gongsun":"gongsun_sheng"}
const Repertoire = preload("res://chronicle/front/repertoire.gd")
const SHORTCUTS := ["8","9","0","-"]
const RECORDS := {
	"gongsun": ["公孙胜", "入云龙", "天闲星", "蓟州人，道号一清。", "披发仗剑，踏罡布斗。", "风穿林，浪翻雪，舟师乘势破连船。"],
	"linchong": ["林冲", "豹子头", "天雄星", "东京八十万禁军教头。", "风雪夜奔，投梁山泊。", "横马当关，守定东岸进寨之路。"],
	"liutang": ["刘唐", "赤发鬼", "天异星", "东潞州人，赤发紫棠面。", "早随晁盖上梁山。", "受计掌船，芦花深处候风来。"],
	"guard": ["朴刀手", "梁山步军", "地利", "守寨步卒，结阵迎敌。", "随主将拒敌于岸上。", "行则列阵，止则据守。"],
	"imperial": ["刀盾兵", "官军步卒", "军阵", "官军岸路先锋。", "持盾逼近，列队攻寨。", "随连环舰队自东北岸来。"]
}
const Folio = preload("res://chronicle/interface/folio_skills.gd")
var skills: Folio
var viewer: Node3D
var record: Array
var book: Label
var name_tag: Label
var title_tag: Label
var seal: Label
var bio: Label
var line: Label
var controls: Panel
var play_button: Button
var slider: HSlider
var counter: Label
var actions: Array[Button] = []
var orbit_button: Button
var zoom_button: Button
var select_buttons: Array[Button] = []
var pace_button: Button
var pace := 1.0
var commit_button: Button
var paper: ColorRect
var resume_button: Button

var leaf: Control
var heading: Control
var plate: Control
var portraits: Array[Texture2D] = []
var shelf: Rect2
var compact := false
var page := 0
var filtered: Array[String] = []
var search: LineEdit
var previous: Button
var next: Button
var pagination: Label
var back_button: Button
var extras: Panel
var motions: Array = []
var technique_page := 0
var technique_count := 0
var technique_heading: Label
var technique_prev: Button
var technique_next: Button
var last_extra := ""
var techniques: Array[Button] = []
var book_page: Panel
var prose: RichTextLabel
var long_title: Label
var _handy: Button
var _copies: Dictionary
var _pictured := ""
var bios: Script

func setup(host: Node3D) -> void:
	viewer = host
	bios = load("res://chronicle/core/bios.gd")
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper = ColorRect.new()
	paper.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(paper)
	paper.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/paper.gdshader")
	paper.material = mat
	leaf = Control.new()
	leaf.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(leaf)
	leaf.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	leaf.draw.connect(_illustrate)
	var emblem := TextureRect.new()
	_badge=emblem
	emblem.texture = preload("res://ui/seal.svg")
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(emblem)
	Ink.at(emblem,Rect2(64,48,47,47))
	book = Ink.label(self,"水 浒 英 雄 传",24,Rect2(125,41,261,36))
	_imprint_label=Ink.label(self,"梁  山  人  物  志",14,Rect2(126,75,250,24),Ink.ASH,2)
	heading = Control.new()
	heading.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(heading)
	title_tag = Ink.label(heading,"",26,Rect2(68,205,310,44),Ink.RED,0)
	name_tag = Ink.label(heading,"",76,Rect2(58,247,372,115),Ink.INK,1)
	name_tag.add_theme_constant_override("outline_size",1)
	name_tag.add_theme_color_override("font_outline_color",Ink.INK)
	plate = Control.new()
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	heading.add_child(plate)
	plate.draw.connect(_imprint)
	seal = Ink.label(plate,"",22,Rect2(0,0,36,92),Ink.MILK,1,HORIZONTAL_ALIGNMENT_CENTER)
	seal.add_theme_constant_override("line_spacing",0)
	bio = Ink.label(heading,"",20,Rect2(67,403,390,100),Ink.INK)
	bio.add_theme_constant_override("line_spacing",10)
	line = Ink.label(heading,"",16,Rect2(68,510,417,43),Ink.ASH,2)
	zoom_button = _control(heading,"近  观",Rect2(67,589,129,46),viewer.toggle_zoom)
	orbit_button = _control(heading,"环  视",Rect2(210,589,129,46),viewer.toggle_orbit)
	zoom_button.tooltip_text = "F   切换全身与近景"
	orbit_button.tooltip_text = "O   开启或停止自动环视"
	commit_button = _control(self,"风火梁山泊",Rect2(66,773,230,51),viewer.primary)
	commit_button.tooltip_text = "回车   开始梁山水战"
	if preload("res://chronicle/exercise/record.gd").exists() or preload("res://scripts/logic/archive.gd").exists():
		resume_button = _control(self,"续战",Rect2(309,773,84,51),viewer.resume)
		resume_button.tooltip_text = "F9   读取进度"
	controls = Ink.panel(self,Rect2(460,766,930,106),Color.TRANSPARENT)
	controls.draw.connect(_paint_strip)
	controls.mouse_filter = MOUSE_FILTER_STOP
	for i in Actor.CLIPS.size():
		var btn := _control(controls,Actor.LABELS[i],Rect2(14+i*109,8,103,43),viewer.set_clip.bind(i),i)
		btn.tooltip_text = "数字键 %d" % (i+1)
		actions.append(btn)
	pace_button = _control(controls,"1.0 ×",Rect2(800,7,108,44),_pace)
	pace_button.tooltip_text = "切换播放速度"
	play_button = _control(controls,"暂停",Rect2(16,60,81,38),viewer.toggle_playback)
	play_button.tooltip_text = "空格   暂停或播放     [  ]   逐帧查看"
	counter = Ink.label(controls,"",17,Rect2(735,60,178,38),Ink.GOLD,2,HORIZONTAL_ALIGNMENT_CENTER)
	slider = HSlider.new()
	controls.add_child(slider)
	slider.focus_mode = Control.FOCUS_NONE
	slider.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	slider.max_value = 1.
	slider.step = .0001
	slider.scrollable = false
	var track := Ink.box(Color("5c756c"),Color.TRANSPARENT,0,2)
	track.set_content_margin_all(2.)
	slider.add_theme_stylebox_override("slider",track)
	for prop in ["grabber_area","grabber_area_highlight"]:
		slider.add_theme_stylebox_override(prop,Ink.box(Ink.GOLD,Color.TRANSPARENT,0,2))
	slider.add_theme_icon_override("grabber",_thumb(16))
	slider.add_theme_icon_override("grabber_highlight",_thumb(20))
	if _hand:
		slider.add_theme_icon_override("grabber",_thumb(29))
		slider.add_theme_icon_override("grabber_highlight",_thumb(32))
	slider.value_changed.connect(viewer.scrub)
	Ink.at(slider,Rect2(108,63,616,33))
	_setup_pages()
	skills=Folio.new()
	add_child(skills)
	skills.setup(heading)
	skills.demonstration.connect(viewer.preview_skill)
	skills.reading.connect(_on_reading)
	resized.connect(layout)
	layout()
	sync()

func _setup_pages() -> void:
	_copies = Diorama.roles()
	_handy = _control(heading,"生  平",Rect2(350,589,118,46),read)
	_handy.tooltip_text = "B   阅读或收起人物生平"
	book_page = Ink.panel(heading,Rect2(53,159,460,405),Color("fbf2dfed"),Color("a27948ad"),1)
	book_page.mouse_filter = MOUSE_FILTER_STOP
	book_page.mouse_force_pass_scroll_events = false
	long_title = Ink.label(book_page,"",25,Rect2(19,9,418,43),Ink.RED,1)
	prose = RichTextLabel.new()
	book_page.add_child(prose)
	prose.mouse_force_pass_scroll_events = false
	prose.add_theme_font_override("normal_font",Ink.face())
	prose.add_theme_font_size_override("normal_font_size",18)
	prose.add_theme_color_override("default_color",Ink.INK)
	prose.add_theme_constant_override("line_separation",5)
	prose.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	var scroll := prose.get_v_scroll_bar()
	scroll.custom_minimum_size.x = 10
	scroll.add_theme_stylebox_override("scroll",Ink.box(Color("dfd1b6"),Color.TRANSPARENT,0,4))
	for style in ["grabber","grabber_highlight","grabber_pressed"]:
		scroll.add_theme_stylebox_override(style,Ink.box(Color("93654e"),Color.TRANSPARENT,0,4))
	prose.scroll_active = true
	prose.selection_enabled = true
	Ink.at(prose,Rect2(19,57,427,333))
	book_page.hide()
	search = LineEdit.new()
	search.placeholder_text = "姓名、诨名或造型"
	search.clear_button_enabled = true
	search.add_theme_color_override("font_color",Ink.MILK)
	search.add_theme_color_override("font_placeholder_color",Ink.CELADON)
	search.add_theme_color_override("caret_color",Ink.GOLD)
	search.add_theme_font_override("font",Ink.face(2))
	search.add_theme_font_size_override("font_size",15)
	for style in ["normal","focus","read_only"]:
		var edge := Ink.box(Color("102925"),Ink.GOLD if style=="focus" else Color("668879"),1,4)
		edge.content_margin_left = 8.
		edge.content_margin_right = 6.
		search.add_theme_stylebox_override(style,edge)
	add_child(search)
	search.size = Vector2(244,31)
	search.tooltip_text = DesktopHost.hint("Ctrl + F    搜姓名、诨名、星号或造型")
	search.text_changed.connect(filter_list)
	search.text_submitted.connect(_confirm_filter)
	previous = Ink.jade_button(self,"‹",Rect2(0,0,43,31),turn_page.bind(-1),22)
	next = Ink.jade_button(self,"›",Rect2(0,0,43,31),turn_page.bind(1),22)
	previous.tooltip_text = "Page Up    上一页"
	next.tooltip_text = "Page Down    下一页"
	pagination = Ink.label(self,"",15,Rect2(0,0,110,31),Ink.GOLD,2,HORIZONTAL_ALIGNMENT_CENTER)
	back_button = Ink.jade_button(self,"返回图鉴    Esc" if viewer.return_to.get("page")=="codex" else "返回主菜单    Esc",Rect2(0,0,162,32),viewer.go_back,15)
	extras = Ink.panel(self,Rect2(0,0,264,114),Color("112d2ded"),Color("cfa96fa8"),1)
	extras.mouse_filter = MOUSE_FILTER_STOP
	technique_heading = Ink.label(extras,"动作分解",14,Rect2(52,1,160,28),Ink.GOLD,2,HORIZONTAL_ALIGNMENT_CENTER)
	technique_prev = Ink.jade_button(extras,"‹",Rect2(6,3,34,25),turn_techniques.bind(-1),20)
	technique_next = Ink.jade_button(extras,"›",Rect2(223,3,34,25),turn_techniques.bind(1),20)
	technique_prev.tooltip_text = "Shift + [    上一组招式"
	technique_next.tooltip_text = "Shift + ]    下一组招式"
	for i in 4:
		var btn := _control(extras,"",Rect2(9+i%2*125,31+floori(i/2.)*40,121,38),play_technique.bind(i),7+i)
		techniques.append(btn)
	portraits.resize(_rows)
	for i in _rows:
		var btn := _control(self,"",Rect2(0,0,244,43),viewer.change_actor.bind(i),i)
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		select_buttons.append(btn)
	filter_list("",true)

func remember() -> Dictionary:
	return {"search":search.text, "page":page, "pace":pace, "book":book_page.visible, "actions":technique_page}

func restore(state:Dictionary) -> void:
	search.text=state.get("search","")
	filter_list(search.text)
	page=clampi(int(state.get("page",0)),0,maxi(0,_page_count()-1))
	_fill_page()
	pace=float(state.get("pace",1.))
	pace_button.text=("%.2f ×" if pace==.25 else "%.1f ×")%pace
	technique_page=clampi(int(state.get("actions",0)),0,maxi(0,technique_count-1))
	_refresh_techniques()
	if state.get("book",false) and not book_page.visible:read()

func _name(key: String) -> String:
	return RECORDS[key][0] if RECORDS.has(key) else str(_copies.get(key,key))

func _entry(key: String) -> String:
	if ORIGINAL.has(key):
		return ORIGINAL[key]
	return viewer.Roster.identity(key)

func _alias(key: String) -> String:
	if RECORDS.has(key):
		return RECORDS[key][1]
	var unit := _entry(key)
	if key!=unit:
		return "剧情造型"
	if bios.STAR.has(unit):
		return str(bios.STAR[unit][2])
	return "梁山人物志"

func _portrait(key: String) -> Texture2D:
	if RECORDS.has(key):
		return Ink.portrait_texture(key)
	var art := get_node_or_null("/root/Art")
	return art.ui_portrait_texture(_entry(key),key) if art else null

func _new_record(key: String) -> Array:
	if RECORDS.has(key):
		return RECORDS[key]
	var full := _name(key)
	var unit := _entry(key)
	var personal := full.get_slice("·",0)
	var decoration := full.get_slice("·",1) if full.contains("·") else ""
	var caption := _alias(key)
	var stamp := "水浒"
	var sub := decoration
	if bios.STAR.has(unit):
		var row: Array = bios.STAR[unit]
		stamp = str(row[1])
		caption = str(row[2])
		sub = "梁山泊第 %d 位"%int(row[0])+("    ·    "+decoration if decoration!="" else "")
	elif caption=="梁山人物志":
		caption = "水浒人物"
	var short_bio := str(bios.call("get_bio",unit,personal)) if bios.BIOS.has(unit) or bios.STAR.has(unit) else ""
	return [personal,caption,stamp,short_bio,"",sub]

func read() -> void:
	if not _handy.visible:
		return
	book_page.visible = not book_page.visible
	if book_page.visible:
		long_title.text = _name(viewer.hero)+" · 生平"
		_fit(long_title,415.,25,1)
		var source := str(bios.call("get_lore",_entry(viewer.hero),_name(viewer.hero)))
		prose.text = "\n".join(source.split("\n",false))
		prose.scroll_to_line(0)
	_display_heading()

func _on_reading(_active:bool) -> void:
	_display_heading()

func _display_heading() -> void:
	for node in [name_tag,title_tag,plate]:
		node.visible = not book_page.visible
	if skills:
		skills.note_panel.visible = not book_page.visible and skills.current>=0
	for node in [bio,line]:
		node.visible=not book_page.visible and (not skills or skills.current<0)
	_handy.text = "收  起" if book_page.visible else "生  平"
	_handy.queue_redraw()
	leaf.queue_redraw()

func filter_list(value: String, follow := false) -> void:
	var needle := value.strip_edges().to_lower()
	filtered.clear()
	for key in viewer.all_roles:
		var unit := _entry(key)
		var words: String = (_name(key)+" "+str(key)+" "+unit+" "+_alias(key)+" "+str(bios.call("star_label",unit))).to_lower()
		if needle=="" or words.contains(needle):
			filtered.append(key)
	page = maxi(0,floori(filtered.find(viewer.hero)/float(_rows))) if follow else 0
	_fill_page()

func _fill_page() -> void:
	var begin := page*_rows
	viewer.available.assign(filtered.slice(begin,mini(filtered.size(),begin+_rows)))
	pagination.text = "%d  /  %d"%[page+1,_page_count()] if filtered else "未找到"
	pagination.tooltip_text = "共 %d 个造型"%filtered.size()
	previous.disabled = _page_count()<2
	next.disabled = previous.disabled
	for i in _rows:
		var btn: Button = select_buttons[i]
		btn.visible = i<viewer.available.size()
		if not btn.visible:
			portraits[i] = null
			continue
		var key: String = viewer.available[i]
		portraits[i] = _portrait(key)
		btn.text = _name(key)
		btn.tooltip_text = btn.text+"    "+_alias(key)
		btn.queue_redraw()
	_layout_shelf()

func _page_count() -> int:
	return ceili(filtered.size()/float(_rows))

func turn_page(step: int) -> void:
	if _page_count()<2:
		return
	page = posmod(page+step,_page_count())
	_fill_page()

func _confirm_filter(_value: String) -> void:
	if not viewer.available.is_empty():
		viewer.change_actor(0)
		search.release_focus()

func _fit(node: Label, width: float, maximum: int, face := 0) -> int:
	var measured := Ink.face(face).get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,maximum).x
	var font_size := clampi(floori(maximum*width/maxf(width,measured)),14,maximum)
	node.add_theme_font_size_override("font_size",font_size)
	return font_size

func play_technique(i:int) -> void:
	var slot:=technique_page*4+i
	if slot>=0 and slot<motions.size():viewer.play_motion(motions[slot])

func turn_techniques(step:int) -> void:
	if technique_count<=1:
		return
	technique_page = posmod(technique_page+step,technique_count)
	_refresh_techniques()

func _refresh_techniques() -> void:
	var available: Array = motions
	technique_count = ceili(available.size()/4.)
	extras.size.y=114. if available.size()>2 else 75.
	extras.visible = technique_count>0
	technique_prev.visible = technique_count>1
	technique_next.visible = technique_count>1
	var words=get_node_or_null("/root/Localize")
	var category:="劳作" if "MineGold" in available else "其他动作"
	var title:String=words.text(category) if words else category
	technique_heading.text = title if technique_count<=1 else title+"   %d / %d"%[technique_page+1,technique_count]
	_fit(technique_heading,142.,15,2)
	for i in techniques.size():
		var btn:Button = techniques[i]
		var slot := i+technique_page*4
		btn.visible = slot<available.size()
		if btn.visible:
			var clip:String = available[slot]
			var caption:=Repertoire.title(clip,true)
			var full:=Repertoire.title(clip)
			if caption==clip:
				caption="动作 "+str(slot+1)
				full=caption
			btn.text = words.text(caption) if words else caption
			btn.tooltip_text = SHORTCUTS[i]+"   "+(str(words.text(full)) if words else full)
			btn.queue_redraw()
	_layout_shelf()

func handle_input(event: InputEvent) -> bool:
	if not visible:
		return false
	if event is InputEventMouseButton and event.pressed:
		if skills and skills.visible and skills.get_global_rect().has_point(event.position) and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			return true
		if extras.visible and extras.get_global_rect().has_point(event.position) and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			turn_techniques(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
			return true
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and shelf.has_point(event.position):
			turn_page(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
			return true
		if event.button_index==MOUSE_BUTTON_LEFT and search.has_focus() and not search.get_global_rect().has_point(event.position):
			search.release_focus()
	if not event is InputEventKey or not event.pressed:
		return false
	if DesktopHost.shortcut(event) and event.keycode==KEY_F:
		search.grab_focus()
		search.select_all()
		return true
	if search.has_focus():
		if event.keycode==KEY_ESCAPE:
			search.release_focus()
			search.clear()
			filter_list("",true)
			return true
		return false
	if event.echo:
		return false
	if technique_count>1 and event.shift_pressed and event.keycode in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT]:
		turn_techniques(-1 if event.keycode==KEY_BRACKETLEFT else 1)
		return true
	if event.keycode==KEY_ESCAPE and book_page.visible:
		read()
		return true
	if event.keycode==KEY_B and _handy.visible:
		read()
		return true
	if event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
		turn_page(-1 if event.keycode==KEY_PAGEUP else 1)
		return true
	return false

func _thumb(diameter: int) -> ImageTexture:
	var thumb := Image.create(diameter,diameter,false,Image.FORMAT_RGBA8)
	for y in diameter:
		for x in diameter:
			var distance := absf(x+.5-diameter*.5)+absf(y+.5-diameter*.5)
			if distance>=diameter*.5:
				continue
			var color := Ink.MILK if diameter>16 else Ink.GOLD
			if distance<diameter*.18:
				color = Ink.RED
			thumb.set_pixel(x,y,color)
	return ImageTexture.create_from_image(thumb)

# 保留原生 Button 的焦点、按压、工具提示与命中范围，只在 draw 信号内绘制按钮。
func _control(parent: Control, value: String, area: Rect2, click: Callable, index := -1) -> Button:
	var btn := Ink.button(parent,value,area,click)
	btn.clip_text = true
	for key in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_disabled_color"]:
		btn.add_theme_color_override(key,Color.TRANSPARENT)
	btn.draw.connect(_paint_button.bind(btn,index))
	return btn

func _imprint() -> void:
	var r := Rect2(Vector2.ZERO,plate.size)
	Ink.wash(plate,r,Ink.RED.lightened(.08),Ink.RED,2.)
	Ink.outline(plate,r.grow(-3),Color("ebbc88"),1.5)
	for i in 15:
		var x := 1. if i%2 else r.size.x-1.
		plate.draw_circle(Vector2(x,3.+fmod(i*17.7,r.size.y-6.)),.9,Color("f6e3b77d"))

func _illustrate() -> void:
	var base := heading.position
	var border := Color("9973425f")
	for x in [24.,29.]:
		leaf.draw_line(Vector2(x,0),Vector2(x,size.y),border,1.2,true)
	for y in [55.,size.y-55.]:
		Ink.diamond(leaf,Vector2(26.5,y),6.,Ink.RED)
		Ink.diamond(leaf,Vector2(26.5,y),2.5,Ink.PAPER)
	Ink.hills(leaf,Rect2(Vector2(175,69)+base,Vector2(342,115)),Color("223f46ad"),Color("b446303a"))
	Ink.rule(leaf,base+Vector2(68,383),328.,Color("a2744ecd"))
	if _hand:
		Ink.type_in(leaf,"滑动旋转　双指缩放或升降　双击复位",Rect2(base+Vector2(67,675),Vector2(420,41)),20,Ink.ASH,2,HORIZONTAL_ALIGNMENT_LEFT)
		Ink.frame(leaf,shelf)
		return
	var hint_size := 16 if compact else 15
	Ink.type_in(leaf,"左键旋转    右键升降    滚轮缩放",Rect2(base+Vector2(68,653),Vector2(356,31)),hint_size,Ink.ASH,2,HORIZONTAL_ALIGNMENT_LEFT)
	Ink.type_in(leaf,"Home  复位         H  隐藏界面",Rect2(base+Vector2(68,687),Vector2(358,27)),hint_size,Ink.ASH,2,HORIZONTAL_ALIGNMENT_LEFT)
	if select_buttons:
		Ink.frame(leaf,shelf)
		for i in viewer.available.size():
			var p := shelf.position+Vector2(16,89+LIST_PITCH*i)
			leaf.draw_line(p,p+Vector2(232,0),Color("d1b77a52"),1.,true)
		Ink.keycap(leaf,Rect2(shelf.position.x+13,shelf.end.y-61,38,19),"Tab",Ink.GOLD,14)
		Ink.type_in(leaf,"换人   ·   %d 款"%filtered.size(),Rect2(shelf.position.x+62,shelf.end.y-65,184,27),14,Ink.PAPER)

func _paint_strip() -> void:
	Ink.frame(controls,Rect2(Vector2.ZERO,controls.size))
	if _hand:
		Ink.rule(controls,Vector2(18,73),controls.size.x-36.,Color("b99766ab"))
		return
	Ink.rule(controls,Vector2(18,55),894.,Color("b99766ab"))
	controls.draw_line(Vector2(789,14),Vector2(789,45),Color("cfb68193"),1.3,true)
	for i in 21:
		var p := Vector2(116.+i*30.,80.)
		var gap := 6. if i%5==0 else 3.
		controls.draw_line(p-Vector2(0,gap),p+Vector2(0,gap),Color("e0c1886d"),1.2,true)

func _paint_button(btn: Button, index: int) -> void:
	var over := btn.is_hovered()
	var down := btn.button_pressed and over
	var r := Rect2(Vector2.ZERO,btn.size)
	var dy := 1 if down else 0
	var text_color := Ink.MILK if over else Ink.PAPER
	var point_size := 17 if compact else 15
	if btn in select_buttons:
		if index>=viewer.available.size():
			return
		var chosen: bool = viewer.hero==viewer.available[index]
		if chosen:
			Ink.swash(btn,r.grow_individual(10,1,3,1),Ink.RED.lightened(.1 if over else .025))
			Ink.diamond(btn,Vector2(-9,21.5),5.,Ink.GOLD)
			Ink.diamond(btn,Vector2(-9,21.5),2.2,Ink.RED)
		elif over:
			Ink.wash(btn,r,Ink.GLAZE.lightened(.06),Ink.GLAZE)
			Ink.outline(btn,r,Ink.GOLD)
		if down:
			btn.draw_rect(r,Color("06191650"))
		var target: String = viewer.available[index]
		if RECORDS.has(target):
			Ink.portrait(btn,portraits[index],Rect2(6,2+dy,39,39),chosen)
		elif portraits[index]:
			ThemeArt.disk(btn,portraits[index],Rect2(6,2+dy,39,39))
		else:
			Ink.type_in(btn,btn.text.left(1),Rect2(6,1+dy,39,41),21,Ink.GOLD,1)
		var alias := _alias(target)
		var first := btn.text.get_slice("·",0)
		if btn.text.contains("·"):
			alias = btn.text.get_slice("·",1)
		var w:=clampf(Ink.face().get_string_size(first,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+6.,58.,105.)
		var px:=clampi(int(w/maxi(1,first.length())),14,17)
		Ink.type_in(btn,first,Rect2(53,dy,w,r.size.y),px,text_color,0,HORIZONTAL_ALIGNMENT_LEFT)
		var sub:=clampi(int((176-w)/maxi(1,alias.length())),13,14)
		Ink.type_in(btn,alias,Rect2(57+w,dy,180-w,r.size.y),sub,Ink.GOLD if chosen else Ink.CELADON,2,HORIZONTAL_ALIGNMENT_RIGHT)
		return
	if btn==commit_button or btn==resume_button:
		var main := btn==commit_button
		var tint := Color("a43c29") if main else Ink.GLAZE
		tint = tint.darkened(.24) if down else (tint.lightened(.12) if over else tint)
		Ink.frame(btn,r,tint,Ink.MILK if over else Ink.BRASS)
		if _hand:
			Ink.type_in(btn,btn.text,r,26 if main else 23,Ink.MILK,0)
		elif main:
			Ink.type_in(btn,"风 火 梁 山 泊",Rect2(8,dy,160,r.size.y),19,Ink.MILK,0)
			Ink.keycap(btn,Rect2(172,13+dy,44,25),"回车",Ink.PAPER,14,Color("5214106b"))
		else:
			Ink.type_in(btn,btn.text,Rect2(0,2+dy,r.size.x,28),18,Ink.MILK,0)
			Ink.type_in(btn,"F9",Rect2(0,27+dy,r.size.x,22),14,Ink.GOLD)
		return
	if btn==zoom_button or btn==orbit_button or btn==_handy:
		var active: bool = viewer.closeup if btn==zoom_button else book_page.visible if btn==_handy else viewer.orbit
		var dark := over or active
		var back := Ink.GLAZE if dark else Color("fbf0d994")
		btn.draw_rect(r,Ink.DARK if down else back)
		Ink.outline(btn,r,Ink.BRASS if dark else Ink.ASH,3.)
		if _hand:
			Ink.type_in(btn,btn.text,r,23,Ink.MILK if dark else Ink.INK,0)
			return
		Ink.keycap(btn,Rect2(13,11+dy,24,24),"F" if btn==zoom_button else "B" if btn==_handy else "O",Ink.GOLD if dark else Ink.ASH,point_size,Color.TRANSPARENT)
		Ink.type_in(btn,btn.text,Rect2(42,dy,78,r.size.y),18,Ink.MILK if dark else Ink.INK,0)
		return
	if btn in actions or btn in techniques:
		var slot := index-7+technique_page*4 if index>=7 else index
		var source:Array = motions if index>=7 else Actor.CLIPS
		if slot>=source.size():return
		var chosen: bool = viewer.technique<0 and viewer.actor.clip==source[slot]
		if chosen:
			Ink.swash(btn,r,Ink.MILK if over else Ink.GOLD)
		elif over:
			Ink.wash(btn,r,Ink.GLAZE,Ink.DARK)
			Ink.outline(btn,r,Ink.BRASS)
		if down:
			btn.draw_rect(r,Color("07181438"))
		var tone := Ink.INK if chosen else text_color
		if _hand:
			var limit:=18 if index>=7 else 23
			var length:=Ink.face().get_string_size(btn.text,HORIZONTAL_ALIGNMENT_LEFT,-1,limit).x
			Ink.type_in(btn,btn.text,r,clampi(floori(limit*(r.size.x-4.)/maxf(length,1.)),13,limit),tone,0)
		elif index>=7:
			Ink.type_in(btn,SHORTCUTS[index-7],Rect2(1,dy,18,38),16,Ink.RED if chosen else Ink.GOLD)
			var px:=clampi(floori(96.*16./maxf(1.,Ink.face(0).get_string_size(btn.text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)),13,16)
			Ink.type_in(btn,btn.text,Rect2(20,dy,97,38),px,tone,0)
		else:
			Ink.type_in(btn,str(index+1),Rect2(10,dy,21,43),point_size,Ink.RED if chosen else Ink.GOLD)
			Ink.type_in(btn,btn.text,Rect2(30,dy,64,43),19,tone,0)
		return
	if over:
		Ink.wash(btn,r,Ink.DARK if down else Ink.GLAZE,Ink.DARK)
		Ink.outline(btn,r,Ink.BRASS)
	if _hand:
		Ink.type_in(btn,btn.text,r,22,Ink.GOLD if btn==pace_button and pace!=1. else text_color,0)
		return
	if btn==play_button:
		if viewer.actor.paused:
			btn.draw_colored_polygon(PackedVector2Array([Vector2(9,11),Vector2(22,19),Vector2(9,27)]),Ink.GOLD)
		else:
			for x in [10,18]:
				btn.draw_rect(Rect2(x,12,4,14),Ink.GOLD)
		Ink.type_in(btn,btn.text,Rect2(24,dy,55,38),18,text_color)
	else:
		Ink.type_in(btn,btn.text,r,18,Ink.GOLD if over or pace!=1. else Ink.PAPER)

func _pace() -> void:
	pace = .5 if pace==1. else (.25 if pace==.5 else (1.5 if pace==.25 else 1.))
	pace_button.text = ("%.2f ×" if pace==.25 else "%.1f ×")%pace

func over_panel(p:Vector2)->bool:
	if shelf.has_point(p):return true
	for node in [skills,extras,controls,back_button,commit_button,resume_button,zoom_button,orbit_button,_handy,book_page,skills.note_panel]:
		if is_instance_valid(node) and node.is_visible_in_tree() and node.get_global_rect().has_point(p):
			return true
	return false

func _hand_layout()->void:
	var pad:=Handset.safe(get_viewport())
	var bottom:=size.y-pad.w-13.
	var left:=pad.x+36.
	heading.position=Vector2(left-67.,pad.y+maxf(0.,size.y-900.-pad.y-pad.w)*.26)
	var shift:=Vector2(left-64.,pad.y)
	_badge.position=Vector2(64,35)+shift
	book.position=Vector2(125,28)+shift
	_imprint_label.position=Vector2(126,62)+shift
	for i in 3:
		var b:Button=[zoom_button,orbit_button,_handy][i]
		b.position=Vector2(67.+i*137.,596)
		b.size=Vector2(128,64)
		b.tooltip_text=""
	commit_button.position=Vector2(left,bottom-81.)
	commit_button.size=Vector2(224.,74.)
	if resume_button:
		resume_button.position=Vector2(left+234.,bottom-81.)
		resume_button.size=Vector2(110.,74.)
	back_button.text="返回图鉴" if viewer.return_to.get("page")=="codex" else "返回主菜单"
	back_button.add_theme_font_size_override("font_size",22)
	back_button.size=Vector2(193,62)
	back_button.position=Vector2(size.x-pad.z-20.-back_button.size.x,bottom-back_button.size.y)
	_hand_shelf()
	var x0:=left+(376. if resume_button else 266.)
	var free:=shelf.position.x-x0-22.
	var chain:=minf(1030.,free)
	var center:=size.x*.5+size.y*.064
	controls.position=Vector2(clampf(center-chain*.5,x0,x0+free-chain),bottom-145.)
	controls.size=Vector2(chain,145.)
	var step:float=(chain-22.)/8.
	for i in 8:
		var b:Button=actions[i] if i<7 else pace_button
		Ink.at(b,Rect2(11.+step*i,6.,step-3.,65.))
		b.tooltip_text=""
	Ink.at(play_button,Rect2(10,76,105,62))
	Ink.at(slider,Rect2(130,77,chain-323.,62))
	Ink.at(counter,Rect2(chain-182.,77.,171.,62.))
	play_button.tooltip_text=""
	prose.selection_enabled=false
	skills.notes.selection_enabled=false
	controls.queue_redraw()
	leaf.queue_redraw()

func _hand_shelf()->void:
	if not skills:return
	var pad:=Handset.safe(get_viewport())
	var top:=pad.y+13.
	# Keep changing heroes, demonstrating all four skills and playing extra
	# animations available on one screen, even on a shallow landscape phone.
	var factor:=clampf((size.y-pad.y-pad.w-112.)/(267.+204.+130.+15.),1.03,1.42)
	var width:=264.*factor
	var rows:=maxi(1,viewer.available.size())
	var h:=122.+rows*47.
	shelf=Rect2(size.x-pad.z-width-20.,top,width,h*factor)
	for control in [search,previous,next,pagination,skills,extras]+select_buttons:
		control.scale=Vector2.ONE*factor
	search.position=shelf.position+Vector2(10,8)*factor
	search.size=Vector2(244.,48.)
	search.tooltip_text=""
	search.add_theme_font_size_override("font_size",17)
	var py:=shelf.end.y-54.*factor
	for i in 2:
		var b:Button=[previous,next][i]
		b.position=Vector2(shelf.position.x+factor*(10. if i==0 else 187.),py)
		b.size=Vector2(67.,47.)
		b.tooltip_text=""
	pagination.position=Vector2(shelf.position.x+77.*factor,py)
	pagination.size.y=47.
	pagination.add_theme_font_size_override("font_size",17)
	for i in select_buttons.size():
		select_buttons[i].position=shelf.position+Vector2(10,61+i*47)*factor
		select_buttons[i].tooltip_text=""
	var edge:=shelf.end.y+8.
	if skills.visible:
		skills.position=Vector2(shelf.position.x,edge)
		edge+=skills.size.y*factor+8.
	extras.position=Vector2(shelf.position.x,edge)
	extras.size.y=130. if motions.size()>2 else 89.
	Ink.at(technique_prev,Rect2(4,3,52,42))
	Ink.at(technique_next,Rect2(208,3,52,42))
	technique_prev.tooltip_text=""
	technique_next.tooltip_text=""
	technique_heading.position.y=10.
	for i in techniques.size():
		techniques[i].position.y=47.+floori(i/2.)*40.
		techniques[i].tooltip_text=""
	leaf.queue_redraw()

func layout() -> void:
	if not controls:
		return
	if _hand:
		_hand_layout()
		return
	compact = get_window().size.x<=1120
	var extra := maxf(size.y-900.,0.)
	heading.position = Vector2(0,roundf(extra*.4))
	var scale_factor:=.852 if compact else .805
	controls.scale=Vector2.ONE*scale_factor
	controls.position=Vector2(roundf(minf(size.x*.5+minf(size.y*.138,190.)-465.*scale_factor,size.x-307.-930.*scale_factor)),size.y-111)
	for b in [zoom_button,orbit_button,_handy]:
		b.scale=Vector2(.86,.86)
	orbit_button.position.x=187.
	_handy.position.x=307.
	commit_button.position.y = size.y-92
	if resume_button:
		resume_button.position.y = size.y-92
	_layout_shelf()
	for btn in select_buttons+actions+techniques+[zoom_button,orbit_button,_handy]:
		btn.queue_redraw()

func _layout_shelf() -> void:
	if _hand:
		_hand_shelf()
		return
	var rows := maxi(1,viewer.available.size())
	shelf = Rect2(size.x-286.,22.,264.,116.+LIST_PITCH*rows)
	search.position = shelf.position+Vector2(10,9)
	previous.position = shelf.position+Vector2(10,shelf.size.y-37)
	next.position = shelf.position+Vector2(211,shelf.size.y-37)
	pagination.position = shelf.position+Vector2(77,shelf.size.y-37)
	var edge:=shelf.end.y+9.
	if skills and skills.visible:
		skills.position=Vector2(shelf.position.x,edge)
		edge+=skills.size.y+9.
	extras.position = Vector2(shelf.position.x,edge)
	back_button.position = Vector2(shelf.end.x-back_button.size.x,size.y-70)
	for i in select_buttons.size():
		select_buttons[i].position = shelf.position+Vector2(10,45+i*LIST_PITCH)
	leaf.queue_redraw()

func sync() -> void:
	if _pictured!=viewer.hero:
		_pictured = viewer.hero
		record = _new_record(viewer.hero)
		name_tag.text = record[0]
		title_tag.text = "  ".join(record[1].split(""))
		seal.text = "\n".join(record[2].split(""))
		bio.text = record[3]+("\n"+record[4] if record[4]!="" else "")
		line.text = record[5]
		bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bio.max_lines_visible = 4 if line.text=="" else 3
		bio.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var initial := RECORDS.has(viewer.hero)
		bio.add_theme_constant_override("line_spacing",6 if initial else 4)
		bio.add_theme_font_size_override("font_size",20 if initial else 18)
		Ink.at(bio,Rect2(67,400,389,142 if line.text=="" else 102))
		_fit(line,389.,16,2)
		_fit(title_tag,347.,26)
		var px := _fit(name_tag,322.,76,1)
		var width := Ink.face(1).get_string_size(record[0],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		Ink.at(plate,Rect2(76+width,260,36,92))
		var unit := _entry(viewer.hero)
		_handy.visible = bios.STAR.has(unit) or bios.BIOS.has(unit) or bios.LORE.has(unit)
		book_page.hide()
		skills.populate(viewer.skill_kit)
		motions=viewer.source_clips.slice(7)
		for entry in viewer.skill_kit:
			motions.erase(entry.clip)
		commit_button.tooltip_text = "回车    "+str(record[0])+"出战" if viewer.Roster.combatant(viewer.hero) else "回车    进入梁山水战"
		_display_heading()
		technique_page = 0
		last_extra = ""
		_refresh_techniques()
	if last_extra!=viewer.actor.clip:
		last_extra = viewer.actor.clip
		var slot: int = motions.find(last_extra)
		if slot>=0 and floori(slot/4.)!=technique_page:
			technique_page = floori(slot/4.)
			_refresh_techniques()
	if _hand:
		commit_button.tooltip_text=""
		if resume_button:resume_button.tooltip_text=""
	if skills.choice!=viewer.technique:
		skills.rearmed=viewer.rearmed
		skills.select(viewer.technique)
	_display_heading()
	actions[6].text = "祭风" if viewer.hero=="gongsun" else "架势"
	orbit_button.text = "停  转" if viewer.orbit else "环  视"
	zoom_button.text = "全  身" if viewer.closeup else "近  观"
	for btn in select_buttons+actions+techniques+[zoom_button,orbit_button,play_button,_handy]:
		btn.queue_redraw()
	leaf.queue_redraw()

func _process(_dt: float) -> void:
	if not viewer or not viewer.actor:
		return
	var actor: Node3D = viewer.actor
	play_button.text = "播放" if actor.paused else "暂停"
	slider.set_value_no_signal(actor.elapsed/actor.duration)
	counter.text = "%0.2f  /  %0.2f 秒"%[minf(actor.elapsed,actor.duration),actor.duration]
