extends "res://chronicle/front/book_frame.gd"
## 图鉴只读本作数据。头像用于书页，能进入三维人物志的条目单独提供入口。
const Profiles=preload("res://chronicle/interface/folio_traits.gd")
const Library = preload("res://chronicle/front/catalog.gd")
const Diorama = preload("res://chronicle/front/diorama.gd")
const Showcase = preload("res://chronicle/exercise/roster.gd")
const Repertoire = preload("res://chronicle/front/repertoire.gd")
const TABS := ["一百单八将","英雄·大将","兵种","建筑","物品","科技","剧情造型","舟船车械"]
const WARDROBE := 6 # 仅是内部条目类型。关于同一人的造型从其个人页进入。
const CATEGORIES:=[0,1,2,7,3,4,5]
const STANDALONE:=["guard","imperial","hook_training_dummy","villager","man_rider","eidolon","skeleton","treant"]
const FLEET := 7
const STATS := {
	"hp":"生命","atk":"攻击","defense":"护甲","cd":"攻击间隔","range":"射程","speed":"移速",
	"cost_gold":"金钱","cost_wood":"木材","pop":"人口","train_time":"训练时间","build_time":"建造时间",
	"provides_pop":"增加人口","garrison_cap":"驻军","min_age":"山寨等级","bonus_cav":"克骑倍率",
	"splash":"溅射半径","bonus_hero":"对将倍率","slow_mult":"减速幅度","slow_dur":"减速时间",
	"aura":"光环","aura_r":"光环半径","aura_p":"光环倍率","res_amount":"基础储量"
}
const AURAS:={"atk":"攻击","speed":"移速","def":"护甲"}
var bios: Script
var defs: Script
var art: Node
var tab := 0
var listing: Control
var detail: Control
var head: Control
var appearances:={}
var base_of:={}
var preview_return_lore:=false
var rows_y:={}
var count: Label
var group := {}
var index := {}
var models: Dictionary
var units: Dictionary
var fleet := {}
var scenery := {}
var chapter := ""
var chapter_owner := ""
var skill_data: Dictionary
var part := 0
var entries := []
var selected := ""
var lore := false
var techs: Dictionary
var preview: Diorama
var _nominal_fov:=0.
var modeling := false
var bookmarks: Array = []
var _rune_offset:=0.
var _rune_count:=0

func build() -> void:
	heading=words("梁山图鉴")
	bios = catalog.local("bios")
	defs = catalog.local("defs")
	art = get_node_or_null("/root/Art")
	techs = catalog.constant("defs","TECHS")
	units=catalog.units.duplicate()
	var water:Dictionary=catalog.chapter_data("level5").units
	for key in water:
		if key=="shipyard" or water[key].get("movement_profile","")=="water":
			units[key]=water[key]
			fleet[key]=true
	for key in ["guan_zhanchuan","siege_ram","siege_cata","treasure_cart"]:
		if units.has(key):fleet[key]=true
	if fleet.has("treasure_cart"):
		units.treasure_cart=catalog.chapter_data("level1").units.treasure_cart
	chapter=home.state.get("codex_chapter","")
	chapter_owner=home.state.get("codex_owner","")
	if chapter in catalog.levels and chapter_owner in catalog.chapter_data(chapter).units:
		units[chapter_owner]=catalog.chapter_data(chapter).units[chapter_owner]
	else:
		chapter=""
		chapter_owner=""
	tab = home.state.get("codex_tab",0)
	selected = home.state.get("codex_id","")
	lore = home.state.get("codex_lore",true)
	modeling = home.state.get("codex_preview",false)
	preview_return_lore=home.state.get("codex_return_lore",false)
	bookmarks = home.state.get("codex_trail",[])
	_index_entries()
	if tab not in CATEGORIES:
		tab=group.get(selected,0)
		if tab not in CATEGORIES:tab=0
		home.state.codex_tab=tab
		if group.get(selected,0)==WARDROBE:
			home.state.codex_search=_title(selected)
	_build_nav()
	var search:=_build_panes()
	_search(search.text)
	if selected!="" and at("Book_"+selected):
		at("List").call_deferred("ensure_control_visible",at("Book_"+selected))
	focus_key = "Tab"+str(tab)

func _focus()->void:
	super._focus()
	# 先把键盘焦点交回演示按钮，避免 follow_focus 再次滚动正文。
	_restore_scroll()

func _build_nav()->void:
	_measure_book()
	for id in CATEGORIES:
		_captions.append(words(TABS[id]))
		_nav_ids.append("Tab"+str(id))
	_captions.append_array([words("驻守军令"),words("音频馆"),words("返回")+("" if touch_ui else "   Esc")])
	_nav_ids.append_array(["Guide","Listen","Back"])
	_measure_nav()
	for i in CATEGORIES.size():
		var id:int=CATEGORIES[i]
		button(_nav_ids[i],TABS[id],_nav_rects[i],_tab.bind(id),"branch",tab==id,"",null,19)
	button("Guide","驻守军令",_nav_rects[7],_manual,"tool",false,"",null,17)
	var listen:=button("Listen","音频馆",_nav_rects[8],_leave.bind("audio"),"tool",false,"",null,17)
	if not touch_ui:listen.tooltip_text=DesktopHost.hint(words("音乐")+"  Ctrl + 2    "+words("音效")+"  Ctrl + 3")
	button("Back",_captions[9],_nav_rects[9],home.back,"tool",false,"",null,17)

func _build_panes()->LineEdit:
	var search:=input("Search",home.state.get("codex_search",""),_search_box,words("搜索图鉴")+("" if touch_ui else DesktopHost.hint("    Ctrl + F")))
	search.add_theme_font_size_override("font_size",24 if touch_ui else 16)
	Ink.at(search,_search_box)
	if not touch_ui:search.tooltip_text=words("Ctrl + F   搜姓名、诨名、技能或代号")
	search.text_changed.connect(_search)
	search.text_submitted.connect(_select_first)
	listing=scroll("List",_list_box)
	# 只保留内容的最小高度。旧宽度若作为最小宽度，会卡住从超宽屏缩回普通窗口的外框。
	listing.custom_minimum_size.x=0.
	listing.size_flags_horizontal=SIZE_EXPAND_FILL
	count=label("",_count_box,14,QUIET)
	head=Control.new()
	body.add_child(head)
	head.mouse_filter=MOUSE_FILTER_IGNORE
	Ink.at(head,_head_box)
	detail=scroll("Detail",_detail_box)
	detail.custom_minimum_size.x=0.
	detail.size_flags_horizontal=SIZE_EXPAND_FILL
	# 点击正文可直接用方向键阅读，单纯滚轮浏览不会夺走名录或搜索栏的键盘焦点。
	detail.mouse_filter=MOUSE_FILTER_PASS
	at("Detail").focus_mode=FOCUS_CLICK
	var bar:VScrollBar=at("Detail").get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll",Ink.box(Color("83775a26"),Color.TRANSPARENT,0,2))
	bar.add_theme_stylebox_override("grabber",Ink.box(Color("626f5c96"),Color.TRANSPARENT,0,3))
	bar.add_theme_stylebox_override("grabber_highlight",Ink.box(Color("566b5d"),Color.TRANSPARENT,0,3))
	bar.add_theme_stylebox_override("grabber_pressed",Ink.box(RUST,Color.TRANSPARENT,0,3))
	_book_ready=true
	return search

