
extends Node3D

const BOT_COUNT = 50
const MAP_SIZE = 180

var bots: Array = []
var player_hp = 100
var player_ammo = 30
var kills = 0
var zone_radius = 85.0

var player: CharacterBody3D
var camera: Camera3D

func _ready():
    create_world()
    create_player()
    create_bots()
    create_hud()

func create_world():
    var ground = MeshInstance3D.new()
    var mesh = PlaneMesh.new()
    mesh.size = Vector2(MAP_SIZE, MAP_SIZE)
    ground.mesh = mesh

    var mat = StandardMaterial3D.new()
    mat.albedo_color = Color(0.25, 0.48, 0.22)
    ground.material_override = mat
    add_child(ground)

    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -30, 0)
    add_child(sun)

    for i in range(30):
        var house = MeshInstance3D.new()
        house.mesh = BoxMesh.new()
        house.position = Vector3(
            randf_range(-75, 75), 2,
            randf_range(-75, 75)
        )
        house.scale = Vector3(5, 4, 5)
        var house_mat = StandardMaterial3D.new()
        house_mat.albedo_color = Color(0.55, 0.38, 0.23)
        house.material_override = house_mat
        add_child(house)

func create_player():
    player = CharacterBody3D.new()
    player.position = Vector3(0, 1, 0)
    add_child(player)

    var body = MeshInstance3D.new()
    body.mesh = CapsuleMesh.new()
    body.position.y = 1
    player.add_child(body)

    camera = Camera3D.new()
    camera.position = Vector3(0, 4, 7)
    camera.rotation_degrees.x = -20
    player.add_child(camera)
    camera.current = true

func create_bots():
    for i in range(BOT_COUNT):
        var bot = MeshInstance3D.new()
        bot.mesh = CapsuleMesh.new()
        bot.position = Vector3(
            randf_range(-75, 75), 1,
            randf_range(-75, 75)
        )
        var mat = StandardMaterial3D.new()
        mat.albedo_color = Color.RED
        bot.material_override = mat
        add_child(bot)
        bots.append(bot)

func create_hud():
    var hud = Label.new()
    hud.name = "HUD"
    hud.position = Vector2(20, 20)
    hud.add_theme_font_size_override("font_size", 25)
    hud.text = "MINI PUBG 3D | HP: 100 | AMMO: 30"
    $"."
    var layer = CanvasLayer.new()
    add_child(layer)
    layer.add_child(hud)

func _physics_process(delta):
    if player == null:
        return

    var direction = Vector3.ZERO

    if Input.is_key_pressed(KEY_W):
        direction.z -= 1
    if Input.is_key_pressed(KEY_S):
        direction.z += 1
    if Input.is_key_pressed(KEY_A):
        direction.x -= 1
    if Input.is_key_pressed(KEY_D):
        direction.x += 1

    direction = direction.normalized()
    player.velocity.x = direction.x * 7
    player.velocity.z = direction.z * 7
    player.velocity.y -= 20 * delta
    player.move_and_slide()

    zone_radius = maxf(12.0, zone_radius - delta * 0.03)

func _input(event):
    if event is InputEventKey and event.pressed:
        if event.keycode == KEY_SPACE:
            shoot()

func shoot():
    if player_ammo <= 0:
        return

    player_ammo -= 1

    var best_bot = null
    var best_distance = 1000.0

    for bot in bots:
        if is_instance_valid(bot):
            var d = camera.global_position.distance_to(bot.global_position)
            if d < best_distance:
                best_distance = d
                best_bot = bot

    if best_bot != null and best_distance < 35:
        best_bot.queue_free()
        bots.erase(best_bot)
        kills += 1
