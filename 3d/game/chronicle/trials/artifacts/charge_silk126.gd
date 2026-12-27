extends RefCounted
## 红缨沿手中戟刃的真实运动摆动。前一帧的速度传到回马动作，八段绸的长度固定。
const SECTIONS:=8
var sign_x:float
var length:float
var points:=PackedVector3Array()
var _velocity:=PackedVector3Array()
var _stamp:=-1.

func _init(wing:float)->void:
	sign_x=wing
	length=2.27+.393*wing
	points.resize(SECTIONS+1)
	_velocity.resize(SECTIONS+1)

func reset()->void:
	_stamp=-1.

func _start(knot:Vector3,dir:Vector3,side:Vector3,speed:float)->void:
	points[0]=knot
	var down:=Vector3.DOWN*lerpf(1.23,.093,speed)
	for i in range(1,SECTIONS+1):
		var wind:=side*(sign_x*.397+.146*sin(i*1.17))
		var axis:=(down-dir*(.487+1.41*speed)+wind).normalized()
		points[i]=points[i-1]+axis*(length/SECTIONS)
		points[i].y=maxf(.12,points[i].y)
	_velocity.fill(Vector3.ZERO)

func advance(knot:Vector3,dir:Vector3,side:Vector3,stamp:float,speed:float)->void:
	var delta:=stamp-_stamp
	if _stamp<.0 or delta<.0 or delta>.103 or knot.distance_squared_to(points[0])>49.:
		_start(knot,dir,side,speed)
		_stamp=stamp
		return
	if delta<.00001:return
	var steps:=clampi(ceili(delta*180.-.0001),1,19)
	var dt:=delta/steps
	var rush:=maxf(speed,minf(1.25,knot.distance_to(points[0])/(delta*32.)))
	var drag:=1.-exp(-(13.+33.*rush)*dt)
	var span:=length/SECTIONS
	var root:=points[0]
	# 显示跨度再长也分短步推进。先受风和重力，再从扎口开始逐节施加长度约束。
	for j in steps:
		points[0]=root.lerp(knot,float(j+1)/steps)
		var phase:=(_stamp+dt*(j+1))*19.+sign_x*.87
		for i in range(1,SECTIONS+1):
			var wave:=phase-i*.847
			var wind:=side*(sign_x*(.93+1.88*speed)+sin(wave)*(.89+2.97*speed))-dir*1.15
			wind.y=cos(wave+.43)*(.713+2.47*speed)+sign_x*.74*speed-1.38*(1.-speed)
			var motion:=_velocity[i].lerp(wind,drag)+Vector3.DOWN*(dt*19.6)
			var old:=points[i]
			var axis:=old+motion*dt-points[i-1]
			if axis.length_squared()<.00001:axis=Vector3.DOWN
			var next:=points[i-1]+axis.normalized()*span
			next.y=maxf(.12,next.y)
			_velocity[i]=((next-old)/dt).limit_length(36.)
			points[i]=next
	_stamp=stamp
