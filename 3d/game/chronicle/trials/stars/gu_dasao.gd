extends "verse.gd"
## 藤门在房间地图实际开口。过关时只清旧门，庄客不写入下一房的部署名单。
var wall_start:=0
var fence:=[]
var yard:={}
var home:=Vector2.INF
var last_jump:=Vector2.INF
var staff:=[]
var seeds:=[]
var quota:=3
var pickers:=[]

func segments(at:Vector2,eff:Dictionary)->Array:
	var info=b.ice_geometry(u,eff,u.ability_slots[Q].rank,at)
	var parts=[]
	var half=info.half_len
	var side=info.dir
	for i in [-1.,1.]:
		var dir=side*i
		var a=info.center+dir*M
		var length=half-M
		var z=info.center+dir*half
		if has("藤蔓攀岩") and wall(z,24.):
			length-=M
			var turn=a+dir*length
			var inner=direction(turn,p)
			parts.append({"center":turn+inner*.5*M,"dir":inner,"half_len":.5*M,"duration":info.duration})
		parts.append({"center":a+dir*.5*length,"dir":dir,"half_len":.5*length,"duration":info.duration})
	return parts

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot==Q:
		wall_start=b._ice_walls.size()
		var e=eff.duplicate()
		yard=b.ice_geometry(u,eff,u.ability_slots[Q].rank,at)
		e.split_ice=segments(at,e)
		return {"effect":e}
	return {}

func _at_wall(a:Vector2,r:=41.)->bool:
	if not yard or yard.until<=now:return false
	return distance(a,yard.center-yard.dir*yard.half_len,yard.center+yard.dir*yard.half_len)<=r

func _seed(v)->void:
	if not infantry(v):return
	if v not in seeds:seeds.append(v)
	mark(v,"草籽",90,"jade")

func _tend(at:Vector2)->void:
	var n=0
	var helpers=pets("treant")
	helpers.sort_custom(func(a,c):return at.distance_to(a.position)<at.distance_to(c.position))
	for x in helpers.slice(0,2):
		var dist=(yard.half_len+13. if yard and yard.until>now else 32.)
		var ray=(yard.dir if yard and yard.until>now else forward().orthogonal())*(1. if n else -1.)
		x.order_move(free_at(at,at+ray*dist))
		later(34,_guard.bind(x))
		n+=1

