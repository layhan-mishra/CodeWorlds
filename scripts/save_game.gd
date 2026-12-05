class_name SaveGame
extends RefCounted
## One save slot on disk (user://save.json) holding the player's progress:
## party, PC, Codex "seen" list, NPCs beaten and achievements unlocked.
## Saved from the settings menu in world.gd (Save / Save & Quit); loaded from the start menu (Continue).
##
## On Windows, user:// is %APPDATA%\Godot\app_userdata\<project name>\.

const PATH := "user://save.json"
const VERSION := 1


static func has_save() -> bool:
	return FileAccess.file_exists(PATH)


## True if the player has progress in memory (e.g. they went back to the menu without saving).
static func has_progress() -> bool:
	return not (PlayerData.party.is_empty() and PlayerData.pc.is_empty())


static func save() -> bool:
	var data := {
		"version": VERSION,
		"party": PlayerData.party,
		"pc": PlayerData.pc,
		"seen": PlayerData.seen,
		"defeated_npcs": PlayerData.defeated_npcs,
		"achievements": Achievements.unlocked,
	}
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_error("SaveGame: could not write %s (%s)" % [PATH, error_string(FileAccess.get_open_error())])
		return false
	f.store_string(JSON.stringify(data, "\t"))
	return true


## Replaces the in-memory progress with the save file. Returns false if there's no usable save.
static func load_game() -> bool:
	if not has_save():
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (data is Dictionary):
		push_error("SaveGame: %s is not a valid save file" % PATH)
		return false
	reset()
	PlayerData.party = _codimals(data.get("party", []))
	PlayerData.pc = _codimals(data.get("pc", []))
	if PlayerData.party.is_empty() and not PlayerData.pc.is_empty():
		PlayerData.party.append(PlayerData.pc.pop_front())   # battles need at least one party member
	PlayerData.seen = _strings(data.get("seen", []))
	PlayerData.defeated_npcs = _strings(data.get("defeated_npcs", []))
	Achievements.unlocked = _strings(data.get("achievements", []))
	return true


## Clears all progress in memory (New Game). Does not touch the save file.
static func reset() -> void:
	PlayerData.party = []
	PlayerData.pc = []
	PlayerData.seen = []
	PlayerData.defeated_npcs = []
	Achievements.unlocked = []


static func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


# JSON turns ints into floats and can't be trusted to be well-formed, so rebuild each codimal.
static func _codimals(list) -> Array:
	var out: Array = []
	if not (list is Array):
		return out
	var known := CodimalDB.names()
	for c in list:
		if c is Dictionary and known.has(str(c.get("species", ""))):
			out.append({
				"species": str(c["species"]),
				"level": clampi(int(c.get("level", 1)), 1, CodimalDB.MAX_LEVEL),
				"xp": maxi(0, int(c.get("xp", 0))),
			})
	return out


static func _strings(list) -> Array:
	var out: Array = []
	if list is Array:
		for s in list:
			out.append(str(s))
	return out
