class_name SagaProjectile
extends Node2D
## 简单追踪箭矢。逻辑空间飞行；绘制时按等距屏幕方向旋转、保持不被斜切。

const Appearance=preload("res://chronicle/scenarios/appearance.gd")
## Presentation listens for a confirmed collision, never for timeout or disposal.
signal arrived
## 仅在派生箭实际扣除气血或护盾后记梢，免疫、弹道失效与目标先死均不记。
signal rune_landed(foe:SagaUnit)
const FOLLOWUP := "rune_followup"

var target: SagaUnit = null
var shooter: SagaUnit = null
var dmg := 8.0
var crit := false
var damage_ability_id := ""  # 主动召唤物的远程普攻归到召唤技能；普通箭为空
var skill_attack := false  # 连射等额外主击，伤害和命中特性与平射一致，不扣常规出手次数
var speed := 420.0
var _dir := Vector2.RIGHT
var _life := 3.0
var kind := "arrow"          # "arrow"=直射箭；"boulder"=投石车抛射巨石；"bomb"=霹雳炮抛射炸弹；"magic"=五雷法坛紫雷球
var splash := 0.0            # >0 = 命中点小范围溅射（金龙吐火/霹雳炮）：范围内其余敌人也吃同等伤害
var on_slow_mult := 1.0     # <1 = 命中后给目标(及溅射目标)上减速（拒马）
var on_slow_dur := 0.0      # 减速时长(秒)；>0 才生效
# Shooter attributes can change in flight. These belong only to the direct hit.
var launch_point:=Vector2.ZERO
var launch_height:=1.2
var hit_bonus:=0.
var hit_slow:=0.
var hit_slow_time:=0.
# 仅供命中演出。-1 表示旧档没有离弦记录，0 则明确表示发射时未学任何被动。
var trait_slots_at_launch := -1
var trait_critical_at_launch := false
var trait_critical_slots_at_launch := -1  # 旧档可能只有上面的整体标记。
var _dist0 := 1.0            # 起射时与目标的距离（算抛物线高度用）
var _spin := 0.0            # 巨石翻滚相位


func setup(p_shooter: SagaUnit, p_target: SagaUnit, p_dmg: float, p_crit := false) -> void:
	shooter = p_shooter
	target = p_target
	dmg = p_dmg
	crit = p_crit
	launch_point=position
	if is_instance_valid(p_shooter):
		launch_height=2.85 if p_shooter.is_building else (2.16 if p_shooter.is_cavalry else 1.31)
	if is_instance_valid(p_shooter) and p_shooter.is_hero:
		hit_bonus=p_shooter.on_hit_dmg
		hit_slow=p_shooter.on_hit_slow
		hit_slow_time=p_shooter.on_hit_slow_dur
		trait_slots_at_launch = p_shooter._trait_launch_mask()
	damage_ability_id = p_shooter.stat_ability_id if p_shooter != null and is_instance_valid(p_shooter) else ""
	if is_instance_valid(target):
		_dir = (target.position - position).normalized()
		_dist0 = maxf(position.distance_to(target.position), 1.0)
	var pk := String(p_shooter.setup_def.get("proj_kind", "")) if (p_shooter != null and is_instance_valid(p_shooter)) else ""
	if p_shooter != null and is_instance_valid(p_shooter) and p_shooter.key == "siege_cata":
		kind = "boulder"
		speed = 240.0          # 巨石飞得慢、看得见抛射
		_life = 5.0
	elif pk == "fireball":
		# Chapter54's sword-directed golden light is this character's visual
		# reference. Ordinary damage/tracking still belongs to game design.
		kind = "gong_gold" if p_shooter.key == "gongsun_sheng" else "fireball"
		speed = 320.0
		_spin = randf() * TAU
	elif pk == "bomb":
		kind = "bomb"          # 霹雳炮·抛射炸弹（抛物线+落地爆）
		speed = 270.0
		_life = 5.0
		_spin = randf() * TAU
	elif pk == "magic":
		kind = "magic"         # 五雷法坛·紫雷球
		speed = 360.0
		_spin = randf() * TAU
	if is_instance_valid(p_shooter) and Appearance.active(p_shooter.battle):
		# Keep combat kind intact. It also controls siege damage, life and hit time.
		# Store only a changed visual in the existing effect metadata for in-flight saves.
		var picture:=_scenario_shot(p_shooter)
		if picture!=kind:set_meta("scenario_shot",picture)


