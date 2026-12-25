extends "res://chronicle/terrain/standards.gd"
## 梁山寨具。工地、预览及建成后的附属构件共用一份网格和村落材质编号。
## 本地正 Z 为门前，对应逻辑坐标正 Y。每个分件只占一个材质面。
const VERMILION:=Color("a64532")
const POT:=Color("63786c")
const PALE:=Color("bab49a")
const TILES:=Color("495551")
const STAIN:=Color("354c49")
const PAIR:=[-1.,1.]

func make(kind:String) -> ArrayMesh:
	match kind:
		"Lode":_lode()
		"Checkpoint":_checkpoint()
		"WoodTask":_wood_task()
		"StoneTask":_stone_task()
		"JoinersTask":_joiners_task(false)
		"MendingTask":_joiners_task(true)
		"Granary":_granary()
		"Stockyard":_stockyard()
		"StormBell":_storm_bell()
		"ThunderCrown":_crown()
		"SpiritTable":_spirit_table()
		"Barrier":_barrier()
		"DryingRack":_rack()
		"Wheelwright":_wheelwright()
		"Barter":_barter()
		"GuardDrum":_guard_drum()
		"Cartouche":_cartouche()
		"KeeperTally":_tally()
		"SmokePots":_pots()
		"GateSeat":_gate_seat()
		"GateSeatDisplay":_gate_seat(false)
		"GateIron":_gate_iron()
		"GateBreak":_gate_scar()
		"GateBreakLeaf":_gate_scar(true)
		"NoticePost":_notice()
		"Rig":_rig()
		"Moorage":_moorage()
		"Towline":_towline()
		"WatchFire":_brazier()
		"WatchSeat":_watch_seat()
		"Trail":_trail()
		"BannerPole":_banner_pole()
		"StoneFoot":_stone_foot()
		"StonePad":_stone_pad()
		"Corner":_corner()
		"Booth":_booth()
		"Boardwalk":_boardwalk()
		"RigWheel":return wheel()
		"trap_logs","trap_pit","trap_oil":
			_trap_shape(kind)
			return marker(kind,true)
		_:
			push_error("Missing Liangshan part "+kind)
			return null
	return finish()

func _hewn(center:Vector3,span:Vector3,radius:float,dye:Color,tag:=WOOD,axes:=Basis.IDENTITY,under:=true) -> void:
	# A narrow, real chamfer catches the sun on the major exposed timbers
	# and coping stones. Infill below a wall can omit the buried end cap.
	var half:=span*.5
	var r:=minf(radius,minf(half.y,minf(half.x,half.z))*.43)
	var up:=axes.y
	var x:=axes.x*half.x
	var z:=axes.z*half.z
	var inset_x:=axes.x*(half.x-r)
	var inset_z:=axes.z*(half.z-r)
	var outer:=PackedVector3Array([-x+z,x+z,x-z,-x-z])
	var inner:=PackedVector3Array([-inset_x+inset_z,inset_x+inset_z,inset_x-inset_z,-inset_x-inset_z])
	var high:=center+up*(half.y-r)
	var top:=center+up*half.y
	var low:=center-up*(half.y-r if under else half.y)
	var bottom:=center-up*half.y
	for i in 4:
		var j:=(i+1)%4
		panel(low+outer[i],low+outer[j],high+outer[j],high+outer[i],dye,tag)
		panel(high+outer[i],high+outer[j],top+inner[j],top+inner[i],dye*1.054,tag)
		if under:
			panel(bottom+inner[i],bottom+inner[j],low+outer[j],low+outer[i],dye*.941,tag)
	panel(top+inner[0],top+inner[1],top+inner[2],top+inner[3],dye*1.026,tag)
	if under:panel(bottom+inner[3],bottom+inner[2],bottom+inner[1],bottom+inner[0],dye*.867,tag)

func _closed(a:Vector3,b:Vector3,r:float,dye:Color,tag:int,n:int,both:=false) -> void:
	# The open struts in the general scenery kit save faces where beams meet.
	# An exposed drum skin, bolt or beam end needs its own hard normal.
	_rod(a,b,r,dye,tag,n)
	var axis:=(b-a).normalized()
	var x:=axis.cross(Vector3.UP if absf(axis.y)<.96 else Vector3.RIGHT).normalized()
	var z:=x.cross(axis)
	for j in (2 if both else 1):
		var normal:=axis if j==0 else -axis
		var at:=b if j==0 else a
		var center:=points.size()
		vertex(at,normal,dye,tag)
		for i in n:
			var angle:=TAU*i/n
			var spoke:=x*sin(angle)+z*cos(angle)
			vertex(at+r*spoke,normal,dye,tag)
		for i in n:
			var near:=center+1+i
			var far:=center+1+(i+1)%n
			faces.append_array(PackedInt32Array([center,far,near] if j==0 else [center,near,far]))

func _wood_task() -> void:
	# A branch already felled is worked on a low fork when the source is
	# farther than arm's reach. Rings and bark use separate material bands.
	for s:float in PAIR:
		var x:=.319*s
		for z:float in PAIR:
			var a:=Vector3(x,-.193,z*.29)
			var b:=Vector3(x,.817,-z*.154)
			_closed(a,b,.042,ELM,WOOD,7)
			_rod(a.lerp(b,.581),a.lerp(b,.693),.049,HEMP,CLOTH,7)
		beam(Vector3(x,.213,-.202),Vector3(x,.213,.202),.058,.056,TEA)
	beam(Vector3(-.362,.473,.0),Vector3(.354,.473,.0),.063,.084,TEA)
	var center:=Vector3(.0,.712,.0)
	_closed(center-Vector3.RIGHT*.497,center+Vector3.RIGHT*.511,.141,TEA,WOOD,12,true)
	for j in 11:
		var a:=TAU*j/11.
		var spoke:=Vector3(.0,sin(a),cos(a))
		var p:=center+spoke*.133
		var q:=p+Vector3(.482+.028*cos(5.1*j),.006,.006)
		_rod(p-Vector3.RIGHT*.464,q,.019,ELM*(.866+.089*cos(j)),WOOD,5)
	for s:float in PAIR:
		var p:=center+Vector3.RIGHT*(s*.51)
		for j in 5:
			var r:=.124-j*.021
			var color:=Color("c28c51") if j%2==0 else Color("b17b46")
			_closed(p+Vector3.RIGHT*(s*(j*.003-.011)),p+Vector3.RIGHT*(s*(.011+j*.003)),r,color,WOOD,11)
		var mark:=center+Vector3.RIGHT*(s*.041)
		beam(mark+Vector3.UP*.141,mark+Vector3.BACK*.107+Vector3.UP*.092,.014,.051,ASH)

func _fault(p:Vector3) -> float:
	# A single tilted mineral band crosses adjacent fractures. Small changes
	# in its course break it into irregular pieces on the exposed faces.
	return .479*p.x+.826*p.z+.213*p.y+.126*sin(4.629*p.x-3.119*p.z+.718*p.y)+.042*cos(12.61*p.y+6.97*p.x)

func _facet(a:Vector3,b:Vector3,c:Vector3,origin:Vector3,seed:float) -> void:
	var fa:=_fault(a)
	var fb:=_fault(b)
	var fc:=_fault(c)
	var near:=minf(fa,minf(fb,fc))
	var far:=maxf(fa,maxf(fb,fc))
	if far-near<.034:return
	var n:=(b-a).cross(c-a).normalized()
	if n.dot(a-origin)<.0:n=-n
	var f:=[fa,fb,fc]
	var triplet:=[a,b,c]
	for at:float in [-1.116,-.673,-.096,.561,1.028,1.455]:
		if near>=at or far<=at:continue
		var edge:=PackedVector3Array()
		for j in 3:
			var q:=(j+1)%3
			if (f[j]<at)==(f[q]<at):continue
			edge.append(triplet[j].lerp(triplet[q],(at-f[j])/(f[q]-f[j])))
		if edge.size()!=2:continue
		var u:=edge[0]
		var v:=edge[1]
		var span:=u.distance_to(v)
		if span<.047:continue
		var shade:=.5+.5*cos(seed*2.6+4.315*u.z+5.771*v.x)
		var side:=n.cross(v-u).normalized()
		var w:=minf(.037+.044*shade,.234*span)
		var mid:=u.lerp(v,.447+.213*shade)
		var cu:=u+n*.007
		var cv:=v+n*.007
		var saddle:=mid+n*.027+side*w*.183
		var grey:=Color("b2a182")*(.806+.21*shade)
		for sign:float in PAIR:
			var lip:=side*w*sign
			panel(cu,saddle,mid+lip*.9-n*.004,u+lip*.325-n*.013,grey,STONE)
			panel(saddle,cv,v+lip*.536-n*.011,mid+lip*.9-n*.004,grey*.874,STONE)
		if shade<.087:continue
		var gold:=Color("d8a957").lerp(Color("b67834"),.59-.482*shade)
		var ua:=cu.lerp(saddle,.094)+n*.003
		var va:=cv.lerp(saddle,.223)+n*.003
		var point:=saddle+n*(.009+.017*shade)
		for sign:float in PAIR:
			var rim:=side*sign*w*(.312+.281*shade)
			panel(ua,point,saddle+rim-n*.021,ua+rim*.341-n*.009,gold,METAL)
			panel(point,va,va+rim*.494-n*.011,saddle+rim-n*.021,gold*.926,METAL)
		if shade>.623 and span>.195:
			var axis:=Basis((v-u).normalized(),n,-side)
			_clast(mid+n*.029,Vector3(.067,.029,.044),axis,seed,gold,METAL,5)

