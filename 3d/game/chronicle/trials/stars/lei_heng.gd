extends "verse.gd"
var pride:=[]
var prey:={}
var trio:=[]
var blades:={}
var hunters:={}
var sentinel:SagaUnit
var arrows:=0

func start()->void:
	if has("两翼出林") or has("虎影跃涧"):target_ground(W,54.,223.)

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot==Q and has("劈山溅木"):
		var e=eff.duplicate()
		var z=free_at(p,p+direction(p,at)*e.len)
		if p.distance_to(z)+3.<e.len:
			e.shatter=true
			e.len=p.distance_to(z)
		return {"effect":e}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(data.origin,at)
	if slot==Q:
		var z=p+ray*data.effect.len
		var group=targets(Q,data)
		trio=ids(group) if group.size()>=3 else []
		blades={"seen":ids(group),"end":z,"dir":ray,"turned":false,"until":now+60}
		if has("斧记先行"):
			for v in group:
				if not chief(v) or not live(v):continue
				mark(v,"斧记",120,"blood")
				for animal in pride.filter(live):
					if p.distance_to(animal.position)<267.:animal.order_attack(v)
				break
		if has("绕树回锋"):later(14,_return.bind(z,p,ray,blades))
		if has("野斧入土") or has("闻啸折飞"):zone("野斧",z,47.,60,"steel","stake")
		if has("兽口衔斧"):
			var bear=pride.filter(func(v):return live(v) and distance(v.position,p,z)<48.)
			bear.sort_custom(func(a,c):return p.distance_to(a.position)>p.distance_to(c.position))
			if bear:
				var foe=nearest_shooter(bear.front().position,206.)
				home_attack(foe,bear.front().position,203.,.65)
		if data.effect.get("shatter",false):
			for a in [-1.57,.0,1.57]:pierce(z,z-ray.rotated(a)*32.,12.,.4,1)
		if take("虎口磨牙"):arc(z,ray,65.,.54,90.)
		if take("并爪同心"):home_attack(null,z,167.,.57)
	if slot==W:
		pride=troupe(data)
		var center=free_at(p,at)
		if has("两翼出林"):
			prey=zone("合扑",center,49.,45,"gold","mark")
			prey.done=false
			prey.ray=ray
		for i in pride.size():
			var foot=free_at(center,center+ray.orthogonal()*(48. if i else -48.))
			if has("两翼出林") or has("虎影跃涧"):wait_at(pride[i],foot,false)
			if has("虎影跃涧") and wall(center,44.):trail(foot,free_at(foot,foot+ray*84.),"扑影",67,18.,"gold")
		if has("猛兽守主") and pride:
			sentinel=pride.front()
			sentinel.set_stance(SagaUnit.STANCE_DEFEND)
			arm("猛兽守主",1050)
	if slot!=R:return
	if has("闻啸折飞"):
		for z in patches("野斧"):
			if z.pos.distance_to(at)>data.radius:continue
			for v in near(z.pos,166.):
				if v.entity_id in blades.seen:continue
				blades.turned=true
				beam(z.pos,v.position,12)
				strike(v,.76)
				remove(z)
				break
	if has("合围长啸"):
		var flank={}
		for animal in pride.filter(live):
			if at.distance_to(animal.position)<=data.radius+54.:flank[signf(ray.cross(animal.position-at))]=true
		if flank.size()>=2:
			for v in near(at,data.radius+38.):pull(at,29.,v)
	if has("一啸双谷") and wall(at,39.):later(15,_roar.bind(at,data.radius))
	if has("吼退残兵"):
		for v in hits[R]:
			if not is_instance_valid(v) or v.is_hero or v.hp>0.:continue
			for other in near(v.position,128.,v).slice(0,2):strike(other,.49)
			break

func _roar(at:Vector2,r:float)->void:
	ink("ring",at,r,16,"gold")
	for v in near(at,r):slow(v,.55,1.6)

func _return(z:Vector2,a:Vector2,ray:Vector2,blade:Dictionary)->void:
	if blade.turned:return
	var mid=z.lerp(a,.5)+ray.orthogonal()*48.
	for pair in [[z,mid],[mid,a]]:
		beam(pair[0],pair[1],13,"steel")
		for foe in line(pair[0],pair[1],18.):
			if foe.entity_id in blade.seen:continue
			blade.seen.append(foe.entity_id)
			strike(foe,.59)

func ally_hit(actor:SagaUnit,foe:SagaUnit,_source:String,basic:bool)->void:
	if actor not in pride or not basic or not has("并爪同心"):return
	if hunters.has(foe.entity_id) and hunters[foe.entity_id]!=actor.entity_id:
		arm("并爪同心",186)
		hunters.erase(foe.entity_id)
	else:hunters[foe.entity_id]=actor.entity_id

func attack(v:SagaUnit,_d:float)->void:
	if v.entity_id in trio:
		gift()
		trio=[]
	if has("虎口磨牙") and count("磨牙",3):arm("虎口磨牙",450)
	if take("背岩伏虎"):drift(p+direction(p,landed_at)*16.)
	elif has("背岩伏虎") and wall(p-direction(p,landed_at)*22.,29.) and count("岩",2):arm("背岩伏虎",180)
	if take("惊林还爪"):shoot(p,v,.69)

func hurt(v,_d:float,_id:String,basic:bool)->void:
	if not basic or not live(v) or not has("惊林还爪"):return
	arrows=arrows+1 if v.is_ranged else 0
	if arrows>=2 and once("还爪",150):
		arm("惊林还爪",150)
		arrows=0

func tick()->void:
	if prey and now<prey.until and not prey.done:
		var group=near(prey.pos,prey.r).filter(infantry)
		if group:
			prey.done=true
			for v in group:push(v,prey.ray,30.)
	for z in patches("扑影"):
		for v in line(z.pos,z.end,z.r):
			if enters(z,v):trip(v,.37)
	for z in patches("野斧"):
		if has("野斧入土") and near(z.pos,z.r):
			arc(z.pos,-blades.dir,71.,.57,94.)
			remove(z)
	if now%9:return
	for animal in pride.filter(live):
		if animal==sentinel and ready("猛兽守主"):
			var foe=nearest_shooter(p,92.)
			if foe:
				take("猛兽守主")
				animal.order_attack(foe)
			elif p.distance_to(animal.position)>64.:animal.order_move(p)
		elif animal.position.distance_to(p)>318.:animal.order_move(p)
