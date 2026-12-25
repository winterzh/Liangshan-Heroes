extends PanelContainer
## 状态签只占一列图、一列字。普通技能说明继续沿用原来的标题行。
## 画面在左侧提亮，右侧留暗底，避免鲜艳底图影响数值辨认。

const Tally:=preload("res://chronicle/interface/tally90.gd")

var row:=HBoxContainer.new()
var _header:HBoxContainer
var _normal:StyleBoxFlat
var _ink:StyleBoxFlat
var _accent:=Color("85dfb3")
var _opened:=false
var _space:=0.


func arrange(book:VBoxContainer,header:HBoxContainer,style:StyleBoxFlat)->void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_normal=style
	_normal.bg_color=Color("09181ce6")
	_normal.border_color=Color.TRANSPARENT
	_normal.set_corner_radius_all(12)
	_normal.shadow_size=0
	_header=header
	_ink=style.duplicate()
	_ink.bg_color=Color("0c2123fb")
	_ink.border_color=Color.TRANSPARENT
	_ink.set_border_width_all(1)
	_ink.set_corner_radius_all(13)
	_ink.shadow_color=Color("00080aaa")
	_ink.shadow_size=0
	_ink.shadow_offset=Vector2(0.,2.)
	_ink.content_margin_left=11.
	_ink.content_margin_right=14.
	_ink.content_margin_top=10.
	_ink.content_margin_bottom=10.
	row.add_theme_constant_override("separation",13)
	row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(row)
	row.add_child(book)


func format_as_status(active:bool,icon:Control,touch:bool,accent:Color)->void:
	if not active and not _opened:
		return
	if _opened!=active:
		var host:HBoxContainer=row if active else _header
		icon.reparent(host,false)
		host.move_child(icon,0)
		icon.size_flags_vertical=Control.SIZE_SHRINK_CENTER if active else Control.SIZE_FILL
		_opened=active
		add_theme_stylebox_override("panel",_ink if active else _normal)
		queue_redraw()
	var side:=68. if touch else 55.
	icon.custom_minimum_size=Vector2.ONE*(side if active else 34.)
	if active and (side!=_space or _accent!=accent):
		_space=side
		_accent=accent
		queue_redraw()


func _draw()->void:
	Tally.plate(self,Rect2(Vector2.ZERO,size),true)
	if not _opened:return
	var end:=minf(_space+88.,size.x-4.)
	var a:=Color(_accent,.137)
	var b:=Color(_accent,.0)
	draw_polygon(PackedVector2Array([Vector2(6.,6.),Vector2(end,6.),Vector2(end,size.y-6.),Vector2(6.,size.y-6.)]),
		PackedColorArray([a,b,b,Color(a,.023)]))
	var x:=17.+_space
	var midway:=size.y*.5
	var top:=Vector2(x,11.)
	var bottom:=Vector2(x,size.y-11.)
	draw_line(top,bottom,Color("b4b99647"),1.,true)
	draw_colored_polygon(PackedVector2Array([Vector2(x,midway-3.6),Vector2(x+2.16,midway),
		Vector2(x,midway+3.6),Vector2(x-2.16,midway)]),Color("d3b479"))