func _clast(center:Vector3,radii:Vector3,orientation:Basis,seed:float,tint:Color,mat:int=STONE,n:=7,mineral:=false) -> void:
	# Layered, anisotropic fracture faces. The shell is closed even when
	# placed on a crest. Breaks are shared at the four corners of each face.
	var rings:=[]
	for shape:Vector2 in [Vector2(-.92,.51),Vector2(-.38,.91),Vector2(.465,1.),Vector2(.893,.594)]:
		var line:=PackedVector3Array()
		for i in n:
			var a:=float(i)*TAU/n+seed*.849+.081*sin(i*7.731+seed)
			var width:=shape.y*(.924+.131*cos(i*5.721+seed)+.056*sin(seed+shape.x*7.1+i))
			var height:=shape.x+.098*sin(a*2.+seed)+.065*cos(seed*4.3+a*.7)
			var q:=Vector3(sin(a)*width+.167*height,height,cos(a)*width)
			line.append(center+orientation*(radii*q))
		rings.append(line)
	for j in 3:
		var lo:PackedVector3Array=rings[j]
		var hi:PackedVector3Array=rings[j+1]
		for i in n:
			var k:=(i+1)%n
			var fac:=.721+.113*j+.067*sin(i*1.644+seed)
			panel(lo[i],lo[k],hi[k],hi[i],tint*fac,mat)
			if mineral and j>0:
				_facet(lo[i],lo[k],hi[k],center,seed+i+j*.724)
				_facet(lo[i],hi[k],hi[i],center,seed-i+j*1.814)
	for side in 2:
		var cap:PackedVector3Array=rings[side*3]
		var norm:=orientation.y*(-1. if side==0 else 1.)
		var point:=center+norm*radii.y*.934
		var color:=tint*(.593 if side==0 else 1.127)
		var start:=points.size()
		vertex(point,norm,color,mat)
		for v:Vector3 in cap:vertex(v,norm,color,mat)
		for i in n:
			var a:=start+i+1
			var b:=start+(i+1)%n+1
			faces.append_array(PackedInt32Array([start,a,b] if side==0 else [start,b,a]))

			if mineral and side==1:_facet(point,cap[i],cap[(i+1)%n],center,seed+i*.794)

func _lode() -> void:
	# Retain the compact resource footprint and the legible ochre vein,
	# with a fitted timber portal, jointed strata and baskets of loose stone.
	var slate:=Color("6e7065")
	var quartz:=Color("aea083")
	for i in 17:
		var a:=.849+i*.287
		var r:=1.233+.079*sin(4.981*i)
		var p:=Vector3(sin(a)*r,.173,cos(a)*r*.943-.053)
		var tex:=slate.lerp(quartz,.223+.155*cos(3.137*i))
		var w:=.411+.126*sin(i*2.4)
		var base:=Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,-.279+.117*sin(4.33*i))
		var h:=.523-.126*cos(a)+.117*sin(2.15*i)
		_clast(p,Vector3(.517,.617,w+.177),base,float(i),tex*.871)
		_clast(p*.93+Vector3.UP*h,Vector3(.496,h+.03,w+.084),base,i+4.31,tex,STONE,7,i%3==1)
		var outer:=p*1.38
		outer.y=.019
		_clast(outer,Vector3(.263,.194,.217),base,i+1.27,tex*.823)
	var crest:=[
		Vector4(-.674,1.113,.265,.459),Vector4(-.127,1.197,.289,.39),Vector4(.532,1.062,.441,.62),
		Vector4(-.511,1.464,-.148,.528),Vector4(.226,1.514,-.134,.697),Vector4(.737,1.241,-.291,.649),
		Vector4(-.612,1.42,-.837,.534),Vector4(-.047,1.564,-.813,.719),Vector4(.602,1.366,-.932,.577)
	]
	for i in crest.size():
		var crown:Vector4=crest[i]
		var q:=Vector3(crown.x,crown.y,crown.z)
		var base:=Basis(Vector3.UP,i*.874)*Basis(Vector3.RIGHT,.214*cos(i*2.71))
		var shape:=Vector3(.586+.123*sin(i*.881),crown.w,.572+.089*cos(i*2.877))
		_clast(q,shape,base,i*1.914,slate.lerp(quartz,.164+.147*cos(i*2.371)),STONE,8,true)
	var dark:=Color("292a26")
	block(Vector3(.0,.482,.654),Vector3(1.656,1.65,.294),dark,STONE)
	for i in 7:
		_hewn(Vector3(.0,-.029,.941+i*.136),Vector3(1.327,.107,.129),.007,TEA*(.871+.173*cos(i)))
	for side:float in PAIR:
		var x:=.757*side
		var leg:=Vector3(x,.482,1.071)
		_hewn(leg,Vector3(.207,1.96,.231),.019,ELM)
		_hewn(leg+Vector3.UP*.117-Vector3.BACK*.261,Vector3(.148,1.744,.181),.013,TEA)
		beam(Vector3(x,.953,1.079),Vector3(.391*side,1.366,1.079),.134,.144,ASH)
		beam(Vector3(.794*side,.174,1.105),Vector3(1.193*side,.723,1.162),.087,.129,TEA)
		for level:float in [.136,1.259]:
			_hewn(Vector3(x,level,1.071),Vector3(.237,.123,.256),.008,IRON,METAL)
			_closed(Vector3(x,level,1.197),Vector3(x,level,1.221),.023,GILT,METAL,6)
		_hewn(Vector3(.487*side,.041,1.292),Vector3(.068,.039,.887),.004,ELM)
	for i in 8:
		var q:=Vector3((i-3.5)*.246,1.438,.881)
		_hewn(q,Vector3(.239,.083,.884),.006,TEA,WOOD,Basis(Vector3.LEFT,.078))
	_hewn(Vector3(.0,1.37,1.064),Vector3(2.143,.218,.267),.017,ASH)
	for s:float in PAIR:
		for k in 3:
			_hewn(Vector3(s*(.847+.046*k),1.37,1.064),Vector3(.032,.238,.284),.004,HEMP,CLOTH)
	_lantern(Vector3(-.834,1.052,1.371))
	for j in 2:
		var p:=Vector3(.964+j*.417,.015,1.454-j*.352)
		_basket(p,Color("ac8145"))
		for k in 7:
			var a:=TAU*k/7.
			var q:=p+Vector3(.133*cos(a),.37+.017*sin(k),.129*sin(a))
			_clast(q,Vector3(.079,.068,.066),Basis(Vector3.UP,a),k*2.194,Color("d5a64e") if k%3 else slate,METAL if k%3 else STONE,5)

