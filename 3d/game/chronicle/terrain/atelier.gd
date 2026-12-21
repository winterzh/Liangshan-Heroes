extends RefCounted
## Small authored market and waterside assemblies. Units are metres.
## One indexed surface per object, sharing the village material tags.
const WOOD:=10
const TILE:=11
const PLASTER:=12
const STONE:=13
const METAL:=14
const LAMP:=15
const PAPER:=16
const CLOTH:=17
const ELM:=Color("7d5239")
const ASH:=Color("a37957")
const TEA:=Color("593c31")
const DARK:=Color("3a2d2a")
const RED:=Color("91463b")
const CREAM:=Color("cbb491")
const INDIGO:=Color("406465")
const GILT:=Color("ae8d56")
var points:=PackedVector3Array()
var normals:=PackedVector3Array()
var colors:=PackedColorArray()
var tags:=PackedVector2Array()
var faces:=PackedInt32Array()
var weights:=PackedFloat32Array()
var bones:=PackedInt32Array()
var joint:=-1
var blend_joint:=0
var blend:=.0

func vertex(p:Vector3,n:Vector3,c:Color,tag:int,u:=.5,v:=.5) -> void:
	points.append(p)
	normals.append(n)
	var dye:=c.srgb_to_linear()
	dye.a=1.
	colors.append(dye)
	tags.append(Vector2(float(tag)+.11+.78*u,v))
	if joint>=0:
		bones.append_array(PackedInt32Array([joint,blend_joint,0,0]))
		weights.append_array(PackedFloat32Array([1.-blend,blend,.0,.0]))

func _quad(a:int,b:int,c:int,d:int) -> void:
	faces.append_array(PackedInt32Array([a,c,b,a,d,c]))

func panel(a:Vector3,b:Vector3,c:Vector3,d:Vector3,dye:Color,tag:=WOOD) -> void:
	var i:=points.size()
	var n:=(b-a).cross(d-a).normalized()
	vertex(a,n,dye,tag,0.,0.)
	vertex(b,n,dye,tag,1.,0.)
	vertex(c,n,dye,tag,1.,1.)
	vertex(d,n,dye,tag,0.,1.)
	_quad(i,i+1,i+2,i+3)

func block(center:Vector3,span:Vector3,dye:Color,tag:=WOOD,orientation:=Basis.IDENTITY) -> void:
	var a:=orientation.x*span.x*.5
	var b:=orientation.y*span.y*.5
	var c:=orientation.z*span.z*.5
	panel(center-a-b+c,center+a-b+c,center+a+b+c,center-a+b+c,dye,tag)
	panel(center+a-b-c,center-a-b-c,center-a+b-c,center+a+b-c,dye,tag)
	panel(center+a-b+c,center+a-b-c,center+a+b-c,center+a+b+c,dye,tag)
	panel(center-a-b-c,center-a-b+c,center-a+b+c,center-a+b-c,dye,tag)
	panel(center-a+b+c,center+a+b+c,center+a+b-c,center-a+b-c,dye,tag)
	panel(center-a-b-c,center+a-b-c,center+a-b+c,center-a-b+c,dye,tag)

func beam(a:Vector3,b:Vector3,w:float,h:float,dye:Color,tag:=WOOD) -> void:
	var d:=(b-a).normalized()
	var across:=Vector3.UP if absf(d.y)<.99 else Vector3.BACK
	var x:=across.cross(d).normalized()
	block((a+b)*.5,Vector3(w,h,a.distance_to(b)),dye,tag,Basis(x,d.cross(x),d))

func grid(rows:Array,dye:Color,tag:int,wrap:=false,bands:=PackedFloat32Array()) -> void:
	var width:int=rows[0].size()
	var n:=rows.size()
	var start:=points.size()
	for row in n:
		var line:PackedVector3Array=rows[row]
		var tint:=dye*(bands[row] if not bands.is_empty() else 1.)
		for i in width:
			var next:=(i+1)%width if wrap else mini(width-1,i+1)
			var before:=(i+width-1)%width if wrap else maxi(0,i-1)
			var along:Vector3=line[next]-line[before]
			var up:Vector3=rows[mini(row+1,n-1)][i]-rows[maxi(row-1,0)][i]
			vertex(line[i],along.cross(up).normalized(),tint,tag,float(i)/width,float(row)/(n-1))
			if row<n-1 and (wrap or i<width-1):
				var a:=start+row*width
				_quad(a+i,a+next,a+width+next,a+width+i)

