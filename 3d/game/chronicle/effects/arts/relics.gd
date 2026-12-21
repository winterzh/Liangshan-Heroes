extends RefCounted
## 器物在建池时一次成型。+Z 指向顶端，+Y 为正面，鼓的两张蒙皮垂直于 Z 轴。
## 所有用料共用一个表面。COLOR.a 是染色份量，UV2 是金属度、粗糙度。
const KEYS := [
	"leaf", "feather", "petal", "paper", "tablet", "coin", "seal", "fan", "bottle", "drum",
	"bell", "banner", "stone", "chunk", "crystal", "gear", "lotus", "bamboo", "reed", "scale", "briar"
]

const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO

class Enamel:
	var color:Color
	var surface:Vector2

	func _init(hex:String, weight:float, metallic:float, rough:float)->void:
		color=Color(hex).srgb_to_linear()
		color.a=weight
		surface=Vector2(metallic,rough)


class Carver:
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var colors:=PackedColorArray()
	var finishes:=PackedVector2Array()
	var gold:=Enamel.new("dfa958",.15,.83,.29)
	var glint:=Enamel.new("f7d792",.12,.79,.23)
	var bronze:=Enamel.new("976138",.17,.76,.43)
	var deep:=Enamel.new("583a2a",.12,.69,.55)
	var oxide:=Enamel.new("3d6761",.19,.54,.61)
	var iron:=Enamel.new("394757",.27,.67,.46)
	var steel:=Enamel.new("96abbc",.26,.79,.33)
	var wood:=Enamel.new("86462b",.12,.0,.61)
	var lacquer:=Enamel.new("922e20",.25,.05,.31)
	var silk:=Enamel.new("e25838",.61,.0,.52)
	var ivory:=Enamel.new("efdfb2",.29,.0,.56)

	func put(point:Vector3, n:Vector3, paint:Enamel)->void:
		vertices.append(point)
		normals.append(n)
		colors.append(paint.color)
		finishes.append(paint.surface)

	# 顺时针为正面。提供朝向时按外侧纠正绕序，有三条法线时沿经线光滑。
	func tri(a:Vector3,b:Vector3,c:Vector3,paint:Enamel,na:=O,nb:=O,nc:=O)->void:
		var face:Vector3=(c-a).cross(b-a)
		if face.length_squared()<1.0e-19:
			return
		var flip:bool=face.dot(na+nb+nc)<.0
		if nb==O:
			na=(-face if flip else face).normalized()
			nb=na
			nc=na
		put(a,na,paint)
		if flip:
			put(c,nc,paint)
			put(b,nb,paint)
		else:
			put(b,nb,paint)
			put(c,nc,paint)

	func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,paint:Enamel,outward:=O)->void:
		tri(a,b,c,paint,outward)
		tri(a,c,d,paint,outward)

	# 车削剖面按半径、轴向距离记录。由底向顶绕外壁，再沿内壁返回，允许通孔。
	func turn(at:Vector3,pole:Vector3,profile:Array,coats:Array,sides:=12,aspect:=1.)->void:
		var up:=pole.normalized()
		var across:=up.cross(X if absf(up.x)<.87 else Y).normalized()
		var right:=across.cross(up)
		for j in sides:
			var a:=TAU*j/sides
			var b:=TAU*((j+1)%sides)/sides
			var dir0:=right*(cos(a)*aspect)+across*sin(a)
			var dir1:=right*(cos(b)*aspect)+across*sin(b)
			var n0:=right*(cos(a)/aspect)+across*sin(a)
			var n1:=right*(cos(b)/aspect)+across*sin(b)
			for i in range(1,profile.size()):
				var lo:Vector2=profile[i-1]
				var hi:Vector2=profile[i]
				var slope:=hi-lo
				var p0:=at+up*lo.y+dir0*lo.x
				var p1:=at+up*hi.y+dir0*hi.x
				var p2:=at+up*hi.y+dir1*hi.x
				var p3:=at+up*lo.y+dir1*lo.x
				var s:Enamel=coats[mini(i-1,coats.size()-1)]
				var left:Vector3=(n0*slope.y-up*slope.x).normalized()
				var right_n:Vector3=(n1*slope.y-up*slope.x).normalized()
				if hi.x>.0:
					tri(p0,p1,p2,s,left,left,right_n)
				if lo.x>.0:
					tri(p0,p2,p3,s,left,right_n,right_n)

	func hoop(at:Vector3,axis:Vector3,r:float,w:float,paint:Enamel,sides:=10,aspect:=1.)->void:
		turn(at,axis,[Vector2(r-w,0),Vector2(r,-w),Vector2(r+w,0),
			Vector2(r,w),Vector2(r-w,0)],[paint],sides,aspect)

	func bead(at:Vector3,axis:Vector3,r:float,h:float,paint:Enamel,sides:=6,aspect:=1.)->void:
		turn(at,axis,[Vector2(0,-h),Vector2(r,-.21*h),Vector2(.79*r,.58*h),
			Vector2(0,h)],[paint],sides,aspect)

	# 连续变径的索、梗与翎管。各节共享截面，避免弯位出现断头。
	func cord(path:Array,radii:Array,paint:Enamel,sides:=5)->void:
		var prev:=PackedVector3Array()
		var right:=X
		var closed:bool=path[0]==path[-1]
		var first:=PackedVector3Array()
		for i in path.size():
			var before:Vector3=path[-2] if closed and i==0 else path[maxi(i-1,0)]
			var after:Vector3=path[1] if closed and i==path.size()-1 else path[mini(i+1,path.size()-1)]
			var pos:Vector3=path[i]
			var axis:Vector3=(after-before).normalized()
			if absf(axis.dot(right))>.94:
				right=Y if absf(axis.y)<.9 else Z
			var across:=axis.cross(right).normalized()
			right=across.cross(axis)
			var r:float=radii[mini(i,radii.size()-1)]
			var ring:=PackedVector3Array()
			for j in sides:
				var a:=TAU*j/sides
				ring.append(pos+(right*cos(a)+across*sin(a))*r)
			if closed:
				if i==0:
					first=ring
				elif i==path.size()-1:
					ring=first
			for j in sides:
				var k:=(j+1)%sides
				if i==0:
					if not closed:
						tri(pos,ring[j],ring[k],paint)
				else:
					quad(prev[j],ring[j],ring[k],prev[k],paint)
				if not closed and i==path.size()-1:
					tri(pos,ring[k],ring[j],paint)
			prev=ring

	# 阴阳两面的笔画都使用浅梯形截面。底沿只埋入少许，朱砂不会穿到符纸背面。
	func stroke(points:Array,y:float,w:float,paint:Enamel,angle:=.0)->void:
		var closed:bool=points[0]==points[-1]
		var last:int=points.size()-1
		var up:=Y if y>=.0 else -Y
		var prev:=[]
		for i in points.size():
			var a:Vector2=points[-2] if closed and i==0 else points[maxi(i-1,0)]
			var b:Vector2=points[i]
			var c:Vector2=points[1] if closed and i==last else points[mini(i+1,last)]
			var incoming:Vector2=(b-a).normalized()
			var forward:Vector2=(c-b).normalized()
			var tangent:Vector2=(incoming+forward).normalized()
			var end:bool=not closed and (i==0 or i==last)
			var width:float=w*.744 if end else w/maxf(.714,tangent.dot(forward))
			var dir:=tangent.rotated(angle)
			var q:=b.rotated(angle)
			var p:=Vector3(q.x,y,q.y)
			var side:=up.cross(Vector3(dir.x,0,dir.y))*width
			var foot:=p-up*.002
			var crest:=p+up*(w*(.37 if end else .66))
			var stamp:=[foot+side,crest+side*.568,crest-side*.568,foot-side]
			if i>0:
				for j in 4:
					var k:=(j+1)%4
					quad(prev[j],stamp[j],stamp[k],prev[k],paint)
			if end:
				quad(stamp[0],stamp[1],stamp[2],stamp[3],paint,Vector3(dir.x,0,dir.y)*(-1. if i==0 else 1.))
			prev=stamp

	# 以 XZ 平面上凸多边形的重心作内收，形成上下两道倒角。
	func plate(shape:Array,lo:float,hi:float,inset:float,side:Enamel,lip:Enamel,top:Enamel)->void:
		var center:=Vector3.ZERO
		for q:Vector2 in shape:
			center+=Vector3(q.x,0,q.y)
		center/=float(shape.size())
		var cut:float=(hi-lo)*.23
		for j in shape.size():
			var q:Vector2=shape[j]
			var t:Vector2=shape[(j+1)%shape.size()]
			var a:=Vector3(q.x,0,q.y)
			var b:=Vector3(t.x,0,t.y)
			var c:=a.lerp(center,inset)
			var d:=b.lerp(center,inset)
			var out:Vector3=(a+b)*.5-center
			tri(center+Y*lo,c+Y*lo,d+Y*lo,side,-Y)
			quad(c+Y*lo,d+Y*lo,b+Y*(lo+cut),a+Y*(lo+cut),lip,-Y)
			quad(a+Y*(lo+cut),b+Y*(lo+cut),b+Y*(hi-cut),a+Y*(hi-cut),side,out)
			quad(a+Y*(hi-cut),b+Y*(hi-cut),d+Y*hi,c+Y*hi,lip,Y)
			tri(center+Y*hi,c+Y*hi,d+Y*hi,top,Y)

	# 表面顺序从 -Z 到 +Z，每列自左向右。背面与四周一同封边，旋转后仍有厚度。
	func fold(rows:Array,depth:Vector3,front:Array,back:Enamel,edge:Enamel)->void:
		var last:int=rows[0].size()-1
		for i in range(1,rows.size()):
			var inks:Array=front[mini(i-1,front.size()-1)]
			for j in last:
				var a:Vector3=rows[i-1][j]
				var b:Vector3=rows[i-1][j+1]
				var c:Vector3=rows[i][j+1]
				var d:Vector3=rows[i][j]
				quad(a,b,c,d,inks[mini(j,inks.size()-1)])
				# 两面共用同一条对角线，扭曲大的旗边和瓣尖不会穿过背面。
				quad(a-depth,d-depth,c-depth,b-depth,back)
				if i==1:
					quad(a,a-depth,b-depth,b,edge)
				if i==rows.size()-1:
					quad(d,c,c-depth,d-depth,edge)
				if j==0:
					quad(a,d,d-depth,a-depth,edge)
				if j==last-1:
					quad(b,b-depth,c-depth,c,edge)

	func finish(key:String)->ArrayMesh:
		var bounds:=AABB(vertices[0],Vector3.ZERO)
		for point:Vector3 in vertices:
			bounds=bounds.expand(point)
		var middle:=bounds.get_center()
		var length_z:=bounds.size.z
		var uv:=PackedVector2Array()
		uv.resize(vertices.size())
		for i in vertices.size():
			var p:Vector3=(vertices[i]-middle)/length_z
			vertices[i]=p
			uv[i]=Vector2(.5+p.x,.5-p.z)
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_NORMAL]=normals
		arrays[Mesh.ARRAY_COLOR]=colors
		arrays[Mesh.ARRAY_TEX_UV]=uv
		arrays[Mesh.ARRAY_TEX_UV2]=finishes
		var result:=ArrayMesh.new()
		result.resource_name="relic_"+key
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return result


