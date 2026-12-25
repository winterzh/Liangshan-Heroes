extends "res://chronicle/front/page.gd"
const Catalog = preload("res://chronicle/front/catalog.gd")
const Landscape = preload("res://chronicle/front/landscape.gd")
const Diorama = preload("res://chronicle/front/diorama.gd")
const Repertoire = preload("res://chronicle/front/repertoire.gd")
const DIFF := ["easy","normal","hard"]
const LABELS := ["简单","普通","困难"]
const MAP := Rect2(90,166,1420,325)
const PROLOGUE:={"level6":"lin_chong_prisoner","level1":"hn_chao_gai","level7":"shi_en_recovery",
	"level2":"song_jiang_bound","level3":"bound_shi_qian","level4":"xu_ning","level8":"daming_bound_lu_junyi","level5":"song_jiang"}
const APPEARANCE:={"level1":{"chao_gai":"hn_chao_gai","wu_yong":"hn_wu_yong","liu_tang":"hn_liu_tang"},
	"level2":{"li_kui":"li_kui_jiangzhou"},"level7":{"wu_song":"wu_song_mengzhou","shi_en":"shi_en_recovery"}}
var id := ""
var level: Dictionary
var record: Dictionary
var recommended := ""
var tactics: Array
var chosen := ""
var tally := [0,0,0,0]
var beats: Array = []
var beat := 0
var beat_time := 0.
var reading := true
var speaker_face: Control
var speaker_model:=""
var skill_page: Control
var skill_ids: Array = []
var skill_owners:Array[Dictionary]=[]
var skill_index := 0
var difficulty_label: Label

func build() -> void:
	id = home.level
	level = catalog.levels[id]
	record = catalog.record(id)
	recommended = catalog.recommended()
	tactics = catalog.support(id)
	if not home.state.has("tactics"):
		home.state.tactics = {}
	chosen = catalog.preferred(id,home.state.tactics.get(id,""))
	for key in Catalog.ORDER:
		var item: Dictionary = catalog.record(key)
		var progress: Array = catalog.stats(key)
		tally[0]+=int(item.get("cleared",false))
		tally[1]+=int(item.get("story_complete",false))
		tally[2]+=progress[0]
		tally[3]+=progress[1]
	match current:
		"campaign": _map()
		"briefing": _briefing()
		"chronicle": _history()
		"ending": _ending()
		"recollection": _recollection()

func _progress_caption() -> String:
	return ("通关  %d / 8 幕      演义印  %d / 8 枚      演义目标  %d / %d"%tally)+"      聚义  %d 人"%catalog.joined().size()

func _map_point(i: int) -> Vector2:
	var source: Vector2 = catalog.levels[Catalog.ORDER[i]].get("map_pos",Vector2(.075+.12*i,.71 if i%2 else .28))
	return Vector2(MAP.position.x+source.x*MAP.size.x,clampf(MAP.position.y+source.y*MAP.size.y,266.,389.))

func paint() -> void:
	if current=="campaign":
		Landscape.paint(body,MAP)
		var path := PackedVector2Array()
		for i in 7:
			var p := _map_point(i)
			var q := _map_point(i+1)
			for j in 33:
				var t := j/32.
				var bend := Vector2(13.*sin(5.*t+i*3.),14.*cos(8.*t+i*2.))*sin(PI*t)
				path.append(p.lerp(q,t)+bend)
		body.draw_polyline(path,Color("fdf3d7b0"),6.,true)
		body.draw_polyline(path,Color("86654153"),3.,true)
		for i in range(0,path.size()-2,3):
			body.draw_line(path[i],path[i+2],Color("724321"),2.15,true)
		for i in 8:
			var p := _map_point(i)
			var row: Dictionary = catalog.record(Catalog.ORDER[i])
			var color := RED if id==Catalog.ORDER[i] else (Ink.GLAZE if row.get("cleared",false) else Color("835934"))
			body.draw_circle(p,14.,Color(PAPER,.75),true,-1.,true)
			body.draw_circle(p,11.,color,false,2.,true)
			Ink.diamond(body,p,6.,color)
			if id==Catalog.ORDER[i]:
				body.draw_circle(p,18.,color,false,1.5,true)
		footer_line()
	elif current=="briefing":
		body.draw_line(Vector2(612,168),Vector2(612,575),Color("7ba09a65"),1.5,true)
		footer_line(603.)
		footer_line()
	elif current=="chronicle":
		body.draw_line(Vector2(552,174),Vector2(552,730),Color("7ba09a65"),1.5,true)
		Ink.hills(body,Rect2(1130,146,365,146),Color("d9b57a60"),Color("d979543f"))
		footer_line()
	elif current in ["ending","recollection"]:
		Ink.hills(body,Rect2(238,179,1124,269),Color("d5b77b80"),Color("b966425f"))
		Ink.rule(body,Vector2(272,478),1056.,Ink.BRASS)

