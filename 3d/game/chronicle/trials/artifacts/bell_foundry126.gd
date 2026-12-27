extends "res://chronicle/terrain/atelier.gd"
## 暗钟的敞口、夹层、六瓣钟唇与铜钮都在同一个曲面批次内。
## 本地 +Y 向上，钟口低点在 0，铸造纹理用本地方位。近景才留乳钉、花心与钟舌。
const SHELL:=0
const INLAY:=1
const TARNISH:=2
const LIP:=3
const CLAPPER:=4
const SILK:=5
const CHIP:=9
const PETAL:=10
const KNOT:=11

const BRASS:=Color("b27534")
const EDGE:=Color("e3ac55")
const VERDIGRIS:=Color("4d715c")
const SOOT:=Color("332621")
const LACQUER:=Color("cf321c")

func _fluted(rows:Array,dye:Color,tag:int,n:int)->void:
	var shape:=[]
	for item in rows:
		var line:=PackedVector3Array()
		for i in n:
			var a:=TAU*i/n
			var f:=.5-.5*cos(a*6.)
			var warp:float=item[2]
			var r:float=item[1]-.012*warp*f
			line.append(Vector3(sin(a)*r,item[0]+.074*f*warp,cos(a)*r))
		shape.append(line)
	grid(shape,dye,tag,true)

# 浮雕占一块莲瓣，边沿咬进钟身，中脊向外隆起。
func _petal(a:float,groove:bool)->void:
	var rows:=[]
	var n:=6 if groove else 2
	var contour:=[[.185,.365,.012],[.224,.36,.19],[.288,.35,.29],[.349,.343,.264],
		[.407,.333,.184],[.467,.327,.071],[.487,.324,.008]]
	if not groove:contour=[[.185,.365,.012],[.28,.35,.237],[.364,.338,.253],[.467,.329,.012]]
	for pair in contour:
		var line:=PackedVector3Array()
		for i in n+1:
			var u:=2.*i/n-1.
			var reach:float=pair[2]
			var r:float=pair[1]+reach*(.06+.091*pow(1.-absf(u),3.)-.063*pow(u,4.))
			var b:=a+u*reach
			line.append(Vector3(sin(b)*r,pair[0]-.046*reach*(1.-u*u),cos(b)*r))
		rows.append(line)
	var start:=points.size()
	grid(rows,BRASS,PETAL)
	for k in range(start,points.size()):
		tags[k].x=PETAL+.125+.75*((k-start)%(n+1))/n

# 同一笔弯过钟钮的錾线和兽角。截面沿轴转弯，首尾收进铸件。
func _stroke(line:Array,dye:Color,tag:int,n:=6)->void:
	var rings:=[]
	for i in line.size():
		var p:Vector4=line[i]
		var d:Vector4=line[mini(line.size()-1,i+1)]-line[maxi(0,i-1)]
		var t:=Vector3(d.x,d.y,d.z).normalized()
		var x:=Vector3.BACK.cross(t).normalized()
		var z:=x.cross(t)
		var row:=PackedVector3Array()
		for j in n:
			var a:=TAU*j/n
			row.append(Vector3(p.x,p.y,p.z)+(x*sin(a)+z*cos(a))*p.w)
		rings.append(row)
	grid(rings,dye,tag,true)

func _beast(s:float)->void:
	# 双首朝外伏在钟肩上，鼻梁下压，角向后挑。足下是比嘴宽一线的衔环。
	var cheek:=Vector3(.159*s,.755,.0)
	turn(cheek,[[-.036,.055],[.005,.083],[.042,.073],[.085,.061],[.11,.023]],BRASS,INLAY,8,.81)
	var nose:=cheek+Vector3(.065*s,-.013,.0)
	turn(nose,[[-.025,.048],[.009,.062],[.023,.044]],SOOT,TARNISH,6,.79)
	turn(nose,[[.014,.032],[.024,.065],[.054,.056],[.074,.019]],EDGE,INLAY,6,.8)
	_stroke([Vector4(.188*s,.812,.0,.039),Vector4(.221*s,.875,.0,.023),
		Vector4(.232*s,.899,.0,.017),Vector4(.207*s,.942,.0,.004)],BRASS,INLAY)
	for z:float in [-1.,1.]:
		var eye:=cheek+Vector3(.031*s,.062,z*.041)
		turn(eye,[[-.016,.007],[.0,.021],[.017,.009]],EDGE,LIP,5)
		_stroke([Vector4(.209*s,.82,z*.041,.012),Vector4(.183*s,.845,z*.044,.017),
			Vector4(.133*s,.874,z*.039,.006)],EDGE,INLAY,5)

