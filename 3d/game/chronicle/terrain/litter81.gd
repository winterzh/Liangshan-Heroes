extends RefCounted
## 贴地小件。按实景落位一次，不读取隐藏单位，不注册采集点，不修改地图。
## 每片各类小件共用一个不透明表面。远近变化由同一根心的顶点一起收拢。
const Land=preload("res://chronicle/terrain/landform.gd")
const Landscape=preload("res://scripts/landscape.gd")
const Catalog=preload("res://chronicle/scenarios/scenery80.gd")
const Garden=preload("res://chronicle/terrain/rock_garden79.gd")
const SURFACE=preload("res://chronicle/terrain/litter81.gdshader")
const LIBRARY:="res://models/litter81.glb"
const LAYER:="Litter81"
const T=Land.T
const FADE:=[12.5,17.5,23.]
const PATCH:=14.
const KINDS:=["Pebble","Breach","Tile","Ginkgo","Maple","Oak","Needle","Reed","Twig","Straw"]
enum {PEBBLE,BREACH,TILE,GINKGO,MAPLE,OAK,NEEDLE,REED,TWIG,STRAW}
# 碎石在林土、石街各有一组形态，均从同一批有底面的小件生成。
const FORMS:=12
const ROAD_DUST:=[
	Color(.094,.071,.053),Color(.128,.099,.074),Color(.083,.073,.061),
	Color(.121,.115,.104),Color(.143,.106,.079),Color(.079,.073,.067)
]
const TOWN_DUST:=[
	Color(.091,.098,.099),Color(.139,.127,.107),Color(.123,.115,.103),
	Color(.082,.083,.081),Color(.112,.088,.073),Color(.127,.127,.116)
]
const TREES:={
	"Pine":NEEDLE,"PineInk":NEEDLE,"WindPine":NEEDLE,"OldPine":NEEDLE,
	"Bamboo":OAK,"Maple":MAPLE,"MapleInk":MAPLE,"CourtMaple":MAPLE,"BlushMaple":MAPLE,
	"Willow":OAK,"WillowInk":OAK,"ShoreWillow":OAK,"FieldElm":GINKGO
}
const ROOFS:=[
	"House","Hall","Tavern","CourtHome","StoreWing","SilkHouse","TeaHouse","Cuiyun",
	"Gaol","Yamen","Sanctum","Stage","Granary","Stockyard","Tower","Barracks",
	"Workshop","Arsenal","Gate","DamingGate","GaolGate"
]
const WORK:=[
	"Shop","Barter","FineShop","Booth","SilkBooth","RiverBooth","Festival","Pavilion",
	"Supplies","Timber","PackedCart","Market","Wheelwright","Worksite"
]
const AVOID:=[-1,T.WATER,T.DOCK,T.FIELD,T.CLIFF]
const CARDINAL:=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const FLECKS:={
	"rounded_stones":PEBBLE,"old_brick_fragments":TILE,"gravel_clods":BREACH,
	"twigs_bark":TWIG,"pine_needles_leaves":NEEDLE
}


class Piece:
	var kind:=0
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var colours:=PackedColorArray()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var radius:=.0

	func read(source:Mesh)->void:
		var data:=source.surface_get_arrays(0)
		points=data[Mesh.ARRAY_VERTEX]
		normals=data[Mesh.ARRAY_NORMAL]
		colours=data[Mesh.ARRAY_COLOR]
		uv=data[Mesh.ARRAY_TEX_UV]
		if data[Mesh.ARRAY_INDEX]!=null:indices=data[Mesh.ARRAY_INDEX]
		if indices.is_empty():
			indices.resize(points.size())
			for i in indices.size():indices[i]=i
		# 只重排原型一次。顶点色保存原反照率及作者的凹部遮蔽，
		# UV 为粗糙度与相对地面高度，UV2 留给各簇的根心。
		for i in points.size():
			var p:=points[i]
			radius=maxf(radius,Vector2(p.x,p.z).length())
			var colour:=colours[i]
			colour.a=clampf(uv[i].y,0.,1.)
			colours[i]=colour
			uv[i]=Vector2(uv[i].x,p.y)


class Group:
	var roots:=PackedVector3Array()
	var kinds:=PackedInt32Array()
	var poses:=PackedVector4Array()
	var visited:=0

	func insert(root:Vector3,kind:int,pose:Vector4,limit:int,roll:RandomNumberGenerator)->void:
		# 极大自定义地图按片等概率保留，避免预算耗完后南半张地图全空。
		visited+=1
		if roots.size()<limit:
			roots.append(root)
			kinds.append(kind)
			poses.append(pose)
		else:
			var i:=roll.randi_range(0,visited-1)
			if i<limit:
				roots[i]=root
				kinds[i]=kind
				poses[i]=pose


var land:Land
var parts:Array[Piece]=[]
var clusters:Dictionary={}
var scatter:=RandomNumberGenerator.new()
var choose:=RandomNumberGenerator.new()
var weathering:=RandomNumberGenerator.new()
var crowns:Dictionary={}
var street_gaps:Dictionary={}
var density:=76
var shelter:Dictionary={}
var occupied:Dictionary={}
var settled:Dictionary={}
var grove:=Rect2()
var total:=0
var counts:Dictionary={}


