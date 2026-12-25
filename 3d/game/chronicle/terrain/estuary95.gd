extends RefCounted
## 梁山水寨。沿实际水线成丛落石、芦穗和贴地草叶。陆军、战船、障碍的格子没有变化。
const Land=preload("res://chronicle/terrain/landform.gd")
const T=Land.T
var field:Land
var geo
var meadow
var rng:=RandomNumberGenerator.new()
var occupied:Dictionary={}
var floating:=PackedVector3Array()
var cove:=0
var flint:=0
var reeds:=0
var fronds:=0
var crown:=PackedVector2Array()


func _free(p:Vector2,c:Vector2i)->bool:
	if field.terrain(c) not in [T.GRASS,T.REEDS,T.SHORE,T.MARSH,T.WATER]:return false
	if meadow.keep_clear.has(c) or field.walls.has(c):return false
	if field.sample(field.tracks,p)<.789:return false
	if meadow.stones.has(meadow._key(p,.44)) or occupied.has(meadow._key(p,.323)):return false
	for lotus in floating:
		if absf(lotus.x-p.x)>1.6:continue
		if Vector2(lotus.x,lotus.y).distance_squared_to(p)<lotus.z:return false
	return true


func _flank(mid:Vector2,along:Vector2,sea:Vector2,patch:float)->void:
	var spread:=rng.randf_range(.82,1.68)
	var tangle:=rng.randf()>.321
	var weight:=smoothstep(-.233,.613,patch)
	var count:=rng.randi_range(6,12) if meadow.desktop else rng.randi_range(4,7)
	var bias:=rng.randf_range(.136,.613)
	var before:=flint+reeds+fronds
	for j in count:
		var t:=rng.randf_range(-1.,1.)
		var height:=1.-t*t*.781
		var shift:=bias+rng.randf_range(-.49,.618)+.182*t
		var p:=mid+spread*t*along-sea*shift
		var c:=Vector2i((p*.5).floor())
		if not _free(p,c):continue
		var spot:=field.position(p)
		if spot.y<-.132 or spot.y>.416 or field.normal_at(p).y<.861:continue
		var yaw:=rng.randf_range(.0,TAU)
		var wet:=spot.y<.064
		var rushing:=tangle and weight>.23
		var scale_by:=rng.randf_range(.63,1.216)*height
		if j%4==0 or not tangle:
			if spot.y<-.064 or spot.y>.284:continue
			var k:=scale_by*rng.randf_range(.167,.604)
			geo.place("Stone",spot-Vector3.UP*(k*.079),k,yaw,Vector3(1.177,.482+.449*rng.randf(),.724))
			flint+=1
		elif rushing and (wet or (j%3==2 and spot.y<.213)):
			var h:=.368+.572*weight
			if spot.y<-.04 and scale_by*h<.368:continue
			geo.place("Reeds",spot-Vector3.UP*.036,.712*scale_by,yaw,Vector3(1.338,h,1.086))
			reeds+=1
		else:
			if spot.y<.003:continue
			var kind:="Grass" if j%3 or not meadow.desktop else "Orchard"
			geo.place(kind,spot-Vector3.UP*.013,scale_by,yaw,Vector3(1.54,1.+.36*weight,.976))
			fronds+=1
		occupied[meadow._key(p,.323)]=true
		meadow._wash(p,.317+.621*weight,.22+.429*float(not tangle))
	if before<flint+reeds+fronds:
		cove+=1
		crown.append(mid)


func _edge(p:Vector2,delta:Vector2,first:float,last:float)->void:
	if (first>.0)==(last>.0) or absf(first-last)<.001:return
	var mid:=p+delta*clampf(first/(first-last),.0,1.)
	var cell:=Vector2i((mid*.5).floor())
	for dz in [-1,0,1]:
		for dx in [-1,0,1]:
			if field.terrain(cell+Vector2i(dx,dz))==T.DOCK:return
	# Gate threshold, ferry pilings and approaches to signal ships remain clear.
	if absf(mid.x-36.)<5.76 and mid.y>90. and mid.y<104.:return
	if mid.x>66. and mid.x<77. and mid.y>58.1 and mid.y<65.4:return
	var texture:=field.noise.get_noise_2dv(mid*.521+Vector2(18.,-81.))
	var patch:=texture+field.noise.get_noise_2dv(mid*1.356)*.461
	if patch<-.374 or rng.randf()>.54+.53*patch:return
	for site in crown:
		if site.distance_squared_to(mid)<1.194:return
	var n:=field.normal_at(mid)
	var sea:=Vector2(n.x,n.z)
	if sea.length_squared()<.002:return
	sea=sea.normalized()
	_flank(mid,sea.orthogonal(),sea,patch)


func plant(sward,region)->void:
	meadow=sward
	field=sward.field
	geo=sward.geo
	rng.seed=field.salt+957173
	for batch:Array in geo.batches.values():
		if batch[0]!="Lotus":continue
		for t:Transform3D in batch[1]:
			var r:=t.basis.x.length()*.714+.276
			floating.append(Vector3(t.origin.x,t.origin.z,r*r))
	for z in range(2,field.size.y-3):
		for x in range(2,field.size.x-3):
			var id:=z*field.size.x+x
			var h:=field.heights[id]
			if absf(field.coast[id])>2.013:continue
			_edge(Vector2(x,z),Vector2.RIGHT,h,field.heights[id+1])
			_edge(Vector2(x,z),Vector2.DOWN,h,field.heights[id+field.size.x])
	region.set_meta(&"shore95",{"clumps":cove,"boulders":flint,"reeds":reeds,"rushes":fronds})
