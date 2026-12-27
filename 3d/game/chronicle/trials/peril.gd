extends RefCounted
## 闯关专用比例。威力按同一把尺子上移，绝境还会缩短换招空档。
const NORMAL:=.69
const HARD:=.85
const FACTOR:=NORMAL/.49
# 普通巨将的重招和菇毒合并封顶。地火、弩箭、地刺仍用原地形比例。
const GIANT_NORMAL:=.60

static func giant_limit(tier:int)->float:
	return GIANT_NORMAL if tier==1 else limit(tier)

static func limit(tier:int)->float:
	return HARD if tier==2 else NORMAL

static func field(tier:int,base:float)->float:
	if tier==0:return base
	return minf(limit(tier),base*FACTOR)