static func build(key:String)->ArrayMesh:
	var m:=Carver.new()
	match key:
		"leaf": _leaf(m)
		"feather": _feather(m)
		"petal": _petal(m)
		"paper": _paper(m)
		"tablet": _tablet(m)
		"coin": _coin(m)
		"seal": _seal(m)
		"fan": _fan(m)
		"bottle": _bottle(m)
		"drum": _drum(m)
		"bell": _bell(m)
		"banner": _banner(m)
		"stone": _stone(m)
		"chunk": _chunk(m)
		"crystal": _crystal(m)
		"gear": _gear(m)
		"lotus": _lotus(m)
		"bamboo": _bamboo(m)
		"briar": _briar(m)
		"reed": _reed(m)
		"scale": _scale(m)
		_:
			push_error("未知特效器物 "+key)
			return ArrayMesh.new()
	return m.finish(key)


static func _leaf(m:Carver)->void:
	# 细长柳叶。宽端靠叶柄，叶脊先抬起、到尖端反卷。
	var sun:=Enamel.new("a2bd57",.65,.0,.54)
	var green:=Enamel.new("578848",.72,.0,.57)
	var shade:=Enamel.new("336951",.59,.0,.69)
	var vein:=Enamel.new("d6cf79",.51,.0,.62)
	var spine:=[Vector3(-.056,-.031,-.50),Vector3(-.041,-.006,-.395),
		Vector3(-.028,.019,-.284),Vector3(-.018,.057,-.133),
		Vector3(-.004,.066,.026),Vector3(.025,.027,.188),
		Vector3(.066,-.026,.365),Vector3(.121,-.015,.5)]
	var widths:=[.009,.066,.098,.091,.071,.04,.001]
	var rows:=[]
	for i in widths.size():
		var p:Vector3=spine[i+1]
		var r:float=widths[i]
		rows.append([p-Vector3(r,.23*r,-.12*r),p,p+Vector3(.9*r,-.44*r,-.15*r)])
	m.fold(rows,Y*.005,[[sun,green],[sun,green],[green,shade],[green,shade],
		[green,shade],[sun,green]],shade,green)
	m.cord(spine,[.011,.009,.0064,.005,.004,.003,.002,.0006],vein,4)
	for i in [1,2,3,4]:
		var j:int=0 if i%2==0 else 2
		var edge:Vector3=rows[i+1][j]
		var root:Vector3=rows[i][1]
		m.cord([root,root.lerp(edge,.73)],[.003,.0007],vein,3)


static func _feather(m:Carver)->void:
	var navy:=Enamel.new("344960",.54,.03,.59)
	var teal:=Enamel.new("4f9091",.56,.11,.47)
	var mist:=Enamel.new("d4e8d9",.54,.0,.63)
	var pearl:=Enamel.new("fff3ce",.38,.0,.61)
	var gray:=Enamel.new("99b4ba",.46,.0,.64)
	var rachis:=[Vector3(-.038,-.035,-.5)]
	var rows:=[]
	# 羽枝缺口各自错开，宽羽片和窄羽片沿弯曲的翎管拼合。
	var wane:=[Vector3(-.347,.02,.008),Vector3(-.28,.084,.071),
		Vector3(-.23,.049,.081),Vector3(-.212,.105,.084),Vector3(-.135,.124,.087),
		Vector3(-.076,.132,.052),Vector3(-.058,.135,.096),Vector3(.052,.131,.099),
		Vector3(.131,.124,.096),Vector3(.188,.084,.091),Vector3(.206,.113,.089),
		Vector3(.322,.097,.077),Vector3(.421,.058,.042),Vector3(.5,.002,.001)]
	for v:Vector3 in wane:
		var t:=v.x+.5
		var p:=Vector3(-.035+.115*t*t,.062*sin(t*PI)-.025,t-.5)
		rachis.append(p)
		rows.append([p+Vector3(-v.y,-.226*v.y,.3*v.y),p,p+Vector3(v.z,-.31*v.z,.23*v.z)])
	m.fold(rows,Y*.006,[[pearl,mist],[gray,mist],[pearl,mist],[mist,gray],[mist,gray],
		[gray,teal],[mist,gray],[mist,gray],[pearl,mist],[navy,navy],[teal,navy],
		[teal,teal],[mist,gray]],gray,pearl)
	m.cord(rachis,[.014,.016,.013,.012,.011,.01,.009,.008,.007,.006,.005,.004,.003,.002,.0008],pearl,4)
	for i in [3,6,8,10]:
		for j in [0,2]:
			var a:Vector3=rows[i-1][1]
			var b:Vector3=rows[i][j]
			m.cord([a,a.lerp(b,.94)],[.003,.0009],pearl if j==0 else gray,3)


