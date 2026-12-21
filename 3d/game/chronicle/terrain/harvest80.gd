extends RefCounted
## 《水泊百景》的稻麦行、田埂和林岸间的低草。只生成渲染层。
## 原图、庄稼格、玩家手放的簇和采伐点都不写回；普通编辑器场景无此层。
const Land=preload("res://chronicle/terrain/landform.gd")
const Landscape=preload("res://scripts/landscape.gd")
const Catalog=preload("res://chronicle/scenarios/scenery80.gd")
const Thicket=preload("res://chronicle/terrain/thicket79.gd")
const Kit=preload("res://chronicle/terrain/atelier.gd")
const Meadow=preload("res://scripts/meadow77.gd")
const T=Land.T
const GRAIN:="Harvest80"
const FADES:=[58.,69.,81.]
const EAST:=Rect2i(88,78,14,12)
const SQUARE:=Rect2i(63,35,14,9)
const DRILL:=Rect2i(87,30,13,12)
const DRILL_VERGE:=Rect2i(85,28,17,16)
const VERGES:=[
	Rect2i(4,55,28,30),Rect2i(76,64,14,18),Rect2i(6,40,22,19),
	Rect2i(34,10,18,20),Rect2i(54,61,23,19),Rect2i(83,27,20,20),
	Rect2i(12,11,22,15),Rect2i(83,44,18,17)
]
const NATURAL:=[T.GRASS,T.FOREST,T.SHORE,T.PLAIN,T.MARSH,T.DRYHILL]
# 与 soil.gdshader 中 8.411 * dot(vec2(.477,.879),x) 的垄纹一致。
const NORMAL:=Vector2(.477,.879)
const ROW:=(TAU/8.411)
const STRIDE:=1.664
const CHUNK:=6.
const WHEAT:=0
const RICE:=1
var field:Land
var geo:Landscape
var occupied:Dictionary={}
var blocks:Dictionary={}
var banks:Dictionary={}
var rolls:=RandomNumberGenerator.new()
var mobile:=false
var crop_count:=0
var weeds:=0
var dikes:=0

static func dress(host,plant)->void:
	var land:Land=host.land
	if not land.editable or land.level!="shuibo_baijing" or land.w!=104 or land.h!=92:return
	var farm:=new()
	farm.field=land
	farm.geo=host.geo
	farm.mobile=OS.has_feature("mobile")
	farm.rolls.seed=land.salt+847611
	farm._footings(host.records,host.keep_clear)
	farm._plots(plant)
	farm._bind()

func _footings(records:Array,keep:Dictionary)->void:
	# 此时 keep_clear 只含动态占用、城墙和已装配栈桥；外接矩形取实际
	# 旋转与模型偏心，避免按房屋整个对角线留白，把相邻整片田一起清空。
	for c:Vector2i in keep:_protect(field.center(c),Vector2.ONE*1.12)
	for item:Array in records:
		if item.size()<3:continue
		var key:=String(item[0])
		var size:=float(item[2])
		var angle:=float(item[3]) if item.size()>3 and (item[3] is float or item[3] is int) else -1.
		var p:=field.center(Vector2i(item[1]))
		var width:=Catalog.footprint(key,size,angle)
		var offset:=Catalog.offset(key,size,angle)*2.
		var rec:=Catalog.entry(key)
		if rec.get("group","")=="林木" or key=="pine":
			# 冠下能长草，保留根盘。林木不排斥林下其他物种。
			_protect(p,Vector2.ONE*(.282+.158*size/64.))
		elif angle<.0:_protect(p,Vector2.ONE*(width.length()+offset.length()+.17))
		else:_protect(p+offset,width+Vector2.ONE*(.069 if rec.get("natural",false) else .19))

func _protect(p:Vector2,w:Vector2)->void:
	var rect:=Rect2(p-w,2.*w)
	var lo:=Vector2i(((rect.position-Vector2.ONE)*.5).floor())
	var hi:=Vector2i(((rect.end+Vector2.ONE)*.5).floor())
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var c:=Vector2i(x,z)
			if not occupied.has(c):occupied[c]=[]
			occupied[c].append(rect)

func _clear(p:Vector2,pad:float)->bool:
	var cell:=Vector2i((p*.5).floor())
	if not occupied.has(cell):return true
	for rect:Rect2 in occupied[cell]:
		if rect.grow(pad).has_point(p):return false
	return true

