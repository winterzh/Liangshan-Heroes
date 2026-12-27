extends Node
## 8 路场景声与 2 路居中指令声。环境底景独立淡变，不占用战斗声道。
## 所有变体已在离线混音台完成。只在本地音频 RNG 中轮换，不接触战局随机流。

signal emphasis(amount_db: float, seconds: float)

const AudioPresenter := preload("res://chronicle/core/battle_audio_presenter.gd")
# 空谷三响复用本作铜钟录音。仍经场景声道、屏外衰减、静音和冷却。
const TEMPLE_BELL:AudioStream = preload("res://audio/chime.wav")
const NORMAL_POOL := 8
const PRIORITY_POOL := 2
const POOL := NORMAL_POOL + PRIORITY_POOL
const SHUTDOWN_DRAIN_MSEC := 120
# 木牌回令含三种 89 毫秒的落桌声。只合并过密的声音，绝不在输入层吞掉命令。
const ORDER_GAP_MS := 99
const ORDER_REPEAT_MS := 240
const MOTION := ["foot", "hoof", "splash"]
const SIGNATURES := {
	"hua_rain": "sk_rain", "hua_blink": "sk_blink", "hua_shot": "sk_thrust",
	"hua_pin": "sk_thrust", "hua_blade": "sk_sweep", "wu_blades": "sk_axes",
	"wu_tigers": "sk_beast", "wu_wine": "sk_haste", "wu_drunkgod": "sk_fury",
	"lin_chrono": "sk_chrono", "lin_thrust": "sk_thrust", "lin_sweep": "sk_sweep",
	"lin_charge": "sk_charge", "lin_guard": "sk_smite", "lin_duel": "sk_thrust",
	"li_charge": "sk_charge", "li_fury": "sk_fury", "li_axes": "sk_axes", "li_whirl": "sk_axes",
	"song_rally": "sk_rally", "song_fire": "sk_fire", "song_banner": "sk_banner",
	"gong_icewall": "sk_ice", "gong_blackrain": "sk_thunder", "gong_slow": "sk_beast",
	"gong_dragon": "sk_water", "gongsun_thunder": "sk_thunder",
}
const THEME_CUES := {
	"hammer": "sk_smite", "axe": "sk_axes", "stone": "sk_stone", "blade": "sk_sweep",
	"arrow": "sk_rain", "spear": "sk_thrust", "fire": "sk_fire", "ice": "sk_ice",
	"poison": "sk_poison", "thunder": "sk_thunder", "shadow": "sk_shadow", "water": "sk_water",
	"holy": "sk_holy", "beast": "sk_beast", "chain": "sk_chain", "command": "sk_rally",
}
const KIND_CUES := {
	"fire_dot": "sk_fire", "fire_line": "sk_fire", "fire_trail": "sk_fire", "black_rain": "sk_thunder",
	"ice_wall": "sk_ice", "chrono": "sk_chrono", "heal_wave": "sk_holy", "shield": "sk_holy",
	"hook": "sk_chain", "pull": "sk_chain", "drag": "sk_chain", "ensnare": "sk_chain",
	"rally": "sk_rally", "haste": "sk_haste", "summon": "sk_beast", "transform": "sk_beast",
	"hex": "sk_shadow", "silence": "sk_debuff", "invis": "sk_shadow", "debuff": "sk_debuff",
	"blink": "sk_blink", "blink_shot": "sk_blink", "swap": "sk_swap", "charge": "sk_charge",
	"orbit_axes": "sk_axes", "line_nuke": "sk_thrust", "sector_nuke": "sk_sweep",
	"smite": "sk_smite", "knockback": "sk_smite", "fissure": "sk_stone",
	"bolt": "sk_thrust", "chain_nuke": "sk_thunder", "global_nuke": "sk_thunder",
	"self_buff": "sk_holy", "atkspeed": "sk_haste", "ward": "sk_banner",
	"beast_stampede": "sk_beast", "drunk_buff": "sk_haste", "drunk_god": "sk_fury",
}

