extends RefCounted
## 指令、科技与说明框共用图集。训练、兵种、具体建筑仍然显示原有肖像或实物。
const SHEET := preload("res://chronicle/cards/atlases/commands90.png")
const SLOTS := {
	"garrison":0, "eject":1, "repair":2, "trade":3, "tech_weapon":4,
	"tech_armor":5, "tech_gather":6, "tech_age2":7, "tech_age3":8,
	"saber":9, "bow":10, "train_page":11, "build":12, "trap":13, "tower":14, "shield":15,
}
static var _crops := {}


static func crop(motif:String)->AtlasTexture:
	if not SLOTS.has(motif):
		return null
	var index:int=SLOTS[motif]
	if not _crops.has(index):
		var art:=AtlasTexture.new()
		art.atlas=SHEET
		var cell:=SHEET.get_size()*.25
		art.region=Rect2(Vector2(index%4,index>>2)*cell,cell).grow(-.033*cell.x)
		art.filter_clip=true
		_crops[index]=art
	return _crops[index]


static func icon(spec:Dictionary)->AtlasTexture:
	var kind:=String(spec.get("kind",""))
	match kind:
		"cat":return crop(String(spec.get("cat","build")))
		"research":
			var key:=String(spec.get("key",""))
			return crop(key if SLOTS.has(key) else "train_page")
		"weapon":return crop("saber" if spec.get("melee",false) else "bow")
		"trade","train_page","eject","garrison","repair":return crop(kind)
	return null


static func active(spec:Dictionary,battle)->bool:
	if not is_instance_valid(battle):
		return false
	match spec.get("kind",""):
		"garrison":return battle._garrison_armed
		"repair":return battle._repair_armed
	return false


static func surround(canvas:Control,area:Rect2,enabled:bool,armed:bool,deal:String)->void:
	var c:=area.get_center()
	var r:=area.size.x*.5
	var ink:=Color("a69974") if enabled else Color("6c6857")
	var rim:=Color("ede0b4") if enabled else Color("948970")
	if armed:
		ink=Color("74d9be")
		rim=Color("ceffdf")
	canvas.draw_arc(c,r-.88,.0,TAU,52,Color("171e20eb"),2.27,true)
	canvas.draw_arc(c,r-.44,.0,TAU,52,ink,1.03,true)
	canvas.draw_arc(c,r-.5,-2.97,-1.06,24,rim,1.05,true)
	if armed:
		for j in 4:
			var a:=PI*(.25+.5*j)
			canvas.draw_arc(c,r+1.69,a-.311,a+.311,12,rim,1.62,true)
	if deal.is_empty():
		return
	# 圆钱图上补一枚收支箭头，颜色弱时也能按箭头的方向辨别。
	var sign_y:=-1. if deal=="wood" else 1.
	var mark:=c+Vector2(1.,.797)*r*.693
	var tone:=Color("fee19a") if sign_y<0 else Color("a1e4cf")
	canvas.draw_circle(mark,8.1,Color("101e21"),true,-1.,true)
	canvas.draw_arc(mark,7.8,0.,TAU,32,ink,1.,true)
	canvas.draw_line(mark-Vector2(0.,4.*sign_y),mark+Vector2(0.,3.7*sign_y),tone,2.,true)
	for side in [-1,1]:
		canvas.draw_line(mark+Vector2(side*3.9,-.68*sign_y),mark+Vector2(0.,3.9*sign_y),tone,1.96,true)
