extends RefCounted
## 童贯两面军鼓从一鼓到三鼓共用同一对木架。追命炮只穿插在两击之间，不另击鼓。
const Move=preload("res://chronicle/trials/artifacts/general_move126.gd")
const Imperial=preload("res://chronicle/effects/arts/imperial.gd")
const Drum=preload("res://chronicle/ensemble/drum77.gd")
const Carving=preload("res://chronicle/effects/arts/relics.gd")
const HEAD:="trial_mallet126"
const UP:=Vector3.UP
const INK:=Color("6b2925")
const GOLD:=Color("e5b454")
const LIGHT:=Color("ffe4a1")
const RED:=Color("d63019")
var _wood:=Imperial.new()
var dust
var _first:=-1
var _pos:Vector3
var _flank:Vector3
var _offset:Vector2
var _shell:="drum"

func reset()->void:
	_first=-1

func prepare(v)->void:
	if v.sources.has(HEAD):
		if v.sources.has("trial_drum126"):_shell="trial_drum126"
		return
	var head:=Carving.Carver.new()
	var silk:=Carving.Enamel.new("cd3925",.4,.06,.64)
	head.turn(Vector3.ZERO,Vector3.BACK,[Vector2(.0,-.5),Vector2(.16,-.5),Vector2(.19,-.42),
		Vector2(.193,-.31),Vector2(.35,-.22),Vector2(.415,-.06),Vector2(.418,.059),
		Vector2(.426,.078),Vector2(.399,.116),Vector2(.342,.256),Vector2(.174,.4),Vector2(.0,.43)],
		[head.bronze,head.glint,head.gold,silk,silk,silk,head.glint,head.gold,silk,silk,silk],10)
	v.sources[HEAD]=head.finish(HEAD)
	if v.sources.has("drum") and (OS.has_feature("mobile") or RenderingServer.get_current_rendering_method()=="mobile"):
		# 共用原版鼓身网格。单独的合批材质只影响这两面鼓，不改其他角色的器物。
		_shell="trial_drum126"
		v.sources[_shell]=v.sources["drum"]

func _place(host)->void:
	# 先找能完整架鼓的两翼，靠近玩家时适当后撤。三鼓之间不随镜头或角色横移。
	var back:=_flank.cross(UP)
	var score:=-1.
	for shift:Vector2 in [Vector2(3.418,1.29),Vector2(3.48,2.96),Vector2(4.69,1.14),
			Vector2(3.47,3.97),Vector2(3.61,-1.78),Vector2(3.13,-3.17)]:
		var room:=1.
		for sign_x:float in [-1.,1.]:
			var at:=_pos+_flank*shift.x*sign_x-back*shift.y
			room=minf(room,Move.clearance(host,at+UP*1.46))
			if not Move.free_ground(host,at,1.12):room*=.203
		if room>score:
			_offset=shift
			score=room
		if score>=.999:break

