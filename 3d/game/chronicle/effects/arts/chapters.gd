extends RefCounted
## 快活林。关卡在本局技能表中替换武松的四个槽位。只按结算给出的滑步与破招记录
## 补上受力，错过破绽或隔空出招时只保留自身拳脚动作。蒋门神另走剧情事件。

const KINDS := {
	"mengzhou_punch": "smite",
	"mengzhou_step": "haste",
	"mengzhou_kick": "smite",
	"mengzhou_breath": "rally",
}
const BOOK := {
	"mengzhou_punch": [.61, "拧腕收紧缠手布，拳风在胸前压扁向两肩翻开，破招时下沉至腰肋，带起汗珠"],
	"mengzhou_step": [.92, "脚跟旋碾蓄势，滑步沿实际落点牵出交错玉色风痕与翻叶"],
	"mengzhou_kick": [.79, "金弧随靴尖掠过胸口，玉环步接鸳鸯脚时青弧沿右脚下压至腹部"],
	"mengzhou_breath": [1.43, "双掌引气归腹，吐出短雾，衣襟两侧的青气捎起尘丝，转为酒金色收至拳面"],
}
const BOSS := {
	"mengzhou_heavy": [.82, "沉肩重拳砸在预警落点，石面沿错缝翘起回落，碎岩翻滚后弹落"],
	"mengzhou_menshen_rush": [.85, "俯身直冲时肩风向后剥开，沿实际冲程犁出两道翻土痕迹"],
}

const Y := Vector3.UP
const WRAP := Color("ba5734")
const HONEY := Color("ffbe6a")
const IVORY := Color("ffe6bc")
const SALT := Color("e6f7ec")
const JADE := Color("6aceb0")
const PALE := Color("c3f2cf")
const SOLE := Color("32d9b2")
const INSTEP := Color("ffae38")
const DUST := Color("c69c72")
const EARTH := Color("805238")
const CLAY := Color("ae6943")
const SLIT := Color("53302b")
const OCHRE := Color("ec8447")


func draw(v,e,u:float)->void:
	match e.id:
		"mengzhou_punch": _punch(v,e,u)
		"mengzhou_step": _step(v,e,u)
		"mengzhou_kick": _kick(v,e,u)
		"mengzhou_breath": _breath(v,e,u)


func boss(v,e,u:float)->void:
	if e.phase!="release":
		return
	match e.id:
		"mengzhou_heavy": _heavy(v,e,u)
		"mengzhou_menshen_rush": _rush(v,e,u)


## 首帧从实际拳面、靴尖与支撑脚落笔。锁在这一招内，下一招起手或收腿
## 都不能把已经打出的汗珠、火星和尘痕带回去；图鉴仍可单独展示分镜。
func _pose(v,e)->Dictionary:
	if e.studio or not is_instance_valid(e.actor):return {}
	if e.phase=="release" and e.link.has("mengzhou"):return e.link.mengzhou
	if not is_instance_valid(v.art) or not is_instance_valid(v.art.stage):return {}
	var model=v.art.stage.people.get(e.actor.entity_id)
	if not is_instance_valid(model) or not model.visible or not model._duel:return {}
	var duel=model._duel
	var smash:bool=e.id=="mengzhou_heavy"
	var id:String="heavy" if smash else e.id
	if e.phase=="release":
		var locked:Dictionary=duel.impact
		if locked.get("id","")!=id or (not smash and locked.serial!=e.serial):return {}
		if absf(locked.time-e.elapsed_from)>.18:return {}
		e.link["mengzhou"]=locked
		return locked
	if duel.action!=id or duel.serial!=e.serial:return {}
	if duel.point==Vector3.ZERO:return {}
	var frame:={"tip":duel.point,"sole":duel.planted,"wrist":model.joint("Hand.R"),"path":duel.toe_path,
			"dir":Vector3(sin(model.heading),0,cos(model.heading)),"touch":duel.contact}
	return frame


func _ease(t:float)->float:
	var a:=1.-clampf(t,0.,1.)
	return 1.-a*a*a


func _wrist(v,hand:Vector3,d:Vector3,s:Vector3,twist:float,alpha:float)->void:
	if alpha<.005:
		return
	var last:=hand
	for j in 8:
		var t:=j/7.
		var a:=t*7.89+twist*3.72
		var r:=.116+.071*(1.-twist)+.031*t
		var p:=hand+d*lerpf(-.324,.027,t)+(s*cos(a)+Y*sin(a))*r
		if j>0:
			v.ribbon(last,p,.083-.026*t,WRAP.lerp(IVORY,t*.79),alpha,6,twist)
		last=p


func _sweat(v,point:Vector3,d:Vector3,s:Vector3,t:float,salt:float,count:int)->void:
	# 以受力面为起点，速度分量分别取自拳势和切向。尾迹沿重力修正后的速度回拉。
	for j in count:
		var k:=fposmod(salt+j*.618034,1.)
		var age:float=t*(.38+.106*k)
		var speed:Vector3=d*(1.24+2.6*k)+s*(3.9*cos(6.9*k+.34))+Y*(.94+2.18*sin(4.7*k))
		var p:=point+speed*age-Y*(4.9*age*age)
		var a:float=(1.-smoothstep(.32+.17*k,.85+.14*k,t))*(.29+.71*smoothstep(.0,.082,t))
		if a<=.0 or p.y<point.y-.72:
			continue
		var tail:=p-(speed-Y*(9.8*age))*(.036-.022*t)
		v.ribbon(tail,p,.049+.047*k,SALT,.81*a,2,t)
		v.glow(p,.052+.059*k,IVORY,a,.92)


