extends RefCounted
## 锁定出拳时的落点。地面网格承载范围，二维层只放反应提示。
const Zone = preload("res://chronicle/effects/duel_zone90.gd")
const DANGER:=Color("ff5741")
const GOLD:=Color("ffc16b")
const COUNTER:=Color("7affc2")
const INK:=Color("100c0b")
var ground: Zone
var _paper := StyleBoxFlat.new()
var _stamp := StyleBoxFlat.new()
var _slot := -1
var _caption := ""
var s
var eye
var boss
var level
var shape:=""

# The local two-person exchange reserves its warning and both captions
# before rising damage figures. Everything uses interpolated anchors, so
# a click, selection ring and health bar still refer to the same fighter.
var hero_anchor:=Vector2.INF
var rival_anchor:=Vector2.INF
var paired:=false
var _meet:=.0
var cue_box:=Rect2()
var mark_slot:=-1
var occupied:Array[Rect2]=[]
var flights:Array[Rect2]=[]
var _routes:Array=[]
var _approaching:Array[Rect2]=[]
var _ceiling:=.0
const SKILL_STAMPS := [
	preload("res://chronicle/cards/sigils78/mengzhou_punch.tres"),
	preload("res://chronicle/cards/sigils78/mengzhou_step.tres"),
	preload("res://chronicle/cards/sigils78/mengzhou_kick.tres"),
	preload("res://chronicle/cards/sigils78/mengzhou_breath.tres"),
]


func rising(fx,point:Vector2,screen:Vector2,t:float,rect:Rect2)->void:
	flights.append(rect)
	_routes.append([weakref(fx),point,screen,rect,46.*t*(2.-t)])


func pair(canvas)->void:
	# A telegraph can be born directly on top of a critical hit. Reproject
	# last frame's live numbers in this camera before placing the warning.
	_approaching.clear()
	if canvas.readout.enabled:
		for line in _routes:
			var fx=line[0].get_ref()
			if not is_instance_valid(fx) or fx.is_queued_for_deletion():continue
			if not canvas.stage.cues.seen(line[1]):continue
			var t:=clampf(fx.t/(fx.CDUR if fx.crit else fx.DUR),.0,1.)
			var rise:float=46.*t*(2.-t)-line[4]
			var r:Rect2=line[3]
			r.position+=eye.pixel(line[1],2.05)-line[2]-Vector2(.0,rise)
			_approaching.append(r.grow(8.))
	_routes.clear()
	cue_box=Rect2()
	mark_slot=-1
	flights.clear()
	occupied.clear()
	paired=false
	_meet=.0
	hero_anchor=Vector2.INF
	rival_anchor=Vector2.INF
	var player=level.wu
	var opponent=level.menshen
	if not is_instance_valid(player) or not is_instance_valid(opponent):return
	if player.hp<=0. or opponent.hp<=0. or not opponent.story_outcome.is_empty():return
	if not canvas.stage.in_sight(player,true) or not canvas.stage.in_sight(opponent,true):return
	var a:Vector2=eye.display_pixel(player,canvas.stage.dimensions(player).y+.1)
	var b:Vector2=eye.display_pixel(opponent,canvas.stage.dimensions(opponent).y+.1)
	if not canvas.bounds.has_point(a) or not canvas.bounds.has_point(b):return
	var dx:=b.x-a.x
	var x:=absf(dx)
	var y:=absf(b.y-a.y)
	if x>158. or y>128. or minf(a.y,b.y)<39.:return
	# At a frontal crossing the names travel on separate arcs. Swapping
	# left and right in one frame looks like a unit has changed allegiance.
	var touch:bool=canvas.b.hud.touch_ui
	var gap:=102. if touch else 92.
	# 相邻时只侧让，不把前排的血条提到后排头顶。两人经过
	# 同一条视线时再上下错开，整个交叉过程保持连续。
	var force:=1.-smoothstep(88.,128.,y)
	var stacked:=(1.-smoothstep(24.,49.,x))*force
	var apart:=signf(dx)*maxf(.0,gap-x)*smoothstep(.0,26.,x)*force
	_meet=(1.-smoothstep(gap,gap+43.,x))*force
	if _meet<.0001:return
	paired=true
	var share:=clampf(.5+(a.y-b.y)*.0071,.234,.766)
	var top:=minf(a.y,b.y)-3.
	var rise:=minf(39.,top-31.)
	hero_anchor=Vector2(a.x-apart*share,lerpf(a.y-3.,top,stacked))
	rival_anchor=Vector2(b.x+apart*(1.-share),lerpf(b.y-3.,top-rise,stacked))
	var margin:=minf(68.,canvas.bounds.size.x*.12)
	var safe:Rect2=canvas.bounds
	hero_anchor.x=clampf(hero_anchor.x,margin,safe.end.x-margin)
	rival_anchor.x=clampf(rival_anchor.x,margin,safe.end.x-margin)


