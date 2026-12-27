extends RefCounted
## 闯关的符文、军械和查阅共用双页册。新装备只在右侧的确认行结算。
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
	elif meta.has("style"):mode="opening"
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

# 查阅只改变册页。整备备选、抽到的三张牌及进军路线始终留在同一份抉择里。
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
		var pause:=_button("Pause",box,host.pause_run)
		pause.draw.connect(_outline_button.bind(pause,"暂停与设置"))
		var inspect:=_button("Inspect",Rect2(1094,117,147,46),review)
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
	var texture:Texture2D=Art.lookup("skills",id)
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
	else:_selection()
	_bottom()

func _hero_art(key:String)->void:
	var r:=Rect2(179,193,282,282)
	_portrait(c,key,r)
	Ink.outline(c,r,Color("d4bd8f87"),1.)
	var info:Dictionary=art.hero(key)
	_text(c,info.name,180,487,279,67,37,IVORY,1)
	_text(c,Book.ROSTER[key][1],308,498,148,44,20,GOLD,0,HORIZONTAL_ALIGNMENT_RIGHT)
	_copy(c,info.intro,Rect2(182,552,277,83),20,FOG)
	_rule(c,182.,654.,277.,Color("e2bf8a38"))
	_text(c,"%d 级   ·   %s好汉"%[sim.growth.level,"远程" if gear.users[key]=="hammer" else "近战"],182,667,275,46,18,IVORY)

func _relation(key:String,i:int)->String:
	var ref=TRIGGERS[key][i] if i<4 else Defs.UNITS[key].abilities.find(art.hero(key).runes[i].icon)
	if ref is int and ref<0:return "变招"
	if ref is String:return ref
	var skill:Dictionary=art.hero(key).skills[ref]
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
	elif mode=="study":role=art.hero(owner).name+"   /   "+meta.get("study","进阶")
	elif mode=="seal":role="全队战印"
	return {"name":name,"text":str(row[1]).replace("\n",""),"id":row[3],"role":role,"style":meta.get("style",""),"suggest":meta.get("suggest",false),"special":glyph}

func _volume(btn:Button,which:int)->void:
	var rect:=Rect2(Vector2.ZERO,btn.size)
	var selected:bool=hud.dialog.items[0][4].volume==which
	var hot:=btn.is_hovered() or btn.button_pressed
	if selected:
		Ink.wash(btn,rect,Color("28645c"),Color("17403f"),4.)
		Ink.outline(btn,rect,Color("163d39"),4.)
		var middle:=rect.get_center()+Vector2.DOWN*(rect.size.y*.5)
		btn.draw_colored_polygon(PackedVector2Array([middle+Vector2(-7,0),middle+Vector2(7,0),middle+Vector2(0,5)]),Color("17403f"))
	else:Ink.outline(btn,rect,WATER if hot else Color("ac996f"),4.)
	Ink.type_in(btn,["上卷   本领","下卷   奇招"][which],rect,19,IVORY if selected else WATER if hot else INK,0)

func _make_choices()->void:
	if mode=="opening":
		for which in 2:
			var tab:=_button("Volume"+str(which),Rect2(755.+which*155.,117,143,46),art.turn.bind(host,which))
			tab.draw.connect(_volume.bind(tab,which))
	if mode=="reward" and hud._forked():
		for i in 2:
			var route:=_button("Route"+str(i),Rect2(169,277+198*i,303,180),host.pick_route.bind(i))
			route.draw.connect(_route.bind(route,i))
	var n:int=hud.dialog.items.size()
	var height:=minf(177.,520./maxi(n,1))
	for i in n:
		var row:=_choice_data(i)
		var btn:=_button("Choice"+str(i),Rect2(516.,472.-n*height*.5+i*height,914.,height-2.),host.respond.bind(i))
		var box:=Rect2(162,btn.size.y*.47,717,btn.size.y*.46)
		var layout:Dictionary=hud._paragraph(row.text,box.size,19)
		box.size.y=layout.step*layout.lines.size()
		box.position.y=btn.size.y*.5+22.-box.size.y*.5
		btn.set_meta("paragraph",layout)
		btn.set_meta("body",box)
		btn.draw.connect(_choice.bind(btn,i,row))
		_rows.append(row)

