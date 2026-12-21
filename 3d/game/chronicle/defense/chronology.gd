extends RefCounted
## Snapshots at initial deployment, each wave's arrival, and the final verdict.
## Store integers, not references to actors. Opening, wave and outcome can
## share the same game second and remain distinct in the chart.
enum { WAVE, CLOCK, HALL, EAST, MAIN, FOES, GUARD, WORKERS, KILLS, GOLD, WOOD, AGE, FALLEN, STRIDE }
const RESUME:=-2
const FINISH:=-1
const LIMIT:=1001

static func health(u)->int:
	if not is_instance_valid(u) or u.hp<=0.:return 0
	return clampi(ceili(u.hp*100./maxf(u.max_hp,1.)),1,100)

static func capture(b, wave:int, data:PackedInt32Array)->void:
	if data.size()>=LIMIT*STRIDE:return
	var east:=0
	var main:=0
	var guard:=0
	var foes:=0
	var workers:=0
	for u in b.units:
		if not is_instance_valid(u) or u.hp<=0. or u.is_resource:continue
		if u.faction==u.FACTION_LIANG:
			if u.is_building:
				match str(u.get_meta("liangshan_gate_id","")):
					"main":main=health(u)
					"east":east=health(u)
			elif u.is_worker:workers+=1
			elif not u.is_summon:guard+=1
		elif u.faction==u.FACTION_GUAN and not u.is_building and u.story_outcome=="":foes+=1
	data.append_array(PackedInt32Array([
		wave,roundi(b.time_played),health(b.level.hall),east,main,foes,guard,workers,b.kills,
		b.gold,b.wood,b.current_age,int(b.level.defense_totals.get("fallen",0))]))

static func timestr(sec:int)->String:
	if sec>=3600:return "%d:%02d:%02d"%[sec/3600,sec/60%60,sec%60]
	return "%02d:%02d"%[sec/60,sec%60]

static func available(report:Dictionary)->bool:
	var data:Variant=report.get("timeline")
	return data is PackedInt32Array and data.size()>=STRIDE*2 and data.size()<=LIMIT*STRIDE and data.size()%STRIDE==0

static func caption(data:PackedInt32Array,index:int)->String:
	var mark:=data[index*STRIDE+WAVE]
	if mark==RESUME:return "续战"
	return "开局" if mark==0 else ("终局" if mark==FINISH else "第 %d 波"%mark)
