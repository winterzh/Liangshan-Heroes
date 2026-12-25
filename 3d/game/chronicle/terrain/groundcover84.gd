extends RefCounted
## 草叶按根心计算淡出，岸草按根心在所有通道中一起完成覆盖淡出。
## 只跳过已经消失的整批或队尾，保留原顺序、缓冲区和施工索引。
const THICKET=preload("res://chronicle/terrain/thicket79.gdshader")
const SHORE=preload("res://shaders/leaf.gdshader")
const FIELD=preload("res://shaders/meadow77.gdshader")
const Plots=preload("res://chronicle/terrain/plots.gd")
const TRAVEL:=.62
const PAD:=.96

var batches:Array[MultiMesh]=[]
var surfaces:Array[ShaderMaterial]=[]
var low:=PackedVector3Array()
var high:=PackedVector3Array()
var tails:Array[PackedVector3Array]=[]
var drawn:=PackedInt32Array()
var limit_sq:=PackedFloat32Array()
var resting:=PackedByteArray()
var last:=Vector3.INF

func capture(geo:Node3D,plots:Plots)->void:
	if geo.global_transform!=Transform3D.IDENTITY:return
	var linked:Dictionary[MultiMesh,int]={}
	for i in plots.patches.size():
		if plots.patches[i]:linked[plots.patches[i]]=i
	for item:MultiMeshInstance3D in geo.find_children("*","MultiMeshInstance3D",true,false):
		var mat:=item.material_override as ShaderMaterial
		if not mat or (mat.shader!=THICKET and mat.shader!=FIELD and mat.shader!=SHORE):continue
		if mat.shader==SHORE and String(item.name).get_slice("_",0) not in ["Reeds","Grass","Lotus","Millet"]:continue
		var mesh:=item.multimesh
		if not mesh or mesh.visible_instance_count!=-1 or not linked.has(mesh):continue
		if item.global_transform!=Transform3D.IDENTITY:continue
		# 读取施工系统的原始 CPU 落点，不在画面移动时回读显存。
		var poses:Array=plots.originals[linked[mesh]]
		if poses.size()!=mesh.instance_count or poses.is_empty():continue
		var a:=Vector3.INF
		var b:=-Vector3.INF
		var roots:=PackedVector3Array()
		for t:Transform3D in poses:
			var p:=t.origin
			# 以视点高度的绝对值计算到两种根高的保守下界，镜像也包括在内。
			roots.append(Vector3(p.x,maxf(absf(p.y),absf(p.y-Plots.BURY)),p.z))
			a=a.min(t.origin)
			b=b.max(t.origin)
		if not a.is_finite() or not b.is_finite():continue
		# 施工预览可压低根部。用 y 的绝对值同时包住主视角与湖面镜像，
		# 以及所有过渡中的根心。不会根据物体在屏幕上有多小来删减。
		a.y-=Plots.BURY
		b.y=maxf(absf(a.y),absf(b.y))
		a.y=0.
		tails.append(roots)
		batches.append(mesh)
		surfaces.append(mat)
		low.append(a)
		high.append(b)
		linked.erase(mesh)
	drawn.resize(batches.size())
	drawn.fill(-1)
	resting.resize(batches.size())
	limit_sq.resize(batches.size())

func end_meters(i:int)->float:
	var mat:=surfaces[i]
	var shore:=mat.shader==SHORE
	var fade:Variant=mat.get_shader_parameter(&"shore_limit80" if shore else &"fade_at")
	if fade is float and fade>0.:
		# Last 8 m of leaf.gdshader are still a visible part of the shore.
		return float(fade)+(8. if shore else .0)
	return INF

func reset()->void:
	for i in batches.size():
		if drawn[i]!=-1:batches[i].visible_instance_count=-1
		drawn[i]=-1
		var radius:=end_meters(i)+PAD
		limit_sq[i]=radius*radius
	resting.fill(0)
	last=Vector3.INF

func observe(cam:Camera3D)->void:
	var eye:=cam.get_camera_transform().origin
	eye.y=absf(eye.y)
	if not cam.is_current() or cam.is_physics_interpolated_and_enabled() or not eye.is_finite():
		if last.is_finite():reset()
		return
	if eye.distance_squared_to(last)<TRAVEL*TRAVEL:return
	last=eye
	for i in batches.size():
		var radius:=limit_sq[i]
		var count:=0
		if eye.distance_squared_to(eye.clamp(low[i],high[i]))<=radius:
			# No instance reordering. Prefix indices, previous transforms used
			# by TAA, and construction/harvest addresses stay identical.
			var roots:=tails[i]
			count=roots.size()
			while count>0:
				var p:=roots[count-1]
				p.y=minf(eye.y,p.y)
				if eye.distance_squared_to(p)<=radius:break
				count-=1
			if count==roots.size():count=-1
		if count!=drawn[i]:
			batches[i].visible_instance_count=count
			drawn[i]=count
			resting[i]=int(count==0)