func _plots(plant)->void:
	var rows:Dictionary={}
	var thickets:=ResourceLoader.exists(Thicket.LIBRARY)
	for y in range(1,field.h-1):
		for x in range(1,field.w-1):
			var c:=Vector2i(x,y)
			if EAST.has_point(c) or SQUARE.has_point(c) or DRILL.has_point(c):continue
			var tile:=field.terrain(c)
			if tile==T.FIELD:
				_row_candidates(c,rows)
				for step:Vector2i in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
					if field.terrain(c+step)!=T.FIELD:_bank(c,step,plant,thickets)
				continue
			if tile not in NATURAL:continue
			for zone:Rect2i in VERGES:
				if zone.has_point(c):
					_margin(c,plant,thickets)
					break
	for key:Vector2i in rows:_plant_row(key)

func _row_candidates(c:Vector2i,rows:Dictionary)->void:
	# 格心只用来找相交的种植行。相邻格共用全局行号，不会在格边重复播种。
	var p:=field.center(c)
	var u:=roundi(p.dot(Vector2(NORMAL.y,-NORMAL.x))/STRIDE)
	var v:=floori(p.dot(NORMAL)/ROW)
	for line in range(v-2,v+3):
		for seg in range(u-1,u+2):rows[Vector2i(seg,line)]=true

func _field_point(p:Vector2)->bool:
	return field.at_m(p)==T.FIELD and field.sample(field.tracks,p)>.91 and _clear(p,.294)

func _plant_row(key:Vector2i)->void:
	var n:=NORMAL.normalized()
	var t:=Vector2(n.y,-n.x)
	var center:=n*((key.y+.25)*ROW/NORMAL.length())+t*((key.x+.218*sin(key.y*9.431))*STRIDE)
	# 两排主苗，丰茂地块在行心添一排。窄带的缺口随低频坡位变化。
	var vigor:=field.noise.get_noise_2dv(center*.47)
	var lanes:=3 if not mobile and vigor>-.268 else 2
	for lane in lanes:
		var cross_row:=((float(lane)/(lanes-1))-.5)*(.49 if lanes==3 else .342)
		var p:=center+n*(cross_row+rolls.randf_range(-.037,.037))+t*rolls.randf_range(-.116,.116)
		if not _field_point(p):continue
		# 不把一整行的第四棵、第五棵推上道路或门槛。近边界时收窄到一簇。
		var reach:=.801
		if not _field_point(p+t*reach) or not _field_point(p-t*reach):
			reach=.492
			if not _field_point(p+t*reach) or not _field_point(p-t*reach):continue
		var kind:=RICE if p.y<138. or p.x>146. else WHEAT
		var damp:=field.noise.get_noise_2dv(p*.22+Vector2(19.,-61.))
		var height:=(1.39 if kind==WHEAT else 1.273)*(.991+.097*vigor+.111*damp+rolls.randf_range(-.056,.063))
		var yaw:=atan2(n.x,n.y)+rolls.randf_range(-.037,.037)+(PI if rolls.randf()<.5 else .0)
		var frame:=Basis(Vector3.UP,yaw).scaled_local(Vector3(reach*1.221,height,1.093))
		var pose:=Transform3D(frame,field.position(p))
		var chunk:=Vector3i(floori(p.x/CHUNK),floori(p.y/CHUNK),kind)
		if not blocks.has(chunk):blocks[chunk]=[]
		blocks[chunk].append(pose)
		crop_count+=1