# 释放时拳面/靴尖已被 _pose 锁定，只让衣纹以受力点为中心向外抽紧，
# 随后沿布纹松回。脱出的两根线屑单独下坠，不随收招或下一指令移走。
func _crease(v,point:Vector3,d:Vector3,side:Vector3,u:float,broken:bool,kick:bool)->void:
	var span:=.46 if broken else .31
	if u>=span:return
	var t:=clampf(u/span,.0,1.)
	var pull:=_ease(t*2.7)
	var relax:=smoothstep(.21,.94,t)
	var ripple:=sin(14.4*t)*exp(-4.3*t)
	var crease:=.18+.22*pull-.12*relax
	var strength:=1.-smoothstep(.23,1.,t)
	for k:float in [-1.,1.]:
		var out:=side*k
		var fold:Vector3=out*(.31 if kick else .61)+Y*(.71 if kick else k*.37)
		var hem:=point+fold*crease-d*(.048+.077*pull)
		var bend:=hem+out*(.11+.09*pull)+Y*(.086*ripple-.069*relax)
		var tip:=point+fold*(crease+.27)+out*.14-d*.049
		v.ribbon(hem,bend,.073,EARTH,.83*strength,6,t)
		v.line(bend,tip,.035,IVORY,.67*strength,.9)
		if broken:
			var speed:=out*(.71+.14*k)-d*.27+Y*(.69 if kick else .43)
			var lint:=point+speed*t-Y*(.96*t*t)
			var thread:=lint-(speed-Y*1.92*t)*.073
			v.line(thread,lint,.027,DUST,strength,1.02)


func _fighter(v,e):
	if e.studio or not is_instance_valid(e.actor):return null
	if not "art" in v or not is_instance_valid(v.art) or not "stage" in v.art:return null
	var stage=v.art.stage
	if not is_instance_valid(stage) or not "people" in stage:return null
	var model=stage.people.get(e.actor.entity_id)
	if not is_instance_valid(model) or model.u!=e.actor or not model.visible:return null
	if not model.body or not is_instance_valid(model.body.rig):return null
	return model


func _punch(v,e,u:float)->void:
	var pose:=_pose(v,e)
	var d:Vector3=pose.get("dir",e.dir)
	var s:=Vector3(-d.z,0,d.x)
	var hand:Vector3=pose.get("wrist",e.hand)
	if e.phase=="cast":
		var grip:=smoothstep(.0,.91,u)
		_wrist(v,hand,d,s,grip,.88*grip)
		var heel:Vector3=v.ground(e.pos-d*.27-s*.19,.067)
		if not pose.is_empty():heel=v.ground(pose.sole-d*.31+s*.34,.067)
		v.puff(heel-d*.19,.57,DUST,.38*sin(PI*u),1,u)
		v.ribbon(heel-d*(.49-.23*u),heel,.15,DUST,grip*.55,1,u)
		var turn:=s*cos(grip*1.28)+Y*sin(grip*1.28)
		for sign_x:float in [-1.,1.]:
			var twist:=turn*sign_x
			var edge:=hand+twist*(.34-.19*grip)-d*.126
			var hem:=hand-d*(.57-.17*grip)+(twist*.22-Y*.13)*(.98-.41*grip)
			v.ribbon(hem,edge,.18,WRAP,grip*.73,6,u)
			v.ribbon(edge,hand+d*.093+twist*.077,.105,IVORY,grip*.66,6,u)
		v.glow(hand,.16+grip*.21,HONEY,grip*.73,.83)
		return
	if e.phase!="release":
		return
	var hit:bool=pose.get("touch",e.trigger in ["duel_hit","counter","signature"])
	var broken:bool=e.trigger in ["counter","signature"]
	var fade:=1.-smoothstep(.11,.58 if hit else .39,u)
	_wrist(v,hand,d,s,1.,.88*fade)
	var root:Vector3=v.ground(e.origin-s*.21-d*.24,.054)
	if not pose.is_empty():root=v.ground(pose.sole-d*.33+s*.32,.054)
	v.puff(root-d*(.11+.43*_ease(u)),.36+.54*u,DUST,.42*(1.-u),1,u)
	if not hit:
		# 落空时短风随手腕收回，不向远处接线。
		var air:=_ease(u*5.6)*(1.-smoothstep(.18,.42,u))
		var fist:=hand+d*(.122+.51*air)
		for sign_x:float in [-1.,1.]:
			var fringe:=s*sign_x*(.11+.07*air)
			v.ribbon(hand-d*.091+fringe,fist+fringe*.52,.13,IVORY,.62*fade,4,u)
		v.glow(hand+d*.092,.207,HONEY,.7*fade,.88)
		return
	# 接触由剧情当帧给出。将受力放在近侧衣面，避免发光点陷进胸腔。
	var bound:Vector3=pose.get("tip",e.target-d*.27+Y*(1.065 if broken else 1.245))
	var span:=hand.distance_to(bound)
	var axis:=hand.direction_to(bound) if span>.05 else d
	var recoil:=smoothstep(.045,.36 if broken else .49,u)
	var press:=1.-smoothstep(.105 if broken else .076,.51 if broken else .418,u)
	var ink:=OCHRE if broken else HONEY
	var flare:=_ease(u*(5.9 if broken else 4.15))
	# 近身时两股风在拳面衔接。远端命中时风只裹住前臂，受力仍钉在胸肋。
	var reach:=minf(.54*span,(.98 if broken else .81)*(1.-.72*recoil))
	var knuckle:=hand+axis*reach
	var squash:=minf(.51*span,(1.04 if broken else .89)*(.99-.83*flare))
	var rim:=bound-axis*squash
	v.ribbon(hand-axis*.23,knuckle,.292,ink,.78*fade,4,u)
	v.puff(rim.lerp(bound,.72),.41+.39*flare,IVORY,.66*press,1,u)
	for k:float in [-1.,1.]:
		var grad:=(s*(.52+.36*recoil)+Y*(.85-.39*recoil))*k
		var wrist:=hand+grad*.163-axis*.18
		var ridge:=hand.lerp(knuckle,.46)+grad*(.187-.084*recoil)
		v.ribbon(wrist,ridge,.159,WRAP,.84*fade,6,u)
		v.ribbon(ridge,knuckle+grad*.047,.105,IVORY,.81*fade,6,u)
		# 入射方向的厚度迅速收短，向两肩翻卷的边沿变宽。沉拳破招时沿肋下反挑。
		var lip:=rim+s*k*(.129+.214*flare)+Y*(k*.083-.096 if broken else k*.086)
		var rib:=bound+s*k*(.214+.324*flare)+d*.123+Y*(.035 if broken else .092+k*.087)
		var roll:=rib+d*(.114+(.459 if broken else .293)*flare)-s*k*.089+Y*(.426 if broken else .174)*flare
		v.ribbon(bound,lip,.163,ink,.88*press,4,u)
		v.ribbon(lip,rib,.26 if broken else .225,IVORY,.93*press,4,u)
		v.ribbon(rib,roll,.154,ink,.81*press,4,u)
		if broken:
			var chip:=bound+(Y*k*.543-d*.162)*flare
			v.ribbon(bound.lerp(chip,.23),chip,.162,HONEY,.82*press,4,u)
	_crease(v,bound,d,s,u,broken,false)
	v.puff(bound,.62+.31*flare,ink,press*.69,0,u)
	v.glow(bound,.64 if broken else .47,ink,press,1.39)
	v.glow(bound-d*.047,.196,IVORY,press,1.41)
	_sweat(v,bound,d+Y*(.31 if broken else .03),s,u,e.seed,7 if broken else 4)


