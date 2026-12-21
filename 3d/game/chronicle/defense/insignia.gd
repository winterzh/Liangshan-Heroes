extends MultiMeshInstance3D
## World-space selection. Uses terrain depth, so roofs and feet obscure the mark.
const PAINT=preload("res://chronicle/defense/insignia.gdshader")
const STEPS:=96
# The low two bits of INSTANCE_CUSTOM.z still describe the footprint.
const SOLID:=0.
const HOVER:=4.
const ACTIVE:=8.
const VESSEL:=16.
var stage
var count:=0

# Called only for actors already selected, inspected, or under the cursor.
static func mark_role(u:SagaUnit,desktop:bool)->float:
	if not desktop or u.inspected:return SOLID
	if not u.selected:return HOVER
	return ACTIVE if u.is_active else SOLID

# The screen-space control group number follows this same footprint.
static func mark_shape(u:SagaUnit)->float:
	if u.is_building and not u.is_resource and not u.is_bound_person():return 2.
	return 1. if u.is_hero else 0.

static func mark_radius(u:SagaUnit,half_width:float,shape:float)->float:
	if shape==2.:return maxf(float(u.get_meta("fhalf",1))*2.+1.25,half_width*1.13)
	return maxf(.76,half_width*1.31)

func setup(host)->void:
	stage=host
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var vertices:=PackedVector3Array()
	var mapped:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for i in STEPS+1:
		var t:=float(i)/STEPS
		var radial:=Vector3(cos(TAU*t),0.,sin(TAU*t))
		for edge in 2:
			vertices.append(radial)
			mapped.append(Vector2(t,edge))
		if i==STEPS:break
		var a:=i*2
		indices.append_array(PackedInt32Array([a,a+2,a+1,a+1,a+2,a+3]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=mapped
	arrays[Mesh.ARRAY_INDEX]=indices
	var strip:=ArrayMesh.new()
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var paint:=ShaderMaterial.new()
	paint.shader=PAINT
	preload("res://chronicle/effects/board_ground.gd").bind_surface(paint,stage)
	strip.surface_set_material(0,paint)
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data=true
	multimesh.mesh=strip
	multimesh.custom_aabb=AABB(Vector3(-20,-30,-20),Vector3(stage.battle.map.w*2+40,100,stage.battle.map.h*2+40))
	multimesh.instance_count=16
	multimesh.visible_instance_count=0

func sync()->void:
	var b:SagaBattle=stage.battle
	visible=stage.layer.visible and stage.marks.visible and b.phase not in [SagaBattle.Phase.INTRO,SagaBattle.Phase.END]
	if not visible:return
	var hover=b.overlay.hover_unit
	var viewed=b._inspect_unit
	var desktop:=not b.touch_orders and not b._touch_mode
	count=0
	if multimesh.instance_count<b.selection.size()+2:
		multimesh.instance_count=nearest_po2(b.selection.size()+2)
	for u:SagaUnit in b.selection:
		_put(u,u==hover or b.selection.size()<=4,desktop)
	# Explicit inspection owns the solid red ring even while the cursor is over it.
	if is_instance_valid(hover) and not hover.selected:_put(hover,true,desktop)
	if is_instance_valid(viewed) and not viewed.selected and viewed!=hover:_put(viewed,true,desktop)
	multimesh.visible_instance_count=count

func _put(u:SagaUnit,focus:bool,desktop:bool)->void:
	if not is_instance_valid(u) or not stage.in_sight(u,true):return
	var at:Vector3=stage.eye.display_anchor(u)
	if stage.eye.is_position_behind(at):return
	var shape:=mark_shape(u)
	var radius:=mark_radius(u,stage.dimensions(u).x,shape)
	var tone:=1. if u.is_resource or u.is_captive else (shape if shape==1. else 0.)
	if u.faction==SagaUnit.FACTION_GUAN and not u.is_captive:tone=2.
	var role:=mark_role(u,desktop)
	var pixels:=1.55 if role==ACTIVE else (1.38 if focus or shape>.5 else .98)
	var width:=clampf(pixels/stage.eye.meters_to_pixels(1.,at),.014,minf(.13,radius*.128))
	if u.movement_profile=="water":role+=VESSEL
	multimesh.set_instance_transform(count,Transform3D(Basis.IDENTITY,at))
	multimesh.set_instance_custom_data(count,Color(radius,width,shape+role,tone))
	count+=1
