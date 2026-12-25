extends "res://chronicle/studio/desk_ui.gd"
## 关卡工作区。数据层不依赖 UI，切到实际战局时仅保留数据、工具和视图状态。
signal action(which:String,request:Dictionary)
const FAMILIES:=["天罡","地煞","英雄·大将","兵卒","建筑","本关修改","资源"]
const TOOLS:={"select":"选取","terrain":"地形","erase":"擦除","deploy":"布兵","reinforce":"增援","decor":"景物","gate":"出兵口","target":"目标","camera_start":"镜头"}
const GUIDE:={
	"select":"单击选中，拖动移位。反复点击带金色菱形的格子，可逐个选取同格物件。双击单位打开编辑。",
	"terrain":"拖画地形，按住 Alt 点击取样。右键拖动地图，滚轮围绕指针缩放。",
	"erase":"单击移除最上层物件。无物件时恢复该格的底色。按 Ctrl+Z 撤销。",
	"deploy":"点击地图放置开场兵马。双击列表条目可以调整本关的单位和技能。",
	"reinforce":"点选地图，决定本波到场时的增援位置。红色为官军，青色为梁山。",
	"decor":"点击放置景物。景物只影响外观，水上通道要在地形中铺设栈桥。",
	"gate":"填写出兵口名并点击地图。选择同名出兵口可以重新定位。出兵组从这里进场。",
	"target":"各波兵马向这格进攻。没有指定目标时优先寻找代号 hall，然后使用开局镜头位置。",
	"camera_start":"点击指定开局镜头中心。移除标记后，镜头默认对准地图中心。"}
const VALUES:=["tool","brush","tile","radius","unit_key","camp","wave","prop","scale_px","angle","prop_caption","prop_group","prop_query","prop_page","gate"]
const TABS:=["general","intro","waves","rules"]
const CAPTIONS:=["关卡参数","开场对话","波次与增援","胜负规则"]
var ready_editor:=false
var return_to:={}
var examples:=[]
var family:="兵卒"
var query:=""
var _toolbox:Control
var _library:Control
var _form_error:Label
var _back_wave:=-1
var _warning_end:=0
var _unit_rows:=[]
var _chosen_row:={}
var _release:=false
var _list_y:=0
var _defaults:={}
var _view:={}
var _decor_picker:=preload("res://chronicle/studio/decor_picker80.gd").new()

func _ready()->void:
	auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	desk=panel(self,Rect2(0,0,1600,900),"Workspace")
	desk.draw.connect(_background)
	resized.connect(_layout)
	set_process(false)

func _blank_map()->Dictionary:
	var data:=Atlas.blank()
	if Touch.enabled():data.title=TouchWords.get_text("untitled")
	return data

func setup(request:Dictionary)->void:
	return_to=request.get("return_to",{"page":"scenario"}).duplicate(true)
	examples=request.get("examples",[])
	var warning:=str(request.get("warning",""))
	var back:Dictionary=request.get("bookmark",{})
	if back.get("atlas") is Atlas:
		atlas=back.atlas
		_defaults=back.tools
		_view=back.view
		family=back.family
		query=back.query
		_list_y=back.scroll
	else:
		atlas=Atlas.new()
		var source:Dictionary=request.get("data",{})
		if source.is_empty():source=_blank_map()
		if not atlas.open(source,request.get("file",""),request.get("stamp","")):
			warning=atlas.issue
			atlas.open(_blank_map())
	catalogue=Book.new()
	catalogue.setup(atlas.cfg)
	ready_editor=true
	_layout()
	if warning!="":notice(warning,true)
	elif request.get("roster",false):edit_roster("")
	elif request.get("new",false):map_form(true)

func release()->void:
	if _release:return
	_release=true
	ready_editor=false
	if board:board.finish()
	if is_instance_valid(modal):_close_modal()
	set_process(false)
	set_process_input(false)

func report_error(text:String)->void:
	notice(text,true)

func _capture_tools()->Dictionary:
	var info:={}
	for k in VALUES:info[k]=board.get(k)
	if Touch.enabled():info.touch_pan=board.touch_pan
	return info

func bookmark()->Dictionary:
	board.finish()
	return {"atlas":atlas,"view":board.export_view(),"tools":_capture_tools(),"family":family,
		"query":query,"scroll":at("Units").scroll_vertical if at("Units") else 0}

func _layout()->void:
	if not ready_editor:return
	if Touch.enabled():
		Slate.layout(self)
		return
	var k:=minf(1.,minf(size.x/1600.,size.y/900.))
	if k<=0:return
	desk.size=Vector2(maxf(1600.,size.x/k),maxf(900.,size.y/k)).round()
	desk.scale=Vector2.ONE*k
	desk.position=((size-desk.size*k)*.5).round()
	desk.queue_redraw()
	if board:
		Ink.at(board,Rect2(LEFT,HEAD+45.,desk.size.x-LEFT-RIGHT,desk.size.y-HEAD-FOOT-45.))
		at("Right").position.x=desk.size.x-RIGHT
		at("Actions").position.x=desk.size.x-525.
		at("MapStrip").position.x=desk.size.x-RIGHT-469.
		at("Status").position.y=desk.size.y-FOOT
		at("Status").size.x=desk.size.x
		at("MapTitle").size.x=desk.size.x-LEFT-RIGHT-507.
		at("Tip").size.x=desk.size.x-640.
		at("Count").position.x=desk.size.x-369.
		if dialog:sheet.position=((desk.size-sheet.size)*.5).round()
		return
	_header()
	var left:=panel(desk,Rect2(0,HEAD,LEFT,desk.size.y-HEAD-FOOT),"Left")
	_tools(left)
	_mount_chart()
	Ink.at(board,Rect2(LEFT,HEAD+45.,desk.size.x-LEFT-RIGHT,desk.size.y-HEAD-FOOT-45.))
	_sidebar()
	_statusbar()
	_bind_chart()

func _mount_chart()->void:
	board=Chart.new()
	board.tr_auto=words("自动")
	_name(board,"Chart")
	desk.add_child(board)
	for key in _defaults:
		if key in VALUES:board.set(key,_defaults[key])

func _bind_chart()->void:
	board.modified.connect(_modified)
	board.examined.connect(_inspected)
	board.inspect_unit.connect(edit_roster)
	board.pointed.connect(_cursor)
	board.sampled.connect(_sample)
	board.failed.connect(func(reason:String):notice(reason,true))
	board.viewport_changed.connect(_scale_readout)
	board.load_map(atlas,_view)
	_select_tool(board.tool)
	if Touch.enabled() and _defaults.get("touch_pan",false):toggle_pan()
	_modified()
	board.grab_focus()

