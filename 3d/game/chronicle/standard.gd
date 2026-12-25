extends Node2D
## Screen-space information tied to the current 3D camera. World geometry is always rendered by the stage.
const GOLD:=Color("ffdb83")
const ALLY:=Color("65e4bc")
const ENEMY:=Color("ff775e")
const INK:=Color("101919")
const IVORY:=Color("fff2d1")
const COOL:=Color("76ddef")
var stage
var b:SagaBattle
var eye
var bounds:Rect2
var labels:Array[Rect2]=[]
var pointer:=Vector2.ZERO
var flags:Dictionary={}
var forest_handle:=Rect2()
var story:=preload("res://chronicle/interface/field_story.gd").new()
const Mobile=preload("res://scripts/touch_shell.gd")
var screens:Array[AABB]=[]
var solids:Array=[]
var _view:=preload("res://chronicle/interface/view_frame.gd").new()
var _rings:Dictionary={}
var _previous:Dictionary={}
var _directions:Dictionary={}
var _camera_revision:=0
var hover_bar:=Rect2()
var readout:=preload("res://chronicle/interface/combat_readout.gd").new()
const Insignia=preload("res://chronicle/defense/insignia.gd")
const GROUP_PX:=13
var _group_labels:Dictionary={}
var _group_boxes:Dictionary[SagaUnit,Rect2]={}
var _group_request:Dictionary[SagaUnit,Vector4]={}
var _group_watch:=false
var _bar_lanes:Array[Array]=[]
var _pending_names:Array=[]
var _name_boxes:Dictionary={}
var _last_boxes:Dictionary={}
var _shifts:Dictionary={}
const LANE_H:=32.
# Signed pixel offsets follow the outside of the ring. The baseline never
# crosses the foot, and the rightmost digit stays left of the unit.
const GROUP_OFFSETS:=[Vector2.ZERO,Vector2(-4,-6),Vector2(-8,-12),Vector2(-16,-7),Vector2(4,6),Vector2(5,12)]

class GroupLabel:
	var text:String
	var width:float
	func _init(numbers:Array)->void:
		text=",".join(numbers.map(func(n):return str(n)))
		width=ceilf(UITheme.locale_font().get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,GROUP_PX).x)

class GroundRing:
	var radius:float
	var world:=PackedVector3Array()
	var revision:=-1
	var paths:Array[PackedVector2Array]=[]

const DuelCues=preload("res://chronicle/effects/duel_cues.gd")
const Conditions=preload("res://chronicle/effects/arts/conditions.gd")
var duel:DuelCues
const CartLabels=preload("res://chronicle/cart_labels.gd")
var carts:CartLabels
const FieldOrders=preload("res://chronicle/defense/field_orders.gd")
var tactics:=FieldOrders.new()

func _ready()->void:
	tactics.setup(self)

func _prepare_screens()->void:
	screens.clear()
	solids.clear()
	if not b.outposts or not is_instance_valid(stage.forts):return
	for site in stage.forts.sites.values():
		if not site.solid or not site.solid.occupied or site.blocked or not site.house.is_visible_in_tree():continue
		if not stage.in_sight(site.unit,true):continue
		screens.append(site.solid.envelope)
		solids.append(site.solid)

func _behind_roof(head:Vector3)->bool:
	var start:Vector3=eye.global_position
	for i in screens.size():
		if screens[i].intersects_segment(start,head)==null:continue
		for tier:AABB in solids[i].boxes:
			var hit=tier.intersects_segment(start,head)
			if hit!=null and not stage.region.sightlines.hides(hit):return true
	return false