func _reflow()->void:
	_reflow_pending=false
	if not is_inside_tree() or _page_zone==safe_area() or not _book_ready:return
	var left:ScrollContainer=at("List")
	var right:ScrollContainer=at("Detail")
	var offset:=left.scroll_vertical
	var bar:=right.get_v_scroll_bar()
	var ratio:=right.scroll_vertical/maxf(1.,bar.max_value-bar.page)
	var focused:=get_viewport().gui_get_focus_owner()
	var restore:=String(focused.name) if focused and (head.is_ancestor_of(focused) or detail.is_ancestor_of(focused)) else ""
	_measure_book()
	_measure_nav()
	for i in _nav_ids.size():Ink.at(at(_nav_ids[i]),_nav_rects[i])
	Ink.at(at("Search"),_search_box)
	Ink.at(left,_list_box)
	Ink.at(count,_count_box)
	Ink.at(head,_head_box)
	Ink.at(right,_detail_box)
	for row:Control in listing.get_children():row.size.x=_list_box.size.x-25.
	_detail(true)
	if restore!="" and is_instance_valid(at(restore)) and at(restore).is_visible_in_tree() and at(restore).focus_mode!=FOCUS_NONE:at(restore).grab_focus()
	left.scroll_vertical=offset
	# 等容器用新的行宽计算完内容高度，再恢复原来的阅读进度。
	_restore_ratio.call_deferred(selected,ratio)

func _restore_ratio(id:String,ratio:float)->void:
	if not is_inside_tree() or selected!=id:return
	var right:ScrollContainer=at("Detail")
	var bar:=right.get_v_scroll_bar()
	right.scroll_vertical=roundi(ratio*maxf(0.,bar.max_value-bar.page))

func _clear_article(keep:Control)->void:
	# 拖动窗口边缘只重排控件，当前预览保留骨骼动作、镜头和暂停位置。
	for child in detail.get_children():
		if child==keep:continue
		nodes.erase(String(child.name))
		detail.remove_child(child)
		child.queue_free()
	clear_children(head)
	at("Detail").scroll_vertical=0

func _restore_scroll()->void:
	if not is_inside_tree():return
	var origin:Variant=home.state.get("codex_scroll")
	if origin is Dictionary and selected==origin.get("selected","") and home.state.get("codex_search","")==origin.get("query",""):
		at("List").scroll_vertical=origin.left
		at("Detail").scroll_vertical=origin.right

func remember()->void:
	home.state.codex_scroll={"selected":selected,"query":home.state.get("codex_search",""),"left":at("List").scroll_vertical,"right":at("Detail").scroll_vertical}

func _leave(where:String,target:="")->void:
	remember()
	home.revisit(where,target)

func _manual() -> void:
	_leave("economy")

func _index_entries() -> void:
	var stars: Array = catalog.stars.keys()
	stars.sort_custom(func(a, b): return _rank(a)<_rank(b))
	for id in stars:
		group[id] = 0
	for id in units:
		if group.has(id):
			continue
		var unit: Dictionary = units[id]
		if LoreData.LORE.has(id) or Bios.LORE.has(id):
			group[id]=1
		elif id=="treasure_cart":
			group[id]=FLEET
		elif unit.get("building",false):
			if unit.get("buildable",false) or id=="hall":
				group[id] = 3
			elif Diorama.is_artifact(id,unit):
				scenery[id]="资源点" if unit.has("res_kind") else "战场地物"
		elif fleet.has(id) and not catalog.units.has(id):
			group[id] = FLEET
		elif unit.get("hero",false):
			group[id] = 1
		elif not unit.has("res_kind") and (unit.get("worker",false) or unit.get("ranged",false) or float(unit.get("atk",0.))>0.):
			group[id] = 2
	for id in scenery:
		group[id]=3
	for id in catalog.items:
		group[id] = 4
	for id in techs:
		group[id] = 5
	models=Diorama.roles()
	for id in models:
		if id in group:continue
		var base:=Diorama.character(id)
		if base=="ruan_xiaoer":base="ruan_brother"
		group[id]=WARDROBE
		if base!=id and base in group and group[base]!=WARDROBE:
			base_of[id]=base
			if not appearances.has(base):appearances[base]=[]
			appearances[base].append(id)
		elif not id in STANDALONE:
			base_of[id]=id
	for id in group:
		var target: String = _title(id)+" "+words(_title(id))+" "+id+" "+str(id).replace("_","")
		if group[id]==0:
			target+=" "+_alias(id)+" "+str(catalog.stars[id])
		if group[id]==2:
			target+=" "+_unit_type(units[id])
		if _is_ship(id):
			target+=" "+words("战船")+" 战船"
		if id in scenery:target+=" "+scenery[id]+" "+words(scenery[id])
		if id=="treasure_cart":
			target+=" "+str(catalog.units[id].name)
		var base:Dictionary=units.get(id,{})
		for skill in base.get("abilities",[]):
			var lookup:Dictionary=_methods(id)
			var move:String=lookup.get(skill,{}).get("name",skill)
			target+=" "+move+" "+words(move)+" "+str(skill)
		if models.has(id):
			target+=" "+str(models[id])+" "+words(models[id])
		index[id] = target.to_lower()

func _methods(key:String)->Dictionary:
	if chapter!="" and key==chapter_owner:
		return catalog.chapter_data(chapter).skills
	if fleet.has(key) and key not in catalog.units:
		return catalog.chapter_data("level5").skills
	return catalog.abilities

