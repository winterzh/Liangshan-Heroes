extends "res://chronicle/front/page.gd"

const MatchPage = preload("res://chronicle/front/skirmish.gd")
const Design = preload("res://chronicle/core/custom_config.gd")
const Plan = preload("res://chronicle/front/defense_plan.gd")
const RouteMap = preload("res://chronicle/front/defense_map.gd")
const TABS := ["开局","单位","技能","波次","我的配置","分享码"]
const CLEAR_WARNING := "将清空所有波次，保留兵种和规则，可撤销。再点一次确认。"
const TYPES := ["全部","英雄","步兵","远程","骑兵","工人","建筑"]
const LANES := Plan.LANES
const SkillInfo = preload("res://chronicle/defense/skill_info.gd")
const FIELDS := SkillInfo.FIELDS

var draft: Dictionary
var cfg: Dictionary
var baseline: Dictionary
var listing: Control
var query := ""
var confirm := ""
var tab := 0
var wave := 0
var picker := -1
var category := 0
var selection_name := ""
var carried: Dictionary
var code_box: TextEdit
var preview: Control
var group_note:Label
var live_summary: Label
var visible_names: Array
var focus_stat: SpinBox
var card_refs:={}

func build() -> void:
	header("自定义据守")
	label("编辑本局的开局资源、部队属性与来敌。",Rect2(516,65,564,53),20,QUIET)
	button("Guide","驻守军令",Rect2(1107,57,208,65) if touch_ui else Rect2(1107,66,208,48),home.defense_guide,"flat",false,"F1")
	if not home.state.has("draft"):
		var base:=Design.default_config()
		var initial: Dictionary=base.duplicate(true)
		if data.has("custom_config") and not home.state.get("custom_received",false):
			home.state.custom_received=true
			var result:=Design.prepare(data.custom_config,true)
			if result.ok:initial=result.config
			else:home.notice("上局配置无法载入，已打开默认草稿。")
		home.state.draft={"cfg":initial,"base":base,"tab":0,"wave":0,"picker":-1}
	draft=home.state.draft
	if draft.has("confirm_repair"):
		_confirm_repair()
		return
	if home.state.has("defense_load"):
		if home.state.defense_load:draft.tab=4
		elif draft.tab==4:draft.tab=0
		draft.picker=-1
		home.state.erase("defense_load")
	cfg=draft.cfg
	baseline=draft.base
	tab=int(draft.tab)
	wave=clampi(int(draft.wave),0,maxi(0,cfg.waves.size()-1))
	picker=-1 if cfg.waves.is_empty() else int(draft.picker)
	query=draft.get("query","")
	category=draft.get("category",0)
	for i in TABS.size():
		var area:=Rect2(95+185*i,145,173,66) if touch_ui else Rect2(95+185*i,156,173,48)
		button("Tab"+str(i),TABS[i],area,_switch.bind(i),"tab",tab==i)
	button("Reset","新建默认配置",Rect2(1250,145,246,66) if touch_ui else Rect2(1250,156,246,48),_restore,"quiet")
	match tab:
		0:_opening()
		1,2:_values("units" if tab==1 else "abilities")
		3:_waves()
		4:_saved()
		5:_codes()
	_footer()
	if focus_key=="":focus_key="Tab"+str(tab)

func _footer() -> void:
	label("草稿名" if tab==4 else "配置名",Rect2(96,762,101,58),21,GOLD)
	var title:=input("Name",cfg.name,Rect2(193,757,374,65) if touch_ui else Rect2(193,764,374,52),"输入名称后保存")
	title.max_length=Design.NAME_LIMIT
	title.text_changed.connect(_rename)
	button("SaveCopy","另存草稿" if tab==4 else "另存副本",Rect2(586,760,165,60),_save.bind(true),"quiet").tooltip_text="" if touch_ui else DesktopHost.hint("Ctrl + Shift + S")
	button("Save","保存草稿" if tab==4 else "保存配置",Rect2(768,760,198,60),_save.bind(false)).tooltip_text="" if touch_ui else DesktopHost.hint("Ctrl + S")
	button("Briefing","战前简报",Rect2(985,760,206,60),_briefing)
	button("Launch","开始据守",Rect2(1211,758,284,64),_launch,"red",false,"",null,24)
	nodes.Launch.disabled=cfg.waves.is_empty()
	nodes.Briefing.disabled=cfg.waves.is_empty()
	if tab==4:
		nodes.Launch.disabled=carried.is_empty() or carried.waves.is_empty()
		nodes.Briefing.disabled=carried.is_empty() or carried.waves.is_empty()
		nodes.Launch.text=words("按所选配置出征")

func locate_deployment(design:Dictionary, issue:Dictionary, from_editor:bool, existing:bool) -> void:
	# Reading a different save or replay may replace an unsaved draft. Ask
	# before doing that. Selecting a value in the current design is lossless.
	if existing and not (from_editor and tab!=4) and cfg!=design:
		draft.confirm_repair={"design":design,"issue":issue,"from_editor":from_editor}
		refresh("KeepDraft")
		return
	_repair(issue,design if not existing else {})

