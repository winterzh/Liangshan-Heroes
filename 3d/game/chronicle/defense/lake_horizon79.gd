extends RefCounted
## Static perspective only. No guessed terrain, depth probes, or sampled
## viewing rays. The regular central grid is the only possible occluder.
## The wet targets include the entire irregular outer skirt.
const Soil=preload("res://chronicle/terrain/soil_chart87.gd")
const ALL:=Rect2(0.,0.,1.,1.)
const CROSSINGS:=[.66,.82,.49,.37,.912,.246,.741,.552,.314,.873,.16,.962]
const CLEAR:=.052
const BUDGET_US:=230
const EDGE_TOL:=.017
const MAX_RESIDUAL:=24
class Span:
	var lo:=Vector2.ONE
	var hi:=Vector2.ZERO
	var jobs:=PackedInt32Array()
	var rects:=PackedVector4Array()
	func clear()->void:
		lo=Vector2.ONE
		hi=Vector2.ZERO
		jobs.clear()
		rects.clear()
var bound:=false
var ready:=false
var tested:=0
var rejected:=0
var _ground:MeshInstance3D
var _water:MeshInstance3D
var _mesh:ArrayMesh
var _plane:PlaneMesh
var _earth:ShaderMaterial
var _surface:ShaderMaterial
var _ground_shader:Shader
var _lake_shader:Shader
var _lake_pose:=Transform3D()
var _lake_size:=Vector2.ZERO
var _vertices:=PackedVector3Array()
var _width:=0
var _rows:=0
var _extent:=Vector2i.ZERO
var _offset:=0
var _crest:=.22
var _started:=false
var _eye:=Vector3.ZERO
var _clip:=Projection()
var _jobs:=PackedInt32Array()
var _cursor:=0
var _sides:Array[Span]=[Span.new(),Span.new()]
var _refine:=-1
var _witness:=-1
var _guard:=.04
var _lo:=Vector2.ONE
var _hi:=Vector2.ZERO
var _answer:=ALL

func prepare(vertices:PackedVector3Array,width:int,rows:int,chart:Vector2i,crest:float)->void:
	_vertices=vertices
	_width=width
	_rows=rows
	_extent=chart*2
	_crest=crest
	_offset=((width-_extent.x-1)>>1)+width*((rows-_extent.y-1)>>1)

func reset()->void:
	_started=false
	ready=false
	_answer=ALL
	_cursor=0
	for side in _sides:side.clear()
	_refine=-1
	_witness=-1
	tested=0
	rejected=0
	_lo=Vector2.ONE
	_hi=Vector2.ZERO

func _intact()->bool:
	# The triangle footprint must be identical to Landform.mesh(). Check
	# once at attachment, including winding and the direction of each split.
	if _width<3 or _rows<3 or _vertices.size()!=_width*_rows:return false
	if _width<=_extent.x or _rows<=_extent.y or _crest<.22:return false
	if _mesh.get_surface_count()!=1 or _mesh.surface_get_primitive_type(0)!=Mesh.PRIMITIVE_TRIANGLES:return false
	var arrays:=_mesh.surface_get_arrays(0)
	if arrays[Mesh.ARRAY_VERTEX]!=_vertices:return false
	if not arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:return false
	var triangles:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	if triangles.size()!=6*(_width-1)*(_rows-1):return false
	var j:=0
	for z in _rows:
		for x in _width:
			var i:=x+z*_width
			var p:=_vertices[i]
			if not p.is_finite() or p.x!=_vertices[x].x or p.z!=_vertices[z*_width].z:return false
			if (x>0 and _vertices[i-1].x>=p.x) or (z>0 and _vertices[i-_width].z>=p.z):return false
			if x==_width-1 or z==_rows-1:continue
			if triangles[j]!=i or triangles[j+1]!=i+1 or triangles[j+2]!=i+_width:return false
			if triangles[j+3]!=i+1 or triangles[j+4]!=i+1+_width or triangles[j+5]!=i+_width:return false
			j+=6
	for x in _extent.x+1:
		if _vertices[_offset+x].x!=float(x):return false
	for z in _extent.y+1:
		if _vertices[_offset+_width*z].z!=float(z):return false
	# Even off-map water must have an entry in the original wet bounds.
	var low:=_vertices[0]
	var high:=_vertices[-1]
	var origin:=Vector2(_lake_pose.origin.x,_lake_pose.origin.z)
	return Rect2(low.x,low.z,high.x-low.x,high.z-low.z).grow(-.2).encloses(Rect2(origin-_lake_size*.5,_lake_size))

