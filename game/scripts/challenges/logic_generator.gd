class_name LogicGenerator
extends ChallengeGenerator

## Seeded Logic & Memory challenge generator for World 3 (Lost Temple), targeting ages 5-12.
## Covers memory recall, compass/rotation spatial reasoning, odd-one-out, ranking deduction,
## balance-scale equivalence, grid movement, and symbol equations with 3 unique options & explanations.

const MIN_TIER: int = 1
const MAX_TIER: int = 4

const ITEMS: Array[String] = ["Sun", "Leaf", "Gem", "Crown", "Key", "Apple", "Star", "Shield"]
const DIRS: Array[String] = ["NORTH", "EAST", "SOUTH", "WEST"]
const NAMES: Array[String] = ["Mia", "Leo", "Sam", "Kai", "Zoe", "Max"]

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

	var prompt: String = ""
	var correct_str: String = ""
	var distractors: Array[String] = []
	var hint: String = ""
	var explanation: String = ""

	match clamped_tier:
		1:
			var kind1: int = _rng.randi_range(0, 2)
			if kind1 == 0:
				# 3-item Memory Recall
				var picked: Array[String] = _pick_unique_strings(ITEMS, 3)
				var pos_idx: int = _rng.randi_range(0, 2)
				var ord_words: Array[String] = ["1st", "2nd", "3rd"]
				prompt = "Memory: [%s, %s, %s] — Which is %s?" % [picked[0], picked[1], picked[2], ord_words[pos_idx]]
				correct_str = picked[pos_idx]
				distractors = [picked[(pos_idx + 1) % 3], picked[(pos_idx + 2) % 3]]
				hint = "Count from the left: 1st = %s, 2nd = %s..." % [picked[0], picked[1]]
				explanation = "Counting left to right, the %s item is %s." % [ord_words[pos_idx], correct_str]
			elif kind1 == 1:
				# Single 90-degree compass turn
				var start_i: int = _rng.randi_range(0, 3)
				var turn_right: bool = _rng.randi_range(0, 1) == 0
				var end_i: int = (start_i + 1) % 4 if turn_right else (start_i + 3) % 4
				var turn_word: String = "RIGHT" if turn_right else "LEFT"
				prompt = "Face %s, turn %s once. Facing?" % [DIRS[start_i], turn_word]
				correct_str = DIRS[end_i]
				distractors = [DIRS[(end_i + 1) % 4], DIRS[(end_i + 2) % 4]]
				hint = "Compass clockwise order is NORTH -> EAST -> SOUTH -> WEST."
				explanation = "Turning %s from %s points you %s." % [turn_word, DIRS[start_i], correct_str]
			else:
				# Odd-one-out category logic
				var sets: Array[Array] = [
					["Apple", "Carrot", "Hammer", "Hammer", "Apple and Carrot are foods, while Hammer is a tool."],
					["Dog", "Cat", "Chair", "Chair", "Dog and Cat are animals, while Chair is furniture."],
					["Circle", "Square", "Banana", "Banana", "Circle and Square are shapes, while Banana is a fruit."],
					["Red", "Blue", "Pencil", "Pencil", "Red and Blue are colors, while Pencil is an object."],
				]
				var chosen_set: Array = sets[_rng.randi_range(0, sets.size() - 1)]
				var trio: Array[String] = [str(chosen_set[0]), str(chosen_set[1]), str(chosen_set[2])]
				_shuffle_strings(trio)
				prompt = "Odd One Out: %s, %s, %s" % [trio[0], trio[1], trio[2]]
				correct_str = str(chosen_set[3])
				for s: String in trio:
					if s != correct_str:
						distractors.append(s)
				hint = "Two of the three belong to the same group."
				explanation = str(chosen_set[4])
		2:
			var kind2: int = _rng.randi_range(0, 2)
			if kind2 == 0:
				# 4-item sequence next-item memory
				var picked4: Array[String] = _pick_unique_strings(ITEMS, 4)
				var ask_i: int = _rng.randi_range(0, 2)
				prompt = "[%s, %s, %s, %s] — What is right after %s?" % [
					picked4[0], picked4[1], picked4[2], picked4[3], picked4[ask_i]
				]
				correct_str = picked4[ask_i + 1]
				for s: String in picked4:
					if s != correct_str and s != picked4[ask_i] and distractors.size() < 2:
						distractors.append(s)
				hint = "Find %s in the list and look one spot to its right." % picked4[ask_i]
				explanation = "Immediately after %s comes %s." % [picked4[ask_i], correct_str]
			elif kind2 == 1:
				# 2-step quarter-turn rotation (180 degrees)
				var arrows: Array[String] = ["UP", "RIGHT", "DOWN", "LEFT"]
				var start_a: int = _rng.randi_range(0, 3)
				var end_a: int = (start_a + 2) % 4
				prompt = "Arrow points %s. Turn 90 deg right TWICE:" % arrows[start_a]
				correct_str = arrows[end_a]
				distractors = [arrows[(start_a + 1) % 4], arrows[(start_a + 3) % 4]]
				hint = "Two 90-degree turns flip an arrow to the exact opposite side!"
				explanation = "90 deg x 2 = 180 deg, flipping %s to %s." % [arrows[start_a], correct_str]
			else:
				# 3-person ranking deduction
				var people: Array[String] = _pick_unique_strings(NAMES, 3)
				var ask_tallest: bool = _rng.randi_range(0, 1) == 0
				if ask_tallest:
					prompt = "%s > %s and %s > %s. Who is TALLEST?" % [people[0], people[1], people[1], people[2]]
					correct_str = people[0]
					distractors = [people[1], people[2]]
					hint = "Order them from tallest to shortest: %s, %s, %s." % [people[0], people[1], people[2]]
					explanation = "%s is taller than %s, who is taller than %s, so %s is tallest." % [people[0], people[1], people[2], people[0]]
				else:
					prompt = "%s > %s and %s > %s. Who is SHORTEST?" % [people[0], people[1], people[1], people[2]]
					correct_str = people[2]
					distractors = [people[0], people[1]]
					hint = "Put them in order: %s (1st), %s (2nd), %s (3rd)." % [people[0], people[1], people[2]]
					explanation = "%s is below both %s and %s, so %s is shortest." % [people[2], people[0], people[1], people[2]]
		3:
			var kind3: int = _rng.randi_range(0, 2)
			if kind3 == 0:
				# Grid coordinate maze deduction
				var sx: int = _rng.randi_range(1, 3)
				var sy: int = _rng.randi_range(1, 3)
				var dx: int = _rng.randi_range(1, 3)
				var dy: int = _rng.randi_range(1, 3)
				var fx: int = sx + dx
				var fy: int = sy + dy
				prompt = "Start (%d,%d). Move +%d Right, +%d Up:" % [sx, sy, dx, dy]
				correct_str = "(%d, %d)" % [fx, fy]
				distractors = ["(%d, %d)" % [fx + 1, fy], "(%d, %d)" % [fx, fy + 1]]
				hint = "Add %d to the first number and %d to the second number." % [dx, dy]
				explanation = "(%d+%d, %d+%d) = (%d, %d)." % [sx, dx, sy, dy, fx, fy]
			elif kind3 == 1:
				# Balance scale equivalence
				var ratio: int = _rng.randi_range(2, 4)
				var count: int = _rng.randi_range(2, 5)
				var total: int = ratio * count
				prompt = "1 Gem = %d Coins. %d Gems = ? Coins" % [ratio, count]
				correct_str = "%d Coins" % total
				distractors = ["%d Coins" % (total + ratio), "%d Coins" % maxi(1, total - ratio + 1)]
				hint = "Multiply %d Gems by %d Coins each." % [count, ratio]
				explanation = "%d Gems x %d Coins = %d Coins." % [count, ratio, total]
			else:
				# 3-clue speed race (last place)
				var racers: Array[String] = _pick_unique_strings(NAMES, 3)
				prompt = "%s beats %s. %s beats %s. Who is LAST?" % [racers[1], racers[2], racers[0], racers[1]]
				correct_str = racers[2]
				distractors = [racers[0], racers[1]]
				hint = "Finish order: 1st %s -> 2nd %s -> 3rd %s." % [racers[0], racers[1], racers[2]]
				explanation = "%s beat %s, and %s beat %s, so %s finishes last." % [racers[0], racers[1], racers[1], racers[2], racers[2]]
		_:
			var kind4: int = _rng.randi_range(0, 2)
			if kind4 == 0:
				# Multi-turn compass deduction (90 right + 180 flip = 90 left)
				var start4: int = _rng.randi_range(0, 3)
				var mid4: int = (start4 + 1) % 4
				var end4: int = (mid4 + 2) % 4
				prompt = "Face %s. Turn 90 deg right, then 180 deg:" % DIRS[start4]
				correct_str = DIRS[end4]
				distractors = [DIRS[mid4], DIRS[start4]]
				hint = "First turn right to %s, then turn halfway around." % DIRS[mid4]
				explanation = "%s -> right to %s -> 180 deg flip to %s." % [DIRS[start4], DIRS[mid4], DIRS[end4]]
			elif kind4 == 1:
				# Two-step symbol equation
				var star_val: int = _rng.randi_range(3, 9)
				var gem_val: int = _rng.randi_range(4, 14)
				if gem_val == star_val:
					gem_val += 3
				var sum_pair: int = star_val * 2
				var sum_both: int = star_val + gem_val
				prompt = "Star+Star=%d, Star+Gem=%d. Gem = ?" % [sum_pair, sum_both]
				correct_str = str(gem_val)
				distractors = [str(gem_val + 2), str(maxi(1, gem_val - 2))]
				hint = "First find Star: %d / 2 = %d." % [sum_pair, star_val]
				explanation = "Star = %d, so Gem = %d - %d = %d." % [star_val, sum_both, star_val, gem_val]
			else:
				# Reversed 4-digit code recall
				var d1: int = _rng.randi_range(1, 9)
				var d2: int = (d1 + 2) % 9 + 1
				var d3: int = (d2 + 3) % 9 + 1
				var d4: int = (d3 + 2) % 9 + 1
				prompt = "Reverse [%d-%d-%d-%d]. What is the 2nd digit?" % [d1, d2, d3, d4]
				correct_str = str(d3)
				distractors = [str(d2), str(d4)]
				hint = "Reversed code starts with %d, then %d..." % [d4, d3]
				explanation = "Reversed [%d-%d-%d-%d] has %d as its 2nd digit." % [d4, d3, d2, d1, d3]

	# Guarantee 3 strictly distinct option strings
	var raw_opts: Array[String] = [correct_str]
	for d: String in distractors:
		if not raw_opts.has(d):
			raw_opts.append(d)
	var fallback_idx: int = 1
	while raw_opts.size() < 3:
		var cand: String = "Option %d" % fallback_idx
		if not raw_opts.has(cand):
			raw_opts.append(cand)
		fallback_idx += 1
	_shuffle_strings(raw_opts)

	var challenge: ChallengeData = ChallengeData.new()
	challenge.challenge_id = "log_t%d_%05d" % [clamped_tier, _counter]
	challenge.skill = "logic"
	challenge.difficulty_tier = clamped_tier
	challenge.prompt = prompt
	challenge.hint_text = hint
	challenge.explanation_text = explanation
	for i: int in range(raw_opts.size()):
		challenge.options.append(raw_opts[i])
		if raw_opts[i] == correct_str:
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


func _pick_unique_strings(pool: Array[String], count: int) -> Array[String]:
	var copy: Array[String] = pool.duplicate()
	_shuffle_strings(copy)
	var out: Array[String] = []
	for i: int in range(mini(count, copy.size())):
		out.append(copy[i])
	return out


func _shuffle_strings(arr: Array[String]) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: String = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
