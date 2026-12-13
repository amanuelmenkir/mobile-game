extends RefCounted
const WIDTH := 2640
const DECK := 304
const PASSAGE := 521
const RANGES := [Vector2(55,2570),Vector2(420,1560)]
const LADDERS := [475,1370]
const GROUPS := {"collection":["button","cup","whistle","coin"],"rescue":["raccoon"],"stash":["cache"]}
# The object origin is its painted centre. Items use a separate walking approach.
const OBJECTS := {
    "barrel":Vector2(205,278), "pin":Vector2(205,278),"cup":Vector2(161,281),
    "clue":Vector2(343,270),"button":Vector2(599,296),
    "drum":Vector2(784,481),"cleat":Vector2(935,492),"net":Vector2(1062,488),
    "board":Vector2(1168,482),"cache":Vector2(1168,482),
    "whistle":Vector2(1508,513),"cover":Vector2(1283,275),
    "purse":Vector2(1510,268),"lock":Vector2(2100,273),
    "coin":Vector2(2390,296),"exit":Vector2(2520,274)
}
const BELOW := ["drum","cleat","net","board","cache","whistle"]
const TREASURES := ["button","cup","whistle","coin","cache"]
static func available(id: String, flags: Dictionary) -> bool:
    if flags.has(id) and id in TREASURES + ["purse","pin"]:
        return false
    match id:
        "barrel": return not flags.has("barrel_open")
        "pin": return flags.has("barrel_open")
        "board": return not flags.has("board_open")
        "cache": return flags.has("board_open")
        "net": return not flags.has("raccoon")
    return true
