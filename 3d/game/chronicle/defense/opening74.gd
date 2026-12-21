extends RefCounted
## Render real defense surface formats during the existing private, 48px
## effects pass. No effect is attached to the battlefield or registered in
## its command, physics, crowd, projectile or damage systems.
const Clod=preload("res://chronicle/effects/fissure.gd")
const Fire=preload("res://chronicle/terrain/signal_fire.gd")
const Mount=preload("res://chronicle/fauna/body.gd")
const Weather=preload("res://effects/climate/weather.gd")
const Cast=preload("res://chronicle/ensemble/cast.gd")
const Actor=preload("res://scripts/actor.gd")
const Halo=preload("res://chronicle/effects/halo.gd")
const HORSE:="res://models/fauna/horse.glb"

# The interactive departure board is already waiting for GLBs. Send one
# surface type per loader iteration, without another frame wait or timer.
# Never put the preview world in the active 3D viewport.
var preview:SubViewport
var weather:Weather
var phase:=0

func advance(board:Node,cache:Dictionary)->void:
	if phase==3:return
	var quality:int=Settings.quality
	if not preview:
		preview=SubViewport.new()
		preview.own_world_3d=true
		# Reserve a complete luminance mip chain for the mobile renderer.
		preview.size=Vector2i(128,128) if RenderingServer.get_current_rendering_method()=="mobile" else Vector2i(48,48)
		preview.msaa_3d=board.get_viewport().msaa_3d
		board.add_child(preview)
		var camera:=Camera3D.new()
		preview.add_child(camera)
		camera.position=Vector3(1.,5.,6.)
		camera.look_at(Vector3.ZERO)
	if phase==0:
		weather=Weather.new()
		preview.add_child(weather)
		weather.setup_region(PackedFloat32Array([.0,.0,.0,.0]),Vector2i(2,2))
		var sample:={"region":{"extent":weather.extent},"quality":quality,"heights":weather.terrain}
		var anchor:=Node3D.new()
		preview.add_child(anchor)
		_burst(anchor,sample,Vector3.ZERO,Fire.make_noise(),quality)
	elif phase==1 and Settings.atmosphere:
		# Only the input layout and shaders matter here. Full rain buffers
		# are built just once against the actual map in prepare().
		weather._batch("Rain",QuadMesh.new(),Weather.RAIN,1)
		if quality>0:weather._batch("Willow",weather._leaf(),Weather.WILLOW,1)
		weather.show()
	elif phase==2:
		if not cache.has(HORSE):return
		_mount(preview,cache[HORSE],Vector3.ZERO,{})
	preview.render_target_update_mode=SubViewport.UPDATE_ONCE
	phase+=1

static func _burst(parent:Node3D,source,center:Vector3,flow:ImageTexture3D,quality:int)->void:
	Clod.spray(source,parent,center,Vector2.RIGHT,2.5,1.19,.24,true,false,.56)
	var fire:=Fire.new()
	fire.texture=flow
	fire.position=Vector3.DOWN*2.
	parent.add_child(fire)
	fire.sync(.5,.4,.1,.94,1.,quality)

static func prepare(stage,room:SubViewport)->void:
	var base:=Node3D.new()
	var center:Vector3=stage.eye.focus
	base.position=center
	room.add_child(base)
	# The fault preview is already past its burst. A newly completed
	# warehouse uses a one-shot particle shader with a different draw pass.
	_burst(base,stage.cues,center,stage.region.settlement.flow(),stage.quality)
	# Cache the exact meshes used by the first cart, never a second Piece
	# tracked by the live props list. The wheel and cloth use distinct formats.
	var frame:MeshInstance3D=stage.props._attach(base,"siege_cata1")
	stage.props._attach(base,"Wheel",Vector3(.838,.48,.78))
	stage.props._attach(frame,"Pennant",Vector3(-.519,2.59,-.981),.628,stage.region.cloth[0])
	stage.props._text(frame,"石",Vector3(.0,.877,1.221),.232)
	_recruit(stage,room,base)
	if stage.region.draft:_building(base,stage.region.draft)
	if stage.season.enabled:
		_rain(stage.region.climate,room,stage.quality)

