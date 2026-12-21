extends RefCounted
const Map=preload("res://maps/liangshan.gd")
const State=preload("res://scripts/logic/battle_state.gd")
const Cam=preload("res://scripts/command_camera.gd")
const Ink=preload("res://ui/ink.gd")
const S:=Map.SIDE
var hud:Control
var camera:Cam
var b:State
var rect:Rect2
var texture:ImageTexture
var pigment:Image
var paper:Image
var seen:=PackedByteArray()

func setup(owner:Control,sim:State,cam:Cam) -> void:
	hud=owner
	b=sim
	camera=cam
	var land:=sim.terrain
	pigment=Image.create(S,S,false,Image.FORMAT_RGB8)
	for z in S:
		for x in S:
			var k:=z*Map.STRIDE+x
			var h:=land.surface[k]
			var shade:=clampf((land.surface[k+1]-h)*-.64+(land.surface[k+Map.STRIDE]-h)*-.45,-.32,.23)
			var color:=Color("899568").lerp(Color("dbc693"),minf(1.,h/16.))
			if h<-.01:
				color=Color("508f95").lerp(Color("235161"),minf(1.,-h/2.))
			elif land.roads[k]<.04:
				color=Color("cfb183")
			else:
				color=color.lightened(shade) if shade>0 else color.darkened(-shade)
			pigment.set_pixel(x,z,color)
	for wall in Map.WALLS+[Map.BRIDGE,Map.JETTY]:
		pigment.fill_rect(Rect2i(wall.position*2,wall.size*2),Color("c4b58e"))
	for house in Map.ROOMS:
		var r:Rect2i=house[0]
		pigment.fill_rect(Rect2i(r.position*2,r.size*2),Color("60554a"))
	seen.resize(S*S)
	paper=Image.create(S,S,false,Image.FORMAT_RGB8)
	texture=ImageTexture.create_from_image(paper)
	update_sight()

func update_sight() -> void:
	if seen==b.sight.data:
		return
	var values:=b.sight.data
	for i in values.size():
		if seen[i]==values[i]:
			continue
		var x:=i%S
		var y:=floori(float(i)/S)
		var c:=pigment.get_pixel(x,y)
		paper.set_pixel(x,y,Color("0a2225").lerp(c,.21 if values[i]==32 else values[i]/255.))
	texture.update(paper)
	seen=values.duplicate()

func point_at(screen:Vector2) -> Vector2:
	return Map.bound((screen-rect.position)/rect.size*Map.EDGE)

func at(world:Vector2) -> Vector2:
	return rect.position+world/Map.EDGE*rect.size

func _edge(a:Vector2,c:Vector2) -> void:
	var d:=c-a
	var low:=0.
	var high:=1.
	for axis in 2:
		if absf(d[axis])<.00001:
			if a[axis]<rect.position[axis] or a[axis]>rect.end[axis]:
				return
		else:
			var enter:float=(rect.position[axis]-a[axis])/d[axis]
			var leave:float=(rect.end[axis]-a[axis])/d[axis]
			low=maxf(low,minf(enter,leave))
			high=minf(high,maxf(enter,leave))
	if high>low:
		hud.draw_line(a+d*low,a+d*high,Color("fffaebdb"),1.5,true)

func draw(area:Rect2,mission:bool) -> void:
	rect=area
	var r:=rect.grow(6.)
	hud.card(r)
	hud.draw_texture_rect(texture,rect,false)
	hud.draw_rect(rect,Color("bcaa80"),false,1.)
	hud.spot("map",rect,"左键移镜头   右键行军")
	for u in b.units:
		if not u.active() or u.side and not b.sight.visible(u.pos):
			continue
		var p:=at(u.pos)
		var rad:=3. if u.hero or u.ship else (5. if u.building else 1.95)
		var tint:=Color("f85732") if u.side else (Color("ffd684") if u.hero else Color("72efde"))
		if u.uid in b.selected_ids:
			hud.draw_circle(p,rad+2.,Color.WHITE,false,1.5,true)
		hud.draw_rect(Rect2(p-Vector2.ONE*(rad+1.),Vector2.ONE*(2.*rad+2.)),Color("152a21"))
		hud.draw_rect(Rect2(p-Vector2.ONE*rad,Vector2.ONE*rad*2.),tint)
	if mission:
		var pos:=at(b.mission.spot(b))
		hud.diamond(pos,6.,Color("f8cf5c"),false)
		hud.draw_circle(pos,9.+sin(b.tick*.12)*1.7,Color("ffeda6"),false,1.35,true)
	var v:=hud.size
	var corners:=PackedVector2Array()
	for p in [Vector2.ZERO,Vector2(v.x,0),v,Vector2(0,v.y)]:
		var aim:=camera.pick(p,false)
		if aim==Cam.INVALID:
			var ray:=camera.project_ray_normal(p)
			aim=Vector2(camera.position.x+ray.x*174.,camera.position.z+ray.z*174.)*Map.SCALE
		corners.append(at(aim))
	for j in 4:
		_edge(corners[j],corners[(j+1)%4])
	var north:=rect.position+Vector2(13.,14.)
	hud.draw_circle(north,10.,Color("112e31b5"))
	hud.caption("北",Rect2(north-Vector2(10,10),Vector2(20,20)),13,Ink.GOLD,2)
