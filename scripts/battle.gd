extends CanvasLayer
## Codimal battle screen (an overlay that world.gd adds on a grass encounter).
##
## Each turn you answer a coding question:
##   - Right: your codimal attacks. Consecutive right answers build a streak multiplier
##     from 1x (1st hit) up to 2x (10th hit in a row and beyond).
##   - Wrong: no attack, and the streak resets.
## The wild codimal attacks back every turn. Knock it out to catch it (one per species).
## NPC battles (setup_trainer) fight the NPC's whole team in order, with no catching.
## If your active codimal faints, the next one in the party jumps in.
## HP is fully restored after every battle, so current HP is never saved.

signal battle_finished(won: bool)

const ENEMY_DAMAGE_SCALE := 0.5   # wild codimals hit at half their attack so fights are winnable
const MAX_STREAK := 10            # streak at which the multiplier reaches 2x
const LEVEL_SPREAD := 2           # wild level = your strongest party level +/- this
const SPRITE_SIZE := Vector2(96, 96)
const PLAYER_HOME := Vector2(66, 53)   # centred on the left dirt patch of GrassBattleScene
const ENEMY_HOME := Vector2(488, 13)   # centred on the right dirt patch
const BATTLE_BG := preload("res://art/pngSprites/battleScene/GrassBattleScene.png")
const GOOD := Color(0.6, 1.0, 0.6)
const BAD := Color(1.0, 0.55, 0.55)
const HIT_RED := Color(1.0, 0.2, 0.2)
const GOLD := Color(1.0, 0.82, 0.3)
const TRAINER_XP_MULT := 1.5      # hidden XP bonus for NPC battles (never shown to the player)
const NPC_IDS := ["alchemist", "farmer", "mage", "demon"]

# --- NPC ("trainer") battles: set by setup_trainer() before the battle is added to the tree ---
var _trainer_name := ""
var _trainer_id := ""
var _enemy_team: Array = []
var _enemy_index := 0

var _enemy: Dictionary
var _enemy_hp := 0
var _enemy_max := 1
var _fighters: Array = []         # the same Dictionaries as PlayerData.party, so XP sticks
var _hp: Array[int] = []
var _active := 0
var _streak := 0
var _pool: Array = []
var _question: Dictionary
var _busy := false
var _won := false

# --- UI (built in code) ---
var _player_sprite: TextureRect
var _enemy_sprite: TextureRect
var _player_info: Dictionary      # {"name": Label, "bar": ProgressBar, "hp": Label}
var _enemy_info: Dictionary
var _fight_box: VBoxContainer
var _question_label: Label
var _code_panel: PanelContainer
var _code_label: Label
var _choices_box: VBoxContainer
var _choice_buttons: Array[Button] = []
var _message: Label
var _streak_label: Label
var _run_button: Button
var _result_box: VBoxContainer
var _result_label: Label
var _continue_button: Button
var _achievement_label: Label


## Turns this into an NPC battle. Call before adding the battle to the tree.
## `team` is an Array of codimal Dictionaries (see Npc.build_team()), fought in order.
func setup_trainer(npc_name: String, trainer_id: String, team: Array) -> void:
	_trainer_name = npc_name
	_trainer_id = trainer_id
	_enemy_team = team
	_enemy_index = 0


func _is_trainer() -> bool:
	return not _enemy_team.is_empty()


## "The wild Darkmos" / "Alchemist's Darkmos".
func _enemy_title() -> String:
	if _is_trainer():
		return "%s's %s" % [_trainer_name, _enemy["species"]]
	return "The wild %s" % _enemy["species"]


func _ready() -> void:
	layer = 10
	Music.play(self, Music.DEMON if _trainer_id == "demon" else Music.FIGHT)
	_fighters = PlayerData.party.duplicate()
	for c in _fighters:
		_hp.append(CodimalDB.max_hp(c["species"], c["level"]))
	_spawn_enemy()
	_build_ui()
	_show_fighter()
	_refresh_enemy(false)
	_update_streak_label()
	if _is_trainer():
		_set_message("The %s wants to battle! %s sends out %s (Lv %d)!"
			% [_trainer_name, _trainer_name, _enemy["species"], _enemy["level"]])
	else:
		_set_message("A wild %s (Lv %d) appeared!" % [_enemy["species"], _enemy["level"]])
	_next_question()


