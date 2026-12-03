extends Node
class_name StreakWatch
# Finds interpolated nodes that jump in one tick while they are drawn: the engine draws them sliding across the gap. Each is a
# teleport that needs reset_physics_interpolation() (NPCs get theirs from InterpolationGuard).

const DISTANCE := 0.5

var found: Dictionary[String, float] = {}
var label := ""
var _last: Dictionary[int, Vector3] = {}
var _jumped: Array[Node3D] = []

func _ready() -> void:
	process_physics_priority = 2000   # after the guard's resets

func _physics_process(_delta: float) -> void:
	_jumped.clear()
	var seen: Dictionary[int, Vector3] = {}
	_collect(get_tree().root, seen)
	_last = seen

func _collect(node: Node, seen: Dictionary[int, Vector3]) -> void:
	if node is Node3D and not node.visible:
		return
	if node is VisualInstance3D and node.is_physics_interpolated():
		var id := node.get_instance_id()
		var at: Vector3 = node.global_position
		if _last.has(id) and _last[id].distance_to(at) > DISTANCE:
			_jumped.append(node)
		seen[id] = at
	for child in node.get_children():
		_collect(child, seen)

func _process(_delta: float) -> void:
	for node in _jumped:
		if is_instance_valid(node) and node.is_inside_tree():
			var off := node.get_global_transform_interpolated().origin.distance_to(node.global_position)
			if off > 0.05:
				var key := "%s  %s" % [label, node.get_path()]
				found[key] = maxf(found.get(key, 0.0), off)
