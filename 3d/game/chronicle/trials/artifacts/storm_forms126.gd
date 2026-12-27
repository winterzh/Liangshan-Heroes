extends "res://chronicle/terrain/atelier.gd"
## 八方地裂的破岩和墨龙的雷芯。与地景共用逆时针法线、顺时针三角形和线性顶点色。
const Craft=preload("res://chronicle/effects/craft.gd")
const GRAIN=preload("res://materials/patina.png")
const UP:=Vector3.UP

# 同批次的实例可分别携带四个运动参数。材质随场景销毁，几何跨关复用。
class Batch:
	extends Craft.Pool
	func stamp(at:Vector3,frame:Basis,tone:Color,state:Color)->void:
		if count>=maximum:
			overflow+=1
			return
		mesh.set_instance_transform(count,Transform3D(frame,at))
		mesh.set_instance_color(count,tone.srgb_to_linear())
		mesh.set_instance_custom_data(count,state)
		count+=1

static var _stock:={}

static func batch(host:Node3D,label:String,shape:String,shade:Shader,limit:int)->Batch:
	if not _stock.has(shape):
		var smith:=new()
		match shape:
			"rib":_stock[shape]=smith.shale(false)
			"fleck":_stock[shape]=smith.shale(true)
			"mist":_stock[shape]=Craft.bead()
			"star":_stock[shape]=smith.star()
			"storm":_stock[shape]=smith.fork(3)
			"bolt":_stock[shape]=smith.fork(1)
			"spark":_stock[shape]=smith.fork(0)
	var tray:=Batch.new(host,_stock[shape],shade,limit)
	tray.group.name=label
	if shape in ["rib","fleck"]:tray.group.material_override.set_shader_parameter("grain",GRAIN)
	return tray

# 水汽和尘浪都在体积纹理中取样，复用本关火把、河道和陨石的三维扰动场。
static func mist(host:Node3D,arena,label:String,limit:int)->Batch:
	var tray:=batch(host,label,"mist",preload("res://chronicle/trials/artifacts/storm_mist126.gdshader"),limit)
	tray.group.material_override.set_shader_parameter("eddies",arena.region.settlement.flow())
	return tray

func _facet(a:Vector3,b:Vector3,c:Vector3,dye:Color,tag:int)->void:
	var i:=points.size()
	var n:=(b-a).cross(c-a).normalized()
	vertex(a,n,dye,tag)
	vertex(b,n,dye,tag)
	vertex(c,n,dye,tag)
	faces.append_array(PackedInt32Array([i,i+2,i+1]))

# 足部深埋。断面比旧石面更亮，顶面按同一块斜劈的走势留出两层碎茬。
func shale(pebble:bool)->ArrayMesh:
	var ring:=[Vector2(-.47,-.24),Vector2(-.51,.35),Vector2(-.06,.53),Vector2(.14,.41),
		Vector2(.31,.45),Vector2(.54,.12),Vector2(.4,-.01),Vector2(.38,-.24),
		Vector2(.16,-.55),Vector2(-.18,-.46)]
	if pebble:ring=[Vector2(-.57,-.16),Vector2(-.33,.47),Vector2(.27,.51),Vector2(.54,-.21),Vector2(.03,-.59)]
	var n:=ring.size()
	var foot:=PackedVector3Array()
	var band:=PackedVector3Array()
	var ledge:=PackedVector3Array()
	var top:=Vector3(-.23,1.,-.095)
	for i in n:
		var p:=Vector3(ring[i].x,0.,ring[i].y)
		var tilt:=.091*sin(float(i)*7.43)-p.x*.46-p.z*.19
		foot.append(p*(.84+.095*sin(float(i)*4.3))-UP*.46)
		band.append(p+UP*(.3+tilt*.53))
		ledge.append(p*(.85+.095*sin(float(i)*11.9))+UP*(.64+tilt)+Vector3(-.048,0.,.021))
	for i in n:
		var j:=(i+1)%n
		var mottled:=.93+.19*cos(i*9.27)
		var cut:=Color("8d6d53")*mottled
		if pebble:
			_facet(foot[i],foot[j],top,cut,1)
		else:
			_facet(foot[i],foot[j],band[i],Color("593d2b"),0)
			_facet(foot[j],band[j],band[i],Color("714d34")*mottled,0)
			_facet(band[i],band[j],ledge[j],cut,1)
			_facet(band[i],ledge[j],ledge[i],cut*.82,1)
			_facet(ledge[i],ledge[j],top,Color("887764")*mottled,2)
		_facet(foot[j],foot[i],Vector3(.0,-.57,.0),Color("503d34"),0)
	return finish()

