@tool
extends "res://chronicle/ensemble/carve91.gd"
## 近景二次塑形，沿用基础雕刻的骨位、切线、视线及眶缘界限。
## 笔触均在上次塑形后的坐标中定义，不用投影图片调整脸型。
const NAMES:=["hu_sanniang","yan_qing","zhang_qing","hua_rong","dai_zong","shi_jin"]
# 唇高，颏底，颏前后，下颌半宽，颌角高度，苹果肌，鼻背前后，鼻尖高度，
# 鼻梁侧偏，嘴角宽度、水平、偏斜，左右眉内端抬高，外端抬高。
const VOLITION:={
	"yan_qing":[1598.,1562.,-2.87,-3.94,2.68,1.71,2.41,.34,.81,-1.16,2.04,1.47,2.28,-1.92,2.16],
	"zhang_qing":[1599.,1556.,-1.37,1.68,.89,-2.77,-1.77,-3.43,-1.09,1.63,-1.38,.41,-.86,1.04,-.8],
	"hua_rong":[1603.,1560.,-.63,-1.91,1.61,-2.66,1.34,-2.23,.73,-1.31,1.42,-.94,.53,-.86,1.68],
	"dai_zong":[1605.,1560.,-.74,-3.15,1.1,-2.01,1.94,-1.43,-1.67,.61,-1.39,-.54,2.31,1.74,-3.22],
	"shi_jin":[1598.,1557.,-2.28,-1.87,3.24,1.16,.96,-3.74,1.89,-.97,1.17,-1.32,-.71,2.05,1.02],
}


func _prepare(id:String):
	label=Ledger.owner(id)
	style=Ledger.FACE[label]
	for i in COUNT:bands.append([])
	match label:
		"hu_sanniang":_rider()
		_:_expression(VOLITION[label])


func _expression(v:Array):
	var height:float=style[0]
	var lip:float=v[0]
	var chin:float=v[1]
	var nose:float=style[1]
	_paint(Vector3(.0,chin+7.,58.),Vector3(42.,34.,59.),Vector3(v[8]*.36,-1.32,v[2]))
	_paint(Vector3(.0,lip-11.6,90.),Vector3(29.,9.,33.),Vector3(.16,.23,-.91))
	_paint(Vector3(.0,lip+1.2,92.),Vector3(31.,14.,31.),Vector3(.08,.49,.97))
	_paint(Vector3(0.,height-3.,94.),Vector3(12.1,42.,21.),Vector3(-.41*v[8],-.51,1.+.36*v[6]))
	_paint(Vector3(0.,nose-2.7,97.),Vector3(29.,height-nose-7.2,29.),Vector3(v[8],v[7],v[6]))
	_paint(Vector3(0.,height+27.,81.),Vector3(39.,16.,33.),Vector3(.61*v[8],.59*v[12],1.58))
	for side:float in [-1.,1.]:
		_paint(Vector3(44.*side,chin+11.,46.),Vector3(36.,28.,64.),Vector3(side*v[3],v[4],.41*v[2]))
		_paint(Vector3(21.*side,chin+21.,77.),Vector3(18.,21.,26.),Vector3(-.81*side,-.62,.61))
		_paint(Vector3(57.*side,lip-5.,41.),Vector3(33.,31.,53.),Vector3(side*.4*v[3],-.63,1.23))
		_paint(Vector3(46.*side,height-33.,68.),Vector3(33.,22.8,49.),Vector3(side*v[5]*.59,.37*v[5],v[5]))
		_paint(Vector3(39.*side,lip+13.,57.),Vector3(24.,28.,41.),Vector3(-side*.63,-.37,.66*v[5]+.82))
		_paint(Vector3(27.*side,lip+4.,81.),Vector3(23.,18.,33.),Vector3(side*v[9],v[10]+side*v[11],.89-.34*v[10]))
		_paint(Vector3(11.6*side,lip+1.2,87.),Vector3(8.,11.,22.),Vector3(.32*side,side*.19*v[11],1.12))
		_paint(Vector3(13.*side,nose-12.,88.),Vector3(12.,12.,24.),Vector3(.36*side,.32*v[7],.36*v[6]))
		_paint(Vector3(21.*side,height+21.,70.),Vector3(24.,11.8,38.),Vector3(-.59*side,v[12] if side>0. else v[13],1.44))
		_paint(Vector3(48.*side,height+23.,61.),Vector3(24.,13.8,36.),Vector3(.46*side,v[14]+1.1*v[11]*side,.72))


