extends Control
## 演武、换将、唤敌共用折叠区，选人、编队、技能、物品、小地图和暂停都由 SagaHUD 处理。
const Ink=preload("res://ui/ink.gd")
const Book=preload("res://chronicle/exercise/record.gd")
const Roster=preload("res://chronicle/exercise/roster.gd")
const Coach=preload("res://chronicle/exercise/coaching.gd")
const Sandbox=preload("res://chronicle/exercise/sandbox.gd")
const DARK:=Color("0e2326ee")
const JADE:=Color("a8d7c3")
const GOLD:=Color("f1cc8b")
const IVORY:=Color("f3ecd9")
const WIDTH:=318.
var stage
var battle:SagaBattle
var course
var _sailing_focus:=Vector2.INF
var action:Button
var status:Button
var fold:Button
var panel:Panel
var sandbox:=Sandbox.new()
var panel_title:Button
var balance:Label
var drawer:Dictionary={}
var rows:Array[Label]=[]
var bindings:Array[Label]=[]
var signature:=""
var refresh:=.0
var active_id:=-1
var key_label:=""
var fold_label:=""
var _fold_caption:=""
var _touch:=false
var _desktop_rects:={}

func _init()->void:
	mouse_filter=MOUSE_FILTER_IGNORE
	name="WindExercise"

func _btn(host:Control,key:String,text:String,box:Rect2,handler:Callable,hot:=false,points:=16)->Button:
	var b:=make_button(host,key,text,box,handler,hot,points)
	drawer[key]=b
	return b

