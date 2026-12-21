extends Control

signal lock_changed(point:int)
## Review stored wave boundaries, without instantiating a battle or calling its RNG.
const Ink=preload("res://ui/ink.gd")
const Book=preload("res://chronicle/defense/chronology.gd")
const Touch=preload("res://scripts/touch_shell.gd")
const Phrases=preload("res://chronicle/front/phrases.gd")
const L:=129.
const R:=884.
const TOP:=91.
const BOTTOM:=376.
const SIDES:=["忠义堂","东山关","山前关","场上敌军"]
const HUES:=[Color("f1d49a"),Color("7ed6bf"),Color("95c7f1"),Color("ed9c79")]
var data:PackedInt32Array
var falls:Dictionary
var ford_health:=-1
var n:=0
var high:=1
var cursor:=0
var locked:=false
var lines:Array[PackedVector2Array]=[]

func setup(report:Dictionary)->void:
	if not Book.available(report):return
	data=report.timeline
	falls=report.get("gate_falls",{})
	# 时间轴原有每列十三项。第三门只显示真正采集到的终局耐久或破门时间。
	if report.get("forts") is Dictionary and report.forts.has("ford"):
		ford_health=clampi(int(report.forts.ford),0,100)
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_CROSS
	if Touch.enabled():set_meta("touch_scrub",_scrub)
	n=data.size()/Book.STRIDE
	cursor=n-1
	for i in n:high=maxi(high,data[i*Book.STRIDE+Book.FOES])
	for j in 4:
		var points:=PackedVector2Array()
		for i in n:
			var pct:=float(data[i*Book.STRIDE+Book.HALL+j])/float(100 if j!=3 else high)
			points.append(Vector2(_x(i),TOP+j*72.+56.-clampf(pct,0.,1.)*48.))
		lines.append(points)
	queue_redraw()

func _x(i:int)->float:
	return lerpf(L,R,float(i)/maxi(n-1,1))

func _mark(x:float)->void:
	cursor=clampi(roundi((x-L)*(n-1)/(R-L)),0,n-1)
	if locked:lock_changed.emit(cursor)
	queue_redraw()

func move(steps:int)->void:
	cursor=clampi(cursor+steps,0,n-1)
	locked=true
	lock_changed.emit(cursor)
	queue_redraw()

func _scrub(phase:String,p:Vector2)->void:
	if n<2 or phase=="end":return
	locked=true
	_mark(p.x)

func _gui_input(event:InputEvent)->void:
	if n<2:return
	if event is InputEventMouseMotion and (not locked or event.button_mask&MOUSE_BUTTON_MASK_LEFT):
		_mark(event.position.x)
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				locked=true
				_mark(event.position.x)
			MOUSE_BUTTON_RIGHT:
				locked=false
				lock_changed.emit(-1)
				queue_redraw()
			MOUSE_BUTTON_WHEEL_DOWN:move(1)
			MOUSE_BUTTON_WHEEL_UP:move(-1)
			_:return
		accept_event()

func _write(text:String,x:float,y:float,w:float,px:int,tint:Color,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	var font:=Ink.face(2)
	var actual:=clampi(floori(px*w/maxf(1.,font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x)),12,px)
	Ink.type_in(self,text,Rect2(x,y,w,32),actual,tint,2,align)

func _caption(i:int)->String:
	var entry:=data[i*Book.STRIDE+Book.WAVE]
	return Localize.text("第 %d 波")%entry if entry>0 else Localize.text(Book.caption(data,i))

func _draw()->void:
	if n<2:return
	var base:=cursor*Book.STRIDE
	var current:=_caption(cursor)
	var sec:=Book.timestr(data[base+Book.CLOCK])
	var title:=current+"   ·   "+sec
	Ink.type_in(self,Localize.text("战况回看"),Rect2(4,-5,276,57),30,Ink.GOLD,1,HORIZONTAL_ALIGNMENT_LEFT)
	_write(Localize.text("按波次记录入场时的战况，末列为结算。"),276,8,606,18,Ink.CELADON,HORIZONTAL_ALIGNMENT_RIGHT)
	Ink.rule(self,Vector2(5,50),882.,Color(Ink.BRASS,.50))
	_write(title,5,55,365,22,Ink.PAPER)
	var hint:=Phrases.localized(Localize,"左右拖动查看各波战况") if Touch.enabled() else Localize.text("滚轮逐波　左键固定　右键释放" if not locked else "已固定　滚轮逐波　右键释放")
	_write(hint,408,55,475,19 if Touch.enabled() else 17,Ink.CELADON,HORIZONTAL_ALIGNMENT_RIGHT)
	for j in 4:
		var tone:Color=HUES[j]
		var y:=TOP+j*72.
		var count:=data[base+Book.HALL+j]
		var value:=str(count)+"%" if j<3 else Localize.text("%d 人")%count
		var key:String=["本部","东山","山前","场上敌军"][j] if Localize.is_wide_locale() else SIDES[j]
		_write(Localize.text(key),6,y,112,18,Ink.PAPER)
		_write(value,6,y+28.,114,21,tone)
		draw_rect(Rect2(L,y,R-L,63.),Color("071a1d6e"))
		for ratio in [0.,.5,1.]:
			var ordinate:float=y+56.-ratio*48.
			draw_line(Vector2(L,ordinate),Vector2(R,ordinate),Color("9abdaf24"),1.)
		var shape:=PackedVector2Array()
		shape.append(Vector2(L,y+62.))
		shape.append_array(lines[j])
		shape.append(Vector2(R,y+62.))
		draw_colored_polygon(shape,Color(tone,.115))
		draw_polyline(lines[j],tone,2.2,true)
	var x:=_x(cursor)
	draw_line(Vector2(x,TOP),Vector2(x,BOTTOM),Color("fff7cfaf"),1.6,true)
	for j in 4:
		draw_circle(lines[j][cursor],6.,Ink.DARK)
		draw_circle(lines[j][cursor],4.,HUES[j])
	for i in mini(6,n):
		var k:=roundi((n-1)*i/float(mini(6,n)-1))
		_write(_caption(k),_x(k)-49.,378,98,16,Ink.CELADON,HORIZONTAL_ALIGNMENT_CENTER)
	var fall_text:=PackedStringArray()
	for key in ["east","main"]:
		var door:="东山关" if key=="east" else "山前关"
		fall_text.append(Localize.text(door)+"  "+(Book.timestr(int(falls[key]))+" "+Localize.text("失守") if falls.has(key) else Localize.text("守住")))
	if ford_health>=0:
		var state:=str(ford_health)+"%" if ford_health>0 else Localize.text("失守")
		if falls.has("ford"):state=Book.timestr(int(falls.ford))+" "+Localize.text("失守")
		fall_text.append(Localize.text("水寨关")+"  "+state)
	var metrics:=Localize.text("守军 %d    喽啰 %d    累计歼敌 %d    我军阵亡 %d")%[data[base+Book.GUARD],data[base+Book.WORKERS],data[base+Book.KILLS],data[base+Book.FALLEN]]
	_write(metrics,5,423,892,21,Ink.PAPER)
	_write(Localize.text("余金 %d    余木 %d    山寨 %d 级")%[data[base+Book.GOLD],data[base+Book.WOOD],data[base+Book.AGE]],5,461,890,20,Ink.GOLD)
	_write(Localize.text("终局记录")+"    "+"       ".join(fall_text),5,503,897,18,Ink.CELADON)
