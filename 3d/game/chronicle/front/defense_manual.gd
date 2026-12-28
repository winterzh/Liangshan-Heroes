extends "res://chronicle/front/page.gd"
## 军令只读取正式规则与现行键位，不创建战斗、重抽波次或修改开局草稿。
const Rules = preload("res://chronicle/core/defs.gd")
const Controls = preload("res://chronicle/core/settings.gd")
const Plan = preload("res://chronicle/front/defense_plan.gd")
const RouteMap = preload("res://chronicle/front/defense_map.gd")
const TOPICS := [
	["第一仗怎么守","开局 忠义堂 水泊 地图 三路 关隘 山前大路 鸭嘴滩 金沙滩 东山关 水寨关 山前关 首将 英雄 推荐"],
	["选兵、编队与镜头","鼠标 快捷键 数字组 框选 操作 移动 滚轮 平移 运镜 视角 镜头位 标记 边缘滚屏 方向键 F1 F11 Alt Enter 小地图"],
	["指挥与快捷键","技能 巡逻 移动 停止 视角 站位 攻击 跟随 按键"],
	["采集、人口与采办","经营 经济 入门 喽啰 工人 闲置 金矿 伐木 交易 集市 资源"],
	["建造、维修与驻军","建筑 拆除 兵营 聚义厅 忠义堂 民居 仓库 集市 攻城作坊"],
	["四种防御塔","布防 射程 箭塔 箭楼 霹雳炮 五雷法坛 拒马"],
	["三种陷阱","布防 机关 滚木礌石 火油 陷坑"],
	["招募与配兵","训练 入门 军队 兵种 排队 取消 喽啰 朴刀 长枪 弓手 马军 投石车 撞车 多营 多兵营 批量 人口预占 资源不足 缺口 键位 招将 按键"],
	["科技与时代","研究 升级 解锁 聚义 替天行道 草莽 研究时间 倒计时 差额"],
	["六将与技能","英雄 招募 人物 主动 被动"],
	["培养、复活与道具","技能 加点 升级 经验 英雄 血瓶 背包 六格 物品 转交 装备"],
	["波次与难度","速战 经典 史诗 困难 随机 倍率 试炼 双滩告急"],
	["自定义据守","自设 存取 波表 配置 分享码 数值 编辑 导入 官军战船 guan_zhanchuan 进泊 掩护 返航 固定支援"],
	["侦报与托管","情报 预警 自动镜头 敌将 跟随 委托 自动指挥 手动驻守托管 强托管 弱托管 关闭 英雄托管 收回 全军托管"],
	["续玩、战报与再战","继续 存档 读档 保存 专属槽 战局 战绩 战况回看 逐波 伤害 治疗 歼敌 技能贡献 原阵再战 退出 F9 快速保存 旧版存档"]
]
const NAMES := ["一","二","三","四","五","六","七","八","九","十","十一","十二","十三","十四","十五"]
const WIDTH := 940.
var menu: Control
var paper: Control
var heading_label: Label
var page_count: Label
var art: Node
var active:=0
var duel:=false
var y:=0.
var entries:=PackedInt32Array()
var heroes:=PackedStringArray()
var tokens:=PackedStringArray()
var bindings:Dictionary
var hero_index:=0
var skill_rank:=1

func build() -> void:
	art=get_node_or_null("/root/Art")
	duel=not home.history.is_empty() and home.history.back()=="duel"
	header("经济与兵种入门" if duel else "驻守军令","搜索操作、人物或建筑" if touch_ui else "按 Ctrl + F 搜索条目，点击图鉴可查阅详细数值。")
	bindings=Controls.DEFAULT_KEYBINDS.duplicate()
	bindings.merge(settings.get("keybinds",{}),true)
	_index()
	if touch_ui:
		tokens[1]+=" 触屏 轻点 长按 双击 两指 双指 拖动 手势 捏合"
		tokens[2]+=" 触控 手势 释放 拖动"
	else:
		var right:=words("右键").to_lower()
		tokens[1]+=" 右键 按住右键移动 "+right+" "+words("按住右键移动").to_lower()+" "+_subgroup_hint().to_lower()
		for row in Phrases.camera_shortcuts(bindings):
			tokens[1]+=" "+row.cap.to_lower()+" "+row.action+" "+words(row.action).to_lower()
		tokens[2]+=" 固定 射程 alt+右键 alt + "+right+" alt+"+right+" alt "+right
		for term in ["快捷攻移","松键施法","施法距离","攻击范围圈"]:
			tokens[2]+=" "+term+" "+words(term).to_lower()
	active=clampi(int(home.state.get("manual_duel" if duel else "manual_topic",3 if duel else 0)),0,TOPICS.size()-1)
	hero_index=clampi(int(home.state.get("manual_hero",0)),0,maxi(0,heroes.size()-1))
	skill_rank=clampi(int(home.state.get("manual_rank",1)),1,3)
	var field:=input("Search",home.state.get("manual_duel_search" if duel else "manual_search",""),Rect2(95,151,376,65) if touch_ui else Rect2(95,162,376,49),"搜索操作、人物或建筑")
	field.text_changed.connect(_search)
	field.text_submitted.connect(_first)
	menu=scroll("Topics",Rect2(92,228,399,477))
	heading_label=label("",Rect2(531,155,764,61),34,GOLD,1)
	page_count=label("",Rect2(1304,162,182,48),18,QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT)
	paper=scroll("Economy",Rect2(530,227,978,479))
	button("Codex","梁山图鉴",Rect2(94,759,213,62),_library)
	button("Settings","设置",Rect2(327,759,149,62),go.bind("settings"),"quiet")
	button("Records","驻守战绩",Rect2(529,759,205,62),_jump.bind("defense_records"),"quiet")
	button("Prepare","调整开局",Rect2(756,759,211,62),_jump.bind("defense"))
	var previous: String=home.history.back() if not home.history.is_empty() else ""
	var caption: String={"duel":"返回对战","defense":"返回驻守战","defense_records":"返回战绩","codex":"返回图鉴","defense_briefing":"返回简报"}.get(previous,"返回")
	button("BackDuel",caption,Rect2(1205,759,294,62),home.back,"red")
	_search(field.text)
	focus_key="Topic"+str(active) if not entries.is_empty() else "Search"