func bind(ground:MeshInstance3D,water:MeshInstance3D)->bool:
	reset()
	bound=false
	if not is_instance_valid(ground) or not is_instance_valid(water):return false
	_ground=ground
	_water=water
	_mesh=ground.mesh as ArrayMesh
	_plane=water.mesh as PlaneMesh
	if not _mesh or not _plane:return false
	_earth=ground.material_override as ShaderMaterial
	_surface=_plane.material as ShaderMaterial
	if not _earth or not _surface:return false
	_ground_shader=_earth.shader
	_lake_shader=_surface.shader
	if not _ground_shader or _ground_shader.resource_path not in Soil.FULL_GROUND:return false
	if not _lake_shader or _lake_shader.resource_path!="res://shaders/estuary.gdshader":return false
	if not _surface.get_shader_parameter("canyon_lake"):return false
	_lake_pose=water.global_transform
	_lake_size=_plane.size
	if _lake_pose.origin.y!=0. or _lake_pose.basis!=Basis.IDENTITY:return false
	if _plane.orientation!=PlaneMesh.FACE_Y or _plane.center_offset!=Vector3.ZERO:return false
	if not _intact():return false
	if not _mesh.changed.is_connected(_invalidate):_mesh.changed.connect(_invalidate)
	if not _plane.changed.is_connected(_invalidate):_plane.changed.connect(_invalidate)
	if not _ground_shader.changed.is_connected(_invalidate):_ground_shader.changed.connect(_invalidate)
	if not _lake_shader.changed.is_connected(_invalidate):_lake_shader.changed.connect(_invalidate)
	bound=true
	return true

func _invalidate()->void:
	# Keep the wrapper active to restore the original cached coverage.
	reset()
	_vertices.clear()

func _applicable(camera:Camera3D)->bool:
	if _vertices.is_empty() or not is_instance_valid(_ground) or not is_instance_valid(_water):return false
	if camera.projection!=Camera3D.PROJECTION_PERSPECTIVE or camera.near>.17:return false
	if camera.is_physics_interpolated_and_enabled():return false
	if not _ground.is_visible_in_tree() or _ground.global_transform!=Transform3D.IDENTITY:return false
	if _ground.mesh!=_mesh or _ground.material_override!=_earth or _earth.shader!=_ground_shader:return false
	if _ground.transparency>0. or _ground.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:return false
	if _ground.visibility_range_begin>0. or _ground.visibility_range_end>0. or not _ground.visibility_parent.is_empty():return false
	if (_ground.layers&camera.cull_mask)==0 or _ground.get_world_3d()!=camera.get_world_3d():return false
	if _water.mesh!=_plane or _water.global_transform!=_lake_pose or _water.material_override:return false
	if _plane.material!=_surface or _surface.shader!=_lake_shader or _plane.size!=_lake_size:return false
	var viewport:=camera.get_viewport()
	var pixels:=viewport.get_visible_rect().size.min(Vector2(camera.get_window().size))*minf(1.,viewport.scaling_3d_scale)
	if viewport.use_xr or minf(pixels.x,pixels.y)<240.:return false
	var margin:=6./pixels.x
	if _started and margin>_guard:reset()
	if not _started:_guard=margin
	return true

func _clear_near(eye:Vector3)->bool:
	return eye.y<=15. and above_land(eye)

func above_land(eye:Vector3)->bool:
	# The projection guards below put every jittered near-plane point
	# within 0.5 m of the eye. Prove this entire cube is above the ground.
	if not eye.is_finite() or eye.y<1.:return false
	var low:=Vector2i(floori(eye.x-.5),floori(eye.z-.5))
	var high:=Vector2i(ceili(eye.x+.5),ceili(eye.z+.5))
	if low.x<0 or low.y<0 or high.x>_extent.x or high.y>_extent.y:return false
	for z in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			if _vertices[_offset+x+z*_width].y>=eye.y-.5-CLEAR:return false
	return true