func _scenario_shot(owner_unit:SagaUnit)->String:
	var shot:=String(owner_unit.setup_def.get("proj_kind",kind))
	if shot=="fireball" and Appearance.of(owner_unit)=="gongsun_sheng":return "gong_gold"
	if shot in ["arrow","boulder","fireball","bomb","magic"]:return shot
	if shot.is_empty() and owner_unit.key=="siege_cata":return "arrow"
	return kind


func visual_kind()->String:
	if has_meta("scenario_shot"):return String(get_meta("scenario_shot"))
	if is_instance_valid(shooter) and Appearance.active(shooter.battle):return _scenario_shot(shooter)
	return "gong_gold" if uses_gongsun_gold_art() else kind


func _ready() -> void:
	# Derived rendering state also applies to detached factory-restored shells.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

## SagaProjectile has no owner field; valid shooter/target still identify SagaBattle.
func _gameplay_rng_fault() -> String:
	if is_instance_valid(shooter):
		var fault: String = shooter._gameplay_rng_fault()
		if not fault.is_empty(): return fault
	return target._gameplay_rng_fault() if is_instance_valid(target) else ""


## 旧档没有离弦记录。枚举发射时可能的已学等级，附伤累加、
## 减速后者覆盖。只显示所有相容组合都包含的附伤槽 (x) 和最终减速槽 (y)。
func _restored_orbs(source: SagaUnit) -> Vector2i:
	var choices := [{"damage": 0.0, "slots": Vector2i.ZERO}]
	for i in source.ability_slots.size():
		var slot: Dictionary = source.ability_slots[i]
		if not slot.passive or int(slot.rank) <= 0:
			continue
		var eff: Dictionary = source._match_ability(slot.id).get("effect", {})
		var damage := float(eff.get("on_hit_dmg", 0.0))
		var slow := float(eff.get("on_hit_slow", 0.0))
		if damage <= 0.0 and slow <= 0.0:
			continue
		var matching := is_equal_approx(slow, hit_slow) and is_equal_approx(float(eff.get("on_hit_slow_dur", 1.0)), hit_slow_time)
		# 保留原分支表示此招出手时未学。纯减速每级相同，仅需追加一个分支。
		var ranks := int(slot.rank) if damage > 0.0 else 1
		for j in choices.size():
			var prior: Dictionary = choices[j]
			var slots: Vector2i = prior.slots
			if damage > 0.0:
				slots.x |= 1 << i
			if slow > 0.0:
				slots.y = (1 << i) if matching else -1
			for rank in range(1, ranks + 1):
				var total := float(prior.damage) + damage * rank
				if total > hit_bonus and not is_equal_approx(total, hit_bonus):
					break
				choices.append({"damage": total, "slots": slots})
	var shared := Vector2i(-1, -1)
	for choice: Dictionary in choices:
		var slots: Vector2i = choice.slots
		if slots.y < 0 or (slots.y > 0) != (hit_slow > 0.0) or not is_equal_approx(choice.damage, hit_bonus):
			continue
		shared.x &= slots.x
		shared.y &= slots.y
	return shared if shared.x >= 0 else Vector2i.ZERO


