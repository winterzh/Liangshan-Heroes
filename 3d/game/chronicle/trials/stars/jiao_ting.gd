extends "verse.gd"
## 岩煞与石子只产生技能碰撞，不向寻路图写格。
var hold:=0
var charging:=false
var reverse:=false
var deep:=false
var kicked:=false
var turn:=false
var mist:={}
var intake:=0
var grappled
var shoulder:=0
var hits_alone:=0

func start()->void:
	if has("沉肩短撞"):watch_slot=W

func _rock(at:Vector2)->void:
	var old=patches("圆石")
	if old.size()>=2:remove(old.front())
	zone("圆石",at,18.,60,"gold","stone")

func _active()->bool:
	return mist and mist.t>0.

func windup_shape(e:Dictionary)->Dictionary:
	if not ready("沉肩短撞"):return e
	var changed=e.duplicate()
	changed.dist*=.65
	changed.width*=1.6
	return changed

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	var e=eff.duplicate()
	var ray=direction(p,at)
	if slot==Q:
		if has("壁上借掌"):e.push_to_wall=true
		if has("相扑抢手") and near(at,r).size()==1:
			e.short=true
			e.push*=.43
	if slot==W:
		e=windup_shape(e)
		deep=take("沉肩短撞")
	if slot==E:
		if has("隔空取石"):
			for z in patches("圆石"):
				if distance(z.pos,p,p+ray*e.len)>42.:continue
				beam(z.pos,p,13,"gold")
				remove(z)
				var band=line(p,p+ray*e.len,e.width*.5)
				for v in line(z.pos,p,21.).filter(infantry):
					if v not in band:band.append(v)
					break
				e.rune_line=ids(band)
				break
		if has("磁石吸箭"):
			for shot in hostile_shots():
				if distance(shot.position,p,p+ray*e.len)<36.:
					shot.queue_free()
					arm("磁石吸箭",144)
					break
	return {"effect":e}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(p,at)
	if slot==Q:
		if has("拍地留石"):_rock(at+ray*data.radius)
		elif (has("隔空取石") or has("碎石入煞")) and not data.contacts:
			_rock(free_at(p,at))
		if has("横掌蔽身"):
			var n=0
			for shot in hostile_shots():
				if shot.position.distance_to(p)>159. or ray.dot(shot.position-p)<.0:continue
				shot.queue_free()
				_rock(shot.position)
				n+=1
				if n>=2:break
		for c in data.contacts:
			var v=c.unit
			if v.uninterruptible or c.at.distance_to(c.origin)>1.:arm("掌印"+str(v.entity_id),120)
			if has("壁上借掌") and wall(c.at,33.) and c.at.distance_to(c.origin)>.5:echo(c.at,37.,.44)
			if data.effect.get("short",false):echo(c.at+direction(at,c.at)*19.,38.,.51)
	if slot==W:
		charging=true
		turn=false
		reverse=false
		kicked=false
		shoulder=data.effect.dist*.5
		if has("滚痕替身") and _active():
			zone("石影",p,54.,30,"gold")
			later(30,echo.bind(p,54.,.56))
	if slot==E:
		grappled=null
		for c in data.contacts:
			var v=c.unit
			var moved=c.at.distance_to(c.origin)>.5
			if (moved or v.uninterruptible) and use_mark(v,"掌印"):gift(240)
			if not moved:continue
			if has("牵山记位"):zone("岩印",c.origin,31.,90,"gold")
			if not grappled and infantry(v):
				grappled=v
				if has("抱腰换边"):offer(E,"抱腰换边",53,"换边")
	if slot==R:
		mist=fields(R).back()
		mist.full=mist.r
		hits_alone=0
		intake=0
		if has("碎石入煞"):
			for z in patches("圆石"):
				if z.pos.distance_to(p)<=mist.r:
					remove(z)
					beam(z.pos,p,14,"gold")
					intake+=1
		if has("散岩破围"):offer(R,"散岩破围",ceili(mist.t*30.),"散岩")

func _shards(n:int,dir:Vector2)->void:
	var hit_ids=[]
	for i in n:
		var end=free_at(p,p+dir.rotated(i*TAU/n)*143.)
		beam(p,end,16,"gold")
		for v in line(p,end,16.):
			if v not in hit_ids:
				hit_ids.append(v)
				strike(v,.61)

func recast(slot:int,at:Vector2)->void:
	if slot==W and charging and take("滚石回头"):
		reverse=true
		u._charge_dir=-u._charge_dir
		u._charge_dash=p.distance_to(origins[W])/u.CHARGE_SPEED
		u._charge_hit.clear()
		u._charge_dmg=.0
		u._charge_stun=.0
	if slot==E and take("抱腰换边") and infantry(grappled) and grappled.position.distance_to(p)<69.:
		var dest=p-direction(p,grappled.position)*29.
		if b.map.body_open(grappled.position,dest,grappled.movement_profile,grappled.radius):
			beam(grappled.position,dest,14,"steel")
			grappled.position=dest
	if slot==R and take("散岩破围") and _active():
		var n=2+clampi(floori(mist.t/mist.span*2.6),0,2)
		mist.t=.0
		if is_instance_valid(mist.get("storm_art")):mist.storm_art.queue_free()
		_shards(n,direction(p,at))

func attack(v:SagaUnit,_d:float)->void:
	if take("磁石吸箭"):shoot(v.position,closest(v.position,115.,v),.57)

func hit(slot:int,v:SagaUnit,_d:float)->void:
	if slot==R and _active() and mist.r<mist.full and infantry(v):
		hits_alone+=1
		if hits_alone%3==0:push(v,v.position-p,23.)

func tick()->void:
	if watch_slot==W:
		hold=hold+1 if aim_world.is_finite() else 0
		if hold>=15:arm("沉肩短撞",33)
	if _active() and has("擂台盘根"):
		mist.r=mist.full*.55 if near(p,mist.full).size()==1 else mist.full
		if is_instance_valid(mist.get("storm_art")):
			mist.storm_art.set_meta(&"rain_axis",Vector2.RIGHT)
			mist.storm_art.set_meta(&"rain_ratio",Vector2.ONE*mist.r/mist.full)
	if not _active() and intake>0:
		_shards(intake,forward())
		intake=0
	if not charging or u._charge_t>0.:return
	if not turn and has("滚石回头") and p.distance_to(origins[W])>=shoulder and u._charge_dash>0.:
		turn=true
		offer(W,"滚石回头",ceili(u._charge_dash*30.),"原路滚回")
	for z in patches("岩印"):
		if inside(p,z):
			for v in near(z.pos,59.):push(v,v.position-z.pos,29.)
			remove(z)
	if has("撞石开道") and not kicked:
		for z in patches("圆石"):
			if p.distance_to(z.pos)<47.:
				kicked=true
				remove(z)
				pierce(z.pos,z.pos+u._charge_dir*141.,17.,.64,2,null,"gold")
				break
	if u._charge_dash>0.:return
	charging=false
	take("滚石回头")
	if not kicked and has("撞石开道"):_rock(p)
	if not reverse:
		if deep:drift(p+u._charge_dir*13.)
		if has("两翼开山"):slash_rays(p,u._charge_dir,PI*.5,83.,21.,.53,null,"gold")
