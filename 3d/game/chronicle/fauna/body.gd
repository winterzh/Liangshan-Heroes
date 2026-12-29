extends Node3D
## A single skinned animal with optional tack. Bones and skin LOD share one animation clock.
const COAT=preload("res://chronicle/fauna/coat.gdshader")
const WIND_COAT=preload("res://chronicle/fauna/wind_pelt95.gdshader")
var _gust:=false
const TigerBell=preload("res://chronicle/fauna/tiger_bell78.gd")
enum Mark { NATURAL, INK_GOLD, LEOPARD, SPIRIT }
const LEVELS:=["Near","Field","Far"]
const COURSER:="res://animations/river154/courser.res"
const SUPPORT:="res://animations/river154/menagerie.res"
const FOUR_LEGS:=["tiger","leopard","sentinel","camel","elephant","monkey"]
const PIGMENTS:=[Vector3(1.,1.,1.),Vector3(.28,.34,.41),Vector3(1.19,.841,.705),
		Vector3(.571,.552,.575),Vector3(.678,.733,.795),Vector3(1.07,1.12,1.04)]
const COLORS:=[Color("28736d"),Color("a54130"),Color("ac8349")]
const COMB=preload("res://materials/hill_grain.png")
const HIDE=preload("res://materials/heartwood.png")
var kind:=""
var scene:Node3D
var rig:Skeleton3D
var player:AnimationPlayer
var lod:=-1
var team:=0
var colorway:=0
var armor:=false
## Set before setup. Ordinary summons can share the same species and palette.
var hero_shape:=false
var aura:=.0
var surfaces:={}
var materials:Dictionary
var last_action:=""
var shown_at:=.0
var _mark:=Mark.NATURAL
var _corded:=false
var _bell:TigerBell

# 在 setup 前传入技能与组内序号。原生虎、武松的猛虎和英雄变身沿用原毛色。
func summon_style(skill:String,ordinal:int) -> void:
	_gust=skill=="gong_slow"
	_corded=skill=="huangfu_duan_w"
	match skill:
		"yan_shun_q":_mark=Mark.INK_GOLD
		"lei_heng_w":_mark=Mark.LEOPARD if ordinal%2 else Mark.NATURAL
		"gong_wang_r":_mark=Mark.SPIRIT
		_:_mark=Mark.NATURAL

# 共享虎的行走、接地与索敌原点，选择不同的蒙皮、头部及尾部动作。
func mesh_key(species:String) -> String:
	if species=="tiger" and not hero_shape:
		if _mark==Mark.LEOPARD:return "leopard"
		if _mark==Mark.SPIRIT:return "sentinel"
	return species

func setup(child:Node3D,species:String,side:int,palette:int,plated:bool,glow:float,cache:Dictionary) -> void:
	kind=species
	team=clampi(side,0,2)
	colorway=posmod(palette,PIGMENTS.size())
	armor=plated
	aura=glow
	scene=child
	materials=cache
	add_child(scene)
	rig=scene.find_child("Skeleton3D",true,false) as Skeleton3D
	player=scene.find_child("AnimationPlayer",true,false) as AnimationPlayer
	assert(rig and player)
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if kind=="horse":
		# A shared, native library for all three meshes and both bardings.
		# Keep the seven action names so the seat samples this very clock.
		var mounted:=load(COURSER) as AnimationLibrary
		if mounted:
			# Steel and cloth have different contact points. The four
			# fringe hinges are animated only on the shared heavy variant.
			if armor and mounted.has_meta(&"plated"):
				mounted=mounted.get_meta(&"plated") as AnimationLibrary
			player.remove_animation_library(&"")
			player.add_animation_library(&"",mounted)
	elif kind in FOUR_LEGS:
		# Never change the imported shared library. Leopard and sentinel have
		# their own skeleton paths even when the command unit is a tiger.
		var skin:=mesh_key(kind)
		var limbs:=load(SUPPORT) as AnimationLibrary
		if limbs and limbs.has_animation(skin+"_Walk") and limbs.has_animation(skin+"_Run"):
			var imported:=player.get_animation_library(&"")
			var poses:=AnimationLibrary.new()
			for tag:String in imported.get_animation_list():
				var gait:=skin+"_"+tag
				poses.add_animation(tag,limbs.get_animation(gait) if limbs.has_animation(gait) else imported.get_animation(tag))
			player.remove_animation_library(&"")
			player.add_animation_library(&"",poses)
	for clip:String in ["Idle","Walk","Run"]:
		if player.has_animation(clip):
			var shared:=player.get_animation(clip)
			if shared.loop_mode!=Animation.LOOP_LINEAR:shared.loop_mode=Animation.LOOP_LINEAR
	for part:MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		for n in LEVELS:
			for id:String in [n,"Barding"+n]:
				if part.name==id:
					surfaces[id]=part
					part.layers=5
					part.extra_cull_margin=1.47
					part.visible=false
	assert(surfaces.has("Near"))
	if kind!="tiger" or hero_shape:
		_mark=Mark.NATURAL
	elif _corded:
		_bell=TigerBell.new()
		rig.add_child(_bell)
		_bell.bind_collar(rig)
	detail(0)

