extends Node3D
## 与选中圈共用战场的高程纹理，人物、房屋和树木始终在指示器前面。
## 输入单位为逻辑像素。每一帧只提交当前鼠标和指令，不持有目标引用。
const Ink=preload("res://chronicle/defense/aim_surface.gdshader")
const Surface=preload("res://chronicle/effects/board_ground.gd")
const SCALE:=float(GameMap.CELL)/2.
enum { REACH, AREA, SQUARE, CAPSULE, SECTOR, BIND, WALK, PIN, POINTER, CONFIRM, WALL, LOCK, SHARD, LINK, FAN, FORK, FOCUS, STRIKE, CONVERGE, ICE, FROST_CROSS, SMOKE_LANES }
enum { JADE, HONEY, DENY, IVORY, IRIS, ALLY }
enum { RINGS, GROUND, LINES, STUDS }
var stage
var brush:ShaderMaterial
var batches:Array[MultiMesh]=[]
var counts:=PackedInt32Array([0,0,0,0])
var trial:=false
var pulse:=.0
var intensity:=1.
var _last:=-1.

func _ribbon()->ArrayMesh:
	var points:=PackedVector3Array()
	var cells:=PackedInt32Array()
	for i in 193:
		var a:=i*TAU/192.
		for side in [-1.,1.]:points.append(Vector3(cos(a),side,sin(a)))
		if i<192:
			var k:=i*2
			cells.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
	var frames:=[]
	frames.resize(Mesh.ARRAY_MAX)
	frames[Mesh.ARRAY_VERTEX]=points
	frames[Mesh.ARRAY_INDEX]=cells
	var shell:=ArrayMesh.new()
	shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,frames)
	return shell

func _sheet(w:int,h:int)->PlaneMesh:
	var surface:=PlaneMesh.new()
	surface.size=Vector2.ONE*2.
	if not trial:
		surface.subdivide_width=w
		surface.subdivide_depth=h
	return surface

func bind(host)->void:
	stage=host
	trial=host.battle.level.id()=="gauntlet"
	brush=ShaderMaterial.new()
	brush.shader=Ink
	brush.render_priority=12
	Surface.bind_surface(brush,host)
	for geometry in [_ribbon(),_sheet(44,44),_sheet(57,14),_sheet(5,5)]:
		var sheet:=MultiMeshInstance3D.new()
		sheet.name=["射程","落点","锋线","准星"][batches.size()]
		sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.material_override=brush
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.use_colors=false
		batch.mesh=geometry
		batch.custom_aabb=AABB(Vector3(-96,-30,-96),Vector3(stage.battle.map.w*2+192,96,stage.battle.map.h*2+192))
		batch.instance_count=48
		batch.visible_instance_count=0
		sheet.multimesh=batch
		add_child(sheet)
		batches.append(batch)

func clear()->void:
	counts.fill(0)
	for batch in batches:
		if batch.visible_instance_count>0:batch.visible_instance_count=0

func begin()->void:
	intensity=1.
	counts.fill(0)
	# 备战时物理和角色都冻结。预览的流光跟随光标正常刷新，暂停时整层隐藏。
	pulse=fposmod(Time.get_ticks_msec()*.001,80.*PI)

func finish()->void:
	var active:=false
	for i in batches.size():
		if batches[i].visible_instance_count!=counts[i]:batches[i].visible_instance_count=counts[i]
		active=active or counts[i]>0
	if active and _last!=pulse:
		_last=pulse
		brush.set_shader_parameter("clock",pulse)

func put(style:int,a:Vector2,z:Vector2,rad:float,ink:int,gain:=1.,param:=.0)->void:
	if not a.is_finite() or not z.is_finite() or rad<=0. or gain<=.0:return
	var extent:=a.distance_to(z)/SCALE
	var size:=rad/SCALE
	var pool:=RINGS if style in [REACH,STRIKE] else LINES if extent>0. and style not in [FAN,FORK,CONVERGE] else STUDS if size<=2.4 else GROUND
	var n:=counts[pool]
	var mm:=batches[pool]
	if n>=mm.instance_count:return
	var h:=a.direction_to(z) if extent>.00001 else Vector2.RIGHT
	var mid:=a.lerp(z,.5)/SCALE
	if style in [SECTOR,FAN,FORK,REACH,STRIKE,CONVERGE,SMOKE_LANES]:mid=a/SCALE
	var frame:=Basis(Vector3(h.x,.0,h.y),Vector3.UP,Vector3(-h.y,.0,h.x))
	mm.set_instance_transform(n,Transform3D(frame,Vector3(mid.x,.0,mid.y)))
	mm.set_instance_custom_data(n,Color(extent,size,style+clampf(param,.0,1.)*.5,ink+clampf(gain*intensity,.0,1.)*.5))
	counts[pool]=n+1

func radius(at:Vector2,size:float,ink:=JADE,mark:=Vector2.INF,attack:=false)->void:
	if size<=.0 or not is_finite(size):return
	put(STRIKE if attack else REACH,at,mark if mark.is_finite() else at,size,ink)

func reticle(at:Vector2,size:float,ink:int,active:=true,gain:=1.)->void:
	put(PIN if active else POINTER,at,at,maxf(9.,size),ink,gain)

func beam(a:Vector2,z:Vector2,hue:int,walk:=false,gain:=1.)->void:
	if a.distance_squared_to(z)<9.:return
	put(WALK if walk else BIND,a,z,4.3,hue,gain)

func receipt(where:Vector2,size:float,kind:String,life:float)->void:
	var hue:=JADE if kind=="move" else DENY
	var expanding:=smoothstep(.14,.5,life)
	var r:=size*(.85+.57*expanding)
	put(LOCK if kind=="attack" else CONFIRM,where,where,r,hue,clampf(5.*life,.0,1.),expanding)

func line(form:Dictionary,hue:int,gain:=1.,branches:=1,flank:=1.)->void:
	if form.length<=.01 or form.half<=.0:
		reticle(form.start,14.,DENY,false)
		return
	var z:Vector2=form.start+form.dir*form.length
	if branches>=3:
		put(FORK if branches==3 else FAN,form.start,z,form.half,hue,gain,flank)
		return
	var style:=SQUARE if form.square else CAPSULE
	if not form.get("arrows",true):style=WALL
	put(style,form.start,z,form.half,hue,gain)
