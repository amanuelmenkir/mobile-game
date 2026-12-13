extends RefCounted
## A group earns a single stamp when every member has been secured.
var groups: Dictionary
var found := {}
var earned := {}

func _init(definitions: Dictionary) -> void:
    groups = definitions

func count(group: String) -> int:
    var total := 0
    for item in groups[group]:
        total += int(found.has(item))
    return total

func discover(item: String) -> String:
    if found.has(item):
        return ""
    found[item] = true
    for group in groups:
        if item in groups[group] and count(group) == groups[group].size():
            earned[group] = true
            return group
    return ""
