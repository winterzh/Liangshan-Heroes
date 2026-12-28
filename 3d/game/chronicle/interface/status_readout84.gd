extends RefCounted
## 头像上方的战斗状态。只读选中者、其技能槽、当前效果实例，不遍历战场单位。
## 计时取模拟秒，停战/慢速/读档与战斗同步。-1 代表无倒计时，0 层不显示角标。
## 旧档、物品、剧情增益不一定携带施法来源。不能确定时只描述生效的数值和类别。

const ControlState = preload("res://chronicle/core/shown_control90.gd")

static func rows(unit) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not is_instance_valid(unit) or not unit is SagaUnit:
		return result
	var u: SagaUnit = unit
	if u.hp <= 0.0 or u.is_queued_for_deletion() or not u.story_outcome.is_empty() or u.is_resource:
		return result
	var b = u.battle
	if not is_instance_valid(b) or not "_ground_dots" in b:
		b = null
	_road_wines(result, u, b)
	_controls(result, u)
	_movement(result, u)
	_actions(result, u, b)
	_hero_traits(result, u)
	_offense(result, u)
	_protection(result, u, b)
	if b != null and not u.garrisoned:
		_zones(result, u, b)
	_ambient(result, u, b)
	if b is SagaBattle and b.field_talents and u.is_hero:
		var talent:Dictionary=b.field_talents.status(u)
		if not talent.is_empty():result.append(talent)
	return result


static func timing(row: Dictionary) -> String:
	var parts := PackedStringArray()
	var seconds := float(row.get("seconds", -1.0))
	var count := int(row.get("stacks", 0))
	if seconds > 0.0:
		parts.append(Localize.text("剩余 %s 秒") % _num(maxf(0.1, snappedf(seconds, 0.1))))
	if count > 0:
		parts.append(Localize.text("剩余 %d 次") % count if row.get("id") == "hua_pin" else Localize.text("%d 层") % count)
	return " · ".join(parts)


static func tooltip(row: Dictionary) -> String:
	var info := String(row.title) + "\n" + String(row.detail)
	var tail := timing(row)
	if not tail.is_empty():
		info += "\n" + tail
	return info


static func _num(value: float) -> String:
	var rounded := snappedf(value, 0.1)
	return str(roundi(rounded)) if is_equal_approx(rounded, roundf(rounded)) else String.num(rounded, 1)


static func _percent(frac: float) -> String:
	return _num(frac * 100.0) + "%"


static func _delta(label: String, amount: float, pct := true) -> String:
	return Localize.text(label) + (" +" if amount >= 0.0 else " ") + (_percent(amount) if pct else _num(amount))


static func _effect(u: SagaUnit, skill: String) -> Dictionary:
	if skill.is_empty():
		return {}
	return u._match_ability(skill).get("effect", {})


static func _own_skill(u: SagaUnit, kind: String) -> String:
	var found := ""
	for slot in u.ability_slots:
		var skill := String(slot.get("id", ""))
		if int(slot.get("rank", 0)) <= 0 or _effect(u, skill).get("kind") != kind:
			continue
		if not found.is_empty():
			return "" # 自选技能组可能同时装有多个同类招式。
		found = skill
	return found


static func _add(out: Array[Dictionary], u: SagaUnit, id: String, kind: String, positive: bool,
		seconds: float, caption: String, detail: String, skill := "", stacks := 0, span := 0.0) -> void:
	var title := caption
	if seconds > 0.0 and span <= 0.0:
		span = float(u._status_spans.get(id, 0.0))
	if not skill.is_empty():
		title = String(u._match_ability(skill).get("name", ""))
		if title.is_empty():
			title = caption
			skill = ""
		else:
			# 多属性强化只占一格。不同期限的效果保留各自计时，避免误读。
			for active in out:
				if active.skill != skill or active.positive != positive:
					continue
				var together := absf(float(active.seconds) - seconds) < 0.04
				if skill == "gong_blackrain" and id.begins_with("area:"):
					# 黑雨对身上的障目、攻速每跳续期，在阵内显示区域寿命，走出后恢复短时计时。
					if seconds >= active.seconds:
						active.seconds = seconds
						active.span = span
					together = true
				elif skill == "li_axes" and id.begins_with("orbit:") and active.id == "li_axes" and seconds < active.seconds:
					# 板斧先落，护体后结束。次级倒计时只影响说明。
					detail += " (" + (Localize.text("%s 秒") % _num(maxf(0.1, seconds))) + ")"
					together = true
				if together:
					active.detail = String(active.detail) + " · " + detail.replace("\n", " ")
					active.stacks = maxi(int(active.stacks), stacks)
					return
	out.append({"id": id, "kind": kind, "positive": positive, "seconds": seconds, "span": span, "stacks": stacks,
		"skill": skill, "title": Localize.text(title).replace("\n", " "), "detail": detail.replace("\n", " ")})


