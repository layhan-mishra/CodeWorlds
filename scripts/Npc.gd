extends StaticBody2D
## Talkable NPC (CodeWorlds).
##
## Walk close -> "Press ENTER to talk" appears -> press Enter to chat.
## After the greeting lines the NPC offers a battle: "Battle!" or "Not yet".
## Accepting emits `battle_requested`; world.gd listens and starts a battle against `team`
## (see build_team()). If the player has no codimals yet (e.g. mid-tutorial), the NPC says
## `no_codimals_line` instead and no battle starts.
##
## All the text lives in the Inspector (select the NPC's root node in
## npc_*.tscn), so each character gets different dialogue with no code changes.

signal battle_requested(npc: Node)

enum Stage { GREETING, CHALLENGE, ACCEPTED, DECLINED, NO_CODIMALS }

@export var npc_name: String = "Stranger"
@export var name_color: Color = Color(0.5, 0.8, 1.0)
@export var greeting_lines: PackedStringArray = PackedStringArray()
@export var challenge_line: String = "Care to test your skills in a battle?"
@export var accept_line: String = "Let's do this!"
@export var decline_line: String = "Come back when you're ready."
@export var no_codimals_line: String = "You don't have any codimals yet! Come back once you've got one."
@export var interact_radius: float = 28.0   # pixels; how close the player must be

@export_group("Battle team")
@export var trainer_id: String = ""            # e.g. "alchemist"; used for achievements + finder arrows
@export var team: PackedStringArray = PackedStringArray()   # species, sent out in order
@export var level_bonus: int = 0               # level = max(min_level, strongest party level + bonus)
@export var min_level: int = 1

var _player: Node = null
var _in_range: bool = false
var _talking: bool = false
var _prev_can_move: bool = true
var _stage: Stage = Stage.GREETING
var _line_index: int = 0
var _opened_msec: int = 0

var _prompt_layer: CanvasLayer
var _dialog_layer: CanvasLayer
var _text_label: Label
var _next_button: Button
var _choice_row: HBoxContainer
var _battle_button: Button
var _decline_button: Button


func _ready() -> void:
	if not team.is_empty():
		add_to_group("trainer_npcs")
	_build_interact_area()
	_build_prompt()


## Fresh codimals for a battle, levelled against the player's current party.
## The last one is the NPC's "ace" and is 1 level higher.
func build_team() -> Array:
	var base := maxi(min_level, PlayerData.strongest_level() + level_bonus)
	var out: Array = []
	for i in team.size():
		var level := base + (1 if i == team.size() - 1 and team.size() > 1 else 0)
		out.append(PlayerData.new_codimal(team[i], clampi(level, 1, CodimalDB.MAX_LEVEL)))
	return out


func _exit_tree() -> void:
	# Never leave the player frozen if this NPC disappears mid-conversation.
	if _talking and is_instance_valid(_player):
		_player.can_move = _prev_can_move


func _unhandled_input(event: InputEvent) -> void:
	if _talking or not _in_range or _player == null:
		return
	# Only start when the player is free to move (not in a battle / tutorial pause).
	if event.is_action_pressed("ui_accept") and _player.can_move:
		get_viewport().set_input_as_handled()
		_start_dialog()


# ---------------------------------------------------------------- range check

func _build_interact_area() -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 1   # same layer the player lives on
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = interact_radius
	shape.shape = circle
	shape.position = Vector2(0, -2)
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	# Tiles and this NPC's own body are also on layer 1; only the player has can_move.
	if not ("can_move" in body):
		return
	_player = body
	_in_range = true
	if not _talking:
		_prompt_layer.visible = true


func _on_body_exited(body: Node) -> void:
	if body == _player:
		_in_range = false
		_prompt_layer.visible = false


# ---------------------------------------------------------------- conversation

func _start_dialog() -> void:
	_talking = true
	_prev_can_move = _player.can_move
	_player.can_move = false
	_prompt_layer.visible = false
	_opened_msec = Time.get_ticks_msec()
	_line_index = 0
	_stage = Stage.GREETING if greeting_lines.size() > 0 else Stage.CHALLENGE
	_build_dialog()
	_show_current()


