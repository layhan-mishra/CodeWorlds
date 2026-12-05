class_name PlayerData
extends RefCounted
## The player's codimal collection: party (max 3), PC storage and Codex "seen" list.
## Saved to and loaded from disk by SaveGame (save_game.gd). If you add a new static var here,
## add it to SaveGame.save() / load_game() / reset() too, or it won't survive a restart.
##
## A codimal is a plain Dictionary: {"species": String, "level": int, "xp": int}.
## Rule: the player owns at most ONE codimal per species (party + PC combined).
## HP is fully restored after every battle.

const PARTY_MAX := 3

static var party: Array = []
static var pc: Array = []
static var seen: Array = []
static var defeated_npcs: Array = []   # trainer_ids of NPCs beaten at least once


## Records a win against an NPC. Returns true if it's the first win.
static func mark_npc_defeated(id: String) -> bool:
	if defeated_npcs.has(id):
		return false
	defeated_npcs.append(id)
	return true


static func has_defeated(id: String) -> bool:
	return defeated_npcs.has(id)


static func new_codimal(species: String, level: int) -> Dictionary:
	return {"species": species, "level": level, "xp": 0}


static func owns(species: String) -> bool:
	for c in party + pc:
		if c["species"] == species:
			return true
	return false


static func caught_count() -> int:
	return party.size() + pc.size()


static func mark_seen(species: String) -> void:
	if not seen.has(species):
		seen.append(species)


## Adds a newly caught codimal. Returns "party", "pc", or "" if that species is already owned.
static func add_caught(c: Dictionary) -> String:
	if owns(c["species"]):
		return ""
	mark_seen(c["species"])
	if party.size() < PARTY_MAX:
		party.append(c)
		return "party"
	pc.append(c)
	return "pc"


## Moves party[i] to the PC. Refused if it would leave the party empty.
static func move_to_pc(i: int) -> bool:
	if party.size() <= 1 or i < 0 or i >= party.size():
		return false
	pc.append(party.pop_at(i))
	return true


## Moves pc[i] into the party. Refused if the party is full.
static func move_to_party(i: int) -> bool:
	if party.size() >= PARTY_MAX or i < 0 or i >= pc.size():
		return false
	party.append(pc.pop_at(i))
	return true


static func swap(party_i: int, pc_i: int) -> void:
	if party_i < 0 or party_i >= party.size() or pc_i < 0 or pc_i >= pc.size():
		return
	var tmp: Dictionary = party[party_i]
	party[party_i] = pc[pc_i]
	pc[pc_i] = tmp


## Moves party[i] to the front. The lead fights first in battle.
static func set_lead(i: int) -> void:
	if i <= 0 or i >= party.size():
		return
	party.insert(0, party.pop_at(i))


## Adds XP to codimal `c` (mutates it). Returns how many levels it gained.
static func grant_xp(c: Dictionary, amount: int) -> int:
	var gained := 0
	if c["level"] >= CodimalDB.MAX_LEVEL:
		c["xp"] = 0
		return 0
	c["xp"] += amount
	while c["level"] < CodimalDB.MAX_LEVEL and c["xp"] >= CodimalDB.xp_to_next(c["level"]):
		c["xp"] -= CodimalDB.xp_to_next(c["level"])
		c["level"] += 1
		gained += 1
	if c["level"] >= CodimalDB.MAX_LEVEL:
		c["xp"] = 0
	return gained


## Highest level in the party (wild codimals spawn around this level).
static func strongest_level() -> int:
	var best := 1
	for c in party:
		best = maxi(best, c["level"])
	return best