func _background()->void:
	if Touch.enabled():
		Slate.background(self)
		return
	var w:=desk.size.x
	var h:=desk.size.y
	desk.draw_rect(Rect2(Vector2.ZERO,desk.size),DEEP)
	Ink.wash(desk,Rect2(0,0,w,HEAD),Color("10282c"),Color("102227"),1.)
	desk.draw_rect(Rect2(LEFT,HEAD,w-LEFT-RIGHT,45.),Color("1b393b"))
	desk.draw_rect(Rect2(0,h-FOOT,w,FOOT),DARK)
	for x in [LEFT,w-RIGHT]:
		desk.draw_line(Vector2(x,HEAD),Vector2(x,h-FOOT),EDGE,1.)
	for y in [HEAD,h-FOOT]:
		desk.draw_line(Vector2(0,y),Vector2(w,y),Color("a18959"),1.)
	Ink.wash(desk,Rect2(20.,13.,32.,32.),Color("a04230"),Color("803629"),3.)
	Ink.outline(desk,Rect2(22,15,28,28),Color("e8bb80"),2.)
	Ink.type_in(desk,"圖",Rect2(20.,12.,32.,32.),22,Color("ffe9bc"),1)
	Ink.hills(desk,Rect2(w-RIGHT+9.,h-FOOT-102.,RIGHT-18.,103.),Color("6290861a"),Color.TRANSPARENT)

func _header()->void:
	label(desk,"","地图编辑器",Rect2(63,4,184,49),25,GOLD,1)
	button(desk,"New","新建",Rect2(251,12,67,34),map_form.bind(true),"flat",16,"新建关卡   Ctrl+N")
	button(desk,"Open","打开",Rect2(322,12,67,34),open_form,"flat",16,"打开本机关卡或示例   Ctrl+O")
	button(desk,"Save","保存",Rect2(393,12,71,34),save.bind(false),"normal",16,"保存至本地   Ctrl+S")
	button(desk,"Copy","另存副本",Rect2(470,12,100,34),save.bind(true),"plain",16,"保留当前文件   Ctrl+Shift+S")
	button(desk,"Text","导入导出",Rect2(576,12,104,34),text_form,"flat",16,"粘贴或复制关卡 JSON")
	Ink.panel(desk,Rect2(700,17,1,24),EDGE)
	button(desk,"Undo","撤销",Rect2(716,12,73,34),history.bind(false),"plain",16,"Ctrl+Z")
	button(desk,"Redo","重做",Rect2(795,12,73,34),history.bind(true),"plain",16,"Ctrl+Y")
	var end:=panel(desk,Rect2(desk.size.x-525.,0,525,HEAD),"Actions")
	button(end,"Orders","关卡设置",Rect2(0,12,111,34),edit_orders.bind("general"),"gold")
	button(end,"Roster","单位与技能",Rect2(119,12,125,34),edit_roster.bind(""),"jade",16,"编辑本关单位与技能   F6")
	button(end,"Play","试玩  F5",Rect2(261,11,115,36),play,"red",17,"在三维战场试玩，按 F5 返回这里")
	button(end,"Leave","返回  Esc",Rect2(389,12,118,34),leave,"flat")
	var title_btn:=button(desk,"MapTitle","",Rect2(LEFT+12.,HEAD+6.,desk.size.x-LEFT-RIGHT-507.,33),map_form.bind(false),"flat",17,"地图名称、尺寸与风貌")
	title_btn.alignment=HORIZONTAL_ALIGNMENT_LEFT
	var strip:=panel(desk,Rect2(desk.size.x-RIGHT-469.,HEAD,469.,45.),"MapStrip")
	button(strip,"Barriers","阻挡",Rect2(0,7,59,30),_toggle.bind("barriers"),"plain",15,"标出不可通行的地形")
	button(strip,"Names","标记",Rect2(64,7,59,30),_toggle.bind("show_names"),"plain",15,"显示英雄、建筑和出兵口名称")
	button(strip,"Lines","网格",Rect2(128,7,59,30),_toggle.bind("lines"),"plain",15,"显示网格   G")
	button(strip,"Minus","−",Rect2(203,7,33,30),_zoom.bind(.8),"normal",20)
	label(strip,"Zoom","",Rect2(236,7,77,30),15,PAPER,2,HORIZONTAL_ALIGNMENT_CENTER)
	button(strip,"Plus","+",Rect2(313,7,33,30),_zoom.bind(1.25),"normal",20)
	button(strip,"Fit","全图",Rect2(357,7,99,30),_fit,"plain",15,"居中显示整张地图   Home")

func _tools(left:Control)->void:
	title(left,"绘图工具",17,11,LEFT-34)
	_toolbox=panel(left,Rect2(17,49,LEFT-34.,147),"Toolbox")
	var keys:=TOOLS.keys()
	var hints:=["V","B","E","U","R","D","G","T","C"]
	for i in keys.size():
		var id:String=keys[i]
		var cap:String=TOOLS[id]
		var hint:=words(GUIDE[id])
		if id!="gate":hint+="    "+str(hints[i])
		button(_toolbox,"Tool_"+id,cap,Rect2((i%3)*79.,floori(i/3.)*43.,74.,37.),_select_tool.bind(id),"plain",16,hint)
	palette=panel(left,Rect2(17,189,LEFT-34.,left.size.y-197.),"Palette")

func _sidebar()->void:
	var host:=panel(desk,Rect2(desk.size.x-RIGHT,HEAD,RIGHT,desk.size.y-HEAD-FOOT),"Right")
	title(host,"全图",17,11,RIGHT-34.)
	var mini:=panel(host,Rect2(17,47,RIGHT-34.,180.),"Overview",true)
	board.link(mini)
	button(host,"Resize","地图尺寸与风貌",Rect2(17,234,RIGHT-34.,32),map_form.bind(false),"plain",16)
	title(host,"关卡规则",17,283,RIGHT-34.)
	for i in TABS.size():
		button(host,"Tab_"+TABS[i],CAPTIONS[i],Rect2(17.+(i%2)*121.,321.+floori(i/2.)*39.,115,33),edit_orders.bind(TABS[i]),"normal",16)
	inspector=panel(host,Rect2(17,412,RIGHT-34.,host.size.y-421.),"Inspector")

func _statusbar()->void:
	var line:=panel(desk,Rect2(0,desk.size.y-FOOT,desk.size.x,FOOT),"Status")
	label(line,"Cell","",Rect2(17,0,246,FOOT),15,GOLD)
	label(line,"Tip","",Rect2(LEFT+11,0,desk.size.x-640,FOOT),15,MUTED)
	label(line,"Count","",Rect2(desk.size.x-369,0,350,FOOT),15,MUTED,2,HORIZONTAL_ALIGNMENT_RIGHT)

func _scale_readout()->void:
	at("Zoom").text=str(roundi(board.pixels/maxf(1.,board.fit_pixels())*100.))+"%"
	chosen("Barriers",board.barriers)
	chosen("Names",board.show_names)
	chosen("Lines",board.lines)

func _toggle(key:String)->void:
	board.set(key,not board.get(key))
	if key=="barriers":board.refresh()
	else:board.update_view()

func toggle_pan()->void:
	board.finish()
	board.touch_pan=not board.touch_pan
	chosen("Pan",board.touch_pan)
	board.overlay.queue_redraw()
	_warning_end=0
	_tip()

func _zoom(amount:float)->void:
	board.zoom(amount,board.size*.5)

func _fit()->void:
	board.fit()

