extends "verse.gd"
var landing:=Vector2.INF
var trailing:={}
var tide:={}
var cuts:=0
var isolated:=-1
var guarded:={}
var ship:={}
var backed:=.0
var enemy_behind:=-1

func before(slot:int,_at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if (slot==Q and (has("潮头先至") or has("刀沉潮底"))) or (slot==R and has("分江双舸")):
		var altered:=eff.duplicate()
		altered.delayed_strike=true
		return {"effect":altered}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray:=direction(data.origin,at)
	match slot:
		Q:
			var r:float=data.radius
			if has("潮头先至"):
				for v in near(at,r):pull(at,22.,v)
			if data.effect.get("delayed_strike",false):
				if has("刀沉潮底"):r*=.77
				ink("ring",at,r,16,"frost")
				later(15,_surge.bind(at,r,ray))
			else:_pool(at,r,ray)
		E:
			landing=data.origin
			arm("饮水",90)
			if has("过关留印"):
				offer(E,"过关留印",90,"回印")
				ink("mark",landing,24.,90,"frost")
			if has("渡江夺隘"):
				trailing=zone("浪迹",landing,22.,120,"frost","trail",p)
				trailing.motion={}
			if has("留印护后"):
				guarded=zone("刀",landing,48.,60,"steel","stake")
				guarded.left=2
				show("留印护后",60,2)
			if has("单刀过会"):
				var pack:=near(p,86.)
				if pack.size()==1 and chief(pack[0]):
					isolated=pack[0].entity_id
					arm("单刀过会",120)
		R:
			var r:float=data.radius
			if has("分江双舸"):
				var splash:={}
				for i in [-1.,1.]:
					var bow:Vector2=at+ray.orthogonal()*r*.24*i
					var start_at:Vector2=data.origin+ray.orthogonal()*i*62.
					beam(start_at,bow,17,"frost")
					variant(R,bow,{"dmg":data.effect.dmg*.6,"riders":splash,"radius":r*.79},start_at)
			if has("舸尾横刀"):
				ship={"at":at,"ray":ray}
				arm("舸尾横刀",210)
			if has("同船济渡"):
				var friends:=allies(at)
				if friends:
					var friend:Vector2=friends.front().position
					for v in cone(friend,ray,82.,80.):push(v,ray,43.)
			if has("回舵斩浪"):
				var group:=near(at,r)
				if group.size()==1 and chief(group.front()):
					later(29,_return_wave.bind(group.front(),group.front().position,data.origin))

func _return_wave(v,at:Vector2,start_at:Vector2)->void:
	if live(v) and at.distance_to(v.position)>12.:
		beam(at,start_at,16,"frost")
		strike(v,.95)

func _surge(at:Vector2,r:float,ray:Vector2)->void:
	variant(Q,at,{"radius":r})
	var foes:=near(at,r)
	for foe in foes:mark(foe,"潮",105,"frost")
	if has("刀沉潮底") and foes:pull(p+ray*25.,86.,foes[0])
	_pool(at,r,ray)

func _pool(at:Vector2,r:float,ray:Vector2)->void:
	if has("水镜横流"):tide=zone("滩",at,r*.74,90,"frost","mist")
	if has("浪口为关"):
		var side:=ray.orthogonal()*56.
		var line_zone:=zone("潮",at-side,9.,86,"frost","trail",at+side)
		line_zone.ray=ray
		line_zone.left=2

func recast(slot:int,_at:Vector2)->void:
	if slot!=E or u._root_t>0. or not take("过关留印"):return
	var to:=free_at(p,landing)
	for v in line(p,to,25.):
		var side:=direction(p,to).orthogonal()
		push(v,side if side.dot(v.position-p)>0. else -side,42.)
		strike(v,.42)
	var origin=p
	b._do_blink(u,{"dist":220.,"clear_path":true},1.,to,0.,1,[],{})
	if tide and now<tide.until and origin.distance_to(p)>1. and distance(tide.pos,origin,p)<tide.r:
		beam(tide.pos,p,15,"frost")
		remove(tide)
		arm("水镜横流",90,1)

func hit(slot:int,foe:SagaUnit,_damage:float)->void:
	if slot==Q:mark(foe,"潮",105,"frost")
	if has("青龙摆尾") and foe.hp<=0. and chief(foe):arm("青龙摆尾",240)

func attack(foe:SagaUnit,_damage:float)->void:
	var ray:=direction(p,foe.position)
	if marked(foe,"潮") and take("饮水"):gift()
	if take("水镜横流"):
		pierce(p,landed_at+ray*2.*M,14.,.45,2,null,"frost")
	elif tide and now<tide.until and distance(tide.pos,p,foe.position)<tide.r:
		pierce(foe.position,foe.position+ray*2.*M,14.,.45,2,foe,"frost")
	if has("偃月吞潮"):
		cuts=cuts+1 if previous_enemy==foe.entity_id else 1
		if cuts>=3:
			cuts=0
			var wave:=pierce(p,p+ray*126.,18.,.56,1,null,"jade")
			if wave:
				for s in [-1.,1.]:pierce(wave[0].position,wave[0].position+ray.orthogonal()*s*66.,14.,.49,3,wave[0],"jade")
	if take("舸尾横刀"):
		var side:Vector2=ship.ray.orthogonal()*82.
		pierce(ship.at-side,ship.at+side,27.,.74,4,null,"steel")
	if take("青龙摆尾"):
		for v in cone(p,-ray,92.,80.).slice(0,5):
			push(v,-ray,46.)
			strike(v,.58)
	if foe.hp<=0. and chief(foe) and has("青龙摆尾"):arm("青龙摆尾",240)
	if has("青龙护颈") and foe._def_down_t>0. and once("护颈",90):arm("青龙护颈",65)
	if foe.entity_id==isolated and take("单刀过会"):
		if foe._damage_reduction_sources.erase(0):foe._refresh_damage_reduction()
		else:soften(foe,2.,2.)
	if take("拖刀回首") and foe.entity_id==enemy_behind:
		pierce(foe.position,foe.position+ray*72.,18.,.62,1,foe,"frost")

func move(_from:Vector2,d:float)->void:
	if not has("拖刀回首") or d<.1 or d>19.:return
	for v in near(p,145.):
		if heading.dot(direction(p,v.position))>-.35:continue
		if enemy_behind!=v.entity_id:backed=0.
		enemy_behind=v.entity_id
		backed+=d
		if backed>=48.:
			backed=0.
			arm("拖刀回首",90)
		return

func block(shot:SagaProjectile,to:Vector2)->bool:
	if guarded and now<guarded.until and guarded.left>0 and inside(to,guarded):
		guarded.left-=1
		if guarded.left==0:
			remove(guarded)
			icons.erase("留印护后")
		else:show("留印护后",guarded.until-now,1)
		return true
	return shot.target==u and to.distance_to(p)<29. and take("青龙护颈")

func tick()->void:
	if trailing and now<trailing.until:
		for v in line(trailing.pos,trailing.end,trailing.r):
			var prev:Vector2=trailing.motion.get(v.entity_id,v.position)
			if (v.position-prev).dot(trailing.end-trailing.pos)<-.2:slow(v,.8,.42)
			trailing.motion[v.entity_id]=v.position
	for z in patches("潮"):
		for v in line(z.pos,z.end,z.r):
			if infantry(v) and enters(z,v):
				push(v,z.ray.orthogonal()*(1. if z.left==2 else -1.),38.)
				z.left-=1
				if z.left<=0:
					remove(z)
					break
