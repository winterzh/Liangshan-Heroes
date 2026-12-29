extends Node3D
## A shared animation controller. Position, turning and terrain projection belong to the caller.

const CLIPS := ["Idle", "Walk", "Run", "Attack", "Hurt", "Fall", "Cast"]
## Work meshes share two costume bones. The active state chooses the visible load.
const WORK_PROPS := {
	"MineGold": "WorkMine", "FellTree": "WorkWood",
	"Build": "WorkBuild", "Repair": "WorkRepair",
	"CarryOre": "WorkOre", "HoldOre": "WorkOre",
	"CarryTimber": "WorkTimber", "HoldTimber": "WorkTimber",
}
## The figure owns the cast clock. Keep names stable across the three meshes.
const DEFENSE_FORMS := {
	"gong_blackrain": "Cloudburst", "gong_icewall": "FrostWall",
	"gong_slow": "BeastCall", "gong_dragon": "DragonSeal",
	"hua_blink": "SkyStep", "hua_rain": "ArrowRain",
	"hua_pin": "PinShot", "hua_blade": "FarShot",
	"song_rally": "Rally", "song_banner": "Banner",
	"song_fire": "FireOrder", "song_lead": "Edict",
	"li_axes": "AxeOrbit", "li_charge": "AxeCharge", "li_fury": "BloodFury",
	"wu_tigers": "TigerCall", "wu_wine": "WineBowl",
	"wu_blades": "TwinBlades", "wu_drunkgod": "DrunkenGod",
	"lin_thrust": "SpearRush", "lin_sweep": "SpearGuard",
	"lin_counter": "SpearCounter", "lin_finish": "SpearFinish", "lin_chrono": "Challenge",
	"guan_barrage": "ArrowOrder", "guan_charge": "Vanguard", "guan_rally": "WarBeat", "guan_fury": "LastStand",
	"shi_spear": "HalberdArc", "tong_drums": "MarshalOrder",
	"hu_yanzhuo_q": "ThunderPair", "hu_yanzhuo_e": "IronChain", "hu_yanzhuo_r": "ThunderLord",
	"zhang_stone": "StoneCast", "zhang_qing_q": "StoneFlash", "zhang_qing_w": "StoneRain", "zhang_qing_e": "MoonLeap", "zhang_qing_r": "MoonVeil",
	"luan_smash": "IronWheel", "jiang_smash": "MountainFall",
	"hu_sanniang_q": "CrimsonLoop", "hu_sanniang_w": "SilkSnare", "hu_sanniang_r": "SilkExchange",
	"wei_dingguo_q": "BurningOil", "wei_dingguo_w": "FlareBurst", "wei_dingguo_e": "FireflyRoad", "wei_dingguo_r": "FireCord",
	"shan_tinggui_q": "RainCircle", "shan_tinggui_w": "StormChain", "shan_tinggui_r": "StormEye",
	"ling_zhen_q": "SkyRoar", "ling_zhen_w": "Clockwork", "ling_zhen_e": "BlastWave", "ling_zhen_r": "TowerOrder",
	"han_tao_q": "VictoryLine", "han_tao_e": "Terror", "han_tao_r": "SpiritField",
	"peng_qi_q": "HookPull", "peng_qi_w": "VenomCycle", "peng_qi_r": "RendingArc",
	"gong_wang_q": "SwarmLine", "gong_wang_w": "Curse", "gong_wang_e": "SoulDraw", "gong_wang_r": "NightMarch",
	"ding_desun_q": "FireRoar", "ding_desun_e": "RedOath", "ding_desun_r": "WildRush",
	"jd_lance": "GovernorArc", "jd_charge": "GovernorCharge",
}
const ROUTINES := [
	"Earthstrike", "ZenCharge", "MountainSlam", "BasicStrike",
	"SpearRush", "SpearGuard", "SpearCounter", "Challenge", "SpearFinish",
	"Cloudburst", "FrostWall", "BeastCall", "DragonSeal",
	"SkyStep", "ArrowRain", "PinShot", "FarShot",
	"Rally", "Banner", "FireOrder", "Edict",
	"AxeOrbit", "AxeCharge", "BloodFury",
	"TigerCall", "WineBowl", "TwinBlades", "DrunkenGod",
	"MineGold", "FellTree", "Build", "Repair",
	"CarryOre", "HoldOre", "CarryTimber", "HoldTimber",
	"ArrowOrder", "Vanguard", "WarBeat", "LastStand",
	"HalberdArc", "MarshalOrder",
	"ThunderPair", "IronChain", "ThunderLord",
	"StoneCast", "StoneFlash", "StoneRain", "MoonLeap", "MoonVeil",
	"IronWheel", "MountainFall",
	"CrimsonLoop", "SilkSnare", "SilkExchange",
	"BurningOil", "FlareBurst", "FireflyRoad", "FireCord",
	"RainCircle", "StormChain", "StormEye",
	"SkyRoar", "Clockwork", "BlastWave", "TowerOrder",
	"VictoryLine", "Terror", "SpiritField",
	"HookPull", "VenomCycle", "RendingArc",
	"SwarmLine", "Curse", "SoulDraw", "NightMarch",
	"FireRoar", "RedOath", "WildRush",
	"GovernorArc", "GovernorCharge",
]
const LABELS := ["待机", "行走", "奔跑", "攻击", "受击", "倒地", "祭风"]

