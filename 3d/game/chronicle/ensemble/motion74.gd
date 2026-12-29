extends RefCounted
## Existing gait and costume data group models before weapon-specific direction.
## The first word is the lead model used in the studio, followed by compatible rigs.
const GROUPS:={
	"an_daoquan":["scholar",
		"cai_jiu","chai_jin","chai_jin_officer","fan_rui","huangfu_duan",
		"jiang_jing","lao_duguan","pei_xuan","song_qing","xiao_rang",
		"zhu_wu","zhu_zhaofeng"],
	"bai_sheng":["carried","hn_bai_sheng","li_li","zhang_qing_cai","zhu_fu"],
	"bound_deng_fei":["bound",
		"bound_huang_xin","bound_qin_ming","bound_shi_qian","bound_shi_xiu","bound_wang_ying",
		"bound_yang_lin"],
	"cai_qing":["bow",
		"kong_ming","li_ying","ou_peng","xie_zhen","yang_chun"],
	"dai_zong_rescued":["none","daming_rescued_lu_junyi","shi_en_recovery","song_jiang_rescued"],
	"deng_fei":["pair",
		"luan_tingyu","mei_zhan","qin_ming","sun_li","sun_xin"],
	"dong_chao":["cudgel","man_rider","xue_ba"],
	"du_xing":["blade",
		"duan_jingzhu","eidolon","hn_chao_gai","hn_gongsun_sheng","hn_wu_yong",
		"hou_jian","huang_xin","jing_zhong","kong_liang","lei_heng",
		"li_congji","lu_qian","peng_qi","shi_en","xuan_zan",
		"yang_xiong","zhang_tuanlian","zheng_tianshou","zhu_gui","zhu_hu"],
	"gao_qiu":["scholar"],
	"gong_ren":["cudgel","guan_laozi"],
	"gongsun_sheng":["daoist"],
	"gou_lian":["hook"],
	"guan_bomber":["carried"],
	"guan_dao":["shield"],
	"guan_musket":["fire"],
	"guan_qi":["mounted",
		"camel_rider","guan_jingqi","lian_huan_ma","liang_ma","zhu_qi"],
	"guan_sheng":["mounted",
		"duan_pengju","gong_wang","guo_sheng","han_tao","hao_siwen",
		"lu_fang","shi_wengong","wang_wende","wang_ying","zhou_tong",
		"zhu_long","zhu_tong"],
	"guan_zhanzi":["blade"],
	"guard":["blade","chao_gai","dai_zong","yang_zhi"],
	"hu_sanniang":["twin"],
	"hu_yanzhuo":["pair"],
	"hua_rong":["bow"],
	"imperial":["shield"],
	"jiang_thug":["cudgel","jun_han"],
	"jiao_ting":["fists"],
	"jin_dajian":["scholar","meng_kang"],
	"li_gun":["shield","xiang_chong"],
	"li_jun":["blade",
		"bao_xu","cai_fu","cao_zheng","ding_desun","hn_liu_tang",
		"hn_ruan_xiaoer","hn_ruan_xiaoqi","hn_ruan_xiaowu","mu_chun","mu_hong",
		"ruan_brother","tong_wei","yan_shun","zhang_shun","zou_yuan"],
	"li_kui":["axes"],
	"li_kui_jiangzhou":["axes"],
	"liang_dao":["blade","yu_hou","zhu_keke"],
	"liang_gong":["bow","guan_gong","zhu_gong"],
	"liang_qiang":["lance"],
	"lin_chong":["lin_chong"],
	"lin_chong_prisoner":["bound",
		"dai_zong_bound","daming_bound_lu_junyi","gao_qiu_captured","lin_chong_bound","song_jiang_bound"],
	"liu_tang":["blade","jiang_menshen","ruan_xiaoer","ruan_xiaowu"],
	"lou_luo":["basket"],
	"lu_junyi":["lu_junyi"],
	"lu_zhishen":["ritual"],
	"ruan_xiaoqi":["oar"],
	"shan_tinggui":["oar","tong_meng","zhang_heng"],
	"shi_jin":["cudgel",
		"shi_yong","tao_zongwang","treant","xue_yong","zou_run"],
	"shi_qian_lantern":["carried"],
	"skeleton":["bow"],
	"song_jiang":["scholar"],
	"sun_erniang":["twin","dong_ping","ma_lin","shi_qian","shi_xiu"],
	"suo_chao":["axes"],
	"tang_long":["fire","ling_zhen"],
	"tong_guan":["scholar"],
	"villager":["none",
		"hook_training_dummy","zhu_wounded_deng_fei","zhu_wounded_huang_xin","zhu_wounded_qin_ming","zhu_wounded_shi_qian",
		"zhu_wounded_shi_xiu","zhu_wounded_wang_ying","zhu_wounded_yang_lin"],
	"wang_dingliu":["bow"],
	"wang_huan":["lance",
		"chen_da","du_qian","li_zhong","song_wan","wen_da",
		"yang_lin","yu_baosi"],
	"wei_dingguo":["fire"],
	"wu_song":["twin"],
	"wu_song_mengzhou":["fists","jiang_menshen_fists"],
	"wu_yong":["scholar"],
	"xu_ning":["hook","li_yun","xie_bao","xu_jing","yang_wen"],
	"yan_qing":["twin","gu_dasao"],
	"yue_he":["scholar","yue_he_officer"],
	"zhang_qing":["carried"],
	"zhu_biao":["bow","xiang_yuanzhen","zhang_kai"],
}
# Different scabbards and lower garments need their own reach. Keep
# GROUPS as the authority for family, weapon style, and the other clips.
const MARCH82:=["chai_jin","dong_ping","lei_heng","li_jun","li_ying","mu_hong",
	"ruan_brother","ruan_xiaoer","ruan_xiaowu","shi_jin","shi_xiu","suo_chao",
	"xie_zhen","yang_xiong","zhu_tong"]
