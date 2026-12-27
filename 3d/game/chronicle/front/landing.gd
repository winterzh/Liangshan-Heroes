extends "res://chronicle/front/page.gd"
## 左页用于发令。右页只承托一位实时人物，滚轮与鼠标拖动均在台上生效。
const MAIN:=["Campaign","Continue","Trials","Defense","Duel","Wind","Baijing"]
var paper:=ColorRect.new()
var dragging:=false
var hint:Label
var handle:Control
var guide:Label
var star_caption:Label
var epithet:Label

func build()->void:
	paper.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(paper)
	move_child(paper,0)
	var material_wash:=ShaderMaterial.new()
	material_wash.shader=preload("res://shaders/paper.gdshader")
	paper.material=material_wash
	_center()
	var studio: Button
	if touch_ui:
		studio=button("Studio","地图编辑器",Rect2(1262,32,245,70),_studio,"edition")
	else:
		var right:=size.x-30.
		if DesktopHost.windows:
			var classic:=button("SwitchToClassic","切换到旧版",Rect2(0,0,172,40),_classic,"edition",false,"",self,18)
			classic.set_anchors_preset(PRESET_TOP_RIGHT,true)
			classic.position=Vector2(right-172.,27.)
			right-=182.
		studio=button("Studio","地图编辑器",Rect2(0,0,151,40),_studio,"edition",false,"",self,18)
		studio.set_anchors_preset(PRESET_TOP_RIGHT,true)
		studio.position=Vector2(right-151.,27.)
		var meter:=preload("res://chronicle/defense/notification_ink.gd").Meter.new()
		add_child(meter)
		meter.set_anchors_preset(PRESET_TOP_RIGHT,true)
		meter.position=Vector2(right-249.,32.)
	studio.tooltip_text=words("绘制地图、编辑单位与技能，在三维战场试玩")
	var previous:=""
	for item in catalog.slots:
		if item.get("valid",true):
			previous=catalog.slot_title(item)
			break
	var saved:Dictionary=data.get("defense_continue",{})
	var note:="经典驻守可续玩    ·    选局与试炼" if saved and saved.get("valid",true) else "速战、经典、史诗与双滩试炼"
	var entries:=[
		["Campaign","开始战役",catalog.chapter_name(catalog.recommended()),go.bind("campaign")],
		["Continue","继续战局",previous if previous!="" else "尚无可继续的战局",go.bind("resume")],
		["Trials","水浒英雄闯关","十将任选　·　符文变招　·　五阵首领",go.bind("trials")],
		["Defense","驻守战",note,go.bind("defense")],
		["Duel","1v1 对战","经营山寨，与官军争胜",go.bind("duel")],
		["Wind","风火梁山泊","水战演示　·　祭风破连船",_wind],
		["Baijing","水泊百景","与六位好汉同游灯市、山寨、船坞等九景",_baijing]
	]
	# 入口与下方两行工具共用一页，触屏保留整条菜单的点击区域。
	for i in entries.size():
		var row:Array=entries[i]
		var area:=Rect2(89,176+i*59,395,57) if touch_ui else Rect2(118,237+i*49,342,46)
		var btn:=button(row[0],row[1],area,row[3],"entry",false,row[2])
		btn.tooltip_text=words(row[2])
		if not touch_ui:
			btn.gui_input.connect(_point_entry.bind(btn))
			btn.focus_entered.connect(_hint.bind(btn))
		if row[0]=="Continue" and previous=="":
			btn.disabled=true
			btn.focus_mode=FOCUS_NONE
			btn.mouse_default_cursor_shape=CURSOR_ARROW
	var note_area:=Rect2(104,596,392,57) if touch_ui else Rect2(137,587,344,59)
	hint=label("",note_area,21 if touch_ui else 17,Color("39544b"),2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
	hint.text=words("单指旋转  ·  双指缩放" if touch_ui else entries[0][2])
	hint.max_lines_visible=2
	hint.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var small:=[
		["Codex","梁山图鉴",go.bind("codex")],["Gallery","人物志",_gallery],
		["Chronicle","聚义录",go.bind("chronicle")],["History","战绩",go.bind("history")],
		["Achievements","成就",go.bind("achievements")],["Audio","音频馆",go.bind("audio")],
		["Settings","设置",go.bind("settings")],["Quit","退出",go.bind("quit")]
	]
	for row_index in 2:
		var captions:=[]
		for i in 4:
			var entry:Array=small[4*row_index+i]
			var title:=words(entry[1])
			if entry[0]=="Chronicle" and locale:
				title={"ru":"Летопись","es":"Crónica"}.get(str(locale.locale),title)
			captions.append(title)
		var sizes:=line_widths(captions,420.,23,0) if touch_ui else line_widths(captions,381.,18,0)
		var x:=74. if touch_ui else 112.
		for i in 4:
			var row:Array=small[row_index*4+i]
			var area:=Rect2(x,666+row_index*78.,sizes[i],74) if touch_ui else Rect2(x,673+row_index*48.,sizes[i],39)
			var btn:=button(row[0],captions[i],area,row[2],"quiet",false,"",null,18)
			if captions[i]!=words(row[1]):btn.tooltip_text=words(row[1])
			x+=sizes[i]+4.
	handle=Control.new()
	body.add_child(handle)
	Ink.at(handle,Rect2(517,23,680,808) if touch_ui else Rect2(517,10,690,872))
	handle.mouse_default_cursor_shape=CURSOR_DRAG
	handle.mouse_force_pass_scroll_events=false
	if touch_ui:
		handle.set_meta("touch_model",_orbit)
		button("ResetHero","重置视角",Rect2(1270,439,213,66),_reset_hero,"edition")
		button("PreviousHero","‹",Rect2(1208,739,72,68),_turn.bind(-1),"quiet",false,"",null,40)
		button("NextHero","›",Rect2(1444,739,72,68),_turn.bind(1),"quiet",false,"",null,40)
		button("ActingHero","",Rect2(1283,739,158,68),_gallery,"quiet",false,"",null,23)
	else:
		handle.gui_input.connect(_drag)
		handle.mouse_entered.connect(_show_controls)
		handle.mouse_exited.connect(_restore_note)
		button("PreviousHero","‹",Rect2(1221,749,50,42),_turn.bind(-1),"quiet",false,"",null,32)
		button("NextHero","›",Rect2(1459,749,50,42),_turn.bind(1),"quiet",false,"",null,32)
		button("ActingHero","",Rect2(1274,748,180,43),_gallery,"quiet",false,"",null,21)
	guide=label("",Rect2(1237,600,260,132),20 if touch_ui else 17,PAPER,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
	guide.mouse_filter=MOUSE_FILTER_PASS
	guide.max_lines_visible=5
	guide.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	if not _vertical():
		star_caption=label("",Rect2(1237,540,255,55),16,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT,null,true)
		epithet=label("",Rect2(1232,244,264,61),17,RED,0,HORIZONTAL_ALIGNMENT_CENTER,null,true)
		for item in [star_caption,epithet]:
			item.max_lines_visible=2
			item.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			item.mouse_filter=MOUSE_FILTER_PASS
			item.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	hero_label()
	focus_key="Campaign"

func _studio()->void:
	home.emit_action("studio",{"return_to":{"page":"home"},"example":"liangshan_defense"})

func _point_entry(event:InputEvent,btn:Button)->void:
	# 方向键和鼠标共用焦点。停在行间或滑过禁用行时保留上一个有效项。
	# 只有真实移动才接管键盘，避免页面重绘时静止的指针抢回焦点。
	if btn.disabled or btn.has_focus() or not event is InputEventMouseMotion:return
	if event.button_mask==0 and not event.relative.is_zero_approx():
		btn.grab_focus()

func _hint(btn:Button)->void:
	if hint and not btn.disabled:
		hint.text=btn.get_meta("note","")

func _show_controls()->void:
	hint.text="←   →     "+words("拖动旋转  ·  滚轮缩放")

func _restore_note()->void:
	if not is_inside_tree() or not is_instance_valid(hint):return
	var current_focus:=get_viewport().gui_get_focus_owner()
	var last:Button=at("Campaign")
	if current_focus is Button and str(current_focus.name) in MAIN:last=current_focus
	_hint(last)

func _center()->void:
	super()
	if touch_ui:fit_sheet(Rect2(62,21,1476,817))
	paper.position=Vector2.ZERO
	paper.size=Vector2(maxf(size.x*1.30,2060.),size.y)

func _orbit(step:Vector2,scale_factor:float)->void:
	if not home.exhibit:return
	home.exhibit.rotate_subject(step/body.scale.x)
	if not is_equal_approx(scale_factor,1.):home.exhibit.pinch(scale_factor)

func _reset_hero()->void:
	if home.exhibit:home.exhibit.reset_view()

func _turn(step:int)->void:
	var list:Array=home.roster
	home.hero=list[posmod(list.find(home.hero)+step,list.size())]
	home.present()
	hero_label()
	body.queue_redraw()

func _vertical()->bool:
	return locale==null or str(locale.locale) in ["zh_CN","zh_TW","ja"]

func hero_label()->void:
	var unit:String=home.hero
	var name_text:=words(catalog.display(unit))
	if star_caption:
		var star:Array=catalog.stars.get(unit,[])
		if star:
			star_caption.text="%03d   "%int(star[0])+words(str(star[1]))
			star_caption.tooltip_text=star_caption.text
			epithet.text=words(str(star[2]))
			epithet.tooltip_text=epithet.text
	at("ActingHero").text=name_text+"   ↗"
	at("ActingHero").tooltip_text=words("三维人物志")
	at("ActingHero").queue_redraw()
	var bios:Script=catalog.local("bios")
	var short_text:=str(bios.call("get_bio",unit,name_text)) if bios else ""
	var full:=str(bios.call("get_lore",unit,name_text)) if bios else ""
	guide.text=words(full.get_slice("\n",0) if full.length()>short_text.length() and short_text.length()<31 else short_text)
	guide.tooltip_text=guide.text

func _drag(event:InputEvent)->void:
	if not home.exhibit:return
	if DesktopHost.mac and event is InputEventMagnifyGesture:
		home.exhibit.pinch(DesktopHost.magnification(event))
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			dragging=event.pressed
			if event.double_click and event.pressed:
				dragging=false
				_gallery()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			home.exhibit.zoom_subject(event.button_index==MOUSE_BUTTON_WHEEL_UP)
		elif event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
			home.exhibit.reset_view()
	elif event is InputEventMouseMotion and dragging:
		home.exhibit.rotate_subject(event.relative)

func _classic()->void:
	home.emit_action("classic",{})

func _gallery()->void:
	home.emit_action("gallery",{"model":home.model_id()})

func _wind()->void:
	home.emit_action("wind",{"model":home.model_id()})

func _baijing()->void:
	home.emit_action("baijing",{})

func handle_key(event:InputEventKey)->bool:
	if event.alt_pressed or DesktopHost.shortcut(event):return false
	match event.keycode:
		KEY_F9:
			if not at("Continue").disabled:go("resume")
			return true
		KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_LEFT,KEY_RIGHT:
			_turn(-1 if event.keycode in [KEY_BRACKETLEFT,KEY_LEFT] else 1)
			return true
	return false

func paint()->void:
	if touch_ui:body.draw_set_transform(Vector2(-27,-53))
	Ink.hills(body,Rect2(293,52,241,86),Color("243a407a"),Color("b44c3570"))
	body.draw_texture_rect(SEAL,Rect2(122,94,32,32),false)
	Ink.type_in(body,"三  维  ·  梁  山  卷",Rect2(170,94,215,32),17,INK,0,HORIZONTAL_ALIGNMENT_LEFT)
	var origin:=Vector2(113.,207.)
	body.draw_string(Ink.face(1),origin,"水浒英雄传",HORIZONTAL_ALIGNMENT_LEFT,-1,80,INK)
	Ink.rule(body,Vector2(122,221),307.,Color("8b6b47a2"),.14)
	if touch_ui:body.draw_set_transform(Vector2.ZERO)
	body.draw_line(Vector2(126,658),Vector2(492,658),Color("56706470"),1.3,true)
	var star:Array=catalog.stars.get(home.hero,[])
	if not star:return
	var local_cjk:=_vertical()
	var title:=words(str(star[3]))
	var alias:=words(str(star[2]))
	if local_cjk:
		var plaque:=Rect2(1371,122,66,282)
		Ink.wash(body,plaque,Color("fff6e2ed"),Color("ece4cee5"),4.)
		Ink.outline(body,plaque.grow(-4),Color("91663885"))
		var total:=float(title.length())*49.
		for i in title.length():
			Ink.type_in(body,title[i],Rect2(1375,263.-total*.5+i*49,57,52),41,INK,1)
		var seal:=Rect2(1347,140,35,alias.length()*24.+24.)
		Ink.wash(body,seal,RED,Ink.RED)
		Ink.outline(body,seal.grow(-3.),Color("dfb785"),1.)
		for i in alias.length():
			Ink.type_in(body,alias[i],Rect2(1348,152+i*24,33,25),19,PAPER,1)
	else:
		folio_wash(Rect2(1215,189,298,126),Color("f8f1de"),Color("e6e1d0"))
		Ink.type_in(body,title,Rect2(1228,195,272,52),fit(title,269,27,0),INK,0)
		body.draw_line(Vector2(1334,246),Vector2(1394,246),Color("9b593e99"),1.3,true)
	_caption_wash()
	if local_cjk:
		var line:="%03d   "%int(star[0])+words(str(star[1]))
		Ink.type_in(body,line,Rect2(1237,553,253,33),fit(line,251,19,0),GOLD,0,HORIZONTAL_ALIGNMENT_LEFT)
	body.draw_line(Vector2(1234,741),Vector2(1491,741),Color("ddc39562"),1.,true)

func _caption_wash()->void:
	# 水平几笔叠出深浅。正文下保留足够墨色，向水面收锋。
	var points:=[Vector2(1205,542),Vector2(1489,534),Vector2(1524,547),
		Vector2(1515,602),Vector2(1521,641),Vector2(1513,716),
		Vector2(1520,787),Vector2(1510,809),Vector2(1202,814),
		Vector2(1214,789),Vector2(1207,749),Vector2(1215,688),
		Vector2(1206,646),Vector2(1214,599),Vector2(1201,555)]
	var center:=Vector2(1363,670)
	for i in [4,2,1,0]:
		var cloud:=PackedVector2Array()
		for p in points:
			cloud.append(center+(p-center)*Vector2(1.+i*.022,1.+i*.016))
		body.draw_colored_polygon(cloud,Color("112e2eda") if i==0 else Color("203d360b"))
	for k in 4:
		var y:=542.-float(k)*2.
		body.draw_line(Vector2(1198+k*7,y),Vector2(1503-k*17,y-7),Color("26423843"),1.2,true)
	if _vertical():
		body.draw_line(Vector2(1237,590),Vector2(1296,590),Color("e2bd7699"),1.5,true)

func _paint_button(btn:Button)->void:
	if btn.get_meta("kind")=="entry":
		super(btn)
		return
	var r:=Rect2(Vector2.ZERO,btn.size)
	var active:=bool(btn.get_meta("touch_held",false)) if touch_ui else (btn.is_hovered() or btn.has_focus())
	if btn.get_meta("kind")=="edition":
		Ink.wash(btn,r.grow(-1),RED if active else Color("143736f2"),Ink.RED if active else Color("193533ed"),3.)
		Ink.outline(btn,r.grow(-3),GOLD if active else Color("c9ae726e"))
		draw_name(btn,btn.text,r.grow_individual(-8,0,-8,0),23 if touch_ui else 18,PAPER,0)
		return
	var on_ink:=str(btn.name) in ["NextHero","PreviousHero","ActingHero"]
	var tone:=GOLD if active else PAPER
	if not on_ink:tone=RED if active else INK
	draw_name(btn,btn.text,r.grow_individual(-3,0,-3,0),int(btn.get_meta("px")),tone,0)
	if active:
		btn.draw_line(Vector2(15,r.end.y-1),Vector2(r.end.x-15,r.end.y-1),tone,1.3,true)

func _draw_entry(btn:Button,r:Rect2,_over:bool,focused:bool,held:bool)->void:
	var selected:=(held if touch_ui else focused) and not btn.disabled
	var ink:=Color("64756d") if btn.disabled else INK
	if selected:
		Ink.swash(btn,r,RED.darkened(.11) if held else RED)
		ink=PAPER
	else:
		btn.draw_line(Vector2(8,r.end.y),Vector2(r.end.x-22,r.end.y),Color("81593750"),1.,true)
	var y:=r.get_center().y+(1 if held else 0)
	Ink.diamond(btn,Vector2(23,y),4.,GOLD if selected else Color("994435"))
	draw_name(btn,btn.text,Rect2(46,y-23,310 if touch_ui else 256,46),31 if touch_ui else 25,ink,0,HORIZONTAL_ALIGNMENT_LEFT)
	if selected:
		var edge:=r.size.x-39.
		btn.draw_polyline(PackedVector2Array([Vector2(edge,y-6),Vector2(edge+6,y),Vector2(edge,y+6)]),GOLD,1.5,true)
