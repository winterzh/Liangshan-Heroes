extends "verse.gd"
## 记录实际点墨和破盾，锁魂原链只消耗落到了的人。多出的一跳不带晕。
var spots:=[]
var slate:=0
var tall:=0
var marked_foe
var covered:=false
var covered_by
var helped:=false
var start_ink:=0
var extras:=[]
var cloud:={}

func start()->void:
	if has("铁笔悬腕"):watch_slot=Q

func _spot(v)->void:
	if not live(v):return
	if v not in spots:spots.append(v)
	mark(v,"墨点",143,"ink")

func point_for(slot:int,at:Vector2)->Vector2:
	if slot==W and has("墨鬼收卷"):
		var near_ink=near(at,108.).filter(func(v):return marked(v,"墨点"))
		if near_ink:return at.move_toward(near_ink.front().position,41.)
	return at

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	var e=eff.duplicate()
	if slot==Q:
		var ray=direction(p,at)
		if take("铁笔悬腕"):
			e.len+=81.
			e.width*=.55
			e.steady=true
		if take("蘸墨成锋") and _shield():
			var n=0
			for v in line(p,p+ray*e.len,e.width*.5):
				if marked(v,"墨点"):n+=1
			e.len+=mini(2,n)*M
	if slot==W:
		at=point_for(W,at)
		if has("墨鬼收卷"):
			for v in near(at,141.).filter(infantry).slice(0,2):pull(at,24.,v)
	if slot==R and has("墨链寻字"):
		e.primed=spots.filter(func(v):return live(v) and marked(v,"墨点"))
	return {"at":at,"effect":e}

func _shield()->bool:
	return u._shield>0. and u._shield_ability==skills[E]

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var group=targets(slot,data)
	var e=data.effect
	var ray=direction(p,at)
	if slot==Q:
		var end=p+ray*e.len
		group.sort_custom(func(x,y):return ray.dot(x.position-p)<ray.dot(y.position-p))
		if group.size()>=2 and covered:
			gift()
			covered=false
		if has("一笔两端") and group:
			_spot(group[0])
			if group.size()>1:_spot(group.back())
		elif group and (has("墨链寻字") or has("蘸墨成锋") or has("墨鬼收卷")):
			# 不带一笔两端时，先给笔锋触到的第一人点墨。
			_spot(group.front())
		if e.get("steady",false):
			for v in group:
				if chief(v):
					var other=closest(v.position+ray*42.,62.,v)
					if other:_spot(other)
					else:zone("墨珠",v.position+ray*42.,21.,96,"ink","orb")
					break
		if has("引路墨痕"):trail(p,end,"墨痕",90,23.,"ink")
		if has("朱笔回锋"):
			var turn=end+ray.orthogonal()*43.
			var last=turn-ray*86.
			beam(end,turn,15,"ink")
			beam(turn,last,16,"ink")
			for v in line(turn,last,24.):
				if not marked(v,"墨点"):_spot(v)
		if take("研墨三匝"):
			for v in near(p.lerp(end,.5),63.):soften(v,3.,1.8)
	if slot==W:
		if has("泼墨救急") and live(marked_foe) and marked_foe in group and use_mark(marked_foe,"破盾") and once("遮眼",180):
			ink("mist",marked_foe.position,44.,39,"ink")
			for v in near(marked_foe.position,44.):v.apply_blind(1.4)
		if has("引路墨痕"):
			for z in patches("墨痕"):
				if distance(at,z.pos,z.end)>z.r+32.:continue
				var goal=at+direction(z.pos,z.end)*32.
				beam(at,goal,27,"ink")
				for v in near(goal,data.radius):
					if v not in group:slow(v)
				break
		if has("笑面分形"):
			var z=zone("淡影",at,data.radius,78,"mist","mist")
			z.members=group.filter(infantry)
		if has("当面封喉") and group.size()==1:cloud={"unit":group.front()}
	if slot==E:
		covered=false
		start_ink=0
		covered_by=weak(p,data.radius)
		helped=false
		if has("揭纸还墨"):offer(E,"揭纸还墨",179,"揭盾还墨")
		if has("蘸墨成锋"):arm("蘸墨成锋",180)
	if slot==R:
		var earned=0
		var unused=maxi(0,int(e.jumps)-group.size())
		if has("收墨成印") and unused>0:
			slate=mini(2,slate+unused)
			show("收墨成印",0,slate)
		if has("墨链寻字"):
			for v in group:
				if use_mark(v,"墨点"):earned+=1
		if has("字里藏钩"):
			var shared={}
			for v in group:shared[v.entity_id]=now
			for v in group.slice(0,3):
				var z=snare_trace(v.position,ray.orthogonal(),26.,83,"墨钩","ink","rope")
				z.seen=shared
		extras=[]
		if earned>=2:
			for v in near(group.back().position,e.jump):
				if v in group:continue
				beam(group.back().position,v.position,13,"ink")
				var power=float(e.dmg)*pow(e.falloff,group.size())
				v.take_damage(power,u,false,false,"rune")
				extras.append(v)
				break
		if has("封笔护身") and group:
			arm("封笔护身",90)
			beam(extras.front().position if extras else group.back().position,p,17,"steel")

