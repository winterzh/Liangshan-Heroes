extends "res://chronicle/front/page.gd"
## 选将只传本局阵容，战役、驻守与演武各自的出征配置保持不变。
const Book=preload("res://chronicle/trials/roster.gd")
const Arts=preload("res://chronicle/trials/arts.gd")
const Talents=preload("res://chronicle/trials/talents.gd")
const GearIcons=preload("res://chronicle/trials/gear_icons.gd")
const Vignette=preload("res://chronicle/trials/vignette.gd")
const FIELD:=Color("0c2526")
const DETAIL_WIDTH:=419.
const PER_PAGE:=18
const LEAVES:=["天罡  ·  一","天罡  ·  二","地煞  ·  一","地煞  ·  二"]
var leaf:=0
var order:=Book.ROSTER.keys()
var party:Array
var preview:String
var sheet:Dictionary
var slot:=0
var challenge:=1
var detail:=Control.new()

func build()->void:
	header("水浒英雄闯关")
	if touch_ui:at("Back").position.y=86.
	var request:Dictionary=home.state.get("gauntlet",data.get("gauntlet",{}))
	party=Book.party(request)
	challenge=Book.challenge(request)
	preview=party[0]
	leaf=order.find(preview)/PER_PAGE
	for i in LEAVES.size():
		var tab:=button("Roster"+str(i),"",Rect2(95.+i*214.,201,205,49),_turn.bind(i),"entry")
		tab.accessibility_name=LEAVES[i]
	for i in order.size():
		var id:String=order[i]
		var n:=i%PER_PAGE
		var area:=Rect2(95+143*(n%6),260+135*(n/6),132,126)
		var card:=button(id,"",area,_pick.bind(id),"entry")
		card.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		card.visible=i/PER_PAGE==leaf
		card.accessibility_name=Book.ROSTER[id][0]+" "+Book.ROSTER[id][1]
		if not touch_ui:
			card.mouse_entered.connect(_read.bind(id))
			card.focus_entered.connect(_read.bind(id))
	body.add_child(detail)
	detail.mouse_filter=MOUSE_FILTER_IGNORE
	Ink.at(detail,Rect2(969,204,536,447))
	detail.draw.connect(_describe)
	Settings.keybinds_changed.connect(detail.queue_redraw)
	for i in 2:
		button("Slot"+str(i),"",Rect2(96+i*199,689,189,80),_slot.bind(i),"entry")
	button("Solo","",Rect2(494,689,122,80),_solo,"entry")
	for tier in 3:
		button("Difficulty"+str(tier),"",Rect2(640+103*tier,689,96,80),_difficulty.bind(tier),"entry")
	button("Deploy","",Rect2(969,688,536,96),_launch,"entry")
	focus_key=preview
	_read(preview)
	_sync()

func _turn(index:int)->void:
	if index==leaf:return
	leaf=posmod(index,LEAVES.size())
	for i in order.size():at(order[i]).visible=i/PER_PAGE==leaf
	var selected:String=party[slot] if slot<party.size() else party[0]
	focus_key=selected if at(selected).visible else order[leaf*PER_PAGE]
	_read(focus_key)
	_sync()

func handle_key(event:InputEventKey)->bool:
	if event.keycode not in [KEY_PAGEUP,KEY_PAGEDOWN]:return false
	_turn(leaf+(1 if event.keycode==KEY_PAGEDOWN else -1))
	at(focus_key).grab_focus()
	return true

func _slot(index:int)->void:
	slot=index
	if party.size()>slot:
		_turn(order.find(party[slot])/PER_PAGE)
		_read(party[slot])
	_sync()

func _pick(id:String)->void:
	_read(id)
	if id in party:
		if party.size()==2 and party[slot]!=id:party.reverse()
	elif slot==1 and party.size()==1:
		party.append(id)
	else:
		party[slot]=id
	if party.size()==1:slot=1
	_sync()

func _solo()->void:
	party.resize(1)
	slot=0
	_turn(order.find(party[0])/PER_PAGE)
	_read(party[0])
	_sync()

