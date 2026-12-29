extends "verse.gd"
## 连炮计轮与命中分开。子母炮共用一次撞击表，控制打断由引导状态决定。
var barrage:={}
var battery:={}
var rounds:=0
var tubes:=0
var reaimed:=false
var moved:=false
var loaded:=false
var reserve:=0
var sight:SagaUnit
var heavy:=false
var scored:=false

func before(slot:int,at:Vector2,_tgt,r:float,_eff:Dictionary)->Dictionary:
	if slot==W and has("合闸归中"):
		for v in near(at,r+15.).filter(infantry).slice(0,2):pull(at,34.,v)
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var group=targets(slot,data)
	if slot==Q:
		barrage=b._channels.back()
		rounds=0
		reaimed=false
		loaded=true
		scored=false
		if has("压膛重弹"):barrage.tick_t=.5
		if has("逐轮校射"):offer(Q,"逐轮校射",88,"调炮")
		var smoke=pick(patches("烟标"),at)
		if smoke:
			beam(p,smoke.pos,15,"fire")
			echo(smoke.pos,54.,.55)
			remove(smoke)
	if slot==W:
		if group.size()==1 and chief(group.front()) and has("剪断将缨"):
			sight=group.front()
			mark(sight,"准星",210,"gold")
		if group.is_empty() and has("霹雳伏线"):zone("机括",at,data.radius*.7,90,"gold")
		if at.distance_to(p)<=43. and has("炮架拒马"):
			for s in [-1.,1.]:snare_trace(p+forward()*31.*s,forward().orthogonal(),37.,112,"炮架","gold","pikes")
	if slot==E:
		if has("红烟定标"):zone("烟标",at,35.,90,"fire","mist")
		if has("临身轰开") and p.distance_to(at)<46.:
			for v in near(at,72.).filter(infantry).slice(0,2):push(v,v.position-p,46.)
		if has("石垒飞灰") and wall(at,48.):
			for s in [-1.,1.]:
				var to=free_at(at,at+direction(p,at).orthogonal()*s*46.)
				beam(at,to,13,"fire")
				for v in near(to,32.):
					if b.map._segment_open(at,v.position):strike(v,.54)
		if has("火药传灯"):
			if group.any(func(v):return is_instance_valid(v) and not v.is_hero and v.hp<=0.):_relay(at,2)
			var rows=patches("余药")
			if rows.size()>4:remove(rows[0])
			zone("余药",at,15.,270,"gold","orb")
	if slot==R:
		battery=wards("attack").back()
		moved=false
		tubes=0
		if has("随军转场"):offer(R,"随军转场",298,"移炮")
		elif has("毁炮断后"):offer(R,"毁炮断后",298,"撤炮")

func _relay(at:Vector2,left:int)->void:
	var pile=pick(patches("余药"),at,250.)
	if left<=0 or not pile:return
	remove(pile)
	beam(at,pile.pos,14,"fire")
	echo(pile.pos,49.,.69)
	later(12,_relay.bind(pile.pos,left-1))

func volley(ch:Dictionary)->Array:
	var at:Vector2=ch.center
	var r:float=ch.r
	rounds+=1
	if live(sight) and use_mark(sight,"准星"):
		at=sight.position
		r*=.78
	heavy=rounds==1 and has("压膛重弹")
	if heavy:r*=.71
	if rounds>=2 and has("斩断药捻") and (reaimed or not has("逐轮校射") or rounds>=3):
		offer(Q,"斩断药捻",maxi(1,ceili(u._channel_t*30.)),"收炮")
	if has("子母开花") and rounds%2==0:
		var side=direction(p,at).orthogonal()*r*.45
		return [[at+side,r*.68],[at-side,r*.68]]
	return [[at,r]]

func hit(slot:int,v:SagaUnit,_amount:float)->void:
	if slot==Q:
		if rounds==3 and not scored:
			scored=true
			gift()
		if heavy:
			heavy=false
			var ray=direction(p,v.position)
			slash_rays(v.position,ray,.37,62.,11.,.41,v,"steel")
	if slot==R and battery:
		tubes+=1
		if tubes%3==0 and loaded and u._channel_t>0. and has("两炮齐鸣"):
			beam(battery.pos,barrage.center,10,"fire")
			echo(barrage.center,49.,.45)

func attack(v:SagaUnit,_d:float)->void:
	if chief(v) and has("炮手点卯"):
		mark(v,"炮标",90,"blood")
		for z in wards("attack"):
			z.rune_prefer=v.entity_id
			z.mark_until=now+90
	if reserve>0:
		u.fire_followup(v,p,.67,true)
		reserve-=1
		if reserve>0:show("斩断药捻",0,reserve)
		else:icons.erase("斩断药捻")

func recast(slot:int,at:Vector2)->void:
	if slot==Q and u._channel_t>0.:
		if take("斩断药捻"):
			take("逐轮校射")
			reserve=clampi(6-rounds,0,2)
			u._break_channel()
			if reserve:show("斩断药捻",0,reserve)
		elif take("逐轮校射"):
			reaimed=true
			barrage.center=barrage.center.move_toward(at,48.)
			ink("ring",barrage.center,barrage.r,17,"gold")
			if has("斩断药捻") and rounds>=2:offer(Q,"斩断药捻",60,"收炮")
	if slot==R and battery and battery.t>0.:
		if take("随军转场"):
			var origin=battery.pos
			battery.pos=free_at(origin,origin.move_toward(at,159.))
			beam(origin,battery.pos,30,"gold")
			battery.pulse_t=1.
			moved=true
			if has("毁炮断后"):offer(R,"毁炮断后",floori(battery.t*30.),"撤炮")
		elif take("毁炮断后"):
			battery.t=.0
			ink("ring",battery.pos,64.,27,"gold")
			later(26,echo.bind(battery.pos,64.,.89))

func tick()->void:
	if loaded and u._channel_t<=0.:
		loaded=false
		take("逐轮校射")
		take("斩断药捻")
	for z in patches("机括"):
		if closest(z.pos,z.r):
			remove(z)
			variant(W,z.pos,{"radius":z.r})
	if battery and battery.get("mark_until",now+1)<=now:battery.erase("rune_prefer")

func block(shot:SagaProjectile,to:Vector2)->bool:
	return shot_line(shot,to,"炮架")