func _checkpoint() -> void:
	# Front edge of the actual 5 by 5 gate footprint. Low laced panels bridge
	# the reach between attackers and the visible gatehouse during a siege.
	for side:float in PAIR:
		var x:=1.109*side
		var post:=Vector3(x,.0,.0)
		_closed(post-Vector3.UP*.562,post+Vector3.UP*.982,.081,TEA,WOOD,9)
		# Tapered iron boots, a burr at the water line and separate cap.
		# Drop the foot deep enough into the sloping ground for the
		# folded position as well as the closed one.
		turn(post,[[-.147,.096],[-.01,.105],[.092,.103],[.132,.092],[.151,.086]],IRON,METAL,10)
		_strap(post+Vector3.UP*.829,.093,.111,true)
		turn(post,[[.978,.085],[.995,.079],[1.015,.053],[1.021,.003]],IRON,METAL,10)
		for h in [.067,.881]:
			var bolt:=post+Vector3(0.,h,.069)
			_closed(bolt,bolt+Vector3.BACK*.043,.021,BRASS,METAL,7)
		_lashing(post+Vector3.UP*.477,.09)
		var cord:=post+Vector3(side*.047,.546,.066)
		_closed(cord,cord+Vector3(-side*.086,-.049,.029),.012,HEMP*.871,CLOTH,5)
		_closed(cord+Vector3(-side*.076,-.04,.027),cord+Vector3(-side*.057,-.113,.031),.01,HEMP*.945,CLOTH,5)
		beam(post+Vector3(-side*.054,.754,.0),post+Vector3(-side*.361,-.319,-.462),.081,.094,ELM)
	for j in 11:
		var x:=float(j-5)*.19
		var h:=.743+.062*sin(1.378*j)
		var wood:=ELM*(.936+.121*cos(j*3.763))
		_hewn(Vector3(x,.327,.0),Vector3(.181,h+.061,.074),.008,wood)
		var paint:=VERMILION.lerp(wood,.182+.313*(.5+.5*cos(2.77*j)))
		_hewn(Vector3(x,h-.091,.0),Vector3(.183,.049,.083),.004,paint)
		# Dark wet ends of the planks below the lower tie beam.
		_hewn(Vector3(x,-.023,.0),Vector3(.18,.226,.078),.006,wood.lerp(IRON,.476)*.769)
	for height:float in [.163,.516]:
		_hewn(Vector3(.0,height,.052),Vector3(2.321,.091,.052),.007,TEA)
		_hewn(Vector3(.0,height,-.052),Vector3(2.321,.071,.052),.007,ASH)
		for side:float in PAIR:
			for i in [1,5]:
				var p:=Vector3(.189*side*i,height,.071)
				_closed(p,p+Vector3.BACK*.022,.025,GILT,METAL,6)
	beam(Vector3(-.953,.158,-.081),Vector3(.917,.521,-.081),.06,.066,TEA)
	var diamond:=Basis(Vector3.FORWARD,.785)*Basis(Vector3.RIGHT,1.571)
	_hewn(Vector3(.0,.457,.094),Vector3(.271,.062,.271),.009,VERMILION.lerp(TEA,.19),WOOD,diamond)
	_hewn(Vector3(.0,.457,.124),Vector3(.186,.018,.186),.005,IRON,METAL,diamond)
	_closed(Vector3(.0,.456,.124),Vector3(.0,.456,.149),.057,GILT,METAL,11)
	_closed(Vector3(.0,.456,.145),Vector3(.0,.456,.159),.029,BRASS,METAL,8)

func _stone_task() -> void:
	for j in 8:
		var a:=TAU*j/7.
		var r:=.123+.043*cos(3.66*j)
		var p:=Vector3(sin(a),.0,cos(a))*(.231 if j<7 else .0)
		var h:=.293+.079*cos(j*2.19) if j<7 else .334
		var hue:=GRANITE*(.691+.216*cos(3.431*j))
		turn(p,[[-.214,r],[.044,r*1.371],[h*.653,r*1.216],[h,.762*r],[h+.019,.028]],hue,STONE,6,1.,.057)
		if j%2==1:
			var at:=p+Vector3.UP*(h-.015)
			_clast(at,Vector3(.074,.046,.061),Basis(Vector3.UP,a),j*.128,Color("c99b4e"),METAL,6)

func _joiners_task(repair:bool) -> void:
	for x:float in PAIR:
		for z:float in PAIR:
			var toe:=Vector3(x*.361,-.245,z*.326)
			var top:=Vector3(x*.316,.688,z*.128)
			beam(toe,top,.064,.063,TEA)
			_rod(toe.lerp(top,.836),toe.lerp(top,.904),.049,HEMP,CLOTH,7)
		block(Vector3(x*.317,.641,.0),Vector3(.091,.086,.436),ELM)
		block(Vector3(x*.343,.25,.0),Vector3(.071,.069,.501),ELM)
	block(Vector3(.0,.252,.0),Vector3(.813,.084,.103),TEA)
	for j in 3:
		block(Vector3(.0,.711,(j-1)*.143),Vector3(.996,.082,.134),ASH*(.926+.083*cos(j)))
	if repair:
		for s:float in PAIR:
			block(Vector3(s*.337,1.106,.037),Vector3(.069,.706,.081),TEA)
			beam(Vector3(s*.333,.75,.193),Vector3(s*.331,1.041,.071),.043,.039,ELM)
		for j in 5:
			var hue:=Color("7e4c34")*(.924+.139*sin(j*2.76))
			block(Vector3(.0,.821+.131*j,-.011),Vector3(.861,.125,.044),hue)
		_jug(Vector3(.401,.754,-.117),.527,STAIN)
	else:
		var p:=Vector3(.0,.817,-.047)
		block(p,Vector3(.871,.127,.173),ELM)
		for s:float in PAIR:
			block(p+Vector3(.309*s,.0,.0),Vector3(.069,.149,.181),IRON,METAL)
			turn(p+Vector3(.262*s,.061,.0),[[.0,.017],[.047,.016],[.057,.009]],GILT,METAL,6)
		turn(p+Vector3(-.103,.061,.045),[[.0,.016],[.019,.016],[.025,.003]],IRON,METAL,7)

func _stone_column(p:Vector3,r:float,h:float) -> void:
	turn(p,[[-.44,r],[h*.09,r],[h*.21,.918*r],[h*.78,.931*r],[h*.94,r*1.036],[h,r*.903],[h,.012]],GRANITE,STONE,8)
	turn(p,[[h*.231,r*.934],[h*.269,r*.925]],MOSS,STONE,8)

func _strap(p:Vector3,r:float,height:float,metal:bool) -> void:
	turn(p,[[.0,r],[height*.181,r*1.045],[height*.819,r*1.045],[height,r]],IRON if metal else HEMP,METAL if metal else CLOTH,10)

func _lashing(p:Vector3,r:float) -> void:
	for j in 3:
		var m:=p+Vector3.UP*.031*j
		turn(m,[[.0,r],[.01,r+.008],[.02,r+.009],[.031,r]],HEMP*(.914+.061*j),CLOTH,9)

func _spool(p:Vector3,k:float,hue:Color) -> void:
	var profile:=[[.0,.109*k],[.025*k,.146*k],[.04*k,.141*k],[.048*k,.091*k],[.346*k,.082*k],[.365*k,.145*k],[.388*k,.147*k],[.404*k,.113*k],[.404*k,.008]]
	turn(p,profile,ASH,WOOD,12)
	for j in 6:
		turn(p+Vector3.UP*(.054+.045*j)*k,[[.0,.12*k],[.022*k,.129*k],[.045*k,.12*k]],hue*(.867+.061*(j%4)),CLOTH,11)

func _corn_sack(p:Vector3,k:float,tone:=HEMP) -> void:
	turn(p,[[-.032,.126*k],[.036*k,.174*k],[.288*k,.211*k],[.392*k,.156*k],[.452*k,.058*k],[.497*k,.092*k],[.532*k,.027*k]],tone,CLOTH,10,.827,.076)
	turn(p,[[.425*k,.097*k],[.447*k,.083*k],[.473*k,.078*k]],TEA,CLOTH,8)
	turn(p,[[.149*k,.196*k],[.171*k,.206*k]],tone*.699,CLOTH,10,.828,.09)

