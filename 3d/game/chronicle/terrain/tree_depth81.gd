extends RefCounted
## Only static stands use this path. Never hide a stand or change its shadow,
## its distances, or its instance buffer. In an opaque patch Godot can reject
## hidden fragments during depth testing instead of running a discard shader.
const Crown=preload("res://scripts/crown77.gd")
const Canopy=preload("res://scripts/canopy.gd")
const Landscape=preload("res://scripts/landscape.gd")
const Sight=preload("res://chronicle/terrain/sightlines.gd")
const SOLID=preload("res://shaders/leaf_solid81.gdshader")
const PARAMETERS:=[&"bark",&"rock",&"periderm",&"fog_map",&"sight",&"softness",&"survey_woods",&"region",&"snow",&"wind",&"rain",&"air_time"]
const EPS:=1.45

class Stand:
	var batch:MultiMeshInstance3D
	var normal:ShaderMaterial
	var solid:ShaderMaterial
	var center:Vector3
	var radius:float

var stands:Array[Stand]=[]
var _view:Transform3D
var _matrix:Projection
var _screen:=Vector2.ZERO
var _age:=-1
var _masked:=false
var _travel_sq:=0.0
var _clearance:=.0
var _transitions:=-1
var opaque:=0
var swaps:=0
var enabled:=true

func install(geo:Landscape)->void:
	var pairs:Dictionary[ShaderMaterial,ShaderMaterial]={}
	for row in geo.canopy.buckets.values():
		for tree:Canopy.Cluster in row:
			if not tree.tree or tree.kind not in Canopy.TREES:continue
			var item:=tree.node
			var src:=item.material_override as ShaderMaterial
			if not src or src.shader!=Landscape.LEAVES or not item.custom_aabb.has_volume():continue
			if src.get_shader_parameter("shore_limit80") or src.get_shader_parameter("lilypad"):continue
			if not pairs.has(src):
				var opaque_leaf:=ShaderMaterial.new()
				opaque_leaf.shader=SOLID
				for key:StringName in PARAMETERS:
					var val:Variant=src.get_shader_parameter(key)
					if val!=null:opaque_leaf.set_shader_parameter(key,val)
				# The normal weather path owns both materials, also on pause.
				geo.materials["FarCrown81_"+str(pairs.size())]=opaque_leaf
				pairs[src]=opaque_leaf
			var plot:=Stand.new()
			plot.batch=item
			plot.normal=src
			plot.solid=pairs[src]
			# Crown.enclose holds both meshes and all poses. Leave room for
			# maximum wind, ground clearance and parked harvest roots.
			var box:=item.global_transform*item.custom_aabb
			plot.center=box.get_center()
			plot.radius=box.size.length()*.5+maxf(EPS,item.extra_cull_margin)+2.16
			item.set_meta(Crown.CUTOUT,src)
			stands.append(plot)

# A pair of marks in opposite corners should not turn all the trees
# between them into cutouts. Keep a broad cone for the common fast reject,
# then at most eight smaller ones, each containing complete stamps.
# The cells only choose a bucket. Nothing is clipped at the cell boundary.
var _cones:=PackedVector4Array()
var _lengths:=PackedVector4Array()

func _add_cone(view:Camera3D,screen:Vector2,mask:Sight,bounds:Rect2)->void:
	# Filter footprint, TAA jitter, fractional texel centres and snapping.
	var padding:=Vector2.ONE*2.5+mask.scale_screen*4.
	var lo:=((bounds.position-padding)/mask.scale_screen).max(Vector2.ZERO)
	var hi:=((bounds.end+padding)/mask.scale_screen).min(screen)
	var corner:=view.project_local_ray_normal(lo)
	var end:=view.project_local_ray_normal(hi)
	var s:=Vector4(corner.x,corner.y,end.x,end.y)/Vector4(-corner.z,-corner.z,-end.z,-end.z)
	_cones.append(s)
	_lengths.append(Vector4(sqrt(1.+s.x*s.x),sqrt(1.+s.y*s.y),sqrt(1.+s.z*s.z),sqrt(1.+s.w*s.w)))

