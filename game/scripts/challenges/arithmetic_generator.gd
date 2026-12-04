class_name ArithmeticGenerator
extends ChallengeGenerator

## Seeded arithmetic challenge generator targeting ages 5-12 across 4 learning tiers.
## Guarantees 3 distinct options, exactly 1 correct answer, and zero division-by-zero cases.

const MIN_TIER: int = 1
const MAX_TIER: int = 4

var _rng: RandomNumberGenerator
var _counter: int = 0


func _init(seed_value: int = -1) -> void:
	_rng = RandomNumberGenerator.new()
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


func set_seed(seed_value: int) -> void:
	_rng.seed = seed_value
	_counter = 0


func generate(tier: int) -> ChallengeData:
	var clamped_tier: int = clampi(tier, MIN_TIER, MAX_TIER)
	_counter += 1

	var op: String = _pick_operation(clamped_tier)
	var a: int = 0
	var b: int = 0
	var answer: int = 0
	var hint: String = ""
	var explanation: String = ""

	match op:
		"+":
			var max_add: int = 10
			if clamped_tier == 2:
				max_add = 25
			elif clamped_tier == 3:
				max_add = 50
			elif clamped_tier >= 4:
				max_add = 75
			a = _rng.randi_range(1, max_add)
			b = _rng.randi_range(1, max_add)
			answer = a + b
			hint = "Start at %d and count up by %d." % [maxi(a, b), mini(a, b)]
			explanation = "%d + %d = %d." % [a, b, answer]
		"-":
			var max_sub: int = 30 if clamped_tier <= 2 else (80 if clamped_tier == 3 else 120)
			a = _rng.randi_range(6, max_sub)
			b = _rng.randi_range(1, a - 1)
			answer = a - b
			hint = "Think: what number plus %d makes %d?" % [b, a]
			explanation = "%d - %d = %d because %d + %d = %d." % [a, b, answer, answer, b, a]
		"x":
			var max_factor: int = 9 if clamped_tier <= 3 else 12
			a = _rng.randi_range(2, max_factor)
			b = _rng.randi_range(2, max_factor)
			answer = a * b
			hint = "Add %d together %d times." % [a, b]
			explanation = "%d × %d = %d (%d groups of %d)." % [a, b, answer, a, b]
		"/":
			b = _rng.randi_range(2, 12) # Strictly >= 2: division by zero is impossible.
			answer = _rng.randi_range(2, 12)
			a = b * answer
			hint = "Think: %d times what number equals %d?" % [b, a]
			explanation = "%d ÷ %d = %d because %d × %d = %d." % [a, b, answer, b, answer, a]

	var display_op: String = op
	if op == "x":
		display_op = "×"
	elif op == "/":
		display_op = "÷"

	var distractors: Array[int] = _build_distractors(answer, clamped_tier)
	var numeric_choices: Array[int] = [answer, distractors[0], distractors[1]]
	_shuffle_ints(numeric_choices)

	var string_options: Array[String] = []
	var correct_idx: int = 0
	for i: int in range(numeric_choices.size()):
		var val: int = numeric_choices[i]
		string_options.append(str(val))
		if val == answer:
			correct_idx = i

	var challenge: ChallengeData = ChallengeData.new()
	challenge.challenge_id = "arith_t%d_%04d" % [clamped_tier, _counter]
	challenge.skill = "arithmetic"
	challenge.difficulty_tier = clamped_tier
	challenge.prompt = "%d %s %d = ?" % [a, display_op, b]
	challenge.options = string_options
	challenge.correct_index = correct_idx
	challenge.hint_text = hint
	challenge.explanation_text = explanation
	return challenge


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


func _pick_operation(tier: int) -> String:
	if tier <= 1:
		return "+"
	if tier == 2:
		return "+" if _rng.randi_range(0, 1) == 0 else "-"
	if tier == 3:
		var ops_t3: Array[String] = ["+", "-", "x"]
		return ops_t3[_rng.randi_range(0, ops_t3.size() - 1)]
	var ops_t4: Array[String] = ["+", "-", "x", "/"]
	return ops_t4[_rng.randi_range(0, ops_t4.size() - 1)]


func _build_distractors(correct_answer: int, tier: int) -> Array[int]:
	var spread: int = 4 if tier == 1 else (8 if tier == 2 else 12)
	var chosen: Array[int] = []
	var candidate_offsets: Array[int] = [-3, -2, -1, 1, 2, 3, -spread, spread, 5, -5, 10]
	_shuffle_ints(candidate_offsets)

	for offset: int in candidate_offsets:
		var candidate: int = correct_answer + offset
		if candidate >= 0 and candidate != correct_answer and not chosen.has(candidate):
			chosen.append(candidate)
			if chosen.size() == 2:
				return chosen

	var fallback: int = correct_answer + 1
	while chosen.size() < 2:
		if fallback != correct_answer and not chosen.has(fallback):
			chosen.append(fallback)
		fallback += 1
	return chosen


func _shuffle_ints(arr: Array[int]) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: int = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