static func _petal(m:Carver)->void:
	var core:=Enamel.new("b74362",.62,.0,.6)
	var rose:=Enamel.new("ef8795",.78,.0,.55)
	var flesh:=Enamel.new("ffc5bf",.74,.0,.49)
	var lip:=Enamel.new("ffe4d2",.69,.0,.52)
	var rows:=[]
	var vein:=[]
	# 由花托收细处向外展宽，末端缺刻夹在两个翘起的圆瓣之间。
	var sections:=[Vector3(-.5,.032,.103),Vector3(-.335,.153,.035),Vector3(-.072,.284,-.044),
		Vector3(.191,.336,-.073),Vector3(.36,.306,-.04),Vector3(.462,.18,.013)]
	for i in sections.size():
		var v:Vector3=sections[i]
		var p:=Vector3(.044*sin(i*1.29),v.z,v.x)
		var r:=v.y
		var end:float=1. if i==sections.size()-1 else .0
		var mid:=p+Vector3(.0,.081*r,-.04*end)
		rows.append([p+Vector3(-r-.025*end,.249*r,-.002*end),p+Vector3(-r*.6,-.03*r,.04*end),mid,
			p+Vector3(r*.58,-.068*r,.028*end),p+Vector3(r*.94,.361*r,-.017*end)])
		vein.append(mid)
	m.fold(rows,.018*Y,[[core,rose,rose,core],[rose,flesh,flesh,rose],
		[flesh,lip,lip,flesh],[rose,flesh,flesh,rose],[lip,flesh,flesh,lip]],rose,flesh)
	m.cord(vein,[.012,.009,.006,.004,.002,.001],lip,3)


static func _paper(m:Carver)->void:
	var paper:=Enamel.new("f6dc8a",.52,.0,.79)
	var dark:=Enamel.new("bc8449",.4,.0,.83)
	var edge:=Enamel.new("eeb95b",.55,.0,.72)
	var vermilion:=Enamel.new("b9261d",.19,.0,.63)
	var rows:=[]
	for v:Vector3 in [Vector3(-.5,.083,.046),Vector3(-.445,.026,.026),Vector3(-.356,0,0),
			Vector3(.328,0,0),Vector3(.42,-.063,.031),Vector3(.5,-.081,.049)]:
		var row:=[]
		for x:float in [-.173,-.146,.146,.173]:
			row.append(Vector3(x+v.z*.54,v.y+x*v.z*5.,v.x-x*v.z*2.3))
		rows.append(row)
	m.fold(rows,Y*.012,[[dark,edge,dark],[edge,paper,edge],[edge,paper,edge],
		[edge,paper,edge],[dark,edge,dark]],dark,edge)
	# 朱砂三山、连笔雷纹与下方印记，收笔从纸身跃出。
	for k in range(-1,2):
		var x:float=.085*k
		m.stroke([Vector2(x-.037,.241),Vector2(x,.305),Vector2(x+.034,.251)],.001,.013,vermilion)
	m.stroke([Vector2(-.121,.193),Vector2(.119,.193)],0.,.014,vermilion)
	m.stroke([Vector2(.017,.236),Vector2(.04,.115),Vector2(-.089,.035),
		Vector2(-.064,.114),Vector2(.084,.037),Vector2(-.013,-.13),Vector2(.108,-.095)],0.,.02,vermilion)
	m.stroke([Vector2(.103,.109),Vector2(.11,-.018),Vector2(.03,-.046)],0.,.012,vermilion)
	m.stroke([Vector2(-.108,-.047),Vector2(.037,-.218),Vector2(-.122,-.307)],0.,.014,vermilion)
	m.stroke([Vector2(.014,-.254),Vector2(.114,-.254),Vector2(.114,-.342),
		Vector2(.014,-.342),Vector2(.014,-.254)],0.,.01,vermilion)
	m.stroke([Vector2(.057,-.251),Vector2(.057,-.313),Vector2(.09,-.313)],0.,.011,vermilion)


static func _tablet(m:Carver)->void:
	var lacquer:=Enamel.new("383439",.37,.09,.32)
	var jade:=Enamel.new("59a99a",.46,.18,.24)
	var body:=[Vector2(-.125,-.356),Vector2(.125,-.356),Vector2(.194,-.29),
		Vector2(.194,.213),Vector2(.126,.308),Vector2(0,.37),
		Vector2(-.126,.308),Vector2(-.194,.213),Vector2(-.194,-.29)]
	m.plate(body,-.047,.047,.073,m.bronze,m.glint,m.gold)
	var inset:=[]
	for p:Vector2 in body:
		inset.append(p*.845)
	m.plate(inset,.042,.066,.071,m.deep,m.bronze,lacquer)
	# 阳文“令”。正看 +Y 且字头为 +Z，此时画面向右对应 -X。
	m.stroke([Vector2(.133,.043),Vector2(0,.196),Vector2(-.133,.061)],.066,.023,m.glint)
	m.stroke([Vector2(.029,.084),Vector2(-.024,.018)],.066,.02,m.gold)
	m.stroke([Vector2(.105,-.039),Vector2(-.092,-.031),Vector2(.004,-.147)],.066,.019,m.glint)
	m.stroke([Vector2(.059,-.101),Vector2(-.041,-.211)],.066,.021,m.gold)
	for k:float in [-1.,1.]:
		m.bead(Vector3(.111*k,.068,-.252),Y,.021,.015,m.gold)
	m.hoop(Vector3(0,.065,.251),Y,.038,.012,m.gold,8)
	m.bead(Vector3(0,.069,.251),Y,.026,.024,jade,8)
	m.hoop(Z*.388,Y,.064,.016,m.gold,10)
	m.bead(Z*(-.366),Z,.05,.046,m.lacquer,6)
	for k:float in [-1.,1.]:
		m.cord([Z*(-.374),Vector3(.048*k,.016*k,-.439),
			Vector3(.034*k+.04,.022*k,-.543+.021*k)],[.014,.024,.014],m.silk,5)


static func _coin(m:Carver)->void:
	# 方穿与圆郭同体。内四道棱投影到方形，外四道棱保持圆形。
	var verdigris:=Enamel.new("69836a",.19,.48,.6)
	var field:=Enamel.new("ad7d43",.21,.72,.48)
	var high:=[Vector2(.112,.047),Vector2(.134,.064),Vector2(.164,.064),
		Vector2(.177,.036),Vector2(.409,.036),Vector2(.43,.064),
		Vector2(.473,.064),Vector2(.5,.033)]
	var colors:=[m.bronze,m.gold,m.bronze,field,m.bronze,m.gold,m.glint]
	var mirror:=Vector3(1,-1,1)
	const N:=16
	for j in N:
		var a:=TAU*j/N
		var b:=TAU*((j+1)%N)/N
		var r:=Vector3(cos(a),0,sin(a))
		var s:=Vector3(cos(b),0,sin(b))
		var l:=r/maxf(absf(r.x),absf(r.z))
		var t:=s/maxf(absf(s.x),absf(s.z))
		var one:=[]
		var two:=[]
		for i in high.size():
			var q:Vector2=high[i]
			one.append((l if i<4 else r)*q.x+Y*q.y)
			two.append((t if i<4 else s)*q.x+Y*q.y)
		for i in colors.size():
			var coat:Enamel=verdigris if i==3 and j in [2,3,8,13] else colors[i]
			var p:Vector3=one[i]
			var q:Vector3=two[i]
			var u:Vector3=two[i+1]
			var v:Vector3=one[i+1]
			m.quad(p,q,u,v,coat,Y)
			m.quad(p*mirror,q*mirror,u*mirror,v*mirror,coat,-Y)
		m.quad(l*.112-Y*.047,t*.112-Y*.047,t*.112+Y*.047,l*.112+Y*.047,m.deep,-l-t)
		m.quad(r*.5-Y*.033,s*.5-Y*.033,s*.5+Y*.033,r*.5+Y*.033,m.bronze,r+s)
	for i in 4:
		var a:=i*PI*.5
		m.stroke([Vector2(-.108,.225),Vector2(-.108,.331),Vector2(.079,.331),
			Vector2(.079,.247),Vector2(-.024,.247),Vector2(-.024,.291)],.037,.021,m.glint,a)


