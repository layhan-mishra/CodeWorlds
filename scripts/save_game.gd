class_name SaveGame
extends RefCounted
## One save slot on disk (user://save.json) holding the player's progress:
## party, PC, Codex "seen" list, NPCs beaten and achievements unlocked.
## Saved from the settings menu in world.gd (Save / Save & Quit); loaded from the start menu (Continue).
## Saving writes a temp file first and only replaces save.json once that's fully written, so a failed
## save keeps the previous one. Loading checks every value, so a damaged save can't crash the game.
##
## On Windows, user:// is %APPDATA%\Godot\app_userdata\<project name>\.

const PATH := "user://save.json"
const TMP_PATH := "user://save.json.tmp"   # written first, then swapped in, so a failed save never wipes the old one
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
	var text := JSON.stringify(data, "\t")

	# 1. Write the new save to a temporary file. The real save.json isn't touched yet.
	var f := FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if f == null:
		push_error("SaveGame: could not open %s (%s)" % [TMP_PATH, error_string(FileAccess.get_open_error())])
		return false
	var wrote := f.store_string(text)
	var err := f.get_error()
	f.close()
	if not wrote or err != OK:
		push_error("SaveGame: writing %s failed (%s)" % [TMP_PATH, error_string(err)])
		_remove(TMP_PATH)
		return false

	# 2. Read it back to make sure the whole thing landed on disk.
	if FileAccess.get_file_as_string(TMP_PATH) != text:
		push_error("SaveGame: %s didn't read back correctly" % TMP_PATH)
		_remove(TMP_PATH)
		return false

	# 3. Swap it in for the old save.
	var rename_err := DirAccess.rename_absolute(ProjectSettings.globalize_path(TMP_PATH), ProjectSettings.globalize_path(PATH))
	if rename_err != OK:
		push_error("SaveGame: could not replace %s (%s)" % [PATH, error_string(rename_err)])
		_remove(TMP_PATH)
		return false
	return true


## Replaces the in-memory progress with the save file. Returns false if there's no usable save,
## in which case the progress in memory is left as it was.
static func load_game() -> bool:
	if not has_save():
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (data is Dictionary):
		push_error("SaveGame: %s is not a valid save file" % PATH)
		return false

	# Build everything first; only replace the in-memory progress once it's all been read.
	var party := _codimals(data.get("party", []))
	var pc := _codimals(data.get("pc", []))
	_enforce_rules(party, pc)

	reset()
	PlayerData.party = party
	PlayerData.pc = pc
	PlayerData.seen = _strings(data.get("seen", []))
	PlayerData.defeated_npcs = _strings(data.get("defeated_npcs", []))
	Achievements.unlocked = _strings(data.get("achievements", []))
	return true


## Applies the same rules the game enforces while playing (see PlayerData), in place:
## one codimal per species (party first, then PC), at most PARTY_MAX in the party,
## and at least one in the party if any are owned.
static func _enforce_rules(party: Array, pc: Array) -> void:
	var owned := {}
	for list in [party, pc]:
		var i := 0
		while i < list.size():
			var species: String = list[i]["species"]
			if owned.has(species):
				list.remove_at(i)
			else:
				owned[species] = true
				i += 1
	while party.size() > PlayerData.PARTY_MAX:
		pc.push_front(party.pop_back())
	if party.is_empty() and not pc.is_empty():
		party.append(pc.pop_front())   # battles need at least one party member


## Clears all progress in memory (New Game). Does not touch the save file.
static func reset() -> void:
	PlayerData.party = []
	PlayerData.pc = []
	PlayerData.seen = []
	PlayerData.defeated_npcs = []
	Achievements.unlocked = []


static func delete_save() -> void:
	_remove(PATH)
	_remove(TMP_PATH)


static func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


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
				"level": clampi(_to_int(c.get("level"), 1), 1, CodimalDB.MAX_LEVEL),
				"xp": maxi(0, _to_int(c.get("xp"), 0)),
			})
	return out


## int() errors on null, arrays and dictionaries, so only convert values that are actually numbers.
static func _to_int(value, fallback: int) -> int:
	match typeof(value):
		TYPE_INT, TYPE_FLOAT, TYPE_BOOL:
			return int(value)
		TYPE_STRING:
			return int(value.to_float()) if value.is_valid_float() else fallback
	return fallback


static func _strings(list) -> Array:
	var out: Array = []
	if list is Array:
		for s in list:
			out.append(str(s))
	return out
