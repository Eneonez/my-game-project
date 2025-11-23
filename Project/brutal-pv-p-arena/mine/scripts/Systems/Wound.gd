extends Resource
class_name Wound

## Рана на теле персонажа

enum WoundType {
	CUT,      # Порез
	STAB,     # Колотая рана
	BRUISE,   # Синяк
	FRACTURE  # Перелом
}

@export var body_part: BodyPart.PartType
@export var wound_type: WoundType
@export var position: Vector3  # Позиция раны на модели
@export var severity: float = 1.0  # Серьезность (0.0 - 1.0)
@export var bleeding_rate: float = 0.0  # Скорость кровотечения
@export var is_bleeding: bool = false
@export var time_created: float = 0.0

func _init(bp: BodyPart.PartType = BodyPart.PartType.TORSO, wt: WoundType = WoundType.CUT, pos: Vector3 = Vector3.ZERO, sev: float = 0.5):
	body_part = bp
	wound_type = wt
	position = pos
	severity = sev
	time_created = Time.get_ticks_msec() / 1000.0
	
	if wt == WoundType.STAB or wt == WoundType.CUT:
		is_bleeding = true
		bleeding_rate = sev * 0.1

