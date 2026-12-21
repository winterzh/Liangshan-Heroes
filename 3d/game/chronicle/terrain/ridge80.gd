extends RefCounted
## 战役山体、坡积石和岸石。只读一米地形三角网，在合批前布置一次。
## CLIFF 表示不可通行的山地或城墙。可行走的坡面和航道都不增加崖壁。
const Land=preload("res://chronicle/terrain/landform.gd")
const Landscape=preload("res://scripts/landscape.gd")
const Catalog=preload("res://chronicle/scenarios/scenery80.gd")
const T=Land.T
const LAKE:="shuibo_baijing"
const CHAPTERS:=["level1","level2","level3","level4","level5","level6","level7","level8"]
const ROOTS:=["Pine","PineInk","Maple","MapleInk","Willow","WillowInk","Bamboo","Reeds","Bulrush"]
const SHOULDER:=[T.GRASS,T.FOREST,T.PLAIN,T.DRYHILL]
const BEACH:=[T.SHORE,T.MARSH]
# escarpment79.glb 各原模相对基点的最大三维半径，向上取整。
const CRAG_RADIUS:=1.612
const STONE_RADIUS:=.758
const STONE_TOP:=.398
var field:Land
var geo:Landscape
var reserved:Dictionary
var nearby:Dictionary={}
var crag_heel:Vector3
var stone_heel:Vector3
var dry:=false
var woods:=false
var lake:=false
var authored:Dictionary={}
var placements:=0

# 编辑器的手放石组和随机石共用同名批次。先记住手放的那一段，
# 不靠距离或石头大小猜测来源。独立保护图只用于这次摆放，不写回关卡。
static func note_author(region)->void:
	var land:Land=region.field
	if not land.editable or not land.outer:return
	var library:Landscape=region.geo
	var counts:={}
	for key:String in library.batches:
		var batch:Array=library.batches[key]
		if batch[0] in ["Stone","Crag"]:counts[key]=batch[1].size()
	library.set_meta("ridge80_stamps",counts)
	var keep:Dictionary=region.settlement.keep_clear.duplicate()
	# 尺寸可大于默认的 64。将实际占地延伸到地图外，保护贴边的桥、船和楼。
	# 扫描线累加，避免重复放大几百次的同一座桥令生成时间随占地面积增长。
	var border:=ceili(land.outer.distances[14]*.5)+4
	var width:=land.w+2*border+1
	var rows:=land.h+2*border
	var spans:=PackedInt32Array()
	spans.resize(width*rows)
	for item:Array in region.settlement.records:
		if item.size()<3:continue
		var cell:=Vector2i(item[1])
		if land.terrain(cell)<0:continue
		var key:=String(item[0])
		var raw:=float(item[2])
		var angle:=float(item[3]) if item.size()>3 and (item[3] is int or item[3] is float) else Catalog.AUTO
		var center:=Vector2(cell)+Vector2.ONE*(border+.5)
		var half:=Catalog.footprint(key,raw,angle)*.5
		var offset:=Catalog.offset(key,raw,angle)
		# 图纸角度已定就用旋转后的实际包围盒；自动朝向按最大回转半径留白。
		if angle<.0:half=Vector2.ONE*(half.length()+offset.length())
		else:center+=offset
		half+=Vector2.ONE*.156
		var lo:=Vector2i((center-half).floor())
		var hi:=Vector2i((center+half).floor())
		var left:=maxi(0,lo.x)
		var right:=mini(width-1,hi.x+1)
		for z in range(maxi(0,lo.y),mini(rows,hi.y+1)):
			spans[z*width+left]+=1
			spans[z*width+right]-=1
	for z in rows:
		var occupied:=0
		for x in width-1:
			occupied+=spans[z*width+x]
			var c:=Vector2i(x-border,z-border)
			if occupied>0 or land.terrain(c) in [T.TOWN,T.PLAZA,T.ROAD,T.DOCK,T.HALL,T.FIELD]:keep[c]=true
	land.outer.author_space=keep

