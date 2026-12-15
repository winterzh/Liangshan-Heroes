extends RefCounted
## Official Windows saves may finish their original battle after an update.
## An installing executable and a saved run have distinct identities. Only
## these exact published inputs may supply a historical battle scope.
const Profiles := preload("res://scripts/run_official_restore_profile.gd")
const BUILD_26735223_CONTENT := "source-v1:0d56b78b9a3132ef8ecec36c88c075ca080ce93f11f0b88c942f5ca0e72ff7e7"
const BUILD_26735223_EXE := "9b8ea12e40f81a9ba1be6ca1fecfcb48c9578cc92e6ddef314359f234dcac1ab"
const BUILD_26752476_CONTENT := "source-v1:a6f09b78fb3654a1c7293fa943ae6afa7eea35034f55c3934bcf69f0bd2dfc7d"
const BUILD_26752476_EXE := "fae95050c553dfd691e3beebca3eef7dd1d7490dfebf6e99fa50d310456b91a6"
const BUILD_26873421_CONTENT := "source-v1:37565f00004271ea77cff37359992333e141ea9d9c98805fa336887b8a89e585"
const BUILD_26873421_SPLIT_ID := "7c97301d45dbfc705cbb6c36cfee174d9f2dce71afa0518883ff67f33f466107"
const BUILD_26915924_CONTENT := "source-v1:1060bebc78efe42b528979adc717d96782c18e14b34c6415c63a5b6fed8c882c"
const BUILD_26915924_SPLIT_ID := "7e7d3cb68f7b27cd444d10873f6ea2e1e9a5bbd1469091a4beffd7fb6ca58121"
const BUILD_26918086_CONTENT := "source-v1:9ebcfe7d0701fb7c8709537f48f0e102fc30a8e60aaad98dcf97d7f1774c0c9a"
const BUILD_26918086_SPLIT_ID := "a7729da026d71d3c64eead35290dc52b597aa160764ba7dee5468ae7aaf92670"
const BUILD_26921663_CONTENT := "source-v1:4355ff18cda6015c7338bedc95986e9550fa9636f240eb187bef75fbc6030765"
const BUILD_26921663_SPLIT_ID := "fd0f6d20bb7768861df0fc45cc29a342e6e1df005e317f2234f2db57fd65dce1"
const BUILD_27231033_CONTENT := "source-v1:54763f0c19cc5720380b8cb6b0566cec9c0fe60231d330f714d6b7839e25eab3"
const BUILD_27231033_SPLIT_ID := "004471a89ec9fb8af8c1b94f019311b9375a7823cadb5bf778a7001a3798f239"
const BUILD_27250046_CONTENT := "source-v1:a72548fe50fc8e9fdf19d3c8c24475ba6e674622f72b6fb511340879364ca25e"
const BUILD_27250046_SPLIT_ID := "668232f6fe90baa9f2e9b61fdbb42581be101c495105332bbccb309a4cfe0046"
const BUILD_27252273_CONTENT := "source-v1:71327419c3dc4228b1eaae8c80d277d745dcdebcd6092836812d53d7fbc1822e"
const BUILD_27252273_SPLIT_ID := "997c5dd1cd9e67312f09d3ff1e8b9ad9f6830639d33f295f60b1ffa272c1abef"
const BUILD_27290244_CONTENT := "source-v1:a1bd96abf1eb533106ff13c98d548dab96c8a442c10ff183e970d5c18e90a43c"
const BUILD_27290244_SPLIT_ID := "4d6a2126fdf0604ceafc35a583a746a64d75084f1ce5c73f6b42b33df44c4453"
const BUILD_27310426_CONTENT := "source-v1:d40fc83a70f18b5a591a9b0c3b0244c978c1d732f952a1edfea627bce3a57059"
const BUILD_27310426_SPLIT_ID := "b05f6acb096198bbdff05ab806c183fa3f02a55dece7ddfb2688e566bb719438"
const BUILD_27375730_CONTENT := "source-v1:1bf2d9043d21563d77bc4e8ff32cb9d69ca208f02d773a180cc84e0ed00e043f"
const BUILD_27375730_SPLIT_ID := "f9883eaa912ce31fcadc855011c1f22593c6c14446c5dae232d7b920499edbcf"
const BUILD_27404859_CONTENT := "source-v1:fef406f34930ccb942c359fbf3b594c64807f8ac75d79570af7e37e906ddc6b3"
const BUILD_27404859_SPLIT_ID := "10a42e0ae4adee688604d2d9a36cf3cbb94f9088fe4e0066b9c3c6c7ca3918f5"
const APPROVED_WINDOWS_ORIGINS := {
	BUILD_26735223_CONTENT: BUILD_26735223_EXE,
	BUILD_26752476_CONTENT: BUILD_26752476_EXE,
	BUILD_26873421_CONTENT: BUILD_26873421_SPLIT_ID,
	BUILD_26915924_CONTENT: BUILD_26915924_SPLIT_ID,
	BUILD_26918086_CONTENT: BUILD_26918086_SPLIT_ID,
	BUILD_26921663_CONTENT: BUILD_26921663_SPLIT_ID,
	BUILD_27231033_CONTENT: BUILD_27231033_SPLIT_ID,
	BUILD_27250046_CONTENT: BUILD_27250046_SPLIT_ID,
	BUILD_27252273_CONTENT: BUILD_27252273_SPLIT_ID,
	BUILD_27290244_CONTENT: BUILD_27290244_SPLIT_ID,
	BUILD_27310426_CONTENT: BUILD_27310426_SPLIT_ID,
	BUILD_27375730_CONTENT: BUILD_27375730_SPLIT_ID,
	BUILD_27404859_CONTENT: BUILD_27404859_SPLIT_ID,
}


