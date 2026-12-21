extends RefCounted
## Frame intervals are wall-clock differences between HUD process callbacks.
## Sampling never requests GPU timings, controls pacing or serializes player data.
const LIMIT := 4096
const WINDOW_US := 10000000
const COLUMNS := 48
var _ring := PackedInt64Array()
var _cursor := 0
var _used := 0
var _last := -1
var _pixels := Vector2i.ZERO
var _scale := 1.0

func _init() -> void:
	_ring.resize(LIMIT)

func stop() -> void:
	_last = -1

func record(now: int, pixels: Vector2i, factor: float) -> void:
	if _last < 0 or now < _last or pixels != _pixels or not is_equal_approx(factor, _scale):
		_cursor = 0
		_used = 0
		_last = now
		_pixels = pixels
		_scale = factor
		return
	if now == _last:
		return
	_ring[_cursor] = now - _last
	_last = now
	_cursor = (_cursor + 1) % LIMIT
	_used = mini(_used + 1, LIMIT)


# Only on demand while paused. Keep whole intervals and include the most recent
# frame even when it exceeded the normal window. Column heights are time-bin maxima.
func snapshot() -> Dictionary:
	if _used == 0:
		return {}
	var deltas := PackedInt64Array()
	var elapsed := 0
	var slow := 0
	for i in range(_used):
		var span := _ring[(_cursor + LIMIT - 1 - i) % LIMIT]
		if i > 0 and elapsed + span > WINDOW_US:
			break
		deltas.append(span)
		elapsed += span
		if span > 33333:
			slow += 1
	var peaks := PackedInt64Array()
	peaks.resize(COLUMNS)
	var clock := elapsed
	for span in deltas:
		var bin := clampi(ceili(float(clock) * COLUMNS / elapsed) - 1, 0, COLUMNS - 1)
		peaks[bin] = maxi(peaks[bin], span)
		clock -= span
	deltas.sort()
	var n := deltas.size()
	return {
		"count": n, "seconds": elapsed * 0.000001, "fps": n * 1000000.0 / elapsed,
		"p95_ms": deltas[ceili(n * 0.95) - 1] * 0.001, "p99_ms": deltas[ceili(n * 0.99) - 1] * 0.001,
		"max_ms": deltas[n - 1] * 0.001, "slow": slow, "bins": peaks,
		"pixels": _pixels, "scale": _scale,
	}


class Readout extends Button:
	const Words = preload("res://chronicle/core/touch_hud_words.gd")
	const PAPER := Color("f4efdd")
	const GOLD := Color("efd091")
	const SOFT := Color("afd0c6")
	const LOW := Color("7ed5bc")
	const HIGH := Color("f0c77f")
	const LATE := Color("ff9176")
	const COMPACT := Vector2(220, 62)
	const EXPANDED := Vector2(444, 310)
	var data := {}
	var _source: RefCounted
	var _right := Vector2.ZERO
	var _room := Vector2.ZERO
	var _style := StyleBoxFlat.new()

	func _init(collector: RefCounted) -> void:
		_source = collector
		name = "TouchFrameTimes"
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_STOP
		toggle_mode = true
		flat = true
		for k in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			add_theme_stylebox_override(k, StyleBoxEmpty.new())
		_style.bg_color = Color("0b262afc")
		_style.border_color = Color("8ba795")
		_style.set_border_width_all(1)
		_style.set_corner_radius_all(8)
		toggled.connect(_changed)

	func place(screen: Vector2, safe: Vector4) -> void:
		_right = Vector2(screen.x - safe.z - 16.0, safe.y + 14.0)
		_room = Vector2((screen.x - safe.x - safe.z) * 0.5 - 246.0, screen.y - safe.y - safe.w - 30.0)
		_fit()

	func _fit() -> void:
		size = EXPANDED if button_pressed else COMPACT
		var factor := clampf(minf(_room.x / size.x, _room.y / size.y), 0.1, 1.0)
		scale = Vector2.ONE * factor
		position = _right - Vector2(size.x * factor, 0.0)
		queue_redraw()

	func collapse() -> bool:
		if not button_pressed:
			return false
		button_pressed = false
		return true

	func _changed(open: bool) -> void:
		data = _source.snapshot() if open else {}
		_fit()

	func _line(value: String, x: float, y: float, width: float, points: int, color: Color,
			align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		var font := get_theme_font("font", "Label")
		while points > 13 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > width:
			points -= 1
		draw_string(font, Vector2(x, y), value, align, width, points, color)

	func _draw() -> void:
		draw_style_box(_style, Rect2(Vector2.ZERO, size))
		if not button_pressed:
			var levels := [11, 20, 14, 26, 17]
			for i in range(levels.size()):
				draw_rect(Rect2(17 + i * 6, 44 - levels[i], 4, levels[i]), LOW if i != 3 else GOLD)
			_line(Words.text("frames"), 55, 39, 148, 23, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
			return
		_line(Words.text("frames"), 18, 37, 198, 25, GOLD)
		_line(Words.text("collapse"), 307, 35, 119, 20, SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
		if data.is_empty():
			_line(Words.text("no_frames"), 18, 156, 408, 22, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
			return
		_line("%.1f s" % data.seconds, 211, 35, 92, 21, SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		draw_line(Vector2(18, 52), Vector2(426, 52), Color("456361"))
		var groups := ["FPS", "P95  ms", "P99  ms"]
		var figures := [data.fps, data.p95_ms, data.p99_ms]
		for i in range(3):
			_line(groups[i], 18 + i * 140, 80, 122, 18, SOFT)
			_line("%.1f" % figures[i], 18 + i * 140, 113, 122, 31, PAPER)
		var baseline := 211.
		var extent := clampf(data.max_ms, 50.0, 100.0)
		for limit in [16.667, 33.333]:
			var y: float = baseline - 80.0 * limit / extent
			draw_line(Vector2(18, y), Vector2(366, y), Color("65786e"))
			_line("%.1f" % limit, 370, y + 6, 54, 16, SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
		var dx: float = 348.0 / data.bins.size()
		for i in range(data.bins.size()):
			var span: int = data.bins[i]
			if span <= 0:
				continue
			var ht := clampf(span * 0.08 / extent, 2.0, 80.0)
			var tint := LATE if span > 33333 else (HIGH if span > 16667 else LOW)
			draw_rect(Rect2(18.0 + i * dx, baseline - ht, dx - 1.5, ht), tint)
		_line(">33.3 ms   %d / %d" % [data.slow, data.count], 18, 243, 220, 19, LATE if data.slow else SOFT)
		_line("MAX  %.1f ms" % data.max_ms, 241, 243, 184, 19, PAPER, HORIZONTAL_ALIGNMENT_RIGHT)
		draw_line(Vector2(18, 259), Vector2(426, 259), Color("456361"))
		_line("UI  %d × %d" % [data.pixels.x, data.pixels.y], 18, 290, 196, 20, SOFT)
		_line("3D  %.1f%%" % (data.scale * 100.), 224, 290, 202, 20, SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
