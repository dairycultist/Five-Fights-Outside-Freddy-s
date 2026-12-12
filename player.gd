extends CharacterBody3D
class_name Player

const HAND_IDLE = preload("res://hand_idle.png")
const HAND_SLIDE = preload("res://hand_slide.png")

const RUN_ACCEL = 5.5
const RUN_SPEED = 10.0

const JUMP_SPEED = 5.5
const MOUSE_SENSITIVITY = 0.004

var _pitch: float
var _anim_t: float
var _grounded_fac: float
var _smoothed_direction: Vector3

# the punch button is also the interact button and the kick button (for if you're both airborne and moving quite fast)

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func register_nearby_npc(enemy: NPC):
	print("registered: ", enemy)

func deregister_nearby_npc(enemy: NPC):
	print("deregistered: ", enemy)

func _physics_process(delta: float) -> void:
	
	_grounded_fac = lerp(_grounded_fac, 1.0 if is_on_floor() else 0.0, 8.0 * delta)
	
	# gravity
	velocity += get_gravity() * delta
	
	# accelerate towards input direction
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var planar := Vector3(velocity.x, 0.0, velocity.z)
	
	if planar.normalized().dot(direction) > 0.1:
		planar = planar.slerp(direction * RUN_SPEED, RUN_ACCEL * delta)
	else:
		planar = planar.lerp(direction * RUN_SPEED, RUN_ACCEL * delta)
	
	velocity.x = planar.x
	velocity.z = planar.z
	
	# slide on slopes
	var prev_velocity = velocity
	move_and_slide()
	velocity = prev_velocity - prev_velocity.dot(get_floor_normal()) * get_floor_normal()
	
	# visual stuff
	var speed_fac: float = min(1.0, max(0.0, Vector2(velocity.x, velocity.z).length()) / RUN_SPEED)
	_anim_t += delta * speed_fac
	
	# visually lean into turns, putting hands down on ground and stuff
	var turning := transform.basis.x.dot(planar.normalized()) * speed_fac * _grounded_fac
	
	$HandLeft.offset_transform_position_ratio.x = turning * 0.24
	$HandLeft.offset_transform_position_ratio.y = 0.4 - turning * (0.3 if turning < 0.0 else 0.1)
	$HandLeft.offset_transform_rotation = min(0.0, turning * 0.8)
	$HandLeft.texture = HAND_SLIDE if turning < -0.4 else HAND_IDLE
	
	$HandRight.offset_transform_position_ratio.x = turning * 0.24
	$HandRight.offset_transform_position_ratio.y = 0.4 + turning * (0.3 if turning > 0.0 else 0.1)
	$HandRight.offset_transform_rotation = max(0.0, turning * 0.8)
	$HandRight.texture = HAND_SLIDE if turning > 0.4 else HAND_IDLE
	
	$CameraRoot.rotation.z = turning * 0.1
	
	# hands go out when jumping; hands go down then quickly up while flailing out grasping the air, then when you land they lurch down before lerping back up
	var is_jump := 0.0 if is_on_floor() else 1.0
	var jump_anim := 0.0 if is_on_floor() else (1.0 - velocity.y / JUMP_SPEED)
	const jump_anim_speed := 0.15
	var jump_anim_fac := jump_anim_speed * jump_anim / (jump_anim_speed * jump_anim + 1.0)
	
	$HandLeft.offset_transform_position_ratio.x  -= (1.0 - _grounded_fac) * 0.1
	$HandLeft.offset_transform_position_ratio.y  += (1.0 - _grounded_fac) * 0.3 + 0.3 * is_jump - sqrt(jump_anim_fac) * 2.0
	$HandRight.offset_transform_position_ratio.x += (1.0 - _grounded_fac) * 0.1
	$HandRight.offset_transform_position_ratio.y += (1.0 - _grounded_fac) * 0.3 + 0.3 * is_jump - sqrt(jump_anim_fac) * 2.0
	
	$HandLeft.offset_transform_position_ratio.x += (sin(jump_anim * 4.0) + 1.0) * 0.6 * jump_anim_fac
	$HandLeft.offset_transform_position_ratio.y -= (cos(jump_anim * 4.0) + 1.0) * 0.6 * jump_anim_fac
	$HandLeft.offset_transform_rotation         += (sin(jump_anim * 4.0) + 1.0) * 0.9 * jump_anim_fac
	$HandRight.offset_transform_position_ratio.x -= (cos(jump_anim * 4.0) + 1.0) * 0.6 * jump_anim_fac
	$HandRight.offset_transform_position_ratio.y += (sin(jump_anim * 4.0) - 1.0) * 0.6 * jump_anim_fac
	$HandRight.offset_transform_rotation         -= (cos(jump_anim * 4.0) + 1.0) * 0.9 * jump_anim_fac
	
	# animate camera fov + run bobbing
	$CameraRoot.fov = lerp($CameraRoot.fov, 90.0 + 20.0 * speed_fac, 5.0 * delta)
	
	if is_on_floor() and input_dir:
		$CameraRoot.position.y = 1.5 + sin(_anim_t * 30.0) * 0.08
	else:
		$CameraRoot.position.y = lerp($CameraRoot.position.y, 1.5, 5.0 * delta)
	
	# animate hands with up-down
	$HandLeft.offset_transform_position_ratio.y  += sin(_anim_t * 15.0) * speed_fac * 0.15 * min(1.0, 1.0 + turning * 2.0) * _grounded_fac
	$HandRight.offset_transform_position_ratio.y -= sin(_anim_t * 15.0) * speed_fac * 0.15 * min(1.0, 1.0 - turning * 2.0) * _grounded_fac

func _input(event: InputEvent) -> void:
	
	if event.is_action_pressed("jump"):
		
		if is_on_floor():
			velocity.y = JUMP_SPEED
	
	elif event.is_action_pressed("pause"):
		
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE\
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED\
			else Input.MOUSE_MODE_CAPTURED
	
	elif event is InputEventMouseMotion:
		
		_pitch -= event.screen_relative.y * MOUSE_SENSITIVITY
		_pitch = clamp(_pitch, -PI / 2.0, PI / 2.0)
		
		$CameraRoot.rotation.x = _pitch
		
		rotate_y(-event.screen_relative.x * MOUSE_SENSITIVITY)
