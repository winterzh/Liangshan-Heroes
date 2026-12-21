extends VBoxContainer
## Rich view of a frozen battle ledger. The original report remains in its own scroll view.
const Styles=preload("res://chronicle/interface/desktop_skin.gd")
const Ink=preload("res://ui/ink.gd")
var whole:ScrollContainer
var roster:VBoxContainer
var details:VBoxContainer
var hero_panel:HBoxContainer
var overview_tab:Button
var report_tab:Button
var logs:Array[Dictionary]=[]
var chosen:=-1
var art:Node
var names:Dictionary={}
var keys:Dictionary={}
var per_item:Dictionary={}
var _prepared_id:=0

static func prime_defense_text(host:Control) -> void:
	# Match hud.gd's _ensure_end_controls and show_end. The atlas depends on
	# the actual viewport oversampling and the shadow outline as well as size.
	# An unattached canvas item only populates the font atlas, never a viewport.
	if not host.is_inside_tree():return
	var body_font:=host.get_theme_font("font","Label")
	var outline:=host.get_theme_constant("shadow_outline_size","Label")
	if host.get_theme_color("font_shadow_color","Label").a<=0.:outline=0
	var scale:=host.get_viewport().get_oversampling()
	var wide:=Localize.is_wide_locale()
	var item:=RenderingServer.canvas_item_create()
	var title:=Localize.text("旗开得胜！")+Localize.text("功败垂成……")
	_prime_run(item,Ink.face(0),title,29 if wide else 34,outline,scale)
	var subtitle:=PackedStringArray()
	for key in ["官军围剿一波波尽数瓦解——梁山大寨，固若金汤！","忠义堂被攻破，杏黄旗倒下了……",
			"%s\n此役歼灭敌军 %d 人。%s","\n基础通关：%s","完成","未完成"]:
		subtitle.append(Localize.text(key))
	_prime_run(item,body_font," ".join(subtitle)+" 0123456789",16 if wide else 17,outline,scale)
	# Bounded translation keys only. No snapshot, hero enumeration or user-supplied text.
	var body:=PackedStringArray()
	for key in ["驻守战报","%s    %s    第 %d / %d 波    歼敌 %d    敌将 %d","忠义堂","山前关","东山关","水寨关",
			"山前大路","鸭嘴滩","金沙滩","歼敌 / 来敌","失守",
			"采金 %d    伐木 %d    竣工 %d    研究 %d    机关触发 %d/%d",
			"赏金 %d    市集换入金 %d    换入木 %d    余金 %d    余木 %d",
			"招募 %d    英雄重返 %d    我军阵亡 %d    修复耐久 %d",
			"%s　击杀 %d　伤害 %s　承伤 %s　治疗 %s"]:
		body.append(Localize.text(key))
	_prime_run(item,body_font," ".join(body)+" 0123456789QWER.kM:%",17,outline,scale)
	RenderingServer.free_rid(item)

static func _prime_run(item:RID,font:Font,content:String,px:int,outline:int,scale:float) -> void:
	var text:=content.replace("\n"," ").replace("%s","").replace("%d","")
	font.draw_string(item,Vector2.ZERO,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color.WHITE,
		TextServer.JUSTIFICATION_NONE,TextServer.DIRECTION_AUTO,TextServer.ORIENTATION_HORIZONTAL,scale)
	if outline > 0:
		font.draw_string_outline(item,Vector2.ZERO,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,outline,Color.WHITE,
			TextServer.JUSTIFICATION_NONE,TextServer.DIRECTION_AUTO,TextServer.ORIENTATION_HORIZONTAL,scale)

func setup(scroll:ScrollContainer)->void:
	name="DesktopResults"
	whole=scroll
	art=get_node_or_null("/root/Art")
	add_theme_constant_override("separation",12)
	var tabs:=HBoxContainer.new()
	tabs.add_theme_constant_override("separation",8)
	add_child(tabs)
	overview_tab=_tab(tabs,"HeroScores","英雄战绩",false)
	report_tab=_tab(tabs,"FullLog","完整战报",true)
	hero_panel=HBoxContainer.new()
	hero_panel.name="Breakdown"
	hero_panel.add_theme_constant_override("separation",24)
	add_child(hero_panel)
	roster=_pane("Heroes",244.)
	var line:=ColorRect.new()
	line.color=Color("bedcca40")
	line.custom_minimum_size.x=1
	hero_panel.add_child(line)
	details=_pane("Skills",0.)