static func resolve(context: Variant, content_version: Variant, engine_sha: Variant, installed: Dictionary) -> Dictionary:
	if not Profiles.trusted_identity(installed) or typeof(content_version) != TYPE_STRING or typeof(engine_sha) != TYPE_STRING:
		return {"ok": false, "code": "WORLD_CORE_IDENTITY"}
	if content_version == installed.content_version and engine_sha == installed.engine_binary_sha256:
		return {"ok": true, "identity": installed, "legacy": false}
	if OS.get_name() != "Windows" or APPROVED_WINDOWS_ORIGINS.get(content_version) != engine_sha:
		return {"ok": false, "code": "WORLD_CORE_IDENTITY"}
	var profile := Profiles.normalize_context(context)
	if not profile.ok:
		return {"ok": false, "code": "WORLD_CORE_IDENTITY"}
	var classic_from_release: bool = profile.context == Profiles.CLASSIC_CONTEXT \
		and content_version in [BUILD_26873421_CONTENT, BUILD_26915924_CONTENT, BUILD_26918086_CONTENT, BUILD_26921663_CONTENT, BUILD_27231033_CONTENT, BUILD_27250046_CONTENT, BUILD_27252273_CONTENT, BUILD_27290244_CONTENT, BUILD_27310426_CONTENT, BUILD_27375730_CONTENT, BUILD_27404859_CONTENT]
	if profile.context.mode != "campaign" and not classic_from_release:
		return {"ok": false, "code": "WORLD_CORE_IDENTITY"}
	return {"ok": true, "legacy": true, "identity": {"ok": true, "save_eligible": true,
		"content_version": content_version, "engine_binary_sha256": engine_sha}}


static func for_battle(battle: Node, installed: Dictionary) -> Dictionary:
	var origin: Dictionary = battle._gameplay_content_identity
	var run := resolve(battle._official_context, origin.get("content_version"), origin.get("engine_binary_sha256"), installed)
	if run.ok and run.legacy and (battle._gameplay_rng_start_kind != "restored" or battle._continue_receipt == null):
		return {"ok": false, "code": "WORLD_CORE_IDENTITY"}
	return run
