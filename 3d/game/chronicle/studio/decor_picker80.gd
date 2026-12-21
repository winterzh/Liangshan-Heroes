extends RefCounted
## 景物栏每次只创建当前页的按钮。筛选、翻页与画笔状态不写入关卡。
const Scenery=preload("res://chronicle/scenarios/scenery80.gd")
const Touch=preload("res://scripts/touch_shell.gd")
const Ink=preload("res://ui/ink.gd")
const PER_PAGE:=12
const TURN:=45.
const CAPTION_ERROR:="题字请使用单行文字，不含网址、路径或特殊标记。"
var d
var cards:Control
var matches:Array[String]=[]
var groups:Array[String]=[]
var touch:=false


func build(host)->void:
	d=host
	touch=Touch.enabled()
	var left:Control=d.palette
	var board=d.board
	var y:=.0 if touch else 33.
	var h:=39. if touch else 33.
	if not touch:d.title(left,"景物",0.,0.,232.)
	groups.clear()
	groups.append("")
	groups.append_array(Scenery.groups())
	var captions:Array=groups.duplicate()
	captions[0]="全部分类"
	if not groups.has(board.prop_group):board.prop_group=""
	d.combo(left,"PropGroup",captions,groups.find(board.prop_group),Rect2(0,y,155,h),_group)
	d.label(left,"PropCount","",Rect2(157,y,75,h),15,d.MUTED,2,HORIZONTAL_ALIGNMENT_RIGHT)
	y+=h+6.
	var query:LineEdit=d.text_field(left,"PropQuery",board.prop_query,
		"搜索名称或代号" if touch else "搜索名称或代号   Ctrl+F",Rect2(0,y,232,h))
	query.text_changed.connect(_query)
	query.text_submitted.connect(_submit)
	y+=h+7.
	var step:=39. if touch else 36.
	cards=d.panel(left,Rect2(0,y,232,6.*step),"PropList",true)
	cards.mouse_force_pass_scroll_events=false
	cards.gui_input.connect(_scroll)
	y+=6.*step+2.
	d.button(left,"PropPrev","‹",Rect2(0,y,55,h),turn.bind(-1),"plain",23,"上一页")
	d.label(left,"PropPage","",Rect2(56,y,120,h),16,d.GOLD,2,HORIZONTAL_ALIGNMENT_CENTER)
	d.button(left,"PropNext","›",Rect2(177,y,55,h),turn.bind(1),"plain",23,"下一页")
	y+=h+3.
	d.label(left,"PropName","",Rect2(0,y,118,25),16,d.PAPER)
	d.label(left,"PropInfo","",Rect2(118,y,114,25),15,d.JADE,2,HORIZONTAL_ALIGNMENT_RIGHT)
	y+=28.
	_controls(left,"Prop",y,board.scale_px,board.angle)
	if not touch:
		d.label(left,"PropHint","",Rect2(0,y+85.,232,52),15,d.MUTED,2,HORIZONTAL_ALIGNMENT_LEFT,true)
		d.label(left,"","[  ]  旋转     PgUp / PgDn  翻页",Rect2(0,y+139.,232,25),14,d.MUTED)
	_filter()
	_readout("Prop")


func _group(index:int)->void:
	d.board.prop_group=groups[index]
	d.board.prop_page=0
	_filter()


func _query(value:String)->void:
	d.board.prop_query=value
	d.board.prop_page=0
	_filter()


func _reset()->void:
	d.at("PropQuery").text=""
	d.at("PropGroup").select(0)
	d.board.prop_group=""
	_query("")


func _submit(_text:String)->void:
	if matches.is_empty():return
	pick(matches[d.board.prop_page*PER_PAGE])
	d.board.grab_focus()


func _filter()->void:
	var board=d.board
	matches.clear()
	var terms:=str(board.prop_query).to_lower().replace("　"," ").split(" ",false)
	var rows:=Scenery.records()
	for row:Dictionary in rows:
		if board.prop_group!="" and row.group!=board.prop_group:continue
		if not terms.is_empty():
			var words:="%s %s %s %s %s %s"%[row.key,row.title,row.short,row.group,row.keywords,d.words(row.title)]
			words=words.to_lower()
			var keep:=true
			for term:String in terms:
				if not words.contains(term):
					keep=false
					break
			if not keep:continue
		matches.append(row.key)
	d.at("PropCount").text="%d / %d"%[matches.size(),rows.size()]
	turn(0)


