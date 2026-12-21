extends RefCounted
## Landscape workspace. The editor still owns all tool state, history and
## save/test actions. Sizes here are in canvas units before safe-area scaling.
const Touch=preload("res://scripts/touch_shell.gd")
const Ink=preload("res://ui/ink.gd")
const Words=preload("res://chronicle/studio/touch_words.gd")
const LEFT:=316.
const RIGHT:=314.
const HEAD:=72.
const FOOT:=42.
const STRIP:=62.
const SLAB:=644.
const ACTIONS:=580.
const PALETTE_Y:=176.
const PALETTE_SCALE:=1.24
const INSPECT_Y:=363.
const INSPECT_SCALE:=1.22

static func bounds(host:Control)->Rect2:
	var p:=Touch.safe(host.get_viewport())
	return Rect2(Vector2(p.x,p.y),host.size-Vector2(p.x+p.z,p.y+p.w))

static func fit(host:Control,panel:Control,dim:Vector2,margin:=14.,cap:=1.48)->void:
	var area:=bounds(host).grow(-margin)
	var k:=clampf(minf(area.size.x/dim.x,area.size.y/dim.y),.1,cap)
	panel.scale=Vector2.ONE*k
	panel.position=(area.position+(area.size-dim*k)*.5).round()

static func center_dialog(d)->void:
	var s:Control=d.sheet
	var space:Vector2=d.desk.size-Vector2(60.,48.)
	var k:=clampf(minf(space.x/s.size.x,space.y/s.size.y),.1,1.53)
	s.scale=Vector2.ONE*k
	s.position=((d.desk.size-s.size*k)*.5).round()

static func layout(d)->void:
	var area:=bounds(d)
	var k:=maxf(.1,minf(area.size.x/1600.,area.size.y/900.))
	d.desk.size=(area.size/k).round()
	d.desk.scale=Vector2.ONE*k
	d.desk.position=(area.position+(area.size-d.desk.size*k)*.5).round()
	d.desk.queue_redraw()
	if d.board:
		resize(d)
		d._title_text()
		return
	_header(d)
	_tools(d)
	d._mount_chart()
	_sidebar(d)
	_status(d)
	resize(d)
	d._bind_chart()

static func resize(d)->void:
	var w:float=d.desk.size.x
	var h:float=d.desk.size.y
	var body:=h-HEAD-FOOT
	var width:=w-LEFT-RIGHT
	Ink.at(d.board,Rect2(LEFT,HEAD+STRIP,width,body-STRIP))
	d.at("Right").position.x=w-RIGHT
	d.at("Right").size.y=body
	d.at("Left").size.y=body
	d.palette.size.y=(body-PALETTE_Y-10.)/PALETTE_SCALE
	d.inspector.size.y=(body-INSPECT_Y-12.)/INSPECT_SCALE
	d.at("Actions").position.x=w-ACTIONS
	d.at("MapStrip").position.x=w-RIGHT-SLAB
	d.at("MapTitle").size.x=width-SLAB-16.
	d.at("Status").position.y=h-FOOT
	d.at("Status").size.x=w
	d.at("Tip").size.x=w-703.
	d.at("Count").position.x=w-378.
	if d.dialog:center_dialog(d)

