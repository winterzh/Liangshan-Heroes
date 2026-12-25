extends RefCounted
## 驻守战的矮草与人行痕迹。林下层主动避开了整个寨内、营地和军道，
## 这里按可通行宽度留出路心。只在布景完成后写一次已有草地批次与顶点色。
const Land=preload("res://chronicle/terrain/landform.gd")
const Landscape=preload("res://scripts/landscape.gd")
const Layout=preload("res://chronicle/core/liangshan_layout.gd")
const Roads=preload("res://chronicle/defense/three_roads.gd")
const T=Land.T
const LOW:=[T.GRASS,T.PLAIN,T.DRYHILL,T.MARSH,T.SHORE,T.REEDS,T.ROAD]
const ROOTS:=["Orchard","Sedge","Releaf","BankSedge","Bulrush","Reeds","Stone","Trail","Bamboo"]
var land:Land
var geo:Landscape
var rng:=RandomNumberGenerator.new()
var occupied:=PackedByteArray()
var traffic:=PackedFloat32Array()
var shelter:=PackedFloat32Array()
var clearings:Dictionary
var camps:Array[Vector2]=[]
var hall:=Vector2.INF
var stats:={"court":0,"road":0,"camp":0,"shore":0,"leaves":0,"tufts":0}
var mobile:=DesktopHost.mobile


static func plant(region,chart)->void:
	var field:Land=region.field
	if not field.defense or field.course.is_empty():return
	var layer:=new()
	layer.land=field
	layer.geo=region.geo
	layer.clearings=region.settlement.keep_clear
	layer.rng.seed=field.salt+840037
	layer._survey(region.settlement.defense,chart)
	layer._sow()
	region.geo.set_meta(&"meadow84",layer.stats)


func _stroke(buffer:PackedFloat32Array,a:Vector2,b:Vector2,width:float,power:float)->void:
	# 米格上的胶囊笔触。路口取并集，堆叠的脚印不会变黑。
	var radius:=Vector2.ONE*width
	var lo:=Vector2i((a.min(b)-radius).floor()).max(Vector2i.ZERO)
	var hi:=Vector2i((a.max(b)+radius).ceil()).min(land.size-Vector2i.ONE)
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var p:=Vector2(x,z)
			var nearest:=a if a==b else Geometry2D.get_closest_point_to_segment(p,a,b)
			var k:=x+z*land.size.x
			var stamp:=power*(1.-smoothstep(.11*width,width,p.distance_to(nearest)))
			buffer[k]=maxf(buffer[k],stamp)


func _bucket(p:Vector2)->int:
	return floori(p.x*2.)+floori(p.y*2.)*land.size.x*2


func _tent(item:MeshInstance3D)->void:
	# 从实际朝向和倾斜后的包围盒留出绳桩和帐脚，不依赖模型尺寸常量。
	var box:=item.transform*item.get_aabb()
	var a:=Vector2(box.position.x,box.position.z)-Vector2.ONE*.14
	var b:=Vector2(box.end.x,box.end.z)+Vector2.ONE*.14
	var lo:=Vector2i((a*2.).floor()).max(Vector2i.ZERO)
	var hi:=Vector2i((b*2.).ceil()).min(land.size*2)
	for z in range(lo.y,hi.y):
		for x in range(lo.x,hi.x):occupied[x+z*land.size.x*2]=1