func blocked(eye:Vector3,center:Vector3,radius:Vector3)->bool:
	# Pick an integer grid line between the camera and the complete box.
	# The line represents a continuous wall ONLY up to its lowest vertex
	# within the projected span. A single low vertex defeats this test.
	var across:=absf(center.x-eye.x)>absf(center.z-eye.z)
	var origin:=eye.x if across else eye.z
	var lateral:=eye.z if across else eye.x
	var delta:=(center.x if across else center.z)-origin
	var spread:=(radius.x if across else radius.z)+CLEAR
	var first:=absf(delta)-spread
	var last:=absf(delta)+spread
	if first<1.5 or eye.y<=_crest:return false
	var middle:=(center.z if across else center.x)-lateral
	var extent:=(radius.z if across else radius.x)+CLEAR
	# Extremal angular slopes over the complete XZ rectangle, with
	# denominator always positive. Use the farthest crest for elevation.
	var left:=(middle-extent)/(first if middle<extent else last)
	var right:=(middle+extent)/(first if middle> -extent else last)
	var limit:=_extent.x if across else _extent.y
	var end:=_extent.y if across else _extent.x
	var stride:=_width if across else 1
	var forward:=1 if across else _width
	var run:=signf(delta)*first
	var gradient:=(_crest-eye.y)/last
	for fraction:float in CROSSINGS:
		var line:=roundi(origin+fraction*run)
		var d:=absf(float(line)-origin)
		if line<0 or line>limit or d<.63 or d>=first-.08:continue
		var begin:=floori(lateral+d*left-CLEAR)
		var finish:=ceili(lateral+d*right+CLEAR)
		if begin<0 or finish>end:continue
		var highest:=eye.y+gradient*d+CLEAR
		var j:=_offset+forward*line+stride*begin
		var stop:=j+stride*(finish-begin)
		while j<=stop and _vertices[j].y>highest:j+=stride
		if j>stop:return true
	return false

func _section(origin:float,lateral:float,direction:float,first:float,left:float,right:float,top:float,across:bool)->bool:
	# At an integer X or Z the actual triangles share an edge. The extrema
	# over a subinterval are at its two endpoints or an interior vertex.
	var limit:=_extent.x if across else _extent.y
	var end:=_extent.y if across else _extent.x
	var stride:=_width if across else 1
	var forward:=1 if across else _width
	var target:=origin+first*direction
	var begin:=maxi(0,ceili(minf(origin,target)))
	var finish:=mini(limit,floori(maxf(origin,target)))
	# Adjacent sectors often share a ridge. Try it before scanning the rest.
	for k in range(begin-1,finish+1):
		var line:=_witness if k<begin else k
		if line<begin or line>finish:continue
		var d:=(line-origin)*direction
		if d<.63 or d>=first-.08:continue
		var lo:=lateral+d*left-EDGE_TOL
		var hi:=lateral+d*right+EDGE_TOL
		var a:=floori(lo)
		var b:=ceili(hi)
		if a<0 or b>end or a>=b:continue
		var threshold:=_eye.y+top*d+.02
		var j:=_offset+forward*line+stride*a
		var stop:=j+stride*(b-a)
		if lerpf(_vertices[j].y,_vertices[j+stride].y,lo-a)<=threshold:continue
		if lerpf(_vertices[stop].y,_vertices[stop-stride].y,b-hi)<=threshold:continue
		j+=stride
		while j<stop and _vertices[j].y>threshold:j+=stride
		if j>=stop:
			_witness=line
			return true
	return false

func _border_hidden(point:Vector3,box:Vector3,across:bool)->bool:
	# Express every candidate ray in slopes (u,v) relative to the dominant
	# horizontal axis. Intersect with both side planes, expanded by THREE
	# native pixels. The minimum plane expression over a vertical interval
	# gives an OUTER bound on u. Keep the interval's highest v throughout.
	var origin:=_eye.x if across else _eye.z
	var lateral:=_eye.z if across else _eye.x
	var delta:=(point.x if across else point.z)-origin
	var spread:=(box.x if across else box.z)+EDGE_TOL
	var first:=absf(delta)-spread
	if first<1.5:return false
	var last:=absf(delta)+spread
	var direction:=signf(delta)
	var middle:=(point.z if across else point.x)-lateral
	var extent:=(box.z if across else box.x)+EDGE_TOL
	var u0:=(middle-extent)/(first if middle<extent else last)
	var u1:=(middle+extent)/(first if middle> -extent else last)
	var v0:=(-_crest-_eye.y)/first
	var v1:=(_crest-_eye.y)/last
	var along:=(_clip.x if across else _clip.z)*direction
	var side:=_clip.z if across else _clip.x
	for band in 4:
		var left:=u0
		var right:=u1
		var bottom:=lerpf(v0,v1,float(band)*.25)
		var top:=lerpf(v0,v1,float(band+1)*.25)
		for sign_x:float in [-1.,1.]:
			var a:=sign_x*side.x-(1.+_guard)*side.w
			if absf(a)<.0001:continue
			var b:=sign_x*_clip.y.x-(1.+_guard)*_clip.y.w
			var c:=sign_x*along.x-(1.+_guard)*along.w
			var intercept:=(.00001-c-minf(bottom*b,top*b))/a
			if a>.0:right=minf(right,intercept)
			else:left=maxf(left,intercept)
		if left<=right and not _section(origin,lateral,direction,first,left,right,top,across):
			return false
	return true