# 酒望、调息和施恩的助威由本关控制，和驻守战的醉酒技能不是同一效果。
static func _road_wines(out: Array[Dictionary], u: SagaUnit, b) -> void:
	if u.key != "wu_song" or b == null or not is_instance_valid(b.level):
		return
	var level = b.level
	if not level.has_method("has_road_wine") or level.wu != u:
		return
	var until_end := " · " + Localize.text("持续至本关结束")
	if level.has_road_wine(0):
		_add(out, u, "wine_fierce", "attack", true, -1.0, "烈酒", _delta("攻击", 0.20) + until_end)
	if level.has_road_wine(1):
		var guard := Localize.text("减伤") + " " + _percent(u._passive_reduction)
		if u._damage_reduction > u._passive_reduction:
			guard += " · " + Localize.text("仅最高值生效")
		_add(out, u, "wine_guard", "defense", true, -1.0, "缓酒", guard + until_end)
	if level.has_road_wine(2):
		_add(out, u, "wine_agile", "speed", true, -1.0, "醒神酒",
			_delta("冷却", -0.20) + " · " + _delta("移速", 10.0, false) + until_end)
	if level.steady_left > 0.0:
		_add(out, u, "wine_steady", "attack", true, level.steady_left, "稳住酒势",
			_delta("攻击", level.steady_atk_bonus, false), "mengzhou_breath", 0, level.STEADY_SECONDS)
	if level.cheer_left > 0.0:
		_add(out, u, "shi_cheer", "speed", true, level.cheer_left, "施恩 · 递酒助威",
			_delta("移速", 0.15), "", 0, level.CHEER_SECONDS)


static func _controls(out: Array[Dictionary], u: SagaUnit) -> void:
	if ControlState.shows_stun(u):
		_add(out, u, "stun", "stun", false, u._stun_t, "眩晕", Localize.text("无法移动、攻击或施法。"))
	if u._taunt_t > 0.0 and is_instance_valid(u._taunt_src) and u._taunt_src.hp > 0.0:
		_add(out, u, "taunt", "taunt", false, u._taunt_t, "嘲讽", Localize.text("被迫攻击嘲讽者。"))
	if u._root_t > 0.0:
		_add(out, u, "root", "root", false, u._root_t, "缠绕", Localize.text("无法移动，仍可攻击和施法。"))
	# 变形把沉默、缴械、减速分槽写入。净化可能只解其中几项，不能靠外形推算控制。
	var hex := u._hex_t > 0.0
	var hex_parts := PackedStringArray()
	if u._silence_t > 0.0:
		if hex and is_equal_approx(u._silence_t, u._hex_t):
			hex_parts.append(Localize.text("沉默"))
		else:
			_add(out, u, "silence", "silence", false, u._silence_t, "沉默", Localize.text("不能施放主动技能。"))
	if u._disarm_t > 0.0:
		if hex and is_equal_approx(u._disarm_t, u._hex_t):
			hex_parts.append(Localize.text("缴械"))
		else:
			_add(out, u, "disarm", "disarm", false, u._disarm_t, "缴械", Localize.text("无法普通攻击。"))
	if hex and _hex_slow(u):
		hex_parts.append(_delta("移速", u.temp_speed - 1.0))
	if not hex_parts.is_empty():
		_add(out, u, "hex", "form", false, u._hex_t, "变形", " · ".join(hex_parts))
	if u._blind_t > 0.0:
		_add(out, u, "blind", "blind", false, u._blind_t, "致盲", Localize.text("普通攻击必定落空。"))
	if u._def_down_t > 0.0 and u._def_down > 0.0:
		_add(out, u, "armor_down", "defense", false, u._def_down_t, "削减护甲", _delta("护甲", -u._def_down, false))
	if u._dmg_amp_t > 0.0 and u._dmg_amp > 0.0:
		_add(out, u, "vulnerable", "damage", false, u._dmg_amp_t, "易伤", _delta("受到伤害", u._dmg_amp))


