extends TextureRect
## 战术图只画已建好的战场。地形图例只取静态物件，活动单位仍由 HUD 依照可见性过滤。
## 放在视野蒙版下面，禁止在这层加入英雄、资源或建筑占领信息。

const T = GameMap.T
const INK := [
	Color("295265"), Color("8b9069"), Color("597464"), Color("697d58"),
	Color("78825d"), Color("b69b6e"), Color("3c634b"), Color("997e58"),
	Color("938059"), Color("785744"), Color("9b8569"), Color("b4a37d"),
	Color("939354"), Color("838659"), Color("c09b6c")
]
const ROOFS := {
	"town_house": 1., "hall": 1.36, "zhu_hall": 1.33, "tent": .87, "tower": .84,
	"zhujiazhuang_hall":1.35, "daming_shop_house":1.12, "cuiyun_tower":1.15,
	"kuaihuolin_main_tavern":1.33, "tavern":1.06, "prison_gate":1.36,
	"zhu_gate":1.27, "campaign_mengzhou_east_gate":1.35, "gate":1.03,
}
var _marks: Array[Vector3] = []
var source_size := Vector2i.ZERO

func setup(field, chart: GameMap) -> void:
	name = "TacticalRelief"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	source_size = field.size
	var grid := Image.create(chart.w,chart.h,false,Image.FORMAT_RGB8)
	for y in chart.h:
		for x in chart.w:
			grid.set_pixel(x,y,INK[chart.grid[y*chart.w+x]])
	texture=ImageTexture.create_from_image(grid)
	var heights: PackedFloat32Array=field.heights
	var coast: PackedFloat32Array=field.coast
	var shadows: PackedFloat32Array=field.root_shade
	var tracks: PackedFloat32Array=field.tracks
	var packed:=PackedByteArray()
	packed.resize(heights.size()*4)
	for i in heights.size():
		var k:=4*i
		packed[k]=clampi(roundi(30.6+10.2*heights[i]),0,255)
		packed[k+1]=clampi(roundi(127.5+21.25*coast[i]),0,255)
		packed[k+2]=clampi(roundi(255.*(1.-shadows[i])),0,255)
		packed[k+3]=clampi(roundi(127.5+21.25*tracks[i]),0,255)
	# Cells occupied by a pier/bridge must connect both banks on the map.
	# The water distance also exists *under* the deck, as in the real terrain.
	for i in chart.grid.size():
		if chart.grid[i]!=T.DOCK:continue
		var off:=2*(i%chart.w)+2*int(i/chart.w)*source_size.x
		for dy in 3:
			for dx in 3:
				var a: int = 4*(off+dy*source_size.x+dx)
				packed[a+1]=188
				packed[a+3]=93
	var image:=Image.create_from_data(source_size.x,source_size.y,false,Image.FORMAT_RGBA8,packed)
	var pigment:=ShaderMaterial.new()
	pigment.shader=preload("res://chronicle/interface/relief90.gdshader")
	pigment.set_shader_parameter("span90",Vector2(source_size))
	pigment.set_shader_parameter("relief90",ImageTexture.create_from_image(image))
	pigment.set_shader_parameter("paper90",preload("res://materials/hill_grain.png"))
	material=pigment
	for item:Array in chart.decor:
		if item.size()<3:continue
		var key:=String(item[0])
		if key=="campaign_environment_object" and item.size()>3:key=String(item[3])
		if not ROOFS.has(key):continue
		var pos:Vector2i=item[1]
		if pos.x<0 or pos.y<0 or pos.x>=chart.w or pos.y>=chart.h:continue
		_marks.append(Vector3((pos.x+.5)/chart.w,(pos.y+.5)/chart.h,float(ROOFS[key])))


func draw_landmarks(canvas: Control) -> void:
	var factor:=clampf(canvas.size.x/162.,.811,1.44)
	for item in _marks:
		var p:=Vector2(item.x,item.y)*canvas.size
		var k:=item.z*factor
		roof(canvas,p,k,false)


static func roof(canvas: Control,p: Vector2,k: float,active: bool) -> void:
	# The ridge line is legible at six pixels. The active version is used
	# only *after* the HUD has established that this inn can be seen.
	var w:=3.7*k
	var base:=Color("1d2926")
	var ridge:=Color("fed887") if active else Color("cbab7a")
	var shape:=PackedVector2Array([p+Vector2(-w,.7*k),p+Vector2(-w*.55,-2.33*k),
		p+Vector2(w*.55,-2.33*k),p+Vector2(w,.7*k)])
	canvas.draw_rect(Rect2(p+Vector2(-w*.76,.0),Vector2(w*1.52,k*2.16)),base)
	canvas.draw_colored_polygon(shape,base)
	canvas.draw_line(shape[1],shape[2],ridge,k,true)
	if active:
		canvas.draw_line(p+Vector2(-w*.25,1.1*k),p+Vector2(w*.25,1.1*k),ridge,k*1.25,true)
