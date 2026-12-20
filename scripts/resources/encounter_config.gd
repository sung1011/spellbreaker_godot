class_name EncounterConfig
extends Resource
## Data-driven Boss Rush encounter definition stored as .tres resources under res://data/encounters/.

@export var encounter_key: String = ""
@export var mode_id: int = 0
@export var tag: String = "TRIAL"
@export var title: String = "Encounter"
@export var description: String = ""
@export var accent_color: Color = Color(0.32, 0.85, 1.0)
@export var mechanic_tags: PackedStringArray = PackedStringArray()
@export var mythic_note: String = ""
