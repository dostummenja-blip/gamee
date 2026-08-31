extends CharacterBody3D

## ─────────────────────────────────────────────────────────
## PLAYER CONTROLLER
## Movement, triple-tap-space-to-run, jump, and camera-relative
## direction. Drop this on a CharacterBody3D. Swap the capsule
## mesh for a real rigged model later — this script doesn't care
## what the visual is, it only cares about the AnimationTree.
## ─────────────────────────────────────────────────────────

@export var walk_speed: float = 3.5
@export var run_speed: float = 7.0
@export var acceleration: float = 10.0
@export var friction: float = 12.0
@export var jump_velocity: float = 4.5
@export var rotation_speed: float = 10.0

## How fast the player must hit space 3x to trigger run.
## Lower = stricter (must be faster), higher = more lenient.
@export var triple_tap_window: float = 0.5

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var is_running: bool = false
var _tap_count: int = 0
var _tap_timer: float = 0.0

@onready var camera_pivot: Node3D = get_node_or_null("../CameraPivot")
@onready var anim_tree: AnimationTree = get_node_or_null("AnimationTree")

func _physics_process(delta: float) -> void:
	_handle_run_tap_timer(delta)
	_apply_gravity(delta)
	_handle_jump()
	_handle_movement(delta)
	move_and_slide()
	_update_animation_state()


func _handle_run_tap_timer(delta: float) -> void:
	# Counts down the window between space taps. If the window
	# expires before 3 taps land, the counter resets to 0.
	if _tap_count > 0:
		_tap_timer -= delta
		if _tap_timer <= 0.0:
			_tap_count = 0


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta


func _handle_jump() -> void:
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity


func _handle_movement(delta: float) -> void:
	# Raw input direction from WASD / arrow keys.
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")

	# Make movement camera-relative so "forward" is always
	# "away from camera," like a third-person GTA-style game.
	var direction: Vector3 = Vector3.ZERO
	if camera_pivot:
		var cam_basis: Basis = camera_pivot.global_transform.basis
		direction = (cam_basis.x * input_dir.x) + (cam_basis.z * input_dir.y)
	else:
		direction = Vector3(input_dir.x, 0, input_dir.y)
	direction.y = 0
	direction = direction.normalized()

	var target_speed: float = run_speed if is_running else walk_speed

	if direction.length() > 0.1:
		var target_velocity: Vector3 = direction * target_speed
		velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
		velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)

		# Rotate the character to face movement direction smoothly.
		var target_angle: float = atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, rotation_speed * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)
		# No input means no running state — running only continues
		# while you're actively holding a movement direction.
		is_running = false
		_tap_count = 0


## Called by _unhandled_input below when space is pressed.
## On the 3rd tap within the window, running turns on.
## Running turns back off automatically once movement stops
## (see _handle_movement) or you can add a toggle-off key here.
func _register_space_tap() -> void:
	_tap_count += 1
	_tap_timer = triple_tap_window

	if _tap_count >= 3:
		is_running = true
		_tap_count = 0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("run_tap"):
		_register_space_tap()
	if event.is_action_pressed("punch"):
		_trigger_punch()


## Fires the punch OneShot node in the AnimationTree. The OneShot
## itself handles fade in/out and returning control to whatever
## was playing before (locomotion or jump) once the clip finishes
## — see the "punch_oneshot" node in player.tscn's BlendTree.
func _trigger_punch() -> void:
	if not anim_tree:
		return
	anim_tree.set("parameters/punch_oneshot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func _update_animation_state() -> void:
	if not anim_tree:
		return

	var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
	var speed_ratio: float = 0.0
	if horizontal_speed > 0.1:
		speed_ratio = clamp(horizontal_speed / run_speed, 0.0, 1.0)

	# These parameter paths match the AnimationTree BlendTree setup
	# described in the setup guide — a 1D BlendSpace1D node named
	# "locomotion" blending idle -> walk -> run by speed_ratio (0-1),
	# plus a jump condition feeding a transition.
	anim_tree.set("parameters/locomotion/blend_position", speed_ratio)
	anim_tree.set("parameters/conditions/is_jumping", not is_on_floor())
	anim_tree.set("parameters/conditions/is_running", is_running)