func _heel(v,p:Vector3,d:Vector3,s:Vector3,turn:float,alpha:float,tint:Color)->void:
	# 一条鞋跟碾出的扇形短痕，两道鞋底纹在泥面上前宽后窄。
	var prev:=p
	for j in 5:
		var a:float=-1.37+.432*j+.71*turn
		var point:=p+(d*cos(a)+s*sin(a))*(.266+.041*turn)
		if j>0:
			v.ribbon(prev,point,.123,tint,alpha,4,turn)
		prev=point
	v.line(p-d*.186-s*.057,p+d*.082-s*.077,.019,tint,.66*alpha,.38)
	v.line(p-d*.116+s*.045,p+d*.172+s*.093,.028,tint,.82*alpha,.49)


func _step(v,e,u:float)->void:
	var d:Vector3=e.dir
	var s:Vector3=e.side
	if e.phase=="cast":
		var coil:=smoothstep(.0,.94,u)
		var model=_fighter(v,e)
		for k:float in [-1.,1.]:
			var ankle:Vector3=model.joint("Foot.R" if k>0. else "Foot.L") if model else e.pos+(s*.161+d*.09)*k
			var foot:Vector3=v.ground(ankle,.054)
			_heel(v,foot,d*k,s*k,coil,.87*coil,JADE if k>0. else DUST)
			v.puff(foot-d*k*.136,.32+.31*u,DUST,.37*coil,1,u)
		return
	if e.phase!="release":
		return
	var from:Vector3=e.origin
	var to:Vector3=e.target
	var distance:=from.distance_to(to)
	var moved:bool=e.trigger=="footwork" and distance>.06
	var fade:=1.-smoothstep(.12,.94,u)
	var settle:Vector3=to if moved else from
	if moved:
		# 只连实际移过的那一段。交错的两缕风痕绕同一段步幅起落，起脚处的土留下。
		var depth:=minf(.382,distance*.151)
		var slip:=smoothstep(.0,.226,u*.92)
		var tail:=smoothstep(.173,.883,u)*.712
		# 刹停先落前掌再碾鞋跟，滑痕的长短受本次实际步距限制。
		var brake:=minf(.61,distance*.32)
		var planted:=to+Y*.052
		var dragged:=planted-d*brake
		var step:=smoothstep(.154,.271,u)
		v.ribbon(dragged,dragged.lerp(planted,step),.136,EARTH,fade,1,u)
		if u>=.154 and u<.574:
			var scrape:=(u-.154)/.42
			var grit:Vector3=v.ground(planted+s*(.17+.29*_ease(scrape))+d*(brake*.47*scrape),.043)
			v.item("chunk",grit+Y*(.84*scrape*(1.-scrape)),s+Y*(.91-1.82*scrape),.126,EARTH,1.-scrape*scrape,7.1*scrape)
		for k:float in [-1.,1.]:
			var prev:=from+Y*.11
			for j in 7:
				var t:=lerpf(tail,slip,j/6.)
				var x:=depth*sin(TAU*t)*k
				var h:=.11+sin(PI*t)*(.216+.153*k)
				var p:=from.lerp(to,t)+s*x+Y*h
				if j>0:
					v.ribbon(prev,p,.157+.083*absf(x),PALE if k>0. else JADE,(.57+.22*slip)*fade,4,u)
				prev=p
			var tip:=from.lerp(to,slip)+s*(depth*sin(TAU*slip)*k)+Y*(.11+sin(PI*slip)*(.216+.153*k))
			v.glow(tip,.208,PALE,.74*(1.-smoothstep(.111,.34,u)),.71)
		v.puff(from-d*.138+Y*.124,.54+.7*u,DUST,.52*fade,1,u)
		v.ribbon(from+Y*.093,from-d*.72+Y*.176,.32,EARTH,.61*fade,1,u)
		for j in 3:
			var k:float=1. if j%2==0 else -1.
			var a:=_grain(j,e.seed)
			var t:=u*(.74+.22*a)
			var leaf:=from.lerp(to,.12+.24*j)+s*(k*(.12+.62*t))+d*(t*.59)+Y*(.11+2.07*t*(1.-t))
			v.item("leaf",leaf,d*cos(7.*t+a)+s*sin(7.*t+a)+Y*(.65-t),.29+.17*a,JADE,fade,t*8.4+a)
	_heel(v,settle+Y*.057,d,s,_ease(u*2.5),.85*fade*(smoothstep(.143,.236,u) if moved else 1.),JADE)
	for k:float in [-1.,1.]:
		var foot:Vector3=e.pos+s*(k*.153)+Y*.142
		var gust:=foot-d*(.32+.236*sin(u*PI))+Y*(.13+.22*u)
		v.ribbon(foot,gust,.19,PALE,fade*.64,4,u)
		v.puff(foot-d*.157,.406+.386*u,DUST,.32*fade,1,u)


