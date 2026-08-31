extends Control

## ─────────────────────────────────────────────────────────
## TOUCH CONTROLS
## Left-side virtual joystick drives move_left/move_right/
## move_forward/move_back as ANALOG (via Input.action_press with
## a strength value, so CharacterBody3D's Input.get_vector still
## gets smooth analog magnitude instead of just 0/1 digital taps).
## Right-side buttons (Jump / Run / Punch) call action_press /
## action_release on the SAME action names player.gd already
## reads -- no changes needed on the physics/animation side for
## touch to work identically to keyboard.
## ─────────────────────────────────────────────────────────

@onready var joystick_base: TextureRect = $LeftSide/JoystickBase
@onready var joystick_knob: TextureRect = $LeftSide/JoystickBase/JoystickKnob
@onready var jump_button: TouchScreenButton = $RightSide/JumpButton
@onready var run_button: TouchScreenButton = $RightSide/RunButton
@onready var punch_button: TouchScreenButton = $RightSide/PunchButton

var _joystick_touch_index: int = -1
var _joystick_origin: Vector2 = Vector2.ZERO
var _joystick_max_radius: float = 60.0

## Tracks which analog directions are currently "pressed" so we
## only call action_release once per actual state change, instead
## of spamming it every frame the joystick is centered.
var _active_directions: Dictionary = {
	"move_left": false, "move_right": false,
	"move_forward": false, "move_back": false,
}


func _ready() -> void:
	# TouchScreenButton nodes fire their own pressed/released
	# signals; wire jump/punch straight through. Run is a TOGGLE
	# here on mobile rather than the desktop triple-tap-space
	# pattern, since triple-tapping a touch button reliably is
	# miserable UX -- see BUILD_NOTES.md "Run control differs
	# between input methods, on purpose."
	jump_button.pressed.connect(func(): Input.action_press("jump"))
	jump_button.released.connect(func(): Input.action_release("jump"))
	punch_button.pressed.connect(func(): Input.action_press("punch"))
	punch_button.released.connect(func(): Input.action_release("punch"))
	run_button.pressed.connect(_on_run_button_pressed)


func _on_run_button_pressed() -> void:
	# Simulates the same 3-tap-within-window pattern player.gd
	# already listens for via _register_space_tap(), by firing the
	# run_tap action 3 times almost instantly. This keeps
	# player.gd completely untouched -- touch input just drives
	# the existing input action, same as keyboard does.
	for i in range(3):
		Input.action_press("run_tap")
		await get_tree().create_timer(0.02).timeout
		Input.action_release("run_tap")


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)


func _handle_touch(event: InputEventScreenTouch) -> void:
	var local_pos: Vector2 = joystick_base.get_global_rect().get_center()
	var touch_pos: Vector2 = event.position

	if event.pressed:
		# Only claim this touch for the joystick if it starts
		# within the left half of the screen and no other touch
		# already owns the joystick.
		if _joystick_touch_index == -1 and touch_pos.x < get_viewport_rect().size.x * 0.5:
			_joystick_touch_index = event.index
			_joystick_origin = local_pos
			_update_joystick_visual(touch_pos)
	else:
		if event.index == _joystick_touch_index:
			_joystick_touch_index = -1
			_reset_joystick()


func _handle_drag(event: InputEventScreenDrag) -> void:
	if event.index == _joystick_touch_index:
		_update_joystick_visual(event.position)


func _update_joystick_visual(touch_pos: Vector2) -> void:
	var offset: Vector2 = touch_pos - _joystick_origin
	var clamped_offset: Vector2 = offset.limit_length(_joystick_max_radius)
	joystick_knob.position = clamped_offset - (joystick_knob.size * 0.5)

	# Normalize to -1..1 per axis for analog strength.
	var normalized: Vector2 = clamped_offset / _joystick_max_radius
	_apply_direction("move_right", "move_left", normalized.x)
	_apply_direction("move_back", "move_forward", normalized.y)


func _apply_direction(positive_action: String, negative_action: String, value: float) -> void:
	# value > 0 -> positive_action pressed with that strength.
	# value < 0 -> negative_action pressed with abs(value) strength.
	# Deadzone matches the InputMap deadzone (0.2) set in
	# project.godot so touch and keyboard feel consistent.
	const DEADZONE: float = 0.2

	if value > DEADZONE:
		Input.action_press(positive_action, value)
		_active_directions[positive_action] = true
		_release_if_active(negative_action)
	elif value < -DEADZONE:
		Input.action_press(negative_action, -value)
		_active_directions[negative_action] = true
		_release_if_active(positive_action)
	else:
		_release_if_active(positive_action)
		_release_if_active(negative_action)


## Releases an action only if our own tracking says we pressed it.
## Godot's action_release is a safe no-op on an already-released
## action either way, but the tracked-state check is what lets us
## correctly answer "is anything currently held" elsewhere without
## re-deriving it from Input's internal state.
func _release_if_active(action: String) -> void:
	if _active_directions.get(action, false):
		Input.action_release(action)
		_active_directions[action] = false


func _reset_joystick() -> void:
	joystick_knob.position = -(joystick_knob.size * 0.5)
	for action in _active_directions.keys():
		Input.action_release(action)
		_active_directions[action] = false