func guard(v,_d:float,broken:bool,id:String)->void:
	if id!=skills[E]:return
	covered=true
	if broken and live(v) and has("泼墨救急"):
		marked_foe=v
		arm("破盾"+str(v.entity_id),137)

func recast(slot:int,_at:Vector2)->void:
	if slot!=E or not take("揭纸还墨") or not _shield():return
	var pieces=clampi(ceili(3.*u._shield/maxf(1.,u._shield_peak)),1,3)
	drop_shield(skills[E])
	for v in cone(p,forward(),219.,81.).slice(0,pieces):shoot(p,v,.47)

func block(shot:SagaProjectile,_to:Vector2)->bool:
	return shot.target==u and take("封笔护身")

func _stroke(actor:SagaUnit,v:SagaUnit)->void:
	if helped or not has("借笔同书") or actor!=covered_by or actor._shield_ability!=skills[E] or actor._shield<=0.:return
	helped=true
	var ray=direction(actor.position,v.position)
	pierce(actor.position-ray*27.,v.position+ray*62.,12.,.52,2,null,"ink")

func ally_hit(actor:SagaUnit,v:SagaUnit,_id:String,basic:bool)->void:
	if basic:_stroke(actor,v)

func attack(v:SagaUnit,_d:float)->void:
	if has("墨链寻字") and live(v) and v.entity_id!=previous_enemy and not marked(v,"墨点"):
		if spots.any(func(other):return live(other) and marked(other,"墨点")) and once("换墨",143):
			_spot(v)
	_stroke(u,v)
	if slate>0:
		slate-=1
		strike(v,.51)
		if slate:show("收墨成印",0,slate)
		else:icons.erase("收墨成印")
	if has("研墨三匝") and _shield():
		start_ink+=1
		if start_ink==3:arm("研墨三匝",202)

func tick()->void:
	if watch_slot==Q:
		tall=tall+1 if aim_world.is_finite() else 0
		if tall>=15:arm("铁笔悬腕",33)
	if not _shield():take("揭纸还墨")
	for z in patches("淡影"):
		for v in z.members:
			if live(v) and not inside(v.position,z):
				pull(z.pos,13.,v)
				remove(z)
				break
	for z in patches("墨钩"):
		for v in line(z.pos,z.end,z.r):
			if enters(z,v):trip(v,.6)
	for z in patches("墨珠"):
		var v=closest(z.pos,z.r)
		if v:
			_spot(v)
			remove(z)
	if cloud and (not live(cloud.unit) or cloud.unit._silence_t<=0.):
		if live(cloud.unit):echo(cloud.unit.position,47.,.52)
		cloud={}
