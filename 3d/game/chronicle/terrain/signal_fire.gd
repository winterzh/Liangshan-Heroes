extends Node3D
## Story signal on the tower roof. The same 3D plume and ember simulation used on water.
const Media=preload("res://effects/battle/media.gd")
const SMOKE=preload("res://effects/battle/plume.gdshader")
const CINDERS=preload("res://effects/battle/embers.gdshader")
const SPARK=preload("res://effects/battle/glint.gdshader")
const HALF:=Vector3(5.06,4.79,3.92)
var volume:MeshInstance3D
var embers:GPUParticles3D
var lamp:OmniLight3D
var rising:ShaderMaterial
var trail:ShaderMaterial
var origin_time:=-1.
var phase:=.814
var small:=false
var axis:=Vector2.DOWN
var keel:=Basis.IDENTITY
var texture:ImageTexture3D

static func make_noise() -> ImageTexture3D:
	var random:=RandomNumberGenerator.new()
	random.seed=80095
	var layers:Array[Image]=[]
	var data:=PackedByteArray()
	data.resize(32*32*4)
	for z in 32:
		for j in range(0,data.size(),4):
			data.encode_u32(j,random.randi())
		layers.append(Image.create_from_data(32,32,false,Image.FORMAT_RGBA8,data))
	var noise:=ImageTexture3D.new()
	if noise.create(Image.FORMAT_RGBA8,32,32,32,false,layers)!=OK:
		push_error("Flow volume failed")
		return null
	return noise

func _ready() -> void:
	if not texture:texture=make_noise()
	if not texture:return
	rising=Media.paint(SMOKE,{"eddies":texture,"phase":phase,"half_extent":HALF,"small":float(small),"keel":Basis.IDENTITY,"budget":4.83})
	trail=Media.paint(CINDERS,{"phase":phase,"small":float(small)})
	volume=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=HALF*2.
	volume.mesh=box
	volume.material_override=rising
	volume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(volume)
	lamp=Media.lamp(Color("ff8838"),6.7)
	lamp.position=Vector3.UP*.921
	add_child(lamp)
	embers=Media.particles(135,trail,Media.paint(SPARK),AABB(Vector3(-4.,-1.,-4.),Vector3(13.,11.,9.)))
	add_child(embers)

func sync(t:float,wind:float,night:float,fuel:=.96,fade:=1.,quality:=1) -> void:
	if not volume:
		return
	if origin_time<0. or t<origin_time:
		origin_time=t
	var age:=t-origin_time
	var gust:=Vector2(.908,-.214)*(.228+.653*wind)
	var shift:=Vector3(gust.x*2.12,4.24,gust.y*2.12)
	volume.position=shift
	for mat:ShaderMaterial in [rising,trail]:
		mat.set_shader_parameter("age",age)
		mat.set_shader_parameter("air",gust)
		mat.set_shader_parameter("heat",fuel)
		mat.set_shader_parameter("fade",fade)
		mat.set_shader_parameter("forward",axis)
	rising.set_shader_parameter("center_shift",shift)
	rising.set_shader_parameter("night",night)
	rising.set_shader_parameter("keel",keel)
	rising.set_shader_parameter("budget",[2.89,4.93,7.06][quality])
	volume.layers=1 if quality>0 else 2
	var budget:=roundi(135.*[.317,.698,1.][quality]*Settings.decoration_density())
	if embers.amount!=budget:embers.amount=budget
	embers.visible=fuel>.021
	lamp.visible=fuel>.026 and quality>0
	lamp.light_energy=fuel*(4.17+1.379*sin(t*13.276+phase)+.74*cos(t*22.306))
