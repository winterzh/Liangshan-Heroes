extends RefCounted
## 选符文用居中短笺，行装与本局查阅保留双页册。
const Ink=preload("res://ui/ink.gd")
const Icons=preload("res://chronicle/trials/gear_icons.gd")
const Story=preload("res://chronicle/trials/voyage.gd")
const Book=preload("res://chronicle/trials/roster.gd")
const SHEET:=Rect2(144,87,1312,726)
const MAIN:=Rect2(493,93,957,714)
const INK:=Color("192f30")
const NOTES:=Color("465a51")
const WATER:=Color("1e625a")
const FOG:=Color("abc6ba")
const IVORY:=Color("fff2d5")
const GOLD:=Color("f0cc8b")
const RED:=Color("993d2c")
const HAIR:=Color("78573659")
const TRIGGERS:={
	"lin_chong":[3,0,1,"普攻"],"hua_rong":[0,1,"施法","普攻"],"lu_zhishen":[0,3,2,"受击"],
	"hu_sanniang":[1,3,0,1],"gongsun_sheng":[0,2,"普攻","受击"],"song_jiang":[2,"号令","受伤",1],
	"wu_yong":[0,0,3,"受击"],"wu_song":[0,2,1,"受击"],"li_kui":[0,1,"普攻",0],"qin_ming":[0,1,0,1]
}
var hud
var host
var sim
var art
var gear
var c:Control
var mode:=""
var owner:=""
var page:=0
var chapter:=""
var focus:=""
var visible_actions:Array[int]=[]
var _bookmark:={}
var _origin:={}
var _actions:=[]
var _rows:=[]
var _nav:=[]
var _prepared:=false
var _panel:=Rect2()
var _list:=Rect2()

func enabled()->bool:
	return mode!=""

func leave()->void:
	# 暂停会短暂替换选择层。恢复时回到原来的行装、人物与页码。
	if mode!="" and host and not host._previous.is_empty():
		_bookmark={"mode":mode,"chapter":chapter,"focus":focus,"page":page,"owner":owner}
	mode=""
	_origin.clear()
	_actions.clear()
	_rows.clear()
	_nav.clear()
	visible_actions.clear()
	_prepared=false
	gear=null
	sim=null
	art=null

func open(view)->void:
	hud=view
	host=hud.host
	c=hud.popup
	sim=host.run.run
	art=sim.arts
	gear=art.gear
	var choices:Array=hud.dialog.items
	var meta:Dictionary=choices[0][4] if choices[0].size()>4 else {}
	owner=meta.get("hero",sim.leader.key)
	page=0
	chapter=""
	focus=""
	if host._result:
		mode="report"
		review()
		return
	if host.run.reading:
		mode="book"
		owner=sim.leader.key
		chapter=host.run.chapter if not host.run.chapter.is_empty() else "runes"
	elif meta.has("lane"):
		mode="gear"
		_actions=choices.duplicate()
		var target:String=gear.last
		if target=="" or not _has_action(target):
			target=choices[0][4].id
		focus=target
	elif meta.has("opening"):mode="opening"
	elif meta.has("seal"):mode="seal"
	elif meta.has("study"):mode="study"
	else:mode="reward"
	if _bookmark.get("mode","")==mode:
		chapter=_bookmark.chapter
		focus=_bookmark.focus
		page=_bookmark.page
		owner=_bookmark.owner
	_bookmark.clear()
	build()

# 查阅只改变册页。整备备选、符文与进军路线始终留在同一份抉择里。
func reviewing()->bool:
	return not _origin.is_empty()

func review()->void:
	if not enabled() or mode=="book":return
	_origin={"mode":mode,"owner":owner}
	owner=sim.leader.key
	chapter="gear" if mode=="gear" or (mode=="report" and gear.equipped) else "runes"
	mode="book"
	page=0
	host.sound("click")
	build()

func restore()->void:
	if not reviewing():return
	host.sound("click")
	mode=_origin.mode
	owner=_origin.owner
	_origin.clear()
	chapter=""
	page=0
	if mode=="report":
		hud.open(hud.dialog.title,hud.dialog.subtitle,hud.dialog.items)
	else:build()

func build()->void:
	hud.clear_choices()
	visible_actions.clear()
	_rows.clear()
	_nav.clear()
	_panel=Rect2()
	if mode=="book":_make_book()
	elif mode=="gear":_make_gear()
	else:_make_choices()
	var quit:=mode=="book"
	var box:=Rect2(1268,117,148,46)
	if reviewing():
		var back:=_button("BookBack",box,restore)
		back.draw.connect(_outline_button.bind(back,"返回战报" if host._result else "返回选择"))
	elif quit:
		var back:=_button("Choice0",box,host.respond.bind(0))
		back.draw.connect(_outline_button.bind(back,"返回战场"))
	else:
		var ledger:=Rect2(1094,117,147,46)
		if _panel.has_area():
			box=Rect2(_panel.end.x-147,_panel.position.y+12,131,52)
			ledger=Rect2(box.position.x-120,box.position.y,112,52)
		var pause:=_button("Pause",box,host.pause_run)
		pause.draw.connect(_outline_button.bind(pause,"暂停与设置"))
		var inspect:=_button("Inspect",ledger,review)
		inspect.draw.connect(_outline_button.bind(inspect,"本局一览"))
	_prepared=true
	c.queue_redraw()

func _button(id:String,box:Rect2,action:Callable)->Button:
	var btn:=Ink.button(c,"",box,action)
	btn.name=id
	btn.mouse_entered.connect(btn.queue_redraw)
	btn.mouse_exited.connect(btn.queue_redraw)
	btn.button_down.connect(btn.queue_redraw)
	btn.button_up.connect(btn.queue_redraw)
	btn.focus_mode=Control.FOCUS_NONE
	btn.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	return btn