const BRACED:=["lance","hook","oar","lin_chong","lu_junyi","ritual","fire"]
const SOLOS:={
	"lu_junyi":["Idle","Attack","Cast"],
	"guan_sheng":["Idle","Attack","Cast"],
	"qin_ming":["Idle","Attack","Cast"],
	"li_kui_jiangzhou":["Idle","Attack","Cast"],
	"wu_song_mengzhou":["Idle","Attack","Cast"],
	"jiang_menshen_fists":["Idle","Attack","Cast"],
	"hu_sanniang":["Idle","BasicStrike","CrimsonLoop","SilkExchange","SilkSnare"],
	"hu_yanzhuo":["Idle","BasicStrike","IronChain","ThunderLord","ThunderPair"],
	"gao_qiu":["Idle","BasicStrike","ArrowOrder","Vanguard","WarBeat"],
	"shi_wengong":["Idle","BasicStrike","HalberdArc"],
	"jiang_menshen":["Idle","BasicStrike","MountainFall"],
	"liu_tang":["Idle","Attack","Cast"],
	"chao_gai":["Idle","Attack","Cast"],
	"yang_zhi":["Idle","Attack","Cast"],
	"dai_zong":["Idle","Attack","Cast"],
	"hn_liu_tang":["Idle","Attack","Cast"],
	"hn_chao_gai":["Idle","Attack","Cast"],
	"hn_wu_yong":["Idle","Attack","Cast"],
	"hn_gongsun_sheng":["Idle","Attack","Cast"],
	"gongsun_sheng":["Idle","Cast","BasicStrike","Cloudburst","FrostWall","BeastCall","DragonSeal"],
	"lin_chong":["Idle","BasicStrike","SpearRush","SpearGuard","SpearCounter","SpearFinish","Challenge"],
	"hua_rong":["Idle","BasicStrike","SkyStep","ArrowRain","PinShot","FarShot"],
	"song_jiang":["Idle","BasicStrike","Rally","Banner","FireOrder","Edict"],
	"li_kui":["Idle","BasicStrike","AxeOrbit","AxeCharge","BloodFury"],
	"wu_yong":["Idle","Attack","Cast"],
	"lu_zhishen":["Idle","Attack","Earthstrike","ZenCharge","MountainSlam"],
	"wu_song":["Idle","BasicStrike","TigerCall","TwinBlades","DrunkenGod"],
}
const River=preload("res://chronicle/ensemble/river155.gd")
static var _leaders:Dictionary={}
static var _books:Dictionary={}
static var _variations:Dictionary={}
const LOWER:=[&"Root",&"Hips",&"Knot",&"RobeBack",&"RobeBackEnd",&"RobeFront",&"RobeFrontEnd",
	&"Thigh.L",&"Thigh.R",&"Calf.L",&"Calf.R",&"Foot.L",&"Foot.R",&"Hem.L",&"Hem.R",&"Skirt.L",&"Skirt.R"]

