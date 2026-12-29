extends RefCounted
## 只在巨菇之乱启用。百分比按普通档存储，面板和实际结算共用一个入口。
## 时间只读整局战斗步数。暂停、翻书、换将和整备都不能推进或清空药品冷却。
const Board=preload("res://chronicle/trials/level.gd")
const FACTOR:=[1.5,1.,.5]
const EVERY:=30
const ORB:=.08
const RADIUS:=2.5
const LAND:=9
const FLIGHT:=8
const RATION:=.20
const LEVEL:=.15
const DRAUGHT:=.30
const CAPACITY:=3
const COOLDOWN:=360
# 巨将的三个保命机会有独立档位，不能再乘一次通用倍率。
const ARRIVAL:=[.75,.50,.0]
const REPLY:=[.08,.05,.0]
const DRUMS:=[.15,.08,.0]
var tier:=1
var bottles:=2
var ready_at:=0
var orbs:Array[Dictionary]=[]
var collected:=0
var _carry:=0

static func scale(amount:float,difficulty:int)->float:
	return amount*FACTOR[difficulty]

static func percent(rate:float)->String:
	return String.num(rate*100.,4).trim_suffix(".0")+"%"

func amount(base:float)->float:
	return scale(base,tier)

func label(base:float)->String:
	return percent(amount(base))

func remaining(elapsed:int)->int:
	return maxi(0,ready_at-elapsed)

func refill()->bool:
	if bottles>=CAPACITY:return false
	bottles+=1
	return true

func drink(run)->void:
	if run.army.sealed_medicine:
		run.events.append(["note","浴火重生后，本关无法饮药"])
		return
	if bottles<=0 or remaining(run.elapsed)>0:return
	var used:=false
	for h in run.living(run.heroes):
		var u:SagaUnit=h.unit
		if u.hp>=u.max_hp and h.state.get("spores",0)<=run.glyphs.time:continue
		h.state.spores=0
		u.heal(u.max_hp*amount(DRAUGHT),u,"health_potion")
		_glow(run,u)
		used=true
	if not used:
		run.events.append(["note","队伍气血已满"])
		return
	bottles-=1
	ready_at=run.elapsed+COOLDOWN
	run.glyphs.used_medicine(run)

func _glow(run,u:SagaUnit)->void:
	if run.glyphs.scene:run.arena.manifest("supplies",u.position,{"caster":u})

func party(run,share:float,source:String)->float:
	if share<=0.:return .0
	var total:=.0
	for h in run.living(run.heroes):
		var u:SagaUnit=h.unit
		var gain:=u.heal(u.max_hp*share,u,source)
		if gain>0.:
			total+=gain
			_glow(run,u)
	return total

func arrival(run)->void:
	for h in run.living(run.heroes):
		var u:SagaUnit=h.unit
		var delta:float=u.max_hp*ARRIVAL[tier]-u.hp
		if delta>0. and u.heal(delta,u,"giant_respite")>0.:_glow(run,u)

func won(run)->void:
	# 只在 FIGHT → WON 时交付一次。换页、重开图鉴和试选路线都不会补第二次。
	if run.boss:
		bottles=CAPACITY
		party(run,amount(1.),"victory")
	else:refill()
	# 若最后一击刚好凑足三十杀，留给下一关入口。早已落地但没捡的球留在原地。
	_carry=0
	for orb in orbs:
		if orb.fly>0 or run.elapsed-orb.born<LAND:_carry+=1

func enter(run)->void:
	orbs.clear()
	for i in _carry:
		drop(run,run.leader.p+Vector2(3.5,i*1.2))
	_carry=0

func drop(run,at:Vector2)->void:
	orbs.append({"p":run.ground(at),"born":run.elapsed,"fly":0,"target":0})
	if run.kills==EVERY:
		run.events.append(["note","走近碧玉血球，全队回复 "+label(ORB)+" 气血"])

func step(run)->void:
	if orbs.is_empty():return
	var party_alive:Array=run.living(run.heroes)
	# 相邻掉落先吸最近一颗。上一颗落定后再查全队缺口，足量时其余血球留在地上。
	for i in orbs.size():
		var orb:=orbs[i]
		if orb.fly==0:continue
		var target:Dictionary=run._by_id.get(orb.target,{})
		if not target.has("key") or not is_instance_valid(target.unit) or target.unit.hp<=0.:
			orb.fly=0
			orb.target=0
			return
		orb.fly+=1
		if orb.fly<=FLIGHT:return
		if party(run,amount(ORB),"trial_orb")>0.:
			collected+=1
			orbs.remove_at(i)
			run.glyphs.caught_orb(target,orb.p)
			run.events.append(["sound","coin"])
		else:
			orb.fly=0
			orb.target=0
		return
	if not party_alive.any(func(h):return h.unit.hp<h.unit.max_hp):return
	var nearest:=RADIUS*RADIUS
	var chosen:Dictionary={}
	var recipient:=0
	for h in party_alive:
		var pos:=Board.meters(h.unit.position)
		for orb in orbs:
			if run.elapsed-orb.born<LAND:continue
			var gap:float=orb.p.distance_squared_to(pos)
			if gap<=nearest:
				nearest=gap
				chosen=orb
				recipient=h.unit.entity_id
	if chosen:
		chosen.target=recipient
		chosen.fly=1