func _draw() -> void:
	if not is_instance_valid(b) or not is_instance_valid(eye) or stage.released:return
	bounds=get_viewport().get_visible_rect()
	bounds.size.y-=RTSCamera.PANEL_H
	labels.clear()
	_group_boxes.clear()
	_group_request.clear()
	_group_watch=Settings.show_healthbars
	var old:=_last_boxes
	_last_boxes=_shifts
	_shifts=old
	_shifts.clear()
	_name_boxes.clear()
	_pending_names.clear()
	if _group_watch:
		for lane in _bar_lanes:lane.clear()
		while _bar_lanes.size()<=ceili(bounds.end.y/LANE_H):_bar_lanes.append([])
	flags.clear()
	story.clear()
	hover_bar=Rect2()
	forest_handle=Rect2()
	if b.phase in [SagaBattle.Phase.INTRO,SagaBattle.Phase.END]:
		readout.reset()
		if duel:duel.clear()
		story.finish_sites()
		return
	readout.begin(bounds,b.time_played,Settings.show_damage and not stage.cues.labels.is_empty())
	var exchange:bool=b.level.id()=="level7" and b.phase==SagaBattle.Phase.FIGHT and b.level.has_method("counter_window_state")
	if exchange:
		if not duel:
			duel=DuelCues.new()
			duel.setup(self)
		duel.pair(self)
	elif duel:
		duel.paired=false
		duel.clear()
	pointer=b.overlay.pointer if b.overlay.pointer.is_finite() else get_viewport().get_mouse_position()
	var on_field:=b._touch_mode or bounds.has_point(pointer)
	var hovered=b.overlay.hover_unit if on_field else null
	if not b._touch_mode and is_instance_valid(hovered):
		hover_bar=_hover_rect(hovered)
		if hover_bar.has_area():labels.append(hover_bar.grow(2.))
	var stale:=_previous
	_previous=_rings
	_rings=stale
	_rings.clear()
	if _view.changed(eye):_camera_revision+=1
	tactics.begin()
	if b.level.id()=="level1" and "bundles" in b.level:
		if not carts:carts=CartLabels.new()
		carts.begin(self)
	_prepare_screens()
	var fringe:=bounds.grow(108.)
	# A distant column should read as troops, with a slight line of team
	# colour. Use one width for the company, independent of a soldier's
	# gait, terrain or current HP. A wound changes the fill, never its scale.
	var ranks:=_rank_width(eye.radius,b._touch_mode)
	var mass:=b.selection.size()>12
	for u:SagaUnit in b.units:
		if not is_instance_valid(u):continue
		var important:bool=u.selected or u==hovered or b._inspect_unit==u
		if u.is_resource and not important:continue
		if not stage.in_sight(u,true):continue
		var base:Vector3=eye.display_anchor(u)
		if eye.is_position_behind(base):continue
		var foot:Vector2=eye.unproject_position(base)
		if not fringe.has_point(foot):continue
		var attr:Vector2=stage.dimensions(u)
		var ally:=u.faction==SagaUnit.FACTION_LIANG
		var col:=GOLD if u.is_resource or u.is_captive else ((GOLD if u.is_hero else ALLY) if ally else ENEMY)
		if important:
			if not stage.insignia:_ring(Vector2(base.x,base.z)*16.,maxf(13.,attr.x*21.),col,2.0 if u.is_hero or u==hovered or b.selection.size()<=4 else 1.2,30)
			if u.selected and (b.selection.size()<=6 or u==b._active or u==hovered):_orders(u)
			if u.selected and not u.group_nums.is_empty() and u.story_outcome.is_empty() and bounds.has_point(foot):
				_place_group(u,base,foot,attr.x)
		base.y+=attr.y+.1
		if eye.is_position_behind(base):continue
		var head:Vector2=eye.unproject_position(base)
		if u.is_hero:head.y-=3.
		if exchange:
			head=duel.anchor(u,head)
		if head.y<15. or not bounds.has_point(head):continue
		if b.mission and (u.is_hero or u.is_captive or important or u.key=="bai_sheng"):
			story.reserve(head,foot)
		# A floating health bar above the roof suggests a guard is on the tiles.
		# Test ordinary visible labels only. Selected troops retain their cutaway.
		if not screens.is_empty() and not important and not u.is_building and not u.is_hero and not u.is_captive:
			if _behind_roof(base):continue
		if readout.enabled and (u.is_hero or u==hovered) and not u.is_building and not u.is_resource:
			var height:=clampf(foot.y-head.y,8.,88.)
			var half:=clampf(height*.273,7.,21.)
			readout.reserve(Rect2(head-Vector2(half,.0),Vector2(half*2.,height*.681)))
		var focused:bool=u==hovered or b._inspect_unit==u or u==b._active or (important and b.selection.size()<=3)
		var caravan:=carts!=null and (CartLabels.person(u) or u.key=="treasure_cart")
		var caption:=focused or u.is_hero or u.is_captive or u.is_noncombat or u.is_constructing
		if caravan:caption=important or u.entity_id==carts.hover_id or CartLabels.person(u) or CartLabels.needs_cart(b.level,b,u)
		var bar:=important or u.is_hero or u.hp<u.max_hp-.1 or u.is_constructing
		if Settings.show_healthbars and (u!=hovered or not hover_bar.has_area()) and (bar or not u.is_building) and u.story_outcome=="" and not u.is_resource:
			var regular:=not (important or caption or u.is_building or u.is_hero or focused)
			var quiet:=regular and not bar and u._shield<=.0 and u._cast_t<=.0 and u._channel_t<=.0 and u._charge_t<=.0
			var span:=67. if u.is_building or u.is_hero else (28. if mass and not focused else 37.)
			if regular:span=ranks
			var size:=Vector2(span,6. if u.is_hero or focused else (2. if quiet else 3.))
			var start:=(head-Vector2(size.x*.5,6)).round()
			var hp_rect:=Rect2(start,size)
			if _group_watch:
				var frame:=hp_rect.grow(2.)
				var lane:=maxi(0,floori(frame.position.y/LANE_H))
				_bar_lanes[lane].append(frame)
				var last:=floori(frame.end.y/LANE_H)
				if lane<last and last<_bar_lanes.size():_bar_lanes[last].append(frame)
			_health(u,hp_rect,false,quiet)
		var state:=""
		if caption or important or u.is_building or u._cast_t>0. or u._charge_t>0.:
			state=tactics.caption(u,head,important,focused)
		if caption and not u.display_name.is_empty():
			var title:=Localize.text(u.display_name)
			if u.story_outcome!="":
				var status:=u.story_label() if caravan else ""
				title+=" · "+(status if not status.is_empty() else Localize.text("失去战力"))
			elif not state.is_empty():title+=" · "+state
			elif Conditions.shows_stun(u):title+=" · "+Localize.text("眩晕")
			elif u.hidden_in_reeds:title+=" · "+Localize.text("隐蔽")
			if important and u.is_resource:title+=" "+str(ceili(u.res_left))
			if caravan:
				var anchor:Vector2=eye.display_pixel(u,.44) if u.story_outcome!="" else head
				var tint:=GOLD if u.key=="treasure_cart" else (col if important or not ally else IVORY)
				carts.add(u,anchor,title,tint,important or u.entity_id==carts.hover_id)
			else:
				_pending_names.append([u.entity_id,head-Vector2(0,15 if u==hovered else 11),title,
					col if important or not ally else IVORY,16 if important else 14,important,u.is_hero])
		elif ally and not important and not u.is_building and not u.is_resource and not Settings.show_healthbars:
			draw_circle(head-Vector2(0.,3.),2.4,ALLY,true,-1.,true)
		if u._channel_t>0.:
			draw_arc(foot,19.,-PI*.5,-PI*.5+TAU*(1.-u._channel_t/maxf(.01,u._channel_dur)),28,GOLD,2.8,true)
	# A later unit may project its bar across a name drawn earlier. Assign
	# the titles once, with visibility of all HP bars, before group numbers.
	for item in _pending_names:_name(item)
	_draw_groups()
	if exchange:duel.draw()
	_damage()
	if exchange:labels.append_array(duel.flights)
	_mission()
	story.finish_sites()
	if carts:carts.paint(self)
	if on_field:_target()
	if b._click_fx_t>0.:
		_feedback()
	# The pointed-at unit takes precedence over the formation's bars, route and
	# damage numbers. "Always show" governs all other bars and stays optional.
	if hover_bar.has_area():_health(hovered,hover_bar,true)
	if b.touch_orders and b._box_mode:
		var mobile_box:Rect2=b.touch_orders.box()
		if mobile_box.size.length_squared()<64.:
			draw_arc(b.touch_orders.anchor,23.,0.,TAU,36,ALLY,2.4,true)
		else:
			draw_rect(mobile_box,Color(ALLY,.13))
			draw_rect(mobile_box,Color(INK,.82),false,4.)
			draw_rect(mobile_box,Color(ALLY,.97),false,2.)
	elif b._dragging and not b._touch_mode and b._drag_cur.distance_to(pointer)>=8.:
		var rect:=Rect2(b._drag_cur,b._desktop_box_point(pointer)-b._drag_cur).abs()
		draw_rect(rect,Color(ALLY,.12))
		draw_rect(rect,Color(INK,.68),false,3.)
		draw_rect(rect,Color(ALLY,.97),false,1.45)

