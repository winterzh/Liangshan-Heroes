extends "res://chronicle/terrain/understory.gd"
## 三路驻守战寨外的低岸饰。只读地表三角面和已有草木，独立采样一次。
const Land=preload("res://chronicle/terrain/landform.gd")
const Landscape=preload("res://scripts/landscape.gd")
const Layout=preload("res://chronicle/core/liangshan_layout.gd")
const T=Land.T
const KIND:="BankSedge"
const FADE:=[51.,84.,96.]
const FRINGE:=[T.WATER,T.SHORE,T.REEDS,T.MARSH,T.GRASS,T.PLAIN,T.FOREST]
const NEIGHBORS:=["Bulrush","Sedge","Reeds","Stone","Moorage","Trail"]
const COURT:=Layout.RTS_TERRACE
const RUSH_GREEN:=Color("556d49")
const OLIVE:=Color("909454")
const STRAW:=Color("ae995f")
var field:Land
var clearings:Dictionary
var scatter:=RandomNumberGenerator.new()
var stems:={}
var stands:Array[Vector2]=[]

func _fold(p:Vector3,a:float,rise:float,reach:float,width:float,tint:Color) -> void:
	# 内折的叶脊与外缘分开着色。叶尖闭合到单点，不用透明贴片。
	var f:=Vector3(sin(a),.0,cos(a))
	var r:=Vector3(f.z,.0,-f.x)
	for j in 3:
		var u:=float(j)/3.
		var bend:=sin(PI*u)
		var q:=p+f*reach*u*u+Vector3.UP*(rise*u+.131*bend)
		var edge:=(r+Vector3.UP*(.32*sin(a*3.1)*u))*width*(.64+.39*bend-.24*u)
		var normal:=(Vector3.UP+f*(.51-1.05*u)).normalized()
		var dye:=ROOT.lerp(tint,.35+.65*sqrt(u))*(.55+.5*u)
		var i:=points.size()
		vertex(q-edge,(normal-r*.28).normalized(),dye*.89,CLOTH,.0,u)
		vertex(q+normal*width*.34,normal,dye*1.12,CLOTH,.5,u)
		vertex(q+edge,(normal+r*.28).normalized(),dye,CLOTH,1.,u)
		if j>0:
			_quad(i-3,i-2,i+1,i)
			_quad(i-2,i-1,i+2,i+1)
	var tip:=points.size()
	vertex(p+f*reach+Vector3.UP*rise,(Vector3.UP-f*.54).normalized(),tint*1.07,CLOTH,.5,1.)
	faces.append_array(PackedInt32Array([tip-3,tip,tip-2,tip-2,tip,tip-1]))

func _fan() -> ArrayMesh:
	# 两个偏心生长点，长叶梢下垂，矮叶穿插。根部埋入逐米采样的坡面。
	for i in 12:
		var a:=2.39996*i
		var r:=.5+.5*sin(4.17*i)
		var base:=Vector3(.061*sin(a)+(.086 if i%3==1 else -.045),-.091,.065*cos(a))
		var dye:=RUSH_GREEN.lerp(OLIVE,.23+.71*r)
		if i==4:dye=STRAW
		_fold(base,a,.312+.178*r,.241-.116*r,.026+.012*cos(a*.84),dye)
	for i in 5:
		var a:=i*2.39996+.49
		var q:=Vector3(.108*cos(a),-.09,.043*sin(a))
		_blade(q,a,.409+.099*sin(i*3.86),.202,.014,STRAW if i==2 else SAGE,.079)
	return finish()

func _note(p:Vector2,radius:float) -> void:
	var k:=Vector2i(p.floor())
	if not stems.has(k):stems[k]=[]
	stems[k].append(Vector3(p.x,p.y,radius))

func _room(p:Vector2,radius:float) -> bool:
	var key:=Vector2i(p.floor())
	for y in range(-1,2):
		for x in range(-1,2):
			var k:=key+Vector2i(x,y)
			if not stems.has(k):continue
			for stem:Vector3 in stems[k]:
				var gap:=stem.z+radius
				if p.distance_squared_to(Vector2(stem.x,stem.y))<gap*gap:return false
	return true