func _survey(fort,chart)->void:
	var n:=land.size.x*land.size.y
	occupied.resize(n*4)
	traffic.resize(n)
	shelter.resize(n)
	land.verge84.resize(n)
	# 占位只读合批前的根心，避免重复播种，也不从显卡取实例数据。
	for batch:Array in geo.batches.values():
		if batch[0] not in ROOTS:continue
		for tf:Transform3D in batch[1]:
			var p:=Vector2(tf.origin.x,tf.origin.z)
			if land.at_m(p)>=0:occupied[_bucket(p)]=1
	for cell:Vector2i in land.walls:
		var p:=land.center(cell)
		var along:=Vector2.DOWN if land.walls[cell] else Vector2.RIGHT
		_stroke(shelter,p-along,p+along,3.7,.94)
	if chart.has_meta(&"liangshan_hall_cell"):
		hall=land.center(chart.get_meta(&"liangshan_hall_cell"))
		# 檐下背阴蓄叶，堂前留出集结、出兵和采运的场地。
		_stroke(shelter,hall+Vector2(-5.,-3.4),hall+Vector2(5.,-3.4),2.3,.92)
		for side:float in [-1.,1.]:
			_stroke(shelter,hall+Vector2(5.2*side,-3.4),hall+Vector2(5.2*side,3.15),1.84,.89)
			_stroke(traffic,hall+Vector2(1.3*side,4.7),hall+Vector2(8.9*side,6.5),2.26,.65)
	if not fort.expanded:return
	camps.assign(fort.route_meters)
	for p:Vector2 in camps:_stroke(traffic,p,p,6.38,.89)
	# 各帐实际由坡度和水位选址。兵道向帐门收拢，不按地图格凭空造路。
	for item:Node in fort.get_children():
		if not item is MeshInstance3D or not item.has_meta(&"defense_camp"):continue
		var index:int=item.get_meta(&"defense_camp")
		if index<0 or index>=camps.size():continue
		_tent(item)
		var p:=Vector2(item.position.x,item.position.z)
		var toward:=(camps[index]-p).normalized()
		_stroke(traffic,camps[index],p+toward*.52,1.48,.82)
		_stroke(traffic,p,p,2.05,.96)
		_stroke(shelter,p-toward*.91,p-toward*1.31,2.1,.67)
	for gate:Vector2 in fort.gate_meters:
		_stroke(traffic,gate,gate,5.7,.84)
	# 正式三关图的仓库至金矿与厅前货道。并不查询当前建筑是否在迷雾里。
	if land.level=="skirmish" and chart.get_meta(&"three_roads",false) and hall.is_finite():
		var depot:=land.center(Roads.DEPOT)
		_stroke(traffic,hall+Vector2(-6.,6.5),depot,2.14,.68)
		_stroke(traffic,depot,Vector2(15.,depot.y),1.82,.89)


func _verge(p:Vector2,k:int,kind:int,court:bool)->Vector3:
	var bank:=1.-smoothstep(.76,4.3,land.coast[k])
	var shoulder:=1.-smoothstep(.0,2.22,absf(land.tracks[k]-.83))
	var side:=smoothstep(1.95,3.48,land.course[k].x)
	var cover:=land.noise.get_noise_2dv(p*.778+Vector2(27.3,-19.6))
	var tuft:=land.noise.get_noise_2dv(p*2.41+Vector2(-18.61,46.41))
	var lee:=shelter[k]
	var packed:=traffic[k]*(.93-.33*tuft)
	# 路基以外的沙洲有低草和积芦，西边砍伐区保留枯叶和裸土相间的林床。
	var orchard:=(1.-smoothstep(16.,32.,p.x)) if court else .0
	var height:=smoothstep(.047,.218,land.bed[k])
	var drift:=clampf(.115+1.21*cover+.47*tuft+.66*lee+.52*orchard+.39*bank,.0,1.)
	var growth:=.544+.99*cover+.43*tuft+.272*bank+.469*lee+.19*shoulder
	if kind==T.DRYHILL:growth-=.17
	if kind==T.ROAD:growth*=.41
	growth=clampf(growth,.0,1.)*side*smoothstep(-.24,.64,land.tracks[k])*(1.-.96*packed)
	return Vector3(growth*height,clampf(packed,.0,1.)*height,drift*height*side*(1.-.84*packed))


