extends RefCounted
## 人物志与战场共用 44 组手势、逐招力度和握持约束。预览只依赖原生片段的
## 游标，随时可从收势倒回蓄势。切换人物或退出技能时，交还未叠加的骨架。
const Actor = preload("res://scripts/actor.gd")
const Roster = preload("res://chronicle/exercise/roster.gd")
const Casting = preload("res://chronicle/ensemble/casting78.gd")
const CONTACT := Casting.CONTACT
const Finish = preload("res://chronicle/exercise/studio_release78.gd")
const Stroke = preload("res://chronicle/fauna/mounted_strike79.gd")

# 取景和快照也会直接调用 actor.seek() 并马上读取手骨，必须在同次采样中完成。
class PreviewActor extends Actor:
	var _hands: Finish
	var _folio := ""
	var _stroke: Stroke
	var _display: Dictionary
	var _primary := ""

	func _install_motion(field: bool, riding: bool) -> void:
		super._install_motion(field, riding)
		if field or riding or _folio.is_empty() or key.get_file() not in Stroke.TIPS:
			return
		if marching and player.has_animation("March/Attack2"):
			return
		var unit := Roster.definition(_folio)
		if not unit.get("hero", false) or not unit.get("cavalry", false) or unit.get("ranged", false):
			return
		# 给本次人物志的动画树增加同源轨道。下马展示也用图鉴里的上身动作，
		# 共享动画库和战场实例均不增加片段。
		_primary = "BasicStrike" if player.has_animation("BasicStrike") else "Attack"
		_stroke = Stroke.new()
		_display = {"body": self, "display_mount": false}
		available.append("Attack2")

	func _track(tag: String) -> StringName:
		return super._track(_primary if _stroke and tag == "Attack2" else tag)

	func bind_skill(id: String, unit: Dictionary) -> void:
		if _stroke:
			_stroke.restore()
		clear_skill()
		var mounted := bool(unit.get("cavalry", false))
		var aboard: bool = unit.get("movement_profile", "land") == "water"
		_hands = Finish.new(rig, key, mounted, aboard)
		_hands.prepare(id)

	func clear_skill() -> void:
		if _hands:
			_hands.restore()
			_hands = null

	func _exit_tree() -> void:
		if _stroke:
			_stroke.restore()
		clear_skill()

	func _pose_hands() -> void:
		if _stroke and clip == "Attack2":
			# Stroke 按实际片段区分横扫和直刺。人物志对外保留独立的二式游标。
			clip = _primary
			_stroke.preview(_display, elapsed / maxf(.001, duration))
			clip = "Attack2"
			return
		if not _hands or clip != "Cast":
			return
		# 人物志从片段起点直接切入，不混入上一次拖动或上一招的偏移。
		# 真实释放点前后由同一游标决定；冲锋交接由 Casting 自行提前收势。
		_hands.seek_pose(elapsed, duration)

	func play(which: String, restart: bool = false, instant: bool = false) -> void:
		if _stroke:
			_stroke.restore()
		if _hands and which != "Cast":
			clear_skill()
		super.play(which, restart, instant)
		if _stroke and clip == "Attack2":
			_pose_hands()

	func seek(seconds: float) -> void:
		if _stroke:
			_stroke.restore()
		if _hands:
			_hands.restore()
		super.seek(seconds)
		_pose_hands()

	func advance(dt: float) -> void:
		if paused or (not _hands and not (_stroke and clip == "Attack2")):
			super.advance(dt)
			return
		if dt * tempo < .0:
			var cursor := elapsed + dt * tempo
			seek(fposmod(cursor, duration) if preview_loop and cursor < .0 else cursor)
			return
		# 先还原上一帧的混合骨架，原生片段省去的常量旋转也不会逐帧累积。
		if _stroke:
			_stroke.restore()
		if _hands:
			_hands.restore()
		super.advance(dt)
		_pose_hands()

var _preview: PreviewActor

func new_actor(folio: String = "") -> Actor:
	clear()
	var actor := PreviewActor.new()
	actor._folio = folio
	return actor

func clear() -> void:
	if is_instance_valid(_preview):
		_preview.clear_skill()
	_preview = null

func begin(actor: Actor, entry: Dictionary, hero: String) -> String:
	clear()
	var original := Roster.motion(entry, actor.available)
	var id := str(entry.id)
	# 花荣的弓弦、林冲的独立枪骨等由专属片段完整驱动。装束缺少专属片段时
	# 也沿用该动作的原回退路径，手势只装到实战使用通用 Cast 的具名主动招。
	if entry.passive or str(entry.clip) not in ["", "Cast"] or id not in Casting.SKILLS:
		return original
	if not (actor is PreviewActor) or "Cast" not in actor.available:
		return original
	_preview = actor as PreviewActor
	_preview.bind_skill(id, Roster.definition(hero))
	return "Cast"

func seek(actor: Actor, seconds: float) -> void:
	actor.seek(seconds)

func advance(actor: Actor, dt: float) -> void:
	actor.advance(dt)
