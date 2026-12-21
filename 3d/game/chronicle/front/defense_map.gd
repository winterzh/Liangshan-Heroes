extends Control
## 驻守简报的来路示意图。三关地图直接投影关卡用的道路坐标，自定义与双滩继续沿用旧图。
const Ink = preload("res://ui/ink.gd")
const Plan = preload("res://chronicle/front/defense_plan.gd")
const SHORE := [Vector2(.07,.04),Vector2(.57,.04),Vector2(.63,.14),Vector2(.61,.24),
	Vector2(.73,.37),Vector2(.7,.52),Vector2(.64,.6),Vector2(.62,.74),Vector2(.49,.8),
	Vector2(.43,.88),Vector2(.32,.8),Vector2(.2,.81),Vector2(.08,.7),Vector2(.034,.52),Vector2(.025,.13)]
const ROUTES := [
	[Vector2(.412,.09),Vector2(.39,.21),Vector2(.458,.317),Vector2(.418,.442)],
	[Vector2(.806,.533),Vector2(.658,.511),Vector2(.583,.553),Vector2(.487,.525)],
	[Vector2(.42,.888),Vector2(.419,.741),Vector2(.37,.673),Vector2(.416,.605)]
]
const GROUND := Color("365d4c")
const ROAD := Color("d7b979")
const RIVER := Color("1a4246")
const ACTIVE := Color("f19e6d")
const MUTED := Color("a2beb1")
var captions: Array=[]
var scout: Dictionary

func setup(parent: Control, area: Rect2, words: Callable, wave: Dictionary) -> void:
	for title in Plan.LANES:
		captions.append(words.call(title))
	captions.append(words.call("忠义堂"))
	scout=wave
	mouse_filter=MOUSE_FILTER_IGNORE
	parent.add_child(self)
	Ink.at(self,area)

func _trace(points: Array) -> PackedVector2Array:
	var path:=PackedVector2Array()
	for p in points:path.append(p*size)
	return path

func _tree(p: Vector2, h: float) -> void:
	draw_line(p,p-Vector2(0,h*.8),Color("b3bd8870"),1.15,true)
	for j in 3:
		var tip:=p-Vector2(0,h*(1.-.21*j))
		var w:=h*(.21+j*.06)
		draw_colored_polygon(PackedVector2Array([tip+Vector2(-w,w),tip-Vector2(0,h*.04),
				tip+Vector2(w,w),tip+Vector2(0,w*.7)]),Color("85ab7e83"))

func _hall(center: Vector2, k: float) -> void:
	draw_circle(center,30.*k,Color("0c282e"),true,-1.,true)
	draw_arc(center,30.*k,0.,TAU,48,ROAD,1.5,true)
	for y in [-14.,-4.]:
		var span: float=21. if y< -10. else 32.
		var roof:=PackedVector2Array()
		for v in [Vector2(-span*.52,y+3.),Vector2(-span*.36,y+4.),Vector2(0.,y-4.5),
				Vector2(span*.36,y+4.),Vector2(span*.52,y+3.),Vector2(span*.41,y+7.),Vector2(-span*.41,y+7.)]:
			roof.append(center+v*k)
		draw_colored_polygon(roof,Ink.GOLD)
	for x in [-10.,-4.,4.,10.]:
		draw_line(center+Vector2(x,2.)*k,center+Vector2(x,13.)*k,Ink.GOLD,2.*k,true)
	draw_line(center+Vector2(-15.,14.)*k,center+Vector2(15.,14.)*k,Ink.GOLD,2.*k,true)
	draw_line(center+Vector2(-18.,17.)*k,center+Vector2(18.,17.)*k,Ink.GOLD,1.4*k,true)