func _place_group(u:SagaUnit,base:Vector3,foot:Vector2,half_width:float)->void:
	# Project the lower-left rim in camera space, including slopes and the
	# rounded square used for buildings. Touch campaigns use the 2D ring.
	var right:Vector3=eye.global_basis.x
	var ray:=(right.cross(Vector3.UP)-right).normalized()
	var radius:=maxf(13.,half_width*21.)/16.
	if stage.insignia:
		var shape:=Insignia.mark_shape(u)
		radius=Insignia.mark_radius(u,half_width,shape)
		if shape==2.:ray=ray.lerp(ray/maxf(absf(ray.x),absf(ray.z)),.84)
	var rim:=base+ray*radius
	rim.y=0. if stage.insignia and u.movement_profile=="water" else eye.region.ground(Vector2(rim.x,rim.z))
	rim.y+=.085 if stage.insignia else .05
	if eye.is_position_behind(rim):return
	var corner:Vector2=eye.unproject_position(rim)
	# Battle replaces the sorted list only on membership changes. Share the
	# same measured digits between all members, including after a recall.
	var stamp:GroupLabel=_group_labels.get(u.group_nums)
	if not stamp:
		stamp=GroupLabel.new(u.group_nums)
		_group_labels[u.group_nums.duplicate()]=stamp
	var end:=Vector2(minf(corner.x+1.,foot.x-5.),maxf(corner.y-2.,foot.y+1.))
	_group_request[u]=Vector4(end.x,end.y,foot.x,foot.y)

