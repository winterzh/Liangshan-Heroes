extends RefCounted
## 地图外的湖湾、山脚和远坡。只读边缘水陆距离，不接收战场或碰撞对象。
const STRIPS:=22
const Landscape=preload("res://scripts/landscape.gd")
var distances:=PackedFloat32Array()
var contour:=FastNoiseLite.new()
var radius:=.0
var origin:=Vector2.ZERO
var headlands:=PackedVector3Array()
var outlets:Array[Vector3i]=[]
var country:=""
var dry:=false
var highland:=.0
var open_valley:=.0
var rim_lift:=PackedFloat32Array()
var rim_width:=0
var author_space:Dictionary={}

func setup(extent:Vector2,salt:int,original:int,coast:PackedFloat32Array,size:Vector2i)->void:
	origin=extent*.5
	radius=extent.length()*.48
	contour.seed=salt+163
	contour.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	contour.frequency=.016
	contour.fractal_octaves=2
	# 第一圈与旧表面相同，保留最外一个可走顶点的差分法线。远端位置不变。
	var spacing:=maxf(.184,extent.length()*.00127)
	var full:=original+original*original*spacing
	distances.resize(STRIPS+1)
	for i in range(1,STRIPS+1):
		var u:=float(i-1)/(STRIPS-1)
		distances[i]=i*(1.+spacing)+(full-STRIPS*(1.+spacing))*u*u*(.38+.62*u)
	# 在岸线穿出地图的位置延伸两段尺度不同的岬角。仅处理确实从
	# 陆地伸向深水的海岸，避免把水下浅埂抬成孤立的窄长小岛。
	for side in 4:
		var tangent:=Vector2.RIGHT if side%2==0 else Vector2.DOWN
		var along:=size.x if side%2==0 else size.y
		var stride:=1 if side%2==0 else size.x
		var start:Vector2=[Vector2.ZERO,Vector2.ZERO,Vector2(0.,extent.y),Vector2(extent.x,0.)][side]
		var offset:=roundi(start.x+start.y*size.x)
		var normal:Vector2=[Vector2.UP,Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT][side]
		for lane in range(8,along-8):
			var i:=offset+lane*stride
			if (coast[i]>.0)==(coast[i-stride]>.0):continue
			var to_lake:=1 if coast[i]<=.0 else -1
			if coast[i-7*to_lake*stride]<3.1 or coast[i+7*to_lake*stride]>-3.1:continue
			var pivot:=start+tangent*lane
			var spur:=pivot+normal*14.1+tangent*to_lake*.85
			var tip:=pivot+normal*31.3+tangent*to_lake*2.46
			headlands.append(Vector3(spur.x,spur.y,6.15))
			headlands.append(Vector3(tip.x,tip.y,8.45))
			outlets.append(Vector3i(side,lane,to_lake))

func campaign(level:String,theme:String)->void:
	# Only the non-playable apron changes. Strip 1 still belongs to
	# Land._outskirts so even the outermost playable normals stay intact.
	country=level
	highland=1. if theme=="hills" else (.82 if level=="level6" else .28)
	open_valley=1. if theme=="plain" else (.76 if theme=="town" else .0)
	if level=="shuibo_baijing":
		# 湖口留出雾带和远山间隙，山脚起伏仍继承作者画的陆地。
		highland=.528
		open_valley=.62

func _border(field)->void:
	# 黄泥冈和野猪林的崖顶可比山口高十米。向地图外延续的是
	# 一段山肩的平均隆起，不能把每一个崖顶的起伏都拉成直长条。
	dry=not field.humid
	rim_width=field.size.x
	rim_lift.resize(field.bed.size())
	for side in 4:
		var horizontal:=side%2==0
		var count:int=rim_width if horizontal else field.size.y
		var start:=0
		if side==2:start=rim_width*(field.size.y-1)
		if side==3:start=rim_width-1
		var stride:=1 if horizontal else rim_width
		for lane in count:
			var lift:=.0
			for offset in range(-5,6):
				var k:=start+stride*clampi(lane+offset,0,count-1)
				lift+=maxf(.0,field.bed[k]-1.63)*(6-absi(offset))
			rim_lift[start+lane*stride]=lift/36.

func _smooth_union(a:float,b:float)->float:
	var h:=maxf(4.-absf(a-b),.0)
	return maxf(a,b)+h*h*.0625

