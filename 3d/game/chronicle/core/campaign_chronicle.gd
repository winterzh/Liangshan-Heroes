extends ColorRect
## 纯展示型「梁山聚义录」与八幕章回叙事登记表（C4）：
## 100% 从既有 Campaign.records 实时只读派生，零新增持久化字段，零永久数值被动。

signal closed

const CHAPTER_DATA := {
	"level6": {
		"region": "沧州道 · 野猪林",
		"map_pos": Vector2(0.08, 0.25),
		"hero_key": "lu_zhishen",
		"heroes": ["lu_zhishen", "lin_chong"],
		"victory_title": "禅杖破奸计 · 林冲脱险！",
		"bridge_text": "野猪林脱险后，林冲终被逼上梁山；而东溪村晁盖正密谋劫取梁中书十万贯生辰纲。",
		"quote": "花和尚倒拔垂杨柳之威犹在，禅杖拦棍护豹子头杀出野猪林，从此义气震江湖。",
		"locked_quote": "尚未踏足野猪林——通关第 1 幕即可收录此回梁山事迹。",
	},
	"level1": {
		"region": "济州境 · 黄泥冈",
		"map_pos": Vector2(0.20, 0.72),
		"hero_key": "chao_gai",
		"heroes": ["chao_gai", "wu_yong", "gongsun_sheng", "liu_tang"],
		"victory_title": "智夺生辰纲 · 七星扬威！",
		"bridge_text": "黄泥冈劫纲事发，七星齐聚水泊梁山；与此同时，行者武松正流落孟州，遇施恩诉苦快活林。",
		"quote": "赤日炎炎似火烧，吴用妙计定蒙汗，晁盖七星智取十万贯生辰纲，揭开梁山聚义序幕。",
		"locked_quote": "尚未智取生辰纲——通关第 2 幕即可收录七星黄泥冈事迹。",
	},
	"level7": {
		"region": "孟州道 · 快活林",
		"map_pos": Vector2(0.32, 0.26),
		"hero_key": "wu_song",
		"heroes": ["wu_song"],
		"victory_title": "醉拳震孟州 · 快活林易主！",
		"bridge_text": "快活林威震江湖，江州城却风云突变——宋江浔阳楼题反诗下狱，梁山众好汉急赴法场营救！",
		"quote": "三碗不过冈犹未尽兴，武松玉环步配鸳鸯脚醉打蒋门神，快活林重归义士之手。",
		"locked_quote": "尚未醉打蒋门神——通关第 3 幕即可收录武松快活林事迹。",
	},
	"level2": {
		"region": "浔阳江 · 江州城",
		"map_pos": Vector2(0.45, 0.74),
		"hero_key": "li_kui",
		"heroes": ["song_jiang", "li_kui", "hua_rong", "dai_zong"],
		"victory_title": "大闹江州城 · 白龙庙聚义！",
		"bridge_text": "白龙庙大聚义后，梁山声势日隆；独龙冈祝家庄却扣押时迁、公然挑衅，宋江决定兴师三打！",
		"quote": "黑旋风双斧排头杀入法场，众好汉力救宋江戴宗，白龙庙小聚义自此威名远播。",
		"locked_quote": "尚未劫江州法场。通关第四幕后收录营救事迹。",
	},
	"level3": {
		"region": "独龙冈 · 祝家庄",
		"map_pos": Vector2(0.57, 0.28),
		"hero_key": "song_jiang",
		"heroes": ["hu_sanniang", "sun_li", "shi_qian"],
		"victory_title": "三打祝家庄 · 独龙冈克捷！",
		"bridge_text": "祝家庄既平，高俅大怒，特遣呼延灼统领铁甲连环马围剿梁山，非徐宁钩镰枪不能破！",
		"quote": "正门佯攻调走栾廷玉，病尉迟孙立偏门策应，梁山一举攻克独龙冈、尽救落难兄弟。",
		"locked_quote": "尚未克祝家庄——通关第 5 幕即可收录三打祝家庄事迹。",
	},
	"level4": {
		"region": "梁山北 · 卧牛坡",
		"map_pos": Vector2(0.69, 0.72),
		"hero_key": "xu_ning",
		"heroes": ["xu_ning", "qin_ming"],
		"victory_title": "钩镰破铁骑 · 连环马俱翻！",
		"bridge_text": "大破连环马威震朝野，大名府卢俊义却遭陷害入狱，吴用定计元宵夜火烧翠云楼里应外合！",
		"quote": "金枪手徐宁传授钩镰枪法，钩倒一马连环俱翻，呼延灼铁甲重骑一夜瓦解。",
		"locked_quote": "尚未破连环马——通关第 6 幕即可收录徐宁破铁骑事迹。",
	},
	"level8": {
		"region": "北京府 · 大名城",
		"map_pos": Vector2(0.81, 0.26),
		"hero_key": "wu_yong",
		"heroes": ["lu_junyi", "shi_xiu", "chai_jin", "yue_he"],
		"victory_title": "火映翠云楼 · 智劫大名府！",
		"bridge_text": "玉麒麟卢俊义归山，梁山兵精粮足；高俅亲统十节度使与海鳅大船压境，八幕终战一触即发！",
		"quote": "元宵灯夜时迁火烧翠云楼，柴进乐和入牢开枷，众好汉力破闻达截杀、喜迎玉麒麟归山。",
		"locked_quote": "尚未智取大名府——通关第 7 幕即可收录翠云楼举火事迹。",
	},
	"level5": {
		"region": "八百里 · 梁山泊",
		"map_pos": Vector2(0.92, 0.64),
		"hero_key": "song_jiang",
		"heroes": ["zhang_shun", "zhang_heng", "ruan_xiaowu", "ruan_xiaoqi"],
		"victory_title": "三败高太尉 · 八百里水泊大定！",
		"bridge_text": "三败高太尉，忠义堂旗帜猎猎，梁山声震天下！可重温各幕补齐演义印，或转战据守与对战。",
		"quote": "十节度使水陆俱败，火船连锁焚官舰，浪里白条张顺凿船生擒高俅，八幕聚义圆满收官！",
		"locked_quote": "尚未三败高太尉——通关第 8 幕即可完成八幕梁山聚义录。",
	},
}