func _title(id: String) -> String:
	if group.get(id)==4:
		return catalog.items[id].get("name",id)
	if group.get(id)==5:
		return techs[id].get("name",id)
	if group.get(id)==WARDROBE:
		return models[id]
	if group.get(id)==FLEET or id=="shipyard":
		return units.get(id,{}).get("name",id)
	return catalog.display(id)

func _unit_type(unit: Dictionary) -> String:
	if unit.get("movement_profile","")=="water":return "战船"
	if unit.get("worker",false):
		return "工人"
	if unit.get("cavalry",false):
		return "骑兵"
	if unit.get("ranged",false):
		return "远程"
	return "步兵"

func _is_ship(key:String)->bool:
	return key=="guan_zhanchuan" or units.get(key,{}).get("movement_profile","")=="water"

func _rank(id: String) -> int:
	var star: Variant = catalog.stars[id]
	return int(star[0]) if star is Array else int(star.get("rank",999))

func _alias(id: String) -> String:
	var star: Variant = catalog.stars[id]
	if star is Array:
		return words(star[1])+"  ·  "+words(star[2])
	return words(star.get("star",""))+"  ·  "+words(star.get("alias",""))

func _tab(which: int) -> void:
	home.state.erase("codex_reading")
	home.state.codex_tab = which
	home.state.codex_chapter = ""
	home.state.codex_owner = ""
	home.state.erase("codex_scroll")
	home.state.codex_lore = which in [0,1]
	home.state.codex_preview = which==FLEET
	home.state.codex_trail = []
	home.state.codex_search = ""
	home.state.codex_id = ""
	refresh("Tab"+str(which))

func _search(value: String) -> void:
	home.state.codex_search = value
	var needle := value.strip_edges().to_lower()
	clear_children(listing)
	entries.clear()
	for id in index:
		if needle.is_empty():
			if tab==FLEET:
				if id not in fleet:continue
			elif tab==2 and id in STANDALONE:
				pass
			elif group[id]!=tab:continue
		elif not index[id].contains(needle):
			continue
		entries.append(id)
	if selected not in entries:
		selected=str(entries.front()) if entries else ""
		_default_detail()
	var y:=.0
	rows_y.clear()
	for id in entries:
		var title:=words(_title(id))
		var note:=""
		var rank:=0
		var full:=title
		if group[id]==0:
			rank=_rank(id)
			note=words(str(catalog.stars[id][2]))
			full+="    "+_alias(id)
		elif needle!="" or group[id]==WARDROBE:
			note=words(TABS[group[id]])
		elif tab==FLEET:
			note=words("战船") if _is_ship(id) else ""
		elif group[id]==2:
			note=words("战船" if _is_ship(id) else _unit_type(units[id]))
		elif id in scenery:note=words(scenery[id])
		var row:=button("Book_"+id,title,Rect2(0,y,_list_box.size.x-25.,_row_h),_select.bind(id),"row",id==selected,note,listing,19)
		row.set_meta("rank",rank)
		if not touch_ui:row.gui_input.connect(_book_input.bind(id))
		row.tooltip_text=full+("  ·  "+note if note!="" and not full.contains(note) else "")
		rows_y[id]=y
		y+=_row_h+1.
	listing.custom_minimum_size.y=y
	at("List").scroll_vertical=0
	count.text=(words(TABS[tab]) if needle=="" else words("搜索结果"))+"     ·     "+str(entries.size())
	for i in CATEGORIES:
		choose("Tab"+str(i),tab==i and needle=="")
	_detail()

func _default_detail()->void:
	lore=group.get(selected,-1) in [0,1]
	modeling=selected!="" and (group.get(selected,-1)==WARDROBE or tab==FLEET and selected in fleet or selected in scenery)
	preview_return_lore=false
	home.state.erase("codex_scroll")
	home.state.erase("codex_reading")

func _book_input(event:InputEvent,id:String)->void:
	if event is InputEventMouseButton and event.pressed and event.double_click and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		_open_entry.call_deferred(id)

func _open_entry(id:String)->void:
	if not is_inside_tree() or home.busy:return
	if selected!=id:_select(id)
	if id in models:_gallery(id)
	elif Diorama.can_present(id,units.get(id,{})):
		_preview()

func _gallery(key:String)->void:
	remember()
	home.emit_action("gallery",{"model":key})

func _select_first(_text: String) -> void:
	if entries:
		_select(entries[0])
		at("Book_"+selected).grab_focus()

func _select(id:String)->void:
	if id==selected:return
	choose("Book_"+selected,false)
	var keep_preview:bool=modeling and group.get(selected,-1) not in [0,1,WARDROBE]
	selected=id
	_default_detail()
	if keep_preview and not lore and Diorama.can_present(id,units.get(id,{})):
		modeling=true
	choose("Book_"+id,true)
	_detail()

func _remember_reading()->void:
	if modeling:return
	var reading:Dictionary=home.state.get("codex_reading",{})
	if reading.get("id","")!=selected:
		reading={"id":selected}
	reading["bio" if lore else "stats"]=at("Detail").scroll_vertical
	home.state.codex_reading=reading

func _restore_reading()->void:
	var reading:Dictionary=home.state.get("codex_reading",{})
	if modeling or reading.get("id","")!=selected:return
	var bio:=lore
	var offset:int=reading.get("bio" if bio else "stats",0)
	if offset<=0:return
	# ScrollContainer 要在换页后的首轮排版结束，才知道长文和技能表各自的滚动范围。
	await get_tree().process_frame
	if is_inside_tree() and not modeling and lore==bio and reading.id==selected:
		at("Detail").scroll_vertical=offset

func _read_mode(biography:bool)->void:
	if not modeling and lore==biography:return
	_remember_reading()
	modeling=false
	lore=biography
	_detail()
	_restore_reading()
	at("Biography" if biography else "Stats").grab_focus()

func _preview(returning:=false)->void:
	if group.get(selected,-1)==WARDROBE or (modeling and not returning):return
	if not modeling:
		_remember_reading()
		preview_return_lore=lore
		lore=false
		modeling=true
	else:
		modeling=false
		lore=preview_return_lore
	_detail()
	_restore_reading()
	var target:="Preview" if modeling else "Biography" if lore else "Stats"
	if at(target):at(target).grab_focus()

func _follow(key: String) -> void:
	if not group.has(key):
		return
	remember()
	bookmarks.append([tab,selected,home.state.get("codex_search",""),lore,modeling,home.state.get("codex_action","Idle"),
		home.state.codex_scroll,preview_return_lore,home.state.get("codex_reading",{})])
	home.state.erase("codex_scroll")
	home.state.erase("codex_reading")
	home.state.codex_trail = bookmarks
	home.state.codex_id = key
	home.state.codex_tab = group[key]
	home.state.codex_search = ""
	home.state.codex_lore = group[key] in [0,1]
	home.state.codex_preview = false
	refresh("Book_"+key)

