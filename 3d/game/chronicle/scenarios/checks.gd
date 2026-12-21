extends RefCounted
## Only accept concrete JSON shapes. Never construct objects from local data.
static func object(value:Variant,keys:Array)->bool:
	if not value is Dictionary or value.size()>keys.size():return false
	for field in value:
		if not field is String or field not in keys:return false
	return true

static func items(value:Variant,limit:int)->bool:
	return value is Array and value.size()<=limit

static func number(value:Variant,low:=0.,high:=99999.,whole:=false)->bool:
	if not (value is int or value is float):return false
	var n:=float(value)
	return is_finite(n) and n>=low and n<=high and (not whole or floorf(n)==n)

static func name_key(value:Variant)->bool:
	if not value is String or value.is_empty() or value.length()>80:return false
	# Identifiers may include Chinese names, numerals, hyphens and underscores.
	# No path separators, URI prefixes, suffixes or serialized reference markers.
	for i in value.length():
		var c:int=value.unicode_at(i)
		if c in [45,95] or (c>=48 and c<=57) or (c>=65 and c<=90) or (c>=97 and c<=122):continue
		if c<128 or not ("a"+value[i]).is_valid_unicode_identifier():return false
	return true

static func prose(value:Variant,limit:=2048)->bool:
	if not value is String or value.length()>limit:return false
	var text:=String(value).to_lower()
	for marker in ["://",":\\","../","..\\","[img","[url"]:
		if text.contains(marker):return false
	return true
