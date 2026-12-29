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
# 闯关的密集伏兵会遮住两名可操作英雄；普通战役保持原有血条规则。
var protect_party:=false
var trial_hud
var protected_bodies:Array[Rect2]=[]
var _captain_plates:Array[Rect2]=[]
var _plate_lift:Dictionary={}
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
var _aim_footprint:=Rect2()
var _aim_id:=-1
var _locked_id:=-1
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

func _protect_heroes()->void:
	protected_bodies.clear()
	_captain_plates.clear()
	if not protect_party:return
	var heads:Array[Vector2]=[]
	var foes:Dictionary={}
	for u:SagaUnit in b.units:
		if not is_instance_valid(u) or not u.is_hero or u.hp<=0.:continue
		var foot:Vector3=eye.display_anchor(u)
		if eye.is_position_behind(foot):continue
		var base:Vector2=eye.unproject_position(foot)
		var top:Vector2=eye.unproject_position(foot+Vector3.UP*(stage.dimensions(u).y+.1))
		if u.faction!=SagaUnit.FACTION_LIANG:
			# 让盾阵中的普通兵血条给先锋头顶留一行，避免名字被推到后排。
			if u.faction==SagaUnit.FACTION_GUAN and bounds.has_point(top) and stage.in_sight(u,true):
				foes[u.entity_id]=top
			continue
		if bounds.has_point(top):heads.append(top)
		var height:=maxf(16.,base.distance_to(top))
		var half:=clampf(.35*height,10.,46.)
		protected_bodies.append(Rect2(top-Vector2(half,17.),Vector2(2.*half,height+21.)))

	# 闯关里先固定两位己将，再给近身先锋的名字和血条共同让出一行。
	# 横向进出采用缓坡，纵向越过己将时留出余量，避免两人的步态造成来回换行。
	var next:Dictionary={}
	for id in foes:
		var at:Vector2=foes[id]
		var previous:float=_plate_lift.get(id,0.)
		var lift:=.0
		for head in heads:
			var dy:=at.y-head.y
			if dy>=(43. if previous>0. else 35.) or dy<=-37.:continue
			var weight:=1.-smoothstep(88.,114.,absf(at.x-head.x))
			lift=maxf(lift,weight*(37.+dy))
		lift=minf(roundf(lift),maxf(0.,at.y-38.))
		if lift>0.:next[id]=lift
		_captain_plates.append(Rect2(at-Vector2(35.,31.+lift),Vector2(70.,33.)))
	_plate_lift=next