func _scroll(event:InputEvent)->void:
	if not event is InputEventMouseButton or not event.pressed:return
	if event.button_index not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:return
	cards.accept_event()
	turn(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)


func turn(delta:int)->void:
	if not is_instance_valid(cards) or d.board.tool!="decor":return
	var last:=maxi(0,ceili(matches.size()/float(PER_PAGE))-1)
	var page:=clampi(d.board.prop_page+delta,0,last)
	if delta!=0 and page==d.board.prop_page:return
	d.board.prop_page=page
	d.at("PropPrev").disabled=page==0
	d.at("PropNext").disabled=page==last
	d.at("PropPage").text="%d  /  %d"%[page+1,last+1] if matches else "—"
	d.clear(cards)
	if matches.is_empty():
		d.label(cards,"","没有匹配项",Rect2(0,54,232,35),16,d.MUTED,2,HORIZONTAL_ALIGNMENT_CENTER)
		d.button(cards,"ClearProps","重置筛选",Rect2(33,98,166,40),_reset,"plain")
		return
	var step:=cards.size.y/6.
	for i in mini(PER_PAGE,matches.size()-page*PER_PAGE):
		var key:=matches[page*PER_PAGE+i]
		var row:=Scenery.entry(key)
		var hint:="%s   ·   %s\n%s\n%s"%[d.words(row.group),d.words(row.title),Scenery.hint(key),key]
		var place:=Rect2((i%2)*119.,floori(i/2.)*step,113.,step-4.)
		var button:Button=d.button(cards,"Prop_"+key,row.title,place,pick.bind(key),"plain",16 if touch else 15,hint)
		button.mouse_force_pass_scroll_events=true
		d.chosen("Prop_"+key,d.board.prop==key)


func pick(key:String)->void:
	if not Scenery.known(key):return
	if d.board.touch_pan:d.toggle_pan()
	d.chosen("Prop_"+str(d.board.prop),false)
	d.board.prop=key
	# 只有“取用同款”复制题字。从目录重新拿一块牌，默认还是空白。
	d.board.prop_caption=""
	d.chosen("Prop_"+key,true)
	_readout("Prop")
	d.board.overlay.queue_redraw()


func inspect(host,m:Dictionary,y:float)->float:
	d=host
	touch=Touch.enabled()
	var side:Control=d.inspector
	var limit:=Scenery.caption_limit(m.key)
	var compact:=limit>0 and touch
	if compact:y-=10.
	_controls(side,"Selected",y,m.scale,float(m.get("angle",-1.)))
	var h:=38. if touch else 33.
	y+=2.*(h+5.)
	if limit>0:
		d.label(side,"","题字",Rect2(0,y,42,h),16,d.GOLD)
		var field:LineEdit=d.text_field(side,"SelectedCaption",m.get("caption",""),"最多 %d 字"%limit,Rect2(46,y,189,h),limit)
		field.tooltip_text=d.words("题字最多 %d 字，留空清除")%limit
		field.set_meta("entry_label",field.tooltip_text)
		field.text_changed.connect(_caption_changed)
		field.text_submitted.connect(d.board.grab_focus.unbind(1))
		y+=h+5.
	var info:Label=d.label(side,"SelectedInfo","",Rect2(0,y,235,22 if compact else 25),15,d.JADE)
	info.set_meta("prop_key",m.key)
	_readout("Selected")
	y+=23. if compact else 30.
	var tip:="将这块木牌的题字、大小和朝向用于下一次放置" if limit>0 else "将这件景物的大小和朝向用于下一次放置"
	var sample:Button=d.button(side,"SampleProp","取用同款",Rect2(0,y,113,h),_reuse.bind(m),"gold",16,tip)
	if not Scenery.known(m.key):
		# 未列入目录的旧场景特殊景物保留原来的尺寸编辑功能。
		sample.disabled=true
		d.at("SelectedAngle").editable=false
		for key in ["SelectedMinus","SelectedPlus","SelectedAuto"]:d.at(key).disabled=true
		info.text=d.words("旧景物仅可调整大小")
		info.tooltip_text=info.text
	d.button(side,"ResizeProp","应用修改",Rect2(120,y,115,h),_apply.bind(m),"jade",16,
		"一起保存题字、大小和朝向" if limit>0 else "一起保存大小和朝向")
	return y+h+(5. if compact else 8.)


func _caption_changed(_text:String)->void:
	_readout("Selected")