func _clear_group(frame:Rect2)->bool:
	if not bounds.encloses(frame):return false
	for occupied in labels:
		if frame.intersects(occupied):return false
	if _group_watch:
		for lane in range(floori(frame.position.y/LANE_H),floori(frame.end.y/LANE_H)+1):
			for bar:Rect2 in _bar_lanes[lane]:
				if frame.intersects(bar):return false
	return true

func _name(item:Array)->void:
	var id:int=item[0]
	var where:Vector2=item[1]
	var text:String=item[2]
	var size:int=item[4]
	var font:=UITheme.locale_font()
	var width:=ceilf(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)
	var box:=Rect2((where-Vector2(width*.5,size)).round(),Vector2(width,size+2))
	var desired:=box.position
	var offset:Vector2=_last_boxes.get(id,Vector2.ZERO)
	var available:=_clear_group(box.grow(1.))
	if not available:
		var effort:=INF
		var place:=Vector2.INF
		# Prefer a short adjustment beside an adjacent bar over a whole
		# row above another hero. Left and right use the same pixel budget.
		var count:=4 if item[5] or item[6] else 2
		for k in count:
			for dx:float in [.0,-11.,11.,-23.,23.,-37.,37.]:
				if k==0 and dx==.0:continue
				var cost:=float(k)*(size+4)+absf(dx)*.91
				if cost>effort:break
				box.position=desired+Vector2(dx,-k*(size+4))
				if not _clear_group(box.grow(1.)):continue
				if offset!=Vector2.ZERO:cost+=minf(19.,box.position.distance_to(desired+offset)*.536)
				if cost<effort:
					place=box.position
					effort=cost
		if not place.is_finite():
			if not item[5] and not item[6]:return
			_text(where,text,item[3],size,true)
			return
		box.position=place
	elif offset!=Vector2.ZERO:
		var eased:=Rect2(desired+offset.move_toward(Vector2.ZERO,4.).round(),box.size)
		if _clear_group(eased.grow(1.)):box=eased
	labels.append(box)
	_name_boxes[id]=box
	if box.position!=desired:_shifts[id]=box.position-desired
	var anchor:=box.position+Vector2(.0,size)
	draw_string_outline(font,anchor,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(INK,.9))
	draw_string(font,anchor,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,item[3])

func _draw_groups()->void:
	if _group_request.is_empty():return
	var font:=UITheme.locale_font()
	# A unit later in the world list can project its HP bar onto the feet
	# of one drawn earlier. Place digits after *all* bars and hero names.
	var occupied_feet:Dictionary[Vector2i,bool]={}
	for u in _group_request:
		var stamp:GroupLabel=_group_labels[u.group_nums]
		var q:=_group_request[u]
		var sole:=Vector2i(roundi(q.z),roundi(q.w))
		if occupied_feet.has(sole):continue
		var rect:=Rect2(.0,.0,stamp.width,GROUP_PX+1)
		var open:=false
		for shift:Vector2 in GROUP_OFFSETS:
			rect.position=Vector2(minf(q.x+shift.x,q.z-5.)-stamp.width,maxf(q.y+shift.y,q.w+1.)).round()
			if _clear_group(rect.grow(2.)):
				open=true
				break
		if not open:continue
		occupied_feet[sole]=true
		_group_boxes[u]=rect
		labels.append(rect.grow(2.))
		var pos:=rect.position+Vector2(0.,GROUP_PX-1)
		draw_string_outline(font,pos,stamp.text,HORIZONTAL_ALIGNMENT_LEFT,-1,GROUP_PX,3,INK)
		draw_string(font,pos,stamp.text,HORIZONTAL_ALIGNMENT_LEFT,-1,GROUP_PX,IVORY)

func _hover_rect(u:SagaUnit)->Rect2:
	if u.hp<=0. or u.is_resource or not u.story_outcome.is_empty() or not stage.in_sight(u,true):
		return Rect2()
	var head:Vector2=eye.display_pixel(u,stage.dimensions(u).y+.1)
	if u.is_hero:head.y-=3.
	if duel and duel.paired:head=duel.anchor(u,head)
	if not bounds.has_point(head):return Rect2()
	var span:=79. if u.is_hero or u.is_building else 54.
	var corner:=(head-Vector2(span*.5,8.)).round()
	return Rect2(corner.clamp(Vector2(5.,4.),bounds.end-Vector2(span+5.,13.)),Vector2(span,7.))

