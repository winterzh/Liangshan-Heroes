extends RefCounted
## 八幕舆图，画幅 1420 × 325。这里的山水只标识章回次序。
const Ink = preload("res://ui/ink.gd")

static func paint(item: CanvasItem, rect: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2061
	Ink.wash(item,rect,Color("fff2db"),Color("e4d2ad"),7.)
	var surface := PackedVector2Array()
	var colors := PackedColorArray()
	for point in Ink._cut(rect,7.):
		surface.append(point)
		colors.append(Color("f9efd7ca").lerp(Color("ede0bfca"),(point.y-rect.position.y)/rect.size.y))
	item.draw_polygon(surface,colors)
	item.draw_set_transform(rect.position)
	item.draw_circle(Vector2(604,82),50.,Color("c555354c"),true,-1.,true)
	for i in 3:
		var ridges := PackedVector2Array()
		var shades := PackedColorArray()
		var base := 197.+i*29
		var colour := [Color("67847959"),Color("4d78684a"),Color("254c4e44")][i] as Color
		var noise := 0.
		for n in 469:
			var x := 8.+3.*n
			var h := 21.+absf(39.*sin(.009*x+1.62*i)+39.*sin(.021*x+i*.895)+19.*sin(.036*x-2.*i))
			h*=.9-.135*i+.33*sin(x*.014-i)
			h+=22.*sin(x*.047+1.2*i)*sin(x*.133-i)*.45+6.*sin(.072*x)
			noise = noise*.66+rng.randf_range(-3.5,3.5)
			h = maxf(4.,h+noise)
			ridges.append(Vector2(x,base-h))
			shades.append(Color(colour,clampf(h*.0031,.035,.33)))
		for n in range(468,-1,-1):
			ridges.append(Vector2(8.+3.*n,base+3.+2.*sin(n*.11)))
			shades.append(Color(colour,.0))
		item.draw_polygon(ridges,shades)
		item.draw_polyline(ridges.slice(0,469),Color(colour,.11),1.2,true)
	for i in 52:
		var width := rng.randf_range(14.,151.)
		var x := rng.randf_range(23.,1398.-width)
		var y := rng.randf_range(204.,294.)
		item.draw_line(Vector2(x,y),Vector2(x+width,y+rng.randf_range(-1.,1.)),Color("58857521"),rng.randf_range(.7,2.),true)
	for v in [Vector2(554,60),Vector2(537,76),Vector2(586,52),Vector2(510,80),Vector2(524,54)]:
		var span := rng.randf_range(5.,10.)
		item.draw_polyline(PackedVector2Array([v+Vector2(-span,-2),v+Vector2(-3,-1),v+Vector2(0,2),v+Vector2(5,-3),v+Vector2(span,-4)]),Color("274a447e"),1.4,true)
	_tower(item,Vector2(1242,136),.77)
	_tower(item,Vector2(117,209),.58)
	_sail(item,Vector2(1085,277),.77)
	_sail(item,Vector2(1145,250),.57)
	_sail(item,Vector2(822,243),.49)
	item.draw_set_transform(Vector2.ZERO)
	Ink.outline(item,rect,Ink.BRASS,7.)
	Ink.outline(item,rect.grow(-4.),Color("ab884f87"),5.)

static func _tower(item: CanvasItem, origin: Vector2, size: float) -> void:
	var tint := Color("20433778")
	var shadow := Color("1c343660")
	for j in 4:
		var center := origin-Vector2(0,(13.+j*15.)*size)
		var width := (26.-j*4.)*size
		item.draw_rect(Rect2(center+Vector2(-width*.6,0),Vector2(width*1.2,13.*size)),tint)
		for i in range(-1,2):
			item.draw_rect(Rect2(center+Vector2(i*width*.3-1.2,3.*size),Vector2(2.5,8.*size)),Color("f8e7c882"))
		item.draw_colored_polygon(PackedVector2Array([
			center+Vector2(-width,-4),center+Vector2(-width*.5,-5),center+Vector2(0,-14.*size),
			center+Vector2(width*.5,-5),center+Vector2(width,-4),center+Vector2(width*.76,1),center+Vector2(-width*.76,1)
		]),shadow)
	item.draw_line(origin-Vector2(0,65.*size),origin-Vector2(0,85.*size),shadow,1.6,true)
	for i in range(4):
		item.draw_line(origin-Vector2(32.,-2.-i*2.),origin+Vector2(28.,2.+i*2.),Color(shadow,.18-i*.035),1.5,true)

static func _sail(item: CanvasItem, origin: Vector2, size: float) -> void:
	var ink := Color("3657499c")
	var boat := PackedVector2Array()
	for p in [Vector2(-29,-8),Vector2(-12,-4),Vector2(26,-4),Vector2(32,-9),Vector2(25,0),Vector2(-21,0)]:
		boat.append(origin+size*p)
	item.draw_colored_polygon(boat,ink)
	item.draw_line(origin-Vector2(0,4),origin-Vector2(0,54)*size,ink,1.1,true)
	item.draw_colored_polygon(PackedVector2Array([origin+Vector2(2,-49)*size,origin+Vector2(19,-27)*size,
		origin+Vector2(22,-10)*size,origin+Vector2(2,-10)*size]),Color("b25d3c68"))
	for i in 4:
		var width := (35.-i*6.)*size
		var center := origin+Vector2(i*.4,i*2.+2.)
		item.draw_line(center-Vector2(width,0),center+Vector2(width,0),Color(ink,.25-i*.04),1.1,true)