func turn(base:Vector3,profile:Array,dye:Color,tag:int,n:=10,scale_z:=1.,flute:=.0) -> void:
	var rows:=[]
	for pair in profile:
		var line:=PackedVector3Array()
		for i in n:
			var a:=TAU*i/n
			var radius:float=pair[1]*(1.+flute*cos(6.*a))
			line.append(base+Vector3(sin(a)*radius,pair[0],cos(a)*radius*scale_z))
		rows.append(line)
	grid(rows,dye,tag,true)

func finish() -> ArrayMesh:
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_TEX_UV]=tags
	data[Mesh.ARRAY_INDEX]=faces
	if not weights.is_empty():
		assert(weights.size()==points.size()*4)
		data[Mesh.ARRAY_BONES]=bones
		data[Mesh.ARRAY_WEIGHTS]=weights
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func standard() -> ArrayMesh:
	turn(Vector3.ZERO,[[-.38,.091],[.16,.084],[2.89,.059],[3.696,.045],[3.749,.006]],ELM,WOOD)
	for y:float in [.13,2.721,3.54]:
		turn(Vector3.UP*y,[[-.04,.086],[.037,.086],[.048,.042]],GILT,METAL)
	for i in 4:
		var angle:=.784+i*PI*.5
		var toe:=Vector3(sin(angle)*.314,.016,cos(angle)*.314)
		beam(toe,Vector3.UP*.62,.075,.071,TEA)
	return finish()

func signboard() -> ArrayMesh:
	turn(Vector3.ZERO,[[-.16,.081],[1.613,.069],[1.649,.012]],TEA,WOOD,8)
	block(Vector3(0,1.312,.09),Vector3(1.93,.556,.119),ELM)
	block(Vector3(0,1.312,.153),Vector3(1.83,.474,.037),Color("233b3a"))
	for side:float in [-1.,1.]:
		block(Vector3(0,1.312+side*.249,.149),Vector3(1.91,.046,.061),ASH)
		block(Vector3(side*.934,1.312,.151),Vector3(.052,.523,.059),ASH)
		beam(Vector3(0,.757,0),Vector3(side*.571,1.112,.046),.048,.061,ELM)
	return finish()

func wall() -> ArrayMesh:
	# Reusable two-metre masonry courses and crenellations.
	block(Vector3(.0,.595,.0),Vector3(2.,3.03,1.607),Color("605e54"),STONE)
	for j in 6:
		var cuts:=[-1.,-.27,.482,1.] if j%2==0 else [-1.,-.631,.193,.821,1.]
		for i in range(cuts.size()-1):
			var span:float=cuts[i+1]-cuts[i]
			var x:float=(cuts[i+1]+cuts[i])*.5
			var dye:=Color("87847b")*(.91+.043*sin(17.53*i+6.72*j)+.013*j)
			block(Vector3(x,.121+.357*j,0),Vector3(span-.012,.349,1.844-.026*j),dye,STONE)
	block(Vector3(0,2.119,0),Vector3(2.,.158,1.927),Color("9c9581"),STONE)
	for side:float in [-1.,1.]:
		block(Vector3(0.,2.333,side*.762),Vector3(2.,.338,.316),Color("78756a"),STONE)
		for offset:float in [-.491,.509]:
			block(Vector3(offset,2.64,side*.762),Vector3(.672,.427,.327),Color("8b887f"),STONE)
			block(Vector3(offset,2.882,side*.762),Vector3(.743,.092,.416),Color("aea591"),STONE)
	return finish()

