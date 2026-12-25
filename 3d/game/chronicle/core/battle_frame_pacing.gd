extends RefCounted
## Only Windows clients are eligible. Some swap chains wait ~26 ms
## per frame even when simulation and scene preparation take less than 5 ms.
## Sample a sustained stall, try a bounded cap once, keep it only if it helps.

const SAMPLE := 48
var _measuring := false
var _before := 0
var _last := 0
var _intervals := PackedInt64Array()
var _blocked := 0
var _recent_blocked := 0
var _original_limit := 0
var _applied_limit := 0
var _window_id := -1
var _tested := false
var _trial := false
var _baseline_us := 0
var _observed_screen := -1
var _target: Window
var _display: Array = []
var _discard := 0
var _view := RID()
var _gpu_us := PackedInt64Array()
# Startup and an immediately launched battle can sample the same viewport.
# Stop collecting timestamps when the last observer releases its sample.
static var _readers := {}


static func retain_timing(view: RID) -> void:
	if not _readers.has(view):
		RenderingServer.viewport_set_measure_render_time(view, true)
	_readers[view] = int(_readers.get(view, 0)) + 1


static func release_timing(view: RID) -> void:
	if not _readers.has(view): return
	_readers[view] -= 1
	if _readers[view] == 0:
		_readers.erase(view)
		RenderingServer.viewport_set_measure_render_time(view, false)


func gpu_busy() -> bool:
	# The trial needs 20% less frame time to succeed. The main view alone
	# already takes 3/4 of the interval, before mirrors and presentation.
	# No usable timestamps (e.g. an unsupported device) keeps the old policy.
	if _gpu_us.size() < 32 or _intervals.size() < SAMPLE: return false
	return _middle(_gpu_us) * 4 >= mini(median_us(), 40000) * 3


# A window on the same monitor may now render several times as many pixels.
# A fresh display sample carries only measurements for the current settings.
static func _configuration(window: Window) -> Array:
	var store := window.get_node_or_null("/root/Settings")
	return [window.current_screen, window.mode, window.size, window.scaling_3d_mode,
		window.scaling_3d_scale, window.use_taa, window.msaa_3d, window.screen_space_aa,
		store.quality if store else -1, store.graphics.hash() if store else 0]


func matches(window: Window) -> bool:
	return _display == _configuration(window)


## Measure without changing the menu. A swap-chain rebuild here on the first
## live order would itself consume about 120 ms on some Windows drivers.
func observe_startup(window: Window) -> void:
	if _observed_screen >= 0 and matches(window) and (_measuring or _intervals.size() >= SAMPLE):
		return
	_stop()
	_window_id = window.get_window_id()
	if DisplayServer.window_get_vsync_mode(_window_id) != DisplayServer.VSYNC_ENABLED: return
	_observed_screen = window.current_screen
	_start(window)


## Only use the current display. A player can enter battle before the normal
## sample completes. Act at load time only on a sustained series of long
## presents with verified GPU headroom. The trial still lasts all 48 frames.
func trial_baseline() -> int:
	var frames := _intervals.size()
	if frames >= SAMPLE and _blocked >= 40:
		return 0 if gpu_busy() else median_us()
	if frames < 12 or _gpu_us.size() < frames - 4: return 0
	# Loading assets can interrupt an otherwise steady series of presents.
	# Use a shorter tail only if every frame was blocked and all GPU stamps
	# since the initial three-frame discard are valid. Eight consecutive
	# presents at 22+ ms give at least 176 ms of evidence from this window.
	if _recent_blocked >= 8 and _gpu_us.size() == frames - 3:
		var wall := _middle(_intervals.slice(frames - 8))
		for i in range(_gpu_us.size() - 8, _gpu_us.size()):
			if _gpu_us[i] * 5 >= mini(wall, 40000) * 3: return 0
		return wall
	if frames >= SAMPLE or _blocked * 5 < frames * 4: return 0
	var cost := _gpu_us.duplicate()
	cost.sort()
	return median_us() if cost[ceili(cost.size() * .9) - 1] * 5 < mini(median_us(), 40000) * 3 else 0


func ready_for_trial() -> bool:
	return trial_baseline() > 0


# During a requested launch, keep a conclusive interval from this exact
# display before asset upload or shader compilation changes GPU timing.
# The HUD still checks focus and the current settings before any change.
func before_install(window: Window) -> void:
	if _measuring and _observed_screen >= 0 and matches(window) and window.has_focus() and ready_for_trial():
		_stop()


func prepare(window: Window, sample: RefCounted) -> void:
	if sample == null or sample._observed_screen != window.current_screen \
			or not sample.matches(window) or not window.has_focus(): return
	# Keep final scene assembly and gameplay out of the menu sample.
	if sample._measuring: sample._stop()
	var baseline: int = sample.trial_baseline()
	if baseline <= 0: return
	_window_id = window.get_window_id()
	_try_limit(window, baseline)


## The menu requires a full steady sample with GPU headroom. Never infer a
## display stall from loading alone. Retain the original startup data for
## the battle HUD, which owns a separate trial and cap.
func menu_baseline() -> int:
	if _intervals.size() != SAMPLE or _blocked < 40 or _gpu_us.size() < SAMPLE - 6: return 0
	var wall := median_us()
	if wall < 24000: return 0
	var cost := _gpu_us.duplicate()
	cost.sort()
	return wall if cost[ceili(cost.size() * .9) - 1] * 5 < mini(wall, 40000) * 3 else 0