static func _rank_width(distance:float,touch:bool)->float:
	# Even widths keep the pixel centre stable. A larger mobile minimum
	# avoids the appearance of dots on a phone at command zoom.
	var far_width:=22. if touch else 18.
	return 2.*roundf(lerpf(17.,far_width*.5,smoothstep(17.,50.,distance)))


func _health(u:SagaUnit,rect:Rect2,emphasis:bool,quiet:=false)->void:
	var start:=rect.position
	var width:=rect.size.x
	var hp:=maxf(1.,u.max_hp)
	var hue:=ALLY if u.faction==SagaUnit.FACTION_LIANG else ENEMY
	var ratio:=clampf(u.hp/hp,.0,1.)
	var frame:=rect.grow(2. if emphasis else 1.)
	if duel:duel.occupied.append(frame)
	if readout.enabled and not emphasis:readout.reserve(frame.grow(1.))
	if quiet:
		# Only intact rank-and-file qualify. Selection, damage, shields,
		# spell cues and hover all immediately recover their full contrast.
		draw_rect(frame,Color(INK,.694))
		draw_rect(Rect2(start,rect.size*Vector2(ratio,1.)),Color(hue.darkened(.19),.853))
		return
	draw_rect(frame,Color(INK,.97))
	var marked:=u.is_hero or emphasis
	if marked and not u.is_constructing:
		var remaining:=readout.trail(u.get_instance_id(),u.hp,hp)
		var end:=width*remaining
		if end>width*ratio+.25:
			draw_rect(Rect2(start+Vector2(width*ratio,.0),Vector2(end-width*ratio,rect.size.y)),Color("ffbc7a"))
	draw_rect(Rect2(start,rect.size*Vector2(ratio,1.)),hue if emphasis else hue.darkened(.14))
	if marked and not u.is_constructing:
		# One clear edge and fractional divisions. The centre line remains
		# continuous, and the bar uses the same footprint at command zoom.
		if ratio>.0:draw_rect(Rect2(start,Vector2(ratio*width,1.)),Color(IVORY,.33))
		if u.is_hero:
			for part in range(1,4):
				var notch:=Vector2(roundf(start.x+width*.25*part),rect.end.y-3.)
				draw_rect(Rect2(notch,Vector2(1.,3.)),Color(INK,.86))
	if u._shield>0.:draw_line(start,start+Vector2(width*minf(1.,u._shield/hp),0),COOL,2.)
	if u.is_constructing:
		var progress:=minf(1.,u.build_progress/maxf(.02,u.build_time))
		var a:=start+Vector2(0,rect.size.y+1.)
		draw_line(a,a+Vector2(width*progress,0),GOLD,2.)
	if emphasis:
		# Light caps distinguish a focus bar even when nearly empty.
		for x in [start.x-2.,rect.end.x+2.]:
			draw_line(Vector2(x,start.y-1.),Vector2(x,rect.end.y+1.),IVORY,1.5,true)

func _receipt_anchor()->Vector2:
	if b.overlay.order_kind=="attack":
		var target=b.overlay.order_actor
		if not is_instance_valid(target) or target.hp<=0. or not target.story_outcome.is_empty() or not stage.in_sight(target,true):
			return Vector2.INF
		return eye.display_pixel(target,stage.dimensions(target).y*.44)
	return eye.pixel(b.to_logic(b._click_fx_pos),.08)

func _feedback()->void:
	var col:=b.order_feedback_color()
	col.a=minf(1.,b._click_fx_t*4.)
	var kind:String=b.overlay.order_kind
	if b._touch_mode or kind not in ["move","attack","amove"]:
		_ring(b.to_logic(b._click_fx_pos),6.+b._click_fx_t*41.,col,2.4,26)
		return
	# Fixed canvas sizes keep even the farthest orders legible. The signal
	# shares the existing half-second clock, not a persistent target marker.
	var center:=_receipt_anchor()
	if not bounds.has_point(center):return
	var travel:=smoothstep(.13,.50,b._click_fx_t)
	var outline:=Color(INK,.9*col.a)
	var radius:=9.+travel*13.
	if kind=="attack":
		var actor=b.overlay.order_actor
		var apparent:float=eye.meters_to_pixels(stage.dimensions(actor).x,eye.display_anchor(actor))
		radius=clampf(apparent+5.,13.,38.)+travel*8.
	if kind=="amove":
		for i in 4:
			var begin:=PI*.5*i+.25
			var end:=PI*.5*(i+1)-.25
			draw_arc(center,radius,begin,end,12,outline,4.,true)
			draw_arc(center,radius,begin,end,12,col,2.,true)
	for i in 4:
		var dir:=Vector2.from_angle(i*PI*.5)
		var aside:=dir.orthogonal()
		var tip:=center+dir*radius
		var line:=PackedVector2Array()
		match kind:
			"move":line=PackedVector2Array([tip+dir*7.-aside*5.,tip,tip+dir*7.+aside*5.])
			"amove":line=PackedVector2Array([tip-dir*5.,tip+dir*5.])
			"attack":
				var corner:=tip+aside*radius
				line=PackedVector2Array([corner-dir*8.,corner,corner-aside*8.])
		draw_polyline(line,outline,4.6,true)
		draw_polyline(line,col,2.25,true)