func make_button(host:Control,key:String,text:String,box:Rect2,handler:Callable,hot:=false,points:=16)->Button:
	var b:=Ink.button(host,text,box,handler,points,2)
	b.name=key
	b.clip_text=true
	b.mouse_force_pass_scroll_events=false
	var normal:=Color("8d392b") if hot else Color("224344")
	for pair in [["normal",normal],["hover",normal.lightened(.14)],["pressed",normal.darkened(.2)],["disabled",Color("162d2e")]]:
		b.add_theme_stylebox_override(pair[0],Ink.box(pair[1],Color("bda57376") if hot else Color("95b9ab4d"),1,3))
	for option in ["font_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(option,IVORY)
	b.add_theme_color_override("font_disabled_color",Color("768980"))
	return b

func setup(host)->void:
	stage=host
	battle=stage.battle
	course=battle.level
	battle.save_handler=save
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var strip:=Ink.panel(self,Rect2(0,0,WIDTH,64),DARK,Color("c5b7887d"),1)
	strip.name="Objective"
	strip.mouse_filter=MOUSE_FILTER_STOP
	strip.draw.connect(_paint.bind(strip))
	status=Ink.button(strip,"",Rect2(4,2,188,56),locate,15)
	status.name="Locate"
	status.tooltip_text="查看当前军令位置"
	action=_btn(strip,"Advance","",Rect2(193,11,116,38),issue,true)
	fold=_btn(self,"Practice","",Rect2(0,70,136,30),toggle,false,15)
	fold.tooltip_text="调整当前英雄等级和技能，恢复生命或清除冷却。"
	panel=Ink.panel(self,Rect2(0,105,WIDTH,280),DARK,Color("b4996cba"),1)
	panel.name="Coaching"
	panel.mouse_filter=MOUSE_FILTER_STOP
	panel.mouse_force_pass_scroll_events=false
	panel_title=Ink.button(panel,"",Rect2(11,6,183,31),follow,18)
	panel_title.name="LocateHero"
	panel_title.alignment=HORIZONTAL_ALIGNMENT_LEFT
	panel_title.add_theme_color_override("font_color",GOLD)
	panel_title.tooltip_text="选中并查看这位英雄"
	_btn(panel,"down","−",Rect2(207,8,42,28),adjust.bind("down"))
	_btn(panel,"up","+",Rect2(257,8,45,28),adjust.bind("up"))
	balance=Ink.label(panel,"",15,Rect2(15,38,291,24),JADE,2)
	for i in 4:
		var y:=64.+i*33.
		var key:String=Roster.Keys[i]
		bindings.append(Ink.label(panel,key,16,Rect2(15,y,22,28),GOLD,2))
		var row:=Ink.label(panel,"",16,Rect2(39,y,160,28),IVORY,2)
		row.clip_text=true
		row.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		rows.append(row)
		_btn(panel,"lower"+key,"−",Rect2(207,y,42,28),adjust.bind("lower",i))
		_btn(panel,"higher"+key,"+",Rect2(257,y,45,28),adjust.bind("higher",i))
	_btn(panel,"recover","恢复生命",Rect2(13,201,139,30),adjust.bind("recover"))
	_btn(panel,"cooldowns","清除冷却",Rect2(159,201,143,30),adjust.bind("cooldowns"))
	_btn(panel,"reset","初始",Rect2(13,237,66,31),adjust.bind("reset"))
	drawer.reset.tooltip_text="恢复到六级、初始技能分配和满生命"
	_btn(panel,"full","满级",Rect2(86,237,66,31),adjust.bind("full"))
	_btn(panel,"teacher","召来教头",Rect2(159,237,143,31),spar)
	panel.hide()
	add_child(sandbox)
	sandbox.setup(self)
	_rebind()
	_update()
	stage.marks.draw.connect(_mark)

func _place_touch(control:Control,box:Rect2,points:=0)->void:
	_desktop_rects[control]=[control.get_rect(),control.get_theme_font_size("font_size")]
	if points>0:control.add_theme_font_size_override("font_size",points)
	Ink.at(control,box)

func _switch_touch(enabled:bool)->void:
	_touch=enabled
	sandbox.layout(enabled)
	if not enabled:
		scale=Vector2.ONE
		for control:Control in _desktop_rects:
			var previous:Array=_desktop_rects[control]
			control.add_theme_font_size_override("font_size",previous[1])
			Ink.at(control,previous[0])
		_desktop_rects.clear()
		for i in 4:bindings[i].text=Roster.Keys[i]
		return
	# Use the same handlers and button names as desktop. The two right columns
	# share a vertical axis so the fourth skill is easy to adjust repeatedly.
	_place_touch(get_node("Objective"),Rect2(0,0,380,64))
	_place_touch(action,Rect2(194,6,178,52),18)
	_place_touch(fold,Rect2(0,70,154,50),18)
	_place_touch(panel,Rect2(0,126,380,401))
	_place_touch(panel_title,Rect2(12,6,220,48),20)
	_place_touch(drawer.down,Rect2(237,6,62,48),24)
	_place_touch(drawer.up,Rect2(307,6,62,48),24)
	_place_touch(balance,Rect2(13,55,352,24),17)
	for i in 4:
		var y:=82.+i*52.
		var key:String=Roster.Keys[i]
		bindings[i].text=str(i+1)
		_place_touch(bindings[i],Rect2(14,y,22,48),18)
		_place_touch(rows[i],Rect2(38,y,192,48),17)
		_place_touch(drawer["lower"+key],Rect2(237,y,62,48),24)
		_place_touch(drawer["higher"+key],Rect2(307,y,62,48),24)
	_place_touch(drawer.recover,Rect2(11,292,175,48),18)
	_place_touch(drawer.cooldowns,Rect2(194,292,175,48),18)
	_place_touch(drawer.reset,Rect2(11,346,84,48),17)
	_place_touch(drawer.full,Rect2(102,346,84,48),17)
	_place_touch(drawer.teacher,Rect2(194,346,175,48),18)

func _rebind()->void:
	var bound:=Settings.keybinds.values()
	key_label="J" if KEY_J not in bound else "Alt+J"
	fold_label="U" if KEY_U not in bound else "Alt+U"

func _paint(strip:Control)->void:
	var index:int=course.step
	var active:bool=course.requested
	strip.draw_rect(Rect2(0,5,3,51),GOLD)
	Ink.type_in(strip,"%d / 5    %s"%[mini(5,index+1),course.STAGES_SHORT[index]],Rect2(14,6,175,26),17,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT)
	var hint:String=course.hint()
	var w:=Ink.face(2).get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	Ink.type_in(strip,hint,Rect2(14,31,175,24),clampi(floori(15.*175./maxf(w,175.)),12,15),JADE if active else IVORY,2,HORIZONTAL_ALIGNMENT_LEFT)
	if course.channel>=0.:
		strip.draw_rect(Rect2(7,58,(WIDTH-14)*clampf(course.progress(),0.,1.),3),GOLD)
	elif active:
		for j in 3:
			strip.draw_circle(Vector2(152.+j*9.,19.),1.6,JADE)

func _pilot()->SagaUnit:
	var u:=battle._active
	if is_instance_valid(u) and u.faction==0 and u.is_hero and u in battle.selection and course._alive(u) and not u.garrisoned:return u
	if course._alive(course.guest) and not course.guest.garrisoned:return course.guest
	for h:SagaUnit in battle.units:
		if h.faction==0 and h.is_hero and course._alive(h) and not h.garrisoned:return h
	return null

func _process(dt:float)->void:
	if not is_instance_valid(stage) or stage.released:return
	visible=battle.phase==SagaBattle.Phase.FIGHT and not stage.args.has("clean")
	if not visible:return
	if _sailing_focus.is_finite():_track_skiff(dt)
	refresh-=dt
	if refresh<=0. or course.channel>=0.:
		refresh=.085
		_update()

func _update()->void:
	position=battle.hud.campaign_objective_position().round()
	if battle.hud.touch_ui!=_touch:_switch_touch(battle.hud.touch_ui)
	if _touch:
		var bottom:float=battle.hud.command_panel_top()-96.
		if battle.hud._autocam_btn.visible:
			bottom=minf(bottom,battle.hud._autocam_btn.position.y-8.)
		scale=Vector2.ONE*clampf((bottom-position.y)/527.,.8,1.)
	var label:String=course.action_name()
	action.text=label if _touch else label+"  "+key_label
	action.disabled=course.channel>=.0
	action.tooltip_text=course.hint()
	var unit:=_pilot()
	var title:=Localize.text("演武")
	var tail:="" if _touch else "  "+fold_label
	var detail:="  "+unit.display_name if is_instance_valid(unit) else ""
	var prefix:=("▾ " if panel.visible else "▸ ")+title
	if prefix+detail+tail!=_fold_caption:
		_fold_caption=prefix+detail+tail
		if Ink.face(2).get_string_size(_fold_caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18 if _touch else 15).x>fold.size.x-6.:
			detail=""
		fold.text=prefix+detail+tail
	sandbox.refresh()
	var sig:="%d_%s_%s"%[course.step,label,course.hint()]
	if sig!=signature or course.channel>=0.:
		status.get_parent().queue_redraw()
		signature=sig
	if not panel.visible:return
	if not is_instance_valid(unit):
		panel.hide()
		return
	active_id=unit.entity_id
	panel_title.text="%s    Lv. %d"%[unit.display_name,unit.hero_level]
	balance.text="技能点 %d     生命 %d / %d"%[unit.skill_points,ceili(unit.hp),ceili(unit.max_hp)]
	drawer.down.disabled=unit.hero_level<=1
	drawer.up.disabled=unit.hero_level>=SagaUnit.HERO_MAX_LEVEL
	drawer.teacher.text="撤下教头" if course._alive(course.training_enemy) else "召来教头"
	for i in 4:
		var key:String=Roster.Keys[i]
		var less:Button=drawer["lower"+key]
		var more:Button=drawer["higher"+key]
		var has_slot:=i<unit.slot_count()
		for node in [rows[i],bindings[i],less,more]:node.visible=has_slot
		if not has_slot:continue
		var slot:Dictionary=unit.ability_slots[i]
		var data:Dictionary=battle.ability_def(slot.id)
		rows[i].text="%s  %d/3"%[Localize.text(data.name),slot.rank]
		var gate:int=[6,8,10][mini(slot.rank,2)] if i==unit.slot_count()-1 and i>0 else [1,3,5][mini(slot.rank,2)]
		if _touch and slot.rank<3 and unit.hero_level<gate:
			rows[i].text+="  Lv%d"%gate
		less.disabled=slot.rank<=0
		more.disabled=not unit.can_learn(i)
		more.tooltip_text="已满级" if slot.rank==3 else "需英雄 %d 级，消耗 1 技能点"%gate
		less.tooltip_text="退回 1 技能点"

func toggle()->void:
	if battle.phase!=SagaBattle.Phase.FIGHT or get_tree().paused:return
	sandbox.close()
	panel.visible=not panel.visible
	_update()

func locate()->void:
	var where:Vector2=course.spot()/16.
	stage.eye.center=where
	stage.eye.tick(.0)

func issue()->void:
	if not course.issue(battle):return
	# 只在玩家主动下达出港令时跟拍。切选、拖屏和重新下令均交还镜头。
	_sailing_focus=Vector2.INF
	if course.step==course.Phase.APPROACH and course.requested and not stage.args.has("clean"):
		_sailing_focus=course.boat.position/16.
		stage.eye.center=_sailing_focus
		stage.eye.reframe(.0)
	_update()

func _track_skiff(dt:float)->void:
	if course.step!=course.Phase.APPROACH or not course._alive(course.boat) or course.boat not in battle.selection \
			or course.boat._order_serial!=course.watch_order or not stage.eye.center.is_equal_approx(_sailing_focus):
		_sailing_focus=Vector2.INF
		return
	if get_tree().paused:return
	# 在船头留出水面，使火船和连环船在下令举火前就能同时看见。
	var ahead:Vector2=(course.spot()-course.boat.position).limit_length(96.)
	var focus:Vector2=(course.boat.position+ahead+Vector2(32.,.0))/16.
	_sailing_focus=_sailing_focus.lerp(focus,1.-exp(-6.*dt))
	stage.eye.center=_sailing_focus

func follow()->void:
	var hero:=_pilot()
	if hero:battle.focus_unit(hero)

func adjust(key:String,slot:=-1)->void:
	var hero:=_pilot()
	if not hero or active_id!=hero.entity_id:return
	if Coach.command(battle,hero,key,slot):_update()

func spar()->void:
	if course.summon_teacher(battle,_pilot()):_update()

func save()->Dictionary:
	return Book.save(stage)

func _input(event:InputEvent)->void:
	if not visible or not is_instance_valid(stage) or stage.released or get_tree().paused or battle.phase!=SagaBattle.Phase.FIGHT:return
	if sandbox.handle_event(event):
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo or get_viewport().gui_get_focus_owner() is LineEdit:return
	var code:int=event.keycode
	if (event.ctrl_pressed or event.meta_pressed) and not event.alt_pressed and code==KEY_S:
		var result:=save()
		battle.msg(result.message)
	elif event.ctrl_pressed or event.meta_pressed or event.shift_pressed:return
	elif code==KEY_J and event.alt_pressed==key_label.begins_with("Alt"):
		issue()
	elif code==KEY_U and event.alt_pressed==fold_label.begins_with("Alt"):
		toggle()
	elif code==KEY_F9 and code not in Settings.keybinds.values() and not event.alt_pressed:
		if Book.exists():
			battle._open_pause()
			battle.hud._request_pause_action("exercise_load")
		else:
			battle.msg("还没有演武进度。按 Ctrl + S 保存。")
	else:return
	get_viewport().set_input_as_handled()

func _mark()->void:
	if not visible or stage.released or not stage.ready_for_orders or course.step>=5:return
	var pen:Node2D=stage.marks
	var center:Vector2=course.spot()
	if course.step==2 and course._alive(course.boat):center=course.boat.position
	var origin:Vector3=stage.region.world(center)+Vector3.UP*.14
	if stage.eye.is_position_behind(origin):return
	var pixels:Vector2=stage.eye.unproject_position(origin)
	var box:=get_viewport().get_visible_rect()
	if not box.grow(160.).has_point(pixels):return
	var color:=Color("ffad5a") if course.step==2 else GOLD
	var ring:=PackedVector2Array()
	for i in 49:
		var p:Vector2=center+Vector2.from_angle(TAU*i/48.)*course.reach()
		var q:Vector3=stage.region.world(p)+Vector3.UP*.13
		if stage.eye.is_position_behind(q):return
		ring.append(stage.eye.unproject_position(q))
	pen.draw_polyline(ring,Color(Color("0f2221"),.56),3.,true)
	pen.draw_polyline(ring,Color(color,.84),1.45,true)
	var tip:=pixels-Vector2(0.,21.+2.5*sin(stage.clock*3.))
	pen.draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-7,-10),tip+Vector2(0,-7),tip+Vector2(7,-10)]),color)