func anchor(u,raw:Vector2)->Vector2:
	if paired:
		if u==level.wu:return hero_anchor
		if u==level.menshen:return rival_anchor
	return raw


func _slot_box(canvas,head:Vector2,size:Vector2,top:float)->Rect2:
	if paired:
		head.x=lerpf(head.x,(hero_anchor.x+rival_anchor.x)*.5,.64*_meet)
		head.y=lerpf(head.y,minf(head.y,minf(rival_anchor.y,hero_anchor.y)),_meet)
	var low:=Vector2(10.,top)
	var high:Vector2=canvas.bounds.end-size-Vector2(10.,7.)
	var half:=size.x*.5
	var over:=Vector2(-half,-size.y-47.-_ceiling)
	# Keep the cue on the centre axis where possible. A number rising
	# beneath it lifts the cue a few pixels at a time, never to the other side.
	for i in 4:
		var probe:=Rect2((head+over).clamp(low,high),size)
		var lift:=.0
		for r in _approaching:
			if r.intersects(probe.grow(1.)):lift=maxf(lift,probe.end.y-r.position.y+2.)
		if lift<=.0 or probe.position.y<=top:break
		over.y-=lift
	_ceiling=clampf(-over.y-size.y-47.,0.,93.)
	var flank:=-1. if head.x>canvas.bounds.get_center().x else 1.
	var right:=Vector2(-half+flank*(half+74.),-size.y-14.)
	var left:=Vector2(-half-flank*(half+74.),-size.y-14.)
	var best:=Rect2()
	var score:=INF
	for shift:Vector2 in [over,over+Vector2(0,-32),right,left,right+Vector2.UP*38.,left+Vector2.UP*38.]:
		var at:Vector2=head+shift
		var corner:=at.clamp(low,high).round()
		var rect:=Rect2(corner,size)
		var cost:=at.distance_to(corner)*.43+shift.distance_to(over)*.164
		for obstacle:Rect2 in canvas.labels:
			if obstacle.intersects(rect.grow(4.)):
				cost+=99.+rect.intersection(obstacle).get_area()
		for obstacle in occupied:
			if obstacle.intersects(rect.grow(3.)):cost+=136.
		for obstacle in _approaching:
			if obstacle.intersects(rect):cost+=188.+rect.intersection(obstacle).get_area()
		if cost<score:
			best=rect
			score=cost
		if score<.72:break
	return best


func setup(marks)->void:
	s=weakref(marks)
	eye=marks.eye
	level=marks.b.level
	_paper.bg_color=Color("122427f2")
	_paper.set_corner_radius_all(5)
	_paper.set_border_width_all(1)
	_paper.shadow_size=3
	_paper.shadow_color=Color("01080b92")
	_stamp.set_corner_radius_all(3)
	_stamp.bg_color=Color("0c1619")
	_stamp.set_border_width_all(1)


func clear()->void:
	_ceiling=.0
	shape=""
	_slot=-1
	_caption=""
	cue_box=Rect2()
	mark_slot=-1
	if is_instance_valid(ground):ground.clear()


func _ribbon(marks,start:Vector2,end:Vector2,radius:float,phase:float,tint:Color,style:Zone.Mode)->void:
	if not is_instance_valid(ground):
		ground=Zone.new()
		ground.bind(marks)
	ground.reveal(start,end,radius,phase,tint,style)