var avatar: Node3D
var rig: Skeleton3D
var player: AnimationPlayer
var tree: AnimationTree
var blend: AnimationNodeTransition
var restart_track: AnimationNodeAnimation
var on_restart_track := false
var blending := 0.0
var clip := ""
var elapsed := 0.0
var duration := 1.0
var paused := false
var preview_loop := false
var tempo := 1.0
var uses_tree := true
var clip_lengths := {}
var key := ""
var available:Array=CLIPS.duplicate()
var work_props: Array[MeshInstance3D] = []
const Presence := preload("res://chronicle/ensemble/presence.gd")
const Motion74 := preload("res://chronicle/ensemble/motion74.gd")
const Eyelids := preload("res://chronicle/ensemble/eyelids.gd")
var eyelids: Eyelids
const Plume77 := preload("res://chronicle/ensemble/plume77.gd")
var plume: Plume77
const Flask90 := preload("res://chronicle/ensemble/vessel90.gd")
var flask:Flask90
var marching:=false
var _motion_role:=""
const Anchor155:=preload("res://chronicle/ensemble/anchor155.gd")
var anchor155:Anchor155
var contact155:=.0
const Gestures83=preload("res://chronicle/ensemble/gestures83.gd")
const Scholars92=preload("res://chronicle/ensemble/scholars92.gd")
var fingers:Gestures83
const GripArc82=preload("res://chronicle/ensemble/grip_arc82.gd")
var _arc_from:=""
var _arc_duration:=.0
var presence: Presence
var rest_role: String
var rest_dress: Presence.COSTUME

## Portraits use the procedural routine. Field units play its shared native
## animation, leaving the original Idle available for brief combat pauses.
func set_presence(role: String = "", enabled: bool = true) -> void:
	# A campaign costume can share a combat identity with a different prop.
	if key.begins_with("ensemble/"):
		role = key.get_file().trim_suffix("_field").trim_suffix("_far")
	if presence:
		if enabled and presence.key == role:
			return
		presence.show(false)
		presence = null
		if anchor155:anchor155.gallery=false
		if clip == "Idle":
			elapsed = elapsed / duration * float(clip_lengths[clip])
			duration = clip_lengths[clip]
	if not enabled or not rig or not role:
		return
	var display := Presence.new()
	if not display.prepare(avatar,rig,role):
		return
	presence = display
	if anchor155:anchor155.gallery=true
	if clip == "Idle":
		elapsed = elapsed / duration * display.period
		duration = display.period
		display.show(true)
		display.sample(elapsed/duration)
		if fingers:fingers.sample(self)

