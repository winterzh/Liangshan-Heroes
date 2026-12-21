extends RefCounted
## Read-only spectator in test mode. Follow the densest meeting of real units.
## No knowledge of enemies hidden by fog. Do not move the camera to idle spawn lanes.
var refresh:=-1.
var aim:=Vector2.ZERO
var current:=Vector2.ZERO
var started:=false
var moves:=0

func target(stage)->Vector2:
	var groups:={}
	for u:SagaUnit in stage.battle.units:
		if not is_instance_valid(u) or u.hp<=0. or u.is_building or u.is_resource or not stage.in_sight(u):continue
		var p:Vector2=u.position/16.
		var cell:=Vector2i((p/10.).floor())
		var side:int=u.faction
		var tile:Vector4=groups.get(cell,Vector4.ZERO)
		if side==0:tile.x+=1.
		elif side==1:tile.y+=1.
		else:continue
		tile.z+=p.x
		tile.w+=p.y
		groups[cell]=tile
	var best:=0.
	var focus:Vector2=aim
	for cell:Vector2i in groups:
		var tally:=Vector4.ZERO
		for y in range(cell.y-1,cell.y+2):
			for x in range(cell.x-1,cell.x+2):
				tally+=groups.get(Vector2i(x,y),Vector4.ZERO)
		if tally.x<1. or tally.y<1.:continue
		var location:=Vector2(tally.z,tally.w)/(tally.x+tally.y)
		var weight:=(tally.x+tally.y+minf(tally.x,tally.y)*1.62)*(1.27 if location.distance_squared_to(aim)<144. else 1.)
		if weight>best:
			best=weight
			focus=location
	return focus

func observe(stage,dt:float)->void:
	var eye=stage.eye
	if not started:
		aim=eye.center
		current=aim
	refresh-=dt
	if refresh<=0.:
		refresh=.82
		var center:=target(stage)
		if center.distance_squared_to(aim)>18.:
			aim=center
			moves+=1
		if not started:
			current=aim
			started=true
			stage.battle.camera.hold_manual_view()
	if current!=aim:
		current=current.move_toward(aim,dt*15.)
	if current.distance_squared_to(eye.center)>.00001:
		eye.center=current
		eye.reframe(dt)
