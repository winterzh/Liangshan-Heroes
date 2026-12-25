extends Control
## 只消耗已公布的侦报。玩家可以在不丢失选区的情况下查看各道寨门、忠义堂和来袭路线。
const Tally=preload("res://chronicle/interface/tally90.gd")
const Returns=preload("res://chronicle/defense/returns.gd")
const Layout=preload("res://chronicle/core/liangshan_layout.gd")
const TouchWatch=preload("res://chronicle/core/touch_hud_watch.gd")
const GateOrders = preload("res://chronicle/defense/gate_orders85.gd")
const GateSignals = preload("res://chronicle/defense/gate_signals85.gd")
var signals: GateSignals
var commands: HBoxContainer
var _party_kind: int = GateOrders.Kind.NONE
var _inward := false
const TOUCH_TIME_WIDTH:=206.
const SPEED_W := 58.0
var tempo: Button
var _speed := -1.0
var _touch:TouchWatch
const PALE:=Color("f4efd9")
const GOLD:=Color("ffcf79")
const JADE:=Color("80deba")
const ALERT:=Color("ff9170")
const INK:=Color("10272bee")
const MUTED:=Color("a1bfbb")
const AGES:=["","草莽","聚义","替天行道"]
var hud
var b
var tiles:Array[Button]=[]
var lines:Array[ColorRect]=[]
var panel:PanelContainer
var detail:Label
var coast:Button
var shore_page:=false
var last_refresh:=-1.
var markers:Dictionary={}
var last_fronts:Array=[]
var announced:=-1.
var marker_end:=0.
var blink:=0.
var width:=334.
# 保留已有 tiles[0..2] 的语义。水寨关仅在大图追加，绘制次序按来路排列。
const TILES:=["main","east","clock","ford"]
const SHORT:=["山前","东山","水寨"]
var gate_buttons:Array[Button]=[]
var gate_health:Array[int]=[]
var cells:Dictionary={}
var order:=[0,1,2]

func setup(view)->void:
	hud=view
	b=hud.battle
	name="ZhaiWatch"
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	process_mode=Node.PROCESS_MODE_PAUSABLE
	hide()
	cells={"main":Layout.gate_for(b.map),"east":Layout.east_gate_for(b.map)}
	if b.map.has_meta("three_roads"):
		cells.ford=b.level.Roads.FORD
		order=[1,3,0,2]
	for i in order.size():
		var button:=Button.new()
		button.name=["MainGate","EastGate","DefenseClock","FordGate"][i]
		button.focus_mode=Control.FOCUS_NONE
		button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		button.add_theme_font_override("font",UITheme.locale_font())
		button.add_theme_font_size_override("font_size",15)
		button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		button.tooltip_text=Localize.text("点击查看军情，再点收起" if i==2 else "飞抵寨门，保留当前选区")
		Tally.tile(button,true)
		button.add_theme_color_override("font_hover_color",GOLD)
		add_child(button)
		tiles.append(button)
		button.pressed.connect(_clicked.bind(TILES[i]))
		if i==2:continue
		button.gui_input.connect(_gate_input.bind(TILES[i]))
		gate_buttons.append(button)
		gate_health.append(100)
		var line:=ColorRect.new()
		line.mouse_filter=Control.MOUSE_FILTER_IGNORE
		line.position=Vector2(7,31)
		button.add_child(line)
		lines.append(line)
	if cells.has("ford"):
		signals = GateSignals.new()
		signals.setup(self)
	tempo = Button.new()
	tempo.name = "DefenseTempo"
	tempo.focus_mode = Control.FOCUS_NONE
	tempo.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tempo.add_theme_font_override("font", UITheme.locale_font())
	tempo.add_theme_font_size_override("font_size", 15)
	tempo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Tally.tile(tempo)
	tempo.pressed.connect(b.toggle_defense_speed)
	add_child(tempo)
	sync_speed()
	panel=PanelContainer.new()
	panel.name="DefenseReport"
	var glass:=Tally.band()
	glass.set_content_margin_all(15.)
	panel.add_theme_stylebox_override("panel",glass)
	add_child(panel)
	panel.hide()
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",9)
	panel.add_child(box)
	detail=Label.new()
	detail.add_theme_font_override("font",UITheme.locale_font())
	detail.add_theme_color_override("font_color",PALE)
	detail.add_theme_font_size_override("font_size",16)
	detail.add_theme_constant_override("line_spacing",4)
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size.x=300.
	box.add_child(detail)
	_setup_commands(box)
	coast=Button.new()
	coast.name="Coast"
	coast.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	coast.focus_mode=Control.FOCUS_NONE
	coast.custom_minimum_size.y=32.
	coast.add_theme_font_size_override("font_size",15)
	coast.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	UITheme.action_style(coast,false)
	coast.hide()
	box.add_child(coast)
	coast.pressed.connect(_clicked.bind("coast"))
	var menu:=HBoxContainer.new()
	menu.add_theme_constant_override("separation",6)
	box.add_child(menu)
	for i in 3:
		var button:=Button.new()
		button.name=["ToHall","ToIdle","CloseReport"][i]
		Localize.bind_text(button,["忠义堂","闲置喽啰","收起"][i])
		button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		button.custom_minimum_size=Vector2(96,33)
		button.add_theme_font_size_override("font_size",15)
		button.focus_mode=Control.FOCUS_NONE
		UITheme.action_style(button,i==0)
		if i==0 and Localize.is_wide_locale():
			Localize.bind_text(button,"回本部")
		for px in range(15,10,-1):
			button.add_theme_font_size_override("font_size",px)
			if button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x<=79.:break
		menu.add_child(button)
		button.pressed.connect(_clicked.bind(["hall","idle","close"][i]))
	b.defense_event.connect(_event)

