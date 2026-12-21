extends RefCounted
## 人物志的兽形接管。Study 持有已经穿好虎皮或苍鳞的兽体。
## 过渡只改当前实例，不碰人物的动画树、手势、原材质资源和战场计时。
const Animal = preload("res://chronicle/fauna/body.gd")
const FORMS := {"yan_shun_r": "tiger", "zhu_tong_r": "dragon"}
const NATURAL := 0
const GILD := 1
const CHANGE := 2

# 分界只带走衣料上的高光。整个人形和握在掌中的兵器同步淡出，
# 兽身从腰腹向外显露。近景皮毛和苍鳞在扫光走到肩部前就接回来。
const COAT := """
shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_prepass_alpha, shadows_disabled;
uniform vec3 foot;
uniform bool is_tiger;
uniform sampler2D comb : repeat_enable, filter_linear_mipmap;
uniform vec4 crossing;
varying vec3 body;

void vertex(){
	body=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-foot;
}

vec3 pelt(vec2 st, vec3 grain, float tone){
	// Near 虎皮的 U 沿脊柱，V 沿腹背，暗纹在体侧分叉收细。
	float f=st.x;
	float h=st.y;
	float arc=sin(7.8*f-5.1*h);
	float line=45.7*f+1.93*arc+1.52*sin(10.7*h-4.1*f)+.84*sin(16.3*f+7.6*h)+grain.x;
	float thick=.68+.11*sin(12.3*f+2.7*h)-.19*tone;
	float bar=smoothstep(thick-.22,thick+.12,cos(line));
	float spur=smoothstep(.72,.96,cos(line-1.53))*smoothstep(.03,.94,sin(h*12.3+f*10.));
	float flank=smoothstep(.30,.74,h+.091*arc);
	float marks=max(bar,spur)*(.31+.69*flank);
	vec3 gold=mix(vec3(.155,.046,.006),vec3(.651,.267,.032),tone);
	gold*=.87+.24*flank+.19*grain.y;
	return mix(gold,vec3(.019,.009,.005),marks);
}

vec3 scales(vec2 st, vec3 grain, float tone){
	float span=4.*st.x*(1.-st.x);
	float lip=st.y+.22*(1.-span)+.019*grain.z;
	float border=1.-smoothstep(.015,.069,abs(lip-.898));
	float enamel=smoothstep(.06,.78,st.y)*(.43+.57*span);
	vec3 jade=mix(vec3(.006,.026,.036),vec3(.027,.234,.195),tone*(.53+.47*enamel));
	return jade*(.69+.52*enamel+.14*grain.y)+vec3(.062,.191,.152)*border;
}

void fragment(){
	if(crossing.w<=.001)discard;
	bool animal=crossing.z<.0;
	float id=floor(UV.x);
	vec2 st=vec2((fract(UV.x)-.055)/.89,1.-UV.y);
	vec2 drape=vec2(body.x*.74+body.z*.53,body.y);
	vec3 grain=texture(comb,animal?st*vec2(.69,1.74):drape*vec2(1.32,2.69)).rgb-.5;
	float turn=body.x*7.4+body.z*5.6-crossing.y*6.9;
	float wave=.071*sin(turn)+.029*sin(body.x*17.1-body.z*14.3+turn);
	float height=body.y+wave-crossing.x;
	float edge=1.-smoothstep(.003,.031,abs(height));
	vec3 n=normalize(NORMAL);
	float rim=1.-clamp(dot(n,VIEW),.0,1.);
	float day=.53+.46*dot(n,vec3(-.43,.77,.47));
	float pigment=dot(COLOR.rgb,vec3(.21,.72,.07));
	float tone=clamp(.74*day+.25*pigment+.13*grain.g,.0,1.);
	vec3 glaze;
	vec3 glint;
	if(is_tiger){
		vec2 pattern=(animal && id==12.) ? vec2(st.x*2.31-1.,st.y/.843) : drape*vec2(.71,.73);
		glaze=pelt(pattern,grain,tone);
		if(animal&&id!=12.)glaze=mix(vec3(.024,.012,.008),vec3(.53,.214,.043),pigment);
		glint=vec3(.72,.255,.029);
	}else{
		vec2 tiles=drape*vec2(6.,10.);
		tiles.x+=mod(floor(tiles.y),2.)*.5;
		glaze=scales((animal && id==4.) ? st : fract(tiles),grain,tone);
		if(animal&&(id==9.||id==2.)){
			glaze=mix(vec3(.073,.021,.003),vec3(.62,.251,.032),tone);
		}
		glint=vec3(.136,.53,.432);
	}
	float gather=smoothstep(.0,1.,crossing.w);
	// 人形与兵器共用一条淡出曲线，兽形沿脊背先凝实。
	float distance_to_spine=length(vec2((body.y-.97)*.91,body.z*.68));
	float spread=smoothstep(.16,1.48,distance_to_spine);
	if(animal)gather*=1.-.67*spread*(1.-gather);
	ALBEDO=glaze*(.57+.71*day)+glint*(.13*rim*rim+.43*edge);
	ALPHA=clamp(gather+edge*.17*gather*(1.-gather),.0,1.);
}
"""

class Layer:
	var part: MeshInstance3D
	var cloth: Material
	var overlay: Material
	var mode := 0

	func _init(item: MeshInstance3D) -> void:
		part = item
		cloth = part.material_override
		overlay = part.material_overlay

	func apply(next: int, ink: ShaderMaterial) -> void:
		if next == mode or not is_instance_valid(part):
			return
		mode = next
		part.material_override = ink if mode == CHANGE else cloth
		part.material_overlay = ink if mode == GILD else (null if mode == CHANGE else overlay)


