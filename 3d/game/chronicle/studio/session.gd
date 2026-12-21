extends RefCounted
## Preserve the real run configuration. The test is deliberately never bound
## to ContinueFlow, so quick save, loading and awards stay with ordinary games.
var bookmark:Dictionary
var return_to:Dictionary
var prefs:Dictionary
var state:Dictionary
var micro:int
var aliases:Dictionary
var intel:bool
var had_intel:bool

func _init(request:Dictionary)->void:
	bookmark=request.bookmark
	return_to=request.return_to
	prefs=Campaign.preferences()
	micro=Settings.auto_micro_level
	aliases=Art.aliases.duplicate()
	had_intel=Campaign.has_meta("rts_training_intel")
	intel=bool(Campaign.get_meta("rts_training_intel",false))
	for key in Campaign.MODES+["last_level","current","scenario_data","custom_config","last_launch","ai_friendly","rts_training_intel","scale_on"]:
		var value:Variant=Campaign.get(key)
		state[key]=value.duplicate(true) if value is Dictionary else value

func restore()->Dictionary:
	for key in state:Campaign.set(key,state[key])
	Campaign._apply(prefs)
	if had_intel:Campaign.set_meta("rts_training_intel",intel)
	elif Campaign.has_meta("rts_training_intel"):Campaign.remove_meta("rts_training_intel")
	Art.set_runtime_alias(aliases)
	Settings.auto_micro_level=micro
	return {"bookmark":bookmark,"return_to":return_to}