func _stand(v,host,s:float,open:float,power:float,attack:float,after:float,
		ready:float,stamp:float,light:bool)->void:
	var outside:=_flank*s
	var fore:=_flank.cross(UP)
	var face:=(UP*.89-outside*.441+fore*.037).normalized()
	var size:=1.486
	var base:=_pos+outside*_offset.x-fore*_offset.y+UP*.038
	var recoil:=exp(-after*13.7)*sin(after*35.2)
	var drum:=base+UP*(1.422-.342*(1.-open))-.047*face*recoil
	var alpha:=open*Move.clearance(host,drum)
	if alpha<.008:return
	dust.shade(base+Vector3(.43,.0,-.13),Vector3(1.,.0,-.23),4.47,2.86,alpha*.67)
	# 前后两副交叉榫架，宽脚木承住两侧鼓腹。落影压在预警之下。
	for i:float in [-1.,1.]:
		var rail:=base+outside*i*.736+UP*.071
		_wood._drum_wood(v,rail-fore*.958,rail+fore*.958,.222,INK,alpha)
		dust.shade(rail,fore,2.71,.769,.63*alpha)
		for j:float in [-1.,1.]:
			var foot:=rail+fore*.68*j
			var brace:=drum+fore*.603*j-outside*i*.507-UP*.211
			_wood._drum_wood(v,foot,brace,.171,INK,alpha)
	_wood._drum_wood(v,base+UP*.673-fore*.784,base+UP*.673+fore*.784,.209,INK,alpha)
	v.item(_shell,drum,face,size,RED,alpha,.0,1.27)
	var skin:=drum+face*(size*.498)
	# 槌轴固定在架后，槌头直到击中才随鼓皮回弹。绸结迟半拍向上翻。
	var arm:=outside.slide(face).normalized()
	var pivot:=skin+face*.518+arm*1.246
	var hinge:=base+outside*1.212-fore*.427+UP*.104
	_wood._drum_wood(v,hinge,pivot,.174,INK,alpha)
	_wood._drum_wood(v,base+outside*.773+fore*.673+UP*.11,hinge.lerp(pivot,.53),.152,INK,alpha)
	_wood._drum_wood(v,base+outside*.712-fore*.427+UP*.104,hinge,.192,INK,alpha)
	var pitch:=lerpf(-.113-.586*ready,.214,attack)-.17*recoil
	var handle:=arm*cos(pitch)+face*sin(pitch)
	var tip:=pivot-handle*1.273
	_wood._drum_wood(v,pivot+handle*.19,tip,.122,GOLD,alpha)
	v.item(HEAD,tip,-handle,.592,RED,alpha)
	v.item("coin",pivot+fore*.063,fore,.319,GOLD,alpha)
	var knot:=tip+handle*.274
	for sign_x:float in [-1.,1.]:
		var prev:=knot
		var flap:=exp(-after*7.3)*sin(after*23.3)
		var spread:=.38-.17*ready+.137*sign_x
		for i in (3 if light else 5):
			var t:=float(i+1)/(3. if light else 5.)
			var arc:=sin(PI*t)
			var curl:=sin(stamp*8.-t*5.12+sign_x)*.073+.077*flap
			var edge:=outside*(spread*t+.17*arc+curl)+fore*(.16*sign_x+.214*arc)
			var drop:=UP*((.62+.138*sign_x-.441*attack-.49*flap)*t-.113*arc)
			var next:=knot+(edge-drop)*t
			v.ribbon(prev,next,.194-.092*t,RED,alpha,6,stamp+sign_x)
			prev=next
	v.glow(skin,.41+.68*ready,GOLD,alpha*(.12+.24*ready),1.03)
	v.glow(tip,.59,GOLD,alpha*.49*ready,1.19)
	if power<=.002:return
	var weight:=power*alpha
	v.puff(skin+face*.104,1.251,LIGHT,weight*.69,0,after)
	v.glow(skin+face*.19,1.21,LIGHT,weight,1.41)
	dust.cloud(skin+face*(.11+after*1.69),Vector3(1.,.66,1.)*(.77+after*2.16),
		Color("dfb583"),weight*.491,after*2.+s)
	for j in (4 if light else 8):
		var d:=arm.rotated(face,TAU*j/(4. if light else 8.))
		var spot:=skin+d*(.23+after*1.19)+face*(.14+after*1.38)
		v.line(spot,spot+d*.22+face*.097,.055,GOLD,weight,1.16)

func draw(v,host,cast:Move,last:Move,actor,now:float,light:bool)->void:
	if not cast or cast.index!=4 or cast.drum<=0:return
	if _first<0 or cast.kind=="ring" and _first!=cast.start:
		_first=cast.start
		_pos=cast.origin
		_flank=host.eye.global_basis.x.slide(UP).normalized()
		_place(host)
	var stamp:=(now-_first)/30.
	var age:=(now-cast.due)/30.
	var open:=smoothstep(.012,.444,stamp)
	if cast.drum==3:open*=1.-smoothstep(.228,.67,age)
	if open<.004:return
	var after:=9.
	var beat:=0
	if cast.kind!="mark" and age>=.0:
		after=age
		beat=cast.drum
	elif last and last.drum>0 and last.kind!="mark":
		after=maxf(.0,(now-last.due)/30.)
		beat=last.drum
	var ready:=smoothstep(-1.023,-.22,age) if cast.kind!="mark" and age<.0 else .0
	var attack:=smoothstep(-.148,.0,age) if age<.0 and ready>.0 else .0
	var power:=1.-smoothstep(.017,.314,after)
	# 一鼓左、二鼓右、三鼓齐落。回弹的槌由上一拍保留，不能借下一拍的姿势抬另一面。
	for s:float in [-1.,1.]:
		var hand:=1 if s<.0 else 2
		var sounding:=beat==hand or beat==3
		var lifting:=cast.drum==hand or cast.drum==3
		var fall:=attack if lifting else .0
		if sounding and after<.284:fall=exp(-after*13.1)*cos(after*16.)
		_stand(v,host,s,open,power if sounding else .0,fall,after if sounding else 9.,
			ready if lifting else .0,stamp,light)
	var waist:=Move.socket(actor,&"Hilt",Drum.HEIGHT.tong_guan,Vector3.ZERO)
	if waist!=Vector3.ZERO:
		v.glow(waist,1.04,LIGHT,.86*power+.24*ready,1.04)
		if power>.0:v.puff(waist,1.3,LIGHT,power,0,after)
