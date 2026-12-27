extends "res://chronicle/terrain/atelier.gd"
## 秦明的雷钉从尖端沿 +Y 打出截角方杆，侧刃、束线、八棱钉帽共用一组索引。
const INLAY:=1
const BLACK:=2
const SILK:=5
const STEEL:=6
const CUT:=7
const SPARK:=8
const BARB:=12
const BARB_EDGE:=13
const BARB_BACK:=14
const BRASS:=Color("c88a45")
const BLUE:=Color("334866")
const SILVER:=Color("a9c8d8")
const DARK_IRON:=Color("232731")
const COIL:=Color("9d3126")
const ICE:=Color("98e1fa")
const HEAD:=1.279

func _square()->void:
	var corners:=[Vector3(-.57,.0,1.),Vector3(.57,.0,1.),Vector3(1.,.0,.57),Vector3(1.,.0,-.57),
		Vector3(.57,.0,-1.),Vector3(-.57,.0,-1.),Vector3(-1.,.0,-.57),Vector3(-1.,.0,.57)]
	for i in 8:
		var u:Vector3=corners[i]
		var v:Vector3=corners[(i+1)%8]
		var foot:=Vector3.UP*.384
		var neck:=Vector3.UP*.91
		var chamfer:=i%2==1
		panel(u*.003,v*.003,foot+v*.095,foot+u*.095,SILVER if chamfer else BLUE,CUT if chamfer else STEEL)
		panel(foot+u*.095,foot+v*.095,neck+v*.114,neck+u*.114,SILVER if chamfer else BLUE,CUT if chamfer else STEEL)
		if not chamfer:
			var normal:=(u+v)*.5
			beam(foot+normal*.094,neck+normal*.116,.024,.017,ICE,SPARK)

func _barb(a:float)->void:
	var out:=Vector3(sin(a),.0,cos(a))
	var side:=Vector3.UP.cross(out)
	var root:=Vector3.UP*1.037+out*.067
	var bevel:=root+out*.123-Vector3.UP*.096
	var middle:=root+out*.042-Vector3.UP*.117
	var tip:=Vector3.UP*.676+out*.238
	for s:float in [-1.,1.]:
		var r:=side*.047*s
		var spine:=root+r
		var low:=middle+r
		var ridge:=bevel+r*.3
		var point:=tip+r*.031
		if s<0.:
			panel(spine,low,point,ridge,BLUE,BARB)
			panel(ridge,point,tip,bevel,SILVER,BARB_EDGE)
			panel(middle,tip,point,low,DARK_IRON,BARB_BACK)
		else:
			panel(ridge,point,low,spine,BLUE,BARB)
			panel(bevel,tip,point,ridge,SILVER,BARB_EDGE)
			panel(low,point,tip,middle,DARK_IRON,BARB_BACK)
	beam(bevel,tip,.019,.019,SILVER,BARB_EDGE)

func _cap(n:int,fine:bool)->void:
	# 承力平台之上是深槽与一块内嵌的折雷，倾斜后钉帽仍有完整的顶面。
	turn(Vector3.ZERO,[[1.014,.124],[1.076,.221],[1.099,.247]],BLUE,STEEL,n)
	turn(Vector3.ZERO,[[1.097,.238],[1.11,.279],[1.138,.277],[1.149,.245]],BRASS,INLAY,n)
	turn(Vector3.ZERO,[[1.148,.24],[1.177,.249],[1.183,.281],[1.22,.295]],DARK_IRON,STEEL,n)
	turn(Vector3.ZERO,[[1.219,.295],[1.264,.266],[1.271,.217]],SILVER,CUT,n)
	turn(Vector3.ZERO,[[1.271,.217],[1.256,.201],[1.253,.001]],DARK_IRON,BLACK,n)
	if fine:
		turn(Vector3.ZERO,[[1.242,.191],[1.266,.183],[1.267,.167],[1.244,.161]],BRASS,INLAY,n)
		for i in 4:
			var a:=i*PI*.5
			var d:=Vector3(sin(a),.0,cos(a))
			turn(d*.235,[[1.254,.021],[1.277,.023],[1.289,.009]],BRASS,INLAY,6)
			# 侧面剖开四个放电槽，跨过压在钉帽下的铜箍。
			var axis:=Basis(Vector3.UP,a+PI*.125)
			block(axis.z*.259+Vector3.UP*1.176,Vector3(.071,.091,.023),DARK_IRON,BLACK,axis)
			block(axis.z*.273+Vector3.UP*1.177,Vector3(.029,.066,.013),ICE,SPARK,axis)
	var crown:=Vector3.UP*HEAD
	var trace:=[Vector3(.056,.0,-.142),Vector3(-.058,.0,-.012),Vector3(.055,.0,.011),Vector3(-.063,.0,.143)]
	for i in 3:
		beam(crown+trace[i],crown+trace[i+1],.047,.019,ICE,SPARK)

