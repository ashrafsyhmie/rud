class_name SudokuGenerator
extends ChallengeGenerator

## Seeded 4x4 Mini-Sudoku (with 2x2 boxes) challenge generator for World 5 (Frozen Kingdom), ages 5-12.
## Guarantees valid givens and a strictly unique 4x4 solution (`count_solutions == 1`) on every generated puzzle
## per `docs/CHALLENGE_SYSTEM.md` and `docs/TESTING_PLAN.md` (T13).

const MIN_TIER: int = 1
const MAX_TIER: int = 4

# Canonical valid 4x4 Sudoku base solution (2x2 boxes, rows, and columns each have 1..4):
const BASE_SOLUTION: Array[int] = [
	1, 2, 3, 4,
	3, 4, 1, 2,
	2, 1, 4, 3,
	4, 3, 2, 1,
]

var _rng: RandomNumberGenerator
var _counter: int = 0
var last_puzzle_grid: Array[int] = []
var last_solution_grid: Array[int] = []
var last_target_cell: int = 0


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

	var sol: Array[int] = _generate_solved_grid()
	var puzzle: Array[int] = sol.duplicate()

	# Target number of empty cells scales smoothly by learning tier while preserving unique solution:
	# Tier 1: 2 blanks | Tier 2: 4 blanks | Tier 3: 6 blanks | Tier 4: 8 blanks
	var desired_blanks: int = 2 * clamped_tier
	var cell_order: Array[int] = []
	for idx: int in range(16):
		cell_order.append(idx)
	_shuffle_ints(cell_order)

	var removed_cells: Array[int] = []
	for cell_idx: int in cell_order:
		if removed_cells.size() >= desired_blanks:
			break
		var backup_val: int = puzzle[cell_idx]
		puzzle[cell_idx] = 0
		if count_solutions(puzzle, 2) == 1:
			removed_cells.append(cell_idx)
		else:
			puzzle[cell_idx] = backup_val

	# Safety guarantee: at least 1 blank cell
	if removed_cells.is_empty():
		var fallback_idx: int = cell_order[0]
		puzzle[fallback_idx] = 0
		removed_cells.append(fallback_idx)

	var target_idx: int = removed_cells[_rng.randi_range(0, removed_cells.size() - 1)]
	var answer_val: int = sol[target_idx]

	last_solution_grid = sol.duplicate()
	last_puzzle_grid = puzzle.duplicate()
	last_target_cell = target_idx

	var row_num: int = (target_idx / 4) + 1
	var col_num: int = (target_idx % 4) + 1
	var box_label: String = _describe_box(target_idx / 4, target_idx % 4)

	var distractors: Array[int] = []
	for d: int in [1, 2, 3, 4]:
		if d != answer_val:
			distractors.append(d)
	_shuffle_ints(distractors)

	var raw_opts: Array[String] = [
		str(answer_val),
		str(distractors[0]),
		str(distractors[1]),
	]
	_shuffle_strings(raw_opts)

	var challenge: ChallengeData = ChallengeData.new()
	challenge.challenge_id = "sud_t%d_%05d" % [clamped_tier, _counter]
	challenge.skill = "sudoku"
	challenge.difficulty_tier = clamped_tier
	challenge.prompt = _format_grid_prompt(puzzle, target_idx)
	challenge.grid_cells = puzzle.duplicate()
	challenge.grid_target_index = target_idx
	challenge.hint_text = "Look at Row %d, Column %d, and the %s 2x2 box — each needs 1, 2, 3, and 4!" % [row_num, col_num, box_label]
	challenge.explanation_text = "Row %d, Column %d (%s box) can only fit %d so 1-4 appear once in each row, column, and 2x2 box." % [
		row_num,
		col_num,
		box_label,
		answer_val,
	]

	for i: int in range(raw_opts.size()):
		challenge.options.append(raw_opts[i])
		if raw_opts[i] == str(answer_val):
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


static func are_givens_valid(grid: Array[int]) -> bool:
	if grid.size() != 16:
		return false
	for i: int in range(16):
		var v: int = grid[i]
		if v == 0:
			continue
		if v < 1 or v > 4:
			return false
		var r: int = i / 4
		var c: int = i % 4
		# Check row & column duplicates
		for k: int in range(4):
			if k != c and grid[r * 4 + k] == v:
				return false
			if k != r and grid[k * 4 + c] == v:
				return false
		# Check 2x2 box duplicates
		var br: int = (r / 2) * 2
		var bc: int = (c / 2) * 2
		for dr: int in range(2):
			for dc: int in range(2):
				var idx: int = (br + dr) * 4 + (bc + dc)
				if idx != i and grid[idx] == v:
					return false
	return true