func _site(p:Vector2) -> bool:
	var c:=Vector2i((p*.5).floor())
	if COURT.has_point(c) or clearings.has(c) or field.terrain(c) not in FRINGE:return false
	if field.sample(field.tracks,p)<1.49:return false
	if field.course[roundi(p.x)+field.size.x*roundi(p.y)].x<3.72:return false
	var shore:=field.near_water(p)
	if shore<-.41 or shore>1.16:return false
	for d:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		if field.terrain(c+d)==T.DOCK:return false
	return true

func _group(geo:Landscape,p:Vector2,n:Vector2,density:float) -> void:
	var gap:=scatter.randf_range(1.27,2.32)
	for stand in stands:
		if p.distance_squared_to(stand)<gap*gap:return
	stands.append(p)
	var along:=n.orthogonal()
	var angle:=-along.angle()
	var count:=scatter.randi_range(2,4)
	var stones:=scatter.randf()<.36-.18*density
	for j in count:
		var rock:=stones and (j==0 or j==3)
		var reach:=scatter.randf_range(.39,.741)*float([0,1,-1,2][j])
		var q:=p+n*scatter.randf_range(-.104,.54)+along*reach
		# 当墙脚直接临水，沿外沿的浅水一侧落根，不穿入墙格或院地。
		if COURT.has_point(Vector2i((q*.5).floor())):q-=n*.39
		if not _site(q):continue
		var v:=field.position(q)
		if v.y<(-.043 if rock else -.113) or v.y>.298:continue
		var yaw:=angle+scatter.randf_range(-.615,.615)+(PI if scatter.randf()<.5 else .0)
		var k:=scatter.randf_range(.263,.507) if rock else scatter.randf_range(.892,1.39)
		if j>=2:k*=.833
		var radius:=k*(.59 if rock else .166)
		var stretch:=Vector3(1.278,scatter.randf_range(.72,.911),.809) if rock else Vector3.ONE
		# 先取完该株的随机量。附近已有植被时只跳过这株，后续种子不偏移。
		if not _room(q,radius):continue
		_note(q,radius)
		if rock:
			# 使用既有无风 Stone 的批次和岩面。石底自身已低于原点。
			geo.place("Stone",v-Vector3.UP*.067*k,k,yaw,stretch)
		else:
			geo.place(KIND,v,k,yaw)

func plant(land:Land,geo:Landscape,keep_clear:Dictionary) -> void:
	if not land.defense or not land.humid:return
	field=land
	clearings=keep_clear
	scatter.seed=land.salt+182773
	var rim:=Rect2i(COURT.position*2,COURT.size*2).grow(18)
	var border:=rim.grow(2)
	for batch:Array in geo.batches.values():
		if batch[0] not in NEIGHBORS:continue
		for tf:Transform3D in batch[1]:
			var p:=Vector2(tf.origin.x,tf.origin.z)
			if not border.has_point(Vector2i(p.floor())):continue
			var r:=.132 if batch[0]=="Sedge" else (.216 if batch[0] in ["Reeds","Bulrush"] else .344)
			_note(p,clampf(r*tf.basis.x.length(),.12,.63))
	var lo:=rim.position.max(Vector2i.ONE)
	var hi:=rim.end.min(land.size-Vector2i.ONE)
	var w:=land.size.x
	for z in range(lo.y,hi.y):
		for x in range(lo.x,hi.x):
			var i:=z*w+x
			var d:=land.coast[i]
			if absf(d)>.714:continue
			var p:=Vector2(x,z)
			var density:=land.noise.get_noise_2dv(p*.614+Vector2(-67.,118.))
			if scatter.randf()>.56+.46*density:continue
			# 沿有符号距离场的等值线采样，局部横向扰动打散网格。
			var slope:=Vector2(land.coast[i+1]-land.coast[i-1],land.coast[i+w]-land.coast[i-w])
			if slope.length_squared()<.321:continue
			var n:=slope.normalized()
			var foot:=p-n*d+n.orthogonal()*scatter.randf_range(-.426,.426)
			_group(geo,foot,n,density)
	geo.library[KIND]=_fan()
