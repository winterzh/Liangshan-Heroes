extends RefCounted
## 六将的第二层细节。保留原有兵刃、气象、召唤物、战旗和状态提示。
## 坐标与时钟全部由战场提供。尤其是回马枪、五连珠、蛮力的后续攻击，
## 这里不预演，也不追踪可能已离开视野的单位。

const ShotClock=preload("res://chronicle/ensemble/shot_clock.gd")
const BOOK := {
	"song_rally": [.74, "宋江分掌发令，中令先出，两侧铜牌错拍翻正，朱缨贴尾珠甩出回卷"],
	"song_banner": [.86, "双色绸缨随腕翻下，旗脚震起碎土二次回落，穗线贴杆抽升再迎风展向旗面"],
	"song_fire": [1.14, "火令自纸梢向掌心烧短，火石坠地后气浪吹开焦纸，纸灰随热柱翻卷上升"],
	"song_lead": [1.08, "习得时方孔钱翻面闪光，发令时龟钮铜印顿落回弹，朱印四角散开，青绶逐段展开"],
	"lin_thrust": [.56, "红缨随枪加速绷直，枪停时尾丝滞后回弹，双翼寒锋压开三处顺逆气涡"],
	"lin_sweep": [.52, "收掌架枪，枪尾撤步时擦地挑起弧形尘迹，砾石沿切线滚离"],
	"lin_predator": [.47, "三股青钢细芒沿双手握出的枪轴螺旋收束，前掌一线冷光随枪势骤亮"],
	"lin_chrono": [.91, "敌将两侧礼枪各自抵地，刃根合击迸出金星，红缨迟一拍甩回，双枪退开让出单挑位"],
	"hua_blink": [.79, "青翎贴身收拢，旧位沿回风脱羽，落点轻羽贴坡受压后依次扬起、翻面滑翔"],
	"hua_rain": [.93, "领箭离弦后弓口回震，箭群分批坠地，岸上起烟迸星，入水掀起水舌。人物志分两批演示 22 支实箭"],
	"hua_pin": [.64, "定身箭离弦后弓弦回颤，铁扣钉地，双股绊索先后收紧再回震，五连珠箭羽随实际余次递减"],
	"hua_blade": [1.16, "巨箭贯穿杨枝，裂口先弹开，枝梢抖落青叶，金屑沿箭路飞出后下坠"],
	"hua_shot": [.58, "弓前青羽校直箭路，贯穿落点留下窄风孔和向后的碎翎"],
	"gong_blackrain": [.97, "掌上墨滴升腾，高低雨云错速掠过，云脚受风下垂，雨雾贴地铺开"],
	"gong_icewall": [.69, "指间霜枝扇开，冰锋由中间沿两翼推进，掀起的碎晶逆向翻落在低处霜雾中"],
	"gong_slow": [.79, "掌铃回荡，风压拨开芦穗，虎群沿地扑过。受击者后仰滑退，脚下带起尘土或水纹，停稳后收势"],
	"gong_dragon": [1.26, "墨锋先勾上睑再回描下睑，收笔点睛，金鳞沿墨脊依次翻亮，牵向金龙实际出阵处"],
	"gongsun_thunder": [.72, "五道雷符向心收拢，白雷贯地分出折闪，五处末梢扬起碎石和青烟"],
	"li_axes": [.55, "双腕沉压甩开双斧，炭灰贴着斧背翻卷，灼红铁星沿刃口切线飞出"],
	"li_charge": [1.58, "沉肩时双脚先后刨土，冲锋按实际步程卷起两道尘浪，刹停后余尘向两侧散开"],
	"li_brawn": [.43, "飞斧离手时双腕铁箍后顿，铜焊口向外擦亮，吸血时暗红齿纹反向收进护腕"],
	"li_fury": [1.12, "两腕扯紧交扣铁链，断口先绽出铁星，重环沿断力翻飞，落地短跳后逐片贴坡冷却"],
	"li_berserk": [.82, "重斧自上而下劈进地面，斧柄回弹，断层碎岩向四周翻落"],
	"wu_tigers": [.88, "两刀挑起虎纹，猛虎现身时金黑纹路从肩到肋逐道剥开，草叶向侧后翻落"],
	"wu_wine": [1.18, "举壶时腕外酒液分两拍拉丝断珠，落地散成琥珀亮点，收壶吐息顺肩偏开"],
	"wu_blades": [.76, "双刃一高一低错拍扫出，甲片沿切线翻飞弹地，细碎的铁星先于甲叶坠落"],
	"wu_drunkgod": [1.23, "分裂刀光落在实际受击的旁敌身上，醉神起势时两道琥珀酒浪错拍翻起，酒珠沿浪尖甩出"],
	"wu_kick": [.74, "玉环步压地蓄力，高低两道腿风反向掠出，鞋跟带起弧形沙浪"],
	"lin_charge": [.64, "枪身侧压，三道豹爪状锋痕掠过身前，刃下挑出飞沙"],
	"lin_storm": [.82, "长枪低扫旋开一圈贴地风刃，砾石沿切线跳起滚落"],
	"lin_drill": [.48, "红缨绕枪头收束成螺旋，枪尖抖出十字寒光"],
	"hua_eye": [.57, "三片翎羽依次从弓侧归拢，翠色羽脊叠成细长瞄线"],
	"li_whirl": [.71, "旋斧卷出上窄下宽的黑风，双刃前缘甩出灼热铁星"],
	"li_rage": [.77, "两道血色斧弧反向上挑，散开的赤色液珠旋回双手"],
}

const UP := Vector3.UP
const PHI := 2.39996323
const GOLD := Color("e6a448")
const SILK := Color("fff1bd")
const JADE := Color("71d7b8")
const RED := Color("cb4227")
const HOT := Color("ff933d")
const IRON := Color("504b52")
const BRASS := Color("b77643")
const ICE := Color("80cce0")
const STEEL := Color("c3ddea")
const WHITE := Color("edfaff")
const MOSS := Color("559b75")
const INK := Color("29394d")
const SOIL := Color("866345")
const DUST := Color("c09a73")
const PAIR := [-1., 1.]


func draw(v, e, u:float)->void:
	if e.id in ["lin_sweep","lin_predator","lin_charge","lin_storm","lin_drill"]:
		_trace_shaft(v,e)
	if e.phase=="release" and not e.studio and not e.points.is_empty() and e.age<.39:
		match e.id:
			"lin_thrust","lin_charge","lin_storm": _pierce(v,e)
			"hua_rain","hua_shot": _quill_hit(v,e)
			"gongsun_thunder": _ground_current(v,e)
	match e.id:
		"song_rally": _command(v,e,u)
		"song_banner": _banner(v,e,u)
		"song_fire": _order_fire(v,e,u)
		"song_lead": _edict(v,e,u)
		"lin_thrust": _thrust(v,e,u)
		"lin_sweep": _guard(v,e,u)
		"lin_predator": _grip(v,e,u)
		"lin_chrono": _challenge(v,e,u)
		"hua_blink": _sky_step(v,e,u)
		"hua_rain": _arrow_rain(v,e,u)
		"hua_pin": _pin(v,e,u)
		"hua_blade": _willow(v,e,u)
		"hua_shot": _straight_shot(v,e,u)
		"gong_blackrain": _black_rain(v,e,u)
		"gong_icewall": _ice_wall(v,e,u)
		"gong_slow": _beast_call(v,e,u)
		"gong_dragon": _dragon(v,e,u)
		"gongsun_thunder": _thunder(v,e,u)
		"li_axes": _orbit(v,e,u)
		"li_charge": _charge(v,e,u)
		"li_brawn": _brawn(v,e,u)
		"li_fury": _fury(v,e,u)
		"li_berserk": _cleave(v,e,u)
		"wu_tigers": _tigers(v,e,u)
		"wu_wine": _wine(v,e,u)
		"wu_blades": _twin_cut(v,e,u)
		"wu_drunkgod": _drunken_god(v,e,u)
		"wu_kick": _kick(v,e,u)
		"lin_charge": _leopard(v,e,u)
		"lin_storm": _low_sweep(v,e,u)
		"lin_drill": _drill(v,e,u)
		"hua_eye": _sight(v,e,u)
		"li_whirl": _whirl(v,e,u)
		"li_rage": _red_axe(v,e,u)


func _unit(x:float)->float:
	return clampf(x,0.,1.)


func _out(x:float)->float:
	var t := 1.-_unit(x)
	return 1.-t*t


func _bow(a:Vector3,b:Vector3,c:Vector3,t:float)->Vector3:
	return a.lerp(b,t).lerp(b.lerp(c,t),t)


func _palm(e,s:float)->Vector3:
	return e.hand if s>0. else e.left


# 宋江。令牌、绸缨只留在发令者近处，号令所及的兵与将由 oath77 各自响应。
func _command(v,e,u:float)->void:
	var spread:float
	var w:float
	var at:Vector3
	var return_fold:=0.
	if e.phase=="cast":
		spread=smoothstep(.18,1.,u)*.19
		w=smoothstep(.06,.57,u)
		at=e.hand.lerp(e.left,.58)+e.dir*.23+UP*(.06+.23*w)
	elif e.phase=="release":
		spread=.19+.81*_out(u*1.63)
		return_fold=smoothstep(.39,.97,u)
		w=1.-smoothstep(.37,1.,u)
		at=e.hand.lerp(e.left,.58)+e.dir*.23+UP*.29
		var summit:Vector3=e.origin+UP*2.12+e.dir*.46
		if e.studio:summit=e.origin+(UP*1.09+e.dir*.28)*e.aim_height
		at=at.lerp(summit,smoothstep(0.,.24,u))
	else:
		return
	var casting:bool=e.phase=="cast"
	var gauge:=.32 if e.studio else 1.
	for i in range(-1,2):
		var d:Vector3=e.side*float(i)
		var ray:Vector3=(e.dir+d*1.19).normalized()
		# 中牌先行，两侧牌先侧翻露出窄边，再将 +Y 阳文面转向上方。
		var delay:=.079*absf(i)+.018*i
		var f:=spread if casting or i==0 else .19+.81*_out((u-delay)*1.63)
		var kick:=.0 if casting else maxf(.0,u-delay-.34)
		var ring:=sin(23.*kick)*exp(-6.4*kick)
		var lean:Vector3=(UP*(.69-.37*f-.17*ring)+ray*.98+d*.19).normalized()
		var p:Vector3=at+ray*(f*f*2.17)+d*(.17+.26*f)
		p.y+=.74*sin(PI*f)-.24*absf(i)+.13*i*f
		var size:=.52+.64*f
		if e.studio:
			p=at+(p-at)*.34
			size*=.51
		var roll:=i*(.27+.54*sin(PI*f)+.18*ring)+.16*sin(f*TAU)
		var x:=UP.cross(lean).normalized().rotated(lean,roll)
		var face:=lean.cross(x)
		var base:=p-lean*(size*.366)
		var drag:=base-ray*(.17+.51*f)-UP*(.34-.18*f-.17*ring)
		var tip:=drag-ray*(.29-.53*return_fold)+UP*(.29*sin(f*8.-i)-.19-.24*return_fold)
		if e.studio:
			drag=base.lerp(drag,.4)
			tip=base.lerp(tip,.4)
		v.prop("tablet",p,Basis(x*size,face*size,lean*size),GOLD,w)
		var glint:=p+(lean*.251+face*.077)*size
		v.line(glint-x*.069*size,glint+x*.069*size,.068*gauge,SILK,w,1.29)
		# 底环受力先随牌面翻转。铜坠比绸尾重，回收时迟半拍才摆回掌下。
		var swing:=.0 if casting else sin(17.*kick)*exp(-3.8*kick)
		var knot:=tip+(x*(.063*i+.21*swing)-UP*(.091+.17*return_fold))*gauge
		var mid:=drag.lerp(knot,.57)+(.13*face-.079*ray)*gauge*(1.-f+.86*return_fold)
		v.ribbon(base,drag,.22*gauge,RED,w,6,f)
		v.ribbon(drag,mid,.17*gauge,HOT,w*.91,6,f)
		v.ribbon(mid,knot,.111*gauge,RED,w,6,f)
		v.item("link",knot,knot-mid,.18*gauge,BRASS,w,roll,.88)
		v.glow(base,.21*gauge,GOLD,w,1.14)


func _banner(v,e,u:float)->void:
	if e.phase=="cast":
		var w:=smoothstep(.05,.39,u)
		var windup:=smoothstep(.06,.62,u)
		var press:=smoothstep(.65,1.,u)
		var size:=.51 if e.studio else 1.
		for s:float in PAIR:
			var tint:=Color("5d9cda") if s<0. else GOLD
			var p:Vector3=e.hand+e.dir*.08*size
			for i in 5:
				var f:float=(i+1.)/5.
				var lag:=smoothstep(.61+.11*f,.91+.11*f,u)
				var a:=f*4.68-windup*3.9-.74*lag
				var tie:Vector3=(e.dir*cos(a)+e.side*sin(a))*s*(.13+.19*f-.14*press)
				var q:Vector3=e.hand+(tie+UP*f*(.67+.47*windup-.93*lag)+e.dir*.24*lag)*size
				v.ribbon(p,q,(.094-.052*f)*size,tint,w*.9,6,u)
				p=q
		return
	if e.phase!="release":return
	if e.studio:
		# 人物志的短旗、铜尖和系带都在 Fittings 中。只在两只旗脚先后落地时溅土。
		var breeze:Vector3=(e.side*.91+e.dir*.43).normalized()
		for i in 2:
			var age:float=e.age-.114*i
			if age<=.0 or age>=.44:continue
			var root:Vector3=e.target-breeze*(.61*i)+UP.cross(breeze)*(.078*i)
			for j in 4:
				var t:=_unit(age/(.28+.052*j))
				if t>=1.:continue
				var ray:Vector3=v.axis(PHI*j+i)
				var chip:=root+ray*(.064+(.17+.036*j)*_out(t))+UP*(.026+(.43+.12*j)*t*(1.-t))
				v.item("chunk",chip,ray+UP*(1.-2.*t),.076+.013*j,SOIL,1.-t*t,j+6.*t)
				if j%2==0:v.puff(chip,.19+.21*t,DUST,(1.-t)*.42,1,t)
		return
	# 与 field_aura 的竖旗曲线、craft.standard 的铜尖高度和旗布朝向一致。
	var age:float=e.age
	var rise:=maxf(.012,smoothstep(0.,.23,age))
	var w:=1.-smoothstep(.36,1.,u)
	if w<.005:return
	var foot:Vector3=e.target
	var peak:=foot+UP*(3.914*rise)
	var wind:=Vector3(cos(.06),0.,-sin(.06))
	var loyal:bool=e.color.b>e.color.r
	var hue:=Color("8bd8ff") if loyal else SILK
	var push:=_out(age/.5)
	var climb:=smoothstep(.015,.37,age)
	if age<.53:
		for i in 6:
			var f:=_unit((age-.012*(i%3))/(.32+.037*i))
			if f<=.0 or f>=1.:continue
			var d:Vector3=v.axis(PHI*i)
			var bounce:=_unit((f-.72)/.28)
			var flight:=_unit(f/.72)
			var lift:=(.58+.11*i)*flight*(1.-flight)+.21*bounce*(1.-bounce)
			var q:Vector3=v.ground(foot+d*(.127+(.57+.086*i)*(_out(flight)*.79+.21*bounce)),.063+lift)
			# 入土时铲出一道向外变窄的沟，碎土落回自己的沟沿。旗色只留在迎光面。
			var rut:=q-UP*(lift+.014)
			if i%2==0:
				var scar:=foot+d*.08+UP*.047
				v.ribbon(scar,rut,.134-.059*f,SOIL,w*.83,1,f)
				var glint:=1.-smoothstep(.0,.46,f)
				v.line(scar,rut,.042,hue,glint*.64,1.03)
				v.puff(rut+UP*(.08+.23*f),.37+.63*f,DUST,(1.-f)*.51,1,f)
			v.item("chunk",q,d+UP*(1.-2.*flight),.19+.021*i,SOIL,1.-f*f,i+flight*6.+bounce)
	# 两股穗线先贴杆，抵达旗头后被旗面带出。尾端比根部慢半拍，不穿过正在升起的铜尖。
	var left:=foot+UP*.14
	var right:=left
	for j in 6:
		var k:float=(j+1.)/6.
		var loose:=smoothstep(.13+.12*k,.42+.16*k,age)
		var offset:Vector3=v.axis(k*6.76-5.8*push)*(.16+.21*k-.19*loose*k)
		offset.y=k*.13*cos(8.*k-7.*u)
		var middle:=foot+UP*(.11+3.39*climb*k)+wind*(1.4*k*k*k*loose)
		middle.y-=.36*k*loose*(1.-k)+.09*k*loose*sin(16.*age-4.8*k)
		var width:=.137+.062*k
		v.ribbon(left,middle-offset,width,e.color,.89*w,6,u)
		v.ribbon(right,middle+offset,width,e.color,.89*w,6,u)
		left=middle-offset
		right=middle+offset
	v.glow(left,.13,hue,w,1.04)
	v.glow(right,.13,hue,w,1.04)
	v.line(peak-UP*.42*rise,peak,.055,hue,w,1.32)
	v.glow(peak,.24,hue,w*rise,1.38)


