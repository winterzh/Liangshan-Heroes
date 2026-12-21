extends "res://chronicle/front/page.gd"
## 人物册用深色检索栏和暖白正文。标题、检索、正文滚动各自独立。
const TEXT:=Color("203c39")
const MUTED:=Color("516b63")
const RUST:=Color("953f28")
const VERDIGRIS:=Color("216451")
const RULING:=Color("84775957")
const ROW_HEIGHT:=29.
const HEADER_H:=56.
const FOOT_H:=47.
var _captions:Array=[]
var _nav_ids:Array[String]=[]
var _nav_rects:Array[Rect2]=[]
var _book_ready:=false
var _reflow_pending:=false
var _spine:=336.
var _binding:=Rect2()
var _search_box:=Rect2()
var _list_box:=Rect2()
var _count_box:=Rect2()
var _head_box:=Rect2()
var _detail_box:=Rect2()
var _article_width:=1160.
var _portrait_size:=180.
var _modes_y:=188.
var _page_zone:=Rect2()
var _row_h:=ROW_HEIGHT
var _bar_h:=HEADER_H
var _foot_h:=FOOT_H
var _mode_h:=31.

# 普通页面仍由 Page 居中。图鉴按游戏窗口逻辑尺寸排版，切换宽高比时保留焦点和阅读位置。
func _center()->void:
	if not _book_ready:
		_measure_book()
	elif _page_zone!=safe_area() and not _reflow_pending:
		_reflow_pending=true
		_reflow.call_deferred()

func _measure_book()->void:
	_page_zone=safe_area()
	var k:=1.
	if touch_ui:
		k=maxf(.1,minf(1.,minf(_page_zone.size.x/1500.,_page_zone.size.y/830.)))
		_row_h=66. if touch_phone else 59.
		_bar_h=83. if touch_phone else 75.
		_foot_h=59.
		_mode_h=66. if touch_phone else 61.
	body.position=_page_zone.position
	body.scale=Vector2.ONE*k
	body.size=_page_zone.size/k
	compact=not touch_ui and (get_window().size.x<=1120 or get_window().size.y<=630)
	_spine=clampf(roundf(body.size.x*.21),345.,414.) if touch_ui else clampf(roundf(body.size.x*.19),302.,350.)
	_binding=Rect2(_spine,_bar_h,body.size.x-_spine,body.size.y-_bar_h)
	_search_box=Rect2(19,_bar_h+15,_spine-38.,_mode_h if touch_ui else 33.)
	_list_box=Rect2(13,_search_box.end.y+10.,_spine-26.,body.size.y-_foot_h-_search_box.end.y-18.)
	_count_box=Rect2(24,body.size.y-_foot_h+5.,_spine-46.,_foot_h-13.)
	# 大宽屏保留适当页边，避免整段传记和技能说明连成过长的单行。
	var margin:=maxf(clampf(roundf(_binding.size.x*.03),30.,58.),floorf((_binding.size.x-2290.)*.5))
	_article_width=floorf(_binding.size.x-2.*margin)
	_portrait_size=clampf(roundf(body.size.y*.2),186. if touch_ui else 176.,202.)
	_modes_y=_portrait_size+7.
	_head_box=Rect2(_spine+margin,_bar_h+16.,_article_width,_modes_y+_mode_h+3.)
	_detail_box=Rect2(_head_box.position.x,_head_box.end.y+15.,_article_width+22.,body.size.y-_head_box.end.y-37.)
	body.queue_redraw()

func _measure_nav()->void:
	var space:=body.size.x-_spine-26.
	var widths:=line_widths(_captions,space-49.,23,0,15) if touch_ui else line_widths(_captions,minf(1116.,space-49.),16,0,14)
	var tools:=float(widths[7])+float(widths[8])+float(widths[9])+8.
	var rail:=body.size.x-24.-tools
	var categories:=28.
	for i in 7:categories+=widths[i]
	var x:=_spine+floorf(maxf(0.,rail-_spine-categories-12.)*.5)
	_nav_rects.clear()
	for i in 10:
		if i==7:x=rail
		_nav_rects.append(Rect2(x,5.,widths[i],_bar_h-10.) if touch_ui else Rect2(x,6 if i<7 else 12,widths[i],44 if i<7 else 32))
		x+=float(widths[i])+4.

func _reflow()->void:
	pass