func _outline_button(btn:Button,label:String)->void:
	var box:=Rect2(Vector2.ZERO,btn.size)
	var over:=btn.is_hovered() or btn.button_pressed
	if _panel.has_area():
		if over:Ink.wash(btn,box,Color("356c63"),Color("23524e"))
		Ink.outline(btn,box,GOLD if over else Color("b4be9f66"))
		Ink.type_in(btn,label,box,19 if hud.touch_ui else 18,GOLD if over else IVORY)
		return
	if over:Ink.wash(btn,box,Color("2a615b"),Color("17403f"),4.)
	Ink.outline(btn,box,WATER if over else Color("938768"),4.)
	Ink.type_in(btn,label,box,18,IVORY if over else INK)

func _text(dst:Control,s:String,x:float,y:float,w:float,h:float,px:int,tint:Color,style:=2,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	Ink.type_in(dst,s,Rect2(x,y,w,h),hud._fit(s,w-1.,px,style),tint,style,align)

func _copy(dst:Control,s:String,box:Rect2,px:int,color:Color)->void:
	var t:Dictionary=hud._paragraph(s,box.size,px)
	hud._print_lines(dst,t,box,color,false)

func _rule(dst:Control,x:float,y:float,width:float,col:=HAIR)->void:
	dst.draw_line(Vector2(x,y),Vector2(x+width,y),col,1.)

func _portrait(dst:Control,key:String,r:Rect2)->void:
	var tex:Texture2D=Art.ui_portrait_texture(key)
	if tex:dst.draw_texture_rect(tex,r,false)

func _icon(dst:Control,id:String,p:Vector2,side:float)->void:
	var texture:Texture2D=Icons.medallion(id) if id=="gift" or id in Icons.SUPPLY_IDS else Art.lookup("skills",id)
	dst.draw_circle(p+Vector2(0,2),side*.5+1.,Color("090c0c4a"),true,-1.,true)
	dst.draw_circle(p,side*.5+1.,Color("6e512f"),true,-1.,true)
	if texture:UITheme.disk(dst,texture,Rect2(p-Vector2.ONE*side*.5,Vector2.ONE*side))
	dst.draw_arc(p,side*.5-.5,.0,TAU,56,Color("ccaa6e"),1.4,true)

func _head(title:String,sub:String)->void:
	_text(c,title,531,105,404 if _hero_tab() else 547,60,32,INK,0)
	_text(c,sub,533,161,875,34,18,NOTES)
	_rule(c,532.,205.,878.,Color("85673799"))

func _foot(message:String)->void:
	_rule(c,532.,740.,878.,Color("85673775"))
	_text(c,message,532,744,880,50,17,NOTES)

func _side_header(title:String)->void:
	_text(c,title,181,112,280,49,25,GOLD,0)
	_rule(c,181,171,280,Color("a2b9a15a"))

func _bottom()->void:
	_rule(c,180,740,280,Color("ddc69d59"))
	_text(c,"%s    阵图 %08d"%[Book.LEVELS[host.challenge],host.run_seed],181,747,281,43,16,FOG)

# 背景纹理按原始像素铺开。整张纸拉伸一个小纹样会在大视口遮住笔画。
func _paper(r:Rect2,top:Color,base:Color,cut:float,weight:float)->void:
	var pp:=Ink._cut(r,cut)
	var shades:=PackedColorArray()
	for p in pp:shades.append(top.lerp(base,(p.y-r.position.y)/r.size.y))
	c.draw_polygon(pp,shades)
	c.draw_texture_rect(Ink._grain(),r.grow(-cut*.5),true,Color(Color.WHITE,weight))

func paint()->void:
	if not _prepared or not enabled():return
	if _panel.has_area():
		_selection()
		return
	c.draw_rect(Rect2(-3000,-1500,7600,3900),Color("030f12b8"))
	Ink.wash(c,SHEET.grow(6.),Color("0713108c"),Color("071310bb"),11.)
	_paper(SHEET,Color("173a38"),Color("0a2226"),8.,.024)
	Ink.outline(c,SHEET,Color("be9b64"),8.,1.5)
	Ink.outline(c,SHEET.grow(-5.),Color("8e784d"),4.)
	_paper(MAIN,Color("f6f1e1"),Color("ece3ca"),1.,.20)
	# 书脊两侧的薄阴影与缝线。只在左页落线，给正文留下整块净纸。
	for x in 12:c.draw_line(Vector2(493.+x,94.),Vector2(493.+x,806.),Color("51321a",.14*(1.-x/12.)),1.)
	for y in [152.,349.,548.,744.]:
		c.draw_circle(Vector2(483,y),4.5,Color("0a1619"))
		c.draw_circle(Vector2(502,y),2.6,Color("947957"))
		_rule(c,482,y,21,Color("e8c783"))
		_rule(c,482,y+2.,21,Color("9a8151"))
	if mode=="gear":_gear()
	elif mode=="book":_book()
	_bottom()


func _binding(key:String,i:int):
	return TRIGGERS[key][i] if i<4 and TRIGGERS.has(key) else Defs.UNITS[key].abilities.find(art.hero(key).runes[i].icon)

func _relation(key:String,i:int)->String:
	var ref=_binding(key,i)
	if ref is int and ref<0:return "变招"
	if ref is String:return ref
	var skill:Dictionary=art.hero(key).skills[ref]
	if skill.rank==0:return "%s · %d 级解锁"%[skill.name,skill.next]
	if skill.passive:return "被动   "+skill.name
	return skill.name if hud.touch_ui else host.key_label("command_%d"%ref)+"   "+skill.name

func _choice_data(i:int)->Dictionary:
	var row:Array=hud.dialog.items[i]
	var meta:Dictionary=row[4] if row.size()>4 else {}
	var name:String=row[0]
	var role:="全队祝福"
	var glyph:=meta.has("glyph")
	if glyph:
		role=_relation(meta.hero,meta.glyph)
		if mode=="reward":
			name=art.hero(meta.hero).runes[meta.glyph].title
			role=art.hero(meta.hero).name+"   /   "+role
			var skill=_binding(meta.hero,meta.glyph)
			if skill is int and skill>=0:
				var same:=0
				for known in art._runes[meta.hero]:
					var prior=_binding(meta.hero,known)
					if prior is int and prior==skill:same+=1
				if same>0:role+="   /   同招第 %d 枚"%(same+1)
	elif mode=="study":role=art.hero(owner).name+"   /   "+meta.get("study","进阶")
	elif mode=="seal":role="全队战印"
	return {"name":name,"text":str(row[1]).replace("\n",""),"id":row[3],"role":role}

func _make_choices()->void:
	var fork:bool=mode=="reward" and hud._forked()
	var touch:bool=hud.touch_ui
	var grid:=mode=="opening"
	var count:int=hud.dialog.items.size()
	var slots:=4 if grid else count
	var width:float=(1092. if touch else 984.) if grid else (876. if touch else 776.)
	var cell_w:float=(width-12.)/(2 if grid else 1)
	var px:=(20 if touch else 18) if grid else (21 if touch else 19)
	var area:=Vector2(cell_w-(93. if grid else 142.),240.)
	var heights:=PackedFloat32Array()
	heights.resize(slots)
	# 左列保留原编号 1–4，右列 5–8。按同一行两枚符文所需空间排版。
	for i in count:
		var row:=_choice_data(i)
		var layout:Dictionary=hud._paragraph(row.text,area,px)
		var h:=ceilf((50. if grid else 54.)+layout.step*layout.lines.size())
		heights[i%slots]=maxf(heights[i%slots],h)
		row.paragraph=layout
		_rows.append(row)
	var height:=0.
	for h in heights:height+=h
	var footer:=70. if grid else 156. if fork else 64.
	if _promoted():footer=88.
	var size:=Vector2(width,76.+height+footer)
	_panel=Rect2((Vector2(800,450)-size*.5).round(),size)
	_list=Rect2(_panel.position+Vector2(6,76),Vector2(width-12,height))
	if fork:
		var w:float=(width-46.)*.5
		for i in 2:
			var box:=Rect2(_panel.position.x+17.+i*(w+12.),_list.end.y+44.,w,96.)
			var route:=_button("Route"+str(i),box,host.pick_route.bind(i))
			route.draw.connect(_route.bind(route,i))
	var y:=_list.position.y
	for i in count:
		if i==slots:y=_list.position.y
		var row:Dictionary=_rows[i]
		var h:=heights[i%slots]
		var box:=Rect2(_list.position.x+(i/slots)*cell_w,y,cell_w,h)
		var btn:=_button("Choice"+str(i),box,host.respond.bind(i))
		var body_h:float=row.paragraph.step*row.paragraph.lines.size()
		btn.set_meta("paragraph",row.paragraph)
		btn.set_meta("body",Rect2(73. if grid else 117.,roundf((h-body_h)*.5)+15.,area.x,body_h))
		btn.draw.connect(_choice.bind(btn,i,row))
		y+=h

func _choice(btn:Button,i:int,row:Dictionary)->void:
	var over:=btn.is_hovered() or btn.button_pressed
	var grid:=mode=="opening"
	var size:=btn.size
	var mid:=roundf(size.y*.5)
	var body:Rect2=btn.get_meta("body")
	var line_y:=body.position.y-35.
	if over:
		btn.draw_rect(Rect2(Vector2.ZERO,size),Color("fff9e6"))
		btn.draw_rect(Rect2(0,3,4,size.y-6.),RED)
	if i>0 and not (grid and i==4):_rule(btn,14,0,size.x-28)
	if grid and i>=4:btn.draw_line(Vector2(0,3),Vector2(0,size.y-3.),HAIR)
	var key_box:=Rect2(73.,line_y+5.,23.,24.) if grid else Rect2(13,mid-15.,27,30)
	Ink.keycap(btn,key_box,str(i+1),IVORY if over else NOTES,16 if grid else 17,RED if over else Color("7961310c"))
	var p:=Vector2(37 if grid else 78,mid)
	_icon(btn,row.id,p,50. if grid else 56.)
	hud.RuneMark.draw(btn,hud.RuneMark.style(row.name),p+Vector2(17.,17.),10.)
	var name_px:=(23 if hud.touch_ui else 21) if grid else (25 if hud.touch_ui else 23)
	var wide:=ceilf(Ink.face(0).get_string_size(row.name,HORIZONTAL_ALIGNMENT_LEFT,-1,name_px).x)+4.
	var x:=body.position.x+(32. if grid else 0.)
	var left:=x+wide+23.
	_text(btn,row.name,x,line_y,wide,33,name_px,RED if over else INK,0)
	btn.draw_line(Vector2(left-14.,line_y+9.),Vector2(left-14.,line_y+26.),Color("8566337c"))
	_text(btn,row.role,left,line_y+2.,body.end.x-left,32,18 if hud.touch_ui else 17,WATER)
	hud._print_lines(btn,row.paragraph,body,INK,false)
	if over:
		var center:=Vector2(size.x-11,mid)
		btn.draw_polyline(PackedVector2Array([center+Vector2(-4,-7),center+Vector2(3,0),center+Vector2(-4,7)]),RED,2.,true)

func _promoted()->bool:
	return mode=="seal" and art.talents.history.has(sim.floor_no)

func _promotion(x:float,b:float,w:float,n:int)->void:
	var talents=art.talents
	_icon(c,"gift",Vector2(x+44,b+44),46.)
	_text(c,"天赋升至 %d 阶"%talents.history[n],x+81,b+9,210,36,22,GOLD,0)
	_text(c,talents.bonus_change(n),x+81,b+44,217,33,17,FOG)
	c.draw_line(Vector2(x+310,b+15),Vector2(x+310,b+73),Color("d4bd8f62"))
	var top:float=b+44.-art._keys.size()*17.
	for key in art._keys:
		var line:="%s   ·   %s"%[art.hero(key).name,talents.change(key,n)]
		_text(c,line,x+333,top,w-352.,34,20,IVORY)
		top+=34.

func _selection()->void:
	var x:=_panel.position.x
	var y:=_panel.position.y
	var w:=_panel.size.x
	var b:=_list.end.y
	var n:int=sim.floor_no
	c.draw_rect(Rect2(-3000,-1500,7600,3900),Color("05141759"))
	Ink.wash(c,_panel.grow(5.),Color("07131038"),Color("0713109a"),10.)
	_paper(_panel,Color("204b45"),Color("0c292b"),7.,.038)
	Ink.outline(c,_panel,Color("c4a56c"),7.,1.5)
	_paper(_list,Color("f7f2e4"),Color("eee6d1"),0.,.17)
	_rule(c,_list.position.x,_list.position.y,_list.size.x,Color("e9cc8d"))
	_rule(c,_list.position.x,b,_list.size.x,Color("c4a56c"))
	if mode=="opening":
		var name:String=art.hero(owner).name
		var face:=Rect2(x+18,y+13,50,50)
		var portrait:Texture2D=Art.ui_portrait_texture(owner)
		if portrait:UITheme.disk(c,portrait,face)
		c.draw_arc(face.get_center(),25.,0.,TAU,52,GOLD,1.4,true)
		var wide:=ceilf(Ink.face(0).get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,27).x)+4.
		_text(c,name,x+81,y+10,wide,54,27,IVORY,0)
		_text(c,"符文八选一",x+94+wide,y+14,110,50,18,GOLD)
		var talents=art.talents
		_icon(c,"gift",Vector2(x+41,b+37.),37.)
		_text(c,talents.GIFTS[owner][0],x+73,b+7,106,31,20,GOLD,0)
		_text(c,"天赋   %d 阶"%talents.ranks[owner],x+74,b+36,104,29,16,FOG)
		c.draw_line(Vector2(x+174,b+15),Vector2(x+174,b+59),Color("d4bd8f62"))
		_copy(c,talents.describe(owner),Rect2(x+193,b+6,w-215.,62.),19 if hud.touch_ui else 17,IVORY)
		return
	if _promoted():
		_text(c,hud.dialog.title,x+23,y+3,w-315.,40,24,IVORY,0)
		_text(c,hud.dialog.subtitle,x+23,y+38,w-311.,31,17,FOG)
		_promotion(x,b,w,n)
		return
	if mode=="study" or mode=="seal":
		_text(c,hud.dialog.title,x+23,y+9,w-310.,57,26,IVORY,0)
		_text(c,hud.dialog.subtitle,x+23,b+3,w-46.,56,18,GOLD)
		return
	_text(c,"过关符文   ·   "+Story.TITLES[n-1],x+23,y+3,w-315.,40,24,IVORY,0)
	_text(c,hud.dialog.subtitle,x+23,y+38,w-311.,31,17,FOG)
	var next:="第 %d 关   %s"%[n+1,Story.TITLES[n]]
	if hud._forked():
		_text(c,next,x+22,b+3,226,39,19,GOLD,0)
		var route_name:String=host.forks[host.picked][0]
		_text(c,"进军路线   /   "+route_name,x+257,b+3,w-280.,39,17,IVORY,2,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		_text(c,next,x+22,b+4,190,54,19,GOLD,0)
		_text(c,sim.last_result,x+215,b+3,w-239.,56,17,IVORY,2,HORIZONTAL_ALIGNMENT_RIGHT)

func _route(btn:Button,i:int)->void:
	var selected:bool=host.picked==i
	var route:Array=host.forks[i]
	var hot:=btn.is_hovered() or btn.button_pressed
	var r:=Rect2(Vector2.ZERO,btn.size)
	Ink.wash(btn,r,Color("32635b") if selected else Color("244746") if hot else Color("153637"),Color("1f4c47") if selected else Color("112b2f"))
	Ink.outline(btn,r,GOLD if selected else Color("87a59988"))
	var p:=Vector2(23.,27.)
	btn.draw_circle(p,9.,GOLD if selected else FOG,false,1.5,true)
	if selected:btn.draw_polyline(PackedVector2Array([p+Vector2(-5,0),p+Vector2(-1,4),p+Vector2(5,-4)]),IVORY,2.,true)
	_text(btn,route[0],41,6,57,41,22,GOLD if selected else IVORY,0)
	_text(btn,route[1],99,8,r.size.x-111.,38,17,IVORY)
	_rule(btn,15.,49.,r.size.x-30.,Color("dbbd755e"))
	_text(btn,route[2],16,50,r.size.x-32.,41,18,GOLD if selected else FOG)

func _has_action(id:String)->bool:
	for offer:Array in _actions:
		if id==offer[4].id:return true
	return false

func _switch_gear(id:String)->void:
	if mode!="gear" or id==focus:return
	focus=id
	host.sound("click")
	build()

func _nav_background(btn:Button,selected:bool)->void:
	var box:=Rect2(Vector2.ZERO,btn.size)
	if selected or btn.is_hovered():
		Ink.wash(btn,box,Color("33645a") if selected else Color("214946"),Color("27534d") if selected else Color("1b3d3d"))
	if selected:btn.draw_rect(Rect2(0,5,3,box.size.y-10),GOLD)

func _make_gear()->void:
	var h:=minf(95.,534./gear.available.size())
	for i in gear.available.size():
		var id:String=gear.available[i]
		var btn:=_button("Gear_"+id,Rect2(163,184+i*h,313,h-3),_switch_gear.bind(id))
		btn.draw.connect(_gear_tab.bind(btn,id))
		_nav.append(id)
	for i in _actions.size()-1:
		var option:Dictionary=_actions[i][4]
		if option.id!=focus:continue
		var lane:int=option.lane
		var equip:=lane<0
		var y:=591. if equip else _lane_top()+lane*104.
		var rect:=Rect2(535.,y,870.,84.)
		var btn:=_button("Choice"+str(i),rect,host.respond.bind(i))
		visible_actions.append(i)
		btn.draw.connect(_action.bind(btn,option,1 if equip else lane+1))
	var skip:=_button("SkipGear",Rect2(1268.,747.,148.,44.),host.respond.bind(_actions.size()-1))
	skip.draw.connect(_outline_button.bind(skip,"本关不取"))

func _gear_tab(btn:Button,id:String)->void:
	var selected:=focus==id
	_nav_background(btn,selected)
	var own:bool=id in gear.equipped
	var ready:=_has_action(id)
	var cy:=btn.size.y*.5
	var side:=minf(62.,btn.size.y-7.)
	Icons.icon(btn,id,Rect2(13.,cy-side*.5,side,side),Color.WHITE if ready or own else Color("b7c4bf98"))
	var x:=side+27.
	_text(btn,gear.NAMES[id],x,cy-28,132,32,21,IVORY if ready or own else FOG,0)
	_text(btn,gear.ROLE[id]+"   "+gear.EFFECT[id],x+1,cy+1,172,26,16,FOG)
	var flag:="可领" if ready else "无空位"
	if not gear.conflict(id).is_empty():flag="互斥"
	if own:flag="%d 阶"%gear.rank(id) if ready else "满阶"
	_text(btn,flag,228,cy-18,68,35,17,GOLD if own else FOG,2,HORIZONTAL_ALIGNMENT_RIGHT)

func _lane_top()->float:
	return 401. if gear.upgrade_count(focus)>1 else 519.

func _gauge(dst:Control,id:String,lane:int,x:float,y:float,preview:bool)->void:
	var cap:int=gear.TRACKS[id][lane][3]
	var now:int=gear.stage(id,lane)
	for i in cap:
		var col:=WATER if i<now else Color("60573a3b")
		if preview and i==now:col=RED
		dst.draw_rect(Rect2(x+i*21,y,17.,5.),col)

func _action(btn:Button,option:Dictionary,index:int)->void:
	var hot:=btn.is_hovered() or btn.button_pressed
	var r:=Rect2(Vector2.ZERO,btn.size)
	var equip:bool=option.lane<0
	if equip:
		Ink.wash(btn,r,Color("ae4933") if hot else Color("22645c"),Color("903420") if hot else Color("154940"))
		Ink.outline(btn,r.grow(-4.),Color("f1d19e8c"),2.)
	else:
		btn.draw_rect(r,Color("fffbef") if hot else Color("f6eed9"))
		Ink.outline(btn,r,WATER if hot else HAIR)
	var ink:=IVORY if equip else INK
	if not hud.touch_ui:Ink.keycap(btn,Rect2(23,25,35,34),str(index),ink,18,Color("05191740") if equip else Color("73502e18"))
	_text(btn,option.label,83,0,223,84,23,ink,0)
	if not equip:_gauge(btn,option.id,option.lane,279.,40.,true)
	var note:String="占用第 %d 格，从下关开始生效"%(gear.equipped.size()+1) if equip else option.note
	_text(btn,note,355,0,363,84,19 if equip else 24,IVORY if equip else WATER,2,HORIZONTAL_ALIGNMENT_CENTER)
	_text(btn,"领用" if equip else "强化",704,0,110,84,21,IVORY if equip else RED,0,HORIZONTAL_ALIGNMENT_RIGHT)
	btn.draw_polyline(PackedVector2Array([Vector2(832,34),Vector2(840,42),Vector2(832,50)]),ink,2.,true)

func _gear()->void:
	var id:=focus
	var rank:int=gear.rank(id)
	var full:bool=gear.equipped.size()>=gear.LIMIT
	_side_header("行装    %d / 3"%gear.equipped.size())
	_head("整备行装","第 %d 关已过。%s"%[sim.floor_no,"三格已满，本次可强化一项。" if full else "本次可领一件装备，或强化一项。三格全队共用，领用后不再更换。"])
	Icons.icon(c,id,Rect2(544,222,146,146))
	_text(c,gear.NAMES[id],720,222,231,62,34,INK,0)
	var user:String=gear.unit_names(id)
	_text(c,user+"   /   "+gear.EFFECT[id],924,228,334,50,18,WATER)
	_text(c,"%d 阶"%rank if rank else "尚未装备",1258,229,143,50,18,RED,2,HORIZONTAL_ALIGNMENT_RIGHT)
	_copy(c,gear.detail(id),Rect2(721,284,672,82),20,INK)
	_rule(c,533,379,876)
	var tracks:Array=gear.TRACKS[id]
	if not rank:
		var width:=870./tracks.size()
		for i in tracks.size():
			var center:=535.+width*(i+.5)
			if i>0:c.draw_line(Vector2(center-width*.5,421.),Vector2(center-width*.5,525.),HAIR)
			_text(c,tracks[i][0],center-width*.5,408,width,46,19,NOTES,2,HORIZONTAL_ALIGNMENT_CENTER)
			_text(c,gear.amount(id,i),center-width*.5,451,width,53,27,WATER,0,HORIZONTAL_ALIGNMENT_CENTER)
			_text(c,gear.ceiling(id,i)+"    ·    可强化 %d 次"%tracks[i][3],center-width*.5,507,width,33,16,NOTES,2,HORIZONTAL_ALIGNMENT_CENTER)
		var blocked:String=gear.conflict(id)
		if blocked!="":_text(c,"全队已领"+blocked+"，不能再领"+gear.NAMES[id]+"。",535,588,870,82,23,RED,0,HORIZONTAL_ALIGNMENT_CENTER)
		elif full:_text(c,"三格已满，请从左页选择已领的装备。",535,588,870,82,23,RED,0,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		if gear.upgrade_count(id)==1:_text(c,"强化进度    %d / %d"%[gear.stage(id,0),tracks[0][3]],534,419,871,63,22,NOTES,0,HORIZONTAL_ALIGNMENT_CENTER)
		for i:int in gear.upgrade_count(id):
			if gear.eligible(id,i):continue
			var y:=_lane_top()+i*104.
			if not hud.touch_ui:Ink.keycap(c,Rect2(558,y+25,35,34),str(i+1),Color("827a69"),18,Color("73502e0c"))
			_text(c,gear.upgrade_label(id,i),618,y,194,84,22,NOTES,0)
			_gauge(c,id,i,814.,y+40.,false)
			_text(c,gear.upgrade_value(id,i),890,y,363,84,24,NOTES,2,HORIZONTAL_ALIGNMENT_CENTER)
			_text(c,"已满",1239,y,110,84,20,NOTES,0,HORIZONTAL_ALIGNMENT_RIGHT)
	var tip:String="点左页查看，点右页领用或强化。" if hud.touch_ui else "↑ ↓  切换行装      按对应数字领用或强化"
	if visible_actions.is_empty():tip="本件无法继续强化，请在左页另选一件。" if rank else "请在左页切换行装。"
	_foot(tip)

const PAGE_SIZE:=5

func _hero_tab()->bool:
	return chapter in ["runes","skills"]

func _turn(section:String,key:="",next_page:=0)->void:
	if mode!="book":return
	if key!="":owner=key
	chapter=section
	page=next_page
	host.sound("click")
	build()

func _entries()->void:
	var info:Dictionary=art.hero(owner)
	match chapter:
		"care":_provisions()
		"runes":
			var gifts=art.talents
			var rank:int=gifts.ranks[owner]
			var role:="%d 阶   /   回复倍率 %s   /   本局回复 %d 点"%[rank,gifts.multiplier(owner),roundi(gifts.recovered[owner])]
			if rank<gifts.STEPS.size():role+="   /   第 %d 关后自动升阶"%gifts.MILESTONES[rank-1]
			else:role+="   /   已满阶"
			_rows.append({"icon":"gift","name":gifts.GIFTS[owner][0],"role":role,"text":gifts.describe(owner)})
			for id:int in art._runes[owner]:
				var rune:Dictionary=info.runes[id]
				_rows.append({"icon":rune.icon,"name":rune.title,"role":_relation(owner,id),"text":rune.detail})
			for record in art.masteries.list_for(owner):
				var r:Array=record.row
				_rows.append({"icon":r[0],"name":r[1],"role":record.label,"text":r[2]})
		"skills":
			art.describe(owner)
			var unit:SagaUnit
			for h in sim.heroes:
				if h.key==owner and is_instance_valid(h.unit):unit=h.unit
			for i in info.skills.size():
				var skill:Dictionary=info.skills[i]
				var key:String="" if skill.passive or hud.touch_ui else host.key_label("command_%d"%i)+"   "
				var advance:="满阶" if not skill.next else "%d 级再升"%skill.next
				var role:="%s%s   /   %d 阶   /   %s"%[key,skill.desc,skill.rank,advance]
				if skill.rank==0:role="%s%s   /   %d 级解锁   /   一阶预览"%[key,"被动" if skill.passive else "大招",skill.next]
				if unit and skill.rank>0 and (not skill.passive or skill.id=="guan_sheng_w"):
					role+="   /   "+("充能" if unit.slot_max_charges(i)>0 else "冷却")+" "+Defs._fmt_num(unit.slot_cd(i))+" 秒"
				_rows.append({"icon":skill.id,"name":skill.title,"role":role,"text":skill.detail.replace("\n","")})
		"gear":
			for id:String in gear.equipped:
				var role:="%s   /   %d 阶   /   %s"%[gear.unit_names(id),gear.rank(id),gear.EFFECT[id]]
				_rows.append({"icon":id,"name":gear.NAMES[id],"role":role,"text":gear.detail(id),"tally":_tally(id)})
		"team":
			for i:int in art.seals.chosen:
				var seal:Array=art.seals.page(i,owner)
				_rows.append({"icon":seal[0],"name":seal[1],"role":"战印   /   "+art.seals.PAGES[i/3][0],"text":seal[2]})
			for i:int in art._team:
				var boon:Array=art.boon(i,owner)
				_rows.append({"icon":boon[0],"name":boon[1],"role":"全队祝福","text":boon[2]})

func _tally(id:String)->String:
	var n:=0
	var hits:=0
	var lost:=.0
	for row in gear.ledger.values():
		if id in gear.HEALING:lost+=row.healed[id]
		lost+=row.damage.get(id,.0)
		match id:
			"hammer":
				n+=row.chains
				hits+=row.bolts
			"axe":
				n+=row.arcs
				hits+=row.splits
			"mail":n+=row.thorns
	var damage:="，造成 %d 点伤害"%roundi(lost) if n else ""
	if id in gear.HEALING:return "本局全队实际回复 %d 点气血"%roundi(lost)
	match id:
		"hammer":return "本局引雷 %d 次，击中 %d 人次"%[n,hits]+damage
		"axe":return "本局分裂 %d 次，波及 %d 人次"%[n,hits]+damage
		"mail":return "本局反弹 %d 次"%n+damage
	return ""

func _pages()->int:
	return maxi(1,ceili(float(_rows.size())/PAGE_SIZE))

func _book_link(id:String,section:String,y:float,key:="")->void:
	var dest:=section if key.is_empty() or not _hero_tab() else chapter
	var tall:bool=key!="" and art._keys.size()==1
	var btn:=_button(id,Rect2(163,y,313,199 if tall else 97),_turn.bind(dest,key))
	btn.draw.connect(_book_nav.bind(btn,section,key))
	_nav.append(key if key!="" else section)

func _make_book()->void:
	_entries()
	for i in art._keys.size():
		_book_link("BookHero"+str(i),"runes",189.+i*103.,art._keys[i])
	_book_link("BookTeam","team",419)
	_book_link("BookGear","gear",522)
	_book_link("BookCare","care",625)
	if _hero_tab():
		var runes:=_button("BookRunes",Rect2(949,117,142,46),_turn.bind("runes"))
		var skills:=_button("BookSkills",Rect2(1094,117,142,46),_turn.bind("skills"))
		runes.draw.connect(_subtab.bind(runes,"已选符文","runes"))
		skills.draw.connect(_subtab.bind(skills,"英雄招式","skills"))
	if _pages()>1:
		var prev:=_button("BookPrev",Rect2(1122,747,137,44),_turn.bind(chapter,owner,posmod(page-1,_pages())))
		var next:=_button("BookNext",Rect2(1270,747,137,44),_turn.bind(chapter,owner,(page+1)%_pages()))
		prev.draw.connect(_outline_button.bind(prev,"上一页"))
		next.draw.connect(_outline_button.bind(next,"下一页"))
	var count:=mini(PAGE_SIZE,_rows.size()-page*PAGE_SIZE)
	for i in count:
		var row:Dictionary=_rows[i+page*PAGE_SIZE]
		var h:=minf(172.,524./count)
		var gear_row:=chapter=="gear"
		var mid:=215.+i*h+h*.5
		var left:=675. if gear_row else 641.
		var height:=h*.54
		row["center"]=mid
		row["h"]=h
		var box:=Rect2(left,mid-1.,1399.-left,height)
		if gear_row:box=Rect2(left,mid-26.,1399.-left,72.)
		var copy:Dictionary=hud._paragraph(row.text,box.size,19 if count<5 else 18)
		if not gear_row:
			box.size.y=copy.step*copy.lines.size()
			box.position.y=mid+20.-box.size.y*.5
		row["body"]=box
		row["paragraph"]=copy

func _subtab(btn:Button,title:String,section:String)->void:
	var r:=Rect2(Vector2.ZERO,btn.size)
	if chapter==section:
		Ink.wash(btn,r,Color("275d56"),Color("1e4a46"))
		Ink.type_in(btn,title,r,19,IVORY,0)
	else:
		if btn.is_hovered():btn.draw_rect(r,Color("fff8e0a8"))
		Ink.type_in(btn,title,r,19,NOTES,0)

func _book_nav(btn:Button,section:String,key:String)->void:
	var hero:=not key.is_empty()
	var selected:=key==owner and _hero_tab() if hero else chapter==section
	_nav_background(btn,selected)
	var title:=""
	var note:=""
	var x:=29.
	if hero and art._keys.size()==1:
		_portrait(btn,key,Rect2(15,38,123,123))
		_text(btn,art.hero(key).name,152,38,145,48,26,GOLD if selected else IVORY,0)
		_text(btn,Book.ROSTER[key][1]+"   "+gear.ROLE[gear.users[key]],152,86,152,35,16,FOG)
		_text(btn,"变招 %d   进阶 %d"%[art._runes[key].size(),art.masteries.list_for(key).size()],152,120,150,38,16,IVORY)
		return
	if hero:
		_portrait(btn,key,Rect2(16,13,71,71))
		x=105.
		title=art.hero(key).name
		note="变招 %d   进阶 %d"%[art._runes[key].size(),art.masteries.list_for(key).size()]
	elif section=="team":
		title="全队增益"
		note="战印 %d   祝福 %d"%[art.seals.chosen.size(),art._team.size()]
	elif section=="care":
		title="补给与疗伤"
		note="伤药 %d / 3    血球 %d / 30"%[sim.care.bottles,sim.kills%sim.care.EVERY]
	else:
		title="随身行装"
		note="已装备 %d / 3"%gear.equipped.size()
		for i in gear.equipped.size():Icons.icon(btn,gear.equipped[i],Rect2(160.+i*45.,24.,46.,46.))
	_text(btn,title,x,9,181,44,24,GOLD if selected else IVORY,0)
	_text(btn,note,x,51,259 if section=="care" else 180,34,17,FOG)

func _book()->void:
	_side_header("第 %d 关    %s"%[sim.floor_no,Story.TITLES[sim.floor_no-1]])
	var empty:="本局尚未获得符文。"
	if _hero_tab():
		_head("%s     %d 级"%[art.hero(owner).name,sim.growth.level],"天赋、变招与进阶，本局持续生效。" if chapter=="runes" else "招式随等级提升，数值已计入专属变招。")
	elif chapter=="care":
		_head("补给与疗伤","%s难度     /     首领 %d / 5     /     击破 %d 人     /     已拾取 %d 颗血球"%[["简单","普通","困难"][sim.challenge],sim.bosses,sim.kills,sim.care.collected])
	elif chapter=="gear":
		_head("随身行装    %d / 3"%gear.equipped.size(),"三格行装全队共用。饮血刀与聚灵珠只能选一件，可搭配回春玉。")
		empty="通过第一关后，在整备时选取第一件装备。"
	else:
		_head("全队增益","战印 %d 枚     祝福 %d 份     两位好汉共享。"%[art.seals.chosen.size(),art._team.size()] if art._keys.size()>1 else "战印 %d 枚     祝福 %d 份"%[art.seals.chosen.size(),art._team.size()])
		empty="过关可选祝福，击败守将可夺战印。"
	if _rows.is_empty():_text(c,empty,536,339,865,107,23,NOTES,0,HORIZONTAL_ALIGNMENT_CENTER)
	if chapter=="runes" and _rows.size()-page*PAGE_SIZE<=2:
		_growth()
	elif _rows.size()-page*PAGE_SIZE<=2:Ink.hills(c,Rect2(704.,549.,717.,162.),Color("355b5475"),Color("c76e492b"))
	var start:=page*PAGE_SIZE
	for j in range(start,mini(_rows.size(),start+PAGE_SIZE)):
		var r:Dictionary=_rows[j]
		var mid:float=r.center
		if j>start:_rule(c,533,mid-r.h*.5,875)
		var gear_row:=chapter=="gear"
		var left:=675. if gear_row else 641.
		if gear_row:Icons.icon(c,r.icon,Rect2(543.,mid-53.,106.,106.))
		else:
			_icon(c,r.icon,Vector2(580.,mid),minf(76.,r.h*.69))
			if r.icon!="gift" and chapter!="care":hud.RuneMark.draw(c,hud.RuneMark.style(r.name),Vector2(601.,mid+20.),11.5)
		var y:float=r.body.position.y-42.
		var width:=ceilf(Ink.face(0).get_string_size(r.name,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x)+4.
		_text(c,r.name,left,y,width,42,23,INK,0)
		_text(c,r.role,left+width+23.,y+2.,1387.-left-width-24.,40,17,WATER)
		hud._print_lines(c,r.paragraph,r.body,INK,false)
		if gear_row:_text(c,r.tally,675,mid+42.,710,31,16,NOTES)
	var tip:String="点击左页切换" if hud.touch_ui else "↑ ↓  切换     "+host.key_label("item_4")+" / Esc  返回"
	if _pages()>1:tip+="      第 %d / %d 页"%[page+1,_pages()]
	if sim.challenge>0 and not host._result and _pages()==1:
		var army=sim.army
		var sum:int=sim.care.bottles
		var earned:int=army.CLAIM[sim.challenge]
		var label:="本关禁药" if army.sealed_medicine else ("借阵已达标" if army.catches>=earned else "借阵得粮  %d / %d 波"%[army.catches,earned])
		_text(c,label+"    ·    伤药 %d 瓶"%sum,910,744,496,50,17,WATER,0,HORIZONTAL_ALIGNMENT_RIGHT)
	_foot(tip)

func _provisions()->void:
	var army=sim.army
	var care=sim.care
	var t:int=sim.challenge
	var gap:int=care.EVERY-sim.kills%care.EVERY
	var floor_text:="全队每击破 30 人掉一颗。走近至 2.5 米内，存活好汉各回复 %s 气血。全队满血时可以留着。"%care.label(care.ORB)
	_rows.append({"icon":"blood_orb","name":"碧玉血球","role":"再击破 %d 人   /   场上 %d 颗"%[gap,care.orbs.size()],"text":floor_text})
	var state:="本关禁药" if army.sealed_medicine else ("还需 %.1f 秒"%(ceili(care.remaining(sim.elapsed)/3.)*.1) if care.remaining(sim.elapsed)>0 else ("可用" if sim.salve else "已用尽"))
	var use:String="点饮药" if hud.touch_ui else "按 "+host.key_label("item_0")
	var bottle:="%s为全队解毒并回复 %s 气血，冷却 12 秒。过关补 1 瓶，击败巨将补满 3 瓶。"%[use,care.label(care.DRAUGHT)]
	_rows.append({"icon":"salve","name":"随身伤药","role":"%d / 3 瓶   /   %s"%[care.bottles,state],"text":bottle})
	var provisions:="击败先锋时全队回复 %s 气血。"%care.label(care.RATION)
	var effect:String="升级回复 "+care.label(care.LEVEL)
	if t>0:
		effect+="   /   斩将停火 %s 秒   /   本波中招 %d / 3 人"%[String.num(army.SILENCE[t],1).trim_suffix(".0"),army.borrowed]
		provisions+="每波引 3 名追兵误中敌阵或机关也能领一次。本关达成 %d 波可得一瓶药。"%army.CLAIM[t]
	_rows.append({"icon":"provisions","name":"军粮补给","role":effect,"text":provisions})
	var aid:="巨将出场时气血至少补至 %s。避招后趁破绽反击，全队回复 %s。躲过童贯三鼓，另回 %s。"%[care.percent(care.ARRIVAL[t]),care.percent(care.REPLY[t]),care.percent(care.DRUMS[t])]
	if t==2:aid="巨将出场、避招反击和躲过三鼓时均不额外回血。仍可拾取血球、饮药，或靠天赋和行装回复。"
	_rows.append({"icon":"drums","name":"巨将之战","role":"取胜后全队回满气血" if t<2 else "取胜后全队回复 50% 气血","text":aid})

func _growth()->void:
	_rule(c,533.,575.,875.)
	_text(c,"当前招式",540,586,211,45,20,WATER,0)
	_text(c,"招式随等级自动提升",851,584,553,43,17,NOTES,2,HORIZONTAL_ALIGNMENT_RIGHT)
	var skills:Array=art.hero(owner).skills
	for i in skills.size():
		var skill:Dictionary=skills[i]
		var x:=539.+i*218.
		_icon(c,skill.id,Vector2(x+34.,674.),57.)
		var name:String=skill.name.get_slice("·",1) if "·" in skill.name else skill.name
		_text(c,name,x+76,637,132,37,20,INK,0)
		var advance:="已满" if not skill.next else "%d 级再升"%skill.next
		var grade:="%d 阶   %s"%[skill.rank,advance] if skill.rank>0 else "%d 级解锁"%skill.next
		_text(c,grade,x+76,675,132,36,16,NOTES)

func shortcut(code:int)->bool:
	if not enabled():return false
	if code==host.binding("item_4") and mode!="book":
		review()
		return true
	if mode not in ["gear","book"]:
		return mode!="reward" and code in [KEY_LEFT,KEY_RIGHT]
	if code in [KEY_DOWN,KEY_UP,KEY_TAB]:
		var next:=1 if code!=KEY_UP else -1
		var current:=focus if mode=="gear" else owner if _hero_tab() else chapter
		var to:String=_nav[posmod(_nav.find(current)+next,_nav.size())]
		if mode=="gear":_switch_gear(to)
		elif to in ["team","gear","care"]:_turn(to)
		else:_turn(chapter if _hero_tab() else "runes",to)
	elif mode=="gear" and code>=KEY_1 and code<=KEY_9:
		# 某项已满时保留其原位，避免连按同一个数字误升另一项。
		for raw:int in visible_actions:
			var lane:int=_actions[raw][4].lane
			if maxi(lane,0)==code-KEY_1:
				host.respond(raw)
				return true
	elif mode=="book" and code in [KEY_LEFT,KEY_RIGHT]:
		if _hero_tab():_turn("runes" if chapter=="skills" else "skills")
		elif _pages()>1:_turn(chapter,owner,posmod(page+(1 if code==KEY_RIGHT else -1),_pages()))
	return true