func _order_fire(v,e,u:float)->void:
	if e.phase=="cast":
		var hot:=smoothstep(.33,.95,u)
		var w:=smoothstep(0.,.36,u)
		var snap:=smoothstep(.57,.95,u)
		var d:Vector3=(UP*(.73+.23*hot-.74*snap)+e.dir-e.side*.16*(1.-snap)).normalized()
		var root:Vector3=e.hand+d*.125
		var length_f:=.59-.29*hot
		var edge:=root+d*length_f
		# 火沿纸的截面从一角吃到另一角，焦边随翻腕保持在令纸末端。
		var across:=UP.cross(d).normalized().rotated(d,.43+snap)
		var breadth:=length_f*.167
		var coal:=edge+d*(.031*sin(hot*PI))
		v.item("paper",root.lerp(edge,.5),d,length_f,BRASS.lerp(Color("693721"),hot),w,.43+snap)
		v.line(coal-across*breadth,coal+across*breadth,.048,HOT,w,1.42)
		v.glow(coal+across*breadth*(hot*2.-1.),.125+.125*hot,SILK,w,1.33)
		for i in 5:
			var f:=fposmod(u*1.53+i*.618,1.)
			var gust:=sin(PI*f)*w
			var q:Vector3=edge+UP*(.13+.57*f)-e.dir*(.18+.4*snap)*f+e.side*(sin(i*5.+u*4.1)*.2*f)
			v.ribbon(edge,q,.072+.087*hot,HOT,gust*.69,3,f)
			v.glow(q,.065,SILK,gust,1.27)
		return
	if e.phase!="release":return
	var fade:=1.-smoothstep(.08,.33,u)
	if fade>.01:
		var p:Vector3=e.hand+e.dir*.415+UP*.09
		v.ribbon(p,p+e.dir*(.47+2.1*u)+UP*(.21+.87*u),.27,HOT,.8*fade,3,u)
		v.glow(p,.26,SILK,fade,1.28)
	# 火石撞地的熔屑已由 bolide77 负责。纸灰先被横向气浪推离中心，再沿热柱翻卷。
	var size:=.39 if e.studio else 1.
	var gale:=.0
	if not e.studio and "art" in v and is_instance_valid(v.art) and "stage" in v.art:
		if is_instance_valid(v.art.stage) and "wind" in v.art.stage:gale=v.art.stage.wind
	var breeze:=Vector3(.73+gale*1.31,.0,.19+.24*gale)*size
	for i in 7:
		var f:=_unit((u-.091-.027*(i%4))/.78)
		if f<=0. or f>=1.:continue
		var a:float=i*PHI+e.seed*.83
		var d:Vector3=v.axis(a)
		var shove:=_out(f*3.94)
		var plume:=smoothstep(.11,.94,f)
		var whirl:=f*(7.27+.36*i)
		var lean:=d*cos(whirl)+d.cross(UP)*sin(whirl)
		var base:Vector3=e.target+d*e.r*(.31+.11*(i%4)+.16*shove-.077*plume)
		base+=breeze*f*f+lean*(.33*f*size)
		var lift:float=(.13+.29*shove+(2.1+.44*(i%3))*plume+.16*f*sin(whirl+i))*size
		var q:Vector3=base+UP*lift if e.studio else v.ground(base,lift)
		var axis:Vector3=(lean+UP*.71*sin(12.*f+i)).normalized()
		var w:=smoothstep(.0,.16,f)*(1.-smoothstep(.58,1.,f))
		var length_f:=(.48-.37*f)*size
		var tip:=q+axis*(length_f*.41)
		var curl:=a+f*(8.2+2.2*sin(a)+1.3*gale)
		v.item("paper",q,axis,length_f,Color("a64828").lerp(Color("433833"),f),w,curl)
		if e.studio:
			v.ribbon(q-axis*.067,tip,.042,HOT,w*(1.-f),3,f)
			v.glow(tip,.058,SILK,w*(1.-f),1.07)
			continue
		var trail:Vector3=d*(.69*(1.-shove))+UP*(.19+.42*shove-.31*plume)+lean*.26*shove
		v.line(q-axis*(length_f*.44),tip,.069,HOT,w*(1.-f),1.46)
		v.ribbon(tip-trail,tip,.21+.13*(1.-f),HOT,w*.83,3,f)
		if i%2==1:v.puff(q-UP*.36,.91+.57*f,IRON,.48*w*shove,1,f)


func _edict(v,e,u:float)->void:
	if e.phase=="passive":
		for i in 3:
			var t:=_unit((u-.093*i)*1.25)
			if t<=.0 or t>=1.:continue
			var p:Vector3=e.left+e.dir*(.17+.17*t)+e.side*(.43*t-.18)+UP*(.12+2.01*t*(1.-t))
			var alpha:=sin(PI*t)
			var spin:=t*9.8+i
			# 方孔钱在本地 XZ 平面。郭边反光随实体转动，不在钱面上空悬。
			var rim:Vector3=e.side*cos(spin)-UP*sin(spin)
			var normal:Vector3=e.dir.cross(rim)
			v.prop("coin",p,Basis(rim*.28,normal*.28,e.dir*.28),GOLD,alpha)
			v.glow(p+rim*.118,.114,SILK,alpha*(.39+.61*absf(rim.y)),1.38)
		return
	var base:Vector3
	var w:float
	var size:float
	var lift:float
	var open:float
	if e.phase=="cast":
		w=smoothstep(.0,.52,u)
		size=.51+.26*w
		base=e.left+e.dir*.23+UP*.35
		lift=.244*size+.61*sin(PI*u)
		open=0.
	elif e.phase=="release":
		w=1.-smoothstep(.24,.78,u)
		size=.77
		base=(e.left+e.dir*.23+UP*.35).lerp(e.pos+UP*2.53+e.dir*.38,smoothstep(.0,.34,u))
		# 印底在局部 Y=-.244。先盖印，再短促反弹，回稳后不穿入朱纹。
		lift=.244*size+.176*sin(PI*minf(1.,u/.212))*exp(-u*4.)
		open=_out(u*1.61)
	else:
		return
	# 近景由托印的左手送向身侧，略抬后压下。印面和双幅青绶都在肩线以下展开。
	if e.studio:
		var drop:=smoothstep(.02,.36,u) if e.phase=="release" else .0
		var palm:Vector3=e.left+(e.dir*.13-e.side*.11)*e.aim_height
		var seat:Vector3=e.pos+(UP*.97+e.dir*.42-e.side*.51)*e.aim_height
		base=palm.lerp(seat,drop)
		base.y=minf(base.y,e.aim_height*1.46)
		lift*=.51
		size*=.51
	var center:=base+UP*lift
	var turn:=.37*(1.-smoothstep(.19,1.,u)) if e.phase=="cast" else .0
	v.item("seal",center,e.dir.rotated(UP,turn),size,BRASS,w)
	if e.phase=="release" and u<.37:
		# 龟钮抬起时露出两道断开的朱篆，篆迹留在印底接触的平面。
		var ink:=smoothstep(.0,.058,u)*(1.-smoothstep(.16,.37,u))
		var seat:=base+UP*(.009*size)
		var stem:Vector3=e.dir*(.32*size)
		var crossbar:Vector3=e.side*(.26*size)
		for s:float in PAIR:
			var corner:=seat+(crossbar+stem)*s
			var elbow:=seat+(crossbar-stem)*s
			v.line(corner,elbow,.086*size,RED,ink,1.13)
			v.line(elbow,seat-stem*s,.082*size,RED,ink,1.16)
			v.line(seat+stem*s*.48,seat+stem*s*.48+crossbar*s,.069*size,RED,ink*.9,1.12)
	var gauge:=.41 if e.studio else 1.
	v.glow(base,(.23+.45*w)*gauge,SILK,.56*w,1.12)
	# 印面四边停顿一拍，随青绶展开向外离散，始终不画范围圈。
	var edge:float=.46*size+.24*open*gauge
	var gap:float=.32*open*gauge
	for s:float in PAIR:
		var side:Vector3=e.side*s
		for t:float in PAIR:
			var fore:Vector3=e.dir*t
			var corner:=base+(side+fore)*edge
			v.line(corner-side*(edge-gap),corner,.063*gauge,RED,w,1.36)
			v.line(corner-fore*(edge-gap),corner,.063*gauge,RED,w,1.36)
		var start:Vector3=base+side*.454*size
		var p:=start
		for j in 7:
			var k:float=(j+1.)/7.
			var roll:=_out((u-.13*k-.023*(1.+s))*1.83) if e.phase=="release" else .0
			var curl:=k*5.74-roll*6.1+s*.61
			var q:Vector3=start+side*k*(.34+roll*2.63)+e.dir*(.34*sin(curl)*k-s*k*roll*.78)
			q.y+=k*(-.48+.46*cos(curl)+.88*roll)
			if e.studio:
				q=start+side*k*(.14+roll*.59)+e.dir*k*(.069*sin(curl)+.075*roll)
				q.y+=k*(-.31+.115*cos(curl)+.17*roll)-.12*sin(k*PI)
			var fade:float=w if e.phase=="cast" else 1.-smoothstep(.53+.23*k,1.,u)
			v.ribbon(p,q,(.13+.17*sin(PI*k))*gauge,JADE,.84*fade,6,open)
			v.line(p+UP*.079*gauge,q+UP*.079*gauge,.033*gauge,SILK,.84*fade,1.34)
			p=q
		if open>.0:
			var t:=sin(PI*u)
			v.item("paper",p,side*.77+UP*.38,.54*gauge,GOLD,t,s*(open*2.4-.71))
			v.glow(p,.24*gauge,SILK,t,1.34)


# 林冲。双手握点决定枪杆朝向，枪口实体和反击火星仍交给 spear77。
# 林冲的回马枪、满势和旧关三式沿用丈八枪标定。前手离杆时仍跟随刃口，
# 无标定的客串者只用自己的双手。这个采样只改当前画笔的两个显示点。
func _trace_shaft(v,e)->void:
	if e.studio or e.hero!="lin_chong" or not is_instance_valid(e.actor):return
	if not "art" in v or not is_instance_valid(v.art) or not "stage" in v.art:return
	var stage=v.art.stage
	if not is_instance_valid(stage) or not "people" in stage:return
	var model=stage.people.get(e.actor.entity_id)
	if not is_instance_valid(model) or not model.visible or not model.body or model.u!=e.actor:return
	e.polearm(model.body.rig)
	if e.weapon_tip==Vector3.ZERO:return
	if "host" in v.art and is_instance_valid(v.art.host) and not v.art.host.seen(e.planar(e.weapon_tip)):
		e.weapon_tip=Vector3.ZERO
		e.weapon_grip=Vector3.ZERO


func _spear_axis(e)->Vector3:
	if e.weapon_tip!=Vector3.ZERO and e.weapon_grip!=Vector3.ZERO:
		var rod:Vector3=e.weapon_tip-e.weapon_grip
		if rod.length_squared()>.01:return rod.normalized()
	var shaft:Vector3=e.left-e.hand
	return shaft.normalized() if shaft.length_squared()>.017 else e.dir


# 命中记录来自同一次战斗结算，只取明处的实际触点。切换视野后按位置取相位，
# 不能用“当前第几个”播随机动作，否则相邻目标一出画，留下的碎甲也会跳向。
func _pierce(v,e)->void:
	var direct:bool=e.id=="lin_thrust"
	var low:bool=e.id=="lin_storm"
	for i in mini(4,e.points.size()):
		var root:Vector3=e.points[i]
		var h:float=e.heights[i] if i<e.heights.size() else 1.05
		var salt:=fposmod(root.x*.382+root.z*.917,1.)
		var normal:Vector3=(root-e.origin).slide(UP).normalized()
		if normal.is_zero_approx():normal=e.dir
		var bearing:Vector3=e.dir if direct else (normal.cross(UP) if low else normal)
		var side:=bearing.cross(UP)
		var hit:=root+UP*h*(.56 if low else .91)
		var t:=_unit(e.age/(.25+.11*salt))
		if t>=1.:continue
		# 受击第一拍在受力面压出细亮边。刺枪贯出、横扫挑起、豹爪重压。
		var flash:=1.-smoothstep(.01,.52,t)
		var cut:Vector3=side*(.18+.23*_out(t))+UP*(.07 if low else .21)
		v.line(hit-cut,hit+cut,.055,STEEL,flash,1.34)
		var length_f:=.76+.49*salt
		var lateral:=.37 if salt<.5 else -.37
		var velocity:=bearing*length_f+side*lateral+UP*(2.46 if low else (1.41 if direct else .43))
		var point:=hit+velocity*t-UP*1.93*t*t
		if point.y<root.y+.067:continue
		var tail:=velocity-UP*3.86*t
		var tint:=STEEL if low else (BRASS if direct else GOLD)
		v.ribbon(hit.lerp(point,.26+.69*t),point,.124,tint,1.-t,0,t)
		if direct:
			v.item("scale",point,tail,.238,tint,1.-t*t,salt*TAU+t*9.1)
		elif low:
			v.line(point-tail*.073,point,.055,WHITE,1.-t*t,1.23)
		else:
			v.line(point-side*.16,point+side*.16,.066,GOLD,1.-t*t,1.37)


# 枪缨系在刃根下方。两束丝线随出枪绷直，松劲时一长一短甩回。
func _thrust_silk(v,knot:Vector3,d:Vector3,side:Vector3,up:Vector3,size:float,cast:bool,u:float)->void:
	var w:=smoothstep(.12,.57,u) if cast else 1.-smoothstep(.19,.58,u)
	if w<.01:return
	# 急停时根部先松、尾丝仍向后。回摆沿缨线传播，不让整簇红缨像硬片一样转动。
	var twist:=u*3.6 if cast else 3.6+u*14.
	for s:float in PAIR:
		var p:=knot+side*(s*.021*size)
		for j in 3:
			var f:float=(j+1.)/3.
			var lag:=f*(.108+.022*s)
			var t:=u-lag if cast else maxf(.0,u-lag)
			var pull:=smoothstep(.22,.86,t) if cast else 1.-smoothstep(.06,.38,t)
			var lash:=.0 if cast else sin(PI*_unit(t*2.4))
			var brake:=.0 if cast else _unit((t-.13)*2.94)
			var recoil:=sin(TAU*brake)*(1.-brake)
			var strand:=(.271+.044*s+.097*pull+.077*lash)*size
			var whip:=sin(twist-3.7*f+.72*s)*f*f
			var q:=knot-d*(strand*f*(.42+.44*pull+.16*lash-.54*recoil))
			q+=side*size*(s*(.021+f*(.107-.074*pull+.125*recoil))+.093*whip)
			q+=up*size*f*(-.202+.114*pull+.087*lash+.109*whip+.12*recoil)
			v.ribbon(p,q,(.077-.042*f)*size,RED.lerp(HOT,.17+.16*s*f),.87*w,6,u)
			p=q
	v.ribbon(knot-d*(.057*size),knot+d*(.031*size),.063*size,BRASS,.87*w,0,u)


func _thrust(v,e,u:float)->void:
	if e.phase not in ["cast","release"]:return
	# 最远的涡线已散，避免末帧重新沿整段枪路查询视野。
	if e.phase=="release" and e.age>.545:return
	# 取真实 Ritual 的两点，避免前掌松开时枪缨脱离枪身。无标定的借招者取双手。
	var d:=_spear_axis(e)
	var size:float=e.aim_height if e.studio else 1.
	var knot:Vector3=e.left+d*(.51*size) if e.studio else e.hand+d*1.14
	var tip:=knot+d*(.375*size)
	var shaft:Vector3=e.weapon_tip-e.weapon_grip
	if e.weapon_tip!=Vector3.ZERO and e.weapon_grip!=Vector3.ZERO and shaft.length_squared()>.01:
		var full:=shaft.length()
		d=shaft/full
		size=full/1.469
		tip=e.weapon_tip
		knot=tip-d*(.375*size)
	var side:=d.cross(UP if absf(d.y)<.97 else Vector3.RIGHT).normalized()
	var up:=side.cross(d)
	var cast:bool=e.phase=="cast"
	# 人物志与独立画笔没有战场视野。实战先查缨结，枪尖被遮时手部回退也不越界。
	var sight=null
	if not e.studio and "art" in v and is_instance_valid(v.art) and "host" in v.art:
		var host=v.art.host
		if is_instance_valid(host) and host.battle.fog:sight=host
	if not sight or sight.seen(e.planar(knot)):
		_thrust_silk(v,knot,d,side,up,size,cast,u)
	if cast:return

	# spear77 的枪锋在 145 ms 内二次减速，补充的气流沿同一前沿展开。
	# 真枪收回后，途中的气流留在释放方向。人物志只在实体刃口前后卷风。
	var age:float=e.age+.007
	var head:=_out(age/.145)
	var reach:float=maxf(.01,e.len)
	var root:Vector3=e.origin.lerp(e.end,.115)+UP*1.08
	var end:Vector3=e.end+UP*1.08
	var gauge:=1.
	var limit:=1.
	if e.studio:
		root=tip-d*(.72*size)
		end=tip+d*(.36*size)
		gauge=.29*size
	else:
		root=tip.lerp(root,smoothstep(.016,.147,age))
		d=e.dir
		side=e.side
		up=UP
		gauge=clampf(reach/16.25,.39,1.)
		if sight:
			# 与 spear77 一样沿中轴每 8 逻辑单位取样。两翼与三涡共享第一处暗格，
			# 离轴后再查各点，避免先穿过雾、再在远处的另一片亮格上续画。
			var a:Vector2=e.planar(e.origin)
			var b:Vector2=e.planar(e.end)
			var steps:=clampi(ceili(a.distance_to(b)/8.),1,96)
			for n in range(1,steps+1):
				if not sight.seen(a.lerp(b,float(n)/steps)):
					limit=float(n-1)/steps
					break
			if limit<=.115 or not sight.seen(e.planar(root)):return
	var lead:=_unit((head-.115)/.885)
	var pressure:=smoothstep(.025,.145,age)*(1.-smoothstep(.145,.355,age))
	var breath:=smoothstep(.0,.24,lead)*(1.-smoothstep(.19,.39,age))
	if breath>.005:
		for s:float in PAIR:
			var flank:=side*s
			var p:=root+flank*(.056*gauge)
			var rim:=p
			for j in range(1,7):
				var k:=float(j)/6.
				var span:=lead*k*(.936+.06*s)
				var q:=root.lerp(end,span)
				if not e.studio:q=v.ground(q,1.08)
				# 两翼一高一低，刃风先从杆侧张开，在枪锋后方收尖。
				var arch:=sin(PI*k)
				var bend:=sin(PI*k*(1.48+.29*s)-u*3.7)
				var lift:=arch*(.33*s+.22*bend+.21*pressure*s)+.15*k
				var span_side:=.057+arch*(.63+.39*pressure+.26*bend+.14*s)
				q+=(flank*span_side+up*lift)*gauge*lead
				if sight and ((q-e.origin).dot(d)>limit*reach or not sight.seen(e.planar(q)) \
						or not sight.seen(e.planar(p.lerp(q,.5)))):break
				var edge:=q+(up-flank)*(.07*arch*gauge)
				var width:=(.12+(.24+.13*pressure)*arch)*gauge
				v.ribbon(p,q,width,ICE.lerp(STEEL,k),.59*breath,4,u)
				if (s<.0 and j in [2,3]) or (s>.0 and j in [4,5]):
					v.ribbon(rim,edge,.111*gauge,STEEL,.56*breath,0,u)
				p=q
				rim=edge

	# 先掀起枪口左下的短涡，中途的长涡沿右侧翻起，最远一缕反卷后消散。
	# 每处只在锋线经过之后起卷，中央让给原生枪芒、扬尘和目标受击动作。
	for i in range(2 if e.studio else 3):
		var along:=.238 if i==0 else (.615 if i==1 else .856)
		if e.studio:along=.43+.39*i
		if along>limit:break
		var t:=age-.145*(1.-sqrt(1.-along))
		var f:=_unit(t/(.292+.081*i))
		if f<=.0 or f>=1.:continue
		var w:=smoothstep(.0,.13,f)*(1.-smoothstep(.27,1.,f))
		var swell:=_out(f*1.8)
		var flank:=side*(1. if i==1 else -1.)
		var axis:=(flank*(.97-.23*i)+up*(.14+.34*i)).normalized()
		var place:Vector3=root.lerp(end,along) if e.studio else v.ground(e.origin.lerp(e.end,along),1.03)
		var scale:=.73 if i==0 else (1. if i==1 else .79)
		var spread:=gauge*scale*(.31+.84*swell)
		# 气涡被枪头带出，减速后最远一股从外缘反卷，另两股顺势散开。
		var flow:=.79*_out(f)-(.72 if i==2 else .13)*f*f
		place+=flank*(.39+.39*swell)*gauge+d*(flow*gauge)
		place+=up*(.39*f-.11+.13*i)*gauge
		var p:=place
		var clear:=true
		for j in 7:
			var k:=float(j)/6.
			var angle:=-.92-.79*i+k*(4.61+.36*i)+f*(1.73+.29*i)
			if i==2:angle=-angle
			var r:=spread*(1.-.73*k)
			var q:=place+d*(r*(1.48*cos(angle)-.32*k))
			q+=axis*(r*.77*sin(angle))+up*(spread*.32*k)
			if sight and ((q-e.origin).dot(d)>limit*reach or not sight.seen(e.planar(q))):
				clear=false
				break
			if j>0:
				var hue:=ICE.lerp(STEEL,.24+.66*k)
				v.ribbon(p,q,(.33-.17*k)*spread,hue,w*(.82-.34*k),4,f)
			p=q
		if clear and i!=1:v.puff(p,spread*.39,ICE,w*.34,4,f)


