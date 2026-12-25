extends Node3D
## Living market spectators. One fitted skinned mesh per costume, reused across stalls.
## They never create navigation agents, issue orders or take part in target selection.
const Kit=preload("res://chronicle/terrain/atelier.gd")
const Land=preload("res://chronicle/terrain/landform.gd")
const PARENTS:=[-1,0,1,1,3,1,5,0,0]
const NAMES:=["腰","胸","头","左上臂","左前臂","右上臂","右前臂","左足","右足"]
const REST:=[Vector3(0,.936,0), Vector3(0,1.107,0),Vector3(0,1.451,0),
	Vector3(-.179,1.356,0),Vector3(-.257,1.089,.036),
	Vector3(.179,1.356,0),Vector3(.257,1.089,.036),
	Vector3(-.113,.415,0),Vector3(.113,.415,0)]
const PALETTE:=[
	["42615e","c3b395","6d4c3c","b27f5b","262222"],
	["904e40","ceb488","753d31","cc9b78","2c2621"],
	["848978","4d6055","484339","b98d62","777468"],
	["57697b","cdc4a5","485362","a97554","282523"],
	["bca786","485d55","826349","cb9870","302b28"],
	["766079","dac8a3","806350","b88161","383029"]
]
const CLOTH:=Kit.CLOTH
const HAIR:=Color("2b2522")
# 俯视时仍能辨出朝向。位置相对摆件中心，朝向以 +Z 为正，角度用弧度。
enum Part { KEEPER, OFFER, COUNTER, POINT, LISTEN, WATCH }
const TABLEAUX:={
	# 横向、纵深、转角、身高、衣色、表演
	"stall_keeper":[[.0,.0,.0,.988,0,Part.KEEPER]],
	"town_pair":[[-.715,-.067,1.284,1.013,2,Part.OFFER],
		[.715,.067,-1.401,.938,1,Part.COUNTER]],
	"spectators":[[-.993,-.090,.197,1.021,3,Part.POINT],
		[.036,.114,-.058,.886,5,Part.LISTEN],
		[.976,-.025,-.237,.961,4,Part.WATCH]]
}
const MERCHANTS:=["Vintner","Hostess","Changer","Player","Cook","Dyer"]
const JOINTS:=["Belt","Chest","Head","ArmL","WristL","ArmR","WristR","FootL","FootR"]
const HORIZON:=86.
const CELL:=20.
const LIVE_LIMIT:=72
const RESERVE:=12

class Neighbor:
	var root:Transform3D
	var dye:int
	var trade:=-1
	var part:int
	var phase:float
	var rate:float
	var feet:Vector2
	var rig:Skeleton3D
	var batch:=-1
	var slot:=-1
	var wanted:=true
	var weight:=.0
	var distance:float

# 只在密集自制地图启用。静态人和有骨骼的人使用同一份顶点和同一姿势过渡。
# 把临时借走的成员换到不可见的尾部，避免缩零矩阵或模型在原点堆叠。
class StreetBatch:
	var stream:MultiMesh
	var people:Array[Neighbor]=[]
	var shown:=0

	func show_member(who:Neighbor,showing:bool)->void:
		var other:=shown if showing else shown-1
		var old:=who.slot
		var last:=people[other]
		if old!=other:
			last.slot=old
			who.slot=other
			people[old]=last
			people[other]=who
			stream.set_instance_transform(old,last.root)
			stream.set_instance_transform(other,who.root)
		shown+=1 if showing else -1
		stream.visible_instance_count=shown

var meshes:Array[ArrayMesh]=[]
var onlookers:Array[Skeleton3D]=[]
var clock:=.0
var pattern:=0
var _binding:Skin
var _witness_count:=0
var _wardrobe:Dictionary={}
var _live:Array[Neighbor]=[]
var _batches:Array[StreetBatch]=[]
var _blocks:Dictionary={}
var _pool:Array[Skeleton3D]=[]
var _waiting:Array[Neighbor]=[]
var _street_time:=-1.
var _seat_eye:=Vector3.INF
var _frame_eye:=Vector3.INF

func _body(kit:Kit,dye:Color,profile:Array,n:int,fold:=.0) -> void:
	# Horizontal rings form the tunic, head, boots and sleeves. Last two
	# entries are centre offsets. Folds gradually fade into the waistband.
	var row:=[]
	for k in profile.size():
		var r:Array=profile[k]
		var line:=PackedVector3Array()
		for j in n:
			var a:=TAU*float(j)/n
			var shape:=1.+fold*sin(7.*a+.28*k+.81*pattern)
			line.append(Vector3(sin(a)*r[1]*shape+r[3],r[0],cos(a)*r[2]*shape+r[4]))
		row.append(line)
	kit.grid(row,dye,CLOTH,true)