func _difficulty(tier:int)->void:
	challenge=tier
	_sync()

func _sync()->void:
	home.state.gauntlet={"heroes":party.duplicate(),"challenge":challenge}
	detail.queue_redraw()
	for btn in nodes.values():btn.queue_redraw()
	body.queue_redraw()

func _read(id:String)->void:
	preview=id
	sheet=Arts.normal_profile(id)
	detail.queue_redraw()

func _launch()->void:
	home.emit_action("gauntlet",{"heroes":party.duplicate(),"challenge":challenge})

func _base()->void:
	var folio:=Rect2(58,47,1484,806)
	for i in [15.,8.,4.]:
		body.draw_rect(Rect2(folio.position+Vector2(0,5),folio.size).grow(i),Color("05171c1e"))
	folio_wash(folio,Color("203f40"),Color("0b2428"))
	Ink.outline(body,folio.grow(-2.),Color("b69b68"),3.)
	Ink.outline(body,folio.grow(-7.),Color("b69b684d"),2.)
	_river()
	body.draw_texture_rect(SEAL,Rect2(94,64,29,29),false)
	Ink.type_in(body,heading,Rect2(133,61,304,35),fit(heading,300,22,1),GOLD,1,HORIZONTAL_ALIGNMENT_LEFT)
	Ink.type_in(body,"巨菇之乱",Rect2(91,92,340,58),50,PAPER,1,HORIZONTAL_ALIGNMENT_LEFT)
	Ink.type_in(body,"七十二将   /   三十六天罡   ·   三十六地煞",Rect2(95,150,465,34),21,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT)
	_route()
	Ink.rule(body,Vector2(95,190),1410.,Color("cfb17c87"))
	Ink.rule(body,Vector2(95,670),1410.,Color("cfb17c87"))
	var tip:="当前选择   ·   "+("主将" if slot==0 else "同伴")
	if not touch_ui:tip+="          PgUp / PgDn   翻页"
	Ink.type_in(body,tip,Rect2(96,776,845,31),20,QUIET,2,HORIZONTAL_ALIGNMENT_LEFT)
	Ink.type_in(body,"每人从八枚专属符文中选一枚起手。过关再抽符文、配装备。",Rect2(96,806,845,29),18,GOLD,2,HORIZONTAL_ALIGNMENT_LEFT)
	Ink.type_in(body,Book.RULES[challenge],Rect2(969,787,536,46),19,QUIET)

# 水上月、篷中灯和五幕行程都落在同一条水线上。只画卷首，不增加可聚焦控件。
func _river()->void:
	var moon:=Vector2(658,99)
	for i in range(8,0,-1):
		body.draw_circle(moon,32.+i*1.5,Color("ffdf9f06"),true,-1.,true)
	Ink.hills(body,Rect2(275,57,555,105),Color("89b6a8"),Color("fadc9d"))
	for i in 13:
		var p:=Vector2(658+sin(i*7.6)*12.,148.+i*2.9)
		var w:=22.+11.*cos(i*4.3)
		body.draw_line(p-Vector2(w,0),p+Vector2(w,0),Color("ffdfa14f"),1.2,true)
	Vignette.boat(body,Vector2(737,146),.56,Color("1c3b3c"))
	Vignette.boat(body,Vector2(613,168),1.,Color("0b252b"))

func _route()->void:
	Ink.type_in(body,"五幕十五关   ·   五位首领",Rect2(849,64,476,43),23,GOLD,0,HORIZONTAL_ALIGNMENT_LEFT)
	var stages:=["破门","猎骑","夺炮","焚营","斩帅"]
	var stride:=104. if touch_ui else 146.
	for i in stages.size():
		var p:=Vector2(875.+i*stride,132.)
		if i>0:
			Ink.rule(body,p-Vector2(stride-24.,0),stride-48.,Color("d9be857a"))
		Ink.diamond(body,p,21.,Color("caa872"))
		Ink.diamond(body,p,19.,RED if i==0 else FIELD)
		Ink.type_in(body,"一二三四五"[i],Rect2(p-Vector2(17,16),Vector2(34,32)),19,PAPER if i==0 else GOLD,0)
		Ink.type_in(body,stages[i],Rect2(p.x-58,152,116,36),24,PAPER,1)