func _grain(i:int,salt:float)->float:
	return fposmod(salt+.618034*(i+1),1.)


func _sweep(v,start:Vector3,bend:Vector3,turn:Vector3,end:Vector3,tail:float,head:float,tint:Color,w:float,opacity:float,phase:float)->void:
	if opacity<.006:
		return
	var last:=start
	for j in 9:
		var k:=lerpf(tail,head,j/8.)
		var toe:=start.bezier_interpolate(bend,turn,end,k)
		if j>0:
			var crest:=sin(PI*(j-.48)/8.)
			var size:=w*(.24+.84*crest)
			v.ribbon(last,toe,size,tint,.87*opacity,4,phase)
			# 只让迎风的鞋缘亮起，弧根和弧梢都收尖。
			if j>=3 and j<=7:
				v.ribbon(last,toe,size*.39,tint,opacity*(.46+.48*crest),6,phase)
		last=toe


# 从脚尖刚刚扫过的真实位置提取等距采样。八段的预算与原金弧一致，
# 收腿时消退，不能把残影拉回人身上，也不把支撑脚到靴尖画成一根直杆。
func _boot_stroke(v,pose:Dictionary,side:Vector3,fade:float,width:float,phase:float,release:bool,falling:=false)->bool:
	var path:PackedVector3Array=pose.get("path",PackedVector3Array())
	if path.size()<2:return false
	if fade<=.003:return true
	var length:=.0
	var arc:=PackedFloat32Array([.0])
	for j in range(1,path.size()):
		length+=path[j].distance_to(path[j-1])
		arc.append(length)
	if length<.073:return true
	var show:=smoothstep(.067,.48,length)
	var start:=lerpf(.244,.855,1.-fade) if release else .23
	if falling:
		start=lerpf(.011,.703,1.-fade)
		show=smoothstep(.04,.265,length)
	var edge:=0
	var old:=path[0]
	for i in 9:
		var t:=i/8.
		var along:=lerpf(start,1.,t)*length
		while edge+2<path.size() and along>arc[edge+1]:edge+=1
		var part:=clampf((along-arc[edge])/maxf(.0001,arc[edge+1]-arc[edge]),.0,1.)
		var p:=path[edge].lerp(path[edge+1],part)
		var crest:=sin(PI*t)
		p+=side*crest*(.036 if release else .018)
		if i>0:
			var taper:=.21+.79*sin(PI*(t-.0625))
			var tone:=HONEY.lerp(INSTEP,.2+.8*t)
			if falling:tone=JADE.lerp(SOLE,.21+.62*t)
			var alpha:=fade*show*(.38+.54*t)
			v.ribbon(old,p,width*taper,tone,alpha,4,phase)
			if i>=3 and i<=7:v.ribbon(old,p,width*taper*.28,IVORY,.71*alpha,6,phase)
		old=p
	return true