static func settle(region)->void:
	if OS.has_feature("mobile"):return
	var land:Land=region.field
	if land.defense or land.exercise_shore:return
	if not land.editable and land.level not in CHAPTERS:return
	if land.editable and (not land.outer or not region.geo.has_meta("ridge80_stamps")):return
	var ridge:=new()
	ridge.field=land
	ridge.geo=region.geo
	ridge.reserved=region.settlement.keep_clear
	if land.editable:
		ridge.authored=region.geo.get_meta("ridge80_stamps")
		ridge.reserved=land.outer.author_space
		ridge.lake=land.level==LAKE
	ridge._survey()
	if ridge.lake:ridge._coves()
	elif not land.editable:ridge._shoulders()
	if land.editable:
		land.outer.author_space={}
		region.geo.remove_meta("ridge80_stamps")

# 在每个模型底部找一个接近中轴的真实顶点，用它验证陡坡和折线上的埋深。
func _heel(kind:String)->Vector3:
	var mesh:Mesh=geo.library[kind]
	var vertices:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var best:=INF
	var point:=Vector3.ZERO
	for v in vertices:
		if v.y>-.12:continue
		var gap:=v.x*v.x+v.z*v.z
		if gap<best:
			point=v
			best=gap
	return point

func _rooted(p:Vector2,frame:Basis,y:float,foot:Vector3)->Transform3D:
	var heel:=frame*foot
	var base:=field.sample(field.bed,p+Vector2(heel.x,heel.z))-heel.y
	return Transform3D(frame,Vector3(p.x,minf(y,base-.014),p.y))

func _rock_cell(c:Vector2i)->bool:
	return field.terrain(c)==T.CLIFF and field.level!="level3" and not field.walls.has(c) and not reserved.has(c)

func _room(c:Vector2i,p:Vector2)->float:
	# 5×5 以外的地块至少在 4 米外。保守地按最近异类格的矩形
	# 计算净距，因而多段曲线、山口拐角和一格宽的路都不会被侵占。
	var clear:=16.
	for z in range(c.y-2,c.y+3):
		for x in range(c.x-2,c.x+3):
			var other:=Vector2i(x,z)
			if _rock_cell(other):continue
			var low:=Vector2(other)*2.
			clear=minf(clear,p.distance_squared_to(p.clamp(low,low+Vector2(2.,2.))))
	return sqrt(clear)

func _slope(p:Vector2)->Vector2:
	# 跨越若干米求走向，防止逐格法线的差别把同一倾层扭成一排独立石笋。
	var dx:=Vector2(2.36,.0)
	var dz:=Vector2(.0,2.36)
	return Vector2(field.sample(field.bed,p-dx)-field.sample(field.bed,p+dx),
		field.sample(field.bed,p-dz)-field.sample(field.bed,p+dz))

func _stratum(c:Vector2i,p:Vector2,frame:Basis)->Transform3D:
	var room:=_room(c,p)
	if room<.934:
		p=p.lerp(field.center(c),.82)
		room=_room(c,p)
	var fall:=_slope(p)
	var slant:=field.noise.get_noise_2dv(.21*p+Vector2(8.,-23.))
	var bend:=field.noise.get_noise_2dv(.58*p+Vector2(73.,11.))
	var face:=-fall.angle()-PI*.5 if fall.length_squared()>.033 else .418*slant
	var angle:=face+.31*bend+.156*frame.x.normalized().x
	if frame.z.x<.0:angle+=PI
	var thickness:=clampf(.62+.213*slant+.181*bend,.44,.93)
	var width:=minf((room-.2)/CRAG_RADIUS,frame.x.length()*(1.14+.194*slant))
	var size:=Vector3(1.,thickness,.68+.152*bend)*width
	var n:=Vector3.UP.slerp(field.normal_at(p),.31)
	var basis:=Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,angle)
	var h:=field.sample(field.bed,p)-.215*size.y
	return _rooted(p,basis.scaled_local(size),h,crag_heel)

func _floor_at(q:Vector2,p:Vector2,gradient:Vector2)->float:
	return field.sample(field.bed,q)+(q-p).dot(gradient)

func _sill(p:Vector2,r:float,normal:Vector3)->float:
	# 地形与拟合石面的差在每块地形三角形内都是线性的。在包围矩形中
	# 检查格点、角点和边界同 x+z=整数 的交点，可以求得保守的全片下界。
	var gradient:=Vector2(normal.x,normal.z)/normal.y
	var low:=p-Vector2.ONE*r
	var high:=p+Vector2.ONE*r
	var result:=INF
	for j in range(floori(low.y),ceili(high.y)+1):
		var z:=clampf(j,low.y,high.y)
		for i in range(floori(low.x),ceili(high.x)+1):
			var x:=clampf(i,low.x,high.x)
			result=minf(result,_floor_at(Vector2(x,z),p,gradient))
	for k in range(ceili(low.x+low.y),floori(high.x+high.y)+1):
		var a:=maxf(low.x,k-high.y)
		var b:=minf(high.x,k-low.y)
		result=minf(result,_floor_at(Vector2(a,k-a),p,gradient))
		result=minf(result,_floor_at(Vector2(b,k-b),p,gradient))
	return result

