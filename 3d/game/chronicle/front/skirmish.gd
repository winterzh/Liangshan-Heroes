extends "res://chronicle/front/page.gd"
const Plan = preload("res://chronicle/front/defense_plan.gd")
const RouteMap = preload("res://chronicle/front/defense_map.gd")
var map_view: RouteMap
var wave_label: Label
const DIFFICULTY := ["easy","normal","hard"]
const LABELS := ["简单","普通","困难"]
const MODES := ["conquest","regicide"]
const STAGES := [20,30,60,0,-1]
const MODIFIERS := ["scale_on","enemy_mult","hero_mult","hero_mult_touched","ai_friendly","auto_camera","reveal_map"]
const DEFAULTS := {
	"defense_waves":30,"defense_random":false,"defense_rand_waves":30,"defense_interval":25.,
	"scale_on":false,"enemy_mult":2.,"hero_mult":2.,"hero_mult_touched":false,"ai_friendly":false,
	"auto_camera":false,"reveal_map":false,"defense_rotation":true,"rts_training_intel":false
}
var selected := 30
var fixed := false
var trial: Dictionary
var explanation: Label
var random_note: Label
const RANDOM_NOTE:="可选 1 至 999 波，间隔 1 至 600 秒。第三波起可能出现敌将，第七波起可能出现战象。"

func build() -> void:
	prefs.merge(DEFAULTS,false)
	prefs.merge({"ai_difficulty":settings.ai_difficulty,"victory_mode":settings.victory_mode},false)
	if current=="defense":
		_defense()
	else:
		_duel()

func paint() -> void:
	footer_line(731.)
	if current=="defense":
		body.draw_line(Vector2(628,171),Vector2(628,700),Color("72958679"),1.45,true)
	elif current=="duel":
		body.draw_line(Vector2(763,168),Vector2(763,699),Color("72958679"),1.45,true)
		Ink.hills(body,Rect2(987,508,488,175),Color("d5b36f68"),Color("af634059"))

func _defense() -> void:
	header("驻 守 战")
	label("据守水泊三路，保住忠义堂，击退全部来敌。",Rect2(485,65,563,53),20,QUIET)
	var saved: Dictionary=data.get("defense_continue",{})
	if not saved.is_empty():
		var keep:=button("ContinueDefense","读取经典备份" if saved.get("backup",false) else "继续经典驻守",Rect2(1066,57,251,65) if touch_ui else Rect2(1066,64,251,53),_resume.bind(saved),"tab",true)
		keep.tooltip_text=catalog.slot_title(saved)+"\n"+catalog.slot_note(saved)
		keep.disabled=not saved.get("valid",true)
	selected=int(home.state.get("preset",0 if prefs.defense_random else int(prefs.defense_waves)))
	if selected not in STAGES:selected=30
	home.state.preset=selected
	fixed=selected==-1
	section("选择战局",95,161,494)
	var rows:=[
		[Plan.name_for("classic20"),"分守三关，上限四员英雄"],
		[Plan.name_for("classic30"),"经营山寨，迎战高太尉，上限四员英雄"],
		[Plan.name_for("classic60"),"富矿增援，连战三路，上限六员英雄"],
		["随机波次","自定波数与间隔，兵种和来路随机"],
		["梁山试炼 · 双滩告急","八波固定攻势，限两员英雄，约 10 至 12 分钟"]
	]
	for i in rows.size():
		var tag: int=STAGES[i]
		button("Defense_"+str(tag),rows[i][0],Rect2(92,213+i*78,508,67),_preset.bind(tag),"row",tag==selected,rows[i][1],null,22)
	button("Custom","自定义据守",Rect2(95,640,235,66 if touch_ui else 57),_edit.bind(false))
	button("LoadCustom","读取配置",Rect2(346,640,242,66 if touch_ui else 57),_edit.bind(true))
	section("战局设置",666,161,286 if selected>0 else 483)
	if selected>0:
		var ordered := _toggle_button("defense_rotation","轮番来攻",
				Rect2(975,138,252,61) if touch_ui else Rect2(1006,154,260,41))
		ordered.tooltip_text = words("前三波每波只攻一关，之后分攻两关，每十波三路齐攻。关闭后恢复三路齐攻。")
		var forecast := "首三波各攻一关，之后攻两关，每十波齐攻。" if prefs.defense_rotation else "每波三路齐攻。"
		label(forecast,Rect2(100,591,495,42),18,JADE)
	button("ManualSettings","手动托管设置",Rect2(1237,138,257,61) if touch_ui else Rect2(1282,154,212,41),_manual_settings,"flat",false,"",null,19)
	var line:=Rect2(666,204,267,62) if touch_ui else Rect2(666,211,267,51)
	var director:=_toggle_button("ai_friendly","自动指挥",line)
	director.tooltip_text=words("接管采办、建造、招募与作战。关闭后沿用手动托管设置。")
	var camera:=_toggle_button("auto_camera","自动镜头",Rect2(946,line.position.y,268,line.size.y))
	var sight:=_toggle_button("reveal_map","全图可见",Rect2(1227,line.position.y,267,line.size.y))
	sight.tooltip_text=words("开局显示全图和普通敌军。隐身和芦苇隐蔽照常生效。")
	camera.disabled=not prefs.ai_friendly
	camera.tooltip_text=words("开启后随军观战，关闭后自己移动镜头。" if prefs.ai_friendly else "先开启自动指挥，再选自动镜头随军观战。")
	var guide:String=words("手动指挥")+" · "+manual_order()+words("。若想观战，可开启自动指挥和自动镜头。")
	if prefs.ai_friendly:guide=words("自动指挥接管军务和经营，开启自动镜头后可随军观战。")
	label(guide,Rect2(670,267,822,37),18,QUIET)
	if fixed:
		trial=data.get("trial",{}) if data.get("trial") is Dictionary else {}
		if not Plan.Sortie.trial(trial):trial=Plan.Trials.twin_shoals_config()
		_trial()
	else:
		_multiplier()
		if selected==0:_random()
		else:_first_wave()
	_footer()
	focus_key="Launch"

