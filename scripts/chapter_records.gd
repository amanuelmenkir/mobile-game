extends RefCounted

const PATH := "user://chapter_results.cfg"

static func record(path: String, chapter: StringName, earned: Array[StringName],
        treasures: Array[StringName], allowed: Array[StringName], abilities: Array[StringName] = [], ending := "") -> Error:
    var file := ConfigFile.new()
    file.load(path)
    var section := String(chapter)
    var previous := valid_ids(file.get_value(section, "best_achievements", []), allowed)
    if earned.size() > previous.size():
        previous = earned
        file.set_value(section, "best_treasures", treasures)
    file.set_value(section, "best_achievements", previous)
    var discoveries := valid_ids(file.get_value(section, "discoveries", previous), allowed)
    for id in earned:
        if not discoveries.has(id):
            discoveries.append(id)
    file.set_value(section, "discoveries", discoveries)
    file.set_value(section, "last_achievements", earned)
    file.set_value(section, "last_treasures", treasures)
    var permanent: Array = file.get_value("adventure", "abilities", [])
    for ability in abilities:
        if ability not in permanent:
            permanent.append(ability)
    file.set_value("adventure", "abilities", permanent)
    if ending in ["restore", "claim"]:
        file.set_value("adventure", "ending", ending)
    return file.save(path)

static func best_count(path: String, chapter: StringName, allowed: Array[StringName]) -> int:
    var file := ConfigFile.new()
    file.load(path)
    return valid_ids(file.get_value(String(chapter), "best_achievements", []), allowed).size()

static func valid_ids(values: Array, allowed: Array[StringName]) -> Array[StringName]:
    var unique: Array[StringName] = []
    for id in values:
        if allowed.has(id) and not unique.has(id):
            unique.append(id)
    return unique