func _kick(v,e,u:float)->void:
	var pose:=_pose(v,e)
	var d:Vector3=pose.get("dir",e.dir)
	var s:=Vector3(-d.z,0,d.x)
	if e.phase=="cast":
		var load_up:=smoothstep(.07,.95,u)
		var heel:Vector3=v.ground(e.pos+s*.193+d*.068,.07)
		if not pose.is_empty():heel=v.ground(pose.sole,.07)
		_heel(v,heel,d,s,load_up,load_up*.89,DUST)
		var toe:Vector3=e.pos-d*(.395+.141*load_up)-s*(.224+.23*load_up)+Y*(.117+.436*load_up)
		if not pose.is_empty():toe=pose.tip
		if pose.is_empty():
			v.ribbon(heel-d*.295,toe,.258,DUST,load_up*.67,1,u)
		else:
			_boot_stroke(v,pose,s,load_up*.72,.167,u,false)
		v.ribbon(toe,toe+s*.116+Y*.154,.084,INSTEP,load_up*.72,6,u)
		v.puff(heel-s*.29,.77,DUST,.44*load_up,1,u)
		v.glow(heel,.258,SOLE,.74*load_up,.79)
		return
	if e.phase!="release":
		return
	var hit:bool=pose.get("touch",e.trigger in ["duel_hit","counter","signature"])
	var linked:bool=e.trigger=="signature"
	var broken:bool=e.trigger=="counter" or linked
	var pivot:Vector3=e.origin+s*.193+d*.068+Y*.07
	var rise:Vector3=e.origin-d*.536-s*.454+Y*.553
	if not pose.is_empty():
		pivot=v.ground(pose.sole,.07)
		rise=pivot-d*.23+s*.31+Y*.518
	var scuff:=_ease(u*4.2)
	var plant:=1.-smoothstep(.02,.4,u)
	# 借力点以左脚为轴，空踢也有鞋跟拧土，只有实中才会出现衣纹。
	_heel(v,pivot,d,-s,scuff,.68*plant,DUST)
	v.ribbon(pivot,pivot-s*(.23+.57*scuff)+Y*.143,.334,DUST,.57*plant,1,u)
	v.puff(pivot-d*(.153+.38*u),.51+.63*u,DUST,.42*(1.-u),1,u)
	if not hit:
		# 隔空出脚只扫过身前一腿的距离，两缕风都随收腿散掉。
		var cut:=_ease(u*4.62)
		var back:=smoothstep(.07,.44,u)
		var high_air:=pivot+d*1.04+s*.14+Y*1.16
		if not pose.is_empty():high_air=pose.tip
		var low_air:=pivot+d*.83-s*.27+Y*.46
		if not _boot_stroke(v,pose,s,.72*(1.-back),.213,u,true):
			_sweep(v,rise,rise+d*.55-s*.61+Y*.62,high_air-s*.59+Y*.33,high_air,.67*back,cut,INSTEP,.255,.69*(1.-back),u)
		_sweep(v,pivot,pivot+s*.72,low_air+s*.84,low_air,.49*back,_ease(u*3.18),SOLE,.177,.49*(1.-back),u)
		return
	# 两处都取本次命中的近侧表面。只错开腿风的收势与消散，不补第二次结算。
	var high:Vector3=pose.get("tip",e.target-d*.219-s*.054+Y*1.689)
	var low:Vector3=e.target-d*.255+s*.068+Y*.884
	if not pose.is_empty():low=high-Y*.646+s*.114-d*.038
	var second:Dictionary=pose.get("second",{})
	var timed:=linked and not second.is_empty()
	var placed:=timed and second.has("tip")
	if timed:low=second.tip if placed else second.goal
	# 只给真正完成下压的腿补第二处受力。收脚和加点都不延迟。
	var under:=u
	if timed:
		if placed and not second.has("shown"):second["shown"]=u
		under=maxf(.0,u-float(second.get("shown",u)))*1.34
	var reach:=clampf(high.distance_to(pivot)*.276,.52,1.32)
	var cross_step:=reach*(1.26 if linked else 1.)
	var lift:=rise.lerp(high,.29)-s*cross_step+Y*.72
	var fold:=rise.lerp(high,.71)-s*(reach*.62)+Y*.562
	var skim:=pivot.lerp(low,.36)+s*cross_step-Y*.14
	var hook:=pivot.lerp(low,.83)+s*(reach*.92)-Y*(.19 if linked else .25)
	var fast:=smoothstep(.038,.49 if broken else .63,u)
	var follow:=smoothstep(.062 if linked else .034,.524 if linked else .513,under)
	var high_fade:=1.-fast
	if timed:high_fade*=1.-smoothstep(.09,.258,u)
	var low_fade:=(1.-follow)*(.49+.51*smoothstep(.0,.134,u) if linked else .86)
	if timed:
		if not placed:low_fade*=.83*(1.-smoothstep(.201,.305,u))
		else:low_fade*=1.-smoothstep(.073,.284,under)
	if not _boot_stroke(v,pose,s,high_fade,.329 if broken else .244,u,true):
		_sweep(v,rise,lift,fold,high,.78*fast,1.,INSTEP,.41 if broken else .327,high_fade,u)
	if not pose.is_empty() and not linked:
		# 普通鸳鸯脚的青色余风只从鞋跟卷起，不再给腹部虚构第二个击中点。
		low_fade*=.81
		low=pivot+d*.12-s*.35+Y*.125
		skim=pivot+d*.665+s*.348+Y*.031
		hook=pivot+d*.638-s*.562+Y*.083
	var blade:=JADE.lerp(SOLE,.22) if timed else SOLE
	if timed:
		# 只留确实扫过的短弧，不能把另一只脚到命中点连成发光斜线。
		_boot_stroke(v,second,-s,low_fade,.179,under,placed,true)
	else:
		_sweep(v,pivot,skim,hook,low,.81*follow,1.,blade,.193 if linked else .157,low_fade,u)
	var snap:=1.-smoothstep(.075,.38 if broken else .34,u)
	if timed:snap*=1.-smoothstep(.079,.229,u)
	var scoop:=low_fade*(1.-smoothstep(.16 if linked else .05,.48 if linked else .34,under))
	if timed and not placed:scoop=.0
	_crease(v,high,d,s,u*1.32 if timed else u,broken,true)
	v.puff(high,.64 if broken else .51,INSTEP,snap*.86,0,u)
	v.glow(high,.55 if broken else .39,INSTEP,snap,1.32)
	v.glow(low,.492 if linked else .253,blade,scoop,1.09)
	var deflect:=_ease(u*4.16)
	var chin:=high+d*.142+s*(.14+.21*deflect)+Y*.046
	var hip:=low+d*.12-s*(.12+.22*deflect)-Y*.068
	v.ribbon(high,chin,.225,INSTEP,.83*snap,4,u)
	v.ribbon(chin,chin+d*(.17+.35*deflect)+Y*(.22*deflect),.17,HONEY,.72*snap,4,u)
	if linked or pose.is_empty():
		v.ribbon(low,hip,.211,SOLE,.88*scoop,4,u)
		v.ribbon(hip,hip+d*.326-s*(.17*deflect)+Y*(.28*deflect),.148,PALE,.74*scoop,4,u)
	_sweat(v,high,d+Y*.27,s,u,e.seed,4 if broken else 3)
	if linked:
		if timed and not placed:return
		# 旋身余劲由鞋底拧上小腹，青色余风托起汗珠，金弧已经收腿。
		var coil:=_ease(under*2.9)
		var check:=low-d*.13+s*(.23+.19*coil)
		v.ribbon(check-Y*.33,check,.246,SOLE,.91*scoop,4,u)
		v.ribbon(check,low+Y*(.141+.26*coil),.18,PALE,.79*scoop,4,u)
		_sweat(v,low,d+Y*.47,-s,under,1.-e.seed,4)
	elif broken:
		var snap_off:=high-d*.129+Y*.035
		v.ribbon(snap_off,snap_off-s*(.19+.51*deflect)-Y*.194,.286,HONEY,.91*snap,4,u)
		_sweat(v,high-Y*.042,d-Y*.14,-s,u,1.-e.seed,2)


