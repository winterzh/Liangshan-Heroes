extends "verse.gd"
var chilled:={}
var pattern:=[]
var wind:={}
var nick:=[]
var consecutive:=0
var lifted:=[]
var hard_draw:=false
var fast:=-1
var last_ray:=Vector2.RIGHT

func event(key:String,data:Dictionary)->void:
	if key=="windup" and data.slot==E and has("藏羽齐发"):
		hard_draw=false
		offer(E,"藏羽齐发",ceili(data.duration*30.),"再按蓄力")

func recast(slot:int,_at:Vector2)->void:
	if slot==E and u._cast_t>0. and take("藏羽齐发"):
		u._cast_t+=.5
		hard_draw=true

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot!=E:return {}
	var e:=eff.duplicate()
	last_ray=direction(p,at)
	if hard_draw:e.arc*=.7
	if has("背藏五刃"):
		pattern.clear()
		for i in range(-2,3):
			var axis:=last_ray.rotated(i*deg_to_rad(float(e.arc)*.25))
			var end:=free_at(p,p+axis*e.range)
			if has("霜痕导路"):
				for z in patches("霜路"):
					if distance(z.pos,p,end)>24.:continue
					var other:=closest(z.pos,96.,z.person if live(z.person) else null)
					if other:
						pattern.append([p,z.pos,10.])
						pattern.append([z.pos,other.position,10.])
						end=other.position
						break
			pattern.append([p,end,10.])
		e.rune_paths=pattern
	if has("双翼剪锋") and not hard_draw:e.rune_gap=deg_to_rad(4.)
	return {"effect":e}

func cast(slot:int,data:Dictionary)->void:
	if slot==W:
		lifted=targets(W,data)
		if has("罡风引刃"):
			var steel:=patches("飞刀")
			if steel:
				for blade in steel:
					var crossed=pierce(blade.pos,p,14.,.43,3,null,"steel")
					if has("白翎定爪") and not ready("白翎定爪"):
						for target in crossed:
							if use_mark(target,"爪"):
								arm("白翎定爪",120,1)
								break
					remove(blade)
			else:
				var ray:=direction(p,data.target)
				for angle in [-.58,0.,.58]:pierce(p,p+ray.rotated(angle)*97.,17.,.42,3)
		if has("逆风折羽"):
			var ray:=direction(p,data.target)
			wind=snare_trace(data.target+ray*66.,ray.orthogonal(),98.,60,"风障","jade")
			wind.left=3
		var n:=0
		for v in lifted:
			if not live(v):continue
			var ray:=direction(data.target,v.position)
			if has("崖间回风") and wall(v.position,31.):pierce(v.position,v.position+ray.orthogonal()*84.,14.,.47,2,v)
			if has("顺风拔爪") and (marked(v,"爪") or marked(v,"霜")) and n<2:
				for other in cone(v.position,ray,97.,75.):
					if other in lifted:continue
					slow(other,.6,1.5)
					beam(v.position,other.position,13,"frost")
					n+=1
					if n>=2:break
	if slot!=E:return
	take("藏羽齐发")
	if has("背藏五刃"):
		var n:=0
		for trail in pattern:
			beam(trail[0],trail[1],12,"steel")
			if trail[0]==p and n<5:
				zone("飞刀",trail[1],11.,30,"steel","stake")
				n+=1
	for v in targets(E,data):
		if not live(v):continue
		var s:=signf(last_ray.cross(v.position-p))
		if has("双翼剪锋") and (v.position-p).length()<126.:push(v,last_ray.orthogonal()*-s,28.)
		if has("雕翼合围") and v.position.distance_to(p)>=126.:pull(p+last_ray*p.distance_to(v.position),22.,v)
	if hard_draw:
		var last:=p
		for v in line(p,p+last_ray*270.,14.):
			if v not in hits[E]:
				beam(last,v.position)
				strike(v,.73)
				break
			last=v.position
	hard_draw=false

func fired(shot:SagaProjectile)->void:
	if shot.shooter==u and shot.damage_ability_id=="" and take("远雕俯冲"):
		shot.speed*=1.7
		fast=shot.target.entity_id

func attack(foe:SagaUnit,_amount:float)->void:
	var id:=foe.entity_id
	var at:=foe.position
	if live(foe) and take("白翎定爪"):shoot(p,foe,.43)
	if fast==id:
		fast=-1
		ink("ring",at,46.,18,"jade")
		for v in near(at,46.,foe):push(v,v.position-at,18.)
	# 飞矢的原生减速在直击回调后施加，下一逻辑步读取实际状态。
	if u.encounter!=null:later(1,_record.bind(foe))
	else:
		if not h.state.has("slow_hits"):h.state.slow_hits=[]
		h.state.slow_hits.append(foe)
	if has("霜痕导路") or has("顺风拔爪"):
		var trace:=zone("霜路",at,17.,60,"frost","mark")
		trace.person=foe
		arm("霜"+str(id),60)
	consecutive=consecutive+1 if previous_enemy==id else 1
	if has("白翎定爪") and consecutive%2==0:mark(foe,"爪",120,"steel")
	if has("寒翎簇箭") and consecutive%3==0:
		for v in near(at,93.,foe).slice(0,2):
			slow(v,.6,1.5)
			beam(at,v.position,13,"frost")
	if not critical:return
	if has("雕眼识将") and once("识将",90):
		var blade:=pick(patches("飞刀"),at)
		var general:=leader_near(at,245.)
		u.fire_followup(general if general else foe,blade.pos if blade else p,.69)
		if blade:remove(blade)
	if p.distance_to(at)>=128.:
		if has("远雕俯冲"):arm("远雕俯冲",130)
		if has("雕落孤峰") and near(at,59.,foe).is_empty():
			pierce(at,at+direction(p,at)*156.,14.,.75,1,foe)
	if has("鹰眼拾漏") and once("拾漏",90):
		var v:=nearest_shooter(at,166.,foe)
		for shot in lifted:
			if live(shot) and shot.is_ranged and shot!=foe:
				v=shot
				break
		shoot(at,v if v else closest(at,138.,foe),.62)

func _record(foe)->void:
	if not live(foe) or foe.temp_speed>=1.:return
	if foe.entity_id not in nick:
		nick.append(foe.entity_id)
		if nick.size()>=3:
			nick.clear()
			gift(180)
	if has("箭尾凝霜"):chilled[foe.entity_id]=foe

func block(shot:SagaProjectile,to:Vector2)->bool:
	if wind and now<wind.until and crosses(shot.position,to,wind.pos,wind.end):
		wind.left-=1
		if wind.left<=0:remove(wind)
		return true
	return false

func tick()->void:
	for id in chilled.keys():
		var v=chilled[id]
		if not live(v):chilled.erase(id)
		elif v.temp_speed>=1.:
			var rim:=zone("薄霜",v.position,28.,68,"frost","mist")
			rim.skip=id
			chilled.erase(id)
	for rim in patches("薄霜"):
		for v in near(rim.pos,rim.r):
			if infantry(v) and v.entity_id!=rim.skip:
				slow(v,.52,1.)
				remove(rim)
				break
