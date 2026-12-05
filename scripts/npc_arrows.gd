class_name NpcArrows
extends Control
## Small arrows around the player pointing toward NPCs the player hasn't beaten yet,
## each with the distance in metres (1 tile = 16px = 1m).
## An arrow hides while its NPC is on screen, and goes away for good once that NPC is beaten.
## world.gd adds this to its HUD layer, so it hides whenever the HUD does (menus, battles, tutorial).

# The player's visible body in world pixels, relative to their origin (feet), measured from the
# idle/walk frames of assets/Player.png (sprite offset (0, -5)). Arrows sit GAP screen pixels
# outside this box, so they never overlap the player whichever way they point.
const BODY_CENTER := Vector2(0, -7.5)
const BODY_HALF := Vector2(7, 10.5)
const GAP := 6.0              # screen pixels between the body and the back of an arrow
const ARROW_BACK := 4.0       # arrow shape: tip is 7px ahead of its centre, back is 4px behind
const PX_PER_METRE := 16.0
const ON_SCREEN_MARGIN := 8.0
const OUTLINE := Color(0.05, 0.05, 0.1, 0.9)
const FONT_SIZE := 9

var player: Node2D


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(player):
		return
	var screen := Rect2(Vector2.ZERO, get_viewport_rect().size).grow(-ON_SCREEN_MARGIN)
	var xform := player.get_global_transform_with_canvas()   # includes the camera zoom
	var zoom := xform.get_scale()
	var origin := xform * BODY_CENTER
	var half := BODY_HALF * zoom
	var font := ThemeDB.fallback_font

	for npc in get_tree().get_nodes_in_group("trainer_npcs"):
		if PlayerData.has_defeated(npc.trainer_id):
			continue
		if screen.has_point(npc.get_global_transform_with_canvas().origin):
			continue
		var offset: Vector2 = npc.global_position - player.global_position
		if offset.length() < 1.0:
			continue
		var dir := offset.normalized()
		var side := dir.orthogonal()
		# Distance from the body centre to the edge of its box along `dir`, then clear it.
		var to_edge := minf(half.x / absf(dir.x) if absf(dir.x) > 0.001 else INF,
			half.y / absf(dir.y) if absf(dir.y) > 0.001 else INF)
		var center := origin + dir * (to_edge + GAP + ARROW_BACK)
		var points := PackedVector2Array([center + dir * 7, center - dir * 4 + side * 5, center - dir * 4 - side * 5])
		draw_colored_polygon(points, npc.name_color)
		draw_polyline(points + PackedVector2Array([points[0]]), OUTLINE, 1.0)

		var text := "%dm" % roundi(offset.length() / PX_PER_METRE)
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
		var label_center := center + dir * 16
		var pos := label_center + Vector2(-text_size.x / 2, text_size.y / 4)
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 3, OUTLINE)
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, npc.name_color)
