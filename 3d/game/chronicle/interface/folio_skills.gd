extends Control
## 展示卡片只接收战斗定义，绝不按 GLB 动作顺序编号。
const Ink = preload("res://ui/ink.gd")
const ArtTheme = preload("res://chronicle/core/ui_theme.gd")
const Sigil = preload("res://chronicle/interface/skill_badge.gd")
const Roster = preload("res://chronicle/exercise/roster.gd")
const PITCH := 42.
var buttons: Array[Button] = []
var entries: Array = []
var choice := -1
var hovered := -1
var title: Label
var badge: Label
var notes: RichTextLabel
var note_panel: Control
var current := -1
var rearmed := false
var _shown_attire := false
signal demonstration(slot:int)
signal reading(active:bool)

class Mark extends Sigil:
	var id := ""
	var ad := {}
	func _draw() -> void:
		if id=="":return
		var center:=size*.5
		var pigment:Color=ad.get("color",Ink.GOLD)
		var rect:=Rect2(Vector2.ZERO,size)
		draw_circle(center,size.x*.5+1.,Color("051213"),true,-1.,true)
		var texture:=_ability_art_icon(id)
		if texture:
			ArtTheme.disk(self,texture,rect)
		else:
			draw_circle(center,size.x*.48,pigment.darkened(.71),true,-1.,true)
			var kind:=str(ad.get("effect",{}).get("kind",""))
			var token:=str(ICON_TOKENS.get(id,KIND_ICON.get(kind,"star")))
			_draw_ability_icon(token,rect,pigment.lightened(.19),true)
		draw_arc(center,size.x*.49,0.,TAU,40,Color("d1b580bc"),1.05,true)

func setup(heading: Control) -> void:
	mouse_filter=MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	for i in 4:
		var btn:=Ink.button(self,"",Rect2(8,31+i*PITCH,248,39),_press.bind(i))
		btn.name = "Skill"+Roster.Keys[i]
		btn.clip_text=true
		btn.draw.connect(_paint_row.bind(btn,i))
		btn.mouse_entered.connect(_inspect.bind(i,true))
		btn.mouse_exited.connect(_inspect.bind(i,false))
		for prop in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_disabled_color"]:
			btn.add_theme_color_override(prop,Color.TRANSPARENT)
		var glyph:=Mark.new()
		glyph.name="Mark"
		glyph.mouse_filter=MOUSE_FILTER_IGNORE
		btn.add_child(glyph)
		Ink.at(glyph,Rect2(34,4,31,31))
		buttons.append(btn)
	note_panel=Control.new()
	note_panel.name="TechniqueNotes"
	note_panel.mouse_filter=MOUSE_FILTER_IGNORE
	heading.add_child(note_panel)
	Ink.at(note_panel,Rect2(66,390,414,194))
	title=Ink.label(note_panel,"",21,Rect2(0,0,403,33),Ink.RED,0)
	badge=Ink.label(note_panel,"",15,Rect2(0,32,404,25),Ink.ASH,2)
	for text:Label in [title,badge]:
		text.clip_text=true
		text.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	notes=RichTextLabel.new()
	note_panel.add_child(notes)
	notes.mouse_force_pass_scroll_events=false
	notes.add_theme_font_override("normal_font",Ink.face())
	notes.add_theme_font_size_override("normal_font_size",16)
	notes.add_theme_color_override("default_color",Ink.INK)
	notes.add_theme_constant_override("line_separation",1)
	notes.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	notes.scroll_active=true
	notes.selection_enabled=true
	var scroll:=notes.get_v_scroll_bar()
	scroll.custom_minimum_size.x=7.
	scroll.add_theme_stylebox_override("scroll",Ink.box(Color("d9c8a94d")))
	for style in ["grabber","grabber_highlight","grabber_pressed"]:
		scroll.add_theme_stylebox_override(style,Ink.box(Color("7a5c47ad"),Color.TRANSPARENT,0,3))
	Ink.at(notes,Rect2(0,61,412,129))
	note_panel.hide()
	hide() # 收到实际技能列表与版心尺寸后再绘制外框。

func _fit(text:String,width:float,font_size:int,face:=0) -> int:
	var w:=Ink.face(face).get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	return clampi(floori(font_size*width/maxf(width,w)),14,font_size)

func _tr(raw:String)->String:
	var loc=get_node_or_null("/root/Localize")
	return loc.text(raw) if loc else raw

func _mixed(data:Dictionary)->bool:
	# 与战斗的 slot_has_active 一致，部分纯被动也填有冷却。
	return bool(data.get("passive",false)) and data.get("effect",{}).has("active_kind")