# A 3:2 tablet has less horizontal space for the map name. Shorten only
# the display name, keeping the dimensions and readiness legible on every edit.
static func caption(d,button:Button,full:String,status:String)->void:
	var mark:="✦ " if d.atlas.dirty() else ""
	var suffix:="  %d×%d · %s"%[d.atlas.shape.x,d.atlas.shape.y,status]
	var face:=button.get_theme_font("font")
	var budget:=maxf(1.,button.size.x - button.get_theme_stylebox("normal").get_minimum_size().x - 10.)
	var raw:=mark+full+suffix
	var px:=maxi(16,d._fit_size(raw,face,18,budget))
	if face.get_string_size(raw,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>budget:
		var shortest:=mark+"…"+suffix
		px=d._fit_size(shortest,face,px,budget)
		var count:=mini(72,full.length())
		while count>0:
			count-=1
			raw=mark+full.left(count)+"…"+suffix
			if face.get_string_size(raw,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x<=budget:break
	button.add_theme_font_size_override("font_size",px)
	button.text=raw

static func background(d)->void:
	var panel:Control=d.desk
	var w:=panel.size.x
	var h:=panel.size.y
	# Extend the ink backing behind camera cutouts and gesture bars. Keep all
	# interactive controls and their hit tests inside the fitted workspace.
	panel.draw_rect(Rect2(-panel.position/panel.scale,d.size/panel.scale).grow(2.),d.DARK)
	panel.draw_rect(Rect2(Vector2.ZERO,panel.size),d.DEEP)
	Ink.wash(panel,Rect2(0,0,w,HEAD),Color("10282c"),Color("102227"),1.)
	panel.draw_rect(Rect2(LEFT,HEAD,w-LEFT-RIGHT,STRIP),Color("1b393b"))
	panel.draw_rect(Rect2(0,h-FOOT,w,FOOT),d.DARK)
	for x in [LEFT,w-RIGHT]:
		panel.draw_line(Vector2(x,HEAD),Vector2(x,h-FOOT),d.EDGE)
	for y in [HEAD,h-FOOT]:
		panel.draw_line(Vector2(0,y),Vector2(w,y),Color("a18959"))
	Ink.wash(panel,Rect2(18,17,38,38),Color("a04230"),Color("803629"),3.)
	Ink.outline(panel,Rect2(20,19,34,34),Color("e8bb80"),2.)
	Ink.type_in(panel,"圖",Rect2(18,16,38,38),25,Color("ffe9bc"),1)
	Ink.hills(panel,Rect2(w-RIGHT+9.,h-FOOT-102.,RIGHT-18.,103.),Color("6290861a"),Color.TRANSPARENT)

static func _header(d)->void:
	var p:Control=d.desk
	d.label(p,"","地图编辑器",Rect2(68,6,166,60),24,d.GOLD,1)
	d.button(p,"New","新建",Rect2(238,10,82,52),d.map_form.bind(true),"flat",19)
	d.button(p,"Open","打开",Rect2(326,10,82,52),d.open_form,"flat",19)
	d.button(p,"Save","保存",Rect2(414,10,90,52),d.save.bind(false),"jade",20)
	d.button(p,"Copy","另存副本",Rect2(510,10,110,52),d.save.bind(true),"plain",18)
	d.button(p,"Text","导入导出",Rect2(626,10,122,52),d.text_form,"plain",18)
	Ink.panel(p,Rect2(763,20,1,32),d.EDGE)
	d.button(p,"Undo","撤销",Rect2(782,10,90,52),d.history.bind(false),"normal",18)
	d.button(p,"Redo","重做",Rect2(878,10,90,52),d.history.bind(true),"normal",18)
	var end:Control=d.panel(p,Rect2(p.size.x-ACTIONS,0,ACTIONS,HEAD),"Actions")
	d.button(end,"Orders","关卡设置",Rect2(0,10,140,52),d.edit_orders.bind("general"),"gold",19)
	d.button(end,"Roster","单位与技能",Rect2(148,10,161,52),d.edit_roster.bind(""),"jade",19)
	d.button(end,"Play",d.words("试玩  F5").trim_suffix("  F5"),Rect2(320,10,118,52),d.play,"red",21)
	d.button(end,"Leave","返回",Rect2(448,10,112,52),d.leave,"plain",19)
	var title:Button=d.button(p,"MapTitle","",Rect2(LEFT+8.,HEAD+5.,240,52),d.map_form.bind(false),"flat",18)
	title.alignment=HORIZONTAL_ALIGNMENT_LEFT
	var strip:Control=d.panel(p,Rect2(p.size.x-RIGHT-SLAB,HEAD,SLAB,STRIP),"MapStrip")
	d.button(strip,"Pan",Words.get_text("pan"),Rect2(0,7,94,48),d.toggle_pan,"plain",18)
	d.button(strip,"Barriers","阻挡",Rect2(100,7,79,48),d._toggle.bind("barriers"),"plain",17)
	d.button(strip,"Names","标记",Rect2(185,7,79,48),d._toggle.bind("show_names"),"plain",17)
	d.button(strip,"Lines","网格",Rect2(270,7,79,48),d._toggle.bind("lines"),"plain",17)
	d.button(strip,"Minus","−",Rect2(362,7,53,48),d._zoom.bind(.8),"normal",26)
	d.label(strip,"Zoom","",Rect2(415,7,76,48),17,d.PAPER,2,HORIZONTAL_ALIGNMENT_CENTER)
	d.button(strip,"Plus","+",Rect2(491,7,53,48),d._zoom.bind(1.25),"normal",26)
	d.button(strip,"Fit","全图",Rect2(550,7,84,48),d._fit,"gold",17)

static func _tools(d)->void:
	var left:Control=d.panel(d.desk,Rect2(0,HEAD,LEFT,786),"Left")
	d._toolbox=d.panel(left,Rect2(12,10,292,160),"Toolbox")
	var keys:Array=d.TOOLS.keys()
	for i in keys.size():
		var id:String=keys[i]
		d.button(d._toolbox,"Tool_"+id,d.TOOLS[id],Rect2((i%3)*99.,floori(i/3.)*54.,94,48),
			d._select_tool.bind(id),"plain",19)
	d.palette=d.panel(left,Rect2(14,PALETTE_Y,232,480),"Palette")
	d.palette.scale=Vector2.ONE*PALETTE_SCALE

static func _sidebar(d)->void:
	var host:Control=d.panel(d.desk,Rect2(d.desk.size.x-RIGHT,HEAD,RIGHT,786),"Right")
	var mini:Control=d.panel(host,Rect2(14,12,286,158),"Overview",true)
	d.board.link(mini)
	d.button(host,"Resize","地图尺寸与风貌",Rect2(14,181,286,46),d.map_form.bind(false),"plain",18)
	for i in d.TABS.size():
		d.button(host,"Tab_"+d.TABS[i],d.CAPTIONS[i],Rect2(14.+(i%2)*146.,243.+floori(i/2.)*52.,140,46),
			d.edit_orders.bind(d.TABS[i]),"normal",18)
	d.inspector=d.panel(host,Rect2(13,INSPECT_Y,236,321),"Inspector")
	d.inspector.scale=Vector2.ONE*INSPECT_SCALE

static func _status(d)->void:
	var line:Control=d.panel(d.desk,Rect2(0,d.desk.size.y-FOOT,d.desk.size.x,FOOT),"Status")
	d.label(line,"Cell","",Rect2(14,0,294,FOOT),17,d.GOLD)
	d.label(line,"Tip","",Rect2(LEFT+8,0,700,FOOT),17,d.MUTED)
	d.label(line,"Count","",Rect2(d.desk.size.x-378.,0,358,FOOT),17,d.MUTED,2,HORIZONTAL_ALIGNMENT_RIGHT)

static func page(view:Control,direction:int)->void:
	# Keep a tap target for dense lists even on devices where a drag starts
	# as selection. Scrolling never opens a row or replaces the current field.
	if not is_instance_valid(view):return
	if view is ScrollContainer:
		view.scroll_vertical+=direction*maxi(1,roundi(view.size.y*.85))
		return
	for child in view.get_children(true):
		if child is VScrollBar:
			child.value+=direction*maxf(1.,child.page*.85)
			return

static func guide(d,key:String)->String:
	if d.board.touch_pan:return Words.get_text("moving")
	if key in ["select","terrain","erase","deploy"]:return Words.get_text(key)
	return d.words(d.GUIDE[key])

static func selection(d)->void:
	var p:Control=d.palette
	d.title(p,"操作",0,0,p.size.x)
	var tips:=[["浏览地图","zoom"],["切换工具","one"],["选取物件","select"],["兵马与技能","open"]]
	for i in tips.size():
		var y:=40.+i*98.
		d.label(p,"",tips[i][0],Rect2(0,y,228,23),16,d.JADE)
		var b:Label=d.label(p,"",Words.get_text(tips[i][1]),Rect2(0,y+24,230,72),15,d.MUTED,2,HORIZONTAL_ALIGNMENT_LEFT,true)
		b.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	d.button(p,"SelectUnits","编辑单位与技能",Rect2(0,438,232,39),d.edit_roster.bind(""),"jade")