func _setup_commands(box: VBoxContainer) -> void:
	commands = HBoxContainer.new()
	commands.name = "GateCommands"
	commands.add_theme_constant_override("separation", 4)
	box.add_child(commands)
	commands.hide()
	for i in 4:
		var button := Button.new()
		var id: String = "direction" if i == 0 else Returns.LANE_GATES[i - 1]
		button.name = id
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.add_theme_font_override("font", UITheme.locale_font())
		UITheme.action_style(button, i == 0)
		button.pressed.connect(_report_order.bind(id))
		commands.add_child(button)

func _sync_commands(alive: Dictionary) -> void:
	_party_kind = GateOrders.kind(b) if panel.visible and not shore_page and cells.has("ford") else GateOrders.Kind.NONE
	commands.visible = _party_kind != GateOrders.Kind.NONE
	if not commands.visible:
		return
	var repair := _party_kind == GateOrders.Kind.REPAIR
	for button: Button in commands.get_children():
		var id := String(button.name)
		var is_mode := id == "direction"
		if is_mode:
			button.text = Localize.text("修关") if repair else ("⇄ " + Localize.text("回防" if _inward else "出关"))
			button.disabled = repair
		else:
			var gate = alive.get(id)
			button.text = Localize.text(SHORT[Returns.IDS.find(id) - 1])
			button.disabled = repair and (not is_instance_valid(gate) or gate.hp >= gate.max_hp or gate.is_constructing)
		button.tooltip_text = "" if _touch or repair else Localize.text("切换出关迎敌或撤回关内" if is_mode else ("回防" if _inward else "出关"))
		var width_px := 99.0 if _touch else 61.0
		var px := 18 if _touch else 15
		var font := button.get_theme_font("font")
		while px > 11 and font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width_px:
			px -= 1
		button.add_theme_font_size_override("font_size", px)
		button.custom_minimum_size = Vector2(0., TouchWatch.ROW_HEIGHT if _touch else 32.)

func _report_order(key: String) -> void:
	if not panel.visible or not commands.visible:
		return
	if key == "direction":
		_inward = not _inward
		_sync_commands(Returns.defenses(b))
	else:
		_send(key, _inward, not _touch and Input.is_key_pressed(KEY_SHIFT), _party_kind)

