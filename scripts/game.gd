extends Node3D

const TILE := 2.0
const MAP := [
"###############",
"#S....#.......#",
"#.##..#.###.#.#",
"#....##...#.#.#",
"###......##...#",
"#...##.......##",
"#.#....###....#",
"#.####.....#..#",
"#......##.....#",
"#.##......##..#",
"#....##.......#",
"##.#....####..#",
"#..#..........#",
"#......#.....E#",
"###############"
]

var player: CharacterBody3D
var camera: Camera3D
var move_dir := Vector2.ZERO
var joy_origin := Vector2.ZERO
var joy_active := false
var collected := 0
var star_label: Label
var message_label: Label
var exit_position := Vector3.ZERO
var walls: Array[Vector3] = []
var player_start := Vector3.ZERO

func _ready() -> void:
    _build_environment()
    _build_city_props()
    _build_maze()
    _build_player()
    _build_camera()
    _build_ui()
    _build_lighting()

func _mat(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m

func _box(parent: Node3D, name: String, pos: Vector3, size: Vector3, color: Color, rounded: bool = false) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var obj := MeshInstance3D.new()
    obj.name = name
    obj.mesh = mesh
    obj.material_override = _mat(color)
    obj.position = pos
    parent.add_child(obj)
    return obj

func _sphere(parent: Node3D, name: String, pos: Vector3, radius: float, color: Color) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    var obj := MeshInstance3D.new()
    obj.name = name
    obj.mesh = mesh
    obj.material_override = _mat(color)
    obj.position = pos
    parent.add_child(obj)
    return obj

func _build_environment() -> void:
    _box(self, "Island grass", Vector3(0, -0.35, 0), Vector3(34, 0.7, 34), Color("#86bd65"))
    _box(self, "Main road", Vector3(0, 0.015, 0), Vector3(4.5, 0.08, 32), Color("#b9a99a"))
    _box(self, "Cross road", Vector3(-3, 0.02, -5), Vector3(19, 0.09, 3.5), Color("#b9a99a"))
    for z in range(-14, 15, 3):
        _box(self, "Road dash", Vector3(0, 0.075, z), Vector3(0.12, 0.025, 1.0), Color("#fff0c9"))

func _building(name: String, pos: Vector3, size: Vector3, wall: Color, roof: Color) -> void:
    var root := Node3D.new()
    root.name = name
    root.position = pos
    add_child(root)
    _box(root, "Soft plaster walls", Vector3(0, size.y * 0.5, 0), size, wall)
    _box(root, "Chunky roof", Vector3(0, size.y + 0.22, 0), Vector3(size.x + 0.55, 0.48, size.z + 0.55), roof)
    for x in [-size.x * 0.28, size.x * 0.28]:
        _box(root, "Blue window", Vector3(x, size.y * 0.62, -size.z * 0.505), Vector3(0.62, 0.72, 0.08), Color("#76c9df"))
    _box(root, "Front door", Vector3(0, 0.85, -size.z * 0.51), Vector3(0.72, 1.55, 0.1), Color("#9b6044"))

func _tree(pos: Vector3, scale: float = 1.0) -> void:
    _box(self, "Tree trunk", pos + Vector3(0, 0.65 * scale, 0), Vector3(0.32, 1.3, 0.32) * scale, Color("#a86f4d"))
    _sphere(self, "Puffy tree crown", pos + Vector3(0, 1.75 * scale, 0), 0.95 * scale, Color("#4d9c59"))
    _sphere(self, "Tree crown highlight", pos + Vector3(0.35 * scale, 2.05 * scale, -0.12), 0.52 * scale, Color("#75bd68"))

func _build_city_props() -> void:
    _building("Sunny school", Vector3(-9, 0, 7), Vector3(6, 4.4, 4), Color("#f4d49b"), Color("#d86e4f"))
    _building("Peach home", Vector3(9, 0, 8), Vector3(4.8, 3.2, 4), Color("#f3b98e"), Color("#dc7656"))
    _building("Mint home", Vector3(10, 0, -8), Vector3(4.8, 3.2, 4), Color("#b9dfbd"), Color("#e5a94e"))
    for p in [Vector3(-14,0,-11), Vector3(-12,0,12), Vector3(13,0,12), Vector3(14,0,-2), Vector3(-8,0,-13), Vector3(7,0,-13)]:
        _tree(p, randf_range(0.8, 1.15))
    _box(self, "Toy car body", Vector3(5, 0.55, 1), Vector3(2.0, 0.65, 1.1), Color("#e65f50"))
    _box(self, "Toy car roof", Vector3(5, 1.0, 1), Vector3(1.0, 0.45, 0.9), Color("#8bd0e0"))

func _build_maze() -> void:
    for z in range(MAP.size()):
        for x in range(MAP[z].length()):
            var cell: String = MAP[z].substr(x, 1)
            var world := Vector3((x - 7) * TILE, 0, (z - 7) * TILE)
            if cell == "#":
                _box(self, "Rounded cream maze wall", world + Vector3(0, 0.72, 0), Vector3(TILE * 0.94, 1.45, TILE * 0.94), Color("#f4d9a6"))
                walls.append(world)
            elif cell == "S":
                player_start = world + Vector3(0, 0.08, 0)
            elif cell == "E":
                exit_position = world
                _box(self, "Golden exit pad", world + Vector3(0, 0.12, 0), Vector3(1.45, 0.18, 1.45), Color("#f6c84d"))
    _sphere(self, "Collectible star", Vector3(0, 0.9, 0), 0.42, Color("#ffd34e"))

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Little Explorer"
    player.position = player_start
    add_child(player)
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.45
    collider.shape = capsule
    collider.position.y = 0.75
    player.add_child(collider)
    _sphere(player, "Friendly clay head", Vector3(0, 1.55, 0), 0.43, Color("#d99b70"))
    _box(player, "Orange jumper", Vector3(0, 0.83, 0), Vector3(0.72, 0.82, 0.48), Color("#f0a33c"))
    _box(player, "Red backpack", Vector3(0, 0.9, 0.3), Vector3(0.48, 0.58, 0.22), Color("#d9574e"))
    _sphere(player, "Left eye", Vector3(-0.15, 1.62, -0.36), 0.055, Color("#302b2a"))
    _sphere(player, "Right eye", Vector3(0.15, 1.62, -0.36), 0.055, Color("#302b2a"))

func _build_camera() -> void:
    camera = Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 23
    add_child(camera)
    camera.position = player.position + Vector3(0, 19, -19)
    camera.rotation_degrees = Vector3(42, 0, 0)
    camera.current = true

func _build_lighting() -> void:
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.25
    add_child(sun)
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color("#f4dfbf")
    e.ambient_light_energy = 0.8
    env.environment = e
    add_child(env)

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(22, 20)
    panel.add_theme_stylebox_override("panel", _panel_style(Color("#fff4df")))
    layer.add_child(panel)
    var row := HBoxContainer.new()
    panel.add_child(row)
    star_label = Label.new()
    star_label.text = "★  0"
    star_label.add_theme_color_override("font_color", Color("#8b542f"))
    star_label.add_theme_font_size_override("font_size", 28)
    row.add_child(star_label)
    message_label = Label.new()
    message_label.text = "  Explore the little town!"
    message_label.add_theme_color_override("font_color", Color("#704b3b"))
    message_label.add_theme_font_size_override("font_size", 20)
    row.add_child(message_label)

func _panel_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.corner_radius_top_left = 18
    style.corner_radius_top_right = 18
    style.corner_radius_bottom_left = 18
    style.corner_radius_bottom_right = 18
    style.content_margin_left = 16
    style.content_margin_right = 16
    style.content_margin_top = 10
    style.content_margin_bottom = 10
    return style

func _physics_process(delta: float) -> void:
    if not is_instance_valid(player):
        return
    var input := Vector2.ZERO
    input.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
    input.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
    if input.length() < 0.1:
        input = move_dir
    var direction := Vector3(input.x, 0, input.y).normalized()
    player.velocity.x = direction.x * 4.2
    player.velocity.z = direction.z * 4.2
    player.velocity.y -= 20.0 * delta
    player.move_and_slide()
    camera.position = camera.position.lerp(player.position + Vector3(0, 19, -19), delta * 4.0)

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            joy_origin = event.position
            joy_active = true
        else:
            joy_active = false
            move_dir = Vector2.ZERO
    elif event is InputEventScreenDrag and joy_active:
        move_dir = (event.position - joy_origin).limit_length(95.0) / 95.0