func _knot()->void:
	# 三道红绳横过铜钮，压结下方有两根长短不同的断穗。
	var rows:=[]
	for i in 26:
		var t:=float(i)/25.
		var a:=6.*PI*t
		var p:=Vector3(.089*t-.044,.943+.051*sin(a),.054*cos(a))
		var ring:=PackedVector3Array()
		for k in 5:
			var v:=TAU*k/5.
			ring.append(p+Vector3(sin(v),cos(v)*sin(a),cos(v)*cos(a))*.016)
		rows.append(ring)
	grid(rows,LACQUER,SILK,true)
	turn(Vector3(.019,.932,.061),[[-.041,.009],[-.003,.042],[.021,.034],[.029,.015]],LACQUER,SILK,7)
	turn(Vector3(.019,.932,.061),[[-.017,.04],[-.008,.042]],EDGE,INLAY,7)
	for s:float in [-1.,1.]:
		var silk:=[]
		for i in 9:
			var t:=float(i)/8.
			var at:=Vector3(.02+.173*s*t+.033*sin(7.*t*s),.923-(.175+.027*s)*t,.063+.061*sin(t*PI*.64))
			var x:=Vector3(.019,.009*s,.011*sin(t*6.+s))*(1.+.21*t)
			silk.append(PackedVector3Array([at-x,at+Vector3(.0,.006*t,.008),at+x]))
		grid(silk,LACQUER,KNOT)

func _bail(fine:bool)->void:
	var n:=16 if fine else 8
	var around:=8 if fine else 5
	var bars:=[]
	var thread:=[]
	for i in n+1:
		var a:=PI*i/n
		var p:=Vector3(cos(a)*.158,.737+.201*sin(a),.0)
		var t:=Vector3(-sin(a)*.158,.201*cos(a),.0).normalized()
		var x:=Vector3.BACK.cross(t)
		var z:=x.cross(t)
		var r:=.034+.019*pow(cos(a),2.)
		var crest:=p-x*r
		thread.append(Vector4(crest.x,crest.y,crest.z,.009))
		var loop:=PackedVector3Array()
		for j in around:
			var v:=TAU*j/around
			loop.append(p+(x*sin(v)+z*cos(v))*r)
		bars.append(loop)
	grid(bars,VERDIGRIS if fine else BRASS,SHELL if fine else INLAY,true)
	if fine:
		_stroke(thread,EDGE,INLAY,5)
		for s:float in [-1.,1.]:_beast(s)
		_knot()
		return
	for s:float in [-1.,1.]:
		var p:=Vector3(s*.155,.707,0.)
		turn(p,[[-.03,.047],[.031,.079],[.073,.047],[.101,.03]],BRASS,INLAY,around)
		_stroke([Vector4(.177*s,.781,.0,.035),Vector4(.218*s,.874,.0,.019),
			Vector4(.209*s,.922,.0,.005)],BRASS,INLAY,4)
		var strip:=[]
		for i in 3:
			var t:=float(i)*.5
			var at:=Vector3(.131*s*t,.929-.146*t,.031+.059*t)
			var x:=Vector3(.022,.013*s,.0)
			strip.append(PackedVector3Array([at-x,at+x]))
		grid(strip,LACQUER,KNOT)
	var knot:=Vector3(.0,.935,.0)
	turn(knot,[[-.053,.015],[-.012,.062],[.037,.057],[.058,.012]],LACQUER,SILK,around)

