extends RefCounted
## 快速访问战场底栏的烘焙材质。所有装饰绘在原 Control 的 draw 上，
## 不增加新的点击层。双倍分辨率切片在拉宽时保留包角与压边。
const PLATE := preload("res://chronicle/cards/atlases/lacquer90.png")
const SEAT := preload("res://chronicle/cards/atlases/lead90.png")
const BUCKLE := preload("res://chronicle/cards/atlases/buckle90.png")
const SILVER := preload("res://chronicle/cards/atlases/silver90.png")
const SASH := preload("res://chronicle/cards/atlases/sash90.png")
const TILE := preload("res://chronicle/cards/atlases/tile90.png")
static var _portrait: ShaderMaterial
static var bands: Array[StyleBoxTexture] = []


static func _box(texture: Texture2D, m: float) -> StyleBoxTexture:
	var b := StyleBoxTexture.new()
	b.texture=texture
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		b.set_texture_margin(side,m)
	return b


static func band() -> StyleBoxTexture:
	var b:=_box(SASH,11.)
	b.set_content_margin_all(.0)
	return b


static func tile(button: Button, gate := false) -> void:
	for pair in [["normal",Color.WHITE],["hover",Color(1.35,1.33,1.24)],["pressed",Color(.849,.83,.836)],["disabled",Color(.524,.556,.558,.88)]]:
		var b:=_box(TILE,7.)
		b.modulate_color=pair[1]*Color(.737,.744,.787) if gate else pair[1]
		b.content_margin_left=3. if gate else 12.
		b.content_margin_right=b.content_margin_left
		b.content_margin_top=3. if gate else 5.
		b.content_margin_bottom=b.content_margin_top
		button.add_theme_stylebox_override(pair[0],b)
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND


static func plate(canvas: CanvasItem, bounds: Rect2, fine:=false) -> void:
	if not bounds.has_area():return
	if bands.is_empty():
		bands=[_box(PLATE,71.),_box(SEAT,28.)]
	var panel:=Rect2(bounds.position.round(),bounds.size.round())
	if minf(panel.size.x,panel.size.y)<72.:fine=true
	UITheme.surface(canvas,panel.grow(-1.3),Color("050e1095"),7 if fine else 14,5)
	canvas.draw_set_transform(panel.position,.0,Vector2(.5,.5))
	canvas.draw_style_box(bands[1 if fine else 0],Rect2(Vector2.ZERO,panel.size*2.))
	canvas.draw_set_transform(Vector2.ZERO,.0,Vector2.ONE)


static func portrait(canvas:CanvasItem) -> void:
	if not _portrait:
		_portrait=ShaderMaterial.new()
		_portrait.shader=preload("res://chronicle/interface/portrait90.gdshader")
	canvas.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.material=_portrait


static func rim(canvas:CanvasItem,mid:Vector2,r:float,bright:=true,tint:=Color.WHITE)->void:
	var size:=Vector2(r,r)
	canvas.draw_texture_rect(BUCKLE if bright else SILVER,Rect2(mid-size,size*2.),false,tint)


static func rule(canvas: CanvasItem, x: float, upper: float, lower: float) -> void:
	var a := Vector2(roundf(x),ceilf(upper))
	var b := Vector2(roundf(x),floorf(lower))
	if b.y-a.y<11.:return
	canvas.draw_line(a,b,Color("010807be"),1.)
	canvas.draw_line(a+Vector2.RIGHT,b+Vector2.RIGHT,Color("a8a58951"),1.)
	for sign_y:float in [-1.,1.]:
		var p:=a if sign_y<0 else b
		var tip:=p-Vector2(0,4.*sign_y)
		canvas.draw_line(tip+Vector2(-2,0),p,Color("a7926c8e"),.96,true)
		canvas.draw_line(tip+Vector2(2,0),p,Color("a7926c8e"),.96,true)


static func health(canvas:CanvasItem, bounds:Rect2, fraction:float)->void:
	var value:=clampf(fraction,.0,1.)
	var body:=Rect2(bounds.position.round(),bounds.size.round())
	if body.size.x<=6.:return
	canvas.draw_rect(body.grow(1.),Color("040809"))
	canvas.draw_rect(body, Color("324140"))
	canvas.draw_rect(Rect2(body.position,Vector2(body.size.x,1.)),Color("182220"))
	if value>.0:
		var strength:=clampf(roundf(body.size.x*value),2.,body.size.x)
		var bar:=Rect2(body.position,Vector2(strength,body.size.y))
		var color:=UITheme.health_color(value)
		canvas.draw_rect(bar,color.darkened(.158))
		canvas.draw_rect(Rect2(bar.position+Vector2(0,1.),Vector2(strength,body.size.y-2.)),color)
		canvas.draw_rect(Rect2(bar.position,Vector2(strength,1.)),color.lightened(.471))
		if value<.993:
			canvas.draw_rect(Rect2(bar.end-Vector2(1.,body.size.y),Vector2(1.,body.size.y)),color.lightened(.63))
	# 小格沿外缘，保留暗部总长度，不能把细血量截掉。
	for side in [body.position.x,body.end.x]:
		var pos:=Vector2(side-.5,body.position.y-1.)
		canvas.draw_rect(Rect2(pos, Vector2(1.,body.size.y+2.)),Color("95825b"))


const FIELD := preload("res://chronicle/interface/ordermarks90.svg")
const INLAY := preload("res://chronicle/cards/atlases/inlay90.png")
const PROFILES := {"move":0,"amove":1,"stop":2,"hold":3,"patrol":4,"follow":5}
static var key_skin:StyleBoxTexture


static func keycap(canvas: CanvasItem, bounds: Rect2, accent: Color, lit: bool, over: bool, held: bool) -> void:
	if not key_skin:key_skin=_box(INLAY,13.)
	var panel:=Rect2(bounds.position.round(),bounds.size.round())
	canvas.draw_set_transform(panel.position,.0,Vector2(.5,.5))
	canvas.draw_style_box(key_skin,Rect2(Vector2.ZERO,panel.size*2.))
	canvas.draw_set_transform(Vector2.ZERO,.0,Vector2.ONE)
	if held or lit or over:
		var base:=Color("01050869") if held else Color(accent,.148 if lit else .091)
		var edge:=Color(accent,.894 if lit else .567)
		UITheme.surface(canvas,panel.grow(-1.),base,4,0,edge)
		if lit:
			var x:=bounds.size.x*.5
			canvas.draw_line(Vector2(x-7.,bounds.end.y-2.),Vector2(x+7.,bounds.end.y-2.),accent,1.46,true)


static func stamp(canvas:CanvasItem, action:String, point: Vector2, r:float, highlight:bool) -> void:
	var x:float=FIELD.get_width()/6.
	var source:=Rect2(PROFILES[action]*x,.0,x,x)
	var side:=roundf(r*2.68)
	var dest:=Rect2((point-Vector2.ONE*side*.5).round(),Vector2.ONE*side)
	canvas.draw_texture_rect_region(FIELD,dest,source,Color(1.33,1.22,1.16) if highlight else Color.WHITE)