func _bounds(view:Camera3D,screen:Vector2,mask:Sight)->void:
	_cones.clear()
	_lengths.clear()
	var buckets:Array[Rect2]=[]
	buckets.resize(8)
	var scale:=Vector2(4.,2.)/(screen*mask.scale_screen)
	var total:=Rect2()
	for stamp:Vector4 in mask.current:
		var mid:=Vector2(stamp.x,stamp.y)
		var size:=Vector2(stamp.z,stamp.z*1.682)
		var part:=Rect2(mid-size,2.*size)
		total=part if not total.has_area() else total.merge(part)
		var cell:=mid*scale
		var slot:=clampi(int(cell.x),0,3)+4*clampi(int(cell.y),0,1)
		buckets[slot]=part if not buckets[slot].has_area() else buckets[slot].merge(part)
	_add_cone(view,screen,mask,total)
	if total.get_area()<.10*float(mask.width*Sight.HEIGHT):return
	var area:=.0
	for part in buckets:area+=part.get_area()
	if area>=total.get_area()*.81:return
	for part in buckets:
		if part.has_area():_add_cone(view,screen,mask,part)

func update(camera:Camera3D,mask:Sight)->void:
	if stands.is_empty():return
	var tr:=camera.get_camera_transform()
	var matrix:=camera.get_camera_projection()
	var screen:=camera.get_viewport().get_visible_rect().size
	if not enabled or camera.projection!=Camera3D.PROJECTION_PERSPECTIVE or screen.x<64. or screen.y<64.:
		restore()
		return
	var live:=mask.active and not mask.current.is_empty()
	# Broad phase covers the largest low-angle leaf cone, with a small
	# guard before reaching the original high camera. The shader itself
	# tapers continuously, including when there are no units selected.
	var radius:=5.61 if absf(tr.basis.z.y)<.514 else 3.21
	if _transitions==Crown.transition_stamp and _masked==live and radius==_clearance:
		if _view==tr and _matrix==matrix and _screen==screen and (not live or _age==mask.rendered):return
		# With no actor mask only the eye-to-crown distance matters. Measure
		# travel from the last full classification, never from the last frame.
		# Rotation, zoom and lateral tracking can share a decision until at
		# least one stand can physically cross the same lens threshold.
		if not live and tr.origin.distance_squared_to(_view.origin)<_travel_sq:return
	_clearance=radius
	_view=tr
	_matrix=matrix
	_screen=screen
	_age=mask.rendered
	_masked=live
	_transitions=Crown.transition_stamp
	opaque=0
	var inverse:=tr.basis.transposed()
	var room:=INF
	if live:_bounds(camera,screen,mask)
	var sides:=_cones[0] if live else Vector4.ZERO
	var length:=_lengths[0] if live else Vector4.ZERO
	for stand in stands:
		var node:=stand.batch
		var delta:=stand.center-tr.origin
		var r:=stand.radius
		var distance_sq:=delta.length_squared()
		var clear:=distance_sq>(radius+r)*(radius+r)
		if not live:room=minf(room,absf(sqrt(distance_sq)-(radius+r)))
		if clear and live:
			var p:=inverse*delta
			var z:=-p.z
			clear=z< -r or p.x<sides.x*z-r*length.x or p.x>sides.z*z+r*length.z or p.y>sides.y*z+r*length.y or p.y<sides.w*z-r*length.w
			if not clear and _cones.size()>1:
				clear=true
				for i in range(1,_cones.size()):
					var s:=_cones[i]
					var h:=_lengths[i]
					if p.x<s.x*z-r*h.x or p.x>s.z*z+r*h.z or p.y>s.y*z+r*h.y or p.y<s.w*z-r*h.w:continue
					clear=false
					break
		var material:=stand.solid if clear else stand.normal
		if node.has_meta(Crown.LINK):
			node.get_meta(Crown.LINK).settled_material=material
			continue
		if clear:opaque+=1
		if node.material_override!=material:
			node.material_override=material
			swaps+=1
	# Leave a centimetre for floating point drift at the lens boundary.
	var travel:=maxf(.0,room-.01) if not live else .0
	_travel_sq=travel*travel

func restore()->void:
	for stand in stands:
		if stand.batch.has_meta(Crown.LINK):
			stand.batch.get_meta(Crown.LINK).settled_material=stand.normal
		if stand.batch.material_override==stand.solid:stand.batch.material_override=stand.normal
	opaque=0
	_transitions=-1
	_travel_sq=.0