func _granary() -> void:
	# 院仓。两座大小不等的架空囤与弧形蓑顶、笼篾、抬梁和木踏步。
	for j in 2:
		var x:=(j*2.-1.)*.89
		var z:=-.35+.186*j
		var h:=2.179-.375*j
		var r:=.895-.101*j
		var center:=Vector3(x,.0,z)
		for sign_x:float in PAIR:
			for sign_z:float in PAIR:
				var a:=center+Vector3(sign_x*r*.584,.0,sign_z*r*.584)
				_stone_column(a,.12,.386)
				turn(a,[[.286,.082],[.572,.082]],TEA,WOOD,7)
			block(center+Vector3(.0,.489,sign_x*r*.584),Vector3(r*2.154,.125,.118),ELM)
		turn(center,[[.573,r*.978],[.577,r],[h-.12,r*.964],[h,r*.944]],Color("aa8755"),CLOTH,24,1.,.039)
		for i in 18:
			var a:=TAU*i/18.
			var v:=Vector3(sin(a),0.,cos(a))
			_rod(center+v*r+Vector3.UP*.531,center+v*r*.952+Vector3.UP*(h+.057),.023,TEA,WOOD)
		for i in 9:
			var t:=i/8.
			var a:=center+Vector3.UP*lerpf(.576,h-.1,t)
			var width:=r*lerpf(1.037,.994,t)
			turn(a,[[.0,width],[.031,width+.003]],ELM if i%3 else TEA,WOOD,22,1.,.016)
		for n in 3:
			var p:=center+Vector3.UP*(h-.078+n*.174)
			var edge:=r*(1.174-.283*n)
			turn(p,[[.0,edge],[.048,edge+.012],[.238,edge-r*.381]],Color("8c7248")*(.907+.074*n),CLOTH,24,1.,.038)
		turn(center,[[h+.453,r*.345],[h+.634,r*.097],[h+.705,.018]],ASH,CLOTH,12,1.,.054)
		_lashing(center+Vector3.UP*(h+.561),.132)
		block(center+Vector3(.0,1.153,r),Vector3(.392,.336,.048),TEA)
		block(center+Vector3(.0,1.156,r+.027),Vector3(.319,.265,.021),CREAM,PAPER)
		for i in 3:
			var c:=Vector3(x,.07+i*.137,z+r+(.713-i*.213))
			block(c,Vector3(.73,.128,.232),ASH*(.915+.057*i))
	for s:float in PAIR:
		beam(Vector3(s*1.704,.122,-1.12),Vector3(s*.16,1.446,-1.12),.105,.112,ELM)
		beam(Vector3(.0,.458,-1.2),Vector3(.0,1.811,-1.2),.093,.096,TEA)

func _stockyard() -> void:
	# Loose cargo is grouped separately so a depleted store can hide it cheaply.
	var a:=Vector3(-1.471,.014,1.298)
	_barrel(a,.914)
	_corn_sack(a+Vector3(.384,0,.132),.904)
	_corn_sack(a+Vector3(.741,.0,.19),.987,PALE)
	_corn_sack(a+Vector3(.546,.33,.146),.831)
	_parcel(Vector3(.061,.036,1.251),.587)
	_parcel(Vector3(-.069,.631,1.216),.333)
	_wickery(Vector3(1.439,.008,1.296),.234,.427)

func _barrier() -> void:
	# 矮式木栅。朱漆挡板和端部垂穗在高视角下与常驻寨墙区分。
	for i in 5:
		var x:=(i-2)*.749
		for s:float in PAIR:
			var a:=Vector3(x,-.162,-s*.711)
			var b:=Vector3(x,1.297,s*.617)
			_closed(a,b,.111,ELM,WOOD,8,true)
			_rod(a.lerp(b,.746),a.lerp(b,.854),.126,IRON,METAL,8)
			_rod(a.lerp(b,.292),a.lerp(b,.358),.124,RATTAN,CLOTH,8)
			var plank:=Vector3(x,.76,s*.295)
			block(plank,Vector3(.547,.482,.101),TEA)
			_hewn(plank+Vector3(0,0,s*.059),Vector3(.412,.021,.374),.004,VERMILION,WOOD,Basis(Vector3.RIGHT,PI*.5))
			block(plank+Vector3(0,0,s*.083),Vector3(.157,.158,.023),GILT,METAL,Basis(Vector3.BACK,.785))
		_lashing(Vector3(x,.499,.0),.181)
	for s:float in PAIR:
		block(Vector3(0,.391,.276*s),Vector3(3.659,.162,.142),TEA)
		block(Vector3(0,.981,.39*s),Vector3(3.732,.145,.141),ASH)
		turn(Vector3(s*1.664,.0,.0),[[-.179,.105],[1.536,.091],[1.76,.071]],TEA,WOOD,8)
		turn(Vector3(s*1.664,1.679,.0),[[.0,.087],[.08,.147],[.138,.106],[.187,.01]],BRASS,METAL,8)
		for j in 4:
			block(Vector3(1.664*s,.059,(j-1.5)*.323),Vector3(.408,.078,.293),ELM)

func _wheelwright() -> void:
	# Workshop forecourt. Stand and axle set behind a sloping beam hoist.
	for s:float in PAIR:
		var base:=Vector3(2.22,.0,3.527+s*.421)
		_stone_column(base,.134,.248)
		beam(base+Vector3.UP*.164,Vector3(2.246,2.52,3.527),.162,.158,ASH)
		beam(Vector3(1.193,.087,3.527+s*.286),Vector3(2.233,1.32,3.527+s*.164),.11,.153,ELM)
	block(Vector3(2.087,2.41,3.503),Vector3(2.282,.154,.179),TEA)
	for x:float in [1.203,1.317]:
		_rod(Vector3(x,2.448,3.503),Vector3(x,.673,3.503),.019,HEMP)
	beam(Vector3(1.169,.679,3.094),Vector3(1.169,.679,3.918),.088,.063,ASH)
	for j in 5:
		var center:=Vector3(-2.244,.126+.109*j,3.462+.009*j)
		block(center,Vector3(1.741-.08*j,.101,.587-.04*j),ASH*(.814+.051*j))
	for n in 2:
		_barrel(Vector3(-3.191+.28*n,.0,3.507-.479*n),.784)
	turn(Vector3(-1.55,.636,3.55),[[.0,.115],[.256,.115],[.3,.113],[.308,.023]],IRON,METAL,11)
	_jug(Vector3(-2.46,.625,3.43),.842,Color("455950"))
	_lantern(Vector3(3.008,1.978,3.512))

func _rack() -> void:
	for s:float in PAIR:
		var x:=s*.72
		_stone_column(Vector3(x,.0,.0),.12,.208)
		turn(Vector3(x,.0,.0),[[.182,.052],[1.574,.049],[1.632,.009]],ELM,WOOD,7)
		_lashing(Vector3(x,1.402,0),.069)
	block(Vector3(0,1.437,.042),Vector3(1.846,.07,.072),ASH)
	for i in 3:
		var x:=(i-1)*.41
		var h:=.731+.079*cos(3.45*i)
		var rows:=[]
		for j in 8:
			var v:=j/7.
			var line:=PackedVector3Array()
			for k in 11:
				var u:=k/10.
				line.append(Vector3(x+(u-.5)*.378,1.464-v*h+.036*v*sin(7.*u+2.*i),.102+.026*sin(18.*u+v*1.861)+.021*v))
			rows.append(line)
		grid(rows,[INDIGO,CREAM,RED][i],CLOTH)
		for edge:float in PAIR:
			block(Vector3(x+.127*edge,1.464,.13),Vector3(.046,.094,.048),ELM)

func _barter() -> void:
	for n in 3:
		var x:=(n-1)*.486
		_basket(Vector3(x+.328,.0,1.341),[HEMP,INDIGO,RED][n])
		_spool(Vector3(x-.516,.862,-.417),.941,[JADE,CREAM,RUSSET][n])
	_corn_sack(Vector3(-.963,.0,1.196),1.1)
	_barrel(Vector3(-1.311,.0,1.257),.812)
	turn(Vector3(-1.567,.0,.39),[[-.177,.043],[2.726,.04],[2.811,.011]],ELM,WOOD,8)
	block(Vector3(-1.567,2.084,.393),Vector3(.435,.641,.098),TEA)
	block(Vector3(-1.567,2.084,.456),Vector3(.378,.588,.027),CREAM,PAPER)
	for y:float in [1.973,2.19]:
		block(Vector3(-1.567,y,.475),Vector3(.159,.158,.027),RUSSET,WOOD,Basis(Vector3.BACK,.785))

