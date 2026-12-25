extends RefCounted
## Collision volumes on the authoritative X/Z plane. Each physical building
## reserves the same cells as A*. A wall stops the outside of a pawn, not
## merely its origin. The 3D collider never feeds values back into simulation.
## Use the square enclosing the footprint of a moving actor. A 32px wide
## passage admits one large unit in single file even with a larger combat
## reach. Cell centres remain usable; tangential motion is always permitted.
const TILE:=32.
const HALF:=16.
const EPS:=.001
var plots:Dictionary={}
var nearby:Dictionary={}
# Smoothing checks at most 15 grid steps at a time. For those sweeps
# the midpoint is within 256 px per axis of every traversed point.
const SPAN:=16.*TILE
const PADDING:=SPAN*.5+HALF+1.
var corridors:Dictionary[Vector2i,Array]={}
var stride:int

func _init(width:int)->void:
	stride=width

func _index(p:Vector2)->int:
	return floori(p.y/TILE)*stride+floori(p.x/TILE)

func _corridors(rect:Rect2,add:bool)->void:
	var bounds:=rect.grow(PADDING)
	var lo:=Vector2i((bounds.position/SPAN).floor())
	var hi:=Vector2i((bounds.end/SPAN).floor())
	for y in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var cell:=Vector2i(x,y)
			if add:
				if not corridors.has(cell):corridors[cell]=[]
				corridors[cell].append(rect)
			else:
				corridors[cell].erase(rect)
				if corridors[cell].is_empty():corridors.erase(cell)

func register(id:int,cell:Vector2i,half:int)->void:
	var origin:=cell-Vector2i.ONE*half
	register_cells(id,Rect2i(origin,Vector2i.ONE*(2*half+1)))

## 英雄的寨门通道两侧各保留一道矩形门垛。近邻索引与长距离扫掠
## 使用同一块实体，左右墙的净空、过角与其它建筑遵循同一套规则。
func register_cells(id:int,cells:Rect2i)->void:
	if plots.has(id):remove(id)
	var rect:=Rect2(Vector2(cells.position)*TILE,Vector2(cells.size)*TILE)
	plots[id]=rect
	_corridors(rect,true)
	for y in range(cells.position.y-1,cells.end.y+1):
		for x in range(maxi(0,cells.position.x-1),mini(stride,cells.end.x+1)):
			var index:=y*stride+x
			if not nearby.has(index):nearby[index]=[]
			nearby[index].append(rect)

func remove(id:int)->void:
	if not plots.has(id):return
	var rect:Rect2=plots[id]
	plots.erase(id)
	_corridors(rect,false)
	var cell:=Vector2i(rect.position/TILE)
	var end:=Vector2i(rect.end/TILE)
	for y in range(cell.y-1,end.y+1):
		for x in range(maxi(0,cell.x-1),mini(stride,end.x+1)):
			var index:=y*stride+x
			if not nearby.has(index):continue
			nearby[index].erase(rect)
			if nearby[index].is_empty():nearby.erase(index)

func close_to_wall(p:Vector2)->bool:
	return nearby.has(_index(p))

## 两座建筑之间恰好一格宽的通道。沿用碰撞索引的一格外圈，包含进、出口。
## 返回中心线段，宽高仅行进轴一项非零，错位只重叠一格时也能区分横纵。
func passage_centerline(p:Vector2)->Rect2:
	var walls:Variant=nearby.get(_index(p))
	if walls==null or walls.size()<2:return Rect2()
	for a:Rect2 in walls:
		for b:Rect2 in walls:
			if b.position.y-a.end.y==TILE:
				var lo:=maxf(a.position.x,b.position.x)
				var hi:=minf(a.end.x,b.end.x)
				if hi>lo:return Rect2(lo,a.end.y+HALF,hi-lo,0.)
			if b.position.x-a.end.x==TILE:
				var lo:=maxf(a.position.y,b.position.y)
				var hi:=minf(a.end.y,b.end.y)
				if hi>lo:return Rect2(a.end.x+HALF,lo,0.,hi-lo)
	return Rect2()