func gate_leaf() -> ArrayMesh:
	for j in 5:
		block(Vector3(.096+j*.195,1.039,0),Vector3(.189,2.074,.112),ELM*(.92+.083*cos(2.75*j)))
	for y:float in [.232,1.094,1.824]:
		block(Vector3(.479,y,0),Vector3(.978,.104,.168),TEA)
		for x:float in [.084,.522,.846]:
			block(Vector3(x,y,.089),Vector3(.051,.044,.032),GILT,METAL)
	return finish()

func clothes_post() -> ArrayMesh:
	block(Vector3(0,2.332,0),Vector3(2.61,.24,.73),TEA)
	block(Vector3(0,2.534,0),Vector3(2.914,.139,1.164),Color("485452"),TILE)
	for x:float in [-1.046,1.046]:
		turn(Vector3(x,0,0),[[-.19,.154],[.243,.154],[.298,.122]],Color("858175"),STONE)
		turn(Vector3(x,0,0),[[.235,.107],[2.277,.099]],RED,WOOD)
	for i in 15:
		var x:=(i-7)*.194
		for side:float in [-1.,1.]:
			beam(Vector3(x,2.572,side*.641),Vector3(x,2.827,0),.121,.087,Color("485153"),TILE)
	block(Vector3(0,2.815,0),Vector3(3.01,.119,.151),Color("586461"),TILE)
	return finish()

func _lantern(p:Vector3) -> void:
	turn(p,[[-.256,.084],[-.193,.125],[-.09,.161],[0.,.179],[.116,.156],[.214,.113],[.255,.076]],
			Color("ca733d"),LAMP,16,1.,.042)
	for sign_y:float in [-1.,1.]:
		turn(p+Vector3.UP*.228*sign_y,[[-.029,.123],[.029,.123],[.032,.011]],TEA,WOOD)
	turn(p,[[-.446,.033],[-.381,.021],[-.279,.013],[-.236,.008]],RED,CLOTH,6)
	turn(p,[[.231,.013],[.427,.014]],DARK,WOOD,5)

func _jug(p:Vector3,k:float,glaze:Color) -> void:
	turn(p,[[0.,.104*k],[.051*k,.131*k],[.182*k,.164*k],[.271*k,.134*k],[.352*k,.084*k],
		[.371*k,.109*k],[.388*k,.095*k],[.39*k,.001*k]],glaze,CLOTH,9)
	turn(p,[[.304*k,.121*k],[.318*k,.12*k]],CREAM,CLOTH,9)

func stall(dye:Color,festival:bool) -> ArrayMesh:
	for side:float in [-1.,1.]:
		for other:float in [-1.,1.]:
			var x:=1.216*side
			var z:=.69*other
			turn(Vector3(x,0,z),[[-.257,.067],[.827,.063],[2.302,.049]],ELM,WOOD,8)
			beam(Vector3(x,1.83,z),Vector3(x-side*.41,2.196,z),.061,.075,ASH)
		beam(Vector3(side*1.224,2.243,-.877),Vector3(side*1.224,2.243,.877),.091,.097,TEA)
		beam(Vector3(-1.402,2.196,.691*side),Vector3(1.402,2.196,.691*side),.084,.09,ASH)
		block(Vector3(side*1.161,.726,0.),Vector3(.112,.114,1.57),ELM)
	for i in 5:
		block(Vector3(0,.818,(i-2)*.295),Vector3(2.588,.086,.288),ASH*(.952+.043*i))
	for j in 13:
		block(Vector3((j-6)*.178,.458,.642),Vector3(.17,.672,.052),ELM*(.913+.089*sin(j*4.75)))
	# Soft ridges sweep over the lashed rafters. The loose front hem hangs lower.
	var roof:=[]
	for j in 12:
		var t:=j/11.
		var line:=PackedVector3Array()
		for i in 23:
			var u:=i/22.
			var x:=(u-.5)*2.867
			var z:=(.5-t)*1.976
			var y:=2.316+.337*(1.-absf(t*2.-1.))+.022*sin(10.*PI*u)+.056*pow(2.*u-1.,4.)
			if j==0:
				y-=.216+.062*sin(5.*u*TAU)
				z-=.073
			line.append(Vector3(x,y,z))
		roof.append(line)
	grid(roof,dye,CLOTH)
	for i in 22:
		var a:Vector3=roof[0][i]
		var b:Vector3=roof[0][i+1]
		panel(a,b,b+Vector3.UP*.034,a+Vector3.UP*.034,CREAM,CLOTH)
	block(Vector3(0,2.154,1.012),Vector3(.461,.321,.093),TEA)
	for side:float in [-1.,1.]:
		beam(Vector3(side*.136,2.157,.733),Vector3(side*.136,2.157,1.002),.035,.045,ELM)
		block(Vector3(0,2.154+side*.151,1.033),Vector3(.483,.024,.054),ASH)
	for i in 6:
		var k:=.882+.168*sin(2.69*i)
		_jug(Vector3(-.971+.373*i,.852,.21*sin(31.032*i)),k,Color("7f5039") if i%2 else Color("4f655c"))
	if festival:
		_lantern(Vector3(-.877,1.741,.769))
		_lantern(Vector3(.877,1.741,.769))
	else:
		_lantern(Vector3(.885,1.75,.721))
	return finish()

