extends Node3D
## 驻守战岸线。体积网格、光源、阴影与主场景共用，水面与松林共用风场。
const MIST=preload("res://chronicle/terrain/lake_air79.gdshader")
const FIELD=preload("res://effects/wind/wind_field.png")
const Motion=preload("res://chronicle/terrain/surface_motion.gd")
var motion:Motion
var terrain:Texture2D
var mist:ShaderMaterial
var previous:=Vector4.ZERO

static func install(region):
	# 局部雾贴合三路驻守图的北湾、山肩和两处浅滩。其它地图没有对应的坡形。
	if not region.field.defense or region.field.level!="skirmish" or not region.field.humid:return null
	if not region.settlement.defense or not region.settlement.defense.expanded:return null
	if not region.lighting.forward or DisplayServer.get_name()=="headless":return null
	var air:=new()
	air.name="北湾水汽"
	air.motion=region.motion
	air.terrain=region.climate.terrain
	air.hide()
	region.add_child(air)
	return air

func _bank(label:String,centre:Vector3,span:Vector3)->void:
	var pocket:=FogVolume.new()
	pocket.name=label
	pocket.shape=RenderingServer.FOG_VOLUME_SHAPE_BOX
	pocket.size=span
	pocket.position=centre
	pocket.material=mist
	add_child(pocket)

func _build()->void:
	mist=ShaderMaterial.new()
	mist.shader=MIST
	mist.set_shader_parameter("terrain",terrain)
	mist.set_shader_parameter("eddy",FIELD)
	# 下层掠过水线，上层沿松林向东南抬升。盒边在着色器里柔和收束。
	_bank("浅滩",Vector3(19.6,1.12,5.6),Vector3(32.4,3.54,15.8))
	_bank("松径",Vector3(22.2,5.62,17.4),Vector3(25.6,9.02,20.2))
	# 东关外北侧的苇滩，以及水寨关和山前关之间的狭水道。
	# 盒心在路肩外，雾从水面起伏到岸边，门洞与行军路线留空。
	_bank("东关苇滩",Vector3(75.8,1.09,55.7),Vector3(22.6,3.42,13.8))
	_bank("两关水巷",Vector3(48.,1.03,101.4),Vector3(10.7,3.26,21.6))

func sync(t:float,night:float,storm:float,solar:Vector3,enabled:bool)->void:
	# 大雨交给原有的雨雾。关掉体积雾的设备不创建或更新局部雾体。
	if not enabled or storm>=.8:
		if visible:hide()
		return
	if not mist:_build()
	var low:=1.-smoothstep(.31,.86,solar.y)
	var strength:=(.79+.29*low)*(1.-.63*smoothstep(.13,.94,night))
	strength*=1.-smoothstep(.36,.8,storm)
	# 使用水波累计的风程。即使暂停时切换画质也不让雾场重置或移动。
	var flow:=Vector4(.102*motion.drift,.00134*t,strength,low)
	if flow!=previous:
		previous=flow
		mist.set_shader_parameter("flow",flow)
	if not visible:show()
