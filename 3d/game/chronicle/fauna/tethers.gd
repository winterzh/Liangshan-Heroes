extends MeshInstance3D
## Single dynamic batch of three-dimensional leather reins and active link chains.
## No map state is changed. The level owns every link radius and break decision.
const LINK_SOURCE:=4705
const LINK_RADIUS:=165.
const Animal=preload("res://chronicle/fauna/body.gd")
const LEATHER:=Color("4f291c")
const BRASS:=Color("bb8650")
const IRON:=Color("63616a")
const OXIDE:=Color("3f3638")
var points:=PackedVector3Array()
var normals:=PackedVector3Array()
var pigments:=PackedColorArray()
var indices:=PackedInt32Array()
var pairs:=0
var ribbons:=0
var links:=MultiMeshInstance3D.new()
var instances:=MultiMesh.new()
var count:=0
var transforms:=PackedFloat32Array()
const BASE_MAJOR:=.067

func _ready() -> void:
	mesh=ArrayMesh.new()
	var shade:=StandardMaterial3D.new()
	shade.vertex_color_use_as_albedo=true
	shade.cull_mode=BaseMaterial3D.CULL_DISABLED
	shade.roughness=.542
	shade.metallic=.19
	material_override=shade
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers=5
	# Build a single closed metal loop. All rings use instance transforms and tints,
	# so even a twelve-rider formation submits one ring mesh for the whole field.
	_oval(Vector3.ZERO,Vector3.RIGHT,Vector3.UP,BASE_MAJOR,Color.WHITE)
	instances.transform_format=MultiMesh.TRANSFORM_3D
	instances.use_colors=true
	instances.mesh=ArrayMesh.new()
	_write(instances.mesh as ArrayMesh)
	links.multimesh=instances
	links.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	links.layers=5
	links.material_override=shade
	add_child(links)
	begin()

func begin() -> void:
	points.clear()
	normals.clear()
	pigments.clear()
	indices.clear()
	pairs=0
	ribbons=0
	count=0

func _ring(point:Vector3,axis:Vector3,side:Vector3,radius:Vector2,tint:Color,n:int,join:bool) -> void:
	var start:=points.size()
	var base:=axis.cross(side).normalized()
	if base.length_squared()<.001:base=axis.cross(Vector3.RIGHT).normalized()
	var across:=axis.cross(base).normalized()
	for j in n:
		var t:=TAU*float(j)/n
		var a:=base*sin(t)
		var b:=across*cos(t)
		points.append(point+a*radius.x+b*radius.y)
		normals.append(a+b)
		pigments.append(tint)
		if join:
			var p:=start+j
			var q:=start+((j+1)%n)
			indices.append(p-n)
			indices.append(q-n)
			indices.append(q)
			indices.append(q)
			indices.append(p)
			indices.append(p-n)

func bridle(model:Animal,palm:Vector3) -> void:
	var near:=model.lod==0
	var count:=15 if near else 7
	var n:=5 if near else 3
	for sign:float in [-1.,1.]:
		var guide:=model.joint("Guide"+(".L" if sign>.0 else ".R"))
		var tip:=guide.origin
		var clear_width:=.242
		var anchor:=model.joint("Saddle").origin
		var across:=model.global_basis.x.normalized()
		var shift:=palm-tip
		var pull:=(palm-anchor).dot(across)
		var sag:=Vector3.DOWN*.084
		var outside:=across*(sign*clear_width-.4*pull)
		var prev:=tip
		for j in count+1:
			var t:=float(j)/count
			var bias:=sin(PI*t)
			var v:=tip+shift*t+(sag+outside)*bias
			if model.kind=="horse":
				v+=Vector3.UP*.083*sin(t*PI)*t
			var tint:=BRASS.srgb_to_linear() if near and j in [1,count-1] else LEATHER.srgb_to_linear()
			var axis:=(shift+PI*cos(PI*t)*(sag+outside)).normalized()
			if model.kind=="elephant":
				# Pass round the animated ear fan before easing back down to the grip.
				var a:=guide*Vector3(sign*.832,.078,.216)
				var b:=guide*Vector3(sign*.567,.682,-.687)
				v=tip.bezier_interpolate(a,b,palm,t)
				axis=tip.bezier_derivative(a,b,palm,t).normalized()
			if j>0 and prev.distance_squared_to(v)<.000001:continue
			_ring(v,axis,Vector3.UP,Vector2(.009,.014) if near else Vector2(.014,.021),tint,n,j>0)
			prev=v
		ribbons+=1

func _oval(center:Vector3,along:Vector3,side:Vector3,major:float,tint:Color) -> void:
	var minor:=major*.507
	for j in 9:
		var angle:=TAU*j/8.
		var shift:=along*cos(angle)*major+side*sin(angle)*minor
		var axis:=(side*cos(angle)*minor-along*sin(angle)*major).normalized()
		_ring(center+shift,axis,side.cross(along),Vector2(.012,.012),tint,4,j>0)