static func dress(region,chart)->void:
	var field:Land=region.field
	if field.exercise_shore or field.theme=="snow" or Engine.get_main_loop().has_meta(&"bake_valley80"):return
	var layer:=new()
	layer.land=field
	layer.weathering.seed=811489
	if not layer._load_parts():return
	# 大地图仍保留每块的独立分布，正常战役和小图只受局部密度约束。
	layer.density=clampi(floori(9200.*PATCH*PATCH/field.extent.x/field.extent.y),6,76)
	layer.choose.seed=field.salt+811541
	if field.defense and field.level=="skirmish" and region.settlement.defense.expanded:
		layer.grove=Rect2(Garden.TRAIL[0],Vector2.ZERO)
		for knot:Vector2 in Garden.TRAIL:layer.grove=layer.grove.expand(knot)
		layer.grove=layer.grove.grow(1.58)
	layer.scatter.seed=field.salt+811101
	layer._settled(region.settlement,region.geo,chart)
	layer.scatter.seed=field.salt+811103
	layer._woodland(region.geo)
	layer.scatter.seed=field.salt+811107
	layer._edges()
	if field.defense and not field.verge84.is_empty():
		layer.scatter.seed=field.salt+840109
		layer._garrison()
	# 岸渚附着与林中落叶各用独立的散布流。河面不铺一条连续的碎石边。
	if field.humid and not field.editable and not DesktopHost.mobile:
		layer.scatter.seed=field.salt+900193
		layer._strand()
	if field.level=="level7" and not field.editable:
		layer.scatter.seed=field.salt+901954
		layer._market()
	if not layer.clusters.is_empty():layer._assemble(region.geo)


static func set_quality(geo:Landscape,quality:int)->void:
	var base:=geo.get_node_or_null(LAYER)
	if not base:return
	var reach:float=FADE[clampi(quality,0,2)]
	base.set_meta(&"fade_end",reach)
	geo.materials[LAYER].set_shader_parameter("fade_end",reach)
	for patch:MeshInstance3D in base.get_children():
		patch.visibility_range_end=reach+float(patch.get_meta(&"margin"))


static func set_foundations(geo:Landscape,shadows:Texture2D)->void:
	if geo.materials.has(LAYER):geo.materials[LAYER].set_shader_parameter("foundations",shadows)


func _load_parts()->bool:
	var scene:=load(LIBRARY) as PackedScene
	if not scene:return false
	var root:=scene.instantiate()
	parts.resize(KINDS.size())
	for node:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var kind:=KINDS.find(String(node.name))
		if kind<0:continue
		var piece:=Piece.new()
		piece.kind=kind
		piece.read(node.mesh)
		parts[kind]=piece
		counts[KINDS[kind]]=0
	root.free()
	if parts.has(null):
		push_error("林间地表散件库缺少 "+str(KINDS[parts.find(null)]))
		return false
	for kind in [PEBBLE,BREACH,TILE]:
		var pieces:=_fragments(parts[kind])
		for street:bool in [false,true]:
			for ordinal in FORMS:
				parts.append(_weathered(pieces,kind,street,ordinal))
	return true


static func _root(links:PackedInt32Array,i:int)->int:
	while links[i]!=i:i=links[i]
	return i


static func _fragments(model:Piece)->Array[Piece]:
	# 硬边法线令 glTF 同一角点出现多个顶点。只在连通性判断时焊接位置，
	# 不依赖 GLB 排序；复制几何时完整保留断面、色差和法线。
	var links:=PackedInt32Array()
	var corners:Dictionary={}
	for i in model.points.size():
		var key:=Vector3i((model.points[i]*100000.).round())
		if not corners.has(key):corners[key]=i
		links.append(corners[key])
	for j in range(0,model.indices.size(),3):
		var a:=_root(links,model.indices[j])
		links[_root(links,model.indices[j+1])]=a
		links[_root(links,model.indices[j+2])]=a
	var separate:Array[Piece]=[]
	var bodies:Dictionary={}
	var ids:=PackedInt32Array()
	for i in model.points.size():
		var id:=_root(links,i)
		if not bodies.has(id):
			bodies[id]=Piece.new()
			separate.append(bodies[id])
		var body:Piece=bodies[id]
		ids.append(body.points.size())
		body.points.append(model.points[i])
		body.normals.append(model.normals[i])
		body.colours.append(model.colours[i])
		body.uv.append(model.uv[i])
	for index:int in model.indices:
		var body:Piece=bodies[_root(links,index)]
		body.indices.append(ids[index])
	return separate


