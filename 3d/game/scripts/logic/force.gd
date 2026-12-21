extends RefCounted
## A unit is data. Its index is stable until the mission ends. Time fields are absolute ticks.
const TICK_RATE:=30
const UNITS := {
	# title, HP, attack, cooldown, reach, speed, armour, radius, sight, population
	"gongsun":["公孙胜",165.,12.,1.2,200.,78.,4.,12.,321.,3],
	"linchong":["林冲",320.,24.,.8,30.,88.,7.,13.,278.,3],
	"liutang":["刘唐",210.,22.,.8,26.,86.,5.,13.,263.,3],
	"guard":["朴刀手",110.,12.,1.,24.,72.,3.,10.,211.,1],
	"imperial":["刀盾兵",85.,9.,1.,24.,64.,3.,10.,211.,1],
	"escort2":["阮小二",950.,34.,1.4,180.,62.,1.,22.,306.,2],
	"escort5":["阮小五",950.,34.,1.4,180.,62.,1.,22.,306.,2],
	"fireboat":["小船",760.,0.,1.4,0.,85.,1.,18.,263.,0],
	"fleet":["官军连船",600.,30.,1.4,240.,45.,1.,23.,312.,2],
	"warship":["梁山战船",600.,30.,1.4,180.,45.,1.,21.,292.,2],
	"hall":["忠义堂",1500.,0.,1.,0.,0.,6.,58.,345.,0],
	"barracks":["步军营",800.,0.,1.,0.,0.,5.,48.,266.,0]
}
const COST := {"guard":[25,8,16],"warship":[90,65,28]}
const PORTRAITS:=["gongsun","linchong","liutang","guard","imperial"]
const HEROES:=["gongsun","linchong","liutang"]
const SKILLS:={
	"gongsun":[["五雷天罡",12,95.,400.],["黑雨",16,100.,400.]],
	"linchong":[["回马枪",11,120.,0.]],
	"liutang":[["振奋抢攻",10,0.,0.],["朴刀横扫",12,38.,0.]]
}
var uid:=0
var kind:="guard"
var title:=""
var side:=0
var hp:=0.
var max_hp:=0.
var power:=0.
var period:=1.
var speed:=0.
var reach:=0.
var armor:=0.
var radius:=0.
var vision:=0.
var pop:=0
var hero:=false
var ship:=false
var building:=false
var pos:=Vector2.ZERO
var previous:=Vector2.ZERO
var heading:=Vector2.DOWN
var home:=Vector2.ZERO
var goal:=Vector2.ZERO
var order:="watch"
var target:=0
var path:=PackedVector2Array()
var path_i:=0
var next_path:=0
var next_scan:=0
var next_attack:=0
var strike_tick:=-1
var strike_target:=0
var start_attack:=-300
var hit_at:=-300
var died_at:=-1
var slow_until:=0
var slow_factor:=1.
var soaked_until:=0
var stun_until:=0
var guard_until:=0
var riposte:=false
var courage_until:=0
var haste_until:=0
var fire_until:=0
var channel_end:=0
var skill_until:=0
var skill_start:=-300
var skill_name:=""
var skill_target:=Vector2(-1.,-1.)
var cds:=[0,0]
var boost:=1.
var gait:=0.
var embarked:=false
var removed:=false
var marks:=0
var kills:=0
var damage_done:=0.
var next_orders:Array=[]
var locked:=false

func configure(index:int, key:String, team:int, location:Vector2) -> void:
	uid=index
	kind=key
	side=team
	pos=location
	previous=pos
	home=pos
	goal=pos
	heading=Vector2.RIGHT if team==0 else Vector2.LEFT
	var stats:Array=UNITS[key]
	title=stats[0]
	hp=stats[1]
	max_hp=hp
	power=stats[2]
	period=stats[3]
	reach=stats[4]
	speed=stats[5]
	armor=stats[6]
	radius=stats[7]
	vision=stats[8]
	pop=stats[9]
	hero=kind in HEROES
	building=kind in ["hall","barracks"]
	ship=kind in ["fireboat","fleet","warship","escort2","escort5"]
	if ship or building:
		order="hold"
	next_scan=uid%5

func active() -> bool:
	return hp>0. and not embarked and not removed

func stopped() -> bool:
	return path_i>=path.size()

func clear_march() -> void:
	path=PackedVector2Array()
	path_i=0
	gait=0.

func reset_command(stance:="watch") -> void:
	order=stance
	home=pos
	goal=pos
	target=0
	next_scan=0
	next_path=0
	clear_march()

func capture() -> Dictionary:
	var rec:={}
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			rec[p.name]=get(p.name)
	return rec.duplicate(true)

func restore(rec:Dictionary) -> void:
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and rec.has(p.name):
			set(p.name,rec[p.name])
