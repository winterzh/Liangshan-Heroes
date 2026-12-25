extends OccluderInstance3D
## The CPU tests only the main, above-ground view. The lake looks upwards
## through the bed and must never inherit this viewport's occlusion buffer.
## A small recess leaves a safety margin on the crest of each hill.
const RECESS:=.16
const Basin=preload("res://chronicle/defense/lake_view.gd")
var basin:Basin
var view:Viewport
var enabled:=true
var owned:=false
var allowed:=false

func install(earth:MeshInstance3D,model:ArrayOccluder3D,eye:Camera3D,bed:Basin)->void:
	basin=bed
	occluder=model
	position.y=-RECESS
	earth.add_child(self)
	view=eye.get_viewport()
	owned=not view.use_occlusion_culling
	observe(eye)

func observe(eye:Camera3D)->void:
	if not owned:return
	# Overhead views save very few submissions. Avoid allocating and
	# retiring a ray buffer repeatedly as a zoom reverses near the boundary.
	var tr:=eye.get_camera_transform()
	var slope:=tr.basis.z.y
	var useful:=(slope<(.56 if allowed else .46) and tr.origin.y<(22. if allowed else 18.))
	# Near-plane clipping can reveal ground behind a hill when the eye
	# intersects it. Only activate inside the measured grid, with the
	# complete jittered near plane above its highest touching vertex.
	var terrain:=basin._horizon
	allowed=enabled and useful and terrain!=null and terrain.bound and eye.projection==Camera3D.PROJECTION_PERSPECTIVE and eye.near<=.2
	if allowed:
		var lens:=eye.get_camera_projection()
		allowed=lens.x.x>=.74 and lens.y.y>=.74 and lens.z.x==.0 and lens.z.y==.0 and terrain.above_land(tr.origin)
	if view.use_occlusion_culling!=allowed:view.use_occlusion_culling=allowed

func _exit_tree()->void:
	if owned and is_instance_valid(view):view.use_occlusion_culling=false
	owned=false
	view=null

# Terrain originally occupied one draw in every shadow cascade. Preserve its
# authored diagonals, full-precision positions and vertex normal (used by
# soil.gdshader to compute the sun bias). Colour and the lake keep one grid.
static func split_shadows(earth:MeshInstance3D,pos:PackedVector3Array,normals:PackedVector3Array,width:int,rows:int)->void:
	const SPAN:=36
	var cache:Dictionary[Vector2i,PackedInt32Array]={}
	var pieces:Array[MeshInstance3D]=[]
	for z in range(0,rows-1,SPAN):
		for x in range(0,width-1,SPAN):
			var dx:=mini(width-x,SPAN+1)
			var dz:=mini(rows-z,SPAN+1)
			var shape:=Vector2i(dx,dz)
			if not cache.has(shape):
				var indices:=PackedInt32Array()
				indices.resize(6*(dx-1)*(dz-1))
				var offset:=0
				for row in dz-1:
					for col in dx-1:
						var n:=row*dx+col
						indices[offset]=n
						indices[offset+1]=n+1
						indices[offset+2]=n+dx
						indices[offset+3]=n+1
						indices[offset+4]=n+dx+1
						indices[offset+5]=n+dx
						offset+=6
				cache[shape]=indices
			var points:=PackedVector3Array()
			var slopes:=PackedVector3Array()
			for row in dz:
				var start:=(row+z)*width+x
				points.append_array(pos.slice(start,start+dx))
				slopes.append_array(normals.slice(start,start+dx))
			var arrays:=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=points
			arrays[Mesh.ARRAY_NORMAL]=slopes
			arrays[Mesh.ARRAY_INDEX]=cache[shape]
			var model:=ArrayMesh.new()
			model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var patch:=MeshInstance3D.new()
			patch.mesh=model
			patch.layers=earth.layers
			patch.material_override=earth.material_override
			patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			patch.extra_cull_margin=.30 # Sun displacement never exceeds .24 m.
			pieces.append(patch)
	if not pieces.is_empty():
		earth.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for patch in pieces:earth.add_child(patch)