func _bar_visibility(rect:Rect2)->float:
	var alpha:=1.
	for plate in _captain_plates:
		var center:=rect.get_center()
		var gap:=center.distance_to(center.clamp(plate.position,plate.end))
		alpha=minf(alpha,lerpf(.065,1.,smoothstep(rect.size.x*.47,rect.size.x*.58+6.,gap)))
	for body in protected_bodies:
		var point:=rect.get_center()
		var distance:=point.distance_to(point.clamp(body.position,body.end))
		alpha=minf(alpha,smoothstep(.0,rect.size.x*.55+5.,distance))
	return alpha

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
	_aim_footprint=Rect2()
	_aim_id=-1
	_locked_id=-1
	if protect_party and stage.expedition and stage.expedition.focus:
		var target=stage.expedition.focus.unit
		if is_instance_valid(target) and target.hp>0.:_locked_id=target.entity_id
	forest_handle=Rect2()
	if b.phase in [SagaBattle.Phase.INTRO,SagaBattle.Phase.END]:
		readout.reset()
		if tactics.surface:tactics.surface.clear()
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
	_protect_heroes()
	pointer=b.overlay.pointer if b.overlay.pointer.is_finite() else get_viewport().get_mouse_position()
	var on_field:bool=stage.aim_sample.get("valid",false) if tactics.trial else b._touch_mode or bounds.has_point(pointer)
	var hovered=b.overlay.hover_unit if on_field else null
	if not b._touch_mode and is_instance_valid(hovered):
		hover_bar=_hover_rect(hovered)
		if hover_bar.has_area():labels.append(hover_bar.grow(2.))
		if protect_party and hover_bar.has_area() and hovered.faction==SagaUnit.FACTION_GUAN:
			# 给真实悬停者和名牌预留空间。只遮住与其重叠的邻兵标记，追击目标移走便复原。
			_aim_id=hovered.entity_id
			_aim_footprint=hover_bar.grow_individual(4.,26.,4.,6.)
			_aim_footprint=_aim_footprint.expand(eye.display_pixel(hovered,.0)+Vector2.DOWN*3.)
			labels.append(_aim_footprint)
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
		if u.is_hero:head.y-=3.+float(_plate_lift.get(u.entity_id,0.))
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
			var tracking:=_locked_id>=0 and _locked_id==u.entity_id
			var regular:=not (important or caption or u.is_building or u.is_hero or focused or tracking)
			var quiet:=regular and not bar and u._shield<=.0 and u._cast_t<=.0 and u._channel_t<=.0 and u._charge_t<=.0
			var span:=67. if u.is_building or u.is_hero else (28. if mass and not focused else 37.)
			if regular:span=ranks
			var size:=Vector2(span,6. if u.is_hero or focused else (2. if quiet else 3.))
			if tracking and not u.is_hero:size=Vector2(44.,4.)
			var start:=(head-Vector2(size.x*.5,6)).round()
			var hp_rect:=Rect2(start,size)
			var weight:=_bar_visibility(hp_rect) if regular and not ally and protect_party else 1.
			if protect_party and not ally and quiet:
				# 被点名的对手保留完整血条，大阵近处的满血小兵让出主将与脚下预警。
				if is_instance_valid(b._active) and b._active._target==u:weight=1.
				else:
					var density:=smoothstep(12.,38.,float(b.units.size()))
					var distance:=INF
					for rect in protected_bodies:
						distance=minf(distance,rect.get_center().distance_to(head)/maxf(36.,rect.size.y))
					weight*=1.-density*lerpf(.91,.44,smoothstep(1.52,4.32,distance))
			if _aim_id>=0 and not ally and u!=hovered and not tracking:
				var q:=hp_rect.get_center()
				var distance:=q.distance_to(q.clamp(_aim_footprint.position,_aim_footprint.end))
				weight*=lerpf(.34 if u.is_hero else .045,1.,smoothstep(.0,15.+hp_rect.size.x*.5,distance))
			if _group_watch and weight>.38:
				var frame:=hp_rect.grow(2.)
				var lane:=maxi(0,floori(frame.position.y/LANE_H))
				_bar_lanes[lane].append(frame)
				var last:=floori(frame.end.y/LANE_H)
				if lane<last and last<_bar_lanes.size():_bar_lanes[last].append(frame)
			if weight>.019:_health(u,hp_rect,false,quiet,weight)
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
					col if important or not ally else IVORY,16 if important else 14,important,u.is_hero,ally])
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
	if b._click_fx_t>0. and not tactics.receipt():
		_feedback()
	tactics.finish()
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
	if _aim_id>=0 and id==_aim_id:
		# 敌军密集时悬停名与血条保持在同一条竖线上，不在两列士兵之间左右跳动。
		box.position.x=clampf(box.position.x,4.,bounds.end.x-box.size.x-4.)
		box.position.y=maxf(4.,hover_bar.position.y-size-6.)
		labels.append(box)
		_name_boxes[id]=box
		var anchor:=box.position+Vector2(0.,size)
		draw_string_outline(font,anchor,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,6,Color(INK,.95))
		draw_string(font,anchor,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("ffeaaf"))
		return
	if _aim_id>=0 and item.size()>7 and not item[7] and not item[5] and box.intersects(_aim_footprint):return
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
	if u.is_hero:head.y-=3.+float(_plate_lift.get(u.entity_id,0.))
	if duel and duel.paired:head=duel.anchor(u,head)
	if not bounds.has_point(head):return Rect2()
	var span:=79. if u.is_hero or u.is_building else 54.
	var height:=7.
	if _locked_id>=0 and u.entity_id!=_locked_id and u.faction==SagaUnit.FACTION_GUAN and b._ability_armed.is_empty() and b._item_armed.is_empty():
		height=4.
		if not u.is_hero:span=42.
	var corner:=(head-Vector2(span*.5,8.)).round()
	return Rect2(corner.clamp(Vector2(5.,4.),bounds.end-Vector2(span+5.,13.)),Vector2(span,height))

static func _rank_width(distance:float,touch:bool)->float:
	# Even widths keep the pixel centre stable. A larger mobile minimum
	# avoids the appearance of dots on a phone at command zoom.
	var far_width:=22. if touch else 18.
	return 2.*roundf(lerpf(17.,far_width*.5,smoothstep(17.,50.,distance)))


