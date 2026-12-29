extends "verse.gd"
var copies:=[]
var guard_ids:=[]
var catches:={}
var pairs:={}
var lights:=[]
var wake:=false
var song:={}
var older:=[]

func before(slot:int,at:Vector2,_tgt,_r:float,_eff:Dictionary)->Dictionary:
	if slot==W and has("火照网心"):
		var light=pick(patches("渔火"),at,58.)
		if light:return {"at":at.move_toward(light.pos,32.)}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(p,at)
	var group=targets(slot,data)
	if slot==Q:
		copies=troupe(data)
		pairs.clear()
		wake=has("水月守夜")
		var side=forward().orthogonal()
		for i in copies.size():
			if has("双舟合围"):wait_at(copies[i],free_at(p,p+side*(i*2.-1.)*59.),wake)
			elif wake:wait_at(copies[i],copies[i].position)
		if has("双舟合围"):arm("双舟合围",900)
		if has("水镜代箭"):guard_ids=ids(copies)
		if has("渔火辨舟"):lights=ids(copies)
		elif (has("火照网心") or has("借火煮江")) and copies:
			lights=[copies[0].entity_id]
		return
	if wake:
		wake=false
		for v in copies:release_pet(v,at)
	if slot==W:
		catches=zone("渔网",at,data.radius,90 if not group and has("暗网候客") else 60,"frost","mark")
		catches.caught=ids(group)
		catches.hidden=not group and has("暗网候客")
		catches.taken=false
		if has("网坠沉江"):
			var edge=group.filter(infantry)
			edge.sort_custom(func(a,c):return a.position.distance_to(at)>c.position.distance_to(at))
			catches.edge=edge.slice(0,3)
		if has("抽纲起网"):later(60,_return_net.bind(catches))
	if slot==E:
		if catches and not catches.taken and now<=catches.until and catches.caught.size()>=3:
			if group.any(func(v):return is_instance_valid(v) and inside(v.position,catches)):
				catches.taken=true
				gift()
		var used=ids(group)
		var team=copies.filter(live)
		if has("三面拍岸"):
			for mirror in team:
				ink("ring",mirror.position,data.radius*.5,18,"frost")
				for v in near(mirror.position,data.radius*.5):
					if v.entity_id in used:continue
					used.append(v.entity_id)
					soften(v,4.,5.)
					strike(v,.45)
		if has("惊起白浪"):
			for v in group:
				if bound(v):
					pierce(v.position,v.position+direction(p,v.position)*72.,17.,.37,2,v,"frost")
		if has("换舷劈浪"):
			team.sort_custom(func(a,c):return p.distance_to(a.position)<p.distance_to(c.position))
			var dir=direction(p,team[0].position) if team else forward()
			var z=p+dir*(data.radius+78.)
			beam(p,z,15,"frost")
			for v in line(p,z,26.):
				if v.entity_id in used:continue
				soften(v,4.,5.)
				strike(v,.54)
		if has("借火煮江"):
			for z in patches("渔火"):
				if p.distance_to(z.pos)>data.radius:continue
				remove(z)
				zone("沸雾",z.pos,49.,45,"steel","mist")
				for v in near(z.pos,49.):
					if v._def_down_t<=0.:soften(v,4.,5.)
	if slot!=R or not b._chrono_zones:return
	song=b._chrono_zones.back()
	older=ids(near(at,song.r))
	if has("曲终人散"):offer(R,"曲终人散",ceili(song.t*30.),"收歌")
	if has("摇橹封湾"):
		var bay=zone("湾",at,song.r,60,"frost")
		bay.dir=ray
		for v in near(at,song.r):enters(bay,v)
	if has("唱破铁衣"):
		var n=0
		for v in near(at,song.r):
			if v._def_down_t<=0.:continue
			var time=v._def_down_t
			v._def_down=.0
			v._def_down_t=.0
			strike(v,.27+.095*minf(time,6.))
			n+=1
			if n==3:break

func _return_net(z:Dictionary)->void:
	beam(z.pos,p,16,"frost")
	for v in line(z.pos,p,19.):
		if v.entity_id not in z.caught:trip(v,.65)

func ally_hit(actor:SagaUnit,v:SagaUnit,_source:String,basic:bool)->void:
	if not basic or actor not in copies:return
	if lights.has(actor.entity_id):
		lights.erase(actor.entity_id)
		if not marked(v,"灯"):
			var span=180 if has("渔火辨舟") else 90
			mark(v,"灯",span)
			zone("渔火",v.position,13.,span,"fire","orb")
	if not ready("双舟合围"):return
	pairs[actor.entity_id]=v.entity_id
	if pairs.size()==2 and pairs.values()[0]==pairs.values()[1] and copies.filter(live).size()==2:
		take("双舟合围")
		pierce(copies[0].position,copies[1].position,21.,.72,6,null,"frost")

func block(shot:SagaProjectile,to:Vector2)->bool:
	if shot.target!=u or to.distance_to(p)>108.:return false
	for v in copies.filter(live):
		if v.entity_id in guard_ids:
			guard_ids.erase(v.entity_id)
			shot.target=v
			return false
	return false

func recast(slot:int,at:Vector2)->void:
	if slot!=R or not song or not take("曲终人散"):return
	var ray=direction(song.pos,at)
	var d=21.+song.t*11.
	for v in cone(song.pos,ray,song.r,64.):push(v,ray,d)
	ink("sweep",song.pos,song.r,19,"frost",song.pos+ray*91.,64.)
	song.t=.0
	song.tick_t=2.
	if is_instance_valid(song.art):song.art.t=.0
	_finish()

func _finish()->void:
	var team=copies.filter(live)
	if has("隔舷对唱") and team:
		team.sort_custom(func(a,c):return p.distance_to(a.position)>p.distance_to(c.position))
		var at:Vector2=team[0].position
		ink("ring",at,119.,30,"jade")
		for v in near(at,119.).filter(infantry):
			if v.entity_id not in older and v.position.distance_to(song.pos)>song.r:daze(v,1.)
	song={}

func tick()->void:
	if song and song.t<=0.:_finish()
	if catches and now<catches.until:
		if catches.hidden:
			for v in near(catches.pos,catches.r).filter(infantry):
				daze(v,1.3)
				catches.hidden=false
				catches.caught=[v.entity_id]
				break
		if now-catches.at<18:
			for v in catches.get("edge",[]):pull(catches.pos,1.5,v)
	for z in patches("湾"):
		for v in near(z.pos,z.r):
			if z.dir.dot(v.position-z.pos)>=0. and enters(z,v):slow(v,.48,1.3)