func _text(center:Vector2,text:String,col:Color,size:int,required:=false)->void:
	var font:Font=UITheme.locale_font()
	var width:=ceilf(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)
	var rect:=Rect2((center-Vector2(width*.5,size)).round(),Vector2(width,size+2))
	for n in 3:
		var clear:=true
		for r in labels:
			if r.intersects(rect):
				clear=false
				break
		if clear:break
		if n==2 and not required:return
		rect.position.y-=size+4
	labels.append(rect)
	var pos:=rect.position+Vector2(0,size)
	draw_string_outline(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(INK,.9))
	draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func _ground_ring(p:Vector2,radius:float,segments:int)->GroundRing:
	# 地形固定。仅保留相邻两次绘制用到的环，移动目标、技能范围和鼠标反馈不累积历史数据。
	var key:=Vector4(p.x,p.y,radius,segments)
	var ring:GroundRing=_previous.get(key)
	if ring==null or ring.radius!=radius:
		ring=GroundRing.new()
		ring.radius=radius
		if not _directions.has(segments):
			var unit:=PackedVector2Array()
			for i in segments+1:unit.append(Vector2.from_angle(TAU*i/segments))
			_directions[segments]=unit
		var directions:PackedVector2Array=_directions[segments]
		for offset in directions:
			var point:Vector3=eye.region.world(p+offset*radius)
			point.y+=.05
			ring.world.append(point)
	_rings[key]=ring
	if ring.revision==_camera_revision:return ring
	ring.revision=_camera_revision
	ring.paths.clear()
	var camera:Camera3D=eye
	var points:=PackedVector2Array()
	for point in ring.world:
		var q:=Vector2(-65535,-65535) if camera.is_position_behind(point) else camera.unproject_position(point)
		if q.x< -50000.:
			if points.size()>1:ring.paths.append(points)
			points=PackedVector2Array()
		else:points.append(q)
	ring.paths.append(points)
	return ring

func _ring(p:Vector2,radius:float,tint:Color,width:=1.5,segments:=56)->void:
	if radius<=0. or radius>7500. or not p.is_finite():return
	var ring:=_ground_ring(p,radius,segments)
	for i in ring.paths.size():
		var line:=ring.paths[i]
		if line.size()<=1:continue
		if i==ring.paths.size()-1:draw_polyline(line,Color(INK,tint.a*.41),width+2.,true)
		draw_polyline(line,tint,width,true)

func _orders(u:SagaUnit)->void:
	tactics.orders(u)

func _mission()->void:
	var m=b.mission
	if not m:return
	story.start(m)
	# 范围线属于场地，不能盖在可操作的现场提示上。
	if b.level.id() in ["level3","level4"]:
		preload("res://chronicle/passes.gd").paint(self,b,eye)
	if b.level.id() in ["level8","level5"]:
		preload("res://chronicle/waters.gd").paint(self,b,eye)
	for key:String in m.actions:
		story.paint_flag(self,key,m.actions[key])
	if b.level.id()=="level6":_forest()
	story.finish(self)

func forest_goal()->Vector2:
	var l=b.level
	if l.rescued:return b.map.cell_to_world(l.EXIT_W)
	if l.st==l.RESCUE_FIGHT:
		for u in l.scouts+l.escorts:
			if is_instance_valid(u) and u.hp>0. and u.story_outcome=="":return u.position
	if is_instance_valid(l.lin_bound):return l.lin_bound.position
	return b.map.cell_to_world(l.PINE)