func _pane(id:String,w:float)->VBoxContainer:
	var rail:=ScrollContainer.new()
	rail.name=id
	rail.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	rail.follow_focus=true
	rail.custom_minimum_size=Vector2(w,263.)
	if w==0.:rail.size_flags_horizontal=SIZE_EXPAND_FILL
	hero_panel.add_child(rail)
	var stack:=VBoxContainer.new()
	stack.add_theme_constant_override("separation",5)
	stack.size_flags_horizontal=SIZE_EXPAND_FILL
	rail.add_child(stack)
	return stack

func _tab(host:Control,id:String,key:String,all_lines:bool)->Button:
	var tab:=Button.new()
	tab.name=id
	tab.toggle_mode=true
	tab.add_theme_font_size_override("font_size",17)
	tab.custom_minimum_size=Vector2(162,36)
	Styles.choice(tab)
	Localize.bind_text(tab,key)
	tab.pressed.connect(toggle.bind(all_lines))
	host.add_child(tab)
	return tab

func toggle(full:bool)->void:
	whole.visible=full
	hero_panel.visible=not full
	overview_tab.set_pressed_no_signal(not full)
	report_tab.set_pressed_no_signal(full)

func _clear(holder:Node)->void:
	for node in holder.get_children():
		holder.remove_child(node)
		node.queue_free()

func prepare_defense(battle)->void:
	if not is_instance_valid(battle) or not battle.track_hero_combat_stats:return
	_populate(battle,true)
	_prepared_id=battle.get_instance_id()

func refresh(battle,report:String,defense:bool)->void:
	# Consume only the roster prepared for this terminal event. A later
	# refresh (including a language change) must rebuild all labels.
	var ready_id:=_prepared_id
	_prepared_id=0
	if report.is_empty():battle=null
	if defense and is_instance_valid(battle) and battle.get_instance_id()==ready_id:return
	_populate(battle,defense)

func _populate(battle,defense:bool)->void:
	_clear(roster)
	_clear(details)
	logs.clear()
	chosen=-1
	names.clear()
	keys.clear()
	per_item.clear()
	hide()
	if not is_instance_valid(battle):return
	# Kills-only battles keep their original report. Never manufacture missing combat stats.
	if not battle.track_hero_combat_stats:return
	for id in battle.hero_combat_stats:
		var row:Dictionary=battle.hero_combat_stats[id].duplicate(true)
		var hero:=str(row.get("key",id))
		row.key=hero
		var slots:Array=battle._active_ability_ids_for_hero(hero).duplicate(true)
		var seen:={}
		for entry in slots:seen[str(entry.id)]=true
		for other in row.get("skill_damage",{}):
			if not seen.has(other):slots.append({"slot":-1,"id":other})
		for entry in slots:
			var ability:=str(entry.id)
			var slot:=int(entry.slot)
			names[ability]=str(battle.ability_def(ability).get("name",ability))
			keys[ability]=OS.get_keycode_string(int(Settings.keybinds.get("command_"+str(slot),KEY_NONE))) if slot>=0 else ""
			if keys[ability]=="" and slot>=0:keys[ability]=str(slot+1)
		row.actions=slots
		for item in row.get("item_stats",{}):
			per_item[item]=str(row.item_stats[item].get("name",battle.item_def(item).get("name",item)))
		logs.append(row)
	if logs.is_empty():return
	logs.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
		var left:=int(a.get("kills",0))
		var right:=int(b.get("kills",0))
		return left>right if left!=right else float(a.get("damage",0.))>float(b.get("damage",0.)))
	show()
	for i in logs.size():
		var row:=logs[i]
		var button:=Button.new()
		button.name="Hero_"+str(row.key)
		button.toggle_mode=true
		button.clip_text=true
		button.custom_minimum_size=Vector2(0.,48.)
		button.add_theme_font_size_override("font_size",18)
		if art:
			var icon:Texture2D=art.ui_portrait_texture(row.key)
			if icon:
				button.icon=icon
				button.expand_icon=true
				button.add_theme_constant_override("icon_max_width",36)
				button.add_theme_constant_override("h_separation",12)
		Styles.choice(button,true)
		button.text=Localize.current_text(str(row.get("name",row.key)))
		button.tooltip_text=button.text
		button.pressed.connect(_select.bind(i))
		button.focus_entered.connect(_select.bind(i))
		roster.add_child(button)
	_select(0)
	toggle(defense)

