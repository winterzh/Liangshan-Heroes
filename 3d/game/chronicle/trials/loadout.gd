extends RefCounted
## 右下角三格行装，和四个指令一起贴合安全区。点击只查阅，不发出战斗指令。
const Ink=preload("res://ui/ink.gd")
const Icons=preload("res://chronicle/trials/gear_icons.gd")
const Tally=preload("res://chronicle/interface/tally90.gd")
var hud
var slots:Array[Button]=[]
var _hover:=-1
var _show_at:=0
var _seen:={}
var _spark:={}

func setup(owner)->void:
	hud=owner
	for i in 3:
		var btn:=Ink.button(hud,"",Rect2(0,0,137,46),_open)
		btn.name="Equip"+str(i)
		btn.draw.connect(_draw.bind(btn,i))
		btn.mouse_entered.connect(_focus.bind(btn,i,true))
		btn.mouse_exited.connect(_focus.bind(btn,i,false))
		btn.hide()
		slots.append(btn)

func place(origin:Vector2)->void:
	for i in slots.size():slots[i].position=origin+Vector2(9+141*i,6)

func visible(value:bool)->void:
	if not value:_hover=-1
	for btn in slots:
		if not value:hud.hide_skill_tip(btn)
		btn.visible=value

func sync(gear)->void:
	if _hover>=0 and _show_at>0 and Time.get_ticks_msec()>=_show_at:
		_show_at=0
		if slots[_hover].is_hovered():_tip(slots[_hover],_hover)
	var now:int=hud.host.run.run.elapsed
	for i in slots.size():
		var id:String=gear.equipped[i] if i<gear.equipped.size() else ""
		var btn:=slots[i]
		# 受击密集时，同一装备至多每秒亮一次。只标出实际发动的那一格。
		var pulse:=0
		if id in ["axe","hammer","mail"]:
			var total:=0
			for row in gear.ledger.values():
				total+=row.arcs if id=="axe" else row.chains if id=="hammer" else row.thorns
			var since:=now-int(_spark.get(id,-100))
			if total!=_seen.get(id,0):
				_seen[id]=total
				if since>=30:
					_spark[id]=now
					since=0
			pulse=maxi(0,11-since)
		var state:=[id,gear.rank(id),gear.equipped.size(),pulse]
		if btn.get_meta("current",[])!=state:
			btn.set_meta("current",state)
			btn.queue_redraw()
		btn.visible=hud.dialog.is_empty()

func _open()->void:
	hud.host.run.open_book("gear")

func _focus(btn:Button,i:int,over:bool)->void:
	btn.queue_redraw()
	if not hud.desktop:return
	if not over:
		if i==_hover:_hover=-1
		hud.hide_skill_tip(btn)
		return
	_hover=i
	_show_at=Time.get_ticks_msec()+180

func _tip(btn:Button,i:int)->void:
	if hud.host.run.aim!=hud.host.run.FREE:return
	if hud.host.stopped or not hud.host.started or not hud.dialog.is_empty():return
	var gear=hud.host.run.run.arts.gear
	hud.buffs.dismiss()
	hud.collection.dismiss()
	if i>=gear.equipped.size():
		hud.show_skill_tip(btn,btn.get_global_rect(),"行装空位","通过一关后，可领一件装备或强化一项。全队共用三格，领用后不能更换。","点击查阅",hud.JADE,null)
	else:
		var id:String=gear.equipped[i]
		hud.show_skill_tip(btn,btn.get_global_rect(),gear.NAMES[id]+"   %d 阶"%gear.rank(id),gear.detail(id),gear.unit_names(id)+"   ·   点击查阅",hud.JADE,null)
		hud._effect_tip["gear"]=id

func _draw(btn:Button,i:int)->void:
	if not hud.host.started or not btn.has_meta("current"):return
	var current:Array=btn.get_meta("current")
	var id:String=current[0]
	var box:=Rect2(Vector2.ZERO,btn.size)
	Tally.keycap(btn,box,hud.GOLD,false,btn.is_hovered(),btn.button_pressed)
	if id.is_empty():
		if i==0:Ink.type_in(btn,"首关后整备" if not hud.host.run.run.arts.gear.history else "行装空位",box,16,hud.TINT)
		else:
			var p:=box.get_center()
			Ink.diamond(btn,p,8.,Color("cab3847d"))
			Ink.diamond(btn,p,6.,Color("1b3032"))
			Ink.diamond(btn,p,2.,Color("cab3848a"))
		return
	var gear=hud.host.run.run.arts.gear
	Icons.icon(btn,id,Rect2(4,3,40,40))
	if current[3]>0:
		var edge:=Color("87d6ff") if id=="hammer" else Color("ffcb6f")
		var alpha:=float(current[3])/11.
		Ink.outline(btn,box.grow(-1.5),Color(edge,alpha*.86),4.,1.6)
		btn.draw_rect(Rect2(5.,42.,39.*alpha,2.),edge)
	Ink.type_in(btn,gear.NAMES[id],Rect2(46.,0.,54.,46.),17,hud.IVORY,0)
	Ink.type_in(btn,"%d阶"%current[1],Rect2(99.,0.,36.,46.),15,hud.GOLD)
