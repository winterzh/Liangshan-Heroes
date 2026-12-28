extends "verse.gd"
## 地裂标记引用本次筑墙的格子，不遍历清除地图上的其他阻挡。
var fault:={}
var event_at:=-1
var silence:=0
var pebbles:=0
var chimes:=0

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==Q:
		var e=eff.duplicate()
		e.rune_step=has("禅门留路")
		e.rune_bridge=has("折柳为桥")
		return {"effect":e}
	if slot==R and has("和尚收山"):
		var group=near(at,r+28.).filter(infantry)
		group.reverse()
		for v in group.slice(0,3):pull(at,25.,v)
	return {}

func cast(slot:int,data:Dictionary)->void:
	var ray=direction(p,data.target)
	if slot==Q:
		var duration=ceili(data.effect.wall_dur*30.)
		fault={"a":p,"end":p+ray*data.effect.len,"dir":ray,"until":now+duration,"walls":[],"ghost":data.effect.get("passable",false)}
		for z in b._ice_walls:
			if z.get("caster")==u and z.get("crack",false) and not z.has("recorded"):
				fault.walls.append(z)
				z.recorded=true
		if has("折柳为桥"):
			zone("门",b.map.cell_to_world(b.map.world_to_cell(p+ray*data.effect.len*.5)),19.,duration,"jade")
		if has("自开山门"):offer(Q,"自开山门",duration,"收裂" if fault.ghost else "碎墙")
		var officers=hits[Q].filter(chief)
		if has("独柳点将") and officers.size()==1:mark(officers[0],"根",150,"jade")
	if slot==W:
		for title in ["倒曳禅杖","横杖当门","一杖千钧","碎石上杖"]:
			if has(title):arm(title,150)
		if has("碎石上杖"):
			pebbles=0
			for stone in patches("石粒"):
				if p.distance_to(stone.pos)<98.:
					pebbles+=1
					beam(stone.pos,p)
					remove(stone)
			pebbles=clampi(pebbles,1,3)
			show("碎石上杖",150,pebbles)
	if slot!=R:return
	if has("杖过山门") and _edge(p,data.radius):
		var a:Vector2=fault.end
		var z:Vector2=a-fault.dir*148.
		beam(a,z,21,"gold")
		for v in line(a,z,40.):
			if v not in hits[R]:strike(v,.66)
	if has("一杖双音"):
		var bell=zone("空钟",p,64.,90,"gold")
		bell.left=false
		g._present("bell","plant",u,p,64.,3.)
	if has("一人一寺") and hits[R].size()==1:
		chimes=2
		show("一人一寺",0,2)

func _edge(at:Vector2,r:=41.)->bool:
	return fault and now<fault.until and distance(at,fault.a,fault.end)<=r

func recast(slot:int,_at:Vector2)->void:
	if slot!=Q or not take("自开山门"):return
	for z in fault.walls:
		if z.t<=0.:continue
		for cell in z.cells:b.map.block_footprint(cell,0,false)
		z.cells.clear()
		z.t=0.
		if is_instance_valid(z.art):z.art.queue_free()
	for entry in patches("门"):remove(entry)
	if fault.ghost:
		echo(fault.a,119.,.56,.0,"quake")
	else:
		for i in 3:
			var point:Vector2=fault.a.lerp(fault.end,.18+i*.30)
			zone("石粒",point,9.,120,"gold","stone")
			home_attack(null,point,129.,.57)
	fault.until=now

func attack(foe:SagaUnit,_amount:float)->void:
	var ray=direction(p,foe.position)
	if take("倒曳禅杖") and (_edge(foe.position) or wall(foe.position,32.)):
		var along:Vector2=fault.dir if _edge(foe.position) else ray.orthogonal()
		push(foe,along,32.)
		for v in near(foe.position,46.,foe):push(v,v.position-foe.position,23.)
	take("横杖当门")
	if take("一杖千钧") and age(W)>=30:
		pierce(p,p+ray*113.,20.,1.03,1,null,"gold")
	if take("碎石上杖"):
		var rear=cone(foe.position,ray,122.,65.)
		rear.erase(foe)
		for v in rear.slice(0,pebbles):shoot(foe.position,v,.53)
	if use_mark(foe,"根"):soften(foe,4.,3.)
	if chimes:
		echo(foe.position,42.,.43,.0,"bell")
		chimes-=1
		if chimes:show("一人一寺",0,chimes)
		else:icons.erase("一人一寺")
	if has("禅珠记数"):later(1,_bead.bind(now,foe.position))

func _bead(when:int,at:Vector2)->void:
	if event_at==when:
		silence=0
		icons.erase("禅珠记数")
		return
	silence+=1
	if silence==5:
		silence=0
		icons.erase("禅珠记数")
		ink("ring",at,59.,13,"gold")
		for v in near(at,59.):slow(v,.53,1.)
	else:show("禅珠记数",0,silence)

func event(key:String,data:Dictionary)->void:
	if key!="bash":return
	event_at=now
	if not data.applied:return
	var at:Vector2=data.target
	var ray=direction(p,at)
	if has("敲壁听声") and _edge(at):
		for v in line(fault.a,fault.end,44.):
			if v==data.target_unit or not infantry(v):continue
			beam(at,v.position,9)
			strike(v,.59)
			break
	if has("背山听劲") and ray.dot(forward())>0.:
		var group=cone(p,-ray,108.,69.).filter(infantry)
		if group and once("推背",120):push(group[0],-ray,32.)
	if has("金刚侧目") and near(p,68.).size()>=3:
		var n=0
		for v in near(p,68.):
			if infantry(v) and not v.is_stunned():
				push(v,ray.orthogonal()*(1. if n==0 else -1.),30.)
				n+=1
				if n==2:break

func block(shot:SagaProjectile,to:Vector2)->bool:
	if shot.target==u and to.distance_to(p)<32. and take("横杖当门"):
		pierce(p,p+direction(p,shot.launch_point)*86.,23.,.56)
		return true
	return false

func tick()->void:
	for door in patches("门"):
		for v in near(door.pos,door.r):
			if infantry(v) and enters(door,v):trip(v,.38)
	for bell in patches("空钟"):
		if not inside(p,bell):bell.left=true
		elif bell.left:
			remove(bell)
			g._present("bell","burst",u,bell.pos,bell.r)
			for v in near(bell.pos,bell.r).slice(0,4):strike(v,.72)
