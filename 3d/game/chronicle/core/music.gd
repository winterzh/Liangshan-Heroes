extends Node
## 关卡只报告战况，配乐独立走播放时钟。读档/换幕不把播放位置写入战局。
## 同一幕的小规模交锋沿用上一段乐句，曲终再换曲。结算不等待尾声。

const AudioPresenter := preload("res://chronicle/core/battle_audio_presenter.gd")
const MenuScore := preload("res://audio/main_theme.gd")
const BASE_DB := -6.5
const CONTACT_WINDOW := 2.6
const RELEASE_SECONDS := 13.0
const SHUTDOWN_DRAIN_MSEC := 120
# 行旅曲、交锋曲、底景。自定义遭遇按地形选底景。
const CHAPTER := {
	"level1": ["reeds", "night", "pines"],
	"level2": ["moon", "surge", "plain"],
	"level3": ["inn", "surge", "pines"],
	"level4": ["title", "cavalry", "plain"],
	"level5": ["reeds", "oath", "reeds"],
	"level6": ["moon", "night", "pines"],
	"level7": ["inn", "night", "pines"],
	"level8": ["title", "oath", "plain"],
}


class Deck:
	var player := AudioStreamPlayer.new()
	var cue := ""
	var pool := ""
	var fade := 0.0
	var started := false

	func has_position() -> bool:
		# Godot 暂停后 playing 为 false，播放头仍在，恢复时不要当成曲终。
		return started and (player.playing or player.stream_paused)


var enabled := true
var user_vol := 1.0
var _master_muted := false
var _shutting_down := false
var _decks: Array[Deck] = []
var _active: Deck
var _tracks := {"calm": [], "battle": [], "victory": [], "defeat": []}
var _cues := {}
var _titles := {}
var _report := {}
var _mood := "calm"
var _chapter := ""
var _owner_id := 0
var _opening := {"calm": "title", "battle": "surge"}
var _last := {}
var _bag := {}
var _rng := RandomNumberGenerator.new()
var _contact := 0.0
var _release := 0.0
var _ended := false
var _transition := 1.0
var _duck_db := 0.0
var _duck_target := 0.0
var _duck_time := 0.0
var _gallery := false
var _gallery_mix := 1.0
var _sfx: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_sfx = get_node_or_null("/root/Sfx")
	if _sfx != null and _sfx.has_signal("emphasis"):
		_sfx.connect("emphasis", _emphasize)
	# 第三路只处理切场尚未结束时的再次换幕或短尾声，静音时暂停解码。
	for i in range(3):
		var deck := Deck.new()
		deck.player.name = "Score%d" % (i + 1)
		deck.player.volume_db = -80.0
		add_child(deck.player)
		_decks.append(deck)
	reload_manifest()
	if OS.get_environment("MUSIC_TEST") == "1":
		print("[music] ", audio_status())


func reload_manifest(path := AudioPresenter.DEFAULT_MANIFEST_PATH, _legacy_sync := false) -> Dictionary:
	if _shutting_down:
		return audio_status()
	for deck in _decks:
		_clear(deck)
	_active = null
	_last.clear()
	_bag.clear()
	var data := AudioPresenter.load_bgm_manifest(path)
	_tracks = data.pools
	_cues = data.cues
	_titles = data.titles
	if path == AudioPresenter.DEFAULT_MANIFEST_PATH and ResourceLoader.exists(MenuScore.PATH):
		var title_track := load(MenuScore.PATH) as AudioStreamOggVorbis
		if title_track:
			# Only the main menu loops. The listening room has its own playhead.
			var theme := title_track.duplicate() as AudioStreamOggVorbis
			theme.loop = true
			_cues[MenuScore.ID] = theme
			_titles[MenuScore.ID] = MenuScore.TITLE
	_report = {
		"manifest_loaded": data.manifest_loaded,
		"commercial_delivery_status": data.commercial_delivery_status,
		"fallback_entries": data.fallback_entries,
	}
	_switch(_mood, true, true)
	return audio_status()


func current_title() -> String:
	return String(_titles.get(_active.cue, "")) if _active != null and _audible() else ""


func catalogue() -> Array:
	var rows: Array = []
	if _cues.has(MenuScore.ID):
		rows.append({"id": MenuScore.ID, "title": MenuScore.TITLE, "pool": "menu", "stream": _cues[MenuScore.ID]})
	for pool in AudioPresenter.BGM_MOODS:
		for cue in _tracks[pool]:
			rows.append({"id": cue, "title": _titles[cue], "pool": pool, "stream": _cues[cue]})
	return rows


