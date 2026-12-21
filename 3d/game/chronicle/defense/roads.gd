extends RefCounted
## Region labels for the 60×60 defense map. AStarGrid2D is set to
## DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES, so four-way connectivity is exact.
## Costs and choice of route remain with the faction-specific AStar grids.
var revision:=-1
var terrain:=PackedInt32Array()
var current:=PackedInt32Array()
var width:=0
var height:=0
var frontier:=PackedInt32Array()
var contacts:Dictionary={}

func _labels(board,static_only:bool)->PackedInt32Array:
	width=board.w
	height=board.h
	var size:=width*height
	var data:=PackedInt32Array()
	data.resize(size)
	frontier.resize(size)
	var component:=0
	for i in size:
		if board._base_solid[i]!=0 or (not static_only and board._block_count[i]>0):data[i]=-1
	for i in size:
		if data[i]!=0:continue
		component+=1
		var top:=0
		var end:=1
		data[i]=component
		frontier[0]=i
		while top<end:
			var pos:=frontier[top]
			top+=1
			var col:=pos%width
			if col>0 and data[pos-1]==0:
				data[pos-1]=component
				frontier[end]=pos-1
				end+=1
			if col<width-1 and data[pos+1]==0:
				data[pos+1]=component
				frontier[end]=pos+1
				end+=1
			if pos>=width and data[pos-width]==0:
				data[pos-width]=component
				frontier[end]=pos-width
				end+=1
			if pos+width<size and data[pos+width]==0:
				data[pos+width]=component
				frontier[end]=pos+width
				end+=1
	return data

func _component(a:Vector2i,data:PackedInt32Array)->int:
	return data[a.x+width*a.y] if a.x>=0 and a.x<width and a.y>=0 and a.y<height else -1

func sync(board)->void:
	if revision!=board.navigation_revision():
		revision=board.navigation_revision()
		current=_labels(board,false)
		contacts.clear()

func same(board,a:Vector2i,z:Vector2i)->bool:
	sync(board)
	var id:=_component(a,current)
	return id>0 and id==_component(z,current)

func on_shore(board,a:Vector2i,goal:Vector2i)->bool:
	if terrain.is_empty():terrain=_labels(board,true)
	var id:=_component(a,terrain)
	return id>0 and id==_component(goal,terrain)

func accessible(board,origin:Vector2i,goal:Vector2i,half:int)->bool:
	# A tree or depot beyond the first ring is surrounded by other blockers.
	# An open square two rows away cannot be used to work through those blockers.
	var nearest:Vector2i=board.nearest_open_from(goal,origin)
	if nearest.x<0 or absi(nearest.x-goal.x)>half+1 or absi(nearest.y-goal.y)>half+1:return false
	return approach(board,origin,goal,nearest).x>=0

func approach(board,from:Vector2i,goal:Vector2i,first:Vector2i)->Vector2i:
	# Only retarget the *same* edge of a solid object, never the far side of
	# some other obstruction or the wrong shore of a completely open target.
	sync(board)
	var id:=_component(from,current)
	if id<=0:return Vector2i(-1,-1)
	if id==_component(first,current):return first
	if goal==first:return Vector2i(-1,-1)
	var radius:=maxi(absi(goal.x-first.x),absi(goal.y-first.y))
	if radius>4:return Vector2i(-1,-1)
	var key:=Vector4i(goal.x,goal.y,id,radius)
	if not contacts.has(key):
		var ring:Array[Vector2i]=[]
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if absi(x)!=radius and absi(y)!=radius:continue
				var p:=goal+Vector2i(x,y)
				if _component(p,current)==id:ring.append(p)
		contacts[key]=ring
	var slot:=Vector2i(-1,-1)
	var score:=INF
	for p:Vector2i in contacts[key]:
		var distance:=Vector2(p-from).length_squared()
		if distance<score:
			score=distance
			slot=p
	return slot

## If another body fills the last square of a work route, the normal soft
## separation can pin a worker behind a guard standing flush against a gate.
## Within the last few tiles, search for an unoccupied contact on the same
## side. Preserve the usual destination and all route ordering when it is free.
func contact_path(actor,structure)->PackedVector2Array:
	var board=actor.map
	var start:Vector2=actor.position
	var basic:PackedVector2Array=board.find_path(start,structure.position,actor.faction,actor.movement_profile)
	if basic.is_empty() or not structure.get_meta("footprint_blocked",false):return basic
	var last:Vector2=basic[-1]
	var cell_size:=float(GameMap.CELL)
	if start.distance_squared_to(last)>cell_size*cell_size*16.:return basic
	var space:=float(actor.radius)+2.
	var origin:Vector2i=board.world_to_cell(start)
	var center:Vector2i=board.world_to_cell(structure.position)
	var step:=1+int(structure.get_meta("fhalf",1))
	var taken:=false
	var nearby:Array=[]
	var reach:=float(step+2)*cell_size
	for unit in actor.battle.units:
		if not is_instance_valid(unit) or unit==actor or unit.is_building or unit.is_resource or unit.hp<=0. \
				or unit.garrisoned or unit.movement_profile!="land" or unit.story_outcome!="":continue
		if not Rect2(structure.position-Vector2.ONE*reach,Vector2.ONE*2.*reach).has_point(unit.position):continue
		nearby.append(unit)
		if last.distance_squared_to(unit.position)<pow(space+float(unit.radius),2):taken=true
	if not taken:return basic
	var best:=Vector2.INF
	var min_cost:=INF
	for y in range(-step,step+1):
		for x in range(-step,step+1):
			if maxi(absi(x),absi(y))!=step:continue
			var dest:=center+Vector2i(x,y)
			if not same(board,origin,dest):continue
			var pt:Vector2=board.cell_to_world(dest)
			var cost:=start.distance_squared_to(pt)+last.distance_squared_to(pt)*.2
			if cost>=min_cost:continue
			var vacant:=true
			for unit in nearby:
				var separation:=space+float(unit.radius)
				if pt.distance_squared_to(unit.position)<separation*separation:
					vacant=false
					break
			if vacant:
				best=pt
				min_cost=cost
	if not best.is_finite():return basic
	return board.find_path(start,best,actor.faction,actor.movement_profile)
