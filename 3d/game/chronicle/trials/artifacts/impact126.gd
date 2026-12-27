extends RefCounted
## 腾跃、急停共用抛落物。跳砸现有裂地纹保留在判定点，尘土只在离地与落地时扬起。
const Move=preload("res://chronicle/trials/artifacts/general_move126.gd")
const Carving=preload("res://chronicle/effects/arts/relics.gd")
const CHIP:="trial_splinter126"
const UP:=Vector3.UP
const DUST:=Color("c69a67")
const EARTH:=Color("76533f")
const WATER:=Color("76c1cd")
const FOAM:=Color("e3fff9")
const SPLINTER:=Color("b77c3f")
const PALE:=Color("ffdeb1")
var dust
var strikes:Array[Contact]=[]

class Contact:
	var point:Vector3
	var incoming:Vector3
	var step:int
	var victim:int
	var power:float
	var seed:float
	var placed:=false
	var sweep:=false

func contact(host,victim:SagaUnit,source:String,basic:bool)->void:
	if not basic and source not in ["giant_rush","giant_return","giant_sweep","giant_line","giant_wings"]:return
	var hit:=Contact.new()
	hit.victim=victim.entity_id
	hit.step=host.expedition._step
	hit.point=Move.world(Move.Board.meters(victim.position))
	var boss=host.expedition.boss
	if source in ["giant_rush","giant_return"]:
		hit.incoming=Vector3(boss._aim.x,.0,boss._aim.y)
	else:
		var origin:=Move.world(Move.Board.meters(host.giant.position))
		hit.incoming=origin.direction_to(hit.point)
	if hit.incoming.is_zero_approx():hit.incoming=Vector3.LEFT
	hit.point.y=1.69 if victim.is_cavalry else 1.17
	hit.power=.66 if basic else 1.
	hit.sweep=source=="giant_sweep"
	hit.seed=fposmod(hit.step*.381966+hit.victim*.271,1.)
	strikes.append(hit)

func contacts(v,host,clock:float,light:bool)->void:
	for i in range(strikes.size()-1,-1,-1):
		var hit:=strikes[i]
		var t:=(clock-hit.step)/(6.9*hit.power+1.8)
		if t>=1.:
			strikes.remove_at(i)
			continue
		if not hit.placed:
			var actor=host.people.get(hit.victim)
			if is_instance_valid(actor) and actor.visible and actor.body:
				var chest:Vector3=actor.joint("Chest")
				if chest.distance_squared_to(hit.point)<1.21:hit.point=chest
			hit.point-=hit.incoming*.249
			hit.placed=true
		var flash:=1.-smoothstep(.023,.41,t)
		var tint:=Color("ffcb77")
		v.puff(hit.point,1.03*hit.power,PALE,flash*.91,0,t)
		v.glow(hit.point,.66*hit.power,tint,flash*.89,1.36)
		var side:=hit.incoming.cross(UP)
		for j in (5 if light else 8):
			var angle:=hit.seed*TAU+j*2.39996
			var k:=fposmod(hit.seed+j*.75487,1.)
			var dir:=side*cos(angle)+UP*sin(angle)*.79+hit.incoming*(.44-.94*k)
			var velocity:=dir*(.89+.74*k)*hit.power
			var chip:=hit.point+velocity*(.091+t*(1.36-.39*t))+UP*(t*(.491-.889*t))
			var trail:=velocity*(1.36-.78*t)+UP*(.491-1.778*t)
			var glow:=1.-smoothstep(.087+.16*k,.79+.21*k,t)
			v.line(chip-trail*minf(.164,t+.082),chip,.033+.021*k,tint,glow,1.54)

func prepare(v)->void:
	if v.sources.has(CHIP):return
	# 浮桥和船甲板用参差的木屑，断面呈浅木色。
	var chip:=Carving.Carver.new()
	var cut:=Carving.Enamel.new("dfac77",.1,.0,.92)
	var bark:=Carving.Enamel.new("743c23",.22,.0,.89)
	var plank:=Carving.Enamel.new("b57c4f",.35,.0,.86)
	chip.plate([Vector2(-.151,-.5),Vector2(-.046,-.287),Vector2(.036,-.417),
		Vector2(.132,-.205),Vector2(.119,.279),Vector2(.071,.5),Vector2(.029,.302),
		Vector2(-.049,.366),Vector2(-.122,.125),Vector2(-.142,-.117)],-.061,.047,.094,bark,cut,plank)
	v.sources[CHIP]=chip.finish(CHIP)