func back() -> bool:
	if modeling and group.get(selected,-1)!=WARDROBE and selected not in scenery and tab!=FLEET:
		_preview(true)
		return true
	if bookmarks:
		var origin: Array = bookmarks.pop_back()
		home.state.codex_tab = origin[0]
		home.state.codex_id = origin[1]
		home.state.codex_search = origin[2]
		home.state.codex_lore = origin[3]
		home.state.codex_preview = origin[4] if origin.size()>4 else false
		home.state.codex_action = origin[5] if origin.size()>5 else "Walk"
		if origin.size()>6:home.state.codex_scroll=origin[6]
		if origin.size()>7:home.state.codex_return_lore=origin[7]
		if origin.size()>8:home.state.codex_reading=origin[8]
		refresh("Book_"+str(origin[1]))
		return true
	remember()
	if data.get("gallery_back") is Dictionary and home.history.is_empty():
		home.emit_action.call_deferred("gallery",data.gallery_back)
		return true
	return false

func _detail(reflow:=false) -> void:
	_rune_offset=0.
	_rune_count=0
	var keep:=reflow and modeling and is_instance_valid(preview)
	_clear_article(preview if keep else null)
	home.state.codex_return_lore=preview_return_lore
	home.state.codex_id = selected
	home.state.codex_lore = lore
	home.state.codex_preview = modeling
	if not keep:preview=null
	if selected=="":
		label("未找到匹配项",Rect2(6,100,_article_width-12.,125),22,QUIET,0,HORIZONTAL_ALIGNMENT_CENTER,detail)
		detail.custom_minimum_size.y = 310.
		return
	var id := selected
	var kind: int = group[id]
	skill_data=_methods(id)
	if kind==WARDROBE:
		_model_detail(id)
		return
	var title:=_title(id)
	var unit:Dictionary=catalog.items[id] if kind==4 else techs[id] if kind==5 else units.get(id,{})
	var subtitle:String=_alias(id) if kind==0 else _unit_type(unit) if kind==2 else TABS[kind]
	if id in scenery:subtitle=scenery[id]
	if _is_ship(id):subtitle="战船"
	if id==chapter_owner and not lore:subtitle=catalog.chapter_name(chapter)
	_heading(id,title,subtitle)
	var presentable:=Diorama.can_present(id,unit)
	var person:=kind in [0,1] or (kind==2 and Bios.BIOS.has(id) and not _is_ship(id))
	var x:=3.
	var width:=211. if touch_ui else 142.
	if person and bios:
		button("Biography","生平",Rect2(x,_modes_y,width,_mode_h),_read_mode.bind(true),"reading",lore and not modeling,"",head,19)
		x+=width+14.
	var has_moves:bool=person and (kind in [0,1] or not unit.get("abilities",[]).is_empty())
	var stats_label:="技能" if has_moves else "战斗资料"
	var stats_width:=width if has_moves or touch_ui else clampf(ceilf(Ink.face(0).get_string_size(words(stats_label),HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)+16.,129.,209.)
	button("Stats",stats_label,Rect2(x,_modes_y,stats_width,_mode_h),_read_mode.bind(false),"reading",not lore and not modeling,"",head,19)
	x+=stats_width+14.
	if presentable:
		var caption:="三维预览" if Diorama.is_artifact(id,unit) else ("3D 人物动作" if person else "动作预览")
		var preview_width:=clampf(ceilf(Ink.face(0).get_string_size(words(caption),HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)+25.,168.,230.)
		if touch_ui:preview_width=223.
		button("Preview",caption,Rect2(x,_modes_y,preview_width,_mode_h),_preview,"reading",modeling,"",head,19)
	if not bookmarks.is_empty():
		button("PreviousEntry","上一条目",Rect2(_article_width-171.,_modes_y,167,_mode_h),home.back,"sub",false,"",head,17)
	var y:=4.
	if modeling and presentable:
		y = _diorama(id,y)
	elif kind==5:
		y = text_block(detail,unit.get("desc",""),11,y,_article_width-28.,18,PAPER)+24.
		y = _stats({"金钱":unit.get("cost_gold",0),"木材":unit.get("cost_wood",0),"研究时间":str(unit.get("time",0))+" s"},y)
		var sites := []
		for site in units:
			if group.get(site)==3 and id in units[site].get("researches",[]):
				sites.append(site)
		y = _links("研究地点",sites,y+29.)
	elif kind==4:
		y = text_block(detail,unit.get("desc",""),13,y,_article_width-28.,18)
		section("物品",6,y+36,_article_width-16.,detail)
		y+=95.
		var active: Dictionary = unit.get("active",{})
		var fields := {
			"最大堆叠":unit.get("max_stack",1),"冷却时间":str(active.get("cooldown",0))+" s",
			"施放时间":str(active.get("cast_time",0))+" s"
		}
		y = _stats(fields,y)
	elif lore and bios and person:
		y=_write_lore(str(bios.call("get_lore",id,title)),y)
	else:
		var personal:=kind in [0,1]
		if personal:
			y=_hero_skills(id,unit,y)
		elif bios and kind==2 and Bios.BIOS.has(id):
			y = text_block(detail,str(bios.call("get_bio",id,title)),11,y,_article_width-28.,17)+14.
		elif unit.get("desc","")!="":
			y=text_block(detail,str(unit.desc),11,y,_article_width-28.,17)+14.
		if not unit.is_empty():
			var stats := {}
			for key in STATS:
				if not unit.has(key) and key!="defense":
					continue
				if unit.get("noncombat",false) and key in ["hp","atk","defense","cd","range"]:
					continue
				var value := str(unit.get(key,0))
				if key=="defense" and defs:
					value = str(defs.call("armor_for",id,unit))
				if key=="aura":
					value=words(AURAS.get(value,value))
				if key=="slow_mult":
					value=str(roundi((1.-float(value))*100.))+"%"
				if key in ["cd","train_time","build_time","slow_dur"]:
					value+=" s"
				stats[STATS[key]] = value
			if id in scenery:
				y=text_block(detail,"战场地物由关卡布置，不能直接建造。",11,y,_article_width-28.,17,QUIET)+17.
			if personal and not stats.is_empty():
				section("战斗资料",5,y,_article_width-16.,detail)
				y+=49.
			y = _stats(stats,y)+17.
			if not personal:y=_moves(unit,y)
			y = _links("可训练",unit.get("produces",unit.get("trains",[])),y)
			y = _links("可研究",unit.get("researches",[]),y)
			var producers:Array=[]
			if unit.has("trained_at"):
				producers.append(unit.trained_at)
			for site in units:
				if group.get(site)==3 and site not in producers and id in units[site].get("produces",units[site].get("trains",[])):
					producers.append(site)
			y = _links("训练地点",producers,y)
	detail.custom_minimum_size.y = y+16.

func _write_lore(story:String,y:float)->float:
	var prose:=(26 if touch_phone else 23) if touch_ui else 18
	var paragraphs:=story.split("\n",false)
	var span:=_article_width-16.
	var column:=minf(1230. if touch_ui else 936.,span)
	var split:=paragraphs.size()
	# 超宽屏在自然段间分栏，只有两栏能同时读完时才用对页，长传记保留单向滚动。
	if span>=1420. and paragraphs.size()>=2:
		var attempt:=floorf((span-64.)*.5)
		var heights:=[0.]
		var font:=Ink.face(2)
		for text in paragraphs:
			var h:=font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,attempt-2.,prose).y
			heights.append(float(heights.back())+h+ceili(h/font.get_height(prose))*6.+18.)
		var best:=_detail_box.size.y-y
		for i in range(1,paragraphs.size()):
			var longest:=maxf(heights[i],heights.back()-heights[i])
			if longest<best:
				best=longest
				split=i
				column=attempt
	var paired:=split<paragraphs.size()
	var x:=8. if paired else floorf((_article_width-column)*.5)
	var top:=y
	var first:=y
	for i in paragraphs.size():
		if i==split:
			first=y
			y=top
			x+=column+64.
		y=text_block(detail,paragraphs[i],x,y,column,prose,PAPER,2)+16.
	y=maxf(y,first)
	if paired:
		Ink.panel(detail,Rect2(floorf(_article_width*.5),top+5.,1.,y-top-24.),RULING)
		x=8.
		column=span
	rule(x,y+4,column,RULING,detail)
	return text_block(detail,"生平依据一百二十回本《水浒全传》。技能和数值为游戏设定。",x,y+20,column,14,QUIET)+8.

func _moves(unit:Dictionary,y:float)->float:
	var skills:Array=unit.get("abilities",[]).duplicate()
	if skills.is_empty() and unit.get("ability","")!="":skills.append(unit.ability)
	if skills.is_empty():return y
	section("技能",5,y,_article_width-16.,detail)
	return _write_skills(skills,y+52.)

func _jump_runes(to_runes:bool)->void:
	var pane:ScrollContainer=at("Detail")
	pane.grab_focus()
	pane.scroll_vertical=roundi(_rune_offset) if to_runes else 0

func _hero_skills(id:String,unit:Dictionary,y:float)->float:
	var gift:=Profiles.talent(id,unit,skill_data)
	var runes:=Profiles.runes(id)
	_rune_count=runes.size()
	if _rune_count>0:
		var h:=61. if touch_ui else 34.
		button("GoRunes","闯关符文  ·  %d  ↓"%_rune_count,Rect2(_article_width-222.,y,209.,h),
			_jump_runes.bind(true),"sub",false,"",detail,17)
	if not gift.is_empty():
		section("天赋　"+str(gift.title),5,y,_article_width-260.,detail)
		y=text_block(detail,gift.detail,19,y+(68. if touch_ui else 44.),_article_width-44.,18,PAPER)+18.
	y=_moves(unit,y)
	if _rune_count>0:
		_rune_offset=y
		section("闯关符文",5,y,_article_width-260.,detail)
		button("GoSkills","技能  ↑",Rect2(_article_width-169.,y,156.,61. if touch_ui else 34.),
			_jump_runes.bind(false),"sub",false,"",detail,17)
		y=text_block(detail,Profiles.growth(id),18,y+(68. if touch_ui else 45.),_article_width-42.,16,QUIET)+21.
		var columns:=clampi(floori(_article_width/(640. if touch_ui else 475.)),1,3)
		var width:=floorf((_article_width-25.-(columns-1)*39.)/columns)
		for start in range(0,runes.size(),columns):
			var next:=y
			for i in mini(columns,runes.size()-start):
				next=maxf(next,_rune(runes[start+i],start+i,11.+i*(width+39.),y,width))
			y=next
	return y

func _rune(item:Dictionary,index_:int,x:float,y:float,width:float)->float:
	var icon:Texture2D=art.lookup("skills",item.icon)
	var side:=60. if touch_ui else 51.
	if icon:
		var medallion:=UITheme.SkillMedallion.new(icon)
		detail.add_child(medallion)
		Ink.at(medallion,Rect2(x,y+3.,side,side))
	var dx:=side+15.
	var h:=40. if touch_ui else 30.
	var title:=label(item.title,Rect2(x+dx,y,width-dx,h),19,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT,detail)
	title.set_meta("rune",index_)
	return text_block(detail,item.detail,x+dx,y+h+2.,width-dx,17,PAPER)+20.

func _write_skills(skills:Array,y:float)->float:
	var columns:=2 if _article_width>=1430. and skills.size()>1 else 1
	var width:=floorf((_article_width-22.-(columns-1)*50.)/columns)
	for row in range(0,skills.size(),columns):
		var next:=y
		for i in mini(columns,skills.size()-row):
			next=maxf(next,_skill(skills[row+i],row+i,y,11.+i*(width+50.),width))
		y=next
	return y

func _heading(id:String,title:String,subtitle:String)->void:
	var source:String=base_of.get(id,id)
	var image:=_portrait(source)
	var square:=Rect2(Vector2.ZERO,Vector2.ONE*_portrait_size)
	if image:
		Ink.panel(head,square,Color("d4c6a4"),Color("9e8757"),1)
		_texture(image,square.grow(-2.),head)
	else:
		Ink.panel(head,square.grow(-3.),Color("8b4739"),Color("a58354"),1)
		Ink.panel(head,square.grow(-9.),Color.TRANSPARENT,Color("f0cb97ba"),1)
		label(title.left(1),square.grow(-10.),68,Color("fff0cb"),1,HORIZONTAL_ALIGNMENT_CENTER,head)
	var x:=_portrait_size+30.
	var looks:Array=appearances.get(id,[])
	var side:=(400. if looks.size()>2 else 263.) if touch_ui else 228.
	var room:=minf(1140.,_article_width-x-(side if id in models else 24.))
	label(title,Rect2(x,12,room,52),36,PAPER,1,HORIZONTAL_ALIGNMENT_LEFT,head)
	label(subtitle,Rect2(x+2.,66,room,33),18,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT,head)
	if catalog.lore.has(source):
		var chapters:=PackedStringArray()
		for number_value in catalog.lore[source]:
			chapters.append(str(number_value))
		var chapter_text:=words("相关回目")+"   "+"  /  ".join(chapters)
		var loc:=label(chapter_text,Rect2(x+2.,108,room,_portrait_size-108.),20 if touch_ui else 14,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,head,true)
		loc.max_lines_visible=2
		loc.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		loc.tooltip_text=chapter_text
		loc.mouse_filter=MOUSE_FILTER_PASS
	elif id in fleet:
		var episode:="level1" if id=="treasure_cart" else "level5" if id not in catalog.units else ""
		if episode!="":
			label(catalog.chapter_name(episode),Rect2(x+2.,108,room,_portrait_size-108.),16,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,head)
	if id not in models:return
	var model_box:=Rect2(_article_width-side+16.,0,side-20.,60.) if touch_ui else Rect2(_article_width-173.,12,168,33)
	var main:=button("Model","三维人物志",model_box,_gallery.bind(id),"red",false,"",head,19)
	main.tooltip_text=words(models[id])+"    ·    "+words("三维人物志")
	var step:=minf(35.,floorf((_portrait_size-55.)/maxi(looks.size(),1)))
	for i in looks.size():
		var shape:String=looks[i]
		var suffix:=str(models[shape]).get_slice("·",1)
		var name_text:=words(suffix if suffix!="" else models[shape])
		var box:=Rect2(_article_width-173.,53+step*i,168,step-3.)
		if touch_ui:
			var columns:=maxi(1,ceili(looks.size()*.5))
			var width:=floorf(model_box.size.x/columns)
			box=Rect2(model_box.position.x+(i%columns)*width,64.+floorf(float(i)/columns)*62.,width,59.)
		var btn:=button("Look_"+shape,name_text+"  ↗",box,_gallery.bind(shape),"sub",false,"",head,16)
		btn.tooltip_text=words(models[shape])+"    ·    "+words("三维人物志")

func _model_detail(id:String)->void:
	var base:String=base_of.get(id,id)
	var title:String=models[id]
	var heading_text:=words("剧情造型" if id!=base else "兵种")
	if group.get(base)==0:
		heading_text=_alias(base)
	_heading(id,title,heading_text)
	if group.get(base,WARDROBE)!=WARDROBE:
		button("Entry","查看条目",Rect2(2,_modes_y,153,_mode_h),_follow.bind(base),"reading",false,"",head,18)
	if bookmarks:
		button("PreviousEntry","上一条目",Rect2(_article_width-171.,_modes_y,167,_mode_h),home.back,"sub",false,"",head,17)
	detail.custom_minimum_size.y=_diorama(id,4.)+17.

func _links(title: String, targets: Array, y: float) -> float:
	var valid := targets.filter(func(key): return group.has(key))
	if valid.is_empty():
		return y
	section(title,5,y,_article_width-16.,detail)
	y+=48.
	var cols:=clampi(floori((_article_width-12.)/190.),4,10)
	var stride:=minf(220.,floorf((_article_width-12.)/cols))
	var step:=75. if touch_ui else 46.
	for i in valid.size():
		var key: String = valid[i]
		var area := Rect2(6+(i%cols)*stride,y+floorf(float(i)/cols)*step,stride-12.,step-9.)
		button("Link_"+key,_title(key),area,_follow.bind(key),"flat",false,"",detail,18)
	return y+ceilf(float(valid.size())/cols)*step+8.

func _diorama(key: String, y: float) -> float:
	var fresh:=not is_instance_valid(preview)
	if fresh:
		preview=Diorama.new()
		preview.shared_shapes=catalog.display_meshes
		detail.add_child(preview)
		if touch_ui:preview.set_meta("touch_model",_touch_showcase)
	var height:=clampf(_detail_box.size.y-26.,415.,810.)
	var width:=minf(_article_width-436.,roundf(height*1.73))
	var start:=floorf((_article_width-width-408.)*.5)
	var sidebar:=start+width+52.
	var top:=y
	Ink.at(preview,Rect2(start,top,width,height))
	if fresh:
		var action:=str(home.state.get("codex_action","Idle"))
		preview.present(key,action,float(home.state.get("codex_angle",-1.)),units.get(key,{}))
		preview.turned.connect(_remember_turn)
		_nominal_fov=preview.eye.fov
	# 镜头按 4:3 展台构图。高屏的预览框更窄，保持构图的水平视野，给长枪和侧面的船首留出空间。
	var lens_scale:=maxf(1.,(4./3.)*height/width)
	preview.eye.fov=rad_to_deg(2.*atan(tan(deg_to_rad(_nominal_fov)*.5)*lens_scale))
	var commands:=261.
	var ctrl_h:=62. if touch_ui else 40.
	if touch_ui:y+=maxf(0.,floorf((height-503.)*.5))
	else:y+=floorf((height-406.)*.5)
	if preview.artifact:
		section("三维预览",sidebar,y,348,detail)
		var views:=["正面","侧面","背面","俯视"]
		for i in views.size():
			var area:=Rect2(sidebar+(i%2)*182,y+55+floorf(i/2.)*(73 if touch_ui else 55),170,64 if touch_ui else 47)
			button("View"+str(i),views[i],area,_angle.bind(i),"tab",false,"",detail,19)
		var data:Dictionary=units[key]
		var values:=[]
		for stat in ["hp","atk","defense","speed","range","cd"]:
			if not data.get("noncombat",false) and data.has(stat) and data[stat]>0:
				values.append(words(STATS[stat])+"  "+str(data[stat]))
		if key in scenery and not values:
			values.append(words(scenery[key]))
			if data.has("res_amount"):values.append(words("基础储量")+"  "+str(data.res_amount))
		for i in mini(4,values.size()):
			var area:=Rect2(sidebar+5.+(i%2)*182,y+(208 if touch_ui else 166)+floorf(i/2.)*43.,164,36)
			label(values[i],area,16,GOLD,2,HORIZONTAL_ALIGNMENT_LEFT,detail)
		if touch_ui:commands=306.
	else:
		home.state.codex_action=preview.motion
		var groups:=[[],[]]
		for clip in preview.clips:
			groups[0 if clip in Diorama.CLIPS or clip=="Attack2" else 1].append(clip)
		if "Attack2" in groups[0]:
			groups[0]=["Idle","Walk","Run","Hurt","Attack","Attack2","Cast","Fall"].filter(func(k):return k in preview.clips)
		if groups[1]:
			button("BasePoses","基础动作",Rect2(sidebar,y,170,61 if touch_ui else 43),_part.bind(0),"tab",false,"",detail,19)
			button("SkillPoses","劳作" if "MineGold" in groups[1] else "专属招式",Rect2(sidebar+182.,y,170,61 if touch_ui else 43),_part.bind(1),"tab",false,"",detail,19)
		else:
			section("动作预览",sidebar,y,348,detail)
		var lines:=maxi(4,ceili(maxi(groups[0].size(),groups[1].size())*.5))
		var step:=68. if touch_ui else minf(51.,floorf(206./lines))
		var first:=69. if touch_ui else 53.
		if touch_ui:commands=first+step*lines
		for p in groups.size():
			for i in groups[p].size():
				var clip:String=groups[p][i]
				var r:=Rect2(sidebar+(i%2)*182,y+first+floorf(i/2.)*step,170,step-8.)
				var title:="普攻一式" if clip=="Attack" and "Attack2" in groups[0] else Repertoire.title(clip,true)
				var btn:=button("Play_"+clip,title,r,_pose.bind(clip),"tab",clip==preview.motion,"",detail,19)
				btn.set_meta("part",p)
				if Repertoire.title(clip)!=Repertoire.title(clip,true):
					btn.tooltip_text=words(Repertoire.title(clip))
		_part(part if not fresh else 1 if preview.motion in groups[1] else 0)
	var can_ride:=preview.company!=null and preview.company.mount!=null and preview.actor!=null
	if can_ride:
		button("Ride","下马查看",Rect2(sidebar,y+commands,170,ctrl_h),_ride,"flat",false,"",detail,18)
		button("PausePose","暂停动作",Rect2(sidebar+182.,y+commands,170,ctrl_h),_pause,"flat",false,"",detail,18)
	else:
		var moving:bool=preview.company!=null or (preview.artifact!=null and (preview.artifact.vessel or not preview.artifact.wheels.is_empty() or is_instance_valid(preview.artifact.item.drive)))
		if moving:
			button("PausePose","暂停动作",Rect2(sidebar,y+commands,170,ctrl_h),_pause,"flat",false,"",detail,18)
		var origin:=sidebar+182. if moving else sidebar
		button("OrbitPose","自动旋转",Rect2(origin,y+commands,sidebar+352.-origin,ctrl_h),_orbit,"flat",false,"",detail,18)
	var turn_y:=y+commands+ctrl_h+8.
	button("TurnLeft","向左转",Rect2(sidebar,turn_y,108,ctrl_h+2.),_turn.bind(-1),"flat",false,"",detail,17)
	button("TurnRight","向右转",Rect2(sidebar+122.,turn_y,108,ctrl_h+2.),_turn.bind(1),"flat",false,"",detail,17)
	button("ZoomReset","重置视角",Rect2(sidebar+244.,turn_y,108,ctrl_h+2.),_reset,"flat",false,"",detail,17)
	var gesture:="单指旋转  ·  双指缩放" if touch_ui else "拖动旋转  ·  滚轮缩放"
	var gesture_box:=Rect2(sidebar,turn_y+ctrl_h+17.,352,34)
	label(gesture,gesture_box,fit(words(gesture),gesture_box.size.x,15,2,14),QUIET,2,HORIZONTAL_ALIGNMENT_CENTER,detail)
	if not fresh:
		if at("PausePose"):_pause_state()
		if at("OrbitPose"):choose("OrbitPose",preview.orbit)
		if can_ride:
			at("Ride").text=words("下马查看" if preview.company.display_mount else "骑乘查看")
			choose("Ride",not preview.company.display_mount)
	return maxf(top+height,gesture_box.end.y)+4.

func _touch_showcase(step:Vector2,scale_factor:float)->void:
	if not is_instance_valid(preview):return
	if preview.orbit:
		preview.orbit=false
		choose("OrbitPose",false)
	preview.pitch=clampf(preview.pitch+.009*step.y/body.scale.y,-.12,1.23)
	preview.zoom=clampf(preview.zoom/maxf(.01,scale_factor),.44,1.57)
	preview.turn(preview.yaw+.016*step.x/body.scale.x)

func _angle(index:int)->void:
	preview.pitch=1.23 if index==3 else .19
	preview.turn(index*PI*.5 if index<3 else 0.)

func _reset()->void:
	preview.orbit=false
	choose("OrbitPose",false)
	preview.reset_view()

func _orbit()->void:
	preview.orbit=not preview.orbit
	choose("OrbitPose",preview.orbit)

func _pause()->void:
	preview.paused=not preview.paused
	_pause_state()

func _pause_state()->void:
	at("PausePose").text=words("继续动作" if preview.paused else "暂停动作")
	choose("PausePose",preview.paused)

func _ride()->void:
	preview.mounted(not preview.company.display_mount)
	at("Ride").text=words("下马查看" if preview.company.display_mount else "骑乘查看")
	choose("Ride",not preview.company.display_mount)

func _part(index:int)->void:
	part=index
	for clip in preview.clips:
		var btn:=at("Play_"+clip)
		btn.visible=btn.get_meta("part")==index
	choose("BasePoses",part==0)
	choose("SkillPoses",part==1)

func _remember_turn(angle: float) -> void:
	home.state.codex_angle = angle

func _turn(step: int) -> void:
	preview.turn(preview.yaw+step*TAU/8.)

func _pose(clip: String) -> void:
	home.state.codex_action = clip
	preview.play(clip)
	_pause_state()
	for key in preview.clips:
		choose("Play_"+key,key==clip)

func _stats(values: Dictionary, y: float) -> float:
	var cols:=clampi(floori((_article_width+20.)/295.),3,6)
	var stride:=floorf((_article_width+14.)/cols)
	var width:=stride-32.
	var index_num := 0
	for title in values:
		var x := 9.+(index_num%cols)*stride
		var top := y+floorf(float(index_num)/cols)*40.
		var value:=str(values[title])
		var amount:=clampf(ceilf(Ink.face(2).get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,22 if touch_ui else 17).x)+4.,24.,119. if touch_ui else 99.)
		var field:=label(title,Rect2(x,top,width-8.-amount,35),16,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,detail)
		if not field.tooltip_text.is_empty():field.mouse_filter=MOUSE_FILTER_PASS
		label(value,Rect2(x+width-amount,top,amount,35),17,GOLD,2,HORIZONTAL_ALIGNMENT_RIGHT,detail)
		rule(x,top+36,width,Color("395e59"),detail)
		index_num+=1
	return y+ceilf(float(index_num)/cols)*40.

