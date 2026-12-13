extends Node

const Definition = preload("res://scripts/objective_definition.gd")
signal changed(id: StringName)
signal reset

@export var definitions: Array[Definition] = []
var completed: Dictionary[StringName, bool] = {}

func complete(id: StringName) -> void:
    if completed.has(id):
        return
    for objective in definitions:
        if objective.id == id:
            completed[id] = true
            changed.emit(id)
            return

func clear() -> void:
    completed.clear()
    reset.emit()
