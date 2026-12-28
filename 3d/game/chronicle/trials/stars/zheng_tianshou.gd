extends "verse.gd"
## 门槛、针眼只限制后来者。役鬼和阴脉引用的是原版单位与持续伤害场。
var shades:=[]
var darts:=[]
var pit:={}
var inked:=0
var dwell:={}
var dark:={}
var blades:=0
var weaving:=0

func start()->void:
	if has("合脉一线"):watch_slot=E

func point_for(slot:int,at:Vector2)->Vector2:
	if slot==E and has("阴脉移门"):
		var actors=pets("eidolon")
		if actors:
			actors.sort_custom(func(x,y):return at.distance_to(x.position)<at.distance_to(y.position))
			return free_at(at,at+facing(actors.front())*2.*M)
	if slot==R and has("天坑贴壁"):
		for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			if not b.map.is_open_world(at+dir*36.):return free_at(at,at-dir*M)
	return at

func before(slot:int,at:Vector2,_tgt,r:float,_eff:Dictionary)->Dictionary:
	if slot==Q and has("咒锁向内"):
		var n=0
		for v in near(at,r+11.):
			if infantry(v) and v.position.distance_to(at)>r*.84:
				pull(at,11.,v)
				n+=1
				if n==3:break
	return {"at":point_for(slot,at)}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(p,at)
	var side=ray.orthogonal()
	var group=targets(slot,data)
	if slot==Q:
		if has("锁魂门槛"):
			var z=snare_trace(at,side,59.,60,"门槛","violet","rope")
			z.middle=at
			for v in group:enters(z,v)
		if has("针眼连环") and group.size()>=2:
			group.sort_custom(func(x,y):return x.position.distance_to(p)<y.position.distance_to(p))
			var c=group.front()
			var last=group.back()
			var z=zone("针眼",c.position,8.,112,"steel","rope",last.position)
			z.skip=[c,last]
			for v in z.skip:ink("orb",v.position,10.,112,"violet")
		if has("一锁夺魄") and group.size()==1:mark(group.front(),"夺魄",137,"violet")
	if slot==W:
		shades=troupe(data)
		darts=[]
		var gate=pick(patches("门槛"),p)
		for i in shades.size():
			var pet=shades[i]
			if has("一左一右"):
				wait_at(pet,(gate.end if i else gate.pos) if gate else p+side*(26. if i else -26.))
				later(90,release_pet.bind(pet,at))
			if has("银针引鬼"):darts.append(pet)
		if has("舍鬼成刀") and shades:offer(W,"舍鬼成刀",355,"舍鬼成刀")
	if slot==E:
		dark=fields(E).back()
		dark.paid=false
		dark.pulse=0
		dark.at=now
		inked=0
		dwell={}
		if has("七窍漏沙"):zone("漏沙",at,data.radius+43.,37,"violet")
		if take("合脉一线"):
			dark.strip_a=at-ray*data.radius
			dark.strip_b=at+ray*data.radius
			dark.r=36.
			if is_instance_valid(dark.get("art")):dark.art.queue_free()
			for i in 8:b._add_ground_fire_visual(dark.strip_a.lerp(dark.strip_b,i/7.),dark.r,dark.t)
			ink("rope",dark.strip_a,3.,ceili(dark.t*30.),"violet",dark.strip_b)
	if slot==R:
		pit=b._chrono_zones.back()
		pit.closed=false
		var duration=ceili(pit.t*30.)
		if has("黑煞避箭"):
			for i in [-1.,1.]:snare_trace(at+ray*pit.r*i,side,59.,duration,"小盾","steel")
		if has("天坑贴壁") and wall(at,53.):
			for i in [-1.,1.]:snare_trace(at+side*pit.r*i,ray,69.,duration,"坑线","steel","rope")
		if has("断煞收官"):offer(R,"断煞收官",duration,"合斩收坑")