func prepare_menu(window: Window, sample: RefCounted) -> bool:
	if not sample or sample._measuring or sample._observed_screen != window.current_screen \
			or window.mode != Window.MODE_WINDOWED or not window.has_focus() or not sample.matches(window): return false
	var baseline: int = sample.menu_baseline()
	if baseline <= 0: return false
	_window_id = window.get_window_id()
	_try_limit(window, baseline, 60)
	return _trial


# Resume measuring after a deliberate display change, including after a
# completed trial. An audio change or a menu redraw must not switch VSync.
func recheck(window: Window) -> void:
	if not _tested or window.mode == Window.MODE_MINIMIZED or matches(window): return
	release()


func update(window: Window, enabled: bool, playing: bool) -> void:
	if not enabled:
		release()
		return
	if _tested: return
	if not playing or not window.has_focus():
		if _measuring: _stop()
		return
	if not _measuring:
		if _trial and not matches(window): _restore()
		_window_id = window.get_window_id()
		if not _trial and ((Engine.max_fps > 0 and Engine.max_fps < 60) \
				or DisplayServer.window_get_vsync_mode(_window_id) != DisplayServer.VSYNC_ENABLED):
			_display = _configuration(window)
			_tested = true
			return
		_start(window)
		return
	if _intervals.size() < SAMPLE: return
	if not matches(window):
		_stop()
		if _trial: _restore()
		return
	_stop()
	_tested = true
	if _trial:
		# Asset reads and screenshots can stall individual frames. A sync
		# decision should track sustained draw time instead of those outliers.
		if median_us() * 5 > _baseline_us * 4: _restore()
		return
	if _blocked >= 40 and not gpu_busy(): _try_limit(window, median_us())


func median_us() -> int:
	return _middle(_intervals)


static func _middle(values: PackedInt64Array) -> int:
	if values.is_empty(): return 0
	var samples := values.duplicate()
	samples.sort()
	var middle := samples.size() / 2
	return (samples[middle] + samples[(samples.size() - 1) / 2]) / 2


func _try_limit(window: Window, baseline_us: int, ceiling := 120) -> void:
	if DisplayServer.window_get_vsync_mode(_window_id) != DisplayServer.VSYNC_ENABLED: return
	var refresh := DisplayServer.screen_get_refresh_rate(window.current_screen)
	if refresh < 55.0: return
	_original_limit = Engine.max_fps
	if _original_limit > 0 and _original_limit < 60: return
	_applied_limit = clampi(roundi(refresh), 60, ceiling)
	if _original_limit > 0: _applied_limit = mini(_applied_limit, _original_limit)
	_display = _configuration(window)
	_baseline_us = mini(baseline_us, 40000)
	Engine.max_fps = _applied_limit
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED, _window_id)
	_trial = true
	_tested = false


func _clear_sample(window: Window) -> void:
	_display = _configuration(window)
	_intervals.clear()
	_gpu_us.clear()
	_last = 0
	_before = 0
	_blocked = 0
	_recent_blocked = 0
	# Ignore delayed GPU timestamps belonging to the previous swap chain.
	_discard = 3
	if _observed_screen >= 0: _observed_screen = window.current_screen


func _start(window: Window) -> void:
	_target = window
	_clear_sample(window)
	if not _trial and RenderingServer.get_rendering_device() != null:
		_view = window.get_viewport_rid()
		retain_timing(_view)
	_measuring = true
	RenderingServer.frame_pre_draw.connect(_pre_draw)
	RenderingServer.frame_post_draw.connect(_post_draw)


func _stop() -> void:
	if not _measuring: return
	if _view.is_valid():
		release_timing(_view)
		_view = RID()
	_target = null
	RenderingServer.frame_pre_draw.disconnect(_pre_draw)
	RenderingServer.frame_post_draw.disconnect(_post_draw)
	_measuring = false


func _pre_draw() -> void:
	if not matches(_target):
		# Do not let a trial straddle a resize. The update loop owns VSync.
		if _trial:
			_stop()
			return
		_clear_sample(_target)
	_before = Time.get_ticks_usec()


func _post_draw() -> void:
	var now := Time.get_ticks_usec()
	if _last > 0 and _before > _last:
		var frame := now - _last
		var draw := now - _before
		if frame >= 22000 and draw * 3 >= frame * 2 and frame - draw < 12000:
			_blocked += 1
			_recent_blocked += 1
		else:
			_recent_blocked = 0
		if _discard > 0:
			_discard -= 1
		elif _view.is_valid():
			var gpu := RenderingServer.viewport_get_measured_render_time_gpu(_view)
			if is_finite(gpu) and gpu > 0.0 and gpu < 1000.0:
				_gpu_us.append(roundi(gpu * 1000.0))
		_intervals.append(frame)
		if _observed_screen >= 0 and _intervals.size() >= SAMPLE: _stop()
	_last = now


func _restore() -> void:
	if not _trial: return
	if Engine.max_fps == _applied_limit: Engine.max_fps = _original_limit
	if DisplayServer.window_get_vsync_mode(_window_id) == DisplayServer.VSYNC_DISABLED:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED, _window_id)
	_trial = false


func release() -> void:
	_stop()
	_restore()
	_tested = false
