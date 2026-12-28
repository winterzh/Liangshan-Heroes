extends "verse.gd"
## 主垄只持有本次占用的格子，开闸及提前结束不会解开其他占格。
var banks:=[]
var ridge:={}
var deep:=false
var sight:=0
var still:=0
var teeth:=0
var taps:=0
var retreat:=.0
var stamped:=[]
var flow:={}

func start()->void:
	if has("一锹深掘"):watch_slot=W

func projection(at:Vector2)->Dictionary:
	var ray=direction(p,at)
	var length=150. if ready("一锹深掘") else 300.
	var route=_trace(p,ray,length,.0,[],{})
	if not has("借山短堤"):
		route.d=length
		route.pos=p+ray*length
		route.wall=false
	route.ray=ray
	return route

func _clear()->void:
	for z in banks:
		if z.t<=0.:continue
		for cell in z.cells.duplicate():open_gap(z,b.map.cell_to_world(cell))
		z.t=.0
		if is_instance_valid(z.get("art")):z.art.queue_free()
	banks=[]

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	var e=eff.duplicate()
	if slot==W:
		_clear()
		ridge=projection(at)
		ridge.start=p
		e.len=maxf(1.,ridge.d)
		e.open_gates=[]
		if u.encounter!=null:
			for gate in run.army.GATES:e.open_gates.append(run.Board.logic(gate))
		deep=take("一锹深掘")
	if slot==Q and has("泥口定向") and _active() and (_end(at,r) or at.distance_to(ridge.start)<=r):
		var ray=ridge.ray
		var side=ray.orthogonal()
		if (at-ridge.start).dot(side)<0.:side=-side
		var a=ridge.start+side*33.
		var z=ridge.pos+side*33.
		e.rune_allow=ids(line(a,z,33.))
		e.silt=[a,z]
		return {"effect":e,"at":a.lerp(z,.5),"r":a.distance_to(z)*.5+55.}
	return {"effect":e}

func _active()->bool:
	return not ridge.is_empty() and ridge.get("until",0)>now

func _end(at:Vector2,r:float)->bool:
	return at.distance_to(ridge.pos)<r

func _mud(v,dur:=112)->void:
	if live(v):
		arm("沾泥"+str(v.entity_id),dur)
		slow(v,.67,1.2)

func cast(slot:int,data:Dictionary)->void:
	var group=targets(slot,data)
	var at:Vector2=data.target
	var ray=direction(p,at)
	if slot==Q:
		if data.effect.has("silt"):
			var ends=data.effect.silt
			flow=trail(ends[0],ends[1],"垄泥",90,33.,"gold")
			flow.strip_a=ends[0]
			flow.strip_b=ends[1]
		else:flow=zone("垄泥",at,data.radius,90,"gold")
		for v in group:
			arm("沾泥"+str(v.entity_id),120)
			if has("黄泥试甲") and chief(v) and at.distance_to(v.position)<data.radius*.6:mark(v,"掌印",134,"gold")
			if has("稀泥留足") and infantry(v):stamped.append({"v":v,"z":flow,"last":v.position,"n":2})
		if has("泥团回滚"):later(10,_roll.bind(at,at-ray*121.,ids(group)))
	if slot==W:
		ridge.until=now+ceili(data.effect.wall_dur*30.)
		for z in b._ice_walls:
			if z.get("caster")==u and z.get("crack",false) and z.t>0.:banks.append(z)
		if group.filter(func(v):return marked(v,"沾泥")).size()>=3:gift()
		if has("锹下开闸") and banks:offer(W,"锹下开闸",ridge.until-now,"铲开沟口")
		if has("两端拢土"):
			var outer=group.filter(infantry)
			outer.sort_custom(func(x,y):return ridge.pos.distance_to(x.position)<ridge.pos.distance_to(y.position))
			for v in outer.slice(0,2):push(v,ridge.ray.orthogonal()-ridge.ray*.28,30.)
		var side=ridge.ray.orthogonal()
		if ridge.wall:
			var end=ridge.pos-ridge.ray*14.
			snare_trace(end,side,58.,89,"短堤","gold","trail")
		if deep:
			ink("stone",ridge.pos,25.,17,"gold")
			later(9,echo.bind(ridge.pos,49.,.68))
	if slot==R:
		taps=0
		retreat=.0
		if has("踏垄挥锹"):
			arm("踏垄挥锹",240)
			u.rune_reach=53.
		if has("泥星溅面"):arm("泥星溅面",240)
		if has("退步开山"):arm("退步开山",240)