func draw()->void:
	var marks=s.get_ref()
	_slot=-1
	if not marks or not is_instance_valid(level.menshen):
		clear()
		return
	boss=level.menshen
	if boss.hp<=0 or boss.story_outcome!="" or not marks.stage.in_sight(boss,true):
		clear()
		return
	if level.fist_windup>0. or level.charge_running:
		var heavy:bool=level.special_kind=="heavy"
		var time:float=level.WINDUP_HEAVY if heavy else level.WINDUP_RUSH
		var progress:=clampf(1.-level.fist_windup/time,0.,1.)
		var follow:bool=marks.b.mission.has_event("menshen_follow_up")
		var center:Vector2=level.fist_at if heavy else level.rush_from
		var end:Vector2=center if heavy else level.rush_end
		var radius:float=level.HEAVY_RADIUS if heavy else level.RUSH_WIDTH*.5
		if not heavy and is_instance_valid(level.wu):radius+=level.wu.radius
		var hue:=GOLD if follow else DANGER
		shape="heavy" if heavy else "rush"
		var words:=Localize.text("重拳 · 离圈" if heavy else ("追击 · 侧移" if follow else "直冲 · 侧移"))
		_ribbon(marks,center,end,radius,progress,hue,Zone.Mode.BLOW if heavy else Zone.Mode.CHARGE)
		_label(marks,words,hue,progress)
		return
	var response:Dictionary=level.counter_window_state(marks.b)
	if response.is_empty():
		clear()
		return
	shape="break"
	var tint:=COUNTER if response.counter_in_range else GOLD
	var title:=Localize.text("破绽")
	var keycap:=""
	if response.counter_slot>=0:
		_ribbon(marks,response.position,response.position,response.counter_radius,response.fraction,tint,Zone.Mode.COUNTER)
		if response.counter_in_range:
			_slot=response.counter_slot
			var wants_step:bool=_slot==2 and not response.footwork and level.wu.slot_ready(1) and not marks.b.mission.has_event("mengzhou_signature")
			if wants_step:
				_slot=1
				title=Localize.text("玉环步")
			else:
				title=Localize.text(("破招" if response.footwork else "鸳鸯脚") if _slot==2 else "反击")
			if not marks.b.hud.touch_ui:keycap=Settings.key_label("command_%d" % _slot)
		else:
			title=Localize.text("破绽 · 靠近")
	else:
		if is_instance_valid(ground):ground.clear()
		if response.casting>=0:
			# 收腿和下一次出拳可在同一屏衔接。收起待按键帽，改用实际已接招式名。
			var accepted:int=response.casting
			var names:=["迎面直拳","玉环步","鸳鸯脚","稳住酒势"]
			title=Localize.text(names[accepted] if accepted<names.size() else "施法中")
			tint=Color("edd3a6")
	_label(marks,title,tint,response.fraction,keycap,_slot if _slot>=0 else int(response.casting))


func _label(canvas,title:String,tint:Color,amount:float,keycap:="",badge:=-1)->void:
	_caption=title
	var head:Vector2=eye.display_pixel(boss,2.51)
	if not canvas.bounds.grow(60.).has_point(head):return
	var touch:bool=canvas.b.hud.touch_ui
	var font:Font=UITheme.locale_font()
	var px:=17 if touch else 15
	var text_width:=ceilf(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)
	var key_width:=.0 if keycap.is_empty() else maxf(24.,ceilf(font.get_string_size(keycap,HORIZONTAL_ALIGNMENT_LEFT,-1,px-1).x)+12.)
	var key_margin:=key_width+5. if key_width>.0 else .0
	var art:=float(px)+12. if badge>=0 and badge<SKILL_STAMPS.size() else .0
	var mark:=art+3. if art>.0 else .0
	var size:=Vector2(text_width+key_margin+mark+21.,px+19.)
	var top:=106. if touch else 77.
	var rect:=_slot_box(canvas,head,size,top)
	var at:=rect.position
	mark_slot=badge
	cue_box=rect
	var ink:=tint.lightened(.12)
	_paper.border_color=Color(tint,.76)
	canvas.draw_style_box(_paper,rect)
	if art>.0:
		var crest:=Rect2(at+Vector2(5.,2.),Vector2.ONE*art)
		UITheme.disk(canvas,SKILL_STAMPS[badge],crest)
		canvas.draw_arc(crest.get_center(),art*.5,-PI,PI,40,ink,1.29,true)
	if not keycap.is_empty():
		_stamp.border_color=Color(tint,.49)
		canvas.draw_style_box(_stamp,Rect2(at+Vector2(6.+mark,4.),Vector2(key_width,size.y-11.)))
		canvas.draw_string(font,at+Vector2(6.+mark,roundf(px*.84+7.)),keycap,HORIZONTAL_ALIGNMENT_CENTER,key_width,px-1,ink)
	canvas.draw_string(font,at+Vector2(key_margin+mark,roundf(px*.84+7.)),title,HORIZONTAL_ALIGNMENT_CENTER,size.x-key_margin-mark,px,ink)
	var a:=Vector2(at.x+5.,rect.end.y-3.)
	var extent:=size.x-10.
	canvas.draw_line(a,a+Vector2(extent,.0),Color(INK,.93),2.6,true)
	canvas.draw_line(a,a+Vector2(extent*amount,.0),ink,2.21,true)
	canvas.labels.append(rect.grow(2.))
