extends "res://chronicle/terrain/baggage.gd"
## 铺盖、行军车辆和地面色标。复用村落材质与旗帜，不接管效果结算。
const JADE:=Color("2c736c")
const CRIMSON:=Color("9a3e32")
const TEAM:=[JADE,CRIMSON,HEMP]
const INKS:={
	"trap_logs":Color("95693d"),"trap_pit":Color("436c75"),"trap_oil":Color("aa4734"),
	"heal":Color("497e63"),"attack":Color("9f493a"),"poison":Color("77527b"),
	"loyalty":Color("2d5f86"),"righteous":Color("994237")
}
const CHARS:={"trap_logs":"木","trap_pit":"土","trap_oil":"火",
	"heal":"生","attack":"威","poison":"障","loyalty":"忠","righteous":"义"}

func _awning(x:float,z:float,h:float,bow:float,rise:float,tint:Color) -> void:
	# Bound textile with scalloped hems, overhanging corners and a central seam.
	var rows:=[]
	for j in 15:
		var v:=(7-j)/7.
		var row:=PackedVector3Array()
		for i in 19:
			var u:=(i-9)/9.
			var depth:=bow*(1.-pow(u,2.))-.034*sin(3.*PI*v)
			var p:=Vector3(u*x,h+depth+rise*v+.017*cos(5.*PI*u),v*z)
			if j%14==0 or i%18==0:
				p.y-=.136+.027*cos(7.*u+4.*v)
			row.append(p)
		rows.append(row)
	grid(rows,tint,CLOTH)
	for j in 14:
		for edge:int in [0,18]:
			var a:Vector3=rows[j][edge]
			var b:Vector3=rows[j+1][edge]
			_rod(a,b,.015,FLAX)
	for j in 18:
		for edge:int in [0,14]:
			var a:Vector3=rows[edge][j]
			var b:Vector3=rows[edge][j+1]
			_rod(a,b,.013,FLAX)

func wagon(tall:bool,team:int) -> ArrayMesh:
	var hue:Color=TEAM[clampi(team,0,2)]
	for i in 9:
		var k:=.91+.091*sin(3.24*i)
		block(Vector3(.0,.497,(i-4)*.271),Vector3(1.406,.095,.268),ASH*k)
	for s:float in SIDES:
		block(Vector3(.568*s,.413,.0),Vector3(.126,.158,2.538),TEA)
		block(Vector3(.0,.435,s*.784),Vector3(1.88,.117,.141),DARK)
		for i in 10:
			var z:=(i-4.5)*.232
			block(Vector3(s*.668,.795,z),Vector3(.058,.576,.228),ELM*(1.+.076*cos(1.67*i)))
		for h:float in [.589,.994]:
			block(Vector3(s*.672,h,.0),Vector3(.103,.074,2.48),TEA)
			block(Vector3(.0,h,s*1.151),Vector3(1.43,.072,.089),ELM)
			for k:float in SIDES:
				block(Vector3(.728*s,h,1.078*k),Vector3(.032,.051,.047),BRASS,METAL)
		for i in 6:
			block(Vector3((i-2.5)*.214,.786,s*1.123),Vector3(.208,.461,.087),ELM*(.94+.127*sin(2.57*i)))
		block(Vector3(.0,.882,1.185*s),Vector3(.426,.33,.046),hue,CLOTH)
		for k:float in SIDES:
			turn(Vector3(.632*s,.0,1.07*k),[[.466,.067],[1.467 if tall else 1.154,.059]],TEA,WOOD,8)
			for j in 3:
				var y:=.882+.056*j
				turn(Vector3(.632*s,.0,1.07*k),[[y,.081],[y+.039,.08]],HEMP if j%2 else RATTAN,CLOTH,8)
		if tall:
			# High silhouette, slung canvas, side shields and red/green rank tabs.
			for i in 4:
				var z:=(i-1.5)*.59
				block(Vector3(.691*s,1.203,z),Vector3(.082,.429,.094),ASH)
				block(Vector3(.744*s,1.191,z),Vector3(.035,.297,.385),hue,CLOTH)
				block(Vector3(.763*s,1.189,z),Vector3(.018,.112,.112),GILT,METAL,Basis(Vector3.RIGHT,.785))
			block(Vector3(.681*s,1.44,.0),Vector3(.096,.064,2.44),ELM)
		else:
			for i in 3:
				var z:=(i-1)*.786
				block(Vector3(.728*s,.828,z),Vector3(.051,.211,.403),hue,CLOTH)
				block(Vector3(.768*s,.822,z),Vector3(.039,.117,.117),BRASS,METAL,Basis(Vector3.RIGHT,.785))
	if tall:
		_bound(Vector3(.0,.54,.13),.592,.842,.88,Color("71624d"))
		_awning(.851,1.368,1.544,.386,.045,hue.lerp(Color("b59c72"),.35))
		_rod(Vector3(.0,1.93,-1.38),Vector3(.0,1.95,1.4),.041,ELM,WOOD,8)
	else:
		_bound(Vector3(.0,.54,-.136),.61,.972,.605,Color("817156"))
		_awning(.798,1.271,1.199,.235,.169,Color("957e5a"))
		for k:float in SIDES:
			beam(Vector3(.0,1.376+k*.164,k*.733),Vector3(.0,1.44+k*.164,k*.733),.065,.079,HEMP,CLOTH)
	turn(Vector3(-.518,.0,-.981),[[.461,.059],[2.692,.035],[2.79,.011]],TEA,WOOD,8)
	_tie(Vector3(-.518,2.677,-.981),.067,BRASS,METAL)
	return finish()