func _bank(c:Vector2i,step:Vector2i,plant,available:bool)->void:
	# 垄边用独立剖面连接坡脚、翻土层、长草的脊顶，全部向田里收。
	var n:=-Vector2(step)
	var along:=Vector2(-n.y,n.x)
	var middle:=field.center(c)-n
	for offset:float in [-.827,.0,.827]:
		var q:=middle+n*.251+along*offset
		if field.sample(field.tracks,q)<.449 or not _clear(q,.265):return
	var key:=Vector2i((middle/15.).floor())
	if not banks.has(key):banks[key]=Kit.new()
	var model:Kit=banks[key]
	# 以世界位置取样，跨块同一断面共用塌口、宽度和高度。埂顶偏向田外，
	# 向田内平缓地接到湿土，避免远处出现一根笔直而均匀的圆管。
	var profile:=[Vector2(.018,-.037),Vector2(.092,.064),Vector2(.173,.143),
			Vector2(.328,.132),Vector2(.468,.066),Vector2(.558,-.037)]
	var strips:Array=[]
	for j in profile.size():strips.append(PackedVector3Array())
	for i in 7:
		var a:=middle+along*(i/3.-1.)
		var coarse:=field.noise.get_noise_2dv(a*1.763+Vector2(3.,7.))
		var rough:=field.noise.get_noise_2dv(a*6.11)
		var worn:=smoothstep(.202,.469,field.noise.get_noise_2dv(a*2.51+Vector2(37.,-61.)))
		var span:=.965+.389*coarse+.177*rough
		var rise:=clampf(1.+.411*rough-.337*coarse-1.16*worn,-.15,1.46)
		for j in profile.size():
			var section:Vector2=profile[j]
			var q:=a+n*(.036+section.x*span+.033*coarse)
			var h:=section.y*rise if section.y>.0 else section.y
			strips[j].append(field.position(q)+Vector3.UP*h)
	var hue:=Color("927e53").lerp(Color("84814b"),.462+.411*field.noise.get_noise_2dv(middle*1.611))
	model.grid(strips,hue,Kit.STONE,false,PackedFloat32Array([.706,.818,.953,1.025,.883,.715]))
	dikes+=1
	# 零星草根只种在埂外自然地表，不沿着路和门槛整圈撒草。
	var outer:=c+step
	if not available or field.terrain(outer) not in NATURAL or field.walls.has(outer):return
	if EAST.has_point(outer) or DRILL.has_point(outer) or SQUARE.has_point(outer):return
	var seed:=field.noise.get_noise_2dv(middle*4.11)
	if seed<.115:return
	var foot:=middle-n*.14+along*(.59*sin(middle.dot(Vector2(3.137,5.853))))
	if not _clear(foot,.426) or field.sample(field.tracks,foot)<1.13 or field.ground(foot)<.051:return
	plant._underplant(field,Thicket.SWARD,field.position(foot),.844+.394*seed,TAU*seed,.43,false)
	weeds+=1

func _margin(c:Vector2i,plant,available:bool)->void:
	var p:=field.center(c)
	var wet:=field.near_water(p)<3.83
	var near_crop:=false
	for d:Vector2i in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
		if field.terrain(c+d)==T.FIELD:near_crop=true
	var cluster:=field.noise.get_noise_2dv(p*.617+Vector2(6.,19.))
	var by_drill:=DRILL_VERGE.has_point(c)
	var odds:=(.764 if near_crop else (.728 if by_drill else (.612 if wet else .397)))+.351*cluster
	if rolls.randf()>odds:return
	var root:=p+Vector2(rolls.randf_range(-.68,.68),rolls.randf_range(-.68,.68))
	var count:=rolls.randi_range(3,7) if not mobile else rolls.randi_range(2,4)
	var yaw:=rolls.randf_range(.0,TAU)
	var axis:=Vector2.from_angle(yaw)
	for j in count:
		var q:=root+axis*rolls.randf_range(-.871,.871)+axis.orthogonal()*rolls.randf_range(-.335,.335)
		var cell:=Vector2i((q*.5).floor())
		if field.terrain(cell) not in NATURAL or field.walls.has(cell):continue
		if DRILL.has_point(cell) or SQUARE.has_point(cell) or EAST.has_point(cell):continue
		if not _clear(q,.293) or field.sample(field.tracks,q)<.803 or field.ground(q)<.047:continue
		var k:=rolls.randf_range(.784,1.45)*(.774 if by_drill else (.895 if near_crop else 1.))
		if available:
			var mat:=Thicket.DRIFT if wet and j%3==1 else Thicket.SWARD
			plant._underplant(field,mat,field.position(q),k,yaw+2.395*j,rolls.randf(),false)
		else:
			geo.place("Grass",field.position(q)-Vector3.UP*.026,k,yaw+2.395*j)
		weeds+=1