func _guard(v,e,u:float)->void:
	if e.phase=="cast":
		var d:=_spear_axis(e)
		var clamp_grip:=smoothstep(.11,.73,u)
		var pivot_hand:Vector3=e.weapon_grip if e.weapon_grip!=Vector3.ZERO else e.hand
		var forward:Vector3=pivot_hand+d*.57 if e.weapon_grip!=Vector3.ZERO else e.left
		var point:Vector3=forward.lerp(pivot_hand,clamp_grip)
		var w:=sin(u*PI*.93)
		v.line(point-d*.31,point+d*.12,.057,WHITE,w,1.47)
		v.glow(point,.226,ICE,w,1.3)
		for s:float in PAIR:
			var a:Vector3=pivot_hand+e.side*(.069*s)
			var b:Vector3=a-d*(.46+.28*clamp_grip)-UP*(.14+.31*clamp_grip)
			v.ribbon(a,b,.106,ICE,w*.73,0,u)
			v.line(b,b+UP*.14*s,.038,STEEL,w,1.26)
		return
	if e.phase!="release":return
	# 回马枪只在受击时反刺。撤步沾地后尘迹留在旧脚点，石屑沿枪尾扫过的切线飞离。
	var fade:=1.-smoothstep(.26,1.,u)
	if fade<.005:return
	var move:=_out(.026+.974*u*2.17)
	var prev:=Vector3.ZERO
	for j in 8:
		var k:=j/7.
		var progress:=minf(move,k)
		var a:=.39+1.78*progress
		var ray:Vector3=e.side*cos(a)-e.dir*sin(a)
		var release_at:=maxf(.0,(.974-sqrt(1.-k))/(.974*2.17))
		var t:=_unit((u-release_at)/(.57-.19*k))
		var p:Vector3=v.ground(e.origin+ray*(.94+.75*progress+.22*t),.094+.28*t)
		if j>0:
			var edge:=.24+.36*sin(PI*progress)+.34*t
			v.ribbon(prev,p,edge,SOIL,(.33+.62*progress)*fade,1,t)
			var glint:=(1.-smoothstep(.0,.52,t))*fade
			if glint>.01:v.ribbon(prev+UP*.13,p+UP*.13,.18,STEEL,glint*.91,0,t)
		if j%2==1 and t>.0:
			var drift:Vector3=(-e.side*sin(a)-e.dir*cos(a))*.52+ray*.26
			var chip:=p+drift*_out(t)
			chip.y+=1.53*t*(1.-t)-.28*t
			v.item("stone",chip,drift+UP*(1.-2.*t),.18+.094*k,SOIL,fade,a+7.*t)
			v.puff(p+drift*.48*t,.43+.71*t,DUST,.66*fade,1,t)
		prev=p
		if move<=k:break
	var shaft:=_spear_axis(e)
	var pivot:Vector3=(e.weapon_grip if e.weapon_grip!=Vector3.ZERO else e.hand)-shaft*.32
	var pressure:=sin(PI*move)
	v.line(pivot-shaft*.29,pivot+shaft*.33,.075,ICE,pressure,1.24)
	v.puff(pivot,.67,STEEL,pressure,0,u)


func _grip(v,e,u:float)->void:
	if e.phase!="passive":return
	var aim:=_spear_axis(e)
	var focus:Vector3=e.left+aim*.14
	var flash:=smoothstep(.56,.74,u)*(1.-smoothstep(.76,1.,u))
	if e.studio:
		# 近景前掌包住枪杆，三道劲风从掌外起，在枪缨前一节拧合。
		aim=e.dir.lerp(aim,.11).normalized()
		var normal:=UP.cross(aim).normalized()
		var crest:=aim.cross(normal)
		focus=e.left+aim*(.56*e.aim_height)
		for j in 3:
			var t:=_unit((u-j*.087)*1.31)
			if t<=0. or t>=1.:continue
			var a:=j*TAU/3.+t*2.72
			var bend:Vector3=(crest*cos(a)+normal*sin(a))*(1.-t)*.16
			var p:Vector3=(e.left+aim*.27).lerp(focus,t)+bend
			var q:=p-(aim-bend*2.)*(.047+.073*t)
			v.line(q,p,.017,STEEL,sin(PI*t),1.34)
			v.ribbon(q-aim*.051,p,.063,ICE,.67*sin(PI*t),0,t)
		v.glow(focus,.092,WHITE,flash,1.42)
		v.line(focus-crest*.08,focus+crest*.08,.016,SILK,flash,1.23)
		return
	# 握枪线会随攻击俯仰。用杆身法平面而非世界水平面，拖尾取螺线切向。
	var normal:=UP.cross(aim).normalized()
	if normal.length_squared()<.1:normal=e.side
	var crest:=aim.cross(normal)
	var origin:Vector3=e.hand-aim*.43
	if e.weapon_grip!=Vector3.ZERO:
		origin=e.weapon_grip-aim*.34
		focus=e.weapon_grip.lerp(e.weapon_tip,.58)
	if e.trigger=="spear":
		# 满势才有回劲，习得被动时不会误报一次命中。青钢沿枪脊回到后手。
		var draw:=smoothstep(.43,.94,u)
		var spine:Vector3=e.weapon_tip if e.weapon_tip!=Vector3.ZERO else focus+aim*.49
		var base:Vector3=e.weapon_grip if e.weapon_grip!=Vector3.ZERO else e.hand
		var bead:Vector3=spine.lerp(base,draw)
		var force:=sin(PI*draw)
		v.line(bead,bead+aim*.39,.061,JADE,force,1.19)
		v.glow(bead,.154,SILK,force,1.22)
	var along:=focus-origin
	for j in 3:
		var t:=_unit((u-j*.087)*1.31)
		if t<=0. or t>=1.:continue
		var a:=j*TAU/3.+t*2.72
		var radial:=crest*cos(a)+normal*sin(a)
		var radius:=.33*(1.-t)
		var p:=origin+along*t+radial*radius
		var tangent:=(along-radial*.33+radial.cross(aim)*(2.72*radius)).normalized()
		var q:=p-tangent*(.16+.27*t)
		var alpha:=sin(PI*t)
		v.line(q,p,.057,STEEL,alpha,1.34)
		v.ribbon(q-tangent*.19,p,.19,ICE,.67*alpha,0,t)
	v.glow(focus,.26,WHITE,flash,1.42)
	v.line(focus-crest*.31,focus+crest*.32,.04,SILK,flash,1.23)


func _challenge(v,e,u:float)->void:
	# 仅在被点名的敌将身后立两柄礼枪。原来的突进、制动尘与双人指向仍清晰可见。
	var cross_amount:float
	var lift:float
	var fade:float
	var tremor:float
	var wind:float
	if e.phase=="cast":
		cross_amount=smoothstep(.13,1.,u)
		lift=.68*(1.-_out(u))
		fade=smoothstep(.02,.44,u)
		tremor=0.
		wind=.32*u
	elif e.phase=="release":
		cross_amount=1.-smoothstep(.19,.52,u)
		lift=.71*smoothstep(.59,1.,u)
		fade=1.-smoothstep(.54,.95,u)
		tremor=sin(39.*u)*exp(-6.*u)
		wind=.32+.68*_out(u)
	else:
		return
	var rail:Vector3=(e.side-e.dir*.62).normalized()
	var stand:Vector3=e.target+e.dir*.88
	var span:=4.01
	var spread:=1.69
	var gauge:=.39 if e.studio else 1.
	if e.studio:
		# 礼枪立于武将身后，开合时枪尾落在台内，刃根于发冠上方交击。
		rail=(e.side*.883+e.dir*.47).normalized()
		stand=e.origin+(e.side*.47-e.dir*.883)*.58
		lift*=.43
		span=3.2
		spread=.92
	# 两支枪的锋口错开一个刃厚，坡面取两处真实高程求交点，枪杆全程等长。
	var normal:=rail.cross(UP)
	var offset:=rail*spread+normal*(.076*gauge)
	var lower:Vector3=v.ground(stand-offset,.073+lift)
	var upper:Vector3=v.ground(stand+offset,.073+lift)
	var hinge:=lower.lerp(upper,.5)
	var neck:=span*.774
	hinge.y=minf(hinge.y+sqrt(neck*neck-spread*spread),minf(lower.y,upper.y)+sqrt(span*span-spread*spread)-.09)
	var unstuck:=.157 if e.studio else .47
	for s:float in PAIR:
		var side:=rail*s
		var hue:=GOLD if s>0. else RED
		var butt:=upper if s>0. else lower
		var rise:=maxf(.67,hinge.y-butt.y)
		var close:=-spread*span/sqrt(rise*rise+spread*spread)
		var lateral:=lerpf(unstuck,close,cross_amount)+.117*gauge*tremor
		lateral=clampf(lateral,-.992*span,.992*span)
		# 枪尾是转轴，水平张合时不伸缩枪杆。交点落在两支枪的刃根处。
		var tip:Vector3=butt+side*lateral+UP*sqrt(span*span-lateral*lateral)
		var d:=butt.direction_to(tip)
		var root:=tip-d*(span*.226)
		if e.studio:
			var x:=UP.cross(rail).cross(d).normalized().rotated(d,.49*s)
			v.prop("spear",butt.lerp(tip,.5),Basis(x*2.18,d.cross(x)*2.18,d*span),hue,fade)
			v.line(tip-d*.5,tip,.027,SILK,.81*fade,1.22)
			v.line(butt+d*.15,root,.014,hue,.49*fade,.96)
		else:
			var x:=normal.cross(d).normalized().rotated(d,.49*s)
			v.prop("spear",butt.lerp(tip,.5),Basis(x*span,d.cross(x)*span,d*span),hue,fade)
			v.line(tip-d*.62,tip,.077,SILK,.92*fade,1.22)
			v.line(butt+d*.19,tip-d*.84,.044,hue,.71*fade,.96)
		v.glow(tip,.105 if e.studio else .19,hue,.91*fade,1.19)
		var p:=root
		for j in 6:
			var k:float=(j+1.)/6.
			var wave:=k*4.3-wind*8.9+s
			var q:Vector3=root+side*k*(1.18+.86*(1.-cross_amount))+e.dir*k*(.27+.24*sin(wave))
			var recoil:=maxf(.0,u-.081*k) if e.phase=="release" else .0
			var ripple:=sin(39.*recoil)*exp(-6.*recoil)
			q.y+=k*(.37*cos(wave)-.79+.74*ripple)
			if e.studio:
				q=root+side*k*(.41+.12*(1.-cross_amount))+e.dir*k*(.11+.09*sin(wave))
				q.y+=k*(.14*cos(wave)-.37+.27*ripple)
			v.ribbon(p,q,(.33-.133*k)*gauge,hue,.97*fade,6,wind)
			v.line(p+UP*.066*gauge,q+UP*.066*gauge,.029*gauge,SILK,.74*fade,1.23)
			p=q
		if e.phase=="release":
			# 挑枪时尘脚仍留在原落点，不能随腾空的杆尾升起。
			var seat:=butt-UP*lift
			var skid:=seat+side*_out(u*2.4)*.49*gauge
			v.puff(skid+UP*u*.14*gauge,(.43+.94*u)*gauge,DUST,.47*fade,1,u)
			v.ribbon(seat,skid,.18*gauge,SOIL,fade*.68,1,u)
			var snap:=1.-smoothstep(.0,.34,u)
			v.line(hinge,hinge+side*(.87+.62*u)*gauge+UP*(.29*s)*gauge,.071*gauge,SILK,snap,1.34)
	if e.phase=="release" and u<.38:
		var heat:=1.-smoothstep(.013,.38,u)
		v.glow(hinge,.37*gauge,SILK,heat,1.51)
		for j in 5:
			var speed:Vector3=e.side*(5.*sin(PHI*j))+UP*(1.7+cos(j*4.)*2.9)
			if e.studio:speed=rail*(5.*sin(PHI*j))+UP*(1.7+cos(j*4.)*2.9)
			var head:=hinge+speed*(u+.017)*gauge-UP*(4.07*u*u)*gauge
			v.line(head-(speed-UP*8.14*u)*.064*gauge,head,.045*gauge,GOLD,heat,1.41)


func _leopard(v,e,u:float)->void:
	if e.phase=="cast":
		var axis:=_spear_axis(e)
		for i in range(-1,2):
			var hand:Vector3=e.weapon_grip if e.weapon_grip!=Vector3.ZERO else e.hand
			var blade:Vector3=e.weapon_tip-axis*.39 if e.weapon_tip!=Vector3.ZERO else e.left
			var start:Vector3=hand-axis*(.58-.33*u)+UP*.21*i+e.side*.23*i
			var tip:Vector3=blade+axis*(.14+.47*_out(u))+e.side*.053*i
			v.ribbon(start,tip,.113,BRASS,sin(PI*u*.85),4,u)
			v.line(tip-axis*.3,tip,.053,GOLD,u,1.12)
		return
	if e.phase!="release":return
	var front:=_out(.2+u*2.71)
	var w:=1.-smoothstep(.25,.83,u)
	for i in range(-1,2):
		var last:=Vector3.ZERO
		for j in 5:
			var t:=clampf(front-(4-j)*.135,.0,1.)
			var slip:float=e.r*(.164*i+.29*sin(PI*t)-.139)
			var along:float=e.r*(.94*t-.12*absf(i))
			var q:Vector3=v.ground(e.origin+e.dir*along+e.side*slip,.12+1.27*(1.-t*t))
			if j>0:
				var weight:=.047+.124*sin(PI*j*.19)
				v.ribbon(last,q,weight*1.39,INK,w*.78,4,u)
				v.line(last+UP*.03,q+UP*.03,weight*.72,GOLD,w,1.53)
			last=q
		var earth:Vector3=last+e.side*(i*.34*u)+UP*(.31*u-1.27*(1.-front*front))
		var grit:=sin(PI*u)*smoothstep(.46,.92,front)
		v.puff(earth,.53+.81*u,DUST,.67*grit,1,u)
		v.item("chunk",earth+UP*1.9*u*(1.-u),e.dir+UP*sin(u*7.),.24,SOIL,grit,i+u*11.)


func _low_sweep(v,e,u:float)->void:
	if e.phase=="cast":
		var d:=_spear_axis(e)
		var a:Vector3=e.weapon_tip if e.weapon_tip!=Vector3.ZERO else e.left+d*.83
		var b:Vector3=v.ground(a+e.side*.31,.06)
		v.ribbon(a,b,.21,STEEL,u*.69,4,u)
		v.glow(b,.26,ICE,u,1.17)
		for j in 4:
			var q:Vector3=b+e.dir*(.39+.21*j)+e.side*sin(j*4.)*.28
			v.line(q,q.lerp(b,u),.048,STEEL,sin(PI*u),1.32)
		return
	if e.phase!="release":return
	var f:=_out(.09+1.51*u)
	var fade:=1.-smoothstep(.18,.88,u)
	var angle:=atan2(e.dir.z,e.dir.x)+TAU*f
	var origin:Vector3=e.origin+UP*.54
	var r:float=e.r*(.53+.45*_out(u*4.9))
	# 宽刃只作后方背光，首锋由随枪路起伏的窄银丝勾出，避免遮住近身将士。
	v.arc(origin,angle,r,ICE,.059,.29*fade,.83)
	for i in 2:
		var direction:=angle+PI*i
		var prev:=Vector3.ZERO
		for n in 12:
			var k:=n/11.
			var d:Vector3=v.axis(direction-(1.-k)*2.23)
			var q:=origin+d*r*(.93+.046*k-.03*i)+UP*(.26*sin(PI*k)+.11*i)
			if n>0:
				var bias:=sin(PI*k*.82)
				v.ribbon(prev,q,.17+.28*bias,STEEL,fade*bias*(.97-.23*i),0,u)
			prev=q
	for j in 10:
		var t:=_unit((u-.025*(j%5))*1.21)
		if t<=0. or t>=1.:continue
		var d:Vector3=v.axis(j*.6283+e.seed)
		var tangent:=Vector3(-d.z,0.,d.x)
		var base:Vector3=v.ground(e.origin+d*e.r*(.56+.32*_out(t))+tangent*1.23*t,.074)
		var hop:=sin(PI*minf(1.,t*1.47))*.51+sin(PI*_unit((t-.68)/.32))*.116
		var p:=base+UP*hop*(.71+.44*cos(j))
		v.item("stone",p,tangent+UP*cos(j+t*7.),.18+.11*absf(sin(j)),SOIL,1.-t*t,j+t*12.)
		if j%2==0:v.ribbon(base-tangent*.72,base,.39+.26*t,DUST,(1.-t)*.61,1,t)


func _drill(v,e,u:float)->void:
	if e.phase!="passive":return
	var d:=_spear_axis(e)
	var end:Vector3=e.weapon_tip if e.weapon_tip!=Vector3.ZERO else e.hand+d*1.55
	var x:=d.cross(UP if absf(d.y)<.96 else Vector3.RIGHT).normalized()
	var y:=x.cross(d)
	var w:=sin(PI*u)
	var p:=end-d*.79
	for j in 7:
		var k:float=(j+1.)/7.
		var a:=k*5.4+u*6.1
		var q:Vector3=end-d*(.79-.68*k)+(y*cos(a)+x*sin(a))*.39*sin(k*PI)
		v.ribbon(p,q,.17,RED,w,6,u)
		if j<4:v.line(p+UP*.073,q+UP*.073,.046,HOT,w,1.14)
		p=q
	v.line(end-d*.37,end+d*.13,.061,STEEL,w,1.31)
	v.line(end-y*.32*w,end+y*.32*w,.058,WHITE,w,1.43)
	v.puff(end,.81,ICE,w,0,u)


