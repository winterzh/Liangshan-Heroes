extends "verse.gd"
var attacking:SagaUnit
var interrupted:=[]
var scars:={}
var rear:SagaUnit
var feint:SagaUnit
var sequence:=0
var chosen:=-1

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	var e=eff.duplicate()
	if slot==Q and has("左右截河"):
		e.rune_allow=ids(cone(p,forward(),r*1.28,87.).filter(func(v):return absf(forward().angle_to(v.position-p))>.15))
		return {"r":r*1.28,"effect":e}
	if slot!=W:return {}
	if live(attacking) and ready("避实就虚"):at=p.move_toward(attacking.position,24.)
	if has("分浪并流"):
		var ray=forward()
		e.rune_allow=ids(near(at,r).filter(func(v):return absf(ray.cross(v.position-at))<r*.61))
		for v in side_pair(at,ray,r+15.):pull(p+ray*24.,26.,v)
	return {"effect":e,"at":at}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var group=targets(slot,data)
	var ray=forward()
	if slot==Q:
		interrupted=group
		if has("左右截河"):
			for angle in [-.83,.83]:ink("sweep",p,data.radius,11,"steel",p+ray.rotated(angle)*45.,38.)
		if has("刀口为界"):
			var edge=snare_trace(p+ray*26.,ray.orthogonal(),16.,92,"截痕","steel","trail")
			edge.left=2
		if has("截住头领") and group.filter(chief).size()==1:
			rear=group.filter(chief)[0]
			arm("背向",90)
		if has("抬腕封锋"):
			for v in near(p,data.radius).filter(infantry):
				if v._pending_done or v._pending_target!=u:continue
				if once("封锋",120):
					v._pending_done=true
					v.apply_disarm(.24)
					beam(p,v.position,10,"gold")
				break
	if slot==W:
		take("避实就虚")
		if take("窥隙追斩") and live(attacking) and p.distance_to(attacking.position)<98.:
			pierce(p,attacking.position,12.,.6,1)
		if has("背脊拔刃"):
			for v in group:
				if live(v) and facing(v).dot(direction(v.position,p))<-.1:strike(v,.5)
		if has("刀过不留"):later(7,_back.bind(p,-ray,ids(group)))

func _back(a:Vector2,ray:Vector2,old:Array)->void:
	ink("sweep",a,57.,10,"steel",a+ray*57.,75.)
	for v in cone(a,ray,57.,75.):
		if v.entity_id not in old:strike(v,.48)

func outgoing(_foe:SagaUnit,amount:float,_source:String,basic:bool,crit:bool)->float:
	return amount*.86 if has("卸重为轻") and basic and crit else amount

func attack(v:SagaUnit,_d:float)->void:
	var ray=direction(p,landed_at)
	if v==attacking and p.distance_to(landed_at)<56. and take("刀隙"):gift(180)
	if scars.has(v.entity_id):
		var info:Dictionary=scars[v.entity_id]
		if info.until<=now:scars.erase(v.entity_id)
		elif info.dir.dot(ray)<-.1:
			scars.erase(v.entity_id)
			soften(v,4.,2.)
	if has("屏息近身"):
		if previous_enemy!=v.entity_id:
			sequence=0
			take("屏息近身")
		if p.distance_to(landed_at)<56.:sequence+=1
		if sequence>=3:
			chosen=v.entity_id
			sequence=0
			arm("屏息近身",98)
	if not critical:return
	if has("刀背留痕") and live(v) and not scars.has(v.entity_id):
		scars[v.entity_id]={"dir":ray,"until":now+151}
		mark(v,"刀痕",151,"blood")
	if has("卸重为轻"):arm("卸重为轻",60)
	if has("滩头连斩") and v.hp<=0. and not v.is_hero:
		var others=interrupted.filter(live)
		others.sort_custom(func(a,c):return p.distance_to(a.position)<p.distance_to(c.position))
		if others:strike(others[0],.68)
	if has("磕刃飞铁"):
		var edges=side_pair(landed_at,ray,96.,v)
		for other in edges:shoot(landed_at,other,.41)

func miss(ally:SagaUnit,v:SagaUnit,reason:String)->void:
	if ally!=u or reason!="evade":return
	attacking=v
	arm("刀隙",60)
	for name in ["避实就虚","泥鳅滑背","窥隙追斩"]:
		if has(name):arm(name,60)
	if has("假步留空"):feint=fake(p)

func move(_a:Vector2,d:float)->void:
	if d<.1 or d>17.:return
	if ready("泥鳅滑背"):
		var group=cone(p,heading,37.,35.).filter(infantry)
		if group:
			take("泥鳅滑背")
			drift(group.front().position+heading*25.)
	elif take("屏息近身"):
		var aim=h.directive.focus.get("unit")
		if not live(aim) or aim.entity_id==chosen:drift(p+heading*26.)

func tick()->void:
	for z in patches("截痕"):
		for v in line(z.pos,z.end,14.).filter(infantry):
			if not enters(z,v):continue
			slow(v,.5,1.3)
			z.left-=1
			if z.left==0:
				remove(z)
				break
	if live(rear) and ready("背向") and now%5==0:
		beam(rear.position,rear.position-facing(rear)*29.,6,"blood")

func block(shot:SagaProjectile,to:Vector2)->bool:
	return shot.target==u and to.distance_to(p)<34. and take("卸重为轻")
