extends Control
## 只在烽火梁山泊创建。人物、波次与冷却状态由关卡持有，抽屉仅保留当前检索和页码。
const Ink=preload("res://ui/ink.gd")
const Sparring=preload("res://chronicle/exercise/sparring.gd")
const Roster=preload("res://chronicle/exercise/roster.gd")
const SHEET:="res://chronicle/cards/atlases/guests84.webp"
const CELLS:="res://chronicle/guests84.json"
const PARTY_SLOTS:=3
const ROWS:=4
const MAX_CARDS:=3*ROWS
var tray
var course
var swap:Button
var waves:Button
var instant:Button
var picker:Panel
var search:LineEdit
var cards:Array[Button]=[]
var party:Array[Label]=[]
var empty:Label
var previous:Button
var next:Button
var counter:Label
var muster:Panel
var where:Label
var quantity:Label
var amount:Label
var less:Button
var more:Button
var troops:Button
var heroes:Button
var both:Button
var clear_wave:Button
var _field_size:=Vector2i(-1,-1)
var matches:Array[String]=[]
var page:=0
var page_size:=MAX_CARDS
var _index:Dictionary={}
var _portraits:Dictionary={}
var _touch:=false
var _owner_key:=""
var _guest_instance:=0
var _count:=-1
var _locale:=""

func setup(host)->void:
	name="Sandbox"
	mouse_filter=MOUSE_FILTER_IGNORE
	tray=host
	course=tray.course
	swap=_button(self,"SwapGuest",show_picker)
	waves=_button(self,"Waves",show_waves)
	instant=_button(self,"NoCooldown",_toggle_instant)
	for button in [swap,waves,instant]:
		button.toggle_mode=true
		button.add_theme_stylebox_override("pressed",Ink.box(Color("765637"),Ink.GOLD,1,3))
		button.add_theme_stylebox_override("hover_pressed",Ink.box(Color("906946"),Ink.GOLD,1,3))
		button.add_theme_color_override("font_hover_pressed_color",Ink.MILK)

	picker=_panel("HeroPicker")
	for i in PARTY_SLOTS:party.append(_label(picker,Ink.GOLD if i==0 else Ink.CELADON))
	search=LineEdit.new()
	search.name="FindGuest"
	search.max_length=40
	search.clear_button_enabled=true
	search.mouse_force_pass_scroll_events=false
	search.add_theme_font_override("font",Ink.face(2))
	search.add_theme_color_override("font_color",Ink.MILK)
	search.add_theme_color_override("font_placeholder_color",Color("9ab4a9"))
	search.add_theme_color_override("caret_color",Ink.GOLD)
	var field:=Ink.box(Color("081c1e"),Color("658277"),1,3)
	field.set_content_margin_all(6.)
	search.add_theme_stylebox_override("normal",field)
	search.add_theme_stylebox_override("focus",Ink.box(Color.TRANSPARENT,Ink.GOLD,1,3))
	picker.add_child(search)
	search.text_changed.connect(_filter)
	search.text_submitted.connect(_submit)
	for i in MAX_CARDS:
		var card:=_button(picker,"Candidate%d"%i,_choose.bind(i))
		card.expand_icon=true
		card.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		card.toggle_mode=true
		card.add_theme_constant_override("h_separation",2)
		card.add_theme_stylebox_override("pressed",Ink.box(Color("74472d"),Ink.GOLD,1,3))
		card.add_theme_stylebox_override("hover_pressed",Ink.box(Color("835134"),Ink.GOLD,1,3))
		for style in ["normal","hover","pressed","hover_pressed"]:
			card.get_theme_stylebox(style).set_content_margin_all(3.)
		cards.append(card)
	empty=_label(picker,Ink.CELADON)
	previous=_button(picker,"Previous",_page.bind(-1))
	next=_button(picker,"Next",_page.bind(1))
	counter=_label(picker,Ink.GOLD)

	muster=_panel("Muster")
	where=_label(muster,Ink.CELADON)
	quantity=_label(muster,Ink.GOLD)
	amount=_label(muster,Ink.MILK)
	less=_button(muster,"Fewer",_step.bind(-1))
	less.text="−"
	more=_button(muster,"More",_step.bind(1))
	more.text="+"
	troops=_button(muster,"Troops",_wave.bind(true,false))
	heroes=_button(muster,"Heroes",_wave.bind(false,true))
	both=_button(muster,"Mixed",_wave.bind(true,true),true)
	clear_wave=_button(muster,"Withdraw",_withdraw)
	layout(false)