func _source()->Array:
	if geo.canopy.meadow.edges.has("Millet"):
		return [geo.canopy.meadow.edges["Millet"],geo.canopy.library["Millet"]]
	# 手机原有地物仍走简版。只为游览图读取九株一行的谷物资源。
	var path:="res://models/meadow80.glb"
	if not ResourceLoader.exists(path):return []
	var packed:=load(path) as PackedScene
	if not packed:return []
	var scene:=packed.instantiate()
	var edge:=scene.find_child("MilletEdge",true,false) as MeshInstance3D
	var fine:=scene.find_child("MilletClose",true,false) as MeshInstance3D
	var result:=[edge.mesh,fine.mesh] if edge and fine else []
	scene.free()
	return result

# 从 Edge 的九个穗读出各自颈部和主轴。两个精度共用同一仿射变换。
# UV2.y 的小数保存根心的两个九位坐标，整数 4 是穗，7 是旗叶和秆。
func _heads(mesh:Mesh,rice:bool)->Dictionary:
	var rows:Dictionary={}
	var arrays:=mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var tags:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	for i in vertices.size():
		var code:=tags[i].y
		if floori(code)!=4:continue
		var id:=roundi((code-4.)*262144.)
		var p:=vertices[i]
		if not rows.has(id):rows[id]=[p,p,code]
		var points:Array=rows[id]
		if p.y<points[0].y:points[0]=p
		if p.y>points[1].y:points[1]=p
	for id:int in rows:
		var points:Array=rows[id]
		var neck:Vector3=points[0]
		var axis:Vector3=points[1]-neck
		var u:=axis.normalized()
		var side:=Vector3(u.x,.0,u.z).normalized()
		var end:=(side+Vector3.UP*(.18+.39*sin(id*3.712))).normalized() if rice else (Vector3.UP+side*.144).normalized()
		var stretch:=1.29 if rice else 1.18
		var turn:=Basis(Quaternion(u,end)).scaled(Vector3.ONE*stretch)
		# 谷穗压弯并探出旗叶，麦穗更直，秆顶伸出一簇芒。
		var anchor:=neck+Vector3.UP*(.034 if rice else .018)
		points.append_array([turn,anchor,anchor+turn*axis,side])
	return rows

func _cultivar(source:Mesh,heads:Dictionary,rice:bool)->ArrayMesh:
	var arrays:=source.surface_get_arrays(0)
	var pos:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var uv2:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	for i in pos.size():
		var dye:=colors[i]
		var code:=uv2[i].y
		if floori(code)==4:
			var head:Array=heads[roundi((code-4.)*262144.)]
			var base:Vector3=head[0]
			var turn:Basis=head[3]
			pos[i]=head[4]+turn*(pos[i]-base)
			normals[i]=(turn*normals[i]).normalized()
			# 零长度的细粒会在切换前收回到对应的远景三角形上。
			var lod:=turn*Vector3(uv[i].x,uv[i].y,uv2[i].x)
			uv[i]=Vector2(lod.x,lod.y)
			uv2[i]=Vector2(lod.z,code)
			colors[i]=dye*(Color(1.19,1.36,1.09) if rice else Color(1.47,1.38,1.22))
		else:
			var yellow:=Color(.241,.204,.068) if not rice else Color(.107,.173,.043)
			yellow.a=dye.a
			colors[i]=dye.lerp(yellow,(.496 if not rice else .279)*smoothstep(.028,.441,pos[i].y))
	# 细颈和穗芒使用相同根心、风位相及材质，无平面朝相机旋转。
	for id:int in heads:
		var head:Array=heads[id]
		var base:Vector3=head[0]
		var anchor:Vector3=head[4]
		var apex:Vector3=head[5]
		var side:Vector3=head[6]
		var code:float=head[2]
		var cross:=Vector3.UP.cross(side)
		var stalk:=Color(.23,.207,.054,.5)
		for j in (5 if rice else 6):
			var stem:=j==0
			var root:=base if stem else anchor.lerp(apex,.342+.116*j if rice else .36+.108*j)
			var reach:=cross*(.023 if j%2 else -.029)
			var tip:=anchor+Vector3.UP*.002 if stem else root+reach+(
				side*.038-Vector3.UP*(.041+.014*sin(j*4.13)) if rice else Vector3.UP*(.074+.021*sin(j*2.137)))
			var width:=.0046 if stem else (.0088 if rice else .0026)
			var tilt:=side if j%2 else cross
			var face:=(tip-root).cross(tilt).normalized()
			var radial:=face.cross(tip-root).normalized()*width
			var mid:=root.lerp(tip,.467)+Vector3.UP*(.009 if rice and not stem else .0)
			var tint:=stalk if stem else (Color(.431,.339,.113,.5) if rice else Color(.517,.362,.132,.5))
			var begin:=pos.size()
			pos.append_array(PackedVector3Array([root,mid+radial,tip,mid-radial]))
			for corner in 4:
				normals.append(face)
				uv.append(Vector2.ZERO)
				uv2.append(Vector2(.0,code))
				colors.append(tint)
			indices.append_array(PackedInt32Array([begin,begin+1,begin+2,begin,begin+2,begin+3]))
	# 从渲染器取回的数组可能自动带有切线，即使 GLB 未写入切线。
	# 近远网格的 UV 编码收拢偏移，并非纹理坐标。以秆的生长方向为
	# 切线基准，按偏转后的法线正交化，新增的每根穗芒也有完整四元组。
	var tangent:=PackedFloat32Array()
	tangent.resize(pos.size()*4)
	for i in pos.size():
		var normal:=normals[i].normalized()
		var axis:=Vector3.UP if absf(normal.y)<.965 else Vector3.RIGHT
		var along:=(axis-normal*normal.dot(axis)).normalized()
		tangent[i*4]=along.x
		tangent[i*4+1]=along.y
		tangent[i*4+2]=along.z
		tangent[i*4+3]=1.
	var result:Array=[]
	result.resize(Mesh.ARRAY_MAX)
	result[Mesh.ARRAY_VERTEX]=pos
	result[Mesh.ARRAY_NORMAL]=normals
	result[Mesh.ARRAY_TANGENT]=tangent
	result[Mesh.ARRAY_COLOR]=colors
	result[Mesh.ARRAY_TEX_UV]=uv
	result[Mesh.ARRAY_TEX_UV2]=uv2
	result[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,result)
	return mesh