static func book(style:String) -> String:
	if style in BRACED or style=="mounted":return "shaft"
	if style in ["blade","shield","cudgel"]:return "guard"
	if style in ["twin","axes","pair","bow","fists"]:return "arms"
	return "travel"

static func leader(role:String) -> String:
	if _leaders.is_empty():
		for lead:String in GROUPS:
			_leaders[lead]=lead
			var members:Array=GROUPS[lead]
			for i in range(1,members.size()):_leaders[members[i]]=lead
	return _leaders.get(role,"")

## Soles and hem clearances differ by up to 6 mm between the source LODs.
## Combine the imported lower half with the authored upper track once per
## live model. Copying native tracks preserves their original timing.
static func _fit_feet(upper:Animation,base:Animation) -> Animation:
	var result:=Animation.new()
	result.length=upper.length
	result.step=upper.step
	result.loop_mode=upper.loop_mode
	for i in base.get_track_count():
		if base.track_get_path(i).get_subname(0) in LOWER:base.copy_track(i,result)
	for i in upper.get_track_count():
		if upper.track_get_path(i).get_subname(0) not in LOWER:upper.copy_track(i,result)
	return result

static func _resident(model:String) -> AnimationLibrary:
	if model in _variations:
		return _variations[model].get_ref()
	return null

## The caller holds the returned reference for as long as this roster needs
## it. Read the packed GLB library without instantiating a character or a mesh.
static func warm(model:String,source:PackedScene=null) -> AnimationLibrary:
	var ready:=_resident(model)
	if ready:return ready
	var role:=model.get_file().trim_suffix("_field").trim_suffix("_far")
	role={"gongsun":"gongsun_sheng","linchong":"lin_chong","liutang":"liu_tang"}.get(role,role)
	if leader(role).is_empty():return null
	var path:="res://models/"+model+".glb"
	if not source:
		if not ResourceLoader.exists(path):return null
		source=load(path) as PackedScene
	if not source or source.resource_path!=path:return null
	var state:=source.get_state()
	for i in state.get_node_count():
		if state.get_node_type(i)!=&"AnimationPlayer":continue
		for j in state.get_node_property_count(i):
			if state.get_node_property_name(i,j)!=&"libraries/":continue
			var imported:=state.get_node_property_value(i,j) as AnimationLibrary
			if imported:return _assemble(imported,role,model)
	return null

## Live actors keep their native clips. Only the passive lookup tables
## release references when leaving a match.
static func trim_books() -> void:
	_books.clear()
	for model:String in _variations.keys():
		if not _resident(model):_variations.erase(model)

# A rider gripping reins uses the original in-saddle torso and dismount.
# The same costume can be seen on foot, even at the same time in a battle.
# A foot soldier must never inherit the rider's library via the weak cache.
const SEATED155:=["gao_qiu","dong_ping","hu_yanzhuo","hu_sanniang","sun_li","sun_xin",
	"zhu_hu","peng_qi","li_congji","huang_xin","xuan_zan","duan_jingzhu","man_rider",
	"camel_rider","duan_pengju","gong_wang","guan_jingqi","guan_qi","guan_sheng","guo_sheng",
	"han_tao","hao_siwen","lian_huan_ma","liang_ma","lu_fang","shi_wengong","wang_wende",
	"wang_ying","zhou_tong","zhu_long","zhu_qi","zhu_tong"]

static func install(player:AnimationPlayer,role:String,model:String,riding:=false) -> bool:
	var seated:=riding and role in SEATED155
	var token:=model+"@saddle" if seated else model
	var library:=_resident(token)
	if not library:
		library=_assemble(player.get_animation_library(""),role,model,seated)
		if seated and library:_variations[token]=weakref(library)
	return library!=null and player.add_animation_library("March",library)==OK