func _safe_sheet(camera:Camera3D,pose:Transform3D,wind:float,rain:float)->bool:
	# No dependence on the current direction of a gust, the fog texture,
	# a building, a ship or a tree. The highest possible crest at scale 1
	# is .021 + .116 + .03 m. Reject a different displacement contract.
	if not (wind>=.0 and wind<=1. and rain>=.0 and rain<=1.):return false
	if not _surface.get_shader_parameter("canyon_lake") or _surface.get_shader_parameter("wave_scale")!=1.:return false
	# Region changes the uniforms after sync. Also check the current sheet
	# for frames in which only the surface clock is advanced.
	var gust:Variant=_surface.get_shader_parameter("wind")
	var storm:Variant=_surface.get_shader_parameter("rain")
	if not (gust is float and gust>=.0 and gust<=1. and storm is float and storm>=.0 and storm<=1.):return false
	if _ground.custom_aabb!=AABB() or _ground.material_overlay or _water.material_overlay:return false
	if _ground.get_surface_override_material(0) or _water.get_surface_override_material(0):return false
	if _water.get_world_3d()!=_ground.get_world_3d():return false
	var view:=camera.get_viewport()
	if view.get_camera_3d()!=camera or view.debug_draw!=Viewport.DEBUG_DRAW_DISABLED:return false
	if not pose.is_finite() or not pose.basis.is_equal_approx(pose.basis.orthonormalized()):return false
	if camera.near<.025 or camera.fov<20. or camera.fov>75. or absf(pose.basis.z.y)>.97:return false
	return true

# For a moving battle camera we can only suppress the entire reflection
# when every possible point of the displaced water sheet is off screen.
# This does not need the low-camera horizon search or a cached result.
# All campaign ground variants share the same opaque vertex program.
func outside93(camera:Camera3D,pose:Transform3D,projection:Projection,groups:Array,
		centers:PackedVector3Array,radii:PackedVector3Array,wind:float,rain:float)->bool:
	if not _applicable(camera) or not _safe_sheet(camera,pose,wind,rain):return false
	if not (projection.x.is_finite() and projection.y.is_finite() and projection.z.is_finite() and projection.w.is_finite()):return false
	if projection.x.x<.74 or projection.y.y<.74 or projection.z.w!= -1.:return false
	if projection.z.x!=.0 or projection.z.y!=.0 or projection.w.w!=.0:return false
	if not above_land(pose.origin):return false
	var clip:=projection*Projection(pose.affine_inverse())
	var x:=clip.x.abs()
	var y:=clip.y.abs()
	var z:=clip.z.abs()
	for group in groups:
		var point:Vector3=group.center
		var box:Vector3=group.extent
		var center:=clip*Vector4(point.x,point.y,point.z,1.)
		var half:=x*box.x+y*box.y+z*box.z
		# Homogeneous bounds also cover blocks cut by the near plane.
		# Retain 4% overscan in both axes for jitter and bilinear taps.
		var reach:=(center.w+half.w)*1.04+.04
		if absf(center.x)-half.x>reach or absf(center.y)-half.y>reach:continue
		for i in group.members:
			point=centers[i]
			box=radii[i]
			center=clip*Vector4(point.x,point.y,point.z,1.)
			half=x*box.x+y*box.y+z*box.z
			reach=(center.w+half.w)*1.04+.04
			if absf(center.x)-half.x<=reach and absf(center.y)-half.y<=reach:return false
	return true


func _begin(pose:Transform3D,projection:Projection,groups:Array,dry_only:=false)->void:
	_started=true
	ready=true
	# Only the game's symmetric perspective. |NDC| <= 1.04 below gives
	# more than four pixels of guard even on the smallest supported frame.
	if dry_only and not (projection.x.is_finite() and projection.y.is_finite() and projection.z.is_finite() and projection.w.is_finite()):return
	if projection.x.x<.74 or projection.y.y<.74 or projection.z.w!= -1.:return
	if projection.z.x!=0. or projection.z.y!=0. or projection.w.w!=0.:return
	if not _clear_near(pose.origin):return
	_eye=pose.origin
	_clip=projection*Projection(pose.affine_inverse())
	_jobs.clear()
	for group in groups:
		var box:Vector3=group.extent
		var point:Vector3=group.center
		var center:=_clip*Vector4(point.x,point.y,point.z,1.)
		var half:=_clip.x.abs()*box.x+_clip.y.abs()*box.y+_clip.z.abs()*box.z
		var reach:=(center.w+half.w)*1.04+.04
		if absf(center.x)-half.x>reach or absf(center.y)-half.y>reach:continue
		_jobs.append_array(group.members)
	ready=_jobs.is_empty()
	if dry_only and ready:_answer=Rect2()

