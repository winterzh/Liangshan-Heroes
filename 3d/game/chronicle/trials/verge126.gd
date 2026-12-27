extends RefCounted
## 沿路肩、水线和砌石边缘长草，中心留给车辙和技能。只读布景距离图。
## 取样只依赖房间种子，手机从同一簇减株，不改变沿岸其余布景的位置。
const GREEN := ["GrassEdge","Grass","Grass","OrchardEdge","Sward","GrassEdge","Grass"]
const DRY := ["GrassEdge","OrchardEdge","ReleafEdge","Grass","GrassEdge","ReleafEdge"]
const LEAVES := ["ScatterMaple","ScatterGinkgo","ScatterNeedle","ScatterPebble","ScatterTwig"]

# 与 scenery 的三个铺石院落一致，负值是院内。采用轴向距离，墙角也是直角。
static func court_margin(point:Vector2)->float:
	var d:=(point-Vector2(12.,7.5)).abs()
	var main:=maxf(d.x-12.4,d.y-7.44)
	var camp:=maxf(absf(d.x-28.)-6.8,d.y-10.3)
	var drill:=maxf(d.x-9.83,absf(d.y-14.2)-3.9)
	return minf(main,minf(camp,drill))

static func dress(grove,season:int,lot:int,lean:bool)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([lot,126])
	var wet:=season==1
	var limit:=143 if wet else 97
	var count:=0
	var grass:=GREEN if wet else DRY
	var roots:=PackedVector3Array()
	for attempt in 1650:
		if count>=limit:break
		var root:=Vector2(rng.randf_range(-23.,47.),rng.randf_range(-11.,26.))
		var at:=Vector2i((root-grove.MAP_ORIGIN)*grove.DENSITY)
		var shade:Color=grove._field.get_pixelv(at)
		if shade.r>.463 or shade.b>.53 or shade.g>.29:continue
		var edge:=2. if wet else court_margin(root)
		if edge<-.046:continue
		# 路外留出斑驳的空地，石台旁零星生草，不排成一圈绿篱。
		var favored:=shade.r>.043 or shade.b>.016 or shade.g>.009 or edge<.66
		if not favored and rng.randf()>(.21 if wet else .049):continue
		if not grove._clear_of_iron(root,.31):continue
		var axis:=Vector2.from_angle(rng.randf_range(-1.47,1.47))
		if shade.r>.047:
			var dx:float=grove._field.get_pixel(at.x+1,at.y).r-grove._field.get_pixel(at.x-1,at.y).r
			var dz:float=grove._field.get_pixel(at.x,at.y+1).r-grove._field.get_pixel(at.x,at.y-1).r
			if dx*dx+dz*dz>.003:axis=Vector2(-dz,dx).normalized()
		var spread:=rng.randf_range(.31,.922)
		var k:=rng.randf_range(.71,1.28)
		var n:=rng.randi_range(6,14) if wet else rng.randi_range(4,10)
		for j in n:
			var v:=axis*rng.randfn(.0,spread)+axis.orthogonal()*rng.randfn(.0,.281)
			var p:=root+v
			var pick:=rng.randi_range(0,grass.size()-1)
			var turn:=rng.randf()*TAU
			var scale_factor:=k*rng.randf_range(.71,1.24)*(1.-.39*smoothstep(.12,1.35,v.length()))
			var litter:=rng.randf()
			if lean and j>1 and j%3!=0:continue
			if not wet and court_margin(p)<-.083:continue
			var spot:=Vector2i((p-grove.MAP_ORIGIN)*grove.DENSITY)
			if not Rect2i(0,0,grove.WIDTH,grove.HEIGHT).has_point(spot):continue
			var sample:Color=grove._field.get_pixelv(spot)
			if sample.r>.509 or sample.g>.357 or sample.b>.58 or not grove._clear_of_iron(p,.38):continue
			if litter<.188:
				var index:=(0 if season==0 else (2 if wet else 3))+pick%2
				grove._place(LEAVES[index],p,Vector3.ONE*scale_factor*1.28,turn)
				continue
			var kind:String=grass[pick] if sample.b<.154 else "BankSedge"
			grove._place(kind,p,Vector3(1.11,.766,1.15)*scale_factor,turn,-.015)
			roots.append(Vector3(p.x,p.y,.31*scale_factor+.16))
		count+=1
	for foot in roots:
		var point:=Vector2(foot.x,foot.y)
		grove._stamp(point,point,foot.z,false,.287)