func _drum_at(base:Vector3,k:float) -> void:
	# Tan hides, a swelling body and bronze studs. This is a side-mounted drum.
	var rows:=[]
	for pair:Vector2 in [Vector2(-.31,.012),Vector2(-.31,.337),Vector2(-.253,.357),Vector2(.0,.381),Vector2(.253,.357),Vector2(.31,.337),Vector2(.31,.012)]:
		var line:=PackedVector3Array()
		for j in 20:
			var a:=TAU*j/20.
			line.append(base+k*Vector3(-sin(a)*pair.y,cos(a)*pair.y,pair.x))
		rows.append(line)
	grid(rows,VERMILION,WOOD,true)
	for s:float in PAIR:
		var p:=base+Vector3.BACK*(.315*s*k)
		_closed(p,p+Vector3.BACK*(s*.021*k),.334*k,CREAM,CLOTH,20)
		_closed(p+Vector3.BACK*(s*.021*k),p+Vector3.BACK*(s*.027*k),.131*k,TEA,CLOTH,12)
		for j in 12:
			var a:=j*TAU/12.
			var dot_pos:=p+k*Vector3(sin(a)*.312,cos(a)*.312,.021*s)
			_closed(dot_pos,dot_pos+Vector3.BACK*(s*.019*k),.014*k,GILT,METAL,5)

func _guard_drum() -> void:
	for s:float in PAIR:
		var p:=Vector3(.556*s,.0,.0)
		_stone_column(p,.122,.238)
		turn(p,[[.217,.057],[1.949,.053],[2.048,.021]],RED,WOOD,7)
		for edge:float in PAIR:
			beam(p+Vector3(0.,.026,edge*.452),p+Vector3.UP*1.042,.074,.084,TEA)
	block(Vector3(.0,.235,.0),Vector3(1.194,.057,.072),ELM)
	block(Vector3(.0,1.921,.0),Vector3(1.296,.091,.112),TEA)
	_drum_at(Vector3(0.,1.098,.0),1.31)
	_rod(Vector3(-.474,1.087,.0),Vector3(-.412,1.087,.0),.067,BRASS,METAL,7)
	_rod(Vector3(.474,1.087,.0),Vector3(.412,1.087,.0),.067,BRASS,METAL,7)
	block(Vector3(0,2.017,0),Vector3(1.512,.11,.86),TILES,TILE)
	for s:float in PAIR:
		beam(Vector3(0.,2.257,.0),Vector3(s*.827,2.049,.0),.826,.093,TILES,TILE)

func _crown() -> void:
	# Paired cloud scrolls sit over the thunder lodge's tile ridge. The crest,
	# bell and russet tie avoid reliance on the silhouette of its shared tower.
	turn(Vector3.ZERO,[[-.413,.168],[-.146,.183],[-.016,.333],[.151,.316],[.232,.171],[.276,.041]],Color("765037"),METAL,12)
	for side:float in PAIR:
		var p:=Vector3(side*.07,.173,.0)
		for j in 21:
			var u:=(j+1)/21.
			var a:=PI*(.961-u*2.334)
			var r:=lerpf(.467,.053,u)
			var q:=Vector3(side*(.553+r*cos(a)),.231+r*sin(a)*.776,.0)
			_rod(p,q,lerpf(.073,.038,u),BRASS,METAL,7)
			p=q
		turn(p,[[-.062,.028],[.0,.082],[.079,.014]],GILT,METAL,8)
		var at:=Vector3(.912*side,.164,.0)
		_rod(at,at-Vector3.UP*.289,.036,RUSSET,CLOTH)
		turn(at,[[-.472,.073],[-.295,.042],[-.224,.058],[-.197,.021]],VERMILION,CLOTH,9)
		turn(Vector3(side*.331,.0,.0),[[.384,.048],[.451,.091],[.527,.041],[.578,.008]],GILT,METAL,8)
	turn(Vector3.ZERO,[[.199,.128],[.296,.171],[.388,.067],[.553,.093],[.629,.066]],BRASS,METAL,8)

func _storm_bell() -> void:
	for s:float in PAIR:
		var p:=Vector3(s*1.006,0.,.0)
		_stone_column(p,.179,.273)
		turn(p,[[.231,.115],[2.707,.092],[2.773,.061]],RED,WOOD,8)
		beam(p+Vector3(0.,1.932,0.),Vector3(.415*s,2.568,.0),.114,.099,ELM)
		beam(p+Vector3(0.,.541,.0),Vector3(s*.376,.179,.0),.106,.11,TEA)
		_lashing(p+Vector3.UP*2.469,.114)
	block(Vector3(0,2.612,0),Vector3(2.778,.186,.207),TEA)
	for y:float in [1.413,1.531,1.957]:
		turn(Vector3.UP*y,[[.0,.38],[.041,.397],[.082,.38]],GILT,METAL,18)
	turn(Vector3.ZERO,[[.659,.543],[.714,.574],[.788,.48],[1.175,.412],[1.914,.386],[2.014,.355],[2.096,.273],[2.138,.083],[2.536,.051]],Color("78634a"),METAL,20,1.,.026)
	for y:float in [.711,.789,1.736]:
		var r:=.59 if y<.78 else (.497 if y<.92 else .407)
		turn(Vector3.UP*y,[[.0,r],[.046,r-.013]],BRASS,METAL,20)
	for i in 12:
		var a:=i*TAU/12.
		for j in 3:
			var pos:=Vector3(sin(a)*.416,1.032+.147*j,cos(a)*.416)
			turn(pos,[[-.041,.013],[-.008,.029],[.014,.028],[.036,.012]],BRASS,METAL,6)
	_lantern(Vector3(-1.264,2.211,.0))
	_lantern(Vector3(1.264,2.211,.0))

func _spirit_table() -> void:
	var bowl:=Vector3.UP*.878
	turn(bowl,[[.0,.196],[.093,.17],[.162,.273],[.32,.283],[.377,.319],[.39,.192],[.38,.005]],Color("8e6d41"),METAL,14,1.,.062)
	for i in 5:
		var a:=i*TAU/5.
		_rod(bowl+Vector3(.059*sin(a),.333,.059*cos(a)),bowl+Vector3(.179*sin(a),.893,.179*cos(a)),.013,RED,WOOD)
	turn(Vector3.UP*3.44,[[.0,.11],[.11,.197],[.248,.121],[.517,.085],[.715,.006]],GILT,METAL,8)
	# The front tablet needs a clear sightline from the foot of the stair.
	# Hang the two adjacent bells from the ends of the lintel instead.
	for i in range(1,8):
		var a:=i*TAU/8.
		var p:=Vector3(1.527*sin(a),2.244,1.527*cos(a))
		if i==1 or i==7:
			p=Vector3(.969 if i==1 else -.969,2.244,1.083)
		_rod(p,p+Vector3.UP*.263,.012,TEA,WOOD)
		turn(p,[[.0,.117],[.039,.091],[.118,.067],[.157,.042]],BRASS,METAL,8)
		_rod(p,p-Vector3.UP*.341,.016,RED,CLOTH)
		turn(p,[[-.413,.046],[-.151,.019],[-.117,.042],[-.06,.013]],STAIN,CLOTH,8)

func _cartouche() -> void:
	# Carved double suspension, a recessed blue-green tablet and bronze tips.
	# Origin lies at the centre of the ink field.
	for s:float in PAIR:
		var p:=Vector3(.161*s,.0,.0)
		_rod(p+Vector3.UP*.371,p+Vector3(.0,.644,-.134),.021,HEMP,CLOTH,6)
		block(Vector3(.221*s,.0,.0),Vector3(.049,.936,.094),TEA)
		block(Vector3(.0,.432*s,.0),Vector3(.572,.081,.127),ASH)
		for y:float in PAIR:
			var at:=Vector3(s*.204,y*.428,.064)
			_closed(at,at+Vector3.BACK*.018,.024,GILT,METAL,7)
		turn(p+Vector3.DOWN*.472,[[-.112,.029],[-.039,.057],[.0,.019]],BRASS,METAL,7)
	block(Vector3.ZERO,Vector3(.429,.807,.067),STAIN)
	for s:float in PAIR:
		block(Vector3(.0,.352*s,.052),Vector3(.337,.019,.017),GILT,METAL)
		block(Vector3(.167*s,.0,.052),Vector3(.017,.704,.017),GILT,METAL)