func _skill(id:String,slot:int,y:float,x:float,width:float) -> float:
	if not skill_data.has(id):
		return y
	var ability: Dictionary = skill_data[id]
	var key := "command_"+str(slot)
	var bindings: Dictionary = settings.keybinds
	var code: int = bindings.get(key,catalog.constant("settings","DEFAULT_KEYBINDS").get(key,KEY_NONE))
	var keyboard := OS.get_keycode_string(code) if code!=KEY_NONE else str(slot+1)
	if touch_ui:keyboard=str(slot+1)
	var icon: Texture2D
	if art and art.has_method("ability_icon_path"):
		icon = art.ability_icon_texture(art.ability_icon_path(id))
	if UITheme.is_sigil(icon):
		var tile:=UITheme.SkillMedallion.new(icon)
		detail.add_child(tile)
		Ink.at(tile,Rect2(x,y,58,58))
	elif icon:
		_texture(icon,Rect2(x,y,58,58),detail)
	else:
		Ink.panel(detail,Rect2(x,y,58,51),Color("325850"),Color("729b86"),1)
		label(keyboard,Rect2(x,y,58,51),18,GOLD,0,HORIZONTAL_ALIGNMENT_CENTER,detail)
	var skill_name := words(ability.get("name",id))
	if icon:
		skill_name+="    [ "+keyboard+" ]"
	var clip:=Repertoire.clip_for(id)
	# 演武看技能编号。仅剧情借招等不在当前装束技能表内的动作保留页内预览。
	var showcase:=false
	if selected in models:
		for entry:Dictionary in Showcase.skills(selected):
			if entry.id==id:
				showcase=true
				break
	var playable:=showcase or Diorama.can_play(selected,clip)
	var row_h:=63. if touch_ui else 30.
	if playable:
		button("Demo_"+id,"招式演示",Rect2(x+width-282.,y,128,row_h),_show_skill.bind(id,clip,showcase),"tab",false,"",detail,17)
	label(skill_name,Rect2(x+78.,y,width-(368. if playable else 238.),row_h+2.),18,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT,detail)
	var hint := skill_timing(ability)
	label(hint,Rect2(x+width-148.,y,148,row_h+1.),15,QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT,detail)
	var desc := str(defs.call("ability_desc",id,1,ability)) if defs else str(ability.get("desc",""))
	y = text_block(detail,desc,x+78.,y+row_h+6.,width-78.,16,PAPER)+7.
	var levels := str(defs.call("ability_levels",id,ability)) if defs else ""
	if levels!="":
		y = text_block(detail,levels,x+78.,y,width-78.,15,JADE)+7.
	return y+17.