func _head(kit:Kit,skin:Color,cap:Color,scarf:Color) -> void:
	kit.joint=2
	kit.turn(Vector3.UP*1.404,[[.0,.062],[.143,.059]],skin,CLOTH,8)
	_body(kit,skin,[
		[1.468,.032,.043,0,.047],[1.493,.062,.079,0,.021],
		[1.543,.083,.101,0,.008],[1.578,.086,.097,0,.006],
		[1.609,.086,.106,0,.002],[1.653,.081,.094,0,0],[1.686,.055,.071,0,0]
	],16)
	for side:float in [-1.,1.]:
		kit.turn(Vector3(.081*side,1.546,.006),[[-.026,.006],[.0,.014],[.026,.008]],skin,CLOTH,6,1.27)
		kit.beam(Vector3(.011*side,1.598,.109),Vector3(.058*side,1.601,.083),.008,.006,HAIR,CLOTH)
		kit.beam(Vector3(.017*side,1.584,.104),Vector3(.05*side,1.582,.089),.006,.005,HAIR,CLOTH)
		kit.beam(Vector3(.084*side,1.616,.029),Vector3(.081*side,1.548,.043),.009,.016,cap,CLOTH)
	kit.turn(Vector3(0,1.552,.103),[[-.009,.008],[.0,.014],[.045,.003]],skin,CLOTH,6,1.41)
	kit.beam(Vector3(-.019,1.516,.104),Vector3(.019,1.516,.104),.004,.005,Color("764433"),CLOTH)
	_body(kit,cap,[
		[1.527,.058,.056,0,-.053],[1.608,.092,.079,0,-.029],
		[1.659,.089,.107,0,-.004],[1.698,.058,.082,0,-.013],[1.711,.001,.001,0,-.02]
	],12,.027)
	match pattern:
		0,4:
			kit.turn(Vector3.UP*1.65,[[-.014,.092],[.018,.098],[.074,.082],[.098,.016]],scarf,CLOTH,12,1.12,.047)
			kit.beam(Vector3(0.,1.621,-.091),Vector3(.074,1.406,-.121),.045,.012,scarf,CLOTH)
		1,5:
			kit.turn(Vector3(0.,1.69,-.059),[[-.055,.052],[.0,.067],[.046,.057],[.061,.004]],cap,CLOTH,12,1.07,.072)
			kit.beam(Vector3(-.106,1.699,-.057),Vector3(.089,1.73,-.06),.01,.01,Kit.GILT,Kit.METAL)
		2,3:
			kit.turn(Vector3(0,1.693,-.016),[[-.033,.044],[.048,.057],[.066,.006]],cap,CLOTH,9)
			kit.turn(Vector3(0,1.651,0),[[-.016,.119],[-.033,.277],[-.022,.289],[.034,.139],[.081,.048],[.088,.004]],Color("ac854d"),CLOTH,24,1.,.031)
			if pattern==2:
				kit.turn(Vector3(0,1.501,.068),[[-.097,.01],[-.043,.035],[.002,.049],[.011,.044]],cap,CLOTH,9,.83)

func _sleeves(kit:Kit,side:float,dye:Color,trim:Color,skin:Color,street:bool) -> void:
	var shoulder:=3 if side<0. else 5
	kit.joint=shoulder
	kit.blend_joint=1
	kit.blend=.081
	var start:=kit.points.size()
	_body(kit,dye,[
		[1.058,.087,.092,side*.257,.031],[1.164,.081,.099,side*.244,.011],
		[1.312,.083,.107,side*.201,.001],[1.382,.074,.084,side*.172,0],
		[1.412,.047,.059,side*.125,0]
	],10,.047)
	if street:
		# 抬肘问客时，肩缝留在领口，袖山顺势展开，不让整段袖子跟着上臂转。
		for v in range(start,kit.points.size()):
			var q:=kit.points[v]
			var seam:=smoothstep(1.26,1.421,q.y)*(.94-.50*smoothstep(.111,.237,absf(q.x)))
			kit.weights[v*4]=1.-seam
			kit.weights[v*4+1]=seam
	kit.blend_joint=shoulder+1
	kit.blend=.47
	_body(kit,dye,[
		[1.015,.068,.077,side*.257,.069],[1.052,.093,.102,side*.258,.042],
		[1.112,.089,.102,side*.251,.029],[1.145,.077,.09,side*.246,.028]
	],10,.032)
	kit.joint=shoulder+1
	kit.blend=.0
	_body(kit,dye,[
		[.851,.078,.069,side*.235,.173],[.911,.085,.086,side*.247,.142],
		[1.049,.092,.093,side*.259,.046],[1.108,.081,.077,side*.257,.04]
	],10,.083)
	_body(kit,trim,[[.835,.069,.076,side*.235,.183],[.876,.082,.084,side*.237,.161]],10,.076)
	if street:
		_body(kit,dye.darkened(.21),[[.84,.074,.08,side*.235,.182],
			[.85,.077,.082,side*.236,.176]],12,.036)
		_body(kit,skin,[[.768,.018,.038,side*.224,.209],[.785,.023,.042,side*.229,.208],
			[.814,.031,.044,side*.233,.196],[.889,.028,.034,side*.236,.164]],10)
		for j in 4:
			var tip:=float([.736,.724,.718,.723][j])
			var z:=.18+.019*j
			_body(kit,skin,[[tip,.002,.003,side*.202,z+.009],
				[tip+.013,.009,.009,side*.208,z+.007],[.762,.011,.010,side*.222,z+.004],
				[.787,.012,.011,side*.226,z]],6)
	else:
		_body(kit,skin,[
			[.733,.006,.017,side*.212,.218],[.766,.021,.045,side*.221,.212],
			[.814,.033,.044,side*.233,.196],[.889,.028,.034,side*.236,.164]
		],8)
	kit.turn(Vector3(side*.214,.818,.23),[[-.039,.009],[.007,.019],[.023,.009]],skin,CLOTH,6)