func _rider():
	# 颏唇沟以前在颌骨前形成一片平面。微退唇部、加深弓沟，
	# 下颌角上提并让下缘向中央收圆，保留两侧咬肌的宽度。
	_paint(Vector3(0.,1596.,74.),Vector3(64.,51.,84.),Vector3(.14,-1.08,-1.99))
	_paint(Vector3(0.,1578.,68.),Vector3(35.,27.,54.),Vector3(-.31,-1.62,.93))
	_paint(Vector3(0.,1594.,86.),Vector3(21.,8.36,31.),Vector3(.06,.91,-.83))
	_paint(Vector3(0.,1604.,86.),Vector3(38.,24.,42.),Vector3(.13,1.84,-1.56))
	_paint(Vector3(0.,1611.,90.),Vector3(17.,8.,27.),Vector3(-.07,.32,.45))
	_paint(Vector3(0.,1636.,98.),Vector3(19.,12.4,20.),Vector3(-.15,-2.2,2.04))
	_paint(Vector3(0.,1656.,95.),Vector3(12.,23.,19.),Vector3(-.21,-.55,.34))
	_paint(Vector3(0.,1719.,60.),Vector3(85.,42.,77.),Vector3(-.47,-5.68,1.61))
	for side:float in [-1.,1.]:
		_paint(Vector3(side*58.,1606.,8.),Vector3(34.,31.,53.),Vector3(-.2*side,-3.72,1.07))
		_paint(Vector3(side*50.,1612.,54.),Vector3(32.,24.,51.),Vector3(-1.08*side,.47,-1.07))
		_paint(Vector3(side*30.,1595.,58.),Vector3(22.,27.,62.),Vector3(.52*side,-.01,1.21))
		_paint(Vector3(side*34.,1618.,75.),Vector3(27.,21.,42.),Vector3(.29*side,.21,-1.82))
		_paint(Vector3(side*35.,1578.,34.),Vector3(34.,31.,58.),Vector3(-1.83*side,2.33,-1.56))
		_paint(Vector3(side*47.,1597.,52.),Vector3(35.,28.,49.),Vector3(1.12*side,-.64,2.01))
		_paint(Vector3(side*62.,1623.,49.),Vector3(44.,25.8,58.),Vector3(-3.65*side,-.18,-2.86))
		_paint(Vector3(side*35.,1624.,84.),Vector3(27.,23.,37.),Vector3(-1.09*side,.46,-3.59))
		_paint(Vector3(side*24.,1612.,79.),Vector3(19.,24.,22.),Vector3(-.32*side,.49,.74))
		_paint(Vector3(side*20.,1605.,78.),Vector3(17.,13.,32.),Vector3(-.48*side,1.31+side*.388,.21))
		_paint(Vector3(side*12.8,1629.,87.),Vector3(9.33,13.,21.),Vector3(-1.55*side,.57,-.52))
		_paint(Vector3(side*11.8,1636.,79.),Vector3(10.4,12.7,28.),Vector3(-1.1*side,.7,-.67))
		_paint(Vector3(side*22.,1678.,78.),Vector3(22.3,10.6,24.),Vector3(.67*side,-1.39-.52*side,.74))
		_paint(Vector3(side*45.,1680.,62.),Vector3(24.8,12.,28.),Vector3(-1.13*side,1.73-.24*side,.72))


func contour(node:MeshInstance3D,id:String)->bool:
	if not node.mesh.has_meta(&"carving91") or node.mesh.has_meta(&"planes92"):
		error="not an original head "+id
		return false
	var base:=node.mesh.get_meta(&"carving91") as Dictionary
	if not carve(node,id):return false
	node.mesh.set_meta(&"planes92",node.mesh.get_meta(&"carving91"))
	node.mesh.set_meta(&"carving91",base)
	return true
