extends RefCounted
## 两行三列的行装画册。整备、战斗栏与查阅使用相同的取样区域和小尺寸描边。
const ATLAS=preload("res://assets/ui/trials_gear.png")
const Ink=preload("res://ui/ink.gd")
const IDS:=["axe","hammer","heart","bracer","mail","boots"]

static func icon(c:CanvasItem,id:String,r:Rect2,tint:=Color.WHITE)->void:
	var index:=IDS.find(id)
	if index<0:return
	var side:=ATLAS.get_height()/2
	var src:=Rect2(index%3*side,index/3*side,side,side).grow(-5.)
	var bevel:=clampf(r.size.y*.076,3.,10.)
	var pp:=Ink._cut(r.grow(-1.),bevel)
	var uv:=PackedVector2Array()
	var colors:=PackedColorArray()
	for p in pp:
		uv.append((src.position+((p-r.position)/r.size)*src.size)/ATLAS.get_size())
		colors.append(tint)
	c.draw_colored_polygon(Ink._cut(r,bevel),Color("453022")*tint)
	c.draw_polygon(pp,colors,uv,ATLAS)
	Ink.outline(c,r.grow(-1.),Color("c5a167")*tint,bevel,1.1)
	if r.size.x>80.:
		Ink.outline(c,r.grow(-4.),Color("e4c58c99")*tint,bevel-1.)
		for j in 4:
			var off:=Vector2(1. if j&1 else -1.,1. if j&2 else -1.)
			var q:=r.get_center()+off*(r.size*.5-Vector2.ONE*9.)
			Ink.diamond(c,q,2.25,Color("ebc987")*tint)
