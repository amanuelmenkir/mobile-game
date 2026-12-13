extends Node2D
## Dedicated presentation layer for active handling cels. Normal cels already
## carry the closed satchel painted into their torso.
const HandlingProfile = preload("res://scripts/item_handling_profile.gd")
@export var profile: HandlingProfile

var grip_offset := Vector2.ZERO
var item_scale := Vector2.ONE
var insertion_scale := 1.0

@onready var off_fingers: Line2D = $OffhandFingers
@onready var off_hand: Marker2D = $OffHandAttachment
@onready var satchel_interior: Marker2D = $SatchelOpening/SatchelInterior
@onready var hand_attachment: Marker2D = $HandAttachment
@onready var satchel_opening: Marker2D = $SatchelOpening
@onready var laid_item: Sprite2D = $HandAttachment/Item
@onready var fingers: Line2D = $Fingers
@onready var back: Sprite2D = $PouchBack
@onready var front: Sprite2D = $PouchFront
@onready var flap: Sprite2D = $Flap

func has_item() -> bool:
    return laid_item.texture != null

func carrying() -> bool:
    return has_item() and laid_item.visible

func take(texture: Texture2D, offset := Vector2(-8,-1), scale_for_item := Vector2.ONE, scale_in_pouch := 1.0) -> void:
    grip_offset = offset
    item_scale = scale_for_item
    insertion_scale = scale_in_pouch
    laid_item.texture = texture
    laid_item.show()

func conceal_in_pouch() -> void:
    laid_item.hide()

func stow() -> void:
    laid_item.texture = null
    conceal_in_pouch()

func clear() -> void:
    stow()
    hide()

func present_cel(clip: StringName, frame: int, facing: int) -> void:
    scale = Vector2(facing, 1)
    var keys: Array = profile.tracks.get(String(clip), [])
    var active := not keys.is_empty()
    if not active:
        back.hide()
        front.hide()
        flap.hide()
        fingers.hide()
        off_fingers.hide()
        hide()
        return
    var key: Dictionary = keys[clampi(frame, 0, keys.size() - 1)]
    hand_attachment.position = key["hand"]
    off_hand.position = key["off_hand"]
    fingers.position = hand_attachment.position
    off_fingers.position = off_hand.position
    off_fingers.visible = carrying() and key.get("support_item", false)
    fingers.visible = carrying()
    var fit := lerpf(1.0, insertion_scale, key.get("insertion", 0.0))
    laid_item.position = grip_offset * fit
    laid_item.scale = item_scale * fit
    laid_item.rotation_degrees = key["turn"]
    satchel_opening.position = key["opening"]
    var body_turn: float = key["sway"]
    back.visible = key["pouch"]
    front.visible = back.visible
    flap.visible = back.visible
    back.position = satchel_opening.position
    front.position = satchel_opening.position
    flap.position = satchel_opening.position
    back.rotation_degrees = body_turn
    front.rotation_degrees = body_turn
    var opening_angle: float = key["flap"]
    flap.rotation_degrees = body_turn + opening_angle * 0.12
    flap.scale.y = cos(deg_to_rad(opening_angle * 1.55))
    show()
