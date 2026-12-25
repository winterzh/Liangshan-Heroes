extends RefCounted
## Detail meshes use the exact same origins, seasons, wind, harvest sites and fog as
## their base meshes. Change only MultiMesh.mesh, never its transform buffer.
const Crown=preload("res://scripts/crown77.gd")
const STUDY=preload("res://models/nature74.glb")
const SPECIES:=["Pine","PineInk","Maple","MapleInk","Willow","WillowInk","Grass","Reeds","Bamboo","Orchard","Sedge","Releaf","Bulrush"]
const HERBS:=["Grass","Reeds","Orchard","Sedge","Releaf","Bulrush","BankSedge","Lotus","Millet"]
const TREES:=["Pine","PineInk","Maple","MapleInk","Willow","WillowInk","Bamboo"]
const CELL:=22.
const SEEK:=21.
var library:Dictionary={}
var base_meshes:Dictionary={}
var province:=""
var _forms:Dictionary={}
var meadow:=preload("res://scripts/meadow77.gd").new()
var buckets:Dictionary={}
var active:Array[Cluster]=[]
var distance_factor:=1.
var previous:=Vector3.INF
var highest:=-INF
var switches:=0
var enabled:=true
var soften:=false
var blend_active:=false

class Cluster:
	var kind:String
	var node:MultiMeshInstance3D
	var basic:Mesh
	var detailed:Mesh
	var bias:=1.
	var stems:=PackedVector3Array()
	var lower:Vector3
	var upper:Vector3
	var reach:float
	var max_reach:=INF
	var exit_margin:=1.45
	var near_now:=false
	var herb:=false
	var tuft:=false
	var tree:=false
	var pine:=false

	func eligible(eye:Vector3,factor:float)->bool:
		var limit:=minf(reach*factor,max_reach)+(exit_margin if near_now else .0)
		var cutoff:=limit*limit
		if eye.distance_squared_to(eye.clamp(lower,upper))>cutoff:return false
		for pos in stems:
			if eye.distance_squared_to(pos)<cutoff:return true
		return false

	func refine(close:bool,transition:=false)->void:
		if close==near_now:return
		near_now=close
		if close and node.multimesh.mesh==basic:bias=node.lod_bias
		var level:=(1.84 if herb else 1.46) if close else bias
		var shape:=detailed if close else basic
		if tuft:
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if close else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if tree:Crown.swap(node,shape,level,close,transition)
		else:
			node.multimesh.mesh=shape
			node.lod_bias=level

func _load_pairs(label:String,alternate:=false)->void:
	var path:="res://models/"+label+".glb"
	var model:=load(path) as PackedScene
	if not model:
		push_error("Missing foliage library: "+path)
		return
	var source:=model.instantiate()
	var pieces:Dictionary={}
	for part:MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		pieces[String(part.name)]=part.mesh
	source.free()
	for key:String in pieces:
		if key.ends_with("Near"):continue
		if not pieces.has(key+"Near"):
			push_error("Incomplete foliage pair: "+label+" / "+key)
			continue
		if alternate:
			_forms[key]=[pieces[key],pieces[key+"Near"]]
		else:
			base_meshes[key]=pieces[key]
			library[key]=pieces[key+"Near"]

func setup(portrait:=false)->void:
	if not library.is_empty():return
	var source:=STUDY.instantiate()
	for item:MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		var key:=String(item.name).trim_suffix("Near")
		if key in SPECIES:library[key]=item.mesh
	source.free()
	meadow.setup(library,province)
	for key:String in SPECIES:
		assert(library.has(key),"Missing near foliage: "+key)
	if DesktopHost.mobile or portrait:return
	for label:String in ["pines79","broadleaf79","bamboo80","marsh80"]:
		_load_pairs(label)
	_load_pairs("crown80",true)

# The original key remains the resource, material, plot and map identity.
# Choose both meshes together, once. No simulation RNG or camera-dependent hash.
func tree_pair(kind:String,seed_value:int)->Array:
	if _forms.is_empty():return []
	var pick:=posmod(hash(Vector2i(seed_value,29381)),100)
	var thicket:=province=="level6"
	var bank:=province in ["level5","wind_exercise",""]
	var dry:=province=="level1" or province=="level4"
	var alt:=""
	# Jiangzhou yards retain the small bamboo clumps. Taller street trees
	# share the full and distant pair from the same trunk and branch layout.
	if province=="level2" and kind=="MapleInk" and _forms.has("FieldElm"):
		return _forms["FieldElm"]
	if province=="level2" and kind=="WillowInk" and _forms.has("ShoreWillow"):
		return _forms["ShoreWillow"]
	match kind:
		"Pine":
			if pick<(51 if dry else 39):alt="WindPine"
		"PineInk":
			if pick<(79 if thicket else 57):alt="OldPine"
		"Maple","MapleInk":
			if pick<(62 if thicket else (49 if bank else 32)):alt="FieldElm"
			elif pick<(59 if dry else 76):alt="BlushMaple"
		"Willow","WillowInk":
			if pick<(61 if bank else 44):alt="ShoreWillow"
	return _forms.get(alt,[])

