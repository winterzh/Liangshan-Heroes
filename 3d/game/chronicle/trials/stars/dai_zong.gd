extends "verse.gd"
var runup:=.0
var steps:=.0
var marker_start:=Vector2.INF
var running:=false
var signs:=[]
var turns:=0
var chasing:SagaUnit
var pursuit:={}
var last_foe:SagaUnit
var last_hit:=Vector2.INF
var home:=Vector2.INF
var doors:=[false,false]
var returning:={}

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		running=true
		last_hit=Vector2.INF
		turns=0
		doors=[has("飞甲截信"),has("飞甲截信")]
		for z in signs:z.used=false
	if slot==W:
		if has("甲马传书"):
			for z in signs:remove(z)
			signs=[]
			for i in 3:_post(free_at(p,p+forward()*float(i)*68.))
		elif has("飞脚捎带") or has("穿驿不歇"):
			for z in signs:remove(z)
			signs=[]
			_post(p)
			marker_start=p
		if has("借风收步"):offer(W,"借风收步",180,"急停")
		if has("路引催行"):arm("路引催行",180)
		if has("神行侧风"):arm("神行侧风",60)
	if slot!=R:return
	home=data.origin
	var dir=direction(home,p)
	if has("急递军情"):
		var rows=patches("路签")
		if not rows:_post(home)
		for z in rows:
			if z.pos.distance_to(p)>1.:pierce(z.pos,p,15.,.51,1)
			remove(z)
		if rows:signs=[]
	if has("一日往还"):
		offer(R,"一日往还",90,"回程")
		returning=zone("归程",p,15.,90,"jade","stake")
	if has("落印断追"):trail(p-dir*52.,p,"脚印",60,16.,"jade")
	if has("追魂夺印") and live(last_foe) and ready("脚力") and p.distance_to(last_foe.position)<67.:
		pierce(p,p-dir*48.,25.,.69)

func _post(at:Vector2)->void:
	var z=zone("路签",at,27.,210,"gold","stake")
	z.away=at.distance_to(p)>32.
	z.used=false
	z.kick=has("飞脚捎带")
	signs.append(z)

func _restore()->void:
	if runup>=192.:
		gift(240)
		runup=.0

func move(a:Vector2,d:float)->void:
	if d<=.05:return
	if d<18. and not running and not u.dashing():
		runup+=d
		if marker_start.is_finite() and marker_start.distance_to(p)>=4.*M:
			if not signs.is_empty() and signs.front().until>now:_post(p)
			marker_start=Vector2.INF
		steps+=d
		if steps>=96.:
			if has("日行八百"):arm("日行八百",480)
			steps-=96.
		if has("抢在刀前") and runup>=64. and not ready("抢在刀前"):arm("抢在刀前",240)
	if running and u._charge_dash>0. and has("穿驿不歇") and turns<2:
		for i in maxi(0,signs.size()-1):
			var z=signs[i]
			if z.used or z.until<=now or distance(z.pos,a,p)>22.:continue
			z.used=true
			var next=signs[i+1]
			if p.distance_to(next.pos)<6. or next.until<=now:continue
			u._charge_dir=direction(p,next.pos)
			beam(p,next.pos,12,"jade")
			turns+=1
			break
	if ready("神行侧风"):
		for v in near(p,39.):
			if v.is_ranged and once("挤"+str(v.entity_id),60):push(v,v.position-p,28.)
	if pursuit and live(pursuit.foe) and now<pursuit.until and pursuit.dir.dot(direction(pursuit.foe.position,p))<-.1:
		pursuit={}
		drift(p+heading*32.)

func attack(v:SagaUnit,_d:float)->void:
	_restore()
	if take("路引催行"):
		mark(v,"路引",149)
		pursuit={"foe":v,"dir":direction(landed_at,p),"until":now+149}
	for z in patches("路签"):
		if not z.kick or z.pos.distance_to(p)>58.:continue
		z.kick=false
		var side=direction(p,landed_at)
		ink("sweep",p,94.,14,"jade",landed_at,78.)
		for enemy in cone(p,side,94.,78.).filter(infantry).slice(0,2):push(enemy,side,32.)
		break

func hit(slot:int,v:SagaUnit,_d:float)->void:
	if slot!=Q:return
	_restore()
	last_hit=v.position
	if has("踏马寻踪") and chief(v):
		var length=(v.position-p).dot(u._charge_dir)+v.radius+u.radius+5.
		u._charge_dash=minf(u._charge_dash,maxf(0.,length)/u.CHARGE_SPEED)

func hurt(v,_d:float,_id:String,basic:bool)->void:
	if basic and live(v) and v.is_ranged and has("反踢飞矢"):
		chasing=v
		arm("反踢飞矢",270)

func event(key:String,data:Dictionary)->void:
	if key!="bash" or not data.applied:return
	last_foe=data.target_unit
	arm("脚力",90)
	if take("日行八百"):
		pierce(data.target,data.target+direction(p,data.target)*87.,23.,.56,1,last_foe)
	if live(chasing) and take("反踢飞矢"):shoot(p,chasing,.63)
	if chief(last_foe) and ready("抢在刀前") and absf(direction(p,data.target).cross(heading))>.43:
		take("抢在刀前")
		strike(last_foe,.69)

func recast(slot:int,_at:Vector2)->void:
	if slot==W and take("借风收步"):
		var ray=heading if heading!=Vector2.ZERO else forward()
		u.order_stop(true)
		h.directive.point=Vector2.INF
		h.directive.focus={}
		snare_trace(p-ray*29.,ray.orthogonal(),55.,53,"风墙","jade").left=2
	if slot==R and b.map.is_open_world(home) and take("一日往还"):
		beam(p,home,12,"gold")
		u.position=home
		remove(returning)

func tick()->void:
	if running and u._charge_t<=0. and u._charge_dash<=0.:
		running=false
		if has("破门追影") and last_hit.is_finite():zone("慢印",last_hit+u._charge_dir*33.,46.,60,"jade","mist")
		for i in 2:
			if doors[i]:
				var offset=u._charge_dir.orthogonal()*29.*(1. if i else -1.)
				trail(p+offset-u._charge_dir*87.,p+offset,"余风",28,11.,"jade")
	for z in patches("路签"):
		if p.distance_to(z.pos)>42.:z.away=true
		if not has("甲马传书"):continue
		for v in allies(z.pos,z.r):
			if (v!=u or (z.away and allies(p).size()==1)) and enters(z,v):v.apply_move_boost(1.28,2.)
	for z in patches("慢印"):
		for v in near(z.pos,z.r):
			if enters(z,v):slow(v,.6,1.)
	for z in patches("脚印"):
		var group=line(z.pos,z.end,z.r).filter(infantry)
		if group:
			trip(group[0],.7)
			remove(z)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if running and shot.target==u and p.distance_to(to)<=41.:
		var side=int(u._charge_dir.cross(shot.position-p)>.0)
		if doors[side]:
			doors[side]=false
			return true
	return sweep_shot(shot,to,"风墙") or shot_line(shot,to,"余风")
