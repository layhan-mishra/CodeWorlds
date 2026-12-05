extends Node2D

const BATTLE_SCENE := preload("res://scenes/battle.tscn")

@onready var player: CharacterBody2D = $Player

var _overlay: Node = null      # the battle, codimal menu or starter picker on screen (one at a time)
var _in_tutorial := false
var _hud: CanvasLayer

func _ready() -> void:
	Music.play(self, Music.ROAM)
	player.encountered.connect(_on_player_encountered)
	_build_hud()
	for npc in get_tree().get_nodes_in_group("trainer_npcs"):
		npc.battle_requested.connect(_on_npc_battle_requested)
	var arrows := NpcArrows.new()
	arrows.player = player
	_hud.add_child(arrows)
	var parent := get_parent()
	if parent != null and parent.has_signal("tutorial_finished"):
		# Running inside tutorial.tscn: wait until the tutorial ends before the starter picker / menu.
		_in_tutorial = true
		_hud.visible = false
		parent.connect("tutorial_finished", ensure_starter, CONNECT_ONE_SHOT)
	else:
		ensure_starter.call_deferred()

## Shows the starter picker if the player has no codimals yet.
func ensure_starter() -> void:
	_in_tutorial = false
	_hud.visible = true
	if not PlayerData.party.is_empty():
		return
	var picker := StarterSelect.new()
	picker.chosen.connect(func(_species: String) -> void: _close_overlay())
	_open_overlay(picker)

func _input(event: InputEvent) -> void:
	if _in_tutorial or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_TAB:
		if _overlay == null:
			get_viewport().set_input_as_handled()
			_open_menu()
		elif _overlay is CodimalMenu:
			get_viewport().set_input_as_handled()
			_overlay.close()
	elif event.keycode == KEY_ESCAPE and _overlay != null and _overlay.name == "SoundSettingsOverlay":
		get_viewport().set_input_as_handled()
		_close_sound_settings()

func _open_menu() -> void:
	if _overlay != null or _in_tutorial or PlayerData.party.is_empty():
		return
	var menu := CodimalMenu.new()
	menu.closed.connect(_close_overlay)
	_open_overlay(menu)

func _open_overlay(node: Node) -> void:
	_overlay = node
	player.can_move = false
	_hud.visible = false
	add_child(node)

func _close_overlay() -> void:
	_overlay = null
	player.can_move = true
	_hud.visible = true

func _on_player_encountered() -> void:
	if _overlay != null or PlayerData.party.is_empty():
		return
	var battle := BATTLE_SCENE.instantiate()
	battle.battle_finished.connect(_on_battle_finished)
	_open_overlay(battle)

func _on_npc_battle_requested(npc: Node) -> void:
	if _overlay != null or PlayerData.party.is_empty():
		return
	var battle := BATTLE_SCENE.instantiate()
	battle.setup_trainer(npc.npc_name, npc.trainer_id, npc.build_team())
	var had_beaten_all := Achievements.is_unlocked("beat_all_npcs")
	battle.battle_finished.connect(func(won: bool) -> void:
		_on_battle_finished(won)
		# This battle was the one that beat the last of the 4 NPCs: show the "You won!" screen once.
		if not had_beaten_all and Achievements.is_unlocked("beat_all_npcs"):
			_show_victory()
	)
	_open_overlay(battle)

func _on_battle_finished(_won: bool) -> void:
	_close_overlay()
	Music.play(self, Music.ROAM)

