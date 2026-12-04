extends Node2D

const BATTLE_SCENE := preload("res://scenes/battle.tscn")

@onready var player: CharacterBody2D = $Player

var _overlay: Node = null      # the battle, codimal menu or starter picker on screen (one at a time)
var _in_tutorial := false
var _hud: CanvasLayer

func _ready() -> void:
	player.encountered.connect(_on_player_encountered)
	_build_hud()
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

func _on_battle_finished(_won: bool) -> void:
	_close_overlay()

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 4
	add_child(_hud)
	var b := Button.new()
	b.text = "Codimals [Tab]"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 11)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = -110
	b.offset_top = 8
	b.offset_right = -8
	b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	b.pressed.connect(_open_menu)
	_hud.add_child(b)