# 穿杨是水平贯出，箭雨取箭簇的真实下坠方向。这里只在首击处压出一瞬
# 受力和脱羽，后续落地箭由 fletching77 自己收尾，不再报第二次命中。
func _quill_hit(v,e)->void:
	var rain:bool=e.id=="hua_rain"
	for i in mini(4,e.points.size()):
		var at:Vector3=e.points[i]
		var h:float=e.heights[i] if i<e.heights.size() else 1.05
		var salt:=fposmod(at.x*.632+at.z*.381,1.)
		var t:=_unit(e.age/(.26+.11*salt))
		if t>=1.:continue
		var axis:Vector3=e.dir
		if rain:
			var pull:Vector3=(at-e.target).slide(UP)
			axis=(Vector3(12.7,-36.,5.3)+pull*.336).normalized()
		var side:=axis.cross(UP).normalized()
		if salt<.5:side=-side
		var hit:=at+UP*h
		var flash:=1.-smoothstep(.03,.55,t)
		var heat:=HOT if rain else JADE
		var rim:=hit+axis*.19
		v.ribbon(hit-axis*(.36-.22*t),rim,.167,heat,flash,3 if rain else 0,t)
		var bend:=sin(PI*t)
		var rise:=.27+.37*salt
		var off:=side*(.69*_out(t))+UP*(rise*bend-.35*t*t)
		var feather:=rim+axis*(.21+.43*salt)*t+off
		feather.y=maxf(feather.y,at.y+.12)
		v.item("feather",feather,side+UP*(.91-2.26*t),.34+.17*salt,JADE,1.-t*t,salt+t*7.3)
		v.line(rim,feather,.048,SILK,flash,1.37)


# 花荣。箭和准星交给原箭技，羽片、弦振与折柳各用自己的速度。
func _sky_step(v,e,u:float)->void:
	if e.phase=="cast":
		for i in 6:
			var d:Vector3=v.axis(i*PHI)
			var t:=_unit(u*1.28-i*.044)
			var p:Vector3=v.ground(e.pos+d*(.98-.66*t),.24+.26*t+.29*sin(PI*t))
			var aim:Vector3=(e.dir*(.19+.73*t)+UP*(.91-t)-d*.17).normalized()
			v.item("feather",p,aim,.54+.17*t,JADE,sin(PI*t*.91),i+t*2.65)
			v.line(p-aim*.31,p,.036,WHITE,t,1.14)
		return
	if e.phase!="release":return
	# 只在起落两端留下回风。旧版穿云箭的沿途伤害已取消。
	var departure:bool=e.origin.distance_squared_to(e.target)>.09
	for j in 2:
		if j==0 and not departure:continue
		var base:Vector3=e.origin if j==0 else e.target
		for i in range(-2,3):
			var f:=_unit((e.age-.016*absf(i))/(.59+.16*j))
			if f>=1.:continue
			var side:Vector3=e.side*(i*.5)
			var offset:Vector3
			var axis:Vector3
			var turn:float
			var trace:Vector3
			if j==0:
				turn=2.43*f+i*1.51
				var d:Vector3=v.axis(turn)
				var r:=.37+1.42*f
				offset=d*r-e.dir*(.19+.76*f)+UP*(.49+1.98*f-1.37*f*f)
				trace=(d*1.42+d.cross(UP)*(2.43*r)-e.dir*.76+UP*(1.98-2.74*f)).normalized()
				axis=(trace+UP*(.11*sin(turn*1.67))).normalized()
			else:
				# 羽扇先压低、外展，再轻轻飘起。羽片翻面与气流切向分开。
				var seat:=smoothstep(.0,.16,f)
				var rise:=smoothstep(.16,.84,f)
				turn=3.77*f+i*1.07+.38*sin(9.1*f+i)
				offset=side*(.62+2.14*_out(f))-e.dir*(.57+.93*f-.058*i*i)
				offset.y=.47-.26*seat+(1.16+.41*cos(i))*rise
				axis=(side-e.dir*.79+UP*(.21-.38*seat+1.36*rise)).normalized()
				trace=(side*(4.28*(1.-f))-e.dir*.93+UP*(2.1*sin(PI*rise)-.29*(1.-seat))).normalized()
			var p:Vector3=v.ground(base+offset,offset.y)
			var w:=(.39+.61*smoothstep(0.,.15,f))*(1.-smoothstep(.41,1.,f))
			var size:=.74+.27*sin(PI*f)
			v.item("feather",p,axis,size,JADE,w,turn*.66)
			v.line(p-axis*(size*.42),p+axis*(size*.33),.057,SILK,w*.88,1.16)
			if j==1:
				# 着地先压低足风再升羽，削掉本会钻入斜坡的风尾。只在落地点留下短痕。
				var from:=p-trace*.82
				from.y=maxf(from.y,p.y-offset.y+.061)
				v.ribbon(from,p,.27,JADE,w*.82,4,f)
				if absf(i)==1 and f<.44:
					var toe:=p-UP*(offset.y-.071)
					var slip:Vector3=(e.dir*.59-side*.47)*_out(f*4.7)
					v.ribbon(toe-slip,toe,.19,ICE,.68*(1.-smoothstep(.13,.44,f)),2,f)
			else:v.ribbon(p-trace*.77,p,.25,ICE,w*.67,0,f)


func _arrow_rain(v,e,u:float)->void:
	if e.phase=="cast":
		var tilt:Vector3=(e.dir+UP*.64).normalized()
		var flight:float=ShotClock.QUICK_FLIGHT-e.duration+e.age
		var recoil:=.0 if e.studio else sin(PI*_unit(flight/.103))
		var w:=sin(PI*u*.86)
		if not e.studio:
			# 手上实箭消失后，领箭沿弓口上扬，箭群稍后落到瞄准处。
			if flight>=.0 and flight<.09:
				var t:=flight/.09
				var stem:Vector3=e.left+tilt*(.055+t*2.49)
				var strength:=1.-smoothstep(.46,1.,t)
				v.item("arrow",stem+tilt*.39,tilt,.78,STEEL,strength,t*.4)
				v.line(stem-tilt*(.1+.54*t),stem,.028,SILK,.77*strength,1.5)
		for s:float in PAIR:
			var p:Vector3=e.left+e.side*.09*s
			for j in 4:
				var k:float=(j+1.)/4.
				var q:Vector3=e.left+tilt*k*(.59+1.31*u)+e.side*k*s*(.24+.31*u)
				q+=UP*k*k*.47+e.side*(s*recoil*k*.16)-tilt*((1.-k)*.28*recoil)
				v.ribbon(p,q,.083+.043*k,JADE,w*.74,4,u)
				p=q
			v.line(p-tilt*.37,p,.037,SILK,w,1.35)
		return
	if e.phase!="release":return
	# 取 fletching77.Fall.cluster 的首排五支实箭，共用散布、入射方向和延迟。
	# 通用画笔将地面抬到 .018 米，不能直接拿它判断水陆。实战读取箭矢使用的同一片底床。
	var host=null
	if not e.studio and "art" in v and is_instance_valid(v.art) and "host" in v.art:
		if is_instance_valid(v.art.host) and "region" in v.art.host:host=v.art.host
	var spin:=fposmod((e.target.x*.147+e.target.z*.272)*16.,TAU)
	var yaw:=.21*sin(spin)
	var size:=.48 if e.studio else 1.
	var air:=Vector3(.426,.0,.197)*size
	for i:int in [0,3,5,8,11]:
		var seed:=fposmod(sin(float(i+2)*15.017+spin)*145.813,1.)
		var age:float=e.age-(.0 if i==0 else .071*seed)
		if age<0.:continue
		var t:=_unit(age/(.67+.23*seed))
		if t>=1.:continue
		var offset:Vector3=v.axis(i*PHI+spin)*sqrt(float(i)/13.)*e.r*.917
		var foot:Vector3=e.target+offset
		var wet:=false
		if host:
			var at:Vector2=e.planar(foot)
			if host.battle.fog and not host.seen(at):continue
			foot=host.region.world(at)
			wet=foot.y<=.001 and host.region.field.ground(at/16.)<-.021
			foot.y=.0 if wet else maxf(.018,foot.y)
		elif not e.studio:
			foot=v.ground(foot)
			wet=foot.y<=.001
		var heading:=Vector2(.923,.386).rotated(.34*(seed-.5)+yaw)
		var dir:=Vector3(heading.x,.0,heading.y)
		if not e.studio and i!=0:
			var salt:=fposmod(cos(1.7+i*23.114-spin)*198.221,1.)
			dir=(dir*(11.2+5.3*salt)+offset*.336).normalized()
		var stem:=foot+UP*(.062*size)
		if wet:
			# 水面只留单侧撇开的水舌和水珠，落水后不再冒烟。
			var splash:=_unit(age/(.31+.09*seed))
			if splash>=1.:continue
			var bead:=stem+dir*((.31+.12*seed)*splash)+UP*(1.38*splash*(1.-splash))
			var w:=1.-splash*splash
			var trailing:=_unit((splash-.31)/.69)
			var neck:=stem.lerp(bead,trailing)
			v.ribbon(neck,bead,.29,STEEL,.67*w,2,splash)
			v.line(bead,bead+(dir*.044+UP*(.13-.24*splash)),.041,WHITE,w*.76,.85)
			# 水舌断开的重珠落在来向的另一侧，第二小圈水纹只从珠子回落处散开。
			var side:=dir.cross(UP)
			var land:=stem+(dir*.37+side*(.33-.71*seed))
			if splash<.63:
				var drop:=splash/.63
				var back:=stem.lerp(land,drop)+UP*(.97*drop*(1.-drop))
				v.line(back,back+UP*(.093-.04*drop),.05,ICE,w,.95)
			else:
				var spread:=(splash-.63)/.37
				v.arc(land,seed*TAU,.098+.33*_out(spread),STEEL,.0,.61*(1.-spread),.72)
			continue
		var w:=1.-smoothstep(.37,1.,t)
		var burn:=1.-smoothstep(.07,.59,t)
		v.glow(stem,.28*(1.-t*.6)*size,HOT,w*(.56+.44*burn),1.32)
		var tip:=stem+UP*((.16+1.21*_out(t))*size)+air*t*t+dir*(.12*size*t)
		v.ribbon(stem,tip,(.24+.36*t)*size,SOIL,.77*w,1,t)
		if burn<.008:continue
		var kick:=_unit(t/.59)
		var slip:=dir*(.38+.31*seed)
		var spark:=stem+(slip*kick+UP*(1.58*kick*(1.-kick)))*size
		var tail:=spark-(slip+UP*(1.58-3.16*kick))*minf(.11,kick)*size
		v.line(tail,spark,.067*size,HOT,.89*burn,1.39)
		v.glow(spark,.077*size,SILK,burn,1.32)


func _pin(v,e,u:float)->void:
	if e.phase=="cast":
		# 实箭在结算前 .151 秒已离弦，放手后的弦颤衰减，不再造一支箭。
		var left:float=e.duration*(1.-u)
		var slack:=.0 if e.studio else maxf(.0,ShotClock.QUICK_FLIGHT-left)
		var pull:=smoothstep(.0,.44,u)
		var tremor:=.31*sin(slack*94.)*exp(-14.*slack)
		var center:Vector3=e.hand.lerp(e.left,.11+.79*smoothstep(.0,.042,slack))+e.dir*tremor
		var w:=pull*(1.-smoothstep(.071,.151,slack))
		var slope:Vector3=(UP-e.side*.47).normalized()
		for s:float in PAIR:
			var nock:Vector3=e.left-e.dir*.142+slope*.58*s
			v.line(nock,center,.026,WHITE,w,1.39)
			v.ribbon(nock,center,.093,ICE,w*.81,0,u)
			v.glow(nock,.09,ICE,w,1.3)
		return
	if e.phase!="release":return
	var w:=1.-smoothstep(.48,1.,u)
	var gauge:=.291 if e.studio else 1.
	for s:float in PAIR:
		var delay:=.0 if s>0. else .057
		var cinch:=smoothstep(delay,.278+delay,u)
		var settle:=maxf(.0,u-.278-delay)
		var shake:=sin(32.*settle)*exp(-7.1*settle)
		var d:Vector3=(e.side*s+e.dir*.92).normalized()
		var span:=1.18*gauge
		var anchor:Vector3=v.ground(e.target+d*span,.105)
		var notch:Vector3=v.ground(e.target-d*span,.105)
		# 击中即锁住地表，松量只在绳身里消失。绳端落在铁扣最内侧的弧边。
		var size:=.31 if e.studio else .47
		var start:=anchor-d*(size*.431)
		var stop:=notch+d*(size*.431)
		var p:=start
		var high:=.39+.47*(1.-cinch)-.108*shake+.08*s
		var bow:=s*(.42*(1.-cinch)-.13*shake)*gauge
		for j in 6:
			var f:float=(j+1.)/6.
			var arc:=sin(PI*f)
			var q:=start.lerp(stop,f)
			q+=e.side*(arc*bow)
			q.y+=arc*high
			v.cord(p,q,.173,Color("429ebe"),.96*w,u)
			v.line(p+UP*.047,q+UP*.047,.043,WHITE,(.64+.19*cinch)*w,1.21)
			p=q
		v.item("link",anchor,d,size,STEEL,w,s*(.41+.21*shake))
		v.item("link",notch,-d,size,IRON,w,-s*(.41+.21*shake))
		var bite:=smoothstep(.04,.32,cinch)*(1.-smoothstep(.31,1.,cinch))
		v.line(notch,notch+UP*.27*gauge-d*.12*gauge,.061,SILK,bite,1.29)
		v.puff(notch,.49*gauge,ICE,w*(1.-cinch*.51),0,u)
		v.glow(anchor,.23*gauge,ICE,w*(.64+.36*bite),1.21)


func _willow(v,e,u:float)->void:
	# 杨枝以箭路为断口。上半枝回挑，下半枝随箭势滑出，叶片在断后才脱枝。
	var mark:Vector3=e.target+UP*e.aim_height
	var settle:float
	var fall:float
	var fade:float
	var press:float
	if e.phase=="cast":
		settle=smoothstep(.16,.73,u)
		fall=0.
		fade=smoothstep(.09,.37,u)
		press=sin(u*PI)
	elif e.phase=="release":
		settle=1.
		fall=u
		fade=1.-smoothstep(.34,.88,u)
		press=0.
	else:
		return
	var twig:Vector3=(UP+e.side*.39-e.dir*.23).normalized()
	# 箭身由 Rituals 演示。以真实命中点为断面，裂口先弹开，弯曲顺着枝梢传到叶柄。
	var kick:=_out(fall*4.2)
	var relax:=sin(fall*25.)*exp(-6.7*fall)
	var gravity:=fall*fall
	var floor_y:float=e.target.y+.055
	for s:float in PAIR:
		var start:Vector3=mark+e.side*.98*(1.-settle)
		start+=e.dir*(.69*kick+.98*fall)+e.side*(s*(1.13*_out(fall*1.76)+.19*relax))
		start.y=maxf(floor_y,start.y+.46*s*kick+1.17*fall-2.15*gravity)
		var d:Vector3=twig.rotated(e.dir,s*(fall*2.5+.27*relax))
		var surface:=floor_y
		if not e.studio and fall>.15:
			# 断枝随箭向前抛，到坡上时先触坡的一段托住枝身。
			surface=v.ground(start,.055).y
			start.y=maxf(start.y,surface)
		var p:=start
		for j in 4:
			var k:float=(j+1.)/4.
			var curve:Vector3=e.side*(.31*k*k+.087*sin(PI*k)*s+.24*press*k)
			var bend:=sin(26.*fall-2.3*k)*kick*(1.-fall)
			curve+=e.dir*(k*k*(-.37*relax+.19*bend))
			var q:Vector3=start+d*s*k*(.72+.4*settle)+curve
			q.y=maxf(surface,q.y)
			var signum:=1. if j%2==0 else -1.
			var leaf:Vector3=(e.side*signum*(.75+.23*k)-UP*(.48+.27*k)+e.dir*(.31+.16*press)).normalized()
			var loose:=_unit((fall-.036*j)*1.14)
			leaf=leaf.rotated(e.dir,signum*loose*(3.1+.71*j))
			var flutter:Vector3=e.dir*(1.04+.23*j)*_out(loose)+e.side*(signum*1.24*loose)
			flutter.y=2.27*loose*(1.-loose)+.21*sin(loose*11.+j)*loose
			var leaf_center:=q+leaf*.34+flutter
			leaf_center.y=maxf(leaf_center.y,surface+absf(leaf.y)*(.39+.13*k))
			var w:=fade if fall==0. else 1.-smoothstep(.56,1.,loose)
			v.line(p,q,.084-.029*k,Color("9e854b"),fade,.79)
			v.item("leaf",leaf_center,leaf,.79+.27*k,Color("497329") if e.studio else MOSS,w,s*(.43+loose*8.7))
			v.line(leaf_center-leaf*.37,leaf_center+leaf*.33,.047,JADE,.91*w,1.14)
			p=q
		if fall>.0 and fall<.61:
			var w:=1.-smoothstep(.13,.61,fall)
			v.line(start,start+d*.18*s,.074,SILK,w,1.45)
			v.ribbon(mark.lerp(start,fall),start,.26,GOLD,w*.87,0,fall)
			# 先拉丝再崩断，裂瓣沿木纹翻卷，飞出的碎木不会追随箭身。
			var splinter:Vector3=mark+e.dir*(3.31*fall)+e.side*(s*1.17*fall)
			splinter.y+=fall*(.81+.59*s)-3.73*gravity
			if splinter.y>surface+.067:
				var chip:=d.rotated(e.dir,s*(fall*8.9))
				v.item("chunk",splinter,chip,.31,BRASS,w,4.9*fall,.41)
				v.line(splinter-chip*.123,splinter+chip*.123,.029,SILK,w,1.14)
			for i in 3:
				var flight:Vector3=e.dir*(2.2+.86*i)+e.side*(s*(1.76-.31*i))+UP*(.49+1.06*i)
				var q:=mark+flight*fall-UP*4.7*gravity
				if q.y<floor_y:continue
				var tail:=q-(flight-UP*(9.4*fall))*minf(.061,fall)
				v.line(tail,q,.044,SILK if i==1 else GOLD,w,1.27)


func _straight_shot(v,e,u:float)->void:
	if e.phase=="cast":
		var point:Vector3=e.left+e.dir*(.43*u)
		for s:float in PAIR:
			var p:Vector3=point+e.side*s*(.12+.54*(1.-u))
			v.item("feather",p,e.dir,.54,JADE,sin(PI*u*.91),s*(1.-u))
			v.line(p-e.dir*.71,p,.041,WHITE,u,1.24)
		return
	if e.phase!="release":return
	# ArrowShotFx 的轨迹仍在播放，只补一个沿箭路贯出的窄气孔。
	var hit:Vector3=e.target+UP*.97
	var f:=_out(u*2.07)
	var w:=1.-smoothstep(.19,.89,u)
	for j in 6:
		var a:=TAU*j/6.+u*1.89
		var d:Vector3=e.side*cos(a)+UP*sin(a)
		var rim:Vector3=hit+d*(.19+.33*f)
		var end:Vector3=rim+e.dir*(.31+(.91+.66*absf(cos(j*1.93)))*f)+d*.51*f
		var spin:Vector3=d.cross(e.dir)*.31*f
		var mid:=rim.lerp(end,.46)+spin
		v.ribbon(rim-e.dir*(.67-.39*f),mid,.21,JADE,w*.83,4,u)
		v.ribbon(mid,end,.167,ICE,w*.72,4,u)
		v.line(mid,end,.041,SILK,w*.71,1.09)
		if j%2==0:v.item("feather",end,d+e.dir,.68,STEEL,w,a*1.49)