func _trim(kit:Kit,dye:Color,trim:Color,trousers:Color) -> void:
	kit.joint=0
	var long:=pattern in [1,2,5]
	var hem:=.123 if long else .524
	_body(kit,trim.darkened(.24),[[hem,.262,.234,0.,.0],
		[hem+.018,.261 if long else .258,.232 if long else .229,0.,.0]],20,.083)
	kit.joint=1
	kit.turn(Vector3.UP*1.01,[[-.035,.186],[-.022,.192],[.017,.192],[.031,.187]],
		trousers.darkened(.24),CLOTH,20,.823,.021)
	kit.turn(Vector3(-.101,1.009,.133),[[-.026,.012],[.001,.033],[.029,.015]],trim,CLOTH,8,.79,.12)
	kit.beam(Vector3(-.103,1.01,.133),Vector3(-.065,.878,.184),.021,.014,trim.darkened(.11),CLOTH)
	if pattern in [0,4]:
		# 布巾搭肩。折回的浅边让摊主在俯视下仍能被认出。
		var linen:=trim.lerp(Kit.CREAM,.49)
		var path:=[Vector3(-.115,1.232,-.136),Vector3(-.139,1.369,-.097),
			Vector3(-.133,1.423,-.011),Vector3(-.128,1.408,.079),
			Vector3(-.121,1.297,.141),Vector3(-.099,1.111,.137)]
		for i in range(1,path.size()):
			kit.beam(path[i-1],path[i],.063,.019,linen,CLOTH)
		kit.beam(Vector3(-.13,1.133,.146),Vector3(-.071,1.14,.146),.011,.009,dye,CLOTH)
	kit.joint=2
	if pattern in [1,5]:
		var bead:=Color("b26248") if pattern==1 else Color("84a99c")
		kit.turn(Vector3(-.106,1.699,-.057),[[-.016,.003],[.0,.018],[.018,.004]],bead,CLOTH,8)
		for s:float in [-1.,1.]:
			kit.turn(Vector3(s*.088,1.515,.016),[[-.014,.003],[.0,.009],[.018,.003]],Kit.GILT,Kit.METAL,7)
	elif pattern in [2,3]:
		kit.turn(Vector3.UP*1.626,[[-.013,.275],[-.009,.291],[-.001,.292],[.004,.279]],
			Color("80623f"),CLOTH,24,1.,.031)
		kit.turn(Vector3.UP*1.683,[[-.011,.177],[.0,.15],[.009,.128]],dye.darkened(.26),CLOTH,24)
	else:
		kit.turn(Vector3.UP*1.654,[[-.008,.099],[.004,.101],[.013,.10]],dye.darkened(.13),CLOTH,16,1.143,.034)

func _costume(index:int,street:=false) -> ArrayMesh:
	pattern=index
	var kit:=Kit.new()
	var dye:=Color(PALETTE[index][0])
	var trim:=Color(PALETTE[index][1])
	var trousers:=Color(PALETTE[index][2])
	var skin:=Color(PALETTE[index][3])
	var cap:=Color(PALETTE[index][4])
	for side:float in [-1.,1.]:
		kit.joint=7 if side<0. else 8
		var x:=side*.111
		var z:=.043*side
		_body(kit,Color("41372e"),[[-.021,.056,.14,x,z+.058],[.024,.067,.152,x,z+.058],
			[.064,.064,.139,x,z+.064],[.113,.046,.074,x,z]],10)
		_body(kit,trousers,[[.083,.053,.077,x,z],[.18,.064,.077,x,z],[.307,.081,.099,x,z],
			[.434,.071,.079,x,z+.032],[.649,.091,.096,x*.813,z*.53],[.928,.094,.138,x*.761,0]],10,.064)
		for j in 3:
			kit.turn(Vector3(x,.132+.033*j,z),[[0.,.067],[.027,.069]],trim.darkened(.25),CLOTH,8,1.229)
	kit.joint=0
	var long:=pattern in [1,2,5]
	_body(kit,dye if not long else trousers,[
		[.123 if long else .524,.258,.23,0.,.0],[.288 if long else .593,.241,.215,0.,.002],
		[.781,.207,.174,.0,.0],[.911,.181,.141,.0,.0],[1.067,.164,.134,.0,.0]
	],20,.083)
	kit.joint=1
	kit.blend_joint=0
	kit.blend=.193
	_body(kit,dye,[
		[.967,.178,.145,0,0],[1.081,.154,.139,0,0],[1.174,.184,.143,0,0],
		[1.303,.203,.16,0,0],[1.387,.201,.121,0,0],[1.434,.091,.085,0,0],[1.451,.072,.073,0,0]
	],16,.042)
	kit.blend=.0
	# Crossed collar follows the chest and continues under the tied sash.
	kit.beam(Vector3(-.081,1.439,.06),Vector3(.018,1.261,.162),.041,.014,trim,CLOTH)
	kit.beam(Vector3(.079,1.439,.061),Vector3(.012,1.271,.171),.043,.013,trim,CLOTH)
	kit.beam(Vector3(.012,1.272,.17),Vector3(-.122,1.046,.104),.036,.013,trim,CLOTH)
	kit.turn(Vector3.UP*1.017,[[-.039,.181],[.012,.188],[.053,.174]],trousers.darkened(.15),CLOTH,16,.813,.029)
	kit.beam(Vector3(-.104,1.021,.121),Vector3(-.163,.733,.146),.037,.027,trim,CLOTH)
	_head(kit,skin,cap,trim)
	for side:float in [-1.,1.]:
		_sleeves(kit,side,dye,trim,skin,street)
	if street:_trim(kit,dye,trim,trousers)
	return kit.finish()