static func _march_book(role:String,lead:String)->String:
	return "march82" if role in MARCH82 else book(GROUPS[lead][0])

## The same combat clips and rest track as the field actor. Both loading
## surfaces can keep the original resources live until actors bind them.
static func source_files(role:String) -> PackedStringArray:
	var files:=River.source_files(role)
	var lead:=leader(role)
	if (files.is_empty() or role in SEATED155) and not lead.is_empty():
		if role in ["gao_qiu","tong_guan"]:files.append("res://animations/motion74/drum_"+role+".res")
		files.append("res://animations/motion74/"+_march_book(role,lead)+".res")
		if GROUPS[lead][0]=="bow":files.append("res://animations/motion74/string77.res")
		if role in SOLOS:files.append("res://animations/motion74/"+role+".res")
	files.append("res://animations/rest/"+role+".res")
	return files

static func _book(shelf:String) -> AnimationLibrary:
	if not _books.has(shelf):
		var file:="res://animations/motion74/"+shelf+".res"
		if not ResourceLoader.exists(file):return null
		_books[shelf]=load(file) as AnimationLibrary
	return _books[shelf]

static func _assemble(imported:AnimationLibrary,role:String,model:String,original:=false) -> AnimationLibrary:
	var lead:=leader(role)
	if lead.is_empty() or not imported:return null
	if not original:
		var bound:=River.bind(model,imported)
		if bound:
			_variations[model]=weakref(bound)
			return bound
	var label:=role if role in MARCH82 else lead
	var source:=_book(_march_book(role,lead))
	if not source:return null
	var library:=AnimationLibrary.new()
	var adjusted:=model.ends_with("_field") or model.ends_with("_far")
	for tag:String in ["Walk","Run"]:
		if not source.has_animation(label+"_"+tag) or not imported.has_animation(tag):return null
		var motion:=source.get_animation(label+"_"+tag)
		if not is_equal_approx(motion.length,imported.get_animation(tag).length):return null
		if adjusted:motion=_fit_feet(motion,imported.get_animation(tag))
		library.add_animation(tag,motion)
	if role in SOLOS:
		var solo:=_book(role)
		var variant:="_field" if model.ends_with("_field") else ("_far" if model.ends_with("_far") else "")
		for tag:String in SOLOS[role]:
			if not solo or not solo.has_animation(tag+variant) or not imported.has_animation(tag):continue
			var motion:=solo.get_animation(tag+variant)
			var base:=imported.get_animation(tag)
			if not is_equal_approx(motion.length,base.length):continue
			library.add_animation(tag,motion)
	const Drum=preload("res://chronicle/ensemble/drum77.gd")
	if role in Drum.LEAD:
		Drum.apply(role,model,library,imported,_book("drum_"+role))
	if GROUPS[lead][0]=="bow":
		const StringSeat=preload("res://chronicle/ensemble/archery77.gd")
		StringSeat.apply(model,library,imported,_book("string77"))
	if original:return library
	_variations[model]=weakref(library)
	return library

## Both cycles start on the left. A sprint rolls onto the leading foot
## faster, then spends longer in flight. Map each half-cycle monotonically.
static func stride_phase(prior:String,target:String,u:float,fallback:float) -> float:
	if not ((prior=="Walk" and target=="Run") or (prior=="Run" and target=="Walk")):return fallback
	var drift:=.024*(1.-cos(u*TAU*2.))
	return fposmod(u+(drift if target=="Walk" else -drift),1.)

## The fast wind-up of a fan or a paired blade should be legible before
## extension. A staff lifted from the floor needs longer to change grip.
static func approach(role:String,prior:String,target:String,fade:float) -> float:
	if target=="Attack2" and role in SOLOS:target="BasicStrike" if "BasicStrike" in SOLOS[role] else "Attack"
	if role not in SOLOS or target not in SOLOS[role]:return fade
	if prior not in ["Idle","Rest","Walk","Run","Hurt"]:return fade
	if target in ["Attack","BasicStrike"]:
		if prior=="Rest":return .204
		if role=="lu_zhishen":return .108 if prior=="Idle" else .154
		if role=="wu_yong":return .152 if prior=="Idle" else .18
		return .191 if prior=="Idle" else .23
	if target in ["Idle","Cast"]:return fade
	if prior=="Idle":return .118 if target in ["ZenCharge","DrunkenGod"] else .164
	if prior=="Rest":return .174
	return fade