func _show_skill(id:String,clip:String,showcase:bool)->void:
	if showcase:
		remember()
		home.emit_action("gallery",{"model":selected,"ability":id})
		return
	home.state.codex_action=clip
	_preview()
	if at("Play_"+clip):
		at("Play_"+clip).grab_focus()

func _portrait(id: String) -> Texture2D:
	if group.get(id)==5:
		return null
	if Library.MODELS.has(id):
		return Ink.portrait_texture(Library.MODELS[id])
	if not art:
		return null
	return art.item_texture(id) if group[id]==4 else art.ui_portrait_texture(id)

func _texture(texture: Texture2D, area: Rect2, parent: Control) -> void:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(icon)
	Ink.at(icon,area)

func handle_key(event: InputEventKey) -> bool:
	if DesktopHost.shortcut(event) and event.keycode==KEY_F:
		at("Search").grab_focus()
		at("Search").select_all()
		return true
	if at("Search").has_focus():
		if event.keycode==KEY_ESCAPE:
			at("Tab"+str(tab)).grab_focus()
			return true
		return false
	if DesktopHost.shortcut(event) and not event.alt_pressed and not event.shift_pressed:
		if event.keycode==KEY_1:
			_tab(0)
			return true
		if event.keycode in [KEY_2,KEY_3]:
			home.state.audio_tab=0 if event.keycode==KEY_2 else 1
			_leave("audio","Music" if event.keycode==KEY_2 else "Effects")
			return true
	if entries and event.keycode in [KEY_UP,KEY_DOWN,KEY_HOME,KEY_END,KEY_PAGEUP,KEY_PAGEDOWN]:
		var focused:=get_viewport().gui_get_focus_owner()
		var current_pane:ScrollContainer=at("Detail")
		if focused and (focused==current_pane or current_pane.is_ancestor_of(focused) or head.is_ancestor_of(focused)):
			var bar:=current_pane.get_v_scroll_bar()
			match event.keycode:
				KEY_HOME:current_pane.scroll_vertical=0
				KEY_END:current_pane.scroll_vertical=int(bar.max_value)
				KEY_DOWN:current_pane.scroll_vertical+=36
				KEY_UP:current_pane.scroll_vertical-=36
				KEY_PAGEDOWN:current_pane.scroll_vertical+=int(bar.page-25.)
				KEY_PAGEUP:current_pane.scroll_vertical-=int(bar.page-25.)
			return true
		var location:=entries.find(selected)
		match event.keycode:
			KEY_UP:location-=1
			KEY_DOWN:location+=1
			KEY_PAGEUP:location-=floori(at("List").size.y/(_row_h+1.))
			KEY_PAGEDOWN:location+=floori(at("List").size.y/(_row_h+1.))
			KEY_HOME:location=0
			KEY_END:location=entries.size()-1
		_select(entries[clampi(location,0,entries.size()-1)])
		at("Book_"+selected).grab_focus()
		at("List").ensure_control_visible(at("Book_"+selected))
		return true
	if entries and event.keycode in [KEY_ENTER,KEY_KP_ENTER] and at("Book_"+selected).has_focus():
		_open_entry(selected)
		return true
	if event.keycode==KEY_TAB and event.ctrl_pressed:
		var slot:=posmod(CATEGORIES.find(tab)+(-1 if event.shift_pressed else 1),CATEGORIES.size())
		_tab(CATEGORIES[slot])
		return true
	return false
