
class_name GdUnitClassDoubler
extends RefCounted


const DOUBLER_INSTANCE_ID_PREFIX := "gdunit_doubler_instance_id_"
const DOUBLER_TEMPLATE :GDScript = preload("res://addons/gdUnit4/src/core/GdUnitObjectInteractionsTemplate.gd")
const EXCLUDE_VIRTUAL_FUNCTIONS = [
	
	
	"_notification",
	
	"get_name",
	"get_path",
	"duplicate",
	]

const EXLCUDE_SCENE_FUNCTIONS = [
	
	"set_script",
	"get_script",
	
	"_to_string",
]
const EXCLUDE_FUNCTIONS = ["new", "free", "get_instance_id", "get_tree"]


static func check_leaked_instances() -> void:
	
	for key in Engine.get_meta_list():
		if key.begins_with(DOUBLER_INSTANCE_ID_PREFIX):
			var instance :Variant = Engine.get_meta(key)
			push_error("GdUnit internal error: an spy/mock instance '%s', class:'%s' is not removed from the engine and will lead in a leaked instance!" % [instance, instance.__SOURCE_CLASS])




static func load_template(template :String, class_info :Dictionary, instance :Object) -> PackedStringArray:
	
	var source_code := template\
		.replace("${instance_id}", "%s%d" % [DOUBLER_INSTANCE_ID_PREFIX, abs(instance.get_instance_id())])\
		.replace("${source_class}", class_info.get("class_name"))
	var lines := GdScriptParser.to_unix_format(source_code).split("\n")
	
	lines.insert(0, "class_name Doubled%s" % class_info.get("class_name").replace(".", "_"))
	lines.insert(1, extends_clazz(class_info))
	
	lines.append_array(GdScriptParser.to_unix_format(DOUBLER_TEMPLATE.source_code).split("\n"))
	return lines


static func extends_clazz(class_info :Dictionary) -> String:
	var clazz_name :String = class_info.get("class_name")
	var clazz_path :PackedStringArray = class_info.get("class_path", [])
	
	if clazz_path.size() > 1:
		return "extends %s" % clazz_name
	if clazz_path.size() == 1 and clazz_path[0].ends_with(".gd"):
		return "extends '%s'" % clazz_path[0]
	return "extends %s" % clazz_name



static func double_functions(instance :Object, clazz_name :String, clazz_path :PackedStringArray, func_doubler: GdFunctionDoubler, exclude_functions :Array) -> PackedStringArray:
	var doubled_source := PackedStringArray()
	var parser := GdScriptParser.new()
	var exclude_override_functions := EXCLUDE_VIRTUAL_FUNCTIONS + EXCLUDE_FUNCTIONS + exclude_functions
	var functions := Array()

	
	if not ClassDB.class_exists(clazz_name):
		var result := parser.parse(clazz_name, clazz_path)
		if result.is_error():
			push_error(result.error_message())
			return PackedStringArray()
		var class_descriptor :GdClassDescriptor = result.value()
		for func_descriptor in class_descriptor.functions():
			if instance != null and not instance.has_method(func_descriptor.name()):
				
				continue
			if functions.has(func_descriptor.name()) or exclude_override_functions.has(func_descriptor.name()):
				continue
			doubled_source += func_doubler.double(func_descriptor, instance is CallableDoubler)
			functions.append(func_descriptor.name())

	
	var clazz_functions := GdObjects.extract_class_functions(clazz_name, clazz_path)
	for method : Dictionary in clazz_functions:
		var func_descriptor := GdFunctionDescriptor.extract_from(method)
		
		if func_descriptor.is_private():
			continue
		if functions.has(func_descriptor.name()) or exclude_override_functions.has(func_descriptor.name()):
			continue
		
		if is_invalid_method_descriptior(method):
			
			continue
		
		if instance != null and not instance.has_method(func_descriptor.name()):
			
			continue
		functions.append(func_descriptor.name())
		doubled_source.append_array(func_doubler.double(func_descriptor, instance is CallableDoubler))
	return doubled_source



static func is_invalid_method_descriptior(method :Dictionary) -> bool:
	var return_info :Dictionary = method["return"]
	var type :int = return_info["type"]
	var usage :int = return_info["usage"]
	var clazz_name :String = return_info["class_name"]
	
	
	if type == TYPE_INT and not clazz_name.is_empty() and not (usage & PROPERTY_USAGE_CLASS_IS_ENUM):
		return true
	if clazz_name == "Variant.Type":
		return true
	return false
