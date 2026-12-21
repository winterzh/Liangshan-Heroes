extends RefCounted
## 仅在画布上标识景物。宽深取自场景目录，不改变阻挡、船道或资源范围。
const Scenery=preload("res://chronicle/scenarios/scenery80.gd")
const Ink=preload("res://ui/ink.gd")
const DARK:=Color("0e2326")
const GOLD:=Color("ffdf96")
const GHOST:=Color("a2ffdb")
var icons:Dictionary={}
var _labels:Dictionary={}


func begin()->void:
	_labels.clear()


static func colour(group:String)->Color:
	match group:
		"林木","草木","湿地":return Color("b7dc88")
		"山石":return Color("bed0db")
		"水运":return Color("8bd9eb")
		"军备","城防":return Color("ffa889")
		"民居","市肆","工料":return Color("f4cf96")
		"庙堂":return Color("e7bfdc")
	return GOLD


func _icon(key:String)->Dictionary:
	if not icons.has(key):
		var row:=Scenery.entry(key)
		var sprite:=Art.lookup("terrain",key)
		if not sprite:sprite=Art.lookup("buildings",key)
		icons[key]={"short":row.get("short",key.left(2)),"tint":colour(row.get("group","")),"sprite":sprite}
	return icons[key]


func _extent(chart,p:Vector2,key:String,raw:float,angle:float,colour_tint:Color)->void:
	var layer:Control=chart.overlay
	var half:Vector2=Scenery.footprint(key,raw,.0)*chart.pixels*.5
	if half.x<.01 or half.y<.01:return
	# 放置原点可能是树干、门槛或码头根部，框体偏移不改变可选取的中心格。
	p+=Scenery.offset(key,raw,angle)*chart.pixels
	var yaw:=-deg_to_rad(maxf(0.,angle))
	var u:=Vector2.RIGHT.rotated(yaw)*half.x
	var v:=Vector2.DOWN.rotated(yaw)*half.y
	var points:=PackedVector2Array([p-u-v,p+u-v,p+u+v,p-u+v])
	layer.draw_colored_polygon(points,Color(colour_tint,.115))
	for i in 4:
		var a:=points[i]
		var b:=points[(i+1)%4]
		layer.draw_line(a,b,Color(DARK,.82),3.,true)
		if angle<.0:layer.draw_dashed_line(a,b,colour_tint,1.45,5.)
		else:layer.draw_line(a,b,colour_tint,1.45,true)


func _direction(layer:Control,p:Vector2,angle:float,radius:float,emphasis:bool,ink:Color)->void:
	# 地图下方是世界 +Z。Godot 绕 +Y 旋转 90° 后朝右。
	var axis:=Vector2.DOWN.rotated(-deg_to_rad(angle))
	var side:=axis.orthogonal()
	var height:=6. if emphasis else 3.6
	var root:=p+axis*(radius+.6)
	var tip:=root+axis*height*1.85
	var tail:=tip-axis*height
	for i in 2:
		var tone:=DARK if i==0 else ink
		var width:=(4.7 if i==0 else 2.1) if emphasis else (3.4 if i==0 else 1.55)
		layer.draw_line(root,tip,tone,width,true)
		layer.draw_polyline(PackedVector2Array([tail-side*height*.76,tip,tail+side*height*.76]),tone,width,true)


func _room(chart,p:Vector2,below:float,caption:String)->bool:
	# 让疏处的小字在中等缩放下就能读到，密集城镇只保留符号和焦点标签。
	var width:=12.*caption.length()+12.
	var rect:=Rect2(clampf(p.x-width*.5,1.,chart.size.x-width-2.),below,width,18.)
	if not Rect2(Vector2.ZERO,chart.size).encloses(rect):return false
	var cell:Vector2i=chart.cell(p)
	if chart._stacks.get(cell,[]).size()>1:return false
	var pad:=minf(20.,chart.pixels*.43)
	var a:Vector2i=chart.cell(rect.position-Vector2.ONE*pad)
	var b:Vector2i=chart.cell(rect.end+Vector2.ONE*pad)
	for y in range(a.y,b.y+1):
		for x in range(a.x,b.x+1):
			var spot:=Vector2i(x,y)
			if _labels.has(spot) or (spot!=cell and chart._stacks.has(spot)):return false
	a=chart.cell(rect.position)
	b=chart.cell(rect.end)
	for y in range(a.y,b.y+1):
		for x in range(a.x,b.x+1):_labels[Vector2i(x,y)]=true
	return true


func mark(chart,p:Vector2,key:String,raw:float,angle:float,active:=false,ghost:=false,inscription:="")->void:
	var layer:Control=chart.overlay
	var cell:float=chart.pixels
	var badge:=_icon(key)
	var ink:Color=GHOST if ghost else (GOLD if active else badge.tint)
	var tint:=Color(ink,.88) if ghost else ink
	var radius:=clampf(cell*raw/Scenery.STANDARD*.55,3.,23.)
	var emphasis:=active or ghost
	if emphasis:_extent(chart,p,key,raw,angle,ink)
	if badge.sprite:
		var box:=Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2.)
		layer.draw_texture_rect(badge.sprite,box,false,Color(1.,1.,1.,.6 if ghost else 1.))
	else:
		Ink.diamond(layer,p,radius+1.1,DARK)
		Ink.diamond(layer,p,radius-.5,tint)
		if radius>=7. and chart.show_names:
			Ink.type_in(layer,str(badge.short).left(1),Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2.),clampi(int(radius*1.19),9,17),DARK)
	if angle>=.0 and (cell>=11. or emphasis):_direction(layer,p,angle,radius,emphasis,tint)
	if not emphasis and (not chart.show_names or cell<14.):return
	var caption:String=badge.short if inscription.is_empty() else inscription
	if emphasis:caption+="  ·  "+(String.num(angle,2)+"°" if angle>=.0 else chart.tr_auto)
	var below:=p.y+radius+3.
	if angle>=.0 and cos(deg_to_rad(angle))>.27:below+=13. if emphasis else 7.
	if below+20.>chart.size.y:below=p.y-radius-24.
	if not emphasis and not _room(chart,p,below,caption):return
	chart._tag(caption,Vector2(p.x,below),ink,Color("0a2224eb"),13 if emphasis else 12,176. if not inscription.is_empty() else 136.)