static func _hex_slow(u: SagaUnit) -> bool:
	return u._hex_t > 0.0 and is_equal_approx(u._temp_speed_t, u._hex_t) and is_equal_approx(u.temp_speed, 0.35)


static func _movement(out: Array[Dictionary], u: SagaUnit) -> void:
	# 加速与减速可以独立计时。独立增益、光环和醉酒仍各自相乘。
	if u._parallel_haste_t > 0.0:
		_add(out, u, "haste", "speed", true, u._parallel_haste_t, "加速",
			_delta("移速", u._parallel_haste - 1.0), u._parallel_haste_source)
	if u._temp_speed_t > 0.0 and not is_equal_approx(u.temp_speed, 1.0) and not _hex_slow(u):
		var fast := u.temp_speed > 1.0
		_add(out, u, "haste" if fast else "slow", "speed", fast, u._temp_speed_t,
			"加速" if fast else "减速", _delta("移速", u.temp_speed - 1.0), u._temp_speed_source)
	if u.aura_slow < 1.0:
		_add(out, u, "slow_aura", "speed", false, -1.0, "减速环", _delta("移速", u.aura_slow - 1.0))
	if u.buff_speed > 1.0:
		_add(out, u, "haste_aura", "speed", true, -1.0, "移速光环", _delta("移速", u.buff_speed - 1.0))
	var evade := u._temp_evasion_t > 0.0 and u._temp_evasion > 0.0
	var paired := false
	if u._temp_move_boost_t > 0.0 and u._temp_move_boost > 1.0:
		paired = evade and is_equal_approx(u._temp_move_boost_t, u._temp_evasion_t)
		var info := _delta("移速", u._temp_move_boost - 1.0)
		if paired:
			info += " · " + _evasion_detail(u)
		_add(out, u, "move_boost", "speed", true, u._temp_move_boost_t, "加速", info, "hua_blink" if paired else "")
	if evade and not paired:
		_add(out, u, "evasion", "evade", true, u._temp_evasion_t, "闪避", _evasion_detail(u), "hua_blink")


static func _evasion_detail(u: SagaUnit) -> String:
	return Localize.text("闪避") + " " + _percent(u.current_evasion())


static func _actions(out: Array[Dictionary], u: SagaUnit, b) -> void:
	if u._charge_t > 0.0 or u._charge_dash > 0.0:
		var charging := u._charge_t > 0.0
		var info := Localize.text("蓄力") if charging else Localize.text("冲锋")
		if u._charge_phys_immune:
			info += " · " + Localize.text("物理免疫")
		_add(out, u, "charge", "immune" if u._charge_phys_immune else "speed", true,
			maxf(0.0, u._charge_t) + maxf(0.0, u._charge_dash), "冲锋", info, u._charge_ability_id)
	if u._channel_t > 0.0:
		var skill := ""
		if b != null:
			for ch in b._channels:
				if ch.caster == u:
					skill = String(ch.eff.get("_ability_id", ""))
					break
		_add(out, u, "channel", "channel", true, u._channel_t, "引导中",
			Localize.text("正在引导，眩晕和沉默可打断。"), skill, 0, u._channel_dur)
	if u._invis_t > 0.0:
		var info := Localize.text("攻击或施法后现身。")
		if u._invis_strike_bonus > 0.0:
			info += " " + _delta("破隐伤害", u._invis_strike_bonus, false)
		_add(out, u, "invis", "invis", true, u._invis_t, "隐身", info, _own_skill(u, "invis"))
	elif u._invis_strike_pending > 0.0 and not u._pending_done and is_instance_valid(u._pending_target):
		_add(out, u, "strike", "attack", true, -1.0, "破隐伤害",
			_delta("攻击", u._invis_strike_pending, false), _own_skill(u, "invis"))
	if u._form_t > 0.0:
		var f := u._form
		var parts := PackedStringArray()
		for stat in ["atk_mult", "hp_mult", "speed_mult", "atk_cd_mult"]:
			if not f.has(stat):
				continue
			var label: String = {"atk_mult": "攻击", "hp_mult": "生命", "speed_mult": "移速", "atk_cd_mult": "攻速"}[stat]
			var amount := float(f[stat])
			if stat == "atk_cd_mult":
				amount = 1.0 / maxf(amount, 0.01)
			parts.append(_delta(label, amount - 1.0))
		if f.has("range"):
			parts.append(Localize.text("射程") + " " + _num(float(f.range)))
		_add(out, u, "form", "form", true, u._form_t, "变身", " · ".join(parts) if not parts.is_empty()
			else Localize.text("变身"), _own_skill(u, "transform"))


