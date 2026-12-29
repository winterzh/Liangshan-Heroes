extends Node3D
## 图鉴的坐骑与召唤物使用战场的同一套骨骼、鞍座约束与缰绳。
## 只消费预览播放器的动作时间，不实例化战斗单位。
const Body = preload("res://chronicle/fauna/body.gd")
const Mounted = preload("res://chronicle/fauna/mounted.gd")
const Seat = preload("res://chronicle/fauna/seat.gd")
const Tethers = preload("res://chronicle/fauna/tethers.gd")
const Actor = preload("res://scripts/actor.gd")
const March = preload("res://chronicle/ensemble/motion74.gd")
const Cast = preload("res://chronicle/ensemble/cast.gd")
const SUMMON := {"tiger_summon":"tiger","dragon_summon":"dragon"}
const SHOTS := {
	"horse":[8.0,1.47,1.74],"camel":[8.7,1.6,1.93],"elephant":[10.3,1.85,2.34],
	"tiger":[6.45,.71,1.48],"dragon":[9.7,1.18,2.41],
	"monkey":[5.2,.69,1.06],"familiar":[6.8,.99,1.6],"serpent":[5.5,.58,1.3]
}
var body: Actor
var mount: Body
var reins: Tethers
var phase:=0.
var action:="Idle"
var species:=""
var identity:=""
var clips:Array=[]
var time:=0.
var display_mount:=true
var shot: Array = [4.84,.99,.76]
var unseat:RefCounted
const Stroke=preload("res://chronicle/fauna/mounted_strike79.gd")
var _stroke:Stroke

func motion_tag(value:String)->String:
	if body and (value=="Attack" or (value=="Attack2" and _stroke)):
		return "BasicStrike" if "BasicStrike" in body.available and identity!="tong_guan" else "Attack"
	return value

func _ready_to_fall()->void:
	body.play("Idle",true,true)
	mount.sample("Idle",.0)
	Seat.sit(self,mount,.0,.0)
	unseat=preload("res://chronicle/fauna/unseat154.gd").new(body)

func setup(key:String,data:Dictionary,variant:="")->void:
	identity=key
	var side:=1 if key.begins_with("guan_") or key in ["war_elephant","man_rider","camel_rider","lian_huan_ma"] else 0
	if key in SUMMON:
		species=variant if not variant.is_empty() else SUMMON[key]
	else:
		if bool(data.get("cavalry",false)) or key in Mounted.MOUNTS:
			species=Mounted.MOUNTS.get(key,"horse")
		var rider:="man_rider" if key=="war_elephant" else key
		if Cast.has_role(rider):
			body=Actor.new()
			add_child(body)
			body.setup(Cast.model_id(rider,"",0),true,false,not species.is_empty() and display_mount)
			Cast.dress(body,rider,"",side,0)
			body.preview_loop=true
			clips=body.available.duplicate()
			# 基础动作只列实战使用的普攻，保留 Attack 作为旧版图鉴的动作键。
			clips.erase("BasicStrike")
			# On horseback both strokes use the same seat and timing. Pose
			# the upper body exactly as the battle rider does.
			if key in Stroke.TIPS and data.get("hero",false) and not data.get("ranged",false) and not species.is_empty():
				_stroke=Stroke.new()
				if "Attack2" not in clips:clips.append("Attack2")
	if not species.is_empty():
		var path:="res://models/fauna/"+species+".glb"
		if not ResourceLoader.exists(path):
			return
		mount=Body.new()
		add_child(mount)
		var animal:Node3D=load(path).instantiate()
		mount.setup(animal,species,side,1 if key=="hu_yanzhuo" else 0,key in Mounted.PLATED,0.,{})
		shot=SHOTS[species]
		if body:
			reins=Tethers.new()
			add_child(reins)
		else:
			for clip in Actor.CLIPS:
				if mount.player.has_animation(clip):
					clips.append(clip)
	if body:
		var height:float=Cast.Catalogue.MEMBERS.get(key,[1.])[0]
		if not mount:
			shot=[4.9*height,.99*height,.82*height]

func show_mount(value:bool)->void:
	if not mount or not body:
		return
	var rider:="man_rider" if identity=="war_elephant" else identity
	if _stroke:_stroke.restore()
	if display_mount!=value and rider in March.SEATED155:
		var previous:=body
		var side:=1 if identity.begins_with("guan_") or identity in ["war_elephant","man_rider","camel_rider","lian_huan_ma"] else 0
		body=Actor.new()
		add_child(body)
		body.setup(previous.key,true,false,value)
		Cast.dress(body,rider,"",side,0)
		body.preview_loop=true
		body.play(motion_tag(action),true,true)
		body.seek(previous.elapsed)
		unseat=null
		previous.free()
	display_mount=value
	mount.visible=value
	reins.visible=value
	_presence()
	body.position=Vector3.ZERO
	if value and action=="Fall":
		var at:float=body.elapsed
		_ready_to_fall()
		body.play("Fall",true,true)
		body.seek(at)
	else:
		body.seek(body.elapsed)
	advance(.0)

func play(value:String)->void:
	if not value in clips:
		return
	if _stroke:_stroke.restore()
	action=value
	phase=.0
	time=.0
	if body:
		_presence()
		unseat=null
		if value=="Fall" and mount and display_mount:_ready_to_fall()
		body.play(motion_tag(value),true,true)
	advance(.0)

func _presence()->void:
	if body and body.has_method("set_presence"):
		body.call("set_presence",identity,action=="Idle" and (not mount or not display_mount))

func advance(dt:float)->void:
	if _stroke:_stroke.restore()
	if body:
		body.advance(dt)
	var second:=action=="Attack2" and _stroke!=null
	if not mount or not display_mount:
		if second:_stroke.preview(self,body.elapsed/maxf(.001,body.duration))
		return
	var tag:=motion_tag(action)
	if not tag in Actor.CLIPS:
		tag="Attack" if tag in ["BasicStrike","Vanguard","GovernorCharge","SpearRush","HalberdArc"] else "Cast"
	if not mount.player.has_animation(tag):
		tag="Idle"
	var duration:=maxf(.001,mount.player.get_animation(tag).length)
	if body and tag not in ["Idle","Walk","Run"]:
		time=duration*clampf(body.elapsed/maxf(body.duration,.001),.0,1.)
	else:
		time=fposmod(time+dt,duration)
	phase=time/duration
	mount.sample(tag,time)
	if body:
		reins.begin()
		if tag=="Fall":
			Seat.drop(self,mount,body.elapsed)
		else:
			var pace:=1. if tag=="Run" else .55 if tag=="Walk" else .0
			Seat.sit(self,mount,phase,pace)
			if second:_stroke.preview(self,phase)
			reins.bridle(mount,Seat.palm(self))
		reins.finish()
