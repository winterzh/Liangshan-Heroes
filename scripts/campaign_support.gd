extends RefCounted
## New sorties only. Restoring an older mission with no tactic keeps its original
## units, and reloading an active mission never runs deploy() a second time.
const Catalog := preload("res://scripts/campaign_tactics.gd")
const PREFIX := "campaign_tactic:"
const SPENT := "campaign_tactic_spent"
const LABELS := {
	"lin_guard":["林冲护阵", "林冲在前营接应，首次掩护回撤的同伴六秒。"],
	"lu_escort":["鲁智深护送", "当年护送林冲的鲁智深可在脱困后就近护住二人。"],
	"chao_rally":["晁盖聚众", "晁盖调两人到西街，首次集结加快，南巷人手较少。"],
	"disguise":["分路乔装", "仿照黄泥冈枣客计，三人扮作脚夫。起事后暂避耳目，动手即露。"],
	"wu_advance":["武松开路", "武松领队靠前待命，接令后能更快赶到南门。"],
	"wu_intercept":["武松截追", "武松在撤离路上从侧翼阻住第一拨追兵。"],
	"hook_line":["徐宁布阵","两名钩镰手在北侧芦苇边待命，首轮便于伏击。"],
	"flank_supply":["先断辎重","刀弓从北侧路出发，首次破辎重营额外缴获35金、20木。"],
	"reserve_hooks":["留队换防","两名钩镰手居中待命，首次奉命去南北两路时加速八秒。"],
	"pincer":["两翼夹击","钩镰手分守两翼，首次连锁破阵时邻骑多停一秒。"],
	"south_gate":["南门接应","两名刀兵在南门外待命，留心西营袭扰。"],
	"shi_scout":["时迁探路","时迁从巷口出发，首次被灯巡盘查时多些脱身时间。"],
	"outer_harbor":["水寨先遣","阮氏两艘接应船在外港待令，可以更早接应火船。"],
	"shore_guard":["岸军接防","四人靠近东山关布防，首次接战时获得六秒掩护。"],
	"fire_wind":["借火乘风","两艘接应船在引火水域侧后待命，点火后加速撤离。"],
	"split_shores":["分守两岸","六人分驻两岸，首次奉命换防的士兵加速八秒。"],
	"naval_ambush":["水军设伏","接应船藏在港汊侧翼，阮小七诱敌成功后加速合围。"],
	"dock_guard":["渡口接应", "一队人马守在渡口，可回援法场。"],
	"north_mine":["北矿先遣", "先遣队靠近北矿，便于抢矿扩军。"],
	"south_camp":["前营接应", "江州旧部直抵南营，初次接敌减伤。"],
	"old_friends":["故人探路", "白龙庙故人探得偏门小路，首次佯攻可多争取四秒。"],
}


static func available(level_id: String) -> Array[String]:
	var options: Array[String] = []
	if not LABELS.has(Catalog.BASE.get(level_id, "")): return options
	for key in Catalog.options(level_id, Campaign.records):
		if LABELS.has(key):
			options.append(key)
	return options


static func preferred(level_id: String, choice := "") -> String:
	var choices := available(level_id)
	if choices.is_empty(): return ""
	if choice in choices: return choice
	var last := Campaign.remembered_support(level_id)
	if last in choices: return last
	if "naval_ambush" in choices: return "naval_ambush"
	if "fire_wind" in choices: return "fire_wind"
	if "shi_scout" in choices: return "shi_scout"
	if "pincer" in choices: return "pincer"
	if "flank_supply" in choices: return "flank_supply"
	if "disguise" in choices: return "disguise"
	if "chao_rally" in choices: return "chao_rally"
	if "old_friends" in choices: return "old_friends"
	if "south_camp" in choices: return "south_camp"
	return choices.front()


static func selected(mission) -> String:
	if mission == null: return ""
	for key: String in LABELS:
		if mission.has_event(PREFIX + key): return key
	return ""


static func bind_sortie(battle, level_id: String) -> void:
	var order: Dictionary = battle.get_meta(&"campaign_orders", {})
	if battle.has_meta(&"campaign_orders"):
		battle.remove_meta(&"campaign_orders")
	if order.get("owner") != Campaign.cloud_owner or order.get("level") != level_id:
		order = {}
	var key := preferred(level_id, order.get("choice", ""))
	if key == "": return
	battle.mission.events[PREFIX + key] = true
	if order.get("remember", false) and order.get("choice") == key:
		Campaign.remember_support(level_id, key)


# Render this win's contribution from the frozen result. Avoid claiming a
# first-time unlock, and do not mention goals only achieved in another run.
static func victory_lines(level_id: String, result: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	if not result.get("core_cleared", false) or not Catalog.REWARDS.has(level_id): return lines
	var reward: Dictionary = Catalog.REWARDS[level_id]
	var destinations := {}
	for pair in [[reward.clear, reward.target], [reward.special, reward.destination]]:
		var key: String = pair[0]
		if not LABELS.has(key): continue
		if key == reward.special and not result.get("done_ids", []).has(reward.goal): continue
		if not destinations.has(pair[1]): destinations[pair[1]] = PackedStringArray()
		destinations[pair[1]].append(Localize.text(LABELS[key][0]))
	for destination: String in destinations:
		var idx := Campaign.index_for_id(destination)
		if idx < 0: continue
		var title := Localize.text(Campaign.LEVELS[idx].title)
		lines.append(Localize.format_text("%s可用支援 · %s", [title, " / ".join(destinations[destination])], false))
	return lines


static func announce(mission) -> void:
	var key := selected(mission)
	if key != "":
		mission.set_feedback(describe(key), 6.0)


static func describe(key: String) -> String:
	if not LABELS.has(key): return ""
	return Localize.text(LABELS[key][0]) + " · " + Localize.text(LABELS[key][1])