func _weathered(pieces:Array[Piece],kind:int,street:bool,ordinal:int)->Piece:
	var out:=Piece.new()
	out.kind=kind
	var slots:=PackedInt32Array()
	for i in pieces.size():slots.append(i)
	var quantity:=mini(slots.size(),1+ordinal%3)
	if kind==PEBBLE and not street:quantity=mini(slots.size(),2+ordinal%3)
	if kind==TILE and street:quantity=mini(quantity,2)
	var bearing:=weathering.randf_range(-PI,PI)
	var pilot:=.0
	for i in quantity:
		var idx:=weathering.randi_range(0,slots.size()-1)
		var chip:=pieces[slots[idx]]
		slots.remove_at(idx)
		var lo:=Vector3.INF
		var hi:=-Vector3.INF
		for point:Vector3 in chip.points:
			lo=lo.min(point)
			hi=hi.max(point)
		var centre:=(lo+hi)*.5
		centre.y=.0
		var angle:=weathering.randf_range(-PI,PI)
		var breadth:=weathering.randf_range(.489,.974)
		if kind==TILE:breadth*=1.094
		if street:breadth*=.817
		var height:=breadth*weathering.randf_range(.57,.954)
		var seat:=weathering.randf_range(.124,.371)
		if kind==BREACH:
			height*=.763
			seat+=.079
		elif kind==TILE:seat*=.437
		var x:=breadth*weathering.randf_range(.843,1.204)
		var z:=breadth*weathering.randf_range(.755,1.153)
		var tilt:=weathering.randf_range(-.166,.166)*height
		var spin:=Basis(Vector3.UP,angle).scaled_local(Vector3(x,height,z))
		var turn:=Basis(spin.x+Vector3.UP*tilt,spin.y,spin.z+Vector3.UP*weathering.randf_range(-.118,.118)*height)
		var orientation:=turn.inverse().transposed()
		var radius:=maxf((hi.x-lo.x)*x,(hi.z-lo.z)*z)*.5
		var axis:=Vector2.from_angle(bearing+2.366*i+weathering.randf_range(-.33,.33))
		var reach:=weathering.randf_range(.011,.041)
		if i==0:pilot=radius
		else:reach=minf(.289-radius,(radius+pilot)*.94+weathering.randf_range(.008,.079))
		var offset:=Vector3(axis.x*reach,-hi.y*height*seat,axis.y*reach)
		var palette:Array=TOWN_DUST if street else ROAD_DUST
		var earth:Color=palette[weathering.randi_range(0,palette.size()-1)]
		var wear:=weathering.randf_range(.144,.382) if kind==BREACH else .0
		var base:=out.points.size()
		for j in chip.points.size():
			var raw:=chip.points[j]-centre
			var high:=smoothstep(lo.y,hi.y,raw.y)
			# 脆土上沿有缺口；同一硬边的两组顶点严格使用相同的位置变换。
			var rim:=1.-wear*high*(.73+.27*sin(raw.x*57.+raw.z*21.+angle))
			var p:=turn*Vector3(raw.x*rim,raw.y,raw.z*rim)+offset
			var n:=orientation*chip.normals[j]
			n.y+=wear*high*Vector2(n.x,n.z).length()*.54
			var original:=chip.colours[j]
			var stain:=earth*clampf(.532+4.07*original.get_luminance(),.697,1.216)
			var tone:=original.lerp(stain,.904 if kind==BREACH else (.478 if kind==PEBBLE else .257))
			tone.a=original.a
			out.points.append(p)
			out.normals.append(n.normalized())
			out.uv.append(Vector2(chip.uv[j].x,p.y))
			out.colours.append(tone)
			out.radius=maxf(out.radius,Vector2(p.x,p.z).length())
		for index:int in chip.indices:out.indices.append(index+base)
	return out


func _clear(p:Vector2,r:float)->bool:
	var radius:=Vector2.ONE*r
	var a:=Vector2i(((p-radius)*.5).floor())
	var b:=Vector2i(((p+radius)*.5).floor())
	for y in range(a.y,b.y+1):
		for x in range(a.x,b.x+1):
			var c:=Vector2i(x,y)
			if land.terrain(c) in AVOID or land.walls.has(c):return false
			if shelter.has(c):
				for box:Rect2 in shelter[c]:
					if box.grow(r*.69).has_point(p):return false
	return true


func _seat(p:Vector2,r:float,kind:int)->float:
	if not _clear(p,r):return -1.
	var track:=land.sample(land.tracks,p)
	# 有符号路缘距离，负值在路内。碎角砾最多压进路缘一小段。
	if track<r-(.298 if kind==BREACH else .104):return -1.
	var i:=roundi(p.x)+land.size.x*roundi(p.y)
	if not land.course.is_empty() and land.course[i].x<1.84+r:return -1.
	if grove.has_point(p) and Garden.path_distance(p)<.341+r:return -1.
	if land.humid and land.near_water(p)<.129+r:return -1.
	var y:=land.sample(land.bed,p)
	if y<.092:return -1.
	# 主体落在陡折两侧时不拉伸硬瓦片。余下的坡面由顶点按地形三角面贴合。
	var cell:=Vector2i(p.floor())
	var j:=cell.x+cell.y*land.size.x
	var top:=land.bed[j]
	var bottom:=land.bed[j+land.size.x+1]
	var right:=land.bed[j+1]
	var left:=land.bed[j+land.size.x]
	var incline:=maxf(maxf(absf(top-right),absf(top-left)),maxf(absf(bottom-right),absf(bottom-left)))
	if incline>(.253 if kind==TILE else .498):return -1.
	if land.humid and y-incline*r*1.42<.057:return -1.
	return y


func _paving(c:Vector2i)->bool:
	var tile:=land.terrain(c)
	if tile in [T.TOWN,T.PLAZA]:return true
	if tile not in [T.HALL,T.ROAD]:return false
	for step:Vector2i in CARDINAL:
		if land.terrain(c+step) in [T.TOWN,T.PLAZA]:return true
	return tile==T.HALL and (land.theme=="town" or land.defense)


func _mixture(kind:int,p:Vector2,roll:int,street:bool)->int:
	var choice:=float(roll&1023)/1024.
	if kind==BREACH:
		var cell:=Vector2i((p*.5).floor())
		var tree:Vector4=crowns.get(cell,Vector4.ZERO)
		var shaded:=tree.z>.0 and p.distance_squared_to(Vector2(tree.x,tree.y))<tree.z*tree.z
		if street:
			# 扫净的石街不出现连续砂带，只留下零落的青砖、瓦角或卷叶。
			if choice<.339:return -1
			if choice<.516:return int(tree.w) if shaded else OAK
			if choice<.696:kind=TILE
			elif choice<.824:kind=PEBBLE
		elif land.humid and land.near_water(p)<2.59:
			if choice<.327:return REED
			if choice<.404:return TWIG
			if choice<.887:kind=PEBBLE
		elif shaded:
			if choice<.438:return int(tree.w)
			if choice<.567:return TWIG
			if choice<.821:kind=PEBBLE
		elif choice<.281:kind=PEBBLE
	elif kind==TILE and street and choice<.176:return OAK
	var variant:=((roll>>10)&1023)%FORMS
	return KINDS.size()+FORMS*(kind*2+int(street))+variant