func paint() -> void:
	body.draw_line(Vector2(503,171),Vector2(503,699),Color("72958679"),1.4,true)
	footer_line(731.)

func handle_key(event:InputEventKey) -> bool:
	if DesktopHost.shortcut(event) and event.keycode==KEY_F:
		at("Search").grab_focus()
		at("Search").select_all()
		return true
	if event.keycode==KEY_ESCAPE and at("Search").has_focus() and at("Search").text!="":
		at("Search").text=""
		_search("")
		return true
	return false

func _index() -> void:
	for item in TOPICS:
		tokens.append((item[0]+" "+words(item[0])+" "+item[1]).to_lower())
	for id in Rules.UNITS.hall.produces:
		var spec:Dictionary=Rules.UNITS[id]
		if not spec.get("hero",false):continue
		heroes.append(id)
		tokens[9]+=" "+id+" "+spec.name+" "+words(spec.name).to_lower()
		for aid in spec.abilities:
			var ability:Dictionary=Rules.ABILITIES.get(aid,{})
			var title:=String(ability.get("name",aid))
			tokens[9]+=" "+title+" "+words(title).to_lower()+" "+aid
	for id in Rules.UNITS:
		var entry:Dictionary=Rules.UNITS[id]
		if entry.get("build_cat","")=="tower":_index_entry(5,id,entry)
		elif id in ["hall","barracks","house","depot","market","siege_workshop"]:_index_entry(4,id,entry)
		elif id in ["lou_luo","liang_dao","liang_qiang","liang_gong","liang_ma","siege_cata","siege_ram"]:_index_entry(7,id,entry)
	for id in Rules.TRAPS:_index_entry(6,id,Rules.TRAPS[id])
	for id in Rules.TECHS:_index_entry(8,id,Rules.TECHS[id])
	_index_entry(10,"health_potion",Rules.ITEMS.health_potion)
	for key in bindings:
		var page_id:=10 if String(key).begins_with("item_") else 2
		tokens[page_id]+=" "+_key(key).to_lower()

func _index_entry(chapter:int, id:String, spec:Dictionary) -> void:
	var title:=String(spec.get("name",id))
	tokens[chapter]+=" "+id+" "+title+" "+words(title).to_lower()

func _search(value:String) -> void:
	home.state["manual_duel_search" if duel else "manual_search"]=value
	var needle:=value.strip_edges().to_lower()
	clear_children(menu)
	entries.clear()
	var stride:=68 if touch_ui else 54
	for i in TOPICS.size():
		if needle!="" and not tokens[i].contains(needle):continue
		button("Topic"+str(i),NAMES[i]+"　"+_topic_title(i),Rect2(0,entries.size()*stride,374,stride-2),
			_topic.bind(i),"row",false,"",menu,21)
		entries.append(i)
	menu.custom_minimum_size.y=entries.size()*stride
	if entries.is_empty():
		label("未找到条目",Rect2(22,45,316,49),22,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,menu)
		clear_children(paper)
		heading_label.text=words("未找到条目")
		page_count.text=""
		text_block(paper,"请试试「招募」「编队」「血瓶」等关键词，或清空搜索框浏览全部军令。",7.,22.,920.,21,QUIET)
		paper.custom_minimum_size.y=95.
		return
	if not entries.has(active):active=entries[0]
	if needle!="" and entries.has(9):
		for i in heroes.size():
			var spec:Dictionary=Rules.UNITS[heroes[i]]
			var hero_text:String=spec.name+" "+words(spec.name)+" "+heroes[i]
			for aid in spec.abilities:
				var skill_name:=String(Rules.ABILITIES.get(aid,{}).get("name",aid))
				hero_text+=" "+skill_name+" "+words(skill_name)+" "+aid
			if hero_text.to_lower().contains(needle):
				hero_index=i
				home.state.manual_hero=i
				break
	_topic(active)
	_scroll_selected.call_deferred()

func _scroll_selected() -> void:
	if is_inside_tree() and is_instance_valid(at("Topic"+str(active))):
		at("Topics").ensure_control_visible(at("Topic"+str(active)))

func _first(_value:String) -> void:
	if not entries.is_empty():
		_topic(entries[0])
		at("Topic"+str(active)).grab_focus()

func _topic_title(index:int) -> String:
	return words("触控指挥" if touch_ui and index==2 else TOPICS[index][0])

func _topic(index:int) -> void:
	choose("Topic"+str(active),false)
	active=index
	home.state["manual_duel" if duel else "manual_topic"]=index
	choose("Topic"+str(active),true)
	heading_label.text=_topic_title(index)
	page_count.text="%02d     /     %02d"%[index+1,TOPICS.size()]
	clear_children(paper)
	y=0.
	match index:
		0:_intro()
		1:_movement()
		2:_commands()
		3:_economy()
		4:_buildings()
		5:_towers()
		6:_traps()
		7:_troops()
		8:_technology()
		9:_heroes()
		10:_progression()
		11:_modes()
		12:_custom()
		13:_auto()
		14:_records()
	paper.custom_minimum_size.y=y+8.
	at("Economy").scroll_vertical=0