func _reach(item:GeometryInstance3D,extra:=.0)->void:
	# wood 将同一批内的每个人单独按距离渐隐。留出格子斜边和骨骼包围盒余量。
	item.set_instance_shader_parameter(&"joinery_range",Vector4(.0,.91,.0,HORIZON))
	item.visibility_range_end=HORIZON+extra+5.
	item.visibility_range_end_margin=1.
	item.extra_cull_margin=.69

func _spawn(position_m:Vector3,angle:float,k:float,costume:int,material:Material) -> Skeleton3D:
	var rig:=Skeleton3D.new()
	for j in REST.size():
		rig.add_bone(NAMES[j])
		var p:Vector3=REST[j]
		if PARENTS[j]>=0:
			rig.set_bone_parent(j,PARENTS[j])
			p-=REST[PARENTS[j]]
		rig.set_bone_rest(j,Transform3D(Basis.IDENTITY,p))
	rig.reset_bone_poses()
	var person:=MeshInstance3D.new()
	person.mesh=meshes[costume]
	person.material_override=material
	if not _binding:_binding=rig.create_skin_from_rest_transforms()
	person.skin=_binding
	person.skeleton=NodePath("..")
	_reach(person)
	rig.add_child(person)
	rig.position=position_m
	rig.rotation.y=angle
	rig.scale=Vector3.ONE*k
	add_child(rig)
	onlookers.append(rig)
	return rig

func populate(anchors:Array[Vector3],land:Land,material:Material) -> void:
	for j in PALETTE.size():
		meshes.append(_costume(j))
	var rng:=RandomNumberGenerator.new()
	rng.seed=30095+land.salt
	for j in anchors.size():
		var p:=Vector2(anchors[j].x,anchors[j].z)
		var n:=2+(j%3)
		var direction:=(Vector2(61.,37.)-p).normalized() if land.level=="level2" else Vector2(-.707,-.707)
		for i in n:
			var q:=p+direction.orthogonal()*(i-.5*float(n-1))*.85+direction*rng.randf_range(-.411,.387)
			if land.at_m(q) in [Land.T.WATER,Land.T.CLIFF]:
				continue
			var angle:=atan2(direction.x,direction.y)+rng.randf_range(-.62,.62)
			_spawn(land.position(q),angle,rng.randf_range(.884,1.029),(i+2*j)%PALETTE.size(),material)
			land.shadow(q,.486,.32)
	_witness_count=onlookers.size()

func pose(t:float,eye:Vector3) -> void:
	if not _live.is_empty() or not _blocks.is_empty():
		_street_pose(t,eye)
	if absf(t-clock)<.054:
		return
	clock=t
	for j in _witness_count:
		var rig:=onlookers[j]
		if rig.position.distance_squared_to(eye)>42.*42.:
			continue
		var phase:=j*5.142
		var movement:=sin(1.843*t+phase)
		rig.set_bone_pose_rotation(1,Quaternion(Vector3.RIGHT,.033*movement+.06))
		rig.set_bone_pose_rotation(2,Quaternion(Vector3.UP,sin(.948*t+phase)*.274))
		for bone:int in [3,5]:
			var swing:=sin(t*1.178+phase+bone)
			var gesture:=(j+bone)%4==0
			rig.set_bone_pose_rotation(bone,Quaternion(Vector3.RIGHT,.106*swing-.117 if gesture else .079*swing))
			rig.set_bone_pose_rotation(bone+1,Quaternion(Vector3.RIGHT,-.531+.189*sin(t*1.178+phase+bone-.537) if gesture else .043*swing-.044))

