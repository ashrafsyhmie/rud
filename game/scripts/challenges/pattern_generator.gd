class_name PatternGenerator
extends ChallengeGenerator

## Seeded number-pattern challenge generator for World 2 (Forgotten Jungle), targeting ages 5-12.
## Generates 4-to-6 term arithmetic, repeating, geometric, alternating, and growing-step sequences
## with 3 distinct options, 1 unambiguous correct answer, hints, and worked explanations.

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

	var terms: Array[int] = []
	var answer: int = 0
	var hint: String = ""
	var explanation: String = ""

	match clamped_tier:
		1:
			if _rng.randi_range(0, 2) < 2:
				var start: int = _rng.randi_range(1, 12)
				var step: int = _rng.randi_range(1, 5)
				terms = [start, start + step, start + step * 2, start + step * 3]
				answer = start + step * 4
				hint = "Each number goes up by +%d." % step
				explanation = "Add %d each step: %d + %d = %d." % [step, terms[3], step, answer]
			else:
				var a: int = _rng.randi_range(1, 9)
				var b: int = _rng.randi_range(1, 9)
				if b == a:
					b = (a % 9) + 1
				terms = [a, b, a, b, a]
				answer = b
				hint = "Look at the two numbers taking turns: %d, %d..." % [a, b]
				explanation = "The repeating pair is (%d, %d), so after %d comes %d." % [a, b, a, answer]
		2:
			var kind2: int = _rng.randi_range(0, 2)
			if kind2 == 0:
				var step_dn: int = _rng.randi_range(2, 8)
				var last_val: int = _rng.randi_range(2, 18)
				answer = last_val
				terms = [
					last_val + step_dn * 4,
					last_val + step_dn * 3,
					last_val + step_dn * 2,
					last_val + step_dn,
				]
				hint = "The sequence counts down by -%d each time." % step_dn
				explanation = "Subtract %d each step: %d - %d = %d." % [step_dn, terms[3], step_dn, answer]
			elif kind2 == 1:
				var start2: int = _rng.randi_range(3, 20)
				var step2: int = _rng.randi_range(6, 12)
				terms = [start2, start2 + step2, start2 + step2 * 2, start2 + step2 * 3]
				answer = start2 + step2 * 4
				hint = "Find the jump between %d and %d (+%d)." % [terms[0], terms[1], step2]
				explanation = "Add %d each step: %d + %d = %d." % [step2, terms[3], step2, answer]
			else:
				var x: int = _rng.randi_range(1, 8)
				var y: int = x + _rng.randi_range(2, 5)
				var z: int = y + _rng.randi_range(6, 9) # unequal jump avoids accidental arithmetic rule
				terms = [x, y, z, x, y, z]
				answer = x
				hint = "A group of 3 numbers (%d, %d, %d) repeats!" % [x, y, z]
				explanation = "The 3-number cycle (%d, %d, %d) starts again with %d." % [x, y, z, answer]
		3:
			if _rng.randi_range(0, 1) == 0:
				var ratio: int = 2 if _rng.randi_range(0, 2) < 2 else 3
				var base: int = _rng.randi_range(1, 5 if ratio == 2 else 3)
				terms = [base, base * ratio, base * ratio * ratio, base * ratio * ratio * ratio]
				answer = terms[3] * ratio
				hint = "Each number is multiplied by %d." % ratio
				explanation = "Multiply by %d each step: %d x %d = %d." % [ratio, terms[3], ratio, answer]
			else:
				var s3: int = _rng.randi_range(4, 15)
				var up: int = _rng.randi_range(4, 8)
				var dn: int = _rng.randi_range(1, up - 2)
				var t1: int = s3 + up
				var t2: int = t1 - dn
				var t3: int = t2 + up
				var t4: int = t3 - dn
				terms = [s3, t1, t2, t3, t4]
				answer = t4 + up
				hint = "The rule alternates: +%d, then -%d, then +%d..." % [up, dn, up]
				explanation = "Alternating +%d and -%d: next is %d + %d = %d." % [up, dn, t4, up, answer]
		_:
			var kind4: int = _rng.randi_range(0, 2)
			if kind4 == 0:
				var cur: int = _rng.randi_range(1, 10)
				var d0: int = _rng.randi_range(1, 4)
				terms = [cur]
				for step_i: int in range(4):
					cur += d0 + step_i
					terms.append(cur)
				var next_jump: int = d0 + 4
				answer = cur + next_jump
				hint = "Check the jumps: +%d, +%d, +%d, +%d..." % [d0, d0 + 1, d0 + 2, d0 + 3]
				explanation = "Each jump grows by 1 (+%d next): %d + %d = %d." % [next_jump, cur, next_jump, answer]
			elif kind4 == 1:
				var end_val: int = _rng.randi_range(2, 9)
				terms = [end_val * 16, end_val * 8, end_val * 4, end_val * 2]
				answer = end_val
				hint = "Each number is cut in half (divided by 2)."
				explanation = "Divide by 2 each step: %d / 2 = %d." % [terms[3], answer]
			else:
				var k: int = _rng.randi_range(1, 4)
				terms = [
					k * k,
					(k + 1) * (k + 1),
					(k + 2) * (k + 2),
					(k + 3) * (k + 3),
					(k + 4) * (k + 4),
				]
				var n: int = k + 5
				answer = n * n
				hint = "These are square numbers: %dx%d, %dx%d, %dx%d..." % [k, k, k + 1, k + 1, k + 2, k + 2]
				explanation = "Square pattern (%d x %d): next is %d x %d = %d." % [k + 4, k + 4, n, n, answer]

	var parts: PackedStringArray = PackedStringArray()
	for v: int in terms:
		parts.append(str(v))
	parts.append("?")

	var distractors: Array[int] = _build_distractors(answer, terms, clamped_tier)
	var raw_options: Array[int] = [answer, distractors[0], distractors[1]]
	_shuffle_ints(raw_options)

	var challenge: ChallengeData = ChallengeData.new()
	challenge.challenge_id = "pat_t%d_%05d" % [clamped_tier, _counter]
	challenge.skill = "patterns"
	challenge.difficulty_tier = clamped_tier
	challenge.prompt = ",  ".join(parts)
	challenge.hint_text = hint
	challenge.explanation_text = explanation

	for i: int in range(raw_options.size()):
		challenge.options.append(str(raw_options[i]))
		if raw_options[i] == answer:
			challenge.correct_index = i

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