func _tally() -> void:
	# Each real occupant hangs one jade-green tally from the balustrade.
	var p:=Vector3(.0,.226,.0)
	_hewn(p,Vector3(.231,.032,.418),.009,JADE,CLOTH,Basis(Vector3.RIGHT,PI*.5))
	for side:float in PAIR:
		beam(p+Vector3(.091*side,.216,.0),p+Vector3(.041*side,.288,-.103),.014,.014,HEMP,CLOTH)
		beam(p+Vector3(.041*side,.288,-.103),p+Vector3(.036*side,.183,-.197),.014,.014,HEMP,CLOTH)
		block(p+Vector3(.095*side,.0,.016),Vector3(.012,.39,.009),GILT,METAL)
		block(p+Vector3(.0,.183*side,.016),Vector3(.179,.015,.011),GILT,METAL)
		block(p+Vector3(.0,.0,.021),Vector3(.142,.023,.011),GILT,METAL,Basis(Vector3.BACK,PI*.25*side))
	block(p+Vector3(.0,-.109,.018),Vector3(.117,.012,.009),GILT,METAL)
	_closed(p+Vector3(.0,.118,.012),p+Vector3(.0,.118,.036),.025,HEMP,CLOTH,8)
	turn(Vector3(.0,.031,.0),[[-.143,.029],[-.126,.029],[-.018,.012],[.017,.018]],VERMILION,CLOTH,7)

func _pots() -> void:
	for i in 3:
		var x:=.361*(i-1)
		var p:=Vector3(x,0.,.072*cos(i*2.163))
		_jug(p,1.02+.171*sin(i*1.45),POT)
		turn(p,[[.384,.119],[.435,.091],[.439,.026]],RED,CLOTH,8)

func _trap_shape(key:String) -> void:
	# A stable marker silhouette and three different ground motifs. The marker
	# stays at (0,0,0), even if gameplay has multiple tokens on the same tile.
	match key:
		"trap_logs":
			for i in 3:
				var a:=Vector3(-.83+.047*i,.092+.113*(i%2),-.414-.098*i)
				var b:=a+Vector3(1.481,.015,(i-1)*.105)
				_closed(a,b,.123,ELM if i%2 else TEA,WOOD,9,true)
				for t:float in [.162,.82]:
					_rod(a.lerp(b,t),a.lerp(b,t+.047),.139,HEMP,CLOTH,9)
			for p:Vector3 in [Vector3(.468,.0,.252),Vector3(-.474,.0,.246),Vector3(.243,.0,.453)]:
				turn(p,[[-.05,.13],[.094,.178],[.197,.114],[.249,.023]],GRANITE,STONE,6,1.237,.124)
		"trap_pit":
			turn(Vector3.ZERO,[[-.091,.704],[.044,.722],[.097,.639],[.057,.491],[.057,.003]],Color("514436"),STONE,13,.892,.091)
			for i in 9:
				var a:=i*TAU/9.
				var r:=Vector3(sin(a),.0,cos(a))
				var tangent:=Vector3(-r.z,0,r.x)
				beam(r*.177+Vector3.UP*.08,r*.739+tangent*.086+Vector3.UP*.103,.091,.026,HEMP,CLOTH)
				beam(r*.674-tangent*.229+Vector3.UP*.094,r*.637+tangent*.261+Vector3.UP*.123,.056,.024,MOSS,CLOTH)
		"trap_oil":
			for s:float in PAIR:
				var p:=Vector3(s*.416,.0,-.222)
				_jug(p,1.162,Color("604439"))
				turn(p,[[.363,.153],[.431,.098],[.481,.085],[.497,.013]],VERMILION,CLOTH,10)
				_lashing(p+Vector3.UP*.266,.197)

func _gate_seat(on_slope:=true) -> void:
	# 两翼门墩跨越坡折，石槛上表面与门叶下沿齐平。埋地部分跟随寨门一同撤除。
	# 展台没有坡地，无须显示埋在地下的基石。
	if on_slope:
		block(Vector3(0,-.55,0),Vector3(8.463,1.14,.662),GRANITE*.81,STONE)
		for i in range(-5,6):
			var stone:=GRANITE*(.964+.057*cos(i*3.24+.7))
			_hewn(Vector3(i*.766,-.063,0),Vector3(.756,.183,.739),.012,stone,STONE,Basis.IDENTITY,false)
	for sx:float in PAIR:
		for sz:float in PAIR:
			var anchor:=Vector3(4.764*sx,0.,.832*sz)
			if on_slope:
				turn(anchor,[[-1.282,.424],[-.484,.421],[-.382,.389]],GRANITE*.92,STONE,8)
			_stone_column(anchor,.392,.414)
			turn(anchor,[[.368,.289],[.528,.263],[.611,.198],[2.536,.176]],Color("653c2b"),WOOD,10)
			for h:float in [.631,1.378,2.183]:
				_strap(anchor+Vector3.UP*h,.216,.115,true)
			beam(anchor+Vector3(.0,1.661,.0),Vector3(4.107*sx,2.537,.872*sz),.148,.192,TEA)
		var stone:=Vector3(sx*4.074,.143,1.499)
		if on_slope:
			block(stone-Vector3.UP*.739,Vector3(.621,1.208,.594),GRANITE*.874,STONE)
		_hewn(stone,Vector3(.659,.287,.611),.019,GRANITE,STONE)
		_hewn(stone+Vector3.UP*.239,Vector3(.467,.267,.428),.014,PALE,STONE)
		turn(stone,[[.373,.186],[.452,.243],[.564,.187],[.609,.021]],GRANITE,STONE,8,1.,.1)
		turn(Vector3(4.629*sx,2.38,1.348),[[.0,.067],[.422,.044]],TEA,WOOD,7)
		_lantern(Vector3(4.629*sx,2.064,1.348))

func gate_guides(rise:float)->ArrayMesh:
	# 两道青石承轨位于通行区外。升轴抬起门扇后，底边稳落在铜包木轨上。
	for side:float in PAIR:
		var x:=side*3.61
		# 门槛原来低于平地，只剩一根连续的黄线。将铜轨嵌入两列磨圆的
		# 马蹄石，止抵放在开门弧外。轨面、钉头均在原铜钉顶标高以内。
		var bronze:=Color("826342")
		var patina:=Color("52564b")
		for j in 6:
			var z:=-1.635-j*.508
			var age:=.5+.5*sin(j*48.254+3.84*side)
			var width:=.761+.071*age
			var base:=Vector3(x,rise-.57,z)
			block(base,Vector3(width-.09,.95,.503),GRANITE*.73,STONE)
			_hewn(base+Vector3.UP*.463,Vector3(width,.189,.499),.021,GRANITE*.799,STONE)
			for lip:float in PAIR:
				var reach:=(width-.193)*.5
				var rock:=Vector3(x+lip*(reach*.5+.096),rise-.069,z)
				var pigment:=GRANITE.lerp(STAIN,.093+.097*age)*(.856+.171*age)
				_hewn(rock,Vector3(reach,.144+.008*cos(j*1.72+lip),.497),.017,pigment,STONE)
			_hewn(Vector3(x,rise-.064,z),Vector3(.192,.103,.494),.009,TEA)
			_hewn(Vector3(x,rise-.007,z),Vector3(.15,.035,.499),.006,bronze.lerp(patina,age*.663),METAL)
			for lip:float in PAIR:
				var bolt:=Vector3(x+lip*.036,rise+.01,z+.168*lip)
				_closed(bolt,bolt+Vector3.UP*.006,.016,IRON,METAL,8)
		var end:=Vector3(x,rise-.092,-4.59)
		_hewn(end,Vector3(.809,.196,.313),.024,GRANITE*.857,STONE)
		_hewn(end+Vector3(0.,.097,-.053),Vector3(.368,.021,.153),.007,patina,METAL)
		for lip:float in PAIR:
			var peg:=end+Vector3(lip*.119,.101,-.051)
			_closed(peg,peg+Vector3.UP*.007,.023,IRON,METAL,8)
		if rise<=.0:continue
		for face:float in PAIR:
			var shoe:=Vector3(4.315*side,rise-.308,.972*face)
			block(shoe-Vector3.UP*(rise*.5+.177),Vector3(.744,rise+.694,.748),GRANITE*.84,STONE)
			_hewn(shoe,Vector3(.792,.166,.789),.019,PALE,STONE)
			var post:=Vector3(4.764*side,2.373,.832*face)
			_closed(post,post+Vector3.UP*(rise+.316),.172,ELM,WOOD,10)
			_strap(post+Vector3.UP*.097,.183,.088,true)
		# 轴下段藏入门基，上段与门楼模型中的铜轴衔接。
		var pin:=Vector3(4.174*side,.012,-.428)
		_closed(pin,pin+Vector3.UP*(rise+.068),.088,IRON,METAL,12)
		_strap(pin+Vector3.UP*.135,.155,.142,true)
		beam(pin+Vector3.UP*.136,Vector3(4.315*side,.148,-.972),.155,.09,IRON,METAL)
	if rise>.0:
		# 檐下横额在开闭弧线前方，遮住升轴行程。旧门匾及漆画仍留在楼身上。
		_hewn(Vector3(.0,2.59+rise*.5,.538),Vector3(8.638,rise+.151,.187),.017,TEA)
		for y:float in [2.521,2.633+rise]:
			_hewn(Vector3(.0,y,.647),Vector3(8.671,.077,.081),.01,VERMILION)
		for j in range(-6,7):
			var p:=Vector3(j*.636,2.59+rise*.5,.641)
			_hewn(p,Vector3(.071,rise+.067,.039),.006,ELM)
			_closed(p,p+Vector3.BACK*.038,.036,GILT,METAL,8)
	return finish()