func tent() -> ArrayMesh:
	for side:float in [-1.,1.]:
		beam(Vector3(.0,-.21,1.464*side),Vector3(.0,2.739,1.464*side),.097,.108,TEA)
		var canopy:=[]
		for j in 8:
			var t:=j/7.
			var line:=PackedVector3Array()
			for i in 17:
				var u:=i/16.
				var y:=.109+2.514*t-.087*sin(t*PI)+.071*absf(2.*u-1.)
				var x:=side*((1.-t)*1.877+.12*sin(PI*t)+.028*sin(26.*u)*sin(t*PI))
				line.append(Vector3(x,y,(u-.5)*3.316))
			# Both halves of the canvas face skyward. The mirrored half reverses winding.
			if side>0.:line.reverse()
			canopy.append(line)
		grid(canopy,Color("bba47d"),CLOTH,false,PackedFloat32Array([.72,.95,1.,.985,.967,.998,1.024,.88]))
		for sign_z:float in [-1.,1.]:
			var top:=Vector3(0.,2.642,sign_z*1.53)
			var toe:=Vector3(1.895*side,.013,sign_z*1.528)
			beam(top,toe,.054,.048,ELM)
			var flap:=top+Vector3(side*.064,-.11,0)
			var tie:=Vector3(.564*side,.081,sign_z*1.532)
			if side==sign_z:panel(toe,top,flap,tie,Color("897760"),CLOTH)
			else:panel(toe,tie,flap,top,Color("897760"),CLOTH)
		for j in 4:
			var z:=(j-1.5)*1.029
			var peg:=Vector3(side*2.241,.128,z)
			beam(peg-Vector3.UP*.231,peg+Vector3.UP*.115,.049,.063,ELM)
			beam(peg,Vector3(1.233*side,1.188,z),.022,.024,CREAM,CLOTH)
	beam(Vector3(0,2.656,-1.812),Vector3(0,2.656,1.812),.141,.164,TEA)
	return finish()

func millet() -> ArrayMesh:
	var straw:=Color("afa15e")
	for i in 9:
		var x:=(i-4)*.199
		var tip:=Vector3(x+.088,.387+.104*sin(4.611*i),.119*sin(2.387*i))
		var root:=Vector3(x,-.049,tip.z*.8)
		beam(root,tip,.012,.017,Color("93924b"),CLOTH)
		for k:float in [-1.,1.]:
			var p:=root.lerp(tip,.369)
			var q:=p+Vector3(.028,.091,.148*k)
			panel(p,p+Vector3.RIGHT*.04,q+Vector3.RIGHT*.019,q,Color("888d4a"),CLOTH)
		turn(tip,[[-.032,.011],[.033,.031],[.12,.004]],straw,CLOTH,4)
	return finish()
