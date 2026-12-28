extends "verse.gd"
var primers:=[]
var last_arc:={}
var far:={}
var remnant:=[]
var waiting
var blows:=[]
var same:=0

func before(slot:int,_at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	var copy:=eff.duplicate()
	match slot:
		Q:
			primers=primers.filter(func(v):return live(v) and marked(v,"芯"))
			copy.primed=primers
		W:
			if has("苍雷照顶"):return delayed(eff)
		R:
			remnant=[]
			if has("鼓震山河"):
				copy.wave_ids={}
				far={}
				for v in near(p,1560.):
					if p.distance_to(v.position)<275.:copy.wave_ids[v.entity_id]=true
					else:far[v.entity_id]=true
	return {"effect":copy}

func cast(slot:int,data:Dictionary)->void:
	match slot:
		Q:
			var landed:=targets(Q,data)
			if landed.is_empty():return
			h.state.jump_total=landed.size()
			h.state.jump_until=now+57
			var prev:=p
			for v in landed:
				if not is_instance_valid(v):continue
				last_arc[v.entity_id]=prev
				if use_mark(v,"芯"):primers.erase(v)
				if live(v):mark(v,"电",132,"thunder")
				prev=v.position
			if has("分枝击鼓"):
				var start_at:Vector2=landed.front().position
				var ray:=direction(p,start_at)
				for dir in [ray,-ray]:
					var last:=start_at
					var n:=0
					for v in cone(start_at,dir,194.,84.):
						if v in landed:continue
						beam(last,v.position,10,"thunder")
						strike(v,.43)
						last=v.position
						n+=1
						if n==2:break
			var remain:int=data.effect.jumps-landed.size()
			if remain>0:
				if has("收枝独鸣") and chief(landed.back()):
					strike(landed.back(),.44*mini(2,remain))
				elif has("雷返孤枝"):
					var pearl:=zone("雷珠",prev,59.,60,"thunder","orb")
					pearl.skip=landed
			if has("回营落电"):
				beam(prev,p,14,"thunder")
				for v in line(prev,p,13.):
					if v not in landed:
						strike(v,.58)
						break
		W:
			if has("苍雷照顶"):
				ink("ring",data.target,data.radius*.67,15,"thunder")
				later(15,_fall.bind(data.target,data.radius,true))
			else:_fall(data.target,data.radius,false)
		R:
			if has("铁索雷鸣"):
				primers=primers.filter(func(v):return live(v) and marked(v,"芯"))
				primers.sort_custom(func(a,c):return p.distance_to(a.position)<p.distance_to(c.position))
				if primers.size()>=2:zone("电索",primers[0].position,11.,30,"thunder","wall",primers[1].position)
			if has("鼓震山河"):later(30,_second)
			if has("天威归一"):later(1,_unite)
			if has("雷幕护军"):
				var ray:=forward()
				for side in [-1.,1.]:
					var at:Vector2=p+ray*50.*side
					zone("雷幕",at-ray.orthogonal()*64.,8.,90,"thunder","wall",at+ray.orthogonal()*64.)

func _second()->void:
	if far.is_empty():return
	for v in near(p,1560.):
		if far.has(v.entity_id) and v.is_ranged: daze(v,.38)
	variant(R,p,{"wave_ids":far})
	far={}

func _unite()->void:
	var officer:=leader_near(p)
	if not live(officer) or remnant.is_empty():return
	for at in remnant.slice(0,3):beam(at,officer.position,15,"thunder")
	later(10,strike.bind(officer,.38*mini(3,remnant.size())))

func _fall(at:Vector2,r:float,narrow:bool)->void:
	var size:=r*.67 if narrow else r
	if narrow:variant(W,at,{"radius":size})
	var pushed:=0
	var used:=false
	var tracked:=false
	for v in near(at,r):
		var gap:=at.distance_to(v.position)
		if gap<=size:
			if narrow and chief(v) and not tracked:
				tracked=true
				later(12,strike.bind(v,.69))
				ink("orb",v.position,16.,12,"thunder")
			if not used and has("焦雷穿针") and marked(v,"电"):
				var prev:Vector2=last_arc.get(v.entity_id,p)
				pierce(v.position,v.position+direction(v.position,prev)*165.,16.,.68,3,v,"thunder")
				used=true
		if has("雷鼓催营") and gap>size*.58 and pushed<3 and infantry(v):
			pull(at,55.,v)
			pushed+=1
	if has("镇寨雷柱"):zone("雷柱",at,45.,90,"thunder","stake")

func hit(slot:int,foe:SagaUnit,_damage:float)->void:
	if slot==R and foe.hp<=0.:remnant.append(foe.position)

func attack(foe:SagaUnit,_damage:float)->void:
	if has("棒尖引火") and live(foe) and not marked(foe,"电"):
		if foe not in primers:primers.append(foe)
		mark(foe,"芯",180,"gold")
	if has("狼牙蓄电"):
		if blows.size()==3:
			for v in near(p,66.):
				strike(v,.57)
				push(v,v.position-p,31.)
			ink("ring",p,66.,13,"thunder")
			blows.clear()
		else:
			if foe.entity_id in blows:blows.clear()
			blows.append(foe.entity_id)
			show("狼牙蓄电",105,blows.size())
	if has("一棒三声"):
		same=same+1 if previous_enemy==foe.entity_id else 1
		if same==3:
			same=0
			pierce(foe.position,foe.position+direction(p,foe.position)*105.,18.,.78,1,foe,"thunder")
	if live(waiting) and take("铁棒接矢"):
		beam(p,waiting.position,12,"thunder")
		strike(waiting,.69)
		waiting=null

func hurt(v,_damage:float,_source:String,basic:bool)->void:
	if has("铁棒接矢") and live(v) and v.is_ranged and basic and once("接矢",120):
		waiting=v
		arm("铁棒接矢",120)

func block(shot:SagaProjectile,to:Vector2)->bool:
	return shot_line(shot,to,"雷幕")

func tick()->void:
	for pearl in patches("雷珠"):
		for v in near(pearl.pos,pearl.r):
			if v not in pearl.skip and infantry(v):
				remove(pearl)
				beam(pearl.pos,v.position,10,"thunder")
				strike(v,.54)
				break
	for cable in patches("电索"):
		for v in line(cable.pos,cable.end,cable.r):
			if enters(cable,v):strike(v,.57)
	for post in patches("雷柱"):
		for v in near(post.pos,post.r):
			if enters(post,v):links(v.position,104.,1,.52,v)