## A native Transition only retains its last input on interruption.
## Capture the current composite once, including prop visibility and the
## translated drape. There is no per-frame bone pass during the new blend.
## Each Field library is local to an actor. Finger rigs and battle LODs can have
## different counts and different ordering even when they share the same clip.
class JoinLayout:
	var owner_id: int
	var bones := PackedStringArray()
	var moving := PackedInt32Array()
	var held := PackedInt32Array()

	func _channel(pose: Animation, kind: Animation.TrackType, bone: String, value: Variant) -> void:
		var track := pose.add_track(kind)
		pose.track_set_path(track, NodePath("Human/Skeleton3D:" + bone))
		pose.track_insert_key(track, .0, value)

	func build(rig: Skeleton3D, role := "") -> Animation:
		var pose := Animation.new()
		pose.length = 1.
		owner_id = rig.get_instance_id()
		for i in rig.get_bone_count():
			var bone := rig.get_bone_name(i)
			bones.append(bone)
			_channel(pose, Animation.TYPE_ROTATION_3D, bone, Quaternion.IDENTITY)
			if bone in [&"Root",&"Hips",&"Chest",&"Ritual",&"Hilt",&"Sleeve.R",&"Sleeve.L",&"RobeBackEnd",&"Hem.L",&"Hem.R"]:
				moving.append(i)
			elif role=="lu_zhishen" and bone in [&"Fingers.L", &"Fingers.R", &"Hand.L"]:
				# 禅杖袖口与指根含局部位移。切模型时与旋转一起接过来。
				moving.append(i)
			elif role in ["hua_rong","zhang_qing"] and bone==&"RobeFront":
				# 起跳时前摆随抬腿让开，换档不能提前落回腿上。
				moving.append(i)
			if bone==&"Ritual" or bone==&"Hilt": held.append(i)
		for i in moving:
			_channel(pose, Animation.TYPE_POSITION_3D, bones[i], Vector3.ZERO)
		for i in held:
			_channel(pose, Animation.TYPE_SCALE_3D, bones[i], Vector3.ONE)
		return pose

	func sample(source: Skeleton3D, dest: Skeleton3D, pose: Animation) -> void:
		var same := source == dest
		var n := bones.size()
		pose.set_block_signals(true)
		# On LOD handoff, only the bones with matching names inherit a pose.
		# A newly visible joint keeps its own already-sampled pose.
		for i in n:
			var idx := i if same else source.find_bone(bones[i])
			pose.track_set_key_value(i, 0, source.get_bone_pose_rotation(idx) if idx >= 0 else dest.get_bone_pose_rotation(i))
		for i in moving:
			var idx := i if same else source.find_bone(bones[i])
			pose.track_set_key_value(n, 0, source.get_bone_pose_position(idx) if idx >= 0 else dest.get_bone_pose_position(i))
			n += 1
		for i in held:
			var idx := i if same else source.find_bone(bones[i])
			pose.track_set_key_value(n, 0, source.get_bone_pose_scale(idx) if idx >= 0 else dest.get_bone_pose_scale(i))
			n += 1
		pose.set_block_signals(false)


static func capture(rig: Skeleton3D, library: AnimationLibrary, dest: Skeleton3D = null, role := "") -> void:
	if not dest: dest = rig
	var layout: JoinLayout = library.get_meta(&"_join_layout") if library.has_meta(&"_join_layout") else null
	if not layout or layout.owner_id != dest.get_instance_id() or not library.has_animation(&"Join"):
		layout = JoinLayout.new()
		var pose := layout.build(dest, role)
		layout.sample(rig, dest, pose)
		if library.has_animation(&"Join"): library.remove_animation(&"Join")
		library.add_animation(&"Join", pose)
		library.set_meta(&"_join_layout", layout)
	else:
		layout.sample(rig, dest, library.get_animation(&"Join"))
