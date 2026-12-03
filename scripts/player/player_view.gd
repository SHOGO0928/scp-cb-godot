extends Camera3D
class_name PlayerView
# The camera that is drawn. The logic moves player.camera on the 60 Hz tick; this one stands, on every drawn frame, between the
# poses player.camera had on the last two ticks. Mouse turns go into both poses, so the interpolation never delays them.
# player.camera stays the one the game reads and sets (sight, picks, fov, far, compositor); this copies it.

const SNAP_DISTANCE := 1.0   # a longer move in one tick is a teleport

var _eye: Camera3D
var _from := Transform3D.IDENTITY
var _to := Transform3D.IDENTITY
var _fov_from := 0.0
var _fov_to := 0.0
var _snap := true
var _was_paused := false

func follow(eye: Camera3D) -> void:
	_eye = eye
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100            # after the player's mouse look
	process_physics_priority = 1000   # after everything that moves the player or the camera on the tick
	keep_aspect = eye.keep_aspect
	_take_pose()

func snap() -> void:
	_snap = true

# A sky box stands round the camera. Shown again, or after a teleport, it is drawn there at once.
func carry(sky: Node3D) -> void:
	var jumped := not sky.visible or sky.global_position.distance_to(_eye.global_position) > SNAP_DISTANCE
	sky.visible = true
	sky.global_position = _eye.global_position
	if jumped:
		sky.reset_physics_interpolation()

func turn(yaw: float, pitch: float) -> void:
	_from.basis = _turned(_from.basis, yaw, pitch)
	_to.basis = _turned(_to.basis, yaw, pitch)

func _turned(basis_before: Basis, yaw: float, pitch: float) -> Basis:
	var angles := basis_before.get_euler()
	return Basis.from_euler(Vector3(angles.x + pitch, angles.y + yaw, angles.z))

func _take_pose() -> void:
	_from = _eye.global_transform
	_to = _from
	_fov_from = _eye.fov
	_fov_to = _fov_from

func _physics_process(_delta: float) -> void:
	if get_tree().paused:
		return
	var now := _eye.global_transform
	if _snap or now.origin.distance_to(_to.origin) > SNAP_DISTANCE:
		_take_pose()
	_snap = false
	_from = _to
	_to = now
	_fov_from = _fov_to
	_fov_to = _eye.fov

func _process(_delta: float) -> void:
	# a menu can move the camera while the tree is paused (the keypad), and puts it back when it closes
	var paused := get_tree().paused
	if paused or _was_paused:
		_take_pose()
	_was_paused = paused
	var fraction := Engine.get_physics_interpolation_fraction()
	global_transform = _from.interpolate_with(_to, fraction)
	fov = lerpf(_fov_from, _fov_to, fraction)
	near = _eye.near
	far = _eye.far
	cull_mask = _eye.cull_mask
	if environment != _eye.environment:
		environment = _eye.environment
	if compositor != _eye.compositor:
		compositor = _eye.compositor
	if not current and get_viewport().get_camera_3d() == _eye:
		make_current()
