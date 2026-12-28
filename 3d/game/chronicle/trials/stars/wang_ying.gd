extends "verse.gd"
## 签分掌、油、拳、暴击四种来源。弱掌与小火标为派生伤害，不重入主招。
var lots:=0
var fist:=0
var misses:=0
var drunk:=0
var bonus:=0
var copies:=0
var paid:=false
var pressing:=false
var standing:=false
var pool:={}
var jars:=[]
var splash:=0
var embers:={}

func _lot(d:int)->void:
	lots=clampi(lots+d,0,2)
	if lots>0:show("以暴换法",0,lots)
	else:icons.erase("以暴换法")

func event(key:String,data:Dictionary)->void:
	if key=="windup" and data.id==skills[E] and has("慢饮急打"):
		pressing=false
		offer(E,"慢饮急打",ceili(data.duration*30.),"慢饮")

func recast(slot:int,_at:Vector2)->void:
	if slot==E and u._cast_t>0. and take("慢饮急打"):
		pressing=true
		u._cast_t+=.5

func before(slot:int,_at:Vector2,_tgt,r:float,_eff:Dictionary)->Dictionary:
	if slot==E and pressing:return {"r":r*.72}
	if slot==W and has("大瓮小盏"):return {"r":r*.77}
	return {}

func _fire(at:Vector2,r:=34.,life:=1.66)->void:
	b._spawn_ground_fire_quiet(at,r,life*u.atk*.25,life,u,1,"rune")
	var row=b._ground_dots.back()
	row.burn_gate=embers
	jars.append(row)

func _inside(at:Vector2)->bool:
	for z in fields(W)+jars:
		if inside(at,z):return true
	return false

func _repeat_palm(at:Vector2)->void:
	ink("sweep",at,52.,13,"fire",at+forward(),173.)
	echo(at,53.,.6)

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(p,at)
	var group=targets(slot,data)
	var proc=false
	if slot==Q and has("掌心双响") and count("掌",2):proc=true
	if slot in [Q,W] and not proc and lots>0:
		_lot(-1)
		proc=true
	if proc:
		copies+=1
		if slot==Q:later(9,_repeat_palm.bind(at))
		else:_fire(at+ray*42.,48.)
	if take("买大押小"):_fire(at)
	if slot==Q:
		if has("赤掌封坛") and group:mark(group.front(),"瓮",136,"fire")
		if has("贴脸一巴") and p.distance_to(at)<=52.:
			for v in cone(p,-ray,71.,76.).filter(infantry).slice(0,2):push(v,-ray,38.)
		if has("回掌捞月") and group.size()==1:arc(p,-ray,70.,.59,62.,group.front())
	if slot==W:
		pool=fields(W).back()
		pool.burn_gate=embers
		splash=0
		paid=false
		standing=false
		if has("大瓮小盏"):
			for s in [1.,-1.]:_fire(at+ray.orthogonal()*s*78.,43.,pool.t)
		if take("炉边抽签"):_fire(at+ray*116.,39.)
	if slot==E:
		drunk=0
		bonus=0
		fist=0
		if pressing:slash_rays(p,forward(),.37,89.,18.,.55,null,"fire")
		pressing=false
		if has("同桌痛饮"):
			if data.contacts.size()==1:arm("同桌痛饮",240)
			else:
				for row in data.contacts:
					if live(row.unit):strike(closest(row.unit.position,83.),.54)

func hit(slot:int,v:SagaUnit,_damage:float)->void:
	if slot!=W or not pool:return
	if use_mark(v,"瓮"):later(1,_fire.bind(v.position))
	if has("炉边抽签") and not pool.has("lot") and hits[W].size()>=3:
		zone("火签",pool.pos,43.,160,"gold","stake")
		pool.lot=true
	if has("三瓮照夜") and v.hp<=0. and not v.is_hero and splash<2:
		splash+=1
		later(2,_fire.bind(v.position+direction(pool.pos,v.position)*43.))

func hurt(v,_damage:float,_id:String,basic:bool)->void:
	if basic and live(v) and not v.is_ranged and has("短身钻隙") and once("钻",120):arm("短身钻隙",166)

func attack(v:SagaUnit,_damage:float)->void:
	var dir=direction(p,landed_at)
	if age(E)<360:
		drunk+=1
		if drunk==2 and take("同桌痛饮"):strike(v,.5)
		if has("催酒连拳"):
			if fist>0:
				fist-=1
				pierce(landed_at,landed_at+dir*87.,17.,.62,3,v)
				icons.erase("催酒连拳")
			if drunk%3==0 and bonus<2:
				fist=1
				bonus+=1
				show("催酒连拳",360-age(E),1)
	if critical:
		misses=0
		if has("以暴换法"):_lot(1)
		if take("短身钻隙"):arc(p,dir.orthogonal(),71.,.59,75.,v)
		if not _inside(landed_at):return
		if not paid and pool and pool.t>0.:
			paid=true
			gift()
		if has("碎瓮飞陶"):
			var n=0
			for other in near(landed_at,171.,v):
				if _inside(other.position):continue
				shoot(landed_at,other,.47)
				n+=1
				if n>=3:break
	elif has("买大押小"):
		misses+=1
		if misses==3:
			misses=0
			arm("买大押小",185)

func move(a:Vector2,d:float)->void:
	if now%15==0:jars=jars.filter(func(z):return z.t>0.)
	for z in patches("火签"):
		if inside(p,z):
			arm("炉边抽签",288)
			remove(z)
	var hot=_inside(p)
	if hot and not standing and has("火衣过阵") and once("火衣",120):arm("火衣过阵",119)
	if not hot and standing and d>.05 and age(E)<360 and has("踏油催风") and once("脚步",65):
		_flare(a,direction(a,p))
	standing=hot

func _flare(a:Vector2,ray:Vector2)->void:
	_fire(free_at(a,a+ray*32.),27.,1.5)

func block(shot:SagaProjectile,to:Vector2)->bool:
	return shot.target==u and p.distance_to(to)<39. and take("火衣过阵")