func _button(host:Control,key:String,handler:Callable,hot:=false)->Button:
	return tray.make_button(host,key,"",Rect2(),handler,hot)

func _label(host:Panel,color:Color)->Label:
	var label:=Ink.label(host,"",15,Rect2(),color,2,HORIZONTAL_ALIGNMENT_CENTER)
	label.clip_text=true
	return label

func _panel(key:String)->Panel:
	var panel:=Ink.panel(self,Rect2(),tray.DARK,Color("b4996cba"),1)
	panel.name=key
	panel.mouse_filter=MOUSE_FILTER_STOP
	panel.mouse_force_pass_scroll_events=false
	panel.hide()
	return panel

func _place(control:Control,pc:Rect2,mobile:Rect2,px:=15,big:=18)->void:
	control.add_theme_font_size_override("font_size",big if _touch else px)
	Ink.at(control,mobile if _touch else pc)

func layout(touch:bool)->void:
	_touch=touch
	_place(swap,Rect2(140,70,55,30),Rect2(160,70,68,50))
	_place(waves,Rect2(199,70,55,30),Rect2(234,70,68,50))
	_place(instant,Rect2(258,70,60,30),Rect2(308,70,72,50),14,17)
	Ink.at(picker,Rect2(0,126,380,401) if touch else Rect2(0,105,318,280))
	for i in PARTY_SLOTS:
		_place(party[i],Rect2(10+i*100,6,98,24),Rect2(10+i*121,6,117,32),14,17)
	_place(search,Rect2(10,34,298,31),Rect2(10,42,360,50))
	_place(empty,Rect2(10,132,298,40),Rect2(10,180,360,55))
	_place(previous,Rect2(10,242,89,30),Rect2(10,342,106,50))
	_place(next,Rect2(219,242,89,30),Rect2(264,342,106,50))
	_place(counter,Rect2(100,242,118,30),Rect2(116,342,148,50))

	Ink.at(muster,Rect2(0,126,380,229) if touch else Rect2(0,105,318,169))
	_place(where,Rect2(10,5,298,26),Rect2(10,5,360,32))
	_place(quantity,Rect2(10,36,141,33),Rect2(10,44,164,52))
	_place(less,Rect2(159,36,44,33),Rect2(181,44,60,52),19,24)
	_place(amount,Rect2(203,36,61,33),Rect2(241,44,69,52),18,21)
	_place(more,Rect2(264,36,44,33),Rect2(310,44,60,52),19,24)
	_place(troops,Rect2(10,81,145,35),Rect2(10,108,176,52))
	_place(heroes,Rect2(163,81,145,35),Rect2(194,108,176,52))
	_place(both,Rect2(10,123,187,35),Rect2(10,167,224,52))
	_place(clear_wave,Rect2(205,123,103,35),Rect2(242,167,128,52))
	_locale=""

func _place_cards()->void:
	# 英文等长姓名改为两列，保留同样的头像、触点大小与整体高度。
	var columns:=2 if Localize.is_wide_locale() else 3
	page_size=columns*ROWS
	var dx:=303./columns
	var mx:=366./columns
	for i in cards.size():
		var x:=i%columns
		var y:=floori(float(i)/columns)
		_place(cards[i],Rect2(10+x*dx,72+y*42,dx-5.,37),Rect2(10+x*mx,100+y*59,mx-6.,53))
		cards[i].add_theme_constant_override("icon_max_width",38 if _touch else 27)

func _caption(control:Control,value:String,room:=0.)->void:
	var width:=control.size.x-6.-room
	var normal:=18 if _touch else 15
	var needed:=Ink.face(2).get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,normal).x
	control.add_theme_font_size_override("font_size",maxi(13 if _touch else 11,floori(normal*width/maxf(width,needed))))
	control.text=value

