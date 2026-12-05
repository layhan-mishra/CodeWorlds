class_name Achievements
extends RefCounted
## Achievement list + which ones the player has unlocked.
## Held in memory only (like PlayerData): every launch starts fresh.
##
## battle.gd unlocks them; the Achievements tab in codimal_menu.gd lists them.

const LIST := [
	{"id": "beat_alchemist", "title": "Master of Potions", "desc": "Defeat the Alchemist."},
	{"id": "beat_farmer", "title": "Harvest Champion", "desc": "Defeat the Farmer."},
	{"id": "beat_mage", "title": "Spellbreaker", "desc": "Defeat the Mage."},
	{"id": "beat_demon", "title": "Demon Slayer", "desc": "Defeat the Demon."},
	{"id": "beat_all_npcs", "title": "Undefeated", "desc": "Defeat all four NPCs."},
	{"id": "catch_all", "title": "Codex Complete", "desc": "Catch every codimal."},
]

static var unlocked: Array = []


## Unlocks `id`. Returns true only the first time.
static func unlock(id: String) -> bool:
	if unlocked.has(id):
		return false
	unlocked.append(id)
	return true


static func is_unlocked(id: String) -> bool:
	return unlocked.has(id)


static func title(id: String) -> String:
	for a in LIST:
		if a["id"] == id:
			return a["title"]
	return id