static func _hero_traits(out: Array[Dictionary], u: SagaUnit) -> void:
	if u._drunk_t > 0.0:
		# 两个值在酒效期间独立重掷，绝不能为提示重新摇点。
		var info := _delta("移速", u._drunk_move - 1.0) + " · " + _delta("攻速", u._drunk_atk - 1.0)
		_add(out, u, "wu_wine", "wine", true, u._drunk_t, "醉酒", Localize.text("醉酒") + " · " + info, "wu_wine")
	if u._phys_immune_t > 0.0:
		var info := Localize.text("物理免疫") + " · " + _delta("攻击", u._drunk_god_bonus_per_hit * u._drunk_god_stacks, false)
		info += " · " + Localize.text("结束时回血") + " " + _num(u._absorbed_phys * 0.5)
		_add(out, u, "wu_drunkgod", "immune", true, u._phys_immune_t, "物理免疫", info, "wu_drunkgod", u._drunk_god_stacks)
	if u._lin_spear_t > 0.0 and u._lin_spear_stacks > 0:
		var cap := int(_effect(u, "lin_predator").get("max_stacks", 3))
		_add(out, u, "lin_predator", "attack", true, u._lin_spear_t, "枪势",
			Localize.text("枪势") + " %d/%d · " % [u._lin_spear_stacks, cap] + Localize.text("满层追加伤害并回血。"),
			"lin_predator", u._lin_spear_stacks)
	if u.hua_lock_active():
		_add(out, u, "hua_pin", "lock", true, -1.0, "五连射",
			Localize.text("锁定目标，普通攻击无视距离。"), "hua_pin", u._hua_lock_shots)


static func _offense(out: Array[Dictionary], u: SagaUnit) -> void:
	if u._temp_atk_t > 0.0 and not is_equal_approx(u.temp_atk, 1.0):
		_add(out, u, "atk_mult", "attack", u.temp_atk > 1.0, u._temp_atk_t, "攻击", _delta("攻击", u.temp_atk - 1.0),
			u._temp_atk_source)
	var flat := u._temp_atk_add_t > 0.0 and not is_zero_approx(u.temp_atk_add)
	var steal := u._temp_lifesteal_t > 0.0 and u.temp_lifesteal > 0.0
	var source := u._lifesteal_source if steal else ""
	if flat:
		var skill := u._temp_atk_add_source
		# 早期存档中可能只有成对的数值和计时；只在李逵已学暴走、两槽同步时恢复归属。
		if skill.is_empty() and source.is_empty() and steal and u.key == "li_kui" \
				and is_equal_approx(u._temp_atk_add_t, u._temp_lifesteal_t) and _own_skill(u, "self_buff") == "li_fury":
			source = "li_fury"
		if skill == "" and steal and is_equal_approx(u._temp_atk_add_t, u._temp_lifesteal_t) \
				and _effect(u, source).get("kind") == "self_buff":
			skill = source
		_add(out, u, "atk_flat", "rage" if skill == "li_fury" else "attack", u.temp_atk_add > 0.0,
			u._temp_atk_add_t, "攻击加成", _delta("攻击", u.temp_atk_add, false), skill)
	if steal:
		_add(out, u, "lifesteal", "lifesteal", true, u._temp_lifesteal_t, "吸血",
			_delta("吸血", u.temp_lifesteal), source)
	if u._temp_atkspeed_t > 0.0 and u.temp_atkspeed > 1.0:
		var info := _delta("攻速", u.temp_atkspeed - 1.0)
		if u.temp_atkspeed < u._aura_atkspeed:
			info += " · " + Localize.text("仅最高值生效")
		_add(out, u, "attack_speed", "attack_speed", true, u._temp_atkspeed_t, "攻速", info, u._atkspeed_source)
	var miss := u._attack_miss_t > 0.0 and u._attack_miss_chance > 0.0
	var suppressed := u._attack_speed_slow_t > 0.0 and u._attack_speed_slow < 1.0
	if suppressed:
		var info := _delta("攻速", u._attack_speed_slow - 1.0)
		var combined := miss and is_equal_approx(u._attack_miss_t, u._attack_speed_slow_t)
		if combined:
			info += " · " + Localize.text("攻击落空") + " " + _percent(u._attack_miss_chance)
			miss = false
		_add(out, u, "attack_slow", "attack_speed", false, u._attack_speed_slow_t, "降低攻速", info,
			"gong_blackrain" if combined else "")
	if miss:
		_add(out, u, "miss", "blind", false, u._attack_miss_t, "攻击落空",
			Localize.text("攻击落空") + " " + _percent(u._attack_miss_chance))


