extends RefCounted
## Use stable keys so checkpoint restoration includes inspection, repair, and use.
enum Outcome { MISSING_PART, REPAIRED, ACTIVATED }
var part: String
var inspected: String
var repaired: String
var activated: String

func _init(part_id: String, inspected_id: String, repaired_id: String, activated_id: String) -> void:
    part = part_id
    inspected = inspected_id
    repaired = repaired_id
    activated = activated_id

func use(flags: Dictionary) -> Outcome:
    if flags.has(repaired):
        flags[activated] = true
        return Outcome.ACTIVATED
    if flags.has(part):
        flags[repaired] = true
        return Outcome.REPAIRED
    flags[inspected] = true
    return Outcome.MISSING_PART
