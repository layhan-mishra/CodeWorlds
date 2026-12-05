class_name CodimalMenu
extends CanvasLayer
## Codimal menu with three tabs:
##   Party - your (up to) 3 battling codimals. Reorder the lead or send one to the PC.
##   PC    - every other codimal you've caught. Add to the party or swap with a party member.
##   Codex - progress toward catching all species (caught / seen / unknown).
##   Achievements - every achievement; unlocked ones are highlighted in gold.
## world.gd opens it (Tab key or the HUD button). Tab/Esc/Close closes it; keys 1-4 jump between tabs.

signal closed

const CARD_SPRITE := Vector2(64, 64)
const GOLD := Color(1.0, 0.82, 0.3)

var _tabs: TabContainer
var _party_tab: VBoxContainer
var _pc_tab: HBoxContainer
var _codex_tab: VBoxContainer
var _achievements_tab: VBoxContainer
var _pc_selected := 0
var _closing := false


func _ready() -> void:
	layer = 8   # above the HUD/tutorial, below battles (10)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UIUtil.small_theme()
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIUtil.box_style(Color(0.08, 0.08, 0.14, 0.98), Color(0.5, 0.8, 1.0), 10))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 16
	panel.offset_top = 12
	panel.offset_right = -16
	panel.offset_bottom = -12
	root.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(UIUtil.label("Codimals", 15, Color(0.5, 0.8, 1.0)))
	var hint := UIUtil.label("   1 Party  ·  2 PC  ·  3 Codex  ·  4 Achievements  ·  Tab / Esc to close", 10, Color(0.6, 0.6, 0.7))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(hint)
	var close_button := UIUtil.button("Close", close)
	close_button.focus_mode = Control.FOCUS_NONE
	header.add_child(close_button)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_tabs)

	_party_tab = VBoxContainer.new()
	_party_tab.name = "Party"
	_tabs.add_child(_party_tab)
	_pc_tab = HBoxContainer.new()
	_pc_tab.name = "PC"
	_tabs.add_child(_pc_tab)
	_codex_tab = VBoxContainer.new()
	_codex_tab.name = "Codex"
	_tabs.add_child(_codex_tab)
	_achievements_tab = VBoxContainer.new()
	_achievements_tab.name = "Achievements"
	_tabs.add_child(_achievements_tab)

	refresh()
	_tabs.get_tab_bar().grab_focus()   # arrow keys switch tabs right away


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			close()
		KEY_1, KEY_2, KEY_3, KEY_4:
			get_viewport().set_input_as_handled()
			_tabs.current_tab = event.keycode - KEY_1


func close() -> void:
	if _closing:
		return
	_closing = true
	closed.emit()
	queue_free()


func refresh() -> void:
	_build_party()
	_build_pc()
	_build_codex()
	_build_achievements()


func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _changed() -> void:
	refresh()


# ------------------------------------------------------------------ Party ------------------------------------------------------------

func _build_party() -> void:
	_clear(_party_tab)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_party_tab.add_child(row)

	var party := PlayerData.party
	for i in PlayerData.PARTY_MAX:
		if i >= party.size():
			row.add_child(_empty_card())
			continue
		var lead_button := UIUtil.button("Lead" if i == 0 else "Make Lead", _on_make_lead.bind(i), i == 0)
		var pc_button := UIUtil.button("Send to PC", _on_send_to_pc.bind(i), party.size() <= 1)
		if party.size() <= 1:
			pc_button.tooltip_text = "You need at least one codimal in your party."
		row.add_child(_card(party[i], [lead_button, pc_button], i == 0))

	_party_tab.add_child(UIUtil.label(
		"Your Lead fights first. If it faints, the next one jumps in. Extra catches go to the PC.",
		10, Color(0.6, 0.6, 0.7)))


func _on_make_lead(i: int) -> void:
	PlayerData.set_lead(i)
	_changed()


func _on_send_to_pc(i: int) -> void:
	if PlayerData.move_to_pc(i):
		_pc_selected = PlayerData.pc.size() - 1
		_changed()


# ------------------------------------------------------------------ PC ---------------------------------------------------------------

func _build_pc() -> void:
	_clear(_pc_tab)
	var pc := PlayerData.pc
	if pc.is_empty():
		var empty := UIUtil.label(
			"Your PC is empty.\n\nWhen your party already has 3 codimals,\nnew catches are stored here.", 12, Color(0.7, 0.7, 0.8))
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_pc_tab.add_child(empty)
		return
	_pc_selected = clampi(_pc_selected, 0, pc.size() - 1)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pc_tab.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(grid)
	for i in pc.size():
		var c: Dictionary = pc[i]
		var b := Button.new()
		b.text = "%s\nLv %d" % [c["species"], c["level"]]
		b.icon = CodimalDB.front_tex(c["species"])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(80, 78)
		b.add_theme_font_size_override("font_size", 10)
		if i == _pc_selected:
			b.modulate = Color(1.0, 0.9, 0.5)
		b.pressed.connect(_on_pc_selected.bind(i))
		grid.add_child(b)

	var buttons: Array = []
	if PlayerData.party.size() < PlayerData.PARTY_MAX:
		buttons.append(UIUtil.button("Add to Party", _on_add_to_party.bind(_pc_selected)))
	else:
		for j in PlayerData.party.size():
			buttons.append(UIUtil.button("Swap with %s" % PlayerData.party[j]["species"], _on_swap.bind(j, _pc_selected)))
	var card := _card(pc[_pc_selected], buttons, false)
	card.size_flags_horizontal = Control.SIZE_SHRINK_END
	card.custom_minimum_size = Vector2(180, 0)
	_pc_tab.add_child(card)


