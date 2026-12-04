extends Control
## Question tester (Sanai) — a dev tool, not part of the game.
## Open scenes/question_tester.tscn and press F6 to click through every question
## using the same layout as the tutorial's question screen.
##
## It also:
##   - checks every question for mistakes (missing keys, bad "answer" index...)
##     and prints them in the Output panel
##   - warns you if a question is too tall to fit on the 640x360 screen

const SCREEN_MARGIN: int = 16   # same margins as the tutorial question screen
const MAX_CHOICE_LENGTH: int = 35   # longer answers push the 2-column grid off-screen

var _questions: Array[Dictionary] = []
var _index: int = 0
var _question: Dictionary

var _status_label: Label
var _fit_label: Label
var _box: VBoxContainer
var _q_title: Label
var _q_label: Label
var _q_code_panel: PanelContainer
var _q_code: Label
var _choices_box: GridContainer
var _choice_buttons: Array[Button] = []
var _feedback_label: Label


func _ready() -> void:
	_questions = Minigame.QA   # later: QuestionBank.QUESTIONS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	var problems := validate_all()
	print("Question tester: %d questions, %d problem(s)." % [_questions.size(), problems.size()])
	for p in problems:
		push_error(p)
	if _questions.is_empty():
		_status_label.text = "No questions found in Minigame.QA"
		return
	_show(0)


# ------------------------------------------------------------------ checks

## Returns a list of problems (empty list = all good).
func validate_all() -> Array[String]:
	var problems: Array[String] = []
	for i in _questions.size():
		problems.append_array(validate(_questions[i], i + 1))
	return problems


func validate(q: Dictionary, number: int) -> Array[String]:
	var p: Array[String] = []
	var tag := "Question %d: " % number
	for key in ["q", "choices", "answer", "topic", "difficulty", "hint", "explanation"]:
		if not q.has(key):
			p.append(tag + "missing \"%s\"" % key)
	if q.get("topic", "x") == "":
		p.append(tag + "\"topic\" is empty")
	if q.has("difficulty") and not q["difficulty"] in [1, 2, 3]:
		p.append(tag + "\"difficulty\" should be 1, 2 or 3")
	var choices: Array = q.get("choices", [])
	if choices.size() < 2 or choices.size() > 4:
		p.append(tag + "should have 2 to 4 choices (has %d)" % choices.size())
	var seen := {}
	for c in choices:
		if seen.has(c):
			p.append(tag + "duplicate choice \"%s\"" % c)
		seen[c] = true
		if str(c).length() > MAX_CHOICE_LENGTH:
			p.append(tag + "choice is %d characters (max %d): \"%s\"" % [str(c).length(), MAX_CHOICE_LENGTH, c])
	if q.has("answer"):
		if typeof(q["answer"]) != TYPE_INT:
			p.append(tag + "\"answer\" must be a number (the index of the right choice)")
		elif q["answer"] < 0 or q["answer"] >= choices.size():
			p.append(tag + "\"answer\" is %d but valid indexes are 0 to %d" % [q["answer"], choices.size() - 1])
	var code: String = q.get("code", "")
	if code.count("\n") + 1 > 4:
		p.append(tag + "code snippet is longer than 4 lines and probably won't fit")
	return p


## The game's design size (640 x 360), not the window size.
func screen_height() -> int:
	return ProjectSettings.get_setting("display/window/size/viewport_height", 360)


func screen_width() -> int:
	return ProjectSettings.get_setting("display/window/size/viewport_width", 640)


func _content_width() -> float:
	return _box.get_combined_minimum_size().x + SCREEN_MARGIN * 2


func _content_height() -> float:
	return _box.get_combined_minimum_size().y + SCREEN_MARGIN * 2


# ------------------------------------------------------------------ showing questions

func _show(index: int) -> void:
	_index = wrapi(index, 0, _questions.size())
	_question = _questions[_index]
	var q := _question
	_status_label.text = "Question %d / %d   ·   %s   ·   tier %s" % [
		_index + 1, _questions.size(), q.get("topic", "?"), q.get("difficulty", "?")]
	_q_title.text = "A wild CodeMal appeared!"
	_q_label.text = q.get("q", "")
	var code: String = q.get("code", "")
	_q_code.text = code
	_q_code_panel.visible = not code.is_empty()

	for b in _choice_buttons:
		b.queue_free()
	_choice_buttons.clear()
	var choices: Array = q.get("choices", [])
	for i in choices.size():
		var b := Button.new()
		b.text = str(choices[i])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_choice_pressed.bind(i))
		_choices_box.add_child(b)
		_choice_buttons.append(b)

	# Measure with the longer of hint/explanation showing (worst case), then clear it.
	var longest: String = q.get("explanation", "")
	if str(q.get("hint", "")).length() + 18 > longest.length():
		longest = "Not quite. Hint: " + str(q.get("hint", ""))
	else:
		longest = "Correct! " + longest
	_feedback_label.text = longest
	_measure_then_reset()


