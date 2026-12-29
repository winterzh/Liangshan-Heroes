extends "verse.gd"
## 雷的已命中名单跨两条支路，蛇仅用作一次无伤中继。
var restrained:=[]
var shapes:=[]
var brood:=[]
var following:=[]
var first:=[]
var splash:=[]
var relay:=-1
var charged:SagaUnit

func before(slot:int,at:Vector2,tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==Q:
		var e=eff.duplicate()
		restrained=ids(b.units.filter(func(v):return bound(v) and v.faction!=u.faction))
		if has("水路双雷"):e.rune_fork=true
		if has("翻江寻蜃"):
			e.primed=[]
			e.prime_last=2
			for v in shapes:
				if live(v) and v._hex_t>0.:e.primed.append_array(near(v.position,77.))
		return {"effect":e}
	if slot==W and live(tgt) and (tgt.uninterruptible or tgt.has_meta("trial_giant")):
		var e=eff.duplicate()
		e.hex=.0
		return {"effect":e}
	if slot==E and has("暗涌归笼"):
		var n=0
		for v in near(at,r+39.):
			if infantry(v) and v.position.distance_to(at)>r:
				pull(at,43.,v)
				n+=1
				if n==2:break
	return {}

func _extra(start:Vector2,group:Array)->bool:
	for v in near(start,121.):
		if v not in group:
			beam(start,v.position,12,"thunder")
			strike(v,.51)
			group.append(v)
			return true
	return false

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var group=targets(slot,data)
	if slot==Q and group:
		var last=group.back()
		if has("蛟珠跳水") and group.size()<4:
			var reserve=null
			for pet in pets("serpent"):
				if pet.position.distance_to(last.position)>120.:continue
				if _extra(pet.position,group):
					beam(last.position,pet.position,11,"thunder")
					relay=pet.entity_id
					break
				if not reserve:reserve=pet
			if group.size()==1 and reserve:
				charged=reserve
				arm("蛟珠跳水",117,1)
				beam(last.position,reserve.position,11,"thunder")
		for v in group.duplicate():
			if use_mark(v,"妖纹"):_extra(v.position,group)
		if group.size()>=3 and group.any(func(v):return v.entity_id in restrained):gift()
		for v in group:mark(v,"通电",117,"thunder")
		if has("雷鳞挡矢"):
			beam(group.back().position,p,14,"thunder")
			arm("雷鳞挡矢",60)
	if slot==W:
		var main=data.get("target_unit")
		if live(main) and main not in group:group.append(main)
		for v in group:
			if not live(v):continue
			if v._hex_t>0.:
				if v not in shapes:shapes.append(v)
				if has("幻形救急") and marked(v,"来犯"):push(v,v.position-p,32.)
			else:mark(v,"妖纹",105,"violet")
		if has("壳衣替身"):
			var z=zone("蜃壳",at,36.,60,"violet","orb")
			z.shell=fake(at,2.,0)
			z.except=ids(group)
	if slot==E:
		if ready("蛟珠跳水") and live(charged) and charged.position.distance_to(at)<=171.:
			for v in group:
				if not live(v) or not marked(v,"通电"):continue
				take("蛟珠跳水")
				beam(charged.position,v.position,16,"thunder")
				strike(v,.51)
				break
		if has("落枷通电") and group.any(func(v):return marked(v,"通电")):
			var z=zone("电枷",at,data.radius,53,"thunder")
			for v in group:enters(z,v)
		if has("锁尾倒钩"):later(10,_hook.bind(at,p,ids(group)))
		if has("石下锁蛟") and wall(at,36.):
			for delta in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
				if b.map.is_open_world(at+delta*36.):continue
				for sign_ in [-1.,1.]:
					var end=at+delta.orthogonal()*sign_*99.
					ink("rope",at,3.,33,"steel",end)
					for v in line(at,end,13.):
						if v not in group:trip(v,.67)
				break
	if slot==R:
		brood=troupe(data)
		following=[]
		first=[]
		splash=[]
		var electrified=near(at,166.).filter(func(v):return marked(v,"通电"))
		for i in brood.size():
			var pet=brood[i]
			if has("四蛇守穴"):wait_at(pet,at+Vector2(54.,54.).rotated(PI*.5*i))
			if has("双蛇贴身") and i%2==0:
				following.append(pet)
				pet.atk_range=minf(pet.atk_range,4.*M)
			if has("水火同巢") and electrified:
				first.append(pet)
				var victim=electrified[i%electrified.size()]
				pet.order_attack(victim)
		if has("四蛇守穴") and brood.size()==4:
			for i in 4:
				var a=brood[i]
				var z=brood[(i+1)%4]
				var side=zone("水火边",a.position,9.,600,"jade","rope",z.position)
				side.snakes=[a,z]
				for v in line(side.pos,side.end,9.):enters(side,v)
		if has("收蛇换枷") and brood:offer(R,"收蛇换枷",593,"收蛇落枷")

func _hook(a:Vector2,z:Vector2,skip:Array)->void:
	ink("rope",a,5.,14,"steel",z)
	for v in line(a,z,20.):
		if infantry(v) and v.entity_id not in skip:
			trip(v,.75)
			break

func ally_hit(actor:SagaUnit,v:SagaUnit,_id:String,basic:bool)->void:
	if basic and actor in first:
		first.erase(actor)
		if marked(v,"通电"):
			ink("ring",v.position,42.,9,"fire")
			for x in near(v.position,42.,v):
				if x.entity_id not in splash:
					splash.append(x.entity_id)
					strike(x,.34)

func hurt(v,_d:float,_id:String,basic:bool)->void:
	if basic and has("幻形救急") and infantry(v):arm("来犯"+str(v.entity_id),78)

func fallen(v:SagaUnit)->void:
	if v in shapes:
		shapes.erase(v)
		if v._hex_t>0. and has("借壳传形"):slow(closest(v.position,105.,v),.67,1.4)

func block(_shot:SagaProjectile,_to:Vector2)->bool:
	return take("雷鳞挡矢")

func recast(slot:int,_at:Vector2)->void:
	if slot!=R or not take("收蛇换枷"):return
	for pet in brood:
		if live(pet):
			pet._summon_ttl=.01
			beam(pet.position,p,15,"jade")
			zone("小枷",p,53.,65,"steel")
			break

func tick()->void:
	for v in shapes.duplicate():
		if not live(v) or v._hex_t<=0.:
			shapes.erase(v)
			if has("妖纹引雷"):mark(v,"妖纹",105,"violet")
	for z in patches("蜃壳"):
		if not live(z.shell):
			remove(z)
			continue
		for v in near(z.pos,z.r):
			if infantry(v) and v.entity_id not in z.except:
				v.apply_taunt(z.shell,1.)
				remove(z)
				break
	for z in patches("小枷"):
		var v=first_other(p,null,z.r)
		if v:
			trip(v,1.1)
			remove(z)
	for z in patches("电枷"):
		for v in near(z.pos,z.r):
			if enters(z,v):slow(v,.66,.9)
	for z in patches("水火边"):
		if not z.snakes.all(live):
			remove(z)
			continue
		for v in line(z.pos,z.end,9.):
			if enters(z,v):
				strike(v,.42)
				burn(v.position,24.,.64)
				remove(z)
				break
	for i in following.size():
		var pet=following[i]
		if live(pet) and pet.position.distance_to(p)>42.:
			wait_at(pet,p+forward().orthogonal()*(21. if i else -21.))