func _jump(page:String) -> void:
	home.revisit(page)

func _library() -> void:
	_jump("codex")

func _lookup(id:String, tab:int) -> void:
	home.state.codex_tab=tab
	home.state.codex_id=id
	home.state.codex_lore=false
	home.state.codex_preview=false
	home.state.codex_search=""
	home.state.codex_trail=[]
	home.revisit("codex","Book_"+id)

func _key(action:String) -> String:
	var value:=int(bindings.get(action,0))
	return OS.get_keycode_string(value) if value!=KEY_NONE else words("未绑定")

func _keys(prefix:String, count:int) -> String:
	var names:=PackedStringArray()
	for i in count:names.append(_key(prefix+str(i)))
	return "  ".join(names)

func _subgroup_hint() -> String:
	var next:=Controls.type_key_after_ctrl(int(bindings.subgroup))
	return words("切换当前成员，按住 Shift 反向切换。按 Ctrl+%s 跳到下一兵种。上排看个人技能，下排指挥全队。")%next

func _line(title:String, message:String, tone:=PAPER) -> void:
	section(title,5,y,WIDTH-10,paper)
	y=text_block(paper,message,20,y+42.,WIDTH-28.,21,tone)+19.

func _paragraph(message:String, tone:=PAPER) -> void:
	y=text_block(paper,message,6.,y,WIDTH-8.,21,tone)+18.

