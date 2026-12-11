extends CharacterBody3D
class_name Player

const RUN_SPEED = 3.5
const RUN_ACCEL = 10.0
const SLIDE_ACCEL = 1.0
const MAX_SPEED = 8.0
const JUMP_SPEED = 5.5
const MOUSE_SENSITIVITY = 0.004
const JUMP_SPEED_INCREASE_WEIGHT = 0.35 # when you jump, how much should the speed increase (lerp)
const KICKOFF_SPEED_JUMP_WEIGHT = 0.4 # when you kickoff, how much extra jump height do you get from speed (lerp)

# maybe proning should take a second to come out of to prevent instant direction-changing after a kick,
# incentivizing smart kicking

var _prone: bool
var _pitch: float
var _speed: float
var _punch_cooldown: float
var _charge_fac: float # between 0,1; at 1 the hands are reddest, the sizzling sound is loudest, and kick damage is highest

func _ready() -> void:
	
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func kick_enemy(enemy: Node3D):
	print("kicked: ", enemy)

func punch_enemy(enemy: Node3D):
	print("punched: ", enemy)

func _physics_process(delta: float) -> void:
	
	# punching stuff
	if $PunchAnimator.current_animation == "whiff":
		
		if not $PunchAnimator.is_playing():
			$PunchAnimator.play("idle", 0.02)
	else:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			
			if $CameraRoot/PunchRay.is_colliding() and $CameraRoot/PunchRay.get_collider() is Enemy:
				$PunchAnimator.play("punch")
				_charge_fac = move_toward(_charge_fac, 1.0, 0.3 * delta)
				_punch_cooldown -= delta
				if _punch_cooldown < 0.0:
					_punch_cooldown = 0.2
					punch_enemy($CameraRoot/PunchRay.get_collider())
			else:
				$PunchAnimator.play("whiff")
				_charge_fac = 0.0
		else:
			$PunchAnimator.play("idle", 0.1)
			_charge_fac = move_toward(_charge_fac, 0.0, 0.1 * delta)
	
	$HandLeft.modulate.g = 1.0 - _charge_fac
	$HandLeft.modulate.b = 1.0 - _charge_fac
	$HandRight.modulate.g = 1.0 - _charge_fac
	$HandRight.modulate.b = 1.0 - _charge_fac
	$Feet.modulate.g = 1.0 - _charge_fac
	$Feet.modulate.b = 1.0 - _charge_fac
	
	# moving stuff
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	
	velocity += get_gravity() * delta
	
	if _prone:
		$Collider.shape.height = lerp($Collider.shape.height, 1.0, 10.0 * delta)
		$Collider.position.y = lerp($Collider.position.y, 1.5, 10.0 * delta)
		$KickAnimator.play("start")
		
		# slide on slopes
		var prev_velocity = velocity
		move_and_slide()
		velocity = prev_velocity - prev_velocity.dot(get_floor_normal()) * get_floor_normal()
		
		# drag
		if is_on_floor() and get_floor_normal() == Vector3.UP:
			velocity = lerp(velocity.length(), 0.0, SLIDE_ACCEL * delta) * velocity.normalized()
		
		_speed = Vector2(velocity.x, velocity.z).length()
		
	else:
		$Collider.shape.height = lerp($Collider.shape.height, 2.0, 10.0 * delta)
		$Collider.position.y = lerp($Collider.position.y, 1.0, 10.0 * delta)
		$KickAnimator.play("end")
		
		var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		
		# determine speed from input
		var target_speed: float
		
		if direction:
			target_speed = max(_speed, RUN_SPEED)
		else:
			target_speed = 0
		
		_speed = lerp(_speed, target_speed, RUN_ACCEL * delta)
		
		# determining planar velocity from direction + current speed
		var planar := Vector3(velocity.x, 0.0, velocity.z)
		
		if planar.dot(direction) > 0.1:
			planar = planar.normalized().slerp(direction, RUN_ACCEL * delta) * _speed
		else:
			planar = planar.lerp(direction * _speed, RUN_ACCEL * delta)
		
		velocity.x = planar.x
		velocity.z = planar.z
		
		move_and_slide()
	
	var excess_speed_fac: float = min(1.0, max(0.0, _speed - RUN_SPEED) / (MAX_SPEED - RUN_SPEED))
	
	$CameraRoot.fov = lerp($CameraRoot.fov, 90.0 + 30.0 * excess_speed_fac, 5.0 * delta)
	$SpeedLabel.text = str("Speed: ", snapped(_speed, 0.1))
	
	# animate camera root with movement wobble
	if is_on_floor() and not _prone and input_dir:
		$CameraRoot.position.y = 1.5 + sin(Time.get_ticks_msec() / (80.0 - 30.0 * excess_speed_fac)) * 0.07
	else:
		$CameraRoot.position.y = lerp($CameraRoot.position.y, 1.5, 5.0 * delta)

func _input(event: InputEvent) -> void:
	
	if event.is_action_pressed("jump"):
		
		_prone = true
		
		if $CameraRoot/KickoffRay.is_colliding() or is_on_floor():
			
			var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
			var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
			
			# every jump makes your speed go closer and closer to the max speed by some const factor
			if _speed < MAX_SPEED:
				_speed = lerpf(_speed, MAX_SPEED, JUMP_SPEED_INCREASE_WEIGHT)
			
			# your velocity after jumping is determined by if you're kicking off
			# (and how) or not
			if $CameraRoot/KickoffRay.is_colliding():
				if $CameraRoot/KickoffRay.get_collision_normal() == Vector3.UP:
					velocity = Vector3(direction.x, KICKOFF_SPEED_JUMP_WEIGHT, direction.z) * _speed
				else:
					velocity = $CameraRoot/KickoffRay.get_collision_normal()
					velocity.y = 0.0
					velocity = velocity.normalized() * _speed
					velocity.y = $CameraRoot/KickoffRay.get_collision_normal().y * KICKOFF_SPEED_JUMP_WEIGHT * _speed
			else:
				velocity = Vector3(direction.x, 0.0, direction.z) * _speed
			
			velocity.y += JUMP_SPEED
			
			move_and_slide() # to update is_on_floor so sliding doesn't drag us frame-one upon jumping
		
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