func marker(key:String,stake:bool) -> ArrayMesh:
	var hue:Color=INKS.get(key,BLUE)
	var h:=.545 if stake else 1.516
	turn(Vector3.ZERO,[[-.18,.264],[.062,.262],[.104,.223],[.148,.112]],DARK,WOOD,8)
	turn(Vector3.ZERO,[[.063,.128],[h-.021,.101],[h+.23,.076]],TEA,WOOD,8)
	for s:float in SIDES:
		var toe:=Vector3(.369*s,.012,.0)
		beam(toe,Vector3.UP*.27,.081,.091,ELM)
		beam(Vector3(.0,.012,.292*s),Vector3.UP*.23,.069,.084,ELM)
	if not stake:
		for j in 3:
			var y:=.356+j*.175
			turn(Vector3.ZERO,[[y,.141],[y+.09,.136]],hue,CLOTH,10)
	var p:=Vector3.UP*h
	for s:float in SIDES:
		block(p+Vector3(.0,.0,s*.081),Vector3(.411,.411,.092),ASH,WOOD,Basis(Vector3.BACK,.7854))
		block(p+Vector3(.0,.0,s*.139),Vector3(.375,.375,.038),hue,CLOTH,Basis(Vector3.BACK,.7854))
		for j in 2:
			var k:=1.-j*2.
			block(p+Vector3(.167*s,.0,.164*k),Vector3(.028,.028,.021),BRASS,METAL,Basis(Vector3.BACK,.785))
		if not stake:
			turn(p+Vector3(.327*s,-.14,.0),[[-.567,.073],[-.272,.038],[-.232,.057],[-.192,.012],[.154,.008]],hue,CLOTH,8)
			_tie(p+Vector3(.327*s,-.329,.0),.061,GILT,METAL)
	if not stake:
		beam(p+Vector3(-.416,.146,.0),p+Vector3(.416,.146,.0),.06,.08,ASH)
	if key in ["righteous","loyalty"]:
		turn(Vector3.ZERO,[[1.679,.078],[2.935,.044],[3.032,.011]],TEA,WOOD,8)
		_tie(Vector3.UP*2.935,.073,BRASS,METAL)
	else:
		turn(p,[[.216,.084],[.247,.144],[.286,.069],[.35,.013]],BRASS,METAL,8)
	return finish()

func tack() -> ArrayMesh:
	for j in 3:
		var strip:=[]
		for k in 9:
			var t:=k/8.
			var x:=.388*sin(4.89*t+1.58*j)
			var h:=.137+.097*cos(2.65*t+4.45*j)
			var a:=Vector3(x,h,.986*t-.47)
			strip.append(PackedVector3Array([a-Vector3.RIGHT*.053,a+Vector3.RIGHT*.053]))
		grid(strip,TEA if j else RED,CLOTH)
	_cloth_box(Vector3(.0,.0,.0),.375,.294,.183,Color("7f3830"))
	for s:float in SIDES:
		var a:=Vector3(s*.348,.064,-.276)
		var b:=Vector3(s*.199,.296,.192)
		beam(a,b,.066,.069,ELM)
		_tie(a,.069,GILT,METAL)
	return finish()
