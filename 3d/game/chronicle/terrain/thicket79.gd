extends RefCounted
## 梁山林下层。只在地物落位后采种一次，不占寻路格，不消耗战局随机数。
## 借用林冠系统切换曲面细节，建造预览与实建共用原有的可恢复变换。
const Land=preload("res://chronicle/terrain/landform.gd")
const Landscape=preload("res://scripts/landscape.gd")
const Layout=preload("res://chronicle/core/liangshan_layout.gd")
const Plots=preload("res://chronicle/terrain/plots.gd")
const Garden=preload("res://chronicle/terrain/rock_garden79.gd")
const Bud=preload("res://chronicle/terrain/bud81.gd")
const LEAVES=preload("res://chronicle/terrain/thicket79.gdshader")
const LIBRARY:="res://models/thicket79.glb"
const T=Land.T
const NATURAL:=[T.FOREST,T.DRYHILL,T.CLIFF,T.GRASS,T.PLAIN,T.SHORE,T.MARSH]
const TREES:=["Pine","PineInk","Maple","MapleInk","Willow","WillowInk","Bamboo"]
enum {BUSH,FERN,SWARD,LITTER,DRIFT,SNAG}
const KINDS:=["Bush","Fern","Sward","Litter","Drift","Snag"]
const SPACE:=[.263,.157,.077,.053,.071,.089]
const FADE:=[78.,66.,58.,38.,53.,58.]
const CHUNK:=16.
const DETAIL_BUDGET:=80000
# 9.1m 时近模已沿 UV2/COLOR 完全收回。为镜头跨帧移动、风摆与地表
# 三角面折线额外保留 3.25m，再加各块实际高度和坡差。沿用林冠的退出滞回。
const DETAIL_REACH:=12.35
var land:Land
var reserved:Dictionary
var rng:=RandomNumberGenerator.new()
var occupied:Dictionary={}
var shade:=PackedFloat32Array()
var trunks:=PackedVector3Array()
var rocks:=PackedVector3Array()
var patches:Dictionary={}
var counts:=PackedInt32Array([0,0,0,0,0,0])
var trail_bounds:=Rect2()
# 对应原模的净空半径。战役的山岩、卵石和竹根另有规格。
var rock_radius:=Vector2(.84,.583)
var trunk_radius:=Vector2(.21,.153)

static func plant(region,chart) -> void:
	if not region.field.defense or not chart.get_meta("liangshan_rts_court",false):return
	var forest:=new()
	forest.land=region.field
	forest.reserved=region.settlement.keep_clear
	forest._scatter(region.geo,region.field.level=="skirmish" and region.settlement.defense.expanded)
	forest._bind(region.geo,region.settlement.defense.plots)

func _site(cell:Vector2i) -> bool:
	return land.terrain(cell) in NATURAL and not Layout.RTS_TERRACE.has_point(cell) \
		and not reserved.has(cell) and not land.walls.has(cell)

func _reserve(p:Vector2,radius:float) -> void:
	# Store overlapping exclusion discs in metre buckets, including room for
	# the widest new root. Only the root is tested. Leaves can interlace.
	var reach:=Vector2.ONE*(radius+.46)
	var lo:=Vector2i((p-reach).floor())
	var hi:=Vector2i((p+reach).floor())
	var obstacle:=Vector3(p.x,p.y,radius)
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var key:=Vector2i(x,z)
			if not occupied.has(key):occupied[key]=[]
			occupied[key].append(obstacle)

