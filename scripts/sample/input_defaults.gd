class_name InputDefaults
extends RefCounted
## Registers fallback bindings for the sample's actions at runtime.
## Any action already defined in Project Settings > Input Map is left untouched,
## so you can move these into the project's Input Map later without code changes.

const DEADZONE := 0.2

static func ensure() -> void:
	_add("move_left",  [KEY_A, KEY_LEFT],  JOY_BUTTON_DPAD_LEFT,  JOY_AXIS_LEFT_X, -1.0)
	_add("move_right", [KEY_D, KEY_RIGHT], JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X,  1.0)
	_add("move_up",    [KEY_W, KEY_UP],    JOY_BUTTON_DPAD_UP,    JOY_AXIS_LEFT_Y, -1.0)
	_add("move_down",  [KEY_S, KEY_DOWN],  JOY_BUTTON_DPAD_DOWN,  JOY_AXIS_LEFT_Y,  1.0)
	# Turret live tuning
	_add("turret_range_down", [KEY_1])
	_add("turret_range_up",   [KEY_2])
	_add("turret_rate_down",  [KEY_3])
	_add("turret_rate_up",    [KEY_4])
	_add("turret_toggle",     [KEY_T])
	# Pickup magnet live tuning
	_add("magnet_range_down", [KEY_5])
	_add("magnet_range_up",   [KEY_6])


static func _add(action: StringName, keys: Array, dpad := JOY_BUTTON_INVALID,
		axis := JOY_AXIS_INVALID, axis_dir := 0.0) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, DEADZONE)
	for k in keys:
		var key := InputEventKey.new()
		key.physical_keycode = k
		InputMap.action_add_event(action, key)
	if dpad != JOY_BUTTON_INVALID:
		var button := InputEventJoypadButton.new()
		button.button_index = dpad
		InputMap.action_add_event(action, button)
	if axis != JOY_AXIS_INVALID:
		var motion := InputEventJoypadMotion.new()
		motion.axis = axis
		motion.axis_value = axis_dir
		InputMap.action_add_event(action, motion)