# One indexed triangle per vertex layout. A first recruitment can come before
# any specific GLB is resident. Never wait for that asset or build a second
# animation tree. The small rig still exercises the real skinning path.
static func _swatch(skinned:bool)->ArrayMesh:
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3(-.7,0.,0.),Vector3(0.,1.5,.1),Vector3(.7,0.,0.)])
	arrays[Mesh.ARRAY_NORMAL]=PackedVector3Array([Vector3.BACK,Vector3.BACK,Vector3.BACK])
	arrays[Mesh.ARRAY_TANGENT]=PackedFloat32Array([1,0,0,1,1,0,0,1,1,0,0,1])
	arrays[Mesh.ARRAY_COLOR]=PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE])
	arrays[Mesh.ARRAY_TEX_UV]=PackedVector2Array([Vector2(.0,6.),Vector2(.5,7.),Vector2(1.,6.)])
	arrays[Mesh.ARRAY_TEX_UV2]=PackedVector2Array([Vector2.ONE,Vector2.ONE,Vector2.ONE])
	arrays[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2])
	if skinned:
		arrays[Mesh.ARRAY_BONES]=PackedInt32Array([0,0,0,0,0,0,0,0,0,0,0,0])
		arrays[Mesh.ARRAY_WEIGHTS]=PackedFloat32Array([1,0,0,0,1,0,0,0,1,0,0,0])
	var shape:=ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},0 if skinned else Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return shape

static func _recruit(stage,room:SubViewport,base:Node3D)->void:
	# The initial infantry has no UV2. Cast selects one shared material for
	# all gilded field/far costumes, including Song Jiang and Hua Rong.
	var actor:=Actor.new()
	actor.rig=Skeleton3D.new()
	actor.avatar=actor.rig
	actor.rig.add_bone("root")
	actor.add_child(actor.rig)
	var piece:=MeshInstance3D.new()
	piece.mesh=_swatch(true)
	piece.skeleton=NodePath("..")
	piece.skin=Skin.new()
	piece.skin.add_bind(0,Transform3D.IDENTITY)
	piece.layers=4 # Dry land. Figure._waterline omits the reflection layer.
	actor.rig.add_child(piece)
	Cast.dress(actor,"song_jiang","",0,2)
	base.add_child(actor)
	# Signals already primes a terrain ring. Select the rising geometry with
	# a local anchor and detach it before processing, without a live unit.
	var ring:=Halo.new()
	room.add_child(ring)
	ring.setup(stage.cues,Vector2(base.position.x,base.position.z)*16.,1.26,Color("ffcf70"),1.08,1,.93,base)
	ring.target=null

static func _building(base:Node3D,draft)->void:
	# Stock depots have uncompressed attributes. The first house uses a
	# compressed UV2 surface for both the survey and construction shaders.
	var shape:=_swatch(false)
	for pending in [true,false]:
		var part:=MeshInstance3D.new()
		part.mesh=shape
		part.position.x=-1.6 if pending else 1.6
		part.material_override=draft.waiting if pending else draft.in_progress
		if pending:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		base.add_child(part)

static func _rain(climate,room:SubViewport,quality:int)->void:
	if not is_instance_valid(climate) or climate.visible or climate.level>=0:return
	# Allocate the real weather buffers using Weather's local seeded generator.
	# The live world stays dry until Region.sync supplies the actual air.
	climate.sync(.0,.0,.72,.0,quality)
	climate.sync(.0,.0,.0,.0,quality)
	for part:MultiMeshInstance3D in [climate.rain,climate.willow]:
		if not part:continue
		var sample:=MultiMeshInstance3D.new()
		sample.layers=part.layers
		sample.cast_shadow=part.cast_shadow
		sample.multimesh=part.multimesh
		sample.material_override=part.material_override
		room.add_child(sample)

static func cavalry(stage,room:SubViewport,horse:PackedScene)->void:
	_mount(room,horse,stage.eye.focus,stage.beasts.materials)

static func _mount(room:SubViewport,horse:PackedScene,center:Vector3,materials:Dictionary)->void:
	var beast:=Mount.new()
	beast.position=center
	room.add_child(beast)
	beast.setup(horse.instantiate(),"horse",1,3,false,.0,materials)
	beast.detail(2)
	beast.sample("Run",.37)
