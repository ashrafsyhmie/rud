class_name ScienceGenerator
extends ChallengeGenerator

## Seeded kid-safe Virtual Science challenge generator for World 4 (Mad Laboratory), ages 5-12.
## Covers magnetism, buoyancy, states of matter, filtration, safe baking-soda gas formation,
## and virtual acid/base indicators (`docs/CHALLENGE_SYSTEM.md`), with zero hazardous instructions.

const MIN_TIER: int = 1
const MAX_TIER: int = 4

# Each entry: [prompt, correct, distractor_1, distractor_2, hint, explanation]
const TIER_1_BANK: Array[Array] = [
	[
		"Which object sticks to a magnet?",
		"Iron Nail", "Wooden Spoon", "Rubber Ball",
		"Magnets attract metals like iron and steel.",
		"An iron nail is magnetic, while wood and rubber are not."
	],
	[
		"Drop a light cork into water. What happens?",
		"It floats!", "It sinks fast", "It turns to ice",
		"Cork is lighter than water for its size.",
		"Cork is less dense than water, so buoyancy makes it float!"
	],
	[
		"Which item will sink to the bottom of a tank?",
		"Heavy Stone", "Beach Ball", "Dry Leaf",
		"Heavy, dense objects sink while airy objects float.",
		"A heavy stone is denser than water, so it sinks."
	],
	[
		"A bar magnet pulls which item toward it?",
		"Steel Paperclip", "Plastic Cup", "Glass Marble",
		"Look for the item made of steel or iron.",
		"Steel contains iron, so magnets attract steel paperclips."
	],
	[
		"Put two NORTH magnet poles together. They...",
		"Push apart", "Snap together", "Dissolve",
		"Same poles push away; opposite poles attract.",
		"Like magnetic poles (North + North) always repel each other."
	],
]

const TIER_2_BANK: Array[Array] = [
	[
		"Warm an ice cube on a plate. It melts into...",
		"Liquid water", "Solid rock", "Dry sand",
		"Melting changes a solid into a liquid.",
		"Heating solid ice above 0 deg C melts it into liquid water."
	],
	[
		"Cool liquid water below 0 deg C. It becomes...",
		"Solid ice", "Water vapor", "Salt crystals",
		"Freezing turns a liquid into a solid.",
		"At 0 deg C, liquid water freezes into solid ice."
	],
	[
		"Steam rising from a boiling kettle is a...",
		"Gas", "Solid", "Magnet",
		"Water vapor spreads into the air like invisible mist.",
		"Boiling turns liquid water into water vapor, which is a gas."
	],
	[
		"Which state of matter keeps its own fixed shape?",
		"Solid", "Liquid", "Gas",
		"Liquids and gases take the shape of their container.",
		"Solids have tightly packed particles and keep a fixed shape."
	],
	[
		"Water drops on a cold glass outside come from...",
		"Condensation", "Magnetism", "Filtration",
		"Cool glass turns water vapor in the air back into liquid.",
		"Gas cooling into liquid droplets is called condensation."
	],
]

const TIER_3_BANK: Array[Array] = [
	[
		"Best way to separate sand mixed in water?",
		"Paper filter", "Bar magnet", "Freezing it",
		"Sand grains are too big to pass through tiny filter pores.",
		"Filtration traps solid sand grains while clean water passes through."
	],
	[
		"Mix baking soda + vinegar. Fizzing bubbles show...",
		"Carbon dioxide gas", "Melted iron", "Frozen water",
		"Bubbles in a liquid mean a gas is forming!",
		"Baking soda and vinegar react safely to release carbon dioxide gas."
	],
	[
		"A balloon over a baking-soda + vinegar flask...",
		"Inflates with gas", "Turns into ice", "Becomes magnetic",
		"Rising gas needs space and pushes into the balloon.",
		"The carbon dioxide gas rises and inflates the balloon!"
	],
	[
		"Which mixture passes right through a paper filter?",
		"Salt water", "Muddy gravel", "Sand in water",
		"Dissolved salt particles are tiny enough to go through paper.",
		"Salt dissolves completely in water, so it passes through filter paper."
	],
	[
		"How can you separate iron filings from dry sand?",
		"Use a magnet", "Add food dye", "Shake harder",
		"Only one of the two materials is attracted to a magnet.",
		"A magnet pulls out the magnetic iron filings and leaves sand behind."
	],
]

const TIER_4_BANK: Array[Array] = [
	[
		"Blue litmus paper dipped in lemon juice turns...",
		"Red (Acid)", "Green (Gas)", "Gold (Metal)",
		"Remember: Acids turn blue litmus paper red!",
		"Lemon juice is acidic, turning blue litmus indicator paper red."
	],
	[
		"Red litmus paper dipped in soapy water turns...",
		"Blue (Base)", "Orange (Acid)", "Black (Solid)",
		"Remember: Bases turn red litmus paper blue!",
		"Soapy water is basic (alkaline), turning red litmus paper blue."
	],
	[
		"Pure neutral water has a pH value of about...",
		"7 (Neutral)", "1 (Strong Acid)", "14 (Strong Base)",
		"The pH scale runs from 0 to 14; neutral is right in the middle.",
		"pH 7 sits in the middle of 0-14 and means neutral."
	],
	[
		"Red cabbage juice indicator turns pink-red in...",
		"Lemon juice", "Soapy water", "Pure water",
		"Cabbage juice turns pink-red in acids and blue-green in bases.",
		"Lemon juice is an acid, shifting purple cabbage indicator to pink-red."
	],
	[
		"Why does a steel ship float while a steel bolt sinks?",
		"Hollow hull holds air", "Ships are magnetic", "Ocean water is solid",
		"Compare the ship's overall average density (steel + air) to water.",
		"A hollow hull traps air, making average density lower than water!"
	],
]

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

	var bank: Array[Array] = TIER_1_BANK
	match clamped_tier:
		2:
			bank = TIER_2_BANK
		3:
			bank = TIER_3_BANK
		4:
			bank = TIER_4_BANK

	var row: Array = bank[_rng.randi_range(0, bank.size() - 1)]
	var correct_str: String = str(row[1])
	var raw_opts: Array[String] = [correct_str, str(row[2]), str(row[3])]
	_shuffle_strings(raw_opts)

	var challenge: ChallengeData = ChallengeData.new()
	challenge.challenge_id = "sci_t%d_%05d" % [clamped_tier, _counter]
	challenge.skill = "science"
	challenge.difficulty_tier = clamped_tier
	challenge.prompt = str(row[0])
	challenge.hint_text = str(row[4])
	challenge.explanation_text = str(row[5])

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


func _shuffle_strings(arr: Array[String]) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: String = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