func populate(kit:Array) -> void:
	entries=kit
	rearmed=false
	choice=-1
	hovered=-1
	current=-1
	note_panel.hide()
	visible=not entries.is_empty()
	var y:=31.
	for slot in buttons.size():
		var btn:=buttons[slot]
		btn.hide()
		var mark:=btn.get_node("Mark") as Mark
		mark.id=""
		mark.ad={}
		btn.text=""
	for entry in entries:
		var btn:Button=buttons[entry.slot]
		btn.text=_tr(str(entry.data.name))
		btn.tooltip_text=btn.text if Ink.face(0).get_string_size(btn.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>108. else ""
		btn.position.y=y
		y+=PITCH
		btn.show()
		var mark:=btn.get_node("Mark") as Mark
		mark.id=entry.id
		mark.ad=entry.data
		mark.queue_redraw()
		btn.queue_redraw()
	size=Vector2(264,y+5.)
	queue_redraw()

func _draw() -> void:
	Ink.frame(self,Rect2(Vector2.ZERO,size),Color("102729f7"),Color("b8996d"))
	var left:=_tr("英雄技能")
	var right:=_tr("点击演示")
	var slot:=clampf(ceilf(Ink.face(0).get_string_size(left,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)+4.,72.,132.)
	Ink.type_in(self,left,Rect2(13,2,slot,25),_fit(left,slot,15),Ink.GOLD,0,HORIZONTAL_ALIGNMENT_LEFT)
	Ink.type_in(self,right,Rect2(18.+slot,2,233.-slot,25),13,Ink.CELADON,2,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(13,29),Vector2(251,29),Color("a887568c"),1.,true)
	for i in range(1,entries.size()):
		var y:=30.+i*PITCH
		draw_line(Vector2(17,y),Vector2(247,y),Color("d8cb9337"),1.,true)

func _paint_row(btn:Button,i:int) -> void:
	if not btn.visible or not btn.text:return
	var active:=choice==i
	var hot:=btn.is_hovered()
	var box:=Rect2(Vector2.ZERO,btn.size)
	if active or hot:
		var tone:=Color("5b3b29") if active else Color("244644")
		Ink.wash(btn,box,tone.lightened(.12 if hot else .045),tone)
		btn.draw_rect(Rect2(0,4,2,31),Ink.GOLD)
	Ink.keycap(btn,Rect2(4,9,22,22),Roster.Keys[i],Ink.GOLD if active else Ink.PAPER,14,Color("0a1a1db0"))
	var ad:Dictionary=btn.get_node("Mark").ad
	if _mixed(ad):
		# 双重属性另占一行，给长译名保留整行宽度。
		Ink.type_in(btn,btn.text,Rect2(73,0,170,21),_fit(btn.text,170.,16),Ink.MILK if hot or active else Ink.PAPER,0,HORIZONTAL_ALIGNMENT_LEFT)
		Ink.type_in(btn,_tr("常驻被动 + 主动"),Rect2(73,20,170,18),13,Ink.CELADON,2,HORIZONTAL_ALIGNMENT_LEFT)
		return
	var passive:=bool(ad.get("passive",false))
	var status:=_tr("被动") if passive else ""
	var tag:=clampf(ceilf(Ink.face(2).get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x)+5.,36.,84.) if passive else 0.
	var space:=170.-tag
	Ink.type_in(btn,btn.text,Rect2(73,0,space,39),_fit(btn.text,space,16),Ink.MILK if hot or active else Ink.PAPER,0,HORIZONTAL_ALIGNMENT_LEFT)
	if passive:
		Ink.type_in(btn,status,Rect2(246.-tag,0,tag,39),13,Ink.CELADON,2,HORIZONTAL_ALIGNMENT_RIGHT)

func select(slot:int) -> void:
	choice=slot
	hovered=-1
	_refresh()

func _inspect(i:int,active:bool)->void:
	if active and buttons[i].visible:
		hovered=i
	elif hovered==i:
		hovered=-1
	_refresh()

func _press(i:int)->void:
	demonstration.emit(i)

# 冷却与战斗装束在换人、悬停和点击时共用。长译文先收分隔空白，
# 仍放不下时只在完整属性之间折行，保留正文的滚动区域。
func _set_details(details:PackedStringArray)->void:
	var line:="   ·   ".join(details)
	var face:=Ink.face(2)
	if face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>402.:
		line=" · ".join(details)
	var two:=false
	if details.size()>1 and face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>402.:
		var best:=INF
		for i in range(1,details.size()):
			var a:=" · ".join(details.slice(0,i))
			var b:=" · ".join(details.slice(i))
			var width:=maxf(face.get_string_size(a,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x,
					face.get_string_size(b,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)
			if width<best:
				best=width
				line=a+"\n"+b
		two=true
	badge.text=line
	badge.add_theme_font_size_override("font_size",14 if two else _fit(line,402.,15,2))
	badge.size.y=46. if two else 25.
	notes.position.y=82. if two else 61.
	notes.size.y=190.-notes.position.y

func _refresh()->void:
	for btn in buttons:
		btn.queue_redraw()
	var shown:=hovered if hovered>=0 else choice
	if shown==current and _shown_attire==rearmed:return
	_shown_attire=rearmed
	current=shown
	note_panel.visible=shown>=0
	reading.emit(shown>=0)
	if shown<0:return
	for item in entries:
		if item.slot!=shown:continue
		var data:Dictionary=item.data
		var defs=load(Roster.DEF)
		title.text=item.key+"   "+buttons[shown].text
		title.add_theme_font_size_override("font_size",_fit(title.text,402.,21))
		var details:=PackedStringArray()
		var mixed:=_mixed(data)
		if item.passive:
			details.append(_tr("被动"))
			details.append(_tr("主动演示") if mixed else _tr("攻击示例"))
		if not item.passive or mixed:
			if data.get("targeted",false):
				details.append(_tr("指定单位") if data.get("target","")=="unit" else _tr("指定位置"))
			elif not mixed:
				details.append(_tr("自身"))
		if not item.passive or mixed or item.id=="guan_sheng_w":
			if data.get("cd",0.)>0.:
				var ranks:Array=data.get("cd_ranks",[data.cd])
				var values:=PackedStringArray()
				for t in ranks:
					var label:=String.num(float(t),2).trim_suffix(".0")
					if label not in values:values.append(label)
				details.append(_tr("冷却")+" "+"/".join(values)+" s")
		if rearmed:details.append(_tr("战斗装束"))
		_set_details(details)
		notes.text=defs.ability_desc(item.id,1,data)
		notes.scroll_to_line(0)
		break
