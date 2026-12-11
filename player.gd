extends CharacterBody3D
class_name Player

const RUN_ACCEL = 3.0
const MAX_SPEED = 8.0
const JUMP_SPEED = 5.5
const MOUSE_SENSITIVITY = 0.004

var _pitch: float
var _planar: Vector3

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
		
	if _planar.dot(direction) > 0.1:
		_planar = _planar.slerp(direction, RUN_ACCEL * delta)
	else:
		_planar = _planar.lerp(direction, RUN_ACCEL * delta)
	
	var target_speed: float = lerp(Vector3(velocity.x, 0, velocity.z).length(), MAX_SPEED if input_dir else 0.0, RUN_ACCEL * delta)
	
	velocity.x = _planar.x * target_speed
	velocity.z = _planar.z * target_speed
	
	# slide on slopes
	var prev_velocity = velocity
	move_and_slide()
	velocity = prev_velocity - prev_velocity.dot(get_floor_normal()) * get_floor_normal()
	
	var speed_fac: float = min(1.0, max(0.0, Vector2(velocity.x, velocity.z).length()) / (MAX_SPEED))
	
	$CameraRoot.fov = lerp($CameraRoot.fov, 90.0 + 30.0 * speed_fac, 5.0 * delta)
	$SpeedLabel.text = str("Speed: ", snapped(Vector2(velocity.x, velocity.z).length(), 0.1))
	
	# lean into turns
	var turning := transform.basis.x.dot(_planar) * 0.2 * speed_fac
	
	$HandLeft.offset_transform_position_ratio.x = turning * 1.2
	$HandLeft.offset_transform_position_ratio.y = 0.4 - turning * (1.4 if turning > 0.0 else 0.8)
	$HandLeft.offset_transform_rotation = min(0.0, turning * 4.0)
	
	$HandRight.offset_transform_position_ratio.x = turning * 1.2
	$HandRight.offset_transform_position_ratio.y = 0.4 + turning * (1.4 if turning < 0.0 else 0.8)
	$HandRight.offset_transform_rotation = max(0.0, turning * 4.0)
	
	$CameraRoot.rotation.z = turning
	
	# animate camera root with movement wobble
	#if is_on_floor() and input_dir:
		#$CameraRoot.position.y = 1.5 + sin(Time.get_ticks_msec() / (80.0 - 30.0 * speed_fac)) * 0.07
	#else:
		#$CameraRoot.position.y = lerp($CameraRoot.position.y, 1.5, 5.0 * delta)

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