func _drop(kind:int,p:Vector2,yaw:float,k:float)->void:
	var width:=scatter.randf_range(.811,1.129)*k
	var length:=scatter.randf_range(.798,1.177)*k
	var r:=parts[kind].radius*maxf(length,width)
	var y:=_seat(p,r,kind)
	if y<.0:return
	# 半径随网格和随机拉伸变化。允许边叶交叠，但不叠放整簇。
	var key:=Vector2i((p*3.).floor())
	if occupied.has(key):return
	occupied[key]=true
	var lift:=k*scatter.randf_range(.817,1.143)
	var shape:=kind
	if kind<=TILE:
		# 在既有散布流之外给每个落点选碎片。换色、转向不移动别处的林下群落。
		var roll:=hash(Vector3(p.x,p.y,yaw))
		var street:=_paving(Vector2i((p*.5).floor()))
		shape=_mixture(kind,p,roll,street)
		if shape<0:return
		var model:=parts[shape]
		var radius:=model.radius*maxf(length,width)
		if kind==BREACH:
			# 路沿的散片离开原先的直线；按新半径重验水线、墙根和路心。
			var jitter:=Vector2.from_angle(float((roll>>20)&255)*TAU/256.)
			var amount:=(.447 if street else .326)*(.167+.833*float((roll>>28)&15)/15.)
			var moved:=p+jitter*amount
			var rise:=_seat(moved,radius,model.kind)
			if rise>=.0:
				p=moved
				y=rise
			elif (radius>r or model.kind!=kind) and _seat(p,radius,model.kind)<.0:return
			if street:
				var space:=Vector2i((p*1.054).floor())
				if street_gaps.has(space):return
				street_gaps[space]=true
		elif radius>r and _seat(p,radius,model.kind)<.0:return
	# 移动到路肩后再检查一次实落点，不挤到先前落下的瓦角、卵石或落叶上。
	var spot:=Vector2i((p*3.).floor())
	if settled.has(spot):return
	settled[spot]=true
	var block:=Vector2i((p/PATCH).floor())
	if not clusters.has(block):clusters[block]=Group.new()
	var pose:=Vector4(length,lift,width,yaw)
	clusters[block].insert(Vector3(p.x,y,p.y),shape,pose,density,choose)


func _run(kind:int,p:Vector2,along:Vector2,span:float,n:int,scale:float)->void:
	# 一端贴障碍，另一端沿风向或坡向散开，避免每片都成圆形。
	var axis:=along.normalized()
	if axis==Vector2.ZERO:axis=Vector2.from_angle(scatter.randf()*TAU)
	var side:=axis.orthogonal()
	var bias:=scatter.randf_range(-.25,.25)
	var scatter_angle:=.317 if kind in [STRAW,REED,NEEDLE] else 1.18
	for j in n:
		var u:=scatter.randf_range(-.98,.97)
		var q:=p+axis*span*u+side*(bias*u*u+scatter.randfn(.0,.13+.099*absf(u)))
		var angle:=axis.angle()+scatter.randfn(.0,scatter_angle)
		if scatter.randf()<.42:angle+=PI
		var k:=scale*scatter.randf_range(.691,1.168)*(1.-.127*absf(u))
		_drop(kind,q,angle,k)


func _reserve(centre:Vector2,half:Vector2)->void:
	var box:=Rect2(centre-half,half*2.)
	var lo:=Vector2i((box.position*.5).floor()).max(Vector2i.ZERO)
	var hi:=Vector2i((box.end*.5).floor()).min(Vector2i(land.w-1,land.h-1))
	for y in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var key:=Vector2i(x,y)
			if not shelter.has(key):shelter[key]=[]
			shelter[key].append(box)


func _building(list:Array,kind:String,p:Vector2,half:Vector2,yaw:float)->void:
	var along:=Vector2.RIGHT.rotated(-yaw)
	var across:=along.orthogonal()
	var envelope:=along.abs()*half.x+across.abs()*half.y
	_reserve(p,envelope*(.72 if kind in ROOFS else .643))
	list.append([p,along,half,kind])