var _presenter := AudioPresenter.new()
var _audio_rng := RandomNumberGenerator.new()
var _players: Array = []
var _levels := PackedFloat32Array()
var _weights := PackedInt32Array()
var _times := PackedInt64Array()
var _last := {}
var _shutting_down := false
var _last_played_channel := -1
var _last_played_external := false
var _last_command_frame := -1
var _played := 0
var _ambience: AudioStreamPlayer
var _requested_bed := ""
var _bed := ""
var _bed_mix := 0.0
var _combat := false
var _muted := false
var enabled := true:
	set(on):
		enabled = on
		_apply_volume()
var user_vol := 1.0:
	set(value):
		user_vol = clampf(value, 0.0, 1.0)
		_apply_volume()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_audio_rng.randomize()
	_levels.resize(POOL)
	_weights.resize(POOL)
	_times.resize(POOL)
	for i in range(POOL):
		var p: Node
		if i < NORMAL_POOL:
			var world := AudioStreamPlayer2D.new()
			world.attenuation = .0001 # 音量随屏幕距离设置，避免镜头缩放改变响度。
			world.panning_strength = .85
			p = world
		else:
			p = AudioStreamPlayer.new()
		p.name = "Effect%d" % (i+1)
		add_child(p)
		_players.append(p)
	_ambience = AudioStreamPlayer.new()
	_ambience.name = "Location"
	add_child(_ambience)
	reload_manifest()
	if OS.get_environment("SFX_TEST") == "1":
		print("[sfx] ", audio_status())


func reload_manifest(path := AudioPresenter.DEFAULT_MANIFEST_PATH) -> Dictionary:
	if _shutting_down:
		return audio_status()
	_last.clear()
	_bed = ""
	_bed_mix = 0.0
	if is_instance_valid(_ambience):
		_ambience.stop()
		_ambience.stream = null
	return _presenter.load_sfx_manifest(path)


func audio_status() -> Dictionary:
	var report := _presenter.status_report()
	report["pool_total"] = POOL
	report["normal_channels"] = NORMAL_POOL
	report["priority_channels"] = PRIORITY_POOL
	report["last_played_channel"] = _last_played_channel
	report["last_played_external"] = _last_played_external
	report["played"] = _played
	report["ambience"] = _bed
	report["combat_mix"] = _combat
	return report


func catalogue() -> Array:
	var entries := []
	for slot in AudioPresenter.SFX_SLOTS:
		var streams: Array = _presenter.variants(slot)
		if not streams.is_empty():
			entries.append({"id": slot, "streams": streams})
	return entries


## 已预混的短军号。密集随机波使用真实响铃间隔，末波和破门单列，不占普通攻击声道。
func defense_notice(event: String, _point: Vector2, data: Dictionary) -> void:
	match event:
		"advance":
			if data.wave == data.total:
				play("fort_last", -1.2, 0., 1200)
			else:
				play("fort_advance", -3.9, .012, 3750)
		"breach":
			play("fort_breach", -.6, .012, 950)
		"signal":
			if int(data.tier) >= 2:
				play("fort_warning", -3.4, 0., 2400)
		"recruit":
			if data.get("returning", false):
				play("fort_return", -3.9, .008, 1400)


func is_priority_event(event_name: String) -> bool:
	return AudioPresenter.is_priority_event(event_name)


func ability_cue(aid: String, theme: String, kind: String) -> String:
	return SIGNATURES.get(aid, THEME_CUES.get(theme, KIND_CUES.get(kind, "cast")))


func play_ability(aid: String, theme: String, kind: String, vol_db := 0.0, screen := Vector2.INF) -> void:
	# 每名武将固定音区，再在同类的两个演奏版本之间轮换。
	var tune := 1.0 + float(int(aid.hash() % 17) - 8) * .009
	_dispatch(ability_cue(aid, theme, kind), vol_db, .026, 106, screen, tune)


