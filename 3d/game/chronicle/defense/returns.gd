extends RefCounted
## 驻守结果在胜败判定时冻结。统计来源为战局结算事件，不根据屏幕表现反推。
const Sortie=preload("res://chronicle/defense/sortie.gd")
const Logbook=preload("res://chronicle/defense/chronology.gd")
const IDS:=["hall","main","east","ford"]
const NAMES:=["忠义堂","山前关","东山关","水寨关"]
const LANE_GATES:=["east","ford","main"]
const POST_KEYS:=["waiting","replaced","recalled","repelled","sealed"]
const POST_COLUMNS:=["候补敌塔","已补位","撤回敌塔","撤回陆军","封岸（秒）"]

# A live reading and a settlement use the same columns. Reserve towers that
# never came ashore do not belong in the tally of dispatched combatants.
static func shore(level,now:float)->Dictionary:
	if not level.has_method("emplacement_status"):return {}
	var result:Dictionary=level.emplacement_status()
	var blocked:=[0,0,0]
	for i in 3:
		var since:=float(level.shore_since[i])
		if since>=0.:blocked[i]=maxi(1,ceili(now-since))
	result.sealed=blocked
	for key in POST_KEYS:
		if shore_count(result,key)>0:return result
	return {}

static func shore_count(data:Dictionary,key:String,lane:=-1)->int:
	var values=data.get(key)
	if not values is Array:return 0
	var amount:=0
	for i in mini(3,values.size()):
		if lane>=0 and i!=lane:continue
		if values[i] is int or values[i] is float:amount+=maxi(0,int(values[i]))
	return amount

static func defenses(b)->Dictionary:
	var result:={}
	if b.map.hero_route and b.map.has_meta("three_roads"):
		var hall = b.level.hall
		if is_instance_valid(hall) and hall.hp > 0. and hall.faction == SagaUnit.FACTION_LIANG:
			result.hall = hall
		for id in b.map.gate_occupants:
			var gate = b.map.gate_occupants[id]
			if is_instance_valid(gate) and gate.hp > 0. and gate.faction == SagaUnit.FACTION_LIANG:
				result[id] = gate
		return result
	for u in b.units:
		if not is_instance_valid(u) or u.hp<=0. or u.faction!=SagaUnit.FACTION_LIANG:continue
		if u==b.level.hall:result.hall=u
		elif u.has_meta("liangshan_gate_id"):result[str(u.get_meta("liangshan_gate_id"))]=u
	return result

static func status(u)->int:
	return Logbook.health(u)

static func heroes(b)->Dictionary:
	var totals:Dictionary=b.hero_combat_stats.duplicate(true)
	for key in totals:
		var progress:Dictionary=b.hero_progress.get(key,{})
		totals[key]["level"]=int(progress.get("level",1))
		totals[key]["rank_by_slot"]=progress.get("ranks",[]).duplicate()
		totals[key]["standing"]=false
	for u in b.units:
		if not is_instance_valid(u) or u.hp<=.0 or not u.is_hero or u.faction!=SagaUnit.FACTION_LIANG or u.is_summon or not totals.has(u.key):continue
		totals[u.key].level=u.hero_level
		totals[u.key].rank_by_slot=u.ability_slots.map(func(slot:Dictionary)->int:return int(slot.get("rank",0)))
		totals[u.key].standing=true
	return totals

static func snapshot(b, for_watch := false, occupants := {})->Dictionary:
	var level=b.level
	var record:Dictionary=level.defense_totals.duplicate(true)
	var posts:=shore(level,b.time_played)
	if not posts.is_empty():record.shore=posts
	var alive: Dictionary = occupants if for_watch else defenses(b)
	var health:={}
	# 门破以后已没有单位，地图标记仍在。旧局不写入不存在的第四项。
	for id in IDS:
		if id=="ford" and not b.map.has_meta("three_roads"):continue
		health[id]=status(alive.get(id))
	record.merge({"title":Sortie.caption(b.options),"bracket":Sortie.bracket(b.options),
		"wave":level.presence_wave(),"waves":level.presence_wave_total(),"time":roundi(b.time_played),
		"forts":health,"age":b.current_age,"tech":b._tech_done.size(),"population":b.population_summary(),
		"gold":b.gold,"wood":b.wood,"kills":b.kills,"scale":b.enemy_count_mult(),
		"hero_scale":Campaign.hero_mult if Campaign.scale_on else 1.,"auto":b.ai_friendly,
		"lanes":level.tally_by_lane.duplicate(true),"heroes":{} if for_watch else heroes(b),"seed":str(b.run_seed)},true)
	if b.phase==SagaBattle.Phase.END:
		var history:PackedInt32Array=level.march_log.duplicate()
		Logbook.capture(b,Logbook.FINISH,history)
		record.timeline=history
		record.gate_falls=level.gate_falls.duplicate()
	return record

static func format_report(row:Dictionary)->String:
	var summary:=PackedStringArray()
	var sec:=int(row.time)
	var title:=str(row.title) if row.get("bracket","")=="custom" else Localize.text(row.title)
	summary.append(Localize.text("%s    %s    第 %d / %d 波    歼敌 %d    敌将 %d")%[
		title,Logbook.timestr(sec),row.wave,row.waves,row.kills,int(row.get("boss",0))])
	var health:=PackedStringArray()
	for i in IDS.size():
		if not row.forts.has(IDS[i]):continue
		var value:=int(row.forts[IDS[i]])
		health.append(Localize.text(NAMES[i])+" "+(str(value)+"%" if value>0 else Localize.text("失守")))
	summary.append("    ".join(health))
	var lane_counts:=PackedStringArray()
	for lane in ["山前大路","鸭嘴滩","金沙滩"]:
		var line:Dictionary=row.lanes.get(lane,{})
		lane_counts.append("%s %d/%d"%[Localize.text(lane),int(line.get("dead",0)),int(line.get("in",0))])
	summary.append(Localize.text("续战后分路" if row.has("legacy_since") else "歼敌 / 来敌")+"    "+"    ".join(lane_counts))
	var posts:Dictionary=row.shore if row.get("shore") is Dictionary else {}
	var fleet:=int(row.get("recalled_ships",0))
	var notes:=PackedStringArray()
	if fleet>0:notes.append(Localize.text("战船返航 %d 艘")%fleet)
	for i in POST_KEYS.size():
		var count:=shore_count(posts,POST_KEYS[i])
		if count>0 and POST_KEYS[i]!="sealed":notes.append(Localize.text(POST_COLUMNS[i])+" "+str(count))
	if not notes.is_empty():summary.append("    ".join(notes))
	summary.append(Localize.text("采金 %d    伐木 %d    竣工 %d    研究 %d    机关触发 %d/%d")%[
		int(row.get("earned_gold",0)),int(row.get("earned_wood",0)),int(row.get("built",0)),
		int(row.tech),int(row.get("triggered",0)),int(row.get("placed",0))])
	summary.append(Localize.text("赏金 %d    市集换入金 %d    换入木 %d    余金 %d    余木 %d")%[
		int(row.get("bounty",0)),int(row.get("bought_gold",0)),int(row.get("bought_wood",0)),row.gold,row.wood])
	summary.append(Localize.text("招募 %d    英雄重返 %d    我军阵亡 %d    修复耐久 %d")%[
		int(row.get("trained",0)),int(row.get("revived",0)),int(row.get("fallen",0)),roundi(row.get("repaired",0.))])
	return "\n".join(summary)