func _settled(host,geo:Landscape,chart)->void:
	# 从实际房檐和摆摊方向生成滴水线。批量布景直接读取放置记录，
	# 不回读 MultiMesh 缓冲，不采样会因视野变化而显隐的活单位。
	var houses:Array=[]
	var trees:Array=[]
	var keys:Dictionary={}
	for name:String in geo.library:
		if name in ROOFS or name in WORK:keys[geo.library[name]]=name
	if land.defense and host.defense:
		for prop:Node in host.defense.get_children():
			if not prop is MeshInstance3D or not prop.has_meta(&"defense_camp"):continue
			var bounds:AABB=prop.transform*prop.get_aabb()
			var centre:=bounds.get_center()
			_reserve(Vector2(centre.x,centre.z),Vector2(bounds.size.x,bounds.size.z)*.5)
	for node:MeshInstance3D in host.blockers:
		if not keys.has(node.mesh):continue
		var box:=node.mesh.get_aabb()
		var pose:=node.global_transform
		var centre:=pose*box.get_center()
		var half:=Vector2(box.size.x*pose.basis.x.length(),box.size.z*pose.basis.z.length())*.5
		_building(houses,keys[node.mesh],Vector2(centre.x,centre.z),half,atan2(pose.basis.z.x,pose.basis.z.z))
	for rec:Array in host.records:
		if rec.size()<3:continue
		var c:=Vector2i(rec[1])
		var p:=land.center(c)
		if land.terrain(c) in AVOID:continue
		if rec[0]=="campaign_environment_overlay" and rec.size()>3 and FLECKS.has(rec[3]):
			_run(FLECKS[rec[3]],p,Vector2.RIGHT.rotated(scatter.randf()*TAU),.85,4,1.02)
		if not land.editable:continue
		var key:=String(rec[0])
		var item:=Catalog.entry(key)
		if item.is_empty():continue
		var kind:String=item.mesh
		var raw:=float(rec[2])
		if TREES.has(kind):
			trees.append([kind,p,raw*float(item.base)/Catalog.STANDARD])
		elif kind in ROOFS or kind in WORK:
			var degree:=float(rec[3]) if rec.size()>3 and (rec[3] is int or rec[3] is float) else -1.
			var yaw:float=deg_to_rad(degree) if degree>=.0 else host._face(c)
			# 两米一格，所以格数全宽数值正好是以米计的半宽。
			p+=Catalog.offset(key,raw,rad_to_deg(fposmod(yaw,TAU)))*2.
			_building(houses,kind,p,Catalog.footprint(key,raw,0.),yaw)
	if land.fort and chart.has_meta(&"liangshan_hall_cell"):
		var home:=land.center(chart.get_meta(&"liangshan_hall_cell"))
		_building(houses,"Hall",home,Vector2(5.23,3.67),.0)
	for item:Array in houses:
		var p:Vector2=item[0]
		var horizontal:Vector2=item[1]
		var half:Vector2=item[2]
		var kind:String=item[3]
		if half.x<.5 or half.y<.4:continue
		var side:=1. if scatter.randf()<.5 else -1.
		var cornice:=p+horizontal.orthogonal()*half.y*scatter.randf_range(.931,1.064)
		var corner:=cornice+horizontal*half.x*side*scatter.randf_range(.59,.898)
		if kind in ROOFS:
			_run(TILE,corner,horizontal,minf(.67,half.x*.223),scatter.randi_range(2,4),.975)
			if scatter.randf()<.578:
				var flank:=p-horizontal*half.x*side+horizontal.orthogonal()*half.y*.487
				_run(BREACH,flank,horizontal.orthogonal(),.471,3,.84)
		if kind in WORK or kind in ["House","Tavern","Stockyard","Granary","Hall"] or scatter.randf()<.32:
			var sweep:=cornice-horizontal*half.x*side*.723+horizontal.orthogonal()*.369
			_run(STRAW,sweep,horizontal,.756,scatter.randi_range(3,5),.97)
	for planted:Array in trees:_fall(planted[0],planted[1],planted[2],true)


func _fall(name:String,p:Vector2,scale:float,planted:bool)->void:
	var size:=clampf(scale,.527,1.537)
	var kind:int=TREES[name]
	# 按实际树种和最近树干记住冠缘。路沿若落在冠下，掺入同种风落叶。
	var cell:=Vector2i((p*.5).floor())
	var spread:=clampf(size*2.286,1.117,2.918)
	for z in range(cell.y-1,cell.y+2):
		for x in range(cell.x-1,cell.x+2):
			var c:=Vector2i(x,z)
			var bin_centre:=land.center(c)
			var prior:Vector4=crowns.get(c,Vector4.ZERO)
			if prior.z>.0 and bin_centre.distance_squared_to(Vector2(prior.x,prior.y))<bin_centre.distance_squared_to(p):continue
			crowns[c]=Vector4(p.x,p.y,spread,kind)
	if not planted and scatter.randf()>.402*size:return
	var normal:=land.normal_at(p)
	var gust:=(Vector2(.967,.316)+3.42*Vector2(normal.x,normal.z)).normalized()
	gust=gust.rotated(scatter.randfn(.0,.794))
	var crosswind:=gust.orthogonal()
	var centre:=p+gust*scatter.randf_range(.481,1.173)*size
	var heavy:=planted or scatter.randf()<.238
	var colour:=GINKGO if kind==MAPLE and name not in ["CourtMaple","BlushMaple"] and scatter.randf()<.258 else kind
	_run(colour,centre,crosswind,.57*size,6 if heavy else 3,1.097)
	if heavy:
		var back:=p-gust*size*.758+crosswind*.416
		_run(kind,back,Vector2.from_angle(scatter.randf()*TAU),.684,3,.819)
	if scatter.randf()<(.81 if heavy else .381):
		_drop(TWIG,centre+gust*scatter.randf_range(.421,1.236),scatter.randf()*TAU,scatter.randf_range(.778,1.181))


func _woodland(geo:Landscape)->void:
	var seen:Dictionary={}
	for batch:Array in geo.batches.values():
		var name:String=batch[0]
		var tree:=TREES.has(name)
		var rock:=name in ["Crag","Stone"]
		var reed:=name in ["Reeds","Bulrush","BankSedge"]
		if not tree and not rock and not reed:continue
		for pose:Transform3D in batch[1]:
			var p:=Vector2(pose.origin.x,pose.origin.z)
			var cell:=Vector2i((p*.5).floor())
			var tile:=land.terrain(cell)
			if tile in AVOID:continue
			var k:=pose.basis.x.length()
			if tree:
				_fall(name,p,k,false)
			elif rock:
				if k<.202 or scatter.randf()>.346:continue
				var axis:=Vector2.from_angle(scatter.randf()*TAU)
				var foot:=p+axis*((1.321 if name=="Crag" else .711)*k+.183)
				_run(BREACH if tile==T.DRYHILL else PEBBLE,foot,axis.orthogonal(),.468,3,.928)
			elif not seen.has(cell) and land.near_water(p)<2.65:
				seen[cell]=true
				if scatter.randf()<.527:_run(REED,p,Vector2(.94,.27),.49,3,1.057)


