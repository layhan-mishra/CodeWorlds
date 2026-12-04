class_name CodimalDB
extends RefCounted
## Species data and stat formulas for codimals.
##
## Base stats (HP and Attack, each out of 20) come from res://CodimalBST.csv.
## Sprites live in res://art/pngSprites/frontFacing/<Name>.png and backFacing/<Name>.png.

const CSV_PATH := "res://CodimalBST.csv"
const SPRITE_PATH := "res://art/pngSprites/%s/%s.png"
const MAX_LEVEL := 50

# --- Tuning knobs -------------------------------------------------------------------------
# HP grows faster per level than Attack, so late-game fights take more hits to win.
# Base 10 codimal: Lv5 = 40 HP / 12 ATK, Lv50 = 310 HP / 57 ATK.
const HP_FLAT := 10.0
const HP_PER_LEVEL := 0.6
const ATK_FLAT := 3.0
const ATK_BASE_MULT := 0.4
const ATK_PER_LEVEL := 0.1

static var _species: Dictionary = {}     # name -> {"hp": int, "atk": int}
static var _names: Array[String] = []    # CSV order (used for Codex numbering)


static func _ensure_loaded() -> void:
	if not _names.is_empty():
		return
	var f := FileAccess.open(CSV_PATH, FileAccess.READ)
	if f == null:
		push_error("CodimalDB: could not open %s" % CSV_PATH)
		return
	f.get_csv_line()   # skip header: Name,HP,Attack
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() < 3 or row[0].strip_edges().is_empty():
			continue
		var species := row[0].strip_edges()
		_species[species] = {"hp": row[1].to_int(), "atk": row[2].to_int()}
		_names.append(species)


## All species names, in CSV order.
static func names() -> Array[String]:
	_ensure_loaded()
	return _names


static func base_hp(species: String) -> int:
	_ensure_loaded()
	return _species.get(species, {"hp": 10})["hp"]


static func base_atk(species: String) -> int:
	_ensure_loaded()
	return _species.get(species, {"atk": 10})["atk"]


static func max_hp(species: String, level: int) -> int:
	return int(HP_FLAT + base_hp(species) * level * HP_PER_LEVEL)


static func attack(species: String, level: int) -> int:
	return int(ATK_FLAT + base_atk(species) * (ATK_BASE_MULT + level * ATK_PER_LEVEL))


## XP needed to go from `level` to `level + 1`.
static func xp_to_next(level: int) -> int:
	return 10 + 5 * level


## XP earned for beating a wild codimal of `enemy_level`.
static func xp_reward(enemy_level: int) -> int:
	return 6 + 3 * enemy_level


static func front_tex(species: String) -> Texture2D:
	return load(SPRITE_PATH % ["frontFacing", species]) as Texture2D


static func back_tex(species: String) -> Texture2D:
	return load(SPRITE_PATH % ["backFacing", species]) as Texture2D