static func _spray(v,from:Vector3,drift:Vector3,size:float,t:float,height:float)->void:
	# 水舌初起时还连着水面，抛到半空才拉断成水珠。尾迹和水珠沿同一条弧线落地。
	if t<=.0 or t>=1.11:return
	if t>=1.:
		var land:=from+drift
		var run:=(t-1.)/.11
		v.ribbon(land-drift*.059,land+drift*run*.16,size*.82,WATER,.78*(1.-run),2,t)
		return
	var tip:=from+drift*t+UP*(4.*height*t*(1.-t))
	var old:=maxf(.0,t-.105)
	var tail:=from+drift*old+UP*(4.*height*old*(1.-old))
	var width:=.038+.079*size
	var lit:=smoothstep(.0,.043,t)*(1.-smoothstep(.81,1.,t))
	if size>=.32 and t<.52:
		var detach:=smoothstep(.097,.52,t)
		var ahead:=old*detach
		var toe:=from+drift*ahead+UP*(4.*height*ahead*(1.-ahead))
		var half:=(old+ahead)*.5
		var bend:=from+drift*half+UP*(4.*height*half*(1.-half))
		v.ribbon(toe,bend,size*1.04,WATER,.89*(1.-detach),2,t)
		v.ribbon(bend,tail,size*.68,FOAM,.83*(1.-detach),2,t)
	v.line(tail,tip,width,FOAM,.91*lit,.96)
	if size>.25:v.glow(tip,width*2.49,FOAM,.82*lit,.93)

static func fragment(v,from:Vector3,drift:Vector3,size:float,age:float,flight:float,
		height:float,spin:float,deck:bool,wet:bool)->void:
	if age<.0 or age>flight*1.58:return
	var t:=age/flight
	if wet:
		_spray(v,from,drift,size,t,height)
		return
	var first:=minf(1.,t)
	var bounce:=clampf((t-1.)/.346,.0,1.)
	var slide:=clampf((t-1.346)/.234,.0,1.)
	var rise:=4.*height*(first*(1.-first)+.12*bounce*(1.-bounce))
	var p:=from+drift*(first*.811+bounce*.148+.041*(1.-pow(1.-slide,2.)))
	p.y+=rise
	var amount:=1.-smoothstep(1.1,1.58,t)
	var axis:=drift.normalized()
	var tumble:=spin+first*(5.98+.31*spin)-bounce*1.86+slide*.29
	var form:=Basis(axis,spin+first*3.47)*Basis(axis.cross(UP),tumble)
	var length:=Vector3(1.,1.,1.31) if deck else Vector3(1.,.89,1.)
	var level:=lerpf(.0,1.,slide)
	form=form.slerp(Basis(UP,spin),level)
	v.prop(CHIP if deck else "chunk",p+UP*size*.133,form*Basis.from_scale(length*size),
		SPLINTER if deck else EARTH.lerp(DUST,.46+.36*sin(spin)),amount)

func _push(v,cast:Move,sec:float,light:bool)->void:
	if sec<.0 or sec>.57:return
	var t:=sec/.57
	var weight:=1.-smoothstep(.099,1.,t)
	var tint:=WATER if cast.origin_wet else DUST
	for sign_x:float in [-1.,1.]:
		var foot:=cast.origin+cast.side*sign_x*.47+UP*.117
		var out:=cast.side*sign_x*.57-cast.dir
		var run:=foot+out*(.337+1.38*t*(2.-t))
		v.ribbon(foot,run,.61,tint,.79*weight,2 if cast.origin_wet else 1,t)
		var sky:=run+UP*(.21+t*.44)
		if not cast.origin_wet:
			dust.cloud(sky,Vector3(1.,.89,1.)*(1.06+t*1.73),tint,.71*weight,t+cast.seed+sign_x)
			dust.shade(run,cast.dir,2.93,1.64,.42*weight,1.)
		if not light or cast.origin_wet:
			for i in (2 if light else 4):
				var lane:=out.rotated(UP,i*.32-.47)
				fragment(v,foot,lane*(1.+.32*i),.36-.041*i,sec,.29+.029*i,.215+.074*i,
					float(i)*1.57,cast.deck,cast.origin_wet)