static func round_peaks(pos:PackedVector3Array,color:PackedColorArray,n:int,rows:int,base:float,scale:float)->void:
	# 两遍可分离滤波，不改山脊的平面轮廓。角向跨接首尾点，径向保留
	# 水下封口的两端。定好几何后再由远山生成器计算法线和树根坐标。
	var ridge:=PackedFloat32Array()
	ridge.resize(pos.size())
	for row in range(1,rows-1):
		var first:=row*n
		for j in n:
			var next:=pos[first+(j+1)%n].y+pos[first+(j+n-1)%n].y
			var outer:=pos[first+(j+2)%n].y+pos[first+(j+n-2)%n].y
			ridge[first+j]=.386*pos[first+j].y+.246*next+.061*outer
	for row in range(1,rows-1):
		for j in n:
			var i:=row*n+j
			var h:=ridge[i]
			if row>1 and row<rows-2:h=.64*h+.18*(ridge[i-n]+ridge[i+n])
			pos[i].y=h
			# 外坡的视野遮色已固定在 .32。沿远山原有的顶点色渐变过渡，
			# 保留高处迎光面，避免两套几何交界露出亮绿的山脚。
			var foot:=Color(.45,.321,.436).lerp(Color.WHITE,smoothstep(.41,10.4,(h-base)/scale))
			color[i]*=foot

func height(p:Vector2,distance:float,edge:float,bed:float)->float:
	var broad:=contour.get_noise_2dv(p)
	var crinkle:=contour.get_noise_2dv(p*2.01+Vector2(19.,36.))
	var gravel:=contour.get_noise_2dv(p*3.6)
	# 从港口向外收拢突出的岬角。边线起伏由离岸距离逐渐接管，
	# 不再把同一列一米宽的岸边高度差拉伸成贯穿整个背景的刀脊。
	var growth:=smoothstep(2.,19.,distance)
	var tongue:=edge*(1.-growth*.31)+growth*(.18+4.65*broad+1.23*crinkle)
	tongue=maxf(tongue,minf(edge,.41))
	var radial:=p.distance_to(origin)
	var bank:=minf(radial-radius+12.*broad+2.74*crinkle,distance-7.6+5.5*crinkle)
	var shore:=_smooth_union(tongue,bank)
	if distance<46.:
		for hill in headlands:
			var cap:=hill.z-p.distance_to(Vector2(hill.x,hill.y))+.92*crinkle+.47*gravel
			shore=_smooth_union(shore,cap)
	# 湿滩柔缓，内陆升高。海床、沙洲和山脚在零水位两侧有相同的坡度。
	var bluff:=smoothstep(.0,17.,shore)
	var rise:=smoothstep(7.,29.,distance)
	var elevation:=2.649*tanh(shore*.092)+bluff*rise*(2.16+2.49*broad+1.16*crinkle+.412*gravel)
	if not country.is_empty():
		# Strike of the escarpments follows the ribs beneath the timber.
		# Keep the lip and shallow water continuous through every cove.
		var fold:=sin(.113*p.x-.069*p.y+3.72*broad+.82*crinkle)
		var slab:=smoothstep(.09,.94,fold+.23*gravel)
		var shoulder:=rise*bluff
		var spine:=.55+1.19*highland-.351*open_valley
		elevation+=shoulder*(spine*(.79+2.1*slab+1.47*broad+.73*gravel)-1.1*open_valley)
		if not rim_lift.is_empty() and distance<32.:
			var edge_at:=p.clamp(Vector2.ZERO,origin*2.)
			var height_at_edge:=rim_lift[roundi(edge_at.x)+rim_width*roundi(edge_at.y)]
			var buttress:=height_at_edge*(1.-smoothstep(4.2,32.,distance))
			if buttress>.0 and shore>.0:
				elevation=maxf(elevation,buttress*(1.07+.19*slab+.13*gravel)*bluff)
		if dry:elevation=maxf(elevation,.28)
	# 远山内缘在半径 86 处从负高程升起。向其脚下逐渐收坡，避免两套
	# 表面相互穿插，在松林上方再冒出一片异色的土坡。
	var foot:=origin.length()/84.
	elevation=lerpf(elevation,minf(elevation,.23),smoothstep(80.5*foot,95.5*foot,radial))
	return lerpf(bed,elevation,smoothstep(.0,8.621,distance))