func _health(u:SagaUnit,rect:Rect2,emphasis:bool,quiet:=false,weight:=1.)->void:
	var start:=rect.position
	var width:=rect.size.x
	var hp:=maxf(1.,u.max_hp)
	var hue:=ALLY if u.faction==SagaUnit.FACTION_LIANG else ENEMY
	var ratio:=clampf(u.hp/hp,.0,1.)
	var frame:=rect.grow(2. if emphasis else 1.)
	if duel:duel.occupied.append(frame)
	if readout.enabled and not emphasis and weight>.38:readout.reserve(frame.grow(1.))
	if quiet:
		# Only intact rank-and-file qualify. Selection, damage, shields,
		# spell cues and hover all immediately recover their full contrast.
		draw_rect(frame,Color(INK,.694*weight))
		draw_rect(Rect2(start,rect.size*Vector2(ratio,1.)),Color(hue.darkened(.19),.853*weight))
		return
	draw_rect(frame,Color(INK,.97*weight))
	var marked:=u.is_hero or emphasis or (_locked_id>=0 and _locked_id==u.entity_id)
	if marked and not u.is_constructing:
		var remaining:=readout.trail(u.get_instance_id(),u.hp,hp)
		var end:=width*remaining
		if end>width*ratio+.25:
			draw_rect(Rect2(start+Vector2(width*ratio,.0),Vector2(end-width*ratio,rect.size.y)),Color("ffbc7a",weight))
	draw_rect(Rect2(start,rect.size*Vector2(ratio,1.)),hue if emphasis else Color(hue.darkened(.14),hue.a*weight))
	if marked and not u.is_constructing:
		# One clear edge and fractional divisions. The centre line remains
		# continuous, and the bar uses the same footprint at command zoom.
		if ratio>.0:draw_rect(Rect2(start,Vector2(ratio*width,1.)),Color(IVORY,.33*weight))
		if u.is_hero:
			for part in range(1,4):
				var notch:=Vector2(roundf(start.x+width*.25*part),rect.end.y-3.)
				draw_rect(Rect2(notch,Vector2(1.,3.)),Color(INK,.86*weight))
	if u._shield>0.:draw_line(start,start+Vector2(width*minf(1.,u._shield/hp),0),Color(COOL,weight),2.)
	if protect_party and u.faction==SagaUnit.FACTION_GUAN and stage.expedition:
		var sim=stage.expedition
		if _locked_id>=0 and _locked_id==u.entity_id:
			var side:=frame.position+Vector2(-3.,frame.size.y*.5)
			var points:=PackedVector2Array([side+Vector2(-4.,-3.),side,side+Vector2(-4.,3.)])
			draw_polyline(points,INK,4.,true)
			draw_polyline(points,Color("ff9553"),1.9,true)
		if u==stage.giant and sim.boss and sim.boss._exposed>0 and sim.boss._bonus()>=40:
			var boss=sim.boss
			var steps:int=boss.DRUM_OPENING if boss.reward else maxi(boss._reply_total,boss._exposed)
			var a:=Vector2(start.x,frame.end.y+2.)
			var tip:=a+Vector2(width*boss._exposed/steps,.0)
			draw_line(a-Vector2.RIGHT,a+Vector2(width+1.,.0),INK,4.)
			draw_line(a,tip,Color("ffcf58"),2.4,true)
			draw_circle(tip,2.2,Color("fff8c6"),true,-1.,true)
	if u.is_constructing:
		var progress:=minf(1.,u.build_progress/maxf(.02,u.build_time))
		var a:=start+Vector2(0,rect.size.y+1.)
		draw_line(a,a+Vector2(width*progress,0),GOLD,2.)
	if emphasis:
		if u.entity_id==_aim_id and rect.size.y>4.:
			var tip:=Vector2(frame.get_center().x,frame.end.y)
			draw_colored_polygon(PackedVector2Array([tip+Vector2(-5,-1),tip+Vector2(0,6),tip+Vector2(5,-1)]),INK)
			draw_colored_polygon(PackedVector2Array([tip+Vector2(-3,-1),tip+Vector2(0,3),tip+Vector2(3,-1)]),Color("ffeaaf"))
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
	_ring(b.to_logic(b._click_fx_pos),6.+b._click_fx_t*41.,col,1.65,26)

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