func _ground_feet(who:Neighbor,anchor:Vector3,land:Land)->void:
	# 只取落点之间的高差，不重新求根节点高度。栈桥和手工指定水面始终使用输入平面。
	var mid:=Vector2(anchor.x,anchor.z)
	if land.at_m(mid) in [Land.T.DOCK,Land.T.WATER]:return
	var at:=Vector2(who.root.origin.x,who.root.origin.z)
	var floor_y:=land.ground(at)
	who.root.origin.y+=floor_y-land.ground(mid)
	var k:=who.root.basis.y.length()
	for i in 2:
		var s:=2.*i-1.
		var shoe:=who.root*Vector3(s*.111,.0,s*.043+.05)
		who.feet[i]=clampf((land.ground(Vector2(shoe.x,shoe.z))-floor_y)/k,-.085,.093)

# glTF orders joints by traversal. Rebuild the nine bind *references*, leaving
# the imported mesh, generated LODs and packed vertex buffers untouched.
func _merchants(geo,bindings:Dictionary)->ShaderMaterial:
	var source:Node=(load("res://models/vendors90.glb") as PackedScene).instantiate()
	for model:MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		var trade:=MERCHANTS.find(String(model.name))
		if trade<0:continue
		var skin:=Skin.new()
		for j in model.skin.get_bind_count():
			var bone:=JOINTS.find(String(model.skin.get_bind_name(j)))
			if bone<0:break
			skin.add_bind(bone,Transform3D(Basis.IDENTITY,-REST[bone]))
		if skin.get_bind_count()!=JOINTS.size():continue
		var slot:=meshes.size()
		_wardrobe[PALETTE.size()+trade]=slot
		meshes.append(model.mesh)
		bindings[slot]=skin
	source.free()
	var cloth:=ShaderMaterial.new()
	cloth.shader=preload("res://chronicle/terrain/vendor90.gdshader")
	cloth.set_shader_parameter("thread90",preload("res://materials/thread81_spun.png"))
	cloth.set_shader_parameter("chart_extent",Vector2(geo.map_rect.z,geo.map_rect.w))
	if geo.sight:cloth.set_shader_parameter("sight",geo.sight)
	geo.materials["Vendors90"]=cloth
	return cloth

func populate_groups(groups:Array,land:Land,material:Material,geo=null)->void:
	var bindings:Dictionary={}
	var cloth:ShaderMaterial
	if geo and land.level=="level7" and not land.editable and groups.size()*3<=LIVE_LIMIT:
		cloth=_merchants(geo,bindings)
	var people:Array[Neighbor]=[]
	for group:Array in groups:
		var key:=String(group[0])
		if not TABLEAUX.has(key):continue
		var anchor:Transform3D=group[1]
		if anchor.basis.y.length_squared()<.0001:continue
		# 同场的问答共享节拍。换位、撤销或重载其他摆件都不会打乱这段对话。
		var x:=roundi(16.*anchor.origin.x)
		var z:=roundi(16.*anchor.origin.z)
		var seed_id:=posmod(x*547+z*839+land.salt*13,997)
		var variant:=seed_id%2
		for item:Array in TABLEAUX[key]:
			var who:=Neighbor.new()
			who.part=item[5]
			who.phase=float(seed_id)/997.
			who.rate=1./(6.72+.016*posmod(x*17-z*89,103))
			var dye:int=item[4]
			if key=="stall_keeper" and group.size()>2:
				dye=clampi(int(group[2]),0,PALETTE.size()-1)
				if _wardrobe.has(PALETTE.size()+dye):
					who.trade=dye
					dye+=PALETTE.size()
			elif variant==1:dye=int([4,5,3,2,0,1][dye])
			if not _wardrobe.has(dye):
				_wardrobe[dye]=meshes.size()
				meshes.append(_costume(dye,true))
			who.dye=_wardrobe[dye]
			var yaw:=Basis(Vector3.UP,float(item[2])).scaled(Vector3.ONE*float(item[3]))
			who.root=anchor*Transform3D(yaw,Vector3(float(item[0]),.0,float(item[1])))
			_ground_feet(who,anchor.origin,land)
			var at:=Vector2(who.root.origin.x,who.root.origin.z)
			land.shadow(at,.487*who.root.basis.y.length(),.31)
			people.append(who)
	if people.size()<=LIVE_LIMIT:
		for who in people:
			who.rig=_spawn(who.root.origin,.0,1.,who.dye,cloth if who.trade>=0 else material)
			if who.trade>=0:
				var actor:=who.rig.get_child(0) as MeshInstance3D
				actor.name=MERCHANTS[who.trade]
				actor.lod_bias=1.63
				actor.skin=bindings[who.dye]
			who.rig.transform=who.root
			_live.append(who)
			_act(who,.0,1.)
		return
	# 高密度摆放只预建一组可借用的骨架，其余成员合并成分区批次。
	_batch_people(people,material)
	for i in LIVE_LIMIT:
		var rig:=_spawn(people[i].root.origin,.0,1.,people[i].dye,material)
		rig.hide()
		_pool.append(rig)

