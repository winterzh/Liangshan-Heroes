extends "verse.gd"
## 长箭、追命和普通箭分开记数。双角度射击只改原普攻的出生点。
var stems:=[]
var shoot_at:=Vector2.ZERO
var chain:=0
var guard_petals:=0
var shift_count:=0
var moving:=.0
var angles:=0
var eaten:={}
var shots:=0

func arrow_paths(at:Vector2,eff:Dictionary)->Array:
	var start=free_at(p,p+heading*M) if has("偏弦穿袖") else p
	var ray=direction(start,at)
	var total=eff.len+(M if ready("一花三现") else .0)
	var head=_trace(start,ray,total,.0,[],{}) if has("削墙改线") else {"pos":start+ray*total,"wall":false,"d":total}
	var list=[{"from":start,"to":head.pos,"ray":ray,"wall":head.wall,"d":head.d,"r":eff.width*.5}]
	if has("三花开道") and head.d>64.:
		var origin=start+ray*64.
		for s in [-1.,1.]:
			var dir=ray.rotated(s*.32)
			var end=_trace(origin,dir,total-64.,.0,[],{}).pos
			list.append({"from":origin,"to":end,"ray":dir,"r":11.})
	return list

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot!=Q:return {}
	var e=eff.duplicate()
	stems=arrow_paths(at,e)
	var main=stems.front()
	take("一花三现")
	e.len=main.d
	if stems.size()>1 or has("削墙改线"):
		e.rune_line=ids(line(main.from,main.to,main.r))
		for leg in stems.slice(1):
			for v in line(leg.from,leg.to,leg.r):
				if v.entity_id not in e.rune_line:
					e.rune_line.append(v.entity_id)
					break
	if ready("破帷") and take("破帷独猎"):e.solo=true
	return {"effect":e,"origin":main.from}

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		var group=targets(slot,data)
		var main=stems.front()
		for leg in stems.slice(1):beam(leg.from,leg.to,15,"blood")
		group.sort_custom(func(x,y):return x.position.distance_to(main.from)<y.position.distance_to(main.from))
		if data.effect.get("solo",false) and group.size()==1 and chief(group[0]):angles=2
		var officer=false
		for v in group:
			arm("穿箭"+str(v.entity_id),90)
			if not officer and chief(v) and has("红缨点名"):
				officer=true
				mark(v,"红花",90,"blood")
		if main.wall:
			for sign_ in [-1.,1.]:
				var end=main.to+main.ray.orthogonal()*sign_*97.
				beam(main.to,end,14,"blood")
				for v in line(main.to,end,12.):
					if v not in group and b.map._segment_open(main.to,v.position):
						strike(v,.62)
						return
	if slot==W:
		shoot_at=p
		var target=data.get("target_unit")
		if has("点落追箭") and live(target) and target.is_ranged:
			for s in hostile_shots():
				if s.shooter==target or distance(s.position,p,target.position)<34.:
					ink("stake",s.position,10.,12,"blood")
					s.queue_free()
					break
	if slot==R:
		shift_count=0
		moving=.0
		angles=0
		eaten={}
		arm("破帷",240)
		if has("破帷独猎"):arm("破帷独猎",240)
		if has("帷下落英"):
			for i in 3:zone("花瓣",p+forward().rotated(TAU*i/3.)*46.,29.,134,"blood").seen=eaten
		if has("余帷化弦"):offer(R,"余帷化弦",238,"合帷齐射")

func hit(slot:int,v:SagaUnit,_d:float)->void:
	if slot!=W:return
	if marked(v,"穿箭"):gift()
	var ray=direction(shoot_at,v.position)
	if has("循花追魂") and marked(v,"红花"):pierce(v.position,v.position+ray*107.,14.,.57,1,v,"blood")
	if has("黑焰飞瓣"):
		for x in cone(v.position,ray,124.,81.).filter(func(x):return x!=v).slice(0,2):shoot(v.position,x,.43)
	if has("回头追月"):pierce(v.position,shoot_at,13.,.54,1,v,"ink")

func fired(shot:SagaProjectile)->void:
	if shot.shooter!=u or not shot.damage_ability_id.is_empty() or not live(shot.target):return
	if angles>0 and ready("破帷"):
		var side=direction(p,shot.target.position).orthogonal()
		shot.position=free_at(p,p+side*(29. if angles==2 else -29.))
		angles-=1
	for z in patches("短弓"):
		u.fire_followup(shot.target,z.pos,.48)
		remove(z)

func attack(v:SagaUnit,_amount:float)->void:
	if take("花落续枝"):slash_rays(p,direction(p,v.position),1.89,94.,13.,.41,v,"blood")
	if has("循花追魂") and v.entity_id==previous_enemy and live(v) and chief(v) and not marked(v,"红花"):
		mark(v,"红花",60,"blood")
	if has("一花三现"):
		chain=chain+1 if previous_enemy==v.entity_id else 1
		if chain==3:
			arm("一花三现",175)
			chain=0
	if not critical:return
	if has("花落续枝") and v.hp<=0. and not v.is_hero:arm("花落续枝",139)
	if has("近弦快抹") and infantry(v) and p.distance_to(v.position)<46. and once("快抹",90):push(v,v.position-p,28.)
	if has("花枝挡矢"):
		guard_petals=mini(2,guard_petals+1)
		show("花枝挡矢",0,guard_petals)

func block(shot:SagaProjectile,_to:Vector2)->bool:
	if guard_petals<2 or shot.target!=u:return false
	guard_petals=0
	icons.erase("花枝挡矢")
	return true

func move(a:Vector2,d:float)->void:
	if not ready("破帷") or not has("步移帷动") or shift_count>=2:return
	moving+=d
	if moving>=64.:
		moving-=64.
		shift_count+=1
		zone("短弓",a,14.,96,"blood","stake")

func recast(slot:int,at:Vector2)->void:
	if slot!=R or not take("余帷化弦") or not take("破帷"):return
	var n=clampi(ceili((240.-age(R))/80.),1,3)
	if u._temp_atk_add_source==skills[R]:
		u.temp_atk_add=.0
		u._temp_atk_add_t=.0
		u._temp_atk_add_source=""
	if u._lifesteal_source==skills[R]:
		u.temp_lifesteal=.0
		u._temp_lifesteal_t=.0
		u._lifesteal_source=""
	for z in patches("短弓"):remove(z)
	take("破帷独猎")
	angles=0
	shots=0
	for v in cone(p,direction(p,at),226.,37.).slice(0,n):
		u.fire_skill_attack(v,.71)
		shots+=1

func tick()->void:
	for z in patches("花瓣"):
		for v in near(z.pos,z.r):
			if enters(z,v):slow(v,.64,1.15)