func _choice(btn:Button,i:int,row:Dictionary)->void:
	var over:=btn.is_hovered() or btn.button_pressed
	var size:=btn.size
	if over:
		btn.draw_rect(Rect2(Vector2.ZERO,size),Color("fffae8"))
		btn.draw_rect(Rect2(0,4,4,size.y-8.),RED)
	if i>0:_rule(btn,16,0,size.x-34)
	Ink.keycap(btn,Rect2(13,roundf(size.y*.5-17.),31,34),str(i+1),IVORY if over else NOTES,18,RED if over else Color("79613111"))
	_icon(btn,row.id,Vector2(100,size.y*.5),72.)
	var name:String=row.name
	hud.RuneMark.draw(btn,hud.RuneMark.style(name),Vector2(121.,size.y*.5+20.),11.5)
	var wide:=minf(283.,ceilf(Ink.face(0).get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x)+3.)
	var line_y:float=btn.get_meta("body").position.y-45.
	_text(btn,name,162,line_y,wide,43,25,RED if over else INK,0)
	var left:=wide+184.
	btn.draw_line(Vector2(left-10.,line_y+13),Vector2(left-10.,line_y+32),Color("85663362"))
	_text(btn,row.role,left+5.,line_y+4.,343,39,17,WATER)
	if row.style!="":
		if row.suggest:
			var stamp:=Rect2(707,line_y+9,67,28)
			Ink.outline(btn,stamp,Color("ac4735"),1.2,1.)
			Ink.type_in(btn,"易上手",stamp,15,RED,0)
		_text(btn,row.style,782,line_y+2.,78,40,17,RED if row.suggest else NOTES,0,HORIZONTAL_ALIGNMENT_RIGHT)
	hud._print_lines(btn,btn.get_meta("paragraph"),btn.get_meta("body"),INK,false)
	if over:
		var center:=Vector2(883,size.y*.5)
		btn.draw_polyline(PackedVector2Array([center+Vector2(-5,-9),center+Vector2(4,0),center+Vector2(-5,9)]),RED,2.,true)

func _selection()->void:
	var n:int=sim.floor_no
	var touch:bool=hud.touch_ui
	var tip:String="点选一项" if touch else "按 1 至 %d 或点击一项"%_rows.size()
	if mode=="opening":
		_side_header("出阵好汉")
		_hero_art(owner)
		_head("起手符文","为"+art.hero(owner).name+"从两卷八枚中任选一枚，本局持续生效。")
		_foot(tip+("      点上方书签翻卷" if touch else "      ←  →  翻卷")+"      过关后可继续选变招，每人最多五枚。")
		return
	if mode=="study":
		_side_header("好汉进阶")
		_hero_art(owner)
		_head(hud.dialog.title.get_slice("·",1).strip_edges(),hud.dialog.subtitle)
		_foot(tip+"      进阶后仍可抽取符文。")
		return
	if mode=="seal":
		_side_header("守将已破")
		var id:int=sim.floor_no/3-1
		_portrait(c,hud.GUARDS[id][0],Rect2(180,193,280,280))
		_text(c,Story.TITLES[n-1],181,483,273,66,34,IVORY,1)
		_copy(c,Story.AFTER_BOSS[id],Rect2(181,561,272,129),19,FOG)
		_head(hud.dialog.title,hud.dialog.subtitle.get_slice("　",0))
		_foot(tip+"      全队获得战印，随后抽取符文。")
		return
	if hud._forked():
		_side_header("下一关    "+Story.TITLES[n])
		_text(c,"选择进军路线",181,189,290,41,20,IVORY)
		_text(c,"截令成功可削弱下位守将",181,227,284,32,17,FOG)
		_text(c,"点选路线" if touch else "←  →  切换路线",182,674,277,51,18,GOLD)
	else:
		_side_header("第 %d 关   ·   %s"%[n+1,Story.TITLES[n]])
		var next_boss:int=n/3
		_portrait(c,hud.GUARDS[next_boss][0],Rect2(180,193,280,280))
		_text(c,"守将   "+Story.TITLES[next_boss*3+2],181,484,273,58,27,IVORY,0)
		_copy(c,Story.OPEN[n],Rect2(181,540,274,106),19,FOG)
		_copy(c,sim.last_result,Rect2(181,654,273,67),17,GOLD)
	_head("过关符文","第 %d 关    %s    /    %s"%[n,Story.TITLES[n-1],hud.dialog.subtitle])
	var pick:="     将走「%s」"%host.forks[host.picked][0] if hud._forked() else ""
	_foot(tip+pick+"      选完符文，再整备行装。")