func _batch_people(people:Array[Neighbor],material:Material)->void:
	var by_dye:Dictionary={}
	for who in people:
		var p:=who.root.origin
		var cell:=Vector2i(floori(p.x/CELL),floori(p.z/CELL))
		if not _blocks.has(cell):_blocks[cell]=[]
		_blocks[cell].append(who)
		var key:=Vector3i(cell.x,cell.y,who.dye)
		if not by_dye.has(key):
			by_dye[key]=_batches.size()
			_batches.append(StreetBatch.new())
		who.batch=by_dye[key]
		var batch:=_batches[who.batch]
		who.slot=batch.people.size()
		batch.people.append(who)
	var still:Dictionary={}
	for batch in _batches:
		var index:=batch.people[0].dye
		if not still.has(index):
			var data:=meshes[index].surface_get_arrays(0)
			data[Mesh.ARRAY_BONES]=null
			data[Mesh.ARRAY_WEIGHTS]=null
			var mesh:=ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
			still[index]=mesh
		var node:=MultiMeshInstance3D.new()
		var stream:=MultiMesh.new()
		stream.transform_format=MultiMesh.TRANSFORM_3D
		stream.mesh=still[index]
		batch.stream=stream
		batch.shown=batch.people.size()
		stream.instance_count=batch.shown
		for who in batch.people:
			stream.set_instance_transform(who.slot,who.root)
		node.multimesh=stream
		node.material_override=material
		_reach(node,CELL*1.415)
		add_child(node)

func _nearby(eye:Vector3)->void:
	# 镜头每移动一米才重选近邻。保留十二个空位让前后两排有时间各自收势和入戏。
	_seat_eye=eye
	_waiting.clear()
	for who in _live:who.wanted=false
	var candidates:Array[Neighbor]=[]
	var mid:=Vector2i(floori(eye.x/CELL),floori(eye.z/CELL))
	for x in range(mid.x-3,mid.x+4):
		for z in range(mid.y-3,mid.y+4):
			var cell:=Vector2i(x,z)
			if not _blocks.has(cell):continue
			for who:Neighbor in _blocks[cell]:
				var d2:=eye.distance_squared_to(who.root.origin)
				if d2>48.*48.:continue
				who.distance=d2*.91 if who.rig else d2
				candidates.append(who)
	candidates.sort_custom(func(a:Neighbor,b:Neighbor)->bool:return a.distance<b.distance)
	for i in range(mini(candidates.size(),LIVE_LIMIT-RESERVE)-1,-1,-1):
		var who:=candidates[i]
		who.wanted=true
		if not who.rig:_waiting.append(who)

func _street_pose(t:float,eye:Vector3)->void:
	var dt:=absf(t-_street_time)
	var moved:=_frame_eye.distance_squared_to(eye)
	if dt<.028 and moved<.25:return
	var instant:=_street_time<.0 or moved>20.*20.
	_frame_eye=eye
	_street_time=t
	if not _blocks.is_empty() and _seat_eye.distance_squared_to(eye)>1.:
		_nearby(eye)
	var step:=1. if instant else maxf(3.3*dt,.032 if moved>=.25 else .0)
	for i in range(_live.size()-1,-1,-1):
		var who:=_live[i]
		var d2:=eye.distance_squared_to(who.root.origin)
		var target:=1.-smoothstep(30.*30.,46.*46.,d2) if who.wanted else .0
		var weight:=move_toward(who.weight,target,step)
		if weight>.0 or who.weight>.0:_act(who,t,weight)
		if who.wanted or weight>.0:continue
		who.rig.hide()
		_pool.append(who.rig)
		who.rig=null
		_live.remove_at(i)
		_batches[who.batch].show_member(who,true)
	while not _waiting.is_empty() and not _pool.is_empty():
		var who:Neighbor=_waiting.pop_back()
		who.rig=_pool.pop_back()
		who.rig.transform=who.root
		var person:=who.rig.get_child(0) as MeshInstance3D
		person.mesh=meshes[who.dye]
		var d2:=eye.distance_squared_to(who.root.origin)
		_act(who,t,minf(step,1.-smoothstep(30.*30.,46.*46.,d2)))
		_batches[who.batch].show_member(who,false)
		who.rig.show()
		_live.append(who)

static func _cue(p:float,start:float,peak:float,release:float,end:float)->float:
	return smoothstep(start,peak,p)*(1.-smoothstep(release,end,p))