func _survey(geo:Landscape) -> void:
	shade.resize(land.grid.size())
	for batch:Array in geo.batches.values():
		var kind:String=batch[0]
		var tree:=kind in TREES
		if not tree and kind not in ["Stone","Crag"]:continue
		for t:Transform3D in batch[1]:
			var p:=Vector2(t.origin.x,t.origin.z)
			var c:=Vector2i((p*.5).floor())
			if land.terrain(c)<0 or (land.defense and Layout.RTS_TERRACE.has_point(c)):continue
			var k:=t.basis.x.length()
			if not tree:
				var size:=k*(rock_radius.x if kind=="Crag" else rock_radius.y)
				_reserve(p,size)
				if size>.16 and _site(c):rocks.append(Vector3(p.x,p.y,size))
				continue
			_reserve(p,k*(trunk_radius.x if kind=="Bamboo" else trunk_radius.y))
			trunks.append(Vector3(p.x,p.y,k))
			# 跨过地块边界形成连续林缘，林内偏冷湿，外围渐变为开花草地。
			for z in range(maxi(c.y-3,0),mini(c.y+4,land.h)):
				for x in range(maxi(c.x-3,0),mini(c.x+4,land.w)):
					var d:=p.distance_to(land.center(Vector2i(x,z)))
					var i:=x+z*land.w
					shade[i]=minf(1.,shade[i]+.86*(1.-smoothstep(.65,3.6+1.78*k,d)))

func _room(p:Vector2,radius:float) -> bool:
	var bucket:=Vector2i(p.floor())
	if not occupied.has(bucket):return true
	for other:Vector3 in occupied[bucket]:
		var gap:=radius+other.z
		if p.distance_squared_to(Vector2(other.x,other.y))<gap*gap:return false
	return true

func _grow(species:int,p:Vector2,k:float,age:float,fixed_yaw:=INF,road_margin:=1.43) -> void:
	var c:=Vector2i((p*.5).floor())
	if not _site(c):return
	var texel:=roundi(p.x)+land.size.x*roundi(p.y)
	# 战役只有道路距离场。驻守战另有通往军营的三路军道。
	if not land.course.is_empty() and land.course[texel].x<3.72:return
	if land.sample(land.tracks,p)<road_margin:return
	var shoreline:=land.near_water(p)
	if shoreline<(.93 if species==BUSH else .53):return
	var altitude:=land.sample(land.heights,p)
	if altitude<.124:return
	var radius:float=SPACE[species]*k
	if not _room(p,radius):return
	var verge:=1.
	if trail_bounds.has_point(p):
		var gap:=Garden.path_distance(p)
		if gap<.319 or (species==LITTER and gap<.433):return
		if species==SNAG and gap<1.568:return
		if species==BUSH and gap<.767+.526*k:return
		if species==FERN and gap<.578+.347*k:return
		# 路心偶见碎叶和伏地小草。植丛在路肩逐渐长高；不改变通行格。
		if species in [SWARD,DRIFT]:
			verge=smoothstep(.34,1.077,gap)
			if fposmod(p.dot(Vector2(12.319,-6.203)),1.)>.077+1.34*verge:return
	var bucket:=Vector2i(p.floor())
	# Reject sheer triangles; keeping the floor and plant on the same
	# triangle avoids roots hovering near a change of slope.
	var i:=bucket.x+bucket.y*land.size.x
	var opposite:=p.x-bucket.x+p.y-bucket.y>1.
	var edge:=land.heights[i+(land.size.x+1 if opposite else 0)]
	var dx:=land.heights[i+1]-edge
	var dz:=land.heights[i+land.size.x]-edge
	if dx*dx+dz*dz>1.91:return
	var canopy:=shade[c.x+land.w*c.y]
	var damp:=clampf(canopy*.742+.471*(1.-smoothstep(2.,10.5,shoreline)),0.,1.)
	# 倒三角的两邻边交换方向。归一化斜率只供叶面法线及木质枝干使用。
	var slope:=Vector2(-dz,-dx) if opposite else Vector2(dx,dz)
	var profile:=rng.randf()
	var depth:=rng.randf_range(.777,1.151)
	var rise:=.763+profile*.449
	var reach:=1.
	match species:
		SWARD:
			# 独立控制根幅和高度。低草铺展、穗草窄高，不作等比缩放。
			rise=(.41+.929*profile*profile)*(.986-.133*damp)
			reach=1.491-.359*profile+.151*damp
		DRIFT:
			rise=.535+.618*profile
			reach=1.31+.329*damp
		FERN:
			rise=.557+.662*profile
			reach=1.33-.235*profile
		BUSH:
			rise=.577+.537*profile
			reach=1.39-.25*profile
		LITTER:
			reach=1.184+.346*profile
	rise*=.232+.768*verge
	reach*=.524+.476*verge
	var stretch:=Vector3(reach,rise,reach*depth)*k
	var yaw:=rng.randf_range(.0,TAU) if fixed_yaw==INF else fixed_yaw
	var basis:=Basis(Vector3.UP,yaw).scaled_local(stretch)
	var anchor:=Vector3(p.x,altitude,p.y)
	var key:=Vector3i(floori(p.x/CHUNK),floori(p.y/CHUNK),species)
	if not patches.has(key):patches[key]=[[],[]]
	patches[key][0].append(Transform3D(basis,anchor))
	patches[key][1].append(Color(age,damp,.5+.333*slope.x,.5+.333*slope.y))
	counts[species]+=1
	_reserve(p,radius)

