class_name Music
extends RefCounted
## Background music. Call Music.play(self, Music.ROAM) from any node.
##
## Two players live on the scene tree's root (so they survive change_scene_to_file) and
## crossfade: the old track fades out while the new one fades in. Every track loops.
## Asking for the track that's already playing does nothing, so it never restarts.
##
## Who plays what:
##   startup_menu.gd -> MENU     world.gd -> ROAM (also after each battle)
##   battle.gd       -> FIGHT, or DEMON for the Demon NPC battle

const MENU := preload("res://gameMusic/menuMusic.ogg")
const ROAM := preload("res://gameMusic/roamMusic.ogg")
const FIGHT := preload("res://gameMusic/regularFight.ogg")
const DEMON := preload("res://gameMusic/demonFight.ogg")

const VOLUME_DB := 0.0        # music volume at full fade-in (lower it, e.g. -6, if music drowns out the game)
const SILENT_DB := -40.0
const FADE_OUT := 0.8         # seconds
const FADE_IN := 1.0

static var _players: Array[AudioStreamPlayer] = []
static var _current: AudioStreamPlayer = null
static var _tween: Tween = null


static func play(from: Node, stream: AudioStream) -> void:
	var tree := from.get_tree()
	if tree == null:
		return
	_ensure_players(tree)
	if _current != null and _current.stream == stream and _current.playing:
		if _tween == null or not _tween.is_running():
			return
	if stream is AudioStreamOggVorbis:
		stream.loop = true

	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = tree.create_tween().set_parallel(true)
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	var next: AudioStreamPlayer = _current
	if _current == null or _current.stream != stream:
		next = _players[1] if _current == _players[0] else _players[0]
		next.stream = stream
		next.volume_db = SILENT_DB
		if next.is_inside_tree():
			next.play()
		else:
			next.play.call_deferred()   # runs right after the deferred add_child below
	_tween.tween_property(next, "volume_db", VOLUME_DB, FADE_IN)

	for p in _players:
		if p != next and p.playing:
			_tween.tween_property(p, "volume_db", SILENT_DB, FADE_OUT)
			_tween.chain().tween_callback(p.stop)
			_tween.set_parallel(true)
	_current = next


static func _release() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	_current = null
	_players.clear()


static func _ensure_players(tree: SceneTree) -> void:
	if _players.size() == 2 and is_instance_valid(_players[0]) and is_instance_valid(_players[1]):
		return
	_players.clear()
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.name = "Music%d" % i
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		p.volume_db = SILENT_DB
		p.tree_exiting.connect(_release)   # game closing: drop our references so nothing leaks
		# Deferred: play() is usually called from a _ready(), while the root is still adding children.
		tree.root.add_child.call_deferred(p)
		_players.append(p)