func _route(btn:Button,i:int)->void:
	var selected:bool=host.picked==i
	var route:Array=host.forks[i]
	var hot:=btn.is_hovered()
	var r:=Rect2(Vector2.ZERO,btn.size)
	Ink.wash(btn,r,Color("32635b") if selected else Color("244746") if hot else Color("153637"),Color("1f4c47") if selected else Color("112b2f"))
	Ink.outline(btn,r,GOLD if selected else Color("87a59988"))
	_text(btn,route[0],18,11,210,44,25,GOLD if selected else IVORY,0)
	var p:=Vector2(r.end.x-33,33.)
	btn.draw_circle(p,11.,GOLD if selected else FOG,false,1.6,true)
	if selected:btn.draw_polyline(PackedVector2Array([p+Vector2(-5,0),p+Vector2(-1,4),p+Vector2(6,-4)]),IVORY,2.,true)
	_rule(btn,17.,61.,269.,Color("dbbd755e"))
	_text(btn,route[1],17,67,270,41,18,IVORY)
	_copy(btn,route[2],Rect2(17,104,269,64),18,GOLD if selected else FOG)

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
	Icons.icon(btn,id,Rect2(13.,cy-31.,62.,62.),Color.WHITE if ready or own else Color("b7c4bf98"))
	_text(btn,gear.NAMES[id],88,cy-34,132,39,22,IVORY if ready or own else FOG,0)
	_text(btn,gear.ROLE[id]+"   "+gear.EFFECT[id],89,cy+2,172,30,16,FOG)
	var flag:="可领" if ready else "无空位"
	if own:flag="%d 阶"%gear.rank(id) if ready else "满阶"
	_text(btn,flag,228,cy-32,68,35,17,GOLD if own else FOG,2,HORIZONTAL_ALIGNMENT_RIGHT)

