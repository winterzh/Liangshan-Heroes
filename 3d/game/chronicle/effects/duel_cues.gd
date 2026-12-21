extends RefCounted
## The boss locks the footprint at the beginning of his wind-up. Reproject the
## original points every draw so a camera turn cannot make the warning drift.
const DANGER:=Color("ff5741")
const GOLD:=Color("ffc16b")
const COUNTER:=Color("7affc2")
const INK:=Color("100c0b")
const STEPS:=56
var s
var eye
var boss
var level
var shape:=""

func setup(marks)->void:
	s=weakref(marks)
	eye=marks.eye
	level=marks.b.level

func draw()->void:
	var marks=s.get_ref()
	shape=""
	if not marks or not is_instance_valid(level.menshen):return
	boss=level.menshen
	if boss.hp<=0 or boss.story_outcome!="" or not marks.stage.in_sight(boss,true):return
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
		var words:="重拳 · 离圈" if heavy else "直冲 · 侧移"
		if follow:words="追击 · 侧移"
		_zone(marks,center,end,radius,progress,hue,heavy)
		var left:float=level.fist_windup
		_label(marks,words+("  %.1f"%left if left>0. else ""),hue,progress)
		return
	var response:Dictionary=level.counter_window_state(marks.b)
	if response.is_empty():return
	shape="break"
	var tint:=COUNTER if response.counter_in_range else GOLD
	var title:="破绽"
	if response.counter_slot>=0:
		marks._ring(response.position,response.counter_radius,Color(tint,.88),1.9,48)
		if response.counter_in_range:
			title="E  鸳鸯脚" if response.counter_slot==2 else "Q  反击"
			if response.counter_slot==2 and response.footwork:title="E  破招"
		else:title="破绽 · 靠近"
	_label(marks,title+"  %.1f"%response.remaining,tint,response.fraction)

func _label(canvas,title:String,tint:Color,amount:float)->void:
	var top:Vector2=eye.project_unit(boss,2.75)
	if not canvas.bounds.grow(80.).has_point(top):return
	var font:Font=UITheme.locale_font()
	var width:=ceilf(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)+24.
	var at:Vector2=top-Vector2(width*.5,69.)
	at.x=clampf(at.x,12.,canvas.bounds.end.x-width-12.)
	at.y=clampf(at.y,74.,canvas.bounds.end.y-41.)
	var rect:=Rect2(at.round(),Vector2(width,27))
	canvas.draw_rect(rect,Color("09191bed"))
	canvas.draw_rect(rect,Color(tint,.72),false,1.,true)
	canvas.draw_rect(Rect2(rect.position+Vector2(0,25),Vector2(width*amount,3)),tint)
	canvas.draw_string(font,rect.position+Vector2(0,19),title,HORIZONTAL_ALIGNMENT_CENTER,width,15,tint)
	canvas.labels.append(rect)

func _zone(canvas,start:Vector2,end:Vector2,radius:float,phase:float,hue:Color,heavy:bool)->void:
	var center:Vector2=eye.pixel((start+end)*.5,.08)
	if not canvas.bounds.grow(640.).has_point(center):return
	var axis:=start.direction_to(end) if start!=end else Vector2.UP
	var outer:=PackedVector2Array()
	var sweep:=PackedVector2Array()
	var angle:=axis.angle()-PI*.5
	for i in STEPS+1:
		var tip:Vector2=end if i<STEPS/2 else start
		var unit:=Vector2.from_angle(angle+TAU*i/STEPS)
		var point:Vector2=eye.pixel(tip+unit*radius,.08)
		if point.x< -50000.:return
		outer.append(point)
		if heavy:sweep.append(eye.pixel(tip+unit*radius*(.16+.84*phase),.1))
	# Add the leading side of the capsule explicitly, including both semicircle tips.
	if not heavy:
		outer.insert(STEPS/2,eye.pixel(end+Vector2.from_angle(angle+PI)*radius,.08))
		outer.append(outer[0])
	var pressure:=smoothstep(.12,1.,phase)
	var tint:=hue.lerp(Color("fff0b6"),.36*pressure)
	for i in outer.size()-1:
		var a:=outer[i]
		var c:=outer[i+1]
		if absf((a-center).cross(c-center))<.01:continue
		canvas.draw_colored_polygon(PackedVector2Array([center,a,c]),Color(hue,.12+.13*pressure))
	canvas.draw_polyline(outer,Color(INK,.73),5.,true)
	canvas.draw_polyline(outer,tint,2.8,true)
	if heavy:
		canvas.draw_polyline(sweep,Color(tint,.79),1.9,true)
		for j in 4:
			var v:=Vector2.from_angle(j*PI*.5+PI*.25)
			canvas.draw_line(eye.pixel(start+v*radius,.09),eye.pixel(start+v*radius*.8,.09),tint,3.,true)
	elif end.distance_to(start)>2.:
		for j in 4:
			var tip:=start.lerp(end,clampf((j+.65+phase*.32)/4.,.1,1.))
			var left:=tip-axis*12.+axis.orthogonal()*13.
			var right:=tip-axis*12.-axis.orthogonal()*13.
			canvas.draw_polyline(PackedVector2Array([eye.pixel(left,.12),eye.pixel(tip,.12),eye.pixel(right,.12)]),Color(tint,.95),2.9,true)
		var mark:=start.lerp(end,phase)
		var side:=axis.orthogonal()*radius
		canvas.draw_line(eye.pixel(mark-side,.12),eye.pixel(mark+side,.12),tint,2.3,true)