func _chip(p:Vector2,size:Vector3,yaw:float,cap:float)->Transform3D:
	var n:=field.normal_at(p)
	if n.y<.65:n=Vector3.UP.slerp(n,.66)
	var ground:=field.sample(field.bed,p)
	var sill:=_sill(p,size.x*STONE_RADIUS,n)
	if ground-sill>.69*cap:
		# 坡折处减小石片跨度，保留与地形接触的下缘。
		size*=.59
		sill=_sill(p,size.x*STONE_RADIUS,n)
	var y:=minf(ground-.099*size.y,sill+cap-STONE_TOP*size.y/n.y)
	var frame:=Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,yaw)
	return _rooted(p,frame.scaled_local(size),y,stone_heel)

func _pebble(c:Vector2i,p:Vector2,frame:Basis)->Transform3D:
	var t:=field.terrain(c)
	var k:=frame.x.length()
	var angle:=atan2(frame.z.x,frame.z.z)
	if _rock_cell(c):
		var width:=minf(k,(_room(c,p)-.116)/STONE_RADIUS)
		if width>.24:
			# 母岩决定大体走向，脱落的小板块各自翻滚、歪斜和半埋。
			# 保持原随机转角的正反面，否则每片断口都朝向山下。
			var cleft:=sin(angle*2.38+p.dot(Vector2(.784,1.73)))
			var roll:=cos(angle*1.63+p.dot(Vector2(1.35,-.736)))
			var fall:=_slope(p)
			if fall.length_squared()>.035:
				var turn:=.798*sin(angle)+.31*cleft+(.0 if cos(angle)>.0 else PI)
				angle=-fall.angle()+PI*.5+turn
			var size:=Vector3(1.,.591+.166*cleft,.685+.202*roll)*width
			var normal:=Vector3.UP.slerp(field.normal_at(p),.713+.19*roll)
			var rot:=Basis(Quaternion(Vector3.UP,normal))*Basis(Vector3.UP,angle)
			rot*=Basis(Vector3.RIGHT,.224*cleft-.106*roll)
			return _rooted(p,rot.scaled_local(size),field.ground(p)-(.146+.077*roll)*size.y,stone_heel)
	var paving:=t in [T.ROAD,T.TOWN,T.PLAZA,T.HALL,T.DOCK] or reserved.has(c) or field.sample(field.tracks,p)<.59
	var cap:=.031 if paving else (.088 if t==T.WATER else .114)
	var margin:=minf(minf(p.x,p.y),minf(field.extent.x-p.x,field.extent.y-p.y))
	var scale_x:=minf(minf(k,.27 if paving else .684),margin/STONE_RADIUS)
	var scale_y:=minf(scale_x*.715,cap*3.04)
	return _chip(p,Vector3(scale_x,scale_y,scale_x*.861),angle,cap)

func _register(p:Vector2,r:float)->void:
	var key:=Vector2i((p*.5).floor())
	if not nearby.has(key):nearby[key]=[]
	nearby[key].append(Vector3(p.x,p.y,r))

func _touches_author(p:Vector2,r:float)->bool:
	# 一片两侧各半米的散石也可能从草地跨到道路或装饰物脚下。
	var low:=Vector2i(((p-Vector2.ONE*(r+.12))*.5).floor())
	var high:=Vector2i(((p+Vector2.ONE*(r+.12))*.5).floor())
	for z in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			if reserved.has(Vector2i(x,z)):return true
	return false

func _trim_editor(marks:Array,kind:String,first:int)->void:
	for i in range(marks.size()-1,first-1,-1):
		var pose:Transform3D=marks[i]
		var p:=Vector2(pose.origin.x,pose.origin.z)
		var c:=Vector2i((p*.5).floor())
		# 外围已经在实际山脚顶点就位。这里只收回林木脚下越界的随机小石。
		if field.terrain(c)<0:
			if kind=="Stone" and Rect2(Vector2.ZERO,field.extent).grow(.38).has_point(p):marks.remove_at(i)
			continue
		if kind=="Crag":
			if not _rock_cell(c):marks.remove_at(i)
		elif _touches_author(p,pose.basis.x.length()*STONE_RADIUS):
			marks.remove_at(i)

