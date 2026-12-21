extends RefCounted
## 驻守战北岸松林的石根、坡积碎块与湖畔岩脊。只处理批次变换，不改地图格。
const Land=preload("res://chronicle/terrain/landform.gd")
const Landscape=preload("res://scripts/landscape.gd")
const T=Land.T
const TRAIL:=[
	Vector2(7.5,18.42),Vector2(9.46,17.27),Vector2(11.24,17.96),Vector2(12.14,18.01),
	Vector2(13.07,17.65),Vector2(14.21,17.07),Vector2(15.95,17.91),Vector2(17.23,17.84),
	Vector2(18.51,16.89),Vector2(19.45,15.78),Vector2(20.,15.5),Vector2(21.55,15.68),
	Vector2(23.7,15.19),Vector2(27.5,14.66),Vector2(30.88,14.02),
	Vector2(34.42,14.52),Vector2(36.6,14.73),
]
const TREES:=["Pine","PineInk","Maple","MapleInk","Willow","WillowInk","Bamboo"]
const LOW:=["Orchard","Sedge","Grass","BankSedge"]
const AREA:=Rect2(8.,6.,28.,14.)
const NATURAL:=[T.FOREST,T.DRYHILL,T.CLIFF,T.GRASS,T.PLAIN,T.SHORE,T.MARSH,T.REEDS,T.WATER]
var field:Land
var geo:Landscape
var reserved:Dictionary
var trees:=PackedVector3Array()
var pines:=PackedVector3Array()
var rocks:=PackedVector3Array()

static func path_distance(p:Vector2)->float:
	var d:=INF
	for i in range(1,TRAIL.size()):
		var q:=Geometry2D.get_closest_point_to_segment(p,TRAIL[i-1],TRAIL[i])
		d=minf(d,q.distance_squared_to(p))
	return sqrt(d)

static func settle(region)->void:
	if OS.has_feature("mobile") or region.field.level!="skirmish" or not region.field.defense:return
	var shore:=new()
	shore.field=region.field
	shore.geo=region.geo
	shore.reserved=region.settlement.keep_clear
	shore._survey()
	shore._dress()
	shore._shoulders()

func _survey()->void:
	# 只翻转战场外北岸和左上转角的扁岩。按岸线距离交替露出正面、
	# 背面，保持落点、尺度和实例数。陡崖和树木沿用原有朝向。
	var bounds:=AREA.grow(2.5)
	for batch:Array in geo.batches.values():
		var kind:String=batch[0]
		var tree:=kind in TREES
		if not tree and kind not in ["Stone","Crag"]:continue
		var marks:Array=batch[1]
		for i in marks.size():
			var stamp:Transform3D=marks[i]
			var p:=Vector2(stamp.origin.x,stamp.origin.z)
			var k:=stamp.basis.x.length()
			if kind=="Crag" and stamp.basis.y.length()<.41*k and (p.y<.0 or p.x<.0) \
				and p.x<52. and p.y<42.:
				var station:=p.x if p.y<.0 else p.y
				var section:=floori(station/4.31+.45)
				var turn:=.26*sin(station*1.82)+(PI if section%2!=0 else .0)
				stamp.basis=Basis(Vector3.UP,turn)*stamp.basis
				marks[i]=stamp
			if not bounds.has_point(p):continue
			if tree:
				trees.append(Vector3(p.x,p.y,k*(.226 if kind=="Bamboo" else .175)))
				if kind=="Pine" or kind=="PineInk":pines.append(Vector3(p.x,p.y,k))
			else:
				rocks.append(Vector3(p.x,p.y,k*(1.16 if kind=="Crag" else .61)))

func _clear(p:Vector2,r:float)->bool:
	if not AREA.has_point(p) or path_distance(p)<.95+r:return false
	var cell:=Vector2i((p*.5).floor())
	if field.terrain(cell) not in NATURAL or reserved.has(cell) or field.walls.has(cell):return false
	if field.sample(field.tracks,p)<1.5+r:return false
	if field.course[roundi(p.x)+field.size.x*roundi(p.y)].x<3.72+r:return false
	for v in trees:
		var gap:=.75*r+v.z
		if p.distance_squared_to(Vector2(v.x,v.y))<gap*gap:return false
	for v in rocks:
		var gap:=.67*(r+v.z)
		if p.distance_squared_to(Vector2(v.x,v.y))<gap*gap:return false
	return true

