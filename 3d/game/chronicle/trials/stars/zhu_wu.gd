extends "verse.gd"
var temple:={}
var shelter:=false
var touched:=false
var hand:SagaUnit
var needle:=Vector2.ZERO
var next:={}
var guard_at:=Vector2.INF

func attack(v:SagaUnit,_amount:float)->void:
	var ray=direction(p,landed_at)
	if has("三指成卦") and count("卦",3):
		var rings=patches("卦")
		if rings.size()==2:remove(rings.front())
		zone("卦",landed_at,30.,208,"gold")
	if take("还指问脉") and live(hand) and hand.position.distance_to(p)<=128.:
		beam(p,hand.position,12,"jade")
		hand.take_damage(float(b._abilities[skills[Q]].effect.on_hit_dmg),u,false,false,"rune")
	if take("掌心换矢"):pierce(p,p+needle*191.,12.,.55,1)
	if has("两仪分指") and count("两仪",4):
		for other in side_pair(landed_at,ray,120.,v):shoot(p,other,.51)
	if v.is_ranged and has("哑穴朱砂"):
		var tag="朱"+str(v.entity_id)
		if count(tag,3):
			mark(v,"偏斜",155,"blood")
			take(tag)
		elif not marked(v,"穴"):mark(v,"穴",155,"blood")

func guard(v,_amount:float,broken:bool,id:String)->void:
	if id!=skills[E]:return
	if not touched:
		touched=true
		guard_at=p
		arm("归元",90)
	if broken:_release(true)
	if not live(v) or not incoming_basic:return
	if has("还指问脉"):
		hand=v
		arm("还指问脉",143)
	if v.is_ranged and has("掌心换矢"):
		needle=direction(p,v.position)
		arm("掌心换矢",158)

func _release(broken:bool)->void:
	shelter=false
	take("解罡震袖")
	if not has("八阵归心"):return
	var people=near(p,106.).filter(infantry)
	if broken:
		for v in people:push(v,v.position-p,23.)
	else:
		people.reverse()
		for v in people.slice(0,2):pull(p,33.,v)

func point_for(slot:int,at:Vector2)->Vector2:
	if slot==W and has("踏影接敌"):
		var v=nearest_shooter(at,42.)
		if v:return free_at(v.position,v.position+direction(p,v.position).orthogonal()*28.)
	return at

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot==W:return {"at":point_for(slot,at)}
	if slot==R and has("斗转雷移"):return delayed(eff)
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	if slot==E:
		shelter=true
		touched=false
		if has("护罡落盘"):
			temple=zone("盘",p,47.,90,"jade")
			temple.away=false
		if has("解罡震袖"):offer(E,"解罡震袖",180,"散盾")
	if slot==W:
		if has("循阵往还"):offer(W,"循阵往还",60,"归盘")
		if has("步斗留罡"):
			if u._shield>0.:zone("罡",data.origin,48.,110,"jade","stake")
			else:
				ink("mist",data.origin,65.,23,"frost")
				for v in near(data.origin,65.):slow(v,.61,.78)
		if has("雷走八门") and patches("盘").is_empty() and patches("卦").is_empty():
			zone("卦",data.origin,30.,90,"gold")
		if has("踏罡留像"):zone("纸",data.origin,16.,90,"gold","stake")
		if next:next.to=p
		if ready("归元") and guard_at.distance_to(p)>=64.:
			gift()
			take("归元")
	if slot==R:
		var ray=direction(p,at)
		if data.effect.get("delayed_strike",false):
			next={"at":at,"ray":ray,"r":data.radius,"dmg":data.effect.dmg}
			ink("ring",at,data.radius,26,"thunder")
			later(25,_blast.bind(next))
		else:_fork(at,ray,data.radius,targets(R,data))
		for z in patches("纸"):
			zap(z.pos,.55)
			remove(z)

func _blast(spell:Dictionary)->void:
	var moved=spell.has("to")
	var seen=[]
	var group=[]
	for at in [spell.at,spell.to] if moved else [spell.at]:
		var pack=near(at,spell.r).filter(func(v):return v.entity_id not in seen)
		variant(R,at,{"dmg":spell.dmg*(.5 if moved else 1.),"rune_allow":ids(pack)})
		seen.append_array(ids(pack))
		group.append_array(pack)
	_fork(spell.at,spell.ray,spell.r,group)
	if is_same(next,spell):next={}

func _fork(at:Vector2,ray:Vector2,r:float,pack:Array)->void:
	if has("雷走八门"):
		var marks=patches("卦")+patches("盘")
		var ring=pick(marks,at,r)
		if ring:
			marks.erase(ring)
			var to=ring.pos+ray*M if not marks else pick(marks,at).pos
			beam(ring.pos,to,14,"thunder")
			zap(to,.6)
	if has("雷光折镜") and u._shield>0.:
		for s in [1.,-1.]:pierce(at,at+ray.orthogonal()*112.*s,12.,.53,3,null,"thunder")
	if has("阵前点弓") and pack and (pack.all(func(v):return is_instance_valid(v) and v.is_ranged) or (pack.size()==1 and chief(pack[0]))):
		var point=pack[0].position+ray*34.
		ink("ring",point,46.,19,"thunder")
		later(18,zap.bind(point,.62))

func recast(slot:int,_at:Vector2)->void:
	if slot==W and take("循阵往还"):drift(origins[W])
	if slot==E and u._shield_ability==skills[E] and take("解罡震袖"):
		var d=32.*u._shield/maxf(1.,u._shield_peak)
		for v in near(p,89.):push(v,v.position-p,d)
		ink("ring",p,89.,15,"jade")
		drop_shield(skills[E])
		shelter=false

func tick()->void:
	if shelter and (u._shield_t<=0. or u._shield_ability!=skills[E]):_release(false)
	if temple and temple.until>now:
		if not inside(p,temple):temple.away=true
		elif temple.away and not temple.has("used"):
			temple.used=true
			for v in near(p,67.):push(v,v.position-p,32.)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if live(shot.shooter) and use_mark(shot.shooter,"偏斜"):return true
	for z in patches("罡"):
		if distance(z.pos,shot.position,to)<=z.r:
			remove(z)
			return true
	return false