func _cursor(p:Vector2i)->void:
	var tile:=atlas.terrain(p)
	if tile<0:
		at("Cell").text="%d × %d   ·   %s"%[atlas.shape.x,atlas.shape.y,words(Atlas.THEMES.get(atlas.cfg.map.theme,atlas.cfg.map.theme))]
		_tip()
		return
	var passable:bool=not GameMap.INFO[tile].solid
	at("Cell").text="%3d , %3d    %s   %s"%[p.x,p.y,words(Atlas.TILE_NAMES[tile]),words("可通行" if passable else "阻挡")]
	var pile:Array=board._stacks.get(p,[])
	if not pile.is_empty():
		var names:=PackedStringArray()
		for i in mini(pile.size(),6):
			var m:Dictionary=pile[pile.size()-i-1]
			names.append(_name_of(m))
		_tip("  ·  ".join(names)+(words("   同格 %d 项，重复点击切换")%pile.size() if pile.size()>1 else ""))
	else:_tip()

func _tip(text:="")->void:
	if _warning_end>Time.get_ticks_msec():return
	if text=="" or board.touch_pan:
		text=Slate.guide(self,board.tool) if Touch.enabled() else words(GUIDE[board.tool])
	at("Tip").text=text
	at("Tip").add_theme_color_override("font_color",MUTED)

func notice(text:String,bad:=false)->void:
	if not ready_editor:return
	at("Tip").text=words(text)
	at("Tip").tooltip_text=words(text)
	at("Tip").add_theme_color_override("font_color",ALERT if bad else JADE)
	_warning_end=Time.get_ticks_msec()+(6500 if bad else 2800)
	set_process(true)

func _process(_dt:float)->void:
	if _warning_end<=Time.get_ticks_msec():
		at("Tip").tooltip_text=""
		_cursor(board.hover)
		set_process(false)

func _title_text()->void:
	var name_text:String=str(atlas.cfg.get("title","")).strip_edges()
	if name_text.is_empty():name_text=words("未命名关卡")
	var status:String=words(atlas.readiness())
	var current_name:Button=at("MapTitle")
	if Touch.enabled():
		Slate.caption(self,current_name,name_text,status)
	else:
		current_name.text=("✦  " if atlas.dirty() else "")+name_text+"     %d × %d    ·    %s"%[atlas.shape.x,atlas.shape.y,status]
	current_name.tooltip_text=(atlas.file if atlas.file!="" else words("保存到新的本地文件"))+("  ·  "+words("未保存修改") if atlas.dirty() else "")+"\n"+words("点击调整名称、尺寸和风貌")
	var n:int=atlas.cfg.deploy.size()
	var count:int=atlas.cfg.waves.size()
	var extra:=0
	for wave in atlas.cfg.waves:extra+=Atlas._reinforcements(wave).size()
	at("Count").text=words("开场 %d    增援 %d    波次 %d    景物 %d")%[n,extra,count,atlas.cfg.decor.size()]
	at("Undo").disabled=atlas.undo.is_empty()
	at("Redo").disabled=atlas.redo.is_empty()
	at("Undo").tooltip_text=(words("撤销") if Touch.enabled() else DesktopHost.hint("Ctrl+Z"))+("    "+words(atlas.undo.back()[1]) if atlas.undo else "")
	at("Redo").tooltip_text=(words("重做") if Touch.enabled() else DesktopHost.hint("Ctrl+Y"))+("    "+words(atlas.redo.back()[1]) if atlas.redo else "")

func _modified()->void:
	_title_text()
	_cursor(board.hover)
	_inspected(board.selected)
	if board.tool=="gate":_gate_list()

func _reload()->void:
	catalogue.setup(atlas.cfg)
	if not catalogue.exists("units",board.unit_key):board.unit_key="liang_dao"
	board.wave=clampi(board.wave,0,maxi(0,atlas.cfg.waves.size()-1))
	board.refresh()
	_select_tool(board.tool)
	_modified()

func history(forward:bool)->void:
	board.finish()
	var before:=atlas.shape
	var name_text:=atlas.step(forward)
	if name_text=="":return
	_reload()
	if before!=atlas.shape:board.fit()
	notice(words("重做" if forward else "撤销")+"  "+words(name_text))

func _sample(value:int)->void:
	board.tile=value
	if board.brush=="sample":board.brush="pen"
	_select_tool("terrain")
	notice(words("已取样")+"   "+words(Atlas.TILE_NAMES[value]))

func _select_tool(key:String)->void:
	board.finish()
	if board.tool!=key and _warning_end>0:
		_warning_end=0
		at("Tip").tooltip_text=""
		set_process(false)
	board.tool=key
	if Touch.enabled():
		board.touch_pan=false
		chosen("Pan",false)
	for item in TOOLS:chosen("Tool_"+item,item==key)
	clear(palette)
	board.mouse_default_cursor_shape=Control.CURSOR_ARROW if key=="select" else Control.CURSOR_CROSS
	match key:
		"select":
			if Touch.enabled():
				Slate.selection(self)
				board.overlay.queue_redraw()
				_tip()
				return
			title(palette,"操作",0,0,palette.size.x)
			var tips:=[["切换工具","V  选取    B  地形    E  擦除"],["浏览地图","右键拖动平移，滚轮缩放"],["选取物件","单击选取，拖动换位。反复点击带金菱的格可切换同格物件。"],["兵马与技能","双击地图上的单位可编辑其本关属性。"],["地形","按住 Alt 取样，G 切换网格。"]]
			var y:=43.
			for pair in tips:
				label(palette,"",pair[0],Rect2(0,y,220,23),16,JADE)
				label(palette,"",pair[1],Rect2(0,y+24.,230,68),15,MUTED,2,HORIZONTAL_ALIGNMENT_LEFT,true).vertical_alignment=VERTICAL_ALIGNMENT_TOP
				y+=96. if pair[0] in ["选取物件","兵马与技能"] else 84.
			button(palette,"SelectUnits","编辑单位与技能",Rect2(0,500,232,35),edit_roster.bind(""),"jade")
		"terrain":_terrain_tools()
		"deploy","reinforce":_unit_tools()
		"decor":_decor_tools()
		"gate":_gate_tools()
		_:
			title(palette,TOOLS[key],0,0,palette.size.x)
			var tip:=label(palette,"",Slate.guide(self,key) if Touch.enabled() else GUIDE[key],Rect2(0,39,230,148),16,MUTED,2,HORIZONTAL_ALIGNMENT_LEFT,true)
			tip.vertical_alignment=VERTICAL_ALIGNMENT_TOP
			if key!="erase" and atlas.cfg.has(key):
				button(palette,"GoMarker","定位当前标记",Rect2(0,179,230,34),_go_kind.bind(key,""),"jade")
	board.overlay.queue_redraw()
	_tip()

