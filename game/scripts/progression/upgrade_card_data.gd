class_name UpgradeCardData
extends Resource

enum EffectType {
	DAMAGE_PCT = 0,
	TIME_BONUS_SEC = 1,
	INSTANT_HEAL_PCT = 2,
	HINT_CHARGES = 3,
	STREAK_BONUS_PCT = 4,
	MISTAKE_SHIELD = 5,
}

@export var card_id: String = ""
@export var title: String = ""
@export_multiline var description: String = ""
@export var effect_type: int = EffectType.DAMAGE_PCT
@export var value: float = 0.25
@export var requires_timed_mode: bool = false
@export var max_stacks: int = 6


static func create(
	p_id: String,
	p_title: String,
	p_desc: String,
	p_effect: int,
	p_value: float,
	p_timed_only: bool = false,
	p_max_stacks: int = 6
) -> UpgradeCardData:
	var card: UpgradeCardData = UpgradeCardData.new()
	card.card_id = p_id
	card.title = p_title
	card.description = p_desc
	card.effect_type = p_effect
	card.value = p_value
	card.requires_timed_mode = p_timed_only
	card.max_stacks = p_max_stacks
	return card
