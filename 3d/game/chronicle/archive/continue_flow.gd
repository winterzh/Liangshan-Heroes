extends Node
## Only the stage explicitly bound by the main application may capture a live run.
const Sortie=preload("res://chronicle/defense/sortie.gd")
const Journal=preload("res://chronicle/archive/journal.gd")
const Snapshot=preload("res://chronicle/archive/snapshot.gd")
const Folder=preload("res://chronicle/archive/folio.gd")
const Ledger=preload("res://chronicle/archive/ledger.gd")
var _session:=""
var _issued:=false
var _settled:=false
var _terminal_waiting:=false
var _rejected_primary:Dictionary={}
var _locked:=false
var _current:WeakRef
var folder:Control
var latest_error:=""

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS

func scene():
	var current=_current.get_ref() if _current else null
	if not is_instance_valid(current) or current.released or not current.is_inside_tree():return null
	return current

func busy()->bool:
	return _locked

func slots()->Array:
	return Journal.list_slots()

func _classic_record(backup:bool)->Dictionary:
	var data:=Journal.load_file(Journal.file_for(Journal.CLASSIC,backup))
	if data.is_empty() or Sortie.bracket(data.options)!="classic30":return {}
	var closed:Dictionary=Campaign.local_medals.get("seen",{}).get(str(data.get("run","")),{})
	# 新档以本局已结算次数判断是否还可续玩。系统时钟只影响显示。
	if data.meta.has("settlements"):
		if not data.meta.settlements is int or data.meta.settlements<0:return {}
		if data.meta.settlements<int(closed.get("settlements",0)):return {}
	elif float(closed.get("finished",0.))>=float(data.meta.timestamp):return {}
	return data

# The envelope can be intact while the world inside no longer restores.
# Offer the backup only after that exact primary fails, never on a closed run.
func rejected_world(request:Dictionary,checkpoint:Dictionary)->bool:
	var slot:=str(request.get("slot","quick"))
	if checkpoint.is_empty() or request.get("backup",false):return false
	var path:=Journal.file_for(slot)
	if path=="" or not FileAccess.file_exists(path):return false
	var current:=Journal.load_file(path)
	if current.is_empty() or current.run!=checkpoint.run or current.meta!=checkpoint.meta:return false
	_rejected_primary[slot]=FileAccess.get_sha256(path)
	if slot!=Journal.CLASSIC or _classic_record(false).is_empty():return false
	return not _classic_record(true).is_empty()

func defense_continue()->Dictionary:
	# 专用槽同一局胜败后停止推荐。通用手动槽保留，玩家仍可选旧档复盘。
	for backup in [false,true]:
		var record:=_classic_record(backup)
		if record.is_empty():
			# 已成功结算的主档不回退到更早的一场战斗。
			if not backup and not Journal.load_file(Journal.file_for(Journal.CLASSIC)).is_empty():break
			continue
		if not backup and _rejected_primary.has(Journal.CLASSIC) and FileAccess.get_sha256(Journal.file_for(Journal.CLASSIC))==_rejected_primary[Journal.CLASSIC]:
			continue
		var data:Dictionary=record.meta.duplicate(true)
		data.merge({"slot":Journal.CLASSIC,"backup":backup,"valid":true},true)
		return data
	return {}

func classic_available(hud)->bool:
	return hud!=null and is_instance_valid(hud.battle) and Sortie.bracket(hud.battle.options)=="classic30" \
		and hud.battle.level.get_script().resource_path==Campaign.SKIRMISH_SCRIPT

func bind_scene(s,restored:Dictionary)->bool:
	if not s.ready_for_orders:return false
	_current=weakref(s)
	_session=str(restored.get("run",""))
	if _session.is_empty():_session=Crypto.new().generate_random_bytes(16).hex_encode()
	_issued=not restored.is_empty()
	_settled=false
	_terminal_waiting=false
	s.battle.save_handler=save_slot.bind("quick")
	if not restored.is_empty():
		if s.battle.is_armed():Input.set_default_cursor_shape(Input.CURSOR_CROSS)
		if restored.get("upgraded_design",false):
			s.battle.msg(Localize.text("已兼容旧局，原档保留。超额投石车按同路兵组计算。"),10.)
		elif not restored.get("world",{}).has("notes"):
			s.battle.msg(Localize.text("已接续上次战局。"))
		elif not s.battle.hud._info_expanded:
			s.battle.hud._show_info_toast(Localize.text("已接续上次战局。"))
	return true