func _edges()->void:
	for z in land.h:
		for x in land.w:
			var c:=Vector2i(x,z)
			var t:=land.grid[x+z*land.w]
			if t in AVOID:continue
			var p:=land.center(c)
			var i:=x*2+1+land.size.x*(z*2+1)
			# 同一段路有疏密起伏。只在相邻可落地的路肩、田埂外侧布置。
			if t in [T.ROAD,T.GRASS,T.PLAIN,T.DRYHILL] and scatter.randf()<.563:
				for step:Vector2i in CARDINAL:
					var next:=land.terrain(c+step)
					var road:=t==T.ROAD and next!=T.ROAD and next not in AVOID
					var stubble:=next==T.FIELD and t!=T.ROAD
					if not road and not stubble:continue
					var outward:=Vector2(step)
					var edge:=p+outward*(scatter.randf_range(1.128,1.461) if road else .466)
					var rich:=land.noise.get_noise_2dv(edge*.61+Vector2(26.,6.))>.0
					var n:=scatter.randi_range(4,6) if rich else scatter.randi_range(2,3)
					var side:=outward.orthogonal()
					_run(BREACH if road else STRAW,edge,side,scatter.randf_range(.518,1.193),n,1.038)
					if rich and road:_drop(PEBBLE,edge+side*.631,scatter.randf()*TAU,.82)
			if not land.course.is_empty() and land.course[i].x>1.88 and land.course[i].x<3.57 and scatter.randf()<.456:
				var bearing:=Vector2(land.course[i+1].x-land.course[i-1].x,land.course[i+land.size.x].x-land.course[i-land.size.x].x)
				_run(BREACH,p,bearing.orthogonal(),.946,4,1.023)
			if land.humid and land.coast[i]>.17 and land.coast[i]<2.47 and scatter.randf()<.357:
				var onshore:=Vector2(land.coast[i+1]-land.coast[i-1],land.coast[i+land.size.x]-land.coast[i-land.size.x])
				var axis:=onshore.orthogonal().normalized()
				var tide:=p-onshore.normalized()*scatter.randf_range(.076,.486)
				var wet:=t in [T.REEDS,T.MARSH] or scatter.randf()<.512
				_run(REED if wet else PEBBLE,tide,axis,.937,scatter.randi_range(3,5),1.039)
				if wet:_drop(PEBBLE,tide+axis*.516,scatter.randf()*TAU,.956)
			elif t in [T.GRASS,T.PLAIN,T.DRYHILL] and scatter.randf()<(.155 if t==T.DRYHILL else .036):
				var verge:=p+Vector2(scatter.randf_range(-.95,.95),scatter.randf_range(-.95,.95))
				_run(PEBBLE,verge,Vector2.from_angle(scatter.randf()*TAU),.576,3,.906)
	if not grove.has_area():return
	for j in range(1,Garden.TRAIL.size()):
		var edge:Vector2=Garden.TRAIL[j]
		var a:Vector2=Garden.TRAIL[j-1]
		var side:=(edge-a).normalized()
		var centre:=a.lerp(edge,scatter.randf())+side.orthogonal()*(.768 if j%3==0 else -.897)
		_run(BREACH,centre,side,.723,4,.947)


func _garrison()->void:
	# 借用原有地表碎件的落点过滤、坡面贴合、建筑淡出和分块容量。
	# 营帐外的稻草，风积落叶和搬运路边碎砾分散成数段，不占路心。
	var stride:=land.size.x
	for z in range(1,land.size.y-1,2):
		for x in range(1,land.size.x-1,2):
			var i:=x+z*stride
			var mix84:=land.verge84[i]
			var p:=Vector2(x,z)
			if mix84.y>.16 and scatter.randf()<.63:
				var gradient:=Vector2(land.verge84[i+1].y-land.verge84[i-1].y,
					land.verge84[i+stride].y-land.verge84[i-stride].y)
				if gradient.length_squared()<.023:continue
				var n:=gradient.normalized()
				var edge:=p-n*scatter.randf_range(.42,1.13)
				var kind:=STRAW if scatter.randf()<.57 else BREACH
				_run(kind,edge,n.orthogonal(),.79,scatter.randi_range(3,5),1.09)
			elif mix84.z>.47 and scatter.randf()<.428*mix84.z:
				var wet:=land.coast[i]<3.8
				var inward:=Vector2(land.coast[i+1]-land.coast[i-1],land.coast[i+stride]-land.coast[i-stride])
				var axis:=inward.orthogonal() if wet else Vector2(.93,.31)
				var kind:=REED if wet else (OAK if scatter.randf()<.69 else NEEDLE)
				var q:=p+Vector2(scatter.randf_range(-.69,.69),scatter.randf_range(-.69,.69))
				_run(kind,q,axis,.764,scatter.randi_range(3,5),1.125)
				if scatter.randf()<.37:_drop(PEBBLE if wet else TWIG,q,axis.angle(),.974)