func refresh()->void:
	# 不从按钮推导局内状态。读档、升降级或回到战斗时直接反映关卡保存的数值。
	var guest_instance:int=course.guest.get_instance_id() if is_instance_valid(course.guest) else 0
	if guest_instance!=_guest_instance or _owner_key!=course.guest_id:
		_guest_instance=guest_instance
		# 换将前后单位总数不变，不能等下一次定时刷新才交还英雄快捷键和触摸技能栏。
		tray.battle.hud._refresh_hero_bar()
		tray.battle.hud._refresh_skill_rail()
	if _locale!=Localize.locale:
		_locale=Localize.locale
		_place_cards()
		_index.clear()
		_owner_key=""
		_caption(swap,Localize.text("换将"))
		swap.tooltip_text="" if _touch else swap.text+DesktopHost.hint("    Ctrl + F")
		_caption(waves,Localize.text("唤敌"))
		instant.tooltip_text=Localize.text("技能无冷却")
		search.placeholder_text=Localize.text("姓名、诨名、拼音")
		empty.text=Localize.text("未找到英雄")
		_caption(previous,Localize.text("上一页"))
		_caption(next,Localize.text("下一页"))
		_caption(quantity,Localize.text("敌将人数"))
		if picker.visible:_filter(search.text)
	if instant.button_pressed!=course.zero_cooldown:
		instant.set_pressed_no_signal(course.zero_cooldown)
	instant.text="✓ 0 CD" if course.zero_cooldown else "0 CD"
	var present:=Vector2i(-1,-1)
	if muster.visible:
		present=Vector2i.ZERO
		for member in Sparring.live(tray.battle):
			present.x+=1
			present.y+=int(member.is_hero)
	if _owner_key==course.guest_id and _count==course.hero_count and _field_size==present:return
	_field_size=present
	_owner_key=course.guest_id
	_count=course.hero_count
	var guest:=_name_of(_owner_key)
	var names:=[guest,Localize.text("公孙胜"),Localize.text("刘唐")]
	for i in PARTY_SLOTS:
		_caption(party[i],("" if _touch else "F%d  "%(i+1))+names[i])
	var room:=Sparring.LIVE_LIMIT-maxi(0,present.x)
	var hero_room:=Sparring.HERO_LIMIT-maxi(0,present.y)
	troops.disabled=room<course.WAVE_TROOPS
	heroes.disabled=mini(room,hero_room)<_count
	both.disabled=heroes.disabled or room<course.WAVE_TROOPS+_count
	clear_wave.disabled=present.x<=0
	_caption(clear_wave,Localize.text("清退")+"  ×%d"%maxi(0,present.x))
	clear_wave.tooltip_text="" if _touch else Localize.text("只清退手动唤来的敌军，剧情部队保留")
	var limit:=Localize.format_text("尚可增援 %d 人，含敌将 %d 人",[room,mini(hero_room,room)])
	for button:Button in [troops,heroes,both]:
		button.tooltip_text="" if _touch else limit
	_caption(where,Localize.text("敌军从东岸过桥，向东门进军"))
	amount.text=str(_count)
	less.disabled=_count<=1
	more.disabled=_count>=course.MAX_FOES
	_caption(troops,Localize.text("仅士兵")+"  ×%d"%course.WAVE_TROOPS)
	_caption(heroes,Localize.text("仅敌将")+"  ×%d"%_count)
	_caption(both,Localize.text("兵将混编")+"    %d + %d"%[course.WAVE_TROOPS,_count])

func _name_of(key:String)->String:
	return Localize.text(str(Roster.definition(key).get("name",key)))

func close()->void:
	if search.has_focus():search.release_focus()
	swap.set_pressed_no_signal(false)
	waves.set_pressed_no_signal(false)
	picker.hide()
	muster.hide()

func show_picker()->void:
	var reveal:=not picker.visible
	close()
	if not reveal:return
	tray.panel.hide()
	swap.set_pressed_no_signal(true)
	search.text=""
	picker.show()
	_filter("",course.guest_id)
	tray._update()

func show_waves()->void:
	var reveal:=not muster.visible
	close()
	if not reveal:return
	tray.panel.hide()
	waves.set_pressed_no_signal(true)
	muster.show()
	tray._update()

func _toggle_instant()->void:
	course.set_zero_cooldown(tray.battle,not course.zero_cooldown)
	refresh()

func _step(delta:int)->void:
	course.set_hero_count(tray.battle,course.hero_count+delta)
	refresh()

func _wave(soldiers:bool,with_heroes:bool)->void:
	course.summon_wave(tray.battle,soldiers,course.hero_count if with_heroes else 0)
	refresh()

func _withdraw()->void:
	course.withdraw_wave(tray.battle)
	refresh()

func _normalize(raw:String)->String:
	return raw.to_lower().replace("_","").replace(" ","").strip_edges()

