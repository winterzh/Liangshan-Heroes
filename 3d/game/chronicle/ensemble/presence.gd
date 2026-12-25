extends "res://chronicle/ensemble/presence/trades.gd"
const COSTUME:=preload("res://chronicle/ensemble/presence/costume.gd")
const Scholars92:=preload("res://chronicle/ensemble/scholars92.gd")
const GRASP:=preload("res://chronicle/ensemble/presence/grasp.gd")
const SCORE:=preload("res://chronicle/ensemble/presence/score.gd")
# The crescent blade uses the same grip without the old spear's red cords.
const PIKES:=["lin_chong","sentry","joust","hook","spear","oar"]
const MAIN:={
	"wu_yong":8.94,"song_jiang":9.71,"gongsun_sheng":8.43,
	"lin_chong":7.27,"lu_zhishen":7.79,"wu_song":6.86,"li_kui":6.17,
	"hua_rong":7.92,"yan_qing":7.34,"lu_junyi":7.02
}
var period:=7.
var costume:=COSTUME.new()

func prepare(avatar:Node3D,skeleton:Skeleton3D,role:String) -> bool:
	if not setup(skeleton):return false
	key={"linchong":"lin_chong","gongsun":"gongsun_sheng","liutang":"liu_tang"}.get(role,role)
	if key in MAIN:
		period=float(MAIN[key])
		phrase=key
	elif key in SCORE.PARTS:
		var part:Array=SCORE.PARTS[key]
		phrase=part[0]
		period=part[1]
		power=absf(part[2])
		hand_sign=signf(part[2])
	else:return false
	if avatar:fit_costume(costume,avatar,key)
	return true

static func fit_costume(dress:COSTUME,avatar:Node3D,id:String,field:=false) -> void:
	var style:String=id if id in MAIN else str(SCORE.PARTS.get(id,[""])[0])
	dress.setup(avatar,id,id=="hua_rong" or style in ARCHERS,style in PIKES,field)

func show(value:bool) -> void:
	restore()
	costume.show(value)

func sample(u:float) -> void:
	t=u
	if key not in MAIN:
		t+=.034*sin(TAU*u)*hand_sign+.02*(power-.96)*sin(TAU*2.*u)
	begin(t,period*.604+hand_sign*.31)
	match key:
		"wu_yong":feather()
		"song_jiang":counsel()
		"gongsun_sheng":seal()
		"lin_chong":lance()
		"lu_junyi":lance(true)
		"lu_zhishen":monk()
		"wu_song":brawler()
		"li_kui":double_axe()
		"hua_rong":longbow()
		"yan_qing":cuff()
		_:dispatch()
	if phrase in PIKES:_streamers()
	GRASP.guide(self)
	Scholars92.set_tablet(self)
	commit()

func _streamers() -> void:
	var knot:=SHAFT_GRIP+SHAFT.normalized()*1.094
	var shaft:Basis=pose.Ritual.basis
	var direction:=Vector3(-.17+.092*response,-1.,.188+.038*soothed)
	var sag:=align(shaft*Vector3(.0,-.193,-.054),direction)
	prop("Hilt",knot,anchor("Ritual",knot),sag*shaft)