static func _protection(out: Array[Dictionary], u: SagaUnit, b) -> void:
	if u._shield > 0.0 and u._shield_t > 0.0:
		var pool := _num(u._shield)
		if u._shield_peak > 0.0:
			pool += " / " + _num(maxf(u._shield_peak, u._shield))
		_add(out, u, "shield", "shield", true, u._shield_t, "护盾",
			Localize.text("可吸收伤害") + " " + pool, u._shield_ability)
	if u._lin_guard_t > 0.0 and not u._lin_guard_used:
		_add(out, u, "lin_sweep", "defense", true, u._lin_guard_t, "回马枪",
			Localize.text("首次近身受击时反刺。"), "lin_sweep")
	if b != null and not b._lin_duels.is_empty():
		_duels(out, u, b)
	if u._damage_reduction > u._passive_reduction and u._damage_reduction_t > 0.0:
		var winner := _strongest(u, b, u._damage_reduction_sources, "amount", u._damage_reduction)
		var seconds := float(winner.get("seconds", u._damage_reduction_t))
		var skill := String(winner.get("skill", ""))
		var id := "li_axes" if skill == "li_axes" else "reduction"
		var info := Localize.text("减伤") + " " + _percent(u._damage_reduction)
		_add(out, u, id, "defense", true, seconds, "减伤", info, skill, 0, float(winner.get("span", 0.0)))
	if u._aura_atkspeed > 1.0:
		var winner := _strongest(u, b, u._aura_atkspeed_sources, "mult", u._aura_atkspeed)
		var seconds := float(winner.get("seconds", -1.0))
		var skill := String(winner.get("skill", ""))
		var info := _delta("攻速", u._aura_atkspeed - 1.0)
		if u.temp_atkspeed >= u._aura_atkspeed:
			info += " · " + Localize.text("仅最高值生效")
		_add(out, u, "ward_attack", "attack_speed", true, seconds, "光环", info, skill, 0, float(winner.get("span", 0.0)))


static func _duels(out: Array[Dictionary], u: SagaUnit, b) -> void:
	# 点将目标被击杀后标记消失，剩余的攻速和减伤仍由独立计时器管理。
	var as_caster := {}
	var as_target := {}
	for duel in b._lin_duels:
		if float(duel.t) <= 0.0 or (duel.caster != u and duel.target != u):
			continue
		if not is_instance_valid(duel.caster) or not is_instance_valid(duel.target) or duel.caster.hp <= 0.0 or duel.target.hp <= 0.0:
			continue
		if duel.caster == u and float(duel.t) > float(as_caster.get("t", 0.0)):
			as_caster = duel
		if duel.target == u and float(duel.t) > float(as_target.get("t", 0.0)):
			as_target = duel
	if not as_caster.is_empty():
		var info := Localize.text("目标阵亡时刷新 Q/W 并回血") + " " + _percent(as_caster.heal_pct)
		_add(out, u, "lin_chrono", "lock", true, as_caster.t, "豹子头·点将", info, "lin_chrono", 0, float(as_caster.get("span", 0.0)))
	if not as_target.is_empty():
		_add(out, u, "duel_target", "lock", false, as_target.t, "豹子头·点将",
			Localize.text("阵亡会让对方回血并刷新 Q/W。"), "lin_chrono", 0, float(as_target.get("span", 0.0)))