func _install_motion(field:bool,riding:bool) -> void:
	var role:=key.get_file().trim_suffix("_field").trim_suffix("_far")
	role={"gongsun":"gongsun_sheng","linchong":"lin_chong","liutang":"liu_tang"}.get(role,role)
	marching=Motion74.install(player,role,key,riding)
	if marching:_motion_role=role
	if marching:
		player.deterministic=true
		var motion_book:=player.get_animation_library("March")
		if motion_book.has_animation("Walk") and motion_book.get_animation("Walk").has_meta(&"river155"):
			var family:String=Motion74.GROUPS[Motion74.leader(role)][0]
			var basic:="BasicStrike" if motion_book.has_animation("BasicStrike") and role!="tong_guan" else "Attack"
			if motion_book.has_animation(basic):
				contact155=float(motion_book.get_animation(basic).get_meta(&"contact155",.0))
			if role=="song_jiang":family=role
			if family in ["song_jiang","ritual","bow","cudgel","fire","lin_chong","lu_junyi","lance","hook","oar","mounted"]:
				anchor155=Anchor155.new(rig,family,motion_book,role)
	if not field:return
	var path:="res://animations/rest/"+role+".res"
	if not ResourceLoader.exists(path):return
	var motion:Animation
	if marching:
		var march:=player.get_animation_library("March")
		if march.has_meta(&"field_rest"):motion=march.get_meta(&"field_rest") as Animation
	if not motion:motion=load(path) as Animation
	if not motion:return
	var library:=AnimationLibrary.new()
	library.add_animation("Rest",motion)
	player.add_animation_library("Field",library)
	# Imported attacks omit constant channels. Restore their bind values when
	# leaving a gesture, including the scale of a hidden held object.
	player.deterministic=true
	available.append("Rest")
	rest_role=role

func _track(tag:String) -> StringName:
	if marching and player.has_animation("March/"+tag):return StringName("March/"+tag)
	return &"Field/Rest" if tag=="Rest" else StringName(tag)

func setup(which: String, use_tree: bool = true, field: bool = false, riding: bool = false) -> void:
	key = which
	uses_tree = use_tree
	var path := "res://models/%s.glb" % which
	avatar = (load(path) as PackedScene).instantiate() as Node3D
	add_child(avatar)
	preload("res://scripts/pigments.gd").dress(avatar,which)
	rig = avatar.find_child("Skeleton3D", true, false) as Skeleton3D
	if rig and rig.find_bone("DigitIndex1.R")>=0:
		fingers=Scholars92.new() if rig.has_meta(&"palms92") else Gestures83.new()
		fingers.attach(rig)
	if Plume77.supports(which, rig):
		plume = Plume77.new()
		plume.attach(self, rig, which)
	if rig and which in ["ensemble/wu_song_mengzhou","ensemble/wu_song_mengzhou_field","ensemble/wu_song_mengzhou_far"]:
		flask=Flask90.new()
		flask.attach(self,rig)
	if Eyelids.supports(which):
		var lids := Eyelids.new()
		if lids.setup(self,rig,which,field):eyelids=lids
	player = avatar.find_child("AnimationPlayer", true, false) as AnimationPlayer
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	available = CLIPS.duplicate()
	_install_motion(field,riding)
	clip_lengths.clear()
	work_props.clear()
	if player.has_animation("MineGold"):
		for prop: MeshInstance3D in avatar.find_children("Work*", "MeshInstance3D", true, false):
			work_props.append(prop)
	for optional in ROUTINES:
		if player.has_animation(optional) and optional not in available:
			available.append(optional)
	if marching and player.has_animation("March/Attack2"):available.append("Attack2")
	for tag in available:
		var animation := player.get_animation(_track(tag))
		clip_lengths[tag] = animation.length
		# Clips belong to the shared model. Assigning the same loop mode again
		# emits changed on every existing instance of this soldier or worker.
		if animation.loop_mode != Animation.LOOP_LINEAR and (tag in ["Idle", "Run", "Walk"] or tag in WORK_PROPS):
			animation.loop_mode = Animation.LOOP_LINEAR
	if uses_tree:
		_init_tree()
	play("Idle")