func _sight(v,e,u:float)->void:
	if e.phase!="passive":return
	for j in range(-1,2):
		var t:=_unit(u*1.31-.124*float(j+1))
		var tight:=_out(t)
		var d:Vector3=(e.dir+e.side*(.38*j*(1.-tight))).normalized()
		var p:Vector3=e.left+d*(.14+.72*tight)+UP*j*(.62-.57*tight)
		var w:=sin(PI*t)
		v.item("feather",p,d,.75,JADE,w,j*(.94-t))
		var reach:=.43+.68*t
		if j==0:
			# 以弓把为标尺，实际习得的阶数才会留下对应的射程刻痕。
			var n:=clampi(e.rank,1,3)
			var span:=minf(.91,.33+.19*n)
			reach+=span*t
			for i in n:
				var fade:=smoothstep(.21+i*.087,.73,t)*(1.-smoothstep(.76,1.,t))
				var tick:=p+d*(reach-i*.207)
				v.line(tick-UP*.129,tick+UP*.129,.032,SILK,fade,1.26)
		v.line(p-d*.29,p+d*reach,.046,JADE,w,1.27)
		v.puff(p+d*.36,.37,STEEL,w,0,t)


# 五雷沿已受击者的足点泄地。主干只亮一次，电流自肩向脚消退，
# 远处的旁敌和空地不标记为另一道落雷。
func _ground_current(v,e)->void:
	for i in mini(4,e.points.size()):
		var root:Vector3=e.points[i]
		var h:float=e.heights[i] if i<e.heights.size() else 1.05
		var salt:=fposmod(root.x*.337-root.z*.636,1.)
		var t:=_unit(e.age/(.21+.16*salt))
		if t>=1.:continue
		var side:Vector3=v.axis(salt*TAU)
		var at:=root+UP*(.06+.23*(1.-t))
		var knee:=root+UP*(.46*h)+side*.24
		var shoulder:=root+UP*h-side*.17
		var vanish:=smoothstep(.09,.51,t)
		v.ribbon(shoulder.lerp(knee,vanish),knee,.146,STEEL,1.-vanish,5,t)
		v.ribbon(knee.lerp(at,smoothstep(.28,.96,t)),at,.202,ICE,1.-t,5,t)
		v.line(at,at+side*.37,.044,WHITE,.81*(1.-t),1.21)


# 公孙胜。黑雨本身有真实雨滴和溅水，用稀疏的云腹给雨线一个来处。
func _black_rain(v,e,u:float)->void:
	if e.phase=="cast":
		var center:Vector3=e.left+UP*(.13+.19*u)
		for i in 6:
			var f:=_unit(u*1.23-i*.041)
			var d:Vector3=v.axis(PHI*i+f*1.6)
			var drop:=center+d*(.42-.29*f)+UP*f*f*(1.19+.26*sin(i*4.1))
			var w:=sin(f*PI)
			v.puff(drop,.16+.14*f,INK,w,4,f)
			v.ribbon(drop-UP*(.13+.45*f),drop,.12,Color("52688b"),w*.81,2,f)
			v.glow(drop+UP*.047,.058,STEEL,w,1.19)
		return
	if e.phase!="release":return
	# 取 downburst77 雨线的平均风速。风势只改变云舌和雨丝倾角，不拖动落点。
	var gale:=.0
	if not e.studio and "art" in v and is_instance_valid(v.art) and "stage" in v.art:
		if is_instance_valid(v.art.stage) and "wind" in v.art.stage:gale=v.art.stage.wind
	var wind:=Vector3(2.92+2.7*gale,.0,.91).normalized()
	var crosswind:=Vector3(-wind.z,0.,wind.x)
	var radius:=minf(9.2,e.r)
	# 收云按真实剩余时间回撤，升级延长时不把淡出也拉长到整秒。
	var remain:float=maxf(.0,e.duration-e.age)
	var w:=smoothstep(.0,.16,e.age)*smoothstep(.0,minf(.46,e.duration*.25),remain)
	if w<.005:return
	var size:=.31 if e.studio else 1.
	for i in 6:
		# 上层厚云缓行，下缘被风扯长。雨脚在同一条风线上较晚压下。
		var high:=i%2==0
		var f:=fposmod((.208 if high else .307)*e.age+i*.411,1.)
		var weight:=sin(f*PI)*w
		if weight<.009:continue
		var offset:=crosswind*((i-2.5)*.263*radius)+wind*radius*(f-.51)
		var bow:=sin(i+2.1*f)
		var height:=(6.54 if high else 5.57)+.47*cos(i*2.3)+.39*f
		var root:Vector3=e.target+offset+UP*(height*size)
		var lip:=root+(wind*(1.42+bow*.57+.51*gale)-UP*(.32+.19*bow))*size
		v.ribbon(root-wind*(1.91*size),lip,1.61*size+radius*.16,INK,weight*.57,4,f)
		v.puff(root,(1.87+1.89*weight)*size,Color("384863"),weight*.56,1,f)
		var fringe:=lip+(-UP*(.97+.58*f)+wind*(.51+.26*gale))*size
		v.ribbon(lip,fringe,.71*size,Color("849bb4"),weight*.42,4,f)
		if high:
			v.line(root+(wind*.27-UP*.34)*size,lip,.051*size,ICE,weight*.59,.92)
		else:
			var mist:Vector3=v.ground(e.target+offset,.23*size)
			if e.studio:
				var fall:=fposmod(e.age*2.89+.31*i,1.)
				# 人物志不运行战场落雨池，沿云脚收出斜雨，避开面部。
				var hit:=mist+wind*(.48*size)
				var drop:=fringe.lerp(hit,fall)
				v.ribbon(drop,fringe.lerp(hit,minf(1.,fall+.44)),.19,ICE,.73*weight*sin(PI*fall),2,fall)
			else:
				# 雨幡由风口向下收细，难以辨认的悬空小团凝成连续斜雨帘。
				var drift:=wind*(.74+.36*gale)
				var sweep:=mist+drift+UP*(.19+.16*bow)
				var knee:=fringe.lerp(sweep,.67)+crosswind*(bow*.34)
				v.ribbon(fringe,knee,.29+.31*weight,INK,.22*weight,2,f)
				v.ribbon(knee,sweep,.48+.33*weight,STEEL,.19*weight,2,f)
				v.ribbon(mist-wind*.97,sweep,.71,ICE,.23*weight,2,f)


func _ice_wall(v,e,u:float)->void:
	if e.phase=="cast":
		var root:Vector3=e.hand+e.dir*.16
		# 翻掌时霜尖先描出将要成墙的两端及朝向，阻挡和地冰仍等结算。
		if not e.studio and u>.44 and e.len>.1:
			var extent:=smoothstep(.44,.93,u)
			var alpha:=smoothstep(.48,.75,u)*(1.-smoothstep(.87,1.,u))
			for s:float in PAIR:
				var flank:Vector3=e.side*s
				var lip:Vector3=e.target+flank*(e.len*.5*extent)
				if "art" in v and is_instance_valid(v.art) and "host" in v.art:
					if is_instance_valid(v.art.host) and not v.art.host.seen(e.planar(lip)):continue
				var at:Vector3=v.ground(lip,.18+.26*(1.-extent))
				var trail:Vector3=at-flank*minf(.86,e.len*.11)*extent
				v.line(at,trail,.055,WHITE,alpha*.79,1.18)
				v.ribbon(trail,at,.213,ICE,alpha*.71,7,u)
				v.line(at,at-e.dir*.34+UP*.12,.047,ICE,alpha*.81,1.24)
		for i in range(-2,3):
			var extent:=smoothstep(.09*absf(i),.91,u)
			var d:Vector3=(e.side*.42*i+UP*(.77-1.17*u)+e.dir*.61).normalized()
			var a:=root+d*(.17+.19*extent)
			var normal:Vector3=d.cross(e.side)
			v.item("crystal",a,d,.12+.42*extent,ICE,extent,i)
			v.line(root,a+d*.26,.034,WHITE,extent,1.21)
			v.line(a,a+normal*.19+d*.073,.024,STEEL,extent,1.14)
		return
	if e.phase!="release":return
	# 实体阻挡仍由 downburst77 绘制。霜锋按同样的 .126 秒从中央冲向两端。
	var half_span:float=e.len*.5
	var age:float=e.age
	var reach:=_unit(.071+age/.126)
	var size:=.34 if e.studio else 1.
	var w:=1.-smoothstep(.12,.42,age)
	var core:=Vector3.ZERO
	if w>.005:core=v.ground(e.target-e.dir*(.61*size),.077*size)
	for s:float in PAIR:
		var along:Vector3=e.side*s
		if w>.005:
			var lip:Vector3=v.ground(e.target+along*half_span*reach-e.dir*(.61*size),.127*size)
			var cut:=lip+UP*(.31+.86*reach)*size+along*(.24*size)
			v.ribbon(core.lerp(lip,smoothstep(.06,.34,age)),lip,.48*size,ICE,w*.93,7,u)
			v.line(lip-UP*.06*size,cut,.048*size,WHITE,w,1.34)
		for j in 5:
			var at:float=(j+.33)/5.
			var local:=age-.126*at
			if local<=.0:break
			var t:=_unit(local/.544)
			if t>=1.:continue
			# 先被冰牙掀起，继而反向抛回，碎晶翻面落进粉霜，避免末帧仍悬空。
			var weight:=sin(PI*t)
			var throwback:=_out(t)
			var flight:=_unit(t/.77)
			var bounce:=_unit((t-.77)/.23)
			var height:=(.066+(2.21+1.03*cos(5.2*j))*flight*(1.-flight)+.37*bounce*(1.-bounce))*size
			var slip:Vector3=along*(.19*t-.71*t*t)-e.dir*(.72+.81*throwback)
			var p:Vector3=v.ground(e.target+along*(half_span*at)+slip*size,height)
			var d:Vector3=along*(.38-1.42*t)+UP*(1.-2.*t)-e.dir*(.31+.43*t)
			d.y*=1.-smoothstep(.61,.79,t)
			v.item("crystal",p,d,(.29+.097*sin(j))*size,ICE,weight,s*(j+t*6.7))
			if t>.77 and j%2==1:
				v.line(p,p+along*.24*size,.027*size,WHITE,sin(PI*bounce)*.76,1.21)
			if j%2==0:
				var ground:=p-UP*(height-.13*size)
				v.puff(ground,(.37+.61*t)*size,ICE,.43*weight,7,t)


func _beast_call(v,e,u:float)->void:
	var swing:float
	var w:float
	if e.phase=="cast":
		swing=.87*sin(u*4.8)
		w=smoothstep(.0,.57,u)
	elif e.phase=="release":
		swing=.87*sin(4.8+26.3*u)*exp(-5.7*u)
		w=1.-smoothstep(.12,.51,u)
	else:
		return
	# 铃耳在 +Z .372，舌尖近 -Z .364。固定吊点，铃口沿腕力方向来回倾斜。
	var d:Vector3=(UP-e.dir*swing).normalized()
	var pin:Vector3=e.left+e.dir*.41
	var at:=pin-d*(.72*.372)
	var lip:=at-d*(.72*.344)
	var x:Vector3=e.side.rotated(d,swing)
	v.prop("bell",at,Basis(x*.72,d.cross(x)*.72,d*.72),GOLD,w)
	v.ribbon(e.left,pin,.154,RED,w,6,u)
	v.glow(at+(.03*x-.364*d)*.72,.21+.12*absf(swing),SILK,w,1.32)
	if e.phase!="release":return
	var f:=_out(u*2.6)
	var pulse:=1.-smoothstep(.11,.48,u)
	for s:float in PAIR:
		var side:Vector3=e.side*s
		if pulse>.0:
			var ring:Vector3=lip+e.dir*f*1.57+side*f*1.36-UP*.23
			var end:Vector3=ring+side*(.37+.31*f)-e.dir*.46*f-UP*.34
			v.ribbon(lip,ring,.29,GOLD,.92*pulse,6,u)
			v.ribbon(ring,end,.17,BRASS,.92*pulse,6,u)
			v.line(ring,ring+side*.26,.068,SILK,pulse,1.28)
		var gust_at_cut:=sin(PI*.235*1.38)
		var cut:Vector3=(UP*(1.-.93*gust_at_cut)+side*(.19+.79*gust_at_cut)+e.dir*(.14+.53*gust_at_cut)).normalized()
		var cut_edge:Vector3=e.dir.cross(cut).normalized().rotated(cut,s*.67)
		var loose:=cut+cut_edge*.205-cut.cross(cut_edge)*.011
		# 取实际兽道半宽控制两侧的草根带，调宽后不会仍挤在脚底。
		var half_path:=clampf(e.width*.5,.87,5.73) if not e.studio else 1.12
		var travel:Vector3=side*(1.09+.23*half_path)+e.dir*1.39
		for j in 4:
			var t:=(u-.033*j-.013*(s+1.))*1.17
			if t<=.0 or t>=1.:continue
			var gust:=sin(PI*_unit(t*1.38))
			var back:=maxf(.0,t-.55)
			var recoil:=.21*sin(back*16.8)*(1.-smoothstep(.0,.45,back))
			var reach:=.25+.54*j
			var spread:=lerpf(.74,half_path*.91,j/3.)+.14*cos(j*4.)
			var p:Vector3=v.ground(e.origin+side*spread+e.dir*reach,.027)
			var reed:Vector3=(UP*(1.-.93*gust)+side*(.19+.79*gust-recoil)+e.dir*(.14+.53*gust)).normalized()
			var length:=.69+.42*absf(sin(j*2.3+s))
			var alpha:=sin(PI*t)
			var edge:Vector3=e.dir.cross(reed).normalized().rotated(reed,s*.67)
			var mid:=p+(reed*.5+edge*.047)*length
			v.prop("reed",mid,Basis(edge*length,reed.cross(edge)*length,reed*length),BRASS,alpha)
			v.line(p+reed*length*.16,p+reed*length*.84,.042,GOLD,alpha,1.13)
			# 风先压弯穗头，断叶脱离后沿独立抛物线飞出，芦杆自己回直。
			var drift:=_unit((t-.235)/.765)
			var crown:=mid+(reed*.5+edge*.158-reed.cross(edge)*.011)*length
			var leaf:=crown
			if drift>.0:
				var landing:Vector3=v.ground(p+travel,.095)
				leaf=(p+loose*length).lerp(landing,drift)+UP*(2.69*drift*(1.-drift))
			v.item("leaf",leaf,travel+UP*(1.61-4.33*drift),.61,MOSS,alpha,7.1*t+s*j)
			if j%2==0:v.ribbon(p,leaf,.41,DUST,.69*gust,1,t)


func _dragon(v,e,u:float)->void:
	# 眼帘斜卧，兼顾俯视与近景。收笔才落瞳，出龙点只读本次真实召唤。
	var opening:float
	var paint:float
	var show:float
	var ink:float
	var center:Vector3
	if e.phase=="cast":
		paint=smoothstep(.0,.41,u)+smoothstep(.41,.79,u)
		opening=smoothstep(.13,.93,u)
		show=smoothstep(.0,.17,u)
		ink=smoothstep(.81,1.,u)
		center=e.hand+e.dir*.74+UP*.59
	elif e.phase=="release":
		paint=2.
		opening=1.-smoothstep(.19,.43,u)
		show=1.-smoothstep(.22,.47,u)
		ink=1.
		center=(e.hand+e.dir*.74+UP*.59).lerp(e.origin+UP*2.78+e.dir*1.13,smoothstep(.0,.19,u))
	else:
		return
	var brow:Vector3=(UP-(e.side*.81+e.dir*.58)*.79).normalized()
	var long_axis:Vector3=e.side*.58-e.dir*.81
	var gauge:=.29 if e.studio else 1.
	if e.studio:
		# 龙目在执剑手外侧点成，退到袖前。让出龙首与人的眉眼。
		var settle:=smoothstep(.0,.23,u) if e.phase=="release" else .0
		var wrist:Vector3=e.hand+(e.side*.21+e.dir*.17+UP*.084)*e.aim_height
		wrist.y=minf(wrist.y,e.aim_height*1.78)
		center=wrist.lerp(e.origin+(e.side*.72+UP*1.21+e.dir*.24)*e.aim_height,settle)
		long_axis=(e.side-e.dir*.19).normalized()
		brow=(UP-e.dir*.16).normalized()
	brow*=gauge
	long_axis*=gauge
	if show>.01:
		var brush:=center-long_axis*1.38-brow*.21
		var segments:=11 if e.studio else 7
		for stroke in 2:
			var length:=_unit(paint-stroke)
			if length<=.0:continue
			var s:=1. if stroke==0 else -1.
			var start:=brush
			for j in segments:
				var f:float=(j+1.)*length/segments
				var k:=f if stroke==0 else 1.-f
				var arc:=sin(PI*k)
				var q:=center+long_axis*(2.76*k-1.38)+brow*(.42*k-.21+s*.55*opening*arc)
				v.ribbon(start,q,(.14+.24*arc)*gauge,INK,show,4,length)
				v.line(start-brow*.052*s,q-brow*.052*s,(.047+.037*arc)*gauge,GOLD,show,1.31)
				start=q
			brush=start
		var point:=brush.lerp(center,ink)+brow*(.36*sin(PI*ink))
		var light:=smoothstep(.61,1.,ink)*show
		v.ribbon(point.lerp(e.hand,.43),point,.096*gauge,INK,show*.89,4,ink)
		v.glow(point,(.23+.39*ink)*gauge,GOLD,.91*show,1.48)
		# 瞳孔先张后缩。上下睑合拢时金色虹膜也随之收扁，眼白让给背后的龙首。
		if light>.006 and opening>.04:
			var span:=(.29+.15*sin(PI*ink))*opening
			var a:=center+long_axis*span
			for j in range(1,9):
				var angle:=TAU*j*.125
				var b:=center+long_axis*(span*cos(angle))+brow*(.37*opening*sin(angle))
				v.line(a,b,.055*gauge,GOLD,light*opening,1.27)
				a=b
		v.line(center-brow*(.34*opening),center+brow*(.33*opening),.158*gauge,INK,light,.32)
		v.glow(center+brow*(.119*opening)+long_axis*.082,.179*gauge,SILK,light*opening,1.53)
	if e.phase!="release" or e.points.is_empty():return
	var born:Vector3=e.points[0]
	var head:=_out(u*2.56)
	var tail:=smoothstep(.13,1.,u)
	var weight:=smoothstep(0.,.071,u)*(1.-smoothstep(.58,1.,u))
	var crest:Vector3=center.lerp(born,.53)+UP*1.97+e.side*1.36
	var end:=born+UP*(.58+.21*head)
	if e.studio:
		# 台上金龙在右侧腾空，墨锋先向下兜转，再沿龙腹翻起细鳞。
		end=e.origin.lerp(born,.54)+(UP*(1.06+.23*head)-e.dir*.49)*e.aim_height
		crest=e.origin+(e.dir*.64+UP*.54+e.side*.29)*e.aim_height
	var wave:=.59*gauge
	var last:Vector3=_bow(center,crest,end,tail)+e.side*(sin(PI*tail)*wave*sin(tail*6.34))
	var steps:=16 if e.studio else 10
	var stride:=4 if e.studio else 2
	var ridge:Vector3=e.side
	var last_trim:=last+UP*.13*gauge
	for j in steps:
		var k:float=lerpf(tail,head,(j+1.)/steps)
		var p:=_bow(center,crest,end,k)
		var back:=sin(PI*k)
		p+=e.side*back*wave*sin(k*6.34)
		var axis:=last.direction_to(p)
		var w:=weight*(.51+.49*sin((j+1.)*2.85/steps))
		if axis.length_squared()>.5:
			# 沿笔画传递同一条横轴，墨线翻过最高处时，不让金鳞突然翻面。
			ridge=ridge.slide(axis)
			if ridge.length_squared()<.001:ridge=axis.cross(UP if absf(axis.y)<.86 else Vector3.RIGHT)
			ridge=ridge.normalized()
			var x:=ridge.rotated(axis,.71*sin(k*5.11+u*3.))
			var normal:=axis.cross(x)
			var trim:=p+normal*.13*gauge
			v.ribbon(last,p,(.19+.27*back)*gauge,INK,.85*w,4,u)
			v.line(last_trim,trim,.043*gauge,GOLD,.89*w,1.32)
			if j%stride==0:
				var size:=(.38+.22*back)*gauge
				var curl:=normal.rotated(x,.38*sin(PI*k))
				v.prop("scale",last.lerp(p,.5)+normal*.083*gauge,Basis(x*size,curl*size,x.cross(curl)*size),GOLD,w)
			last_trim=trim
		last=p
	v.glow(last,.27*gauge,SILK,weight,1.43)


