extends "verse.gd"
var pack:=[]
var source:SagaUnit
var injured:SagaUnit
var tracked:={}
var life:={}
var rounds:=0
var herbs:=0
var resting:=0
var target:SagaUnit

func before(slot:int,_at:Vector2,_tgt,r:float,_eff:Dictionary)->Dictionary:
	if slot==Q and take("按脉识敌"):return {"r":r+M}
	if slot==R:
		life.clear()
		for ally in [u]+pack.filter(live):life[ally.entity_id]=ally.hp>=ally.max_hp
	return {}

func cast(slot:int,data:Dictionary)->void:
	var group=targets(slot,data)
	var at:Vector2=data.target
	var dir=direction(p,at)
	if slot==Q:
		if group:
			for beast in pack.filter(live):
				if beast.hp<beast.max_hp and beast.position.distance_to(p)<155. and (beast._target in group or tracked.get(beast.entity_id) in group):
					gift(180)
					break
			if has("缰上铜铃"):
				var first=group[0]
				mark(first,"铜铃",90,"gold")
				for beast in pack.filter(live):
					if live(first):beast.order_attack(first)
					later(90,release_pet.bind(beast))
			if has("草药识路"):zone("草药",at,33.,135,"jade","orb")
			if take("一骑回头"):
				beam(p,group[0].position,13,"gold")
				strike(group[0],.7)
			if take("独行备马"):
				for v in group.filter(infantry).slice(0,2):push(v,dir.orthogonal(),31.)
		if has("横缰止步"):
			var end=at+dir.orthogonal()*49.
			beam(at,end,11,"gold")
			for v in line(at,end,14.):
				if infantry(v):
					push(v,dir.orthogonal(),13.)
					break
		if has("一鞭两梢"):
			for s in [1.,-1.]:
				var tail=at+dir.rotated(s*.83)*63.
				beam(at,tail,13,"jade")
				for v in line(at,tail,14.):slow(v,.64,1.4)
		if herbs:
			_needles(p,herbs)
			icons.erase("药篓三味")
			herbs=0
	if slot==W:
		pack=troupe(data)
		rounds=0
		tracked.clear()
		if pack.size()<2:return
		if has("驯马分缰"):
			var foes=near(p,241.)
			for i in 2:
				var v=pack[i]
				wait_at(v,free_at(p,p+dir.orthogonal()*(33. if i else -33.)),false)
				if foes:v.order_attack(foes.back() if i else foes.front())
		if has("值夜轮班"):_swap_watch()
		if has("踏草生风"):
			for v in pack:
				var nest=zone("草窠",v.position,27.,96,"jade")
				nest.pet=v
		if has("解鞍归主"):offer(W,"解鞍归主",1048,"卸鞍")
	if slot==R:
		var healed=[]
		var over=0
		for row in data.contacts:
			var v=row.get("unit")
			if not live(v) or v not in pack and v!=u:continue
			healed.append(v)
			if life.get(v.entity_id,false):over+=1
		if has("余药换针"):_needles(p,mini(over,3))
		if has("一骑回头") and healed==[u]:arm("一骑回头",180)
		if has("归队大哨"):
			var swept=[]
			for v in pack.filter(live):
				for other in line(v.position,p,35.):
					if infantry(other) and other not in swept:
						swept.append(other)
						push(other,dir.orthogonal(),32.)
						break
				release_pet(v,p)
		if has("群马横栏"):
			var fence=snare_trace(p+dir*51.,dir.orthogonal(),89.,108,"马栏","gold","pikes")
			fence.left=3

func _needles(at:Vector2,n:int)->void:
	for v in near(at,222.).slice(0,n):shoot(at,v,.45)

func _swap_watch()->void:
	if pack.size()<2:return
	for i in 2:
		var beast=pack[i]
		if not live(beast):continue
		if i==rounds%2:
			beast.order_move(free_at(p,p+forward().orthogonal()*33.))
			beast.set_stance(SagaUnit.STANCE_DEFEND)
		else:
			beast.set_stance(SagaUnit.STANCE_AGGRO)
			var v=closest(beast.position,276.)
			if v:beast.order_attack(v)
	rounds+=1

func recast(slot:int,_at:Vector2)->void:
	if slot==W and take("解鞍归主"):
		var companions=pack.filter(live)
		if companions:
			companions[0].order_stop()
			companions[0]._summon_ttl=.02
			arm("解鞍归主",120)
			ready_again.erase(W)

func pet_defend(v:SagaUnit,attacker,amount:float,_source:String,basic:bool)->float:
	if v not in pack or not live(attacker):return amount
	tracked[v.entity_id]=attacker
	if has("天恩护犊") and basic and attacker.is_ranged and once("护犊连线"+str(v.entity_id),32):
		beam(v.position,attacker.position,16,"gold")
	if has("天恩护犊") and basic and attacker.is_ranged:
		source=attacker
		injured=v
		arm("护犊",120)
		if p.distance_to(attacker.position)<=u.atk_range+35. and not u.manual_order_active:u.order_attack(attacker)
	return amount

func defend(v:SagaUnit,amount:float,_id:String)->float:
	if incoming_basic and live(v) and not v.is_ranged and take("解鞍归主"):return .0
	return amount

func attack(v:SagaUnit,_damage:float)->void:
	if pack.filter(live).size()>=2 and pack[0]._target==v and pack[1]._target==v and has("按脉识敌"):arm("按脉识敌",112)
	if v==source and live(injured) and take("护犊"):arm("天恩护犊",165)
	if has("独行备马"):
		if pack.any(func(tiger):return live(tiger) and tiger.position.distance_to(p)<120.):counters["备马"]=0
		elif count("备马",2):arm("独行备马",130)

func tick()->void:
	if has("药篓三味") and u.hp>=u.max_hp and herbs<3:
		resting+=1
		if resting>=90:
			resting=0
			herbs+=1
			show("药篓三味",0,herbs)
	else:resting=0
	if pack and has("值夜轮班") and age(W)>0 and age(W)%120==0:_swap_watch()
	for z in patches("草窠"):
		if live(z.pet) and inside(z.pet.position,z):
			wait_at(z.pet,free_at(z.pet.position,z.pet.position+forward()*16.),false)
			remove(z)
	for z in patches("草药"):
		for v in pack.filter(live):
			if inside(v.position,z):
				release_pet(v,p)
				beam(z.pos,p,16,"jade")
				zone("药篓",p,39.,91,"jade","mist")
				shield(.045,3.)
				remove(z)
				break

func block(shot:SagaProjectile,to:Vector2)->bool:
	if live(injured) and shot.target==injured and injured.position.distance_to(to)<44. and take("天恩护犊"):return true
	return sweep_shot(shot,to,"马栏")
