extends RefCounted
class_name FramePacing
# How even the drawn motion is: the player walks and the mouse turns the view at a steady rate, and every drawn frame's camera
# pose and wall time are recorded. A pose equal to the previous frame's is a frame the display gained nothing from.

var _player: CharacterBody3D
var _turn_rate := 0.0
var _last_usec := 0
var _tick_start := 0
var _last_pose := Transform3D.IDENTITY
var _frame_ms: Array[float] = []
var _tick_ms: Array[float] = []
var _yaw_steps: Array[float] = []
var _same_pose := 0
var _same_position := 0
var _same_rotation := 0

func measure(player: CharacterBody3D, seconds: float, turn_rate: float, walk: bool) -> Dictionary:
	_player = player
	_turn_rate = turn_rate
	var tree := player.get_tree()
	if walk:
		Input.action_press("move_forward")
	tree.physics_frame.connect(_on_physics_frame)
	tree.process_frame.connect(_on_process_frame)
	RenderingServer.frame_pre_draw.connect(_on_draw)
	await tree.create_timer(seconds).timeout
	RenderingServer.frame_pre_draw.disconnect(_on_draw)
	tree.process_frame.disconnect(_on_process_frame)
	tree.physics_frame.disconnect(_on_physics_frame)
	if walk:
		Input.action_release("move_forward")
	return _summary()

func _on_physics_frame() -> void:
	if _tick_start == 0:
		_tick_start = Time.get_ticks_usec()

func _on_process_frame() -> void:
	if _tick_start != 0:
		_tick_ms.append((Time.get_ticks_usec() - _tick_start) / 1000.0)
		_tick_start = 0
	_player._mouse_raw.x += _turn_rate * _player.get_process_delta_time()

func _on_draw() -> void:
	var camera := _player.get_viewport().get_camera_3d()
	if camera == null:
		return
	var now := Time.get_ticks_usec()
	var pose := camera.global_transform
	if _last_usec != 0:
		_frame_ms.append((now - _last_usec) / 1000.0)
		_same_pose += int(pose == _last_pose)
		_same_position += int(pose.origin == _last_pose.origin)
		_same_rotation += int(pose.basis == _last_pose.basis)
		_yaw_steps.append(absf(angle_difference(_last_pose.basis.get_euler().y, pose.basis.get_euler().y)))
	_last_usec = now
	_last_pose = pose

func _summary() -> Dictionary:
	var frames := maxi(_frame_ms.size(), 1)
	var total := 0.0
	for ms in _frame_ms:
		total += ms
	return {
		"frames": _frame_ms.size(), "fps": snappedf(1000.0 * frames / maxf(total, 0.001), 0.1),
		"frame_ms": _spread(_frame_ms), "tick_ms": _spread(_tick_ms), "ticks": _tick_ms.size(),
		"same_pose_pct": snappedf(100.0 * _same_pose / frames, 0.1),
		"same_position_pct": snappedf(100.0 * _same_position / frames, 0.1),
		"same_rotation_pct": snappedf(100.0 * _same_rotation / frames, 0.1),
		"yaw_step_variation": snappedf(_variation(_yaw_steps), 0.01),
	}

func _spread(values: Array[float]) -> Dictionary:
	if values.is_empty():
		return {}
	var sorted := values.duplicate()
	sorted.sort()
	var total := 0.0
	for v in sorted:
		total += v
	var at := func(fraction: float) -> float: return snappedf(sorted[mini(int(sorted.size() * fraction), sorted.size() - 1)], 0.01)
	return {"avg": snappedf(total / sorted.size(), 0.01), "p50": at.call(0.5), "p95": at.call(0.95), "p99": at.call(0.99), "max": at.call(1.0)}

# Standard deviation over mean: 0 when the view turns by the same angle on every frame.
func _variation(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var mean := 0.0
	for v in values:
		mean += v
	mean /= values.size()
	var square := 0.0
	for v in values:
		square += (v - mean) * (v - mean)
	return sqrt(square / values.size()) / mean if mean > 0.0 else 0.0