func _sow()->void:
	var stride:=land.size.x
	for z in range(1,land.size.y-1):
		for x in range(1,land.size.x-1):
			var k:=x+z*stride
			if land.bed[k]<.027:continue
			var p:=Vector2(x,z)
			var c:=Vector2i(x>>1,z>>1)
			var kind:=land.terrain(c)
			if kind not in LOW:continue
			var court:=Layout.RTS_COURT.has_point(c)
			var road:=land.course[k].x<4.92
			var foreshore:=land.coast[k]<4.12
			var camp:=false
			if not court:
				for centre:Vector2 in camps:
					if centre.distance_squared_to(p)<149.:
						camp=true
						break
				if not (road or camp or foreshore or shelter[k]>.01):continue
				# 北岸已有独立的林下、石径、倒木与坡地散布，留出原有景深。
				if z<38 and not road:continue
			var mix84:=_verge(p,k,kind,court)
			land.verge84[k]=mix84
			# 不是每处草茬都需要实体。密度较高处成组，露土处保留空隙。
			if mix84.x<.158 or land.tracks[k]<.093:continue
			if rng.randf()>.062+mix84.x*(.509 if court or camp else .373):continue
			var zone:="court" if court else ("camp" if camp else ("road" if road else "shore"))
			var edge:=land.coast if foreshore and not road else land.tracks
			var normal:=Vector2(edge[k+1]-edge[k-1],edge[k+stride]-edge[k-stride])
			var angle:=normal.angle()+PI*.5 if normal.length_squared()>.041 else rng.randf()*TAU
			var along:=Vector2.from_angle(angle+rng.randfn(.0,.29))
			var core:=p+Vector2(rng.randf_range(-.44,.44),rng.randf_range(-.44,.44))
			var width:=rng.randf_range(.74,1.21)
			var count:=3 if mix84.x>.66 else 2
			for j in count:
				var step:=.0 if j==0 else (.58 if j==1 else -.649)
				var q:=core+along*(step*width)+along.orthogonal()*rng.randfn(.0,.155)
				_place(q,mix84,zone)


func _place(p:Vector2,blend:Vector3,zone:String)->void:
	var c:=Vector2i((p*.5).floor())
	if land.terrain(c) not in LOW or occupied[_bucket(p)]:return
	if clearings.has(c) and zone=="shore":return
	if land.sample(land.tracks,p)<.158 or land.sample(traffic,p)>.49:return
	var index:=roundi(p.x)+roundi(p.y)*land.size.x
	if land.course[index].x<2.61:return
	if land.near_water(p)<.793:return
	var foot:=land.position(p)
	if foot.y<.137:return
	var off:=(p-hall).abs()
	if off.x<5.43 and off.y<3.79:return
	var cell:=Vector2i(p.floor())
	var k:=cell.x+cell.y*land.size.x
	var bed:=land.bed
	var opposite:=bed[k+land.size.x+1]
	var dx:=maxf(absf(bed[k+1]-bed[k]),absf(bed[k+land.size.x]-opposite))
	var dz:=maxf(absf(bed[k+land.size.x]-bed[k]),absf(bed[k+1]-opposite))
	if maxf(dx,dz)>(.144 if mobile else .337):return
	var fallen:=zone=="court" and blend.z>.414 and rng.randf()<.282*blend.z
	var width:=rng.randf_range(.856,1.37)*(.842+.282*blend.x)
	var height:=rng.randf_range(.57,.94)*(.657+.394*blend.x)
	if zone in ["shore","road"]:height*=1.21
	if fallen:height=.978
	var shape:=Vector3(width,height,width*rng.randf_range(.684,.891))
	if mobile:
		# 移动端矮草走早期根心风摆，沿用等比缩放，根部微埋。
		shape=Vector3.ONE*minf(width,height)
		foot.y+=.005 if fallen else -.013
	geo.place("Releaf" if fallen else "Orchard",foot,1.,rng.randf()*TAU,shape)
	occupied[_bucket(p)]=1
	stats[zone]+=1
	stats["leaves" if fallen else "tufts"]+=1
