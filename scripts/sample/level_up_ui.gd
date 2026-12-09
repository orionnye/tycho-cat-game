class_name LevelUpUI
extends CanvasLayer
## Level-up choice panel. Runs while the tree is paused. Pick with mouse,
## keys 1-3, or gamepad (focus + accept).

signal chosen(id: StringName)

const KIND_LABEL := {"element": "ELEMENT", "behavior": "BEHAVIOUR", "modifier": "MODIFIER", "stat": "STAT"}

@onready var _title: Label = %Title
@onready var _choices: VBoxContainer = %Choices

var _ids: Array[StringName] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func show_choices(ids: Array[StringName], levels: Dictionary, new_level: int) -> void:
	_ids = ids
	_title.text = "Level %d!  Choose an upgrade" % new_level
	for c in _choices.get_children():
		c.queue_free()
	for i in ids.size():
		var id := ids[i]
		var info: Dictionary = Upgrades.INFO[id]
		var next_lvl: int = levels.get(id, 0) + 1
		var b := Button.new()
		b.custom_minimum_size = Vector2(520, 64)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "[%d]  %s  (Lv %d/%d)  ·  %s\n        %s" % [i + 1, info.name, next_lvl, info.max, KIND_LABEL[info.kind], Upgrades.describe(id, next_lvl)]
		if info.kind != "stat":
			b.add_theme_color_override("font_color", info.color.lerp(Color.WHITE, 0.35))
			b.add_theme_color_override("font_focus_color", info.color.lerp(Color.WHITE, 0.6))
		b.pressed.connect(_pick.bind(i))
		_choices.add_child(b)
	visible = true
	_choices.get_child(0).grab_focus.call_deferred()


func close() -> void:
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey and event.pressed and not event.echo):
		return
	var idx: int = event.physical_keycode - KEY_1
	if idx >= 0 and idx < _ids.size():
		get_viewport().set_input_as_handled()
		_pick(idx)


func _pick(idx: int) -> void:
	if visible and idx < _ids.size():
		chosen.emit(_ids[idx])