func _unhandled_input(event: InputEvent) -> void:
	# Number keys 1-4 pick an answer.
	if _busy or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var index: int = event.keycode - KEY_1
	if index >= 0 and index < _choice_buttons.size():
		get_viewport().set_input_as_handled()
		_on_choice_pressed(index)


# ------------------------------------------------------------------ Setup ------------------------------------------------------------

func _spawn_enemy() -> void:
	if _is_trainer():
		_enemy = _enemy_team[_enemy_index]
	else:
		var wild_species: String = CodimalDB.names().pick_random()
		var wild_level := clampi(PlayerData.strongest_level() + randi_range(-LEVEL_SPREAD, LEVEL_SPREAD), 1, CodimalDB.MAX_LEVEL)
		_enemy = PlayerData.new_codimal(wild_species, wild_level)
	var species: String = _enemy["species"]
	var level: int = _enemy["level"]
	_enemy_max = CodimalDB.max_hp(species, level)
	_enemy_hp = _enemy_max
	PlayerData.mark_seen(species)


## Harder wild codimals can ask harder questions.
func _max_difficulty() -> int:
	var level: int = _enemy["level"]
	if level <= 15:
		return 1
	if level <= 35:
		return 2
	return 3


func _refill_pool() -> void:
	var max_diff := _max_difficulty()
	_pool = QuestionBank.QUESTIONS.filter(func(q): return int(q.get("difficulty", 1)) <= max_diff)
	if _pool.is_empty():
		_pool = QuestionBank.TUTORIAL.duplicate()
	_pool.shuffle()


# ------------------------------------------------------------------ Turn flow --------------------------------------------------------