static func _seal(m:Carver)->void:
	# 四角收棱的铜印，正面龟钮，背面保留方形朱印和叠篆。
	var ink:=Enamel.new("912117",.18,.0,.77)
	var matrix:=Enamel.new("e34d2d",.28,.07,.61)
	var base:=[Vector2(-.44,-.5),Vector2(.44,-.5),Vector2(.5,-.44),Vector2(.5,.44),
		Vector2(.44,.5),Vector2(-.44,.5),Vector2(-.5,.44),Vector2(-.5,-.44)]
	m.plate(base,-.21,.033,.066,m.bronze,m.gold,m.bronze)
	var top:=[]
	var print_face:=[]
	for q:Vector2 in base:
		top.append(q*.846)
		print_face.append(q*.919)
	m.plate(top,.018,.096,.089,m.oxide,m.glint,m.gold)
	m.plate(print_face,-.244,-.199,.021,ink,matrix,ink)
	for i in 4:
		m.stroke([Vector2(-.39,.395),Vector2(.386,.395),Vector2(.386,.059),
			Vector2(.103,.059),Vector2(.103,.268),Vector2(.247,.268),Vector2(.247,.17)],
			-.244,.037,matrix,PI*.5*i)
	var shell:=Enamel.new("527568",.21,.56,.38)
	for k:float in [-1.,1.]:
		for h:float in [-1.,1.]:
			m.cord([Vector3(.111*k,.142,.128*h),Vector3(.218*k,.137,.211*h),
				Vector3(.279*k,.092,.26*h)],[.08,.071,.047],m.bronze,5)
	# 龟甲的肋纹沿拱面收向中央甲片。
	var at:=Vector3(0,.128,-.041)
	m.turn(at,Y,[Vector2(0,-.048),Vector2(.287,-.037),Vector2(.332,.037),
		Vector2(.334,.078),Vector2(.235,.187),Vector2(.109,.234),Vector2(0,.242)],
		[m.deep,m.bronze,m.gold,shell,m.oxide,m.gold],10,.796)
	for i in 5:
		var a:=TAU*i/5.
		var d:=Vector3(.796*cos(a),0,-sin(a))
		m.cord([at+d*.105+Y*.236,at+d*.234+Y*.187,at+d*.328+Y*.077],
			[.013,.015,.012],m.gold,4)
	m.cord([Vector3(0,.133,.174),Vector3(0,.178,.289),Vector3(0,.219,.346)],
		[.081,.084,.064],m.bronze,6)
	m.bead(Vector3(0,.22,.363),Z,.092,.116,m.gold,8)
	for k:float in [-1.,1.]:
		m.bead(Vector3(.068*k,.262,.392),X,.018,.019,m.deep,5)
	m.cord([Vector3(0,.15,-.26),Vector3(-.031,.112,-.406)],[.056,.011],m.bronze,5)


static func _fan(m:Carver)->void:
	# 七羽叠合，翎间各留凹口。中央羽最长，外羽向后压一层。
	var white:=Enamel.new("faf1d8",.47,.0,.57)
	var tan:=Enamel.new("c3a878",.41,.0,.66)
	var pale:=Enamel.new("c8d7bd",.49,.0,.58)
	var blue:=Enamel.new("5b8382",.56,.06,.5)
	for i in range(-3,4):
		var a:=i*.204
		var f:=Vector3(sin(a),0,cos(a))
		var right:=Vector3(f.z,0,-f.x)
		var root:=Vector3(.012*i,-.013*absi(i),-.204)
		var length_f:=.706-.026*absi(i)
		var row:=[]
		var rib:=[]
		for v:Vector3 in [Vector3(0,.017,0),Vector3(.32,.061,.027),Vector3(.711,.085,.046),
				Vector3(.829,.082,.049),Vector3(.939,.057,.043),Vector3(1.,.004,.027)]:
			var center:=root+f*(v.x*length_f)+Y*v.z
			row.append([center-right*v.y-Y*(v.y*.224),center,center+right*v.y-Y*(v.y*.345)])
			rib.append(center)
		m.fold(row,Y*.008,[[tan,pale],[pale,white],[blue,pale],[pale,white],[white,m.ivory]],tan,white)
		m.cord(rib,[.013,.009,.006,.004,.003,.001],m.ivory,4)
	m.turn(O,Z,[Vector2(0,-.5),Vector2(.032,-.493),Vector2(.032,-.459),
		Vector2(.024,-.451),Vector2(.029,-.276),Vector2(.05,-.249),Vector2(.048,-.212),
		Vector2(.071,-.178),Vector2(.056,-.157),Vector2(0,-.156)],
		[m.gold,m.lacquer,m.glint,m.wood,m.bronze,m.silk,m.gold,m.glint,m.bronze],8)
	m.bead(Vector3(0,.05,-.185),Y,.033,.021,blue,6)


static func _bottle(m:Carver)->void:
	var fired:=Enamel.new("3d7570",.36,.06,.27)
	var glaze:=Enamel.new("92b9a1",.44,.05,.2)
	var shoulder:=Enamel.new("c7d6b2",.37,.03,.25)
	var cork:=Enamel.new("946040",.12,.0,.76)
	# 葫芦壶的圈足、双腹、束腰、翻唇与木塞。
	m.turn(O,Z,[Vector2(0,-.482),Vector2(.133,-.482),Vector2(.145,-.452),
		Vector2(.206,-.391),Vector2(.245,-.289),Vector2(.249,-.188),
		Vector2(.214,-.088),Vector2(.139,-.006),Vector2(.113,.029),
		Vector2(.115,.07),Vector2(.16,.133),Vector2(.164,.216),
		Vector2(.129,.283),Vector2(.072,.321),Vector2(.069,.376),
		Vector2(.087,.392),Vector2(.087,.414),Vector2(.061,.424),Vector2(0,.424)],
		[m.deep,m.bronze,fired,fired,glaze,glaze,shoulder,fired,fired,glaze,glaze,
		shoulder,glaze,fired,m.bronze,m.gold,m.glint,m.deep],14)
	m.turn(O,Z,[Vector2(0,.415),Vector2(.06,.415),Vector2(.065,.467),
		Vector2(.077,.476),Vector2(.063,.5),Vector2(0,.5)],[cork,cork,m.bronze,m.lacquer,m.silk],10)
	m.hoop(Z*.048,Z,.123,.022,m.silk,12)
	m.hoop(Z*.079,Z,.128,.013,m.lacquer,12)
	m.cord([Vector3(.113,0,.048),Vector3(.213,0,.093),Vector3(.258,0,.205),
		Vector3(.225,0,.329),Vector3(.142,0,.367),Vector3(.059,0,.351)],
		[.018,.021,.023,.022,.018,.014],m.wood,6)
	m.bead(Vector3(0,.142,.045),Y,.04,.038,m.gold)
	m.cord([Vector3(0,.14,.045),Vector3(.049,.211,-.055),
		Vector3(.037,.264,-.151),Vector3(-.004,.27,-.23)],[.017,.022,.034,.028],m.silk,5)
	m.cord([Vector3(0,.14,.045),Vector3(-.074,.192,-.046),Vector3(-.114,.239,-.178)],
		[.017,.021,.019],m.lacquer,5)


static func _drum(m:Carver)->void:
	var rawhide:=Enamel.new("d9ad77",.31,.0,.75)
	var skin:=Enamel.new("eed1a1",.32,.0,.67)
	var cord:=Enamel.new("e6bb78",.28,.0,.75)
	var red:=Enamel.new("bf3724",.48,.05,.4)
	var dark:=Enamel.new("57231d",.22,.0,.61)
	m.turn(O,Z,[Vector2(0,-.498),Vector2(.337,-.498),Vector2(.381,-.48),
		Vector2(.394,-.389),Vector2(.411,-.377),Vector2(.408,-.338),Vector2(.397,-.32),
		Vector2(.449,-.101),Vector2(.449,.101),Vector2(.397,.32),Vector2(.408,.338),
		Vector2(.411,.377),Vector2(.394,.389),Vector2(.381,.48),Vector2(.337,.498),
		Vector2(.281,.498),Vector2(.271,.498),Vector2(.131,.498),Vector2(0,.498)],
		[skin,rawhide,dark,m.gold,m.bronze,m.glint,m.lacquer,red,m.lacquer,m.glint,
		m.bronze,m.gold,dark,rawhide,skin,red,skin,rawhide],12)
	# 两排铜钉沿鼓口排列，绷带贴着鼓腹弧度交错走向对侧。
	for i in 12:
		var a:=TAU*i/12.
		var b:=TAU*(i+1)/12.
		var d0:=Vector3(cos(a),sin(a),0)
		var d1:=Vector3(cos(b),sin(b),0)
		for k:float in [-1.,1.]:
			m.turn(d0*.38+Z*(k*.438),d0,[Vector2(0,0),Vector2(.031,.011),
				Vector2(0,.041)],[m.bronze,m.glint],5)
		var alt:=.345 if i%2==0 else -.345
		m.cord([d0*.411-Z*alt,d0.lerp(d1,.36).normalized()*.452-Z*(alt*.29),
			d0.lerp(d1,.64).normalized()*.452+Z*(alt*.29),d1*.411+Z*alt],[.014],cord,4)


