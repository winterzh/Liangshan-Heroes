extends "verse.gd"
## 铁券只记录确实穿过减伤并打在丹书盾上的人。主动收券早退，不能延长护身。
var debts:=[]
var guests:=[]
var seals:=[]
var ledger:=0
var coals:=0
var purse:=.0
var guards:=0
var advance:=.0
var timer:=0
var trust:={}
var drinks:=[]
var hammer:=Vector2.INF
var repeated:=0
var blades:=0

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		var at:Vector2=data.target
		var area:float=data.radius
		hammer=at
		var foes:=targets(Q,data)
		var patch:Dictionary=fields(Q).back()
		patch.ignited=true
		if has("焰锤讨债") and foes.any(func(v):return marked(v,"印")):
			for v in debts+seals:
				if live(v) and marked(v,"印") and not v in foes:
					beam(at,v.position,13,"fire")
					burn(v.position,31.,1.5)
		if coals>=3:
			coals=0
			icons.erase("热酒暖刃")
			patch.t+=patch.tick
			later(90,burn.bind(at,area,.5))
		if has("开庄迎客"):
			var inn:=zone("客舍",at,area,90,"gold")
			inn.inside={}
		if has("回庄火锤"):later(30,_return.bind(at,foes))
		if has("一锤问路") and foes.size()==1 and chief(foes[0]):
			patch.follow=foes[0]
			ink("ring",foes[0].position,area,60,"fire",Vector2.INF,.0,foes[0])
			later(60,_stop.bind(patch))
		if advance>0.:_store(at)
	elif slot==R:
		guests=[]
		guards=0
		timer=now+180
		ledger+=1
		arm("铁券",180)
		if has("铁券留名"):show("铁券留名",180,0)
		if has("抵券换刀"):offer(R,"抵券换刀",180,"收券")
		if has("宾主尽欢") and u._shield_ability==skills[R]:
			advance=u._shield*.3
			u._shield-=advance
			var friends:=allies(p,184.,u)
			if friends:
				friends[0].apply_shield(advance,6.,skills[R])
				advance=0.
			elif hammer.is_finite():_store(hammer)
		if has("庄门厚契"):
			var gate:=snare_trace(p,forward().orthogonal(),58.,120,"门槛","gold")
			gate.left=2

func _store(at:Vector2)->void:
	trust=zone("寄甲",at,32.,maxi(1,timer-now), "jade","coin")
	trust.value=advance
	advance=0.

func _return(at:Vector2,old:Array)->void:
	beam(at,p,16,"fire")
	for v in line(at,p,22.):
		if not v in old:slow(v,.54,1.5)

func _stop(patch:Dictionary)->void:
	patch.follow=null

func _end()->void:
	if timer<=0:return
	# 到期步可能正好先清理 windows。独立记账，提前收券、破盾和自然到期只付一次。
	timer=0
	windows.erase("铁券")
	take("抵券换刀")
	icons.erase("铁券留名")
	if guards>=3:gift()
	if has("铁券留名"):
		debts=guests.duplicate()
		for v in debts:
			seals.erase(v)
			if live(v):
				beam(p,v.position,15,"gold")
				mark(v,"印",210,"fire")
	advance=0.
	if trust:remove(trust)

func recast(slot:int,_at:Vector2)->void:
	if slot!=R or not ready("铁券") or u._shield<=0. or u._shield_ability!=skills[R]:return
	blades=clampi(ceili(float(timer-now)/90.),1,2)
	drop_shield(skills[R])
	_end()
	show("抵券换刀",0,blades)

func guard(v,_amount:float,broken:bool,id:String)->void:
	if not ready("铁券") or id!=skills[R]:return
	if incoming_basic:guards+=1
	if live(v) and v not in guests and guests.size()<4:
		guests.append(v)
		show("铁券留名",timer-now,guests.size())
	if broken:_end()

func drain(foe:SagaUnit,amount:float,excess:float)->void:
	if has("解囊相济") and excess>0.:
		purse=minf(u.max_hp*.05,purse+excess)
		show("解囊相济",0,ceili(purse))
	if has("酒盏三巡") and amount>0. and foe.entity_id not in drinks:
		drinks.append(foe.entity_id)
		if drinks.size()>=3:
			drinks.clear()
			ink("ring",p,73.,14,"gold")
			for v in near(p,73.):push(v,v.position-p,26.)

func evade(_origin:Vector2)->void:
	if purse<=0.:return
	u.apply_shield(purse,3.,skills[W])
	purse=0.
	icons.erase("解囊相济")

func attack(foe:SagaUnit,_damage:float)->void:
	var ray:=direction(p,foe.position)
	if blades>0:
		blades-=1
		home_attack(foe,p,297.,.91)
		if blades==0:icons.erase("抵券换刀")
		else:show("抵券换刀",0,blades)
	if has("热酒暖刃") and in_fire(foe.position):
		coals=mini(3,coals+1)
		show("热酒暖刃",0,coals)
	if take("残灯热酒"):
		arc(p,ray,79.,.64,55.)
		burn(foe.position,29.,1.)
	if has("残灯热酒"):
		repeated=(repeated+1 if previous_enemy==foe.entity_id else 1) if u.hp<u.max_hp*.5 else 0
		if repeated>=3:
			repeated=0
			arm("残灯热酒",170)
	var prior_mark=marked(foe,"印")
	# 普攻最多存两枚短印，铁券结算的长印不受换目标影响。暴击只能碎旧印。
	if (has("碎金重击") or has("焰锤讨债")) and live(foe) and not prior_mark:
		debts.erase(foe)
		seals.erase(foe)
		seals.append(foe)
		if seals.size()>2:
			var previous=seals.pop_front()
			if is_instance_valid(previous):take("印"+str(previous.entity_id))
		mark(foe,"印",120,"fire")
	if not critical:return
	if has("碎金重击") and prior_mark and use_mark(foe,"印"):burn(foe.position,55.,2.)
	if has("掷金退贼"):zone("飞钱",foe.position,26.,90,"gold","coin")
	if has("拦马抖袖") and near(p,67.).size()>=3 and once("抖袖",100):
		for v in cone(p,-ray,76.,80.):push(v,ray.orthogonal()*signf(ray.orthogonal().dot(v.position-p)),47.)
	if has("无客不留") and foe in hits[Q] and foe._stun_t>0.:
		later(ceili(foe._stun_t*30.),_silver.bind(foe.position,ray,foe))

func _silver(at:Vector2,ray:Vector2,v)->void:
	pierce(at,at+ray*104.,16.,.66,1,v,"gold")

func tick()->void:
	if timer>0 and now>=timer:
		_end()
	if trust and trust.until>now and inside(p,trust) and now>trust.at+5:
		u.apply_shield(u._shield+trust.value,1.8,skills[R])
		remove(trust)
	for coin in patches("飞钱"):
		if inside(p,coin):
			remove(coin)
			for angle in [-.45,0.,.45]:pierce(p,p-forward().rotated(angle)*105.,14.,.32,1,null,"gold")
	for inn in patches("客舍"):
		for ally in allies(inn.pos):
			var id:int=ally.entity_id
			var present:=inside(ally.position,inn)
			if present==inn.inside.get(id,false):continue
			inn.inside[id]=present
			var tag:=str(id)+str(present)
			if not inn.seen.has(tag):
				inn.seen[tag]=true
				ally.apply_move_boost(1.23,1.)
	for gate in patches("门槛"):
		for v in line(gate.pos,gate.end,gate.r):
			if infantry(v) and enters(gate,v):
				trip(v,.78)
				gate.left-=1
				if gate.left<=0:
					remove(gate)
					break
