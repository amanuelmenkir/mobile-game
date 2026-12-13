extends Node
## Resolves authored collectibles and owns their world/inventory transaction.
const Definition = preload("res://scripts/collectible_definition.gd")

signal lifecycle(event: StringName, id: StringName)
signal collected(item: Definition)

@export var definitions: Array[Definition] = []
@export var handling_path: NodePath
@export var area_root_path: NodePath

var inventory: Dictionary[StringName, Definition] = {}
var pending: Definition
var pending_removed := false
var stored := false

@onready var handling := get_node(handling_path)
@onready var area_root := get_node(area_root_path)

func definition(id: StringName) -> Definition:
    for item in definitions:
        if item.id == id:
            return item
    return null

func at_point(point: Vector2) -> Definition:
    for item in definitions:
        if item.hit_area.has_point(point):
            return item
    return null

func sprite_for(item: Definition) -> Sprite2D:
    return area_root.get_node(item.world_sprite) as Sprite2D

func start(id: StringName) -> void:
    cancel()
    var item := definition(id)
    if item == null or inventory.has(id):
        return
    pending = item
    lifecycle.emit(&"interaction_started", id)

func contact(id: StringName, cue: StringName) -> void:
    if pending == null or pending.id != id:
        return
    if cue == &"hand_contact" and not handling.has_item():
        handling.take(sprite_for(pending).texture, pending.hand_offset, pending.item_scale, pending.insertion_scale)
        lifecycle.emit(&"hand_contact", id)
        lifecycle.emit(&"item_attached", id)
    if cue == pending.world_removal_event and handling.has_item() and not pending_removed:
        pending_removed = true
        sprite_for(pending).hide()
        lifecycle.emit(&"world_item_removed", id)
    if cue == &"storage_opened":
        lifecycle.emit(cue, id)
    if cue == &"item_stored" and handling.has_item() and not stored:
        handling.conceal_in_pouch()
        stored = true
        lifecycle.emit(cue, id)
    if cue == pending.inventory_commit_event and not inventory.has(id) and stored:
        inventory[id] = pending
        handling.stow()
        if not pending_removed:
            pending_removed = true
            sprite_for(pending).hide()
            lifecycle.emit(&"world_item_removed", id)
        lifecycle.emit(&"inventory_committed", id)
        collected.emit(pending)

func complete(id: StringName) -> void:
    if pending == null or pending.id != id:
        return
    if inventory.has(id):
        lifecycle.emit(&"interaction_completed", id)
    cancel()

func cancel() -> void:
    if pending == null:
        return
    if not inventory.has(pending.id):
        sprite_for(pending).show()
    handling.stow()
    pending = null
    pending_removed = false
    stored = false

func reset() -> void:
    cancel()
    inventory.clear()
    handling.clear()
    for item in definitions:
        sprite_for(item).show()