func _breath(v,e,u:float)->void:
	var d:Vector3=e.dir
	var s:Vector3=e.side
	var belly:Vector3=e.pos+d*.167+Y*.943
	var chest:Vector3=e.pos+d*.128+Y*1.293
	var lips:Vector3=e.pos+d*.181+Y*1.612
	# 醉步中头颈会前探，按本帧骨骼取吐息和丹田，躯干侧倾时不再从颈后冒雾。
	var model=_fighter(v,e)
	if model:
		d=Vector3(sin(model.heading),.0,cos(model.heading))
		s=d.cross(Y)
		var torso:Vector3=model.joint("Chest")
		belly=model.joint("Hips").lerp(torso,.26)+d*.21
		chest=torso.lerp(model.joint("Neck"),.37)+d*.15
		lips=model.joint("Head")+d*.159+Y*.041
	if e.phase=="cast":
		var inhale:=smoothstep(0.,.93,u)
		for k:float in [-1.,1.]:
			var hand:Vector3=e.hand if k<.0 else e.left
			var p:=hand
			for j in range(1,5):
				var t:=j*.25
				var joint:=hand.lerp(belly,t)+s*k*(.19*sin(PI*t))+Y*(.153*sin(PI*t))
				v.ribbon(p,joint,.091+.083*t,PALE,inhale*.69,6,u)
				p=joint
			v.glow(hand.lerp(belly,inhale),.151+.127*inhale,JADE,.93*inhale,.68)
		v.glow(belly,.41+.269*inhale,PALE,.73*inhale,.89)
		v.puff(chest,.77,JADE,.39*sin(PI*u),4,u)
		return
	if e.phase!="release":
		return
	# 稳住已有酒势。吐出的薄雾提前散开，拳力由腹部向双手推进，沿腕口停留。
	# 一吸一吐按脚、腹、臂分层。脚下尘丝只沿衣襟两侧提起，不铺伤害圈。
	for k:float in [-1.,1.]:
		var lag:=.043 if k<.0 else .0
		var stroke:=smoothstep(.016+lag,.56+lag,u)
		var thin:=smoothstep(.199+lag,.85+lag,u)
		var silk:=smoothstep(lag,.15+lag,u)*(1.-smoothstep(.486,.865,u))
		if silk<.005:continue
		var hand:Vector3=e.hand if k<.0 else e.left
		var sole:Vector3=e.pos+s*k*.237-d*.117+Y*.157
		if model:sole=model.joint("Foot.R" if k<.0 else "Foot.L")+Y*.061
		var flank:Vector3=e.pos+s*k*(1.18-.153*stroke)+d*(.18+k*.124)+Y*.45
		var ribs:Vector3=chest+s*k*(.924+.085*k)-d*.285+Y*(.31+.115*k)
		var peak:Vector3=hand+d*.086+s*k*.142+Y*.039
		var prev:=sole.bezier_interpolate(flank,ribs,peak,thin)
		for j in range(1,9):
			var t:=j*.125
			var travel:=lerpf(thin,stroke,t)
			var p:=sole.bezier_interpolate(flank,ribs,peak,travel)
			var mass:=sin(PI*(t-.061))
			var hue:=JADE.lerp(HONEY,smoothstep(.255,.78,travel))
			v.ribbon(prev,p,.045+.19*mass,hue,.79*silk,4,u+.069*k)
			if j>=5:v.ribbon(prev,p,.067*mass,IVORY,.66*silk,6,u)
			prev=p
		var settle:=smoothstep(.0,.206,u)
		var dust:Vector3=sole+s*k*.413*settle+Y*.114*stroke
		v.puff(dust,.383+.375*settle,DUST,.45*silk*(1.-thin),1,u)
		v.glow(prev,.29,HONEY,.78*silk,.82)
		for j in 3:
			var bead:=clampf(stroke-.079*j,.0,1.)
			var pearl:=sole.bezier_interpolate(flank,ribs,peak,bead)+s*k*(.128+.031*j)*sin(PI*bead)+Y*(.11*j-.084)
			var turn:=s*k*.049+Y*.122-d*.052
			v.line(pearl-turn*(.52+.14*j),pearl,.018,IVORY,.89*silk,.54)
	var exhale:=_ease(u*1.66)
	var rise:=smoothstep(.0,.224,u)
	var body:=1.-smoothstep(.23,.745,u)
	var hands:=smoothstep(.091,.361,u)*(1.-smoothstep(.54,1.,u))
	v.glow(belly,.686-.227*rise,PALE,.83*body,.88)
	v.ribbon(belly,chest+Y*.148,.297,JADE,.86*body,6,u)
	v.glow(belly.lerp(chest,rise),.43,HONEY,.78*body,.86)
	for j in 3:
		var t:float=(u-.059*j)/.518
		if t>.0 and t<1.:
			var a:=sin(t*PI)
			var drift:=d*(.16+.683*_ease(t))+s*(.092*sin(t*5.+1.53*j))+Y*(.06+.301*t*t)
			v.puff(lips+drift,.36+.427*t,SALT,.61*a,1,t)
	if u<.48:
		v.ribbon(lips,lips+d*(.232+.437*exhale)+Y*.078,.146,IVORY,.47*(1.-smoothstep(.08,.48,u)),1,u)
	for k:float in [-1.,1.]:
		var hand:Vector3=e.hand if k<.0 else e.left
		var elbow:Vector3=chest+s*k*.369-d*.125-Y*.061
		if model:elbow=model.joint("Forearm.R" if k<.0 else "Forearm.L")
		var prev:=chest
		var t0:=smoothstep(.071,.363,u)
		for j in range(1,5):
			var t:=.25*j
			var end:=chest.lerp(elbow,t).lerp(elbow.lerp(hand,t),t)
			var weight:=smoothstep(.0,.26,t0-t+.25)
			v.ribbon(prev,end,.137-.03*t,IVORY.lerp(HONEY,t),.654*weight*body,6,u)
			prev=end
		var pulse:=chest.lerp(elbow,t0).lerp(elbow.lerp(hand,t0),t0)
		v.glow(pulse,.31,HONEY,.73*body,.86)
		v.glow(hand,.314+.148*sin(PI*u),HONEY,.85*hands,.74)
		var knuckle:=hand+d*.087+s*k*.034
		v.ribbon(knuckle-Y*.128,knuckle+Y*.156,.107,IVORY,.72*hands,6,u)
		v.puff(hand+Y*(.104+.16*u),.416,WRAP,.37*hands,4,u)


