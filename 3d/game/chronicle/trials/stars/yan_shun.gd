extends "verse.gd"
var pride:=[]
var claws:={}
var jump:={}
var tagged:=false
var passed:=0
var waiting:=false
var low:=0
var last_dir:=Vector2.ZERO
var active_form:=false
var dashes:=0
var seals:=0

func _chase(v)->void:
	if not live(v) or pride.is_empty():return
	var ray=direction(p,v.position)
	for i in pride.size():
		var tiger=pride[i]
		if not live(tiger):continue
		var at=free_at(v.position,v.position+ray.orthogonal()*(39. if i else -39.))
		tiger.set_stance(SagaUnit.STANCE_AGGRO)
		tiger.order_move(at)
		later(13,_aim.bind(tiger,v))
		later(120,release_pet.bind(tiger))

func _aim(tiger,v)->void:
	if live(tiger) and live(v):tiger.order_attack(v)

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		pride=troupe(data)
		_reset_pack()
		if pride.size()<2:return
		if has("锦毛先行"):
			var prey=closest(p,176.)
			if prey:
				var ray=direction(p,prey.position)
				for i in 2:
					wait_at(pride[i],free_at(prey.position,prey.position+ray*(31. if i else -31.)),false)
					pride[i].order_attack(prey)
		if has("留守虎穴"):
			zone("兽巢",p,43.,90,"gold")
			wait_at(pride[0],p+forward().orthogonal()*23.)
			later(90,release_pet.bind(pride[0]))
		if has("藏虎入纹"):offer(Q,"藏虎入纹",1200,"收虎")
	if slot==W:
		var units=[]
		for row in data.contacts:
			if live(row.get("unit")):units.append(row.unit)
		var count_tigers=units.filter(func(v):return v in pride).size()
		if count_tigers>=2 or (count_tigers>0 and u._form_t>0. and u in units):gift()
		if has("声过三冈") and count_tigers==1:
			for tiger in pride:
				if tiger in units:arm("传啸"+str(tiger.entity_id),120)
		if has("啸聚前锋") and live(u._target):_chase(u._target)
		if has("回啸救急"):
			var allies_here=allies(p,data.radius,u)
			var at=p if not allies_here else allies_here[0].position
			for foe in near(at,94.).filter(infantry).slice(0,2):push(foe,foe.position-at,38.)
		if has("一啸独尊") and units.size()==1 and u in units:arm("一啸独尊",157)
		passed=0
	if slot==R:
		active_form=true
		last_dir=forward()
		waiting=has("猛虎下坡")
		low=0
		if has("三虎逐羊"):
			var led=[]
			for tiger in pride.filter(live):
				for v in line(tiger.position,p,37.):
					if infantry(v) and v not in led:
						pull(p,55.,v)
						led.append(v)
						break
				release_pet(tiger,p)
		if has("虎威留山"):
			var z=zone("虎影",p,47.,181,"gold","mist")
			z.beast=tiger_image(p,6.)

func _reset_pack()->void:
	tagged=false
	claws.clear()
	jump={}

func _claw(actor:SagaUnit,v:SagaUnit)->void:
	if take("虎爪合数"):soften(v,4.,3.)
	if has("虎爪合数"):
		claws[actor.entity_id]=true
		if claws.size()==3:
			arm("虎爪合数",142)
			claws.clear()
	if actor==u:return
	if has("声过三冈") and take("传啸"+str(actor.entity_id)) and live(v) and not marked(v,"爪痕"):
		mark(v,"爪痕",120,"blood")
	if has("锦毛先行") and not jump.has(actor.entity_id) and jump.size()<2:
		jump[actor.entity_id]=v.entity_id
		if jump.size()==2 and jump.values()[0]==jump.values()[1]:strike(v,.76)
	if has("循血寻踪") and not tagged:
		for foe in near(v.position,174.):
			if foe.hp<=foe.max_hp*.5:
				tagged=true
				mark(foe,"爪痕",219,"blood")
				break

func ally_hit(actor:SagaUnit,v:SagaUnit,_source:String,basic:bool)->void:
	if basic and actor in pride:_claw(actor,v)

func recast(slot:int,_at:Vector2)->void:
	if slot==Q and take("藏虎入纹"):
		var pack=pride.filter(live)
		if pack.size()>=2:
			pack.back()._summon_ttl=.01
			pack.back().order_stop()
			arm("扑袭",180)
			u.rune_reach=48.

func attack(v:SagaUnit,_d:float)->void:
	_claw(u,v)
	var dir=direction(p,landed_at)
	waiting=false
	if take("扑袭"):
		u.rune_reach=.0
		drift(p.move_toward(landed_at,clampf(landed_at.distance_to(p)-23.,.0,48.)))
		pierce(p,p+dir*56.,18.,.58,2,v)
	if take("猛虎下坡"):
		drift(p+dir*32.)
		arc(p,dir,56.,.5,45.,v)
	if critical and take("护食返扑"):arc(p,dir.orthogonal(),69.,.62,78.)
	if take("饮血磨爪"):arc(landed_at,dir,79.,.59,95.,v)
	if chief(v) and take("一啸独尊"):
		mark(v,"爪痕",163,"blood")
		soften(v)
	if has("贴喉搏杀"):
		if previous_enemy!=v.entity_id or near(p,106.).size()!=1:dashes=0
		if near(p,106.).size()==1:
			dashes+=1
			if dashes==3:
				venom(v,2.,.69)
				dashes=0

func drain(_foe:SagaUnit,_amount:float,excess:float)->void:
	if has("饮血磨爪") and excess>0. and not ready("饮血磨爪"):
		seals+=1
		if seals>=3:
			arm("饮血磨爪",185)
			seals=0
		else:show("饮血磨爪",0,seals)

func fallen(v:SagaUnit)->void:
	if has("声过三冈") and marked(v,"爪痕") and passed<2:
		var other=closest(v.position,187.,v)
		if other:
			passed+=1
			mark(other,"爪痕",166,"gold")
			beam(v.position,other.position,16,"gold")
			slow(other,.66,1.)
			_chase(other)

func hurt(v,_damage:float,_id:String,basic:bool)->void:
	if basic and live(v) and not v.is_ranged and has("护食返扑") and once("护食",120):arm("护食返扑",162)

func move(_from:Vector2,d:float)->void:
	if active_form and d>.05:
		last_dir=heading
		low=0
		take("猛虎下坡")

func tick()->void:
	if u.rune_reach>0. and not ready("扑袭"):u.rune_reach=.0
	for z in patches("虎影"):
		var v=first_other(z.pos,null,z.r)
		if v:
			beam(z.pos,v.position,10,"gold")
			strike(v,.73)
			if live(z.beast):z.beast._summon_ttl=.01
			remove(z)
	if not active_form:return
	if u._form_t<=0.:
		active_form=false
		take("猛虎下坡")
		if has("虎尾扫径"):pierce(p,p-last_dir*48.,26.,.74,6)
	elif waiting:
		low+=1
		if low==30:arm("猛虎下坡",ceili(u._form_t*30.))