func reason()->String:
	var stage=scene()
	if not stage or stage.battle.phase!=SagaBattle.Phase.FIGHT:return "开战后可保存。"
	var b:SagaBattle=stage.battle
	if b.sealed or not b.gameplay_rng_fault().is_empty():return "本局已停止，无法写入。"
	if not b.level.allows_checkpoint_save(b):return "当前关卡正处于关键事件，请稍后保存。"
	return ""

func _deny(message:String)->Dictionary:
	latest_error=message
	_locked=false
	return {"ok":false,"message":message}

func save_slot(slot:="quick")->Dictionary:
	if _locked:return {"ok":false,"message":"正在保存。"}
	var denied:=reason()
	if denied!="":return _deny(denied)
	var stage=scene()
	var b:SagaBattle=stage.battle
	if slot==Journal.CLASSIC and not classic_available(b.hud):return _deny("本局可使用快速存档或战局一至三。")
	_locked=true
	# Input, simulation and this capture all execute on the main thread.
	var codec:=Snapshot.new(b)
	var snapshot:=codec.capture()
	if snapshot.is_empty():
		print("CHECKPOINT ",codec.problem)
		return _deny("未能保存当前状态，原档已保留。")
	var opts:Dictionary=stage.options.duplicate(true)
	opts.seed=b.run_seed
	# Current overrides live in world.micro and the saved camera state.
	# Leave defense opening orders intact for same-seed and last-setup retries.
	if not Sortie.active(opts):
		opts.auto_micro_level=Settings.auto_micro_level
		opts.auto_camera=b._autocam_enabled
	var note:=str(b.mission.stage_title) if b.mission else str(b.level.display_subtitle())
	if Sortie.active(opts):note=Sortie.slot_note(b)
	var stamp:=Time.get_datetime_string_from_system(false,true).left(16)
	var entry:={"id":str(opts.id),"title":str(b.level.display_title()),"elapsed":b.time_played,
		"stamp":stamp,"note":note,"timestamp":Time.get_unix_time_from_system()}
	if slot==Journal.CLASSIC:
		entry.settlements=int(Campaign.local_medals.get("seen",{}).get(_session,{}).get("settlements",0))
	var data:={"run":_session,"meta":entry,"world":snapshot,"options":opts,"camera":stage.eye.state()}
	if stage.get("tour"):data.camera["tour"]=stage.tour.bookmark()
	if not Journal.write(slot,data,_rejected_primary.get(slot,"")):return _deny("无法写入存档，请检查磁盘空间。")
	_rejected_primary.erase(slot)
	_issued=true
	latest_error=""
	_locked=false
	return {"ok":true,"message":"战局已保存","stamp":stamp,"slot":slot}

func load_run(request:Dictionary)->Dictionary:
	if _locked:return {}
	var slot:=str(request.get("slot","quick"))
	var backup:=bool(request.get("backup",false))
	if slot==Journal.CLASSIC:
		var active:=defense_continue()
		if active.is_empty():return {}
		if request.has("backup") and backup!=bool(active.backup):return {}
		return _classic_record(bool(active.backup))
	var found:=Journal.load_file(Journal.file_for(slot,backup))
	if found.is_empty() and not request.has("backup"):
		found=Journal.load_file(Journal.file_for(slot,true))
	latest_error="存档不可读取，请检查上次的备份。" if found.is_empty() else ""
	if not found.is_empty() and found.options.get("id")=="custom_defense":
		var converted:=preload("res://chronicle/defense/legacy_design.gd").convert(found.options.get("custom_config"))
		if not converted.is_empty() and found.world.get("scenario") is Dictionary:
			# Never rewrite the old slot while reading. Both selected rules and
			# level-owned future waves must point to the compatible design.
			found.options.custom_config=converted
			found.world.scenario._cfg=converted.duplicate(true)
			found.upgraded_design=true
	return found

