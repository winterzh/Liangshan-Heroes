extends RefCounted
const Map=preload("res://maps/liangshan.gd")
const Unit=preload("res://scripts/logic/force.gd")
const NAMES:=["方阵","横列","雁行","纵队"]

## Sort frontage and assign each rank independently, avoiding costly quadratic matching.
static func slots(team:Array[Unit],goal:Vector2,style:int,heading:=Vector2.ZERO) -> Dictionary:
	var result:={}
	if team.is_empty():
		return result
	var n:=team.size()
	if n==1:
		result[team[0].uid]=goal
		return result
	var pivot:=Vector2.ZERO
	for u in team:
		pivot+=u.pos
	var front:=heading.normalized()
	if front==Vector2.ZERO:
		front=(goal-pivot/n).normalized()
	if front==Vector2.ZERO:
		front=Vector2.RIGHT
	var right:=Vector2(-front.y,front.x)
	var distance:=71. if team[0].ship else 26.
	var span:=ceili(sqrt(float(n))*1.19)
	if style==1:
		span=mini(n,14)
	if style==2:
		span=mini(n,9)
	if style==3:
		span=1 if team[0].ship else 2
	var ranks:=ceili(float(n)/span)
	var ordered:=team.duplicate()
	ordered.sort_custom(func(a:Unit,b:Unit): return a.pos.dot(front)>b.pos.dot(front))
	for row in ranks:
		var first:=row*span
		var rank:=ordered.slice(first,mini(first+span,n))
		rank.sort_custom(func(a:Unit,b:Unit):return a.pos.dot(right)<b.pos.dot(right))
		for j in rank.size():
			var x:=j-(rank.size()-1)*.5
			var z:=row-(ranks-1)*.5
			if style==2:
				z+=absf(x)*.81-(rank.size()*.21)
			result[rank[j].uid]=Map.bound(goal+(right*x-front*z)*distance)
	return result
