
class_name GdUnitThreadManager
extends Object


var _thread_context_by_id := {}

var _current_thread_id :int = -1

func _init() -> void:
	
	_current_thread_id = OS.get_thread_caller_id()
	_thread_context_by_id[OS.get_main_thread_id()] = GdUnitThreadContext.new()


static func instance() -> GdUnitThreadManager:
	return GdUnitSingleton.instance("GdUnitThreadManager", func() -> GdUnitThreadManager: return GdUnitThreadManager.new())






static func run(name :String, cb :Callable) -> Variant:
	return await instance()._run(name, cb)



static func get_current_context() -> GdUnitThreadContext:
	return instance()._get_current_context()


func _run(name :String, cb :Callable) -> Variant:
	
	
	var save_current_thread_id := _current_thread_id
	var thread := Thread.new()
	thread.set_meta("name", name)
	thread.start(cb)
	_current_thread_id = thread.get_id() as int
	_register_thread(thread, _current_thread_id)
	var result :Variant = await thread.wait_to_finish()
	_unregister_thread(_current_thread_id)
	
	_current_thread_id = save_current_thread_id
	return result


func _register_thread(thread :Thread, thread_id :int) -> void:
	var context := GdUnitThreadContext.new(thread)
	_thread_context_by_id[thread_id] = context


func _unregister_thread(thread_id :int) -> void:
	var context := _thread_context_by_id.get(thread_id) as GdUnitThreadContext
	if context:
		_thread_context_by_id.erase(thread_id)
		context.dispose()


func _get_current_context() -> GdUnitThreadContext:
	return _thread_context_by_id.get(_current_thread_id)