static func chapter_meta(level_id: String) -> Dictionary:
	return CHAPTER_DATA.get(level_id, {})


# Settlement reads only the frozen result of this battle, even on a replay.
static func chapter_victory_title(level_id: String, result: Dictionary = {}) -> String:
	if level_id == "level4" and not result.get("done_ids",[]).has("lhm_hooks"):
		return "铁骑溃散 · 官军大营告破！"
	if level_id == "level8" and not result.get("done_ids",[]).has("daming_signal"):
		return "大名府突围 · 两位好汉脱险！"
	if level_id == "level6" and not result.get("done_ids", []).has("stealth_rescue"):
		return "野猪林脱险 · 鲁智深护行！"
	if level_id == "level1" and not result.get("done_ids", []).has("wine_scheme"):
		return "黄泥冈突围 · 七车出冈！"
	if level_id == "level2" and not result.get("done_ids", []).has("bailong_meeting"):
		return "江州脱险 · 扬帆离岸！"
	var meta: Dictionary = CHAPTER_DATA.get(level_id, {})
	var t := String(meta.get("victory_title", ""))
	return t if not t.is_empty() else "旗开得胜！"


static func chapter_bridge_text(level_id: String, result: Dictionary = {}) -> String:
	if level_id == "level2" and not result.get("done_ids", []).has("bailong_meeting"):
		return "宋江、戴宗平安归山。得知时迁被扣，宋江点兵前往独龙冈。"
	var meta: Dictionary = CHAPTER_DATA.get(level_id, {})
	return String(meta.get("bridge_text", ""))