func _windfall() -> void:
	# 枯枝横卧坡上。约束两端，防止穿入树干、石块或陡然抬升的岩面。
	var fallen:=PackedVector2Array()
	for trunk:Vector3 in trunks:
		if rng.randf()>.237:continue
		for attempt in 3:
			var p:=Vector2(trunk.x,trunk.y)+Vector2.from_angle(rng.randf_range(.0,TAU))*rng.randf_range(.83,2.67)
			if not _site(Vector2i((p*.5).floor())):continue
			var allowed:=true
			for dead:Vector2 in fallen:
				if dead.distance_squared_to(p)<27.04:
					allowed=false
					break
			if not allowed:continue
			var n:=land.normal_at(p)
			var angle:=Vector2(-n.z,n.x).angle()+rng.randf_range(-.51,.51)
			if rng.randf()<.5:angle+=PI
			var k:=rng.randf_range(.772,1.201)
			var axis:=Vector2.from_angle(angle)*.552*k
			for probe:Vector2 in [p-axis,p+axis,p-axis*.5,p+axis*.5]:
				if not _site(Vector2i((probe*.5).floor())) or not _room(probe,.09*k) \
						or land.near_water(probe)<.72 or land.sample(land.tracks,probe)<1.48:
					allowed=false
					break
			if not allowed:continue
			var uneven:=land.ground(p-axis)+land.ground(p+axis)-2.*land.ground(p)
			if absf(uneven)>.143:continue
			var before:=counts[SNAG]
			_grow(SNAG,p,k,rng.randf(),-angle)
			if before==counts[SNAG]:continue
			fallen.append(p)
			for weight:float in [-.91,-.47,.47,.91]:_reserve(p+axis*weight,.072*k)
			break

func _roots() -> void:
	for trunk:Vector3 in trunks:
		var p:=Vector2(trunk.x,trunk.y)
		var k:=clampf(trunk.z,.742,1.25)
		var lee:=rng.randf_range(-PI,PI)
		var age:=rng.randf()
		# 积叶团在背风侧收拢，距树心越远越散，并留一侧裸露的树根。
		for j in rng.randi_range(9,15):
			var spread:=rng.randf()
			var offset:=Vector2.from_angle(lee+rng.randfn(.0,.991))*(.26+1.74*spread*spread)*k
			_grow(LITTER,p+offset,rng.randf_range(.748,1.493),age)
		for j in rng.randi_range(2,4):
			var q:=p+Vector2.from_angle(lee+rng.randfn(-1.86,.66))*rng.randf_range(.52,1.64)*k
			_grow(FERN,q,rng.randf_range(.627,1.403),age)
		if rng.randf()<.505:
			# 林缘灌木共用主轴，矮侧枝相接成不对称弧形，其余树旁保留透景空隙。
			var q:=p+Vector2.from_angle(lee+.94)*rng.randf_range(1.08,2.34)
			var side:=Vector2.from_angle(lee-.42)*rng.randf_range(.564,.892)
			_grow(BUSH,q,rng.randf_range(1.074,1.388),age)
			_grow(BUSH,q+side,rng.randf_range(.693,1.022),age)
			if rng.randf()<.39:
				_grow(BUSH,q-side.rotated(.359),rng.randf_range(.547,.844),age)
			_grow(DRIFT,q+side.rotated(1.452),rng.randf_range(.923,1.214),age)
	for rock:Vector3 in rocks:
		var p:=Vector2(rock.x,rock.y)
		var canopy:=shade[floori(p.x*.5)+floori(p.y*.5)*land.w]
		if canopy<.1 and land.near_water(p)>7.34:continue
		var lee:=rng.randf_range(-PI,PI)
		var age:=rng.randf()
		for j in rng.randi_range(3,6):
			var q:=p+Vector2.from_angle(lee+rng.randfn(.0,.78))*(rock.z+rng.randf_range(.129,.586))
			var species:=FERN if j==0 else (DRIFT if j==1 else SWARD)
			_grow(species,q,rng.randf_range(.65,1.151),age)

