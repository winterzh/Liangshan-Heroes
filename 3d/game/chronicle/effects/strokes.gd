extends MeshInstance3D
## Shared ribbon topology. UV2 chooses the stroke; shader placement stays in world metres.
const Wash=preload("res://chronicle/effects/strokes.gdshader")
enum {PREPARE,THRUST,STAND,SPARK,DUEL,STACK,SWELL,EMPOWER,CONTACT}
var kind:=0
var t:=.0
var life:=.0
var mat:ShaderMaterial
var host
var follow
var unit_id:=-1
var serial:=-1
var strength:=1.
var lamp:OmniLight3D
var lift:=.0

static func strips()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band in 11:
		for i in 29:
			for side in 2:
				st.set_uv(Vector2(float(i)/28.,side))
				st.set_uv2(Vector2(band,0))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(float(i)/28.,side,band))
			if i==0:continue
			var k:=band*58+(i-1)*2
			for j in [0,1,2,2,1,3]:st.add_index(k+j)
	return st.commit()

func start(presenter,form:int,p:Vector3,tint:Color,duration:float,size:float,target:Variant=null,dir:=Vector3.FORWARD,power:=1.,count:=1,offset:=.0)->void:
	host=presenter
	kind=form
	follow=target
	life=maxf(.03,duration)
	lift=offset
	strength=power
	if is_instance_valid(follow):
		unit_id=follow.entity_id
		serial=follow._cast_serial
	mat=ShaderMaterial.new()
	mat.shader=Wash
	mat.render_priority=3
	mat.set_shader_parameter("form",form)
	mat.set_shader_parameter("ink",tint)
	mat.set_shader_parameter("length_s",life)
	mat.set_shader_parameter("vector",dir)
	mat.set_shader_parameter("scale_m",size)
	mat.set_shader_parameter("heat",power)
	mat.set_shader_parameter("number",float(count))
	mat.set_shader_parameter("roll",fposmod(p.x*.53+p.z*.3,TAU))
	mesh=presenter.pen
	material_override=mat
	layers=2
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position=p
	var r:=3.+size
	custom_aabb=AABB(-Vector3.ONE*r,Vector3.ONE*2.*r).expand(dir).grow(1.)
	if kind==PREPARE and presenter.quality>0 and is_instance_valid(follow) and follow.is_hero:
		lamp=OmniLight3D.new()
		lamp.light_color=tint
		lamp.omni_range=3.7
		lamp.shadow_enabled=false
		lamp.light_energy=.73
		lamp.position.y=1.18
		add_child(lamp)
	refresh()

func refresh()->void:
	mat.set_shader_parameter("age",t)
	if kind==CONTACT:
		visible=host.seen(Vector2(position.x,position.z)*16.)
		return
	if unit_id<0:return
	if not is_instance_valid(follow) or follow.hp<=.0 or (kind==PREPARE and follow._cast_serial!=serial):
		hide()
		queue_free()
		return
	if not host.in_sight(follow):
		hide()
		return
	var figure=host.stage.people.get(unit_id)
	visible=not is_instance_valid(figure) or figure.visible
	if not visible:return
	position=figure.global_position if is_instance_valid(figure) else host.region.world(follow.position)
	position.y+=lift
	if kind==STACK:rotation.y=host.stage.eye.global_rotation.y
	if kind==STAND and follow._lin_guard_used:t=maxf(life-.16,t)
	if kind==PREPARE or kind==EMPOWER:
		if is_instance_valid(figure):
			var wrist:Vector3=figure.joint("Hand.R")-position
			var left:Vector3=figure.joint("Hand.L")-position
			mat.set_shader_parameter("wrist",wrist.lerp(left,.42) if kind==PREPARE else wrist)
			if kind==EMPOWER:mat.set_shader_parameter("vector",left)
			if lamp:
				lamp.position=wrist+Vector3.UP*.45
				lamp.light_energy=(.7+2.75*sin(t*PI/life))*strength

func _process(dt:float)->void:
	if not is_instance_valid(host) or host.stage.released:return
	t+=dt
	if t>=life:
		queue_free()
		return
	refresh()
