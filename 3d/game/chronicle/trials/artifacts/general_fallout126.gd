extends RefCounted
## 战鼓、车炮和炮弹的落影同批。烟尘复用闯关场景的三维噪声，沿世界坐标翻卷。
const Craft=preload("res://chronicle/effects/craft.gd")
const Cloud=preload("res://chronicle/trials/artifacts/general_smoke126.gdshader")
const Ground=preload("res://chronicle/trials/artifacts/general_ground126.gdshader")
const EARTH:=Color("291913")
var marks:Craft.Pool
var plumes:Craft.Pool
var _light:=false

func prepare(root:Node,host,light:bool)->void:
	if not marks:
		var plane:=PlaneMesh.new()
		plane.size=Vector2.ONE
		marks=Craft.Pool.new(root,plane,Ground,64)
		var shade:ShaderMaterial=marks.group.material_override
		shade.render_priority=-3
		shade.set_shader_parameter("grain",preload("res://materials/hill_grain.png"))
		# 凌振三发同帧炸开时，空中余烟与落点焰尘会并存，留出八个收尾实例。
		plumes=Craft.Pool.new(root,BoxMesh.new(),Cloud,56)
		var gas:ShaderMaterial=plumes.group.material_override
		gas.set_shader_parameter("eddies",host.region.settlement.flow())
		_light=not light
	if _light!=light:
		_light=light
		plumes.group.material_override.set_shader_parameter("samples",2 if _light else 5)

func shade(p:Vector3,d:Vector3,length:float,width:float,alpha:float,burn:=.0)->void:
	if alpha<.005:return
	var axis:=d.slide(Vector3.UP).normalized()
	if axis.is_zero_approx():axis=Vector3.RIGHT
	var frame:=Basis(axis*length,Vector3.UP,axis.cross(Vector3.UP)*width)
	p.y=.047
	marks.put(p,frame,Color(EARTH,alpha),burn,.0)

func cloud(p:Vector3,span:Vector3,tint:Color,alpha:float,phase:float,heat:=.0)->void:
	if alpha<.005:return
	plumes.put(p,Basis.from_scale(span),Color(tint,alpha),phase,heat)

func commit()->void:
	if not marks:return
	if marks.count>0 or marks.shown>0:marks.commit()
	if plumes.count>0 or plumes.shown>0:plumes.commit()