static func _bell(m:Carver)->void:
	# 外翻钟唇接回内腔，钟舌从敞口探出。吊耳和匏顶独立成形。
	var patina:=Enamel.new("46736a",.25,.49,.54)
	var cast:=Enamel.new("b57938",.21,.79,.37)
	m.turn(O,Z,[Vector2(.31,-.344),Vector2(.367,-.344),Vector2(.394,-.322),
		Vector2(.385,-.288),Vector2(.335,-.262),Vector2(.287,-.173),
		Vector2(.278,-.129),Vector2(.291,-.109),Vector2(.282,-.087),Vector2(.252,.125),
		Vector2(.265,.142),Vector2(.254,.166),Vector2(.213,.239),Vector2(.127,.291),
		Vector2(.1,.313),Vector2(0,.316)],
		[m.bronze,m.glint,m.gold,m.bronze,cast,patina,m.gold,m.glint,cast,m.glint,
		m.gold,patina,cast,m.gold,m.bronze],14)
	m.turn(O,Z,[Vector2(0,.24),Vector2(.139,.216),Vector2(.198,.124),Vector2(.234,-.14),
		Vector2(.285,-.292),Vector2(.31,-.344)],[m.deep,m.deep,m.deep,m.bronze,m.deep],14)
	m.hoop(Z*.372,Y,.102,.032,m.gold,10,.766)
	m.cord([Z*.271,Vector3(.028,0,-.329)],[.023,.019],m.iron,6)
	m.bead(Vector3(.03,0,-.364),Z,.088,.106,m.bronze,8)
	for j in 7:
		var a:=j*TAU/7.
		var r:=Vector3(cos(a),sin(a),0)
		m.turn(r*.247+Z*.027,r,[Vector2(0,0),Vector2(.048,.018),
			Vector2(.03,.046),Vector2(0,.05)],[m.bronze,m.gold,m.glint],5)


static func _flag_point(u:float,v:float)->Vector3:
	var reach:=.628-.164*(1.-absf(2.*v-1.))
	return Vector3(.017+u*reach,
		(.018+.052*u)*sin(9.6*u+1.5*v)*minf(1.,5.*u),
		-.128+.463*v-.064*u*u+.017*sin(7.4*u))


static func _banner(m:Carver)->void:
	var scarlet:=Enamel.new("c5432d",.77,.0,.66)
	var red:=Enamel.new("882426",.69,.0,.72)
	var hem:=Enamel.new("ffce74",.39,.13,.5)
	var black:=Enamel.new("463136",.32,.0,.64)
	m.turn(O,Z,[Vector2(0,-.5),Vector2(.026,-.485),Vector2(.025,-.438),
		Vector2(.019,-.428),Vector2(.017,.343),Vector2(.038,.363),Vector2(.032,.398),
		Vector2(.055,.421),Vector2(0,.5)],
		[m.bronze,m.gold,m.glint,m.wood,m.gold,m.silk,m.bronze,m.glint],8)
	var rows:=[]
	var front:=[]
	var us:=[.0,.067,.131,.25,.375,.5,.625,.75,.875,.944,1.]
	var vs:=[.0,.06,.25,.5,.75,.94,1.]
	for i in vs.size():
		var row:=[]
		for u:float in us:
			row.append(_flag_point(u,vs[i]))
		rows.append(row)
		if i==1 or i==vs.size()-1:
			front.append([black,hem])
		else:
			front.append([black,hem,scarlet,scarlet,scarlet,scarlet,scarlet,scarlet,scarlet,hem])
	m.fold(rows,Y*.011,front,red,hem)
	# 锦绣菱纹沿着缎面各折点走线，旗杆上的三处扎绳扣住包边。
	var badge:=[]
	for p:Vector2 in [Vector2(.25,.5),Vector2(.375,.75),Vector2(.5,.94),
			Vector2(.625,.75),Vector2(.75,.5),Vector2(.625,.25),Vector2(.5,.06),
			Vector2(.375,.25),Vector2(.25,.5)]:
		badge.append(_flag_point(p.x,p.y)+Y*.003)
	m.cord(badge,[.012],hem,4)
	m.cord([_flag_point(.5,.25),_flag_point(.5,.5),_flag_point(.5,.75)],[.009,.027,.007],hem,4)
	for z:float in [-.104,.102,.307]:
		m.hoop(Vector3(.009,0,z),Z,.028,.009,m.gold,7,1.25)
	m.fold([[Vector3(-.005,.002,.387),Vector3(.009,.002,.347)],
		[Vector3(.136,.054,.391),Vector3(.116,.056,.356)],
		[Vector3(.253,.014,.412),Vector3(.247,.018,.381)],
		[Vector3(.382,-.034,.366),Vector3(.359,-.031,.343)]],Y*.009,[[m.silk]],red,scarlet)


static func _stone(m:Carver)->void:
	var umber:=Enamel.new("695c4d",.24,.02,.93)
	var gray:=Enamel.new("827773",.35,.02,.9)
	var slate:=Enamel.new("555356",.3,.04,.92)
	var worn:=Enamel.new("a69781",.36,.02,.85)
	var mineral:=Enamel.new("bdac8b",.31,.09,.72)
	var faces:=[umber,gray,slate,gray,umber,worn,gray]
	var rings:=[]
	# 各层断面各自偏心。穿过一侧的浅石英带向另一侧收尖。
	for j in 7:
		var a:=j*TAU/7.
		var w:float=.92+.087*sin(1.6+4.*a)
		var d:=Vector3(cos(a),sin(a)*.864,0)*w
		var u:=Vector3(cos(a+.21),sin(a+.21)*.844,0)*w
		var seam:float=.044-.083*d.x+.045*d.y
		rings.append([d*.286+Vector3(-.057,.027,-.38+.041*sin(3.*a)),
			u*(.406+.036*sin(a*3.))+Vector3(-.025,-.029,-.194+.062*cos(2.*a)),
			d*.466+Vector3(.017,-.018,seam),d*.46+Vector3(.018,-.017,seam+.017+.014*d.x),
			u*.314+Vector3(.082,.038,.342+.059*sin(a))])
	for j in 7:
		var l:Array=rings[j]
		var r:Array=rings[(j+1)%7]
		m.tri(Vector3(-.044,.056,-.5),l[0],r[0],faces[j],-Z)
		for i in 4:
			var base:Enamel=faces[(i+j)%7]
			var chip:Enamel=faces[(i+2*j+1)%7]
			m.tri(l[i],l[i+1],r[i+1],mineral if i==2 else base)
			m.tri(l[i],r[i+1],r[i],worn if i==2 else chip)
		m.tri(Vector3(.016,.119,.5),r[4],l[4],faces[(j+3)%7],Z)