func _drifts() -> void:
	# 草窠沿等高线相连。用两种空间频率分开林下湿丛与干燥的空隙。
	for z in land.h:
		for x in land.w:
			var c:=Vector2i(x,z)
			if not _site(c):continue
			var p:=land.center(c)
			var canopy:=shade[x+z*land.w]
			var shore:=1.-smoothstep(3.,12.6,land.near_water(p))
			if canopy<.02 and shore<.1 and land.terrain(c)!=T.FOREST:continue
			var local:=land.noise.get_noise_2dv(p*.518+Vector2(56.,-103.))
			var cover:=maxf(canopy,.51 if land.terrain(c)==T.FOREST else .0)
			var density:=clampf(.053+.642*cover+.342*shore+.751*local,.0,1.)
			if rng.randf()>density+.259:continue
			var normal:=land.normal_at(p)
			var angle:=Vector2(-normal.z,normal.x).angle()
			# 沿等高线伸展的小群，每群规模随湿度而异。将三角面优先给
			# 临湖边坡，避免把整张驻守图均匀铺成同一密度。
			for j in (4 if shore>.28 and cover>.36 else 3):
				if rng.randf()>density:continue
				var q:=p+Vector2(rng.randf_range(-1.286,1.286),rng.randf_range(-1.286,1.286))
				var sprout:=land.noise.get_noise_2dv(q*1.85+Vector2(41.,53.))
				var age:=clampf(.43+local*.59+sprout*.67+rng.randf_range(-.198,.212),.0,1.)
				var axis:=Vector2.from_angle(angle+rng.randfn(.0,.433))
				var normal_axis:=axis.orthogonal()
				var scale_factor:=rng.randf_range(.755,1.303)
				var mat:=sprout<.034 and rng.randf()<.19+.433*shore
				var mulch:=not mat and age<.541 and cover>.24
				var span:=rng.randf_range(.498,1.221)
				var breadth:=rng.randf_range(.103,.348)
				var group:=rng.randi_range(5,11)
				for stem in group:
					var along:=rng.randf_range(-1.,1.)
					var cross:=rng.randfn(.0,breadth)+.241*along*along
					var offset:=axis*along*span+normal_axis*cross
					var kind:=SWARD
					if mat and stem<4:kind=DRIFT
					elif stem==0 and sprout>.071:kind=FERN
					elif mulch and stem<3:kind=LITTER
					var size:=clampf(scale_factor*rng.randf_range(.746,1.335)*(1.-.24*absf(along)),.48,1.431)
					_grow(kind,q+offset,size,age)