func ally_hit(actor:SagaUnit,v:SagaUnit,_source:String,basic:bool)->void:
	if not basic or actor.summoner_entity!=u.entity_id or actor.summon_kind!="eidolon":return
	for z in fields(E):
		if not z.get("paid",false) and inside(v.position,z):
			gift()
			z.paid=true
	if has("赶魂入坑") and infantry(v) and not near(v.position,56.,v):
		var at=pit.pos if pit and pit.t>0. else at_slot(Q) if age(Q)<120 else Vector2.INF
		if at.is_finite() and once("驱赶",180):pull(at,26.,v)

func recast(slot:int,_at:Vector2)->void:
	if slot==W and take("舍鬼成刀"):
		for v in shades:
			if live(v):
				blades=clampi(ceili(v._summon_ttl/4.),1,3)
				show("舍鬼成刀",0,blades)
				v._summon_ttl=.01
				break
	if slot==R and pit and pit.t>0. and take("断煞收官"):
		var power=clampf(pit.t*.22,.24,.88)
		pit.t=.0
		if is_instance_valid(pit.get("art")):pit.art.queue_free()
		for v in near(pit.pos,pit.r):
			beam(v.position,pit.pos,13,"violet")
			strike(v,power)
		_close()

func _close()->void:
	if pit.closed:return
	pit.closed=true
	for z in patches("小盾")+patches("坑线"):remove(z)
	if has("坑底翻身"):later(15,_reel.bind(pit.pos,pit.r))

func _reel(at:Vector2,r:float)->void:
	var n=0
	for v in near(at,r+53.):
		if infantry(v) and v.position.distance_to(at)>r*.82:
			pull(at,38.,v)
			n+=1
			if n==2:break

func attack(v:SagaUnit,_amount:float)->void:
	if use_mark(v,"夺魄"):pierce(landed_at,landed_at+direction(p,landed_at)*72.,17.,.6,1,v,"violet")
	if blades>0:
		blades-=1
		strike(v,.59)
		if blades==0:icons.erase("舍鬼成刀")
		else:show("舍鬼成刀",0,blades)

func block(shot:SagaProjectile,to:Vector2)->bool:
	return shot_line(shot,to,"小盾")

func tick()->void:
	if watch_slot==E:
		weaving=weaving+1 if aim_world.is_finite() else 0
		if weaving>=15:arm("合脉一线",32)
	if pit and pit.t<=0.:_close()
	for z in patches("门槛")+patches("坑线")+patches("针眼"):
		for v in line(z.pos,z.end,z.r):
			if z.name=="针眼":
				if v in z.skip:continue
				strike(v,.58)
				remove(z)
				break
			if infantry(v) and enters(z,v):slow(v,.69,.86)
	for pet in darts.duplicate():
		if not live(pet):
			darts.erase(pet)
			continue
		var eye=pick(patches("针眼"),pet.position)
		var at=Vector2.INF
		if eye:
			if distance(pet.position,eye.pos,eye.end)<36.:at=pet.position+direction(eye.pos,eye.end)*32.
		elif live(pet._target):at=pet.position+direction(pet.position,pet._target.position)*32.
		if at.is_finite():
			var dest=free_at(pet.position,at)
			beam(pet.position,dest,12,"violet")
			wait_at(pet,dest,false)
			darts.erase(pet)
	if not dark or dark.t<=0.:return
	for z in patches("漏沙"):
		for v in near(z.pos,z.r*minf(1.,(now-dark.at)/30.)):
			if not inside(v.position,dark) and enters(z,v):slow(v,.61,1.1)
	var pulse=floori((dark.span-dark.t+.00001)/dark.tick)
	if not dark.has("strip_a") and (pulse<=dark.pulse or not has("走穴行针")):return
	var enemies=near(dark.pos,200.).filter(func(v):return inside(v.position,dark))
	if dark.has("strip_a"):
		var current=ids(enemies)
		for id in dwell.keys():
			if id not in current:dwell.erase(id)
		for v in enemies:
			if chief(v):
				dwell[v.entity_id]=dwell.get(v.entity_id,0)+1
				if dwell[v.entity_id]==60:shoot(dark.pos,v,.78)
	if pulse>dark.pulse:
		dark.pulse=pulse
		if has("走穴行针") and pulse%2==0 and enemies:links(enemies.front().position,119.,2,.51,enemies.front(),"steel")