func _manual_settings() -> void:
	home.state.preference_tab=1
	home.revisit("settings","auto_micro_level"+str(clampi(int(settings.get("auto_micro_level",0)),0,2)))

func _multiplier() -> void:
	_toggle_button("scale_on","调整倍率",Rect2(666,305,228,62) if touch_ui else Rect2(666,310,228,49))
	label("敌方",Rect2(907,310,82,49),19,PAPER,2,HORIZONTAL_ALIGNMENT_CENTER)
	var field:=Rect2(990,305,154,62) if touch_ui else Rect2(990,311,154,46)
	number("EnemyMult",prefs.enemy_mult,1.,5.,.5,field,_enemy).editable=prefs.scale_on
	label("英雄",Rect2(1157,310,81,49),19,PAPER,2,HORIZONTAL_ALIGNMENT_CENTER)
	number("HeroMult",prefs.hero_mult,1.,3.,.5,Rect2(1238,field.position.y,148,field.size.y),_hero).editable=prefs.scale_on
	if touch_ui:
		nodes.EnemyMult.set_meta("touch_title",words("调整倍率")+"    ·    "+words("敌方"))
		nodes.HeroMult.set_meta("touch_title",words("调整倍率")+"    ·    "+words("英雄"))
	var link:=button("Relink","联动",Rect2(1393,305,101,62) if touch_ui else Rect2(1393,309,101,49),_relink,"quiet",false,"",null,19)
	link.tooltip_text=words("恢复英雄倍率跟随敌方，最高三倍。")
	link.disabled=not prefs.scale_on or not prefs.hero_mult_touched
	explanation=label("",Rect2(668,371,826,70),19,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
	_explain()

func _random() -> void:
	section("随机波次",665,458,363)
	label("波数",Rect2(669,514,118,48),21,PAPER)
	var field:=Rect2(794,505,219,66) if touch_ui else Rect2(794,514,219,48)
	number("RandomWaves",prefs.defense_rand_waves,1,999,1,field,_set_value.bind("defense_rand_waves"))
	label("间隔（秒）",Rect2(1092,514,162,48),20,PAPER)
	number("RandomInterval",prefs.defense_interval,1,600,1,Rect2(1276,field.position.y,216,field.size.y),_set_value.bind("defense_interval"))
	if touch_ui:
		nodes.RandomWaves.set_meta("touch_title",words("波数"))
		nodes.RandomInterval.set_meta("touch_title",words("间隔（秒）"))
	label("首波前备战 120 秒，上限六员英雄。",Rect2(669,578,805,45),22,GOLD,0)
	random_note=label(RANDOM_NOTE,Rect2(669,629,813,73),19,PAPER,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
	random_note.mouse_filter=MOUSE_FILTER_PASS
	_refresh_density()

func _refresh_density()->void:
	if selected!=0 or not is_instance_valid(random_note):return
	var dense:=Plan.new(_request()).crowded
	random_note.text=words(Plan.CROWD_NOTE if dense else RANDOM_NOTE)
	random_note.add_theme_color_override("font_color",GOLD if dense else PAPER)
	random_note.tooltip_text=words(RANDOM_NOTE) if dense else ""

func _first_wave() -> void:
	var plan:=Plan.new(_request())
	var opening: Dictionary=plan.forecast(0)
	map_view=RouteMap.new()
	map_view.setup(body,Rect2(667,452,421,243),words,opening)
	section("首波来敌",1118,443,370)
	wave_label=label("",Rect2(1125,490,370,47),24,PAPER,0)
	label(words("备战 %s 秒")%Plan.seconds(opening.delay),Rect2(1125,538,361,39),20,GOLD)
	var stock:=label(words("金 %d    木 %d    人口 %d")%[plan.opening.start_gold,plan.opening.start_wood,plan.opening.pop_cap],
		Rect2(1125,582,363,44),19,QUIET)
	if opening.get("three_roads",false):
		stock.tooltip_text=words("开局在矿旁建仓库，耗木 %d。")%int(Defs.UNITS.depot.cost_wood)
		stock.mouse_filter=MOUSE_FILTER_PASS
	_history_line(1119,643,375)
	_show_counts(opening)

func _show_counts(opening: Dictionary) -> void:
	if not is_instance_valid(wave_label) or not is_instance_valid(map_view):return
	wave_label.text=words("官军 %d 人，投石车 %d 辆")%[opening.total-opening.siege,opening.siege]
	var point:=fit(wave_label.text,wave_label.size.x,24,0)
	wave_label.add_theme_font_size_override("font_size",point)
	wave_label.mouse_filter=MOUSE_FILTER_PASS
	wave_label.tooltip_text=wave_label.text
	map_view.scout=opening
	map_view.queue_redraw()

func _trial() -> void:
	var plan:=Plan.new(_request())
	if plan.total==0:
		label("未找到双滩告急的试炼配置。",Rect2(665,456,819,64),21,GOLD)
		return
	section("双滩告急",666,313,345)
	label("固定兵力与经济，倍率不生效。",Rect2(981,311,511,43),20,GOLD,0,HORIZONTAL_ALIGNMENT_RIGHT)
	map_view=RouteMap.new()
	map_view.setup(body,Rect2(667,371,427,256),words,plan.forecast(0))
	label("首波  ·  鸭嘴滩",Rect2(1126,373,363,49),25,PAPER,0)
	label(words("备战 %s 秒")%Plan.seconds(plan.delay(0)),Rect2(1126,424,363,43),21,GOLD)
	label(words("金 %d    木 %d    人口 %d")%[plan.opening.start_gold,plan.opening.start_wood,plan.opening.pop_cap],
		Rect2(1126,473,369,43),19,QUIET)
	label("第五波起投石车上阵。最后一波高俅与史文恭分攻两滩。",Rect2(1126,529,363,108),19,PAPER,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
	_history_line(671,653,360)
	label("试炼不占用经典驻守的续玩档位。",Rect2(1029,649,462,51),19,QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT)

func _history_line(x: float, y: float, width: float) -> void:
	var row: Dictionary=data.get("defense_history",{}).get(Plan.key_for(selected),{})
	var text:=words("尚无记录")
	if int(row.get("attempts",0))>0:
		text=words("%d 胜  /  %d 局")%[int(row.get("clears",0)),int(row.attempts)]
	label(words("战绩")+"    "+text,Rect2(x+6,y,width,42),18,JADE)

func _footer() -> void:
	var replay:=Plan.replay_request(data.get("last_defense",{}))
	button("Guide","驻守军令",Rect2(93,758,234,62),home.defense_guide,"flat",false,"F1",null,21)
	# Reserve up to 54 px of the generous launch width for a longer caption.
	var extra:=clampf(ceilf(Ink.face(0).get_string_size(words("自定义关卡"),HORIZONTAL_ALIGNMENT_LEFT,-1,17).x)-161.,0.,54.)
	button("Scenario","自定义关卡",Rect2(342,758,179+extra,62),go.bind("scenario"),"quiet",false,"",null,19)
	button("Records","驻守战绩",Rect2(536+extra,758,179,62),_records,"quiet")
	var retry:=button("Replay","按上局配置再战",Rect2(738+extra,758,236,62),_replay.bind(replay),"flat",false,"",null,19)
	retry.disabled=replay.is_empty()
	if replay.is_empty():
		retry.tooltip_text=words("尚无可用的上局配置。")
	else:
		var kind:=Plan.key_from(replay)
		retry.tooltip_text=words(Plan.name_for(kind))
		if kind=="custom":retry.tooltip_text=replay.custom_config.name
		if kind=="random":retry.tooltip_text=words("沿用上局波数和间隔，重新抽取敌军。")
	button("Briefing","战前简报",Rect2(994+extra,758,209,62),_briefing)
	var title:="开始试炼" if fixed else ("随机开战" if selected==0 else "开始驻守")
	button("Launch",title,Rect2(1220+extra,758,278-extra,62),_launch,"red",false,"",null,24)

func _edit(saved: bool) -> void:
	home.state.defense_load=saved
	home.revisit("custom")

func _resume(saved: Dictionary) -> void:
	home.emit_action("resume",{"slot":"classic","backup":saved.get("backup",false)})

func _records() -> void:
	home.state.defense_record=Plan.key_for(selected)
	home.revisit("defense_records")

func _replay(request: Dictionary) -> void:
	if not request.is_empty():home.emit_action("launch",request)

func _briefing() -> void:
	home.state.defense_request=_request()
	home.state.defense_wave=0
	go("defense_briefing")

func _toggle_button(key: String, title: String, r: Rect2) -> Button:
	var on: bool = prefs.get(key,false)
	var state:=words("开" if on else "关")
	var caption:=words(title)+"    "+state
	if fit(caption,r.size.x-66.,20,2,1)<16:
		caption=words(title)+" "+state
	var item:=button(key,caption,r,_toggle.bind(key),"switch",on)
	if fit(caption,r.size.x-73.,20,2,1)<15:
		item.tooltip_text=caption
		item.set_meta("kind","tab")
	return item

func _toggle(key: String) -> void:
	prefs[key] = not prefs[key]
	if key=="ai_friendly" and not prefs.ai_friendly:
		prefs.auto_camera = false
	refresh(key)

func _preset(value: int) -> void:
	home.state.preset = value
	refresh("Defense_"+str(value))

func _set_value(v: float, key: String) -> void:
	prefs[key] = v if key=="defense_interval" else int(v)
	_refresh_density()

func _enemy(value: float) -> void:
	prefs.enemy_mult = value
	_refresh_density()
	if not prefs.hero_mult_touched:
		prefs.hero_mult = minf(value,3.)
		nodes.HeroMult.set_value_no_signal(prefs.hero_mult)
	_explain()
	if selected in [20,30,60] and is_instance_valid(map_view):
		_show_counts(Plan.new(_request()).forecast(0))

func _hero(value: float) -> void:
	prefs.hero_mult = value
	prefs.hero_mult_touched = true
	if nodes.has("Relink"):
		nodes.Relink.disabled = false
	_explain()

func _relink() -> void:
	prefs.hero_mult_touched = false
	nodes.Relink.disabled = true
	_enemy(prefs.enemy_mult)

func _explain() -> void:
	if not prefs.scale_on:
		explanation.text = words("当前采用原始倍率。调整后，英雄倍率会先跟随敌军，最高为三倍，也可单独设定。")
		return
	var e: float = prefs.enemy_mult
	var h:=float(prefs.hero_mult)
	explanation.text = words("敌军    数量 ×%.1f    生命 ×%.2f    攻击 ×%.2f    敌将与额外投石车数量不变\n英雄    生命 ×%.2f    普攻 ×%.2f    技能半径 ×%.2f    伤害 ×%.2f    冷却 ×%.2f")%[
		e,1.+(e-1.)/3.,1.+(e-1.)/4.,1.+(h-1.)/3.,1.+.1*(h-1.),1.+.4*(h-1.),1.+(h-1.)/4.,1.-.2*(h-1.)]
	var point:=19
	for line in explanation.text.split("\n"):
		point=mini(point,fit(line,explanation.size.x-2.,19,2,16))
	explanation.add_theme_font_size_override("font_size",point)
	explanation.mouse_filter=MOUSE_FILTER_PASS
	explanation.tooltip_text=explanation.text+"\n"+words("额外投石车按波次固定出动。充能间隔与部分专属技能的范围、伤害按各自规则计算。")

static func modifiers(source: Dictionary, locked := false) -> Dictionary:
	var out := {}
	for key in MODIFIERS:
		out[key] = source.get(key,DEFAULTS[key])
	if locked:
		out.merge({"fixed_scale":true,"scale_on":false,"enemy_mult":1.,"hero_mult":1.},true)
	out.auto_camera = out.ai_friendly and out.auto_camera
	return out

func _request() -> Dictionary:
	var request := modifiers(prefs,fixed)
	if fixed:
		request.merge({"id":"custom_defense","custom_config":trial})
	else:
		request.merge({"id":"skirmish","defense_random":selected==0,
			"defense_waves":selected if selected else int(prefs.defense_rand_waves),
			"defense_interval":float(prefs.defense_interval),"defense_rand_waves":int(prefs.defense_rand_waves),
			"defense_hero_cap":6 if selected in [0,60] else 4})
	if selected > 0:
		request.defense_rotation = prefs.get("defense_rotation", true)
	return request

func _launch() -> void:
	if fixed and trial.is_empty():
		home.notice("未找到双滩告急的试炼配置。")
		return
	home.emit_action("launch",_request())

func _duel() -> void:
	header("1v1 对战","经营、升代与训练都需要钱粮和时间")
	section("胜利条件",97,171,602)
	for i in 2:
		var key: String = MODES[i]
		button("Mode_"+key,["征服 · 破营","斩首 · 杀主帅"][i],Rect2(98+312*i,224,298,62),_mode.bind(key),"tab",prefs.victory_mode==key)
	var goal := "守住聚义厅，攻破官军大营。" if prefs.victory_mode=="conquest" else "护住己方主帅，击败敌军主帅。"
	label(goal,Rect2(102,301,600,55),22,PAPER)
	section("对手难度",97,385,621)
	for i in 3:
		button("Difficulty_"+DIFFICULTY[i],LABELS[i],Rect2(98+i*209,441,194,60),_difficulty.bind(DIFFICULTY[i]),"tab",prefs.ai_difficulty==DIFFICULTY[i])
	_toggle_button("rts_training_intel","训练情报",Rect2(98,556,273,66 if touch_ui else 54))
	label("公开官军经济、兵力与突击倒计时。开启后为观察练习局，不计正式对战奖励。",Rect2(102,631,603,92),19,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
	section("开局钱粮",806,171,666)
	var values := [[150,90,5,1.],[280,160,5,1.],[320,200,7,1.9]]
	var live: Dictionary = catalog.constant("levels/skirmish_ai","DIFF")
	for i in 3:
		var entry: Dictionary = live.get(DIFFICULTY[i],{})
		if not entry.is_empty():
			values[i] = [entry.sg,entry.sw,entry.workers,entry.gather]
	for row in 5:
		var cells: Array
		if row==0:
			cells = ["阵营","金","木","工人","采集"]
		else:
			var v: Array = values[1 if row==1 else row-2]
			cells = ["梁山" if row==1 else LABELS[row-2],str(v[0]),str(v[1]),str(v[2]),"×%.1f"%v[3]]
		var chosen: bool = row>=2 and prefs.ai_difficulty==DIFFICULTY[row-2]
		var tint := GOLD if row==0 or chosen else (JADE if row==1 else PAPER)
		for col in 5:
			label(cells[col],Rect2(801+col*135,229+row*51,126,48),21,tint,2,HORIZONTAL_ALIGNMENT_CENTER)
		rule(810,275+row*51,658,Color("617b7269"))
	label("普通难度下双方初始钱粮、工人数与采集倍率相同。",Rect2(810,491,659,60),19,QUIET)
	button("Guide","经济与兵种入门",Rect2(96,758,296,64),go.bind("economy"))
	button("Launch","开始对战",Rect2(1194,759,301,63),_duel_launch,"red",false,"",null,24)
	focus_key = "Launch"

func _mode(key: String) -> void:
	prefs.victory_mode = key
	refresh("Mode_"+key)

func _difficulty(key: String) -> void:
	prefs.ai_difficulty = key
	refresh("Difficulty_"+key)

func _duel_launch() -> void:
	home.emit_action("launch",{"id":"skirmish_ai","ai_difficulty":prefs.ai_difficulty,"victory_mode":prefs.victory_mode,
		"rts_training_intel":prefs.rts_training_intel,"ai_friendly":false,"scale_on":false})