var folded_hits:=0
var folded_groups:=0

func _volley_groups()->Dictionary:
	folded_hits=0
	folded_groups=0
	# 同一步、同人、同一招、同数值且在同一小群里的普通敌兵，才合成一条“单次伤害 × 人次”。
	# 按命中时的世界落点分组，转镜、缩放或移过鼠标时不会忽合忽分。
	var cases:={}
	for fx in stage.cues.labels.values():
		if not is_instance_valid(fx) or not fx.has_meta(&"volley"):continue
		var key:Vector4i=fx.get_meta(&"volley")
		var point:Vector2=fx.position
		if not cases.has(key):cases[key]=[]
		var clusters:Array=cases[key]
		var match_at:=-1
		for i in clusters.size():
			if point.distance_squared_to(clusters[i].base)<112.*112.:
				match_at=i
				break
		if match_at<0:clusters.append({"base":point,"sum":point,"ids":[fx.get_instance_id()]})
		else:
			clusters[match_at].sum+=point
			clusters[match_at].ids.append(fx.get_instance_id())
	var grouped:={}
	for clusters in cases.values():
		for row in clusters:
			var n:int=row.ids.size()
			if n<3:continue
			folded_groups+=1
			folded_hits+=n
			grouped[row.ids[0]]=Vector3(row.sum.x/n,row.sum.y/n,n)
			for i in range(1,n):grouped[row.ids[i]]=Vector3.ZERO
	return grouped

func _damage()->void:
	folded_hits=0
	folded_groups=0
	if not readout.enabled:return
	for rect in labels:readout.reserve(rect.grow(2.))
	if is_instance_valid(trial_hud):
		var matrix:Transform2D=trial_hud.get_global_transform_with_canvas()
		for area in trial_hud._blocked_labels():readout.reserve(matrix*area)
	readout.seal()
	var font:Font=UITheme.locale_font()
	var groups:=_volley_groups() if protect_party and stage.cues.labels.size()>=3 else {}
	for fx in stage.cues.labels.values():
		if not is_instance_valid(fx):continue
		var point:Vector2=fx.position+Vector2(0,b.radius_hint())
		var folded:Vector3=groups.get(fx.get_instance_id(),Vector3(.0,.0,1.))
		if folded.z==.0:continue
		if folded.z>1.:point=Vector2(folded.x,folded.y+b.radius_hint())
		if not stage.cues.seen(point):continue
		var t:=clampf(fx.t/(fx.CDUR if fx.crit else fx.DUR),0.,1.)
		var direct:bool=fx.has_meta(&"direct_hit")
		var point_px:Vector2=eye.pixel(point,float(fx.get_meta(&"target_height",2.05)))
		if not bounds.has_point(point_px):continue
		var ink:=Color(INK,1.-smoothstep(.68,1.,t))
		var tone:=Color(GOLD if fx.crit else (ENEMY if fx.on_player else IVORY),ink.a)
		var size:=22 if fx.crit else 16
		if direct:
			# 主将直击的数字从命中点跳起，附伤、范围伤害沿用普通排版。
			size+=2+roundi((5. if fx.crit else 3.)*(1.-smoothstep(.0,.155,t)))
			point_px.y-=8.*sin(PI*smoothstep(.0,.24,t))
			tone=Color("ffbe53" if fx.crit else "fff3c3",ink.a)
		var amount:=str(fx.amount)
		if folded.z>1.:
			amount+="×"+str(int(folded.z))
			tone=Color("ffe0ab",ink.a)
		var measure:=font.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,size).ceil()
		var baseline:=Vector2(2.,ceilf(font.get_ascent(size))+1.)
		var anchor:=(point_px-Vector2(measure.x*.5,17.+t*(2.-t)*46.)-baseline).round()
		# 连珠箭可在前一击消失前连续打中五次。主将直击用现有的外侧空位，保留每次命中的独立数字。
		var expanded:=(protect_party and direct) or (duel!=null and duel.cue_box.has_area())
		var placed:=readout.place(fx.get_instance_id(),Rect2(anchor,measure+Vector2(4.,2.)),46.*(1.-t)*(1.-t),expanded)
		if duel:duel.rising(fx,point,point_px,t,placed)
		var pos:=placed.position+baseline
		draw_string_outline(font,pos,amount,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,ink)
		draw_string(font,pos,amount,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tone)
