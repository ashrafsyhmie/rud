class_name ChallengeGenerator
extends RefCounted

## Abstract base class for deterministic, subject-specific challenge generators.
## Subclasses override generate(tier) and may override validate_submission().


func generate(_tier: int) -> ChallengeData:
	push_error("ChallengeGenerator.generate() must be overridden by subclasses.")
	return null


func validate_submission(
	challenge: ChallengeData,
	selected_index: int,
	attempt_id: String,
	timed_out: bool = false,
	elapsed_ms: int = -1,
	hints_used: int = 0
) -> ChallengeResult:
	var res: ChallengeResult = ChallengeResult.new()
	res.attempt_id = attempt_id
	res.challenge_id = challenge.challenge_id
	res.skill = challenge.skill
	res.difficulty_tier = challenge.difficulty_tier
	res.timed_out = timed_out
	res.correct = (not timed_out) and (selected_index == challenge.correct_index)
	res.attempts_count = 1
	res.elapsed_ms = elapsed_ms
	res.hints_used = maxi(0, hints_used)
	res.completed = true
	res.explanation_text = challenge.explanation_text
	return res
