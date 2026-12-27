extends "res://chronicle/trials/shore_props.gd"
## 楼船的外舷和首尾船台。中央 74 × 40 米的甲板由场地铺设，局部正 X 指向船首。
const RAIL_RED := Color("ad3526")
const POLISHED := Color("e6b765")
const DECK_WOOD := Color("9f6c46")

func hull_frame() -> ArrayMesh:
	# 每个肋位只记一侧的半宽，首尾甲板与护栏共用同一套折线。
	var ribs := PackedVector2Array()
	for i in 5:
		var t := 1.-i*.25
		ribs.append(Vector2(-37.-6.*t,20.-5.*t*t))
	for i in range(1,38):
		ribs.append(Vector2(-37.+2.*i,20.))
	for i in range(1,13):
		var t := i/12.
		ribs.append(Vector2(37.+9.*(1.49*t-.49*t*t),20.-19.*pow(t,1.32)))
	var edge := PackedVector3Array()
	for i in ribs.size():
		var rib := ribs[i]
		edge.append(Vector3(rib.x,0.,-rib.y))
		if i>0 and (rib.x<=-37. or rib.x>37.):
			_overhang(ribs[i-1],rib,i)
	for i in range(ribs.size()-1,-1,-1):
		edge.append(Vector3(ribs[i].x,0.,ribs[i].y))
	for i in range(1,15):
		edge.append(Vector3(-43.,0.,15.-i*2.))
	for i in edge.size():
		_gunwale(edge[i],edge[(i+1)%edge.size()])
	_stem(ribs[-3],ribs[-2])
	return finish()

func _overhang(a:Vector2,b:Vector2,station:int) -> void:
	# 短板横向铺设。缝底的一层暗衬让低角度也看不到江水。
	panel(Vector3(a.x,-.052,-a.y),Vector3(a.x,-.052,a.y),
			Vector3(b.x,-.052,b.y),Vector3(b.x,-.052,-b.y),DARK)
	var strips := ceili((b.x-a.x)/.42)
	for j in strips:
		var p := a.lerp(b,(j+.018)/strips)
		var q := a.lerp(b,(j+.982)/strips)
		var count := maxi(1,roundi((p.y+q.y)/4.4))
		var z := -1.
		for i in count:
			var joint := 1. if i==count-1 else -1.+(2.*i+2.+.47*sin(j*3.32+station+1.48*i))/count
			var tint := DECK_WOOD*(.91+.089*sin(i*3.38+j*2.77+station*1.84))
			panel(Vector3(p.x,0.,p.y*z+.009),Vector3(p.x,0.,p.y*joint-.009),
					Vector3(q.x,0.,q.y*joint-.009),Vector3(q.x,0.,q.y*z+.009),tint)
			z=joint

func _rail_height(x:float) -> float:
	return .69+.16*smoothstep(37.,43.,absf(x))+.36*smoothstep(43.,46.,x)

func _gunwale(a:Vector3,b:Vector3) -> void:
	var h := _rail_height(a.x)
	var k := _rail_height(b.x)
	var u := Vector3.UP
	var foot_a := Vector3(a.x*.965,-2.34,a.z*.927)
	var foot_b := Vector3(b.x*.965,-2.34,b.z*.927)
	panel(a,b,b-u*.19,a-u*.19,LACQUER)
	panel(a-u*.19,b-u*.19,b-u*.26,a-u*.26,COPPER,METAL)
	panel(a-u*.26,b-u*.26,foot_b,foot_a,TEA)
	beam(a+u*.074,b+u*.074,.251,.155,RAIL_RED)
	beam(a+u*.154,b+u*.154,.26,.041,COPPER,METAL)
	beam(a+u*.49*h,b+u*.49*k,.084,.093,ELM)
	beam(a+u*h,b+u*k,.163,.118,RAIL_RED)
	block(a+u*h*.51,Vector3(.175,h+.14,.175),LACQUER)
	# 每隔八米嵌一枚铜套。邻近的矮桩用平顶，以免连成密集亮点。
	var socket := absf(a.z)==20. and int(a.x+37.)%8==0
	if socket or a.x==46. or (a.x==-43. and absf(a.z)==15.):
		turn(a,[[h-.06,.142],[h+.12,.142],[h+.17,.104],[h+.238,.133],
				[h+.327,.086],[h+.368,.002]],POLISHED,METAL,8)
		var outer := a.direction_to(b).cross(Vector3.DOWN)
		var shield := a.lerp(b,.5)+outer*.102+u*.388
		_closed(shield,shield+outer*.054,.224,COPPER,METAL,8,true)
		_closed(shield+outer*.054,shield+outer*.085,.15,STAIN,WOOD,8)
		_closed(shield+outer*.085,shield+outer*.132,.081,POLISHED,METAL,8)
	else:
		block(a+u*(h+.088),Vector3(.19,.065,.19),COPPER,METAL)

func _stem(inner:Vector2,outer:Vector2) -> void:
	# 船首上翘的护木，两边镶铜包角与鱼眼。
	var heel := Vector3(45.19,.04,0.)
	var brow := Vector3(46.,1.62,0.)
	beam(heel,brow,.534,.534,RAIL_RED)
	beam(heel.lerp(brow,.8),brow,.589,.592,COPPER,METAL)
	for s:float in SIDES:
		var cheek := brow+Vector3(.0,-.23,s*.25)
		var tip := Vector3(inner.x,_rail_height(inner.x)+.065,s*inner.y)
		var bend := Vector3(outer.x,_rail_height(outer.x)+.078,s*outer.y)
		beam(cheek,bend,.148,.143,POLISHED,METAL)
		beam(bend,tip,.125,.123,COPPER,METAL)
		var outward := Vector3(.94,.0,.34*s)
		var eye := Vector3(45.84,.667,.68*s)
		_closed(eye,eye+outward*.291,.32,RAIL_RED,WOOD,12,true)
		_closed(eye+outward*.291,eye+outward*.333,.263,POLISHED,METAL,12)
		_closed(eye+outward*.333,eye+outward*.381,.164,COAL,WOOD,12)
