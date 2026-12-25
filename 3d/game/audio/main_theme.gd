extends RefCounted
## 标题曲只在选单播放，不进战役的随机行旅曲池。档案馆使用同一份音频。
const ID := "shuibo_liangshan"
const TITLE := "水泊梁山"
const PATH := "res://audio/shuibo_liangshan.ogg"
## 从成品双声道母带等分 160 段，各取峰值开方，避免打开音频馆时解码全曲。
const WAVE := "61a399a096817cdd5e909997837494a2a4a46c65624d5d5bab8a8a9ba59abb929792af8b7ba58ea389a7b7b39ca5aca1bca29c7ba5aba99e98a2a98db0b3904b69dabdb5bbc7a4ccb6b59bb3a49e90b2a79ea9b1aeb3ab9db4a8acc3b9b5a7ad9ab0b8af988aa6a4aeb3a5977a84cfaeadb18e8c8e767868675e696a6f605b705f5a5b63634b557c715765566057645a57483e21190e0f231f275c51442b1f0e"
