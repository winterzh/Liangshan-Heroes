extends "verse.gd"
var pool:=0
var last_line:=[]
var charged:=false
var stamps:={}
var pressure:={}
var shots:=0

func _soul(n:int)->void:
	pool=clampi(pool+n,0,6)
	var tag="百胜兵符" if has("百胜兵符") else "枪尾拾魂"
	if pool>0:show(tag,0,pool)
	else:icons.erase(tag)

func event(key:String,data:Dictionary)->void:
	if key=="windup" and data.id==skills[Q]:
		charged=false
		if has("回枪寸进"):offer(Q,"回枪寸进",ceili(data.duration*30.),"寸进")

func recast(slot:int,_at:Vector2)->void:
	if slot==Q and u._cast_t>0. and take("回枪寸进"):
		charged=true
		u._cast_t+=.5

func before(slot:int,_at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot==Q and charged:
		var e=eff.duplicate()
		e.len*=.68
		return {"effect":e}
	return {}

func _back(a:Vector2,z:Vector2,skip:Array)->void:
	beam(a,z,14,"jade")
	for v in line(a,z,22.):
		if v.entity_id not in skip:strike(v,.67)

func _return(at:Vector2,r:float)->void:
	ink("ring",at,r,19,"jade")
	for v in near(at,r):slow(v,.58,1.6)

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var group=targets(slot,data)
	var ray=direction(p,at)
	if slot==Q:
		take("回枪寸进")
		last_line=ids(group) if group.size()>=3 else []
		var tip=p+ray*data.effect.len
		if has("枪尾拾魂"):_soul(mini(2,group.filter(func(v):return is_instance_valid(v) and not v.is_hero and v.hp<=0.).size()))
		if has("枪燕回巢"):later(12,_back.bind(tip,p,ids(group)))
		if charged:pierce(p,p-ray*32.,17.,.64,3)
		charged=false
		if has("铁枪破襟"):
			for other in line(p,tip,32.):
				if other in group and other._def_down_t>0.:
					strike(other,.59)
					break
		if take("甲碎附魂"):
			for v in near(tip,131.):
				if not v in group and (v.position-tip).dot(ray)>0.:
					shoot(tip,v,.72)
					break
	if slot==E:
		var foes=near(at,data.radius)
		if has("煞印招魂"):
			for v in foes.slice(0,3):mark(v,"煞印",124,"jade")
		if has("风声收煞"):
			foes.reverse()
			for v in foes.filter(infantry).slice(0,3):pull(at,31.,v)
		if has("煞气留痕"):
			stamps=zone("凹痕",at,data.radius,120,"ink")
			stamps.people=ids(foes)
			stamps.left=2
		if has("畏威退步") and p.distance_to(at)<65.:
			pressure={"pack":foes.filter(infantry),"until":now+111}
	if slot==R:
		var rows=patches("枪魂")
		if has("万夫归阵"):
			var routes=maxi(1,int(pool/2))
			for i in routes:
				var dir=forward().rotated((i-(routes-1)*.5)*.53)
				pierce(p,p+dir*206.,13.,.66,5,null,"jade")
			_soul(-pool)
		for z in rows:
			pierce(z.pos,p,17.,.56,5,null,"jade")
			remove(z)
		if has("四野归营"):later(21,_return.bind(p,data.radius))
		if has("背崖惊魂") and wall(p,39.):
			for straight in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:
				if not b.map.is_open_world(p+straight*39.):
					for s in [1.,-1.]:pierce(p,free_at(p,p+straight.orthogonal()*135.*s),16.,.64)
					break
		if has("魂甲暂驻"):
			shots=2
			arm("魂甲暂驻",90,2)
			ink("orb",p,14.,90,"jade",Vector2.INF,.0,u)

func _spear(v:SagaUnit)->void:
	if use_mark(v,"煞印"):zone("枪魂",v.position,13.,150,"jade","stake")

func fallen(v:SagaUnit)->void:_spear(v)

func attack(v:SagaUnit,_amount:float)->void:
	if v.entity_id in last_line:
		last_line=[]
		gift(180)
	if has("百胜兵符"):
		if pool==6:
			_soul(-1)
			shoot(p,v,.66)
		elif count("战魂",3):_soul(1)
	if has("魂影守后") and count("魂影",4):
		var back=p-direction(p,landed_at)*37.
		ink("stake",back,13.,19,"jade")
		var chaser=closest(back,112.,v)
		if chaser:pierce(back,chaser.position,14.,.67,1,v,"jade")
	if has("甲碎附魂") and v._def_down_t>0.:arm("甲碎附魂",185)
	if has("咫尺夺魄") and near(p,62.).size()>=3 and count("围",3):slash_rays(p,direction(p,landed_at),1.4,77.,13.,.6,v,"jade")
	_spear(v)

func tick()->void:
	if stamps and stamps.until>now and stamps.left>0:
		for v in near(stamps.pos,stamps.r+35.):
			if inside(v.position,stamps):
				if not v.entity_id in stamps.people:stamps.people.append(v.entity_id)
			elif v.entity_id in stamps.people and enters(stamps,v):
				soften(v,3.,2.)
				stamps.left-=1
				if stamps.left<=0:break
	if pressure and pressure.until>now:
		for v in pressure.pack:
			if live(v) and v._pending_target==u:
				push(v,v.position-p,26.)
				pressure={}
				break

func block(shot:SagaProjectile,to:Vector2)->bool:
	if shot.target==u and ready("魂甲暂驻") and p.distance_to(to)<=40.:
		shots-=1
		if shots==0:take("魂甲暂驻")
		else:show("魂甲暂驻",windows["魂甲暂驻"]-now,shots)
		return true
	return false
