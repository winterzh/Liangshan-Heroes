extends RefCounted
## Display only. A ready spell resolves on the next battle tick, after the
## unit has counted its own wind-up down. Draw and flight share that budget.
const FLIGHT:=.17
const RECOVERY:=.1333333333
# W 和 E 的原生动作均在第十帧开弓，下一帧弦上的箭才完全隐去。
# 在飞行前多留一帧回弹，抬手 / 飞行都纳入既有结算预算。
const QUICK_FLIGHT:=.151
const QUICK_LEAD:=QUICK_FLIGHT+.041
const QUICK_RECOVERY:=.176

static func bow(left:float,duration:float,step:float,substep:float,quick:bool)->Vector2:
	var dt:=maxf(.0001,step)
	var remaining:=maxf(.00001,(ceilf(maxf(.0,left)/dt-.00001)+1.)*dt-substep)
	var budget:=(ceilf(maxf(.0,duration)/dt-.00001)+1.)*dt
	# 大箭扣弦更久，原模型仍在弓弦上的最后一帧要早于飞行轨迹。
	var lead:=QUICK_LEAD if quick else minf(FLIGHT,duration*.23)+.066
	var drawn:=clampf((budget-remaining)/maxf(.001,budget-lead),0.,1.)
	var loose:=clampf(1.-remaining/lead,0.,1.)
	return Vector2(drawn,loose)


# x = draw fraction, y = flight fraction. Never play an impact in advance.
static func phase(left:float,duration:float)->Vector2:
	var step:=maxf(.0001,Engine.time_scale/Engine.physics_ticks_per_second)
	var frac:=clampf(Engine.get_physics_interpolation_fraction(),.0,1.)
	var remaining:=(ceilf(maxf(.0,left)/step)+1.-frac)*step
	var span:=minf(FLIGHT,duration*.23)
	var loose:=clampf(1.-remaining/maxf(.001,span),.0,1.)
	var draw:=clampf(1.-maxf(remaining-span,.0)/maxf(.01,duration+step-span),.0,1.)
	return Vector2(draw,loose)