func _base()->void:
	folio_wash(Rect2(Vector2.ZERO,body.size),Color("1e3c3c"),Color("122f31"))
	folio_wash(_binding,Color("f7f0de"),Color("eee6d0"))
	for i in 12:
		var fade:=.15*pow(1.-i/12.,2.)
		body.draw_rect(Rect2(_spine+i*1.4,_bar_h,1.5,_binding.size.y),Color(.29,.24,.16,fade))
	body.draw_line(Vector2(_spine-3.,_bar_h),Vector2(_spine-3.,body.size.y),Color("b69d6b82"),1.,true)
	body.draw_line(Vector2(0,_bar_h-1.),Vector2(body.size.x,_bar_h-1.),Color("c1ad755c"),1.,true)
	body.draw_line(Vector2(23,body.size.y-_foot_h),Vector2(_spine-23.,body.size.y-_foot_h),Color("bad4bd4c"),1.,true)
	Ink.hills(body,Rect2(_head_box.end.x-502.,_head_box.position.y+15.,492.,149.),Color("36594820"),Color("af58301c"))
	body.draw_line(Vector2(_head_box.position.x,_head_box.end.y-2.),_head_box.end-Vector2(0,2),RULING,1.,true)
	body.draw_texture_rect(SEAL,Rect2(22,(_bar_h-28.)*.5,28,28),false)
	Ink.type_in(body,heading,Rect2(61,6,_spine-73.,_bar_h-12.),fit(heading,_spine-75.,30 if touch_ui else 27,1),GOLD,1,HORIZONTAL_ALIGNMENT_LEFT)
	paint()

func label(value: String, area: Rect2, px:=21, color:=PAPER, style:=2, align:=HORIZONTAL_ALIGNMENT_LEFT,
		parent:Control=null, wrap:=false)->Label:
	var tone:Color=color
	if parent:
		if color==PAPER:tone=TEXT
		elif color==QUIET:tone=MUTED
		elif color==GOLD:tone=RUST
		elif color==JADE:tone=VERDIGRIS
	var el:=super(value,area,px,tone,style,align,parent,wrap)
	if parent and not el.tooltip_text.is_empty():
		el.mouse_filter=MOUSE_FILTER_PASS
	return el

func rule(x:float,y:float,length:float,_color:=Color("54716c"),parent:Control=null)->void:
	super(x,y,length,RULING,parent)

# 选中条和点击范围随名录行高重排。按真实字号计算按钮的最小高度。
func button(key:String, value:String, r:Rect2, click:Callable, kind:="flat", chosen:=false,
		note:="", parent:Control=null, px:=16) -> Button:
	px=(23 if touch_phone else 22) if touch_ui else mini(px,16 if kind in ["row","reading","branch","red"] else 15)
	var result:=super(key,value,r,click,kind,chosen,note,parent,px)
	if touch_ui:result.set_meta("px",px)
	result.add_theme_font_size_override("font_size",px)
	Ink.at(result,r)
	return result