func audio_status() -> Dictionary:
	var state := _report.duplicate(true)
	state["mood"] = _mood
	state["chapter"] = _chapter
	state["cue"] = _active.cue if _active != null else ""
	state["position"] = _active.player.get_playback_position() if _active != null else 0.0
	state["gallery"] = _gallery
	state["duck_db"] = _duck_db
	state["decoding"] = 0
	for pool in AudioPresenter.BGM_MOODS:
		state[pool + "_track_count"] = _tracks[pool].size()
		state[pool + "_external"] = not _tracks[pool].is_empty()
		state[pool + "_playing"] = false
		state[pool + "_paused"] = false
	for deck in _decks:
		if not deck.pool.is_empty() and deck.has_position():
			if deck.player.stream_paused:
				state[deck.pool + "_paused"] = true
			else:
				state[deck.pool + "_playing"] = true
				state["decoding"] += 1
	return state


func enter_menu() -> void:
	if _shutting_down:
		return
	var was_playing := _owner_id != 0 or _ended
	_owner_id = 0
	_ended = false
	_chapter = ""
	_contact = 0.0
	_release = 0.0
	_opening = {"calm": "title", "battle": "surge"}
	if is_instance_valid(_sfx):
		_sfx.set_ambience("")
	if was_playing or _mood != "calm":
		_last.clear()
		_bag.clear()
		_switch("calm", false, true)


func owns_scene(instance: int) -> bool:
	return instance == _owner_id


func enter_battle(instance: int, chapter: String, terrain := "") -> void:
	if _shutting_down or instance == _owner_id:
		return
	_owner_id = instance
	_ended = false
	_chapter = chapter
	_contact = 0.0
	_release = 0.0
	_last.clear()
	_bag.clear()
	var bed := "reeds" if terrain in ["water", "marsh", "lake"] else "pines" if terrain in ["forest", "hills", "village"] else "plain"
	var setlist: Array = CHAPTER.get(chapter, ["reeds", "surge", bed])
	_opening = {"calm": setlist[0], "battle": setlist[1]}
	if is_instance_valid(_sfx):
		_sfx.set_ambience(setlist[2])
	_switch("calm", false, true)


func note_contact(instance: int, urgent := false) -> void:
	if _shutting_down or instance != _owner_id or _ended:
		return
	# 一次轻微擦碰不打断行旅。再次命中、主将或营寨受袭才切入战曲。
	if _mood == "battle":
		_release = RELEASE_SECONDS
	elif urgent or _contact > 0.0:
		_release = RELEASE_SECONDS
		_contact = 0.0
		_switch("battle")
	else:
		_contact = CONTACT_WINDOW


func finish_battle(instance: int, victory: bool) -> void:
	if _shutting_down or _ended or instance != _owner_id:
		return
	_ended = true
	_release = 0.0
	_contact = 0.0
	_switch("victory" if victory else "defeat", false, true)


func set_mood(value: String, instant := false) -> void:
	if not _shutting_down and value in ["calm", "battle"]:
		_release = RELEASE_SECONDS if value == "battle" else 0.0
		_switch(value, instant)


func mood() -> String:
	return _mood


func _choose(pool: String, opening: bool) -> String:
	var list: Array = _tracks[pool]
	if list.is_empty():
		return ""
	if opening and _opening.get(pool, "") in list:
		return _opening[pool]
	if not _bag.has(pool) or _bag[pool].is_empty():
		var bag := list.duplicate()
		if bag.size() > 1:
			bag.erase(_last.get(pool, ""))
		_bag[pool] = bag
	var choices: Array = _bag[pool]
	return choices.pop_at(_rng.randi_range(0, choices.size() - 1))


func _clear(deck: Deck) -> void:
	deck.player.stop()
	deck.player.stream_paused = false
	deck.player.stream = null
	deck.player.volume_db = -80.0
	deck.cue = ""
	deck.pool = ""
	deck.fade = 0.0
	deck.started = false