func _terrain_tools()->void:
	var touch:=Touch.enabled()
	if not touch:title(palette,"画笔",0,0,232.)
	for i in 3:
		var key:String=["pen","rect","fill"][i]
		button(palette,"Mode_"+key,["画笔","矩形","填充"][i],Rect2(i*79.,0,74,40) if touch else Rect2(i*79.,37,74,33),_brush.bind(key),"plain")
		chosen("Mode_"+key,board.brush==key)
	for i in 4:
		var key:="Radius"+str(i)
		var dim:=i*2+1
		button(palette,key,"%d×%d"%[dim,dim],Rect2(i*59.,47,55,36) if touch else Rect2(i*59.,77,55,30),_width.bind(i),"plain",15)
		chosen(key,i==board.radius and board.brush=="pen")
	title(palette,"地形",0,92 if touch else 125,232.)
	for i in Atlas.TILE_NAMES.size():
		var code:="Tile"+str(i)
		var row:=floori(i/2.)
		var r:=Rect2((i%2)*119.,(126. if touch else 162.)+row*40.,113.,36. if touch else 35.)
		var info:Dictionary=GameMap.INFO[i]
		var note:=words("不可通行") if info.solid else words("移速   梁山 %d%%   官军 %d%%")%[roundi(info.sl*100.),roundi(info.sg*100.)]
		var btn:=button(palette,code,Atlas.TILE_NAMES[i],r,_paint.bind(i),"plain",16,note)
		for state in ["normal","hover","pressed","disabled","focus"]:
			btn.get_theme_stylebox(state).content_margin_left=36.
		Ink.panel(btn,Rect2(8,8,23,19),Chart.SWATCH[i],Color("e4dab777"),1)
		chosen(code,i==board.tile)
	if touch:
		button(palette,"Mode_sample",TouchWords.get_text("sample"),Rect2(119,406,113,36),_brush.bind("sample"),"gold")
		chosen("Mode_sample",board.brush=="sample","gold")
	paint_info()

func paint_info()->void:
	var meta:Dictionary=GameMap.INFO[board.tile]
	var note:=words("不可通行") if meta.solid else words("梁山 %d%%    官军 %d%%")%[roundi(meta.sl*100.),roundi(meta.sg*100.)]
	if not at("PaintInfo"):label(palette,"PaintInfo","",Rect2(0,446 if Touch.enabled() else 489,232,35),15,JADE)
	var info:=at("PaintInfo") as Label
	info.text=words(Atlas.TILE_NAMES[board.tile])+"    "+note
	info.add_theme_font_size_override("font_size",_fit_size(info.text,Ink.face(2),15,230.))

func _brush(key:String)->void:
	if board.touch_pan:toggle_pan()
	board.brush=key
	if Touch.enabled():chosen("Mode_sample",key=="sample","gold")
	for kind in ["pen","rect","fill"]:chosen("Mode_"+kind,kind==key)
	for i in 4:chosen("Radius"+str(i),key=="pen" and board.radius==i)
	board.overlay.queue_redraw()

func _width(i:int)->void:
	board.radius=i
	_brush("pen")

func _paint(i:int)->void:
	if board.touch_pan:toggle_pan()
	if board.brush=="sample":_brush("pen")
	board.tile=i
	for k in Atlas.TILE_NAMES.size():chosen("Tile"+str(k),k==i)
	paint_info()

func _decor_tools()->void:
	_decor_picker.build(self)

func _prop(key:String)->void:
	_decor_picker.pick(key)

func _gate_tools()->void:
	title(palette,"出兵口",0,0,232.)
	var edit:=text_field(palette,"GateName",board.gate,"名称，如 东门",Rect2(0,39,232,34))
	edit.text_changed.connect(func(v:String):board.gate=v.strip_edges())
	edit.text_submitted.connect(func(_v:String):board.grab_focus())
	for i in 6:
		var key:String=["E","S","W","N","E2","S2"][i]
		button(palette,"Gate_"+key,key,Rect2((i%3)*79.,81.+floori(i/3.)*37.,74,32),_gate.bind(key),"plain",16)
	label(palette,"","选择名称后点地图定位。同名出兵口随新位置移动。",Rect2(0,159,230,69),15,MUTED,2,HORIZONTAL_ALIGNMENT_LEFT,true)
	title(palette,"本关出兵口",0,236,232.)
	panel(palette,Rect2(0,274,232,palette.size.y-282. if Touch.enabled() else 315.),"GateHolder")
	_gate_list()

func _gate(key:String)->void:
	board.gate=key
	at("GateName").text=key
	if atlas.cfg.gates.has(key):_go_kind("gate",key)
	else:board.grab_focus()

func _gate_list()->void:
	var holder:=at("GateHolder")
	if not holder:return
	clear(holder)
	var keys:Array=atlas.cfg.gates.keys()
	for key in atlas.required_gates():
		if key not in keys:keys.append(key)
	var body:=scroll(holder,"GateList",Rect2(Vector2.ZERO,holder.size),keys.size()*35.)
	for i in keys.size():
		var key:String=keys[i]
		var hint:=words("待放置")
		if atlas.cfg.gates.has(key):
			var pos:=Atlas.coords(atlas.cfg.gates[key])
			hint="%d , %d"%[pos.x,pos.y]
		var btn:=button(body,"Mouth"+str(i),key+"    "+hint,Rect2(0,35.*i,213,32),_gate.bind(key),"plain",15)
		btn.alignment=HORIZONTAL_ALIGNMENT_LEFT

func _go_kind(kind:String,key:String)->void:
	for item in board.rows:
		if item.kind==kind and item.key==key:
			board.center=Vector2(item.cell)+Vector2(.5,.5)
			board.pixels=maxf(23.,board.pixels)
			board._first=false
			board.selected=item
			board.update_view()
			_inspected(item)
			board.grab_focus()
			return

func _unit_tools()->void:
	var reinforcement:=board.tool=="reinforce"
	title(palette,"增援" if reinforcement else "开场布兵",0,0,232)
	button(palette,"Liang","梁山",Rect2(0,36,112,33),_camp.bind("LIANG"),"jade")
	button(palette,"Guan","官军",Rect2(119,36,112,33),_camp.bind("GUAN"),"red")
	_camp(board.camp)
	var y:=81.
	if reinforcement:
		var list:Array=atlas.cfg.waves
		if list.is_empty():
			label(palette,"","增援需要指定一个到达波次。可以在波次设置中添加。",Rect2(0,y,228,85),16,MUTED,2,HORIZONTAL_ALIGNMENT_LEFT,true)
			button(palette,"CreateWave","设置波次",Rect2(0,y+101.,230,35),edit_orders.bind("waves"),"jade")
			return
		label(palette,"","波次",Rect2(0,y,55,32),15)
		var wave_box:=number(palette,"Wave",board.wave+1,1,list.size(),Rect2(56,y,78,32))
		wave_box.value_changed.connect(func(index:float):board.wave=int(index)-1)
		button(palette,"EditWave","波次设置",Rect2(141,y,90,32),edit_orders.bind("waves"),"plain",15)
		y+=42.
	combo(palette,"Family",FAMILIES,FAMILIES.find(family),Rect2(0,y,231,32),_family)
	var search:=text_field(palette,"Query",query,words("全兵种搜索   Ctrl+F").trim_suffix("   Ctrl+F") if Touch.enabled() else "全兵种搜索   Ctrl+F",Rect2(0,y+41,231,32))
	search.text_changed.connect(_query)
	search.text_submitted.connect(_first_match)
	var space:=minf(484.,palette.size.y) if Touch.enabled() else minf(590.,desk.size.y-HEAD-FOOT-215.)
	_library=panel(palette,Rect2(0,y+85.,232,space-y-133.),"UnitHolder")
	_units()
	var actions:=Rect2(0,space-36.,232.,35.)
	if Touch.enabled():
		button(palette,"UnitsUp","↑",Rect2(0,space-40.,44,39),_page_units.bind(-1),"plain",21)
		button(palette,"UnitsDown","↓",Rect2(188,space-40.,44,39),_page_units.bind(1),"plain",21)
		actions=Rect2(50,space-40.,132,39)
	button(palette,"EditUnit","单位与技能",actions,func():edit_roster(board.unit_key),"jade")
	at("EditUnit").disabled=_resource(board.unit_key)

