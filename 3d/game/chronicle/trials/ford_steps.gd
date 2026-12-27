extends "res://effects/climate/steps85.gd"
## 复用战役落脚、蹄骨、破浪和抛物水珠。浅渠只有一层水面，桥、石砌沿和机关始终干燥。
var _ground
var _corner:=Vector2.ZERO
var _area:=Rect2i()
var _density:=5.

func prepare(stage,terrain)->void:
	_ground=terrain
	_corner=Vector2(terrain.position.x,terrain.position.z)
	_area=Rect2i(0,0,terrain.WIDTH,terrain.HEIGHT)
	_density=float(terrain.DENSITY)
	_surface=ShaderMaterial.new()
	_surface.shader=SPRAY
	_surface.render_priority=1
	var corner:Vector2=_corner+terrain.MAP_ORIGIN
	_surface.set_shader_parameter("sight",terrain._shades.Shallow.get_shader_parameter("field"))
	_surface.set_shader_parameter("channel_uv",Vector4(corner.x,corner.y,_density/terrain.WIDTH,_density/terrain.HEIGHT))
	_surface.set_shader_parameter("channel_y",terrain.SHALLOWS_Y)
	_surface.set_shader_parameter("lake_present",false)
	_surface.set_shader_parameter("air",Vector4(0.,.35 if terrain._theme==1 else .0,1.,.0))
	_sheet=MultiMesh.new()
	_sheet.transform_format=MultiMesh.TRANSFORM_3D
	_sheet.use_custom_data=true
	_sheet.mesh=_mesh()
	_sheet.instance_count=CAP
	_sheet.visible_instance_count=0
	var edge:=corner-Vector2.ONE
	_sheet.custom_aabb=AABB(Vector3(edge.x,-.5,edge.y),Vector3(terrain.WIDTH/_density+2.,2.,terrain.HEIGHT/_density+2.))
	_pool=MultiMeshInstance3D.new()
	_pool.name="SoleSpray"
	_pool.multimesh=_sheet
	_pool.material_override=_surface
	_pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(_pool)

func begin(s,dt:float)->void:
	active=dt>.0
	if not active:return
	_frame+=1
	_eye=s.eye.global_position
	_time=s.clock
	_advance_traces()

func _sample(id:int,rig:Skeleton3D,position:Vector3,speed:float,heading:float,mount_kind:bool)->void:
	# 先查两米网格，再取近水兵马的真实足底，不按走速定时画圈。
	var p:=Vector2(position.x,position.z)-_corner
	if not _ground._shoals.has(Vector2i((p*.5).floor())):return
	super._sample(id,rig,position,speed,heading,mount_kind)

func depth(at:Vector2)->float:
	var q:=at-_corner
	var uv:=Vector2i(((q-_ground.MAP_ORIGIN)*_density).floor())
	if not _area.has_point(uv) or not _ground._clear_of_iron(q,.052):return .0
	var bed:Color=_ground.shallows.get_pixelv(uv)
	return smoothstep(.578,.832,bed.b)*(1.-smoothstep(.17,.37,bed.g))

func _stamp(p:Vector3,heading:float,speed:float,horse:bool,salt:int)->void:
	var wet:=depth(Vector2(p.x,p.z))
	if wet<.06:return
	_place_trace(p,heading,speed,horse,salt,2,wet)
