
extends Node3D

const BOT_COUNT := 50
const MAP_SIZE := 180.0
const PLAYER_SPEED := 7.0
const JUMP_FORCE := 8.0

var bots: Array[CharacterBody3D] = []
var player: CharacterBody3D
var camera: Camera3D
var hud: Label
var controls: CanvasLayer

var hp := 100
var ammo := 30
var kills := 0
var zone_radius := 85.0
var gravity := 20.0
var mobile_direction := Vector2.ZERO

func _ready() -> void:
    randomize()
    create_world()
    create_player()
    create_bots()
    create_hud()
    create_mobile_controls()

func create_world() -> void:
    var ground := StaticBody3D.new()
    ground.name = "Ground"

    var mesh := MeshInstance3D.new()
    var plane := BoxMesh.new()
    plane.size = Vector3(MAP_SIZE, 1, MAP_SIZE)
    mesh.mesh = plane

    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.25, 0.48, 0.22)
    mesh.material_override = mat
    ground.add_child(mesh)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = plane.size
    collision.shape = shape
    ground.add_child(collision)

    add_child(ground)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -30, 0)
    sun.light_energy = 1.2
    add_child(sun)

    for i in range(30):
        var house := StaticBody3D.new()
        house.position = Vector3(randf_range(-75, 75), 2, randf_range(-75, 75))

        var house_mesh := MeshInstance3D.new()
        var box := BoxMesh.new()
        box.size = Vector3(5, 4, 5)
        house_mesh.mesh = box

        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.55, 0.38, 0.23)
        house_mesh.material_override = material
        house.add_child(house_mesh)

        var house_collision := CollisionShape3D.new()
        var house_shape := BoxShape3D.new()
        house_shape.size = box.size
        house_collision.shape = house_shape
        house.add_child(house_collision)

        add_child(house)

func create_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0, 1, 0)

    var body := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.4
    capsule.height = 1.8
    body.mesh = capsule
    body.position.y = 0.9

    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.1, 0.65, 0.2)
    body.material_override = material
    player.add_child(body)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.4
    shape.height = 1.8
    collision.shape = shape
    player.add_child(collision)

    add_child(player)

    camera = Camera3D.new()
    camera.position = Vector3(0, 4, 7)
    camera.rotation_degrees.x = -20
    player.add_child(camera)
    camera.current = true

func create_bots() -> void:
    for i in range(BOT_COUNT):
        var bot := CharacterBody3D.new()
        bot.name = "Bot_%d" % i
        bot.position = Vector3(randf_range(-75, 75), 1, randf_range(-75, 75))

        var body := MeshInstance3D.new()
        body.mesh = CapsuleMesh.new()

        var material := StandardMaterial3D.new()
        material.albedo_color = Color.RED
        body.material_override = material
        bot.add_child(body)

        var collision := CollisionShape3D.new()
        var shape := CapsuleShape3D.new()
        collision.shape = shape
        bot.add_child(collision)

        add_child(bot)
        bots.append(bot)

func create_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    hud = Label.new()
    hud.position = Vector2(20, 20)
    hud.add_theme_font_size_override("font_size", 24)
    layer.add_child(hud)
    update_hud()

func create_mobile_controls() -> void:
    controls = load("res://mobile_controls.gd").new()
    add_child(controls)

    controls.move_changed.connect(_on_move_changed)
    controls.fire_pressed.connect(shoot)
    controls.jump_pressed.connect(jump)
    controls.reload_pressed.connect(reload_weapon)

func _on_move_changed(direction: Vector2) -> void:
    mobile_direction = direction

func jump() -> void:
    if player and player.is_on_floor():
        player.velocity.y = JUMP_FORCE

func reload_weapon() -> void:
    ammo = 30
    update_hud()

func _physics_process(delta: float) -> void:
    if player == null:
        return

    var direction := Vector3.ZERO

    direction.x = mobile_direction.x
    direction.z = mobile_direction.y

    if Input.is_key_pressed(KEY_W):
        direction.z -= 1
    if Input.is_key_pressed(KEY_S):
        direction.z += 1
    if Input.is_key_pressed(KEY_A):
        direction.x -= 1
    if Input.is_key_pressed(KEY_D):
        direction.x += 1

    direction = direction.normalized()

    player.velocity.x = direction.x * PLAYER_SPEED
    player.velocity.z = direction.z * PLAYER_SPEED

    if not player.is_on_floor():
        player.velocity.y -= gravity * delta
    elif player.velocity.y < 0:
        player.velocity.y = 0

    player.move_and_slide()

    zone_radius = maxf(12.0, zone_radius - delta * 0.03)

    for bot in bots:
        if not is_instance_valid(bot):
            continue

        var bot_direction := player.global_position - bot.global_position
        bot_direction.y = 0

        if bot_direction.length() > 2:
            bot.velocity.x = bot_direction.normalized().x * 2.5
            bot.velocity.z = bot_direction.normalized().z * 2.5
        else:
            bot.velocity.x = 0
            bot.velocity.z = 0

        if not bot.is_on_floor():
            bot.velocity.y -= gravity * delta
        else:
            bot.velocity.y = 0

        bot.move_and_slide()

    update_hud()

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_SPACE:
            shoot()
        elif event.keycode == KEY_R:
            reload_weapon()
        elif event.keycode == KEY_UP:
            jump()

func shoot() -> void:
    if ammo <= 0:
        return

    ammo -= 1

    var best_bot: CharacterBody3D = null
    var best_distance := 35.0

    for bot in bots:
        if not is_instance_valid(bot):
            continue

        var distance := camera.global_position.distance_to(bot.global_position)
        if distance < best_distance:
            best_distance = distance
            best_bot = bot

    if best_bot != null:
        bots.erase(best_bot)
        best_bot.queue_free()
        kills += 1

    update_hud()

func update_hud() -> void:
    if hud:
        hud.text = "MINI PUBG 3D\nHP: %d\nПатроны: %d\nУбийства: %d\nБотов: %d" % [
            hp, ammo, kills, bots.size()
        ]
