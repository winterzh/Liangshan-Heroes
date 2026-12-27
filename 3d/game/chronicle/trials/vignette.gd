extends RefCounted
## 从选将卷首到沿途战报，共用同一盏船灯。
static func boat(body:CanvasItem,p:Vector2,k:float,ink:Color)->void:
	body.draw_set_transform(p,0.,Vector2.ONE*k)
	var bamboo:=Color("cdb17c")
	body.draw_colored_polygon(PackedVector2Array([Vector2(-68,-15),Vector2(-34,-8),Vector2(30,-7),Vector2(73,-17),Vector2(52,0),Vector2(-52,0)]),ink)
	body.draw_line(Vector2(10,-8),Vector2(10,-81),ink,2.5,true)
	body.draw_colored_polygon(PackedVector2Array([Vector2(9,-81),Vector2(-8,-81),Vector2(-27,-76),Vector2(-11,-77),Vector2(9,-73)]),Color("bc4428"))
	var sail:=PackedVector2Array([Vector2(11,-74),Vector2(34,-61),Vector2(47,-37),Vector2(49,-19),Vector2(11,-12)])
	body.draw_colored_polygon(sail,ink)
	body.draw_polyline(sail,bamboo,1.1,true)
	for j in 5:
		var v:=Vector2(34+minf(15.,6.*j),-61+10.5*j)
		body.draw_line(Vector2(11,-69.+j*13.5),v,Color("dcb6758a"),1.3,true)
	body.draw_line(Vector2(10,-70),Vector2(-49,-10),ink,1.4,true)
	body.draw_rect(Rect2(-44,-26,41,19),ink)
	body.draw_polyline(PackedVector2Array([Vector2(-52,-22),Vector2(-41,-29),Vector2(-7,-29),Vector2(2,-22)]),ink,4.,true)
	for x in [-39,-29,-19]:
		body.draw_rect(Rect2(x,-23,6,8),Color("d99249"))
	for x in [-52,57]:
		body.draw_line(Vector2(x,-28),Vector2(x,-10),ink,1.8,true)
		for radius in [14.,9.,6.]:
			body.draw_circle(Vector2(x,-24),radius,Color("f5913e35"),true,-1.,true)
		body.draw_circle(Vector2(x,-24),3.8,Color("ffd18a"),true,-1.,true)
		for i in 4:
			body.draw_line(Vector2(x-6,3+i*4),Vector2(x+9-i*3,3+i*4),Color("f8bd6f89"),1.3,true)
	body.draw_line(Vector2(-53,-5),Vector2(50,-5),Color("ab8055"),1.2,true)
	body.draw_line(Vector2(-68,1),Vector2(76,1),Color("0d292b"),2.,true)
	body.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