func _switch(pool: String, instant := false, opening := false, advance := false) -> void:
	_mood = pool
	if is_instance_valid(_sfx):
		_sfx.set_battle_mix(pool == "battle")
	# 单池可用时保持有效曲，不循环尝试缺失资源。
	var menu := pool == "calm" and _owner_id == 0 and _cues.has(MenuScore.ID)
	if not menu and _tracks[pool].is_empty():
		pool = "calm" if not _tracks.calm.is_empty() else "battle"
		if _tracks[pool].is_empty():
			return
	var cue := MenuScore.ID if menu else ""
	if not menu and not opening and not advance:
		cue = _last.get(pool, "")
	if cue.is_empty():
		cue = _choose(pool, opening or not _last.has(pool))
	if cue.is_empty():
		return
	var incoming: Deck
	for deck in _decks:
		if deck.cue == cue and deck.has_position() and not advance and (not opening or deck == _active):
			incoming = deck
			break
	if incoming == null:
		for deck in _decks:
			if deck == _active:
				continue
			if incoming == null or deck.fade < incoming.fade or (deck.fade == incoming.fade and deck.pool == pool):
				incoming = deck
		if incoming == null:
			return
		_clear(incoming)
		incoming.pool = pool
		incoming.cue = cue
		incoming.player.stream = _cues[cue]
	_active = incoming
	_last[pool] = cue
	_transition = .48 if pool in ["victory", "defeat"] else .96 if pool == "battle" else 1.85
	if instant:
		for deck in _decks:
			deck.fade = 1.0 if deck == incoming else 0.0
	_apply()


func _audible() -> bool:
	return enabled and user_vol > .0001 and not _master_muted and _gallery_mix > .0001


func _apply() -> void:
	var audible := _audible()
	for deck in _decks:
		var p := deck.player
		if p.stream == null:
			continue
		if not audible or (deck != _active and deck.fade <= 0.0):
			if not p.stream_paused:
				p.volume_db = -80.0
				p.stream_paused = true
			continue
		var gain := sin(deck.fade * PI * .5) * user_vol * _gallery_mix
		var trim := -1.3 if deck.pool == "battle" else -4.0 if _ended and deck.pool == "calm" else 0.0
		p.volume_db = maxf(-80.0, BASE_DB + trim + _duck_db + linear_to_db(maxf(.00001, gain)))
		if p.stream_paused:
			p.stream_paused = false
		if deck == _active and not deck.started:
			p.play()
			deck.started = true


func _process(delta: float) -> void:
	if _shutting_down:
		return
	if not get_tree().paused:
		_contact = maxf(0.0, _contact - delta)
		if _release > 0.0:
			_release = maxf(0.0, _release - delta)
			if _release <= 0.0 and _mood == "battle" and _owner_id != 0 and not _ended:
				_switch("calm")
	_duck_time = maxf(0.0, _duck_time - delta)
	if _duck_time <= 0.0:
		_duck_target = 0.0
	_duck_db = move_toward(_duck_db, _duck_target, delta * (55.0 if _duck_target < _duck_db else 7.5))
	_gallery_mix = move_toward(_gallery_mix, 0.0 if _gallery else 1.0, delta * (6.0 if _gallery else 2.4))
	if _audible() and _active != null:
		for deck in _decks:
			deck.fade = move_toward(deck.fade, 1.0 if deck == _active else 0.0, delta / _transition)
		var player := _active.player
		var left := player.stream.get_length() - player.get_playback_position()
		# 切掉母带尾部的静默，保留厅堂衰减。短测试流完全播完再接。
		if _active.started and not player.stream_paused and (not player.playing or (_active.cue != MenuScore.ID and player.stream.get_length() > 8.0 and left < 1.8)):
			if _mood in ["victory", "defeat"]:
				_switch("calm", false, true)
			else:
				_switch(_active.pool, false, false, true)
	_apply()


func _emphasize(db: float, seconds: float) -> void:
	_duck_target = minf(_duck_target, -absf(db))
	_duck_time = maxf(_duck_time, seconds)


func set_gallery_focus(on: bool, take_over := false) -> void:
	_gallery = on
	# 图鉴接过正在播放的同一曲时，避免两路相差一帧造成回声。
	if on and take_over:
		_gallery_mix = 0.0
		_apply()


func set_enabled(on: bool) -> void:
	if not _shutting_down:
		enabled = on
		_apply()


func set_user_vol(value: float, muted := false) -> void:
	user_vol = clampf(value, 0.0, 1.0)
	_master_muted = muted
	_apply()


func shutdown() -> void:
	if _shutting_down:
		return
	_shutting_down = true
	set_process(false)
	enabled = false
	var had_playback := false
	_active = null
	for deck in _decks:
		had_playback = had_playback or deck.player.stream != null
		_clear(deck)
		deck.player.free()
	_decks.clear()
	_cues.clear()
	_titles.clear()
	for pool in _tracks:
		_tracks[pool] = []
	if had_playback:
		OS.delay_msec(SHUTDOWN_DRAIN_MSEC)


func _exit_tree() -> void:
	shutdown()