func _load_portraits()->void:
	# 换将时只加载一张小图集，不把图鉴的整批大图塞进战斗常驻缓存。
	if not ResourceLoader.exists(SHEET) or not FileAccess.file_exists(CELLS):return
	var sheet:Texture2D=load(SHEET)
	var table:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(CELLS))
	var columns:=int(table.columns)
	var pad:=int(table.pad)
	var tile:=int(table.tile)
	for i in table.heroes.size():
		var cell:=Vector2i(i%columns,floori(i/float(columns)))
		var frame:=AtlasTexture.new()
		frame.atlas=sheet
		frame.filter_clip=true
		frame.region=Rect2(cell*(tile+pad*2)+Vector2i.ONE*pad,Vector2i.ONE*tile)
		_portraits[table.heroes[i]]=frame

func _filter(term:String,reveal:="")->void:
	if _index.is_empty():
		if _portraits.is_empty():_load_portraits()
		for id:String in Roster.candidates():
			var words:=id+" "+_name_of(id)+" "+str(Roster.definition(id).get("name",""))
			if Bios.STAR.has(id):
				var star:Array=Bios.STAR[id]
				words+=" %03d "%star[0]+Bios.star_label(id)+" "+Localize.text(star[1])+" "+Localize.text(star[2])
			_index[id]=_normalize(words)
	var q:=_normalize(term)
	matches.clear()
	for id:String in _index:
		if q=="" or _index[id].contains(q):matches.append(id)
	page=floori(maxi(0,matches.find(reveal))/float(page_size))
	_paint_cards()

func _paint_cards()->void:
	var pages:=maxi(1,ceili(matches.size()/float(page_size)))
	previous.disabled=page==0
	next.disabled=page+1==pages
	empty.visible=matches.is_empty()
	counter.text="%d / %d"%[page+1,pages] if not empty.visible else "—"
	for i in cards.size():
		var card:=cards[i]
		var row:=page*page_size+i
		card.visible=i<page_size and row<matches.size()
		if not card.visible:continue
		var id:=matches[row]
		var title:=_name_of(id)
		card.icon=_portraits[id] if _portraits.has(id) else Art.ui_portrait_texture(id)
		_caption(card,title,card.get_theme_constant("icon_max_width")+2. if card.icon else 0.)
		card.set_pressed_no_signal(id==course.guest_id)
		card.tooltip_text=title
		if Bios.STAR.has(id):
			var star:Array=Bios.STAR[id]
			card.tooltip_text+="    %03d   "%star[0]+Localize.text(star[1])+" · "+Localize.text(star[2])
		for skill in Roster.skills(id):
			card.tooltip_text+="\n"+skill.key+"    "+Localize.text(skill.data.name)

func _page(delta:int)->void:
	if (delta<0 and previous.disabled) or (delta>0 and next.disabled):return
	page+=delta
	_paint_cards()

func _submit(value:String)->void:
	# 连续键入并回车时，LineEdit 的合并 text_changed 可能还没有派发。
	_filter(value)
	if matches.size()==1:_choose(0)
	else:search.release_focus()

func _choose(index:int)->void:
	var row:=page*page_size+index
	if row>=matches.size():return
	var id:=matches[row]
	if course.change_guest(tray.battle,id):
		close()
		tray._update()
	else:
		cards[index].set_pressed_no_signal(id==course.guest_id)

func handle_event(event:InputEvent)->bool:
	if picker.visible:
		if event is InputEventMouseButton and event.pressed and picker.get_global_rect().has_point(event.position):
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				_page(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
				return true
		if search.has_focus() and (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
			if not search.get_global_rect().has_point(event.position):search.release_focus()
	if not event is InputEventKey or not event.pressed or event.echo:return false
	var focused:=get_viewport().gui_get_focus_owner()
	if (focused is LineEdit or focused is TextEdit) and focused!=search:return false
	if event.keycode==KEY_ESCAPE and (picker.visible or muster.visible):
		if search.has_focus():
			search.release_focus()
		elif tray.battle.is_armed():return false
		else:close()
		return true
	if (event.ctrl_pressed or event.meta_pressed) and event.keycode==KEY_F and not event.alt_pressed:
		if not picker.visible:show_picker()
		search.grab_focus()
		search.select_all()
		return true
	if search.has_focus():
		return event.keycode>=KEY_F1 and event.keycode<=KEY_F12
	return false
