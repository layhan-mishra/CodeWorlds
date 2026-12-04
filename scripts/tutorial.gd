extends Node
## CodeWorlds tutorial (Sanai Ticket #11).
##
## Loads the world scene AS-IS & puts a step-by-step guide on top.
##
## Flow: Welcome -> Move -> Find tall grass -> Tutorial encounter ->
## Practice Q1 (retry allowed) -> "Real battles = one try" -> Practice Q2 -> Done

signal tutorial_finished

const WORLD_SCENE: PackedScene = preload("res://scenes/world.tscn")
const MOVE_DISTANCE_GOAL: float = 64.0   # pixels the player must walk in the Move step
const TUTORIAL_CODIMAL: String = "Pikisow"

enum Step { WELCOME, MOVE, GRASS, ENCOUNTER, PRACTICE_1, EXPLAIN, PRACTICE_2, DONE, FINISHED }

var _step: Step = Step.WELCOME
var _world: Node2D
var _player: CharacterBody2D
var _saved_connections: Array[Callable] = []
var _saved_encounter_chance: float = 0.1
var _moved: float = 0.0
var _last_pos: Vector2
var _question: Dictionary

# --- UI nodes (built in code, same approach as battle.gd) ---
var _ui: CanvasLayer
var _guide_panel: PanelContainer
var _guide_label: Label
var _next_button: Button
var _skip_button: Button
var _question_screen: Control
var _q_title: Label
var _q_label: Label
var _q_code_panel: PanelContainer
var _q_code: Label
var _choices_box: GridContainer
var _choice_buttons: Array[Button] = []
var _feedback_label: Label
var _q_continue: Button
var _grass_marker: Node2D


func _ready() -> void:
	_world = WORLD_SCENE.instantiate()
	add_child(_world)   # world.gd's _ready runs here and hooks up its own encounter handler
	_player = _world.get_node("Player")

	# Temporarily take over encounters so the tutorial controls the first battle.
	for c in _player.encountered.get_connections():
		_saved_connections.append(c["callable"])
		_player.encountered.disconnect(c["callable"])
	_player.encountered.connect(_on_player_encountered)

	if "encounter_chance" in _player:
		_saved_encounter_chance = _player.encounter_chance
		_player.encounter_chance = 0.0   # no surprise battles until the grass step

	_build_ui()
	_build_grass_marker()
	_go_to(Step.WELCOME)


func _physics_process(_delta: float) -> void:
	if _step != Step.MOVE:
		return
	_moved += _player.global_position.distance_to(_last_pos)
	_last_pos = _player.global_position
	if _moved >= MOVE_DISTANCE_GOAL:
		_go_to(Step.GRASS)


func _unhandled_input(event: InputEvent) -> void:
	if _step != Step.FINISHED and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()


# ------------------------------------------------------------------ Steps ------------------------------------------------------------

func _go_to(step: Step) -> void:
	_step = step
	match step:
		Step.WELCOME:
			_player.can_move = false
			_show_guide("Welcome to CodeWorlds! Wild CodeMals roam this land, and the only way to catch one is to solve its Python challenge.", "Next")
		Step.MOVE:
			_player.can_move = true
			_moved = 0.0
			_last_pos = _player.global_position
			_show_guide("Use the ARROW KEYS to walk around. Give it a try!")
		Step.GRASS:
			if _grass_marker:
				_grass_marker.visible = true
			if "encounter_chance" in _player:
				_player.encounter_chance = 1.0   # guarantee an encounter on the first grass step
			_show_guide("Nice! CodeMals hide in TALL GRASS. Follow the yellow arrow and walk into the grass patch.")
		Step.ENCOUNTER:
			_player.can_move = false
			if _grass_marker:
				_grass_marker.visible = false
			if "encounter_chance" in _player:
				_player.encounter_chance = 0.0
			_show_guide("A wild CodeMal appeared! To catch it, pick the right answer to its coding question. This one's practice, so you can try again if you miss.", "Let's go")
		Step.PRACTICE_1:
			_hide_guide()
			_show_question(QuestionBank.TUTORIAL[0], "A wild %s appeared!" % TUTORIAL_CODIMAL)
		Step.EXPLAIN:
			_hide_question()
			_show_guide("Heads up: in real battles each question is one turn. Answer right and your codimal attacks (keep a streak going for up to 2x damage!). Answer wrong and you miss your attack. The wild one hits back every turn, so knock its HP to 0 to catch it! Here's one more practice question.", "Next")
		Step.PRACTICE_2:
			_hide_guide()
			_show_question(QuestionBank.TUTORIAL[1], "Practice question 2 of 2")
		Step.DONE:
			_hide_question()
			_show_guide("You're ready! Questions get harder as you go, from syntax and data types up to classes and inheritance. Go explore and catch some CodeMals!", "Start playing")