## "You won!" screen, shown once when the player first beats all 4 NPCs. Continue goes back to the world.
func _show_victory() -> void:
	var layer := CanvasLayer.new()
	layer.name = "VictoryOverlay"
	layer.layer = 10

	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.7)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.theme = UIUtil.small_theme()
	layer.add_child(center)

	var gold := Color(1.0, 0.82, 0.3)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(320, 0)
	panel.add_theme_stylebox_override("panel", UIUtil.box_style(Color(0.08, 0.08, 0.14, 0.98), gold, 18.0))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := UIUtil.label("You won!", 28, gold)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var sub := UIUtil.label("You defeated the Alchemist, Farmer, Mage and Demon.", 12, Color(0.95, 0.88, 0.65))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(sub)

	var body := UIUtil.label("You can continue to play to explore the world or complete your codimal collection.", 13)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(body)

	var continue_btn := UIUtil.button("Continue", func() -> void:
		layer.queue_free()
		_close_overlay()
	)
	continue_btn.custom_minimum_size = Vector2(120, 0)
	continue_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(continue_btn)

	_open_overlay(layer)
	continue_btn.grab_focus()

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 4
	add_child(_hud)

	var box := HBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_END
	box.add_theme_constant_override("separation", 6)
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	box.offset_left = -200
	box.offset_top = 8
	box.offset_right = -8
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hud.add_child(box)

	var b := Button.new()
	b.text = "Codimals [Tab]"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 11)
	b.pressed.connect(_open_menu)
	box.add_child(b)

	var settings_btn := Button.new()
	var img := Image.load_from_file("res://assets/settings_icon.svg")
	if img != null:
		settings_btn.icon = ImageTexture.create_from_image(img)
	else:
		settings_btn.text = "⚙"
	settings_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_btn.expand_icon = true
	settings_btn.custom_minimum_size = Vector2(24, 24)
	settings_btn.tooltip_text = "Sound Settings"
	settings_btn.focus_mode = Control.FOCUS_NONE
	settings_btn.pressed.connect(_open_settings)
	box.add_child(settings_btn)

func _open_settings() -> void:
	if _overlay != null or _in_tutorial:
		return
	var layer := CanvasLayer.new()
	layer.name = "SoundSettingsOverlay"
	layer.layer = 10

	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.55)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.theme = UIUtil.small_theme()
	layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(240, 0)
	panel.add_theme_stylebox_override("panel", UIUtil.box_style(Color(0.11, 0.13, 0.18), Color(0.38, 0.45, 0.6), 14.0))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title := UIUtil.label("Sound Settings", 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var current_vol: float = 0.0 if AudioServer.is_bus_mute(0) else db_to_linear(AudioServer.get_bus_volume_db(0))
	var vol_row := HBoxContainer.new()
	vbox.add_child(vol_row)
	var vol_name := UIUtil.label("Master Volume", 12)
	vol_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_row.add_child(vol_name)
	var vol_label := UIUtil.label("%d%%" % int(round(current_vol * 100)), 12)
	vol_row.add_child(vol_label)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = current_vol
	slider.value_changed.connect(func(val: float) -> void:
		AudioServer.set_bus_mute(0, val <= 0.001)
		if val > 0.001:
			AudioServer.set_bus_volume_db(0, linear_to_db(val))
		vol_label.text = "%d%%" % int(round(val * 100))
	)
	vbox.add_child(slider)

	var save_status := UIUtil.label("", 11, Color(0.6, 1.0, 0.6))
	save_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	save_status.visible = false

	var save_btn := UIUtil.button("Save", func() -> void:
		var ok := SaveGame.save()
		save_status.text = "Game saved!" if ok else "Couldn't save the game."
		save_status.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6) if ok else Color(1.0, 0.55, 0.55))
		save_status.visible = true
	)
	vbox.add_child(save_btn)
	vbox.add_child(save_status)   # right under Save, so "Game saved!" appears next to the button pressed

	var save_quit_btn := UIUtil.button("Save & Quit", func() -> void:
		if SaveGame.save():
			get_tree().quit()
		else:
			save_status.text = "Couldn't save the game, so it didn't quit."
			save_status.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55))
			save_status.visible = true
	)
	vbox.add_child(save_quit_btn)

	var menu_btn := UIUtil.button("Return to Menu", func() -> void:
		get_tree().change_scene_to_file("res://scenes/startup_menu.tscn")
	)
	vbox.add_child(menu_btn)

	var quit_btn := UIUtil.button("Quit Game", func() -> void:
		get_tree().quit()
	)
	vbox.add_child(quit_btn)

	var close_btn := UIUtil.button("Close", _close_sound_settings)
	vbox.add_child(close_btn)

	_open_overlay(layer)

func _close_sound_settings() -> void:
	if _overlay != null and _overlay.name == "SoundSettingsOverlay":
		_overlay.queue_free()
		_close_overlay()