## Verifies T10: no two elementary pattern families (constant-step arithmetic, constant-ratio
## geometric, 2/3-cycle repeating, or +1 growing-difference) yield conflicting predictions on `terms`.
static func find_matching_predictions(terms: Array[int]) -> Array[int]:
	var preds: Array[int] = []
	var n: int = terms.size()
	if n < 4:
		return preds

	# 1. Constant arithmetic difference across all intervals
	var d0: int = terms[1] - terms[0]
	var is_arith: bool = true
	for i: int in range(1, n - 1):
		if terms[i + 1] - terms[i] != d0:
			is_arith = false
			break
	if is_arith:
		_add_unique(preds, terms[n - 1] + d0)

	# 2. Constant integer geometric ratio (multiply or exact divide)
	if terms[0] != 0 and terms[1] % terms[0] == 0:
		var r: int = terms[1] / terms[0]
		if r > 1:
			var is_geom: bool = true
			for i: int in range(1, n - 1):
				if terms[i] == 0 or terms[i + 1] != terms[i] * r:
					is_geom = false
					break
			if is_geom:
				_add_unique(preds, terms[n - 1] * r)
	if terms[1] != 0 and terms[0] % terms[1] == 0:
		var div_r: int = terms[0] / terms[1]
		if div_r > 1 and terms[n - 1] % div_r == 0:
			var is_div: bool = true
			for i: int in range(1, n - 1):
				if terms[i + 1] == 0 or terms[i] != terms[i + 1] * div_r:
					is_div = false
					break
			if is_div:
				_add_unique(preds, terms[n - 1] / div_r)

	# 3. Repeating cycle of period 2 (requires >= 5 terms) or period 3 (requires >= 6 terms)
	for period: int in [2, 3]:
		if n >= period * 2:
			var is_rep: bool = true
			for i: int in range(period, n):
				if terms[i] != terms[i - period]:
					is_rep = false
					break
			if is_rep:
				_add_unique(preds, terms[n % period])

	# 4. Growing difference (+1 second difference) across >= 5 terms
	if n >= 5:
		var step0: int = terms[1] - terms[0]
		var is_grow: bool = true
		for i: int in range(1, n - 1):
			if (terms[i + 1] - terms[i]) != (step0 + i):
				is_grow = false
				break
		if is_grow:
			_add_unique(preds, terms[n - 1] + step0 + (n - 1))

	return preds


static func _add_unique(arr: Array[int], val: int) -> void:
	if not arr.has(val):
		arr.append(val)


func _build_distractors(correct_answer: int, terms: Array[int], tier: int) -> Array[int]:
	var spread: int = 4 if tier == 1 else (7 if tier == 2 else 12)
	var chosen: Array[int] = []
	var last_t: int = terms[terms.size() - 1] if not terms.is_empty() else correct_answer
	var offsets: Array[int] = [
		-3, -2, -1, 1, 2, 3, -spread, spread, 4, -4,
		(last_t - correct_answer) + 1,
	]
	_shuffle_ints(offsets)

	for off: int in offsets:
		var cand: int = correct_answer + off
		if cand >= 0 and cand != correct_answer and not chosen.has(cand):
			chosen.append(cand)
			if chosen.size() == 2:
				return chosen

	var fb: int = maxi(1, correct_answer + 1)
	while chosen.size() < 2:
		if fb != correct_answer and not chosen.has(fb):
			chosen.append(fb)
		fb += 1
	return chosen


func _shuffle_ints(arr: Array[int]) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: int = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