func _forest()->void:
	var l=b.level
	var goal:=forest_goal()
	var name:=Localize.text("大松树")
	var hue:=GOLD
	if l.st==l.STALK:
		if is_instance_valid(l.lin_bound):
			name=Localize.text("拦棍救人")+"   "+str(ceili(l.exec_timer))+" s"
			hue=ENEMY
			_ring(goal,l.INTERCEPT_R,Color(ENEMY,.66+.16*sin(stage.clock*6.)),2.1)
		else:
			_ring(goal,31.,Color(GOLD,.83),1.65)
			var anchor:Vector2=l._escort_anchor()
			if anchor!=Vector2.ZERO:_ring(anchor,l._detect_radius_for(b,l.lu.position),Color(ENEMY,.74) if l.lookback_active else Color(GOLD,.5),1.35)
		if l._first_move_cue>0.:
			var spot:Vector2=b.map.cell_to_world(l.FIRST_MOVE_POINT)
			_ring(spot,13.+sin(stage.clock*5.)*3.,ALLY,2.3,32)
			var prompt:String=preload("res://chronicle/core/touch_hud_words.gd").text("point") if b.touch_orders else Localize.text("右键跟随")
			_text(eye.pixel(spot,1.04),prompt,ALLY,21 if b.touch_orders else 15)
	elif l.st==l.RESCUE_FIGHT:
		name=Localize.text("击退眼线")
		hue=ENEMY
		for u in l.scouts+l.escorts:
			if is_instance_valid(u) and u.hp>0. and u.story_outcome=="":
				_ring(u.position,12.,Color(ENEMY,.78),1.5,20)
				if u.position==goal:name=Localize.text(u.display_name)
	else:
		hue=ALLY
		name=Localize.text("西林口")+"   %d / 2"%[int(l._hero_at_exit(l.lu,goal))+int(l._hero_at_exit(l.lin_hero,goal))]
		_ring(goal,l.EXIT_R,Color(ALLY,.86),2.5)
		var side:Vector2=b.map.cell_to_world(l.BYPASS_CELL)
		if eye.contains(side,-60.):
			_text(eye.pixel(side,1.1),Localize.text("南林小道"),GOLD,15)
			_ring(side,28.,Color(GOLD,.66),1.7)
	var target:Vector2=eye.pixel(goal,.12)
	var safe:=Rect2(Vector2(133,155),bounds.size-Vector2(277,256))
	if b.touch_orders:
		var pad:=Mobile.safe(get_viewport())
		var start:=Vector2(175.+pad.x,193.+pad.y)
		var end:=Vector2(bounds.size.x-191.-pad.z,b.hud.command_panel_top()-150.)
		safe=Rect2(start,(end-start).max(Vector2(1.,1.)))
	if safe.has_point(target):
		_text(target-Vector2(0,91 if l.st==l.RESCUE_FIGHT or is_instance_valid(l.lin_bound) else 38),name,hue,17,true)
	else:
		var tip:=target.clamp(safe.position,safe.end)
		var dir:=(target-tip).normalized()
		var axis:=dir.orthogonal()
		if b.touch_orders:
			var font:Font=UITheme.locale_font()
			var measured:=font.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
			var tw:=clampf(measured,90.,210.)
			var center:=tip-Vector2(tw*.5+15.,0.)
			forest_handle=Rect2(center-Vector2(42.,36.),Vector2(tw+99.,72.))
			draw_rect(forest_handle,Color(INK,.88))
			draw_rect(forest_handle,Color(hue,.76),false,1.5,true)
			draw_circle(center,22.,Color(hue,.12),true,-1.,true)
			draw_arc(center,22.,0.,TAU,44,Color(hue,.66),1.6,true)
			draw_colored_polygon(PackedVector2Array([center+dir*14.,center-dir*9.+axis*11.,center-dir*9.-axis*11.]),hue)
			var px:=clampi(int(22.*tw/maxf(1.,measured)),14,22)
			draw_string(font,center+Vector2(34.,px*.36),name,HORIZONTAL_ALIGNMENT_CENTER,tw,px,hue)
			return
		forest_handle=Rect2(tip-Vector2(18,18),Vector2(36,36))
		draw_circle(tip,15,Color(INK,.87),true,-1.,true)
		draw_colored_polygon(PackedVector2Array([tip+dir*10,tip-dir*5+axis*7,tip-dir*5-axis*7]),hue)
		_text(tip-Vector2(0,21),name+("" if KEY_Y in Settings.keybinds.values() else "  Y"),hue,16,true)

func touch_forest(at:Vector2)->bool:
	if not forest_handle.has_point(at) or b.level.id()!="level6" or b.phase!=SagaBattle.Phase.FIGHT:return false
	if not is_visible_in_tree() or b.is_armed():return false
	b.camera.hold_manual_view()
	b.center_camera_cell(b.map.world_to_cell(forest_goal()))
	forest_handle=Rect2()
	return true

func _unhandled_key_input(event:InputEvent)->void:
	if not event is InputEventKey or not event.pressed or event.echo:return
	if event.keycode!=KEY_Y or b.phase!=SagaBattle.Phase.FIGHT or not b.mission or KEY_Y in Settings.keybinds.values():return
	if b.is_armed() or b.mission._expanded or b._dragging or event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed or get_tree().paused:return
	if b.level.id()=="level4" and b.level._hook_line_mouse_button!=MOUSE_BUTTON_NONE:return
	if b.level.id()=="level6":
		b.camera.hold_manual_view()
		b.center_camera_cell(b.map.world_to_cell(forest_goal()))
	elif not story.goal.is_empty():story.focus(self)
	else:return
	get_viewport().set_input_as_handled()

func _target()->void:
	tactics.target()

