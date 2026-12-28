extends "verse.gd"
## 酒量来自原天赋。挡伤仍由醉神原有的倒计时结算，收碗只把计时缩短至下一步。
var guard_tiger:SagaUnit
var drinker:SagaUnit
var angles:=[]
var heading_last:=Vector2.ZERO
var turns:=0
var series:=0
var feast:=false

func before(slot:int,at:Vector2,_tgt,_r:float,_eff:Dictionary)->Dictionary:
	if slot==W and has("留酒三分") and h.state.get("wine_stacks",0)>0 and not ready("留酒三分"):
		h.state.wine_stacks-=1
		arm("留酒三分",1800)
	if slot==E and has("交步剪刀") and heading_last!=Vector2.ZERO:return {"at":free_at(p,p+heading_last*M)}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var tigers=pets("tiger")
	var ray=forward()
	if slot==Q:
		if has("伏盏候客"):zone("酒碗",p,35.,240,"gold","coin")
		var victim=closest(p,355.)
		for i in mini(2,tigers.size()):
			var tiger:SagaUnit=tigers[i]
			if has("听风辨虎"):zone("爪影",tiger.position,26.,76,"blood","mark")
			if has("双虎守山"):
				var side=ray.orthogonal()*(1. if i else -1.)
				tiger.position=free_at(p,p-ray*26.+side*39.)
				var group=cone(tiger.position,side-ray,165.,80.).filter(infantry)
				if group:tiger.order_attack(group[0])
			if has("伏虎听令"):
				if i==0 and live(victim):tiger.order_attack(victim)
				elif i==1:
					guard_tiger=tiger
					tiger.order_stop()
					tiger.set_stance(SagaUnit.STANCE_DEFEND)
	if slot==W:
		if has("同饮一瓢") and tigers:
			tigers.sort_custom(func(a,c):return p.distance_to(a.position)<p.distance_to(c.position))
			drinker=tigers[0]
			beam(p,drinker.position,16)
			arm("同饮一瓢",450)
		if has("醉中换步"):
			turns=3
			show("醉中换步",600,turns)
		if take("三碗定神"):
			u._drunk_atk=(u._drunk_hi+u._drunk_lo)*.5
			u._drunk_move=u._drunk_atk
			u._drunk_reroll=1.4
	if slot==E:
		var victims=targets(E,data).filter(live)
		var mid:Vector2=data.target
		if not victims.is_empty():ray=direction(p,victims[0].position)
		if has("交步剪刀"):
			for v in victims:
				if mid.distance_to(v.position)>=data.radius*.72:push(v,direction(mid,v.position),M*.5)
		if has("双刀分肉") and victims.size()>=2:
			if tigers.is_empty():arm("双刀分肉",180)
			else:
				var blind=victims.filter(func(v):return v._blind_t>0.)
				for i in mini(2,mini(tigers.size(),blind.size())):
					tigers[i].order_attack(blind[i])
					beam(tigers[i].position,blind[i].position,9,"blood")
		if take("留酒三分"):
			g._present("wine","spill",u,mid,70.)
			for v in cone(mid,ray,121.,66.):slow(v,.52,1.65)
		if has("刀劈酒盏"):
			var cup=pick(patches("酒碗"),mid,data.radius)
			if cup:
				remove(cup)
				pierce(cup.pos,cup.pos+ray*145.,29.,.49,3,null,"gold")
			elif victims:strike(victims[0],.4)
		if has("贴身卸甲") and victims.size()==1:offer(E,"贴身卸甲",31,"退一步")
	if slot!=R:return
	angles.clear()
	feast=true
	var span=ceili(u._phys_immune_t*30.)
	if has("虎背遮身"):
		arm("虎背遮身",span)
		if tigers:tigers[0].order_move(p-ray*23.)
	if has("空手攥刃"):arm("空手攥刃",span)
	if has("收碗散席"):offer(R,"收碗散席",span,"收碗")

func ally_hit(actor:SagaUnit,foe:SagaUnit,_source:String,basic:bool)->void:
	if not basic or actor!=drinker or not infantry(foe) or not take("同饮一瓢"):return
	for v in pets("tiger"):
		if v!=actor:
			pull(v.position,45.,foe)
			return
	push(foe,direction(actor.position,foe.position),27.)

func evade(_origin:Vector2)->void:
	if not live(guard_tiger):return
	beam(guard_tiger.position,p,12,"blood")
	guard_tiger.position=free_at(guard_tiger.position,p)
	guard_tiger.set_stance(SagaUnit.STANCE_AGGRO)
	for v in near(p,37.).filter(infantry):trip(v,.32)

func move(from:Vector2,d:float)->void:
	if d<.15 or d>24.:return
	var dir=from.direction_to(p)
	if heading_last==Vector2.ZERO:heading_last=dir
	if absf(dir.angle_to(heading_last))<.61:return
	heading_last=dir
	if turns<=0 or u._drunk_t<=0.:return
	turns-=1
	if turns:show("醉中换步",ceili(u._drunk_t*30.),turns)
	else:icons.erase("醉中换步")
	ink("sweep",p,72.,13,"steel",p+dir*72.,90.)
	for v in cone(p,dir,72.,90.):
		if once("刀"+str(v.entity_id),30):strike(v,.57)

func attack(foe:SagaUnit,_damage:float)->void:
	if take("双刀分肉"):arc(p,direction(p,foe.position),76.,.58)
	if has("三碗定神"):
		series=series+1 if previous_enemy==foe.entity_id else 1
		if series>=3 and chief(foe):arm("三碗定神",1800)

func block(shot:SagaProjectile,to:Vector2)->bool:
	return shot.target==u and u._phys_immune_t>0. and to.distance_to(p)<36. and take("虎背遮身")

func event(key:String,data:Dictionary)->void:
	if key!="absorb" or not live(data.from):return
	var v:SagaUnit=data.from
	if has("空碗还席") and angles.size()<3:angles.append(direction(p,v.position))
	if not v.is_ranged and take("空手攥刃"):
		if infantry(v):v.apply_disarm(.6)
		else:strike(v,.73)

func recast(slot:int,at:Vector2)->void:
	if slot==E and take("贴身卸甲"):
		var old=p
		drift(p-forward()*28.)
		zone("退刀",old,14.,15,"steel","trail",p)
	if slot==R and u._phys_immune_t>0. and take("收碗散席"):
		var dir=direction(p,at)
		_wave(dir,minf(95.,35.+u._phys_immune_t*6.))
		u._phys_immune_t=.001

func _wave(dir:Vector2,d:float)->void:
	ink("sweep",p,112.,17,"gold",p+dir*112.,48.)
	for v in cone(p,dir,112.,48.):push(v,dir,d)

func tick()->void:
	if feast and u._phys_immune_t<=0.:
		feast=false
		for dir in angles:_wave(dir,39.)
		for name in ["收碗散席","虎背遮身","空手攥刃"]:take(name)
	for z in patches("爪影"):
		for v in near(z.pos,z.r).filter(infantry):
			trip(v,.47)
			remove(z)
			break
	for z in patches("酒碗"):
		for tiger in pets("tiger"):
			if inside(tiger.position,z) and closest(z.pos,178.):
				home_attack(null,z.pos,178.,.64)
				remove(z)
				break
	for z in patches("退刀"):
		for v in line(z.pos,z.end,19.):
			if enters(z,v):strike(v,.47)