## 双列口沿用地基的一格外圈。脚下格在其中一侧，朝对面仅查相邻格，
## 两条 32 像素的通道各能容纳半径不超过 16 的一个单位。
func double_passage(p: Vector2) -> Rect2:
	var index := _index(p)
	var local: Variant = nearby.get(index)
	if local == null: return Rect2()
	for a: Rect2 in local:
		var row := 1 if p.y >= a.end.y else (-1 if p.y < a.position.y else 0)
		if row != 0:
			var across: Variant = nearby.get(index + row * stride)
			if across != null:
				for b: Rect2 in across:
					var edge := a.end.y if row > 0 else b.end.y
					if (b.position.y if row > 0 else a.position.y) - edge != TILE * 2.0: continue
					var lo := maxf(a.position.x, b.position.x)
					var hi := minf(a.end.x, b.end.x)
					if hi > lo: return Rect2(lo, edge + TILE, hi - lo, 0.0)
		var col := 1 if p.x >= a.end.x else (-1 if p.x < a.position.x else 0)
		if col != 0:
			var across: Variant = nearby.get(index + col)
			if across != null:
				for b: Rect2 in across:
					var edge := a.end.x if col > 0 else b.end.x
					if (b.position.x if col > 0 else a.position.x) - edge != TILE * 2.0: continue
					var lo := maxf(a.position.y, b.position.y)
					var hi := minf(a.end.y, b.end.y)
					if hi > lo: return Rect2(edge + TILE, lo, 0.0, hi - lo)
	return Rect2()

## Move the destination outwards only within its existing free cell.
## This can never project a unit to the opposite side of a closed gate.
func fit(p:Vector2,radius:float=HALF)->Vector2:
	var local:Variant=nearby.get(_index(p))
	if local==null:return p
	var pad:=clampf(radius,0.,HALF)
	for rect:Rect2 in local:
		var lo:=rect.position
		var hi:=rect.end
		var dx:=maxf(lo.x-p.x,p.x-hi.x)
		var dy:=maxf(lo.y-p.y,p.y-hi.y)
		if dx>=pad or dy>=pad or (dx<0. and dy<0.):continue
		if dx>=dy:p.x=lo.x-pad if p.x<=lo.x else hi.x+pad
		else:p.y=lo.y-pad if p.y<=lo.y else hi.y+pad
	return p

## Swept, not endpoint-only. Quick slab rejection covers walls approached
## tangentially. The remaining case crosses one of the four plot corners.
func clear(a:Vector2,b:Vector2,radius:float=HALF)->bool:
	var local:Variant
	# Any crossing shorter than half a tile starts in the one-cell halo.
	if a.distance_squared_to(b)<=HALF*HALF:
		local=nearby.get(_index(a))
		if local==null:return true
	elif absf(a.x-b.x)<=SPAN and absf(a.y-b.y)<=SPAN:
		# The padded plot covers all possible midpoints of an intersecting
		# segment this size. Keep the exact slab test for every candidate.
		local=corridors.get(Vector2i(((a+b)*(.5/SPAN)).floor()))
		if local==null:return true
	else:
		local=plots.values()
	var pad:=clampf(radius,0.,HALF)-EPS
	var dx:=b.x-a.x
	var dy:=b.y-a.y
	var lo:=a.min(b)
	var hi:=a.max(b)
	for rect:Rect2 in local:
		var left:=rect.position.x-pad
		var right:=rect.end.x+pad
		if hi.x<=left or lo.x>=right:continue
		var top:=rect.position.y-pad
		var bottom:=rect.end.y+pad
		if hi.y<=top or lo.y>=bottom:continue
		if absf(dx)<.00001 or absf(dy)<.00001:return false
		var start_x:=(left-a.x)/dx
		var end_x:=(right-a.x)/dx
		var start_y:=(top-a.y)/dy
		var end_y:=(bottom-a.y)/dy
		if maxf(minf(start_x,end_x),minf(start_y,end_y))<minf(maxf(start_x,end_x),maxf(start_y,end_y)):
			return false
	return true
