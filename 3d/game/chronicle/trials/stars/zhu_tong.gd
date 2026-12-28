extends "verse.gd"
var plates:=0
var scales:=0
var tail:=false
var jumps:=0
var scorch:={}
var burn_line:=[]
var wound:={}
var shield_left:=0
var bite:=-1
var still:=false

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot!=Q:return {}
	var e:=eff.duplicate()
	if take("龙鳞蓄火"):e.range+=32.
	if take("龙血溯流"):e.range+=16.
	var ray:=direction(p,at)
	burn_line=[]
	if has("两翼喷火"):
		for signum in [-1.,1.]:
			var tip:Vector2=ray.orthogonal()*signum*53.
			burn_line.append([p-tip*.7,p+ray*e.range+tip,26.])
		e.rune_paths=burn_line
		e.arc=100.
	return {"effect":e}

func cast(slot:int,data:Dictionary)->void:
	var ray:=direction(data.origin,data.target)
	match slot:
		Q:
			scorch={"pos":p,"ray":ray,"reach":data.effect.range,"wait":now+74}
			for v in targets(Q,data):
				mark(v,"烫",127,"fire")
				if has("烙下龙纹") and chief(v) and absf(ray.angle_to(v.position-p))<.29:mark(v,"纹",155,"gold")
			if has("两翼喷火"):
				for trail in burn_line:beam(trail[0],trail[1],17,"fire")
				burn(p+ray*data.effect.range*.41,47.,2.)
			if has("龙烟回喉"):later(14,_smoke.bind(p,ray,data.effect.range))
		W:tail=false
		R:
			jumps=0
			still=true
			scales=0
			if has("龙首俯身"):later(30,_breath.bind(p,forward()))
			if has("卸鳞归身"):offer(R,"卸鳞归身",480,"收起龙身")
			if has("盘龙守义"):arm("盘龙守义",480)

func _smoke(a:Vector2,ray:Vector2,reach:float)->void:
	beam(a+ray*reach,a,15,"mist")
	for v in line(a,a+ray*reach,85.):pull(a+ray*ray.dot(v.position-a),26.,v)

func _breath(a:Vector2,ray:Vector2)->void:
	if not still or u._form_t<=0.:return
	pierce(a,free_at(a,a+ray*229.),34.,.84,9,null,"fire")
	burn(a+ray*162.,38.,1.)

func recast(slot:int,_at:Vector2)->void:
	if slot!=R or u._form_t<=0. or not take("卸鳞归身"):return
	var recoil:=minf(48.,u._form_t*5.)
	u._end_form()
	take("盘龙守义")
	ink("ring",p,90.+recoil,17,"fire")
	for v in near(p,90.+recoil):push(v,v.position-p,recoil)

func move(_from:Vector2,d:float)->void:
	if d>.4:still=false
	if not has("吐息断追") or not scorch or now>=scorch.wait:return
	if scorch.ray.dot(p-scorch.pos)<-12.:
		var spot:Vector2=scorch.pos+scorch.ray*46.
		wound=snare_trace(spot,scorch.ray.orthogonal(),55.,30,"龙烟","mist","wall")
		scorch={}

func hit(slot:int,foe:SagaUnit,_damage:float)->void:
	if slot!=W:return
	var pos:=foe.position
	var ray:=direction(p,pos)
	var lit:=marked(foe,"烫") or in_fire(pos)
	if lit and not tail:
		gift()
		tail=true
	if has("摆尾扬灰") and lit:
		for side in [-1.,1.]:
			arc(pos,ray.orthogonal()*side,59.,.47,47.,foe)
			burn(pos+ray.orthogonal()*side*34.,20.,1.)
	if has("横尾救急"):
		var n:=0
		for v in near(pos,80.,foe):
			if infantry(v):
				later(n*2+1,push.bind(v,ray.orthogonal()*(1. if n%2 else -1.),35.))
				n+=1
				if n>=4:break
	if use_mark(foe,"纹"):burn(pos+ray*32.,50.,2.)
	if has("一尾问心") and near(pos,66.,foe).is_empty():
		bite=foe.entity_id
		arm("一尾问心",60)
	if has("龙摆撞柱") and wall(pos,34.):
		var n:=0
		for v in near(pos,89.,foe):
			if not v.is_stunned():
				shoot(pos,v,.49)
				n+=1
				if n>=2:break

func hurt(v,_value:float,_id:String,basic:bool)->void:
	if not basic or not live(v):return
	if v.is_ranged:
		plates=0
		if has("长髯护友") and count("长髯",3):
			shield_left=2
			show("长髯护友",0,2)
	else:
		plates+=1
		if has("龙鳞蓄火") and count("龙鳞",3):arm("龙鳞蓄火",450)
		if has("逆鳞护心") and plates>=3:
			plates=0
			shoot(p,closest(p,82.),.68)

func attack(foe:SagaUnit,_amount:float)->void:
	if has("龙血溯流") and count("赤鳞",3):arm("龙血溯流",320)
	if bite==foe.entity_id and forward().dot(direction(p,foe.position))>=0. and take("一尾问心"):strike(foe,.62)
	if not has("翻云覆火") or u._form_t<=0. or jumps>=3:return
	jumps+=1
	var ray:=direction(p,foe.position)
	var at:=p-ray*31.
	var trail:=snare_trace(at,ray.orthogonal(),55.,30,"短焰","fire")
	for i in range(-1,2):b._add_ground_fire_visual(at+ray.orthogonal()*42.*i,23.,1.)

func evade(origin:Vector2)->void:
	if u._form_t>0. and take("盘龙守义"):zone("龙影",origin,49.,90,"gold","mark")

func block(shot:SagaProjectile,to:Vector2)->bool:
	if under(to,"龙影"):return true
	if shot_line(shot,to,"龙烟"):return true
	if shield_left>0 and p.distance_to(to)<42.:
		shield_left-=1
		if shield_left:show("长髯护友",0,shield_left)
		else:icons.erase("长髯护友")
		return true
	return false

func tick()->void:
	if now%10!=0:return
	for wall_fire in patches("短焰"):
		for v in line(wall_fire.pos,wall_fire.end,19.):
			if once("龙焰"+str(v.entity_id),10):strike(v,.25)