func _gate_input(event: InputEvent, key: String) -> void:
	if _touch or not cells.has("ford") or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_RIGHT:
		return
	get_viewport().set_input_as_handled()
	if event.pressed:
		_send(key, event.ctrl_pressed, event.shift_pressed, GateOrders.Kind.NONE)

func _send(key: String, inward: bool, queued: bool, mode: int) -> void:
	var result := GateOrders.dispatch(b, key, inward, queued, mode)
	if result.is_empty():
		return
	markers = {"cell": result.cell, "t": b.time_played + 2.4}
	if not queued:
		panel.hide()
	last_refresh = -1.
	if _touch:
		_touch.frame(self)

func sync_speed() -> void:
	_speed = b.match_speed()
	tempo.text = "×%.1f" % _speed
	var key := "  F10" if not hud.touch_ui and KEY_F10 not in Settings.keybinds.values() else ""
	tempo.tooltip_text = "" if hud.touch_ui else Localize.text("半速指挥 / 恢复速度") + key
	tempo.add_theme_color_override("font_color", GOLD if _speed < 1.0 else PALE)
	tempo.add_theme_font_size_override("font_size", 19 if hud.touch_ui else 15)

func _event(key:String,_point:Vector2,data:Dictionary)->void:
	if key=="advance":
		last_fronts=data.fronts.duplicate(true)
		marker_end=b.time_played+4.
	elif key not in ["signal","breach","study","built"]:return
	last_refresh=-1.

func _clicked(key:String)->void:
	if b.phase!=SagaBattle.Phase.FIGHT or b.sealed or get_tree().paused:return
	if key=="coast":
		shore_page=not shore_page
		if _touch:_touch.scroll.scroll_vertical=0
		_refresh()
	elif key=="clock":
		shore_page=false
		if _touch:
			_touch.scroll.scroll_vertical=0
			if not panel.visible and hud._inventory_popup_open:
				hud._inventory_popup_open=false
				hud._layout_inventory()
		panel.visible=not panel.visible
		last_refresh=-1.
		_refresh()
	elif key=="close":
		panel.hide()
	elif key=="idle":
		panel.hide()
		b._cycle_idle_worker(false)
	else:
		panel.hide()
		var cell:Vector2i=cells.get(key,b.level.HALL)
		b.camera.hold_manual_view()
		b.center_camera_cell(cell)
		markers={"cell":cell,"t":b.time_played+2.4}
	if _touch:_touch.frame(self)
	Sfx.play("click")

func dismiss_report()->void:
	if _touch and panel.visible:
		panel.hide()
		_touch.frame(self)

func covers_touch(point:Vector2)->bool:
	return _touch!=null and is_visible_in_tree() and _touch.hits(self,point)

func _frame()->void:
	if _touch:
		_touch.frame(self)
		return
	var vp:=get_viewport_rect().size
	var edge:=vp.x-106.
	var room:=edge-float(hud.top_label.get_rect().end.x)-12.
	var y:=12.
	var needed:=(368. if cells.has("ford") else 315.) + SPEED_W + 4.
	var wide:=room>=needed
	width=clampf(room,needed,(428. if cells.has("ford") else 345.)+SPEED_W+4.) if wide else needed
	if not wide:
		edge=vp.x-14.
		y=maxf(46.,hud.top_label.get_rect().end.y+5.)
		if hud.shows_defense_forecast() and hud._defense_forecast.get_rect().end.x>edge-width-7.:
			y=hud._defense_forecast.get_rect().end.y+5.
	position=Vector2(edge-width,y).round()
	size=Vector2(width,36.)
	tempo.position=Vector2(width-SPEED_W,0.)
	tempo.size=Vector2(SPEED_W,36.)
	var part:=floorf((width-SPEED_W-4.*order.size())/order.size())
	for i in order.size():
		var tile:=tiles[order[i]]
		tile.position=Vector2(i*(part+4.),0.)
		tile.size=Vector2(part,36.)
	panel.position=Vector2(width-336.,42.)
	panel.size=Vector2(336.,0.)