func _survey()->void:
	dry=field.level=="level1" or (field.editable and field.theme=="hills")
	woods=field.level=="level6"
	geo.set_meta("ridge80",field.level)
	var moss:=1. if woods else (.36 if field.theme=="village" else .0)
	if lake:moss=.834
	geo.set_meta("ridge_climate",Vector3(1. if dry else (.34 if field.theme=="plain" else .0),moss,1. if field.humid else .0))
	crag_heel=_heel("Crag")
	stone_heel=_heel("Stone")
	for key:String in geo.batches.keys():
		var batch:Array=geo.batches[key]
		var kind:String=batch[0]
		var plant:=kind in ROOTS
		if not plant and kind not in ["Stone","Crag"]:continue
		var marks:Array=batch[1]
		var first:=int(authored.get(key,0))
		if field.editable and not plant:
			_trim_editor(marks,kind,first)
			if marks.is_empty():
				geo.batches.erase(key)
				continue
		for i in range(first,marks.size()):
			var stamp:Transform3D=marks[i]
			var p:=Vector2(stamp.origin.x,stamp.origin.z)
			if kind=="Stone":
				# 林木脚边散石有不超过 .36 米的随机越界。仅收回这批石头，
				# 独立外圈上的石头仍使用真实岸线顶点。
				if not Rect2(Vector2.ZERO,field.extent).grow(.38).has_point(p):continue
				p=p.clamp(Vector2(.17,.17),field.extent-Vector2(.17,.17))
			var c:=Vector2i((p*.5).floor())
			if field.terrain(c)<0:continue
			if plant:
				_register(p,stamp.basis.x.length()*(.546 if kind in ["Reeds","Bulrush"] else .28))
				continue
			if field.editable and not lake and field.terrain(c)!=T.CLIFF:continue
			if kind=="Crag":
				if not _rock_cell(c):continue
				stamp=_stratum(c,p,stamp.basis)
				_register(Vector2(stamp.origin.x,stamp.origin.z),stamp.basis.x.length()*CRAG_RADIUS)
			else:
				stamp=_pebble(c,p,stamp.basis)
				_register(p,stamp.basis.x.length()*STONE_RADIUS)
			marks[i]=stamp

func _room_for_chip(c:Vector2i,p:Vector2,r:float,wet:bool)->bool:
	var allowed:=BEACH if wet else SHOULDER
	if field.terrain(c) not in allowed or reserved.has(c) or field.walls.has(c):return false
	if field.sample(field.tracks,p)<.79+r:return false
	for z in range(c.y-1,c.y+2):
		for x in range(c.x-1,c.x+2):
			var next:=Vector2i(x,z)
			var t:=field.terrain(next)
			if t==T.DOCK:return false
			if t not in allowed or reserved.has(next):
				var low:=Vector2(next)*2.
				if p.distance_to(p.clamp(low,low+Vector2(2.,2.)))<.12+r:return false
			if nearby.has(next):
				for v:Vector3 in nearby[next]:
					if p.distance_squared_to(Vector2(v.x,v.y))<(r+v.z)*(r+v.z):return false
	return true

func _flake(p:Vector2,width:float,aspect:float,angle:float,wet:bool)->bool:
	if lake and placements>=184:return false
	var c:=Vector2i((p*.5).floor())
	var radius:=width*STONE_RADIUS
	if not _room_for_chip(c,p,radius,wet):return false
	var scale_y:=minf(width*aspect,.312)
	var cap:=.114 if wet else (.096 if dry or woods else .072)
	var pose:=_chip(p,Vector3(width,scale_y,.64*width),angle,cap)
	if pose.origin.y+pose.basis.y.length()*STONE_TOP<field.ground(p)+.011:return false
	geo.place("Stone",pose.origin)
	var key:="Stone_%d_%d"%[floori(p.x/geo.chunk_size),floori(p.y/geo.chunk_size)]
	var batch:Array=geo.batches[key][1]
	batch[-1]=pose
	_register(p,radius)
	placements+=1
	return true