func _draw_entry(btn:Button,r:Rect2,over:bool,focused:bool,held:bool)->void:
	var key:=str(btn.name)
	var hover:=over or focused or held
	if key.begins_with("Roster"):
		var page:=int(key.trim_prefix("Roster"))
		var here:=page==leaf
		var start:int=Book.ROSTER[order[page*PER_PAGE]][2]
		var end:int=Book.ROSTER[order[page*PER_PAGE+PER_PAGE-1]][2]
		var shade:=Color("f5e5ba") if here else Color("275451") if hover else Color("143435")
		Ink.frame(btn,r,shade, GOLD if here or hover else Color("608178"))
		Ink.type_in(btn,LEAVES[page],Rect2(2,0,120,49),21,INK if here else PAPER,0)
		Ink.type_in(btn,"%d–%d"%[start,end],Rect2(116,0,77,49),17,RED if here else QUIET)
		return
	if Book.ROSTER.has(key):
		var chosen:=party.find(key)
		var rim:=GOLD if chosen>=0 else (JADE if hover else Color("537473"))
		var tint:=Color("1e514c") if hover else FIELD
		btn.draw_rect(r,tint)
		btn.draw_texture_rect(Art.ui_portrait_texture(key),Rect2(2,1,128,124),false)
		btn.draw_polygon(PackedVector2Array([Vector2(2,68),Vector2(130,68),Vector2(130,105),Vector2(2,105)]),
			PackedColorArray([Color(tint,0.),Color(tint,0.),tint,tint]))
		btn.draw_rect(Rect2(2,105,128,20),tint)
		btn.draw_rect(r.grow(-1.),rim,false,2.5 if hover or chosen>=0 else 1.35)
		if chosen>=0:
			var ribbon:=RED if chosen==0 else Color("155e54")
			btn.draw_colored_polygon(PackedVector2Array([Vector2(6,2),Vector2(32,2),Vector2(32,56),Vector2(19,50),Vector2(6,56)]),ribbon)
			for j in 2:
				Ink.type_in(btn,["主将","同伴"][chosen][j],Rect2(6,4+j*21,26,22),17,PAPER,0)
		Ink.type_in(btn,Book.ROSTER[key][0],Rect2(0,89,132,37),24,GOLD if chosen>=0 else PAPER,1)
		return
	var launch:=key=="Deploy"
	var i:=1 if key=="Slot1" else 0
	var tier:=int(key.trim_prefix("Difficulty")) if key.begins_with("Difficulty") else -1
	var selected:=tier==challenge or (key.begins_with("Slot") and i==slot)
	var tint:=RED if launch else Color("2a6558") if selected else FIELD
	Ink.frame(btn,r,tint.lightened(.1) if hover else tint,GOLD if selected or hover or launch else Color("63847b"))
	if launch:
		Ink.type_in(btn,"单骑闯关" if party.size()==1 else "双将闯关",r,39,PAPER,1)
		for x in [54,376]:
			Ink.rule(btn,Vector2(x,48),106.,Color("f6d09a9e"))
	elif tier>=0:
		Ink.type_in(btn,Book.LEVELS[tier],Rect2(1,7,94,27),17,QUIET if not selected else PAPER)
		Ink.type_in(btn,["简单","普通","困难"][tier],Rect2(1,31,94,39),25,GOLD if selected else PAPER,0)
		if selected:
			var tip:=Vector2(48,76)
			btn.draw_colored_polygon(PackedVector2Array([tip+Vector2(-5,0),tip+Vector2(5,0),tip-Vector2.DOWN*5]),GOLD)
	elif key=="Solo":
		Ink.type_in(btn,"只带主将",r,23,PAPER,0)
	else:
		Ink.type_in(btn,["主将","同伴"][i],Rect2(9,15,56,47),19,QUIET)
		Ink.type_in(btn,Book.ROSTER[party[i]][0] if party.size()>i else "＋ 选将",Rect2(63,12,119,53),26,GOLD,0)

