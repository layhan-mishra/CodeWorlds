class_name StarterSelect
extends CanvasLayer
## First-time starter picker. Shown by world.gd when the party is empty.

signal chosen(species: String)

const STARTERS: Array[String] = ["Frillpo", "Gronthm", "Lazaba"]
const STARTER_LEVEL := 5


func _ready() -> void:
	layer = 9
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UIUtil.small_theme()
	add_child(root)

	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.14, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)

	var title := UIUtil.label("Choose your first codimal!", 18, Color(0.5, 0.8, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := UIUtil.label("It will battle by your side. Catch more in the tall grass!", 12, Color(0.75, 0.75, 0.85))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)

	var first_button: Button
	for species in STARTERS:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(150, 0)
		card.add_theme_stylebox_override("panel", UIUtil.box_style(Color(0.05, 0.05, 0.1), Color(0.35, 0.35, 0.5), 10))
		row.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)
		var sprite := UIUtil.sprite_rect(CodimalDB.front_tex(species), Vector2(96, 96))
		sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(sprite)
		var name_label := UIUtil.label(species, 14)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(name_label)
		var stats := UIUtil.label("Base HP %d  ·  ATK %d" % [CodimalDB.base_hp(species), CodimalDB.base_atk(species)],
			10, Color(0.7, 0.7, 0.8))
		stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(stats)
		var b := UIUtil.button("Choose", _on_choose.bind(species))
		v.add_child(b)
		if first_button == null:
			first_button = b
	first_button.grab_focus()


func _on_choose(species: String) -> void:
	PlayerData.add_caught(PlayerData.new_codimal(species, STARTER_LEVEL))
	chosen.emit(species)
	queue_free()