## 开阔段沿用原来的缓转。贴近或目标闪过弹头时，固定权重会让箭绕着目标转到超时。
## 修正只取当前弹道与步长，旧存档里的半途箭也能从保存的方向继续。
func _flight_direction(want: Vector2, gap: float, step: float, contact: float, delta: float) -> Vector2:
	var gentle := _dir.lerp(want, 0.14)
	if gentle.length_squared() < 0.0001:
		gentle = want
	gentle = gentle.normalized()
	var forward := _dir.dot(want)
	if gap <= contact or step <= 0.0 or forward >= 0.9999 or (gap >= speed * 0.25 and forward >= 0.65):
		return gentle

	# 最后四分之一秒内随剩余距离逐渐收紧。横穿弹道或闪到背后时，也要有能力回转。
	var close := 1.0 - smoothstep(speed * 0.13, speed * 0.25, gap)
	var crossed := 1.0 - smoothstep(-0.35, 0.65, forward)
	var gain := minf(1.0, maxf(2.0 * step / gap, 6.0 * delta * crossed))
	var error := _dir.angle_to(want)
	if forward < 0.0 and absf(_dir.cross(want)) < 0.000001:
		error = PI  # 恰好反向时固定转向，避免正负零决定绕行侧。
	# 极近处被穿身，直接打满舵会把仍在跑动的人套在转弯圆心。先给箭尾留出回转空间。
	var blend := maxf(close, crossed)
	if forward < -0.5:
		var tight := 1.0 - smoothstep(1.8 * contact, 3.5 * contact, gap)
		blend *= 1.0 - tight * smoothstep(0.5, 1.0, -forward)
	# 转弯半径略小于接触圆，给横移留出余量。每步至多 60°。
	var limit := minf(PI / 3.0, 1.125 * step / contact)
	var turn := _dir.rotated(clampf(error * gain, -limit, limit))
	if turn.dot(want) <= gentle.dot(want):return gentle
	return gentle.lerp(turn, blend).normalized()


