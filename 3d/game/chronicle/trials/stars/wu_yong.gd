extends "verse.gd"
## 盘面包含可被雾与锁阵取走的棋子。借位只修改本次落点；原生智珠仍结算所有主击。
var chord:={}
var mist:={}
var prison:={}
var coins:=[]
var sequence:=[]
var mirror
var fan:=Vector2.INF
var knot:=Vector2.INF
var blocked:=-1
var held:={}
var pearl_path:=[]
var deflected:=false
var pause_at:=Vector2.INF

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==W and has("以雾作眼"):
		var stone:=pick(patches("棋子"),p,r)
		if stone:
			remove(stone)
			return {"at":stone.pos}
		_place(p+forward()*r*.84)
	if slot!=Q:return {}
	var ray:=direction(p,at)
	var far:Vector2=p+ray*eff.len
	pearl_path=[p,far]
	fan=Vector2.INF
	pause_at=Vector2.INF
	deflected=false
	knot=Vector2.INF
	if has("回珠入瓮") and prison and now<prison.until and distance(prison.pos,p,far)<prison.r:
		knot=prison.pos
		var a:=p+ray*maxf(12.,p.distance_to(prison.pos)-prison.r*.66)
		pearl_path=[p,a,knot,knot+ray*maxf(45.,eff.len-p.distance_to(a)-a.distance_to(knot))]
	if take("算漏一着"):
		var candidates:=line(p,pearl_path[1],eff.width*.5)
		if candidates:
			pause_at=candidates[0].position
			pearl_path.insert(1,p+ray*maxf(3.,p.distance_to(pause_at)))
	if pearl_path.size()>2:
		var adjusted:=eff.duplicate()
		adjusted.len=p.distance_to(pearl_path[1])
		return {"effect":adjusted,"at":pearl_path[1]}
	return {}

func _place(at:Vector2,life:=175)->Dictionary:
	var dry:=patches("棋子")
	if dry.size()>=8:remove(dry.front())
	return zone("棋子",at,12.,life,"jade","coin")

func _advance_pearl(path:Array,initial:Array,power:float)->void:
	var victims:=initial.duplicate()
	for i in range(1,path.size()-1):
		var a:Vector2=path[i]
		var z:Vector2=path[i+1]
		beam(a,z,13,"jade")
		for foe in line(a,z,20.):
			if foe in victims:continue
			victims.append(foe)
			slow(foe,.6,2.)
			foe.take_damage(power,u,false,false,"rune")
	_finish_pearl(victims)

func _finish_pearl(victims:Array)->void:
	victims= victims.filter(func(v):return is_instance_valid(v))
	if victims.size()>=4 and has("折扇回珠"):
		chord={"at":victims[3].position}
		offer(Q,"折扇回珠",15 if has("收放自如") else 50,"再按改向")
	if has("朱笔落子") and victims:
		_place(victims.front().position)
		if victims.size()>1:_place(victims.back().position)

func cast(slot:int,data:Dictionary)->void:
	match slot:
		Q:
			if pearl_path.size()<2:return
			var landed:=targets(Q,data)
			landed.sort_custom(func(a,c):return p.distance_squared_to(a.position)<p.distance_squared_to(c.position))
			var ray:=direction(p,pearl_path[1])
			if pearl_path.size()>2:
				var damage:float=data.effect.dmg*(.6+.4*data.rank)
				if pause_at.is_finite():
					ink("orb",pause_at,10.,15,"jade")
					later(15,_advance_pearl.bind(pearl_path,landed,damage))
				else:_advance_pearl(pearl_path,landed,damage)
			else:_finish_pearl(landed)
			if has("一明一暗"):
				var shade:=zone("虚子",p+ray*47.,15.,90,"mist","coin")
				shade.ray=ray
			for ghost in patches("假珠"):
				if distance(ghost.pos,p,pearl_path.back())<=32.:
					ghost.pos=free_at(ghost.pos,ghost.pos+ray*83.)
					beam(p,ghost.pos,11,"jade")
			if has("草庐分珠"):
				arm("草庐分珠",14)
				for shot in hostile_shots():
					if block(shot,shot.position):
						shot.queue_free()
						break
		W:
			var at:Vector2=data.target
			if has("雾里换子"):zone("假珠",at+forward()*(data.radius-12.),25.,104,"mist","orb")
			if has("雾掩阵门") or has("风卷残矢"):
				mist=zone("雾",at,data.radius,90,"mist","mist")
				mist.first=true
				mist.tracked={}
				mist.caught=false
				for v in near(at,data.radius):mist.tracked[v.entity_id]=v
		R:
			prison={"pos":data.target,"r":data.radius,"until":now+roundi(data.effect.dur*30.),"corner":0}
			if has("八门锁矢"):
				coins=[]
				for j in 3:
					coins.append(zone("铜钱",prison.pos+Vector2.from_angle(TAU*j/3.)*prison.r,12.,prison.until-now,"gold","coin"))
				show("八门锁矢",prison.until-now,3)
			if has("收盘绝路"):
				var used:=0
				for stone in patches("棋子"):
					if not inside(stone.pos,prison):continue
					remove(stone)
					var sentry:=zone("拦援",prison.pos,prison.r+56.,prison.until-now,"jade","mark")
					sentry.spent=false
					sentry.peg=stone.pos
					used+=1
					if used>=3:break
				if used==0:_place(prison.pos+Vector2.from_angle(PI*.25)*prison.r)