func _caption(field:LineEdit)->String:
	# 将输入的纯空格视作清除，带控制字符的内容交由目录的统一校验处理。
	return "" if Scenery.caption_blank(field.text) else field.text


func _controls(parent:Control,prefix:String,y:float,raw:float,angle:float)->void:
	var h:=38. if touch else 33.
	var brush:=prefix=="Prop"
	d.button(parent,"ResetSize" if brush else "ResetSelectedSize","×1",Rect2(0,y,48,h),
		_reset_size.bind(prefix),"plain",17,"还原至标准大小 64")
	d.button(parent,prefix+"Shrink","−",Rect2(53,y,41,h),_adjust_size.bind(prefix,-8.),"plain",21,"缩小")
	var factor:SpinBox=d.number(parent,prefix+"Size",raw,.01,1024.,Rect2(99,y,87,h),.01)
	factor.set_meta("raw",raw)
	factor.set_meta("entry_label",d.words("大小")+"  ·  64 = ×1")
	factor.get_line_edit().tooltip_text=factor.get_meta("entry_label")
	factor.get_line_edit().add_theme_font_size_override("font_size",14)
	factor.value_changed.connect(_size_changed.bind(prefix))
	d.button(parent,prefix+"Grow","+",Rect2(191,y,41,h),_adjust_size.bind(prefix,8.),"plain",20,"放大")
	y+=h+5.
	d.button(parent,prefix+"Auto","自动",Rect2(0,y,48,h),_toggle.bind(prefix),"plain",15,"切换自动朝向与指定角度")
	d.button(parent,prefix+"Minus","−45°",Rect2(53,y,41,h),rotate.bind(prefix,-TURN),"plain",14,"旋转 −45°")
	var spin:SpinBox=d.number(parent,prefix+"Angle",maxf(.0,angle),.0,Scenery.MAX_ANGLE,Rect2(99,y,87,h),.01)
	spin.suffix="°"
	spin.set_meta("entry_label",d.words("朝向")+"  ·  0° – 359°")
	spin.set_meta("angle",angle)
	spin.get_line_edit().add_theme_font_size_override("font_size",14)
	spin.get_line_edit().tooltip_text=spin.get_meta("entry_label")
	spin.value_changed.connect(_angle_changed.bind(prefix))
	spin.get_line_edit().text_submitted.connect(_typed_angle.bind(prefix))
	if touch:spin.set_meta("entry_commit",_touch_angle.bind(prefix))
	d.button(parent,prefix+"Plus","+45°",Rect2(191,y,41,h),rotate.bind(prefix,TURN),"plain",14,"旋转 +45°")


func _size_changed(value:float,prefix:String)->void:
	var box:SpinBox=d.at(prefix+"Size")
	if not box:return
	box.set_meta("raw",value)
	if prefix=="Prop":
		d.board.scale_px=value
		d.board.overlay.queue_redraw()
	_readout(prefix)


func _reset_size(prefix:String)->void:
	d.at(prefix+"Size").value=Scenery.STANDARD
	_size_changed(Scenery.STANDARD,prefix)


func _adjust_size(prefix:String,step:float)->void:
	var factor:SpinBox=d.at(prefix+"Size")
	factor.apply()
	factor.value=clampf(factor.value+step,factor.min_value,factor.max_value)


func _angle_changed(value:float,prefix:String)->void:
	var box:SpinBox=d.at(prefix+"Angle")
	if not box:return
	box.set_meta("angle",value)
	if prefix=="Prop":
		d.board.angle=value
		d.board.overlay.queue_redraw()
	_readout(prefix)


func _typed_angle(_text:String,prefix:String)->void:
	var spin:SpinBox=d.at(prefix+"Angle")
	if not spin:return
	spin.apply()
	_angle_changed(spin.value,prefix)


func _touch_angle(prefix:String)->void:
	# 数值没变也可能是在键盘中明确选择了 0°，须退出自动朝向。
	var spin:SpinBox=d.at(prefix+"Angle")
	if spin and spin.get_meta("angle")!=spin.value:_angle_changed(spin.value,prefix)


func _toggle(prefix:String)->void:
	var spin:SpinBox=d.at(prefix+"Angle")
	_angle_changed(spin.value if spin.get_meta("angle")<0. else Scenery.AUTO,prefix)


