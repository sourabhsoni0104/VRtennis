class_name Spell
extends Node

signal spell_explode(spell: Spell)

const SPELL_LIVE_TIME = 1000

@warning_ignore("unused_private_class_variable")
var _spell_fired :bool = false
var _spell_live_time :float = 0
var _spell_pos :Vector3 = Vector3.ZERO


@warning_ignore("unused_private_class_variable")
var _debug_process_counted := 0

func _ready() -> void:
	set_name("Spell")





func _process(delta :float) -> void:
	
	await get_tree().process_frame
	_spell_live_time += delta * 1000
	if _spell_live_time < SPELL_LIVE_TIME:
		move(delta)
	else:
		explode()

func move(delta :float) -> void:
	
	_spell_pos.x += delta

func explode() -> void:
	spell_explode.emit(self)

