extends "verse.gd"
var wind:=[]
var flyers:=[]
var joined:=false
var charge:=false
var last_target:SagaUnit
var adversary:SagaUnit
var palm:={}
var edge:SagaUnit
var armed:SagaUnit
var series:=0

func event(key:String,data:Dictionary)->void:
	if key=="windup" and data.id==skills[Q]:
		charge=false
		if has("并斧开锋"):offer(Q,"并斧开锋",ceili(data.duration*30.),"并斧")

func recast(slot:int,_at:Vector2)->void:
	if slot==Q and u._cast_t>0. and take("并斧开锋"):
		u._cast_t+=.5
		charge=true

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==Q:
		var changed=eff.duplicate()
		if take("擂鼓齐掷") and live(last_target):
			changed.arc*=.5
			at=last_target.position
		if charge:changed.arc=minf(18.,changed.arc)
		return {"at":at,"effect":changed}
	if slot==W:
		var e=eff.duplicate()
		if has("回风护背"):
			var pals=allies(p,64.,u)
			if pals:at=pals[0].position
		if has("抡到见红") and u.hp<u.max_hp*.5:e.blind_targets=ids(near(at,r*.55))
		return {"at":at,"effect":e}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(data.origin,at)
	var group=targets(slot,data)
	if slot==Q:
		take("并斧开锋")
		flyers=ids(group)
		var end=p+ray*data.effect.range
		if has("双斧找主"):later(13,_cross.bind(p,end,flyers))
		if has("风口落斧"):
			if live(adversary) and end.distance_to(adversary.position)<174. and b.map._segment_open(end,adversary.position) and take("空刀报应"):
				beam(end,adversary.position,13,"steel")
				strike(adversary,.57)
			else:zone("风口",end,37.,60,"steel","stake")
		if has("由远及近"):arm("由远及近",160)
		var foes=group.filter(live)
		foes.sort_custom(func(a,c):return a.position.distance_to(p)<c.position.distance_to(p))
		if charge and foes:strike(foes[0],.66)
		charge=false
		if has("约斧留痕"):
			for v in foes.slice(0,2):
				mark(v,"红痕",138,"blood")
				palm[v.entity_id]=0
	if slot==W:
		wind=ids(group)
		joined=false
		if has("挽风成束"):later(12,_wind.bind(at,data.radius))
		if not wind and has("闭眼挡箭"):arm("闭眼挡箭",90)
		if data.effect.has("blind_targets"):
			for v in near(at,data.radius*.55):strike(v,.5)
		for z in patches("斧鬼"):
			arc(z.pos,direction(z.pos,p),101.,.47,169.)
			remove(z)
	if slot==R:
		series=0
		if has("擂鼓齐掷"):arm("擂鼓齐掷",210)
		if has("舍命缠将"):arm("舍命缠将",210)
		if has("风中双鬼"):zone("斧鬼",p-forward()*42.,14.,120,"blood","stake")
		if has("同袍齐力"):
			var pals=allies(p,260.,u)
			armed=pals[0] if pals else u
			arm("同袍齐力",210)

func _cross(a:Vector2,z:Vector2,seen:Array)->void:
	var side=direction(a,z).orthogonal()*53.
	for s in [1.,-1.]:
		var left=z+side*s
		var right=a-side*s
		beam(left,right,13,"steel")
		for v in line(left,right,13.):
			if v.entity_id in seen:continue
			seen.append(v.entity_id)
			strike(v,.56)

func _wind(at:Vector2,r:float)->void:
	var group=near(at,r+21.).filter(infantry)
	group.reverse()
	for v in group.slice(0,3):pull(at,38.,v)

func _tear(actor:SagaUnit,v:SagaUnit)->void:
	if actor==armed and (actor!=u or series==2) and take("同袍齐力"):
		shoot(actor.position,v,.49)
	if not marked(v,"红痕"):return
	palm[v.entity_id]+=1
	if actor!=u or palm[v.entity_id]>=2:
		use_mark(v,"红痕")
		strike(v,.49)

func ally_hit(actor:SagaUnit,v:SagaUnit,_id:String,basic:bool)->void:
	if basic and actor.is_hero:_tear(actor,v)

func attack(v:SagaUnit,_d:float)->void:
	last_target=v
	series+=1
	_tear(u,v)
	if take("由远及近") and p.distance_to(landed_at)<=53. and v.entity_id in flyers:strike(v,.55)
	if take("空刀报应") and live(adversary) and p.distance_to(adversary.position)<174.:
		beam(p,adversary.position)
		strike(adversary,.57)
	if has("三步并斧"):
		if take("三步并斧"):
			for other in side_pair(landed_at,direction(p,landed_at),84.,v):strike(other,.53)
		elif count("双刃",3):arm("三步并斧",162)
	if chief(v) and take("舍命缠将"):
		edge=v
		u.rune_reach=M
	if v!=edge:u.rune_reach=.0
	if has("除恶接战") and v.hp<=0. and once("接战",120):strike(first_other(p,v,68.),.68)

func miss(ally:SagaUnit,v:SagaUnit,reason:String)->void:
	if ally!=u:return
	if reason=="blind" and not joined and age(W)<60 and v.entity_id in wind:
		gift()
		joined=true
	if has("空刀报应"):
		adversary=v
		arm("空刀报应",130)

func tick()->void:
	if u.rune_reach>0. and (not live(edge) or age(R)>=210 or (live(u._target) and u._target!=edge)):u.rune_reach=.0
	for z in patches("风口"):
		for foe in near(z.pos,z.r):
			if not infantry(foe):continue
			trip(foe,.56)
			remove(z)
			break

func block(shot:SagaProjectile,to:Vector2)->bool:
	return shot.target==u and p.distance_to(to)<42. and take("闭眼挡箭")