static func _inside(u: SagaUnit, area: Dictionary) -> bool:
	var center: Vector2 = area.pos
	var radius := float(area.r)
	return center.distance_squared_to(u.position) <= radius * radius


static func _strongest(u: SagaUnit, b, sources: Dictionary, field: String, peak: float) -> Dictionary:
	var winner := {}
	for key in sources:
		var state: Dictionary = sources[key]
		var seconds := float(state.t)
		var span := float(state.get("span", 0.0))
		if seconds <= 0.0 or not is_equal_approx(float(state[field]), peak):
			continue
		var skill := ""
		# 直接减伤键与 start_lin_guard、lin_duel、orbit_axes 配对。
		var iid := int(u.get_instance_id())
		if key == -500000 - iid:
			skill = "lin_sweep"
		elif key == -600000 - iid:
			skill = "lin_chrono"
		elif key == -iid and u._stats_mitigation_t > 0.0:
			skill = "li_axes"
		elif b != null and int(key) > 0:
			for ward in b._wards:
				if ward.mode != "banner" or ward.aura_id != key or ward.ally != u.faction:
					continue
				skill = String(ward.get("ability_id", ""))
				# 旗阵每 0.1 秒刷新 0.22 秒容差。站在阵内读旗的时限，离阵再读容差。
				if _inside(u, ward):
					seconds = maxf(seconds, float(ward.t))
					span = float(ward.get("span", 0.0))
				break
		if seconds > float(winner.get("seconds", 0.0)):
			winner = {"seconds": seconds, "skill": skill, "span": span}
	return winner


static func _zones(out: Array[Dictionary], u: SagaUnit, b) -> void:
	# 只查看活跃技能实例。火径和箭雨常有多个残留区域落在同一格，
	# 同类按实际总速率合并，显示最早发生变化的时刻。
	if not b._ground_dots.is_empty() or not b._hua_snipe_dots.is_empty():
		var fields := {}
		for d in b._ground_dots:
			if float(d.t) <= 0.0:
				continue
			var bound := bool(d.get("single_target", false))
			var follow: bool = not bound and d.get("follow") == u and d.get("caster") == u
			if not follow and d.foe != u.faction:
				continue
			if bound:
				if d.get("follow") != u:
					continue
			elif not follow and not _inside(u, d):
				continue
			var rate := float(d.per) / maxf(0.001, float(d.tick))
			var aid := String(d.get("ability_id", ""))
			if rate > 0.0:
				var kind := "dot:" if bound else "area:"
				_pool(fields, "follow:" if follow else kind, aid, rate, d.t, float(d.get("span", 0.0)))
		for d in b._hua_snipe_dots:
			if d.get("target") != u or int(d.get("ticks_left", 0)) <= 0 or float(d.t) <= 0.0:
				continue
			var aid := String(d.get("ability_id", "hua_blade"))
			_pool(fields, "bleed:", aid, u.max_hp * float(d.pct) / maxf(0.001, float(d.tick)), d.t, float(d.get("span", 0.0)))
		for id: String in fields:
			var data: Dictionary = fields[id]
			var detail := Localize.text("每秒伤害") + " " + _num(data.rate)
			if id.begins_with("area:"):
				detail += " · " + Localize.text("离开范围可避开伤害。")
			var follow := id.begins_with("follow:")
			_add(out, u, id, "attack" if follow else "damage", follow, data.t, "持续伤害", detail,
				data.skill, data.n if data.n > 1 else 0, data.span)
	if not u.is_building and not b._wards.is_empty():
		var heals := {}
		for w in b._wards:
			if w.ally != u.faction or float(w.t) <= 0.0 or not _inside(u, w):
				continue
			if w.mode != "heal" and not (w.mode == "banner" and w.banner_kind == "loyalty" and not u.is_captive):
				continue
			if float(w.heal) > 0.0:
				_pool(heals, "heal:", String(w.get("ability_id", "")), float(w.heal) / maxf(0.001, float(w.pulse)), w.t, float(w.get("span", 0.0)))
		for id in heals:
			var data: Dictionary = heals[id]
			var detail := Localize.text("每秒回血") + " " + _num(data.rate)
			_add(out, u, id, "heal", true, data.t, "治疗", detail, data.skill, data.n if data.n > 1 else 0, data.span)
	if not b._orbit_zones.is_empty() or not b._fire_trails.is_empty():
		var attacks := {}
		for z in b._orbit_zones:
			if z.caster == u and float(z.t) > 0.0:
				_pool(attacks, "orbit:", String(z.get("ability_id", "")), float(z.dmg) / maxf(0.001, float(z.tick)), z.t, float(z.get("span", 0.0)))
		for f in b._fire_trails:
			if f.caster == u and float(f.t) > 0.0:
				_pool(attacks, "trail:", String(f.get("ability_id", "")), float(f.dps), f.t, float(f.get("span", 0.0)))
		for id in attacks:
			var data: Dictionary = attacks[id]
			var detail := Localize.text("每秒伤害") + " " + _num(data.rate)
			_add(out, u, id, "attack", true, data.t, "持续伤害", detail, data.skill, data.n if data.n > 1 else 0, data.span)