func _init_tree() -> void:
	var graph := AnimationNodeBlendTree.new()
	blend = AnimationNodeTransition.new()
	blend.input_count = available.size()+1
	blend.xfade_time = 0.105
	blend.allow_transition_to_self = true
	graph.add_node("Motion", blend, Vector2(200, 100))
	for i in available.size():
		var track := AnimationNodeAnimation.new()
		track.animation = _track(available[i])
		graph.add_node(available[i], track, Vector2(-10, i * 120))
		blend.set_input_name(i, available[i])
		blend.set_input_reset(i, true)
		if _can_enter(available[i]):
			var entry:String = available[i]+"Entry"
			graph.add_node(entry,AnimationNodeTimeSeek.new(),Vector2(96,i*120))
			graph.connect_node(entry,0,available[i])
			graph.connect_node("Motion",i,entry)
		else:
			graph.connect_node("Motion", i, available[i])
	# Restarting the current Transition input resets it immediately. A single
	# shared alternate input lets a repeated gesture keep the outgoing pose.
	restart_track = AnimationNodeAnimation.new()
	restart_track.animation = "Idle"
	graph.add_node("Replay", restart_track, Vector2(-10,available.size()*120))
	blend.set_input_name(available.size(), "Replay")
	blend.set_input_reset(available.size(), true)
	graph.add_node("ReplayEntry",AnimationNodeTimeSeek.new(),Vector2(96,available.size()*120))
	graph.connect_node("ReplayEntry",0,"Replay")
	graph.connect_node("Motion",available.size(),"ReplayEntry")
	graph.add_node("Time", AnimationNodeTimeSeek.new(), Vector2(420, 100))
	graph.connect_node("Time", 0, "Motion")
	graph.connect_node("output", 0, "Time")
	tree = AnimationTree.new()
	add_child(tree)
	tree.tree_root = graph
	if marching or not rest_role.is_empty():tree.deterministic=true
	tree.anim_player = tree.get_path_to(player)
	tree.root_node = tree.get_path_to(player.get_node(player.root_node))
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	tree.active = true

## Walk can consume a 105 ms blend in just over two frames at 30 Hz. Follow
## its sampled arms together without changing the gait or contact clock.
class BladeReturn:
	const BONES:=[&"UpperArm.R",&"Forearm.R",&"UpperArm.L",&"Forearm.L",
		&"Clavicle.R",&"Hand.R",&"Clavicle.L",&"Hand.L"]
	const LIMIT:=deg_to_rad(840.)
	var indices:=PackedInt32Array()
	var shown:Array[Quaternion]=[]
	var started:=false

	func _init(rig:Skeleton3D,source:BladeReturn=null)->void:
		if source:started=source.started
		for name in BONES:
			var index:=rig.find_bone(name)
			indices.append(index)
			shown.append(source.shown[shown.size()] if source else rig.get_bone_pose_rotation(index))

	func restore(rig:Skeleton3D)->void:
		for i in indices.size():rig.set_bone_pose_rotation(indices[i],shown[i])

	func follow(rig:Skeleton3D,dt:float,clip:String,tempo:float,blending:float)->bool:
		if dt<=.0:
			restore(rig)
			return true
		# At a slow start the original walk already has time to recover.
		# Decide once so a later slowdown cannot release a held pose.
		if not started and (clip!="Walk" or tempo<1.):return false
		started=true
		var step:=LIMIT*dt
		if clip=="Walk":step*=tempo/1.53
		var largest:=.0
		for i in 4:
			largest=maxf(largest,shown[i].angle_to(rig.get_bone_pose_rotation(indices[i])))
		if largest<=step and (clip!="Walk" or blending<=.0001):return false
		for i in indices.size():
			var pose:=rig.get_bone_pose_rotation(indices[i])
			if largest>step:
				pose=shown[i].slerp(pose,step/largest).normalized()
				rig.set_bone_pose_rotation(indices[i],pose)
			shown[i]=pose
		return true

	func release_impact(rig:Skeleton3D,dt:float,recovering:bool)->bool:
		var largest:=.0
		for i in 4:
			largest=maxf(largest,shown[i].angle_to(rig.get_bone_pose_rotation(indices[i])))
		var limit:=deg_to_rad(1200.)*dt
		if largest<=limit or largest<.0001:
			if not recovering:return false
			# 杆尾从高处回落时，最快的姿势变化可能在收招中段。
			for i in indices.size():shown[i]=rig.get_bone_pose_rotation(indices[i])
			return true
		# 两只手沿同一进度回收，保持双手长兵的握位相对稳定。
		var weight:=limit/largest
		for i in indices.size():
			shown[i]=shown[i].slerp(rig.get_bone_pose_rotation(indices[i]),weight).normalized()
		restore(rig)
		return true