func register(node:MultiMeshInstance3D,kind:String,transforms:Array,max_reach:=INF,fixed_close:Mesh=null)->void:
	if transforms.is_empty() or (not fixed_close and not library.has(kind)):return
	var cluster:=Cluster.new()
	cluster.kind=kind
	cluster.max_reach=max_reach
	var mobile:=DesktopHost.mobile
	cluster.pine=kind in ["Pine","PineInk"] and not mobile
	cluster.tree=cluster.pine or (kind in TREES and not base_meshes.is_empty())
	# Mobile uses one mesh per batch. Keep the loaded high detail a little
	# longer so a pan reversal cannot keep toggling the whole batch.
	if mobile and kind in TREES:cluster.exit_margin=2.1
	if cluster.tree:Crown.register(node.multimesh,transforms)
	cluster.node=node
	cluster.basic=node.multimesh.mesh
	cluster.detailed=fixed_close if fixed_close else library[kind]
	# Story props have an explicit matching pair, independent of the map mix.
	if not fixed_close and cluster.tree and province!="skirmish":
		var origin:Vector3=transforms[0].origin
		var pair:=tree_pair(kind,hash(Vector2i(roundi(origin.x*16.),roundi(origin.z*16.))))
		if not pair.is_empty():
			cluster.basic=pair[0]
			cluster.detailed=pair[1]
			node.multimesh.mesh=cluster.basic
	# Include both shapes after resolving authored and regional variants.
	# The same bounds are used by the view, each shadow split and the mirror.
	if kind in TREES:Crown.enclose(node,cluster.basic,cluster.detailed,transforms)
	cluster.herb=kind in HERBS
	cluster.tuft=meadow.edges.has(kind)
	cluster.reach=(9.5 if kind in ["Reeds","Bulrush","Lotus"] else 7.6) if cluster.herb else 15.5
	var offset:=Vector3.UP*cluster.detailed.get_aabb().get_center().y
	var lo:=Vector3.INF
	var hi:=-Vector3.INF
	for transform:Transform3D in transforms:
		var center:=transform*offset
		cluster.stems.append(center)
		lo=lo.min(center)
		hi=hi.max(center)
	cluster.lower=lo
	cluster.upper=hi
	highest=maxf(highest,hi.y)
	# Each patch appears once. A camera query spans the radius plus half a patch.
	var center:=(lo+hi)*.5
	var code:=Vector2i(floori(center.x/CELL),floori(center.z/CELL))
	if not buckets.has(code):buckets[code]=[]
	buckets[code].append(cluster)

func reset(level:int)->void:
	for group in active:group.refine(false)
	active.clear()
	# Fading does not require TAA. Keep it available on low PC presets too.
	soften=not base_meshes.is_empty() and RenderingServer.get_current_rendering_method()!="gl_compatibility"
	blend_active=false
	distance_factor=[.70,.93,1.11][clampi(level,0,2)]
	meadow.reset(clampi(level,0,2),distance_factor)
	previous=Vector3.INF

func observe(eye:Vector3)->void:
	if not enabled:
		blend_active=false
		return
	var step_sq:=eye.distance_squared_to(previous)
	# Individual harvest trees query this flag every frame, even on frames
	# which reuse the previous cluster search after the first frame or a cut.
	blend_active=soften and previous.is_finite() and step_sq<42.25
	if step_sq<.164:return
	previous=eye
	if eye.y>highest+SEEK and active.is_empty():return
	var i:=active.size()
	while i>0:
		i-=1
		var cluster:=active[i]
		if cluster.eligible(eye,distance_factor):continue
		cluster.refine(false,blend_active)
		active.remove_at(i)
		switches+=1
	if eye.y>highest+SEEK:return
	# All landscapes use tiles of at most 40 m. A two-cell halo keeps their
	# centres indexed even when the eye is on a tile boundary.
	var column:=floori(eye.x/CELL)
	var row:=floori(eye.z/CELL)
	for z in range(row-2,row+3):
		for x in range(column-2,column+3):
			var key:=Vector2i(x,z)
			if not buckets.has(key):continue
			for cluster:Cluster in buckets[key]:
				if cluster.near_now or not cluster.eligible(eye,distance_factor):continue
				cluster.refine(true,blend_active)
				active.append(cluster)
				switches+=1