func _show_current() -> void:
	_next_button.visible = false
	_choice_row.visible = false
	match _stage:
		Stage.GREETING:
			_text_label.text = greeting_lines[_line_index]
			_next_button.text = "Next"
			_next_button.visible = true
			_next_button.grab_focus.call_deferred()
		Stage.CHALLENGE:
			_text_label.text = challenge_line
			_choice_row.visible = true
			_battle_button.grab_focus.call_deferred()
		Stage.ACCEPTED:
			var text := accept_line
			if battle_requested.get_connections().is_empty():
				# Only happens if this NPC is placed in a scene other than world.tscn.
				text += "\n\n(Nothing is listening for this NPC's battle here, so no battle starts.)"
			_text_label.text = text
			_next_button.text = "Okay"
			_next_button.visible = true
			_next_button.grab_focus.call_deferred()
		Stage.DECLINED:
			_text_label.text = decline_line
			_next_button.text = "Bye"
			_next_button.visible = true
			_next_button.grab_focus.call_deferred()
		Stage.NO_CODIMALS:
			_text_label.text = no_codimals_line
			_next_button.text = "Okay"
			_next_button.visible = true
			_next_button.grab_focus.call_deferred()


func _on_next_pressed() -> void:
	# Ignore the tail end of the Enter press that opened the dialog.
	if Time.get_ticks_msec() - _opened_msec < 150:
		return
	match _stage:
		Stage.GREETING:
			_line_index += 1
			if _line_index >= greeting_lines.size():
				_stage = Stage.CHALLENGE
			_show_current()
		Stage.ACCEPTED:
			_end_dialog(true)
		Stage.DECLINED, Stage.NO_CODIMALS:
			_end_dialog(false)


func _on_battle_pressed() -> void:
	# No codimals yet (e.g. during the tutorial): explain instead of silently not starting a battle.
	_stage = Stage.NO_CODIMALS if PlayerData.party.is_empty() else Stage.ACCEPTED
	_show_current()


func _on_decline_pressed() -> void:
	_stage = Stage.DECLINED
	_show_current()


func _end_dialog(start_battle: bool) -> void:
	if _dialog_layer != null:
		_dialog_layer.queue_free()
		_dialog_layer = null
	_talking = false
	if is_instance_valid(_player):
		_player.can_move = _prev_can_move
	if _in_range:
		_prompt_layer.visible = true
	if start_battle:
		battle_requested.emit(self)


# ---------------------------------------------------------------- UI (built in code, like battle.gd / tutorial.gd)

func _build_prompt() -> void:
	_prompt_layer = CanvasLayer.new()
	_prompt_layer.layer = 4
	_prompt_layer.visible = false
	add_child(_prompt_layer)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.08, 0.08, 0.14, 0.92), name_color))
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_top = -12
	panel.offset_bottom = -12
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt_layer.add_child(panel)

	var label := Label.new()
	label.text = "Press ENTER to talk to %s" % npc_name
	label.add_theme_font_size_override("font_size", 12)
	panel.add_child(label)


func _build_dialog() -> void:
	_dialog_layer = CanvasLayer.new()
	_dialog_layer.layer = 6   # above the tutorial guide (5), below battles (10)
	add_child(_dialog_layer)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.08, 0.08, 0.14, 0.95), name_color))
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 16
	panel.offset_right = -16
	panel.offset_top = -12
	panel.offset_bottom = -12
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dialog_layer.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var header := Label.new()
	header.text = npc_name
	header.add_theme_color_override("font_color", name_color)
	header.add_theme_font_size_override("font_size", 12)
	box.add_child(header)

	_text_label = Label.new()
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_font_size_override("font_size", 14)
	box.add_child(_text_label)

	_next_button = Button.new()
	_next_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next_button.custom_minimum_size = Vector2(110, 0)
	_next_button.pressed.connect(_on_next_pressed)
	box.add_child(_next_button)

	_choice_row = HBoxContainer.new()
	_choice_row.alignment = BoxContainer.ALIGNMENT_END
	_choice_row.add_theme_constant_override("separation", 8)
	box.add_child(_choice_row)

	_battle_button = Button.new()
	_battle_button.text = "Battle!"
	_battle_button.custom_minimum_size = Vector2(110, 0)
	_battle_button.pressed.connect(_on_battle_pressed)
	_choice_row.add_child(_battle_button)

	_decline_button = Button.new()
	_decline_button.text = "Not yet"
	_decline_button.custom_minimum_size = Vector2(110, 0)
	_decline_button.pressed.connect(_on_decline_pressed)
	_choice_row.add_child(_decline_button)


func _make_box_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(10)
	return style
