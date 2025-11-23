extends Resource
class_name BodyPart

## Часть тела персонажа для системы ранений

enum PartType {
	HEAD,
	TORSO,
	LEFT_ARM,
	RIGHT_ARM,
	LEFT_LEG,
	RIGHT_LEG
}

@export var part_type: PartType
@export var position: Vector3  # Позиция на модели
@export var critical: bool = false  # Критическая часть (голова)
@export var can_bleed: bool = true
@export var affects_movement: bool = false  # Влияет на движение
@export var affects_attack: bool = false  # Влияет на атаку

func _init(p_type: PartType = PartType.TORSO, pos: Vector3 = Vector3.ZERO):
	part_type = p_type
	position = pos
	
	match p_type:
		PartType.HEAD:
			critical = true
			affects_movement = false
			affects_attack = false
		PartType.TORSO:
			critical = false
			affects_movement = false
			affects_attack = false
		PartType.LEFT_ARM, PartType.RIGHT_ARM:
			critical = false
			affects_movement = false
			affects_attack = true
		PartType.LEFT_LEG, PartType.RIGHT_LEG:
			critical = false
			affects_movement = true
			affects_attack = false

