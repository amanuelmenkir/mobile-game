extends Resource
## Dialogue for one enemy type. IDs should remain stable across encounters.

@export var enemy_id: StringName
@export var display_name: String
@export var capture_dialogue: PackedStringArray
@export var defeat_dialogue: PackedStringArray

func pick_capture_line(previous: String) -> String:
    var choices := unique_lines(capture_dialogue)
    if choices.is_empty():
        choices = unique_lines(defeat_dialogue)
    if choices.size() > 1:
        choices.erase(previous)
    if choices.is_empty():
        return ""
    return choices.pick_random()

func unique_lines(source: PackedStringArray) -> Array[String]:
    var lines: Array[String] = []
    for entry in source:
        var line := entry.strip_edges()
        if not line.is_empty() and not lines.has(line):
            lines.append(line)
    return lines
