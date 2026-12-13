extends RefCounted

const Definition = preload("res://scripts/collectible_definition.gd")
const Recipe = preload("res://scripts/interaction_recipe.gd")
const Beat = preload("res://scripts/interaction_beat.gd")

static func recipe_for(item: Definition) -> Recipe:
    var recipe: Recipe = item.custom_sequence.duplicate() if item.custom_sequence else Recipe.new()
    recipe.id = item.id
    recipe.facing = item.facing
    recipe.approach_x = item.interaction_position.x
    if item.custom_sequence:
        return recipe
    var prefix: String
    match item.category:
        Definition.Category.SATCHEL_SMALL: prefix = "seal"
        Definition.Category.SATCHEL_MEDIUM: prefix = "medium"
        Definition.Category.FLAT_SATCHEL: prefix = "flat"
        Definition.Category.ARTWORK: prefix = "artwork"
    recipe.beats = [
        beat(prefix+"_reach",3,&"hand_contact"),
        beat(prefix+"_open",2,&"storage_opened"),
        beat(prefix+"_stow",5,&"item_stored"),
        beat(prefix+"_close",4,&"inventory_committed"),
    ]
    if not item.inspection_animation.is_empty():
        recipe.beats.append(beat(item.inspection_animation,-1,&""))
    return recipe

static func beat(clip: StringName, frame: int, cue: StringName) -> Beat:
    var phase := Beat.new()
    phase.animation = clip
    phase.contact_frame = frame
    phase.object_cue = cue
    return phase