var _blade_return:BladeReturn

# Only the presentation layer bends the interpolated path. The unit's
# command, attack clock and each source clip are unchanged.
func _swing_clear()->void:
	if _arc_duration<=.0:return
	if blending<=.0:
		_arc_duration=.0
		return
	GripArc82.apply(rig,_motion_role,_arc_from,clip,clampf(1.-blending/_arc_duration,.0,1.),anchor155)

func _capture_join(source, keep_arc:=false, bow_next:="") -> void:
	# Exclude the saddle and held loads applied after animation sampling.
	if source.fingers:source.fingers.restore()
	if source.uses_tree:source.tree.advance(.0)
	else:source.player.advance(.0)
	# Interruptions start at the visible pose. On a detail swap carry the
	# unmodified blend and the old arc clock across separately instead.
	if not keep_arc:source._swing_clear()
	if source._blade_return:source._blade_return.restore(source.rig)
	var turning:bool=keep_arc and source.anchor155 and source.anchor155.turn
	# A staff lift must inherit the original pole as well as both hands.
	# Fitting it here would steer the new mesh twice during a regrip.
	var lifting:bool=keep_arc and source._arc_duration>.0 and source._motion_role=="lu_zhishen"
	if source.anchor155 and not turning and not lifting:source.anchor155.fit(source.clip)
	if not bow_next.is_empty():source.anchor155.change_bow(source,bow_next)
	Motion74.capture(source.rig,player.get_animation_library("Field"),rig,_motion_role)
	if turning:
		# Carry the visual correction separately from the mixed arrow scale.
		anchor155.turn=Anchor155.BowTurn.new(self,source.anchor155.turn)
		if not rest_dress:
			rest_dress=Presence.COSTUME.new()
			Presence.fit_costume(rest_dress,avatar,rest_role,true)
		rest_dress.show(true)
		source.anchor155.fit(source.clip)
	if uses_tree:
		blend.xfade_time=.0
		on_restart_track=true
		restart_track.animation=&"Field/Join"
		tree.set("parameters/Motion/transition_request","Replay")
		tree.advance(.0)
	else:
		player.stop(true)
		player.play(&"Field/Join",.0)
		player.advance(.0)
	blending=.0

## Keep the current pose across an immediate change of mesh. The next
## controller receives only the unspent fraction, even on rapid zooms.
func inherit_mix(source) -> void:
	if flask and source.flask:
		flask.inherit(source.flask)
	if plume and source.plume:
		plume.inherit(source.plume)
	if source.clip!=clip or rest_role.is_empty() or source.rest_role!=rest_role:return
	if source._blade_return:
		_blade_return=BladeReturn.new(rig,source._blade_return)
		_blade_return.restore(rig)
	if source.blending<=.0001:return
	# seek() has already added the destination's own resting grip. Remove
	# it before applying the old blended pose, or the next sample restores
	# the full resting wrist over a hand still halfway into the gesture.
	if fingers:
		fingers.restore()
		if source.fingers:fingers.inherit(source.fingers)
	_capture_join(source,true)
	_arc_from=source._arc_from
	_arc_duration=source._arc_duration
	blending=source.blending
	if uses_tree:
		blend.xfade_time=blending
		on_restart_track=false
		tree.set("parameters/Motion/transition_request",clip)
		tree.advance(.0)
		var input:=clip+"Entry" if _can_enter(clip) else "Time"
		tree.set("parameters/"+input+"/seek_request",elapsed)
		tree.advance(.0)
	else:
		player.play(_track(clip),blending)
		player.seek(elapsed,true)
	_swing_clear()
	if fingers:fingers.sample(self)
	if anchor155:anchor155.fit(clip)