func check(camera:Camera3D,pose:Transform3D,projection:Projection,groups:Array,centers:PackedVector3Array,radii:PackedVector3Array,base:Rect2,dry_only:=false,wind:=.0,rain:=.0)->Rect2:
	if (not dry_only and base.get_area()>.7) or pose.origin.y>15.:
		ready=true
		return ALL
	if not _applicable(camera) or (dry_only and not _safe_sheet(camera,pose,wind,rain)):
		reset()
		return ALL
	if not _started:
		_begin(pose,projection,groups,dry_only)
		return ALL
	if ready:return _answer
	# Keep the full pass until all sectors are proven or retained. Never
	# expose a partially built crop, even during a camera interruption.
	var deadline:=Time.get_ticks_usec()+BUDGET_US
	while _refine<0 and _cursor<_jobs.size():
		var i:=_jobs[_cursor]
		_cursor+=1
		var box:=radii[i]
		var point:=centers[i]
		var center:=_clip*Vector4(point.x,.0,point.z,1.)
		var half:=_clip.x.abs()*box.x+_clip.y.abs()*box.y+_clip.z.abs()*box.z
		var reach:=(center.w+half.w)*1.04+.04
		if absf(center.x)-half.x<=reach and absf(center.y)-half.y<=reach:
			tested+=1
			if center.w-half.w<.51:
				ready=true
				return ALL
			# Classify by centre, never split the geometry. A wide lake on
			# one side must not prevent us proving a few slivers on the other.
			var ndc:=Vector2(center.x,-center.y)/center.w
			var size:=(Vector2(half.x,half.y)+ndc.abs()*half.w)/(center.w-half.w)
			var low:=(ndc-size)*.5+Vector2(.5,.5)
			var high:=(ndc+size)*.5+Vector2(.5,.5)
			var side:=_sides[int(ndc.x>.0)]
			if side.jobs.size()<=MAX_RESIDUAL or low.x<side.lo.x or low.y<side.lo.y or high.x>side.hi.x or high.y>side.hi.y:
				if blocked(_eye,point,box):
					rejected+=1
				else:
					if side.jobs.size()<=MAX_RESIDUAL:
						side.jobs.append(i)
						side.rects.append(Vector4(low.x,low.y,high.x,high.y))
					if dry_only and side.jobs.size()>MAX_RESIDUAL:
						# One unresolved sector is enough to keep the full pass.
						ready=true
						return ALL
					side.lo=side.lo.min(low)
					side.hi=side.hi.max(high)
		if _cursor%8==0 and Time.get_ticks_usec()>=deadline:return ALL
	if _refine<0:_refine=0
	while _refine<_sides.size():
		var span:=_sides[_refine]
		if span.jobs.size()>MAX_RESIDUAL:
			_lo=_lo.min(span.lo)
			_hi=_hi.max(span.hi)
		else:
			while not span.jobs.is_empty():
				var j:=span.jobs.size()-1
				var index:=span.jobs[j]
				span.jobs.resize(j)
				var at:=centers[index]
				var half:=radii[index]
				var across:=absf(at.x-_eye.x)>absf(at.z-_eye.z)
				if _border_hidden(at,half,across) or _border_hidden(at,half,not across):
					rejected+=1
				else:
					if dry_only:
						ready=true
						return ALL
					var rect:=span.rects[j]
					_lo=_lo.min(Vector2(rect.x,rect.y))
					_hi=_hi.max(Vector2(rect.z,rect.w))
				if Time.get_ticks_usec()>=deadline:return ALL
		_refine+=1
	ready=true
	# Group and member boxes were rejected against the expanded frustum,
	# including the near shore, the irregular skirt and both wave extremes.
	# Only the dedicated dry test can conclude from an empty intersection.
	if (dry_only or tested>0) and tested==rejected:
		_answer=Rect2()
	elif rejected>0:
		var crop:=Rect2(_lo,_hi-_lo).grow(.006).intersection(ALL)
		if crop.has_area():_answer=crop
	return _answer