func _heavy(v,e,u:float)->void:
	var d:Vector3=e.dir
	var s:Vector3=e.side
	var point:Vector3=e.target+Y*.058
	var pose:=_pose(v,e)
	if pose.get("touch",false) and point.distance_to(pose.tip)<.21:point=v.ground(pose.tip,.053)
	var r:float=e.r if e.r>.01 else 78./16.
	var punch:=1.-smoothstep(.014,.241,u)
	var expand:=_ease(u*2.93)
	var dye:=1.-smoothstep(.37,1.,u)
	# 拳风停在预警锁定的地面。即使武松已经滑开，砸痕和飞石也留在原处。
	var stem:=point-d*(.63-.41*expand)+Y*(1.41-1.29*expand)
	if not pose.is_empty():stem=pose.wrist.lerp(point,expand)
	for sign_x:float in [-1.,1.]:
		var side_load:=s*sign_x*(.15+.29*expand)
		var knuckle:=point+side_load-d*.063+Y*(.36-.27*expand)
		var skid:=point+side_load*1.25+d*(.138+.29*expand)
		v.ribbon(stem+s*sign_x*.126,knuckle,.441,OCHRE,punch*.82,4,u)
		v.ribbon(knuckle,skid,.252,IVORY,punch*.77,4,u)
	v.glow(point+Y*.214,1.294,HONEY,punch,1.29)
	v.puff(point+Y*.205,1.13+expand*.91,SLIT,dye*.84,4,u)
	v.puff(point+Y*(.224+.398*u),1.19+1.65*expand,CLAY,dye*.65,1,u)
	var yaw:=atan2(d.z,d.x)
	var crack:=minf(1.,expand*2.08)
	var drift:=_ease(u*1.653)
	var dust:=.59*(1.-smoothstep(.26,.88,u))
	for j in 5:
		var k:=_grain(j,e.seed)
		var a:=yaw+TAU*j/5.+.273*(k-.5)
		var ray:=Vector3(cos(a),0,sin(a))
		var side:=Vector3(-ray.z,0,ray.x)
		var span:=r*(.55+.337*k)
		# 裂隙在近处沿石板错开，再向原来的五个末端分叉。远端不越过预警。
		var offset:=.082+.061*k if j%2==0 else -.109-.043*k
		var bend:Vector3=v.ground(point+(ray*.439+side*offset)*span,.059)
		var edge:Vector3=v.ground(point+ray*span,.049)
		var seam:=point.lerp(bend,.57)-side*(offset*span*.9)
		v.ribbon(point,point.lerp(seam,minf(1.,crack/.57)),.321,SLIT,.93*dye,4,u)
		if crack>.57:
			v.ribbon(seam,seam.lerp(bend,(crack-.57)/.43),.207,SLIT,.91*dye,4,u)
		if expand>.49:
			var tip:=bend.lerp(edge,maxf(0.,expand*1.94-.94))
			v.ribbon(bend,tip,.167,EARTH,.83*dye,4,u)
			if j%2==0:
				var spur:=bend.lerp(tip,.43)+side*(offset*span*smoothstep(.49,.78,expand))
				v.ribbon(bend,spur,.119,SLIT,.77*dye,4,u)
		var front:=point.lerp(edge,.121+(.537+.305*k)*drift)+side*(offset*span*.54*expand)
		v.puff(front+Y*(.09+(.14+.24*k)*u),.613+(.49+.38*k)*expand,DUST,dust,1,u)
		# 石片一次长抛、一次低弹，第二次触地后只剩旋转惯性。
		var t:=clampf((u-.018*k)/(.803+.19*k),0.,1.)
		var first:=minf(t/.71,1.)
		var bounce:=clampf((t-.71)/.24,0.,1.)
		var h:=4.*first*(1.-first)*(.366+.46*k)+.543*bounce*(1.-bounce)
		var rock:=point.lerp(edge,.132+.541*first+.138*bounce)+Y*(.072+h)
		var spin:=k*TAU+first*7.1+bounce*1.58
		var axis:=ray*cos(spin)+Y*sin(spin)
		var frame:=Basis(side,axis.cross(side),axis)*Basis(Vector3.BACK,spin*.696)
		v.prop("chunk" if j%2==0 else "stone",rock,frame.scaled(Vector3(.96,.71,1.09)*(.106+.158*k)),EARTH,dye)
		if j%2==0:
			# 外沿卡在原石缝里，内侧受挤先翘起，回落时露出页岩暗色夹层。
			var seat:=seam.lerp(bend,.49+.26*k)-Y*.042
			var size:=.64+.33*k
			var peel:=_ease(t*7.1)*(1.-smoothstep(.164,.472,t))
			var pitch:=(.43+.314*k)*peel
			var upcut:=-ray*cos(pitch)+Y*sin(pitch)
			var slab:=Basis(side*size,upcut.cross(side)*.346,upcut*size)
			v.prop("chunk",seat+upcut*(size*.43),slab,CLAY,dye*smoothstep(.0,.31,crack))


