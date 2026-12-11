extends CharacterBody3D

const RUN_SPEED = 5.0
const RUN_ACCEL = 10.0
const MAX_SPEED = 12.0
const JUMP_SPEED = 4.5
const MOUSE_SENSITIVITY = 0.004
const SPEED_TO_JUMP_INFLUENCE = 0.3 # how much does your current speed influence the resultant speed of a kickjump
const JUMP_SPEED_INCREASE_WEIGHT = 0.25

var _prone: bool
var _pitch: float
var _speed: float

var _air_control_fac: float # between 0 and 1, where 0 means no air control (for right after wall kicks)

func _ready() -> void:
	
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var target_speed: float
	
	if direction:
		target_speed = max(_speed, RUN_SPEED)
	else:
		target_speed = 0
	
	_speed = lerp(_speed, target_speed, RUN_ACCEL * delta)
	
	if _prone:
		$Collider.shape.height = lerp($Collider.shape.height, 1.0, 10.0 * delta)
		$Collider.position.y = lerp($Collider.position.y, 1.5, 10.0 * delta)
		$KickAnimator.play("start")
	else:
		$Collider.shape.height = lerp($Collider.shape.height, 2.0, 10.0 * delta)
		$Collider.position.y = lerp($Collider.position.y, 1.0, 10.0 * delta)
		$KickAnimator.play("end")
	
	$CameraRoot.fov = lerp($CameraRoot.fov, 90.0, 10.0 * delta)
	
	print("Speed: ", _speed)
	
	# determining planar velocity from input direction and current speed
	var planar := Vector3(velocity.x, 0.0, velocity.z)
	
	if planar.dot(direction) > 0.0:
		planar = planar.normalized().slerp(direction, RUN_ACCEL * delta) * _speed
	else:
		planar = planar.lerp(direction * _speed, RUN_ACCEL * delta)
	
	velocity.x = planar.x
	velocity.z = planar.z

	move_and_slide()

func _input(event: InputEvent) -> void:
	
	if event.is_action_pressed("jump"):
		
		_prone = true
		
		if $CameraRoot/KickoffRay.is_colliding() or is_on_floor():
			
			var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
			var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
			
			# jumping make your speed go closer and closer to the max speed by some const factor
			_speed = lerpf(_speed, MAX_SPEED, JUMP_SPEED_INCREASE_WEIGHT)
			
			# rotate xz velocity towards normal, unless it's straight up then use move direction
			if $CameraRoot/KickoffRay.is_colliding() and $CameraRoot/KickoffRay.get_collision_normal() != Vector3.UP:
				velocity = $CameraRoot/KickoffRay.get_collision_normal() * _speed + Vector3.UP * JUMP_SPEED
			else:
				velocity.y = _speed * SPEED_TO_JUMP_INFLUENCE + JUMP_SPEED
				if direction:
					velocity.x = direction.x * _speed
					velocity.z = direction.z * _speed
			
			$CameraRoot.fov = 90.0 + 20.0 * (_speed - RUN_SPEED) / (MAX_SPEED - RUN_SPEED)
		
	elif event.is_action_released("jump"):
		
		_prone = false
	
	if event.is_action_pressed("pause"):
		
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE\
							if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED\
						else Input.MOUSE_MODE_CAPTURED
	
	elif event is InputEventMouseMotion:
		
		_pitch -= event.screen_relative.y * MOUSE_SENSITIVITY
		_pitch = clamp(_pitch, -PI / 2.0, PI / 2.0)
		
		$CameraRoot.rotation.x = _pitch
		
		rotate_y(-event.screen_relative.x * MOUSE_SENSITIVITY)
