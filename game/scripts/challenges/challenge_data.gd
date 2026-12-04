class_name ChallengeData
extends RefCounted

var challenge_id: String = ""
var skill: String = "arithmetic"
var difficulty_tier: int = 1
var prompt: String = ""
var options: Array[String] = []
var correct_index: int = 0
var hint_text: String = ""
var explanation_text: String = ""
var grid_cells: Array[int] = []
var grid_target_index: int = -1
var scene_left_zones: Array[Dictionary] = []
var scene_right_zones: Array[Dictionary] = []
var changed_zone_ids: Array[String] = []
