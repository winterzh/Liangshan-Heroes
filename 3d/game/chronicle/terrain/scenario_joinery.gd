extends "res://chronicle/terrain/baggage.gd"
## 静态宝车与小拱桥，坐标单位为米。与本作城寨共用木石材质编号。
const Goods=preload("res://chronicle/terrain/baggage.gd")
const ASHLAR:=Color("948b79")
const CORNICE:=Color("b3a990")
const CAP:=Color("716d62")
const HALF:=3.57
const RISE:=.442
const POST:=1.063

func cradle()->ArrayMesh:
	# 拖上岸的船以枕木托住船底，斜撑抵住舷侧。
	for side:float in [-1.,1.]:
		var z:=.942*side
		block(Vector3(.0,.036,z),Vector3(2.027,.186,.209),ELM)
		for s:float in [-1.,1.]:
			var x:=.751*s
			beam(Vector3(x,.074,z),Vector3(.533*s,.399,z),.159,.214,ASH)
			block(Vector3(.849*s,.025,z),Vector3(.173,.371,.133),TEA)
			if side>.0:block(Vector3(x,-.018,.0),Vector3(.172,.211,2.558),TEA)
	return finish()

func dais()->ArrayMesh:
	# 两面木匾与铜钉均为实物。木匾上的小令牌随整座台共用一张网格。
	for s:float in SIDES:
		var z:=-1.567+s*.079
		var tint:=Color("d5ac62")
		for end:float in SIDES:
			block(Vector3(0.,2.737+end*.207,z),Vector3(1.426,.027,.028),tint,METAL)
			block(Vector3(.694*end,2.737,z),Vector3(.029,.412,.028),tint,METAL)
			for up:float in SIDES:
				_rod(Vector3(.629*end,2.737+.146*up,z),Vector3(.629*end,2.737+.146*up,z+s*.019),.023,BRASS,METAL,8)
			var tip:=Vector3(.251*end,2.737,z)
			_rod(tip,tip+Vector3(.28*end,.0,.0),.018,BRASS,METAL,6)
		var base:=Vector3(0.,2.737,z)
		_rod(base,base+Vector3.BACK*s*.019,.186,BRASS,METAL,8)
		_rod(base+Vector3.BACK*s*.018,base+Vector3.BACK*s*.025,.164,TEA,WOOD,8)
		for stroke:Array in [[-.107,.015,.0,.111],[.0,.111,.107,.015],[-.007,.041,.018,.014],[-.077,-.01,.069,-.01],[.069,-.01,.009,-.076],[-.047,-.051,.047,-.118]]:
			_rod(base+Vector3(stroke[0],stroke[1],s*.029),base+Vector3(stroke[2],stroke[3],s*.029),.012,tint,METAL,6)
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.append_from(Goods.new().stage(),0,Transform3D.IDENTITY)
	tool.append_from(finish(),0,Transform3D.IDENTITY)
	return tool.commit()

func cart()->ArrayMesh:
	# 同一轴心和离手搁车角度。只在首次造车时烘成单表面，不创建可交互车队。
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axle:=Transform3D(Basis(Vector3.RIGHT,-.117),Vector3.UP*Goods.WHEEL)
	tool.append_from(Goods.new().carriage(),0,axle)
	tool.append_from(Goods.new().rest(),0,axle)
	_bound(Vector3(.0,.149,-.243),.349,.232,.48,BLUE)
	_bound(Vector3(.0,.149,.237),.356,.231,.516,Color("716043"))
	# Each lashing turns at the shoulder of the bale and terminates at the gunwale.
	for end:float in SIDES:
		var h:=.712 if end>.0 else .672
		for i:float in SIDES:
			var chain:=[Vector3(i*.418,.277,end*.421),Vector3(i*.36,h-.115,end*.387),
				Vector3(i*.305,h-.053,end*.361),Vector3(i*.235,h-.024,end*.346),
				Vector3(i*.111,h-.014,end*.311),Vector3(.0,h-.009,end*.286)]
			for j in 5:_rod(chain[j],chain[j+1],.014,HEMP,CLOTH,6)
			_tie(chain[0],.023,BRASS,METAL)
	tool.append_from(finish(),0,axle)
	var rim:=Goods.new().wheel()
	for side:float in Goods.SIDES:
		tool.append_from(rim,0,axle.translated_local(Vector3.RIGHT*side*Goods.TRACK))
	return tool.commit()