func _roll(a:Vector2,z:Vector2,skip:Array)->void:
	beam(a,z,13,"gold")
	for v in line(a,z,28.):
		if v.entity_id not in skip:soften(v)

func recast(slot:int,_at:Vector2)->void:
	if slot!=W or not take("锹下开闸") or not _active():return
	var mid=ridge.start.lerp(ridge.pos,.5)
	for z in banks:
		for c in z.cells.duplicate():
			var pos=b.map.cell_to_world(c)
			if absf((pos-mid).dot(ridge.ray))<M+12.:open_gap(z,pos)
	var side=ridge.ray.orthogonal()
	zone("闸口",mid,21.,ridge.until-now,"jade")
	for v in near(mid,51.):push(v,side if (v.position-mid).dot(side)>=0. else -side,27.)

func over_bank(v:SagaUnit)->bool:
	if not _active() or not ready("踏垄挥锹") or v.position.distance_to(p)>126.:return false
	var across=false
	var n=ceili(p.distance_to(v.position)/5.)
	for i in n:
		var c=b.map.world_to_cell(p.lerp(v.position,(i+1.)/n))
		if b.map.is_open_cell(c):continue
		if not banks.any(func(z):return c in z.cells):return false
		across=true
	return across

func attack(v:SagaUnit,_d:float)->void:
	if use_mark(v,"掌印"):
		soften(v)
		ink("stake",v.position,12.,11,"gold")
	if teeth>0:
		arc(p,direction(p,landed_at),42.+teeth*8.,.22*teeth,59.)
		teeth=0
		icons.erase("九尾磨锹")
	if age(R)>=240:return
	taps+=1
	if take("踏垄挥锹"):u.rune_reach=.0
	if taps==3 and has("单锹锄根") and chief(v) and near(p,116.).size()==1:echo(landed_at+direction(p,landed_at)*24.,43.,.73)

func fallen(v:SagaUnit)->void:
	if marked(v,"沾泥") and take("泥星溅面"):
		for x in near(v.position,105.,v).filter(func(n):return not marked(n,"沾泥")).slice(0,2):_mud(x)

func hurt(_v,_d:float,_id:String,basic:bool)->void:
	if basic and has("九尾磨锹") and count("挨打",3):
		teeth=mini(3,teeth+1)
		show("九尾磨锹",0,teeth)

func miss(ally:SagaUnit,v:SagaUnit,reason:String)->void:
	if ally!=u or reason!="evade":return
	if has("土俑替身"):
		snare_trace(p,direction(p,v.position).orthogonal(),22.,92,"泥偶","gold","pikes")
	if has("龟背弹石") and once("弹石",90):shoot(p,v,.58,true)

func block(shot:SagaProjectile,to:Vector2)->bool:
	return shot_line(shot,to,"泥偶") or (shot.target==u and take("垄背借甲"))

func move(a:Vector2,d:float)->void:
	if d>.2:still=0
	if d<=.2 or not ready("退步开山"):return
	var v=closest(p,133.)
	if not v or (v.position-a).dot(p-a)>=0.:
		retreat=.0
		return
	retreat+=d
	if retreat>=32.:
		take("退步开山")
		arc(p,direction(p,v.position),94.,.6,82.)

func tick()->void:
	if watch_slot==W:
		sight=sight+1 if aim_world.is_finite() else 0
		if sight>=15:arm("一锹深掘",28)
	if not ready("踏垄挥锹"):u.rune_reach=.0
	if has("垄背借甲") and _active() and distance(p,ridge.start,ridge.pos)<49.:
		still+=1
		if still==30:arm("垄背借甲",142)
	else:still=0
	for z in patches("短堤"):
		for v in line(z.pos,z.end,18.):
			if enters(z,v):_mud(v)
	for row in stamped.duplicate():
		if not live(row.v) or now>=row.z.until+90:
			stamped.erase(row)
			continue
		if not inside(row.v.position,row.z) and row.v.position.distance_to(row.last)>14.:
			row.last=row.v.position
			var z=zone("脚印",row.last,15.,43,"gold")
			enters(z,row.v)
			row.n-=1
			if row.n<=0:stamped.erase(row)
	for z in patches("脚印"):
		for v in near(z.pos,z.r):
			if enters(z,v):_mud(v,45)