func _select(index:int)->void:
	if index<0 or index>=logs.size():return
	for i in roster.get_child_count():
		roster.get_child(i).set_pressed_no_signal(i==index)
	if index==chosen:return
	chosen=index
	_clear(details)
	var row:=logs[index]
	var metrics:=HBoxContainer.new()
	details.add_child(metrics)
	for item in [["击杀","kills"],["伤害","damage"],["承伤","taken"],["治疗","healing"]]:
		var pair:=VBoxContainer.new()
		pair.size_flags_horizontal=SIZE_EXPAND_FILL
		pair.add_theme_constant_override("separation",0)
		metrics.add_child(pair)
		_word(pair,Localize.text(item[0]),15,Styles.SOFT)
		var value:=_number(row.get(item[1],0))
		_word(pair,value,23,Styles.TEAL if item[1]=="healing" else Styles.GOLD)
	var rule:=ColorRect.new()
	rule.custom_minimum_size.y=1.
	rule.color=Color("aed2c534")
	details.add_child(rule)
	var damage:Dictionary=row.get("skill_damage",{})
	var peak:=1.
	for n in damage.values():peak=maxf(peak,float(n))
	for entry in row.actions:
		var id:=str(entry.id)
		var line:=HBoxContainer.new()
		line.name="Skill_"+id
		line.custom_minimum_size.y=39.
		line.add_theme_constant_override("separation",10)
		details.add_child(line)
		var shortcut:=_word(line,keys.get(id,""),15,Styles.GOLD)
		shortcut.custom_minimum_size.x=49.
		shortcut.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		if art:
			var icon=art.ability_icon_texture(art.ability_icon_path(id))
			if UITheme.is_sigil(icon):
				var seal:=UITheme.SkillMedallion.new(icon)
				seal.custom_minimum_size=Vector2(34.,34.)
				line.add_child(seal)
			elif icon:
				var thumb:=TextureRect.new()
				thumb.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
				thumb.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				thumb.custom_minimum_size=Vector2(34.,34.)
				thumb.texture=icon
				line.add_child(thumb)
		var text:=_word(line,Localize.text(names.get(id,id)),17,Styles.PAPER)
		text.size_flags_horizontal=SIZE_EXPAND_FILL
		var amount:=float(damage.get(id,0.))
		var meter:=Control.new()
		meter.custom_minimum_size=Vector2(111.,28.)
		meter.draw.connect(_draw_amount.bind(meter,amount/peak))
		line.add_child(meter)
		var out:=_word(line,_number(amount),17,Styles.GOLD)
		out.custom_minimum_size.x=90.
		out.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	for id in row.get("item_stats",{}):
		var item:Dictionary=row.item_stats[id]
		var info:=Localize.format_text("\n　物品 %s　伤害 %s　治疗 %s　击杀 %d",[Localize.text(per_item.get(id,id)),_number(item.get("damage",0)),_number(item.get("healing",0)),int(item.get("kills",0))])
		var lbl:=_word(details,info.strip_edges(),16,Styles.TEAL)
		lbl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var right:=details.get_parent() as ScrollContainer
	right.scroll_vertical=0

func _draw_amount(target:Control,value:float)->void:
	var bar:=Rect2(0.,target.size.y*.5-2.,target.size.x,4.)
	target.draw_rect(bar,Color("365756"))
	if value>0.:
		bar.size.x=maxf(2.,bar.size.x*value)
		target.draw_rect(bar,Styles.TEAL)

func _word(parent:Container,value:String,px:int,color:Color)->Label:
	var word:=Ink.label(parent,value,px,Rect2(),color,2,HORIZONTAL_ALIGNMENT_LEFT)
	word.clip_text=true
	word.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	word.tooltip_text=value
	word.mouse_filter=MOUSE_FILTER_PASS
	word.custom_minimum_size.x=42.
	return word

func _number(value:float)->String:
	if value>=1000000.:return "%.1fM"%(value/1000000.)
	if value>=1000.:return "%.1fk"%(value/1000.)
	return str(roundi(maxf(0.,value)))