static func _pool(groups: Dictionary, key: String, skill: String, rate: float, seconds: float, span: float) -> void:
	var id := key + skill
	var obj: Dictionary = groups.get_or_add(id, {"skill": skill, "rate": 0.0, "t": seconds, "span": span, "n": 0})
	obj.rate += rate
	if seconds < float(obj.t):
		obj.t = seconds
		obj.span = span
	obj.n += 1


static func _ambient(out: Array[Dictionary], u: SagaUnit, b) -> void:
	if u.is_summon:
		var ttl := u._summon_ttl if u._summon_ttl > 0.0 else -1.0
		var info := Localize.text("时间耗尽后消散。") if ttl > 0.0 else Localize.text("召唤")
		_add(out, u, "summon", "summon", true, ttl, "召唤", info, u.stat_ability_id)
	if u.garrisoned and u.hp < u.max_hp and is_instance_valid(u.garrison_holder) \
			and u.garrison_holder.hp > 0.0 and u.garrison_holder.passengers.has(u):
		_add(out, u, "garrison_heal", "heal", true, -1.0, "驻扎", Localize.text("每秒回血") + " 9")
	if u.is_building or u.garrisoned or u.is_captive:
		return
	if u.hidden_in_reeds:
		_add(out, u, "reeds", "invis", true, -1.0, "芦苇隐蔽", Localize.text("敌军需靠近才能发现。"))
	if u.buff_atk > 1.0:
		# 战斗层把科技乘进 buff_atk；永久研究结果不应显示成技能光环。
		var tech := 1.0
		if b != null:
			if u.faction == SagaUnit.FACTION_LIANG:
				tech = float(b.hero_tech_atk if u.is_hero else b.tech_atk)
			elif is_instance_valid(b.level) and b.level.has_method("faction_attack_tech_mult"):
				tech = float(b.level.faction_attack_tech_mult(u))
		if tech > 0.0 and u.buff_atk > tech and not is_equal_approx(u.buff_atk, tech):
			_add(out, u, "attack_aura", "attack", true, -1.0, "光环", _delta("攻击", u.buff_atk / tech - 1.0))
	if is_instance_valid(u.map) and u.map.w > 0 and u.map.h > 0 and not u.map.grid.is_empty():
		var factor := u.map.speed_mult_at(u.position, u.faction, u.movement_profile)
		if factor > 0.0 and not is_equal_approx(factor, 1.0):
			_add(out, u, "terrain", "speed", factor > 1.0, -1.0,
				"地形加速" if factor > 1.0 else "地形减速", _delta("移速", factor - 1.0))
	if u.hp < u.max_hp:
		var regen := u._passive_regen()
		if u.faction == SagaUnit.FACTION_LIANG and u._combat_cool <= 0.0:
			regen += 2.5
		if regen > 0.0:
			_add(out, u, "regen", "heal", true, -1.0, "回血", Localize.text("每秒回血") + " " + _num(regen))
