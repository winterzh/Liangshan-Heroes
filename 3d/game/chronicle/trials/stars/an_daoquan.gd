extends "verse.gd"
var pins:={}
var cures:={}
var cloth:={}
var last_attacker:SagaUnit
var wraps:=0
var dispelled:=false
var compressed:=false
var sent:=[]
var branch:=false

func event(key:String,data:Dictionary)->void:
	if key=="windup" and data.id==skills[R] and has("细针密缕"):
		compressed=false
		offer(R,"细针密缕",ceili(data.duration*30.),"压圈")

func before(slot:int,at:Vector2,_tgt,r:float,_eff:Dictionary)->Dictionary:
	if slot==Q and take("见招下药") and live(last_attacker):return {"at":last_attacker.position}
	if slot==W:
		dispelled=allies(p,r).any(func(v):return bound(v) or v.temp_speed<1. or v._blind_t>0.)
	if slot==R and compressed:return {"r":r*.5}
	return {}

func _pin(v,at:Vector2,duration:=120)->void:
	var z=zone("银针",at,8.,duration,"steel","stake")
	if live(v):
		if pins.has(v.entity_id):remove(pins[v.entity_id])
		pins[v.entity_id]=z
		z.v=v

func _needle(actor:SagaUnit,v:SagaUnit)->void:
	if cures.get(actor.entity_id,0)>now:
		cures.erase(actor.entity_id)
		pierce(actor.position,v.position+direction(actor.position,v.position)*67.,10.,.52,3)
	if not pins.has(v.entity_id):return
	var z=pins[v.entity_id]
	pins.erase(v.entity_id)
	if z.until<=now:return
	remove(z)
	soften(v,3.,3.)
	if actor==u and has("拔针止血"):
		wraps=mini(2,wraps+1)
		arm("拔针止血",153,wraps)
		shield(.026*wraps,5.)

func _branch(at:Vector2,reach:float)->bool:
	for other in near(at,reach):
		if other.entity_id in sent:continue
		sent.append(other.entity_id)
		beam(at,other.position,15,"jade")
		strike(other,.58)
		return true
	return false

func cast(slot:int,data:Dictionary)->void:
	var group=targets(slot,data)
	var at:Vector2=data.target
	var ray=direction(p,at)
	if slot==Q:
		if has("留针问脉") and group:
			group.sort_custom(func(a,c):return p.distance_to(a.position)<p.distance_to(c.position))
			var v=group.front()
			if pins.has(v.entity_id) and pins[v.entity_id].until>now:_needle(u,v)
			else:_pin(v,v.position)
		elif group.size()==1 and (has("针随波走") or has("拔针止血")):
			var only=group.front()
			if live(only) and (not pins.has(only.entity_id) or pins[only.entity_id].until<=now):
				_pin(only,only.position,75)
		if group.size()==1 and has("一线截脉"):mark(group.front(),"穴印",90,"blood")
		if has("悬丝断矢"):
			var n=0
			var arrows=hostile_shots()
			arrows.sort_custom(func(a,c):return a.position.distance_to(p)<c.position.distance_to(p))
			for shot in arrows:
				if distance(shot.position,p,p+ray*data.effect.len)<=19.:
					if n==0:zone("药匣",shot.position,18.,124,"jade","orb")
					n+=1
					shot.queue_free()
					if n==2:break
	if slot==W:
		if has("药庐守夜"):
			var z=zone("药庐",p,42.,120,"jade","stake")
			z.left={}
		elif has("隔帐问诊") and patches("药匣").is_empty():
			zone("药匣",p,18.,75,"jade","orb")
		if has("以针护命"):
			for row in data.contacts:
				if live(row.get("unit")) and row.unit.is_hero:cures[row.unit.entity_id]=now+150
		if has("剪绷救急"):offer(W,"剪绷救急",150,"散药")
		if dispelled and has("见招下药"):arm("见招下药",90)
	if slot==E:
		sent=ids(group)
		branch=false
		if has("针随波走"):
			for v in group:
				if pins.has(v.entity_id) and pins[v.entity_id].until>now:
					branch=_branch(v.position,data.effect.jump)
					break
		if has("隔帐问诊") and not allies(p,150.,u):
			var hub=pick(patches("药庐")+patches("药匣"),p,data.effect.jump)
			if hub:
				beam(p,hub.pos,12,"jade")
				_branch(hub.pos,data.effect.jump)
		if has("医者还针") and u._shield_t>0. and live(last_attacker):shoot(p,last_attacker,.54)
		if has("独门回针") and data.contacts and data.contacts.size()<data.effect.jumps:
			var end=data.contacts.back().at
			beam(end,p,14,"steel")
			for v in line(end,p,24.):
				if v.entity_id not in sent:strike(v,.46)
		if sent:gift()
	if slot==R:
		if has("针脚成网"):
			var threads=patches("银针").filter(func(z):return z.pos.distance_to(at)<=data.radius).slice(0,3)
			if not threads:_pin(null,at)
			else:
				for i in threads.size():
					var left=threads[i].pos
					var right=threads[(i+1)%threads.size()].pos if threads.size()>1 else at
					if left.distance_to(right)>1.:trail(left,right,"针网",125,12.,"steel")
					if threads.size()==2:break
		if has("银线缝阵") or has("经脉回抽"):
			var friends=allies(at,375.,u)
			var shift=at.move_toward(friends[0].position if friends else p,32.) if has("银线缝阵") else at
			cloth=zone("织",shift,data.radius,93,"jade")
			later(92,_gather.bind(cloth))
		if compressed:
			var v=closest(at,data.radius)
			if v:_pin(v,v.position,180)
		compressed=false