func _draw_entry(btn: Button, r: Rect2, over: bool, focused: bool, held: bool) -> void:
	var key := String(btn.name).trim_prefix("Chapter_")
	var offset := 0. if Catalog.ORDER.find(key)%2==0 else 41.
	r.position.y = offset
	r.size.y = 70.
	var rec: Dictionary = catalog.record(key)
	var selected := key==id
	var fg := PAPER if selected else INK
	if selected:
		Ink.swash(btn,r,RED.darkened(.16) if held else RED)
	elif over or focused:
		Ink.wash(btn,r,Color("fef6d8"),Color("f0dcad"))
		Ink.outline(btn,r,Color("9f7350"))
	if btn.disabled:
		fg = Color("726d60")
	var status := ""
	if rec.get("story_complete",false):
		status = "全印"
	elif rec.get("cleared",false):
		status = "通关"
	if key==recommended and tally[1]<8:
		status = "推荐"
	if btn.disabled:
		status = "未开放"
	var chapter: String = "第"+Catalog.ORDINAL[Catalog.ORDER.find(key)]+"幕"
	var top := words(chapter) if status=="" else words(chapter)+"  ·  "+words(status)
	Ink.type_in(btn,top,Rect2(7,8+offset,147,24),fit(top,144.,17,2),GOLD if selected else Ink.RED,2)
	Ink.type_in(btn,btn.text,Rect2(7,33+offset,147,31),fit(btn.text,143,21),fg,0)

func _pick(key: String) -> void:
	home.level = key
	refresh(("Chapter_" if current=="campaign" else "Record_")+key)

func _chapter_click(event:InputEvent,key:String)->void:
	if event is InputEventMouseButton and event.pressed and event.double_click and event.button_index==MOUSE_BUTTON_LEFT:
		if home.busy or not catalog.levels[key].unlocked:return
		accept_event()
		home.level=key
		go("briefing")