func dress(field,geo:Landscape)->void:
	# 只采样实际顶点或网格边。临水石沿着两点间的零水线落位；
	# 更远的松林共用地物库和区块，不给每棵树新建节点。
	geo.set_meta("shore_hills",true)
	if not country.is_empty():
		_border(field)
		geo.set_meta("ridge80",country)
		_outcrops(field,geo)
		return
	var rng:=RandomNumberGenerator.new()
	rng.seed=field.salt+40291
	for side in 4:
		var span:int=field.size.x if side%2==0 else field.size.y
		for lane in range(2,span-2,3):
			var station:=lane+rng.randi_range(-1,1)
			var last:Vector3=field.apron(side,station,3)
			var inland:=last.y>.119
			for strip in range(4,15):
				var root:Vector3=field.apron(side,station,strip)
				var p:=Vector2(root.x,root.z)
				if p.distance_to(origin)>origin.length()*1.045:break
				if root.y>.079 and last.y<=.079:
					var shore:=last.lerp(root,(.079-last.y)/(root.y-last.y))
					var mass:=contour.get_noise_2dv(Vector2(shore.x,shore.z)*3.06)
					if rng.randf()<.382+mass*.81:
						var s:=rng.randf_range(.69,1.88)
						geo.place("Crag",shore-Vector3.UP*s*.231,s,side*PI*.5+rng.randf_range(-.37,.37),Vector3(1.24,.482,.79))
					elif strip<9 and rng.randf()<.57:
						geo.place("Reeds",shore-Vector3.UP*.063,rng.randf_range(.72,1.28),rng.randf()*TAU)
				if root.y>.37 and (strip%3==1 or (not inland and last.y<=.37)):
					var slope:=contour.get_noise_2dv(p*2.4+Vector2(31.,-9.))
					var q:=rng.randf()
					if q<.32+.61*slope:
						var kind:="Pine" if not inland or rng.randf()<.76 else "Maple"
						geo.place(kind,root-Vector3.UP*.156,rng.randf_range(.74,1.52),rng.randf()*TAU)
					elif q>.83:
						var s:=rng.randf_range(.91,2.43)
						geo.place("Crag",root-Vector3.UP*.39*s,s,rng.randf()*TAU,Vector3(1.16,rng.randf_range(.65,1.18),.93))
				last=root
	for outlet in outlets:
		_rocks(field,geo,outlet,rng)
	# 两条正交岸段最后一个区块之间还有一段弧形石滩。
	for corner in 4:
		var dir:=Vector2(-1. if corner%2==0 else 1.,-1. if corner<2 else 1.)
		var point:=origin+dir*origin
		var id:=roundi(point.x+point.y*field.size.x)
		if field.coast[id]>-2.5:continue
		for v:Vector2i in [Vector2i(5,2),Vector2i(4,4),Vector2i(2,5)]:
			var p:=point+dir*Vector2(distances[v.x],distances[v.y])
			var y:=height(p,p.distance_to(point),field.coast[id],field.bed[id])
			if y<-.19:continue
			var s:=rng.randf_range(.91,1.84)
			geo.place("Crag",Vector3(p.x,y-.228*s,p.y),s,rng.randf()*TAU,Vector3(1.31,rng.randf_range(.49,.81),.82))

func _occupied(point:Vector3,r:float)->bool:
	if author_space.is_empty():return false
	var p:=Vector2(point.x,point.z)
	var lo:=Vector2i(((p-Vector2.ONE*r)*.5).floor())
	var hi:=Vector2i(((p+Vector2.ONE*r)*.5).floor())
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			if author_space.has(Vector2i(x,z)):return true
	return false

func _shelf(geo:Landscape,a:Vector3,b:Vector3,side:int,k:float,turn:float,water:bool)->void:
	# Both anchors lie on one actual outer-mesh edge. No bilinear shortcuts
	# across a steep gully. The centre of the source Crag is solid at y=.19.
	var root:=b
	if water:root=a.lerp(b,clampf((.075-a.y)/(b.y-a.y),.0,1.))
	var p:=Vector2(root.x,root.z)
	var clearance:=p.distance_to(p.clamp(Vector2.ZERO,origin*2.))
	var width:=minf((clearance-.64)/1.612,k)
	if width<.31 or _occupied(root,width*1.612):return
	var angle:=side*PI*.5+turn
	var depth:=(.34 if water else .61)+.156*sin(turn*4.79)
	var size:=Vector3(1.,depth,.663+.083*cos(turn*5.14))*width
	geo.place("Crag",root-Vector3.UP*size.y*.19,1.,angle,size)
	if turn>-.13 or a.y<-.14:return
	var toe:=a.lerp(root,.29)
	if toe.distance_squared_to(root)<.963:return
	var scale_k:=minf(.75,width*.48)
	if _occupied(toe,scale_k*.758):return
	geo.place("Stone",toe-Vector3.UP*.083*scale_k,scale_k,angle+.47,Vector3(1.,.81,.68))