func _on_next_pressed() -> void:
	match _step:
		Step.WELCOME: _go_to(Step.MOVE)
		Step.ENCOUNTER: _go_to(Step.PRACTICE_1)
		Step.EXPLAIN: _go_to(Step.PRACTICE_2)
		Step.DONE: _finish()


func _on_player_encountered() -> void:
	if _step == Step.GRASS:
		_go_to(Step.ENCOUNTER)


func _on_question_continue() -> void:
	if _step == Step.PRACTICE_1:
		_go_to(Step.EXPLAIN)
	elif _step == Step.PRACTICE_2:
		_go_to(Step.DONE)


## Restores normal gameplay and removes the tutorial UI. Safe to call once from any step.
func _finish() -> void:
	if _step == Step.FINISHED:
		return
	_step = Step.FINISHED
	_player.encountered.disconnect(_on_player_encountered)
	for callable in _saved_connections:
		_player.encountered.connect(callable)
	if "encounter_chance" in _player:
		_player.encounter_chance = _saved_encounter_chance
	_player.can_move = true
	_ui.queue_free()
	if _grass_marker:
		_grass_marker.queue_free()
	tutorial_finished.emit()


# ------------------------------------------------------------------ guide box ------------------------------------------------------

func _show_guide(text: String, button_text: String = "") -> void:
	_guide_panel.visible = true
	_guide_label.text = text
	_next_button.visible = not button_text.is_empty()
	if _next_button.visible:
		_next_button.text = button_text
		_next_button.grab_focus()
	else:
		_next_button.release_focus()   # so arrow keys move the player, not the UI focus


func _hide_guide() -> void:
	_guide_panel.visible = false


# ------------------------------------------------------------------ Practice Q&A --------------------------------------------------

func _show_question(question: Dictionary, title: String) -> void:
	_question = question
	_q_title.text = title
	_q_label.text = question["q"]
	var code: String = question.get("code", "")
	_q_code.text = code
	_q_code_panel.visible = not code.is_empty()

	for b in _choice_buttons:
		_choices_box.remove_child(b)
		b.queue_free()
	_choice_buttons.clear()
	for i in question["choices"].size():
		var b := Button.new()
		b.text = question["choices"][i]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_choice_pressed.bind(i))
		_choices_box.add_child(b)
		_choice_buttons.append(b)

	_feedback_label.text = ""
	_q_continue.visible = false
	_question_screen.visible = true
	if not _choice_buttons.is_empty():
		_choice_buttons[0].grab_focus()


func _hide_question() -> void:
	_question_screen.visible = false


func _on_choice_pressed(index: int) -> void:
	var button := _choice_buttons[index]
	if index == _question["answer"]:
		for b in _choice_buttons:
			b.disabled = true
		button.modulate = Color(0.6, 1.0, 0.6)
		var caught := "Correct! You caught %s! " % TUTORIAL_CODIMAL if _step == Step.PRACTICE_1 else "Correct! "
		_feedback_label.modulate = Color(0.6, 1.0, 0.6)
		_feedback_label.text = caught + _question.get("explanation", "")
		_q_continue.visible = true
		_q_continue.grab_focus()
	else:
		# Tutorial is forgiving: grey out the wrong choice, give a hint, let them retry.
		button.disabled = true
		button.modulate = Color(1.0, 0.55, 0.55)
		_feedback_label.modulate = Color(1.0, 0.75, 0.5)
		_feedback_label.text = "Not quite. Hint: " + _question.get("hint", "Try another answer.")
		for b in _choice_buttons:
			if not b.disabled:
				b.grab_focus()
				break


