extends RefCounted
## 演武仅占用专用文件，不走战役或驻守奖章、难度、解锁与战局目录。
const Journal=preload("res://chronicle/archive/journal.gd")
const Roster=preload("res://chronicle/exercise/roster.gd")
const Sparring=preload("res://chronicle/exercise/sparring.gd")
const SLOT:=Journal.EXERCISE
const ID:="wind_exercise"
const EDITION:=1

static func exists()->bool:
	return FileAccess.file_exists(Journal.file_for(SLOT)) or FileAccess.file_exists(Journal.file_for(SLOT,true))

static func read(backup:=false)->Dictionary:
	var save:=Journal.load_file(Journal.file_for(SLOT,backup))
	if save.is_empty() or save.get("exercise")!=EDITION:return {}
	if save.options.get("id")!=ID or save.world.get("level")!=ID:return {}
	if not save.options.get("model") is String or not Roster.combatant(save.options.model):return {}
	var fields:Variant=save.world.get("scenario")
	if not fields is Dictionary or fields.get("guest_id")!=Roster.identity(save.options.model):return {}
	if not fields.get("step") is int or fields.step<0 or fields.step>4:return {}
	# 新选项随关卡字段保存，旧档没有这些键，读入后由关卡补齐客将。
	if not fields.get("zero_cooldown",false) is bool:return {}
	var count:Variant=fields.get("hero_count",2)
	if not count is int or count<1 or count>Sparring.MAX_FOES:return {}
	var cursor:Variant=fields.get("rival_cursor",0)
	if not cursor is int or cursor<0:return {}
	if fields.has("zero_cooldown") and fields.guest_id in Roster.STORY_HEROES:return {}
	if not save.options.get("seed") is int:return {}
	return save

static func save(stage)->Dictionary:
	if not stage or not stage.ready_for_orders or stage.released or stage.battle.level.id()!=ID:
		return {"ok":false,"message":"演武尚未开始。"}
	var b=stage.battle
	if b.phase!=b.Phase.FIGHT or b.sealed or not b.gameplay_rng_fault().is_empty():
		return {"ok":false,"message":"只能在演武中保存进度。"}
	var writer=load("res://chronicle/archive/snapshot.gd").new(b)
	var world:Dictionary=writer.capture()
	if world.is_empty():
		print("EXERCISE ",writer.problem)
		return {"ok":false,"message":"当前战局暂时无法保存，旧进度仍保留。"}
	var stamp:=Time.get_datetime_string_from_system(false,true).left(16)
	var meta:={"id":ID,"stamp":stamp,"title":b.level.display_title(),"elapsed":b.time_played,
		"timestamp":Time.get_unix_time_from_system(),"note":b.level.hint()}
	var opts:={"id":ID,"seed":b.run_seed,"model":b.level.guest_id}
	var record:={"run":"wind-"+str(b.run_seed),"meta":meta,"exercise":EDITION,
		"world":world,"camera":stage.eye.state(),"options":opts}
	var rejected:=""
	var path:=Journal.file_for(SLOT)
	if FileAccess.file_exists(path) and read().is_empty():
		rejected=FileAccess.get_sha256(path)
	if not Journal.write(SLOT,record,rejected):
		return {"ok":false,"message":"写入演武进度失败，请检查磁盘空间。"}
	return {"ok":true,"message":"演武进度已保存","stamp":stamp}
