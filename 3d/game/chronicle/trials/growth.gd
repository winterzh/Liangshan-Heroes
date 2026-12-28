extends RefCounted
## 全队共享战斗经验。只在步间结算，避免一次范围攻击中途升级改变后续命中的威力。
const RANKS:=[[1,2,7],[1,3,8],[1,4,10],[6,9,12]]
# 按当前等级索引。第一幕清掉守军后即可带一阶大招打蒋门神。
const XP_TO_NEXT:=[0,40,80,120,160,200,250,300,350,400,450,500]
const LIMIT:=SagaUnit.HERO_MAX_LEVEL
var level:=1
var xp:=0
var earned:=0

func needed()->int:
	return XP_TO_NEXT[level] if level<LIMIT else 0

func rank(slot:int)->int:
	var steps:Array=RANKS[slot]
	if level<steps[0]:return 0
	return 3 if level>=steps[2] else (2 if level>=steps[1] else 1)

func next_rank(slot:int)->int:
	var now:=rank(slot)
	return RANKS[slot][now] if now<3 else 0

func collect(row:Dictionary)->void:
	if level<LIMIT:earned+=20 if row.boss else (5 if row.get("officer",false) else 1)

func apply(h:Dictionary)->void:
	var u:SagaUnit=h.unit
	if not is_instance_valid(u) or u.hp<=0.:return
	u.hero_level=level
	u.hero_xp=xp
	for slot in 4:u.ability_slots[slot].rank=rank(slot)
	# 共用战场内的等级、被动、装备和变身计算。保留气血比例、当前冷却和充能。
	u._recompute_hero_stats()

func settle(run)->void:
	if earned<=0:return
	xp+=earned
	earned=0
	var before:=level
	while level<LIMIT and xp>=needed():
		xp-=needed()
		level+=1
	if level==LIMIT:xp=0
	if level==before:
		for h in run.heroes:
			if is_instance_valid(h.unit):h.unit.hero_xp=xp
		return
	var detail:="攻击、气血提升"
	for i in 4:
		if before<RANKS[i][0] and level>=RANKS[i][0]:
			detail="解锁"+run.leader.info.skills[i].name
			break
		if level in RANKS[i]:detail="%s升至%d阶"%[run.leader.info.skills[i].name,rank(i)]
	for h in run.heroes:
		run.arts.describe(h.key)
		apply(h)
		if not is_instance_valid(h.unit) or h.unit.hp<=0.:continue
		h.unit.heal(h.unit.max_hp*run.care.amount(run.care.LEVEL)*(level-before),h.unit,"trial_level")
		run.battle.spawn_levelup(h.unit.position)
	run.events.append(["note","全队升至 %d 级　·　%s"%[level,detail]])