func _strand()->void:
	# Trace the actual water level across the triangulated bed, not the land
	# tile types. A sheltered hollow accumulates several different sizes of
	# rounded gravel, occasional split stems and last year's leaves.
	var edge:=land.size-Vector2i.ONE
	var beds:=land.bed
	var limit:=maxi(8,roundi(density*.637))
	var room:={}
	var shingle:={}
	var plane:=Vector2(land.size)-Vector2.ONE*2.
	for z in range(2,edge.y-2):
		var base:=z*land.size.x
		for x in range(2,edge.x-2):
			var y:=beds[base+x]
			if y<-.372 or y>.38:continue
			var dx:=beds[base+x+1]
			var dz:=beds[base+x+land.size.x]
			var cross_x:=(y>.0)!=(dx>.0)
			var cross_z:=(y>.0)!=(dz>.0)
			if not cross_x and not cross_z:continue
			var scatter90:=sin(.826*x-.653*z)+.739*sin(.25*x+.216*z)
			if scatter.randf()>.53+.287*scatter90:continue
			var p:=Vector2(x,z)
			if cross_x:p.x+=y/(y-dx)
			else:p.y+=y/(y-dz)
			var normal:=land.normal_at(p)
			if normal.y<.916 or normal.y>.99997:continue
			var n:=Vector2(normal.x,normal.z).normalized()
			var along:=n.orthogonal()
			var surge:=scatter.randf_range(.247,.84)
			var spread:=scatter.randf_range(.83,1.618)
			var pieces:=scatter.randi_range(4,9)
			for i in pieces:
				var position:=p+along*scatter.randf_range(-surge,surge)-n*scatter.randf_range(-.121,.392)
				if position.x<1. or position.y<1. or position.x>plane.x or position.y>plane.y:continue
				var height:=land.sample(beds,position)
				if height<-.058 or height>.177:continue
				var cell:=Vector2i((position*.5).floor())
				if land.terrain(cell) in [-1,T.DOCK,T.TOWN,T.CLIFF,T.FIELD,T.ROAD] or land.walls.has(cell):continue
				if shelter.has(cell) or land.sample(land.tracks,position)<.431:continue
				var at:=Vector2i((position*6.).floor())
				var block:=Vector2i((position/PATCH).floor())
				if not clusters.has(block):clusters[block]=Group.new()
				var group:Group=clusters[block]
				if not room.has(block):room[block]=group.roots.size()+limit
				if group.roots.size()>=int(room[block]) or shingle.has(at):continue
				shingle[at]=true
				var roll:=scatter.randf()
				var kind:=KINDS.size()+scatter.randi_range(0,FORMS-1)
				var scale:=spread*scatter.randf_range(.811,1.83)
				var yaw:=along.angle()+scatter.randf_range(-.47,.47)
				if height>.009 and roll<.241:
					kind=REED if roll<.144 else (TWIG if roll<.18 else OAK)
					scale=scatter.randf_range(.486,.994)
				elif i==0 or roll>.873:
					kind=PEBBLE
					scale=spread*scatter.randf_range(.93,1.69)
				else:
					yaw+=scatter.randf_range(-2.,2.)
				var pose:=Vector4(scale*scatter.randf_range(.847,1.29),scale*scatter.randf_range(.981,1.642),scale,yaw)
				group.insert(Vector3(position.x,height,position.y),kind,pose,int(room[block]),choose)


# 茶铺和兑坊朝向不同。以铺面的朝向散布短草秸，沿排水沟卷集
# 少量枯叶。在门槛、灶台和习武的路心避让，不挪动原散布流。
func _market() -> void:
	var reserve:=settled.size()
	var old_density:=density
	density=mini(116,density+42)
	var road:=preload("res://chronicle/terrain/wine_road90.gd")
	for p:Vector2 in road.YARDS:
		_reserve(p,Vector2(2.348,1.611))
		for sign_x:float in [-1.,1.]:
			var side:=p+Vector2(sign_x*2.541,2.381)
			_run(STRAW if sign_x<.0 else OAK,side,Vector2.RIGHT,.68,7,.982)
			_run(MAPLE,side+Vector2(sign_x*.461,-1.),Vector2.DOWN,.921,6,1.029)
		if p.y>40.:
			_run(GINKGO,p-Vector2(1.71,2.854),Vector2.RIGHT,1.215,9,1.032)
	for shop:Vector3 in land.get_meta(&"booths90",[]):
		var along:=Vector2(cos(shop.y),-sin(shop.y))
		var front:=along.orthogonal()
		var base:=Vector2(shop.x,shop.z)
		_reserve(base,Vector2(1.234,.578))
		for sign_x:float in [-1.,1.]:
			var foot:=base+along*sign_x*1.57+front*.866
			_run(STRAW,foot,front,.508,6,1.18)
			_run(GINKGO if sign_x<0. else OAK,foot+front*.387,along,.633,5,1.065)
	for edge in [
		Vector2(95.314,36.608),Vector2(96.844,36.527),Vector2(100.99,36.723),
		Vector2(103.18,36.638),Vector2(107.87,36.583),Vector2(110.03,36.487),
		Vector2(94.32,41.27),Vector2(96.08,41.137),Vector2(102.291,41.296),
		Vector2(106.638,41.229),Vector2(108.399,41.339),Vector2(112.26,41.858)
	]:
		var direction:=Vector2.RIGHT.rotated(scatter.randf_range(-.11,.182))
		var bias:=scatter.randf_range(-.262,.262)
		var kind:=MAPLE if scatter.randf()>.491 else GINKGO
		_run(kind,edge,direction,.831,7,1.149)
		_run(OAK,edge+Vector2(.527,bias),direction,.763,7,1.068)
		_drop(TWIG,edge+direction*scatter.randf_range(-.623,.763),bias,1.07)
		_drop(kind,edge+Vector2(.76+bias,.371 if edge.y<39. else -.557),bias+.68,.944)
		if scatter.randf()<.586:
			_run(kind,edge+Vector2(.073,.657 if edge.y>39. else -.735),direction.rotated(.572),.524,3,.936)
	for j in 12:
		var x:=scatter.randf_range(92.81,110.68)
		var edge:=Vector2(x,39.+(1. if j%2 else -1.)*scatter.randf_range(1.227,1.853))
		_drop(MAPLE if j%3 else GINKGO,edge,j*.74,1.027)
	for i in 17:
		var p:=Vector2(scatter.randf_range(115.13,118.88),21.222+i*1.929+scatter.randf_range(-.579,.673))
		var d:=Vector2.DOWN.rotated(scatter.randf_range(-.77,.576))
		_run(MAPLE if p.y<33. else OAK,p,d,.911,9,1.217)
		_run(GINKGO,p-d*.421,d.rotated(.673),.477,5,1.067)
		_drop(TWIG,p+d*.429,d.angle(),.986)
	density=old_density
	land.set_meta(&"swept90",settled.size()-reserve)


