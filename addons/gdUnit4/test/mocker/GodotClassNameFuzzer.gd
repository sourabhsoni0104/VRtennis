
class_name GodotClassNameFuzzer
extends Fuzzer

var class_names :Array[String] = []

const EXCLUDED_CLASSES = [
	"JavaClass",
	"GDScript",
	"_ClassDB",
	"MainLoop",
	"JNISingleton",
	"SceneTree",
	"WebRTC",
	"WebRTCPeerConnection",
	"Tween",
	"TextServerAdvanced",
	"InputEventShortcut",
	"FramebufferCacheRD",
	"UniformSetCacheRD",
	
	"Sprite3D", "AnimatedSprite3D",
]


func _init(no_singleton :bool = false, only_instancialbe :bool = false) -> void:
	
	for clazz_name in ClassDB.get_class_list():
		
		if clazz_name.contains("Extension"):
			continue
		if no_singleton and Engine.has_singleton(clazz_name):
			continue
		if only_instancialbe and not ClassDB.can_instantiate(clazz_name):
			continue
		
		if EXCLUDED_CLASSES.has(clazz_name):
			continue
		
		
		if clazz_name.find("Tweener") != -1:
			continue
		class_names.push_back(clazz_name)


func next_value() -> String:
	return class_names[randi() % class_names.size()]