func _gate_iron() -> void:
	for i in 13:
		var x:=.161+i*.321
		var hue:=ELM*(.923+.079*cos(i*4.771))
		_hewn(Vector3(x,1.323,.0),Vector3(.314,.221,2.606),.013,hue,WOOD,Basis(Vector3.RIGHT,PI*.5))
	for s:float in PAIR:
		for y:float in [.201,1.328,2.471]:
			_hewn(Vector3(2.082,y,.114*s),Vector3(4.164,.075,.164),.009,TEA,WOOD,Basis(Vector3.RIGHT,PI*.5))
		beam(Vector3(.178,.271,.154*s),Vector3(3.996,2.403,.154*s),.079,.117,ELM)
	# Metal bosses, forged straps and a centre ring on each face of one leaf.
	for s:float in PAIR:
		for row in 3:
			var y:=.437+row*.789
			_hewn(Vector3(2.088,y,s*.152),Vector3(4.052,.067,.112),.007,IRON,METAL,Basis(Vector3.RIGHT,PI*.5))
			for i in 7:
				var p:=Vector3(.316+i*.59,y,.194*s)
				_closed(p,p+Vector3.BACK*(s*.03),.042,GILT,METAL,7)
		for i in 4:
			var x:=(i+1)*.849
			block(Vector3(x,1.25,s*.114),Vector3(.098,2.466,.071),TEA)
		var center:=Vector3(3.827,1.171,.234*s)
		var start:=center+Vector3.UP*.126
		for i in 13:
			var angle:=TAU*(i+1)/13.
			var next:=center+Vector3(.119*sin(angle),.126*cos(angle),.0)
			_rod(start,next,.022,BRASS,METAL,6)
			start=next
		_rod(center+Vector3.UP*.136,center+Vector3.UP*.13-Vector3.BACK*(s*.143),.037,BRASS,METAL,7)

func _gate_scar(moving_leaf:=false) -> void:
	for s:float in PAIR:
		for n in 7:
			var x:=s*(1.1+(n%4)*.799)
			var height:=.634+absf(sin(n+.817))*1.029
			var p:=Vector3(x,height,.202*s)
			var q:=p+Vector3(.233*s,.177*sin(2.36*n),.014*s)
			var r:=q+Vector3(.129*s,.194*cos(1.971*n),.031*s)
			if moving_leaf:
				# 门扇都以铰轴为原点，局部 X 向门心。裂纹贴合木板两面，随扇页开合与倒伏。
				p=Vector3(4.174-absf(p.x),p.y,.12*s)
				q=Vector3(4.174-absf(q.x),q.y,.118*s)
				r=Vector3(4.174-absf(r.x),r.y,.121*s)
			beam(p,q,.034,.048,DARK)
			beam(q,r,.042,.052,DARK)
			beam(q,r+Vector3(0.,.102,.061*s),.038,.037,ASH)

func _notice() -> void:
	_stone_column(Vector3.ZERO,.248,.342)
	turn(Vector3.ZERO,[[.284,.098],[2.068,.078],[2.165,.021]],TEA,WOOD,7)
	for i in 4:
		var k:=.916+.068*sin(2.38*i)
		block(Vector3(.0,.761+.334*i,.0),Vector3(.617,.329,.142),ASH*k)
	for s:float in PAIR:
		block(Vector3(s*.32,1.271,.0),Vector3(.076,1.479,.199),TEA)
		block(Vector3(.0,1.271,s*.084),Vector3(.537,1.273,.041),STAIN)
		block(Vector3(.0,1.27+s*.704,0),Vector3(.838,.107,.241),ELM)
	beam(Vector3(-.44,2.13,.0),Vector3(.44,2.13,.0),.497,.093,TILES,TILE)
	for i in 5:
		turn(Vector3((i-2)*.144,2.136,.0),[[.0,.062],[.041,.064],[.053,.038],[.066,.011]],GRANITE,TILE,7,4.11)
	_lashing(Vector3.UP*.416,.107)

func _rig() -> void:
	for s:float in PAIR:
		turn(Vector3(s*.477,.0,0.),[[-1.436,.091],[.767,.071],[.826,.018]],ELM,WOOD,7)
		_lashing(Vector3(s*.477,.526,0),.091)
	beam(Vector3(-.602,.681,.0),Vector3(.602,.681,.0),.121,.114,TEA)
	for i in 3:
		var y:=.487+i*.034
		_rod(Vector3(-.429,y,.0),Vector3(.429,y,.0),.018,HEMP)

func _towline() -> void:
	# Unit span along Z. A world-space frame between the cleat and the mooring
	# post stretches only the span. The rope gauge and the sag stay independent.
	var rows:=[]
	var bands:=PackedFloat32Array()
	for j in 23:
		var t:=j/22.
		var q:=Vector3(.0,-.597*t*(1.-t),t)
		var tangent:=Vector3(.0,.597*(2.*t-1.),1.).normalized()
		var down:=Vector3.RIGHT.cross(tangent)
		var ring:=PackedVector3Array()
		for i in 6:
			var a:=TAU*i/6.+.102*j
			ring.append(q+(Vector3.RIGHT*sin(a)+down*cos(a))*(.018+.001*sin(i*PI*.5+j*1.17)))
		rows.append(ring)
		bands.append(.89+.173*cos(j*2.675))
	grid(rows,HEMP,CLOTH,true,bands)

func _moorage() -> void:
	for i in 2:
		var p:=Vector3(.714*i,.0,.0)
		turn(p,[[-1.684,.13],[.282,.122],[1.119,.106],[1.158,.127],[1.25,.123],[1.271,.012]],ELM,WOOD,9)
		_strap(p+Vector3.UP*.417,.127,.106,true)
		_lashing(p+Vector3.UP*.924,.12)
	beam(Vector3(-.147,.673,0.),Vector3(.863,.673,.0),.142,.134,ASH)
	for i in 2:
		var path:=Vector3(.0,.991+i*.04,.0)
		for j in 8:
			var t:=(j+1)/8.
			var q:=Vector3(t*.714,.991-.153*sin(t*PI)+i*.04,0.)
			_rod(path,q,.021,HEMP)
			path=q

func _brazier() -> void:
	_stone_column(Vector3.ZERO,.267,.246)
	for i in 3:
		var n:=Vector3(sin(i*TAU/3.),0.,cos(i*TAU/3.))
		_rod(n*.152+Vector3.UP*.161,n*.297+Vector3.UP*.968,.038,IRON,METAL,8)
	turn(Vector3.ZERO,[[.378,.084],[.611,.127],[.767,.29],[.911,.328],[.971,.393],[1.,.361],[.936,.293],[.902,.012]],Color("54402f"),METAL,12)
	for i in 8:
		var a:=TAU*i/8.
		var n:=Vector3(sin(a),0.,cos(a))
		_rod(n*.292+Vector3.UP*.737,n*.426+Vector3.UP*1.281,.024,IRON,METAL,6)
	turn(Vector3.ZERO,[[1.187,.407],[1.239,.423]],BRASS,METAL,12)
	for i in 5:
		var a:=TAU*i/5.
		var p:=Vector3(sin(a)*.18,.913,cos(a)*.18)
		block(p,Vector3(.117,.124,.366),TEA,WOOD,Basis(Vector3.UP,a).rotated(Vector3.RIGHT,.437))