func _command(key:String, action:String) -> void:
	var row_end:=y+44.
	# PageUp、BracketRight 等长键名并排时允许折行，避免把后几个槽位省略。
	if not touch_ui and Ink.face(0).get_string_size(words(key),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>237.:
		row_end=maxf(row_end,text_block(paper,key,6.,y+5.,237.,18,GOLD,0)+8.)
	else:
		label(key,Rect2(6,y,237,40),20,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT,paper)
	var end:=text_block(paper,action,262.,y+5.,WIDTH-268.,20,PAPER)
	y=maxf(end+8.,row_end)
	rule(5,y,WIDTH-9.,Color("46655c80"),paper)
	y+=6.

func _icon(id:String, category:String, size_px:float, x:float, top:float) -> void:
	if art==null:return
	var image:Texture2D
	match category:
		"building":image=art.building_texture(id)
		"trap":image=art.trap_texture(id)
		"item":image=art.item_texture(id)
		"skill":image=art.ability_icon_texture(art.ability_icon_path(id))
		_:image=art.ui_portrait_texture(id)
	if image==null:return
	var tile:=Control.new()
	tile.mouse_filter=MOUSE_FILTER_IGNORE
	paper.add_child(tile)
	Ink.at(tile,Rect2(x,top,size_px,size_px))
	tile.draw.connect(_draw_face.bind(tile,image))

func _cost(spec:Dictionary) -> String:
	var text:="金 %d     木 %d"%[int(spec.get("cost_gold",0)),int(spec.get("cost_wood",0))]
	if spec.has("pop"):text+="     人口 %d"%int(spec.pop)
	for key in ["build_time","train_time","time"]:
		if spec.has(key):text+="     %s 秒"%Plan.seconds(float(spec[key]))
	return text

func _entry(id:String, entry:Dictionary, note:String, kind:String, tab:int, prefix:="", label_override:="") -> void:
	var title:=words(label_override if label_override!="" else String(entry.get("name",id)))
	var has_icon:=kind!="tech"
	var x:=91. if has_icon else 7.
	if has_icon:_icon(id,kind,60.,10.,y+11.)
	label(title,Rect2(x,y,245,41),23,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT,paper)
	label(prefix+_cost(entry),Rect2(x+249,y,WIDTH-x-254,41),19,JADE,2,HORIZONTAL_ALIGNMENT_RIGHT,paper)
	if tab>=0:
		button("Read_"+id,"图鉴",Rect2(WIDTH-97.,y+45.,91,63 if touch_ui else 39),_lookup.bind(id,tab),"tab",false,"",paper,17)
	var body_end:=text_block(paper,note,x,y+45.,WIDTH-x-(113. if tab>=0 else 8.),20,PAPER)
	y=maxf(y+(119. if touch_ui and tab>=0 else 95.),body_end+14.)
	rule(5.,y,WIDTH-10,Color("557167ae"),paper)
	y+=11.

func _intro() -> void:
	var rotate:bool=prefs.get("defense_rotation",true)
	var plan:=Plan.new({"id":"skirmish","defense_waves":20,"defense_rotation":rotate})
	var first:=plan.forecast(0)
	var chart:=RouteMap.new()
	chart.setup(paper,Rect2(5,4,410,222),words,first)
	label("速战首波    ·    轮番来攻" if rotate else "速战首波    ·    三路来敌示意",Rect2(9,233,407,35),18,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER,paper)
	section("先保忠义堂",445,0,477,paper)
	var top:=text_block(paper,"忠义堂一破便告负。守到最后一波，再清掉残敌，才算得胜。",460.,46.,469.,21,PAPER)+16.
	var guide:="山前大路向西攻东山关，鸭嘴滩从东南攻水寨关，金沙滩往北攻山前关。点击上方的寨门耐久条便能定位，派喽啰右击受损寨门维修。"
	top=text_block(paper,guide.replace("右击","轻点") if touch_ui else guide,460.,top,468.,20,QUIET)
	y=maxf(284.,top+23.)
	_line("一　分工采办","推荐先选速战。开局两名朴刀手护寨，五名喽啰中一人在矿旁建仓库，一人采金，三人伐木。仓库完工后，建仓的喽啰也会去伐木。")
	_line("二　趁首波前布防","首波前有 %d 秒。先让一名喽啰修兵营，练几名步卒拦路，再补弓手。选中忠义堂可招募英雄，选中英雄后点技能角上的「＋」加点。"%int(first.delay))
	_line("三　看侦报换防","首波过后，留意下一波的方向和倒计时。点击侦报中的来路可查看登陆口，提早调兵，在两次交战间派喽啰修门。")
	_line("轮番来攻","前三波每波只攻一关，之后分攻两关，每十波三路齐攻。关闭后恢复三路齐攻。")
	_line("出关与回防","我方英雄靠近自动开门，敌军必须破门。点击上方倍速可切到半速，再点恢复。")
	_line("第一位英雄怎么选","缺前排可先招林冲，守在寨门迎敌。已有步卒拦路，可让花荣在后方射击。想支援全队可选宋江。招募前先看「六将与技能」里的花费和技能。")

func _movement() -> void:
	if touch_ui:
		_command("选取","轻点己方选取，双击选同类。按住片刻再拖动可框选。")
		_command("移动","轻点地面移动，点敌人攻击。长按可驻守的建筑进驻。")
		_command("编队","长按编队格保存，轻点召回。轻点队内头像或 ⇄ 切换成员，双击头像单选。")
		_command("镜头","单指拖动平移，双指捏合缩放。双指操作会取消当前单指手势。")
		_command("缩放灵敏度","在设置的镜头页分别调整平移速度和缩放灵敏度。")
		return
	_command("左键 / 拖框","选取单人或框选多人。双击或按 Ctrl 点选同屏同类，Shift 点选增减一人。")
	var move:=words("点空地行军，点敌人攻击。喽啰可采集、维修和续建。按住 Shift 连续下令。")
	if settings.get("hold_to_move",false):
		move+="\n"+words("在空地按住右键，拖动调整移动目标")
	_command("右键",move)
	_command("Ctrl + 0–9","把选中的兵将编入数字队。Shift 加数字可把当前选择追加到已有队伍。")
	_command("0–9","单按召回，连按两次定位。点队内头像查看成员，双击单选，Shift 增减，Ctrl 选同类。")
	_command(_key("subgroup"),_subgroup_hint())
	_command("F1–F8","按次序选取英雄。Ctrl 加 F1 至 F4 记住位置、远近和角度。Shift 加同一键恢复。")
	_command("滚轮运镜","滚轮或加减键调整镜头远近。方向键可平移，点小地图快速定位。")
	for row in Phrases.camera_shortcuts(bindings):
		_command(row.cap,words(row.action)+"　"+words(row.detail))
	_command("F11 / Alt + Enter","切换全屏与窗口。设置中可以调整镜头速度、缩放和边缘滚屏。")
	_command(_key("base")+"   /   "+_key("alert"),"前者选中主基地，后者跳至最近警报，没有警报时回到基地。")
	_command("Esc","先取消指令，再清空选择。没有选择时打开暂停菜单。")

func _commands() -> void:
	if touch_ui:
		_paragraph("按住技能或指令，拖到目标位置松开。",QUIET)
		_command("攻击移动","攻击移动，沿路接敌。点目标地点确定路线。")
		_command("移动 / 跟随","前者只移动，后者指定跟随对象。")
		_command("停止 / 据守","前者停止当前命令，后者原地据守。")
		_command("巡逻 / 切换姿态","前者前往指定地点巡逻，后者切换作战姿态。")
		_command("技能","长按技能图标可查看说明。需要指定目标时，拖到目标处松开。")
		_command("物品","轻点物品栏使用对应格。需要指定目标时，拖到目标处松开。")
		return
	_paragraph("下表按当前键位和设置显示。战场上可在「展开信息」里开启操作提示。",QUIET)
	var attack:="按下攻移键直接前往光标位置，指向敌人则集火" if settings.get("quick_amove",false) else "左击空地攻移，沿路接敌。左击敌人则集火。"
	_command(_key("amove"),attack)
	var aim:="按住技能键瞄准，松键施法" if settings.get("cast_on_release",false) else "按下技能键，再左击目标"
	_command(_keys("command_",4),words("英雄施放技能。喽啰依次选建筑、塔、陷阱、维修。建筑可训练或交易。\n指向技能 · %s")%words(aim))
	_command("Alt + "+words("右键"),words("开启「%s」后，悬停技能图标。若有射程圈，按此固定或取消。")%words("攻击范围圈"))
	_command(_key("move")+"   /   "+_key("follow"),"前者只移动，后者指定跟随对象。")
	_command(_key("stop")+"   /   "+_key("hold"),"前者停止当前命令，后者原地据守。")
	_command(_key("patrol")+"   /   "+_key("stance"),"前者前往指定地点巡逻，后者切换作战姿态。")
	_command(_keys("item_",6),"依次使用所选英雄的六格道具。")
	var idle:="定位闲置喽啰。按住 Shift 可全选。"
	if int(bindings.idle_worker)==KEY_PERIOD and not bindings.values().has(KEY_COMMA):idle+="逗号键也可用。"
	_command(_key("idle_worker"),idle)
	_command(_key("auto"),"切换所选英雄的托管。按住 Shift 切换全体英雄，须先在设置中启用托管。")
	var demolish:="拆除所选己方建筑或遣散单位。按住 Shift 会跳过确认。"
	if int(bindings.demolish)==KEY_DELETE and not bindings.values().has(KEY_BACKSPACE):demolish+="退格键也可用。"
	_command(_key("demolish"),demolish)

func _economy() -> void:
	var plan:=Plan.new({"id":"skirmish","defense_waves":30})
	var stock:Dictionary=plan.opening
	var depot:Dictionary=Rules.UNITS.depot
	_line("矿旁建仓","经典驻守备有金 %d、木 %d。开局自动花费木 %d 在矿旁建仓库，余金 %d、木 %d。选中工地可查看进度。"%[stock.start_gold,stock.start_wood,depot.cost_wood,stock.start_gold-depot.cost_gold,stock.start_wood-depot.cost_wood])
	_line("分头采集","选中喽啰后轻点金矿或树木就能派工。先储足建房的木材，缺金时再多派几人采矿。" if touch_ui else "点击闲置工人提示或按 %s，右击金矿或树木就能派工。先储足建房的木材，缺金时再多派几人采矿。"%_key("idle_worker"))
	_line("缩短往返","喽啰把资源送回忠义堂或仓库后才能花用。资源点离寨远时，就近建仓库。史诗与随机驻守使用储量 18000 的富矿。")
	_line("预留人口","经典起始上限为 %d。训练排队时就会预占人口，民居完工后增加 %d 人口。快满时先造房，或在生产队列中取消暂时不需要的兵。"%[stock.pop_cap,Rules.UNITS.house.provides_pop])
	_line("集市采办","点选集市，用「卖木换金」或「卖金换木」交换资源。每次交出 100，得到另一种资源 70，适合救急。")
	if duel:
		_line("对战练习","先完成一次采集，建民居、练一队兵。开启训练情报，可以对照对手的经营节奏。")

func _buildings() -> void:
	if touch_ui:
		_paragraph("选喽啰，点「建筑」后选种类。拖到空地松开，遇到占用或资源不足时查看落点和命令栏提示。",QUIET)
		_line("维修与进驻","选中喽啰，轻点未完工的建筑续建，轻点受损建筑维修。长按可驻守的建筑进驻，选建筑点「出击」放出驻兵。")
	else:
		_paragraph("选喽啰，点「建筑」后选种类。移到空地，左击落地，按住 Shift 连续放置，右击或 Esc 取消。遇到占用或资源不足，请看落点和命令栏提示。",QUIET)
		_line("维修与进驻","右击工地可续建，右击受损建筑可维修。选中士兵右击忠义堂或箭楼即可进驻。喽啰进驻受损建筑要按 Alt 再右击。选建筑点「出击」放出驻兵，点驻军英雄头像可让他单独出击。")
	var hall:Dictionary=Rules.UNITS.hall
	_icon("hall","building",60.,10.,y+13.)
	label("忠义堂    ·    图鉴中称聚义厅",Rect2(91,y,603,39),23,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT,paper)
	button("Read_hall","图鉴",Rect2(WIDTH-97.,y+37.,91,60 if touch_ui else 39),_lookup.bind("hall",3),"tab",false,"",paper,17)
	y=text_block(paper,"开局已有。可收纳资源、招募喽啰和英雄、研究科技，能驻军 %d 人。"%int(hall.garrison_cap),91.,y+43.,730.,20,PAPER)+20.
	rule(5.,y,WIDTH-10,Color("557167ae"),paper)
	y+=11.
	var notes:={
		"barracks":"训练朴刀手、长枪手、弓手和梁山马军，研究锻造与甲胄。",
		"house":"完工后增加 %d 人口上限。"%Rules.UNITS.house.provides_pop,
		"depot":"接收采回的金、木。建在资源点附近，缩短往返路程。",
		"market":"花 100 金换 70 木，或花 100 木换 70 金。",
		"siege_workshop":"可以提前建好。进入替天行道时代后可训练投石车与撞车。" if duel else "建成后即可训练投石车与撞车。"
	}
	for id in notes:_entry(id,Rules.UNITS[id],notes[id],"building",3)

func _towers() -> void:
	_paragraph("选喽啰，点「塔」选择守备建筑。优先守住关口和岔路，在塔前留出步兵拦截的位置。以下为基础数值。",QUIET)
	for id in Rules.UNITS:
		var spec:Dictionary=Rules.UNITS[id]
		if spec.get("build_cat","")!="tower":continue
		var text:="攻击 %d，射程 %d，间隔 %s 秒。"%[int(spec.atk),int(spec.range),Plan.seconds(float(spec.cd))]
		match id:
			"arrow_tower":text+="可驻 %d 人，远程驻军可协防。"%int(spec.garrison_cap)
			"thunder_tower":text+="溅射半径 %d，适合对付密集敌人。"%int(spec.splash)
			"altar_tower":text+="优先攻击敌将，对敌将伤害 ×%s。"%Plan.seconds(float(spec.bonus_hero))
			"caltrop_tower":text+="命中后移速降至 %d%%，持续 %s 秒。"%[roundi(100.*spec.slow_mult),Plan.seconds(float(spec.slow_dur))]
		_entry(id,spec,text,"building",3)

func _traps() -> void:
	var hint:="选喽啰，点「陷阱」选种类，再左击位置。机关只触发一次，须留出准备时间。宜设在关口外或敌群必经的狭道。"
	_paragraph(hint.replace("再左击位置","拖到目标位置松开") if touch_ui else hint,QUIET)
	for id in Rules.TRAPS:
		var spec:Dictionary=Rules.TRAPS[id]
		var eff:Dictionary=spec.effect
		var text:="准备 %s 秒，触发半径 %d，影响半径 %d。"%[Plan.seconds(float(spec.arm_t)),int(spec.trigger_r),int(eff.radius)]
		match eff.kind:
			"aoe":text+="造成 %d 范围伤害。"%int(eff.dmg)
			"stun":text+="造成 %d 伤害，眩晕 %s 秒。"%[int(eff.dmg),Plan.seconds(float(eff.dur))]
			"fire":text+="在 %s 秒内造成共 %d 伤害。"%[Plan.seconds(float(eff.dur)),int(eff.total)]
		_entry(id,spec,text,"trap",-1)

func _troops() -> void:
	if touch_ui:
		_paragraph("选中生产建筑，点兵种头像招募。每座最多排八名，点队列头像可取消并返还费用。",QUIET)
		_line("多兵营出兵","双击同屏兵营，点选兵种。部队会优先排到能更快出兵的兵营。英雄不能批量招募。")
		if not duel:_line("查看缺口","缺金、木或人口时会显示还差多少，已排队的兵也占人口。")
	else:
		_paragraph("选中生产建筑，点兵种头像招募。每座最多排八名，左击队列头像可取消并返还费用。右击地面可设集结点，右击矿或树可让新喽啰采集。"+("" if duel else "按 %s 撤销手动集结点。"%_key("stop")),QUIET)
		_line("多兵营出兵","双击同屏兵营。单点兵种，优先排到能更快出兵的兵营。按住 Shift 点击或按对应快捷键，每座可用兵营各排一名，直到资源或人口用尽。英雄不能批量招募。")
		if not duel:_line("招将时看头像上的键","按 %s 对应当前前四项。英雄一入队，他的招募头像就会移走，后面的头像会往前补。连续招将时请按新位置上的键。"%_keys("command_",4))
		if not duel:_line("查看缺口","鼠标停在头像上，可查花费、人口和训练时间。缺金、木或人口时会显示还差多少，已排队的兵也占人口。")
	var roles:={
		"lou_luo":"采金、伐木、建造和修理。先补采集人手，再持续出兵。",
		"liang_dao":"持刀近战，在前排保护弓手。",
		"liang_qiang":"对骑兵伤害 ×%s，留在弓手前面拦住冲阵的骑军。"%Plan.seconds(float(Rules.UNITS.liang_qiang.bonus_cav)),
		"liang_gong":"远程齐射，保持距离，避免单独迎敌。",
		"liang_ma":("聚义时代解锁。" if duel else "")+"移速快，适合转场增援与追击。",
		"siege_cata":("替天行道时代解锁。" if duel else "")+"射程远，对塔伤害高，需要近战护卫。",
		"siege_ram":("替天行道时代解锁。" if duel else "")+"擅长破坏建筑，行动慢，对英雄伤害低。"
	}
	for id in roles:
		var spec:Dictionary=Rules.UNITS[id]
		var producer: String="忠义堂" if spec.trained_at=="hall" else Rules.UNITS[spec.trained_at].name
		_entry(id,spec,roles[id],"troop",2,words(producer)+"      ")

func _technology() -> void:
	_paragraph("点选忠义堂或兵营，在命令栏中选科技。研究与训练互斥，先处理排队中的兵员。"+("" if duel else "驻守战开局已是替天行道时代，兵种无须另行解锁。"),QUIET)
	if not duel:_paragraph("悬停科技图标可看研究时间和金木差额。建筑忙碌时显示剩余时间。若提示出口堵塞，先移开挡路的单位。")
	for building in ["hall","barracks"]:
		var source:Dictionary=Rules.UNITS[building]
		var owner_name:String="忠义堂" if building=="hall" else source.name
		for id in source.researches:
			var tech:Dictionary=Rules.TECHS[id]
			var note:=words(tech.desc)
			if id=="tech_age3":note=words("须先进入聚义时代。")+note if duel else "全军攻击 +10%，包括英雄。"
			if id=="tech_age2" and not duel:note="全军生命 +10%，包括英雄。"
			_entry(id,tech,note,"tech",5,words(owner_name)+"      ")

func _hero(index:int) -> void:
	hero_index=index
	home.state.manual_hero=index
	_topic(9)
	at("Hero_"+heroes[index]).grab_focus()

func _rank(index:int) -> void:
	skill_rank=index
	home.state.manual_rank=index
	_topic(9)
	at("Rank"+str(index)).grab_focus()

func _heroes() -> void:
	if heroes.is_empty():return
	var tips:={
		"song_jiang":"带队支援。忠旗疗伤，义旗鼓舞，敌人在关口聚集时再放火攻。宋江在场可提高击杀赏金。",
		"lin_chong":"在前排突刺破阵，靠近敌群再横扫。用点将控制关键目标，为弓手争取时间。",
		"hua_rong":"居后放箭，箭雨覆盖狭道，定身神箭限制来敌。留凌空闪应对突进。",
		"li_kui":"冲锋贴近敌群后再挥斧。注意血量和周围援军，避免孤军深入。",
		"gongsun_sheng":"用冰墙和黑雨控制来路。敌人逼近时可驱兽推退，金龙能从远处支援。",
		"wu_song":"召猛虎分担压力，敌人围上时双刀横扫。学会大招后，可在近战最激烈时开启。"
	}
	for i in heroes.size():
		var index_key:=heroes[i]
		var x:=7.+i*156.
		var chosen:=i==hero_index
		var btn:=button("Hero_"+index_key,"",Rect2(x,4,145,101),_hero.bind(i),"tab",chosen,"",paper)
		var title:=String(Rules.UNITS[index_key].name)
		btn.tooltip_text=words(title)
		_icon(index_key,"hero",51.,x+47.,12.)
		label(title,Rect2(x+4.,68,137.,32),20,JADE if chosen else PAPER,0,HORIZONTAL_ALIGNMENT_CENTER,paper)
	var id:=heroes[hero_index]
	var spec:Dictionary=Rules.UNITS[id]
	label("忠义堂    ·    "+_cost(spec),Rect2(7,120,562,42),20,JADE,0,HORIZONTAL_ALIGNMENT_LEFT,paper)
	button("Read_"+id,"图鉴",Rect2(823,116,105,62) if touch_ui else Rect2(823,120,105,42),_lookup.bind(id,0 if catalog.stars.has(id) else 1),"tab",false,"",paper,18)
	y=text_block(paper,tips.get(id,""),7.,190. if touch_ui else 173.,918.,20,PAPER)+15.
	var traits=preload("res://chronicle/core/hero_traits.gd")
	if traits.GIFTS.has(id) or traits.Extra.TABLE.has(id):
		var talent:="天赋　%s　%s"%[traits.field_title(id),traits.field_text(id,Rules.ABILITIES)]
		y=text_block(paper,talent,7.,y,918.,20,JADE)+15.
	label("技能等级",Rect2(8,y,132,43),20,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT,paper)
	for i in 3:
		var box:=Rect2(141+i*84,y,74,64) if touch_ui else Rect2(135+i*64,y,54,42)
		button("Rank"+str(i+1),str(i+1),box,_rank.bind(i+1),"tab",skill_rank==i+1,"",paper,19)
	label("斜线分隔的数值对应一、二、三级。",Rect2(403,y,521,64) if touch_ui else Rect2(352,y,572,43),18,QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT,paper)
	y+=80. if touch_ui else 60.
	var abilities:Array=spec.get("abilities",[])
	for i in abilities.size():
		var aid:String=abilities[i]
		var ability:Dictionary=Rules.ABILITIES.get(aid,{})
		var tip:=words("被动") if ability.get("passive",false) else words("指定目标" if ability.get("targeted",false) else "直接施放")
		if ability.get("passive",false) and ability.get("effect",{}).has("active_kind"):
			tip=words("主动与被动")
		var cd:=float(ability.get("cd",0.))
		var values:Array=ability.get("cd_ranks",[])
		if values.size()>=skill_rank:cd=float(values[skill_rank-1])
		if ability.has("charge_recovery"):
			tip+="     每点充能 %s 秒"%Plan.seconds(float(ability.charge_recovery))
		elif cd>0.:tip+="     冷却 %s 秒"%Plan.seconds(cd)
		_icon(aid,"skill",56.,11.,y+10.)
		var name_text:=("" if touch_ui else _key("command_"+str(i))+"    ")+words(ability.get("name",aid))
		label(name_text,Rect2(88,y,477,36),22,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT,paper)
		label(tip,Rect2(571,y,350,36),18,QUIET,2,HORIZONTAL_ALIGNMENT_RIGHT,paper)
		var detail:=Rules.ability_desc(aid,skill_rank)
		if traits.CRITICAL.has(aid):detail+="　"+traits.critical_text(aid,skill_rank)+"。"
		if traits.FLAT_ATTACK.has(aid):detail+="　攻击 +%d。"%roundi(traits.FLAT_ATTACK[aid]*skill_rank)
		var end:=text_block(paper,detail,88.,y+41.,833.,19,PAPER)
		y=maxf(y+86.,end+13.)
		rule(5.,y,WIDTH-10,Color("557167ae"),paper)
		y+=11.

func _progression() -> void:
	_line("升到十二级","英雄初登场为一级，带一个技能点。亲手击败敌人或在附近助战都可得经验。让需要培养的英雄靠近交战处，驻军时不能在附近分得经验。")
	var cast:="选中英雄后，点技能图标施放。" if touch_ui else "选中英雄后，按 %s 或点技能图标施放。"%_keys("command_",4)
	_line("点技能角上的「＋」","每升一级再得一点。普通技到 1、3、5 级可依次提升，大招需 6、8、10 级。每项最多三级。"+cast)
	_line("阵亡后再招募","在忠义堂重新招募原来的英雄。他会带回原有等级、经验、技能、未用技能点和已有道具。")
	var item:Dictionary=Rules.ITEMS.health_potion
	_icon("health_potion","item",58.,9.,y+14.)
	label(words(item.name)+"    ·    每格最多 %d 瓶"%int(item.max_stack),Rect2(88,y,650,44),22,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT,paper)
	button("Read_health_potion","图鉴",Rect2(823,y,105,62 if touch_ui else 42),_lookup.bind("health_potion",4),"tab",false,"",paper,18)
	y=text_block(paper,words(item.desc),88.,y+(68. if touch_ui else 47.),826.,20,PAPER)+20.
	_paragraph("英雄登场或重返战场时，若身上没有血瓶会补一瓶。轻点物品栏使用对应格。" if touch_ui else "英雄登场或重返战场时，若身上没有血瓶会补一瓶。点击物品栏或按 %s 使用对应格。窄屏可先点「物品」展开。"%_keys("item_",6))
	_paragraph("在六格间拖动可换位。把道具拖到另一名英雄头像上可转交。两人需存活、都在建筑外，距离不超过 200，接收者要有空间。",QUIET)

func _modes() -> void:
	_line("先定战局长短","速战 20 波、经典 30 波，各可用四员英雄。史诗 60 波可用六员。点「战前简报」可逐波核对兵力、来路和间隔。")
	_line("三路进兵","速战、经典、史诗和随机驻守都要守三座寨门。双滩告急、自定义据守和旧地图存档仍用两座寨门，按原来路布防。")
	_line("通过倍率调整压力","开启倍率后，敌军可调至 1 至 5 倍，普通敌军数量随之增加，敌将只提升生命和攻击。己方英雄倍率可调至 1 至 3 倍。手动调整英雄倍率后会解除联动，可重新跟随。")
	_line("随机驻守","自定 1 至 999 波，波间隔 1 至 600 秒。初次整军仍有 120 秒，最多六员英雄。来路和兵种按局抽取，第三波起可能出现敌将，第七波起可能出现战象。")
	_line("双滩告急","八波固定试炼，最多两将，金 420、木 260、人口上限 28。先稳住一处关口，另一处用守军和防御塔拖住敌人。试炼采用固定倍率。")

func _custom() -> void:
	_line("配置一局据守","在驻守战入口点「自定义据守」，先填草稿名。可以调整钱粮、人口和英雄上限。英雄上限为 0 时不额外限制人数，仍受人口和可招募英雄范围限制。")
	var search:="轻点搜索框查找条目，再点数值打开数字面板。" if touch_ui else "用 Ctrl + F 搜索，点条目修改数值。"
	_line("调兵种和技能",search+"图中金线是默认值。分级技可逐级调冷却，充能技可调每点充能时间。点「恢复本项」只重置这一条。")
	var edit:="轻点列表切换波次，点「撤销删除」可恢复刚删掉的一波。" if touch_ui else "用 Page Up、Page Down 切换波次，Ctrl + Z 可恢复刚删掉的一波。"
	_line("编排波次","每波可分组指定兵种、人数、来路和敌将等级。首波时间是开局备战时长，之后为波间隔。"+edit)
	_line("核对来敌","建筑留在出兵口提供固定支援，不计入清敌目标。兵组和另加的投石车都要有生命，非建筑还须有移速。草稿可以先保存，出征时会定位需要修改的单位。")
	_line("水上增援","战船沿选定一路的水域进入泊位，无法登岸。"+Plan.ESCORT_NOTE)
	var store:="点「保存配置」保存同名配置，点「另存副本」保留原件。" if touch_ui else "Ctrl + S 保存同名配置，Ctrl + Shift + S 另存副本。"
	_line("保存与载入",store+"载入前先核对本机配置名和波表。配置只记录开局条件，战斗中的进度请用战局存档。")
	_line("本机分享码","在分享页手动复制或粘贴分享码。先看导入预览，确认后替换当前草稿。要留住原来的版本，先另存副本。")

func _auto() -> void:
	_line("查看下一波侦报","侦报会列出来敌方向。点相应来路可移镜到登陆口。菱形标记提示敌将。" if touch_ui else "侦报会列出来敌方向。将指针移到相应一路查看兵种和人数，点击可移镜到登陆口。菱形标记提示敌将。")
	_line("手动指挥 · "+manual_order(),"在「设置 → 游戏 → 手动驻守托管」选择关闭、弱托管或强托管。弱托管就近迎敌，强托管可远援。关闭时托管快捷键停用。")
	_line("英雄托管","选中英雄后点托管按钮委派或收回英雄。自动指挥时收回英雄，也会把经营和镜头交还给你。" if touch_ui else "按 %s 委派或收回所选英雄，Shift 加同一键切换全体英雄。自动指挥时收回英雄，也会把经营和镜头交还给你。"%_key("auto"))
	_line("从开局交给军师","选局时打开「自动指挥」，军师从开局接手经营、建造、招兵和布防。手动驻守的托管档位单独保存，不影响自动指挥。")
	_line("重启自动镜头","托管时可单独选择是否自动跟随。镜头移动后会短暂让出控制。想重新跟随，点战场上的「自动镜头」，亮起「自动镜头 · 开」即可。")

func _records() -> void:
	var quick:="F9 发起快速读档，再确认载入。"
	if bindings.values().has(KEY_F9):quick="F9 已分配给其他命令，请从「战局存读」载入快速档。"
	_line("普通战局槽","在暂停菜单点「战局存读」，使用三个手动档或快速档。" if touch_ui else "按 Esc 暂停，点「战局存读」使用三个手动档或快速档。Ctrl + S 快速保存。"+quick)
	_line("经典驻守专属槽","经典 30 波可在暂停菜单选「保存并退出游戏」，单独保存当前进度。下次在驻守战入口点「继续经典驻守」。其他模式使用普通战局槽，不会占用这个专属位置。")
	_line("随时查看战况","点「展开信息」可查最近 50 条消息。结算时上下滑动查看技能和道具贡献。" if touch_ui else "勾选战场下方的「战绩」，英雄头像旁会列出伤害、承伤和击杀，读档后保持选择。点「展开信息」可查最近 50 条消息。结算时用滚轮查看技能和道具贡献。")
	_line("分模式看战报","驻守战绩分六类，每类最多保留最近五场。点击一场查看三路攻守、寨门耐久、采办与战损。再点左侧英雄，看击杀、伤害、承伤、治疗、各项技能和物品贡献。")
	var review:="左右滑动查看各波记录，用下方按钮逐波、跳十波或查看首尾。" if touch_ui else "左击固定，右击释放，滚轮或上下键逐波切换。PgUp、PgDn 一次跳十波，Home、End 查看首尾。"
	_line("战况回看",review+"图中逐波记录山前关和东山关的耐久，水寨关的终局耐久或失守时间另列在下方。旧版存档的分路和经营数据从续战起统计。")
	_line("再打一局","结算时「原阵再战」沿用本局布置与随机种子，「调整驻守」则回到开局设置。入口的「按上局配置再战」只沿用上局参数，随机来敌会重新抽取。")