func _slam(v,cast:Move,age:float,light:bool)->void:
	if age<.0 or age>1.01:return
	var center:=cast.target+UP*.068
	var tint:=WATER if cast.wet else DUST
	var burst:=1.-smoothstep(.011,.159,age)
	var life:=1.-smoothstep(.095,.572,age)
	var rise:=1.-pow(1.-clampf(age/.371,.0,1.),3.)
	var count:=11 if light else 17
	var push:=(cast.target-cast.origin).normalized()
	if not cast.wet:dust.shade(center,push,4.96,3.77,.57*(1.-smoothstep(.23,.92,age)),1.)
	if burst>.0:v.glow(center+UP*.47,2.11,PALE,burst*.66,1.46)
	for i in count:
		var rot:=cast.seed*TAU+i*2.399963
		var edge:=Vector3(cos(rot),.0,sin(rot))
		var drift:=(edge+push*.17).normalized()
		var k:=fposmod(float(i)*.38197+cast.seed,1.)
		var lift:=fposmod(float(i)*.754879+cast.seed,1.)
		var p:=center+drift*(.5+.595*k)
		var reach:=cast.radius*(.43+.33*lift)
		var at:=p+drift*(rise*reach)
		if life>.0:
			var crown:=at+UP*(.174+(.226+.51*k)*rise)
			if cast.wet:
				if i%3==0:
					var mist:=p+drift*(.16+.63*rise)+UP*(.086+.164*k)
					dust.cloud(mist,Vector3(1.41,.79,1.41),WATER,.29*life,k+age*1.62)
			elif i%2==0:
				var tone:=DUST.lerp(EARTH,lift*.57)
				var spread:=Vector3(1.,.74+.45*k,1.)*(1.29+rise*(.91+.49*lift))
				dust.cloud(crown,spread,tone,.79*life,k*3.41+age*1.63)
				v.ribbon(p.lerp(at,rise*.68),crown,.57+.36*k,tint,.63*life,1,k+age)
			if burst>.0 and i%3!=1:
				var tooth:=p+drift*(.26+1.37*rise)+UP*((.35+1.06*k)*(.29+rise))
				v.line(p.lerp(tooth,.43),tooth,.041+.035*k,FOAM if cast.wet else PALE,burst,1.13)
		fragment(v,p,drift*reach,.39+.35*k,age,.39+.226*lift,.56+1.31*lift,rot,cast.deck,cast.wet)
		if not light:
			var chip:=drift.rotated(UP,.18-.54*lift)
			fragment(v,p,chip*(reach*.81),.14+.11*lift,age-.016,.319+.15*k,.29+.66*k,rot+3.76,cast.deck,cast.wet)

func leap(v,cast:Move,actor,age:float,light:bool)->void:
	var sec:=age+Move.FLIGHT_STEPS/30.
	if sec<-.357:return
	if sec<.0:
		var load_amount:=smoothstep(-.357,.0,sec)
		for s:float in [-1.,1.]:
			var toe:=cast.origin+cast.side*s*.56+UP*.126
			var tint:=WATER if cast.origin_wet else DUST
			dust.cloud(toe-cast.dir*.3,Vector3(1.,.617,1.)*(.51+.86*load_amount),tint,.49*load_amount,load_amount+s)
		return
	_push(v,cast,sec,light)
	if age>=.0:
		_slam(v,cast,age,light)
		return
	if not is_instance_valid(actor) or not actor.visible:return
	var speed:=smoothstep(.023,.17,sec)*(1.-smoothstep(-.046,.0,age))
	dust.shade(actor.global_position,cast.dir,3.56,2.29,.56-.041*actor.global_position.y)
	for s:float in [-1.,1.]:
		var heel:Vector3=actor.joint("Foot.L" if s>0. else "Foot.R")
		var t:=sec*30./Move.FLIGHT_STEPS
		var length:=minf(1.,cast.reach/7.)
		var trail:=minf(t,.154)
		var wind:=(cast.origin-cast.target)*trail+UP*(Move.height(t-trail)-Move.height(t))
		var rear:=heel+wind*length+cast.side*s*.247-UP*.108
		var tone:=WATER if cast.origin_wet else DUST
		v.ribbon(rear,heel,.421,tone,.67*speed,2 if cast.origin_wet else 1,t)
		if not light:
			dust.cloud(rear,Vector3.ONE*.714,tone,(.21 if cast.origin_wet else .37)*speed,t+cast.seed+s)
