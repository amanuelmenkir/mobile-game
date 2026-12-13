extends Resource
## Optional per-target authoring overrides. Keep Automatic for state-dependent actions.
@export var target_id: StringName
@export_enum("Automatic","pickup","inspect","up","down","operate","hide","exit","cross") var action := 0
@export var icon: Texture2D
@export var priority := 0
@export_range(12,180,1) var radius := 65.0
enum Trigger { BOTH, PROXIMITY, SELECTION }
@export var trigger := Trigger.BOTH
