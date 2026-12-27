extends RefCounted
## 扇扫的刀风跨过武器与目标之间的距离。前半弧从刀尖发出，后半弧接着同一条切线收尾。
const Move=preload("res://chronicle/trials/artifacts/general_move126.gd")
const Blade=preload("res://chronicle/trials/artifacts/general_blade126.gd")
const UP:=Vector3.UP
const TINT:=[Color("ffda96"),Color("bddcea"),Color("ffa85b"),Color("ff7825"),Color("ffd06d")]
const HOT:=Color("fff2c4")
const ROD:=Vector3(-.462,.354,.864)
const TOKEN:=Vector3(-.381,.723,.441)

static func _inside(cast:Move,p:Vector3)->Vector3:
	# 刃风不伸到扇面外。将两段贝塞尔的控制柄也约束在同一个凸扇面内，保留弧线的平滑度。
	var planar:=(p-cast.origin).slide(UP)
	var flank:=planar.dot(cast.side)
	if absf(flank)*cast.sector.x>planar.dot(cast.dir)*cast.sector.y:
		var edge:=cast.dir*cast.sector.x+cast.side*(signf(flank)*cast.sector.y)
		planar=edge*maxf(.0,planar.dot(edge))
	return cast.origin+planar.limit_length(cast.radius)+UP*p.y

static func _contact(cast:Move,hits:Array)->Vector3:
	# 一刀扫过整队，只画一道弧。击中多个英雄时取最靠近扇面中轴的受击点。
	var best:=-2.
	var point:=cast.origin+cast.dir*clampf(cast.reach,2.96,cast.radius*.84)+UP*1.13
	for hit in hits:
		if not hit.sweep or not hit.placed or hit.step!=cast.due:continue
		var aim:float=cast.dir.dot(hit.incoming)
		if aim>best:
			best=aim
			point=hit.point
	return point

static func draw(v,cast:Move,actor,age:float,hits:Array,light:bool)->void:
	if age<-.167 or age>.266:return
	var fire:=cast.index in [2,3]
	var high:=fire or cast.index==4
	var tip:Vector3=ROD if fire else (TOKEN if cast.index==4 else Blade.POINTS[cast.index])
	var blade:=Move.socket(actor,&"Ritual",tip,cast.origin+cast.dir*3.64+UP*1.02)
	var color:Color=TINT[cast.index]
	var ready:=smoothstep(-.167,.0,age)
	var fade:=1.-smoothstep(.046,.266,age)
	v.puff(blade,.38+.55*ready,HOT,fade*ready,0,age+.167)
	# 出手前只带出近刃的一截，不能提前穿过目标或出现撞击。
	if age<-.115:return
	var t:=maxf(.0,age/.266)
	var point:=_contact(cast,hits)
	var dir:=(point-cast.origin).slide(UP).normalized()
	if dir.is_zero_approx():dir=cast.dir
	var side:=dir.cross(UP)
	var reach:=clampf((point-blade).length(),1.33,6.8)
	# 真刀从高处下压。判定当帧弧腰经过中招者，此后整道弧沿刃口方向往下带出。
	var along:=t*(2.-t)
	var center:=point-side*along*2.07-UP*along*.82
	center.y=maxf(center.y,.253)
	var tangent:=(side*.337+dir*.079)*reach+UP*.216
	var grip:=blade+(dir*.44-side*.15)*reach
	var tail:=center+side*(reach*.83)-dir*(.51+reach*.397)+UP*(.324+.41*t)
	var back:=tail-side*reach*.268+dir*reach*.472
	if high:
		# 火筒、令笏高举过肩。先向外扬出再劈下，末段随火星甩向外侧。
		grip=blade+(dir*.48+side*.12)*reach+UP*.53
		tangent=(dir*.14-side*.31)*reach-UP*.41
		tail=center-side*(reach*.57)-dir*(.36+reach*.38)
		back=tail+dir*reach*.538+UP*.04
	elif (point-blade).dot(dir)<1.19:
		# 贴身时刀尖已探到人身后，过长的控制柄会在身前划出一小圈。
		grip=blade.lerp(center,.482)-side*.31
		tangent=side*.39+UP*.15
	var close:=1.-smoothstep(3.42,5.61,(point-cast.origin).slide(UP).length())
	if close>.0:
		# 喷焰过近时只留一道短促的斜劈。尾梢越过人物，避免绕回头顶和血条。
		var forward:=dir*(1.63 if fire else .917)+side*(.84 if fire else 1.76)
		var drop:=minf(.387,center.y-.158) if fire else .0
		var edge:=center+forward-UP*drop
		grip=grip.lerp(blade.lerp(center,.382)+UP*.284+dir*.233,close)
		tangent=tangent.lerp(forward*.359-UP*(.334 if fire else .0),close)
		tail=tail.lerp(edge,close)
		back=back.lerp(edge-side*.712-dir*.044,close)
	# 在扇沿中招时让末梢收在受击点。刀风仍从原来的方向起手，不因打中了侧面的人而突然转向。
	var flank:=dir.dot(cast.side)
	var outer:=smoothstep(.42,.918,absf(flank)/maxf(.1,cast.sector.y))
	if outer>.0:
		var start:=blade+(cast.dir*.452-cast.side*.163)*minf(4.59,reach)
		if high:start+=UP*.41
		grip=grip.lerp(start,outer)
		tangent=tangent.lerp((dir*.185+side*signf(flank)*.328)*reach,outer)
	grip=_inside(cast,grip)
	var before:=_inside(cast,center-tangent)
	var after:=_inside(cast,center+tangent)
	center=_inside(cast,center)
	back=_inside(cast,back)
	tail=_inside(cast,tail)
	var n:=5 if light else 9
	var previous:=blade
	var open:=.347*smoothstep(-.115,.0,age) if age<.0 else 2.
	var weight_before:=.78*ready if age<.0 else 1.
	for j in range(1,ceili(open*n)+1):
		var u:=minf(open,float(j)/n)
		var p:=blade.bezier_interpolate(grip,before,center,u) if j<=n else center.bezier_interpolate(after,back,tail,u-1.)
		var weight:=sin(PI*u*.5)
		var width:=(.174+.69*weight)*(.5+.5*fade)*(1.-.192*close)
		var power:=fade*(.433+.424*weight)*weight_before
		if outer>.0:
			power*=1.-outer*smoothstep(.774,1.086,u)
			width*=1.-outer*.71*smoothstep(.61,1.07,u)
		v.ribbon(previous,p,width,color,power,3 if fire else 0,t)
		if fire:v.line(previous,p,.041*weight,HOT,power,1.31)
		if j%2==0 and j<2*n and t>.007:
			var k:=sin(j*1.74+cast.seed*5.)
			var lane:=dir*(1.+.36*k)-side*(.49-.67*k)
			var spark:=p+lane*weight*(.16+t*(1.3+sin(j*2.76)*.81))+UP*(t*(1.-t)*(1.3+1.6*k))
			v.line(spark,spark+lane*(.079+.136*weight),.029+.012*k,HOT,power,1.21)
		previous=p