func _map() -> void:
	header("战 役 八 幕",_progress_caption())
	for i in Catalog.ORDER.size():
		var key: String = Catalog.ORDER[i]
		var item: Dictionary = catalog.levels[key]
		var p := _map_point(i)
		var rect := Rect2(p.x-81,p.y+(-88 if i%2==0 else -20),162,111)
		var btn := button("Chapter_"+key,item.title,rect,_pick.bind(key),"entry")
		btn.disabled = not item.unlocked
		btn.tooltip_text = words(item.region)
		if not touch_ui:btn.gui_input.connect(_chapter_click.bind(key))
	# 章回索引的选中项与右侧简报始终指向同一幕。
	label(level.region,Rect2(98,509,696,36),20,GOLD)
	label(catalog.chapter_name(id),Rect2(95,546,790,66),44,PAPER,1)
	label(Catalog.ROUTES[Catalog.ORDER.find(id)][4],Rect2(98,632,714,100),22,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
	section("核心目标",859,515,612)
	var panel := scroll("Goal",Rect2(862,567,634,140))
	panel.custom_minimum_size.y = text_block(panel,level.core_goal,1,0,600.,22)
	button("Chronicle","梁山聚义录",Rect2(93,765,226,62),go.bind("chronicle"))
	button("Recommend","推荐章节",Rect2(339,765,184,62),_pick.bind(recommended))
	label("点选章节后查看战前简报" if touch_ui else "左右键选幕    ·    回车查看简报",Rect2(553,775,571,42),19,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
	var launch := button("Briefing","战前简报",Rect2(1191,761,308,68),go.bind("briefing"),"red",false,"回车",null,25)
	launch.disabled = not level.unlocked
	focus_key = "Briefing"

func _briefing() -> void:
	header(catalog.chapter_name(id),level.sub)
	if home.state.get("pick_support",false):
		_pick_support()
		return
	var actor_key: String = level.hero_key
	var hero_name: String = catalog.display(actor_key)
	if actor_key==hero_name:
		hero_name = level.hero_name
	var partner := str(level.get("partner_key",""))
	var info:=words(str(level.get("role_tag",level.region)))
	var face := portrait(actor_key,Rect2(101,172,103,103))
	var left := 222. if face else 99.
	label(hero_name,Rect2(left,165,445.-left,59),fit(words(hero_name),440.-left,40,1),PAPER,1)
	var brief:=info
	if fit(info,442.-left,17,2,1)<17 and info.contains(" · "):
		var split:=info.find(" · ")
		brief=info.substr(0,split)+"\n"+info.substr(split+3)
	var role:=label(brief,Rect2(left,225,442.-left,61),17,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
	role.max_lines_visible=2
	role.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	role.tooltip_text=info
	role.mouse_filter=MOUSE_FILTER_PASS
	button("Dossier","人物传记",Rect2(452,150,132,63) if touch_ui else Rect2(452,170,132,45),home.open_book.bind(actor_key,true,id),"flat",false,"",null,18)
	if partner!="" and (partner in catalog.stars or partner in catalog.units):
		var partner_name:=words(catalog.display(partner))
		var pic:=portrait(partner,Rect2(461,237,34,34))
		var area:=Rect2(452,222,132,63) if touch_ui else Rect2(452,230,132,47)
		var mate:=button("Partner",("      " if pic else "")+partner_name,area,home.open_book.bind(partner,true,id),"flat",false,"",null,17)
		mate.tooltip_text=words("同行")+"  ·  "+partner_name
		if pic:
			body.move_child(pic,-1)
	var unit: Dictionary = catalog.chapter_data(id).units.get(actor_key,{})
	skill_ids = level.get("skills",unit.get("abilities",[]))
	var art := get_node_or_null("/root/Art")
	for i in skill_ids.size():
		var key: String = skill_ids[i]
		var info_row:Dictionary=catalog.skill_owner(id,key)
		skill_owners.append(info_row)
		var slot:="—"
		if info_row:
			var command:="command_"+str(info_row.slot)
			var code:int=settings.keybinds.get(command,catalog.constant("settings","DEFAULT_KEYBINDS").get(command,KEY_NONE))
			if code!=KEY_NONE:
				slot=OS.get_keycode_string(code)
		if touch_ui:slot=str(i+1)
		var btn := button("Skill"+str(i),slot,Rect2(99+i*124,299,113,64 if touch_ui else 57),_skill.bind(i),"tab",false,"",null,19)
		btn.set_meta("hotkey",slot)
		btn.tooltip_text = words(catalog.chapter_skills(id).get(key,{}).get("name",key))+"    [ "+slot+" ]"
		if info_row:
			btn.tooltip_text=words(catalog.display(info_row.owner))+"  ·  "+btn.tooltip_text
		if art:
			var texture := art.call("ability_icon_texture",art.call("ability_icon_path",key)) as Texture2D
			if texture:
				btn.text = ""
				if UITheme.is_sigil(texture):btn.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				btn.draw.connect(_skill_key.bind(btn,texture,slot))
	skill_page = scroll("SkillList",Rect2(97,369,494,148 if touch_ui else 158))
	var extra:=Rect2(99,525,235,65) if touch_ui else Rect2(99,537,235,43)
	button("SkillDossier","本幕资料",extra,_skill_book.bind(false),"flat",false,"",null,18)
	extra.position.x=347
	button("SkillDemo","招式演示",extra,_skill_book.bind(true),"flat",false,"",null,18)
	_skill(clampi(int(home.state.get("skill_"+id,0)),0,maxi(0,skill_ids.size()-1)))
	var goals := scroll("Objectives",Rect2(637,161,875,423))
	var y := 0.
	for item in [["核心目标",level.core_goal,JADE],["主要威胁与战机",level.threat,PAPER],["战败条件",level.fail_condition,Color("f0b29c")]]:
		if item[1]=="":
			continue
		section(item[0],6,y,790,goals)
		y = text_block(goals,item[1],20,y+42,808.,20,item[2])+13.
	if not level.story_goals.is_empty():
		section("演义印  ·  同一局达成全部演义目标",6,y,816,goals)
		y+=43.
		for goal in level.story_goals:
			var cleared: bool = goal is Dictionary and goal.get("id","") in record.get("best_goal_ids",[])
			var text: String = goal.get("label",goal.get("text","")) if goal is Dictionary else str(goal)
			y = text_block(goals,("已达成   " if cleared else "◇   ")+text,20,y,805.,19,JADE if cleared else PAPER)+5.
	goals.custom_minimum_size.y = y
	label("战役难度",Rect2(99,619,182,50),22,GOLD,0)
	var difficulty: String = prefs.get("campaign_difficulty","normal")
	for i in DIFF.size():
		button("Diff_"+DIFF[i],LABELS[i],Rect2(240+i*120,611 if touch_ui else 620,110,63 if touch_ui else 48),_difficulty.bind(DIFF[i],true),"tab",difficulty==DIFF[i])
	if tactics.is_empty():
		label("本幕由出场好汉自行应战。",Rect2(646,624,778,48),21,QUIET)
	else:
		var desc: Array = catalog.describe(chosen)
		button("Support","战术支援",Rect2(644,611,168,63) if touch_ui else Rect2(644,618,168,51),_toggle_support)
		label(desc[0],Rect2(840,619,638,48),24,GOLD,0)
		label(desc[1],Rect2(648,680,854,54),18,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
	difficulty_label = label("",Rect2(99,681,512,55),18,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,null,true)
	_difficulty(difficulty)
	var from_page: String = home.history.back() if not home.history.is_empty() else "home"
	var back_title: String = {"campaign":"返回选关","chronicle":"梁山聚义录","history":"本地战绩"}.get(from_page,"返回")
	button("ReturnMap",back_title,Rect2(95,765,205,59),home.back)
	var launch := button("Launch","立即出征",Rect2(1196,761,307,68),_launch,"red",false,"回车",null,25)
	launch.disabled = not level.unlocked
	focus_key = "Launch"

func _skill_key(btn: Button, texture: Texture2D, key: String) -> void:
	if touch_ui:
		UITheme.disk(btn,texture,Rect2((btn.size.x-50.)*.5,(btn.size.y-50.)*.5,50,50))
		return
	UITheme.disk(btn,texture,Rect2(10,(btn.size.y-33.)*.5,33,33))
	var tint := JADE if btn.get_meta("chosen",false) else PAPER
	Ink.type_in(btn,key,Rect2(51,0,55,btn.size.y),fit(key,53,19,2),tint,2)

func _skill(index: int) -> void:
	skill_index = index
	home.state["skill_"+id] = index
	clear_children(skill_page)
	at("SkillList").scroll_vertical = 0
	for i in skill_ids.size():
		choose("Skill"+str(i),i==index)
	if skill_ids.is_empty():
		at("SkillDemo").hide()
		at("SkillDossier").hide()
		skill_page.custom_minimum_size.y = text_block(skill_page,Catalog.ROUTES[Catalog.ORDER.find(id)][4],6,2,454.,21,QUIET)
		return
	var key: String = skill_ids[index]
	var skill: Dictionary = catalog.chapter_skills(id).get(key,catalog.abilities.get(key,{}))
	var description: String = skill.get("desc","")
	var source: Script = catalog.local("defs")
	if source and source.has_method("ability_desc"):
		description = source.call("ability_desc",key,1,skill)
	var owner_key:String=skill_owners[index].get("owner","")
	at("SkillDemo").visible=Diorama.can_play(owner_key,Repertoire.clip_for(key))
	at("SkillDossier").visible=owner_key!=""
	at("SkillDossier").size.x=235 if at("SkillDemo").visible else 483
	at("SkillDossier").text=words(catalog.display(owner_key))+"  ·  "+words("本幕资料")
	label(skill.get("name",key),Rect2(5,2,312,38),23,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT,skill_page)
	var timing := skill_timing(skill)
	label(timing,Rect2(324,4,132,34),17,JADE,2,HORIZONTAL_ALIGNMENT_RIGHT,skill_page)
	skill_page.custom_minimum_size.y = text_block(skill_page,description,6,49,451.,19,PAPER)+8.

func _skill_book(play:bool)->void:
	if skill_index>=skill_owners.size() or not skill_owners[skill_index]:
		return
	var owner_key:String=skill_owners[skill_index].owner
	var motion:=Repertoire.clip_for(skill_ids[skill_index]) if play else ""
	home.open_book(owner_key,false,id,motion)

func _difficulty(key: String,manual:=false) -> void:
	if not key in DIFF:return
	var changed:bool=prefs.get("campaign_difficulty","normal")!=key
	prefs.campaign_difficulty = key
	if manual and changed:
		home.emit_action("settings",{"campaign_difficulty":key})
	for entry in DIFF:
		choose("Diff_"+entry,key==entry)
	var rates: Array = level.get("scaling",{}).get(key,[])
	if rates.size()==2:
		difficulty_label.text = words("敌军生命  %d%%       攻击  %d%%")%rates
	else:
		difficulty_label.text = words("核心目标决定胜负，演义印记录本幕的额外挑战。")

func _toggle_support() -> void:
	home.state.pick_support = not home.state.get("pick_support",false)
	refresh("Tactic_"+chosen if home.state.pick_support else "Support")

func _pick_support() -> void:
	section("出征支援",101,158,236)
	label("每次出征可选一项。进入战场后记住本次选择。",Rect2(368,158,1092,42),19,QUIET)
	var sources:Dictionary=catalog.support_sources(id)
	var rows:=tactics.duplicate()
	for source in sources:
		if source not in rows:
			rows.append(source)
	var panel := scroll("SupportRows",Rect2(92,220,1410,510))
	var y:=.0
	for item in rows:
		var key: String = item
		var detail: Array = catalog.describe(key)
		var locked:=key not in tactics
		var source:Dictionary=sources.get(key,{})
		var pick:=button("Tactic_"+key,detail[0],Rect2(8,y+15,244,68 if touch_ui else 57),_support.bind(key),"tab",key==chosen,"",panel)
		pick.disabled=locked
		var end:=text_block(panel,words(detail[1]),277,y+16,730,20,QUIET if locked else PAPER)
		if source:
			var origin:String=source.origin
			var source_button:=button("Origin_"+key,catalog.chapter_name(origin),Rect2(1040,y+6,326,62 if touch_ui else 39),_support_origin.bind(origin),"flat",false,"",panel,17)
			source_button.tooltip_text=words("梁山聚义录")+"   ·   "+words(source.condition)
			var line:=words("待解锁") + "  ·  "+words(source.condition) if locked else words("已获得")
			end=maxf(end,text_block(panel,line,1044,y+(73 if touch_ui else 49),320,16,GOLD if locked else JADE))
		else:
			label("本幕支援",Rect2(1045,y+11,322,61),18,JADE,2,HORIZONTAL_ALIGNMENT_CENTER,panel)
		y=maxf(y+91.,end+13.)
		rule(9,y-3,1354,Color("3e635e"),panel)
	panel.custom_minimum_size.y=y
	button("SupportBack","返回简报",Rect2(1196,761,307,68),_toggle_support,"red")
	focus_key="Tactic_"+chosen

func _support_origin(origin:String)->void:
	home.state.pick_support=false
	home.revisit("chronicle","Record_"+origin,origin)

func _support(key: String) -> void:
	if key not in tactics:return
	home.state.tactics[id] = key
	_toggle_support()

func _launch() -> void:
	if not level.unlocked:
		return
	home.emit_action("launch",{"id":id,"campaign_difficulty":prefs.get("campaign_difficulty","normal"),
		"choice":chosen,"remember":home.state.tactics.has(id) and chosen!=""})

func _history() -> void:
	header("梁山聚义录",_progress_caption())
	for i in Catalog.ORDER.size():
		var key: String = Catalog.ORDER[i]
		var rec: Dictionary = catalog.record(key)
		var progress: Array = catalog.stats(key)
		var status := "演义印" if rec.get("story_complete",false) else ("已通关" if rec.get("cleared",false) else "待收录")
		var note := status+"    ·    %d / %d"%progress
		button("Record_"+key,catalog.chapter_name(key),Rect2(91,159+i*71,439,67),_pick.bind(key),"row",key==id,note)
	label(level.region,Rect2(591,162,499,40),21,GOLD)
	label(level.title,Rect2(586,201,604,71),45,PAPER,1)
	var panel := scroll("RecordDetail",Rect2(582,294,924,424))
	var quote := ""
	if record.get("cleared",false):
		quote = level.epilogue
		var archive: Script = catalog.local("campaign_chronicle")
		if archive and archive.has_method("chapter_quote"):
			quote = str(archive.call("chapter_quote",id,record))
	else:
		quote = "通关本幕后收录此地的聚义事迹。"
	var y := text_block(panel,quote,8,0,871.,23,PAPER,0)+19
	if record.get("gao_escort_memory",false):
		y = text_block(panel,"战功    擒俘押堂",8,y,871.,20,JADE)+12.
	var heroes: Array = level.get("heroes",[])
	var archive: Script = catalog.local("campaign_chronicle")
	if heroes.is_empty() and archive and archive.has_method("chapter_meta"):
		heroes = archive.call("chapter_meta",id).get("heroes",[])
	if not heroes.is_empty() and record.get("cleared",false):
		var shown := 0
		for key in heroes:
			if not catalog.units.has(key) and not catalog.stars.has(key):
				continue
			var x := 8.+(shown%4)*217.
			if shown>0 and shown%4==0:
				y+=62.
			var title := str(catalog.display(key))
			var btn := button("Person_"+key,title,Rect2(x,y,202,59 if touch_ui else 54),home.open_book.bind(key),"flat",false,"",panel,18)
			btn.tooltip_text = words("详细生平")
			var pic := portrait(key,Rect2(x+9,y+8,38,38),panel)
			if pic:
				btn.text = "       "+words(title)
			shown+=1
		if shown>0:
			y+=69.
	if not level.story_goals.is_empty():
		section("最佳单局演义目标",6,y,864,panel)
		y+=45.
		for goal in level.story_goals:
			var done: bool = goal is Dictionary and goal.get("id","") in record.get("best_goal_ids",[])
			var text: String = goal.get("label",goal.get("text","")) if goal is Dictionary else str(goal)
			y = text_block(panel,("已达成    " if done else "待完成    ")+text,8,y,862.,19,JADE if done else QUIET)+6.
	var rewards: Array = catalog.rewards_for(id)
	if not rewards.is_empty():
		section("可获支援",6,y+10.,864,panel)
		y+=58.
		for reward in rewards:
			var desc: Array = catalog.describe(reward.key)
			var target: String = reward.target
			var earned: bool = reward.earned
			var lead := words("已获得" if earned else "待解锁")+"   ·   "+words(desc[0])
			label(lead,Rect2(9,y,520,42),20,JADE if earned else GOLD,0,HORIZONTAL_ALIGNMENT_LEFT,panel)
			var offer:=str(reward.key) if earned and reward.key in catalog.support(target) else ""
			var jump := button("Destination_"+reward.key,catalog.chapter_name(target),Rect2(552,y,308,63 if touch_ui else 40),_destination.bind(target,offer),"flat",false,"",panel,17)
			jump.tooltip_text = jump.text+"\n"+words("带此支援查看简报" if offer!="" else "查看可用此项支援的章节")
			var note := words(desc[1])
			if not earned:note=words(reward.condition)+"    ·    "+note
			y = text_block(panel,note,10,y+(69. if touch_ui else 45.),840.,18,QUIET)+15.
	panel.custom_minimum_size.y = y
	button("Achievements","成就",Rect2(95,764,186,61),go.bind("achievements"))
	var finale := button("Ending","重温尾声",Rect2(304,764,209,61),go.bind("ending"))
	finale.disabled = not catalog.record("level5").get("cleared",false)
	finale.tooltip_text = "通关第八幕后可重温尾声"
	var recall := button("Recollection","回看本幕",Rect2(574,764,220,61),go.bind("recollection"))
	recall.disabled = not record.get("cleared",false)
	recall.tooltip_text = words("通关后可回看本幕。")
	button("History","本幕战绩",Rect2(816,764,202,61),_history_page)
	button("Replay","战前简报",Rect2(1245,763,256,65),go.bind("briefing"),"red").disabled = not level.unlocked
	focus_key = "Record_"+id

func _destination(target: String,offer:="") -> void:
	if offer!="" and offer in catalog.support(target):
		home.state.tactics[target]=offer
	home.revisit("briefing","Support" if offer!="" else "Launch",target)

func _history_page() -> void:
	home.state.history_pick = id
	go("history")

func _recollection() -> void:
	header(catalog.chapter_name(id),"开场与幕间")
	if not record.get("cleared",false):
		label("通关后可回看本幕。",Rect2(300,534,1000,80),24,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
		focus_key = "Back"
		return
	for line in level.get("intro_lines",[]):
		beats.append([line.get("key",""),line.get("who","旁白"),level.region,line.get("text","")])
	var archive: Script = catalog.local("campaign_chronicle")
	var bridge: String = level.epilogue
	if archive and archive.has_method("chapter_bridge_text"):
		bridge = archive.call("chapter_bridge_text",id,{"done_ids":record.get("best_goal_ids",[])})
	if bridge!="":
		beats.append(["narrator","旁白","幕间",bridge])
	if beats.is_empty():
		beats.append(["narrator","旁白",level.region,level.epilogue])
	_read()

func _ending() -> void:
	header("八幕尾声","三败高太尉")
	var result: Dictionary = catalog.record("level5")
	if not result.get("cleared",false):
		label("通关第八幕后可重温尾声。",Rect2(300,534,1000,80),24,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
		focus_key = "Back"
		return
	var epilogue: Script = catalog.local("campaign_epilogue")
	if epilogue and epilogue.has_method("sequence"):
		var cards: Dictionary = catalog.constant("campaign_epilogue","CARDS")
		var branch := "personal" if result.get("gao_escort_memory",false) else "regular"
		for key in epilogue.call("sequence",branch):
			beats.append(cards[key])
	if beats.is_empty():
		beats.append(["","梁山泊","忠义堂",Catalog.ROUTES[7][7]])
	_read()

func _read() -> void:
	button("Skip","返回聚义录",Rect2(95,763,235,60),home.back)
	button("Auto","暂停自动播放",Rect2(348,763,206,60),_auto)
	nodes.Step = label("",Rect2(597,768,408,44),19,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
	button("Previous","上一段",Rect2(1042,763,194,60),_step.bind(-1))
	button("Next","继续",Rect2(1261,763,238,60),_step.bind(1),"red")
	nodes.Speaker = label("",Rect2(295,492,1010,62),33,GOLD,1,HORIZONTAL_ALIGNMENT_CENTER)
	var page:=scroll("Story",Rect2(227,572,1168,163))
	nodes.Speech = label("",Rect2(0,4,1146,147),25,PAPER,0,HORIZONTAL_ALIGNMENT_CENTER,page,true)
	if not touch_ui:label("←    →",Rect2(572,767,125,42),18,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
	_update_beat()
	focus_key = "Next"

func _auto() -> void:
	reading = not reading
	nodes.Auto.text = words("暂停自动播放" if reading else "自动播放")

func _step(amount: int) -> void:
	if beat+amount>=beats.size():
		home.back()
		return
	beat = maxi(0,beat+amount)
	_update_beat()

func _update_beat() -> void:
	beat_time = .0
	var item: Array = beats[beat]
	if is_instance_valid(speaker_face):
		speaker_face.hide()
		speaker_face.queue_free()
	speaker_face=null
	speaker_model=str(item[0])
	if current=="recollection":
		if speaker_model in ["","narrator"]:
			speaker_model=PROLOGUE.get(id,level.hero_key) if beat==0 else str(level.hero_key)
		else:
			speaker_model=APPEARANCE.get(id,{}).get(speaker_model,speaker_model)
	if Diorama.supports(speaker_model):
		var live:=Diorama.new()
		body.add_child(live)
		Ink.at(live,Rect2(648,154,304,304))
		live.portrait_view(speaker_model,beat%2==1)
		speaker_face=live
	else:
		speaker_face=portrait(str(item[0]),Rect2(703,202,194,194))
	nodes.Step.text = "%02d    /    %02d"%[beat+1,beats.size()]
	nodes.Speaker.text = words(item[1])+"    ·    "+words(item[2])
	nodes.Speaker.add_theme_font_size_override("font_size",fit(nodes.Speaker.text,1006.,33,1,18))
	var speech:Label=nodes.Speech
	speech.text=words(item[3])
	var point:=25
	speech.add_theme_font_size_override("font_size",point)
	while point>19 and speech.get_minimum_size().y>154.:
		point-=1
		speech.add_theme_font_size_override("font_size",point)
	speech.size.y=maxf(147.,speech.get_minimum_size().y)
	speech.get_parent().custom_minimum_size.y=speech.size.y+8.
	at("Story").scroll_vertical=0
	if speech.size.y>154.:
		reading=false
	nodes.Auto.text = words("暂停自动播放" if reading else "自动播放")
	nodes.Previous.disabled = beat==0
	nodes.Auto.disabled = beat==beats.size()-1
	nodes.Next.text = words("合卷" if beat==beats.size()-1 else "继续")

func _process(delta: float) -> void:
	if reading and not beats.is_empty() and beat<beats.size()-1:
		beat_time+=delta
		if beat_time>maxf(5.,nodes.Speech.text.length()*.16):
			_step(1)

func back() -> bool:
	if current=="briefing" and home.state.get("pick_support",false):
		_toggle_support()
		return true
	return false

func handle_key(event: InputEventKey) -> bool:
	if current in ["campaign","chronicle","briefing"] and _read_key(event):
		return true
	if not beats.is_empty() and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_SPACE]:
		if event.keycode==KEY_SPACE:
			if beat<beats.size()-1:_auto()
		else:
			_step(-1 if event.keycode==KEY_LEFT else 1)
		return true
	if beats and event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
		at("Story").scroll_vertical+=135 if event.keycode==KEY_PAGEDOWN else -135
		return true
	if current in ["campaign","chronicle"] and event.keycode in [KEY_LEFT,KEY_RIGHT]:
		var index := posmod(Catalog.ORDER.find(id)+(-1 if event.keycode==KEY_LEFT else 1),8)
		_pick(Catalog.ORDER[index])
		return true
	if current=="campaign" and event.keycode in [KEY_ENTER,KEY_KP_ENTER] and level.unlocked:
		var focused := get_viewport().gui_get_focus_owner()
		if focused and focused!=at("Briefing") and not String(focused.name).begins_with("Chapter_"):
			return false
		go("briefing")
		return true
	return false

func _read_key(event:InputEventKey)->bool:
	if event.alt_pressed or DesktopHost.shortcut(event) or event.shift_pressed:
		return false
	var name_key:="RecordDetail" if current=="chronicle" else ("Goal" if current=="campaign" else "Objectives")
	if at("SupportRows"):
		name_key="SupportRows"
	var owner:=get_viewport().gui_get_focus_owner()
	var vertical:=event.keycode in [KEY_UP,KEY_DOWN]
	if vertical and (current!="chronicle" or (owner and not str(owner.name).begins_with("Record_") and owner!=at("Back"))):
		return false
	var pane:ScrollContainer=at(name_key)
	if not pane:return false
	var bar:=pane.get_v_scroll_bar()
	if bar.max_value<=bar.page+1.:return false
	match event.keycode:
		KEY_UP,KEY_DOWN:
			pane.scroll_vertical+=40 if event.keycode==KEY_DOWN else -40
		KEY_PAGEUP,KEY_PAGEDOWN:
			pane.scroll_vertical+=int(bar.page-20.)*(1 if event.keycode==KEY_PAGEDOWN else -1)
		KEY_HOME:pane.scroll_vertical=0
		KEY_END:pane.scroll_vertical=int(bar.max_value)
		_:return false
	return true