static func _chunk(m:Carver)->void:
	# 泥质页岩。沿 XZ 逆时针排十二条断棱，依次为底缘、层理下唇、凹缝、
	# 翘起的外缘和风化肩。毫米坐标，最厚、最宽和两端的极值沿用旧石块。
	var p:=PackedVector3Array([
		Vector3(-73,-110,-358),Vector3(10,-148,-296),Vector3(119,-111,-322),
		Vector3(210,-124,-146),Vector3(191,-123,-16),Vector3(206,-106,87),
		Vector3(97,-134,199),Vector3(-28,-64,320),Vector3(-115,-102,259),
		Vector3(-139,-139,78),Vector3(-245,-124,-20),Vector3(-198,-111,-210),

		Vector3(-120,-56,-444),Vector3(13,-49,-346),Vector3(124,-46,-367),
		Vector3(293,-63,-186),Vector3(214,-81,-18),Vector3(232,-63,122),
		Vector3(90,-50,222),Vector3(-43,-23,448),Vector3(-168,-43,336),
		Vector3(-193,-33,104),Vector3(-316,-9,-21),Vector3(-241,-35,-260),

		Vector3(-111,-21,-405),Vector3(4,-11,-326),Vector3(131,-23,-352),
		Vector3(301,-28,-180),Vector3(201,-32,-21),Vector3(205,-11,96),
		Vector3(77,-20,217),Vector3(-51,-13,467),Vector3(-179,-14,350),
		Vector3(-165,17,92),Vector3(-277,24,-24),Vector3(-236,-6,-241),

		Vector3(-139,49,-500),Vector3(9,83,-394),Vector3(107,53,-399),
		Vector3(317,103,-205),Vector3(228,46,-28),Vector3(252,89,119),
		Vector3(93,75,253),Vector3(-52,27,500),Vector3(-185,64,375),
		Vector3(-203,132,117),Vector3(-336,92,-12),Vector3(-290,125,-299),

		Vector3(-117,125,-381),Vector3(-3,153,-318),Vector3(61,99,-288),
		Vector3(201,140,-126),Vector3(186,114,-24),Vector3(171,155,92),
		Vector3(78,151,207),Vector3(-49,104,324),Vector3(-140,119,260),
		Vector3(-173,164,96),Vector3(-246,143,-9),Vector3(-227,167,-182),

		# 顶面四个脊端和劈口两侧的错台，背面另有一条偏斜的短脊。
		Vector3(-66,193,-224),Vector3(108,151,-72),Vector3(-38,149,215),
		Vector3(-122,213,10),Vector3(-13,146,-22),Vector3(-47,191,-23),
		Vector3(60,-173,-120),Vector3(-35,-153,132)])
	var palette:=[
		Enamel.new("493f38",.26,.0,.98),Enamel.new("645851",.36,.0,.96),
		Enamel.new("766553",.45,.0,.93),Enamel.new("83786f",.42,.01,.91),
		Enamel.new("9b876f",.47,.01,.87),Enamel.new("af9a80",.44,.01,.83),
		Enamel.new("cbb699",.36,.02,.76)]
	# 深色沿凹缝逐段减淡，在露出新断面的尖角完全消失。
	var grain:=[
		2,1,3,4,2,1,3,2,3,4,2,2,
		3,2,2,5,3,2,2,5,3,2,3,5,
		0,0,1,4,2,0,1,4,3,0,0,1,
		5,4,3,5,1,4,3,6,4,2,4,3,
		4,6,3,4,3,6,4,5,3,4,6,3,
		5,3,4,5,1,5,2,3]
	var crown:=[60,60,61,61,61,61,62,62,62,63,63,60]
	var back:=[66,66,66,66,67,67,67,67,67,67,66,66]
	# 同一封闭外壳，侧壁 96 面、正面 22 面、背面 14 面。
	var facets:Array[Vector3i]=[
		Vector3i(60,61,64),Vector3i(61,62,64),Vector3i(60,64,65),
		Vector3i(64,62,65),Vector3i(60,65,63),Vector3i(65,62,63)]
	for j in 12:
		var k:=(j+1)%12
		for layer in 4:
			var a:=12*layer+j
			var b:=12*layer+k
			if (j+layer*3)%7 in [0,1,4]:
				facets.append(Vector3i(a,b,a+12))
				facets.append(Vector3i(b,b+12,a+12))
			else:
				facets.append(Vector3i(a,b,b+12))
				facets.append(Vector3i(a,b+12,a+12))
		facets.append(Vector3i(crown[j],48+j,48+k))
		if crown[j]!=crown[k]:
			facets.append(Vector3i(crown[j],48+k,crown[k]))
		facets.append(Vector3i(back[j],k,j))
		if back[j]!=back[k]:
			facets.append(Vector3i(back[j],back[k],k))

	# 风化面只在邻面朝向接近时柔化，夹层下探处、崩角和中央劈口保留硬棱。
	var mean:=PackedVector3Array()
	mean.resize(p.size())
	var normals:=PackedVector3Array()
	for f in facets:
		var n:Vector3=(p[f.z]-p[f.x]).cross(p[f.y]-p[f.x]).normalized()
		normals.append(n)
		for corner in 3:
			mean[f[corner]]+=n
	for i in facets.size():
		var f:=facets[i]
		var n:=normals[i]
		for corner in 3:
			var v:int=f[corner]
			var local:=mean[v].normalized()
			var wear:=.52*smoothstep(.51,.96,n.dot(local))
			if grain[v]==6 or (v>=24 and v<36) or i in [2,3]:
				wear*=.18
			m.put(p[v]*.001,n.lerp(local,wear).normalized(),palette[grain[v]])


static func _prism(m:Carver,start:Vector3,tip:Vector3,r:float,roll:float,tones:Array)->void:
	var dir:Vector3=(tip-start).normalized()
	var side:=dir.cross(X).normalized()
	var right:=side.cross(dir)
	var rings:=[]
	for j in 6:
		var a:=TAU*j/6.+roll
		var d:Vector3=(right*cos(a)+side*sin(a))*r
		rings.append([start+d*.48,start.lerp(tip,.161)+d*.982,
			start.lerp(tip,.194+.025*sin(a))+d,
			start.lerp(tip,.718+.082*sin(a+.34))+d*.792])
	for j in 6:
		var l:Array=rings[j]
		var h:Array=rings[(j+1)%6]
		m.tri(start,l[0],h[0],tones[0],-dir)
		m.quad(l[0],l[1],h[1],h[0],tones[j%2])
		m.quad(l[1],l[2],h[2],h[1],tones[4 if j%3!=0 else 3])
		m.quad(l[2],l[3],h[3],h[2],tones[1+j%3])
		m.tri(l[3],tip,h[3],tones[4-j%3])


static func _crystal(m:Carver)->void:
	var tones:=[Enamel.new("29628e",.65,.14,.29),Enamel.new("549cc4",.72,.11,.19),
		Enamel.new("91d3e6",.71,.09,.14),Enamel.new("cef4f5",.69,.08,.16),
		Enamel.new("efffff",.48,.06,.12)]
	_prism(m,Z*(-.5),Z*.5,.161,.16,tones)
	_prism(m,Vector3(-.066,.001,-.395),Vector3(-.311,.056,.125),.104,.29,tones)
	_prism(m,Vector3(.055,-.023,-.361),Vector3(.254,-.084,-.021),.076,-.39,tones)


static func _gear(m:Carver)->void:
	# 锥齿间留齿槽，轮毂有贯通轴孔，铜辐间可以直接看穿。
	var steel:=Enamel.new("647786",.28,.75,.39)
	m.turn(O,Y,[Vector2(.31,-.046),Vector2(.377,-.046),Vector2(.393,-.028),
		Vector2(.393,.028),Vector2(.377,.046),Vector2(.31,.046),Vector2(.31,-.046)],
		[m.iron,steel,m.iron,m.steel,steel,m.iron],24)
	for j in 12:
		var a:=j*TAU/12.
		var d:=Vector2(cos(a),sin(a))
		var side:=Vector2(-d.y,d.x)
		m.plate([d*.374-side*.073,d*.493-side*.044,d*.493+side*.044,d*.374+side*.073],
			-.041,.041,.129,m.iron,m.steel,steel)
		if j%3==0:
			m.plate([d*.101-side*.062,d*.324-side*.041,d*.324+side*.041,d*.101+side*.062],
				-.029,.029,.136,m.bronze,m.glint,m.gold)
			m.bead(Vector3(.345*d.x,.044,.345*d.y),Y,.021,.02,m.gold,5)
	m.turn(O,Y,[Vector2(.062,-.068),Vector2(.119,-.068),Vector2(.136,-.048),
		Vector2(.136,.048),Vector2(.119,.068),Vector2(.079,.068),
		Vector2(.062,.052),Vector2(.062,-.068)],
		[m.bronze,m.gold,m.bronze,m.glint,m.gold,m.glint,m.deep],12)


