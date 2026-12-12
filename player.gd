extends CharacterBody3D
class_name Player

const WALK_ACCEL = 8.0
const WALK_SPEED = 3.5

const RUN_ACCEL = 1.2
const RUN_SPEED = 10.0

const JUMP_SPEED = 5.5
const MOUSE_SENSITIVITY = 0.004

var _pitch: float
var _anim_t: float

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func kick_enemy(enemy: Node3D):
	print("kicked: ", enemy)

func _physics_process(delta: float) -> void:
	
	# gravity
	velocity += get_gravity() * delta
	
	# accelerate towards input direction
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var planar := Vector3(velocity.x, 0.0, velocity.z)
	
	var running_fac: float = clamp(planar.normalized().dot(direction), 0.0, 1.0) * clamp((planar.length() + 0.5 - WALK_SPEED) / (RUN_SPEED - WALK_SPEED), 0.0, 1.0)
	
	if input_dir:
		if running_fac > 0.0:
			planar = planar.slerp(direction * RUN_SPEED, RUN_ACCEL * delta)
		else:
			planar = planar.lerp(direction * WALK_SPEED, WALK_ACCEL * delta)
	elif is_on_floor():
		planar = planar.lerp(Vector3.ZERO, WALK_ACCEL * delta)
	
	velocity.x = planar.x
	velocity.z = planar.z
	
	# slide on slopes
	var prev_velocity = velocity
	move_and_slide()
	velocity = prev_velocity - prev_velocity.dot(get_floor_normal()) * get_floor_normal()
	
	# visual stuff
	var speed_fac: float = min(1.0, max(0.0, Vector2(velocity.x, velocity.z).length()) / RUN_SPEED)
	
	$CameraRoot.fov = lerp($CameraRoot.fov, 90.0 + 40.0 * speed_fac, 5.0 * delta)
	$SpeedLabel.text = str("Speed: ", snapped(planar.length(), 0.1))
	
	# visually lean into turns, putting hands down on ground and stuff
	var turning := transform.basis.x.dot(planar.normalized()) * speed_fac * running_fac
	
	$HandLeft.offset_transform_position_ratio.x = turning * 0.24
	$HandLeft.offset_transform_position_ratio.y = 0.4 - turning * (0.3 if turning < 0.0 else 0.1)
	$HandLeft.offset_transform_rotation = min(0.0, turning * 0.8)
	
	$HandRight.offset_transform_position_ratio.x = turning * 0.24
	$HandRight.offset_transform_position_ratio.y = 0.4 + turning * (0.3 if turning > 0.0 else 0.1)
	$HandRight.offset_transform_rotation = max(0.0, turning * 0.8)
	
	$CameraRoot.rotation.z = turning * 0.2
	
	# animate camera root with run bobbing
	_anim_t += delta * speed_fac
	
	if is_on_floor() and input_dir:
		$CameraRoot.position.y = 1.5 + sin(_anim_t * 30.0) * 0.08
	else:
		$CameraRoot.position.y = lerp($CameraRoot.position.y, 1.5, 5.0 * delta)
	
	# animate hands with up-down
	$HandLeft.offset_transform_position_ratio.y  += sin(_anim_t * 15.0) * speed_fac * 0.15 * min(1.0, 1.0 + turning * 2.0)
	$HandRight.offset_transform_position_ratio.y -= sin(_anim_t * 15.0) * speed_fac * 0.15 * min(1.0, 1.0 - turning * 2.0)

func _input(event: InputEvent) -> void:
	
	if event.is_action_pressed("jump"):
		
		velocity.y += JUMP_SPEED
	
	if event.is_action_pressed("pause"):
		
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE\
							if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED\
						else Input.MOUSE_MODE_CAPTURED
	
	elif event is InputEventMouseMotion:
		
		_pitch -= event.screen_relative.y * MOUSE_SENSITIVITY
		_pitch = clamp(_pitch, -PI / 2.0, PI / 2.0)
		
		$CameraRoot.rotation.x = _pitch
		
		rotate_y(-event.screen_relative.x * MOUSE_SENSITIVITY)