func _material(simplified:bool) -> ShaderMaterial:
	var form:=0
	if hero_shape:
		if kind=="dragon":form=1
		elif kind=="tiger":form=2
	# Reserve both LOD keys for each form in the shared herd material cache.
	var key:=Vector4i(team,colorway,(form+3*int(_mark))*2+int(simplified),roundi(aura*10.))
	if _gust:key.z+=24
	if key not in materials:
		var mat:=ShaderMaterial.new()
		mat.shader=WIND_COAT if _gust else COAT
		mat.set_shader_parameter("dye",COLORS[team])
		mat.set_shader_parameter("bay",PIGMENTS[colorway])
		mat.set_shader_parameter("pale",.731 if colorway==4 else .0)
		mat.set_shader_parameter("comb",COMB)
		mat.set_shader_parameter("hide",HIDE)
		mat.set_shader_parameter("field",simplified)
		mat.set_shader_parameter("hero_form",form)
		mat.set_shader_parameter("summon_mark",int(_mark))
		mat.set_shader_parameter("aura",aura)
		materials[key]=mat
	return materials[key]

func detail(value:int) -> void:
	if value==lod:return
	lod=clampi(value,0,2)
	var cloth:=_material(lod>0)
	if _bell:_bell.detail(lod,cloth)
	var key:String=LEVELS[lod]
	for id:String in surfaces:
		var part:MeshInstance3D=surfaces[id]
		part.visible=id==key or (armor and id=="Barding"+key)
		if part.visible:
			part.material_override=cloth
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON

# Instance data is independent of the shared wet-coat material. Set it on
# the current detail mesh even if the camera crossed a LOD boundary.
func gust(wind:float)->void:
	if _gust and lod>=0:
		var part:MeshInstance3D=surfaces.get(LEVELS[lod])
		if part:part.set_instance_shader_parameter("gust_hide",wind)


func sample(clip:String,elapsed:float) -> void:
	if not player.has_animation(clip):clip="Idle"
	if last_action!=clip:
		player.play(clip,.0)
		last_action=clip
	var length:=player.get_animation(clip).length
	player.seek(fposmod(elapsed,length) if clip in ["Walk","Idle","Run"] else clampf(elapsed,.0,length),true)
	shown_at=elapsed
	if _bell:_bell.follow_pose(clip,player.current_animation_position/maxf(.01,length))

## Update only on visible LOD ticks. Crossfades are applied by AnimationPlayer
## so transitional hoof positions and the saddle use the same pose.
func move(clip:String,dt:float,rate:float,offset:float,restart:=false) -> float:
	if not player.has_animation(clip):clip="Idle"
	var duration:=player.get_animation(clip).length
	if last_action!=clip or restart:
		var blend:=.0 if last_action=="" else (.074 if clip in ["Hurt","Fall"] else .126)
		var previous:=last_action
		player.play(clip,blend)
		last_action=clip
		if clip in ["Walk","Run"] or (previous=="" and clip=="Idle"):
			player.seek(duration*offset,false)
		elif restart:
			player.seek(.0,false)
	player.advance(dt*rate)
	shown_at=player.current_animation_position
	var phase:=shown_at/maxf(.01,duration)
	if _bell:_bell.follow_pose(clip,phase)
	return phase

func joint(label:String) -> Transform3D:
	var idx:=rig.find_bone(label)
	return rig.global_transform*rig.get_bone_global_pose(idx) if idx>=0 else global_transform