func _page_units(direction:int)->void:
	Slate.page(at("Units"),direction)

func _camp(key:String)->void:
	board.camp=key
	_style(at("Liang"),"jade" if key=="LIANG" else "plain")
	_style(at("Guan"),"red" if key=="GUAN" else "plain")
	at("Liang").text=StudioPhrases.compact(Localize,"梁山")+("  ●" if key=="LIANG" else "")
	at("Guan").text=StudioPhrases.compact(Localize,"官军")+("  ●" if key=="GUAN" else "")
	board.overlay.queue_redraw()

func _family(index:int)->void:
	family=FAMILIES[index]
	query=""
	at("Query").text=""
	_units()

func _query(text:String)->void:
	query=text
	_units()

func _first_match(_value:String)->void:
	if _unit_rows.is_empty():return
	_pick_unit(_unit_rows.front())
	board.grab_focus()

func _resource(key:String)->bool:
	return catalogue.row("units",key).has("res_kind")

func _unit_caption(key:String)->String:
	var title_text:=catalogue.title("units",key)
	# A tap cannot reveal the PC tooltip with the full identifier. Distinguish
	# captives from their playable namesakes without modifying either record.
	if Touch.enabled() and catalogue.row("units",key).get("captive",false):
		title_text+=" · "+TouchWords.get_text("bound")
	return title_text

func _matches()->Array:
	var all:=catalogue.units.duplicate()
	for key in ["gold_mine","tree"]:
		if catalogue.exists("units",key):all.append(key)
	var result:=[]
	var needle:=query.to_lower().strip_edges()
	for id in all:
		if needle=="":
			if _resource(id):
				if family!="资源":continue
			elif family=="本关修改":
				if not catalogue.edited("units",id):continue
			elif family!=catalogue.group(id):continue
		else:
			var terms:String=str(id)+" "+_unit_caption(id)+" "+str(Bios.STAR.get(id,""))
			if not terms.to_lower().contains(needle):continue
		result.append(id)
	return result