static func _touches(p:Vector2,items:PackedVector3Array,padding:float,fraction:=1.)->bool:
	for other in items:
		var gap:=(other.z+padding)*fraction
		if p.distance_squared_to(Vector2(other.x,other.y))<gap*gap:return true
	return false

func _windward_rock(p:Vector2,r:float)->bool:
	# leaf_surface 的风沿世界坐标吹向东南。大风时白穗向坡上弯，
	# 茎中段横移约 0.68 米。只在这段明显上坡时给茎留出摆动空间。
	var q:=p+Vector2(.96,.28)*.68
	return _touches(q,rocks,r*.81) and field.ground(q)>field.ground(p)+.13

func _verge(p:Vector2,r:float,reeds:bool,used:PackedVector3Array)->Vector2:
	# 在原 2 米格内找离旧根最近的路肩，留出批次边界。每株用不同起点
	# 的低差异序列，避免在同一条等距线上排成一列，也不占用随机流。
	var corner:=(p*.5).floor()*2.
	var phase:=Vector2(p.x*.873+p.y*.178,p.y*.705-p.x*.239)
	var y:=field.ground(p)
	# 水际白穗避开岩体时沿等高线挪动，以免移入深水或爬上干坡。
	var wet:=reeds and y<.67 and path_distance(p)>=.52
	var target:=.779+r
	var choice:=p
	var best:=INF
	for i in 48:
		var sample_at:=phase+Vector2(.75487767,.56984029)*i
		var q:=corner+Vector2(.072,.072)+(sample_at-sample_at.floor())*1.856
		var gap:=path_distance(q)
		if gap<.53:continue
		var ground:=field.ground(q)
		var rise:=absf(ground-y)
		if wet and (rise>.26 or ground<-.21):continue
		if rise>.83 or _touches(q,rocks,r) or _touches(q,trees,r):continue
		var score:=p.distance_squared_to(q)+.52*rise+7.8*maxf(.0,target-gap)
		if not reeds:score+=.46*maxf(.0,gap-target)
		if score>=best:continue
		if reeds and _windward_rock(q,r):score+=6.
		if _touches(q,used,r):
			score+=1.43
			if wet and _touches(q,used,r,.33):score+=.8
		if score<best:
			best=score
			choice=q
	return choice

func _shoulders()->void:
	# 草茎在画路前已落位。批次与地块索引尚未冻结，只移动穿岩的白穗
	# 和路心植株。保留原来的朝向、尺度及根部相对于实际地形的高度。
	var bounds:=AREA.grow(2.)
	var used:=PackedVector3Array()
	var pending:=[]
	for batch:Array in geo.batches.values():
		var kind:String=batch[0]
		var reeds:=kind=="Reeds"
		if not reeds and kind not in LOW:continue
		var marks:Array=batch[1]
		for i in marks.size():
			var stamp:Transform3D=marks[i]
			var p:=Vector2(stamp.origin.x,stamp.origin.z)
			if not bounds.has_point(p):continue
			# Reeds 低处叶片的最大横向伸出为原模 0.635 米，给摆动留少许余量。
			var size:=stamp.basis.x.length()
			var r:=.674*size if reeds else clampf(.054+.162*size,.103,.251)
			if (reeds and (_touches(p,rocks,r*.57) or _windward_rock(p,r))) or path_distance(p)<.52:
				pending.append([marks,i,p,r,reeds])
			else:
				used.append(Vector3(p.x,p.y,r))
	for job:Array in pending:
		var marks:Array=job[0]
		var stamp:Transform3D=marks[job[1]]
		var p:Vector2=job[2]
		var q:=_verge(p,job[3],job[4],used)
		stamp.origin+=Vector3(q.x-p.x,field.ground(q)-field.ground(p),q.y-p.y)
		marks[job[1]]=stamp
		used.append(Vector3(q.x,q.y,job[3]))