func _shoulders() -> void:
	# 沿同一条折线累计弧长，左右路肩独立取样。弯道内侧也按整条
	# 折线的最短距离复核，避免在折返点拦住路心。
	if not trail_bounds.has_area():return
	for side:float in [-1.,1.]:
		var station:=rng.randf_range(.046,.326)
		for j in range(1,Garden.TRAIL.size()):
			var start:Vector2=Garden.TRAIL[j-1]
			var line:Vector2=Garden.TRAIL[j]-start
			var along:=line.normalized()
			var outward:=along.orthogonal()*side
			var distance:=line.length()
			while station<distance:
				var centre:=start+along*station
				station+=rng.randf_range(.21,.434)
				var growth:=land.noise.get_noise_2dv(centre*.681+outward*3.19)
				var age:=clampf(.45+growth*.56+rng.randf_range(-.25,.26),.0,1.)
				var toe:=centre+outward*rng.randf_range(.627,.89)
				var crest:=centre+outward*rng.randf_range(1.008,1.638)
				if rng.randf()<.391+growth*.48:
					_grow(LITTER,toe-outward*.142,rng.randf_range(.617,1.076),age)
				_grow(SWARD,toe,rng.randf_range(.634,.941),age)
				var roll:=rng.randf()+growth*.435
				if roll<.124:continue
				if roll>.874:
					_grow(BUSH,crest+outward*.234,rng.randf_range(.543,.948),age)
				var leafy:=FERN if roll>.461 else DRIFT
				_grow(leafy,crest,rng.randf_range(.616,1.023),age)
				for n in (3 if roll>.644 else 1):
					var p:=toe.lerp(crest,rng.randf())+along*rng.randfn(.0,.237)
					_grow(DRIFT if n==1 else SWARD,p,rng.randf_range(.604,1.092),age)
			station-=distance
	# 挡在板石下的根茎会被 _room 剔除，成簇贴住石边的空隙。
	for stone:Vector3 in rocks:
		var p:=Vector2(stone.x,stone.y)
		if not trail_bounds.has_point(p) or Garden.path_distance(p)>2.841:continue
		var bearing:=rng.randf_range(.0,TAU)
		var age:=rng.randf()
		for i in 7:
			var arm:=Vector2.from_angle(bearing+2.4*i+rng.randf_range(-.244,.244))
			var kind:=FERN if i==0 else (DRIFT if i%3==1 else SWARD)
			_grow(kind,p+arm*(stone.z+rng.randf_range(.086,.326)),rng.randf_range(.594,.895),age)

func _scatter(geo:Landscape,has_trail:bool) -> void:
	if has_trail:
		trail_bounds=Rect2(Garden.TRAIL[0],Vector2.ZERO)
		for knot:Vector2 in Garden.TRAIL:trail_bounds=trail_bounds.expand(knot)
		trail_bounds=trail_bounds.grow(3.)
	rng.seed=land.salt+791023
	_survey(geo)
	_windfall()
	rng.seed=land.salt+791029
	_roots()
	_drifts()
	rng.seed=land.salt+791047
	_shoulders()

func _partition(library:Dictionary) -> void:
	# 一棵进入近距就会细分所在的整块。只切分近模面数高的批次，
	# 稀疏块仍保留单次绘制。按原顺序搬运变换及权重，不抽稀植株。
	var faces:=PackedInt32Array()
	for kind:String in KINDS:
		var fine:ArrayMesh=library[kind+"Near"]
		faces.append(roundi(fine.surface_get_array_index_len(0)/3.))
	var groups:Dictionary={}
	for old:Vector3i in patches:
		var batch:Array=patches[old]
		var transforms:Array=batch[0]
		var key:=Vector3i(old.x*2,old.y*2,old.z)
		if transforms.size()*faces[old.z]<=DETAIL_BUDGET:
			groups[key]=batch
			continue
		for j in transforms.size():
			var tf:Transform3D=transforms[j]
			key.x=floori(tf.origin.x*2./CHUNK)
			key.y=floori(tf.origin.z*2./CHUNK)
			if not groups.has(key):groups[key]=[[],[]]
			groups[key][0].append(tf)
			groups[key][1].append(batch[1][j])
	patches=groups

func _instances(plots:Plots,part:Array,mesh:Mesh) -> MultiMesh:
	var transforms:Array=part[0]
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_custom_data=true
	multi.mesh=mesh
	multi.instance_count=transforms.size()
	var slot:=plots.patches.size()
	plots.patches.append(multi)
	plots.originals.append(transforms)
	plots.attributes[slot]=PackedColorArray(part[1])
	for j in transforms.size():
		var tf:Transform3D=transforms[j]
		multi.set_instance_transform(j,tf)
		multi.set_instance_custom_data(j,part[1][j])
		var c:=Vector2i(floori(tf.origin.x*.5),floori(tf.origin.z*.5))
		if not plots.stems.has(c):plots.stems[c]=[]
		plots.stems[c].append(Vector2i(slot,j))
	return multi

