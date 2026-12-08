class_name CastlePlayer
extends CharacterBody2D

@export var speed := 360.0

const JUMP_CLEARANCE_RATIO := 1.1
const SPELL_BURST := preload("res://godot/scripts/spell_burst.gd")

var floor_height := 170.0
var interaction_targets: Array[Node] = []
var animation_time := 0.0
var facing := 1.0
var story_walking := false
var story_sleeping := false
var upright_story_transform := Transform3D.IDENTITY

@onready var visual: SubViewportContainer = $Visual
@onready var model: Node3D = $Visual/Viewport3D/PlayerModel
@onready var animation_player: AnimationPlayer = $Visual/Viewport3D/PlayerModel/AnimationPlayer
@onready var body_collider: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("player")
	var walking := animation_player.get_animation("mixamo_com")
	if walking != null:
		walking.loop_mode = Animation.LOOP_LINEAR
		animation_player.play("mixamo_com")
		animation_player.pause()

func _physics_process(delta: float) -> void:
	if StoryManager.active:
		velocity = Vector2.ZERO
		if not story_sleeping:
			animate_model(delta, facing if story_walking else 0.0)
		return
	var grounded := is_on_floor()
	var gravity := float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))
	if not grounded:
		velocity.y += gravity * delta

	var direction := Input.get_axis("move_left", "move_right")
	velocity.x = move_toward(velocity.x, direction * speed, speed * 8.0 * delta)
	if direction != 0.0:
		facing = signf(direction)

	if grounded and Input.is_action_just_pressed("jump"):
		# Leave enough clearance to move sideways onto the next platform.
		velocity.y = -sqrt(2.0 * gravity * floor_height * JUMP_CLEARANCE_RATIO)
	if Input.is_action_just_pressed("interact"):
		interact()
	move_and_slide()
	animate_model(delta, direction)

func cast_story_spell(holy_light := false, reach := 58.0, cinematic := false, time_scale := 1.0) -> Tween:
	var burst := SPELL_BURST.new()
	burst.holy_light = holy_light
	burst.cinematic = cinematic
	burst.caster_feet = Vector2(-reach, 0.0)
	burst.name = "SpellBurst"
	burst.position = Vector2(reach * facing, 0.0 if holy_light else -68.0)
	burst.scale.x = facing
	add_child(burst)
	return burst.play(time_scale)

func walk_to_story_bed(destination: Vector2) -> Tween:
	story_walking = true
	facing = -1.0 if destination.x < position.x else 1.0
	var tween := create_tween()
	tween.tween_property(self, "position", destination, position.distance_to(destination) / 150.0)
	tween.tween_callback(func() -> void: story_walking = false)
	tween.tween_interval(0.08)
	tween.tween_callback(func() -> void:
		upright_story_transform = model.transform
		story_sleeping = true
		rotate_story_pose(PI * 0.5)
	)
	tween.tween_interval(0.65)
	return tween

func get_up_from_story_bed(destination: Vector2) -> Tween:
	var tween := create_tween().set_parallel()
	if story_sleeping:
		tween.tween_method(rotate_story_pose, PI * 0.5, 0.0, 0.36)
	tween.tween_property(self, "position", destination, 0.36)
	tween.chain().tween_callback(func() -> void: story_sleeping = false)
	return tween

func rotate_story_pose(angle: float) -> void:
	var pivot := Vector3(0.0, 0.95, 0.0)
	var roll := Basis(Vector3.BACK, angle)
	model.transform = Transform3D(
		roll * upright_story_transform.basis,
		pivot + roll * (upright_story_transform.origin - pivot)
	)

func animate_model(delta: float, direction: float) -> void:
	animation_time += delta
	var grounded := is_on_floor()
	var moving := absf(direction) > 0.05 and grounded
	if moving:
		if not animation_player.is_playing():
			animation_player.play("mixamo_com")
		animation_player.speed_scale = clampf(absf(velocity.x) / speed, 0.65, 1.25)
	elif animation_player.is_playing():
		animation_player.pause()
		animation_player.seek(0.0, true)
	var frequency := 2.2
	var phase := animation_time * frequency
	var bob := 0.0 if moving else sin(phase) * 0.018
	var roll := 0.0 if moving else sin(phase) * 1.2
	var pitch := -8.0 if not grounded and velocity.y < 0.0 else (6.0 if not grounded else 0.0)
	var target_yaw := 90.0 * facing
	model.position.y = lerpf(model.position.y, bob, minf(delta * 12.0, 1.0))
	model.rotation_degrees.x = lerpf(model.rotation_degrees.x, pitch, minf(delta * 9.0, 1.0))
	model.rotation_degrees.y = lerp_angle(
		deg_to_rad(model.rotation_degrees.y),
		deg_to_rad(target_yaw),
		minf(delta * 10.0, 1.0)
	) * 180.0 / PI
	model.rotation_degrees.z = lerpf(model.rotation_degrees.z, roll, minf(delta * 14.0, 1.0))

func interact() -> void:
	var target := nearest_interaction()
	if target != null and target.has_method("interact"):
		target.interact(self)

func nearest_interaction() -> Node2D:
	interaction_targets = interaction_targets.filter(func(node): return is_instance_valid(node) and node.is_in_group("interactable"))
	var nearest: Node2D
	var nearest_distance := INF
	for candidate: Node2D in interaction_targets:
		var distance := global_position.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = candidate
	if nearest != null:
		return nearest
	# Solid gates stop the body just short of overlap. Allow the physics
	# contact margin when checking those bodies, while areas use the capsule.
	var contact := PhysicsShapeQueryParameters2D.new()
	contact.shape = body_collider.shape
	contact.transform = body_collider.global_transform
	contact.margin = 0.5
	contact.collision_mask = $InteractionDetector.collision_mask
	for hit in get_world_2d().direct_space_state.intersect_shape(contact):
		var body := hit.collider as Node2D
		if is_instance_valid(body) and body.is_in_group("interactable"):
			return body
	return null

func _on_detector_body_entered(body: Node) -> void:
	if body.is_in_group("interactable") and not interaction_targets.has(body):
		interaction_targets.append(body)

func _on_detector_body_exited(body: Node) -> void:
	interaction_targets.erase(body)

func _on_detector_area_entered(area: Area2D) -> void:
	if area.is_in_group("interactable") and not interaction_targets.has(area):
		interaction_targets.append(area)

func _on_detector_area_exited(area: Area2D) -> void:
	interaction_targets.erase(area)