static func count_solutions(grid: Array[int], max_limit: int = 2) -> int:
	if not are_givens_valid(grid):
		return 0
	var work: Array[int] = grid.duplicate()
	return _solve_recursive(work, max_limit)


static func _solve_recursive(work: Array[int], max_limit: int) -> int:
	var empty_idx: int = -1
	for i: int in range(16):
		if work[i] == 0:
			empty_idx = i
			break
	if empty_idx == -1:
		return 1

	var r: int = empty_idx / 4
	var c: int = empty_idx % 4
	var found: int = 0
	for candidate: int in range(1, 5):
		if _can_place(work, r, c, candidate):
			work[empty_idx] = candidate
			found += _solve_recursive(work, max_limit - found)
			work[empty_idx] = 0
			if found >= max_limit:
				return found
	return found


static func _can_place(work: Array[int], r: int, c: int, val: int) -> bool:
	for k: int in range(4):
		if work[r * 4 + k] == val or work[k * 4 + c] == val:
			return false
	var br: int = (r / 2) * 2
	var bc: int = (c / 2) * 2
	for dr: int in range(2):
		for dc: int in range(2):
			if work[(br + dr) * 4 + (bc + dc)] == val:
				return false
	return true


func _generate_solved_grid() -> Array[int]:
	# Permute digits 1..4, swap rows/cols within 2x2 bands, swap 2x2 row/col bands, and optionally transpose.
	var digits: Array[int] = [1, 2, 3, 4]
	_shuffle_ints(digits)

	var grid: Array[int] = []
	grid.resize(16)
	for i: int in range(16):
		grid[i] = digits[BASE_SOLUTION[i] - 1]

	# Swap rows within top band (0,1) and bottom band (2,3)
	if _rng.randi_range(0, 1) == 1:
		_swap_rows(grid, 0, 1)
	if _rng.randi_range(0, 1) == 1:
		_swap_rows(grid, 2, 3)
	# Swap top and bottom 2-row bands
	if _rng.randi_range(0, 1) == 1:
		_swap_rows(grid, 0, 2)
		_swap_rows(grid, 1, 3)

	# Swap cols within left band (0,1) and right band (2,3)
	if _rng.randi_range(0, 1) == 1:
		_swap_cols(grid, 0, 1)
	if _rng.randi_range(0, 1) == 1:
		_swap_cols(grid, 2, 3)
	# Swap left and right 2-col bands
	if _rng.randi_range(0, 1) == 1:
		_swap_cols(grid, 0, 2)
		_swap_cols(grid, 1, 3)

	# Optional transpose
	if _rng.randi_range(0, 1) == 1:
		var trans: Array[int] = []
		trans.resize(16)
		for r: int in range(4):
			for c: int in range(4):
				trans[c * 4 + r] = grid[r * 4 + c]
		grid = trans

	return grid


static func _swap_rows(grid: Array[int], r1: int, r2: int) -> void:
	for c: int in range(4):
		var tmp: int = grid[r1 * 4 + c]
		grid[r1 * 4 + c] = grid[r2 * 4 + c]
		grid[r2 * 4 + c] = tmp


static func _swap_cols(grid: Array[int], c1: int, c2: int) -> void:
	for r: int in range(4):
		var tmp: int = grid[r * 4 + c1]
		grid[r * 4 + c1] = grid[r * 4 + c2]
		grid[r * 4 + c2] = tmp


static func _format_grid_prompt(puzzle: Array[int], target_idx: int) -> String:
	var lines: Array[String] = ["4x4 Mini-Sudoku — Which number goes in [?]?"]
	for r: int in range(4):
		if r == 2:
			lines.append("───────┼───────")
		var cells: Array[String] = []
		for c: int in range(4):
			var idx: int = r * 4 + c
			if idx == target_idx:
				cells.append("[?]")
			elif puzzle[idx] == 0:
				cells.append(" · ")
			else:
				cells.append(" %d " % puzzle[idx])
		lines.append("%s %s │ %s %s" % [cells[0], cells[1], cells[2], cells[3]])
	return "\n".join(lines)


static func _describe_box(r: int, c: int) -> String:
	var v_part: String = "top" if r < 2 else "bottom"
	var h_part: String = "left" if c < 2 else "right"
	return "%s-%s" % [v_part, h_part]


func _shuffle_ints(arr: Array[int]) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: int = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func _shuffle_strings(arr: Array[String]) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: String = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