func _arch_block(a:Vector2,b:Vector2,c:Vector2,d:Vector2,z:float,tint:Color)->void:
	# Counterclockwise elevation extruded from rear face to front face.
	var p:=PackedVector3Array([Vector3(a.x,a.y,z),Vector3(b.x,b.y,z),Vector3(c.x,c.y,z),Vector3(d.x,d.y,z)])
	var back:=Vector3.FORWARD*2.*z
	panel(p[0],p[1],p[2],p[3],tint,STONE)
	panel(p[3]+back,p[2]+back,p[1]+back,p[0]+back,tint,STONE)
	for i in 4:
		var j:=(i+1)%4
		panel(p[i],p[i]+back,p[j]+back,p[j],tint,STONE)

func _top(x:float,rise:float)->float:
	return .021+rise*(1.-pow(x/HALF,2.))

func _vault(u:float,rise:float,outer:bool)->Vector2:
	return Vector2(u*(3.074 if outer else 2.864),rise-(.187 if outer else .465)-1.169*u*u)

func bridge(on_deck:bool)->ArrayMesh:
	# 码头地格的行走线固定，弧线收在桥下，桥面只留两厘米压边。
	var rise:=.0 if on_deck else RISE
	for side:float in [-1.,1.]:
		var heel:=Vector3(side*3.178,-.934,.0)
		block(heel,Vector3(.814,1.657,2.177),CAP,STONE)
		for i in 4:
			block(heel+Vector3(side*.055,.682-i*.351,.0),Vector3(.889,.342,2.345),ASHLAR*(.884+.072*sin(2.058*i)),STONE)
	for j in 17:
		var u:=-1.+2.*j/17.
		var v:=-1.+2.*(j+1)/17.
		var left:=_vault(u,rise,true)
		var right:=_vault(v,rise,true)
		var key:=j==8
		var tone:=ASHLAR*(.92+.121*cos(3.697*j))
		_arch_block(_vault(u,rise,false),_vault(v,rise,false),right,left,1.091 if key else 1.046,CORNICE if key else tone)
		_arch_block(left,right,Vector2(right.x,_top(right.x,rise)-.067),Vector2(left.x,_top(left.x,rise)-.067),.984,tone*.792)
	for j in 24:
		var x:=-HALF+2.*HALF*j/24.
		var end:=-HALF+2.*HALF*(j+1)/24.
		var a:=Vector2(x,_top(x,rise))
		var b:=Vector2(end,_top(end,rise))
		_arch_block(a-Vector2(0.,.114),b-Vector2(0.,.114),b,a,1.161,CORNICE*(.89+.065*cos(4.214*j)))
		for s:float in [-1.,1.]:
			beam(Vector3(a.x,a.y,s*POST),Vector3(b.x,b.y,s*POST),.198,.144,ASHLAR,STONE)
	for s:float in [-1.,1.]:
		for i in 9:
			var x:=(i-4)*.856
			var p:=Vector3(x,_top(x,rise),s*POST)
			turn(p,[[.031,.141],[.182,.141],[.229,.106],[.772,.091],[.816,.117],[.887,.117],[.92,.086]],CORNICE,STONE,8)
			turn(p,[[.904,.062],[.984,.101],[1.058,.064],[1.084,.003]],CAP,STONE,8,1.,.047)
			if i==8:continue
			var q:=Vector3(x+.856,_top(x+.856,rise),s*POST)
			beam(p+Vector3.UP*.704,q+Vector3.UP*.704,.112,.114,RED)
			beam(p+Vector3.UP*.287,q+Vector3.UP*.287,.082,.097,TEA)
			for k in 3:
				var leg:=p.lerp(q,.284+.216*k)
				block(leg+Vector3.UP*.493,Vector3(.048,.377,.052),ELM)
	return finish()