func recast(slot:int,at:Vector2)->void:
	if slot==Q and take("折扇回珠"):
		fan=at
		if not has("收放自如"):repeat(Q,at,null,chord.at)

func recall(at:Vector2)->void:
	repeat(Q,fan if fan.is_finite() else p,null,at)
	fan=Vector2.INF
	take("折扇回珠")

func evade(_at:Vector2)->void:
	if has("算漏一着"):arm("算漏一着",240)

func miss(ally:SagaUnit,foe:SagaUnit,reason:String)->void:
	if has("风卷残矢") and mist and mist.until>now and not mist.caught and foe.is_ranged and inside(foe.position,mist):
		mist.caught=true
		held[foe.entity_id]=foe
		ink("coin",foe.position,12.,mist.until-now,"steel")
	if ally!=u or reason!="evade":return
	if has("脱身留计") and once("幻身",180):
		mirror=clone(p,2.,.0,.22)
		if live(mirror):
			mirror.order_stop()
			mirror.passive=true
			for v in near(p,72.):
				if infantry(v):v.apply_taunt(mirror,.84)
	if has("空门有计") and once("拦箭",180):
		var party:=allies(p,1200.,u)
		blocked=party.front().entity_id if party else u.entity_id
		arm("空门有计",180)

func pet_defend(v:SagaUnit,_from,amount:float,_source:String,_basic:bool)->float:
	if live(mirror) and v==mirror and once("假身反击",10):
		var enemy:=closest(v.position,278.)
		if enemy:pierce(v.position,enemy.position,15.,.36,3,null,"jade")
	return amount

func block(shot:SagaProjectile,to:Vector2)->bool:
	if ready("草庐分珠") and not deflected:
		for i in range(1,pearl_path.size()):
			if crosses(shot.position,to,pearl_path[i-1],pearl_path[i],13.):
				deflected=true
				if live(shot.shooter):pierce(to,shot.shooter.position,16.,.62,3,null,"jade")
				return true
	if coins and prison and now<prison.until and absf(prison.pos.distance_to(to)-prison.r)<21.:
		var coin:Dictionary=coins.pop_back()
		beam(coin.pos,to,8)
		remove(coin)
		if coins:show("八门锁矢",prison.until-now,coins.size())
		else:icons.erase("八门锁矢")
		return true
	if shot.target.entity_id==blocked and shot.target.position.distance_to(to)<=22. and take("空门有计"):
		blocked=-1
		return true
	return false

func attack(foe:SagaUnit,_damage:float)->void:
	for shade in patches("虚子"):
		if distance(shade.pos,p,foe.position)<18. and absf(direction(p,foe.position).dot(shade.ray))<.76:
			pierce(shade.pos,shade.pos+(direction(p,foe.position)+shade.ray).normalized()*135.,15.,.48,3,null,"jade")
			remove(shade)
	if has("三算定谋"):
		if foe.entity_id in sequence:sequence.clear()
		sequence.append(foe.entity_id)
		if sequence.size()>=3:
			sequence.clear()
			var stone:=_place(foe.position,92)
			later(90,_flick.bind(stone))

func _flick(stone:Dictionary)->void:
	if now>=stone.until:return
	for v in near(stone.pos,200.):
		if infantry(v):
			shoot(stone.pos,v,.53)
			break
	remove(stone)

func _chain(z:Dictionary,i:int)->void:
	var a:Vector2=z.pos+Vector2.from_angle(PI*.25+i*PI*.5)*(z.r+60.)
	ink("rope",a,1.,12,"gold",z.pos)
	for foe in line(a,z.pos,36.):
		if once("合围"+str(foe.entity_id),45):pull(z.pos,72.,foe)

func tick()->void:
	for item in patches("假珠"):
		for v in near(item.pos,25.):
			if infantry(v):
				trip(v,1.)
				remove(item)
				break
	if mist:
		if mist.until>now:
			for v in near(mist.pos,mist.r):mist.tracked[v.entity_id]=v
		for id in mist.tracked.keys():
			var v=mist.tracked[id]
			if live(v) and inside(v.position,mist) and mist.until>now:continue
			mist.tracked.erase(id)
			if live(v) and mist.first and has("雾掩阵门") and mist.until>now:
				mist.first=false
				trip(v,.56)
			if held.erase(id) and live(v):shoot(mist.pos,v,.66)
		if mist.until<=now:mist={}
	if not prison:return
	var left:int=prison.until-now
	if left==30:ink("ring",prison.pos,prison.r,30,"gold")
	if left<=0:
		if has("十面埋伏"):
			for i in 4:later(i*5+1,_chain.bind(prison,i))
		prison={}
		return
	for trap in patches("拦援"):
		for v in near(trap.pos,trap.r):
			if not infantry(v) or inside(v.position,prison) or not once("拦"+str(v.entity_id),left):continue
			beam(trap.peg,v.position)
			trip(v,1.)
			remove(trap)
			break
