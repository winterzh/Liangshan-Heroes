extends RefCounted
## 本局演武的临时调整。共用原英雄技能门槛、点数和重算公式，从不改 Defs 或训练记录。
const INITIAL:=6

static func ranks(hero:SagaUnit)->Array:
	var points:=[]
	for slot:Dictionary in hero.ability_slots:points.append(int(slot.rank))
	return points

static func limit(hero:SagaUnit,i:int,level:int)->int:
	var last:=hero.slot_count()>1 and i==hero.slot_count()-1
	var allowed:=0
	for gate in ([6,8,10] if last else [1,3,5]):
		if level>=gate:allowed+=1
	return allowed

static func prepare(hero:SagaUnit,level:=INITIAL)->void:
	var n:=hero.slot_count()
	var points:=[]
	points.resize(n)
	points.fill(0)
	var left:=level
	# 四技按 Q、W、E 开路，第六级留给绝招。只有一至三技的大将按实有栏位分配。
	if n>1 and level>=6:
		points[n-1]=limit(hero,n-1,level)
		left-=int(points[n-1])
	for r in range(1,4):
		for i in n:
			if left>0 and points[i]<r and limit(hero,i,level)>=r:
				points[i]=r
				left-=1
	hero.restore_progress(level,.0,left,points)
	refresh(hero)

static func refresh(hero:SagaUnit)->void:
	for i in hero.slot_count():
		var slot:Dictionary=hero.ability_slots[i]
		slot.cd_t=.0
		slot.charges=hero.slot_max_charges(i)
		slot.recharge_t=.0

static func set_level(hero:SagaUnit,next:int)->void:
	var points:=ranks(hero)
	var n:=clampi(next,1,SagaUnit.HERO_MAX_LEVEL)
	var left:=n
	for i in points.size():
		points[i]=mini(int(points[i]),limit(hero,i,n))
		left-=int(points[i])
	# 优先保留原有等级较低的技能，回退时不得透支。
	while left<0:
		var index:=points.find(points.max())
		points[index]-=1
		left+=1
	var ratio:=hero.hp/hero.max_hp
	hero.restore_progress(n,.0,left,points)
	hero.hp=clampf(ratio*hero.max_hp,1.,hero.max_hp)

static func rank_down(hero:SagaUnit,i:int)->void:
	var points:=ranks(hero)
	if i<0 or i>=points.size() or int(points[i])<=0:return
	points[i]-=1
	var ratio:=hero.hp/hero.max_hp
	hero.restore_progress(hero.hero_level,hero.hero_xp,hero.skill_points+1,points)
	hero.hp=clampf(ratio*hero.max_hp,1.,hero.max_hp)

static func command(b,hero:SagaUnit,key:String,i:=-1)->bool:
	if b.level.id()!="wind_exercise" or not b.is_inside_tree() or b.phase!=b.Phase.FIGHT or b.get_tree().paused:return false
	if not is_instance_valid(hero) or hero not in b.units or hero.faction!=0 or hero.hp<=0. or not hero.is_hero or hero.story_outcome!="" or hero.garrisoned or not hero._hero_leveled:return false
	if hero._cast_t>0. or hero._charge_t>0. or b.unit_action_queue_busy(hero):
		b.msg("待当前招式结束后再调整。")
		return false
	if key in ["higher","lower"] and (i<0 or i>=hero.slot_count()):return false
	match key:
		"up","down":
			var n:=hero.hero_level+(1 if key=="up" else -1)
			if n<1 or n>SagaUnit.HERO_MAX_LEVEL:return false
			set_level(hero,n)
		"lower":
			if int(hero.ability_slots[i].rank)<=0:return false
			rank_down(hero,i)
		"higher":
			if not hero.can_learn(i):return false
			b.learn_slot(hero,i)
		"full":
			prepare(hero,SagaUnit.HERO_MAX_LEVEL)
		"reset":
			prepare(hero)
		"recover":
			hero.hp=hero.max_hp
		"cooldowns":
			refresh(hero)
		_:return false
	b.cancel_armed()
	b.hud.update_selection_panel(b.selection)
	return true