func _paint_button(btn:Button)->void:
	var r:=Rect2(Vector2.ZERO,btn.size)
	var kind:String=btn.get_meta("kind","")
	var selected:bool=btn.get_meta("chosen",false)
	var hover:bool=(bool(btn.get_meta("touch_held",false)) if touch_ui else btn.is_hovered()) and not btn.disabled
	var focus:=not touch_ui and btn.has_focus()
	var held:=hover if touch_ui else btn.button_pressed
	var px:int=btn.get_meta("px",18)
	if kind=="row":
		_roster_row(btn,r,selected,hover,focus)
		return
	var rail:=kind in ["branch","tool"]
	var accent:=GOLD if rail else RUST
	var tone:Color=(PAPER if rail else TEXT)
	var face:=0
	var width:=r.size.x-12.
	if selected or hover:tone=accent
	match kind:
		"branch","reading":
			if selected:
				var opening:=minf(width,Ink.face(0).get_string_size(btn.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+18.)
				var x:=(r.size.x-opening)*.5
				btn.draw_line(Vector2(x,r.size.y-2),Vector2(r.size.x-x,r.size.y-2),accent,2.5,true)
			elif hover:
				btn.draw_line(Vector2(15,r.size.y-2),Vector2(r.size.x-15,r.size.y-2),Color(accent,.45),1.,true)
			if kind=="branch" and not (selected or hover):tone=Color("d7e1d5")
		"tool":
			face=2
			if not hover:tone=QUIET
		"red":
			Ink.wash(btn,r.grow(-1.),Color("ad4b33") if hover else RUST,Color("813623"),3.)
			tone=PAPER
		"sub":
			face=2
			if hover:btn.draw_line(Vector2(6,r.size.y-3),Vector2(r.end.x-6,r.size.y-3),RUST,1.,true)
			else:tone=VERDIGRIS
		_:
			if selected:
				Ink.wash(btn,r.grow(-1),VERDIGRIS,Color("195343"),3.)
				tone=PAPER
			elif hover:
				Ink.wash(btn,r.grow(-1),Color("fff9eb"),Color("f9efdc"),2.)
				Ink.outline(btn,r.grow(-1),Color("b18856aa"),2.)
			else:
				Ink.wash(btn,r.grow(-1),Color("c6cdbd5f"),Color("b7c7b74c"),2.)
				btn.draw_line(Vector2(6,r.size.y-2),Vector2(r.end.x-6,r.size.y-2),Color(TEXT,.2),1.,true)
	if btn.disabled:tone=Color(tone,.55)
	draw_name(btn,btn.text,Rect2(6,1 if held else 0,width,r.size.y),px,tone,face)
	if focus and not hover and not (selected and kind in ["branch","reading"]):
		var tint:=PAPER if kind=="red" or (selected and kind=="tab") else accent
		btn.draw_line(Vector2(4,r.size.y*.34),Vector2(4,r.size.y*.66),Color(tint,.8),1.7,true)
		btn.draw_line(Vector2(r.size.x-4,r.size.y*.34),Vector2(r.size.x-4,r.size.y*.66),Color(tint,.8),1.7,true)

func _roster_row(btn:Button,r:Rect2,selected:bool,hovered:bool,focused:bool)->void:
	var rank:int=btn.get_meta("rank",0)
	var note:String=btn.get_meta("note","")
	if selected:
		Ink.wash(btn,r.grow(-1.),Color("41645d"),Color("385e57"),1.)
		btn.draw_line(Vector2(2,3),Vector2(2,r.size.y-3),GOLD,2.5,true)
	elif hovered:
		btn.draw_rect(r.grow(-1),Color("86b59f30"))
	elif rank and rank%5==0:
		btn.draw_line(Vector2(9,r.end.y-1),Vector2(r.end.x-8,r.end.y-1),Color("7fae9942"),1.,true)
	var x:=12.
	if rank>0:
		Ink.type_in(btn,"%03d"%rank,Rect2(10,0,46 if touch_ui else 32,r.size.y),19 if touch_ui else 13,GOLD if selected else Color("b2c3b8"),2,HORIZONTAL_ALIGNMENT_LEFT)
		x=63. if touch_ui else 48.
	var available:=r.size.x-x-11.
	if touch_ui:
		var name_width:=minf(available,Ink.face(0).get_string_size(btn.text,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+14.)
		var alias_width:=Ink.face(2).get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+4.
		if note!="" and name_width+alias_width>available:
			draw_name(btn,btn.text,Rect2(x,1,available,r.size.y*.54),22,PAPER,0,HORIZONTAL_ALIGNMENT_LEFT)
			draw_name(btn,note,Rect2(x,r.size.y*.51,available,r.size.y*.47),18,GOLD if selected else QUIET,2,HORIZONTAL_ALIGNMENT_LEFT)
		else:
			draw_name(btn,btn.text,Rect2(x,0,name_width,r.size.y),24,PAPER,0,HORIZONTAL_ALIGNMENT_LEFT)
			if note!="":
				draw_name(btn,note,Rect2(x+name_width,0,available-name_width,r.size.y),19,GOLD if selected else QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT)
		return
	var span:=clampf(Ink.face(0).get_string_size(btn.text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+8.,69.,available)
	if note!="" and available-span<63.:note=""
	if note.is_empty():span=available
	draw_name(btn,btn.text,Rect2(x,0,span,r.size.y),16,PAPER if not selected else Ink.MILK,0,HORIZONTAL_ALIGNMENT_LEFT)
	if note!="":
		var remain:=available-span
		if fit(note,remain,14,2,1)<14:
			note=""
		if note!="":
			Ink.type_in(btn,note,Rect2(x+span,0,remain,r.size.y),fit(note,remain,14,2,14),GOLD if selected else QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT)
	if focused and not selected:
		btn.draw_line(Vector2(2,5),Vector2(2,r.size.y-5),JADE,2.,true)
