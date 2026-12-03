extends Node
class_name InterpolationGuard
# The engine draws a moving node between its last two ticks, so an NPC that teleports would streak across the map for a frame
# or two. At the end of each tick every NPC that went farther than any of them can walk is drawn where it is at once.

const NPC_GROUPS := ["scp049", "scp0492", "scp066", "scp096", "scp106", "scp1499", "scp372", "scp513_1", "scp860", "scp939", "scp966",
	"scp008z", "mtf", "human_npc", "apache", "tentacle", "scp1123_officer", "scp035_host"]
const TELEPORT_DISTANCE := 0.4

var _last: Dictionary[int, Vector3] = {}

func _ready() -> void:
	process_physics_priority = 1000

func _physics_process(_delta: float) -> void:
	var seen: Dictionary[int, Vector3] = {}
	for group in NPC_GROUPS:
		for node: Node3D in get_tree().get_nodes_in_group(group):
			var id := node.get_instance_id()
			var at := node.global_position
			if _last.has(id) and _last[id].distance_to(at) > TELEPORT_DISTANCE:
				node.reset_physics_interpolation()
			seen[id] = at
	_last = seen