func _next_question() -> void:
	if _pool.is_empty():
		_refill_pool()   # questions don't repeat until the whole pool has been used
	_question = _pool.pop_back()
	_question_label.text = _question["q"]
	var code: String = _question.get("code", "")
	_code_label.text = code
	_code_panel.visible = not code.is_empty()

	for b in _choice_buttons:
		_choices_box.remove_child(b)
		b.queue_free()
	_choice_buttons.clear()
	var choices: Array = _question["choices"]
	for i in choices.size():
		var b := Button.new()
		b.text = "%d.  %s" % [i + 1, choices[i]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_override("font", UIUtil.mono_font())
		b.pressed.connect(_on_choice_pressed.bind(i))
		_choices_box.add_child(b)
		_choice_buttons.append(b)
	_choice_buttons[0].grab_focus()
	_run_button.disabled = false
	_busy = false


func _on_choice_pressed(index: int) -> void:
	if _busy:
		return
	_busy = true
	_run_button.disabled = true
	for b in _choice_buttons:
		b.disabled = true
	var answer: int = _question["answer"]
	_choice_buttons[answer].modulate = GOOD

	if index == answer:
		await _player_attacks()
		if _enemy_hp <= 0:
			if _is_trainer() and _enemy_index < _enemy_team.size() - 1:
				await _send_next_enemy()
				_next_question()
				return
			await _win()
			return
	else:
		_choice_buttons[index].modulate = BAD
		_streak = 0
		_update_streak_label()
		_set_message("Not quite! The answer was \"%s\". %s couldn't attack."
			% [_question["choices"][answer], _fighters[_active]["species"]])
		await _wait(1.4)

	await _enemy_attacks()
	if _hp[_active] <= 0:
		var still_fighting: bool = await _swap_in_next()
		if not still_fighting:
			return
	_next_question()


func _player_attacks() -> void:
	_streak += 1
	_update_streak_label()
	var c: Dictionary = _fighters[_active]
	var mult := _multiplier(_streak)
	var dmg := _roll_damage(CodimalDB.attack(c["species"], c["level"]) * mult)
	var bonus := "" if _streak <= 1 else "  (%.2fx streak!)" % mult
	_set_message("Correct! %s attacks for %d damage.%s" % [c["species"], dmg, bonus])
	await _anim_attack(_player_sprite, PLAYER_HOME, Vector2(1, -1))
	_enemy_hp = maxi(0, _enemy_hp - dmg)
	_refresh_enemy(true)
	await _anim_hit(_enemy_sprite, ENEMY_HOME, Vector2(1, -0.4))
	await _wait(0.5)


func _enemy_attacks() -> void:
	var dmg := _roll_damage(CodimalDB.attack(_enemy["species"], _enemy["level"]) * ENEMY_DAMAGE_SCALE)
	_set_message("%s attacks for %d damage!" % [_enemy_title(), dmg])
	await _anim_attack(_enemy_sprite, ENEMY_HOME, Vector2(-1, 1), 10.0)
	_hp[_active] = maxi(0, _hp[_active] - dmg)
	_refresh_player(true)
	await _anim_hit(_player_sprite, PLAYER_HOME, Vector2(-1, 0.4))
	await _wait(0.4)


## Active codimal fainted: bring in the next one. Returns false if the whole party is down.
func _swap_in_next() -> bool:
	_set_message("%s fainted!" % _fighters[_active]["species"])
	await _anim_faint(_player_sprite)
	var next := -1
	for i in _fighters.size():
		if _hp[i] > 0:
			next = i
			break
	if next == -1:
		_end("All your codimals fainted...\nDon't worry, they've been patched up. Brush up and try again!", false)
		return false
	_active = next
	_show_fighter()
	_set_message("Go, %s!" % _fighters[_active]["species"])
	await _wait(0.8)
	return true


## Gives the active codimal XP for the enemy that just fainted. Returns the text to show.
## NPC battles quietly give TRAINER_XP_MULT times the XP; only the final number is shown.
func _award_xp() -> String:
	var c: Dictionary = _fighters[_active]
	if c["level"] >= CodimalDB.MAX_LEVEL:
		return "%s is already at max level." % c["species"]
	var xp := CodimalDB.xp_reward(_enemy["level"])
	if _is_trainer():
		xp = roundi(xp * TRAINER_XP_MULT)
	var gained := PlayerData.grant_xp(c, xp)
	var text := "%s gained %d XP." % [c["species"], xp]
	if gained > 0:
		text += " %s grew to Lv %d!" % [c["species"], c["level"]]
		_refresh_player(false)
	return text


## NPC battle: the current enemy fainted and the NPC has more codimals left.
func _send_next_enemy() -> void:
	_set_message("%s fainted! %s" % [_enemy_title(), _award_xp()])
	await _anim_faint(_enemy_sprite)
	await _wait(1.2)
	var old_difficulty := _max_difficulty()
	_enemy_index += 1
	_spawn_enemy()
	if _max_difficulty() != old_difficulty:
		_pool.clear()   # new enemy is in a different difficulty band: _next_question() rebuilds the pool
	_enemy_sprite.position = ENEMY_HOME
	_enemy_sprite.modulate = Color.WHITE
	_refresh_enemy(false)
	_set_message("%s sends out %s (Lv %d)!" % [_trainer_name, _enemy["species"], _enemy["level"]])
	await _wait(1.0)


func _win() -> void:
	_set_message("%s fainted!" % _enemy_title())
	await _anim_faint(_enemy_sprite)

	var lines := PackedStringArray()
	var unlocked: Array = []
	if _is_trainer():
		var first_win := PlayerData.mark_npc_defeated(_trainer_id)
		lines.append(("You defeated the %s! " if first_win else "You won the rematch against the %s! ") % _trainer_name
			+ _award_xp())
		if first_win:
			if Achievements.unlock("beat_" + _trainer_id):
				unlocked.append("beat_" + _trainer_id)
			if NPC_IDS.all(func(id): return PlayerData.has_defeated(id)) and Achievements.unlock("beat_all_npcs"):
				unlocked.append("beat_all_npcs")
		_end("\n".join(lines), true, unlocked)
		return

	var species: String = _enemy["species"]
	lines.append("You won! " + _award_xp())
	if PlayerData.owns(species):
		lines.append("You already have a %s, so it ran back into the grass." % species)
	else:
		var where := PlayerData.add_caught(PlayerData.new_codimal(species, _enemy["level"]))
		lines.append("You caught %s! %s" % [species,
			"It joined your party." if where == "party" else "Your party is full, so it was sent to your PC."])
		lines.append("Codex: %d / %d caught" % [PlayerData.caught_count(), CodimalDB.names().size()])
		if PlayerData.caught_count() >= CodimalDB.names().size() and Achievements.unlock("catch_all"):
			unlocked.append("catch_all")
	_end("\n".join(lines), true, unlocked)


func _on_run_pressed() -> void:
	if _busy:
		return
	if _is_trainer():
		_end("You forfeited the battle against the %s. Come back when you're ready!" % _trainer_name, false)
	else:
		_end("You got away safely.", false)


func _end(text: String, won: bool, achievements: Array = []) -> void:
	_busy = true
	_won = won
	_fight_box.visible = false
	_result_label.text = text
	var achievement_lines := PackedStringArray()
	for id in achievements:
		achievement_lines.append("Achievement unlocked: %s!" % Achievements.title(id))
	_achievement_label.text = "\n".join(achievement_lines)
	_achievement_label.visible = not achievements.is_empty()
	_result_box.visible = true
	_continue_button.grab_focus()


func _on_continue_pressed() -> void:
	battle_finished.emit(_won)
	queue_free()


# ------------------------------------------------------------------ Math -------------------------------------------------------------

## 1st hit in a row = 1.0x, scaling evenly up to 2.0x at MAX_STREAK hits in a row.
func _multiplier(streak: int) -> float:
	if streak <= 1:
		return 1.0
	return 1.0 + float(mini(streak, MAX_STREAK) - 1) / float(MAX_STREAK - 1)


func _roll_damage(raw: float) -> int:
	return maxi(1, roundi(raw * randf_range(0.9, 1.1)))


# ------------------------------------------------------------------ "Animations" -----------------------------------------------------
# The sprites are single frames, so attacks are a jump + lunge, and hits are a red flash + knockback.

func _anim_attack(sprite: Control, home: Vector2, toward: Vector2, jump: float = 22.0) -> void:
	var t := create_tween()
	t.tween_property(sprite, "position", home + Vector2(0, -jump), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(sprite, "position", home + toward * 12, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(sprite, "position", home, 0.12)
	await t.finished


func _anim_hit(sprite: Control, home: Vector2, away: Vector2) -> void:
	var t := create_tween()
	t.tween_property(sprite, "modulate", HIT_RED, 0.05)
	t.parallel().tween_property(sprite, "position", home + away * 16, 0.08).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.12)
	t.tween_property(sprite, "position", home, 0.2)
	t.parallel().tween_property(sprite, "modulate", Color.WHITE, 0.25)
	await t.finished


func _anim_faint(sprite: Control) -> void:
	var t := create_tween()
	t.tween_property(sprite, "modulate", Color(1, 1, 1, 0), 0.35)
	t.parallel().tween_property(sprite, "position:y", sprite.position.y + 20, 0.35)
	await t.finished


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# ------------------------------------------------------------------ UI refresh -------------------------------------------------------

func _show_fighter() -> void:
	var c: Dictionary = _fighters[_active]
	_player_sprite.texture = CodimalDB.front_tex(c["species"])
	_player_sprite.position = PLAYER_HOME
	_player_sprite.modulate = Color.WHITE
	_refresh_player(false)


func _refresh_player(animate: bool) -> void:
	var c: Dictionary = _fighters[_active]
	var max_hp := CodimalDB.max_hp(c["species"], c["level"])
	_player_info["name"].text = "%s   Lv %d" % [c["species"], c["level"]]
	_player_info["hp"].text = "HP %d / %d" % [_hp[_active], max_hp]
	UIUtil.set_hp_bar(_player_info["bar"], _hp[_active], max_hp, animate)


func _refresh_enemy(animate: bool) -> void:
	_enemy_sprite.texture = CodimalDB.back_tex(_enemy["species"])
	var tag := "   (owned)" if PlayerData.owns(_enemy["species"]) else "   NEW!"
	if _is_trainer():
		tag = "   (%d/%d)" % [_enemy_index + 1, _enemy_team.size()]
	_enemy_info["name"].text = "%s   Lv %d%s" % [_enemy["species"], _enemy["level"], tag]
	_enemy_info["hp"].text = "HP %d / %d" % [_enemy_hp, _enemy_max]
	UIUtil.set_hp_bar(_enemy_info["bar"], _enemy_hp, _enemy_max, animate)


func _update_streak_label() -> void:
	_streak_label.text = "Streak %d   |   next hit %.2fx" % [_streak, _multiplier(_streak + 1)]


func _set_message(text: String) -> void:
	_message.text = text


# ------------------------------------------------------------------ UI build ---------------------------------------------------------

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UIUtil.small_theme()
	add_child(root)

	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.14, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	# Grass battlefield art (624x188), inset 8px to line up with the bottom panel's margins.
	# Its dirt patches act as the platforms under each codimal.
	var scene_art := TextureRect.new()
	scene_art.texture = BATTLE_BG
	scene_art.stretch_mode = TextureRect.STRETCH_SCALE
	scene_art.anchor_left = 0.0
	scene_art.anchor_right = 1.0
	scene_art.offset_left = 8
	scene_art.offset_right = -8
	scene_art.offset_top = 8
	scene_art.offset_bottom = 8 + BATTLE_BG.get_height()
	scene_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(scene_art)

	_enemy_sprite = UIUtil.sprite_rect(null, SPRITE_SIZE)
	_enemy_sprite.position = ENEMY_HOME
	root.add_child(_enemy_sprite)
	_player_sprite = UIUtil.sprite_rect(null, SPRITE_SIZE)
	_player_sprite.position = PLAYER_HOME
	root.add_child(_player_sprite)

	_enemy_info = _make_info(root, Vector2(250, 14), 200)
	_player_info = _make_info(root, Vector2(210, 100), 200)

	# Bottom panel: question + answers, or the end-of-battle result.
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIUtil.box_style(Color(0.05, 0.05, 0.1, 0.95), Color(0.5, 0.8, 1.0)))
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 8
	panel.offset_right = -8
	panel.offset_top = -196
	panel.offset_bottom = -8
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(panel)

	var stack := VBoxContainer.new()
	panel.add_child(stack)

	_fight_box = VBoxContainer.new()
	_fight_box.add_theme_constant_override("separation", 6)
	_fight_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_fight_box)

	var main := HBoxContainer.new()
	main.add_theme_constant_override("separation", 10)
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fight_box.add_child(main)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	main.add_child(left)

	_question_label = UIUtil.label("", 13)
	_question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_question_label)

	_code_panel = PanelContainer.new()
	_code_panel.add_theme_stylebox_override("panel", UIUtil.box_style(Color(0.03, 0.03, 0.06), Color(0.3, 0.3, 0.4), 6))
	left.add_child(_code_panel)
	_code_label = UIUtil.label("", 11, Color(0.75, 0.95, 0.75))
	_code_label.add_theme_font_override("font", UIUtil.mono_font())
	_code_panel.add_child(_code_label)

	_choices_box = VBoxContainer.new()
	_choices_box.custom_minimum_size = Vector2(250, 0)
	_choices_box.add_theme_constant_override("separation", 4)
	main.add_child(_choices_box)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	_fight_box.add_child(footer)

	_message = UIUtil.label("", 11, Color(0.85, 0.9, 1.0))
	_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_message.clip_text = true
	_message.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	footer.add_child(_message)

	_streak_label = UIUtil.label("", 11, Color(1.0, 0.85, 0.4))
	footer.add_child(_streak_label)

	_run_button = UIUtil.button("Forfeit" if _is_trainer() else "Run", _on_run_pressed)
	_run_button.add_theme_font_size_override("font_size", 11)
	footer.add_child(_run_button)

	_result_box = VBoxContainer.new()
	_result_box.add_theme_constant_override("separation", 10)
	_result_box.visible = false
	stack.add_child(_result_box)

	_result_label = UIUtil.label("", 14)
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_box.add_child(_result_label)

	_achievement_label = UIUtil.label("", 14, GOLD)
	_achievement_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_achievement_label.visible = false
	_result_box.add_child(_achievement_label)

	_continue_button = UIUtil.button("Continue", _on_continue_pressed)
	_continue_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_continue_button.custom_minimum_size = Vector2(110, 0)
	_result_box.add_child(_continue_button)


func _make_info(parent: Control, pos: Vector2, width: float) -> Dictionary:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIUtil.box_style(Color(0.05, 0.05, 0.1, 0.9), Color(0.35, 0.35, 0.5), 6))
	panel.position = pos
	panel.custom_minimum_size = Vector2(width, 0)
	parent.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)

	var name_label := UIUtil.label("", 12)
	var hp_bar := UIUtil.bar(width - 12)
	var hp_label := UIUtil.label("", 10, Color(0.8, 0.8, 0.9))
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(name_label)
	box.add_child(hp_bar)
	box.add_child(hp_label)
	return {"name": name_label, "bar": hp_bar, "hp": hp_label}
