extends RefCounted
# 头像、姓名和鬓饰共用同一判断。快活林的 _begin_special 借眩晕锁住起手，
# 余下的 0.1 秒在冲撞期间暂停倒计时。只认该关本人和当前招式，
# 不从上帧缓存推断来源，读档后仍可区分更长的真实控制和收招破绽。
static func shows_stun(unit: SagaUnit, ahead := .0) -> bool:
	if unit._stun_t <= ahead:
		return false
	if unit.key != "jiang_menshen" or not is_instance_valid(unit.battle) or not "level" in unit.battle:
		return true
	var level = unit.battle.level
	if not is_instance_valid(level) or level.id() != "level7" or level.get("menshen") != unit:
		return true
	if level.st != level.SHOWDOWN or level.exposed_left > .0:
		return true
	var windup: float = level.fist_windup
	if windup <= .0:
		# 旧档可能没有冲撞技能编号，以关卡记录为准。冲程归零后还有一帧等待关卡结算。
		if level.get("charge_running") != true or unit._charge_ability_id not in ["", "mengzhou_menshen_rush"]:
			return true
	return unit._stun_t > maxf(.0, windup) + .1 + .000001