func _guard(x)->void:
	if not live(x) or not x in staff or ready("追旗"):return
	wait_at(x,x.position)
	later(72,release_pet.bind(x,p))

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	if slot==Q:
		fence=b._ice_walls.slice(wall_start)
		var duration=ceili(yard.duration*30.)
		yard.until=now+duration
		for z in fence:
			for c in z.cells.duplicate():
				if b.map.cell_to_world(c).distance_to(yard.center)<19.:open_gap(z,b.map.cell_to_world(c))
		if has("藤门半掩"):offer(Q,"藤门半掩",duration,"卷藤开门")
		if has("庄客把门"):_tend(yard.center)
		if has("老藤拦箭"):
			for s in [-1.,1.]:snare_trace(yard.center+yard.dir*38.*s,yard.dir,29.,duration,"宽叶","jade","rope")
		quota=3 if has("草籽寄身") else 1
	if slot==W:
		home=data.origin
		last_jump=p
		if _at_wall(p,59.) or pets("treant").any(func(x):return p.distance_to(x.position)<78.):arm("接应",106)
		if has("门前青苔"):
			var z=zone("苔",home,34.,90,"jade")
			z.n=0
			if _at_wall(home):
				z.strip_a=home-yard.dir*32.
				z.strip_b=home+yard.dir*32.
				trail(z.strip_a,z.strip_b,"苔面",89,14.,"jade")
		if has("借藤回庄"):
			ink("orb",home,13.,60,"jade")
			offer(W,"借藤回庄",60,"回庄")
		if has("携客踏青"):
			var squad=pets("treant")
			if squad:
				squad.sort_custom(func(x,y):return home.distance_to(x.position)<home.distance_to(y.position))
				wait_at(squad.front(),free_at(p,p+forward().orthogonal()*23.),false)
				arm("接应",106)
			else:zone("短藤",p,24.,47,"jade")
		if has("步步抽青"):
			for point in [p,home]:zone("短藤",point,36.,65,"jade")
	if slot==E:
		staff=troupe(data)
		pickers=staff.duplicate()
		if has("庄客把门"):_tend(yard.center if yard and yard.until>now else p)
		if has("草衣疑兵"):fake(p,1.,2,111.)
		if has("收队结盾") and staff:offer(E,"收队结盾",742,"收队结盾")
	if slot==R:
		if has("藤上惊雷"):
			var n=0
			for v in targets(slot,data):
				if live(v) and _at_wall(v.position):
					beam(yard.center,v.position,14,"jade")
					strike(v,.52)
					n+=1
					if n==3:break
		if has("春雷归营") and last_jump.is_finite():
			for v in near(last_jump,146.).filter(infantry).slice(0,3):pull(last_jump,28.,v)
		if has("庄主发令"):
			var v=nearest_shooter(p,247.)
			if v:
				arm("追旗",90)
				mark(v,"令旗",90,"gold")
				for x in pets("treant"):
					x.order_attack(v)
					later(90,release_pet.bind(x,p))
		if has("万木齐发"):
			var n=0
			var used=[]
			for v in near(p,261.):
				if use_mark(v,"草籽"):
					strike(v,.59)
					used.append(v)
					n+=1
					if n==3:break
			for v in used.duplicate():
				for other in near(v.position,103.):
					if other not in used and not marked(other,"草籽"):
						shoot(v.position,other,.47)
						used.append(other)
						break

func recast(slot:int,_at:Vector2)->void:
	if slot==Q and take("藤门半掩"):
		for z in fence:
			if z.t<=0.:continue
			for c in z.cells.duplicate():
				if b.map.cell_to_world(c).distance_to(yard.center)<46.:open_gap(z,b.map.cell_to_world(c))
		zone("藤尖",yard.center,41.,maxi(1,yard.until-now),"jade")
	if slot==W and take("借藤回庄") and b.map.is_open_world(home,u.movement_profile):
		beam(p,home,15,"jade")
		u.position=home
	if slot==E and take("收队结盾"):
		for x in pets("treant"):
			x._summon_ttl=.01
			shield(.069,3.)
			break

func attack(_v:SagaUnit,_d:float)->void:
	if take("接应"):gift()

func ally_hit(actor:SagaUnit,v:SagaUnit,_id:String,basic:bool)->void:
	if basic and has("挑担播种") and actor in pickers and not v.is_hero and v.hp<=0.:
		pickers.erase(actor)
		_seed(first_other(v.position,v,101.))

func block(shot:SagaProjectile,to:Vector2)->bool:
	return shot_line(shot,to,"宽叶")

func tick()->void:
	if (has("草籽寄身") or has("万木齐发")) and yard and now<yard.until:
		for v in seeds.duplicate():
			if not live(v) or not marked(v,"草籽"):seeds.erase(v)
			elif _at_wall(v.position):arm("草籽"+str(v.entity_id),90)
		if quota>0:
			for v in near(yard.center,104.).filter(infantry):
				if _at_wall(v.position) and v not in seeds:
					_seed(v)
					quota-=1
					if quota==0:break
	for z in patches("苔"):
		for v in near(z.pos,74.).filter(infantry):
			if inside(v.position,z) and enters(z,v):
				slow(v)
				z.n+=1
				if z.n>=2:
					remove(z)
					break
	for z in patches("短藤")+patches("藤尖"):
		for v in near(z.pos,z.r).filter(infantry):
			if enters(z,v):
				if z.name=="藤尖":strike(v,.51)
				slow(v,.61,1.2)
