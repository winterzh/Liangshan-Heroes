extends RefCounted
## 两行三列的行装画册。整备、战斗栏与查阅使用相同的取样区域和小尺寸描边。
const ATLAS=preload("res://assets/ui/trials_gear.png")
const HOURGLASS=preload("res://assets/ui/trials_hourglass.png")
const REMEDIES=preload("res://assets/ui/trials_recovery.png")
const SUPPLIES=preload("res://assets/ui/trials_provisions.png")
const SUPPLY_IDS:=["blood_orb","salve","provisions","drums"]
const SIGNS:=["sabre","jade","pearl","gift"]
const Ink=preload("res://ui/ink.gd")
const IDS:=["axe","hammer","heart","bracer","mail","boots"]

static func medallion(id:String)->AtlasTexture:
	var tex:=AtlasTexture.new()
	tex.atlas=REMEDIES if id=="gift" else SUPPLIES
	var index:=3 if id=="gift" else SUPPLY_IDS.find(id)
	var cell:=tex.atlas.get_size()*.5
	tex.region=Rect2(Vector2(index%2,index/2)*cell,cell).grow(-6.)
	return tex

static func icon(c:CanvasItem,id:String,r:Rect2,tint:=Color.WHITE)->void:
	var companion:=id in SIGNS
	var atlas:Texture2D=REMEDIES if companion else ATLAS
	var cols:=2 if companion else 3
	var index:=SIGNS.find(id) if companion else IDS.find(id)
	if index<0 and id!="hourglass":return
	var side:=atlas.get_height()/2
	var src:=Rect2(index%cols*side,index/cols*side,side,side).grow(-5.)
	if id=="hourglass":
		atlas=HOURGLASS
		src=Rect2(Vector2.ZERO,atlas.get_size())
	var bevel:=clampf(r.size.y*.076,3.,10.)
	var pp:=Ink._cut(r.grow(-1.),bevel)
	var uv:=PackedVector2Array()
	var colors:=PackedColorArray()
	for p in pp:
		uv.append((src.position+((p-r.position)/r.size)*src.size)/atlas.get_size())
		colors.append(tint)
	c.draw_colored_polygon(Ink._cut(r,bevel),Color("453022")*tint)
	c.draw_polygon(pp,colors,uv,atlas)
	Ink.outline(c,r.grow(-1.),Color("c5a167")*tint,bevel,1.1)
	if r.size.x>80.:
		Ink.outline(c,r.grow(-4.),Color("e4c58c99")*tint,bevel-1.)
		for j in 4:
			var off:=Vector2(1. if j&1 else -1.,1. if j&2 else -1.)
			var q:=r.get_center()+off*(r.size*.5-Vector2.ONE*9.)
			Ink.diamond(c,q,2.25,Color("ebc987")*tint)