func _caption(title: String, rect: Rect2, tone: Color, px: int, alignment:=HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var width:=Ink.face(2).get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var font_size:=clampi(floori(px*(rect.size.x-5.)/maxf(width,1.)),14,px)
	Ink.type_in(self,title,rect,font_size,tone,2,alignment)

func caption_text(index:int)->String:
	var title:=String(captions[index])
	if index==3:return title
	var count:=int(scout.lanes[index])
	return title+("   ×%d"%count if count>0 else "   ·")

func caption_box(index:int)->Rect2:
	var k:=clampf(minf(size.x/460.,size.y/264.),.82,1.18)
	var needed:=ceilf(Ink.face(2).get_string_size(caption_text(index),HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)+6.
	if scout.get("three_roads",false):
		# 两处南营共用底边。长译名放至两条东路之间的水面。
		match index:
			0:return Rect2(.45*size.x,.035*size.y,.538*size.x,34.*k)
			3:return Rect2(.012*size.x,.035*size.y,.417*size.x,34.*k)
			1:
				var span:=maxf(.47*size.x,needed)
				var other:=ceilf(Ink.face(2).get_string_size(caption_text(2),HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)+6.
				var row:=.43 if span+maxf(other,.48*size.x)>.97*size.x else .836
				return Rect2(.99*size.x-span,row*size.y,span,36.*k)
		return Rect2(.01*size.x,.836*size.y,maxf(needed,.48*size.x),36.*k)
	# Keep the flag and route visible. Long eastern names grow to the left
	# instead of losing the force count at the edge of the lake.
	match index:
		0:return Rect2(.45*size.x,.04*size.y,.53*size.x,34.*k)
		1:
			var span:=clampf(needed,.355*size.x,.49*size.x)
			return Rect2(.987*size.x-span,.632*size.y,span,36.*k)
		2:return Rect2(.46*size.x,.81*size.y,.52*size.x,44.*k)
	var edge:=.421*size.x-30.*k-5.
	var width:=clampf(needed,.3*size.x,edge-6.)
	return Rect2(minf(.028*size.x,edge-width),.525*size.y-19.*k,width,38.*k)

func _approach(i:int,path:PackedVector2Array,k:float,centered:=false)->void:
	var count:=int(scout.lanes[i])
	var color:=ACTIVE if count>0 else MUTED
	draw_polyline(path,Color("172f2e83"),6.*k,true)
	if count>0:
		draw_polyline(path,color,2.7*k,true)
		var forward:=path[1].direction_to(path[2])
		var side:=forward.orthogonal()
		var tip:=path[1].lerp(path[2],.66)
		draw_colored_polygon(PackedVector2Array([tip+forward*8.*k,
			tip-forward*5.*k+side*5.5*k,tip-forward*5.*k-side*5.5*k]),Color("ffd591"))
	else:
		for j in range(path.size()-1):draw_dashed_line(path[j],path[j+1],Color(MUTED,.67),1.6,6.*k)
	var f:=path[0]
	draw_line(f+Vector2(0.,10.)*k,f-Vector2(0.,13.)*k,Ink.GOLD,1.7,true)
	draw_colored_polygon(PackedVector2Array([f+Vector2(-22.,-14.)*k,f+Vector2(-2.,-12.)*k,
		f+Vector2(-2.,-1.)*k,f+Vector2(-21.,-4.)*k,f+Vector2(-16.,-8.)*k]),Color("d2513e") if count>0 else Color("72958b"))
	_caption(caption_text(i),caption_box(i),Ink.PAPER if count>0 else MUTED,roundi(21.*k),HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT)

func _field_position(cell:Vector2)->Vector2:
	return (Vector2(.032,.027)+cell/Vector2(scout.field_size)*Vector2(.99,.818))*size

func _draw_three_roads(k:float)->void:
	var paths:Array[PackedVector2Array]=[]
	for trail in scout.trails:
		var route:=PackedVector2Array()
		for point in trail:route.append(_field_position(point))
		paths.append(route)
	var court:=_trace([Vector2(.02,.2),Vector2(.16,.09),Vector2(.31,.15),
		Vector2(.346,.24),Vector2(.399,.286),Vector2(.362,.4),
		Vector2(.327,.452),Vector2(.276,.39),Vector2(.22,.445),
		Vector2(.085,.397),Vector2(.049,.32)])
	var coast:=Color("738d6c")
	# 两次描绘堤岸，让三条道路与山寨、营盘连续相接。
	for border in [true,false]:
		var tone:=coast if border else GROUND
		var radius:=(10.5 if border else 9.)*k
		draw_colored_polygon(court,tone)
		if border:
			draw_polyline(court,coast,3.*k,true)
			draw_line(court[-1],court[0],coast,3.*k,true)
		for path in paths:
			draw_polyline(path,tone,2.*radius,true)
			for p in path:draw_circle(p,radius,tone,true,-1.,true)
			draw_circle(path[0],radius+5.*k,tone,true,-1.,true)
	for i in 9:
		_tree(Vector2(.068+.041*(i%3),.238+i*.016)*size,k*(12.+float((i*13)%10)))
	for i in paths.size():
		var path:=paths[i]
		_approach(i,path,k,true)
		var wall:=(Vector2.DOWN if i==0 else Vector2.RIGHT)*k
		var gate:=path[-1]
		draw_line(gate-11.*wall,gate+11.*wall,Color("112f2d"),7.*k,true)
		draw_line(gate-11.*wall,gate+11.*wall,ROAD,2.*k,true)
		for post in [gate-7.*wall,gate+7.*wall]:
			draw_rect(Rect2(post-Vector2.ONE*3.*k,Vector2.ONE*6.*k),Ink.GOLD)
	_hall(_field_position(Vector2(scout.hall)),k*.67)
	_caption(captions[3],caption_box(3),Ink.GOLD,roundi(22.*k))

func _draw() -> void:
	if scout.is_empty() or size.x<50.:return
	var k:=clampf(minf(size.x/460.,size.y/264.),.82,1.18)
	Ink.wash(self,Rect2(Vector2.ZERO,size),Color("15373a"),RIVER,8.)
	for i in 14:
		var p:=Vector2(size.x*(.63+.075*(i%4)),size.y*(.08+.064*i))
		var length:=30.+float((i*13)%26)
		draw_line(p,Vector2(minf(size.x-13.,p.x+length),p.y),Color("7fc2b637"),1.,true)
	if scout.get("three_roads",false):
		_draw_three_roads(k)
		Ink.outline(self,Rect2(Vector2.ZERO,size),Color("85af9880"),8.,1.)
		return
	var ground:=_trace(SHORE)
	draw_colored_polygon(ground,GROUND)
	draw_polyline(ground,Color("acbf888c"),1.45,true)
	for i in 17:
		_tree(Vector2(.07+.05*(i%5),.12+.039*i)*size,k*(12.+float((i*13)%10)))
	for i in 7:
		_tree(Vector2(.51+.025*(i%3),.21+.062*i)*size,k*(12.+float((i*17)%9)))
	var center:=Vector2(.421,.525)*size
	for i in 3:
		var path:=_trace(ROUTES[i])
		_approach(i,path,k)
	_hall(center,k)
	var title_rect:=caption_box(3)
	Ink.wash(self,title_rect,Color("163630ea"),Color("1a4039ef"))
	_caption(captions[3],title_rect,Ink.GOLD,roundi(22.*k))
	Ink.outline(self,Rect2(Vector2.ZERO,size),Color("85af9880"),8.,1.)
