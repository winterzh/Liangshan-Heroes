extends "res://chronicle/terrain/atelier.gd"
## Low relief meadow around the working courtyard and the two marsh banks.
## The graphics carry no navigation or gathering state. Each patch is a small
## indexed mesh. The individual blades curve, turn and narrow to their tips.
const LAYERS:=["Orchard","Sedge","Releaf","Bulrush"]
const LUSH:=Color("8d9955")
const SAGE:=Color("697c48")
const DRY:=Color("c1a669")
const ROOT:=Color("645938")
const FERN:=Color("506c47")
const CUT:=Color("b99869")
const STEM:=Color("788658")
const LEAF:=Color("9d6634")
const WIND=preload("res://chronicle/terrain/understory.gdshader")

func _blade(p:Vector3,a:float,tall:float,reach:float,width:float,tint:Color,lean:float,broad:=false) -> void:
	var f:=Vector3(sin(a),.0,cos(a))
	var r:=Vector3(f.z,.0,-f.x)
	var start:=points.size()
	for i in 4:
		var t:=float(i)/3.
		var bulge:=sin(PI*t)
		var step:=p+f*reach*t*t+Vector3.UP*(tall*t+bulge*lean)
		var cross:=r*(1.-.2*t)+Vector3.UP*(.24*sin(7.256*a)*t)
		var half:=width*(.442+.629*bulge if broad else .976-.35*t)
		if i==3:half*=.046
		var edge:=cross*half
		var hue:=ROOT.lerp(tint,.161+.839*sqrt(t))*(.548+.548*t)
		var normal:=(f*(.553-.875*t)+Vector3.UP*.927).normalized()
		vertex(step-edge,(normal-r*.237).normalized(),hue,17,.0,t)
		vertex(step+edge,(normal+r*.237).normalized(),hue*1.11,17,1.,t)
		if i:
			var j:=start+2*i
			_quad(j-2,j-1,j+1,j)

func _meadow() -> void:
	for i in 22:
		var a:=i*2.4
		var seed:=.5+.5*cos(i*2.983)
		var rise:=.094+.141*seed+.049*sin(i*3.817)
		var base:=Vector3(sin(a)*.272,-.063,cos(a)*.263)*(.46+.561*sin(i*3.17))
		var hue:=LUSH.lerp(SAGE,.483+.456*sin(i*2.387))
		if i%7==2:hue=DRY
		_blade(base,a,rise,.089+.105*seed,.009+.012*seed,hue,.037)
	for i in 4:
		var p:=Vector3(.211*sin(i*2.044),-.064,.176*cos(i*2.713))
		var h:=.241+.063*cos(3.761*i)
		var d:=Vector3(.05*sin(i),h,.066*cos(i))
		var cross:=Vector3(.005*cos(i),.0,-.005*sin(i))
		panel(p-cross,p+cross,p+d+cross,p+d-cross,STEM,CLOTH)
		var spike:=p+d
		var blade:=d*.133
		panel(spike-blade,spike+cross*2.052,spike+blade*1.73,spike-cross*2.052,DRY,CLOTH)

func _sedge() -> void:
	for i in 21:
		var a:=i*2.396
		var f:=Vector3(sin(a),.0,cos(a))
		var broad:=i%3==0
		var hue:=FERN.lerp(STEM,.517+.426*cos(4.831*i))
		if i%7==3:hue=LUSH
		var base:=Vector3(.179*f.x,-.092,.127*f.z)*(.62+.434*sin(i*3.27))
		var rise:=(.298+.126*cos(7.539*i))*(.712 if broad else 1.)
		var reach:=.131+.148*sin(i*1.82)
		_blade(base,a,rise,reach,.041 if broad else .019,hue,.159 if broad else .117,broad)

func _rushes() -> void:
	# Cattails in loose tufts. The seed spikes are revolved solid profiles.
	for i in 18:
		var a:=i*2.397
		var f:=Vector3(sin(a),.0,cos(a))
		var hue:=FERN.lerp(LUSH,.426+.429*cos(5.274*i))
		if i%6==5:hue=DRY
		var base:=f*(.138+.061*sin(i*2.194))-Vector3.UP*.158
		var rise:=.691+.224*sin(i*3.354)+.093*cos(i*5.416)
		var reach:=.273+.171*cos(i*1.316)
		_blade(base,a,rise,reach,.033+.009*cos(3.174*i),hue,.146)
	for j in 4:
		var a:=j*2.361
		var height:=.61+.187*sin(a*1.076)
		var root_p:=Vector3(.157*sin(a),.0,.118*cos(a))
		var tone:=Color("754730") if j%2 else Color("956637")
		turn(root_p,[[-.194,.011],[height,.007]],STEM,CLOTH,4)
		turn(root_p,[[height-.024,.009],[height,.022],[height+.133,.022],[height+.156,.009],
			[height+.229,.002]],tone,CLOTH,5)

func _litter() -> void:
	# Folded leaves and dry blades in shaded corners near resource trees.
	for i in 14:
		var a:=i*2.399
		var k:=.117+.047*sin(4.187*i)
		var q:=Vector3(sin(a)*.308,.009,cos(a)*.227)*(.77+.49*cos(i*2.113))
		var f:=Vector3(sin(a*7.59),.0,cos(a*7.59))
		var r:=Vector3(f.z,.0,-f.x)
		var p0:=q-f*k*.712
		var p1:=q+Vector3.UP*.023
		var p2:=q+f*k*.721+Vector3.UP*.012
		var tint:=LEAF.lerp(CUT,.472+.42*cos(i*5.383))*.821
		panel(p0,p1,p2,q+r*k*.392+Vector3.UP*.009,tint,CLOTH)
		panel(p2,p1,p0,q-r*k*.361+Vector3.UP*.012,tint*.873,CLOTH)
	for i in 8:
		_blade(Vector3(.188*cos(1.213*i),-.029,.172*sin(i)),i*2.47,.064,.181,.011,CUT,.038)

func tuft(key:String) -> ArrayMesh:
	match key:
		"Orchard":_meadow()
		"Sedge":_sedge()
		"Releaf":_litter()
		"Bulrush":_rushes()
	return finish()

static func material(sight:Texture2D,extent:Vector2) -> ShaderMaterial:
	var ink:=ShaderMaterial.new()
	ink.shader=WIND
	ink.set_shader_parameter("extent",extent)
	ink.set_shader_parameter("sight",sight)
	return ink