func _lane_top()->float:
	return 401. if gear.TRACKS[focus].size()>1 else 519.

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
		if full:_text(c,"三格已满，请从左页选择已领的装备。",535,588,870,82,23,RED,0,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		if tracks.size()==1:_text(c,"强化进度    %d / %d"%[gear.stage(id,0),tracks[0][3]],534,419,871,63,22,NOTES,0,HORIZONTAL_ALIGNMENT_CENTER)
		for i in tracks.size():
			if gear.eligible(id,i):continue
			var y:=_lane_top()+i*104.
			if not hud.touch_ui:Ink.keycap(c,Rect2(558,y+25,35,34),str(i+1),Color("827a69"),18,Color("73502e0c"))
			_text(c,tracks[i][0],618,y,194,84,22,NOTES,0)
			_gauge(c,id,i,814.,y+40.,false)
			_text(c,gear.amount(id,i),890,y,363,84,24,NOTES,2,HORIZONTAL_ALIGNMENT_CENTER)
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
		"runes":
			for id:int in art._runes[owner]:
				var rune:Dictionary=info.runes[id]
				_rows.append({"icon":rune.icon,"name":rune.title,"role":_relation(owner,id),"text":rune.detail})
			for record in art.masteries.list_for(owner):
				var r:Array=record.row
				_rows.append({"icon":r[0],"name":r[1],"role":record.label,"text":r[2]})
		"skills":
			art.describe(owner)
			for i in info.skills.size():
				var skill:Dictionary=info.skills[i]
				var key:String="" if skill.passive or hud.touch_ui else host.key_label("command_%d"%i)+"   "
				var advance:="满阶" if not skill.next else "%d 级再升"%skill.next
				var role:="%s%s   /   %d 阶   /   %s"%[key,skill.desc,skill.rank,advance]
				_rows.append({"icon":skill.id,"name":skill.title,"role":role,"text":skill.detail.replace("\n","")})
		"gear":
			for id:String in gear.equipped:
				var role:="%s   /   %d 阶   /   %s"%[gear.unit_names(id),gear.rank(id),gear.EFFECT[id]]
				_rows.append({"icon":id,"name":gear.NAMES[id],"role":role,"text":gear.detail(id),"tally":_tally(id)})
		"team":
			for i:int in art.seals.chosen:
				var seal:Array=art.seals.page(i)
				_rows.append({"icon":seal[0],"name":seal[1],"role":"战印   /   "+art.seals.PAGES[i/3][0],"text":seal[2]})
			for i:int in art._team:
				var boon:Array=art.BOONS[i]
				_rows.append({"icon":boon[0],"name":boon[1],"role":"全队祝福","text":boon[2]})

func _tally(id:String)->String:
	var n:=0
	var hits:=0
	var lost:=.0
	for row in gear.ledger.values():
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
	else:
		title="随身行装"
		note="已装备 %d / 3"%gear.equipped.size()
		for i in gear.equipped.size():Icons.icon(btn,gear.equipped[i],Rect2(160.+i*45.,24.,46.,46.))
	_text(btn,title,x,9,181,44,24,GOLD if selected else IVORY,0)
	_text(btn,note,x,51,180,34,17,FOG)

func _book()->void:
	_side_header("本局一览")
	_text(c,"第 %d 关    %s"%[sim.floor_no,Story.TITLES[sim.floor_no-1]],181,639,279,45,20,IVORY,0)
	_text(c,"首领 %d / 5    击破 %d"%[sim.bosses,sim.kills],181,685,274,39,17,FOG)
	var empty:="本局尚未获得符文。"
	if _hero_tab():
		_head("%s     %d 级"%[art.hero(owner).name,sim.growth.level],"已选变招与进阶，本局持续生效。" if chapter=="runes" else "招式随等级提升，数值已计入专属变招。")
	elif chapter=="gear":
		_head("随身行装    %d / 3"%gear.equipped.size(),"兵器只对适用的好汉生效。护具与靴履全队共享。")
		empty="通过第一关后，在整备时选取第一件装备。"
	else:
		_head("全队增益","战印 %d 枚     祝福 %d 份     两位好汉共享。"%[art.seals.chosen.size(),art._team.size()] if art._keys.size()>1 else "战印 %d 枚     祝福 %d 份"%[art.seals.chosen.size(),art._team.size()])
		empty="过关可选祝福，击败守将可夺战印。"
	if _rows.is_empty():_text(c,empty,536,339,865,107,23,NOTES,0,HORIZONTAL_ALIGNMENT_CENTER)
	if chapter=="runes" and _rows.size()-page*PAGE_SIZE<=2:
		if sim.challenge>0 and _rows.size()-page*PAGE_SIZE==1 and page==0 and not host._result:_provisions()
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
			hud.RuneMark.draw(c,hud.RuneMark.style(r.name),Vector2(601.,mid+20.),11.5)
		var y:float=r.body.position.y-42.
		var width:=ceilf(Ink.face(0).get_string_size(r.name,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x)+4.
		_text(c,r.name,left,y,width,42,23,INK,0)
		_text(c,r.role,left+width+23.,y+2.,1387.-left-width-24.,40,17,WATER)
		hud._print_lines(c,r.paragraph,r.body,INK,false)
		if gear_row:_text(c,r.tally,675,mid+42.,710,31,16,NOTES)
	var tip:String="点击左页切换" if hud.touch_ui else "↑ ↓  切换     "+host.key_label("item_4")+" / Esc  返回"
	if _pages()>1:tip+="      第 %d / %d 页"%[page+1,_pages()]
	if sim.challenge>0 and not host._result:
		var army=sim.army
		var sum:=int(sim.salve)+int(army.flask)
		var earned:int=army.CLAIM[sim.challenge]
		var label:="本关禁药" if army.sealed_medicine else ("已获额外伤药" if army.catches>=earned else "借阵得粮  %d / %d 波"%[army.catches,earned])
		_text(c,label+"    ·    伤药 %d 瓶"%sum,910,744,496,50,17,WATER,0,HORIZONTAL_ALIGNMENT_RIGHT)
	_foot(tip)

func _provisions()->void:
	var army=sim.army
	var amount:=roundi(army.MEDICINE[sim.challenge]*100.)
	var limit:int=army.CLAIM[sim.challenge]
	_rule(c,533.,391.,875.)
	_text(c,"借阵夺粮",540,403,208,45,20,WATER,0)
	if sim.challenge==2:
		_text(c,"借敌阵削去追兵六成气血，趁眩晕追击。",665,404,464,43,17,NOTES)
	var state:="本波已中招 %d / 3 人"%army.borrowed
	_text(c,state,836,404,570,43,17,NOTES,2,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(c,"斩先锋可让敌方射手停火 %s 秒，并让全队回复 %d%% 气血。"%[String.num(army.SILENCE[sim.challenge],1).trim_suffix(".0"),amount],540,454,862,32,19,INK)
	_text(c,"躲开机关或敌阵，让三名追兵中招，也能回复 %d%% 气血。每波一次。"%amount,540,489,862,32,19,INK)
	_text(c,"本关有 %d 波借阵得粮，可再拿一瓶伤药。伤药能解菇毒。"%limit,540,524,862,32,19,INK)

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
		_text(c,"%d 阶   %s"%[skill.rank,advance],x+76,675,132,36,16,NOTES)

func shortcut(code:int)->bool:
	if not enabled():return false
	if code==host.binding("item_4") and mode!="book":
		review()
		return true
	if mode=="opening" and code in [KEY_LEFT,KEY_RIGHT,KEY_TAB]:
		var current:int=hud.dialog.items[0][4].volume
		art.turn(host,1-current if code==KEY_TAB else int(code==KEY_RIGHT))
		return true
	if mode not in ["gear","book"]:
		return mode!="reward" and code in [KEY_LEFT,KEY_RIGHT]
	if code in [KEY_DOWN,KEY_UP,KEY_TAB]:
		var next:=1 if code!=KEY_UP else -1
		var current:=focus if mode=="gear" else owner if _hero_tab() else chapter
		var to:String=_nav[posmod(_nav.find(current)+next,_nav.size())]
		if mode=="gear":_switch_gear(to)
		elif to in ["team","gear"]:_turn(to)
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