func play(event: String, vol_db := 0.0, pitch_var := .035, min_gap_ms := 52) -> void:
	_dispatch(event, vol_db, pitch_var, min_gap_ms, Vector2.INF, 1.0)


func play_at(event: String, screen: Vector2, vol_db := 0.0, pitch_var := .05, min_gap_ms := 70) -> void:
	_dispatch(event, vol_db, pitch_var, min_gap_ms, screen, 1.0)


func strike(voice: String, screen: Vector2, focus: bool, critical: bool, heavy: bool) -> void:
	# 已经在离线混音中分层。百人交战时，主将的每次命中只占一个声道。
	var tune := .92 if critical else (.97 if heavy else 1.)
	var volume := (-2.5 if focus else -10.8) + (1.3 if critical else .0)
	_dispatch(voice, volume, .058, 24 if focus else 102, screen, tune, 4 if focus else 2)


func _audible() -> bool:
	return enabled and not _shutting_down and not _muted and user_vol > .0001


func _dispatch(event: String, vol_db: float, pitch_var: float, min_gap_ms: int, screen: Vector2, tune: float, impact_weight := 0) -> void:
	if not _audible() or _players.size() != POOL:
		return
	var key := AudioPresenter.canonical_sfx_slot(event)
	var now := Time.get_ticks_msec()
	var gate := "hero_" + key if impact_weight == 4 else key
	var elapsed := now - int(_last.get(gate, -100000))
	if key == "order":
		min_gap_ms = maxi(min_gap_ms, ORDER_GAP_MS)
		pitch_var = minf(absf(pitch_var), .012)
		if elapsed < ORDER_REPEAT_MS:
			vol_db -= 3.5
	if elapsed < min_gap_ms:
		return
	var priority := is_priority_event(key)
	var motion := key in MOTION
	var skill := key.begins_with("sk_")
	var family := "steps" if motion else "weapons" if key.begins_with("atk_") else "skills" if skill else ""
	var gap := 137 if motion else 31 if skill else 40
	if family != "" and now - int(_last.get(family, -100000)) < gap:
		return
	var weight := 1 if motion else 5 if skill else 3
	if impact_weight:
		weight = impact_weight
		family = "hero_strike" if weight == 4 else "crowd_strike"
		var gap_ms := 32 if weight == 4 else 78
		if now - int(_last.get(family, -100000)) < gap_ms:return
	elif key == "strike_wind":
		weight = 2
	if priority:
		weight = 9 if key == "alert" else 8 if key in ["levelup", "complete"] else 6
		if key.begins_with("fort_"):
			weight = 11 if key == "fort_breach" else 10 if key in ["fort_warning", "fort_last"] else 8
		if key == "alert" and now - int(_last.get("fort_warning", -3000)) < 1300:
			return
		if _last_command_frame == Engine.get_process_frames() and key in ["click", "page"]:
			return
	var viewport := get_viewport()
	var half := viewport.get_visible_rect().size * .5
	if screen.is_finite():
		var delta := (screen - half) / half.max(Vector2.ONE)
		var edge := maxf(absf(delta.x), absf(delta.y))
		if edge > (1.0 if motion else 1.25):
			return
		vol_db -= minf(14.0, maxf(0.0, edge - .58) * 11.0 + maxf(0.0, edge - 1.0) * 25.0)
	else:
		screen = half
	var channel := _channel(priority, weight, now)
	if channel < 0:
		return
	var stream := TEMPLE_BELL if key == "sk_monastery" else _presenter.pick_sfx_stream(key, _audio_rng)
	if stream == null:
		# 部分资源失效时仍可听见同类键令，绝不在施法帧合成。
		var substitute := "order" if priority else "cast" if skill else "hit"
		if motion or key.begins_with("amb_"):
			return
		stream = _presenter.pick_sfx_stream(substitute, _audio_rng)
		if stream == null:
			return
	_last[gate] = now
	if family != "":
		_last[family] = now
	if priority:
		_last_command_frame = Engine.get_process_frames()
		if key in ["fort_warning", "fort_breach", "fort_last"]:
			emphasis.emit(4.5, .84)
		elif key in ["alert", "levelup", "complete"]:
			emphasis.emit(4.0 if key == "alert" else 2.4, .53 if key == "alert" else .29)
	elif motion:
		vol_db -= 6.0 if _combat else 0.0
	elif _combat:
		vol_db -= 1.4 if skill else 2.6
	var pl = _players[channel]
	if pl is AudioStreamPlayer2D:
		var inverse := viewport.get_canvas_transform().affine_inverse()
		pl.position = inverse * screen
		pl.max_distance = maxf(1600.0, inverse.basis_xform(half).length() * 2.8)
	_last_played_channel = channel
	_last_played_external = true
	_times[channel] = now
	_levels[channel] = minf(1.0, vol_db)
	_weights[channel] = weight
	_played += 1
	pl.stream = stream
	pl.volume_db = _levels[channel] + linear_to_db(user_vol)
	var spread := minf(absf(pitch_var), .027 if priority else .072)
	pl.pitch_scale = tune * (1.0 + _audio_rng.randf_range(-spread, spread))
	pl.play()