func add_save_entry(vb:VBoxContainer,hud)->void:
	var button:=Button.new()
	button.name="OpenJournal"
	button.custom_minimum_size=Vector2(240,44)
	button.text="战局存读"
	button.tooltip_text=Folder.shortcut_help()
	button.visibility_changed.connect(func():button.tooltip_text=Folder.shortcut_help())
	vb.add_child(button)
	vb.move_child(button,2)
	button.pressed.connect(func():open_folder(hud))
	if not classic_available(hud):return
	var save_exit:=Button.new()
	save_exit.name="SaveClassicExit"
	save_exit.text="保存并退出游戏"
	save_exit.tooltip_text="保存到经典 30 波专用续玩槽，校验成功后退出游戏"
	save_exit.custom_minimum_size=Vector2(240,44)
	vb.add_child(save_exit)
	vb.move_child(save_exit,3)
	save_exit.pressed.connect(func():hud._request_pause_action("save_exit"))

func open_folder(hud)->void:
	if _locked or is_instance_valid(folder):return
	var stage=scene()
	if not stage or stage.battle.hud!=hud:return
	hud.hide_pause()
	folder=Folder.new()
	hud.add_child(folder)
	folder.setup(self,hud)
	folder.tree_exiting.connect(_sheet_closed.bind(folder.get_instance_id()),CONNECT_ONE_SHOT)

func _sheet_closed(id:int)->void:
	if is_instance_valid(folder) and folder.get_instance_id()==id:folder=null

func _input(event:InputEvent)->void:
	if not event is InputEventKey or not event.pressed or event.echo or _locked:return
	if is_instance_valid(folder):return
	var stage=scene()
	if not stage or get_tree().paused or stage.battle.phase!=SagaBattle.Phase.FIGHT:return
	if get_viewport().gui_get_focus_owner() is LineEdit:return
	if event.keycode==KEY_S and (event.ctrl_pressed or event.meta_pressed) and not event.alt_pressed:
		get_viewport().set_input_as_handled()
		var result:=save_slot("quick")
		stage.battle.msg(result.message)
	elif event.keycode==KEY_F9 and event.keycode not in Settings.keybinds.values() and not event.ctrl_pressed:
		get_viewport().set_input_as_handled()
		var fallback:=Journal.load_file(Journal.file_for("quick")).is_empty()
		if fallback and Journal.load_file(Journal.file_for("quick",true)).is_empty():
			stage.battle.msg("还没有快速存档。")
			return
		stage.battle._open_pause()
		open_folder(stage.battle.hud)
		if is_instance_valid(folder):folder.confirm("quick","load",fallback)

func history()->Dictionary:
	return Ledger.history(Campaign.local_medals)

func defense_history()->Dictionary:
	return Ledger.defense_history(Campaign.local_medals)

func achievements()->Array:
	return Ledger.medals(Campaign.local_medals,Campaign.LEVELS,Campaign.records)

func settle(stage,result:Dictionary)->void:
	if stage!=scene() or _settled or stage.battle.phase!=SagaBattle.Phase.END:return
	_settled=true
	var info:=Ledger.describe(stage,bool(result.get("won",false)),result.get("record",{}),Campaign)
	var defense:=Sortie.active(stage.options)
	var prepare:=Callable(stage.battle.hud,"prepare_defense_report") if defense else Callable()
	var written:=Campaign.record_finish(info,_session if _issued else "",prepare)
	if not written and defense:
		_terminal_waiting=true
		latest_error="战绩尚未写入磁盘，请检查剩余空间和目录权限。"
		stage.battle.hud.hold_defense_result(retry_terminal.bind(_session))

# The outcome is already in the in-memory ledger. Never tally the match,
# generate another random plan or pay rewards again on a failed disk write.
func retry_terminal(session:String)->bool:
	if not _settled or session!=_session:return false
	if not _terminal_waiting:return true
	if not Campaign.save_prefs():return false
	_terminal_waiting=false
	latest_error=""
	return true