func bell(fine:bool)->ArrayMesh:
	var n:=36 if fine else 12
	if not fine:
		# 远处保留六个开合点与两道亮边，薄壁合入钟口，细织纹移除。
		_fluted([[.58,.003,.0],[.095,.32,.76],[.0,.37,1.]],SOOT,TARNISH,n)
		_fluted([[.0,.37,1.],[.016,.438,1.],[.088,.416,.88]],EDGE,LIP,n)
		_fluted([[.088,.416,.88],[.189,.357,.24],[.411,.332,.0],[.619,.31,.0],
			[.71,.213,.0],[.748,.003,.0]],VERDIGRIS,SHELL,n)
		turn(Vector3.ZERO,[[.472,.321],[.493,.345],[.525,.319]],BRASS,INLAY,n)
		turn(Vector3.ZERO,[[.598,.306],[.622,.343],[.674,.28]],EDGE,INLAY,n)
		for i in 6:_petal(TAU*i/6.,false)
		_bail(false)
		return finish()
	# 内壁折回肩腔，钟唇下缘看得见合金厚度。
	_fluted([[.648,.001,0.],[.586,.255,0.],[.197,.306,.3],[.043,.36,1.],[.0,.368,1.]],SOOT,TARNISH,n)
	_fluted([[.0,.368,1.],[.0,.41,1.],[.014,.433,1.],[.049,.441,1.],[.079,.42,1.]],EDGE,LIP,n)
	_fluted([[.079,.42,1.],[.114,.39,.78],[.181,.361,.37],[.322,.34,.0],[.51,.314,.0],[.613,.311,.0],
		[.654,.302,.0],[.707,.241,.0],[.738,.147,.0],[.741,.001,.0]],VERDIGRIS,SHELL,n)
	_fluted([[.121,.39,.64],[.144,.387,.55],[.157,.375,.45]],BRASS,INLAY,n)
	turn(Vector3.ZERO,[[.474,.317],[.485,.336],[.508,.334],[.516,.313]],BRASS,INLAY,n)
	turn(Vector3.ZERO,[[.598,.306],[.612,.329],[.636,.323],[.645,.302]],EDGE,INLAY,n)
	turn(Vector3.ZERO,[[.705,.233],[.728,.242],[.737,.228]],BRASS,INLAY,n)
	turn(Vector3.ZERO,[[.735,.227],[.752,.156],[.767,.081],[.768,.001]],VERDIGRIS,SHELL,n)
	for i in 6:
		var a:=TAU*i/6.
		_petal(a,true)
		var side:=Vector3(sin(a+.5236),.0,cos(a+.5236))
		beam(side*.362+Vector3.UP*.207,side*.319+Vector3.UP*.488,.016,.022,BRASS,INLAY)
		for j in 2:
			var b:=a+.5236*j
			var p:=Vector3(sin(b)*.31,.558,cos(b)*.31)
			turn(p,[[-.031,.008],[-.013,.027],[.01,.031],[.031,.009]],EDGE,INLAY,7)
		beam(Vector3(sin(a)*.174,.755,cos(a)*.174),Vector3(sin(a)*.301,.636,cos(a)*.301),.022,.027,BRASS,INLAY)
	_bail(true)
	turn(Vector3.ZERO,[[-.083,.005],[-.037,.069],[.021,.092],[.087,.041],[.12,.024],[.661,.024]],BRASS,CLAPPER,8)
	return finish()

# 弧面小片，碎屑的飞行、转动和二次落地只在表现时钟中计算。
func flake()->ArrayMesh:
	var p:=Vector3(-.091,.0,-.51)
	var q:=Vector3(.247,-.033,-.119)
	var r:=Vector3(.114,.019,.313)
	var s:=Vector3(-.138,.091,.51)
	var a:=Vector3(-.249,-.027,-.042)
	var high:=Vector3(.011,.162,.015)
	var low:=Vector3(-.035,-.092,.028)
	var border:=[p,q,r,s,a]
	for i in border.size():
		var b:Vector3=border[i]
		var c:Vector3=border[(i+1)%border.size()]
		for k in 2:
			var top:=high if k==0 else low
			var start:=points.size()
			var normal:=(c-b).cross(top-b).normalized()
			if k==0:normal=-normal
			var tint:=Color.WHITE*(.67+.063*i-.114*k)
			for corner:Vector3 in [b,c,top]:vertex(corner,normal,tint,CHIP)
			faces.append_array(PackedInt32Array([start,start+1,start+2] if k==0 else [start,start+2,start+1]))
	return finish()