# Missing history is not evidence that a route was taken or skipped.
static func chapter_quote(level_id: String, record: Dictionary) -> String:
	var meta := chapter_meta(level_id)
	if not record.get("cleared", false):
		return String(meta.get("locked_quote", ""))
	var ids: Array = record.get("best_goal_ids", [])
	if level_id=="level4" and not ids.has("lhm_hooks"):
		return "十二骑已败，官军大营告破，呼延灼单骑败走青州。"
	if level_id=="level5":
		if record.get("gao_escort_memory",false) or ids.has("gao_capture"):
			return "张顺水上接俘，岸军亲押高俅至忠义堂。宋江礼待，随后放归。"
		return "三败高俅，水泊大捷。高俅被擒后，宋江以礼相待，送他回京。"
	if level_id == "level8":
		if record.get("earned_tactic")=="fire_wind" or ids.has("daming_signal"):
			return "翠云楼火起，内外合力夺门，卢俊义、石秀双双脱险！"
		return "大名府一役，卢俊义、石秀同归梁山。"
	if level_id == "level6" and record.get("earned_tactic") != "lu_escort" and not ids.has("stealth_rescue"):
		return "鲁智深赶到野猪林，救下林冲，又护送他上了沧州路。"
	if level_id == "level1" and record.get("earned_tactic") != "disguise" and not ids.has("wine_scheme"):
		return "七星齐心，将七车十一担生辰纲运出黄泥冈。"
	if level_id == "level7":
		if record.get("earned_tactic") == "wu_intercept" or ids.has("signature_fists"):
			return "玉环步接鸳鸯脚，蒋门神告饶，快活林归还施恩！"
		return "蒋门神当场告饶，快活林归还施恩。"
	if level_id == "level3":
		if record.get("earned_tactic") == "shi_scout" or ids.has("zhu_inside"):
			return "内应打开偏门，梁山破庄救出了时迁等人。"
		return "梁山攻破祝家庄，时迁等人脱困。"
	if level_id == "level2":
		if record.get("earned_tactic") != "old_friends" and not ids.has("bailong_meeting") and not Campaign.has_jiangzhou_rescue_record(record):
			return "众好汉劫了江州法场，护送宋江、戴宗登船脱险。"
		# The permanent rescue memory alone does not prove Li Kui led this attack.
		if not (ids.has("bailong_meeting") and ids.has("li_kui_first")):
			return "宋江、戴宗在白龙庙与张顺、张横会合，随后登船脱险。"
	return String(meta.get("quote", ""))


func _ready() -> void:
	name = "CampaignChronicle"
	theme = UITheme.shared()
	color = Color(0.03, 0.024, 0.018, 0.96)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	closed.emit()
	queue_free()