func _physics_process(delta: float) -> void:
	if not _gameplay_rng_fault().is_empty(): return
	if is_queued_for_deletion(): return
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	if not is_instance_valid(target) or target.hp <= 0.0:
		queue_free()
		return
	var tp := target.position
	var step := speed * delta
	var gap := position.distance_to(tp)
	var contact := maxf(step, target.radius + 6.0)
	_dir = _flight_direction((tp - position).normalized(), gap, step, contact, delta)
	_spin += delta * 7.0
	# 只给关卡中的敌方普通箭交给拦截逻辑，首领火矢与炮击走原结算。
	if target.encounter!=null and target.faction==0 and kind=="arrow" and damage_ability_id.is_empty():
		var old_target:=target
		if target.encounter.glyphs.intercept(self,tp if gap<=contact else position+_dir*step):
			queue_free()
			return
		# 水影代接保留原箭、伤害和射手。下一步飞向新目标，不能沿旧落点直接命中。
		if target!=old_target:return
	if gap <= contact:
		var s := shooter if (shooter != null and is_instance_valid(shooter)) else null
		if target.is_phys_immune():   # 武松醉神 / 李逵冲锋：远程普攻同样被物免挡下
			target.absorb_physical_damage(dmg, s)
			if is_instance_valid(s) and s.battle is SagaBattle:
				s.battle.unit_sound(target, "strike_guard", -8., .055, 95)
		else:
			var before_pool := maxf(0.0, target.hp) + maxf(0.0, target._shield)
			# kind is already serialized. A stone fired before its catapult died
			# keeps its ordinary siege damage without adding save-state fields.
			var direct := is_instance_valid(s) and (damage_ability_id.is_empty() or damage_ability_id == s.stat_ability_id or damage_ability_id == FOLLOWUP)
			# 变招的碎片借用原弹道，不要再次触发普攻物品、额外伤害、吸血或命中特性。
			var attack_traits := direct or (s!=null and s.encounter==null)
			target.take_damage(dmg, s, crit, false, damage_ability_id, kind == "boulder" and damage_ability_id.is_empty(), direct)
			if not _gameplay_rng_fault().is_empty():
				queue_free()
				return
			var actual := maxf(0.0, before_pool - maxf(0.0, target.hp) - maxf(0.0, target._shield))
			if actual>0. and damage_ability_id in ["rune", FOLLOWUP] and rune_landed.has_connections():rune_landed.emit(target)
			if attack_traits and actual > 0.0 and s != null and s.inventory != null and s.battle != null:
				s.battle.trigger_item_event(s, "on_hit", {"target": target, "damage": actual, "crit": crit})
				if not _gameplay_rng_fault().is_empty():
					queue_free()
					return
			var dealt_bonus := false
			var slowed := false
			if attack_traits and actual>0. and target.hp>0. and hit_bonus>0.:
				var pool_before := target.hp + target._shield
				target.take_damage(hit_bonus,s,false,false,damage_ability_id)
				if not _gameplay_rng_fault().is_empty():
					queue_free()
					return
				dealt_bonus = target.hp + target._shield < pool_before
			if attack_traits and actual>0. and target.hp>0. and hit_slow>0. and hit_slow_time>0.:
				var old_speed := target.temp_speed
				var old_duration := target._temp_speed_t
				target.apply_slow(hit_slow,hit_slow_time)
				slowed = target._basic_slow_changed(old_speed, old_duration)
			if on_slow_dur > 0.0 and is_instance_valid(target):   # 拒马：命中减速
				target.apply_slow(on_slow_mult, on_slow_dur)
			if attack_traits and s != null and not target.garrisoned:   # 远程命中也吸血（与近战一致）
				var ls_result: Dictionary = s.lifesteal_frac()
				if not ls_result.ok:
					queue_free()
					return
				var ls: float = ls_result.value
				var restored := 0.0
				if ls > 0.0:
					var drain_base := minf(dmg, actual) if s.encounter != null else dmg
					restored = s.heal(drain_base * ls, s)
					if s.encounter!=null:s.encounter.glyphs.siphon(s,restored,s._lifesteal_source,drain_base*ls,target)
				if actual > 0.0 and s.is_hero:
					# 只对真实直击发一次。读档后仍按箭上保存的附伤、减速及命中时实际吸血提示。
					var launch_mask := maxi(0, trait_slots_at_launch)
					var orbs := Vector2i(launch_mask, launch_mask)
					if (dealt_bonus or slowed) and trait_slots_at_launch < 0:
						orbs = _restored_orbs(s)
					var critical_slots := 0
					if crit and trait_critical_at_launch and launch_mask != 0:
						critical_slots = trait_critical_slots_at_launch
						if critical_slots < 0:
							critical_slots = s._critical_trait_slots(-1.0, launch_mask)
					s._show_attack_traits(target, critical_slots,
						dealt_bonus, slowed, false, restored, launch_mask, true, orbs)
		# 小范围溅射（金龙吐火）：对命中点附近的其余敌人也造成同等伤害
		if splash > 0.0 and s != null and is_instance_valid(s) and s.battle != null:
			for u in s.battle.units_near(tp, splash + 40.0):
				if u == target or not is_instance_valid(u) or u.hp <= 0.0:
					continue
				if u.faction == s.faction or u.is_resource or u.garrisoned:
					continue
				if tp.distance_to(u.position) <= splash + u.radius:
					if u.is_phys_immune():
						u.absorb_physical_damage(dmg, s)
					else:
						u.take_damage(dmg, s, false, false, damage_ability_id, kind == "boulder" and damage_ability_id.is_empty())
						if not _gameplay_rng_fault().is_empty():
							queue_free()
							return
						if on_slow_dur > 0.0:   # 溅射范围内也吃减速
							u.apply_slow(on_slow_mult, on_slow_dur)
			s.battle.spawn_impact(tp, true, target)
		if (kind == "boulder" or kind == "bomb") and s != null and s.battle != null:   # 巨石/炸弹落地：扬尘+屏震
			if splash <= 0.0:   # 有溅射时同一落点已有一次重击火花。
				s.battle.spawn_impact(tp, true, target)
			s.battle.shake(3.0, tp)
		arrived.emit()
		queue_free()
	else:
		position += _dir * step
		queue_redraw()


## 抛物线视觉高度：飞行中段升起、落点归零（仅绘制偏移，不改命中判定）。
func _lob_height() -> float:
	if (kind != "boulder" and kind != "bomb") or not is_instance_valid(target):
		return 0.0
	var prog := clampf(1.0 - position.distance_to(target.position) / _dist0, 0.0, 1.0)
	return sin(prog * PI) * (18.0 + _dist0 * 0.10)


func uses_gongsun_gold_art() -> bool:
	# New kinds survive an expired shooter and factory restore without new
	# serialized fields. Old fireball records can derive art from a live owner.
	return kind == "gong_gold" or (kind == "fireball" and is_instance_valid(shooter) and shooter.key == "gongsun_sheng")