var _program: Shader
var _human: Node3D
var _visible := true
var _model: Animal
var _start := Transform3D.IDENTITY
var _stage: Node3D
var _cloth: Array[Layer] = []
var _hide: Array[Layer] = []
var _leaving: ShaderMaterial
var _arriving: ShaderMaterial


func reset() -> void:
	for node in [_human, _model]:
		if is_instance_valid(node) and node.tree_exiting.is_connected(reset):
			node.tree_exiting.disconnect(reset)
	if is_instance_valid(_stage) and _stage.visibility_changed.is_connected(_offstage):
		_stage.visibility_changed.disconnect(_offstage)
	for layer in _cloth:
		layer.apply(NATURAL, _leaving)
	for layer in _hide:
		layer.apply(NATURAL, _arriving)
	_cloth.clear()
	_hide.clear()
	if is_instance_valid(_model):
		_model.hide()
		_model.transform = _start
	if is_instance_valid(_human):
		_human.visible = _visible
	_human = null
	_model = null
	_stage = null


func _offstage() -> void:
	if is_instance_valid(_stage) and not _stage.is_visible_in_tree():
		reset()


func _begin(actor: Node3D, beast: Animal) -> void:
	if not _program:
		_program = Shader.new()
		_program.code = COAT
		_leaving = ShaderMaterial.new()
		_leaving.shader = _program
		_arriving = ShaderMaterial.new()
		_arriving.shader = _program
		# 两具蒙皮都半透明时先画兽形，避免它把人形拦腰截断。
		_arriving.render_priority = -1
	_human = actor
	_model = beast
	_stage = beast.get_parent() as Node3D
	_visible = actor.visible
	_start = beast.transform
	_human.tree_exiting.connect(reset)
	_model.tree_exiting.connect(reset)
	if _stage:
		_stage.visibility_changed.connect(_offstage)
	for part: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		_cloth.append(Layer.new(part))
	for part: MeshInstance3D in beast.surfaces.values():
		_hide.append(Layer.new(part))
	for ink in [_leaving, _arriving]:
		ink.set_shader_parameter(&"is_tiger", beast.kind == "tiger")
		ink.set_shader_parameter(&"comb", Animal.COMB)


func _pose(u: float) -> void:
	# 虎的 Attack 有前爪交替腾空和后脚着地约束，避免横移让后掌打滑。
	# 龙的 Cast 含整条脊柱的游动和须角的后摆，台面上腾起一段后再回落。
	var tiger := _model.kind == "tiger"
	var clip := "Attack" if tiger else "Cast"
	var span := _model.player.get_animation(clip).length
	var phase := clampf((u - .116) / .752, .0, 1.)
	_model.sample(clip, phase * span)
	if tiger:
		_model.scale = Vector3.ONE * 1.47
		_model.rotation = Vector3(.0, -.142, .0)
		_model.position = Vector3(-.163, .003, -.428)
	else:
		# 近景留出龙须、分叉角和尾穗的余量。模型绑定姿势自带悬空高度。
		var arc := sin(PI * phase)
		_model.scale = Vector3.ONE * 1.16
		_model.rotation = Vector3(.0, .065 - .163 * arc, .038 * sin(TAU * phase))
		_model.position = Vector3(-.057 + .132 * arc, -.451 + .124 * arc, -.5 + .154 * arc)


func sync(actor: Node3D, active: String, u: float, beast: Animal) -> int:
	if active not in FORMS or not is_instance_valid(actor) or not is_instance_valid(beast) \
			or not actor.is_inside_tree() or not beast.is_inside_tree() \
			or actor.is_queued_for_deletion() or beast.is_queued_for_deletion() \
			or not beast.hero_shape or beast.kind != FORMS[active] \
			or str(actor.get(&"key")).get_file() != active.left(-2):
		reset()
		return 0
	if _human and (_human != actor or _model != beast):
		reset()
	var change := smoothstep(.014, .254, u) * (1. - smoothstep(.742, .979, u))
	if change <= .0001:
		if _human:
			reset()
		return 0
	if not _human:
		_begin(actor, beast)
	# 过渡中点以前收完整个人形。躯干和头、武器共用亮度，不能先擦掉腰腹。
	var seam := lerpf(-.12, 2.81, change)
	var human_fade := 1. - smoothstep(.14, .565, change)
	var human_glow := smoothstep(.0, .14, change) * human_fade * human_fade * human_fade
	var animal_glow := smoothstep(.119, .385, change)
	animal_glow *= (1. - .69 * smoothstep(.385, .525, change)) * (1. - smoothstep(.53, 1., change))
	_human.visible = _visible and change < .565
	_model.visible = _visible and change > .119
	if _model.visible:
		_pose(u)
	var a := (GILD if change < .14 else CHANGE) if _human.visible else NATURAL
	var b := (CHANGE if change < .385 else GILD) if _model.visible and change < 1. else NATURAL
	if a != NATURAL:
		_leaving.set_shader_parameter(&"foot", actor.global_position)
		_leaving.set_shader_parameter(&"crossing", Vector4(seam, u, 1., human_glow))
	if b != NATURAL:
		_arriving.set_shader_parameter(&"foot", actor.global_position)
		_arriving.set_shader_parameter(&"crossing", Vector4(seam, u, -1., animal_glow))
	for layer in _cloth:
		layer.apply(a, _leaving)
	for layer in _hide:
		layer.apply(b, _arriving)
	return int(_model.visible)