func pin(fine:bool)->ArrayMesh:
	_square()
	turn(Vector3.ZERO,[[.812,.092],[.841,.151],[.884,.15],[.888,.118]],BRASS,INLAY,8)
	turn(Vector3.ZERO,[[.886,.141],[.934,.148],[1.089,.124]],COIL,SILK,8)
	turn(Vector3.ZERO,[[.984,.142],[.996,.172],[1.023,.175],[1.033,.136]],ICE,SPARK,8)
	if fine:
		# 双股斜缠，转到侧面时仍有线脚跨过红漆。
		for j in 2:
			var path:=[]
			for k in 13:
				var t:=float(k)/12.
				var a:=TAU*t+PI*j
				var spoke:=Vector3(sin(a),.0,cos(a))
				var mid:=Vector3.UP*(.878+.108*t)+spoke*.145
				var row:=PackedVector3Array()
				for i in 5:
					var phi:=TAU*i/5.
					row.append(mid+(-Vector3.UP*sin(phi)+spoke*cos(phi))*.014)
				path.append(row)
			grid(path,Color("ca4824"),SILK,true)
		turn(Vector3.ZERO,[[1.039,.132],[1.05,.159],[1.067,.132]],BRASS,INLAY,10)
	for i in 4:_barb(PI*.5*i)
	_cap(8,fine)
	return finish()

# 电枝用折转的棱柱。沿本地 +Z 从钉头接到地面，横截面由实心亮脊过渡到蓝晕。
func _conductor(route:Array,branch:bool)->void:
	var profile:=[Vector2(-1.,.0),Vector2(-.124,.26),Vector2(.124,.26),
		Vector2(1.,.0),Vector2(.124,-.26),Vector2(-.124,-.26)]
	for row in route.size():
		var p:Vector3=route[row]
		# 以折点两侧的单位切线平分截面。急弯处仍有实体厚度，转镜后不会退成单线。
		var before:Vector3=route[maxi(0,row-1)]
		var after:Vector3=route[mini(route.size()-1,row+1)]
		var tangent:=(before.direction_to(p)+p.direction_to(after)).normalized()
		var x:=Vector3.UP.cross(tangent).normalized()
		var y:=tangent.cross(x)
		for k in profile.size():
			var step:Vector2=profile[k]
			var arm:=x*step.x+y*step.y
			var index:=points.size()
			points.append(p+arm*.012)
			tags.append(Vector2(step.x,step.y+(2. if branch else .0)))
			colors.append(Color.WHITE)
			normals.append(arm.normalized())
			if row<route.size()-1:
				var next:=index+1 if k<profile.size()-1 else index+1-profile.size()
				_quad(index,index+profile.size(),next+profile.size(),next)

func fork()->ArrayMesh:
	var route:=[Vector3.ZERO,Vector3(.043,.021,.119),Vector3(-.177,-.023,.282),
		Vector3(.021,.037,.394),Vector3(-.086,-.071,.468),Vector3(.151,.021,.622),
		Vector3(.083,-.046,.697),Vector3(.161,.015,.817),Vector3(.032,.033,.941),Vector3.BACK]
	_conductor(route,false)
	_conductor([route[4],Vector3(-.227,-.042,.553),Vector3(-.212,-.067,.607),
		Vector3(-.346,-.011,.669),Vector3(-.379,.042,.832)],true)
	return finish()
