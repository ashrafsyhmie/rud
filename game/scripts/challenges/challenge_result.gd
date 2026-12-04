class_name ChallengeResult
extends RefCounted

var attempt_id: String = ""
var challenge_id: String = ""
var skill: String = "arithmetic"
var difficulty_tier: int = 1
var correct: bool = false
var timed_out: bool = false
var attempts_count: int = 1
var elapsed_ms: int = -1
var hints_used: int = 0
var completed: bool = true
var explanation_text: String = ""