func _process(dt:float)->void:
	if not is_instance_valid(b) or b.sealed:return
	if hud.touch_ui!=(_touch!=null):
		if hud.touch_ui:
			_touch=TouchWatch.new()
			_touch.enter(self)
		else:
			_touch.leave(self)
			_touch=null
		sync_speed()
		last_refresh=-1.
	visible=b.phase==SagaBattle.Phase.FIGHT
	if not visible:return
	blink+=dt
	if last_refresh<0. or b.time_played-last_refresh>.19:
		_refresh()
	for i in gate_buttons.size():
		var key:String=Returns.IDS[i+1]
		var lit:bool=float(b.level.gate_warnings.get(key,0.))>b.time_played
		lines[i].modulate.a=.72+.28*sin(blink*11.) if lit else 1.

func _detail(rows:PackedStringArray)->void:
	var px:=18 if _touch else 16
	var font:=detail.get_theme_font("font")
	for line in rows:
		while px>(16 if _touch else 13) and font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>(422. if _touch else 302.):px-=1
	detail.add_theme_font_size_override("font_size",px)
	detail.text="\n".join(rows)
	if _touch:_touch.frame(self)

func _show_shore(data:Dictionary)->void:
	coast.visible=not data.is_empty()
	if data.is_empty():
		shore_page=false
		return
	var waiting:=Returns.shore_count(data,"waiting")
	var moved:=Returns.shore_count(data,"replaced")
	coast.text=Localize.text("返回军情") if shore_page else Localize.text("岸防 · 候补 %d    补位 %d")%[waiting,moved]+"  ›"
	coast.tooltip_text="" if _touch else Localize.text("候补敌塔在空位出现时补上。未上岸的撤军与返航战船均不计歼敌或赏金。")
	if not shore_page:return
	var rows:=PackedStringArray([Localize.text("岸防调度")])
	for i in 3:
		var counters:=PackedStringArray()
		for k in Returns.POST_KEYS.size():
			var count:=Returns.shore_count(data,Returns.POST_KEYS[k],i)
			if count>0:counters.append(Localize.text(Returns.POST_COLUMNS[k])+" "+str(count))
		rows.append("─  "+Localize.text(b.level.LANE_NAMES[i]))
		if counters.is_empty():rows.append("    —")
		for start in range(0,counters.size(),2):
			rows.append("    "+"    ".join(counters.slice(start,start+2)))
	_detail(rows)