func _outcrops(field,geo:Landscape)->void:
	# 使用专属种子和地形噪声。外坡的树和石只落在原顶点或相邻
	# 顶点连线上，视觉上的起伏与实际绘制出的三角形一致。
	var stream:=RandomNumberGenerator.new()
	stream.seed=field.salt+180437
	var town:=country in ["level2","level8"]
	for side in 4:
		var span:int=field.size.x if side%2==0 else field.size.y
		for lane in range(1,span-1,3):
			var station:=lane+stream.randi_range(-1,1)
			var last:Vector3=field.apron(side,station,2)
			for strip in range(3,15):
				var root:Vector3=field.apron(side,station,strip)
				var p:=Vector2(root.x,root.z)
				if p.distance_to(origin)>origin.length()*1.038:break
				var shade:=contour.get_noise_2dv(p*2.31)
				var chance:=stream.randf()
				if not dry and root.y>.075 and last.y<=.075:
					if chance<.49+.43*shade:
						_shelf(geo,last,root,side,stream.randf_range(1.02,2.36),stream.randf_range(-.61,.55),true)
					elif strip<10:
						var lip:=last.lerp(root,(.075-last.y)/(root.y-last.y))
						var shoot:=stream.randf_range(.76,1.237)
						var tilt:=stream.randf()*TAU
						if not _occupied(lip,1.15):
							geo.place("Reeds",lip-Vector3.UP*.058,shoot,tilt)
				elif town and strip==3 and lane%15==1 and root.y>.682:
					geo.place("House",root-Vector3.UP*.142,.723,PI*.5*side)
				elif root.y>.39 and strip%3==1:
					var exposure:=absf(root.y-last.y)/maxf(.01,last.distance_to(root))
					if chance>.842-.19*exposure:
						var turn:=stream.randf_range(-.52,.64)
						if stream.randf()>.58:turn+=PI
						_shelf(geo,last,root,side,stream.randf_range(1.02,2.43),turn,false)
					elif chance<.355+.51*shade+(.21 if country=="level6" else .0):
						if country!="level1" or strip>4:
							var species:="Maple" if stream.randf()<.17 else "Pine"
							var height_k:=stream.randf_range(.74,1.484)
							var yaw:=stream.randf()*TAU
							if not _occupied(root,2.91):
								geo.place(species,root-Vector3.UP*.162,height_k,yaw)
				last=root
	for outlet in outlets:
		_rocks(field,geo,outlet,stream)

func _rocks(field,geo:Landscape,outlet:Vector3i,rng:RandomNumberGenerator)->void:
	# 横向找岬角水线。其余岩岸按向外的深度采样，易漏掉平行于外圈的礁石。
	for strip in range(3,13):
		var lane:=outlet.y-4*outlet.z
		var last:Vector3=field.apron(outlet.x,lane,strip)
		for step in 18:
			lane+=outlet.z
			var root:Vector3=field.apron(outlet.x,lane,strip)
			if root.y<.073 and last.y>=.073:
				var shore:=last.lerp(root,(last.y-.073)/(last.y-root.y))
				if strip in [3,6,10] and rng.randf()<.86:
					var scale_k:=rng.randf_range(.97,1.49)
					var yaw:=rng.randf()*TAU
					if not _occupied(shore,1.32):
						geo.place("Reeds",shore-Vector3.UP*.044,scale_k,yaw)
				elif rng.randf()>.15:
					var s:=rng.randf_range(1.14,2.35)
					if country.is_empty():
						geo.place("Crag",shore-Vector3.UP*s*.248,s,rng.randf()*TAU,Vector3(1.43,rng.randf_range(.49,.86),.89))
					else:
						_shelf(geo,last,root,outlet.x,s,rng.randf_range(-.44,.43)+PI*.5,true)
				if strip in [6,9,11]:
					var tree:Vector3=field.apron(outlet.x,lane-outlet.z*rng.randi_range(3,5),strip)
					if tree.y>.4:
						var scale_k:=rng.randf_range(1.01,1.51)
						var yaw:=rng.randf()*TAU
						if not _occupied(tree,2.91):
							geo.place("Pine",tree-Vector3.UP*.15,scale_k,yaw)
				break
			last=root