func rotate(prefix:String,amount:float)->void:
	var spin:SpinBox=d.at(prefix+"Angle")
	spin.apply()
	var origin:=maxf(.0,float(spin.get_meta("angle")))
	spin.value=minf(Scenery.MAX_ANGLE,fposmod(origin+amount,360.))
	# 从自动切换到同一个显式数值时，SpinBox 不会触发 value_changed。
	if spin.get_meta("angle")!=spin.value:_angle_changed(spin.value,prefix)


func _readout(prefix:String)->void:
	var brush:=prefix=="Prop"
	var spin:SpinBox=d.at(prefix+"Angle")
	var info:Label=d.at(prefix+"Info")
	var box:SpinBox=d.at(prefix+"Size")
	if not spin or not info or not box:return
	var raw:=float(box.get_meta("raw"))
	var angle:=float(spin.get_meta("angle"))
	var tag:String=d.words("自动") if angle<.0 else String.num(angle,2)+"°"
	d.chosen(prefix+"Auto",angle<.0)
	spin.modulate=Color("9dafae") if angle<.0 else Color.WHITE
	var key:String=d.board.prop if brush else info.get_meta("prop_key")
	if not brush:
		var field:=d.at("SelectedCaption") as LineEdit
		var caption:=_caption(field) if field else ""
		var valid:=true
		if field:
			valid=Scenery.valid_caption(key,caption)
			info.add_theme_color_override("font_color",d.JADE if valid else d.ALERT)
			if not valid:
				info.text=d.words("题字有误，请使用普通文字")
				info.tooltip_text=d.words(CAPTION_ERROR)
				caption=d.board.selected.get("caption","")
		var changed:bool=d.board.preview_decor(raw,angle,caption)
		var title:Label=d.at("PickedTitle")
		if title:
			title.text=d.words(Scenery.entry(key).get("title",key))+("   ·   "+d.words("预览") if changed else "")
			title.add_theme_color_override("font_color",d.JADE if changed else d.PAPER)
		if not valid:return
	if not Scenery.known(key):return
	var width:=Scenery.footprint(key,raw,angle)
	var region:="%s × %s 格"%[String.num(width.x,1),String.num(width.y,1)]
	var factor:="×"+String.num(raw/Scenery.STANDARD,4 if raw<1. else 2)
	var hint:=Scenery.hint(key,raw,angle)
	info.text=factor+"   "+tag if brush else factor+"   ·   "+region+"   ·   "+tag
	info.tooltip_text=hint
	info.add_theme_font_size_override("font_size",d._fit_size(info.text,Ink.face(2),15,info.size.x))
	if brush:
		var name_tag:Label=d.at("PropName")
		var plate:String=d.board.prop_caption
		name_tag.text=d.words(Scenery.entry(key).title) if plate.is_empty() else "「"+plate+"」"
		name_tag.tooltip_text=d.words(Scenery.entry(key).title)+"   ·   "+key+"\n"+hint
		name_tag.add_theme_font_size_override("font_size",d._fit_size(name_tag.text,Ink.face(2),16,name_tag.size.x))
		if d.at("PropHint"):d.at("PropHint").text=hint


func _values()->Dictionary:
	var size_box:SpinBox=d.at("SelectedSize")
	var angle_box:SpinBox=d.at("SelectedAngle")
	var field:=d.at("SelectedCaption") as LineEdit
	size_box.apply()
	angle_box.apply()
	var caption:Variant=null
	if field:
		if field.has_focus() and field.has_method("apply_ime"):field.call("apply_ime")
		caption=_caption(field)
		if not Scenery.valid_caption(d.board.selected.key,caption):
			d.notice(CAPTION_ERROR,true)
			if not touch:field.grab_focus()
			return {}
	# 未编辑的字段保留关卡原始浮点精度，避免旋转时顺带舍入大小。
	return {"scale":size_box.get_meta("raw"),"angle":angle_box.get_meta("angle"),"caption":caption}


func _apply(m:Dictionary)->void:
	var value:=_values()
	if value.is_empty():return
	d._edit_item(m,d.atlas.scale_decor(m,value.scale,value.angle,value.caption))


func _reuse(m:Dictionary)->void:
	var value:=_values()
	if value.is_empty():return
	var board=d.board
	board.prop=m.key
	board.prop_caption=value.caption if value.caption is String else ""
	board.scale_px=value.scale
	board.angle=value.angle
	board.prop_group=""
	board.prop_query=""
	board.prop_page=floori(maxi(0,Scenery.titles().keys().find(board.prop))/float(PER_PAGE))
	d._select_tool("decor")
	board.grab_focus()