func _rush(v,e,u:float)->void:
	var d:Vector3=e.dir
	var s:Vector3=e.side
	var start:Vector3=e.origin
	var p:Vector3=e.pos
	var travel:=maxf(.0,(p-start).dot(d))
	var half:float=e.width*.5 if e.width>.01 else 46./16.
	var force:=1.-smoothstep(.289,.497,u)
	var fade:=1.-smoothstep(.473,1.,u)
	var reach:=minf(2.61,travel)
	# 按实际移动距离剥开肩侧风墙。首次采样、受阻停步时，不把尘迹画到前方预定终点。
	for k:float in [-1.,1.]:
		var flank:=s*k
		var at:=p+flank*.316+Y*1.284
		var cuff:=at+flank*.354-d*(.145+reach*.18)-Y*.211
		var tail:=p-d*reach+flank*minf(half*.586,.914+reach*.173)+Y*.435
		v.ribbon(at+d*.098,cuff,.29,OCHRE,.76*force,4,u)
		v.ribbon(cuff,tail,.49,IVORY,.72*force,4,u)
		v.line(at,cuff,.031,HONEY,.83*force,.81)
		v.puff(p+flank*.366+Y*.167,.703,CLAY,.49*force,1,u)
		if travel<.059:
			continue
		var off:=flank*minf(half*.227,.471)
		var heel:Vector3=v.ground(start+off,.055)
		var toe:Vector3=v.ground(start+d*travel+off,.06)
		var lift:=1.-smoothstep(.322,.871,u)
		v.ribbon(heel,toe,.244,SLIT,.85*fade,4,u)
		v.ribbon(toe,toe.lerp(heel,minf(1.,1.41/travel))+flank*.257+Y*.141,.383,DUST,.71*lift,1,u)
		# 以程长分布翻土点，尚未经过的位置不生成碎屑。冲过以后尘土才向两边沉降。
		for j in 4:
			var n:=_grain(j,e.seed+.14*k)
			var dist:=.26+2.58*j+(1. if k>0. else .0)+.34*n
			if dist>travel:
				continue
			var t:float=clampf((e.age-dist/35.)/(.466+.054*n),.0,1.)
			var drift:=minf(half*.437,.54+.65*n)*_ease(t)
			var foot:Vector3=v.ground(start+d*dist+off+flank*drift,.061)
			var size:=.107+.102*n
			var dust:=1.-smoothstep(.49,1.,t)
			v.puff(foot+Y*(.12+.173*t),.388+.746*t,DUST,dust*.57*fade,1,t)
			var pebble:=foot+Y*(.034+(.98+.834*n)*t*(1.-t))
			v.item("chunk",pebble,flank+Y*sin(5.4*t),size,CLAY,fade*dust,7.55*t+n)