func phase_from_stride(target:String,fallback:float) -> float:
	return Motion74.stride_phase(clip,target,elapsed/duration,fallback)

func play(which: String, restart: bool = false, instant: bool = false) -> void:
	if clip == which and not restart:
		return
	if fingers:fingers.restore()
	var prior := clip
	var change_bow:=anchor155!=null and anchor155.bow and (anchor155.turn!=null or ((prior=="Rest")!=(which=="Rest")))
	if not instant and not prior.is_empty() and not rest_role.is_empty() and (blending>.0001 or change_bow):
		_capture_join(self,false,which if change_bow else "")
		_blade_return=null
	if instant:
		_blade_return=null
		if anchor155:anchor155.turn=null
	elif prior=="BasicStrike" and which=="Walk" and rest_role=="liang_dao":
		_blade_return=BladeReturn.new(rig)
	if which=="Rest" and not rest_dress:
		rest_dress=Presence.COSTUME.new()
		Presence.fit_costume(rest_dress,avatar,rest_role,true)
		if rest_dress.pole_silk and rest_dress.display and not plume:
			# Some long weapons use Hilt only with the Field/Rest costume.
			# A blend, saddle hand placement or a post-process rotation can
			# move Ritual a metre from its baked Hilt in a single frame.
			plume=Plume77.new()
			plume.attach(self,rig,key,true)
	if rest_dress:
		rest_dress.show(which=="Rest" or (anchor155!=null and anchor155.turn!=null))
		if plume:plume.show_silk(rest_dress.active)
	if presence:
		presence.show(which == "Idle")
	clip = which
	if eyelids:eyelids.change(clip,instant)
	if not work_props.is_empty():
		var active: StringName = WORK_PROPS.get(clip, "")
		for prop in work_props:
			prop.visible = prop.name == active
	elapsed = 0.0
	duration = clip_lengths[which]
	if presence and which == "Idle":
		duration = presence.period
	var fade:=.0 if instant else (.029 if which not in CLIPS else .105)
	if not instant and which=="Cast":
		# The old gesture can still be at full reach, especially on a held
		# channel. Finish well before the common Cast cue at 0.43 seconds.
		fade=.174 if prior=="Cast" else .127
	if not instant and which=="Run" and prior in ["AxeCharge","WildRush"]:
		fade=.166
	if not instant and which not in CLIPS and which not in WORK_PROPS:
		# A second command can arrive at full extension. Keep the moving arm
		# through the next preparation, while preserving the new contact clock.
		if prior not in CLIPS and prior!="":
			fade=.186
		elif which in ["SpearCounter","SpearFinish"] or prior in ["Walk","Run","Attack","Hurt"]:
			fade=.158
		else:
			fade=.043
	if not instant and which=="Rest":
		fade=.36
	elif not instant and prior=="Rest":
		fade=.19 if which in ["Idle","Walk","Run","Fall"] else .135
	if not instant and which in ["Attack","BasicStrike","Attack2"] and prior in ["Walk","Run","Idle","Hurt","Rest"]:
		# Normalize the approach to the weapon clock, without delaying contact.
		fade=minf(.308,duration*.445)
	if not instant and marching:fade=Motion74.approach(_motion_role,prior,which,fade)
	if fingers:fingers.transition(fade)
	_arc_duration=.0
	if marching and fade>.0 and GripArc82.supports(_motion_role,prior,which):
		_arc_duration=fade
		_arc_from=prior
	if uses_tree:
		blend.xfade_time = fade
		blending = blend.xfade_time
		on_restart_track = prior==clip and not instant and not on_restart_track
		if on_restart_track:
			restart_track.animation = _track(clip)
		tree.set("parameters/Motion/transition_request", "Replay" if on_restart_track else clip)
		tree.advance(0.0)
		if instant:
			seek(0.0)
	else:
		blending = fade
		player.play(_track(clip),fade)
		player.seek(0.0, true)
	if _blade_return:_blade_return.restore(rig)
	if presence and clip == "Idle" and not presence.posed:
		presence.sample(.0)
	if fingers:fingers.sample(self)
	if anchor155:anchor155.fit(clip)