func _talus(p:Vector2,wet:bool,seed:float)->void:
	var slope:=_slope(p)
	if lake and wet:slope=_seaward(p)
	if slope.length_squared()<.0001:slope=Vector2(.27,1.)
	var down:=slope.normalized()
	var tangent:=Vector2(-down.y,down.x).rotated(.36*seed)
	var yaw:=-tangent.angle()
	var width:=(.43 if wet else (.336 if dry or woods else .278))+.068*seed
	if not _flake(p,width,.59,yaw,wet):return
	var sign_x:=1. if seed>.0 else -1.
	tangent*=sign_x*width
	down*=width
	_flake(p+tangent*1.23-down*.14,width*.514,.61,yaw-.31,wet)
	_flake(p-tangent*1.11+down*.47,width*.42,.731,yaw+.76,wet)
	_flake(p+down-.37*tangent,width*.261,.8,yaw+.312,wet)
	_flake(p+.73*down+.79*tangent,width*.235,.708,yaw-1.45,wet)

func _seaward(p:Vector2)->Vector2:
	var dx:=Vector2(1.29,.0)
	var dz:=Vector2(.0,1.29)
	return Vector2(field.near_water(p-dx)-field.near_water(p+dx),
		field.near_water(p-dz)-field.near_water(p+dz))

func _coves()->void:
	# 水泊百景。贴着作者画好的滩线顺势铺薄石，岛上只选陡崖脚下，
	# 不占平地和芦苇荡。先打散候选次序，避免定额耗尽时只铺了北岸。
	var rand:=RandomNumberGenerator.new()
	rand.seed=field.salt+800713
	var sites:Array[Vector2i]=[]
	for y in range(1,field.h-1):
		for x in range(1,field.w-1):
			var c:=Vector2i(x,y)
			# 候选顺序只认地形。景物保护在 _room_for_chip 处理，
			# 移动一座屋子不会使远处的全部湖岸重新抽签。
			var t:=field.terrain(c)
			if t in BEACH and field.humid:
				if field.near_water(field.center(c))>2.43:continue
			elif t in [T.FOREST,T.DRYHILL]:
				if not (field.terrain(c+Vector2i.LEFT)==T.CLIFF or field.terrain(c+Vector2i.RIGHT)==T.CLIFF or
					field.terrain(c+Vector2i.UP)==T.CLIFF or field.terrain(c+Vector2i.DOWN)==T.CLIFF):continue
			else:continue
			sites.append(c)
	for i in range(sites.size()-1,-1,-1):
		if placements>=184:break
		var j:=rand.randi_range(0,i)
		var c:=sites[j]
		sites[j]=sites[i]
		var p:=field.center(c)+Vector2(rand.randf_range(-.46,.46),rand.randf_range(-.43,.43))
		var wet:=field.terrain(c) in BEACH
		var fold:=field.noise.get_noise_2dv(.46*p+Vector2(47.,-13.))
		if rand.randf()>(.543 if wet else .342)+.446*fold:continue
		if wet:
			p+=_seaward(p).normalized()*clampf(field.near_water(p)-.807,-.382,.382)
			if field.near_water(p)<.257 or field.ground(p)<.038:continue
		_talus(p,wet,rand.randf_range(-1.,1.))
	geo.set_meta("ridge80_chips",placements)

func _shoulders()->void:
	# 黄泥冈、野猪林留出行军道和剧情点。水际只取滩头，船道不生成新石。
	var rand:=RandomNumberGenerator.new()
	rand.seed=field.salt+800713
	for z in range(1,field.h-1):
		for x in range(1,field.w-1):
			if placements>=184:break
			var c:=Vector2i(x,z)
			var t:=field.terrain(c)
			var wet:=field.humid and t in BEACH
			if not wet:
				if t not in SHOULDER or field.fort:continue
				if not (dry or woods) and t not in [T.FOREST,T.DRYHILL]:continue
			if reserved.has(c):continue
			var p:=field.center(c)+Vector2(rand.randf_range(-.672,.672),rand.randf_range(-.621,.621))
			if wet:
				if field.near_water(p)>2.2:continue
			else:
				var verge:=field.sample(field.tracks,p)
				if verge>5.8 or verge<1.15:continue
			var strata:=field.noise.get_noise_2dv(p*.46+Vector2(47.,-13.))
			var density:=.46 if wet else (.186 if dry or woods else .116)
			if rand.randf()>density+.387*strata:continue
			_talus(p,wet,rand.randf_range(-1.,1.))
	geo.set_meta("ridge80_chips",placements)