func _units()->void:
	clear(_library)
	_unit_rows=_matches()
	var area:=scroll(_library,"Units",Rect2(Vector2.ZERO,_library.size),_unit_rows.size()*39.)
	var chosen_index:=-1
	for i in _unit_rows.size():
		var key:String=_unit_rows[i]
		var prefix:="  "
		if key in Bios.STAR:prefix="%03d   "%catalogue.rank_of(key)
		elif catalogue.edited("units",key):prefix="  ◆   "
		var name_text:=_unit_caption(key)
		var spec:=catalogue.row("units",key)
		var caption:=name_text
		if not (Touch.enabled() and spec.get("captive",false)) and not catalogue.edited("units",key) and Ink.face(2).get_string_size(prefix+name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>170.:
			caption=StudioPhrases.compact(Localize,str(spec.get("name",key)))
		var note:=words("%s    %s\n生命 %d    攻击 %d")%[name_text,key,int(spec.get("hp",0)),int(spec.get("atk",0))]
		var btn:=button(area,"Pick_"+key,prefix+caption,Rect2(1,39.*i,210,36),_pick_unit.bind(key),"plain",16,note)
		btn.alignment=HORIZONTAL_ALIGNMENT_LEFT
		btn.gui_input.connect(_unit_press.bind(key))
		for style_key in ["normal","pressed","hover","focus","disabled"]:
			btn.get_theme_stylebox(style_key).content_margin_right=36.
		var row_icon:=panel(btn,Rect2(177,3,30,30))
		var source:=catalogue.model(key)
		row_icon.draw.connect(_icon.bind(row_icon,source))
		chosen("Pick_"+key,board.unit_key==key)
		if board.unit_key==key:chosen_index=i
	if _unit_rows.is_empty():
		label(area,"","没有匹配项",Rect2(0,12,210,41),16,MUTED,2,HORIZONTAL_ALIGNMENT_CENTER)
	if _list_y>0:
		at("Units").set_deferred("scroll_vertical",_list_y)
		_list_y=0
	elif query=="" and chosen_index>=0:
		at("Units").set_deferred("scroll_vertical",maxi(0,chosen_index-2)*39)

func _icon(node:Control,key:String)->void:
	var art:=Art.lookup("portraits",key)
	if not art:art=Art.building_texture(key)
	if art:Chart.Disk.disk(node,art,Rect2(Vector2.ZERO,node.size))

func _unit_press(e:InputEvent,key:String)->void:
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed and e.double_click:
		_pick_unit(key)
		if not _resource(key):
			accept_event()
			edit_roster(key)

func _pick_unit(key:String)->void:
	board.unit_key=key
	for id in _unit_rows:chosen("Pick_"+id,id==key)
	if at("EditUnit"):at("EditUnit").disabled=_resource(key)
	if key=="guan_zhanchuan" or atlas.cfg.get("sprite_alias",{}).get(key,"")=="guan_zhanchuan":
		notice("此战船在自定义关卡中走陆路。放在水上会移至附近可通行格。")
	else:
		notice(words("已选")+"   "+_unit_caption(key)+"    "+words("点击地图放置"))

func _name_of(m:Dictionary)->String:
	match m.kind:
		"deploy","reinforce":
			var side:=words("梁山" if m.faction=="LIANG" else "官军")
			var title_text:=_unit_caption(m.key)
			if _resource(m.key):return title_text
			return ("%s  ·  "%side)+title_text+(words("    第 %d 波")%(m.wave+1) if m.kind=="reinforce" else "")
		"decor":return words(Atlas.PROPS.get(m.key,m.key))
		"gate":return words("出兵口")+"  "+str(m.key)
	return words(Atlas.KINDS.get(m.kind,""))

func _inspected(m:Dictionary)->void:
	clear(inspector)
	title(inspector,"已选物件" if m else "选取详情",0,0,236.)
	if m.is_empty():
		var hint:=label(inspector,"","选择地图上的单位、景物或标记，查看并修改其属性。",Rect2(0,40,233,78),16,MUTED,2,HORIZONTAL_ALIGNMENT_LEFT,true)
		hint.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		legend()
		return
	var p:Vector2i=m.cell
	var pile:Array=board._stacks.get(p,[])
	label(inspector,"PickedTitle",_name_of(m),Rect2(0,38,235,31),18,PAPER)
	label(inspector,"Position","%s     %d , %d"%[words(Atlas.KINDS[m.kind]),p.x,p.y],Rect2(0,74,150,26),15,MUTED)
	if pile.size()>1:
		button(inspector,"NextAt",words("切换  %d")%pile.size(),Rect2(153,72,82,30),board.choose.bind(p,true),"gold",15,"轮换选择同一格中的物件")
	var y:=116.
	match m.kind:
		"deploy","reinforce":
			if not _resource(m.key):
				var ref:=text_field(inspector,"Ref",m.ref,"胜负标记，如 hall",Rect2(0,y,235,33))
				var side:=combo(inspector,"Faction",["梁山","官军"],0 if m.faction=="LIANG" else 1,Rect2(0,y+43,113,33))
				var confirm:=func():_edit_item(m,atlas.update_unit(m,ref.text.strip_edges(),"LIANG" if side.selected==0 else "GUAN"))
				ref.text_submitted.connect(func(_v:String):confirm.call())
				button(inspector,"SetUnit","应用修改",Rect2(120,y+43,115,33),confirm,"jade")
				button(inspector,"SetSpec","编辑单位与技能",Rect2(0,y+86.,235,34),edit_roster.bind(m.key),"gold")
				y+=135.
			else:
				label(inspector,"","可由小喽啰采集",Rect2(0,y,232,36),16,JADE)
				y+=53.
		"gate":
			var field:=text_field(inspector,"SetGateName",m.key,"名称",Rect2(0,y,235,33))
			button(inspector,"RenameGate","改名并同步各波",Rect2(0,y+43.,235,34),func():_edit_item(m,atlas.rename_gate(m,field.text.strip_edges())),"jade")
			y+=95.
		"decor":
			y=_decor_picker.inspect(self,m,y)
	button(inspector,"Delete",words("移除  Del").trim_suffix("  Del") if Touch.enabled() else "移除  Del",Rect2(0,y,235,33),erase_selected,"plain")

func legend()->void:
	for i in 3:
		var line:=panel(inspector,Rect2(0,139+i*36,235,30))
		var col:Color=[Chart.FRIEND,Chart.ENEMY,Chart.JASPER][i]
		line.draw.connect(_legend_dot.bind(line,col,i))
		label(line,"",["梁山","官军","同格多项"][i],Rect2(29,0,180,30),15,PAPER)
	label(inspector,"",TouchWords.get_text("open") if Touch.enabled() else "双击单位编辑，Delete 移除。",Rect2(0,251 if Touch.enabled() else 266,236,69 if Touch.enabled() else 50),15,MUTED,2,HORIZONTAL_ALIGNMENT_LEFT,true)

func _legend_dot(host:Control,col:Color,index:int)->void:
	if index==2:Ink.diamond(host,Vector2(9,15),6.,col)
	else:
		host.draw_arc(Vector2(9,15),6.5,0.,TAU,28,col,1.5,true)
		host.draw_circle(Vector2(9,15),3.,col,true,-1.,true)

func _edit_item(m:Dictionary,ok:bool)->void:
	if not ok:
		notice(atlas.issue,true)
		return
	board.refresh()
	for other in board.rows:
		if other.kind==m.kind and other.cell==m.cell and other.get("index")==m.get("index") and other.get("wave")==m.get("wave"):
			board.selected=other
			break
	_modified()

func erase_selected()->void:
	if not board.selected:return
	if not atlas.remove(board.selected):
		notice(atlas.issue,true)
		return
	board.selected={}
	board.refresh()
	_modified()

func _error_line(host:Control,r:Rect2)->void:
	_form_error=label(host,"Problem","",r,15,ALERT,2,HORIZONTAL_ALIGNMENT_LEFT,true)

func _problem(text:String)->void:
	if dialog and is_instance_valid(_form_error):_form_error.text=words(text)
	else:notice(text,true)

func _guard(move:Callable)->void:
	board.finish()
	if not atlas.dirty():
		move.call()
		return
	var box:=popup("保留修改",512,222)
	label(box,"","当前关卡还有改动。离开之前要保存吗？",Rect2(28,76,455,46),17,PAPER)
	_error_line(box,Rect2(28,112,456,47))
	button(box,"Discard","放弃修改",Rect2(28,163,133,35),func():
		clear_dialog()
		move.call(),"plain")
	button(box,"Keep","继续编辑",Rect2(192,163,130,35),clear_dialog,"normal")
	button(box,"Write","保存并继续",Rect2(331,163,154,35),func():
		if not atlas.save():
			_problem(atlas.issue)
			return
		clear_dialog()
		move.call(),"jade")
	at("Keep").grab_focus()

func leave()->void:
	_guard(func():action.emit("home",return_to))

func request_close()->void:
	if modal or dialog:
		# Window close must not behave like Escape. Unapplied edits live
		# inside these panels, outside the atlas history.
		var host:Control=modal if modal else dialog
		var note:=host.get_node_or_null("PendingChanges") as Label
		if not note:
			note=Label.new()
			note.name="PendingChanges"
			note.auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
			note.mouse_filter=Control.MOUSE_FILTER_IGNORE
			note.add_theme_font_override("font",Ink.face(2))
			note.add_theme_font_size_override("font_size",17)
			note.add_theme_color_override("font_color",PAPER)
			note.add_theme_stylebox_override("normal",Ink.box(Color("542921"),GOLD,1,3))
			note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			note.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			note.text=words("请先应用或取消当前编辑，然后再关闭窗口。")
			host.add_child(note)
			note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
			note.grow_horizontal=Control.GROW_DIRECTION_BOTH
			note.custom_minimum_size=Vector2(note.get_minimum_size().x+38.,39.)
			note.position.y=6.
			var timer:=Timer.new()
			timer.name="Linger"
			timer.one_shot=true
			note.add_child(timer)
			timer.timeout.connect(note.hide)
		note.show()
		note.get_node("Linger").start(3.8)
		return
	_guard(func():action.emit("quit",{}))

func save(copy:=false)->void:
	if not atlas.save(copy):
		notice(atlas.issue,true)
		return
	_title_text()
	notice(words("已保存关卡" if atlas.readiness()=="可试玩" else "已保存草稿")+"    "+atlas.file)

func map_form(create:bool)->void:
	var data:Dictionary=_blank_map() if create else atlas.cfg
	var dim:=data.map as Dictionary
	var box:=popup("新建关卡" if create else "地图尺寸与风貌",598,437)
	title(box,"名称",30,85,81)
	var name_edit:=text_field(box,"Title",str(data.get("title","")),"地图名称",Rect2(116,83,450,35),128)
	title(box,"宽度",30,145,81)
	number(box,"Width",dim.w,8,128,Rect2(116,143,153,34))
	title(box,"高度",325,145,82)
	number(box,"Height",dim.h,8,128,Rect2(413,143,153,34))
	title(box,"风貌",30,202,81)
	var themes:=Atlas.THEMES.duplicate()
	if not themes.has(dim.theme):themes[dim.theme]=dim.theme
	combo(box,"Theme",themes.values(),themes.keys().find(dim.theme),Rect2(116,200,153,35))
	title(box,"底色",325,202,82)
	combo(box,"Base",Atlas.TILE_NAMES,GameMap.T.GRASS if create else atlas.base,Rect2(413,200,153,35))
	var hint:="地图边长 8 至 128 格。先放置开场兵马，再按 F5 进入三维战场。" if create else "左上角保持不动，缩小会裁去边缘地形。地图上的物件、出兵口和镜头标记需要先移入新边界。更换底色会替换原底色地块。"
	if create and Touch.enabled():hint=TouchWords.get_text("new")
	label(box,"",hint,Rect2(30,249,535,81),16,MUTED,2,HORIZONTAL_ALIGNMENT_LEFT,true)
	_error_line(box,Rect2(30,326,535,46))
	button(box,"AcceptMap","建立地图" if create else "应用修改",Rect2(396,375,170,38),_apply_map.bind(create,themes.keys()),"jade",17)
	name_edit.text_submitted.connect(func(_v:String):_apply_map(create,themes.keys()))
	name_edit.grab_focus()
	name_edit.select_all()

func _apply_map(create:bool,themes:Array)->void:
	var title_text:String=at("Title").text.strip_edges()
	if title_text.is_empty() or not Atlas.Check.prose(title_text,128):
		_problem("请填写有效的地图名称，不含链接和路径。")
		return
	at("Width").apply()
	at("Height").apply()
	var dims:=Vector2i(int(at("Width").value),int(at("Height").value))
	var t:int=at("Base").selected
	var theme_id:String=themes[at("Theme").selected]
	if create:
		var source:=Atlas.blank()
		source["map"]={"w":dims.x,"h":dims.y,"base":str(GameMap.T.find_key(t)),"theme":theme_id}
		source["title"]=title_text
		source["camera_start"]=Atlas.pair(dims/2)
		var model:=Atlas.new()
		if not model.open(source,"","",true):
			_problem(model.issue)
			return
		clear_dialog()
		_guard(_install.bind(model))
		return
	var old:=atlas.shape
	if not atlas.dimensions(dims,theme_id,t,title_text):
		_problem(atlas.issue)
		return
	clear_dialog()
	if old!=dims:board.fit()
	_reload()
	notice("已更新地图")

func _install(model:Atlas)->void:
	atlas=model
	family="兵卒"
	query=""
	board.unit_key="liang_dao"
	board.wave=0
	board.gate="E"
	board.camp="LIANG"
	board.load_map(model)
	board.tool="select"
	_reload()
	board.grab_focus()
	notice(words("已打开")+"   "+str(atlas.cfg.get("title",words("未命名关卡"))))

func open_form()->void:
	var box:=popup("打开关卡",704,580)
	var list:=examples.duplicate()
	list.append_array(Books.entries())
	_chosen_row={}
	var body:=scroll(box,"Maps",Rect2(26,84,652,354),list.size()*43.)
	for i in list.size():
		var row:Dictionary=list[i]
		var caption:String=words("本机" if row.has("file") else "示例")+"    "+str(row.get("name",""))
		var line:=button(body,"Book"+str(i),caption,Rect2(0,43.*i,629,40),_select_file.bind(i,row,list.size()),"plain")
		line.alignment=HORIZONTAL_ALIGNMENT_LEFT
		line.gui_input.connect(_file_press.bind(i,row,list.size()))
	if list.is_empty():label(body,"","没有可用关卡",Rect2(0,0,400,35),16,MUTED)
	_error_line(box,Rect2(27,448,650,50))
	button(box,"OpenBook","打开所选关卡",Rect2(498,516,177,38),_open_book,"jade")
	if not list.is_empty():_select_file(0,list[0],list.size())
	else:at("OpenBook").disabled=true

func _file_press(e:InputEvent,i:int,row:Dictionary,n:int)->void:
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and e.double_click:
		accept_event()
		_select_file(i,row,n)
		_open_book()

func _select_file(i:int,row:Dictionary,n:int)->void:
	for j in n:chosen("Book"+str(j),j==i)
	_chosen_row={}
	var item:=Books.read_draft(row.file) if row.has("file") else {"data":row.get("data",{})}
	at("OpenBook").disabled=item.is_empty()
	if item.is_empty():
		_problem("文件不是有效的关卡或草稿。将保留原文件。")
		return
	_chosen_row={"file":row.get("file",""),"stamp":item.get("stamp",""),"data":item.data}
	var map:Dictionary=item.data.get("map",{})
	_form_error.add_theme_color_override("font_color",JADE)
	_problem(words("%s     %d × %d      开场 %d 人    波次 %d    %s")%[item.data.get("title",""),map.get("w",60),map.get("h",60),item.data.deploy.size(),item.data.get("waves",[]).size(),words("本地原件" if row.has("file") else "示例将另存到本机")])

func _open_book()->void:
	if _chosen_row.is_empty():return
	var book:=_chosen_row
	if book.file!="" and Books.read_draft(book.file,book.stamp).is_empty():
		_problem("文件内容已变动，请重新选择。")
		return
	clear_dialog()
	_guard(_load_after_confirmation.bind(book,atlas.stamp))

func _load_after_confirmation(book:Dictionary,previous_stamp:String)->void:
	# Saving the very file being reopened invalidates the earlier preview.
	# Refresh exactly that revision. An unrelated disk change still blocks.
	var data:Dictionary=book.data
	var stamp:String=book.stamp
	if book.file!="":
		if atlas.file==book.file and atlas.stamp!=previous_stamp:stamp=atlas.stamp
		var fresh:=Books.read_draft(book.file,stamp)
		if fresh.is_empty():
			_title_text()
			notice("文件内容已变动，请重新选择。",true)
			return
		data=fresh.data
		stamp=fresh.stamp
	var model:=Atlas.new()
	if not model.open(data,book.file,stamp):
		_title_text()
		notice(model.issue,true)
		return
	_install(model)

func text_form()->void:
	var box:=popup("关卡数据",854,550)
	label(box,"","全选复制可导出本关。要导入，请粘贴完整的关卡 JSON，最大 1 MiB。",Rect2(28,76,799,42),16,MUTED)
	var area:=TextEdit.new()
	_name(area,"JsonText")
	_field(area)
	area.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	box.add_child(area)
	Ink.at(area,Rect2(29,129,796,285))
	area.text=Shelf.export_text(atlas.serialize())
	if Touch.enabled():
		TouchEntry.bind_field(area)
		button(box,"PasteJson",TouchWords.get_text("paste"),Rect2(192,484,152,37),func():
			var text:=DisplayServer.clipboard_get()
			if not text.is_empty():area.text=text,"normal")
	_error_line(box,Rect2(29,420,796,51))
	button(box,"CopyJson","复制关卡",Rect2(29,484,155,37),func():
		var text:=Shelf.export_text(atlas.serialize())
		if text.is_empty():
			_problem("这张地图无法编码，请先精简内容。")
			return
		area.text=text
		area.grab_focus()
		area.select_all()
		area.copy()
		_form_error.add_theme_color_override("font_color",JADE)
		_problem("关卡内容已全选，并发送至本机剪贴板。"),"normal")
	button(box,"ReadJson","作为新关卡打开",Rect2(620,484,204,37),func():
		var data:=Shelf.parse(area.text)
		var ready:=Atlas.new()
		if data.is_empty() or not ready.open(data,"","",true):
			_form_error.add_theme_color_override("font_color",ALERT)
			_problem("关卡格式不正确，或超过 1 MiB。")
			return
		clear_dialog()
		_guard(_install.bind(ready)),"jade")
	area.grab_focus()
	area.select_all()

func _close_modal()->void:
	if not is_instance_valid(modal):return
	modal.hide()
	modal.set_process_input(false)
	modal.queue_free()
	modal=null
	if board and not _release:board.grab_focus()

func edit_orders(section:String="general")->void:
	if modal or dialog:return
	board.finish()
	modal=load("res://chronicle/studio/orders.gd").new()
	modal.name="Rules"
	add_child(modal)
	modal.applied.connect(_rules_done)
	modal.canceled.connect(_close_modal)
	modal.reinforce.connect(_reinforce)
	modal.edit_unit.connect(_to_person)
	modal.open(atlas.serialize(),section,board.wave)

func _rules_done(cfg:Dictionary)->void:
	if modal and modal.tab=="waves":board.wave=modal.wave_index
	_close_modal()
	if not atlas.change_details(cfg,"更改关卡规则"):
		notice(atlas.issue,true)
		return
	_reload()

func _reinforce(cfg:Dictionary,index:int)->void:
	_rules_done(cfg)
	board.wave=index
	_select_tool("reinforce")

func _to_person(cfg:Dictionary,key:String,index:int)->void:
	_rules_done(cfg)
	board.wave=index
	_back_wave=index
	edit_roster(key)

func edit_roster(key:String="")->void:
	if modal or dialog:return
	if key=="" and board.selected.get("kind") in ["deploy","reinforce"]:key=board.selected.key
	if key!="" and _resource(key):
		_back_wave=-1
		notice("资源点只提供采集。请在布兵里选择战斗单位或建筑。")
		return
	board.finish()
	modal=load("res://chronicle/studio/roster.gd").new()
	modal.name="RosterWindow"
	add_child(modal)
	modal.applied.connect(_roster_done)
	modal.canceled.connect(_roster_cancel)
	modal.open(atlas.serialize(),key)

func _roster_cancel()->void:
	_close_modal()
	if _back_wave>=0:
		board.wave=_back_wave
		_back_wave=-1
		edit_orders("waves")

func _roster_done(cfg:Dictionary,key:String)->void:
	if not atlas.change_details(cfg,"修改单位与技能"):
		_close_modal()
		_back_wave=-1
		notice(atlas.issue,true)
		return
	if key!="" and _back_wave<0:
		board.unit_key=key
		query=""
		catalogue.setup(atlas.cfg)
		family="本关修改" if catalogue.edited("units",key) else catalogue.group(key)
		if board.tool!="reinforce":board.tool="deploy"
	_reload()
	_roster_cancel()

func play()->void:
	if dialog or modal:return
	var data:=atlas.preview()
	_title_text()
	if data.is_empty():
		notice(atlas.issue,true)
		return
	action.emit("test_scenario",{"data":data,"bookmark":bookmark(),"return_to":return_to})

func _input(event:InputEvent)->void:
	if not ready_editor or not event is InputEventKey or not event.pressed or event.echo:return
	var key:Key=event.keycode
	if modal:
		if key==KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			modal.back()
		return
	if dialog:
		if key==KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_outside()
		elif key==KEY_TAB:
			get_viewport().set_input_as_handled()
			var focusable:Array=[]
			for node in dialog.find_children("*","Control",true,false):
				if node.is_visible_in_tree() and node.focus_mode==Control.FOCUS_ALL and not(node is Button and node.disabled):focusable.append(node)
			if not focusable.is_empty():
				var pos:=focusable.find(get_viewport().gui_get_focus_owner())
				focusable[posmod(pos+(-1 if event.shift_pressed else 1),focusable.size())].grab_focus()
		return
	var focus:=get_viewport().gui_get_focus_owner()
	var inscription:=at("SelectedCaption") as LineEdit
	if inscription and (focus==inscription or inscription.has_node("TouchEntry")):
		# 文字输入、粘贴、撤销和输入法候选交给输入框，避免按键误触存档或试玩。
		if key in [KEY_F5,KEY_F6] or ((event.ctrl_pressed or event.meta_pressed) and key in [KEY_N,KEY_O,KEY_S,KEY_F]):
			get_viewport().set_input_as_handled()
		elif key==KEY_ESCAPE and focus==inscription and not inscription.has_node("TouchEntry"):
			get_viewport().set_input_as_handled()
			board.grab_focus()
		return
	var editing:=focus is LineEdit or focus is TextEdit
	var handled:=true
	if key==KEY_ESCAPE:
		if editing:board.grab_focus()
		elif not board.cancel():
			if board.tool!="select":_select_tool("select")
			else:leave()
	elif event.ctrl_pressed or event.meta_pressed:
		match key:
			KEY_N:map_form(true)
			KEY_O:open_form()
			KEY_S:save(event.shift_pressed)
			KEY_F:
				var field:="PropQuery" if board.tool=="decor" else "Query"
				if not at(field):_select_tool("deploy")
				at(field).grab_focus()
				at(field).select_all()
			KEY_Z:
				if editing:return
				history(event.shift_pressed)
			KEY_Y:
				if editing:return
				history(true)
			_:handled=false
	elif key==KEY_F5:play()
	elif key==KEY_F6:edit_roster("")
	elif board.tool=="decor" and not editing and not event.alt_pressed and key in [KEY_PAGEUP,KEY_PAGEDOWN]:
		_decor_picker.turn(-1 if key==KEY_PAGEUP else 1)
	elif board.tool=="decor" and not editing and not event.alt_pressed and key in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT]:
		_decor_picker.rotate("Prop",(-1. if key==KEY_BRACKETLEFT else 1.)*(15. if event.shift_pressed else 45.))
	elif not editing and not event.alt_pressed:
		var shortcuts:={KEY_V:"select",KEY_B:"terrain",KEY_E:"erase",KEY_U:"deploy",KEY_R:"reinforce",KEY_D:"decor",KEY_T:"target",KEY_C:"camera_start"}
		if shortcuts.has(key):_select_tool(shortcuts[key])
		else:
			match key:
				KEY_DELETE:erase_selected()
				KEY_HOME:board.fit()
				KEY_G:_toggle("lines")
				KEY_EQUAL,KEY_PLUS,KEY_KP_ADD:_zoom(1.25)
				KEY_MINUS,KEY_KP_SUBTRACT:_zoom(.8)
				_:handled=false
	else:handled=false
	if handled:get_viewport().set_input_as_handled()