func _on_pc_selected(i: int) -> void:
	_pc_selected = i
	_build_pc()


func _on_add_to_party(i: int) -> void:
	if PlayerData.move_to_party(i):
		_changed()


func _on_swap(party_i: int, pc_i: int) -> void:
	PlayerData.swap(party_i, pc_i)
	_changed()


# ------------------------------------------------------------------ Codex ------------------------------------------------------------

func _build_codex() -> void:
	_clear(_codex_tab)
	var names := CodimalDB.names()
	var caught := 0
	for n in names:
		if PlayerData.owns(n):
			caught += 1
	_codex_tab.add_child(UIUtil.label("Caught %d / %d      Seen %d / %d"
		% [caught, names.size(), PlayerData.seen.size(), names.size()], 13, Color(1.0, 0.85, 0.4)))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_codex_tab.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)

	for i in names.size():
		var n: String = names[i]
		var is_caught := PlayerData.owns(n)
		var is_seen := PlayerData.seen.has(n)
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var border := Color(1.0, 0.85, 0.4) if is_caught else Color(0.3, 0.3, 0.4)
		cell.add_theme_stylebox_override("panel", UIUtil.box_style(Color(0.05, 0.05, 0.1), border, 4))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		cell.add_child(v)

		var sprite := UIUtil.sprite_rect(CodimalDB.front_tex(n), Vector2(40, 40))
		sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if not is_caught:
			sprite.modulate = Color(0, 0, 0, 1) if is_seen else Color(0, 0, 0, 0.35)   # silhouette
		v.add_child(sprite)

		var title := UIUtil.label("#%02d %s" % [i + 1, n if is_seen or is_caught else "???"], 10)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(title)
		var sub := "Base HP %d · ATK %d" % [CodimalDB.base_hp(n), CodimalDB.base_atk(n)] if is_caught \
			else ("Seen" if is_seen else "Unknown")
		var sub_label := UIUtil.label(sub, 9, Color(0.7, 0.7, 0.8))
		sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sub_label)
		grid.add_child(cell)


# ------------------------------------------------------------------ Cards ------------------------------------------------------------

func _card(c: Dictionary, buttons: Array, is_lead: bool) -> PanelContainer:
	var species: String = c["species"]
	var level: int = c["level"]
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border := Color(1.0, 0.85, 0.4) if is_lead else Color(0.35, 0.35, 0.5)
	panel.add_theme_stylebox_override("panel", UIUtil.box_style(Color(0.05, 0.05, 0.1), border, 8))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	panel.add_child(v)

	var sprite := UIUtil.sprite_rect(CodimalDB.front_tex(species), CARD_SPRITE)
	sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(sprite)
	var title := UIUtil.label(species + ("  (Lead)" if is_lead else ""), 13)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var stats := UIUtil.label("Lv %d     HP %d     ATK %d"
		% [level, CodimalDB.max_hp(species, level), CodimalDB.attack(species, level)], 11)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(stats)

	var xp_bar := UIUtil.bar(0, UIUtil.XP_BLUE, 6)
	xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var xp_text: String
	if level >= CodimalDB.MAX_LEVEL:
		xp_bar.max_value = 1
		xp_bar.value = 1
		xp_text = "MAX LEVEL"
	else:
		xp_bar.max_value = CodimalDB.xp_to_next(level)
		xp_bar.value = c["xp"]
		xp_text = "XP %d / %d" % [c["xp"], CodimalDB.xp_to_next(level)]
	v.add_child(xp_bar)
	var xp_label := UIUtil.label(xp_text, 9, Color(0.7, 0.7, 0.8))
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(xp_label)

	for b in buttons:
		(b as Button).add_theme_font_size_override("font_size", 11)
		v.add_child(b)
	return panel


func _empty_card() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UIUtil.box_style(Color(0.05, 0.05, 0.1, 0.5), Color(0.25, 0.25, 0.3), 8))
	var l := UIUtil.label("Empty slot\n\nCatch codimals in\nthe tall grass, or add\none from the PC.", 11, Color(0.5, 0.5, 0.6))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(l)
	return panel


# ------------------------------------------------------------------ Achievements -----------------------------------------------------

func _build_achievements() -> void:
	_clear(_achievements_tab)
	var total := Achievements.LIST.size()
	var done := 0
	for a in Achievements.LIST:
		if Achievements.is_unlocked(a["id"]):
			done += 1
	_achievements_tab.add_child(UIUtil.label("Unlocked %d / %d" % [done, total], 13, GOLD))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_achievements_tab.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)

	for a in Achievements.LIST:
		var is_done := Achievements.is_unlocked(a["id"])
		var row := PanelContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_stylebox_override("panel", UIUtil.box_style(Color(0.05, 0.05, 0.1),
			GOLD if is_done else Color(0.3, 0.3, 0.4), 6))
		list.add_child(row)
		var h := HBoxContainer.new()
		row.add_child(h)
		var title := UIUtil.label(a["title"], 12, GOLD if is_done else Color(0.65, 0.65, 0.75))
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(title)
		h.add_child(UIUtil.label(a["desc"], 10, Color(0.95, 0.88, 0.65) if is_done else Color(0.5, 0.5, 0.6)))
		h.add_child(UIUtil.label("   Unlocked" if is_done else "   Locked", 10, GOLD if is_done else Color(0.45, 0.45, 0.55)))