## Waits for Godot to lay out the wrapped text, measures, then clears the feedback.
func _measure_then_reset() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_update_fit_label()
	_feedback_label.text = ""
	if not _choice_buttons.is_empty():
		_choice_buttons[0].grab_focus()


func _update_fit_label() -> void:
	var h := _content_height()
	var screen_h := screen_height()
	var w := _content_width()
	if w > screen_width():
		_fit_label.text = "TOO WIDE by %d px — shorten the answer choices" % (w - screen_width())
		_fit_label.modulate = Color(1.0, 0.5, 0.5)
		push_warning("Question %d is too wide by %d px" % [_index + 1, w - screen_width()])
	elif h <= screen_h:
		_fit_label.text = "Fits on screen (%d / %d px)" % [h, screen_h]
		_fit_label.modulate = Color(0.6, 1.0, 0.6)
	else:
		_fit_label.text = "TOO TALL by %d px — shorten the code or text" % (h - screen_h)
		_fit_label.modulate = Color(1.0, 0.5, 0.5)
		push_warning("Question %d is too tall by %d px" % [_index + 1, h - screen_h])


func _on_choice_pressed(i: int) -> void:
	var b := _choice_buttons[i]
	if i == _question.get("answer", -1):
		for other in _choice_buttons:
			other.disabled = true
		b.modulate = Color(0.6, 1.0, 0.6)
		_feedback_label.modulate = Color(0.6, 1.0, 0.6)
		_feedback_label.text = "Correct! " + str(_question.get("explanation", ""))
	else:
		b.disabled = true
		b.modulate = Color(1.0, 0.55, 0.55)
		_feedback_label.modulate = Color(1.0, 0.75, 0.5)
		_feedback_label.text = "Not quite. Hint: " + str(_question.get("hint", ""))


# ------------------------------------------------------------------ UI

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.14, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, SCREEN_MARGIN)
	add_child(margin)

	# Same layout as the tutorial question screen
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	margin.add_child(_box)

	var tag := Label.new()
	tag.text = "QUESTION TESTER"
	tag.add_theme_color_override("font_color", Color(0.5, 0.8, 1.0))
	tag.add_theme_font_size_override("font_size", 11)
	_box.add_child(tag)

	_q_title = Label.new()
	_box.add_child(_q_title)

	_q_label = Label.new()
	_q_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(_q_label)

	_q_code_panel = PanelContainer.new()
	var code_style := StyleBoxFlat.new()
	code_style.bg_color = Color(0.03, 0.03, 0.06)
	code_style.border_color = Color(0.3, 0.3, 0.4)
	code_style.set_border_width_all(1)
	code_style.set_corner_radius_all(4)
	code_style.set_content_margin_all(10)
	_q_code_panel.add_theme_stylebox_override("panel", code_style)
	_box.add_child(_q_code_panel)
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
	_box.add_child(_choices_box)

	_feedback_label = Label.new()
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(_feedback_label)

	# Reserve room for the tutorial's Continue button so the height check is honest.
	var continue_stand_in := Button.new()
	continue_stand_in.text = "Continue"
	continue_stand_in.disabled = true
	continue_stand_in.modulate.a = 0.25
	_box.add_child(continue_stand_in)

	# Tester controls, drawn on top in the top-right corner (not part of the height check).
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.offset_top = 4
	bar.offset_right = -6
	bar.add_theme_constant_override("separation", 6)
	add_child(bar)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	bar.add_child(info)
	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 11)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info.add_child(_status_label)
	_fit_label = Label.new()
	_fit_label.add_theme_font_size_override("font_size", 11)
	_fit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info.add_child(_fit_label)

	for spec in [["< Prev", -1], ["Next >", 1]]:
		var nav := Button.new()
		nav.text = spec[0]
		nav.focus_mode = Control.FOCUS_NONE   # arrow keys stay on the answer buttons
		nav.add_theme_font_size_override("font_size", 11)
		nav.pressed.connect(func(): _show(_index + spec[1]))
		bar.add_child(nav)