func _instance(pos:Vector3,axis:Vector3,side:Vector3,major:float,tint:Color) -> void:
	if count==instances.instance_count:
		instances.instance_count=maxi(64,instances.instance_count*2)
		instances.visible_instance_count=0
		transforms.resize(16*instances.instance_count)
	var i:=16*count
	var z:=axis.cross(side).normalized()
	var x:=axis*(major/BASE_MAJOR)
	var y:=side*(major/BASE_MAJOR)
	transforms[i]=x.x
	transforms[i+1]=y.x
	transforms[i+2]=z.x
	transforms[i+3]=pos.x
	transforms[i+4]=x.y
	transforms[i+5]=y.y
	transforms[i+6]=z.y
	transforms[i+7]=pos.y
	transforms[i+8]=x.z
	transforms[i+9]=y.z
	transforms[i+10]=z.z
	transforms[i+11]=pos.z
	transforms[i+12]=tint.r
	transforms[i+13]=tint.g
	transforms[i+14]=tint.b
	transforms[i+15]=1.
	count+=1

func _chain(left:Animal,right:Animal) -> void:
	var a:=left.joint("Saddle").origin
	var b:=right.joint("Saddle").origin
	var dir:=(b-a).normalized()
	var axis:=left.global_basis.x.normalized()
	var axis2:=right.global_basis.x.normalized()
	a+=axis*(.389 if axis.dot(dir)>.0 else -.389)+Vector3.DOWN*.337
	b+=axis2*(-.389 if axis2.dot(dir)>.0 else .389)+Vector3.DOWN*.337
	a+=left.global_basis.z.normalized()*(.415 if left.global_basis.z.dot(dir)>.1 else -.415)
	b+=right.global_basis.z.normalized()*(.415 if right.global_basis.z.dot(dir)<-.1 else -.415)
	var wave:=b-a
	var d:=wave.length()
	if d<.113:return
	var sag:=Vector3.DOWN*minf(.449,.134*d)
	var near:=mini(left.lod,right.lod)<2
	var steps:=clampi(roundi(d/(.093 if near else .218)),5,112)
	var major:=.716*d/float(steps)
	for j in steps+1:
		var t:=float(j)/steps
		var p:=a+wave*t+sag*sin(PI*t)
		var along:=(wave+sag*PI*cos(PI*t)).normalized()
		var tint:=IRON.srgb_to_linear() if j%2==0 else OXIDE.srgb_to_linear()
		if near:
			var side:=along.cross(Vector3.UP).normalized()
			_instance(p,along,side if j%2==0 else along.cross(side),major,tint)
		else:
			_ring(p,along,Vector3.UP,Vector2(.028,.03),tint,4,j>0)
	pairs+=1

func _clear(roster:Array,first,last) -> bool:
	var a:Vector2=first.u.position
	var line:Vector2=last.u.position-a
	for neighbor in roster:
		if neighbor==first or neighbor==last:continue
		var p:Vector2=neighbor.u.position-a
		var t:=p.dot(line)/maxf(1.,line.length_squared())
		if t>.05 and t<.95 and p.distance_squared_to(t*line)<16.*16.:
			return false
	return true

func connect_lanes(roster:Array) -> void:
	# Draw the nearest two active links per rider. Never connect across the fog.
	var candidates:Array[Vector3]=[]
	for i in roster.size():
		var one=roster[i]
		if one.broken or not one.u._damage_reduction_sources.has(LINK_SOURCE):continue
		for j in range(i+1,roster.size()):
			var other=roster[j]
			if other.broken or not other.u._damage_reduction_sources.has(LINK_SOURCE):continue
			var d:float=one.u.position.distance_to(other.u.position)
			if d<LINK_RADIUS and d>14. and _clear(roster,one,other):
				candidates.append(Vector3(d,i,j))
	candidates.sort()
	var taken:=PackedInt32Array()
	taken.resize(roster.size())
	for item in candidates:
		var i:=int(item.y)
		var j:=int(item.z)
		if taken[i]>=2 or taken[j]>=2:continue
		_chain(roster[i].model,roster[j].model)
		taken[i]+=1
		taken[j]+=1

func finish() -> void:
	var surface:=mesh as ArrayMesh
	if surface.get_surface_count()>0:surface.clear_surfaces()
	if count>0:instances.buffer=transforms
	if instances.instance_count>0:instances.visible_instance_count=count
	links.visible=count>0
	visible=indices.size()>0 or count>0
	if indices.is_empty():return
	_write(surface)

func _write(surface:ArrayMesh) -> void:
	var buffers:=[]
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX]=points
	buffers[Mesh.ARRAY_NORMAL]=normals
	buffers[Mesh.ARRAY_COLOR]=pigments
	buffers[Mesh.ARRAY_INDEX]=indices
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buffers)
