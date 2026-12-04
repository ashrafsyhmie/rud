class_name SessionMetricsRecorder
extends RefCounted

## Aggregate local learning telemetry. Stores zero child PII.

var skills: Dictionary = {}


func load_from_dict(data: Dictionary) -> void:
	skills.clear()
	for skill_key: Variant in data.keys():
		var k: String = str(skill_key)
		var raw_entry: Variant = data[skill_key]
		if raw_entry is Dictionary:
			var d: Dictionary = raw_entry as Dictionary
			skills[k] = {
				"attempts": maxi(0, int(d.get("attempts", 0))),
				"correct": maxi(0, int(d.get("correct", 0))),
				"hints_used": maxi(0, int(d.get("hints_used", 0))),
				"timed_attempts": maxi(0, int(d.get("timed_attempts", 0))),
				"total_elapsed_ms": maxi(0, int(d.get("total_elapsed_ms", 0))),
			}


func record(result: ChallengeResult) -> void:
	if result == null:
		return
	var key: String = result.skill if not result.skill.is_empty() else "unknown"
	if not skills.has(key):
		skills[key] = {
			"attempts": 0,
			"correct": 0,
			"hints_used": 0,
			"timed_attempts": 0,
			"total_elapsed_ms": 0,
		}
	var bucket: Dictionary = skills[key]
	bucket["attempts"] = int(bucket["attempts"]) + 1
	if result.correct:
		bucket["correct"] = int(bucket["correct"]) + 1
	bucket["hints_used"] = int(bucket["hints_used"]) + maxi(0, result.hints_used)
	if result.elapsed_ms >= 0 and not result.timed_out:
		bucket["timed_attempts"] = int(bucket["timed_attempts"]) + 1
		bucket["total_elapsed_ms"] = int(bucket["total_elapsed_ms"]) + result.elapsed_ms


func to_dict() -> Dictionary:
	return skills.duplicate(true)


func get_skill_summary(skill_key: String) -> Dictionary:
	var b: Dictionary = skills.get(skill_key, {}) as Dictionary
	var attempts: int = maxi(0, int(b.get("attempts", 0)))
	var correct: int = maxi(0, int(b.get("correct", 0)))
	var hints: int = maxi(0, int(b.get("hints_used", 0)))
	var timed: int = maxi(0, int(b.get("timed_attempts", 0)))
	var total_ms: int = maxi(0, int(b.get("total_elapsed_ms", 0)))
	var acc_pct: int = int(round(100.0 * float(correct) / float(attempts))) if attempts > 0 else 0
	var avg_sec: float = (float(total_ms) / 1000.0 / float(timed)) if timed > 0 else -1.0
	return {
		"attempts": attempts,
		"correct": correct,
		"accuracy_pct": acc_pct,
		"hints_used": hints,
		"avg_solve_sec": avg_sec,
	}


func get_overall_summary() -> Dictionary:
	var total_attempts: int = 0
	var total_correct: int = 0
	var total_hints: int = 0
	var skills_practiced: int = 0
	for k: Variant in skills.keys():
		var b: Dictionary = skills[k] as Dictionary
		var a: int = maxi(0, int(b.get("attempts", 0)))
		var c: int = maxi(0, int(b.get("correct", 0)))
		var h: int = maxi(0, int(b.get("hints_used", 0)))
		total_attempts += a
		total_correct += c
		total_hints += h
		if a > 0:
			skills_practiced += 1
	var acc_pct: int = int(round(100.0 * float(total_correct) / float(total_attempts))) if total_attempts > 0 else 100
	return {
		"total_attempts": total_attempts,
		"total_correct": total_correct,
		"accuracy_pct": acc_pct,
		"total_hints": total_hints,
		"skills_practiced": skills_practiced,
	}


func export_anonymous_csv(
	profile_id: String,
	learning_tier: int,
	combat_tier: int,
	unlocked_count: int,
	out_path: String = "user://rud_learning_report.csv"
) -> String:
	var ordered_skills: Array[String] = ["arithmetic", "patterns", "logic", "science", "sudoku", "visual_diff"]
	var lines: Array[String] = [
		"profile_id,learning_tier,combat_tier,unlocked_worlds,skill,attempts,correct,accuracy_pct,hints_used,avg_solve_sec"
	]
	for sk: String in ordered_skills:
		var s: Dictionary = get_skill_summary(sk)
		var avg_str: String = "%.2f" % float(s["avg_solve_sec"]) if float(s["avg_solve_sec"]) >= 0.0 else "untimed"
		lines.append("%s,%d,%d,%d,%s,%d,%d,%d,%d,%s" % [
			profile_id,
			learning_tier,
			combat_tier,
			unlocked_count,
			sk,
			int(s["attempts"]),
			int(s["correct"]),
			int(s["accuracy_pct"]),
			int(s["hints_used"]),
			avg_str,
		])
	var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string("\n".join(lines) + "\n")
	f.flush()
	f.close()
	return ProjectSettings.globalize_path(out_path)