func _assemble(geo:Landscape)->void:
	var material:=ShaderMaterial.new()
	material.shader=SURFACE
	material.set_shader_parameter("extent",land.extent)
	material.set_shader_parameter("grain",preload("res://materials/hill_grain.png"))
	if geo.sight:material.set_shader_parameter("sight",geo.sight)
	# 地形可见表面是 bed。栈桥格下方另有沉床，高度不同于通行网格。
	var soil:Texture2D
	if land.counts[T.DOCK]==0:
		for layer:String in ["Thicket79Bush","Underwood80Bush"]:
			if geo.materials.has(layer):
				soil=geo.materials[layer].get_shader_parameter("soil")
				break
	if not soil:
		var floor_data:=Image.create_from_data(land.size.x,land.size.y,false,Image.FORMAT_RF,land.bed.to_byte_array())
		soil=ImageTexture.create_from_image(floor_data)
	material.set_shader_parameter("soil",soil)
	geo.materials[LAYER]=material
	var base:=Node3D.new()
	base.name=LAYER
	geo.add_child(base)
	for block:Vector2i in clusters:
		var node:=_pack(clusters[block])
		node.name="Deposit_%d_%d"%[block.x,block.y]
		node.material_override=material
		node.layers=2
		node.extra_cull_margin=.679
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		base.add_child(node)
	base.set_meta(&"counts",counts)
	base.set_meta(&"triangles",total)


func _pack(group:Group)->MeshInstance3D:
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var colours:=PackedColorArray()
	var uv:=PackedVector2Array()
	var roots:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var names:=PackedStringArray()
	var lo:=Vector3.INF
	var hi:=-Vector3.INF
	var capacity:=0
	for i in group.roots.size():
		lo=lo.min(group.roots[i])
		hi=hi.max(group.roots[i])
		capacity+=parts[group.kinds[i]].indices.size()
	indices.resize(capacity)
	var pivot:=(lo+hi)*.5
	var cursor:=0
	# 顶点、法线、接地高度整组变换。保留原模型索引，不将四十余片
	# 瓦砾分成不同的渲染节点，也不把相邻三角面展开为重复顶点。
	for i in group.roots.size():
		var model:=parts[group.kinds[i]]
		var centre:=group.roots[i]-pivot
		var shift:=group.poses[i]
		var axes:=Basis(Vector3.UP,-shift.w)
		var stretch:=Vector3(shift.x,shift.y,shift.z)
		var pose:=Transform3D(axes.scaled_local(stretch),centre)
		var orient:=Transform3D(axes.scaled_local(Vector3.ONE/stretch),Vector3.ZERO)
		var relief:=Transform2D(Vector2.RIGHT,Vector2.DOWN*shift.y,Vector2.ZERO)
		var centres:=PackedVector2Array()
		centres.resize(model.points.size())
		centres.fill(Vector2(centre.x,centre.z))
		var base:=points.size()
		points.append_array(pose*model.points)
		var directed:PackedVector3Array=orient*model.normals
		for n in directed.size():directed[n]=directed[n].normalized()
		normals.append_array(directed)
		uv.append_array(relief*model.uv)
		roots.append_array(centres)
		if land.level=="level7" and not land.editable and model.kind in [MAPLE,GINKGO,OAK] and group.roots[i].x>89.:
			# 暮秋街边的旧叶沾尘，避开战斗中鲜红的伤害提示。
			var tinted:=model.colours.duplicate()
			var dry:=.46+.308*sin(group.roots[i].z*21.47+shift.x*19.165)
			var dust:=Color(.178,.086,.022) if model.kind==MAPLE else Color(.214,.129,.045)
			for j in tinted.size():
				var c:=tinted[j]
				var faded:=c.lerp(Color(dust,c.a),dry)
				faded.r*=.73
				faded.g*=1.028
				tinted[j]=faded
			colours.append_array(tinted)
		else:
			colours.append_array(model.colours)
		for index:int in model.indices:
			indices[cursor]=base+index
			cursor+=1
		var name:String=KINDS[model.kind]
		counts[name]+=1
		names.append(name)
	total+=roundi(capacity/3.)
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TEX_UV]=uv
	data[Mesh.ARRAY_TEX_UV2]=roots
	data[Mesh.ARRAY_COLOR]=colours
	data[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var patch:=MeshInstance3D.new()
	patch.position=pivot
	patch.mesh=mesh
	# 留足整片在相机斜距上的半对角线、模型偏心和坡差。整个批次被
	# 引擎剔除前，最靠近镜头的一簇也已经收拢为零面积。
	patch.set_meta(&"margin",.5*lo.distance_to(hi)+1.317)
	patch.set_meta(&"clusters",group.roots)
	patch.set_meta(&"species",names)
	return patch