func _describe()->void:
	if sheet.is_empty():return
	var c:=detail
	var area:=Rect2(Vector2.ZERO,c.size)
	Ink.frame(c,area,Color("f0e2be"),Color("ae8b57"),true)
	c.draw_rect(area.grow(-11),Color("f3e7cbd1"))
	Ink.hills(c,Rect2(40,310,458,111),Color("a580582b"),Color("c0553621"))
	Ink.type_in(c,Book.ROSTER[preview][0],Rect2(27,7,135,46),33,RED,1,HORIZONTAL_ALIGNMENT_LEFT)
	var intro:String=sheet.intro
	Ink.type_in(c,intro,Rect2(158,7,347,46),fit(intro,345,21,2),INK,2,HORIZONTAL_ALIGNMENT_RIGHT)
	Ink.rule(c,Vector2(24,55),488.,Color("83643595"))
	for i in 4:
		var skill:Dictionary=sheet.skills[i]
		var kind:="被动" if skill.passive else ("大招" if skill.ult else "主动")
		# 被动也保留原有槽位，第四招始终跟随普通模式的第四个命令键。
		var caption:=kind if touch_ui else Settings.keycap_label("command_%d"%i)+"  "+kind
		if skill.rank==0:caption+="  ·  %d 级解锁"%skill.next
		var tint:=RED if skill.ult else (Color("746141") if skill.passive else Color("23584e"))
		_skill_row(skill,61.+i*70.,caption,tint)
	Ink.rule(c,Vector2(24,343),488.,Color("83643595"))
	_skill_row({"icon":"gift","title":Talents.GIFTS[preview][0],"detail":Talents.text_for(preview,challenge)},354.,"天生被动",Color("875223"))

func _skill_row(a:Dictionary,y:float,caption:String,tint:Color)->void:
	var tex:Texture2D=GearIcons.medallion("gift") if a.icon=="gift" else Art.lookup("skills",a.icon)
	if tex:UITheme.disk(detail,tex,Rect2(25,y+5,54,54))
	if a.icon=="gift":detail.draw_arc(Vector2(52.,y+32.),26.5,.0,TAU,48,Color("965e2a"),1.5,true)
	var lines:=_skill_lines(str(Book.PREVIEW.get(a.get("id",""),a.detail)).replace("\n","").trim_prefix("游戏被动："))
	if lines.size()==1:y+=9.
	var badge:=maxf(90.,Ink.face(2).get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+18.)
	Ink.swash(detail,Rect2(92,y,badge,27),tint)
	Ink.type_in(detail,caption,Rect2(92,y-1,badge,28),18,PAPER)
	var span:=410.-badge
	Ink.type_in(detail,a.title,Rect2(102.+badge,y-2,span,29),fit(a.title,span,22),RED if a.get("ult",false) else INK,0,HORIZONTAL_ALIGNMENT_LEFT)
	var px:=18
	for line in lines:px=fit(line,DETAIL_WIDTH,px,2)
	for line in lines:
		Ink.type_in(detail,line,Rect2(93,y+27.,DETAIL_WIDTH,20),px,INK,2,HORIZONTAL_ALIGNMENT_LEFT)
		y+=20.

# 优先在分句处折行，长说明避免只剩一两个字掉到第二行。
func _skill_lines(value:String)->Array[String]:
	if fit(value,DETAIL_WIDTH,18,2)==18:return [value]
	var cut:=value.length()/2
	var score:=value.length()
	for i in range(1,value.length()):
		if value[i-1] in ["，","。","；","、"] and absi(value.length()-2*i)<score:
			cut=i
			score=absi(value.length()-2*i)
	if fit(value.left(cut),DETAIL_WIDTH,18,2)<17 or fit(value.substr(cut),DETAIL_WIDTH,18,2)<17:
		cut=value.length()/2
	return [value.left(cut),value.substr(cut)]
