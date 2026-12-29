extends "verse.gd"
var circle:={}
var pushed:=[]
var spears:=[]
var lining:=[]
var tagged:=[]
var guard_count:=0
var enemy:SagaUnit
var foe_keys:=[]

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot==Q and (has("白戟挑星") or has("双缨贯阵") or has("铁戟挂壁") or has("拦江一戟")):
		var e=eff.duplicate()
		var ray=direction(p,at)
		var wide=e.width*.5
		e.rune_line=[]
		spears=[]
		for s in [-1.,1.] if has("双缨贯阵") else [.0]:
			var a=free_at(p,p+ray.orthogonal()*24.*s)
			var z=a+ray*e.len
			var blocked=not b.map._segment_open(a,z)
			if blocked:z=free_at(a,z)
			var first=true
			var lead=false
			for v in near(a,a.distance_to(z)+41.):
				if not b._in_capsule(a,ray,a.distance_to(z),wide+v.radius,v.position):continue
				if not v.entity_id in e.rune_line:e.rune_line.append(v.entity_id)
				if first and chief(v) and has("白戟挑星"):
					lead=true
					z=free_at(a,v.position+ray*32.)
					break
				first=false
			spears.append({"from":a,"end":z,"wall":blocked and not lead,"chief":lead})
		return {"effect":e}
	if slot==R and has("偏环入角") and wall(at,52.):
		var best=-1
		var result=at
		for i in 8:
			var pt=free_at(at,at+Vector2.RIGHT.rotated(i*PI/4.)*32.)
			var valid=0
			for j in 8:
				if b.map.is_open_world(pt+Vector2.RIGHT.rotated(j*PI/4.)*63.):valid+=1
			if valid>best:
				result=pt
				best=valid
		return {"at":result}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(p,at)
	var group=targets(slot,data)
	if slot==Q:
		tagged=ids(group)
		if not spears:spears=[{"from":p,"end":p+ray*data.effect.len,"wall":false,"chief":false}]
		lining=spears
		spears=[]
		for pair in lining:
			if lining.size()>1:beam(pair.from,pair.end,16,"steel")
			if pair.chief or (pair.wall and has("铁戟挂壁")):
				zone("短戟",pair.end,29.,90,"steel","stake")
			if has("拦江一戟"):
				ink("stake",pair.end,15.,60,"steel")
				trail(pair.from,pair.end,"绊马",60,9.,"steel").first=ids(group)
		if tagged.any(func(i):return i in pushed):
			pushed=[]
			gift()
	if slot==W:
		if has("迎戟倒扫") and group.any(func(v):return v.entity_id in tagged) and lining:
			var pair=lining.front()
			pierce(pair.end,pair.end.move_toward(pair.from,120.),21.,.58)
		if has("戟牙碎壁"):
			var seen=ids(group)
			for angle in [-.77,.0,.77]:
				var end=free_at(p,p+ray.rotated(angle)*data.effect.range)
				if not wall(end,33.):continue
				var tip=end-ray.rotated(angle+.6)*79.
				beam(end,tip,14,"steel")
				for v in line(end,tip,13.):
					if v.entity_id not in seen:
						seen.append(v.entity_id)
						strike(v,.48)
		if has("收戟归锋"):
			var foes=group.filter(infantry)
			foes.sort_custom(func(a,c):return absf(ray.cross(a.position-p))>absf(ray.cross(c.position-p)))
			for v in foes.slice(0,2):pull(p+ray*51.,34.,v)
		if has("迎箭削羽"):
			var n=0
			for shot in hostile_shots():
				var offset=shot.position-p
				if offset.length()>data.effect.range or absf(ray.angle_to(offset))>PI/3.:continue
				shoot(shot.position,shot.shooter,.45)
				shot.queue_free()
				n+=1
				if n==2:break
		if take("回马三合"):arc(p,-ray,69.,.61,58.)
	if slot==R:
		pushed=ids(group) if group.size()>=3 else []
		if has("白环邀斗") and near(at,64.).filter(chief).size()==1:arm("白环邀斗",145)
		if has("合环转戟") or has("掩旗开门"):
			circle=zone("血环",at,data.radius,78,"blood")
			circle.original=ids(group)
			if has("合环转戟"):later(30,_reel.bind(circle))
			if has("掩旗开门"):offer(R,"掩旗开门",78,"开门")

func _reel(z:Dictionary)->void:
	if z.until<=now:return
	for v in near(z.pos,z.r+28.):
		if v.entity_id not in z.original and v.position.distance_to(z.pos)>z.r*.56:slow(v,.56,1.55)
	ink("sweep",z.pos,z.r,18,"steel",z.pos+Vector2.LEFT,165.)

func recast(slot:int,at:Vector2)->void:
	if slot==R and take("掩旗开门"):
		var ray=direction(circle.pos,at)
		var a=circle.pos+ray*circle.r*.61
		var side=ray.orthogonal()*67.
		ink("pikes",a-side,11.,28,"steel",a+side)
		var skewered=pierce(a,a+ray*85.,65.,.61,8)
		for v in skewered:push(v,ray,44.)
		for spear in patches("短戟"):
			if distance(spear.pos,circle.pos,a+ray*85.)>37. or not b.map._segment_open(spear.pos,circle.pos):continue
			beam(spear.pos,circle.pos,14,"steel")
			for v in line(spear.pos,circle.pos,18.):
				if v not in skewered:strike(v,.61)
			remove(spear)
			break
		remove(circle)

func attack(v:SagaUnit,_damage:float)->void:
	if take("白环邀斗"):
		for other in near(p,68.,v):push(other,direction(at_slot(R),other.position),34.)
	if take("铁壁借锋") and live(enemy) and p.distance_to(enemy.position)<=131.:
		beam(p,enemy.position)
		strike(enemy,.58)
	if has("回马三合") and v.entity_id not in foe_keys:
		foe_keys.append(v.entity_id)
		if foe_keys.size()>=3:
			foe_keys.clear()
			arm("回马三合",169)

func miss(ally:SagaUnit,v:SagaUnit,reason:String)->void:
	if ally!=u or reason!="evade":return
	if has("铁壁借锋"):
		enemy=v
		arm("铁壁借锋",119)
	if has("铁壁留身") and once("戟影",120):zone("戟影",p,37.,89,"steel","stake")

func tick()->void:
	if has("靠壁架戟"):
		guard_count=guard_count+1 if wall(p,28.) else 0
		if guard_count==30:arm("靠壁架戟",180)
	if now%3:return
	for z in patches("短戟"):
		for v in near(z.pos,z.r):
			if not infantry(v):continue
			trip(v)
			remove(z)
			break
	for z in patches("绊马"):
		for v in line(z.pos,z.end,z.r):
			if infantry(v) and not v.entity_id in z.first:
				trip(v)
				remove(z)
				break

func block(shot:SagaProjectile,to:Vector2)->bool:
	if shot.target==u and to.distance_to(p)<38. and take("靠壁架戟"):return true
	for z in patches("戟影"):
		if distance(z.pos,shot.position,to)<=z.r:
			remove(z)
			return true
	return false
