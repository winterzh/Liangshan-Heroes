extends RefCounted
const MAX_DEPTH:=16

# Reject excessive nesting and malformed UTF-8 before calling engine parsers.
static func check(bytes:PackedByteArray)->bool:
	var quoted:=false
	var escaped:=false
	var depth:=0
	var pending:=0
	var low:=0x80
	var high:=0xbf
	for byte in bytes:
		if byte==0:return false
		if pending:
			if byte<low or byte>high:return false
			pending-=1
			low=0x80
			high=0xbf
		elif byte>=0x80:
			if byte<0xc2 or byte>0xf4:return false
			pending=1 if byte<0xe0 else (2 if byte<0xf0 else 3)
			match byte:
				0xe0:low=0xa0 # overlong sequences
				0xed:high=0x9f # surrogate halves
				0xf0:low=0x90
				0xf4:high=0x8f # above U+10FFFF
		if escaped:escaped=false
		elif quoted and byte==92:escaped=true
		elif byte==34:quoted=not quoted
		elif not quoted:
			if byte==91 or byte==123:depth+=1
			elif byte==93 or byte==125:depth-=1
			if depth<0 or depth>MAX_DEPTH:return false
	return not quoted and depth==0 and pending==0