func _thunder(v,e,u:float)->void:
	var size:=.39 if e.studio else 1.
	if e.phase=="cast":
		var gather:=smoothstep(.57,1.,u)
		for i in 5:
			var d:Vector3=v.axis(TAU*i/5.+u*.62)
			var ray:=d*(.42+.63*u-.57*gather)
			var rise:=2.3+.48*cos(i)+.82*u-.26*gather
			var bias:Vector3=e.target+(ray+UP*rise)*size
			var w:=smoothstep(.047*i,.53+.046*i,u)
			var fold:Vector3=(d*(.61-.93*gather)+UP).normalized()
			v.item("paper",bias,fold,.64*size,GOLD,w,i*.72)
			v.line(bias-fold*.27*size,bias+fold*.33*size,.04*size,WHITE,w,1.46)
			v.ribbon(bias,bias-(ray+UP*.71)*size,.12*size,ICE,.73*w,5,u)
		return
	if e.phase!="release":return
	# 一次落雷。主干先灼白，五枝由内向外泄电，熄灭后不再采样整条分支或二次闪白。
	var strike:=1.-smoothstep(.07,.47,u)
	var dust:=sin(PI*u)
	var source:Vector3=e.target+UP*(.19*size)
	if strike>.005:
		var leader:Vector3=source+(UP*6.85+e.side*.68)*size
		for j in 5:
			var k:float=(j+1.)*.2
			var bias:Vector3=e.dir*(.47*sin(j*12.1+u*3.4)*sin(k*PI))+e.side*((1.-k)*.89*cos(j*4.3))
			var bolt:=source+(UP*(6.85*(1.-k))+bias)*size
			v.ribbon(leader,bolt,(.61-.23*k)*size,Color("709afc"),strike,5,u)
			v.line(leader,bolt,(.092-.021*k)*size,STEEL,strike,1.52)
			leader=bolt
		v.glow(source,(.64+.44*strike)*size,ICE,strike,1.39)
	var first:=0 if strike>.005 else 2
	for i in 5:
		var d:Vector3=v.axis(TAU*i/5.+.62+.13*sin(2.7*i))
		var tangent:=d.cross(UP)
		var seed:=absf(cos(3.91*i))
		var reach:float=e.r*(.64+.29*seed)
		var advance:=_out(.37+u*(4.6+seed))
		var p:=source
		for j in range(first,3):
			var k:=float(j+1.)/3.
			var kink:=sin(PHI*(i+j))
			var offset:=d*(reach*k*advance)+tangent*(.77*kink*advance*size)
			var q:Vector3=v.ground(e.target+offset,(.09+.17*absf(kink))*size)
			if strike>.005:
				var power:=strike*(1.-.37*k+.28*advance*k)
				v.ribbon(p,q,(.47-.23*k)*size,Color("788be1"),.94*power,5,u)
				if j==0:v.line(p,q,.067*size,ICE,.93*power,1.19)
				if j==1:
					var twig:=q+(tangent*kink*.69+d*.72)*advance*size
					v.ribbon(q,twig,.22*size,STEEL,power*.79,5,u)
			p=q
		# 末端石屑有各自的弹道，电弧消失后仅留下顺势扩散的暗烟。
		var t:=_unit((u-.09-.031*seed)/(.64+.24*seed))
		v.puff(p+(UP*.61+d*.27)*u*size,(.82+.78*u)*size,Color("455176"),dust*.76,1,u)
		if t<=.0 or t>=1.:continue
		var slip:Vector3=d*(.39*t)+tangent*(.21*t*seed)+UP*((2.7+1.16*seed)*t*(1.-t))
		v.item("chunk",p+slip*size,tangent+UP*(1.-2.*t),.32*size,IRON,sin(PI*t),t*7.8)


# 李逵。前四式沿用 axes77 的实体飞斧、接触回调与刃口光。
func _orbit(v,e,u:float)->void:
	if e.phase=="cast":
		var load_up:=smoothstep(.09,.79,u)
		var cast_off:=smoothstep(.69,1.,u)
		var gain:=.47 if e.studio else 1.
		for s:float in PAIR:
			var palm:=_palm(e,s)
			var p:=palm
			for i in 5:
				var k:float=(i+1.)/5.
				var a:=load_up*2.74+cast_off*1.57-k*1.96+s
				var swing:Vector3=(e.side*cos(a)+e.dir*sin(a))*s*(.086+.31*load_up+.16*cast_off)
				var q:Vector3=palm+swing+UP*k*(.14-.26*load_up+.29*cast_off)
				if e.studio:q=palm.lerp(q,.57)
				v.ribbon(p,q,(.078+.095*k)*gain,IRON,.86*u,4,u)
				if i>1:v.line(p+UP*.046*gain,q+UP*.046*gain,.039*gain,HOT,.74*u,1.23)
				p=q
		return
	if e.phase!="release":return
	if e.studio:
		# 取 Fittings 实斧的重心轨迹。前景下沉、收斧回腕时尾流也随同收回。
		for i in 2:
			var palm:Vector3=e.left if i==0 else e.hand
			var prior:=palm
			var rim:=palm
			for j in 11:
				var age:float=e.age-.012*j
				if age<.0:break
				var spread:=smoothstep(.0,.216,age)*smoothstep(.0,.176,e.duration-age)
				var angle:=age*9.+PI*i
				var outward:Vector3=v.axis(angle)
				var low:=maxf(.0,outward.dot(Vector3(.6,.0,.8)))
				var high:float=1.21+.25*sin(angle+3.55*age)-.26*pow(low,6.)
				var ring:Vector3=e.pos+outward*e.r+UP*high
				var q:=palm.lerp(ring,spread)+UP*.35*sin(PI*spread)
				var edge:=q+outward*(.092*spread)+UP*(.017*cos(16.3*age))
				var weight:=smoothstep(.0,.063,u)*(1.-smoothstep(.81,1.,u))*(1.-j/11.)
				if j>0:
					v.ribbon(prior,q,.07+.17*spread,INK,.75*weight,4,u)
					v.ribbon(rim,edge,.022+.036*spread,HOT,.79*weight,0,u)
					if j%4==0:
						v.puff(q,.17+.12*spread,SOIL,weight*.39,1,u)
						v.glow(edge,.044,GOLD,weight*.65,1.24)
				prior=q
				rim=edge
		return
	# 与 axes77 共用插值脚点和展斧曲线。铁星沿切线离开斧背，炭灰才会向外翻卷。
	var fade:=1.-smoothstep(.34,1.,u)
	if fade<.005:return
	var center:Vector3=e.pos
	var sight=null
	if "art" in v and is_instance_valid(v.art) and "host" in v.art:
		var host=v.art.host
		if is_instance_valid(host):
			if host.battle.fog:sight=host
			if is_instance_valid(e.actor) and is_instance_valid(host.stage):
				var model=host.stage.people.get(e.actor.entity_id)
				if is_instance_valid(model) and model.u==e.actor and model.is_visible_in_tree():
					center=model.global_position
	var radius:=maxf(.45,e.r)
	var return_at:=maxf(e.duration,e.span)
	for i in 2:
		var palm:Vector3=e.left if i==0 else e.hand
		var p:=palm
		for j in 6:
			var age:float=e.age-.022*j
			if age<=0.:break
			var a:=age*9.+PI*i
			var d:Vector3=v.axis(a)
			var spread:=smoothstep(.0,.216,age)*smoothstep(.0,.257,return_at-age)
			var pos:=center+d*radius
			var floor_pos:Vector3=v.ground(pos,1.21+.25*sin(a+age*3.55))
			var q:=palm.lerp(floor_pos,spread)+UP*.37*sin(PI*spread)
			var roll:=16.3*age+2.71*i
			var spin:=cos(roll)
			var slip:=j/6.
			var weight:float=(1.-slip)*fade
			var curl:=(.13+.37*slip)*spread
			q+=(d*(.73+.34*sin(roll))+UP*.71*spin)*curl
			if sight and not sight.seen(e.planar(q)):break
			if j>0:
				var tangent:=d.cross(UP)
				v.ribbon(p,q,(.39+.42*spread)*(1.-.38*slip),INK,weight*.97,4,u)
				if j%2==1:
					var coal:=q+(d*.21-tangent*.11+UP*.18)*slip*spread
					var fling:=(tangent*.35+d*.21+UP*(.19*spin-.07))*spread
					v.puff(coal,.39+.58*spread,SOIL,weight*.69,1,u)
					v.line(q+fling,p.lerp(q,.61),.063,HOT,weight,1.19)
			p=q


func _charge(v,e,u:float)->void:
	if e.phase=="cast":
		for s:float in PAIR:
			var reach:Vector3=e.pos+e.side*.49*s+UP*1.19+e.dir*.24
			var palm:=_palm(e,s)
			v.ribbon(palm,reach-e.dir*u*.67,.19,IRON,.78*u,4,u)
			v.line(reach-e.dir*.47,reach,.054,HOT,u,1.18)
			var start:Vector3=v.ground(e.pos+e.side*.43*s+e.dir*.31,.087)
			v.ribbon(start,start-e.dir*(.34+.76*u),.22,DUST,.61*u,1,u)
		return
	if e.phase!="release":return
	var windup:=maxf(.01,float(e.fx.get("windup",1.)))
	var t:float=e.age
	var force:=_unit(t/windup)
	var grip:=1.-smoothstep(windup,windup+.144,t)
	var size:=.49 if e.studio else 1.
	# 只使用本段已走过的可见距离。实际停步后的灰尘继续扩散，不再从脚底循环发射。
	var traveled:float=clampf((e.pos-e.origin).dot(e.dir),.0,e.len)
	var stop:float=maxf(.0,t-e.span) if e.landed else .0
	if e.studio:stop=maxf(.0,u-.78)*.65
	var slip:=minf(2.77*size,traveled)
	var fade:=1.-smoothstep(.81,1.,u)
	var settle:=_unit(stop/.19)
	var trace:=traveled/(3.83*size)
	for s:float in PAIR:
		var side:Vector3=e.side*s
		if grip>.01:
			var brace:=smoothstep(.05 if s<0. else .23,.83,force)
			var foot:Vector3=v.ground(e.origin+(side*.42-e.dir*(.14+.37*brace))*size,.074*size)
			var rear:Vector3=v.ground(foot-e.dir*(.59+1.05*brace)*size,.074*size)
			v.ribbon(rear,foot,.62*size,Color("57361e"),.95*grip,1,force)
			v.line(rear,foot,.088*size,HOT,.91*force*grip,1.26)
			for j in 4:
				var f:=_unit((force-.15*j-(.12 if s>.0 else .0))*2.32)
				if f<=.0 or f>=1.:continue
				var kick:Vector3=-e.dir*(.19+1.27*_out(f))+side*(.096+.51*f)
				var p:=foot+(kick+UP*(.074+(1.01+.18*j)*f*(1.-f)))*size
				v.item("chunk",p,side+UP*(.83-f),(.26+.046*j)*size,SOIL,grip*sin(PI*f),s*(j+f*5.97))
			var plume:=rear+UP*((.25+.39*brace)*size)
			v.puff(plume,(.57+.98*brace)*size,DUST,.83*sqrt(force)*grip,1,force)
			v.ribbon(foot,plume,(.54+.37*brace)*size,SOIL,.81*grip,1,force)
		if t<windup or traveled<.044 or fade<.005:continue
		if e.landed and settle<.996:
			# Both soles dig in at the actual stop, even if the dash hit a wall early.
			var bite:Vector3=v.ground(e.pos+side*.32*size,.046)
			var rut:Vector3=v.ground(bite-e.dir*minf(slip,.79*size),.033)
			var slide_weight:=1.-smoothstep(.24,1.,settle)
			v.ribbon(rut,bite,.157*size,SOIL,.84*slide_weight,1,settle)
			var gravel:Vector3=v.ground(bite+(e.dir*.39+side*.28)*settle*size,.04+.65*settle*(1.-settle))
			v.item("stone",gravel,side+UP*.42,.16*size,SOIL,slide_weight,s*settle*5.)
		var front:Vector3=e.pos+(UP*(.71-.21*settle)+side*.42)*size
		var back:Vector3=v.ground(e.pos-e.dir*slip+side*(.92+.27*settle)*size,.28*size)
		v.ribbon(back,front,.29*size,IRON,.62*fade*(1.-settle),4,u)
		v.ribbon(back-UP*.12*size,front-UP*.37*size,.57*size,DUST,.63*fade,1,u)
		for j in 3:
			var phase:=fposmod(trace+j*.339+.117*s,1.)
			var f:=phase+stop*3.7
			if f>=1.:continue
			var spread:=(.37+.53*f+.29*settle)*size
			var lift:=(.14+1.37*f*(1.-f)+.46*f)*size
			var p:Vector3=v.ground(e.pos-e.dir*slip*phase+side*spread,lift)
			v.puff(p,(.39+.66*f)*size,DUST,.55*fade*sin(PI*f),1,f)


func _brawn(v,e,u:float)->void:
	if e.phase!="passive":return
	if not e.studio:
		# 飞斧由 Axes77 按真实命中表逐把绘制。一次发力只看实战给出的一个触发，
		# 不从目标数推演斧影，也不提前显示吸血。前方留给实斧和暴走的断链。
		var thrown:bool=e.trigger=="axes"
		var feeding:bool=e.trigger=="lifesteal"
		for s:float in PAIR:
			var t:=_unit((u-(.09 if s<.0 else .0))*1.08)
			var w:=smoothstep(.0,.12,t)*(1.-smoothstep(.56,.99,t))
			if w<.008:continue
			var palm:=_palm(e,s)
			var side:Vector3=e.side*s
			# 两手在胸口交错时仍从各自腕外出力，前侧保留斧柄的轮廓。
			var offset:=maxf(.0,.32-(palm-e.pos).dot(side))
			var root:=palm+side*offset+UP*.047
			var surge:=1.-smoothstep(.07,.78,t) if feeding else _out(t*2.36)*(1.-.53*smoothstep(.46,.96,t))
			var kick:=sin(19.4*t)*(1.-smoothstep(.0,.62,t)) if thrown else .0
			var axis:Vector3=(side*.87-e.dir*(.55+.31*kick)+UP*(.08+.19*surge+.23*kick)).normalized()
			var across:=UP.cross(axis).normalized()
			var top:=axis.cross(across)
			var front:=across*s
			var seat:=root+axis*(.219+.103*surge+.055*kick)
			# 左右护腕绕长轴相差半圈，两处焊口均在模型的 -X 长边上。
			# The metal fastener lags the wrist, then seats against the end of the cuff.
			var recoil := .036 * (sin(15.8*t)*exp(-5.4*t) if thrown else -.65*surge)
			seat += axis*recoil
			var frame:=Basis(front,top*s,axis).scaled_local(Vector3(.71,.57,.46))
			var rim:=Color("ed2140") if feeding else Color("ff3c19")
			v.prop("link",seat,frame,IRON.lerp(rim,.33+.48*surge),w)
			# 灼红的焊缝沿着铁箍长边移动。加点只烙亮腕箍。
			var seam:=seat+top*.043-front*(.199*.71)
			var slide:=.0
			if thrown or feeding:
				slide=(.5-_out(t/.61))*(.18 if feeding else -.18)
			v.line(seam+axis*(slide-.078),seam+axis*(slide+.078),.069,rim,w,1.43)
			if not thrown and not feeding:continue
			# 长短两折包住一侧暗铁，掷斧时齿尖朝外，吸血时翻向腕内。
			var sign_out:=-1. if feeding else 1.
			var width:=.61+.39*surge
			var center:=seat+axis*(.095+surge*.286+.093*kick)+top*.072
			var tooth:=center+axis*(.154*width*sign_out)
			var edge:=center-axis*(.096*width*sign_out)
			var heel:=edge-front*(.345*width)-top*.067
			var hook:=edge+front*(.214*width)+top*.056
			v.ribbon(heel,tooth,.172*width,Color("781c27"),.94*w,0,t)
			v.ribbon(tooth,hook,.136*width,Color("9f2820"),.91*w,0,t)
			var hot:=Color("ff7760") if feeding else Color("ffad55")
			v.line(heel.lerp(tooth,.14),tooth,.082*width,rim,w,1.45)
			v.line(tooth,hook,.067*width,rim,w,1.34)
			v.line(tooth.lerp(heel,.31),tooth+top*.025,.045,hot,w,1.52)
			v.glow(tooth,.145*width,rim,.68*w,1.31)
		return
	# 人物志另有两把实体飞斧和固定镜头，保留原有握点与贴腕铁箍。
	var glow:=sin(PI*u)
	for s:float in PAIR:
		var palm:=_palm(e,s)
		var d:Vector3=(e.dir-UP*.24+e.side*s*.19).normalized()
		var transverse:Vector3=d.cross(UP).normalized()
		var across:=transverse.cross(d)
		for j in 3:
			var f:=_unit(1.52*u-j*.15)
			var w:=sin(PI*f)
			var radius:=.34+.23*(1.-_out(f))+.027*sin(31.*f)
			var pose:=Basis(transverse,d,across).scaled_local(Vector3(radius,.18,radius))
			var p:=palm-d*(.29-.083*j-.093*f)
			v.prop("link",p,pose,BRASS,w)
			v.line(p+across*radius*.44,p+across*radius*.44+d*.11,.054,HOT,w,1.43)
		v.glow(palm,.23,HOT,glow*.81,1.32)


func _hand_distance(v,e)->float:
	if e.studio:return .19
	if "art" in v and is_instance_valid(v.art) and "stage" in v.art:
		var stage=v.art.stage
		if is_instance_valid(stage) and "eye" in stage and stage.eye is Camera3D:
			return smoothstep(7.,36.,stage.eye.global_position.distance_to(e.origin))
	return .5


