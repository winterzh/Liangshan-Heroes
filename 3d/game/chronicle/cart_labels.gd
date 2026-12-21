extends RefCounted
## 黄泥冈用屏幕坐标安放车队姓名。只读战局，锚点取人物与车身的实际投影。
const INK:=Color("101919")
var _cards:Array=[]
var _occupied:Array[Rect2]=[]
var placed:Dictionary={}
var hover_id:=-1

func begin(screen)->void:
	_cards.clear()
	_occupied.clear()
	placed.clear()
	hover_id=-1
	if not screen.bounds.has_point(screen.pointer) or screen.b.is_armed() or screen.b._dragging:return
	if screen.get_viewport().gui_get_hovered_control()!=null:return
	# A moving cart is tethered to the driver's hands. Hover its visible frame,
	# including the small horizontal offset from the pathing position.
	var closest:=INF
	var hovered=null
	for u in screen.b.level.bundles:
		if not is_instance_valid(u) or not screen.stage.props.bindings.has(u.entity_id) or not screen.stage.in_sight(u,true):continue
		var center:Vector2=screen.eye.project_unit(u,.77)
		var distance:float=center.distance_squared_to(screen.pointer)
		var width:=clampf(screen.eye.meters_to_pixels(.72,screen.eye.unit_anchor(u)),9.,50.)
		if distance<closest and distance<=width*width:
			closest=distance
			hover_id=u.entity_id
			hovered=u
	# Loaded cargo is deliberately outside b.units until set down. Describe
	# the visible mesh without making the hidden load targetable again.
	if hovered and not screen.b.units.has(hovered):
		var head:Vector2=screen.eye.project_unit(hovered,screen.stage.dimensions(hovered).y)
		if screen.bounds.has_point(head):add(hovered,head,Localize.text(hovered.display_name),screen.GOLD,true)

static func needs_cart(level,battle,u)->bool:
	if u.key!="treasure_cart" or u._dying or u.hp<=0.:return false
	var index:int=level.bundles.find(u)
	if index<0:return false
	if u.hp<u.max_hp:return true
	return level.cargo_ready.get(index,false) and not level.cargo.has(index) and not level._cargo_was_delivered(battle,index)

static func person(u)->bool:
	return u.is_hero or u.key=="bai_sheng" or u.story_outcome in ["unconscious","subdued","captured"]

func add(u,head:Vector2,title:String,tone:Color,focus:bool)->void:
	var cart:bool=u.key=="treasure_cart"
	var priority:=0 if focus else (1 if cart else (2 if u.is_hero or u.key=="bai_sheng" else 3))
	if priority==3 and not u.story_label().is_empty():
		# Nearby unnamed guards share one status marker. A focused guard is
		# always its own entry and is never counted again in a group.
		tone=Color("f2d3ad")
		_occupied.append(Rect2(head-Vector2(12,5),Vector2(24,12)))
		for card in _cards:
			if card.priority==3 and card.title==title and head.distance_squared_to(card.head)<112.*112.:
				card.count+=1
				card.head=card.head.lerp(head,1./card.count)
				return
	else:
		_occupied.append(Rect2(head-Vector2(35,10),Vector2(70,25)))
	_cards.append({"id":u.entity_id,"priority":priority,"title":title,"head":head,"tone":tone,"cart":cart,"count":1})

func _fit(area:Rect2,point:Vector2,size:Vector2,rows:int)->Rect2:
	for level in rows:
		for direction in [0,-1,1]:
			var pos:=point-Vector2(size.x*.5,size.y+12)
			var vertical:=level if level<3 else 2-level
			pos+=Vector2(direction*(size.x*.5+26),-vertical*(size.y+3))
			if level>=3:pos.y+=24.
			pos.x=clampf(pos.x,area.position.x,area.end.x-size.x)
			var r:=Rect2(pos.round(),size)
			if not area.encloses(r):continue
			var free:=true
			for used in _occupied:
				if used.intersects(r):
					free=false
					break
			if free:return r
	return Rect2()

func paint(screen)->void:
	if _cards.is_empty():return
	var area:Rect2=screen.bounds.grow_individual(-10.,-57.,-10.,-8.)
	for widget in [screen.b.hud.msg_box,screen.b.hud._hero_bar]:
		if is_instance_valid(widget) and widget.is_visible_in_tree():_occupied.append(widget.get_global_rect().grow(3.))
	var mission=screen.b.mission
	if mission and is_instance_valid(mission._panel) and mission._panel.is_visible_in_tree():
		_occupied.append(mission._panel.get_global_rect().grow(3.))
	for label in screen.labels:_occupied.append(label.grow(3.))
	for flag in screen.flags.values():_occupied.append(Rect2(flag.pixel-Vector2(18,18),Vector2(36,38)))
	_cards.sort_custom(func(a,b):return a.priority<b.priority if a.priority!=b.priority else a.id<b.id)
	var font:Font=UITheme.locale_font()
	for card in _cards:
		var px:=14 if card.priority==3 else 16
		if card.count>1:card.title+=" ×"+str(card.count)
		var width:=ceilf(font.get_string_size(card.title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
		var r:=_fit(area,card.head,Vector2(width+10,px+6),3 if card.priority==3 else 6)
		if not r.has_area():continue
		placed[card.id]={"text":card.title,"area":r,"anchor":card.head,"cart":card.cart,"tone":card.tone,"px":px,"count":card.count}
		_occupied.append(r.grow(1.))
		screen.labels.append(r)
		var above:bool=r.end.y<card.head.y
		var tail:=Vector2(clampf(card.head.x,r.position.x+5.,r.end.x-5.),r.end.y if above else r.position.y)
		var foot:Vector2=card.head-Vector2(0,7 if above else -7)
		if tail.distance_to(foot)>8. and card.count==1:
			screen.draw_line(foot,tail,Color(INK,.87),2.6,true)
			screen.draw_line(foot,tail,Color(card.tone,.8),1.,true)
	# Paint the glyphs after every leader line, including crowded formations.
	for card in placed.values():
		var r:Rect2=card.area
		if card.cart:screen.draw_rect(r,Color(INK,.85))
		var at:=r.position+Vector2(5,card.px+1)
		screen.draw_string_outline(font,at,card.text,HORIZONTAL_ALIGNMENT_LEFT,-1,card.px,4,Color(INK,.91))
		screen.draw_string(font,at,card.text,HORIZONTAL_ALIGNMENT_LEFT,-1,card.px,card.tone)