func _build() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 44
	margin.offset_right = -44
	margin.offset_top = 18
	margin.offset_bottom = -18
	add_child(margin)

	var panel := PanelContainer.new()
	panel.name = "ChroniclePanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UITheme.INK_SOFT, 0.98)
	sb.border_color = UITheme.COPPER
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)
	margin.add_child(panel)

	var root_box := VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 10)
	panel.add_child(root_box)

	# 统计：完全只读派生自 Campaign.records（无任何额外存盘或属性加成）
	var cleared_count := 0
	var seals_done := 0
	var seals_total := 0
	var hero_count := 0
	var seen_heroes := {}
	for lid in Campaign.STORY_ORDER:
		var rec: Dictionary = Campaign.level_record(lid)
		var is_cleared: bool = bool(rec.get("cleared", false))
		if is_cleared:
			cleared_count += 1
		seals_done += int(rec.get("best_done", 0))
		var stotal := int(rec.get("story_total", 0))
		if stotal <= 0:
			var idx := Campaign.index_for_id(lid)
			if idx >= 0:
				var scr: Script = load(String(Campaign.LEVELS[idx]["script"]))
				if scr != null:
					stotal = scr.new().campaign_story_goals().size()
		seals_total += stotal
		if is_cleared:
			for hkey in CHAPTER_DATA.get(lid, {}).get("heroes", []):
				if not seen_heroes.has(hkey):
					seen_heroes[hkey] = true
					hero_count += 1

	var title_lbl := Label.new()
	Localize.bind_text(title_lbl, "梁山聚义录 · 八幕功绩卷")
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 20 if Localize.is_wide_locale() else 24)
	title_lbl.add_theme_color_override("font_color", UITheme.PAPER_DARK)
	root_box.add_child(title_lbl)

	var seals:=0
	for level_id in Campaign.STORY_ORDER:
		var record:Dictionary=Campaign.level_record(level_id)
		if record.get("cleared",false) and record.get("story_complete",false):seals+=1
	var summary_lbl := Label.new()
	summary_lbl.name = "ChronicleSummary"
	Localize.bind_format(summary_lbl, "通关 %d/8 · 演义印 %d/8 · 目标 %d/%d · 留名好汉 %d 位",
		[cleared_count,seals,seals_done,seals_total,hero_count])
	summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_lbl.add_theme_font_size_override("font_size", 13 if Localize.is_wide_locale() else 14)
	summary_lbl.add_theme_color_override("font_color", UITheme.COPPER_LIGHT)
	root_box.add_child(summary_lbl)

	root_box.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.name = "ChronicleScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_box.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	for step_i in range(Campaign.STORY_ORDER.size()):
		var lid: String = Campaign.STORY_ORDER[step_i]
		var idx := Campaign.index_for_id(lid)
		var info: Dictionary = Campaign.LEVELS[idx] if idx >= 0 else {}
		var meta: Dictionary = CHAPTER_DATA.get(lid, {})
		var rec: Dictionary = Campaign.level_record(lid)
		var is_cleared: bool = bool(rec.get("cleared", false))
		var full_story: bool = bool(rec.get("story_complete", false))
		var b_done: int = int(rec.get("best_done", 0))
		var b_total: int = int(rec.get("story_total", 0))
		if b_total <= 0 and idx >= 0:
			var scr: Script = load(String(info["script"]))
			if scr != null:
				b_total = scr.new().campaign_story_goals().size()

		var row_card := PanelContainer.new()
		row_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(0.11, 0.095, 0.075, 0.94) if is_cleared else Color(0.075, 0.068, 0.058, 0.85)
		rsb.border_color = UITheme.COMPLETE if full_story else (UITheme.COPPER if is_cleared else Color(0.32, 0.28, 0.22, 0.7))
		rsb.set_border_width_all(1)
		rsb.set_corner_radius_all(3)
		rsb.content_margin_left = 14
		rsb.content_margin_right = 14
		rsb.content_margin_top = 8
		rsb.content_margin_bottom = 8
		row_card.add_theme_stylebox_override("panel", rsb)
		list.add_child(row_card)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 14)
		row_card.add_child(hbox)

		# 左列：章回信息与事迹
		var text_col := VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.add_theme_constant_override("separation", 3)
		hbox.add_child(text_col)

		var head_line := Label.new()
		var mark_str := "★ " if full_story else ("✓ " if is_cleared else "· ")
		Localize.bind_render(head_line, func() -> String:
			return "%s%s · %s  [%s]  (%d/%d)" % [
				mark_str,
				Localize.format_text("第 %d 幕", step_i + 1),
				Localize.text(String(info.get("title", lid))),
				Localize.text(String(meta.get("region", ""))),
				b_done,
				b_total,
			])
		head_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head_line.add_theme_font_size_override("font_size", 14 if Localize.is_wide_locale() else 16)
		head_line.add_theme_color_override("font_color", UITheme.COMPLETE if full_story else (UITheme.PAPER_DARK if is_cleared else UITheme.PAPER_MUTED))
		text_col.add_child(head_line)

		var quote_lbl := Label.new()
		Localize.bind_text(quote_lbl, chapter_quote(lid, rec))
		quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quote_lbl.add_theme_font_size_override("font_size", 12 if Localize.is_wide_locale() else 13)
		quote_lbl.add_theme_color_override("font_color", UITheme.PAPER if is_cleared else UITheme.PAPER_MUTED)
		text_col.add_child(quote_lbl)
		if is_cleared and OS.get_name()=="Windows":
			var support:=preload("res://chronicle/core/campaign_support.gd")
			var info_row:=Label.new()
			info_row.name="Honors_"+lid
			info_row.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			info_row.add_theme_font_size_override("font_size",13)
			info_row.add_theme_color_override("font_color",UITheme.COPPER_LIGHT)
			Localize.bind_render(info_row,func()->String:
				var reward:Dictionary=support.Catalog.REWARDS[lid]
				var labels:Array[String]=[Localize.text(support.LABELS[reward.clear][0])]
				if rec.get("earned_tactic","")==reward.special:labels.append(Localize.text(support.LABELS[reward.special][0]))
				if lid=="level5" and rec.get("gao_escort_memory",false):labels.append(Localize.text("战功 · 擒俘押堂"))
				return "   /   ".join(labels))
			text_col.add_child(info_row)

		# 右列：本幕留名好汉头像徽章（未通关时以玄铁暗色剪影呈现）
		var heroes_box := HBoxContainer.new()
		heroes_box.alignment = BoxContainer.ALIGNMENT_END
		heroes_box.add_theme_constant_override("separation", 6)
		hbox.add_child(heroes_box)

		for hkey in meta.get("heroes", []):
			var chip := VBoxContainer.new()
			chip.alignment = BoxContainer.ALIGNMENT_CENTER
			chip.custom_minimum_size = Vector2(56, 56)
			heroes_box.add_child(chip)

			var tex := TextureRect.new()
			tex.custom_minimum_size = Vector2(40, 40)
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex.texture = Art.portrait_texture(String(hkey))
			tex.modulate = Color.WHITE if is_cleared else Color(0.28, 0.26, 0.24, 0.85)
			var hdef: Dictionary = Defs.UNITS.get(String(hkey), {})
			Localize.bind_text(tex, String(hdef.get("name", String(hkey))), &"tooltip_text")
			chip.add_child(tex)

			var nlbl := Label.new()
			nlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nlbl.custom_minimum_size = Vector2(56, 0)
			nlbl.clip_text = true
			nlbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			nlbl.add_theme_font_size_override("font_size", 11)
			nlbl.add_theme_color_override("font_color", UITheme.PAPER if is_cleared else UITheme.PAPER_MUTED)
			Localize.bind_text(nlbl, String(hdef.get("name", String(hkey))) if is_cleared else "？")
			chip.add_child(nlbl)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	root_box.add_child(footer)

	var back_btn := Button.new()
	back_btn.name = "ChronicleBackBtn"
	Localize.bind_text(back_btn, "← 返回舆图")
	back_btn.custom_minimum_size = Vector2(200, 38)
	back_btn.add_theme_font_size_override("font_size", 15 if Localize.is_wide_locale() else 16)
	back_btn.pressed.connect(_close)
	footer.add_child(back_btn)
	if OS.get_name() == "Windows":
		back_btn.gui_input.connect(_scroll_from_keyboard.bind(scroll, back_btn))
	if OS.get_name()=="Windows" and Campaign.level_record("level5").get("cleared",false):
		var replay:=Button.new()
		replay.name="ReplayChronicle"
		Localize.bind_text(replay,"重看尾声")
		replay.custom_minimum_size=Vector2(180,38)
		replay.pressed.connect(func():
			if has_node("CampaignEpilogue"):return
			var outcome:="personal" if Campaign.level_record("level5").get("gao_escort_memory",false) else "regular"
			var page:=preload("res://chronicle/core/campaign_epilogue.gd").new()
			page.play(self,outcome,replay))
		footer.add_child(replay)
	back_btn.grab_focus()


func _scroll_from_keyboard(event: InputEvent, scroll: ScrollContainer, button: Button) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	var bar := scroll.get_v_scroll_bar()
	match event.keycode:
		KEY_UP: scroll.scroll_vertical -= 40
		KEY_DOWN: scroll.scroll_vertical += 40
		KEY_PAGEUP: scroll.scroll_vertical -= int(bar.page)
		KEY_PAGEDOWN: scroll.scroll_vertical += int(bar.page)
		KEY_HOME: scroll.scroll_vertical = 0
		KEY_END: scroll.scroll_vertical = int(bar.max_value)
		_: return
	button.accept_event()