func _fury(v,e,u:float)->void:
	var clenched:float
	var taut:float
	var release:float
	if e.phase=="cast":
		clenched=smoothstep(.0,.34,u)
		taut=smoothstep(.17,1.,u)
		release=0.
	elif e.phase=="release":
		clenched=1.
		taut=1.
		release=u
	else:
		return
	# 铁链从脚边绷到双腕。断口由中间向两端松开，环的长轴交替穿接。
	var zoom:=_hand_distance(v,e)
	var gauge:=lerpf(.225,.92,zoom)
	var across_ground:Vector3=(e.side-e.dir*.45).normalized()
	var forward:Vector3=(e.dir+e.side*.45).normalized()
	var hot:=taut*(1.-smoothstep(.112,.51,release))
	var snap:=1.-smoothstep(.087,.34,release)
	var grip_release:=smoothstep(.0,.14,release)
	for s:float in PAIR:
		var side:=across_ground*s
		var foot:Vector3=v.ground(e.origin+side*1.31-e.dir*.36,.081)
		var surface:=UP
		if release>.0:
			var far:Vector3=v.ground(foot+side*2.41,.081)
			var fore:Vector3=v.ground(foot+forward*.84,.081)
			surface=(UP-side*((far.y-foot.y)/2.41)-forward*((fore.y-foot.y)/.84)).normalized()
		var rest:Vector3=e.origin+side*.64+e.dir*.17+UP*(1.76+.05*s)
		var fist:=_palm(e,s).lerp(rest,grip_release)
		var pull:=fist-foot
		var spacing:=clampf(pull.length()*.174+.073*(1.-taut),.316,.461)
		var center:=foot.lerp(fist,.56)
		v.glow(center,(.23+.43*hot)*(.43+.57*zoom),HOT,.68*hot,1.05)
		if release>.0:
			var slash:=(side+UP*.41+forward*.17).normalized()
			v.line(center-pull*.18,center+pull*.19,.082*gauge,RED,snap,1.19)
			v.line(center-slash*.61,center+slash*.54,.044*gauge,HOT,snap,.98)
			v.puff(center+side*.34*release,.69+.81*release,IRON,.71*sin(PI*release),1,release)
		for j in 8:
			var f:float=(j+.5)/8.
			var bend:=side*((1.-taut)*.46*sin(f*PI))
			var start:=foot.lerp(fist,f)+bend
			var seed:=fposmod(j*.618+.33*s,1.)
			var t:=_unit((release-.137*absf(f-.56))/(.69+.23*seed))
			var w:=clenched*(1.-smoothstep(.76,1.,t))
			if w<.008:continue
			var jump:=minf(1.,t/.76)
			var skid:=maxf(.0,(t-.76)/.24)
			var hop:=4.*skid*(1.-skid)
			var recoil:Vector3=side*(.81+1.16*seed)+e.dir*(.94*cos(PHI*j))
			var p:=start+recoil*(jump+.16*_out(skid))
			var axis:Vector3=(pull+side*(.46*(1.-taut)*PI*cos(f*PI))).normalized()
			var across:=axis.cross(forward).normalized()
			if across.length_squared()<.01:across=axis.cross(UP).normalized()
			var frame:=Basis(across,axis.cross(across),axis)*Basis(Vector3.BACK,j*PI*.5)
			var size:=spacing*(.91+.09*zoom)+.047*jump*zoom
			if t>.0:
				# 先绕质心滚转，触地时铁环长边顺坡。按长短半轴取支撑高，末段不穿土。
				var along:=recoil.slide(surface).normalized()
				var crosswise:=surface.cross(along)
				var flat:=Basis(crosswise,surface,along)
				var turn:=TAU*jump*(1.+float(j%2))+.66*hop
				frame=Basis(crosswise,turn)*frame.slerp(flat,smoothstep(.19,.98,jump))
				var support:=(.069+.199*absf(frame.x.dot(surface))+.431*absf(frame.z.dot(surface)))/maxf(.1,surface.y)
				var landing:=foot.y-.081-(surface.x*(p.x-foot.x)+surface.z*(p.z-foot.z))/maxf(.1,surface.y)
				if jump>.63:
					var terrain:Vector3=v.ground(p)
					landing=lerpf(landing,terrain.y,smoothstep(.63,.9,jump))
				p.y=lerpf(start.y,landing+.017+size*support,jump*jump)+(1.47+1.93*seed)*jump*(1.-jump)
				p.y+=hop*(.057+.109*seed)
			axis=frame.z
			v.prop("link",p,frame.scaled_local(Vector3.ONE*size),IRON.lerp(HOT,hot*.97),w)
			if j%2==1:
				v.line(p-axis*.21,p+axis*.22,.057*gauge,HOT,w*hot,1.14)
				if t>.0 and t<.66:
					var a:Vector3=p+side*t*.77+UP*t*.49
					var fade:=(1.-smoothstep(.09,.66,t))*w
					v.line(a-(side+UP)*(.076+.092*zoom),a,.021*gauge,HOT,fade,.84)
					v.glow(a,.053*gauge,SILK,.67*fade,.82)
					v.ribbon(p-recoil*(.21+.41*t),p,.194*gauge,HOT,w*hot*.77,3,t)


# 旧招的斧口朝本地 +X，斧柄尾到斧头为 +Z。挥劈和回弹都绕刃口。
func _cleave(v,e,u:float)->void:
	const CONTACT:=1.798
	const ARM:=1.79
	const EDGE:=.68
	var strike:Vector3=v.ground(e.origin+e.dir*2.07,.079)
	var angle:float
	var fade:float
	var tip:Vector3
	var arm:Vector3=e.origin+UP*1.09+e.dir*.19
	if e.phase=="cast":
		angle=lerpf(-.44,CONTACT,u*u*u)
		fade=smoothstep(.0,.47,u)
		var beat:=smoothstep(.49,1.,u)
		var contact_arm:Vector3=strike-e.dir*(ARM*sin(CONTACT)+EDGE*cos(CONTACT))-UP*(ARM*cos(CONTACT)-EDGE*sin(CONTACT))
		arm=arm.lerp(contact_arm,beat)
		tip=arm+e.dir*(ARM*sin(angle)+EDGE*cos(angle))+UP*(ARM*cos(angle)-EDGE*sin(angle))
	elif e.phase=="release":
		angle=CONTACT+.19*sin(u*29.)*exp(-7.*u)
		fade=1.-smoothstep(.16,.52,u)
		tip=strike
	else:
		return
	var handle:Vector3=e.dir*sin(angle)+UP*cos(angle)
	var edge:Vector3=e.dir*cos(angle)-UP*sin(angle)
	var pose:=Basis(edge,handle.cross(edge),handle).scaled_local(Vector3.ONE*2.42)
	v.prop("axe",tip-handle*.828-edge*EDGE,pose,IRON,fade)
	v.line(tip-handle*.36,tip+handle*.32,.074,HOT,fade,1.33)
	if e.phase=="cast":
		v.ribbon(tip-edge*(.41+u),tip,.21,RED,fade,0,u)
		return
	# The cleft grows out of the actual bite. Keep the old fault behind each
	# advancing tip fixed to the ground instead of sliding a radial spoke.
	var w:=1.-smoothstep(.28,.89,u)
	if w<=0.:return
	v.puff(strike+UP*u*.52,.93+1.57*u,DUST,.71*(1.-smoothstep(.0,.48,u)),1,u)
	for i in 7:
		var noise:float=e.seed+i*3.783
		var d:Vector3=v.axis(i*.899+e.seed+.164*sin(noise*4.73))
		var across:=d.cross(UP)
		var reach:float=e.r*(.54+.33*absf(sin(i*3.8)))
		var ray:Vector3=e.origin+d*reach-strike
		var elapsed:=maxf(.0,u-.016*(i%3))
		var front:=_out(elapsed*(3.68+.42*sin(noise)))
		var p:=strike
		for j in range(1,6):
			var f:=float(j)*.2
			var phase:=noise+j*2.047
			var offset:=minf(.319,ray.length()*.094)*sin(phase*4.12)
			var q:Vector3=v.ground(strike+ray*f+across*offset,.047+.009*absf(cos(phase)))
			var span:=_unit((front-f)*5.+1.)
			if span<=.0:break
			var cut:=p.lerp(q,span)
			var width:float=(.326-.204*f)*(.99+.17*cos(phase))
			var hot:=w*(.26+.74*(1.-smoothstep(.04,.42,elapsed-.086*f)))
			v.ribbon(p,cut,width,Color("3b2a23"),w,4,u)
			v.line(p+UP*.011,cut+UP*.011,width*.212,RED.lerp(HOT,f),hot,1.07)
			if j==2+i%2:
				var split:Vector3=v.ground(p+(across*signf(cos(phase))*.529+d*.387)*span,.052)
				v.ribbon(p,split,.091,Color("462927"),w*.92,4,u)
			if (j==2 or j==4) and span>.29:
				var heave:=_unit((elapsed-.023*j)*(1.72+.37*sin(phase)))
				var slide:=_out(heave)*(.134+.17*absf(sin(phase)))
				var throw_dir:Vector3=(across*cos(phase)+d*.62).normalized()
				var scale:=.247+.237*absf(cos(phase))
				var block:Vector3=v.ground(q+throw_dir*slide,.03+(1.85+1.01*scale)*heave*(1.-heave))
				var weight:=w*smoothstep(.26,.98,span)
				v.item("chunk",block,throw_dir+UP*cos(4.1*heave+phase),scale,SOIL,weight,heave*6.3+phase)
				if j==4:v.puff(q+UP*heave*.65,.68+.994*heave,DUST,.75*weight,1,heave)
			if span<1.:break
			p=q


func _whirl(v,e,u:float)->void:
	if e.phase=="cast":
		for s:float in PAIR:
			var p:=_palm(e,s)
			for j in 4:
				var a:=j*.63-2.78*u
				var q:Vector3=e.pos+(e.side*cos(a)+e.dir*sin(a))*s*(.61+.13*j)+UP*(1.03-.19*j)
				v.ribbon(p,q,.144+.04*j,INK,u*.81,4,u)
				p=q
		return
	if e.phase!="release":return
	var push:=_out(.081+u*1.37)
	var w:=1.-smoothstep(.43,.97,u)
	var radius:float=e.r*(.34+.58*_out(u*3.9))
	for s:float in PAIR:
		var a:=7.98*push
		var ray:Vector3=(e.dir*cos(a)+e.side*sin(a))*s
		var tangent:=ray.cross(UP)
		var p:Vector3=v.ground(e.origin+ray*radius,.92+s*.26)
		var pose:=Basis(tangent,ray.cross(tangent),ray).scaled_local(Vector3.ONE*1.81)
		v.prop("axe",p,pose,BRASS,w)
		var edge:=p+tangent*.51+ray*.62
		v.line(edge-ray*.23,edge+ray*.22,.074,HOT,w,1.52)
		# Leaves pulled in from below trace a slower spiral than the two axe heads.
		if not e.studio and w>.02:
			var air:=_unit(u*1.31)
			for i in 2:
				var orbit:float=e.seed + 2.78*i + 3.14*air
				var drift:Vector3=ray*cos(orbit)+tangent*sin(orbit)
				var at:Vector3=v.ground(e.origin+drift*radius*(1.19-.7*air),.065+air*(1.39+.43*i))
				v.item("leaf",at,UP*(1.-2.*air)+drift,.27+.068*i,MOSS,w*sin(air*PI),air*11.3*s)
		for j in 14:
			var k:float=(j+1.)/14.
			var d:Vector3=ray*cos(3.44*k)-tangent*sin(3.44*k)
			var q:Vector3=e.origin+d*radius*(1.-.71*k)+UP*(.92+s*.26-.51*k+1.04*sin(PI*k))
			v.ribbon(p,q,.46+.51*sin(PI*k),INK,.93*w*(1.-k*.36),4,u)
			if j<5:v.ribbon(p+UP*.19,q+UP*.19,.22,RED,w*(1.-k),3,u)
			p=q
		for j in 3:
			var f:=fposmod(1.84*u+.34*j,1.)
			var spark:=edge+ray*.74*f-tangent*(.37+.61*j)*f+UP*sin(f*PI)*.46
			v.line(spark-tangent*.23,spark,.047,HOT,w*sin(PI*f),1.52)


func _red_axe(v,e,u:float)->void:
	if e.phase=="cast":
		for s:float in PAIR:
			var palm:=_palm(e,s)
			var low:Vector3=e.pos+e.side*s*.78+e.dir*.32+UP*.42
			v.ribbon(palm,low,.29,RED,u*.79,2,u)
			v.line(low,low+e.dir*.46*u,.061,HOT,u,1.28)
			v.glow(low,.24,RED,u,1.19)
		return
	if e.phase!="release":return
	for s:float in PAIR:
		# The second axe clears the first before rising across the body.
		var tick:=maxf(.0,u-(.044 if s<.0 else .0))
		var lift:=_out(.13+tick*3.32)
		var w:=smoothstep(.0,.057,tick)*(1.-smoothstep(.17,.50,tick))
		var last:=Vector3.ZERO
		var radial:=Vector3.ZERO
		for j in 12:
			var t:=_unit(lift-.052*(11-j))
			var a:=t*2.71
			radial=e.dir*sin(a)+e.side*s*cos(a)
			var p:Vector3=e.origin+radial*e.r*(.31+.57*t)+UP*(.31+1.38*t*t+s*.165)
			if j>0:
				var k:=j/12.
				var edge:=sin(PI*k)
				var sheen:float=w*(.212+.788*k)
				var width:=.047+.314*edge
				v.ribbon(last,p,width,Color("871d1b").lerp(RED,k),sheen,6,u)
				if j>5:v.line(last+UP*.068,p+UP*.068,.014+.032*edge,HOT,sheen,1.17)
			last=p
		if w>.01:
			var tangent:Vector3=(e.dir*cos(lift*2.71)-e.side*s*sin(lift*2.71)+UP*.37).normalized()
			var blade:=Basis(tangent,radial.cross(tangent),radial).scaled_local(Vector3.ONE*1.55)
			var hub:=last-radial*.532-tangent*.406
			v.prop("axe",hub,blade,IRON,w)
			v.line(last-radial*.194,last+radial*.226,.058,RED,w,1.42)
			for chip in 3:
				var k:=_unit(tick*3.17-.09*chip)
				var point:=last+(radial*(.46-.32*chip)-tangent*.84)*k+UP*(.61-k)*k
				v.line(point,point-tangent*(.12+.154*k),.029,HOT,w*sin(PI*k),1.36)
		for j in 4:
			var t:=_unit((u-.061*j)*1.24)
			var d:Vector3=e.dir*sin(j*.97)+e.side*s*cos(j*.97)
			var start:Vector3=e.origin+d*e.r*(.51+.091*j)+UP*(.34+.26*j)
			if not e.studio:
				var index:int=2*j+(0 if s<.0 else 1)
				if index>=e.points.size():break
				var h:=float(e.heights[index]) if index<e.heights.size() else 1.
				start=e.points[index]+UP*h
				# No return stream from an empty swing or across a distant hidden gap.
				if start.distance_to(_palm(e,s))>4.64:continue
			var arc:Vector3=start+UP*(.52+.26*j)-e.dir*1.17+e.side*s*.47
			var p:=_bow(start,arc,_palm(e,s),t)
			var tail:=_bow(start,arc,_palm(e,s),maxf(.0,t-.084))
			v.ribbon(tail,p,.17,RED,.93*sin(PI*t),6,t)
			v.glow(p,.21,RED,sin(PI*t),1.21)


# 武松。原有双刀、虎爪、壶口与醉神格挡都跟骨骼，这里把刀之外的介质带动起来。
func _tigers(v,e,u:float)->void:
	if e.phase=="cast":
		var size:=.44 if e.studio else 1.
		for s:float in PAIR:
			var palm:=_palm(e,s)
			var side:Vector3=e.side*s
			for j in 3:
				var tension:=smoothstep(.07*j,.69+.07*j,u)
				var p:Vector3=palm+(side*j*.16+e.dir*.14+UP*(.27-.07*j))*size
				var q:Vector3=p+(e.dir*(.18+.4*tension)-side*.17-UP*(.17+.21*tension))*size
				v.ribbon(p,q,.106*size,INK,.92*tension,4,u)
				v.ribbon(p+side*.043*size,q+side*.043*size,.11*size,GOLD,tension,0,u)
		return
	if e.phase!="release":return
	for index in mini(2,e.points.size()):
		var base:Vector3=e.points[index]
		if u<.047*index:continue
		var f:=_unit((u-.047*index)*1.058)
		if f>=1.:continue
		if e.studio:
			var front:=_out(2.76*f)
			var pressure:=sin(PI*_unit(.04+f*1.28))
			# 演武台双虎从左右并肩向前。虎纹从外爪斜擦台面，叶片沿地面翻卷。
			var flank:Vector3=e.side*(1. if index==0 else -1.)
			base=e.origin+(flank*(.81+.072*pressure)+e.dir*(-.22+.63*f))*e.aim_height
			var fade:=1.-smoothstep(.32,.94,f)
			for j in 3:
				var root:Vector3=base+flank*(.12+.077*j)+UP*.018-e.dir*(.13+.042*j)
				var toe:Vector3=root+e.dir*(.14+.26*front)+flank*(.043+.058*front)
				var bend:=root.lerp(toe,.42)+UP*(.041+.19*(1.-front))+flank*.042
				var p:=root
				for k in 4:
					var q:=_bow(root,bend,toe,(k+1.)*.25)
					v.ribbon(p,q,.059-.007*j,INK,.87*fade,4,f)
					v.ribbon(p+UP*.007,q+UP*.007,.027-.004*j,GOLD,fade*.76,0,f)
					p=q
				var age:=_unit((f-.041*j)*1.21)
				var leaf:Vector3=toe+flank*(.036+.14*_out(age))-e.dir*(.16*j)+UP*(.031+.47*age*(1.-age))
				var blade:Vector3=flank+e.dir*sin(8.3*age+j)+UP*.21*cos(6.*age+j)
				v.item("leaf",leaf,blade,.107+.019*j,MOSS,sin(age*PI),8.1*age+j)
				v.glow(toe,.039,GOLD,.69*fade,1.07)
			continue
		# 只对已显形的召唤点画肩胛虎纹。前爪实际触地的泥土冲击归 outrider77。
		# 每侧由肩至肋依次剥开，草叶被带向侧后方，再沿地表落回。
		# Short paired claw furrows at the two measured summoning footprints.
		if f<.61:
			var scrape:=_out(f/.36)
			var pressed:=smoothstep(.0,.076,f)*(1.-smoothstep(.32,.61,f))
			var paw:Vector3=base+e.dir*(.61+.09*index)
			for toe_index in [-1.,.0,1.]:
				var scratch:Vector3=v.ground(paw+e.side*(.128*toe_index),.025)
				var trace:Vector3=v.ground(scratch-e.dir*(.38-.073*absf(toe_index))*scrape,.034)
				v.ribbon(scratch,trace,.061,Color("462e1e"),pressed*.93,4,f)
				v.line(trace,trace+UP*.043+e.side*(toe_index*.032),.026,GOLD,.69*pressed,.91)
		for s:float in PAIR:
			var side:Vector3=e.side*s
			var delay:=.052 if (s>.0)==(index==0) else .0
			for j in 3:
				var t:=_unit((f-delay-.043*(2-j))/(.78+.044*j))
				if t<=.0 or t>=1.:continue
				var peel:=_out(t*2.83)
				var lift:=4.*t*(1.-t)
				var along:=j*.47-.38
				var slide:Vector3=side*(.79*_out(t))-e.dir*((.42+.16*j)*t)
				var site:Vector3=base+side*(.52+.67*peel)+e.dir*(along+.21+.27*peel)
				var toe:Vector3=v.ground(site+slide,.074)
				var w:=1.-smoothstep(.27,.83,t)
				if w>.005:
					var root:Vector3=site-side*(.11+.21*peel)-e.dir*(.18+.27*peel)
					root.y=toe.y+.39+.48*(1.-peel)+.21*lift-.078*j
					var end:=toe-slide
					v.ribbon(root,end,.31-.039*j,INK,.96*w,4,t)
					v.ribbon(root+side*.079,end,.157-.015*j,GOLD,.94*w,0,t)
				var leaf:=toe+UP*(.49+.16*j)*lift
				var lean:Vector3=side*(.11+.93*lift)-e.dir*(.26+.41*t)+UP*((1.-2.*t)*.87)
				v.item("leaf",leaf,lean,.53,MOSS,sin(PI*t),s*_out(t)*8.+j)