func _can_enter(tag:String) -> bool:
	return tag in ["Walk","Run","Attack","Cast"] or (tag not in CLIPS and tag not in WORK_PROPS)

## Enter a reaction or a stride in progress without discarding the outgoing
## gesture. The ordinary seek remains exact for snapshots and LOD restoration.
func enter_at(seconds:float) -> void:
	if blending<=.0 or not _can_enter(clip):
		seek(seconds)
		return
	if fingers:fingers.restore()
	elapsed=clampf(seconds,.0,duration)
	if uses_tree:
		var name_in_tree := "Replay" if on_restart_track else clip
		tree.set("parameters/"+name_in_tree+"Entry/seek_request",elapsed)
		tree.advance(.0)
	else:
		player.seek(elapsed,true)
	_swing_clear()
	if _blade_return:_blade_return.restore(rig)
	if fingers:fingers.sample(self)
	if eyelids:eyelids.seek(clip,elapsed,duration)
	if anchor155:anchor155.fit(clip)

func seek(seconds: float) -> void:
	if fingers:fingers.restore()
	_blade_return=null
	_arc_duration=.0
	elapsed = clampf(seconds, 0.0, duration)
	var cursor := elapsed
	if presence and clip == "Idle":
		presence.restore()
		cursor = elapsed / duration * float(clip_lengths[clip])
	if uses_tree:
		if blending > 0.:
			blend.xfade_time = 0.
			tree.set("parameters/Motion/transition_request","Replay" if on_restart_track else clip)
			tree.advance(0.)
			blending = 0.
		tree.set("parameters/Time/seek_request", cursor)
		tree.advance(0.0)
	else:
		# Seeking a native player alone keeps its old outgoing animation.
		# A direct seek, unlike enter_at(), promises the exact target pose.
		if blending>.0:
			player.stop(true)
			player.play(_track(clip),.0)
			blending=.0
		player.seek(cursor, true)
	if presence and clip == "Idle":
		presence.sample(elapsed/duration)
	if fingers:fingers.sample(self)
	if eyelids:eyelids.seek(clip,elapsed,duration)
	if anchor155:anchor155.fit(clip)

func advance(dt: float) -> void:
	if paused:
		return
	if fingers:fingers.restore()
	var step := dt * tempo
	elapsed += step
	var repeat := clip in ["Idle", "Walk", "Run", "Rest"] or clip in WORK_PROPS
	if elapsed >= duration and (preview_loop or repeat):
		var rest := fmod(elapsed, duration)
		if not repeat:
			play(clip, true)
			seek(rest)
			return
		elapsed = rest
	if presence and clip == "Idle":
		presence.restore()
		step *= float(clip_lengths[clip]) / duration
	if uses_tree:
		if blending > 0. and step > blending:
			tree.advance(blending)
			tree.advance(step-blending)
		else:
			tree.advance(step)
		# AnimationMixer applies the crossfade using the weight at the beginning
		# of the interval. Sample its new weight without advancing the clip.
		if step>.0 and step<=blending:
			tree.advance(.0)
		blending = maxf(0.,blending - step)
	else:
		player.advance(step)
		if blending>.0 and step>.0:
			player.advance(.0)
			blending = maxf(0.,blending-step)
	if presence and clip == "Idle":
		presence.sample(elapsed/duration)
	if _arc_duration>.0:_swing_clear()
	if _blade_return and not _blade_return.follow(rig,dt,clip,tempo,blending):
		_blade_return=null
	if fingers:fingers.sample(self)
	if eyelids:eyelids.advance(clip,elapsed,duration,dt*tempo)
	if anchor155:anchor155.fit(clip)
