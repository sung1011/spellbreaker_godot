extends Node
## Persistent JSON record manager tracking best grade, fastest clear time, peak DPS,
## and zero-hit badges per (encounter_key, difficulty_tier), plus user preferences.

const DEFAULT_SAVE_PATH := "user://spellbreaker_records.json"
const GRADE_RANK := {
	"": 0,
	"C": 1,
	"B": 2,
	"A": 3,
	"S": 4,
}

var save_path: String = DEFAULT_SAVE_PATH
var _data: Dictionary = {
	"version": 1,
	"preferences": {
		"difficulty_tier": DifficultyConfig.Tier.NORMAL,
		"talent_spec": TalentBuild.Spec.BREAKER,
	},
	"records": {},
}


func _ready() -> void:
	load_records()
	_sync_preferences_to_stats()


func _sync_preferences_to_stats() -> void:
	var prefs: Dictionary = _data.get("preferences", {})
	CombatStats.set_difficulty(int(prefs.get("difficulty_tier", DifficultyConfig.Tier.NORMAL)))
	CombatStats.set_talent(int(prefs.get("talent_spec", TalentBuild.Spec.BREAKER)))


func make_record_key(encounter_key: String, difficulty_tier: int) -> String:
	var diff := DifficultyConfig.get_profile(difficulty_tier)
	return "%s::%s" % [encounter_key, str(diff["code"])]


func load_records(custom_path: String = "") -> bool:
	if not custom_path.is_empty():
		save_path = custom_path
	if not FileAccess.file_exists(save_path):
		return false
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		return false
	var dict := parsed as Dictionary
	_data["version"] = int(dict.get("version", 1))
	_data["preferences"] = dict.get("preferences", _data["preferences"]).duplicate(true)
	_data["records"] = dict.get("records", {}).duplicate(true)
	return true


func save_records() -> bool:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(_data, "\t"))
	file.close()
	return true


func save_preferences(difficulty_tier: int, talent_spec: int) -> void:
	var prefs: Dictionary = _data.get("preferences", {})
	prefs["difficulty_tier"] = difficulty_tier
	prefs["talent_spec"] = talent_spec
	_data["preferences"] = prefs
	save_records()


func record_encounter_clear(encounter_key: String, summary: Dictionary) -> Dictionary:
	var diff_tier := int(summary.get("difficulty_tier", CombatStats.difficulty_tier))
	var key := make_record_key(encounter_key, diff_tier)
	var records: Dictionary = _data.get("records", {})
	var existing: Dictionary = records.get(key, {})

	var new_grade := str(summary.get("grade", "C"))
	var prev_grade := str(existing.get("best_grade", ""))
	var is_new_best_grade := int(GRADE_RANK.get(new_grade, 0)) > int(GRADE_RANK.get(prev_grade, 0))
	var best_grade := new_grade if is_new_best_grade else prev_grade

	var new_time := float(summary.get("elapsed_time", 0.0))
	var prev_time := float(existing.get("best_time", 0.0))
	var is_new_best_time := (prev_time <= 0.0) or (new_time > 0.0 and new_time < prev_time)
	var best_time := new_time if is_new_best_time else prev_time

	var new_dps := float(summary.get("dps", 0.0))
	var prev_dps := float(existing.get("best_dps", 0.0))
	var best_dps := maxf(prev_dps, new_dps)

	var new_int_rate := float(summary.get("interrupt_rate", 0.0))
	var prev_int_rate := float(existing.get("best_interrupt_rate", 0.0))
	var best_int_rate := maxf(prev_int_rate, new_int_rate)

	var no_hit_now := int(summary.get("times_damaged", 0)) == 0 and int(summary.get("mechanic_failures", 0)) == 0
	var prev_no_hit := bool(existing.get("no_hit_cleared", false))
	var no_hit_cleared := prev_no_hit or no_hit_now

	var updated := {
		"cleared": true,
		"clears": int(existing.get("clears", 0)) + 1,
		"best_grade": best_grade,
		"best_time": best_time,
		"best_dps": best_dps,
		"best_interrupt_rate": best_int_rate,
		"no_hit_cleared": no_hit_cleared,
		"best_talent_name": str(summary.get("talent_name", existing.get("best_talent_name", ""))),
	}
	records[key] = updated
	_data["records"] = records
	save_records()

	return {
		"record": updated,
		"is_new_best_grade": is_new_best_grade,
		"is_new_best_time": is_new_best_time,
		"earned_no_hit_now": no_hit_now and not prev_no_hit,
	}


func get_record(encounter_key: String, difficulty_tier: int) -> Dictionary:
	var records: Dictionary = _data.get("records", {})
	var key := make_record_key(encounter_key, difficulty_tier)
	return records.get(key, {})


func get_total_clears() -> int:
	var total := 0
	var records: Dictionary = _data.get("records", {})
	for key in records.keys():
		var rec: Dictionary = records[key]
		total += int(rec.get("clears", 0))
	return total


func clear_all_records(persist: bool = true) -> void:
	_data["records"] = {}
	if persist:
		save_records()