func _place(p:Vector2,size:Vector3,yaw:float,cliff:=false)->bool:
	# 可通行格只用随地块可清除的低薄板石。较厚的断面只在断崖和水线内。
	var crag:=cliff and field.at_m(p) in [T.CLIFF,T.WATER]
	var kind:="Crag" if crag else "Stone"
	if crag:size*=Vector3(.63,.52,.56)
	var radius:=maxf(size.x,size.z)*(1.44 if crag else .876)
	if not _clear(p,radius):return false
	var level:=field.ground(p)
	if level<-.11*size.y:return false
	var normal:=field.normal_at(p)
	if normal.y<.56:return false
	var slope:=Vector3.UP.slerp(normal,.41 if crag else .84)
	var lean:=Basis(Quaternion(Vector3.UP,slope))
	var at:=Vector3(p.x,level-(.216 if crag else .078)*size.y,p.y)
	geo.place(kind,at,1.,yaw,size)
	# geo.place 负责原有分区与批次。合批前再让断面随坡，避免坡下石趾悬空。
	var key:="%s_%d_%d"%[kind,floori(p.x/geo.chunk_size),floori(p.y/geo.chunk_size)]
	var marks:Array=geo.batches[key][1]
	var stamp:Transform3D=marks.back()
	stamp.basis=lean*stamp.basis
	marks[-1]=stamp
	rocks.append(Vector3(p.x,p.y,radius*.77))
	return true

func _seam(p:Vector2,k:float,tilt:float,cliff:=false)->bool:
	var n:=field.normal_at(p)
	var down:=Vector2(n.x,n.z).normalized()
	var along:=Vector2(-down.y,down.x).rotated(tilt)
	var angle:=-along.angle()
	var sign_x:=1. if tilt>.0 else -1.
	if sign_x<.0:angle+=PI
	var bend:=cos(p.dot(Vector2(1.79,.6)))
	var high:=.99 if cliff else .872+.121*sin(p.dot(Vector2(3.2,.32)))
	if not _place(p,Vector3(1.07,high,.773)*k,angle-.32-.46*bend,cliff):return false
	# 破开的板块顺走向搭接；坡下碎角落得远些，石根之间给蕨叶留空。
	along*=k*sign_x
	down*=k
	_place(p+along*.843+down*(.25+.16*bend),Vector3(.57,.491-.11*bend,.44)*k,angle+.32-.83*bend)
	_place(p-along*.79+down*.154,Vector3(.482,.363,.395)*k,angle-.613)
	_place(p+down*.837-along*.185,Vector3(.53,.304,.346)*k,angle+PI-.174)
	_place(p+down*.877+along*.541,Vector3(.253,.254,.172)*k,angle+.77)
	_place(p+down*1.04+along*.32,Vector3(.17,.12,.15)*k,angle-.56)
	_place(p+down*.64+along*1.05,Vector3(.29,.19,.23)*k,angle-.29)
	_place(p+down*.53-along*.93,Vector3(.161,.128,.142)*k,angle-1.77)
	_place(p+down*.898-along*.719,Vector3(.193,.197,.125)*k,angle+.889)
	return true

func _dress()->void:
	# 从原始松树采样。相邻松根只接一堆外露岩面，枝叶仍保留独立批次。
	for pin:Vector2 in [Vector2(16.44,16.52),Vector2(21.48,14.52),
		Vector2(21.63,16.84),Vector2(23.44,18.41),Vector2(30.79,15.61),
		Vector2(34.27,12.98)]:
		for tree in pines:
			var root:=Vector2(tree.x,tree.y)
			if root.distance_squared_to(pin)>.0225:continue
			var k:=clampf(.77*tree.z,.614,.873)
			for direction:float in [.27 if path_distance(root)>2. else -.41,1.28,-1.19,.54,1.65,.88]:
				var axis:=Vector2.RIGHT.rotated(direction)
				if path_distance(root+axis)<path_distance(root-axis):axis=-axis
				if _seam(root+axis*(.192*tree.z+.78*k),k,.21*signf(axis.x)):break
			break
	_seam(Vector2(10.72,13.72),.72,-.22)
	_seam(Vector2(14.93,12.12),.87,.15)
	_seam(Vector2(19.36,7.96),1.08,.23,true)
	_seam(Vector2(25.74,11.17),1.03,-.13)
	_seam(Vector2(27.35,7.37),.77,-.31,true)
	_seam(Vector2(32.54,18.91),1.18,.36,true)
	_seam(Vector2(33.69,10.03),.89,.16)