func _act(who:Neighbor,t:float,weight:float)->void:
	var rig:=who.rig
	if who.weight!=weight:
		# 双足只在进入实景级别时校正一次高差，呼吸和重心变化局限在腰以上。
		for i in 2:
			var ankle:Vector3=REST[7+i]-REST[0]
			rig.set_bone_pose_position(7+i,ankle+Vector3.UP*who.feet[i]*weight)
	who.weight=weight
	if who.trade>=0:
		_work(who,t,weight)
		return
	var p:=fposmod(t*who.rate+who.phase,1.)
	var phase:=who.phase*TAU+1.723*who.part
	var breath:=sin(t*(1.71+.046*who.part)+phase)
	var shift:=sin(.884*t+phase)
	var late:=sin(1.19*t+phase-.52)
	var chest:=Vector3(.041+.018*breath,.037*shift,.017*late)
	var head:=Vector3(-.027-.014*breath,.081*late,.023*shift)
	var left:=Vector3(-.052+.036*shift,-.027,-.042)
	var elbow_l:=Vector3(-.161+.034*late,.042,.0)
	var right:=Vector3(-.072-.028*shift,.032,.045)
	var elbow_r:=Vector3(-.212-.051*late,-.054,.0)
	# 举臂、递手、收肘各有相位。动作收回后留出停顿，下一轮不会在循环边界跳帧。
	var a:=_cue(p,.055,.184,.323,.474)
	var hand_a:=_cue(p,.097,.209,.365,.506)
	var b:=_cue(p,.511,.628,.748,.886)
	var hand_b:=_cue(p,.543,.659,.776,.921)
	var yes:=_cue(p,.363,.408,.414,.476)
	var assent:=_cue(p,.787,.841,.85,.916)
	match who.part:
		Part.KEEPER:
			# 先招徕来客，再摊手示货，另一只手不随之机械镜像。
			var beckon:=sin((p-.188)*TAU*6.37)
			chest+=Vector3(.096*b,-.139*a+.162*b,-.061*a)
			head+=Vector3(-.095*a+.185*b+.08*assent,.264*a-.302*b,.055*b)
			right+=Vector3(-.574,.148,.151)*a
			elbow_r+=Vector3(-1.284-.136*beckon,.152*beckon,.087)*hand_a
			left+=Vector3(-.412,-.056,-.113)*b
			elbow_l+=Vector3(-.491,.047,-.117)*hand_b
		Part.OFFER:
			# 卖方先伸手开价；听到回价才垂首，接着轻轻点头。
			chest+=Vector3(.08*a+.053*assent,.052+.061*b,.034*a)
			head+=Vector3(.134*hand_a-.058*b+.143*assent,.108+.048*b,-.048*hand_b)
			left+=Vector3(-.409,-.054,-.086)*a
			elbow_l+=Vector3(-.694-.121*sin(26.*p),.213,.184)*hand_a
			elbow_r+=Vector3(-.204,-.183,-.11)*b
		Part.COUNTER:
			chest+=Vector3(.057*b-.021*a,-.121-.064*b,-.033*b)
			head+=Vector3(.167*hand_a+.114*yes-.102*b,-.126+.084*yes,.093*a)
			right+=Vector3(-.314,.012,.071)*b
			elbow_r+=Vector3(-.934+.149*sin(36.*p),-.261,-.186)*hand_b
			elbow_l+=Vector3(-.231,.197,.094)*a
		Part.POINT:
			# 戏台左侧街坊抬袖指点，回头看同伴是否也瞧见。
			chest+=Vector3(.062*a,.148*b,.036*a)
			head+=Vector3(-.152-.088*a+.235*b,-.114*a+.423*b,.055*yes)
			right+=Vector3(-.723,-.074,.086)*a
			elbow_r+=Vector3(-.618,-.114-.085*late,-.073)*hand_a
		Part.LISTEN:
			var turn:=_cue(p,.317,.462,.659,.808)
			chest+=Vector3(.087*assent,-.116*turn,-.038*turn)
			head+=Vector3(-.151-.083*hand_a+.152*turn+.115*assent,-.528*turn,.032*b)
			left+=Vector3(-.108,-.101,-.041)*turn
			elbow_l+=Vector3(-.687,.168,.051)*hand_b
		Part.WATCH:
			var lean:=_cue(p,.179,.311,.536,.712)
			chest+=Vector3(.091*lean,.079*a,-.061*lean)
			head+=Vector3(-.122-.044*lean+.095*yes+.141*assent,.079*a-.331*b,.052*hand_b)
			right+=Vector3(-.107,.021,.068)*lean
			elbow_r+=Vector3(-.524,-.221,-.139)*hand_a
	rig.set_bone_pose_rotation(1,Quaternion.from_euler(chest*weight))
	rig.set_bone_pose_rotation(2,Quaternion.from_euler(head*weight))
	rig.set_bone_pose_rotation(3,Quaternion.from_euler(left*weight))
	rig.set_bone_pose_rotation(4,Quaternion.from_euler(elbow_l*weight))
	rig.set_bone_pose_rotation(5,Quaternion.from_euler(right*weight))
	rig.set_bone_pose_rotation(6,Quaternion.from_euler(elbow_r*weight))


