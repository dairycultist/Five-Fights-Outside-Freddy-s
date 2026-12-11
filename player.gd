extends CharacterBody3D

const RUN_SPEED = 5.0
const RUN_ACCEL = 10.0
const MAX_SPEED = 12.0
const JUMP_SPEED = 4.5
const MOUSE_SENSITIVITY = 0.004

var _prone: bool
var _pitch: float

func _ready() -> void:
	
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var target_speed: float = max(Vector2(velocity.x, velocity.z).length(), RUN_SPEED)
	
	print(Vector2(velocity.x, velocity.z).length())
	
	if _prone:
		$Collider.shape.height = lerp($Collider.shape.height, 1.0, 10.0 * delta)
		$Collider.position.y = lerp($Collider.position.y, 1.5, 10.0 * delta)
		$KickAnimator.play("start")
	else:
		$Collider.shape.height = lerp($Collider.shape.height, 2.0, 10.0 * delta)
		$Collider.position.y = lerp($Collider.position.y, 1.0, 10.0 * delta)
		$KickAnimator.play("end")
	
	$CameraRoot.fov = lerp($CameraRoot.fov, 90.0, 10.0 * delta)
	
	velocity.x = lerp(velocity.x, direction.x * target_speed, RUN_ACCEL * delta)
	velocity.z = lerp(velocity.z, direction.z * target_speed, RUN_ACCEL * delta)

	move_and_slide()

func _input(event: InputEvent) -> void:
	
	if event.is_action_pressed("jump"):
		
		_prone = true
		
		if is_on_floor():
			
			velocity.y = JUMP_SPEED
			
			# jump-dashes make your velocity go closer and closer to the max speed by some const factor
			var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
			var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
			var speed := Vector2(velocity.x, velocity.z).length()
			
			speed = lerp(speed, MAX_SPEED, 0.15)
			
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
			
			$CameraRoot.fov = 90.0 + 15.0 * speed / MAX_SPEED
	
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