func _trail() -> void:
	for i in 5:
		var p:=Vector3((i-2)*.331,.0,.136*sin(i*4.173))
		var r:=.117+.084*absf(sin(7.654*i))
		turn(p,[[-.162,r],[.012,r*1.227],[.078,r*.786],[.092,.012]],GRANITE*(.796+.187*cos(1.913*i)),STONE,6,1.109,.143)

func _banner_pole() -> void:
	_stone_column(Vector3.ZERO,.323,.357)
	turn(Vector3.ZERO,[[.268,.133],[1.634,.099],[4.149,.081],[5.758,.074],[6.026,.059]],ELM,WOOD,11)
	for sign_x:float in PAIR:
		var side:=sign_x*.504
		beam(Vector3(side,.024,.0),Vector3.UP*.841,.102,.104,TEA)
		beam(Vector3(.0,.024,side),Vector3.UP*.841,.102,.104,TEA)
	for y:float in [.917,1.06,2.807,3.014,5.475,5.627]:
		_strap(Vector3.UP*y,.114 if y<2. else .093,.098,true)
	turn(Vector3.UP*5.914,[[.0,.077],[.123,.119],[.173,.181],[.276,.201],[.368,.119],[.472,.073],[.549,.022]],BRASS,METAL,12)
	_closed(Vector3(-.252,5.838,.0),Vector3(1.527,5.838,.0),.049,ELM,WOOD,10,true)
	_lashing(Vector3.UP*5.794,.113)
	for i in 5:
		var x:=.193+.308*i
		_rod(Vector3(x,5.699,.0),Vector3(x,5.887,.0),.023,HEMP,CLOTH,7)
	for s:float in PAIR:
		var x:=.629+s*.894
		_rod(Vector3(x,5.835,.0),Vector3(x,5.564,.0),.015,RATTAN)
		turn(Vector3(x,5.563,.0),[[-.421,.074],[-.157,.036],[-.102,.059],[-.047,.027],[.0,.009]],VERMILION,CLOTH,8)
		_strap(Vector3(x,5.437,.0),.055,.037,false)

func _stone_pad() -> void:
	# Normalized 2 x 2 x 1 metre retaining base. The mortar is set behind
	# each split face. The thin coping stays just below the building floor.
	block(Vector3(.0,-.57,.0),Vector3(1.916,.928,1.916),MOSS,STONE)
	_hewn(Vector3(.0,-.064,.0),Vector3(2.01,.117,2.01),.011,GRANITE,STONE,Basis.IDENTITY,false)
	for side in 4:
		var turn_by:=Basis(Vector3.UP,side*PI*.5)
		for row in 4:
			var n:=5 if (side+row)%2 else 4
			var width:=1.934/n
			var last:=-.947
			for i in n:
				var stop:=.987 if i==n-1 else (-.947+(i+1)*width+.043*sin(i*5.84+side*1.135+2.473*row))
				var center:=Vector3((last+stop)*.5,-.253-.227*row,.969)
				var colour:=GRANITE*(.721+.121*sin(row*3.62+i*1.17+side)+.134*(1.-row/3.))
				block(turn_by*center,Vector3(stop-last-.006,.218,.054),colour,STONE,turn_by)
				last=stop

func _stone_foot() -> void:
	# Battered stone apron against the soil under a two-metre wall panel.
	for j in 3:
		var h:=.276
		var n:=3 if j%2 else 2
		for i in n:
			var w:=2./n
			var hue:=GRANITE*(.739+.184*cos(j*1.971+i*6.167))
			var p:=Vector3(-1.+w*(i+.5),.028+h*(j-1),.0)
			_hewn(p,Vector3(w-.017,h-.009,1.392-.046*j),.018,hue,STONE,Basis.IDENTITY,false)
	for s:float in PAIR:
		var p:=Vector3(.0,.337,.646*s)
		block(p,Vector3(2.,.093,.171),MOSS,STONE)
		for n in 2:
			var x:=n-.52
			beam(p+Vector3(x,-.273,.066*s),p+Vector3(x,.25,-.084*s),.116,.167,GRANITE,STONE)

func _corner() -> void:
	# The stock tower supplies four main columns and its masonry core.
	# Four additional battered buttresses catch the change of wall direction.
	for x:float in PAIR:
		for z:float in PAIR:
			var root:=Vector3(1.225*x,.0,1.225*z)
			for i in 4:
				var r:=.499-.052*i
				var tint:=GRANITE*(.783+.078*cos(2.*i+x+z))
				var h:=.39
				_hewn(root+Vector3.UP*(h*i-.373),Vector3(r,h-.011,r),.018,tint,STONE,Basis.IDENTITY,false)
			_hewn(root+Vector3.UP*1.052,Vector3(.392,.131,.392),.018,PALE,STONE)
			beam(root+Vector3.UP*1.111,Vector3(x*1.011,2.116,z*1.011),.136,.106,TEA)
			for j in 2:
				turn(root,[[.964+.116*j,.201],[1.018+.116*j,.189]],MOSS,STONE,8)
			_strap(Vector3(x*1.107,1.476,z*1.131),.167,.103,true)

func _watch_seat() -> void:
	# A complete two-metre panel replaces a palisade section, not a separate
	# gameplay object. The masonry core carries the beacon and its bronze rail.
	block(Vector3(.0,.527,.0),Vector3(1.994,2.18,1.007),MOSS,STONE)
	for side:float in PAIR:
		for j in 5:
			var count:=2 if j%2==0 else 3
			for i in count:
				var span:=2./count
				var tint:=GRANITE*(.837+.13*sin(i*3.17+j*2.14+side))
				block(Vector3(-1.+(i+.5)*span,.124+j*.315,side*.516),Vector3(span-.012,.303,.116),tint,STONE)
		for s:float in PAIR:
			var p:=Vector3(.808*s,.0,.438*side)
			turn(p,[[.128,.128],[1.971,.098],[2.294,.12]],TEA,WOOD,7)
			for h:float in [.348,1.461,1.906,2.133]:
				_strap(p+Vector3.UP*h,.136,.075,true)
		block(Vector3(.0,1.726,.48*side),Vector3(2.,.182,.262),ELM)
		beam(Vector3(-.784,1.794,.52*side),Vector3(.784,2.287,.52*side),.117,.105,TEA)
	block(Vector3(.0,2.262,.0),Vector3(2.049,.193,1.227),ELM)
	_hewn(Vector3(.0,2.384,.0),Vector3(1.36,.134,1.16),.024,PALE,STONE)

func _booth() -> void:
	for x:float in PAIR:
		for z:float in PAIR:
			var a:=Vector3(x*.853,.0,z*.493)
			turn(a,[[-.546,.079],[2.231,.067],[2.397,.053]],ELM,WOOD,7)
			_lashing(a+Vector3.UP*2.024,.079)
			beam(a+Vector3.UP*1.742,a+Vector3(-x*.397,2.181,.0),.062,.067,TEA)
		block(Vector3(.0,2.182,x*.493),Vector3(2.281,.099,.084),ASH)
		block(Vector3(x*.854,2.279,.0),Vector3(.087,.103,1.467),ELM)
	_lantern(Vector3(.856,1.765,.605))
	_lantern(Vector3(-.856,1.765,.605))
	_awning(1.274,.869,2.318,.318,.031,Color("706745"))
	_corn_sack(Vector3(-.637,.0,.31),1.097)
	_corn_sack(Vector3(-.21,.0,.31),.963,RATTAN)
	_parcel(Vector3(.316,.0,.064),.564)
	_barrel(Vector3(.701,.0,-.07),.864)

func _boardwalk() -> void:
	for i in 12:
		var k:=.927+.133*sin(i*5.299)
		var a:=Vector3(.0,-.057,(i-5.5)*.16667)
		_hewn(a,Vector3(1.994,.114,.157),.006,ASH*k)
		for s:float in PAIR:
			turn(a+Vector3(.672*s,.052,.0),[[.0,.017],[.01,.019],[.011,.001]],IRON,METAL,5)
	for s:float in PAIR:
		block(Vector3(s*.673,-.154,.0),Vector3(.139,.172,2.),ELM)
		for z:float in PAIR:
			turn(Vector3(s*.672,.0,z*.738),[[-1.679,.119],[-.28,.094],[-.161,.094]],TEA,WOOD,7)
		beam(Vector3(-.663,-1.13,s*.753),Vector3(.639,-.246,s*.753),.093,.067,ELM)