static func _lotus(m:Carver)->void:
	var base:=Enamel.new("c05370",.67,.0,.58)
	var pink:=Enamel.new("ee91a0",.8,.0,.51)
	var light:=Enamel.new("ffcebf",.77,.0,.46)
	var pale:=Enamel.new("fff1d9",.68,.0,.51)
	var calyx:=Enamel.new("55784a",.42,.0,.62)
	var pollen:=Enamel.new("f7b337",.32,.04,.56)
	var bud:=Enamel.new("e58a29",.29,.0,.59)
	# 八枚平展的外瓣围住六枚竖起的内瓣。花缘反翘，光从瓣间的空隙透出。
	for layer in 2:
		var n:=8 if layer==0 else 6
		var shape:=[Vector3(.027,.04,-.126),Vector3(.224,.133,-.139),
			Vector3(.382,.117,-.061),Vector3(.5,.004,.046)]
		if layer==1:
			shape=[Vector3(.027,.042,-.11),Vector3(.167,.128,-.038),
				Vector3(.273,.11,.086),Vector3(.325,.004,.228)]
		for j in n:
			var a:=TAU*j/n+.368*layer
			var out:=Vector3(sin(a),0,cos(a))
			var side:=Vector3(cos(a),0,-sin(a))
			var rows:=[]
			for q:Vector3 in shape:
				var p:=out*q.x+Y*(q.z+.009*sin(3.*a)*q.x)
				var w:float=q.y
				rows.append([p-side*w+Y*(.355*w),p,p+side*w+Y*(.261*w)])
			var colors:=[[base,pink],[light,pink],[pale,light]] if layer==0 else [[pink,light],[pale,light],[light,pink]]
			m.fold(rows,Y*.016,colors,base if layer==0 else pink,pink)
	m.turn(O,Y,[Vector2(0,-.194),Vector2(.093,-.182),Vector2(.159,-.123),
		Vector2(.083,-.079),Vector2(.115,.053),Vector2(.105,.072),Vector2(0,.083)],
		[calyx,calyx,calyx,bud,pollen,pollen],10)
	for j in 7:
		var a:=TAU*j/7.
		var d:=Vector3(cos(a),0,sin(a))
		m.bead(Y*.079+d*.067,Y,.019,.016,bud,4)
		m.cord([Y*(-.042)+d*.091,Y*.047+d*.131,Y*.097+d*.138],[.009,.01,.016],pollen,3)


static func _blade(m:Carver,start:Vector3,tip:Vector3,width:float,bow:Vector3,
		light:Enamel,dark:Enamel)->void:
	# 狭长的竹叶、苇叶用两个菱形截面封口，叶脊和背部有不同的斜率。
	var axis:Vector3=(tip-start).normalized()
	var side:Vector3=Y.cross(axis).normalized()
	var up:Vector3=axis.cross(side)
	var a:=start.lerp(tip,.329)+bow*.821
	var b:=start.lerp(tip,.686)+bow
	var lo:=[]
	var hi:=[]
	for v:Vector3 in [side,up*.33,-side,-up*.146]:
		lo.append(a+v*width)
		hi.append(b+v*(width*.695))
	for j in 4:
		var k:=(j+1)%4
		var tone:Enamel=light if j<2 else dark
		m.tri(start,lo[j],lo[k],tone)
		m.quad(lo[j],hi[j],hi[k],lo[k],light if j==1 else dark)
		m.tri(hi[j],tip,hi[k],tone)


static func _bamboo(m:Carver)->void:
	var dark:=Enamel.new("325c3b",.52,.0,.62)
	var green:=Enamel.new("649445",.62,.0,.47)
	var lit:=Enamel.new("a2bd56",.61,.0,.48)
	var node:=Enamel.new("d7c879",.44,.0,.61)
	m.turn(O,Z,[Vector2(0,-.5),Vector2(.046,-.5),Vector2(.04,-.438),
		Vector2(.038,-.271),Vector2(.039,-.244),Vector2(.032,-.032),Vector2(.033,-.003),
		Vector2(.028,.189),Vector2(.03,.211),Vector2(.021,.402),Vector2(.017,.492),Vector2(0,.5)],
		[node,dark,green,lit,green,lit,green,lit,green,dark,node],8)
	for v:Vector2 in [Vector2(-.258,.041),Vector2(-.019,.036),Vector2(.197,.031),Vector2(.402,.024)]:
		m.hoop(Z*v.x,Z,v.y,.009,node,8)
	var right:=Vector3(.183,.015,-.031)
	var left:=Vector3(-.151,.014,.188)
	var top:=Vector3(.107,-.023,.319)
	m.cord([Z*(-.256),Vector3(.071,.02,-.144),right,Vector3(.226,.036,.094)],
		[.021,.015,.011,.007],green,5)
	m.cord([Z*(-.016),left,Vector3(-.184,.019,.298)],[.016,.011,.006],dark,5)
	m.cord([Z*.194,top],[.014,.007],green,5)
	_blade(m,right,Vector3(.378,.034,-.236),.033,Vector3(.025,.012,.029),lit,green)
	_blade(m,right,Vector3(.434,.028,-.031),.038,Vector3(.0,.034,.06),green,dark)
	_blade(m,Vector3(.226,.036,.094),Vector3(.352,.003,.302),.027,Vector3(-.019,.032,.015),lit,green)
	_blade(m,left,Vector3(-.38,-.001,-.077),.044,Vector3(-.041,.041,0.),lit,dark)
	_blade(m,left,Vector3(-.449,.021,.151),.034,Vector3(.0,.024,.044),green,dark)
	_blade(m,Vector3(-.184,.019,.298),Vector3(-.276,.047,.475),.026,Vector3(-.014,.021,.0),lit,green)
	_blade(m,top,Vector3(.284,-.031,.405),.03,Vector3(.0,.035,.022),green,dark)
	_blade(m,top,Vector3(.163,.009,.486),.023,Vector3(-.016,.033,.0),lit,green)


# 老藤有两道反弯。横截面沿茎运输，深沟绕着浅色木筋缓慢转动，梢头露青皮。
static func _rind(m:Carver,path:Array,radii:Array,bark:Array)->void:
	const RIDGES:=[1.07,.88,.98,1.06,.87,1.05,.97,.91,1.08,.96]
	const PAINT:=[2,0,1,3,0,1,2,0,3,1]
	var prev:=PackedVector3Array()
	var outside:=PackedVector3Array()
	var right:=X
	for i in path.size():
		var p:Vector3=path[i]
		var end:bool=i==0 or i==path.size()-1
		var axis:Vector3=Z if end else (path[i+1]-path[i-1]).normalized()
		var across:=axis.cross(right).normalized()
		right=across.cross(axis)
		var ring:=PackedVector3Array()
		var normals:=PackedVector3Array()
		for j in 10:
			var angle:=TAU*j/10.+i*.113+.064*sin(i*.69)
			var normal:=right*cos(angle)+across*sin(angle)
			ring.append(p+normal*float(radii[i])*float(RIDGES[j]))
			normals.append(normal)
		for j in 10:
			var k:=(j+1)%10
			if end:m.tri(p,ring[j],ring[k],bark[2],-Z if i==0 else Z)
			if i==0:continue
			var coat:Enamel=bark[PAINT[j]]
			if i>=12 and (j+i)%3==1:coat=bark[4]
			m.tri(prev[j],ring[j],ring[k],coat,outside[j],normals[j],normals[k])
			m.tri(prev[j],ring[k],prev[k],coat,outside[j],normals[k],outside[k])
		prev=ring
		outside=normals


# 刺根与树皮连在一起，先顺生、后反钩。扁圆的基部沿弯钩逐层收成五棱白尖。
static func _prickle(m:Carver,base:Vector3,tip:Vector3,radius:float,horn:Array)->void:
	var radial:=Vector3(tip.x-base.x,tip.y-base.y,.0).normalized()
	var across:=Z.cross(radial)
	var a:=base+radial*.085+Z*.056
	var b:=tip-radial*.028+Z*.126
	var prev:=PackedVector3Array()
	const T:=[.0,.24,.48,.695,.857]
	const WIDTH:=[.68,.87,.58,.348,.147]
	for i in T.size():
		var t:float=T[i]
		var p:=base.bezier_interpolate(a,b,tip,t)
		var axis:=base.bezier_derivative(a,b,tip,t).normalized()
		var arch:=axis.cross(across)
		var r:float=radius*WIDTH[i]
		var ring:=PackedVector3Array()
		for j in 5:
			var angle:=TAU*j/5.
			ring.append(p+(across*(.68*cos(angle))+arch*sin(angle))*r)
		for j in 5:
			var k:=(j+1)%5
			if i==0:
				m.tri(p,ring[j],ring[k],horn[0],-axis)
			else:
				m.quad(prev[j],ring[j],ring[k],prev[k],horn[i-1])
			if i==T.size()-1:
				m.tri(ring[j],tip,ring[k],horn[3])
		prev=ring


static func _tendril(m:Carver,start:Vector3,side:Vector3,paint:Enamel)->void:
	# 由粗到细卷一圈又四分之一，末梢离开起卷平面。
	var path:=[start]
	var radii:=[.019]
	var center:=start+side*.073+Z*.146
	var front:=Z.cross(side)
	for j in 15:
		var t:=j/14.
		var angle:=TAU*(1.275*t-.25)
		var r:=lerpf(.104,.018,t)
		path.append(center+(side*cos(angle)+Z*sin(angle))*r+front*(.054*t))
		radii.append(lerpf(.014,.003,t))
	m.cord(path,radii,paint,4)