func _wine(v,e,u:float)->void:
	# WineBowl 的真壶和壶嘴接触由 outrider77 呈现，只在持壶手外侧补酒迹。
	var zoom:=_hand_distance(v,e)
	var thread:=lerpf(.21,.84,zoom)
	var amber:=Color("d69a43")
	var wrist:Vector3=e.hand+e.side*(.039+.082*zoom)-UP*.029
	if e.phase=="cast":
		var w:=smoothstep(.24,.81,u)
		var tilt:Vector3=wrist+e.side*(.052+.061*w)-UP*(.061+.098*w)
		v.ribbon(wrist,tilt,.117*thread,amber,.63*w,2,u)
		v.line(wrist+UP*.023,tilt,.022*thread,SILK,.49*w,.51)
		v.glow(tilt,.107*thread,GOLD,.38*w,.64)
		return
	if e.phase!="release":return
	# 跟着前 .36 秒原有的两次溅酒。先贴腕，腕下酒线随重力拉长，再断成珠。
	var glint:=1.-smoothstep(.11,.39,u)
	v.glow(wrist,.113*thread,amber,.41*glint,.58)
	for i in 2:
		var slide:=_unit((e.age-.158*i)/.49)
		if slide<=.0 or slide>=1.:continue
		var drift:Vector3=(e.side*(1.17-.34*i)+e.dir*(.18+.46*i))*(.62+.38*zoom)
		# 酒线前段贴掌，断珠后按出手时刻折算位移，收腕不会把落地的亮点又提起。
		var shift:Vector3=(e.pos-e.origin)*(1.-(.158*i)/maxf(.001,e.age))
		var source:Vector3=wrist-shift*smoothstep(.0,.31,slide)
		var landing:Vector3=v.ground(source+drift,.065)
		var previous:=source
		var alpha:=1.-smoothstep(.69,.997,slide)
		var drop:=maxf(.14,source.y-landing.y)+.36
		var split:=smoothstep(.27,.63,slide)
		for j in 5:
			var q:=_unit((slide-.083*(4-j))/.794)
			var bead:=source+drift*q+UP*(.36*q-drop*q*q)
			bead.y=maxf(landing.y,bead.y)
			if j>0:
				var tear:=split*(.51 if j%2 else .13)
				v.ribbon(previous.lerp(bead,tear),bead,(.137-.013*j)*thread,amber if i==0 else GOLD,.71*alpha,2,slide)
			if j==4:
				var splash:=smoothstep(.794,.974,slide)
				v.glow(bead,(.134+.075*splash)*thread,SILK.lerp(amber,splash),.51*alpha,.66)
			elif j==2 and q>.0:
				v.glow(bead,.096*thread,GOLD,.49*alpha,.71)
			previous=bead
	# 吐息从放下壶之后开始，顺着偏头的方向向外散，保持脸前清楚。
	var mouth:Vector3=e.pos+UP*1.54+e.dir*.33+e.side*.09
	for i in 3:
		var f:=_unit((e.age-.327-.127*i)/.597)
		if f<=0. or f>=1.:continue
		var outward:Vector3=e.dir*(.73+.14*i)+e.side*(.74-.26*i)
		var puff_at:Vector3=mouth+outward*(.23+.82*_out(f))+UP*(.04+.18*f)
		var curl:Vector3=puff_at+outward*(.22+.37*f)+e.side*(.31*sin(4.6*f+i))+UP*(.12+.62*f*f)
		var w:=sin(PI*f)*(.93-.09*i)
		var mist:=(.39+.61*zoom)*w
		v.ribbon(mouth.lerp(puff_at,f),puff_at,.14+.11*f,amber,mist*.53,1,f)
		v.ribbon(puff_at,curl,.26+.29*f,SILK,mist*.68,1,f)
		v.puff(curl,.54+.43*f,Color("e8d0a9"),.61*mist,1,f)
		var drop:Vector3=puff_at+e.side*(.17*sin(i*4.))-UP*(1.39*f*f)
		v.glow(drop,.11*thread,GOLD,.66*w,.85)


func _twin_cut(v,e,u:float)->void:
	var size:=.67 if e.studio else 1.
	var armed:=false
	if not e.studio and "art" in v and is_instance_valid(v.art) and "outrider" in v.art:
		armed=v.art.outrider.drawn_pair(v,e.actor,smoothstep(.07,.69,u) if e.phase=="cast" else .0)
	if e.phase=="cast":
		if armed:return
		var windup:=smoothstep(.08,.64,u)
		for s:float in PAIR:
			var hand:=_palm(e,s)
			var turn:=smoothstep(.61 if s>.0 else .69,1.,u)
			var a:Vector3=hand+e.dir*.18*size
			var tilt:Vector3=e.side*s*(.4-.5*windup+.17*turn)+UP*(s*(.24*windup+.18*turn)-.16)
			var b:Vector3=a+(e.dir*(.42-.11*windup+.14*turn)+tilt)*size
			var c:Vector3=b+(e.dir*.18+tilt*.23)*size
			var w:=smoothstep(.07,.56,u)
			v.ribbon(a,b,.136*size,STEEL,w*.63,0,u)
			v.line(b,c,.038*size,WHITE,w,1.18)
			v.glow(c,.133*size,ICE,w,1.33)
		return
	if e.phase!="release":return
	# 高低两股刀风与 outrider77 同步，错开 .041 秒。先撬开甲叶再向外抛，铁屑更早触地。
	for s:float in PAIR:
		var high:=s>0.
		var t:float=e.age-(0. if high else .041)
		if t<0.:continue
		# The two different cuts disturb the air even when there is no target.
		# Only the contacts below shed armour. The empty swing has no hit flash.
		if not armed and not e.studio and t<.386:
			var sweep:=_out(t/.352)
			var clear:=smoothstep(.0,.029,t)*(1.-smoothstep(.193,.386,t))
			var hand:Vector3=_palm(e,s)
			var last:=hand
			for arc in 8:
				var k:=_unit(sweep-.087*(7-arc))
				var c:=lerpf(-1.34,1.62,k)
				var open:Vector3=e.dir*cos(c)-e.side*(sin(c)*s)
				var offset:=.31-.72*k if high else -.21+.58*k
				var next:=hand+open*(.78+.495*sin(k*PI))+UP*offset
				if arc>0 and k>0.:
					var fade:=clear*arc/7.
					v.ribbon(last,next,(.069+.157*sin(k*PI))*fade,STEEL if high else IRON,.65*fade,0,k)
					if arc>=5:v.line(last,next,.036,WHITE,.84*fade,1.18)
				last=next
		for j in 3:
			var k:=_unit((t-j*.037)/(.58+.024*j))
			if k<=0.:break
			if k>=1.:continue
			var angle:=.47+.66*j
			var d:Vector3=e.dir*cos(angle)+e.side*s*sin(angle)
			var slip:=d.cross(UP)*s
			var radius:float=minf(e.r*.67,(1.31+.72*j)*size)
			var flight:=_unit((k-.082)/.81)
			var rebound:=_unit((k-.892)/.108)
			var tangent:=slip*(.83+.21*j)+d*.32
			var drift:=tangent*(_out(flight)*.89+.11*rebound)*size
			var seat:Vector3=e.origin+d*radius
			var release_height:=1.11 if high else .58
			if not e.studio:
				# A steel plate only flies off a body the blades actually hit.
				var hit_index:int=j*2+(0 if high else 1)
				if hit_index>=e.points.size():break
				seat=e.points[hit_index]
				d=(seat-e.origin).slide(UP).normalized()
				if d.is_zero_approx():d=e.dir
				slip=d.cross(UP)*s
				tangent=slip*(.83+.21*j)+d*.32
				drift=tangent*(_out(flight)*.89+.11*rebound)*size
				release_height=(float(e.heights[hit_index]) if hit_index<e.heights.size() else 1.12)*(1. if high else .63)
				if k<.23:
					var cut:Vector3=seat+UP*release_height
					var stroke:=slip*.294+UP*(.158*s)
					v.line(cut-stroke,cut+stroke,.051,WHITE,1.-smoothstep(.035,.23,k),1.31)
			var at:Vector3=v.ground(seat+drift,.079*size)
			var lift:float=release_height*(1.-flight*flight)+2.27*flight*(1.-flight)
			lift+=.48*rebound*(1.-rebound)
			var spin:=.25+.79*smoothstep(.0,.16,k)+6.11*flight+.27*rebound
			var face:=slip.rotated(d,spin*s)
			var alpha:=smoothstep(.0,.117,k)*(1.-smoothstep(.64,1.,k))
			var p:=at+UP*((lift+.12*absf(face.y))*size)
			var armor:=Basis(d,face.cross(d),face).scaled_local(Vector3(.43,.37,.53)*size)
			v.prop("scale",p,armor,STEEL,alpha)
			v.line(p+(face*.21-d*.16)*size,p+(face*.21+d*.17)*size,.061*size,WHITE,alpha,1.39)
			var pull:Vector3=tangent*(.41-.32*flight)+UP*(.16-.68*flight)
			v.ribbon(p-pull*size,p,.19*size,STEEL,alpha*.87*(1.-flight),0,k)
			var spark:=_unit(k*1.57)
			if spark>=1.:continue
			var chip_height:float=release_height*(1.-spark*spark)+1.47*spark*(1.-spark)
			var chip:=at+(slip*.29*spark+UP*chip_height)*size
			var trail:=slip*.24+UP*(.14-.51*spark)
			v.line(chip-trail*size,chip,.038*size,GOLD,alpha,1.38)
			if j==1:v.puff(chip,.54*size,STEEL,.84*alpha,0,k)


func _wine_crest(e,s:float,t:float,soil:float=.0)->Vector3:
	var a:=3.79*t-.73+.22*s
	var ray:Vector3=e.side*cos(a)*s-e.dir*sin(a)
	var r:=.79+.74*sin(PI*t)+.24*t
	var lift:=.096+(.93+.47*s)*t+1.42*sin(PI*t*t)+soil*(1.-smoothstep(.0,.38,t))
	return e.pos+ray*r+UP*lift


func _drunken_god(v,e,u:float)->void:
	if e.phase=="passive":
		# 事件只报告离主落刀点最近的可见分裂受击者，短刃光沿真实侧击方向展开。
		if e.trigger=="cleave" and not e.studio:
			var hit:Vector3=e.target+UP*e.aim_height
			var incoming:Vector3=(e.target-e.origin).slide(UP).normalized()
			if incoming.length_squared()<.01:incoming=e.dir
			var blade:Vector3=(incoming.cross(UP)+UP*.417+incoming*.22).normalized()
			var flash:=1.-smoothstep(.07,.53,u)
			var fade:=1.-smoothstep(.17,.88,u)
			var split:=_out(u/.29)
			v.line(hit-blade*(.27+.42*split),hit+blade*(.47+.14*split),.058,SILK,flash,1.32)
			# Wine from the blade trails the second cut. Beads leave the hit,
			# not the primary target, and fall out of the main slash plane.
			if u<.68:
				var dt:=_unit(u/.68)
				var crosscut:=incoming.cross(blade)
				for k in 3:
					var spur:=blade*(.24*k-.12)+crosscut*(.14+.15*k)+incoming*.41
					var bead:=hit+dt*spur+UP*dt*(.32-.81*dt)
					v.glow(bead,.047+.019*k,Color("efa541"),.76*sin(PI*dt),1.27)
			for s:float in PAIR:
				var chip:=hit+blade*s*(.26+.54*split)+incoming*(.37*u)+UP*(u*(.42-.96*u))
				v.ribbon(chip-blade*s*(.39-.16*u),chip,.19,GOLD,fade,0,u)
				v.glow(chip,.16,SILK,fade,1.24)
			return
		var end:Vector3=e.hand+e.dir*.59
		var w:=sin(PI*u)
		v.line(e.hand,end,.049,SILK,w,1.32)
		for s:float in PAIR:
			var point:Vector3=end+e.side*s*.61*_out(u)+UP*(.35*s+.21*w)+e.dir*.53
			v.ribbon(end,point,.19,GOLD,w,0,u)
			v.glow(point,.16,SILK,w,1.24)
		return
	if e.phase=="cast":
		for s:float in PAIR:
			var ground:Vector3=v.ground(_wine_crest(e,s,0.),.096)
			var palm:=_palm(e,s)
			var arch:Vector3=e.pos+e.side*s*1.13+UP*(.73+.31*s)
			var p:=palm
			for j in 5:
				var f:=_unit((j+1.)*.2*u*1.14)
				var q:=_bow(palm,arch,ground,f)
				v.ribbon(p,q,.18+.093*f,GOLD,.76*u,2,u)
				if j%2==0:v.glow(q,.11,SILK,u,1.28)
				p=q
		return
	if e.phase!="release":return
	# 两道浪头错身上卷，留空正面和脚下叠层读数。浪尖脱出的酒珠走独立抛物线。
	for s:float in PAIR:
		var t:=_unit((u-(0. if s>0. else .063))*1.067)
		var w:=1.-smoothstep(.52,.94,t)
		if w<=.0:continue
		var head:=_out(.09+t*1.34)
		var tail:=smoothstep(.12,.94,t)
		var origin:Vector3=v.ground(_wine_crest(e,s,.0))
		var slope:float=origin.y-e.pos.y
		var last:=_wine_crest(e,s,tail,slope)
		var rim:=last-UP*.056
		for j in 9:
			var k:float=(j+1.)/9.
			var crest:=lerpf(tail,head,k)
			var p:=_wine_crest(e,s,crest,slope)
			var swell:=sin(k*PI)
			var lip:=p-UP*(.056+.121*swell)
			var width:=.19+.27*swell+.15*head
			v.ribbon(last,p,width,Color("d07e21"),.84*w,2,t)
			v.ribbon(rim,lip,.12+.058*swell,HOT,.81*w,0,t)
			rim=lip
			last=p
		v.puff(last,.43+.24*head,HOT,.63*w,2,t)
		for i in 4:
			var age:=t-.11-.068*i
			if age<=0. or age>.63:continue
			var release:=_out(.09+(.11+.068*i)*1.34)
			var site:=_wine_crest(e,s,release)
			var tangent:=site.direction_to(_wine_crest(e,s,release+.018))
			var speed:Vector3=tangent*(1.07+.27*i)+e.side*s*.47+UP*(.61+.18*i)
			var sec:float=age*e.duration/1.067
			var drop:=site+speed*sec-UP*(4.905*sec*sec)
			drop-=(e.pos-e.origin)*(sec/maxf(.001,e.age))
			var alpha:=1.-smoothstep(.24,.63,age)
			var radius:=.15+.06*absf(cos(i*3.75))
			if sec>.31:
				var floor_at:Vector3=v.ground(drop,.047)
				if drop.y<floor_at.y:
					alpha*=1.-smoothstep(.0,.21,floor_at.y-drop.y)
					drop.y=floor_at.y
					radius*=1.34
			v.puff(drop,radius,HOT,alpha,2,age/.63)
			v.glow(drop+UP*radius*.24,.074,SILK,alpha,1.28)


func _kick(v,e,u:float)->void:
	if e.phase=="cast":
		var root:Vector3=v.ground(e.pos+e.side*.27,.046)
		var a:=atan2(e.dir.z,e.dir.x)+u*3.69
		v.arc(root,a,.37+.29*u,STEEL,.09,u*.71,.77)
		for i in 5:
			var d:Vector3=v.axis(a-.46*i)
			var foot:=root+d*(.37+.29*u)
			v.puff(foot,.27+.19*u,DUST,.61*u,1,u)
		return
	if e.phase!="release":return
	for s:float in PAIR:
		var f:=_unit((u-(0. if s>0. else .066))*1.1)
		var high:=s<0.
		if f<.45 and not e.studio:
			# The first heel throws dirt behind the ankle. The return kick leaves
			# a smaller, higher air burst against the struck shoulder.
			var snap:=_unit(f/.45)
			for hit_i in mini(3,e.points.size()):
				var point:Vector3=e.points[hit_i]
				var height:=float(e.heights[hit_i]) if hit_i<e.heights.size() else 1.12
				var contact:Vector3=point+UP*(height if high else .22)
				var slip:Vector3=e.side*(s*.274)+e.dir*.58+UP*(.32 if high else .079)
				var tip:Vector3=contact+slip*_out(snap)
				v.puff(tip,(.21 if high else .36)+.52*snap,SILK if high else DUST,.75*(1.-snap),1,snap)
		var phase:=_out(f*2.14+.083)
		var fade:=1.-smoothstep(.31,.81,f)
		var last:=Vector3.ZERO
		for i in 12:
			var k:=_unit(phase-(11-i)*.061)
			var a:=2.96*k-1.77 if high else 3.42*k-1.56
			var d:Vector3=e.dir*cos(a)+e.side*s*sin(a)
			var height:float=.29+1.74*sin(PI*k*.77) if high else .18+.29*k
			var p:Vector3=e.origin+d*(.61+e.r*(.33*k+.27*sin(PI*k*.75)))+UP*height
			if not e.studio and not high:
				p=v.ground(p,height)
			if i>0:
				var swell:=sin(PI*i/12.)
				v.ribbon(last,p,.18+.47*swell,Color("a994c9") if high else DUST,.86*fade,0 if high else 1,f)
				if i>=6:v.line(last,p,.043+.042*swell,SILK if high else GOLD,.81*fade,1.11)
			if not high and i%3==0:
				var tip:Vector3=v.ground(p,.12+.34*f)
				v.puff(tip,.64+.83*f,DUST,.77*sin(PI*f),1,f)
				v.item("stone",tip+UP*.73*sin(PI*f),d+UP*.32,.23,SOIL,.87*fade,a+7.*f)
			last=p