func _bind(geo:Landscape,plots:Plots,layer_name:="Thicket79",dryness:=.0) -> void:
	if patches.is_empty():return
	var library:Dictionary={}
	var source:Node=(load(LIBRARY) as PackedScene).instantiate()
	for item:MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		library[String(item.name)]=item.mesh
	source.free()
	_partition(library)
	geo.canopy.setup()
	var image:=Image.create_from_data(land.size.x,land.size.y,false,Image.FORMAT_RF,land.heights.to_byte_array())
	var soil:=ImageTexture.create_from_image(image)
	var stand:=Node3D.new()
	stand.name=layer_name
	stand.set_meta("kinds",KINDS)
	stand.set_meta("counts",counts)
	geo.add_child(stand)
	var bare:=Bud.meshes(geo,layer_name,library)
	for i in KINDS.size():
		var kind:String=KINDS[i]
		var key:=layer_name+kind
		var shade_mat:=ShaderMaterial.new()
		shade_mat.shader=LEAVES
		shade_mat.set_shader_parameter("species",i)
		shade_mat.set_shader_parameter("fade_at",FADE[i])
		shade_mat.set_shader_parameter("soil",soil)
		shade_mat.set_shader_parameter("extent",land.extent)
		if dryness>.0:shade_mat.set_shader_parameter("dry_season",dryness)
		if geo.sight:shade_mat.set_shader_parameter("sight",geo.sight)
		geo.materials[key]=shade_mat
		# register() retains a mesh reference. The temporary lookup key never
		# leaks into the campaign species library or affects its size checks.
		geo.canopy.library[key]=library[kind+"Near"]
		var detail:Mesh=library[kind+"Near"]
		var basic:Mesh=library[kind]
		var bounds:=detail.get_aabb().merge(basic.get_aabb())
		var half_width:=Vector2(maxf(-bounds.position.x,bounds.end.x),maxf(-bounds.position.z,bounds.end.z)).length()
		for block:Vector3i in patches:
			if block.z!=i:continue
			var batch:Array=patches[block]
			var transforms:Array=batch[0]
			var relief:=.0
			var min_root:=Vector3.INF
			var max_root:=-Vector3.INF
			var padding:=.0
			for j in transforms.size():
				var tf:Transform3D=transforms[j]
				var pigment:Color=batch[1][j]
				var grade:=Vector2(pigment.b-.5,pigment.a-.5).length()/.333
				var span:=half_width*maxf(tf.basis.x.length(),tf.basis.z.length())
				var height:=bounds.size.y*tf.basis.y.length()
				relief=maxf(relief,height+grade*span)
				padding=maxf(padding,span+height)
				min_root=min_root.min(tf.origin)
				max_root=max_root.max(tf.origin)
			var pieces:=Bud.parts(batch) if i==DRIFT and not bare.is_empty() else [batch]
			for part:Array in pieces:
				var trimmed:=part.size()==3
				var node:=MultiMeshInstance3D.new()
				node.name="%s_%d_%d"%[kind,block.x,block.y]+("_bud" if trimmed else "")
				node.multimesh=_instances(plots,part,bare[0] if trimmed else basic)
				node.material_override=shade_mat
				node.extra_cull_margin=1.28
				# 2.36 米包含 plots 将部分根下移的 2.16 米。子批仍沿用原块所有
				# 根的位置和坡差来切换远近模，两批 LOD 与完整源保持同步。
				node.visibility_range_end=FADE[i]+.5*min_root.distance_to(max_root)+padding+2.36
				node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
				stand.add_child(node)
				geo.canopy.register(node,key,transforms,DETAIL_REACH+relief,bare[1] if trimmed else null)
		geo.canopy.library.erase(key)