# --------------------------------------------------------------For 2D UI ------------------------------------------------------------------

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 5   # below battle.gd's layer 10, above the world
	add_child(_ui)

	# Guide box along the bottom of the screen; grows upward to fit the text.
	_guide_panel = PanelContainer.new()
	_guide_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.08, 0.08, 0.14, 0.92), Color(0.5, 0.8, 1.0)))
	_guide_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_guide_panel.offset_left = 16
	_guide_panel.offset_right = -16
	_guide_panel.offset_top = -12
	_guide_panel.offset_bottom = -12
	_guide_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ui.add_child(_guide_panel)

	var guide_box := VBoxContainer.new()
	guide_box.add_theme_constant_override("separation", 6)
	_guide_panel.add_child(guide_box)

	var header := Label.new()
	header.text = "Guide"
	header.add_theme_color_override("font_color", Color(0.5, 0.8, 1.0))
	header.add_theme_font_size_override("font_size", 12)
	guide_box.add_child(header)

	_guide_label = Label.new()
	_guide_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guide_label.add_theme_font_size_override("font_size", 14)
	guide_box.add_child(_guide_label)

	_next_button = Button.new()
	_next_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next_button.custom_minimum_size = Vector2(110, 0)
	_next_button.pressed.connect(_on_next_pressed)
	guide_box.add_child(_next_button)

	# Skip button, top-right. Mouse only (or Esc) so arrow keys never land on it.
	_skip_button = Button.new()
	_skip_button.text = "Skip tutorial (Esc)"
	_skip_button.focus_mode = Control.FOCUS_NONE
	_skip_button.add_theme_font_size_override("font_size", 11)
	_skip_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_skip_button.offset_left = -130
	_skip_button.offset_top = 8
	_skip_button.offset_right = -8
	_skip_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip_button.pressed.connect(_finish)
	_ui.add_child(_skip_button)

	_build_question_screen()


## Practice question screen, styled like battle.gd's screen so the real battles feel familiar.
func _build_question_screen() -> void:
	_question_screen = Control.new()
	_question_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_question_screen.visible = false
	_ui.add_child(_question_screen)
	_ui.move_child(_question_screen, 0)   # keep the Skip button drawn on top

	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.14, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_question_screen.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	_question_screen.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	margin.add_child(box)

	var tag := Label.new()
	tag.text = "TUTORIAL PRACTICE"
	tag.add_theme_color_override("font_color", Color(0.5, 0.8, 1.0))
	tag.add_theme_font_size_override("font_size", 11)
	box.add_child(tag)

	_q_title = Label.new()
	box.add_child(_q_title)

	_q_label = Label.new()
	_q_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_q_label)

	_q_code_panel = PanelContainer.new()
	_q_code_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.03, 0.03, 0.06), Color(0.3, 0.3, 0.4)))
	box.add_child(_q_code_panel)
	_q_code = Label.new()
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Courier New", "DejaVu Sans Mono", "Monospace"])
	_q_code.add_theme_font_override("font", mono)
	_q_code.add_theme_color_override("font_color", Color(0.75, 0.95, 0.75))
	_q_code_panel.add_child(_q_code)

	_choices_box = GridContainer.new()
	_choices_box.columns = 2
	_choices_box.add_theme_constant_override("h_separation", 6)
	_choices_box.add_theme_constant_override("v_separation", 6)
	box.add_child(_choices_box)

	_feedback_label = Label.new()
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_feedback_label)

	_q_continue = Button.new()
	_q_continue.text = "Continue"
	_q_continue.visible = false
	_q_continue.pressed.connect(_on_question_continue)
	box.add_child(_q_continue)


## Bouncing arrow just below the tall grass patch, pointing up into it.
## (The player spawns below the patch, so this keeps the arrow on-screen.)
func _build_grass_marker() -> void:
	var marker_pos := _get_grass_marker_position()
	if not marker_pos.is_finite():
		return
	_grass_marker = Node2D.new()
	_grass_marker.visible = false
	_grass_marker.z_index = 10
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(-5, 6), Vector2(5, 6), Vector2(0, -2)])
	arrow.color = Color(1.0, 0.9, 0.3)
	_grass_marker.add_child(arrow)
	_world.add_child(_grass_marker)
	_grass_marker.global_position = marker_pos

	var tween := _grass_marker.create_tween().set_loops()
	tween.tween_property(arrow, "position:y", -4.0, 0.4).set_trans(Tween.TRANS_SINE)
	tween.tween_property(arrow, "position:y", 0.0, 0.4).set_trans(Tween.TRANS_SINE)


func _get_grass_marker_position() -> Vector2:
	var grass_rect := _world.get_node_or_null("TallGrass/ColorRect") as Control
	if grass_rect:
		var r := grass_rect.get_global_rect()
		return Vector2(r.get_center().x, r.end.y + 8)
	var col := _world.get_node_or_null("TallGrass/CollisionShape2D") as CollisionShape2D
	if col and col.shape:
		var r := col.shape.get_rect()
		return col.global_position + Vector2(r.get_center().x, r.end.y + 8)
	return Vector2(INF, INF)


func _make_box_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(10)
	return s