# 桌边端碗、托盘、执扇共用一副手臂。先压肩或转肘，再把前臂转到
# 器物的持握角。茶汤和托盘留平，扇沿、秤钱和衣袖各有独立的回程。
func _work(who:Neighbor,t:float,w:float)->void:
	var rig:=who.rig
	var p:=fposmod(t*who.rate+who.phase,1.)
	var a:=_cue(p,.06,.239,.33,.532)
	var b:=_cue(p,.551,.731,.817,.962)
	var late:=_cue(p,.103,.279,.356,.546)
	var second:=_cue(p,.588,.764,.853,.992)
	var nod:=_cue(p,.384,.424,.434,.499)
	var look:=_cue(p,.483,.613,.69,.806)
	var u:=t*1.633+who.phase*TAU
	var chest:=Vector3(.056+.018*sin(u),.041*sin(u*.59-.7),.017*sin(u*.43))
	var head:=Vector3(.063-.012*sin(u),.082*cos(.41*u),.012*cos(.84*u))
	var left:=Vector3(.071+.035*cos(.834*u),-.012,-.007)
	var elbow_l:=Vector3(-.11+.017*sin(.91*u),.027,.023)
	var right:=Vector3(-.21+.025*sin(u-.407),-.12,.066)
	var aim:=Vector3(-1.019,-.249+.032*cos(u*.61),.0)
	match who.trade:
		0: # 掌柜举壶相邀，再低头看向酒瓮。
			chest+=Vector3(-.046*a+.053*b,.092*a-.191*b,.034*a)
			head+=Vector3(-.112*a+.186*look+.146*nod,.152*a-.36*b,-.058*a)
			right+=Vector3(-.72*a,-.023*a,.172*a)
			aim+=Vector3(-.144*late+.047*b,.154*late-.153*b,-.105*late)
			left+=Vector3(-.321*b,.294*b,-.125*b)
			elbow_l+=Vector3(-1.08*second,.078*second,.047*second)
		1: # 茶娘侧身敬茶，抬眼后略一点头。
			chest+=Vector3(.126*a,-.152*a+.236*b,-.024*b)
			head+=Vector3(.231*a-.234*late+.131*nod,.14*late+.183*look,.062*b)
			right+=Vector3(-.547*a,.026*b,-.046*a)
			aim+=Vector3(.016*late,-.143*a+.182*b,.0)
			left+=Vector3(-.265*b,.286*b,-.058*b)
			elbow_l+=Vector3(-.854*second,-.12*second,.046*second)
		2: # 掂钱先沉后起，拇指压绳，逐串随肘落下。
			var weigh:=sin(p*TAU*6.-.414)
			chest+=Vector3(.068*a,-.214*a+.136*b,-.038*a)
			head+=Vector3(.288*a+.11*look+.108*nod,.32*late-.339*b,.028*a)
			right+=Vector3((-.396+.071*weigh)*a,-.183*a,.058*a)
			aim+=Vector3(-.057*weigh*late,-.317*a-.062*b,.047*weigh*late)
			left+=Vector3(-.216*b,.114*b,.035*b)
			elbow_l+=Vector3(-.86*second,-.046*second,.191*second)
		3: # 棋客身向棋局，先慢后快三扇，再转头看客人。
			var pulse:=sin(p*TAU*5.+sin(p*TAU)*.659)
			chest+=Vector3(.071*b,-.096-.142*b,-.037*a)
			head+=Vector3(.24*look+.081*nod-.041*a,.238*a-.259*b,-.081*look)
			right+=Vector3(-.417-.157*a+.034*a*pulse,-.078,.055*late)
			aim+=Vector3(-.246-.311*late*pulse+.097*b,-.073-.217*b,-.42+.097*a*pulse)
			left+=Vector3(-.264*b,.238*b,-.038*b)
			elbow_l+=Vector3(-.931*second,.178*second,-.077*second)
		4: # 蒸作师傅提盘示意，探头望向屉口，左手轻拂热气。
			var sweep:=sin(p*TAU*5.86-.341)
			chest+=Vector3(.087*b,-.061*a-.198*b,.057*b)
			head+=Vector3(-.051*a+.129*nod+.18*look,.196*a-.308*b,-.041*b)
			right+=Vector3(-.636*a,.081*late,.082*late)
			aim+=Vector3(.032*a,.157*late-.016*b,.032*late)
			left+=Vector3(-.503*b,.203*b,-.063*b)
			elbow_l+=Vector3((-1.293+.198*sweep)*second,.201*sweep*second,.13*second)
		5: # 布贩托住叠好的绢，摊袖比划幅宽。
			chest+=Vector3(.043*a,-.157*a+.103*b,-.046*b)
			head+=Vector3(.201*a+.111*nod-.127*b,.393*a-.281*b,.087*b)
			right+=Vector3(-.401*a-.14*b,-.221*a,.364*b)
			aim+=Vector3(.063*late,-.437*a+.321*b,-.074*late)
			left+=Vector3(-.544*b,.134*b,-.206*b)
			elbow_l+=Vector3(-.934*second,.206*second,-.216*second)
	# 远景收回到托物站姿，不能退回双手下垂的绑定姿势。
	var spine:=Quaternion.from_euler(chest*w)
	var shoulder:=Quaternion.from_euler(Vector3(-.21,-.12,.066).lerp(right,w))
	var hand:=Quaternion.from_euler(Vector3(-1.019,-.249,.0).lerp(aim,w))
	rig.set_bone_pose_rotation(1,spine)
	rig.set_bone_pose_rotation(2,Quaternion.from_euler(head*w))
	rig.set_bone_pose_rotation(3,Quaternion.from_euler(left*w))
	rig.set_bone_pose_rotation(4,Quaternion.from_euler(elbow_l*w))
	rig.set_bone_pose_rotation(5,shoulder)
	rig.set_bone_pose_rotation(6,(spine*shoulder).inverse()*hand)
