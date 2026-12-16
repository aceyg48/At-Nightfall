extends CharacterBody3D

const SPEED = 5.0
const SPRINT_SPEED = 10.0
const JUMP_VELOCITY = 4.5
const INTERACT_TIME = 3.0

# gravity from project settings
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var neck := $Neck
@onready var camera := %Camera3D
@onready var raycast: RayCast3D = $Neck/Camera3D/RayCast3D
@onready var interactProgress := $CenterContainer/InteractProgress
@onready var staminaBar := $StaminaBar
@onready var interactProgCont := $CenterContainer
var current_interactable = null
var time_held = 0
var stamina = 100
var is_sprinting: bool = false
var endurance: Vector2 = Vector2(15.0, 7.5) # Split into how fast it depletes and how fast you get it respectively

func _ready() -> void:
	DisplayServer.window_get_size()
	interactProgCont.size = Vector2(get_viewport().get_visible_rect().size)
	

# handles events that don't have functions (yet)
func _unhandled_input(event):
	# If the player clicks on the screen lock 
	# their mouse to start tracking 'looking'
	# if they hit escape, release them.
	if event is InputEventMouseButton:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	elif event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	# The logic behind the 'looking' logic
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseMotion:
			# This is confusing but its how much you rotate
			# around the given axis not on that axis.
			neck.rotate_y(-event.relative.x * 0.01)
			camera.rotate_x(-event.relative.y * 0.01)
			# We don't want to make the head rotate all the way around
			# in a circle. That's not how heads work. So we'll use the clamp(x,y,z)
			# function to lock the variable x in between the y and the z.
			camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-60), deg_to_rad(60))

func _physics_process(delta):
	stamina = clamp(stamina, 0, 100)
	handle_input_and_movement(delta)
	check_hover_collision(delta)
	move_and_slide()
	stamina_handler(delta)
	interactProgress.value = time_held
	staminaBar.value = stamina

func stamina_handler(delta):
	if is_sprinting:
		stamina -= endurance.x * delta
		print(stamina)
	else:
		stamina += endurance.y * delta
		print(stamina)

func handle_input_and_movement(delta):
		# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("left", "right", "forward", "back")
	
	# to get the correct direction, instead of just assuming north is forward,
	# we'll need to get which direction the neck thinks is forward.
	var direction = (neck.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if Input.is_action_pressed("sprint"):
		is_sprinting = true
		if direction:
			velocity.x = direction.x * SPRINT_SPEED
			velocity.z = direction.z * SPRINT_SPEED
		else:
			velocity.x = move_toward(velocity.x, 0, SPRINT_SPEED)
			velocity.z = move_toward(velocity.z, 0, SPRINT_SPEED)
	else:
		is_sprinting = false
		if direction:
			velocity.x = direction.x * SPEED
			velocity.z = direction.z * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)
			velocity.z = move_toward(velocity.z, 0, SPEED)

func check_hover_collision(delta):
	if raycast.is_colliding():
		var hover_collider = raycast.get_collider()
		if hover_collider and is_instance_valid(hover_collider) and hover_collider.has_method("interact") and hover_collider.has_method("show_prompt"):
			if current_interactable != hover_collider:
				if current_interactable:
					current_interactable.hide_prompt()
				current_interactable = hover_collider
				current_interactable.show_prompt()
				
			if Input.is_action_pressed("interact"):
				interactProgress.visible = true
				time_held += delta
				print(time_held)
			else:
				interactProgress.visible = false
				time_held = 0
			
			if time_held >= INTERACT_TIME:
				interactProgress.visible = false
				activate()
				time_held = 0
		else:
			interactProgress.visible = false
			time_held = 0
			hide_current_prompt()
	else:
		interactProgress.visible = false
		time_held = 0
		hide_current_prompt()

func hide_current_prompt():
	if current_interactable:
		current_interactable.hide_prompt()
		current_interactable = null

func activate():
	var hit = raycast.get_collider()
	if (Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED) and (raycast.is_colliding()):
		if hit and hit.has_method("interact"):
			hit.interact()