func _channel(priority: bool, weight: int, now: int) -> int:
	var start := NORMAL_POOL if priority else 0
	var stop := POOL if priority else NORMAL_POOL
	var best := -1
	var lowest := 100
	for i in range(start, stop):
		if not _players[i].playing:
			return i
		# 只抢较低权重或已进入尾部的声音。密集攻击不能截断技能或警报。
		var rating := _weights[i]
		if now - _times[i] > (550 if priority else 365):
			rating -= 2
		if rating <= weight and (rating < lowest or (rating == lowest and best >= 0 and _times[i] < _times[best])):
			best = i
			lowest = rating
	return best


func set_ambience(location: String) -> void:
	_requested_bed = "amb_" + location if location != "" else ""


func set_battle_mix(on: bool) -> void:
	_combat = on


func _process(delta: float) -> void:
	if _shutting_down:
		return
	var target := (0.38 if _combat else 1.0) if _bed != "" and _bed == _requested_bed else 0.0
	_bed_mix = move_toward(_bed_mix, target, delta * (1.65 if target == 0.0 else .56))
	if _bed_mix <= 0.0 and _bed != _requested_bed:
		_ambience.stop()
		_ambience.stream = null
		_bed = _requested_bed
		if _bed != "":
			_ambience.stream = _presenter.pick_sfx_stream(_bed, _audio_rng)
	_apply_bed()


func _apply_bed() -> void:
	if not is_instance_valid(_ambience) or _ambience.stream == null:
		return
	if not _audible() or _bed_mix <= .0001:
		_ambience.stream_paused = true
		return
	_ambience.volume_db = -13.0 + linear_to_db(_bed_mix * user_vol)
	_ambience.stream_paused = false
	if not _ambience.playing:
		_ambience.play()


func set_master_muted(on: bool) -> void:
	_muted = on
	_apply_volume()


func _apply_volume() -> void:
	for i in range(_players.size()):
		if not _audible():
			_players[i].stop()
		else:
			_players[i].volume_db = _levels[i] + linear_to_db(user_vol)
	_apply_bed()


func shutdown() -> void:
	if _shutting_down:
		return
	_shutting_down = true
	set_process(false)
	var had_playback := false
	for player in _players + [_ambience]:
		if is_instance_valid(player):
			had_playback = had_playback or player.stream != null
			player.stop()
			player.stream = null
			player.free()
	_ambience = null
	_players.clear()
	_presenter.clear_external_sfx()
	_last.clear()
	if had_playback:
		OS.delay_msec(SHUTDOWN_DRAIN_MSEC)


func _exit_tree() -> void:
	shutdown()
