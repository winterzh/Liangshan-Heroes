extends "verse.gd"
## 冲去、折回、踏阵分开记，返身只改方向，不再重置冲撞命中表。
var gallop:=false
var short_run:=false
var advance:=.0
var spare:=0
var side:={}
var hooves:={}
var last_dust:=Vector2.ZERO
var escort:={}
var shooter:SagaUnit
var duel:SagaUnit
var race:=false

func before(slot:int,_at:Vector2,_tgt,_r:float,_eff:Dictionary)->Dictionary:
	if slot==Q and has("转身落蹄"):return {"at":free_at(p,p-forward()*32.)}
	return {}

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		var at:Vector2=data.target
		var group=targets(Q,data)
		if take("卸鞍"):gift()
		if take("勒马追蹄"):pierce(p,p+u._charge_dir*127.,17.,.65)
		if has("踏碎箭翎"):
			var dirs=[]
			for shot in hostile_shots():
				if at.distance_to(shot.position)>data.radius:continue
				var angle=snappedi(roundi(rad_to_deg((shot.position-at).angle())),60)%360
				if angle not in dirs:
					dirs.append(angle)
					b.spawn_impact(shot.position,false,null)
					shot.queue_free()
				if dirs.size()==2:break
		if group.size()==1 and has("定蹄问将"):arm("定蹄问将",124)
		if has("马印寻踪"):hooves=zone("蹄",at,26.,198,"gold")
		for i in range(1,spare):later(i*9,echo.bind(at,72.,.54))
		spare=0
	if slot==W:
		gallop=true
		short_run=false
		advance=u._charge_dash*.5
		side={}
		if has("短缰猛撞"):
			hold_slot=W
			offer(W,"短缰猛撞",ceili(u._charge_t*30.),"短缰")
	if slot==R:
		race=true
		last_dust=p
		if has("并骑争先"):
			var pals=allies(p,200.,u)
			var pt=pals[0].position if pals else free_at(p,p+forward().orthogonal()*39.)
			var rider=clone(pt,1.,.0,.18)
			if live(rider):
				rider.passive=true
				rider.order_stop()
				escort={"unit":rider,"dir":forward()}
		if has("收军听令"):offer(R,"收军听令",180,"收军")
		if has("靠壁换辙"):arm("靠壁换辙",180)

func recast(slot:int,_at:Vector2)->void:
	if slot==W and u._charge_t>0. and take("短缰猛撞"):
		u._charge_dash*=.5
		advance*=.5
		short_run=true
		hold_slot=-1
	if slot==W and u._charge_dash>0. and take("悬崖勒马"):
		u._charge_dir=-u._charge_dir
		u._charge_stun=.0
		u._charge_dash=p.distance_to(origins[W])/u.CHARGE_SPEED
	if slot==R and take("收军听令"):
		race=false
		spare=3 if age(R)<90 else 2
		if hooves and hooves.until>now and hooves.get("lit",false):
			spare-=1
			beam(p,hooves.pos,12,"gold")
			echo(hooves.pos,72.,.54)
			remove(hooves)
		finish_haste(R)

func hit(slot:int,v:SagaUnit,_d:float)->void:
	if slot==W and has("马头分阵") and infantry(v):
		var s=signf(u._charge_dir.orthogonal().dot(v.position-p))
		if s!=.0 and not side.has(s):side[s]=v

func move(a:Vector2,d:float)->void:
	if not gallop and has("四蹄蓄劲") and travelled>=96.:
		arm("四蹄蓄劲",177)
		travelled=.0
	if hooves and hooves.until>now and hooves.get("lit",false) and d>.1 and distance(hooves.pos,p,a)<=hooves.r and direction(a,p).dot(hooves.facing)<-.1:
		echo(hooves.pos,62.,.62)
		remove(hooves)
	if not race or d<=.0:return
	if age(R)>180:
		race=false
		return
	if has("尘土扬鞍") and last_dust.distance_to(p)>=20.:
		trail(last_dust,p,"尘",62,21.,"gold")
		var dust=patches("尘")
		if dust.size()>4:remove(dust.front())
		last_dust=p
	if wall(p,31.) and take("靠壁换辙"):
		var left=heading.orthogonal()
		if p.distance_to(free_at(p,p+left*55.))<31.:left=-left
		drift(p+left*35.)
		arc(p,-left,83.,.44,54.)

func hurt(v,_d:float,_id:String,basic:bool)->void:
	if basic and has("铁蹄护卫") and live(v) and v.is_ranged:
		shooter=v
		arm("铁蹄护卫",122)

func attack(v:SagaUnit,_damage:float)->void:
	if take("四蹄蓄劲"):
		var foes=side_pair(landed_at,direction(p,landed_at),85.,v)
		if foes:strike(foes.front(),.6)
	if take("铁蹄护卫"):slow(shooter,.52,1.6)
	if take("定蹄问将"):soften(v,4.,3.)
	if hooves and hooves.until>now:
		hooves.lit=true
		hooves.facing=direction(p,landed_at)
		ink("mark",hooves.pos,16.,hooves.until-now,"gold")
	if has("厉马相搏") and chief(v):
		if previous_enemy!=v.entity_id:counters["马刀"]=0
		if count("马刀",4):
			duel=v
			arm("退刀",8)
			later(3,_riposte)

func order(_cmd:String,_arg)->void:take("退刀")

func _riposte()->void:
	if not live(duel) or p.distance_to(duel.position)>78.:return
	if take("退刀"):drift(p+direction(duel.position,p)*11.)
	beam(p,duel.position,10,"steel")
	strike(duel,.6)

func tick()->void:
	if gallop:
		if holding_command and age(W)>=5 and ready("短缰猛撞"):recast(W,p)
		if u._charge_t<=0.:
			hold_slot=-1
			if has("悬崖勒马") and u._charge_dash<=advance and advance>0.:
				advance=.0
				offer(W,"悬崖勒马",ceili(u._charge_dash*30.),"折回")
			if u._charge_dash<=0.:
				gallop=false
				take("悬崖勒马")
				if hits[W].size()>=3:arm("卸鞍",80)
				if has("勒马追蹄"):arm("勒马追蹄",30)
				if short_run:slash_rays(p,u._charge_dir,.45,58.,19.,.54)
				for s in [-1.,1.]:
					var width=u._charge_dir.orthogonal()*s*44.
					if has("双骑护道"):
						var path=trail(origins[W]+width,p+width,"骑影",74,11.,"jade")
						path.placed=side.get(s)
					if side.has(s):
						var soldier=side[s]
						if infantry(soldier):approach(p+width,soldier,soldier.position.distance_to(p+width))
	if escort and live(escort.unit) and age(R)<30:
		var rider=escort.unit
		wait_at(rider,rider.position+escort.dir*6.)
		var foe=closest(rider.position,33.)
		if foe:
			strike(foe,.75)
			rider._summon_ttl=.02
			escort={}
	if now%3:return
	for z in patches("尘")+patches("骑影"):
		var across=line(z.pos,z.end,z.r)
		# 「马头分阵」安置的兵已经在终点，走出去再越线才会消耗这道骑影。
		if z.get("placed") not in across:z.erase("placed")
		for v in across:
			if z.get("placed")==v:continue
			if not infantry(v):continue
			if z.name=="尘":
				if once("尘"+str(v.entity_id),100):slow(v)
			else:
				trip(v,.7)
				remove(z)
				break
