extends "verse.gd"
var chorus:={}
var consecutive:=0
var charging:=false
var gain:=false
var horse:SagaUnit
var front:SagaUnit
var troops:=0
var over:=.0

func before(slot:int,_at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==Q:
		var e=eff.duplicate()
		if take("数枪授业"):e.len+=61.
		if has("一线金芒"):
			e.width*=.55
			e.delayed_strike=true
		return {"effect":e}
	if slot==W and has("余粮传令"):
		over=.0
		for ally in allies(p,r):over+=maxf(.0,eff.heal-(ally.max_hp-ally.hp))
	if slot==R and has("半阵回锋"):
		var covered=wall(p-forward()*26.,36.)
		for v in allies(p,107.,u):
			if forward().dot(v.position-p)<.0:covered=true
		if covered:
			var e=eff.duplicate()
			e.rune_allow=ids(cone(p,forward(),r,90.))
			return {"effect":e}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var ray=direction(data.origin,data.target)
	if slot==Q:
		var end=p+ray*data.effect.len
		if has("一线金芒"):
			beam(p,end,15,"gold")
			later(15,_tip.bind(p,end,data.effect.width))
		else:_wave(p,end,data.effect.width)
	if slot==W:
		if has("传枪于众"):
			chorus.clear()
			var team=allies(p,data.radius)
			for v in team:chorus[v.entity_id]=2 if team.size()==1 else 1
			show("传枪于众",750,chorus.get(u.entity_id,0))
		if has("摆下枪班"):_rack(p,forward(),150)
		var pal=weak(p,data.radius)
		if over>.0 and pal:pal.apply_shield(over,3.,skills[W])
		consecutive=0
	if slot==E:
		charging=true
		gain=false
		horse=null
		front=null
		troops=0
		if has("归队留枪"):snare_trace(data.origin,ray.orthogonal(),52.,120,"拒马枪")
	if slot!=R:return
	var targets_r=targets(R,data)
	if has("当胸试甲"):
		var c=closest(p,data.radius)
		if c:mark(c,"甲扣",120)
	if has("倒马连营"):
		var n=0
		for v in targets_r:
			if not is_instance_valid(v) or not v.is_cavalry:continue
			var dir=direction(p,v.position)
			snare_trace(v.position+dir*37.,dir.orthogonal(),47.,90,"马后","steel","pikes")
			n+=1
			if n==2:break
	if data.effect.has("rune_allow"):later(10,arc.bind(p,forward(),data.radius,.58,81.))
	if has("天门拒马"):
		var seen={}
		for i in 3:later(1+8*i,_roll.bind(data.origin,data.radius*(i+1.)/3.,seen))

func _roll(at:Vector2,r:float,seen:Dictionary)->void:
	ink("ring",at,r,10,"gold")
	for v in near(at,r):
		if infantry(v) and not seen.has(v.entity_id):
			push(v,v.position-at,36.)
			seen[v.entity_id]=true

func _rack(a:Vector2,dir:Vector2,life:int)->void:
	var z=zone("枪架",a,49.,life,"gold","mark")
	z.lines=[]
	for s in [-1.,1.]:z.lines.append(snare_trace(a+dir.orthogonal()*s*41.,dir*s,46.,life,"架翼","gold","pikes"))
	z.dir=dir
	z.armed=has("摆下枪班") and life>90

func _tip(a:Vector2,z:Vector2,w:float)->void:
	var length=a.distance_to(z)
	variant(Q,z,{"width":w,"len":length},a)
	var group=line(a,z,w*.5).filter(infantry)
	if group:pull(a,34.,group.back())
	_wave(a,z,w)

func _wave(a:Vector2,z:Vector2,w:float)->void:
	var ray=direction(a,z)
	if has("枪花挡矢"):trail(a,z,"枪风",16,w*.5).left=2
	if has("沿架走枪"):
		var anchor=z
		for rack in patches("枪架"):
			if distance(rack.pos,a,z)<rack.r:
				anchor=rack.pos
				break
		var wide=ray.orthogonal()*75.
		pierce(anchor-wide,anchor+wide,21.,.56)
	if has("回钩倒卷"):later(11,_hook.bind(a,z))

func _hook(a:Vector2,z:Vector2)->void:
	beam(z,a,16,"gold")
	for v in line(z,a,59.).filter(infantry).slice(0,3):
		var mid=Geometry2D.get_closest_point_to_segment(v.position,a,z)
		push(v,mid-v.position,minf(35.,v.position.distance_to(mid)))

func _short(actor:SagaUnit,v:SagaUnit)->void:
	if age(W)>=750 or chorus.get(actor.entity_id,0)<=0:return
	chorus[actor.entity_id]-=1
	pierce(actor.position,actor.position+direction(actor.position,v.position)*91.,17.,.58,3)
	if actor==u:
		if not chorus[u.entity_id]:icons.erase("传枪于众")
		else:show("传枪于众",750-age(W),chorus[u.entity_id])

func attack(v:SagaUnit,_d:float)->void:
	_short(u,v)
	if has("数枪授业") and age(W)<750:
		consecutive=consecutive+1 if previous_enemy==v.entity_id else 1
		if consecutive%3==0:arm("数枪授业",450)

func ally_hit(actor:SagaUnit,v:SagaUnit,_source:String,basic:bool)->void:
	if basic:_short(actor,v)

func hit(slot:int,v:SagaUnit,_d:float)->void:
	if slot!=E or not charging:return
	if v.is_cavalry and not live(horse):horse=v
	if not v.is_hero and not v.uninterruptible:
		troops+=1
		if not live(front):front=v
	if not gain and (v.is_cavalry or troops>=3):
		gift()
		gain=true
	if use_mark(v,"甲扣"):pierce(v.position,v.position+u._charge_dir*109.,31.,.58,3,v)
	if chief(v) and has("锁镫停枪") and not ready("停步"):
		offer(E,"锁镫停枪",18,"停步回刺")
		arm("停步",18)

func _land()->void:
	charging=false
	take("锁镫停枪")
	if has("钩镰带马"):
		var v=horse if live(horse) else front
		if live(v):
			beam(v.position,p)
			push(v,u._charge_dir,2.*M)
	if has("回身接阵"):
		_rack(p,u._charge_dir,90)
		offer(E,"回身接阵",90,"侧移")

func recast(slot:int,at:Vector2)->void:
	if slot!=E:return
	if charging and take("锁镫停枪"):
		u._charge_dash=.0
		pierce(p,p-u._charge_dir*88.,23.,.76)
		_land()
	elif take("回身接阵"):
		var side=u._charge_dir.orthogonal()
		drift(p+side*54.*(1. if side.dot(at-p)>=0. else -1.))

func tick()->void:
	if charging and u._charge_dash<=0. and u._charge_t<=0.:_land()
	for z in patches("枪架"):
		if z.armed and near(z.pos,z.r):
			z.armed=false
			for side in [1.,-1.]:
				var delta=z.dir.rotated(side*.72)*64.
				pierce(z.pos-delta,z.pos+delta,15.,.56,4)
	for z in patches("拒马枪")+patches("马后"):
		var group=line(z.pos,z.end,14.).filter(infantry)
		if not group:continue
		if z.name=="拒马枪":
			trip(group.front(),2.)
			remove(z)
		else:
			for v in group:
				if enters(z,v):strike(v,.42)

func block(shot:SagaProjectile,to:Vector2)->bool:return sweep_shot(shot,to,"枪风")