static func _briar(m:Carver)->void:
	var bark:=[Enamel.new("402b20",.08,.0,.96),Enamel.new("674029",.12,.0,.88),
		Enamel.new("8a5c34",.14,.0,.84),Enamel.new("b48148",.17,.0,.78),Enamel.new("637038",.27,.0,.76)]
	var horn:=[bark[1],Enamel.new("a86133",.095,.0,.71),Enamel.new("dcab6c",.10,.0,.54),
		Enamel.new("fff0c6",.08,.0,.46)]
	var green:=Enamel.new("4b702d",.31,.0,.77)
	var light:=Enamel.new("a2b74c",.39,.0,.63)
	var fern:=Enamel.new("809440",.32,.0,.72)
	# 首尾截面垂直 Z，叶尖限定成对的横向边界。归中后根与梢仍在 (0,0,±.5)。
	var path:=[Z*(-.5),Vector3(.011,-.011,-.433),Vector3(.061,-.014,-.384),
		Vector3(.105,.021,-.339),Vector3(.106,.056,-.286),Vector3(.058,.076,-.235),
		Vector3(-.046,.062,-.177),Vector3(-.119,.013,-.092),Vector3(-.129,-.043,-.025),
		Vector3(-.083,-.067,.032),Vector3(.026,-.064,.106),Vector3(.111,-.021,.163),
		Vector3(.133,.03,.23),Vector3(.101,.071,.289),Vector3(.03,.074,.348),
		Vector3(-.034,.04,.406),Vector3(-.025,.015,.461),Z*.5]
	_rind(m,path,[.078,.063,.055,.061,.054,.057,.046,.055,.049,
		.046,.038,.047,.039,.042,.034,.033,.021,.012],bark)
	_prickle(m,path[3],Vector3(.309,.054,-.427),.063,horn)
	_prickle(m,path[5],Vector3(-.013,.245,-.297),.052,horn)
	_prickle(m,path[7],Vector3(-.309,.039,-.200),.066,horn)
	_prickle(m,path[9],Vector3(-.04,-.245,-.031),.056,horn)
	_prickle(m,path[11],Vector3(.281,-.101,.056),.052,horn)
	_prickle(m,path[13],Vector3(.139,.201,.188),.044,horn)
	_prickle(m,path[15],Vector3(-.184,.072,.314),.041,horn)
	_tendril(m,path[8],Vector3(-1.,-.43,.0).normalized(),bark[2])
	_tendril(m,path[11],Vector3(1.,-.29,.0).normalized(),bark[4])
	_blade(m,path[4],Vector3(.337,-.043,-.268),.064,Vector3(.018,.029,.024),fern,green)
	_blade(m,path[5],Vector3(.127,.266,-.126),.061,Vector3(-.032,.01,.023),light,green)
	_blade(m,path[6],Vector3(-.224,.145,-.261),.054,Vector3(-.022,.029,.019),fern,green)
	_blade(m,path[8],Vector3(-.337,-.108,.047),.063,Vector3(-.019,-.021,.027),light,green)
	_blade(m,path[9],Vector3(-.141,-.266,.143),.071,Vector3(.013,-.015,.019),fern,green)
	_blade(m,path[10],Vector3(.069,-.19,.226),.044,Vector3(.027,-.009,.019),light,green)
	_blade(m,path[13],Vector3(.278,.169,.384),.065,Vector3(.016,.015,-.026),light,green)
	_blade(m,path[15],Vector3(-.216,.011,.465),.052,Vector3(.014,.029,-.015),fern,green)
	# 叶腋处各留一枚尚未舒展的芽，赤褐苞鳞和黄绿芽心分层。
	for i:int in [6,10,14]:
		var axis:=Vector3(cos(i*1.43),sin(i*1.43),.74).normalized()
		m.turn(path[i],axis,[Vector2(.0,.0),Vector2(.032,.031),Vector2(.036,.064),
			Vector2(.021,.089),Vector2(.0,.117)],[bark[1],bark[2],fern,light],5,.81)


static func _reed(m:Carver)->void:
	var stalk:=Enamel.new("b79b56",.42,.0,.67)
	var dry:=Enamel.new("ddbd77",.6,.0,.73)
	var fluff:=Enamel.new("f6e3b7",.62,.0,.8)
	var shade:=Enamel.new("8e713e",.42,.0,.74)
	var green:=Enamel.new("93a05b",.5,.0,.58)
	var shaft:=[Vector3(-.047,0,-.5),Vector3(-.029,.001,-.317),Vector3(-.021,.018,-.162),
		Vector3(-.004,.026,.047),Vector3(.03,.019,.177),Vector3(.078,0,.31),
		Vector3(.158,-.011,.5)]
	m.cord(shaft,[.014,.014,.011,.01,.009,.007,.002],stalk,5)
	_blade(m,shaft[1],Vector3(-.276,.061,.13),.026,Vector3(-.015,.059,.021),green,shade)
	_blade(m,shaft[2],Vector3(.258,.039,-.168),.024,Vector3(-.012,-.014,.124),dry,green)
	_blade(m,shaft[3],Vector3(-.168,.008,.294),.017,Vector3(.013,.042,.012),dry,shade)
	# 分枝的穗轴从下向上逐级收短，各小穗有两段膨大的颖壳和延伸的芒尖。
	for j in 11:
		var t:=j/10.
		var a:=j*2.399963
		var root:Vector3=shaft[4].lerp(shaft[5],t*2.) if t<.5 else shaft[5].lerp(shaft[6],(t-.5)*1.18)
		var dir:=Vector3(cos(a),sin(a),0)*(.087-.048*t)+Vector3(.051,0,.156-.08*t)
		var length_s:=dir.length()
		var r:=.018-.007*t
		m.turn(root,dir,[Vector2(0,0),Vector2(r*.32,length_s*.235),
			Vector2(r,length_s*.46),Vector2(r*.7,length_s*.693),Vector2(0,length_s)],
			[stalk,dry,fluff,fluff if j%3!=0 else dry],4)


static func _scale(m:Carver)->void:
	var shadow:=Enamel.new("2b3c48",.36,.68,.49)
	var blue:=Enamel.new("4d7085",.42,.69,.37)
	var steel:=Enamel.new("87a2ae",.38,.73,.29)
	var thong:=Enamel.new("80492f",.24,.0,.69)
	var rows:=[]
	# 护甲片由两侧向脊线隆起，前端收尖，金边在片尾汇成一条扣带。
	for v:Vector3 in [Vector3(-.457,.25,.047),Vector3(-.397,.289,.061),
			Vector3(-.263,.305,.088),Vector3(-.207,.308,.099),Vector3(.131,.286,.124),
			Vector3(.312,.177,.081),Vector3(.5,.007,.018)]:
		var row:=[]
		for x:float in [-1.,-.89,-.184,0.,.184,.89,1.]:
			var ridge:float=(1.-absf(x))*.706+(1.-x*x)*.294
			row.append(Vector3(v.y*x,v.z*ridge,v.x))
		rows.append(row)
	m.fold(rows,Y*.046,[[m.bronze,m.gold,m.glint,m.gold,m.gold,m.bronze],
		[m.gold,shadow,blue,shadow,shadow,m.bronze],[m.glint,m.bronze,m.gold,m.gold,m.bronze,m.gold],
		[m.gold,blue,steel,blue,shadow,m.bronze],[m.glint,blue,steel,blue,shadow,m.gold],
		[m.glint,steel,m.glint,steel,blue,m.gold]],shadow,m.bronze)
	for k:float in [-1.,1.]:
		var pin:=Vector3(.173*k,.042,-.331)
		m.bead(pin,Y,.047,.029,m.gold,7)
		m.bead(Vector3(.215*k,.029,-.157),Y,.021,.018,m.glint,5)
		m.cord([pin,Vector3(.176*k,.057,-.431),Vector3(.159*k,.014,-.495),
			Vector3(.156*k,-.05,-.414),Vector3(.174*k,-.017,-.331)],
			[.017,.026,.022,.025,.019],thong,5)
		m.cord([Vector3(.208*k,.039,-.128),Vector3(.169*k,.057,.103),
			Vector3(.058*k,.071,.291)],[.011,.014,.005],m.steel,4)