func _refresh()->void:
	if not is_equal_approx(_speed,b.match_speed()):sync_speed()
	last_refresh=b.time_played
	var alive:=Returns.defenses(b)
	_sync_commands(alive)
	_frame()
	if signals:signals.refresh(self)
	for i in gate_buttons.size():
		var key:String=Returns.IDS[i+1]
		var tile:=gate_buttons[i]
		var actor=alive.get(key)
		var hp:=Returns.status(actor)
		gate_health[i]=hp
		var recent:bool=float(b.level.gate_warnings.get(key,0.))>b.time_played
		var tint:=ALERT if hp<=35 or recent else (GOLD if hp<=70 else JADE)
		var part:=str(hp)+"%" if hp>0 else Localize.text("已破")
		var name_key:String=SHORT[i] if Localize.is_wide_locale() else Returns.NAMES[i+1]
		tile.text=Localize.text(name_key)+" "+part
		tile.add_theme_color_override("font_color",tint if recent or hp<70 else PALE)
		lines[i].color=tint
		lines[i].size=Vector2(maxf(0.,tile.size.x-14.)*hp/100.,2.)
		var tip:=Localize.text("寨门已失守") if hp==0 else Localize.text("耐久 %d / %d")%[ceili(actor.hp),ceili(actor.max_hp)]
		var route:=""
		if cells.has("ford"):
			route=Localize.text(b.level.LANE_NAMES[Returns.LANE_GATES.find(key)])+"   →   "
		tile.tooltip_text=route+Localize.text(Returns.NAMES[i+1])+"    "+tip+"\n"+Localize.text("点击定位，保留当前选区")
		if signals:
			var count: int = signals.counts.get(key, 0)
			if count > 0:
				tile.tooltip_text+="\n"+Localize.format_text("关前可见敌军 %d 人", count)
			elif signals.planned.has(key):
				tile.tooltip_text+="\n"+Localize.text("本路来敌")
			tile.tooltip_text+="\n"+Localize.text("英雄右键出关，Ctrl + 右键回防")
		if hp>0 and hp<100:tile.tooltip_text+="\n"+Localize.text("选中喽啰后右键维修")
	var sec:=int(b.time_played)
	var elapsed:=Returns.Logbook.timestr(sec)
	tiles[2].text=Localize.text("军情")+" "+elapsed
	for tile in tiles:
		if _touch:tile.tooltip_text=""
		var font:=tile.get_theme_font("font")
		var px:=19 if _touch else 15
		while px>11 and font.get_string_size(tile.text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>tile.size.x-8.:px-=1
		tile.add_theme_font_size_override("font_size",px)
	tiles[2].add_theme_color_override("font_color",GOLD)
	if panel.visible:
		var record:=Returns.snapshot(b, true, alive)
		_show_shore(record.get("shore",{}))
		if shore_page:return
		var pop:Dictionary=record.population
		var count:=0
		var heroes:=0
		for u in b.units:
			if not is_instance_valid(u) or u.hp<=0. or u.faction!=SagaUnit.FACTION_LIANG:continue
			if u.is_worker and u.is_idle_worker():count+=1
			if u.is_hero:heroes+=1
		var title:=str(record.title).left(19) if record.bracket=="custom" else Localize.text(record.title)
		var rows:=PackedStringArray([
			"%s  ·  %s"%[title,Localize.text(AGES[clampi(b.current_age,1,3)])],
			Localize.text("忠义堂 %d%%    第 %d / %d 波")%[record.forts.hall,record.wave,record.waves],
			Localize.text("人口 %d + %d / %d    英雄 %d / %s")%[pop.active,pop.queued,pop.cap,heroes,str(b.level.hero_cap()) if b.level.hero_cap()>0 else Localize.text("不限")],
			Localize.text("累计采金 %d    伐木 %d    闲置 %d")%[record.get("earned_gold",0),record.get("earned_wood",0),count],
			Localize.text("研究 %d    竣工 %d    机关 %d / %d")%[record.tech,record.get("built",0),record.get("triggered",0),record.get("placed",0)],
			Localize.text("歼敌 %d    敌将 %d    我军阵亡 %d")%[record.kills,record.get("boss",0),record.get("fallen",0)],
			Localize.text("敌军 ×%s    英雄 ×%s")%[str(record.scale),str(record.hero_scale)],
			Localize.text("按来路统计     歼敌 / 来敌")])
		if record.has("legacy_since"):rows[7]=Localize.text("续战后分路     歼敌 / 来敌")
		if b.level.has_method("fleet_status"):
			var fleet:Dictionary=b.level.fleet_status()
			if fleet.active+fleet.waiting+fleet.departed>0:
				rows.insert(7,Localize.text("战船 %d    候泊 %d    已退 %d")%[fleet.active,fleet.waiting,fleet.departed])
		for lane in b.level.LANE_NAMES:
			var summary:Dictionary=record.lanes.get(lane,{})
			rows.append("    %s    %d / %d"%[Localize.text(lane),int(summary.get("dead",0)),int(summary.get("in",0))])
		_detail(rows)

func draw_grid(chart:Control)->void:
	# The grid is purely a scale reference. It contains no unexplored terrain.
	if not visible:return
	var size2:=chart.size
	for i in range(1,6):
		var l:=size2*i/6.
		var tone:=Color(JADE,.087 if i==3 else .05)
		chart.draw_line(Vector2(0.,l.y),Vector2(size2.x,l.y),tone,1.)
		chart.draw_line(Vector2(l.x,0.),Vector2(l.x,size2.y),tone,1.)

func _forts(chart:Control,scale_to_map:Vector2)->void:
	var middle:Vector2=b.map.cell_to_world(b.level.HALL)*scale_to_map
	chart.draw_rect(Rect2(middle-Vector2.ONE*3.8,Vector2.ONE*7.6),INK)
	chart.draw_rect(Rect2(middle-Vector2.ONE*2.5,Vector2.ONE*5.),GOLD)
	chart.draw_rect(Rect2(middle-Vector2.ONE,Vector2.ONE*2.),INK)
	for i in gate_buttons.size():
		var key:String=Returns.IDS[i+1]
		var c:Vector2i=cells[key]
		var mid:Vector2=b.map.cell_to_world(c)*scale_to_map
		var off:=(Vector2.DOWN if key=="east" else Vector2.RIGHT)*4.1
		var hp:int=gate_health[i]
		var paint:=ALERT if hp<=35 else (GOLD if hp<=70 else JADE)
		if hp<=0:
			for k in [-1.,1.]:
				var stroke:=Vector2(2.52,2.52*k)
				chart.draw_line(mid-stroke,mid+stroke,INK,3.,true)
				chart.draw_line(mid-stroke,mid+stroke,paint,1.22,true)
		else:
			chart.draw_line(mid-off,mid+off,INK,4.6,true)
			chart.draw_line(mid-off,mid+off,paint,2.1,true)
		if signals:signals.draw_pressure(self, chart, key, mid)
		if float(b.level.gate_warnings.get(key,0.))>b.time_played:
			chart.draw_arc(mid,6.9+1.7*sin(blink*8.),0.,TAU,20,ALERT,1.33,true)

func draw_map(chart:Control,scale_to_map:Vector2)->void:
	if not visible or not is_instance_valid(b):return
	if signals:signals.draw_roads(self,chart,scale_to_map)
	_forts(chart,scale_to_map)
	var now:=float(b.time_played)
	var forecast=hud._defense_forecast
	var coming:bool=is_instance_valid(forecast) and forecast.visible
	var just_arrived:=marker_end>now
	var resources:Array=last_fronts if just_arrived else (forecast._data if coming else [])
	if signals and not coming and not just_arrived:
		resources = signals.fronts
	for route in resources:
		if route.groups.is_empty():continue
		var c:Vector2i=route.get("entrance",route.cell)
		var top:Vector2=b.map.cell_to_world(c)*scale_to_map
		var target:Vector2i=b.level.HALL
		if cells.has("ford"):
			var index:int=b.level.LANE_NAMES.find(str(route.get("name","")))
			if index>=0:target=cells[Returns.LANE_GATES[index]]
		var end:Vector2=b.map.cell_to_world(target)*scale_to_map
		var direction:=top.direction_to(end)
		var normal:=direction.orthogonal()
		var shade:=ALERT if just_arrived or b.level._wave_t<10. else GOLD
		var tip:=top+direction*(6.1+sin(now*5.)*1.1)
		var shape:=PackedVector2Array([top+normal*3.,tip,top-normal*3.])
		chart.draw_polyline(shape,INK,4.,true)
		chart.draw_polyline(shape,shade,1.8,true)
	if not markers.is_empty() and markers.t>now:
		var p:Vector2=b.map.cell_to_world(markers.cell)*scale_to_map
		chart.draw_arc(p,6.+sin(now*8.),0.,TAU,22,PALE,1.5,true)
	for trap in b._traps:
		if trap.owner!=SagaUnit.FACTION_LIANG:continue
		var p:Vector2=trap.pos*scale_to_map
		chart.draw_rect(Rect2(p-Vector2.ONE,Vector2(2,2)),GOLD if trap.arm_t>0. else JADE)