# 四角鎏金星托，正反两面各嵌一枚凸起的珠。边缘保留厚度，转身时仍有侧光。
func star()->ArrayMesh:
	var rim:=PackedVector3Array()
	for i in 8:
		var angle:=TAU*i/8.
		var size:=.319 if i%2==1 else (.84 if i%4==0 else .69)
		rim.append(Vector3(sin(angle),0.,cos(angle))*size)
	var lip:=UP*.041
	for i in 8:
		var a:=rim[i]
		var b:=rim[(i+1)%8]
		var hue:=Color("fec86c") if i%2==0 else Color("bd7236")
		_facet(a+lip,b+lip,UP*.29,hue,0)
		_facet(b-lip,a-lip,-UP*.29,hue,0)
		panel(a-lip,b-lip,b+lip,a+lip,Color("ad6a34"),0)
	turn(Vector3.ZERO,[[-.397,.001],[-.338,.144],[-.195,.22],[.195,.22],[.338,.144],[.397,.001]],
		Color("ffefc2"),1,8)
	return finish()

# 归一化的主脉和三条分叉共享相接的折点。横截面是内外两层闭合的棱管。
# UV 保存径向偏移，初始半径六厘米，着色器据此改变粗细而不挪动两端。
func _tube(spine:PackedVector3Array,root:bool,core:bool,sides:int)->void:
	var begin:=points.size()
	for i in spine.size():
		var t:=float(i)/(spine.size()-1)
		var gauge:=(.19 if core else 1.)*(1.-t*.39 if root else .61*(1.-.96*t))
		if i==0 or i==spine.size()-1:gauge*=.38
		for j in sides:
			var d:=Vector2.from_angle(TAU*j/sides)
			points.append(spine[i]+Vector3(d.x,d.y,0.)*.06*gauge)
			normals.append(Vector3(d.x,d.y,0.))
			tags.append(d*gauge)
			colors.append(Color(1. if core else 0.,1. if root else .61,1.))
			if i<spine.size()-1:
				var line:=begin+i*sides
				var k:=(j+1)%sides
				_quad(line+j,line+k,line+k+sides,line+j+sides)

func _split(spine:PackedVector3Array,start:Vector3,end:Vector3,levels:int,width:float,dice:RandomNumberGenerator)->void:
	if levels<1:
		spine.append(end)
		return
	var a:=Vector2.from_angle(dice.randf_range(.0,TAU))*width*dice.randf_range(.37,1.13)
	var at:=start.lerp(end,dice.randf_range(.33,.67))+Vector3(a.x,a.y,.0)
	_split(spine,start,at,levels-1,width*.59,dice)
	_split(spine,at,end,levels-1,width*.59,dice)

func fork(branches:int)->ArrayMesh:
	var dice:=RandomNumberGenerator.new()
	dice.seed=798
	var spine:=PackedVector3Array([Vector3.ZERO])
	# 主脉留三枝，低档主脉留一枝，受击火花不再分叉。
	var levels:=5 if branches==3 else (4 if branches==1 else 3)
	_split(spine,Vector3.ZERO,Vector3.BACK,levels,.84,dice)
	_tube(spine,true,true,6)
	_tube(spine,true,false,6)
	var joints:=[6,14,22] if branches==3 else [7]
	for i in branches:
		var k:int=joints[i]
		var twig:=PackedVector3Array([spine[k]])
		var side:=Vector2.from_angle(float(k)*1.17)*dice.randf_range(1.16,1.81)
		var end:=spine[k]+Vector3(side.x,side.y,minf(.99-spine[k].z,.218))
		_split(twig,spine[k],end,3,.39,dice)
		_tube(twig,false,true,4)
		_tube(twig,false,false,4)
	return finish()