func _gather(z:Dictionary)->void:
	if not has("经脉回抽"):return
	var people=near(z.pos,z.r+13.).filter(infantry)
	people.reverse()
	for v in people.slice(0,3):pull(z.pos,28.,v)

func recast(slot:int,_at:Vector2)->void:
	if slot==R and u._cast_t>0. and take("细针密缕"):
		compressed=true
		u._cast_t+=.5
	if slot==W and u._shield_ability==skills[W] and take("剪绷救急"):
		var amount=u._shield*.11
		drop_shield(skills[W])
		ink("mist",p,95.,35,"jade")
		for friend in allies(p,95.):friend.heal(amount,u,"rune")

func attack(v:SagaUnit,_damage:float)->void:
	_needle(u,v)
	if use_mark(v,"穴印"):echo(v.position,38.,.61)

func ally_hit(actor:SagaUnit,v:SagaUnit,_id:String,basic:bool)->void:
	if actor.is_hero and basic:_needle(actor,v)

func defend(v:SagaUnit,amount:float,_id:String)->float:
	if live(v):last_attacker=v
	return amount

func tick()->void:
	if not ready("拔针止血"):wraps=0
	if pins and now%30==0:
		for id in pins.keys():
			if pins[id].until<=now or not live(pins[id].v):
				remove(pins[id])
				pins.erase(id)
	for z in patches("药庐"):
		for other in allies(z.pos):
			if not inside(other.position,z):z.left[other.entity_id]=true
			elif z.left.has(other.entity_id):
				arm("挡"+str(other.entity_id),z.until-now)
				remove(z)
				break
	if now%4:return
	for z in patches("针网"):
		for v in line(z.pos,z.end,z.r):
			if enters(z,v):slow(v,.63,1.1)
	if cloth and cloth.until>now:
		for v in near(cloth.pos,cloth.r):
			if v.position.distance_to(cloth.pos)>cloth.r*.78 and enters(cloth,v):soften(v,3.,3.)

func block(shot:SagaProjectile,to:Vector2)->bool:
	return shot.target.position.distance_to(to)<=40. and take("挡"+str(shot.target.entity_id))