func _bind()->void:
	for key:Vector2i in banks:
		var ridge:=MeshInstance3D.new()
		ridge.name="Bund80_%d_%d"%[key.x,key.y]
		ridge.mesh=banks[key].finish()
		ridge.material_override=geo.architecture
		geo.add_child(ridge)
	if blocks.is_empty():return
	var original:=_source()
	if original.is_empty():return
	var mat:=ShaderMaterial.new()
	mat.shader=Meadow.SURFACE
	mat.set_shader_parameter("species",Meadow.SPECIES.Millet)
	mat.set_shader_parameter("region",geo.map_rect)
	mat.set_shader_parameter("close_at",6.278)
	mat.set_shader_parameter("fade_at",FADES[1])
	var soil:=Image.create_from_data(field.size.x,field.size.y,false,Image.FORMAT_RF,field.heights.to_byte_array())
	mat.set_shader_parameter("soil",ImageTexture.create_from_image(soil))
	mat.set_shader_parameter("use_soil",true)
	if geo.sight:
		mat.set_shader_parameter("fog_map",true)
		mat.set_shader_parameter("sight",geo.sight)
	geo.materials[GRAIN]=mat
	for kind:int in [RICE,WHEAT]:
		var rice:=kind==RICE
		var heads:=_heads(original[0],rice)
		var basic:=_cultivar(original[0],heads,rice)
		var fine:=_cultivar(original[1],heads,rice)
		for key:Vector3i in blocks:
			if key.z!=kind:continue
			var poses:Array=blocks[key]
			var multi:=MultiMesh.new()
			multi.transform_format=MultiMesh.TRANSFORM_3D
			multi.mesh=basic
			multi.instance_count=poses.size()
			for i in poses.size():multi.set_instance_transform(i,poses[i])
			var node:=MultiMeshInstance3D.new()
			node.name="%s_%d_%d"%["Rice80" if rice else "Wheat80",key.x,key.y]
			node.multimesh=multi
			node.material_override=mat
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.extra_cull_margin=1.64
			node.visibility_range_end=FADES[1]+17.
			geo.add_child(node)
			geo.canopy.register(node,"Millet",poses,INF,fine)
			geo.patches.append(node)
	geo.set_meta("harvest80",{"rows":crop_count,"blocks":blocks.size(),"bunds":dikes,"herbs":weeds})