func _confirm_repair() -> void:
	var pending:Dictionary=draft.confirm_repair
	label("出征前需要调整",Rect2(221,215,1158,71),39,GOLD,1,HORIZONTAL_ALIGNMENT_CENTER)
	var name_text:=label(pending.design.name,Rect2(241,310,1118,54),26,JADE,0,HORIZONTAL_ALIGNMENT_CENTER)
	name_text.text=pending.design.name
	label(_issue_text(pending.issue),Rect2(190,382,1220,54),25,PAPER,2,HORIZONTAL_ALIGNMENT_CENTER)
	label("载入此配置会替换当前草稿的未保存修改。可先返回另存草稿。",Rect2(127,478,1346,55),21,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
	button("KeepDraft","取消",Rect2(479,605,276,66),home.back)
	button("LoadRepair","载入并定位",Rect2(804,605,319,66),_repair.bind(pending.issue,pending.design),"red")
	focus_key="KeepDraft"

func _repair(issue:Dictionary, design:Dictionary) -> void:
	if not design.is_empty():
		_replace_draft(design)
	draft.erase("confirm_repair")
	draft.focus_issue=issue
	draft.wave=issue.wave
	var area:=String(issue.get("section","units"))
	draft[area]=issue.id
	draft.tab=2 if area=="abilities" else 1
	draft.query=issue.id
	draft.category=0
	draft.picker=-1
	refresh()

func _focus() -> void:
	if touch_ui:return
	if is_inside_tree() and is_instance_valid(focus_stat):
		var edit:=focus_stat.get_line_edit()
		edit.grab_focus()
		edit.select_all()
	else:
		super._focus()

func _rename(value: String) -> void:
	cfg.name=value
	_clear_confirmation()
	if tab==5 and is_instance_valid(at("CopyCode")):
		code_box.text=""
		live_summary.text=words("配置名已更改，请更新分享码。")
		nodes.CopyCode.disabled=false
		nodes.CopyCode.text=words("更新并复制")
		nodes.CopyCode.queue_redraw()

func _clear_confirmation() -> void:
	if confirm=="":return
	_dismiss_clear_warning()
	confirm=""
	var labels:={"Save":"保存草稿" if tab==4 else "保存配置","Reset":"新建默认配置",
		"RestoreValues":"恢复本项","LoadSelected":"载入编辑","ClearAll":"清空波次"}
	for key in labels:
		var btn:=at(key) as Button
		if is_instance_valid(btn):
			btn.text=words(labels[key])
			btn.queue_redraw()

func paint() -> void:
	footer_line(731.)
	if draft.has("confirm_repair"):return
	if tab in [1,2,3,4]:
		body.draw_line(Vector2(537,231),Vector2(537,702),Color("75978396"),1.3,true)
	elif tab==0:
		body.draw_line(Vector2(815,229),Vector2(815,700),Color("75978389"),1.3,true)

func _switch(index: int) -> void:
	draft.tab=index
	draft.query=""
	draft.picker=-1
	draft.category=0
	refresh("Tab"+str(index))

func _opening() -> void:
	section("开局资源",97,236,500)
	var fields:=[
		["start_gold","初始金钱",2000],["start_wood","初始木材",1200],
		["pop_cap","人口上限",200],["hero_cap","英雄上限",Design.MAX_HEROES]
	]
	for i in fields.size():
		var row: Array=fields[i]
		var field:=String(row[0])
		var y:=297.+i*88.
		label(row[1],Rect2(110,y,176,50),21,PAPER)
		var max_value:=Design.MAX_HEROES if field=="hero_cap" else Design.MAX_VALUE
		var entry:=number(field,cfg[field],0,max_value,1,Rect2(596,y,180,62 if touch_ui else 47),_opening_value.bind(field,int(row[2])))
		if touch_ui:entry.set_meta("touch_title",words(row[1]))
		var bar:=Rect2(285,y,279,62) if touch_ui else Rect2(285,y+9,279,33)
		slider("Scale_"+field,cfg[field],0,maxi(int(row[2]),int(cfg[field])),1,bar,_slide.bind(entry))
		rule(108,y+68,659)
	label("可拖动或输入。英雄上限为 0 时不限人数，仍需人口。",Rect2(110,650,662,47),18,QUIET)
	section("三路来敌",853,236,453)
	button("OpenWaves","调整波次",Rect2(1307,226,181,62) if touch_ui else Rect2(1307,233,181,47),_switch.bind(3),"quiet")
	if cfg.waves.is_empty():
		label("空白草稿",Rect2(855,315,617,53),27,GOLD)
		label("尚无波次。添加一波后即可试战。",Rect2(856,382,612,105),21,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
		button("Modifiers","战局设置",Rect2(1274,626,208,63 if touch_ui else 52),_adjust)
		return
	var plan:=Plan.new(_request(cfg))
	var snapshot:=plan.forecast(0)
	var map:=RouteMap.new()
	map.setup(body,Rect2(853,297,435,248),words,snapshot)
	label(words("共 %d 波")%plan.total,Rect2(1312,315,188,57),27,GOLD,0)
	label("首波备战",Rect2(1312,389,176,38),19,QUIET)
	label(words("%s 秒")%Plan.seconds(snapshot.delay),Rect2(1312,430,187,57),26,PAPER,0)
	label(words("首波共 %d 个单位，含 %d 辆投石车。")%[snapshot.total,snapshot.siege],Rect2(856,566,621,46),20,PAPER)
	var scale:=words("敌方 ×%s    英雄 ×%s")%[Plan.seconds(plan.scale),Plan.seconds(plan.hero_scale)]
	label(scale,Rect2(856,625,394,52),20,JADE)
	button("Modifiers","战局设置",Rect2(1274,626,208,63 if touch_ui else 52),_adjust)

func _adjust() -> void:
	if home.state.get("preset",30)==-1:home.state.preset=30
	home.revisit("defense","Custom")

func _slide(value: float, entry: SpinBox) -> void:
	entry.value=value

func _opening_value(value: float, field: String, limit: int) -> void:
	_clear_confirmation()
	cfg[field]=int(value)
	var track:=at("Scale_"+field) as HSlider
	if track and not is_equal_approx(track.value,value):
		# Shrinking a Range clamps its previous value and emits value_changed.
		# Move its thumb first when possible so it cannot overwrite the typed amount.
		if value<=track.max_value:track.set_value_no_signal(value)
		track.max_value=maxi(limit,int(value))
		track.set_value_no_signal(value)

func _category(id: String) -> int:
	var unit: Dictionary=catalog.units.get(id,{})
	if unit.get("building",false):return 6
	if Plan.Beachheads.is_hero(id):return 1
	if unit.get("worker",false):return 5
	if unit.get("cavalry",false):return 4
	if unit.get("ranged",false):return 3
	return 2

func _search_area() -> void:
	var search:=input("Search",query,Rect2(97,225,411,62) if touch_ui else Rect2(97,231,411,47),"名称或代号" if touch_ui else "名称或代号    Ctrl + F")
	search.text_changed.connect(_search)
	search.text_submitted.connect(_pick_first)
	if tab!=2:
		for i in TYPES.size():
			var area:=Rect2(95+60*i,292,57,41)
			if touch_ui:area=Rect2(95+105*i,293,100,59) if i<4 else Rect2(95+140*(i-4),357,135,59)
			var chip:=button("Type"+str(i),TYPES[i],area,_filter.bind(i),"tab",category==i,"",null,17)
			chip.tooltip_text=words(TYPES[i])
		listing=scroll("List",Rect2(94,424,423,287) if touch_ui else Rect2(94,349,423,357))
	else:
		listing=scroll("List",Rect2(94,297,423,409))
	_search(query)

func _pick_first(_query:String) -> void:
	for child in listing.get_children():
		if child is Button and String(child.name).begins_with("Pick_"):
			child.pressed.emit()
			break

func _filter(value: int) -> void:
	category=value
	draft.category=value
	for i in TYPES.size():choose("Type"+str(i),i==category)
	_search(query)

func _search(value: String) -> void:
	_clear_confirmation()
	query=value
	draft.query=value
	var needle:=value.strip_edges().to_lower()
	clear_children(listing)
	var y:=0.
	var key:="abilities" if tab==2 else "units"
	var buckets:=[[],[],[],[],[],[],[]]
	for id in cfg[key]:
		var bucket:=0 if tab==2 else _category(id)
		if category>0 and category!=bucket:continue
		var title:=str(cfg[key][id].name)
		if needle!="" and not (title+" "+words(title)+" "+id).to_lower().contains(needle):continue
		buckets[bucket].append(id)
	for i in buckets.size():
		var matches: Array=buckets[i]
		if matches.is_empty():continue
		if i>0 and category==0:
			section(words(TYPES[i])+"   "+str(matches.size()),4,y,377,listing)
			y+=43.
		matches.sort()
		for id in matches:
			var title:=str(cfg[key][id].name)
			var chosen: bool=id==draft.get(key,"")
			if picker>=0:chosen=cfg.waves[wave].groups[picker][0]==id
			var row:=button("Pick_"+id,title,Rect2(0,y,391,63 if touch_ui else 46),_pick.bind(key,id),"row",chosen,"",listing,20)
			row.tooltip_text=words(title)+"  ·  "+id
			if id=="guan_zhanchuan":row.tooltip_text+="\n"+words(Plan.ESCORT_NOTE)
			y+=65. if touch_ui else 47.
	if y==0:
		label("未找到匹配项",Rect2(0,0,375,68),21,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER,listing)
	listing.custom_minimum_size.y=y
	at("List").scroll_vertical=0
	if needle.is_empty():
		var selected_id:=String(draft.get(key,""))
		if picker>=0:selected_id=cfg.waves[wave].groups[picker][0]
		_reveal_match.call_deferred(selected_id)

func _reveal_match(id:String) -> void:
	if is_inside_tree() and query=="" and is_instance_valid(at("Pick_"+id)):
		at("List").ensure_control_visible(at("Pick_"+id))

func _pick(key: String, id: String) -> void:
	if picker>=0:
		cfg.waves[wave].groups[picker][0]=id
		_picker(-1)
		return
	draft[key]=id
	refresh("Pick_"+id)

func _values(key: String) -> void:
	if not cfg[key].has(draft.get(key,"")):
		draft[key]="lin_chong" if key=="units" else "lin_thrust"
	if not cfg[key].has(draft[key]):draft[key]=cfg[key].keys().front()
	var id:=str(draft[key])
	var row: Dictionary=cfg[key][id]
	var base: Dictionary=baseline[key][id]
	_search_area()
	var art=get_node_or_null("/root/Art")
	var shown:=false
	if key=="units":
		shown=is_instance_valid(portrait(id,Rect2(574,226,76,76)))
	elif art:
		var tex: Texture2D=art.ability_icon_texture(art.ability_icon_path(id))
		if tex:
			var unit:=Control.new()
			unit.mouse_filter=MOUSE_FILTER_IGNORE
			body.add_child(unit)
			Ink.at(unit,Rect2(576,227,74,74))
			unit.draw.connect(_draw_face.bind(unit,tex))
			shown=true
	var x:=674. if shown else 578.
	label(row.name,Rect2(x,226,540,43),26,GOLD,0)
	var hint:=words(TYPES[_category(id)])+"    ·    "+id if key=="units" else id
	label(hint,Rect2(x,269,550,30),17,QUIET)
	button("RestoreValues","恢复本项",Rect2(1261,235,221,64 if touch_ui else 51),_reset_row.bind(key,id),"quiet")
	var fields:=scroll("Fields",Rect2(576,329,921,320))
	var index:=0
	var columns: Array=Design.UNIT_FIELDS if key=="units" else ["cd","radius"]
	for field in columns:
		var name_text:=String(FIELDS.get(field,field))
		if key=="abilities" and field=="cd":
			if row.has("charge_recovery"):
				_card(fields,index,row,"charge_recovery",base.charge_recovery,"每点充能（秒）",row)
			elif row.has("cd_ranks") and not row.cd_ranks.is_empty():
				_card(fields,index,row.cd_ranks,0,base.cd_ranks[0],"冷却 · 1 级（秒）",row)
			else:
				_card(fields,index,row,"cd",base.cd,"冷却（秒）")
		else:
			_card(fields,index,row,field,base[field],name_text)
		index+=1
	if row.has("cd_ranks") and not row.has("charge_recovery"):
		for n in range(1,row.cd_ranks.size()):
			_card(fields,index,row.cd_ranks,n,base.cd_ranks[n],words("冷却 · %d 级（秒）")%(n+1))
			index+=1
	if row.has("effect"):
		var eff: Dictionary=row.effect
		for field in eff:
			var stem:=String(field).trim_suffix("_ranks")
			var name_text:=SkillInfo.caption(stem)
			if eff[field] is Array and not eff[field].is_empty() and eff[field].all(func(v):return v is float or v is int):
				for n in eff[field].size():
					_card(fields,index,eff[field],n,base.effect[field][n],words(name_text)+" · "+str(n+1),{},str(field))
					index+=1
			elif eff[field] is float or eff[field] is int:
				_card(fields,index,eff,field,base.effect[field],name_text)
				index+=1
	fields.custom_minimum_size.y=ceilf(index/2.)*(145. if touch_ui else 104.)
	var hint_text:="横拖刻度条调整，轻点数值输入或恢复默认值。金线标记默认值。" if touch_ui else "金线标记默认值。拖动刻度条调整，双击恢复这一项，也可在框内输入。"
	var tip:=label(hint_text,Rect2(576,658,889,59),19,QUIET)
	if draft.has("focus_issue"):
		var issue:Dictionary=draft.focus_issue
		draft.erase("focus_issue")
		focus_stat=card_refs.get(issue.field+"_"+str(issue.rank_index) if issue.has("rank_index") else issue.field)
		if not is_instance_valid(focus_stat):return
		focus_key=String(focus_stat.name)
		focus_stat.value_changed.connect(_repair_hint.bind(tip,issue))
		_repair_hint(focus_stat.value,tip,issue)
		at("Fields").ensure_control_visible.call_deferred(focus_stat)

func _issue_text(issue:Dictionary) -> String:
	if issue.get("section","")=="abilities":
		var rank_text:=words("等级 %d")%(int(issue.rank_index)+1)+" · " if issue.has("rank_index") else ""
		return words(str(Defs.ABILITIES[issue.id].name))+" · "+rank_text+words(issue.error)
	if issue.has("note"):
		return words(str(Defs.UNITS[issue.id].name))+" · "+words(issue.note)
	return words(issue.error)

func _repair_hint(value:float, tip:Label, issue:Dictionary) -> void:
	var ok:bool=value>=.01 if issue.field=="speed" else value>0.
	if issue.get("section","")=="abilities":
		var updated:=Design.SkillLimits.diagnose(issue.id,cfg.abilities[issue.id])
		ok=updated.get("field","")!=issue.field or updated.get("rank_index",-1)!=issue.get("rank_index",-1)
	var tone:=JADE if ok else Color("ffc19c")
	tip.text=words("已调整，可再次出征。已保存的配置不会自动更新。") if ok else _issue_text(issue)+words(" 轻点数值可修改或恢复默认值。" if touch_ui else " 请修改选中项，或双击刻度条恢复默认值。")
	tip.tooltip_text=tip.text
	tip.mouse_filter=MOUSE_FILTER_PASS
	tip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tip.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	tip.add_theme_constant_override("line_spacing",1)
	tip.max_lines_visible=2
	tip.add_theme_font_size_override("font_size",fit(tip.text,1610,19,2,15))
	tip.add_theme_color_override("font_color",tone)
	focus_stat.get_line_edit().add_theme_color_override("font_color",tone)

func _card(holder: Control, i: int, target: Variant, field: Variant, base_value: float, caption: String, sync_cd:Dictionary={}, parent_key:="") -> void:
	var x:=(i%2)*449.
	var y:=floorf(i/2.)*(145. if touch_ui else 104.)
	var key:=str(field) if parent_key.is_empty() else parent_key
	var quiet:=false
	var extra:=""
	var quantity:=false
	if tab==1 and key=="hp":extra=words("生命须大于 0。")
	if tab==1 and key=="speed":
		quiet=bool(Defs.UNITS.get(draft.units,{}).get("building",false))
		extra=words("固定建筑无法移动。") if quiet else words("出征时移速至少为 0.01。")
	if tab==2:
		var data:Dictionary=cfg.abilities[draft.abilities].get("effect",{})
		quiet=SkillInfo.inactive(draft.abilities,key,data)
		extra=words(Design.SkillLimits.note(key,str(data.get("kind",""))))
		quantity=key in ["count","beast_count"] and data.get("kind","") in ["summon","beast_stampede"]
		if quiet:extra=words("保留的兼容字段。当前技能不读取此项。")
	var line:=label(caption,Rect2(x,y,219,42),20,QUIET if quiet else PAPER,2,HORIZONTAL_ALIGNMENT_LEFT,holder)
	line.tooltip_text=words(caption)+("\n"+extra if extra!="" else "")
	line.mouse_filter=MOUSE_FILTER_PASS
	var base_label:=label(words("默认")+"  "+String.num(base_value,3),Rect2(x,y+43,223,32),17,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,holder)
	base_label.tooltip_text=str(field)
	var gauge:=Control.new()
	if quantity:gauge.set_meta("quantity",true)
	gauge.name="Gauge"+str(i)
	nodes[String(gauge.name)]=gauge
	gauge.mouse_filter=MOUSE_FILTER_PASS
	gauge.mouse_default_cursor_shape=CURSOR_HSIZE
	gauge.tooltip_text=words("横拖刻度条调整，轻点数值输入或恢复默认值。金线标记默认值。" if touch_ui else "拖动调整，双击恢复默认值。")
	holder.add_child(gauge)
	Ink.at(gauge,Rect2(x,y+73,417,61 if touch_ui else 27))
	gauge.draw.connect(_paint_gauge.bind(gauge,target,field,base_value))
	var entry:=number("Value"+str(i),target[field],0.,Design.MAX_VALUE,.001,Rect2(x+222,y+9,197,62 if touch_ui else 49),_set_number.bind(target,field,gauge,sync_cd),holder)
	if touch_ui:
		entry.set_meta("touch_title",words(caption))
		entry.set_meta("touch_base",base_value)
	card_refs[key]=entry
	if not parent_key.is_empty():card_refs[key+"_"+str(field)]=entry
	if extra!="":
		gauge.tooltip_text=extra+"\n"+gauge.tooltip_text
		entry.get_line_edit().tooltip_text=extra
	if quiet:
		entry.editable=false
		entry.modulate.a=.57
		base_label.text=words("未启用")
		base_label.tooltip_text=extra
		base_label.mouse_filter=MOUSE_FILTER_PASS
		gauge.modulate.a=.42
		gauge.tooltip_text=extra
		gauge.mouse_default_cursor_shape=CURSOR_ARROW
	else:
		gauge.gui_input.connect(_gauge_input.bind(gauge,entry,base_value))
		if touch_ui:gauge.set_meta("touch_scrub",_touch_gauge.bind(gauge,entry,base_value))

func _touch_gauge(phase:String,pos:Vector2,track:Control,entry:SpinBox,base:float)->void:
	if phase=="end":
		if track.has_meta("drag_limit"):track.remove_meta("drag_limit")
		track.queue_redraw()
		return
	if phase=="begin":
		var maximum:=_scale_limit(track,base,entry.value)
		if track.has_meta("quantity"):maximum=minf(Design.SkillLimits.GROUP,maximum)
		track.set_meta("drag_limit",maximum)
	_set_gauge(pos.x,track,entry,base)

func _scale_limit(track:Control, base:float, current_value:float) -> float:
	if track.has_meta("drag_limit"):return float(track.get_meta("drag_limit"))
	return minf(Design.MAX_VALUE,maxf(1.,maxf(base*2.,current_value)))

func _gauge_input(event:InputEvent, track:Control, entry:SpinBox, base:float) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		track.accept_event()
		if event.double_click:
			if track.has_meta("drag_limit"):track.remove_meta("drag_limit")
			entry.value=base
			track.queue_redraw()
			return
		if not event.pressed:
			if track.has_meta("drag_limit"):track.remove_meta("drag_limit")
			track.queue_redraw()
			return
		var maximum:=_scale_limit(track,base,entry.value)
		if track.has_meta("quantity"):maximum=minf(Design.SkillLimits.GROUP,maximum)
		track.set_meta("drag_limit",maximum)
	elif event is InputEventMouseMotion and track.has_meta("drag_limit"):
		if (event.button_mask&MOUSE_BUTTON_MASK_LEFT)==0:
			track.remove_meta("drag_limit")
			track.queue_redraw()
			return
		track.accept_event()
	else:
		return
	_set_gauge((event as InputEventMouse).position.x,track,entry,base)

func _set_gauge(x:float,track:Control,entry:SpinBox,base:float)->void:
	var limit:=float(track.get_meta("drag_limit"))
	var amount:=clampf(x/maxf(1.,track.size.x),0.,1.)*limit
	var step:=1. if base>=10. and floorf(base)==base else .001
	entry.value=clampi(roundi(amount),1,Design.SkillLimits.GROUP) if track.has_meta("quantity") else snappedf(amount,step)

func _paint_gauge(track: Control, target: Variant, field: Variant, base: float) -> void:
	var current_value:=float(target[field])
	var peak:=_scale_limit(track,base,current_value)
	var amount:=track.size.x*clampf(current_value/peak,0.,1.)
	var normal:=track.size.x*base/peak
	var tone:=QUIET if is_equal_approx(current_value,base) else JADE if current_value>base else Color("ed9e7d")
	if touch_ui:
		var mid:=track.size.y*.5
		track.draw_rect(Rect2(0,mid-4.,track.size.x,8),Color("385656"))
		track.draw_rect(Rect2(0,mid-4.,amount,8),tone)
		track.draw_circle(Vector2(amount,mid),11.,tone,true,-1.,true)
		track.draw_line(Vector2(normal,mid-16.),Vector2(normal,mid+16.),GOLD,2.)
		return
	track.draw_rect(Rect2(0,11,track.size.x,5),Color("385656"))
	track.draw_rect(Rect2(0,11,amount,5),tone)
	track.draw_line(Vector2(normal,4),Vector2(normal,23),GOLD,2.)
	track.draw_circle(Vector2(amount,13.5),5.5,tone,true,-1.,true)

func _set_number(value: float, target: Variant, field: Variant, gauge: Control, sync_cd:Dictionary) -> void:
	_clear_confirmation()
	target[field]=value
	if not sync_cd.is_empty():sync_cd.cd=value
	gauge.queue_redraw()

func _reset_row(key: String, id: String) -> void:
	if confirm!="row"+id:
		_clear_confirmation()
		confirm="row"+id
		nodes.RestoreValues.text=words("确认恢复")
		nodes.RestoreValues.queue_redraw()
		return
	cfg[key][id]=baseline[key][id].duplicate(true)
	refresh("Pick_"+id)

func _wave_label(index: int) -> String:
	var item: Dictionary=cfg.waves[index]
	return words("第 %02d 波    %s 秒    ·    %d 组")%[index+1,Plan.seconds(item.t),item.groups.size()]

func _waves() -> void:
	if cfg.waves.is_empty():
		section("空白草稿",95,237,393)
		button("InsertWave","新增",Rect2(97,316,402,68 if touch_ui else 53),_insert.bind(false))
		label("尚无波次。添加一波后即可试战。",Rect2(578,292,837,105),22,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
		if draft.has("removed") and draft.removed.has("batch"):
			if touch_ui:button("Undo","撤销删除",Rect2(97,399,402,68),_undo_wave)
			else:label(words("按 Ctrl + Z 恢复已清空的 %d 波。")%draft.removed.batch.size(),Rect2(578,415,837,71),20,GOLD)
		return
	var item: Dictionary=cfg.waves[wave]
	if picker>=0:
		_search_area()
		section(words("选择第 %d 组兵种")%(picker+1),572,236,600)
		button("CancelPick","取消",Rect2(1298,233,200,64 if touch_ui else 48),_picker.bind(-1))
		var map:=RouteMap.new()
		map.setup(body,Rect2(575,315,450,258),words,Plan.new(_request(cfg)).forecast(wave))
		var group: Array=item.groups[picker]
		label(catalog.display(group[0]),Rect2(1051,323,421,58),29,GOLD,0)
		label(words(LANES[int(group[2])])+"   ×"+str(group[1]),Rect2(1051,397,427,43),24,PAPER)
		var note:=Plan.ESCORT_NOTE if group[0]=="guan_zhanchuan" else "从左侧选择新兵种，数量与来路保持不变。"
		label(note,Rect2(1051,466,436,123),20,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
		label("建筑只作固定支援，不计入清敌目标。出征时兵组生命须大于 0，非建筑移速至少为 0.01。",Rect2(577,604,901,91),19,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
		return
	var wave_h:=68. if touch_ui else 55.
	var rows:=scroll("Waves",Rect2(95,232,419,261 if touch_ui else 279),cfg.waves.size()*wave_h-3.)
	for i in cfg.waves.size():
		button("Wave"+str(i),_wave_label(i),Rect2(0,wave_h*i,395,wave_h-3.),_wave.bind(i),"row",i==wave,"",rows,20)
	var clear_box:=Rect2(96,501,195,62) if touch_ui else Rect2(96,517,406,47)
	button("ClearAll","清空波次",clear_box,_clear_all,"quiet").tooltip_text=words(CLEAR_WARNING)
	if touch_ui:button("Undo","撤销删除",Rect2(307,501,195,62),_undo_wave,"quiet").disabled=not draft.has("removed")
	button("Earlier","前移一波",Rect2(96,570,195,62) if touch_ui else Rect2(96,577,195,48),_move_wave.bind(-1),"quiet").disabled=wave==0
	button("Later","后移一波",Rect2(307,570,195,62) if touch_ui else Rect2(307,577,195,48),_move_wave.bind(1),"quiet").disabled=wave+1==cfg.waves.size()
	var insert_h:=64 if touch_ui else 51
	button("InsertWave","新增",Rect2(97,647,126,insert_h),_insert.bind(false))
	button("CopyWave","复制",Rect2(235,647,126,insert_h),_insert.bind(true))
	var remove:=button("DeleteWave","删除",Rect2(373,647,126,insert_h),_delete_wave)
	remove.disabled=cfg.waves.size()<=1
	if not touch_ui:remove.tooltip_text=words("清空波次" if remove.disabled else "按 Ctrl + Z 恢复最近删除的一波。")
	label(words("第 %02d 波")%(wave+1),Rect2(574,230,177,52),29,GOLD,0)
	label("首波备战（秒）" if wave==0 else "间隔（秒）",Rect2(755,231,167,48),19,PAPER,2,HORIZONTAL_ALIGNMENT_RIGHT)
	number("Delay",item.t,0,Design.MAX_VALUE,.001,Rect2(939,224,183,62) if touch_ui else Rect2(939,232,183,47),_delay)
	label("投石车",Rect2(1175,231,136,48))
	number("Cata",item.get("cata",1),0,Design.MAX_SIEGE,1,Rect2(1324,224,165,62) if touch_ui else Rect2(1324,232,165,47),_siege)
	if touch_ui:
		nodes.Delay.set_meta("touch_title",words("首波备战（秒）" if wave==0 else "间隔（秒）"))
		nodes.Cata.set_meta("touch_title",words("投石车"))
	label("军情",Rect2(576,294,116,47))
	var message:=input("Message",str(item.get("msg","")),Rect2(702,292,787,60) if touch_ui else Rect2(702,294,787,47),"波次预告",null,0)
	message.text_changed.connect(func(text: String):
		_clear_confirmation()
		item.msg=text)
	for col in [["兵种",576,231],["数量",842,138],["出兵口",1015,164],["敌将技能等级",1201,155]]:
		label(col[0],Rect2(col[1],353,col[2],40),20,QUIET)
	var cell_h:=65. if touch_ui else 47.
	var list:=scroll("Groups",Rect2(570,406,930,181),maxf(0.,item.groups.size()*(cell_h+14.)-14.))
	for i in item.groups.size():
		var group: Array=item.groups[i]
		var y:float=i*(cell_h+14.)
		var troop:=button("Group"+str(i),catalog.display(group[0]),Rect2(3,y,247,cell_h),_picker.bind(i),"tab",false,"",list)
		if group[0]=="guan_zhanchuan":troop.tooltip_text=words(Plan.ESCORT_NOTE)
		var count:=number("Count"+str(i),group[1],1,Design.MAX_TROOPS,1,Rect2(268,y,150,cell_h),_group_value.bind(group,1),list)
		button("Lane"+str(i),_lane_name(int(group[2])),Rect2(437,y,168,cell_h),_lane.bind(i),"flat",false,"",list)
		var rank:=number("Rank"+str(i),group[3],0,2,1,Rect2(625,y,145,cell_h),_group_value.bind(group,3),list)
		if touch_ui:
			count.set_meta("touch_title",words("数量")+"    ·    "+words(catalog.display(group[0])))
			rank.set_meta("touch_title",words("敌将技能等级")+"    ·    "+words(catalog.display(group[0])))
		rank.tooltip_text=words("只影响敌将。零级不施放主动技能。")
		if not Plan.Beachheads.has_kit(group[0]):
			rank.modulate.a=.62
			rank.tooltip_text=words("无主动技能")+" · "+words("未使用的数值仍会随配置保存。")
		rank.get_line_edit().tooltip_text=rank.tooltip_text
		button("Remove"+str(i),"移除",Rect2(788,y,106,cell_h),_remove_group.bind(i),"quiet",false,"",list,19)
	if item.groups.is_empty():
		label("本波未编入兵组。",Rect2(582,439,839,69),23,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
	rule(573,600,916)
	live_summary=label("",Rect2(577,615,690,42),19,JADE)
	if item.groups.any(func(g):return g[0]=="guan_zhanchuan"):
		group_note=label("战船返航不计歼敌，轻点兵种查看掩护条件。" if touch_ui else "战船返航不计歼敌，悬停兵种查看掩护条件。",Rect2(577,665,693,39),19,QUIET)
	else:
		group_note=label("点出兵口换路。敌将技能设为 0 时不放主动技。",Rect2(577,665,693,39),19,QUIET)
	button("AddGroup","添加兵组",Rect2(1284,638,206,66 if touch_ui else 54),_add_group)
	_summary()
	at("Waves").call_deferred("ensure_control_visible",at("Wave"+str(wave)))

func _summary() -> void:
	_clear_confirmation()
	var key:="Wave"+str(wave)
	nodes[key].text=_wave_label(wave)
	nodes[key].queue_redraw()
	var plan:=Plan.new(_request(cfg))
	var info:=plan.forecast(wave)
	if group_note:
		if not group_note.has_meta("regular"):group_note.set_meta("regular",group_note.text)
		group_note.text=group_note.get_meta("regular")
		group_note.tooltip_text=""
		if plan.shore and (plan.shore.warnings or plan.crowded):
			var notes:=PackedStringArray()
			if plan.crowded:notes.append(words(Plan.CROWD_NOTE))
			for warning in plan.shore.warnings:notes.append(words(warning))
			if plan.shore.reserves.max()>0:
				var stats:=words("营位 %d/%d/%d")%plan.shore.tower_caps
				stats+=" · "+words("候补 %d")%plan.shore.reserves.reduce(func(a,n):return a+n,0)
				notes.push_back(stats)
			group_note.text=notes[0]
			group_note.tooltip_text="\n".join(notes)
			group_note.mouse_filter=MOUSE_FILTER_PASS
		group_note.add_theme_font_size_override("font_size",fit(group_note.text,686,19,2,15))
	var caption:=PackedStringArray()
	for lane in 3:
		caption.append(words(LANES[lane])+" ×"+str(info.lanes[lane]))
	live_summary.text="   ·   ".join(caption)
	if int(info.siege)>0:
		live_summary.text+="   "+words("含投石车")+" "+str(int(info.siege))
	live_summary.add_theme_font_size_override("font_size",fit(live_summary.text,687,20,2,16))
	live_summary.mouse_filter=MOUSE_FILTER_PASS
	live_summary.tooltip_text=live_summary.text+"\n"+words("已计入倍率。额外投石车来路随波次轮换。")

func _delay(value: float) -> void:
	cfg.waves[wave].t=value
	_summary()

func _siege(value: float) -> void:
	cfg.waves[wave].cata=int(value)
	_summary()

func _wave(index: int) -> void:
	draft.wave=index
	refresh("Wave"+str(index))

func _move_wave(offset: int) -> void:
	var destination:=clampi(wave+offset,0,cfg.waves.size()-1)
	if destination==wave:return
	var row: Dictionary=cfg.waves.pop_at(wave)
	cfg.waves.insert(destination,row)
	_wave(destination)

func _insert(copy: bool) -> void:
	if cfg.waves.is_empty() and copy:return
	var row: Dictionary=cfg.waves[wave].duplicate(true) if copy else {"t":30.,"cata":1,"msg":"新一波官军杀到！","groups":[["guan_dao",6,0,2]]}
	var pos:=0 if cfg.waves.is_empty() else wave+1
	cfg.waves.insert(pos,row)
	_wave(pos)

func _dismiss_clear_warning() -> void:
	if confirm=="empty" and is_instance_valid(home.info) and home.info.text==words(CLEAR_WARNING):
		home.info.hide()

func _clear_all() -> void:
	if cfg.waves.is_empty():return
	if confirm!="empty":
		_clear_confirmation()
		confirm="empty"
		nodes.ClearAll.text=words("再点确认清空")
		nodes.ClearAll.queue_redraw()
		if not tree_exiting.is_connected(_dismiss_clear_warning):tree_exiting.connect(_dismiss_clear_warning)
		home.notice(CLEAR_WARNING)
		return
	draft.removed={"index":wave,"batch":cfg.waves.duplicate(true)}
	cfg.waves.clear()
	draft.picker=-1
	draft.wave=0
	refresh("InsertWave")

func _delete_wave() -> void:
	if cfg.waves.size()<=1:return
	draft.removed={"index":wave,"value":cfg.waves.pop_at(wave)}
	_wave(mini(wave,cfg.waves.size()-1))
	home.notice("已删除本波。可点「撤销删除」恢复。" if touch_ui else "已删除本波。按 Ctrl + Z 可恢复。")

func _undo_wave() -> void:
	if not draft.has("removed"):return
	var restored: Dictionary=draft.removed
	draft.erase("removed")
	if restored.has("batch"):
		var sequence:Array=restored.batch
		sequence.append_array(cfg.waves)
		cfg.waves=sequence
		_wave(restored.index)
		home.notice(words("已撤销。")+"  "+words("共 %d 波")%sequence.size())
	else:
		var i:=mini(restored.index,cfg.waves.size())
		cfg.waves.insert(i,restored.value)
		_wave(i)
		home.notice(words("已恢复第 %d 波。")%(i+1))

func _picker(group: int) -> void:
	draft.picker=group
	draft.query=""
	draft.category=0
	refresh("Search" if group>=0 else "Group"+str(picker))

func back() -> bool:
	if draft.has("confirm_repair"):
		var return_here:bool=draft.confirm_repair.from_editor
		draft.erase("confirm_repair")
		if return_here:refresh("Launch")
		return return_here
	if picker>=0:
		_picker(-1)
		return true
	return false

func handle_key(event: InputEventKey) -> bool:
	if draft.has("confirm_repair"):return false
	if DesktopHost.shortcut(event) and event.keycode==KEY_F and at("Search"):
		at("Search").grab_focus()
		at("Search").select_all()
		return true
	if DesktopHost.shortcut(event) and event.keycode==KEY_S:
		_save(event.shift_pressed)
		return true
	var node:=get_viewport().gui_get_focus_owner()
	if node is LineEdit or node is TextEdit or picker>=0 or tab!=3:return false
	if DesktopHost.shortcut(event) and event.keycode==KEY_Z and draft.has("removed"):
		_undo_wave()
		return true
	if not cfg.waves.is_empty() and event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
		_wave(clampi(wave+(-1 if event.keycode==KEY_PAGEUP else 1),0,cfg.waves.size()-1))
		return true
	return false

func _group_value(value: float, group: Array, which: int) -> void:
	group[which]=int(value)
	_summary()

func _lane_name(index:int) -> String:
	return str(index)+"   "+words(LANES[index])

func _lane(index: int) -> void:
	var group: Array=cfg.waves[wave].groups[index]
	group[2]=(int(group[2])+1)%LANES.size()
	at("Lane"+str(index)).text=_lane_name(int(group[2]))
	at("Lane"+str(index)).queue_redraw()
	_summary()

func _add_group() -> void:
	var groups: Array=cfg.waves[wave].groups
	groups.append(["guan_dao",5,0,2])
	refresh("Group"+str(groups.size()-1))

func _remove_group(index: int) -> void:
	var groups: Array=cfg.waves[wave].groups
	groups.remove_at(index)
	refresh("AddGroup" if groups.is_empty() else "Group"+str(mini(index,groups.size()-1)))

func _names() -> Array:
	var names:=Design.list_saved()
	for row in data.get("custom_configs",[]):
		if row is Dictionary and row.get("name","")!="" and not row.name in names:
			names.append(row.name)
	return names

func _saved() -> void:
	visible_names=_names()
	preview=Control.new()
	preview.mouse_filter=MOUSE_FILTER_IGNORE
	body.add_child(preview)
	Ink.at(preview,Rect2(573,232,922,480))
	if visible_names.is_empty():
		section("本地配置",96,239,395)
		label("还没有保存的配置。",Rect2(106,309,406,55),21,QUIET)
		label("先给当前设计起个名字，再点下方的「保存草稿」。也可以导入分享码。",Rect2(611,321,805,141),23,PAPER,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
		button("StartEditing","编辑当前配置",Rect2(609,468,260,59),_switch.bind(0))
		button("ToImport","导入码",Rect2(887,468,212,59),_share_tab.bind(true))
		return
	var list:=scroll("Saved",Rect2(95,238,420,459),visible_names.size()*65.)
	for i in visible_names.size():
		var title:=String(visible_names[i])
		var slot:=button("Saved"+str(i),title,Rect2(0,i*65,394,60),_load_draft.bind(title,i),"row",false,"",list)
		slot.text=game_title(title,345.,21)
		slot.tooltip_text=title
		slot.auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
	var chosen:=maxi(0,visible_names.find(draft.get("saved","")))
	_preview_saved(chosen)
	at("Saved").call_deferred("ensure_control_visible",at("Saved"+str(chosen)))

# Local 0.5 files may exceed the historic per-group limits. Never change
# that file or carry the converted rules into a launch without a named copy.
func _make_compatible(source_name:String) -> void:
	if source_name!=selection_name:return
	var upgraded:=preload("res://chronicle/defense/legacy_design.gd").local_copy(selection_name)
	if upgraded.is_empty():
		home.notice("配置读取失败，请检查本地文件是否完整。")
		return
	upgraded.name=Design.copy_name(selection_name)
	if not Design.save(upgraded):
		home.notice("无法写入本地配置。")
		return
	draft.saved=upgraded.name
	refresh("LoadSelected")
	home.notice("已另存本地副本")

func _preview_saved(selected: int) -> void:
	clear_children(preview)
	selection_name=visible_names[selected]
	draft.saved=selection_name
	for i in visible_names.size():
		var key:="Saved"+str(i)
		choose(key,i==selected)
	var source:=Design.read_saved(selection_name)
	carried=source.config
	if carried.is_empty():
		for entry in data.get("custom_configs",[]):
			if entry is Dictionary and entry.get("name","")==selection_name:
				carried=Design.prepare(entry,true).config
	if at("Launch"):
		nodes.Launch.disabled=carried.is_empty() or carried.waves.is_empty()
		nodes.Briefing.disabled=carried.is_empty() or carried.waves.is_empty()
	var multiline:=fit(selection_name,880.,30,0)<22
	var title:Label
	if multiline:
		title=label(selection_name,Rect2(6,-6,880,80),21,GOLD,2,HORIZONTAL_ALIGNMENT_LEFT,preview,true)
		title.autowrap_mode=TextServer.AUTOWRAP_ARBITRARY
		title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	else:
		title=label(selection_name,Rect2(6,0,880,58),30,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT,preview)
	title.auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
	title.mouse_filter=MOUSE_FILTER_PASS
	title.text=selection_name
	title.tooltip_text=selection_name
	if carried.is_empty():
		var old:=preload("res://chronicle/defense/legacy_design.gd").local_copy(selection_name)
		if not old.is_empty():
			label("来自三维版 0.5，可另存兼容副本。原文件会保留。",Rect2(6,92,873,72),23,GOLD,2,HORIZONTAL_ALIGNMENT_LEFT,preview,true)
			label("英雄上限最多六员。超过 200 人的兵组按原路拆分。每波多于 9 辆的额外投石车编入同路兵组，受敌方倍率影响。",Rect2(6,172,870,137),20,PAPER,2,HORIZONTAL_ALIGNMENT_LEFT,preview,true)
			button("UpgradeSelected","另存兼容副本",Rect2(6,336,410,62),_make_compatible.bind(selection_name),"flat",false,"",preview)
		else:
			label("配置读取失败，请检查本地文件是否完整。",Rect2(6,114,851,106),22,PAPER,2,HORIZONTAL_ALIGNMENT_LEFT,preview,true)
		return
	if carried.waves.is_empty():
		label("尚无波次。添加一波后即可试战。",Rect2(6,94,850,105),22,GOLD,2,HORIZONTAL_ALIGNMENT_LEFT,preview,true)
		button("LoadSelected","载入编辑",Rect2(6,240,256,56),_load_draft.bind(selection_name,selected),"flat",false,"",preview)
		button("CopySelected","另存副本",Rect2(285,240,256,56),_copy_selected,"quiet",false,"",preview)
		var hint:=words("载入编辑会替换未保存的修改，点击两次确认。")
		if source.backup:hint=words("主配置无法读取，当前展示上次有效备份。")+hint
		label(hint,Rect2(8,361,869,95),20,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,preview,true)
		return
	var plan:=Plan.new(_request(carried))
	var route:=RouteMap.new()
	route.setup(preview,Rect2(8,84,419,239),words,plan.forecast(0))
	var cap:=str(carried.hero_cap) if int(carried.hero_cap)>0 else words("不限")
	label(words("共 %d 波    ·    英雄上限 %s")%[plan.total,cap],Rect2(463,82,447,55),23,PAPER,0,HORIZONTAL_ALIGNMENT_LEFT,preview)
	label(words("金 %d    木 %d    人口 %d")%[carried.start_gold,carried.start_wood,carried.pop_cap],
		Rect2(464,145,440,48),21,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,preview)
	label(words("首波备战 %s 秒")%Plan.seconds(plan.delay(0)),Rect2(464,200,447,49),21,JADE,2,HORIZONTAL_ALIGNMENT_LEFT,preview)
	button("LoadSelected","载入编辑",Rect2(464,266,201,55),_load_draft.bind(selection_name,selected),"flat",false,"",preview)
	button("CopySelected","另存副本",Rect2(685,266,201,55),_copy_selected,"quiet",false,"",preview)
	var note:=words("载入编辑会替换未保存的修改，点击两次确认。")
	if source.backup:note=words("主配置无法读取，当前展示上次有效备份。")+note
	else:note=words("选中后可直接查看简报或出征。")+note
	label(note,Rect2(8,361,869,95),20,GOLD if source.backup else QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,preview,true)

func _load_draft(title: String, index: int) -> void:
	if confirm=="load"+title and selection_name==title and not carried.is_empty():
		_install(carried)
		home.notice("已载入配置")
		return
	_clear_confirmation()
	_preview_saved(index)
	if carried.is_empty():return
	confirm="load"+title
	nodes.LoadSelected.text=words("确认载入")
	nodes.LoadSelected.queue_redraw()

func _copy_selected() -> void:
	if carried.is_empty():return
	var copy:=carried.duplicate(true)
	copy.name=Design.copy_name(selection_name)
	if not Design.save(copy):
		home.notice("无法写入本地配置。")
		return
	draft.saved=copy.name
	refresh()
	home.notice("已另存本地副本")

func _install(design: Dictionary) -> void:
	_replace_draft(design)
	_switch(0)

func _replace_draft(design:Dictionary) -> void:
	draft.cfg=design.duplicate(true)
	draft.wave=0
	draft.erase("removed")
	draft.erase("pending_code")
	draft.erase("code_name_adjusted")
	draft.erase("import_text")

func _codes() -> void:
	var incoming: bool=draft.get("incoming",false)
	button("Share","生成分享码",Rect2(96,236,221,65 if touch_ui else 52),_share_tab.bind(false),"tab",not incoming)
	button("Import","导入码",Rect2(331,236,194,65 if touch_ui else 52),_share_tab.bind(true),"tab",incoming)
	label("只交换据守设计，不包含游戏进度。",Rect2(593,236,900,52),20,QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT)
	var heading_text:="粘贴分享码，先检查再载入。载入会替换未保存的修改。" if incoming else "点击复制即可取得完整分享码。修改规则后再次打开此页，生成新的分享码。"
	label(heading_text,Rect2(98,306,1388,56),21,PAPER)
	code_box=TextEdit.new()
	code_box.name="Code"
	code_box.auto_translate_mode=Node.AUTO_TRANSLATE_MODE_DISABLED
	code_box.placeholder_text=words("在此粘贴分享码…")
	code_box.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	code_box.editable=incoming
	code_box.add_theme_font_override("font",Ink.face(2))
	code_box.add_theme_font_size_override("font_size",18)
	code_box.add_theme_color_override("font_color",PAPER)
	code_box.add_theme_color_override("font_readonly_color",QUIET)
	code_box.add_theme_color_override("caret_color",GOLD)
	code_box.add_theme_color_override("selection_color",Color("8d6130"))
	for style in ["normal","focus","read_only"]:
		var box:=Ink.box(Color("0a2227"),GOLD if style=="focus" else Color("55756b"),1,5)
		box.set_content_margin_all(13.)
		code_box.add_theme_stylebox_override(style,box)
	body.add_child(code_box)
	Ink.at(code_box,Rect2(98,380,1394,219))
	nodes.Code=code_box
	live_summary=label("",Rect2(103,629,929,55),20,JADE)
	if incoming:
		if touch_ui:touch_text(code_box,"导入码")
		code_box.text=draft.get("import_text","")
		code_box.text_changed.connect(_code_changed)
		button("CheckCode","检查分享码",Rect2(1049,629,210,65 if touch_ui else 56),_check_code)
		button("UseCode","载入编辑",Rect2(1275,629,216,65 if touch_ui else 56),_accept_code).disabled=true
		if draft.has("pending_code"):_code_details()
	else:
		var raw:=Design.share_code(cfg)
		if raw.is_empty():
			live_summary.text=words("配置名无效或内容超出上限，无法生成分享码。")
		else:
			code_box.text=_wrapped(raw)
			live_summary.text=words("分享码")+"   ·   "+str(raw.length())+" "+words("字符")
		button("CopyCode","复制到剪贴板",Rect2(1184,628,309,65 if touch_ui else 58),_copy_code).disabled=raw.is_empty()

func _wrapped(raw: String) -> String:
	var lines:=PackedStringArray()
	for i in range(0,raw.length(),100):
		lines.append(raw.substr(i,100))
	return "\n".join(lines)

func _share_tab(incoming: bool) -> void:
	draft.incoming=incoming
	_switch(5)

func _copy_code() -> void:
	var raw:=Design.share_code(cfg)
	if raw.is_empty():
		live_summary.text=words("配置名无效或内容超出上限，无法生成分享码。")
		return
	code_box.text=_wrapped(raw)
	live_summary.text=words("分享码")+"   ·   "+str(raw.length())+" "+words("字符")
	nodes.CopyCode.text=words("复制到剪贴板")
	nodes.CopyCode.queue_redraw()
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		home.notice("当前环境无法使用剪贴板。")
		return
	DisplayServer.clipboard_set(raw)
	home.notice("分享码已复制")

func _code_changed() -> void:
	_clear_confirmation()
	draft.import_text=code_box.text
	draft.erase("pending_code")
	draft.erase("code_name_adjusted")
	live_summary.text=""
	live_summary.tooltip_text=""
	nodes.UseCode.disabled=true

func _check_code() -> void:
	var result:=Design.from_code(code_box.text,true)
	if not result.ok:
		draft.erase("pending_code")
		nodes.UseCode.disabled=true
		live_summary.text=words(result.error)
		return
	draft.pending_code=result.config
	draft.code_name_adjusted=result.get("name_adjusted",false)
	_code_details()

func _code_details() -> void:
	var parsed: Dictionary=draft.pending_code
	var cap:=str(parsed.hero_cap) if int(parsed.hero_cap)>0 else words("不限")
	var title:=String(parsed.name)
	var brief:=game_title(title,415.,20)
	var detail:=words("    ·    %d 波    ·    金 %d    木 %d    英雄 %s")%[parsed.waves.size(),parsed.start_gold,parsed.start_wood,cap]
	var note:=words("名称已调整为") if draft.get("code_name_adjusted",false) else ""
	live_summary.text=note+brief+detail
	live_summary.add_theme_font_size_override("font_size",fit(live_summary.text,924,20,2,16))
	live_summary.mouse_filter=MOUSE_FILTER_PASS
	live_summary.tooltip_text=note+title+detail
	nodes.UseCode.disabled=false

func _accept_code() -> void:
	if not draft.has("pending_code"):return
	_install(draft.pending_code)
	home.notice("分享码已载入，保存后可继续使用。")

func _valid(saved: Dictionary) -> bool:
	return Design.prepare(saved,true).ok

func _restore() -> void:
	if confirm!="reset":
		_clear_confirmation()
		confirm="reset"
		nodes.Reset.text=words("确认恢复")
		nodes.Reset.queue_redraw()
		return
	home.state.erase("draft")
	refresh()

func _save(copy: bool) -> void:
	var design:=cfg.duplicate(true)
	design.name=String(design.name).strip_edges()
	if copy:design.name=Design.copy_name(design.name)
	var result:=Design.prepare(design,true)
	if not result.ok:
		home.notice(result.error)
		return
	var name_text:=String(design.name)
	var existing:=Design.existing_name(name_text)
	if existing!="" and confirm!="save"+existing:
		_clear_confirmation()
		confirm="save"+existing
		nodes.Save.text=words("确认覆盖")
		nodes.Save.queue_redraw()
		return
	if JSON.stringify(result.config).to_utf8_buffer().size()>Design.MAX_BYTES:
		home.notice("配置超过本地读取上限，请减少波次数。")
		return
	if not Design.save(result.config):
		home.notice("无法写入本地配置。")
		return
	cfg.name=existing if existing!="" else name_text
	draft.saved=cfg.name
	_switch(4)
	home.notice("已另存本地副本" if copy else "配置已保存在本地")

func _request(design: Dictionary) -> Dictionary:
	var request:=MatchPage.modifiers(prefs)
	request.merge({"id":"custom_defense","custom_config":design})
	return request

func _prepared_request() -> Dictionary:
	var design:=carried if tab==4 else cfg
	var result:=Design.prepare(design)
	if not result.ok:
		home.notice(result.error)
		return {}
	return _request(result.config)

func _briefing() -> void:
	var request:=_prepared_request()
	if request.is_empty():return
	home.state.defense_request=request
	home.state.defense_wave=wave if tab==3 else 0
	go("defense_briefing")

func _launch() -> void:
	var request:=_prepared_request()
	if not request.is_empty():home.emit_action("launch",request)
