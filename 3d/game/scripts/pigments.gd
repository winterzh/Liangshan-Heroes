extends RefCounted
## Materials for close rigs. The two army meshes retain a single draw surface.
const Sockets=preload("res://chronicle/ensemble/orbits92.gd")
const SITTINGS=preload("res://chronicle/ensemble/sittings91.gd")
const EYE=preload("res://shaders/cornea.gdshader")
const FACE=preload("res://shaders/complexion.gdshader")
const LINEN=preload("res://shaders/lining77.gdshader")
const CLOTH=preload("res://shaders/finery.gdshader")
const SKIN=preload("res://materials/complexion.png")
const BODY=preload("res://materials/epidermis.png")
const TONES=preload("res://materials/sages.png")
const GILT=preload("res://materials/patina.png")
const TWILL=preload("res://materials/hemp.png")
const SPUN=preload("res://materials/thread81_spun.png")
const LOCKS=preload("res://materials/thread81_hair.png")
const CLOUD_THREAD=preload("res://materials/thread81_cloud.png")
const BRAID_THREAD=preload("res://materials/thread81_braid.png")
const MODES={
	"Warm skin":[-2,Vector2(2.,1.71)],
	"Hair and whiskers":[-1,Vector2.ONE],
	"Ink and hide":[-3,Vector2(3.,2.)],
	"Antique gilt":[0,Vector2(1.55,.81)],
	"Forged iron":[0,Vector2(1.58,1.49)],
	"Clouds":[1,Vector2(5.,7.6)],
	"Brocade":[2,Vector2(1.17,.314)],
	"Flax":[3,Vector2(2.7,2.4)]}
const AGE={"gongsun":[1.,.0],"linchong":[.98,-.0064],"liutang":[.931,-.015],"guard":[.746,-.005],"imperial":[.824,-.0137]}
const FACES:={
	"gongsun":[Vector4(378.,266.,3.004,110.),Vector4(70.,413.,497.,621.),1.],
	"linchong":[Vector4(1093.,264.,2.894,108.5),Vector4(79.,409.,487.,643.),1.],
	"liutang":[Vector4(1832.,268.,2.878,106.5),Vector4(95.,396.,477.,625.),1.],
	"guard":[Vector4(1093.,264.,3.06,109.),Vector4(79.,409.,487.,643.),.33],
	"imperial":[Vector4(1832.,268.,2.878,106.8),Vector4(95.,396.,477.,625.),.28]}
static var library:={}

static func detail_for(typ:int) -> Texture2D:
	if typ == -2:
		return BODY
	if typ == -1:
		return LOCKS
	if typ==4:
		return TWILL
	return SPUN if typ > 0 else GILT

static func bind_detail(cloth:ShaderMaterial,typ:int) -> void:
	cloth.set_shader_parameter("detail",detail_for(typ))
	if typ==1 or typ==2:
		cloth.set_shader_parameter("stitch81",CLOUD_THREAD if typ==1 else BRAID_THREAD)

static func portrait_detail(face:ShaderMaterial,identity:String) -> void:
	var name:=SITTINGS.owner(identity)
	if not SITTINGS.FACE.has(name):return
	var planes:Texture2D=load("res://materials/plane91_"+name+".png")
	var style:Array=SITTINGS.FACE[name]
	face.set_shader_parameter("study90",4)
	face.set_shader_parameter("socket92",Sockets.ORBITS[name])
	face.set_shader_parameter("anatomy90",planes)
	face.set_shader_parameter("lived91",Vector4(style[18],style[19],style[20],style[21]))

static func dress(person:Node3D,key:String) -> void:
	if key not in AGE:
		return
	for item:MeshInstance3D in person.find_children("*","MeshInstance3D",true,false):
		for i in item.mesh.get_surface_count():
			var mat:StandardMaterial3D=item.mesh.surface_get_material(i)
			var name:String=mat.resource_name
			var identifier:=key+"/"+name
			if not library.has(identifier):
				if name=="Dark eyes":
					var eye:=ShaderMaterial.new()
					eye.shader=EYE
					library[identifier]=eye
				elif name=="Complexion":
					var face:=ShaderMaterial.new()
					face.shader=FACE
					face.set_shader_parameter("relief",SKIN)
					face.set_shader_parameter("pores",BODY)
					face.set_shader_parameter("tones",TONES)
					face.set_shader_parameter("persona",FACES.keys().find(key))
					face.set_shader_parameter("anchor",FACES[key][0])
					face.set_shader_parameter("contour",FACES[key][1])
					face.set_shader_parameter("wash",FACES[key][2])
					face.set_shader_parameter("age",AGE[key][0])
					face.set_shader_parameter("shift",AGE[key][1])
					portrait_detail(face,key)
					library[identifier]=face
				elif name in MODES:
					var cloth:=ShaderMaterial.new()
					cloth.shader=LINEN if name=="Flax" else CLOTH
					var typ:int=MODES[name][0]
					cloth.set_shader_parameter("fabric",typ)
					cloth.set_shader_parameter("iron",name=="Forged iron")
					bind_detail(cloth,typ)
					cloth.set_shader_parameter("woven",0. if name=="Flax" else 1.)
					cloth.set_shader_parameter("repeat_uv",MODES[name][1])
					if mat.albedo_texture:
						cloth.set_shader_parameter("diffuse_map",mat.albedo_texture)
					library[identifier]=cloth
				else:
					library[identifier]=mat
			item.set_surface_override_material(i,library[identifier])