func _sector_hint(origin:Vector2,sector:Dictionary,hue:Color)->void:
	var reach:float=sector.reach
	if reach<=0. or not is_finite(reach):return
	var angle:float=clampf(sector.half_angle,0.,PI)
	var dir:Vector2=sector.dir
	var start:Vector2=eye.pixel(origin,.105)
	if start.x< -50000.:return
	var count:=clampi(ceili(angle*24.),10,72)
	var rim:=PackedVector2Array([start])
	for i in count+1:
		var at:Vector2=eye.pixel(origin+dir.rotated(lerpf(-angle,angle,float(i)/count))*reach,.105)
		if at.x< -50000.:return
		if i>0 and absf((rim[-1]-start).cross(at-start))>.02:
			draw_colored_polygon(PackedVector2Array([start,rim[-1],at]),Color(hue,.135))
		rim.append(at)
	rim.append(start)
	draw_polyline(rim,Color(INK,.61),3.5,true)
	draw_polyline(rim,hue,1.7,true)

func _path_hint(origin:Vector2,target:Vector2,length:float,half:float,hue:Color,square:=false,arrows:=true)->void:
	var heading:=origin.direction_to(target)
	if heading.is_zero_approx():
		heading=Vector2.LEFT if is_instance_valid(b._ability_caster) and b._ability_caster.face_left else Vector2.RIGHT
	# SagaBattle._in_capsule extends the strip by half a width on *both*
	# ends. Projectile sweeps instead measure distance to the nearest point.
	if square:
		origin-=heading*half
		length+=2.*half
	var side:=heading.orthogonal()*half
	var left:=PackedVector2Array()
	var right:=PackedVector2Array()
	for i in 25:
		var p:=origin+heading*length*i/24.
		var a:Vector2=eye.pixel(p-side,.105)
		var z:Vector2=eye.pixel(p+side,.105)
		if minf(a.x,z.x)< -50000.:break
		if not left.is_empty():
			var corners:=PackedVector2Array([left[-1],right[-1],z,a])
			if Geometry2D.triangulate_polygon(corners).size()==6:
				draw_colored_polygon(corners,Color(hue,.121))
		left.append(a)
		right.append(z)
		if arrows and i%6==3:
			var mid:Vector2=eye.pixel(p+heading*minf(half*.68,length*.09),.15)
			if mid.x> -50000.:draw_polyline(PackedVector2Array([a.lerp(z,.18),mid,a.lerp(z,.82)]),Color(hue,.91),2.,true)
	if left.size()<2:return
	for rail in [left,right]:
		draw_polyline(rail,Color(INK,.6),3.4,true)
		draw_polyline(rail,hue,1.5,true)
	for tip in [0,1]:
		if tip==1 and left.size()!=25:continue
		var edge:=PackedVector2Array()
		if square:
			var end:=0 if tip==0 else -1
			edge=PackedVector2Array([left[end],right[end]])
		else:
			for i in 15:
				var angle:=i*PI/14.*(-1. if tip==0 else 1.)
				var end:Vector2=eye.pixel(origin+heading*length*float(tip)+side.rotated(angle),.105)
				if end.x< -50000.:return
				edge.append(end)
		draw_polyline(edge,Color(INK,.6),3.4,true)
		draw_polyline(edge,hue,1.5,true)

func _damage()->void:
	if not readout.enabled:return
	for rect in labels:readout.reserve(rect.grow(2.))
	readout.seal()
	var font:Font=UITheme.locale_font()
	for fx in stage.cues.labels.values():
		if not is_instance_valid(fx):continue
		var point:Vector2=fx.position+Vector2(0,b.radius_hint())
		if not stage.cues.seen(point):continue
		var t:=clampf(fx.t/(fx.CDUR if fx.crit else fx.DUR),0.,1.)
		var point_px:Vector2=eye.pixel(point,2.05)
		if not bounds.has_point(point_px):continue
		var ink:=Color(INK,1.-smoothstep(.68,1.,t))
		var tone:=Color(GOLD if fx.crit else (ENEMY if fx.on_player else IVORY),ink.a)
		var size:=22 if fx.crit else 16
		var amount:=str(fx.amount)
		var measure:=font.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,size).ceil()
		var baseline:=Vector2(2.,ceilf(font.get_ascent(size))+1.)
		var anchor:=(point_px-Vector2(measure.x*.5,17.+t*(2.-t)*46.)-baseline).round()
		var placed:=readout.place(fx.get_instance_id(),Rect2(anchor,measure+Vector2(4.,2.)),46.*(1.-t)*(1.-t),duel!=null and duel.cue_box.has_area())
		if duel:duel.rising(fx,point,point_px,t,placed)
		var pos:=placed.position+baseline
		draw_string_outline(font,pos,amount,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,ink)
		draw_string(font,pos,amount,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tone)
