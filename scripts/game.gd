extends Node3D

const HEROES = ["Akimitsu Ono", "Miyuki Kobayashi", "Chichi Kichirin", "Hinata"]
const HERO_COLORS = [Color("#f18b46"), Color("#bd65ee"), Color("#70d6b2"), Color("#ffe18a")]
const HP = [7560.0, 5600.0, 6000.0, 6200.0]
const SPEED = [7.0, 8.4, 6.7, 7.2]
const CREAM = Color("#f2dfc1")

var mode := "Training"
var selected := 0
var profile_name := "SoulPlayer"
var coins := 0
var battle_pass_level := 1
var rank_points := 0
var screen := "title"
var player: Node3D
var enemies: Array[Node3D] = []
var enemy_hp: Dictionary = {}
var enemy_max_hp: Dictionary = {}
var enemy_stun: Dictionary = {}
var enemy_poison: Dictionary = {}
var projectiles: Array[Dictionary] = []
var cooldowns := [0.0, 0.0, 0.0]
var primary_timer := 0.0
var dash_timer := 0.0
var ult_charge := 0.0
var ult_time := 0.0
var player_hp := 0.0
var match_time := 0.0
var score := [0, 0]
var held_primary := false
var aim_dir := Vector3.FORWARD
var camera: Camera3D
var hud: CanvasLayer
var ui: Control
var status_label: Label
var hp_label: Label
var charge_label: Label
var toast_label: Label
var move_touch := Vector2.ZERO
var joystick_finger := -1
var match_running := false
var rng := RandomNumberGenerator.new()

func _ready() -> void:
    rng.randomize()
    _setup_world()
    _show_title()

func _setup_world() -> void:
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color("#11152b")
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#8c9bc9")
    environment.ambient_light_energy = 0.8
    env.environment = environment
    add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -35, 0)
    sun.light_energy = 1.5
    sun.shadow_enabled = true
    add_child(sun)
    camera = Camera3D.new()
    camera.position = Vector3(0, 27, 24)
    camera.rotation_degrees = Vector3(-48, 0, 0)
    camera.current = true
    camera.fov = 48
    add_child(camera)
    hud = CanvasLayer.new()
    add_child(hud)
    ui = Control.new()
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui.mouse_filter = Control.MOUSE_FILTER_PASS
    hud.add_child(ui)

func _clear_ui() -> void:
    for child in ui.get_children():
        child.queue_free()

func _panel(parent: Control, rect: Rect2, color := Color(0.045, 0.055, 0.105, 0.92)) -> Panel:
    var p := Panel.new()
    p.position = rect.position
    p.size = rect.size
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = Color(0.45, 0.78, 0.95, 0.8)
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    p.add_theme_stylebox_override("panel", style)
    parent.add_child(p)
    return p

func _label(parent: Control, text: String, pos: Vector2, size: Vector2, font_size := 22, color := CREAM) -> Label:
    var l := Label.new()
    l.text = text
    l.position = pos
    l.size = size
    l.add_theme_font_size_override("font_size", font_size)
    l.add_theme_color_override("font_color", color)
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(l)
    return l

func _button(parent: Control, text: String, rect: Rect2, callback: Callable, font_size := 20) -> Button:
    var b := Button.new()
    b.text = text
    b.position = rect.position
    b.size = rect.size
    b.add_theme_font_size_override("font_size", font_size)
    b.add_theme_color_override("font_color", Color.WHITE)
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("#394a78")
    normal.border_color = Color("#a7d7ff")
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(10)
    b.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate()
    hover.bg_color = Color("#596db0")
    b.add_theme_stylebox_override("hover", hover)
    b.pressed.connect(callback)
    parent.add_child(b)
    return b

func _show_title() -> void:
    screen = "title"
    match_running = false
    _clear_ui()
    _panel(ui, Rect2(330, 105, 620, 480), Color(0.035, 0.045, 0.09, 0.96))
    _label(ui, "PATH OF SOUL", Vector2(365, 170), Vector2(550, 80), 54, Color("#e9c789"))
    _label(ui, "A pixel-anime arena prototype", Vector2(430, 250), Vector2(420, 40), 21, Color("#b5c8ef"))
    _button(ui, "TAP / CLICK TO ENTER", Rect2(485, 405, 310, 64), _show_menu, 23)
    _label(ui, "WASD / arrows to move  •  Mouse to aim  •  Q / E / R abilities", Vector2(340, 525), Vector2(600, 40), 15, Color("#a6b0cc"))

func _show_menu() -> void:
    screen = "menu"
    match_running = false
    _clear_ui()
    _panel(ui, Rect2(18, 18, 270, 110))
    _label(ui, "◉ %s" % profile_name, Vector2(36, 25), Vector2(230, 35), 20)
    _button(ui, "PROFILE", Rect2(35, 70, 105, 40), _profile_menu, 15)
    _button(ui, "FRIENDS", Rect2(151, 70, 105, 40), _friends_menu, 15)
    _label(ui, "PATH OF SOUL", Vector2(430, 25), Vector2(430, 65), 42, Color("#f0d093"))
    _panel(ui, Rect2(370, 140, 540, 430), Color(0.06, 0.075, 0.14, 0.85))
    _label(ui, "✦  %s  ✦" % HEROES[selected], Vector2(425, 160), Vector2(430, 45), 29, HERO_COLORS[selected])
    _make_hero_visual(Vector3(0, 0, 0), selected, true)
    _label(ui, "Low-poly anime battler • choose a mode and jump in", Vector2(415, 500), Vector2(460, 36), 17, Color("#c2cce5"))
    _button(ui, "‹  HEROES  ›", Rect2(525, 545, 230, 48), _show_hero_select, 18)
    _button(ui, "BATTLE PASS  Lv.%d" % battle_pass_level, Rect2(25, 610, 245, 70), _pass_menu, 18)
    _button(ui, "SHOP", Rect2(285, 610, 150, 70), _shop_menu, 19)
    var mode_text := "MODE: %s  ▾" % mode
    _button(ui, mode_text, Rect2(750, 510, 255, 54), _mode_menu, 19)
    _button(ui, "PLAY", Rect2(1015, 575, 240, 105), _start_match, 30)
    _label(ui, "Yen: ¥%d" % coins, Vector2(1030, 25), Vector2(210, 40), 20, Color("#f3d16f"))

func _show_hero_select() -> void:
    screen = "heroes"
    _clear_ui()
    _panel(ui, Rect2(115, 55, 1050, 610))
    _label(ui, "CHOOSE YOUR SOUL", Vector2(390, 70), Vector2(500, 60), 38, Color("#e9c789"))
    for i in range(HEROES.size()):
        var idx := i
        var owned := idx < 2 or coins >= 400
        var card_x := 145 + idx * 250
        var card := _panel(ui, Rect2(card_x, 160, 225, 390), Color(0.09, 0.11, 0.19, 0.96))
        _make_hero_visual(Vector3(-7.5 + idx * 5, 0, 0), idx, false)
        _label(ui, HEROES[idx], Vector2(card_x + 12, 405), Vector2(200, 55), 19, HERO_COLORS[idx])
        _label(ui, "UNLOCKED" if owned else "¥400", Vector2(card_x + 12, 460), Vector2(200, 35), 17)
        _button(ui, "SELECT" if owned else "BUY", Rect2(card_x + 20, 500, 185, 42), func(): _select_hero(idx, owned), 16)
    _button(ui, "BACK", Rect2(35, 25, 130, 45), _show_menu)

func _select_hero(idx: int, owned: bool) -> void:
    if not owned:
        if coins < 400:
            _toast("Need 400 Yen to unlock this hero")
            return
        coins -= 400
    selected = idx
    _show_menu()

func _mode_menu() -> void:
    screen = "modes"
    _clear_ui()
    _panel(ui, Rect2(180, 95, 920, 535))
    _label(ui, "SELECT MODE", Vector2(465, 115), Vector2(350, 60), 38, Color("#e9c789"))
    var names := ["Training", "Co-op vs AI (1v1)", "Ranked (vs AI)", "Soul Striker", "Soul Survivor"]
    for i in range(names.size()):
        var mode_name: String = names[i]
        var x := 230 + (i % 3) * 285
        var y := 210 + (i / 3) * 145
        _button(ui, mode_name, Rect2(x, y, 250, 100), func(): _choose_mode(mode_name), 18)
    _label(ui, "Ranked: Dou → Gin → Kin → Kimun   •   Bots fill empty slots", Vector2(260, 510), Vector2(780, 40), 17, Color("#b9c9e8"))
    _button(ui, "BACK", Rect2(35, 25, 130, 45), _show_menu)

func _choose_mode(value: String) -> void:
    mode = value
    _show_menu()

func _profile_menu() -> void:
    _clear_ui()
    _panel(ui, Rect2(340, 170, 600, 380))
    _label(ui, "PLAYER PROFILE", Vector2(490, 190), Vector2(300, 55), 32)
    _label(ui, "Name: %s\nPlayer ID: #%06d\nBanner: %s" % [profile_name, rng.randi_range(100000, 999999), "Kimun" if rank_points >= 500 else "Dou"], Vector2(420, 270), Vector2(450, 125), 23)
    _button(ui, "CHANGE NAME", Rect2(420, 430, 190, 55), func(): _rename(), 17)
    _button(ui, "BACK", Rect2(630, 430, 150, 55), _show_menu)

func _rename() -> void:
    var dialog := AcceptDialog.new()
    dialog.title = "Change player name"
    var edit := LineEdit.new()
    edit.placeholder_text = "Enter a name"
    edit.custom_minimum_size = Vector2(300, 40)
    dialog.add_child(edit)
    dialog.confirmed.connect(func():
        if not edit.text.strip_edges().is_empty():
            profile_name = edit.text.strip_edges().left(16)
        dialog.queue_free()
        _profile_menu()
    )
    ui.add_child(dialog)
    dialog.popup_centered()

func _friends_menu() -> void:
    _clear_ui()
    _panel(ui, Rect2(330, 155, 620, 420))
    _label(ui, "FRIENDS", Vector2(520, 175), Vector2(250, 50), 34)
    _label(ui, "Friends list\nNo friends online yet.\n\nShare your numeric player ID to add friends. Online invites require a server build.", Vector2(410, 255), Vector2(460, 150), 21, Color("#bdc9e4"))
    _button(ui, "BACK", Rect2(545, 490, 150, 50), _show_menu)

func _shop_menu() -> void:
    _clear_ui()
    _panel(ui, Rect2(250, 110, 780, 520))
    _label(ui, "SOUL SHOP", Vector2(485, 130), Vector2(320, 55), 36, Color("#f1d17d"))
    _label(ui, "HEROES", Vector2(390, 220), Vector2(180, 40), 23)
    _label(ui, "Chichi Kichirin  •  ¥400\nHinata  •  ¥400", Vector2(350, 275), Vector2(290, 100), 20)
    _label(ui, "SKINS\nComing soon", Vector2(700, 250), Vector2(230, 100), 24, Color("#b3c2e0"))
    _button(ui, "BACK", Rect2(565, 535, 150, 50), _show_menu)

func _pass_menu() -> void:
    _clear_ui()
    _panel(ui, Rect2(250, 85, 780, 550))
    _label(ui, "SOUL BATTLE PASS", Vector2(445, 105), Vector2(400, 55), 35, Color("#f1d17d"))
    _label(ui, "LEVEL %d / 30\n\nEarn 1 level per match.\nRewards: coins at milestones (10 at 1–7, 50 at 10)." % battle_pass_level, Vector2(390, 210), Vector2(500, 180), 24)
    _button(ui, "BACK", Rect2(565, 535, 150, 50), _show_menu)

func _make_hero_visual(at: Vector3, hero: int, large: bool) -> Node3D:
    var root := Node3D.new()
    root.position = at
    add_child(root)
    var scale_factor := 1.45 if large else 0.85
    root.scale = Vector3.ONE * scale_factor
    var body := _mesh(CapsuleMesh.new(), HERO_COLORS[hero], Vector3(0, 1.05, 0), Vector3(0.68, 0.72, 0.42))
    root.add_child(body)
    var head := _mesh(SphereMesh.new(), Color("#f3cfb4"), Vector3(0, 2.0, 0), Vector3(0.5, 0.5, 0.47))
    root.add_child(head)
    var hair_color := [Color("#e6c45f"), Color("#f1b6dc"), Color("#4a283d"), Color("#eddb9c")][hero]
    var hair := _mesh(SphereMesh.new(), hair_color, Vector3(0, 2.28, -0.02), Vector3(0.55, 0.3, 0.52))
    root.add_child(hair)
    var leg1 := _mesh(BoxMesh.new(), Color("#25283e"), Vector3(-0.2, 0.35, 0), Vector3(0.18, 0.55, 0.22))
    var leg2 := _mesh(BoxMesh.new(), Color("#25283e"), Vector3(0.2, 0.35, 0), Vector3(0.18, 0.55, 0.22))
    root.add_child(leg1)
    root.add_child(leg2)
    return root

func _mesh(mesh: PrimitiveMesh, color: Color, pos: Vector3, scale_value: Vector3) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.position = pos
    instance.scale = scale_value
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.72
    mat.metallic = 0.08
    instance.material_override = mat
    return instance

func _start_match() -> void:
    screen = "game"
    _clear_ui()
    _cleanup_match()
    match_running = true
    match_time = 0.0
    score = [0, 0]
    ult_charge = 0.0
    ult_time = 0.0
    cooldowns = [0.0, 0.0, 0.0]
    primary_timer = 0.0
    dash_timer = 0.0
    player_hp = HP[selected]
    _create_arena()
    player = _make_hero_visual(Vector3(0, 0, 8), selected, false)
    player.name = "Player"
    var enemy_count := 1 if mode == "Training" or mode == "Co-op vs AI (1v1)" else 2
    for i in range(enemy_count):
        var bot_hero := rng.randi_range(0, 3)
        var bot := _make_hero_visual(Vector3(rng.randf_range(-4, 4), 0, -8 - i * 4), bot_hero, false)
        bot.name = "Soul Eater"
        enemies.append(bot)
        enemy_hp[bot] = 5500.0
        enemy_max_hp[bot] = 5500.0
        enemy_stun[bot] = 0.0
        enemy_poison[bot] = 0.0
    _build_game_hud()
    _toast("Match begins in 3... Move, aim and attack!")

func _cleanup_match() -> void:
    for child in get_children():
        if child != camera and child != hud and child is not DirectionalLight3D and child is not WorldEnvironment:
            child.queue_free()
    enemies.clear()
    projectiles.clear()
    enemy_hp.clear()
    enemy_max_hp.clear()
    enemy_stun.clear()
    enemy_poison.clear()
    player = null

func _create_arena() -> void:
    var floor_mesh := PlaneMesh.new()
    floor_mesh.size = Vector2(36, 36)
    var floor := _mesh(floor_mesh, Color("#303657"), Vector3(0, -0.12, 0), Vector3.ONE)
    add_child(floor)
    for i in range(19):
        var offset := float(i) - 9.0
        var line1 := _mesh(BoxMesh.new(), Color(0.19, 0.24, 0.38, 0.55), Vector3(offset * 2, -0.045, 0), Vector3(0.025, 0.015, 18))
        var line2 := _mesh(BoxMesh.new(), Color(0.19, 0.24, 0.38, 0.55), Vector3(0, -0.04, offset * 2), Vector3(18, 0.015, 0.025))
        add_child(line1)
        add_child(line2)
    var wall_mat := Color("#656a91")
    for x in [-18.0, 18.0]:
        add_child(_mesh(BoxMesh.new(), wall_mat, Vector3(x, 0.8, 0), Vector3(0.7, 1.6, 36)))
    for z in [-18.0, 18.0]:
        add_child(_mesh(BoxMesh.new(), wall_mat, Vector3(0, 0.8, z), Vector3(36, 1.6, 0.7)))
    for i in range(4):
        var pillar := _mesh(CylinderMesh.new(), Color("#8c70c9"), Vector3(-14 + i * 9.3, 0.55, -14 if i < 2 else 14), Vector3(0.65, 1.1, 0.65))
        add_child(pillar)

func _build_game_hud() -> void:
    _clear_ui()
    _panel(ui, Rect2(20, 15, 375, 92))
    hp_label = _label(ui, "", Vector2(35, 22), Vector2(340, 35), 19)
    charge_label = _label(ui, "", Vector2(35, 57), Vector2(340, 35), 17, Color("#f5d477"))
    status_label = _label(ui, mode + "  •  WASD move | Mouse aim | Hold LMB attack | Q/E/R skills | Shift dash", Vector2(360, 20), Vector2(780, 45), 16, Color("#e0e6f4"))
    _button(ui, "MENU", Rect2(1130, 18, 125, 45), _show_menu, 16)
    _button(ui, "Q\nSKILL", Rect2(880, 605, 105, 82), func(): _use_skill(0), 16)
    _button(ui, "E\nSKILL", Rect2(995, 605, 105, 82), func(): _use_skill(1), 16)
    _button(ui, "R\nULT", Rect2(1110, 605, 145, 82), func(): _use_ultimate(), 18)
    _button(ui, "DASH", Rect2(745, 605, 120, 82), func(): _dash(), 17)
    _button(ui, "ATTACK", Rect2(1045, 500, 185, 80), func(): _primary_attack(), 18)
    _label(ui, "Move: WASD / arrows (touch: drag left side)", Vector2(25, 660), Vector2(490, 30), 14, Color("#c0c8df"))

func _unhandled_input(event: InputEvent) -> void:
    if screen != "game":
        if event is InputEventMouseButton and event.pressed and screen == "title":
            _show_menu()
        return
    if event is InputEventMouseButton:
        if event.button_index == MOUSE_BUTTON_LEFT:
            held_primary = event.pressed
            if event.pressed:
                _update_aim(event.position)
                _primary_attack()
        elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
            _update_aim(event.position)
    elif event is InputEventMouseMotion:
        _update_aim(event.position)
    elif event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_Q: _use_skill(0)
            KEY_E: _use_skill(1)
            KEY_R: _use_ultimate()
            KEY_SHIFT: _dash()
    elif event is InputEventScreenTouch:
        if event.pressed and event.position.x < 400:
            joystick_finger = event.index
            move_touch = Vector2.ZERO
        elif not event.pressed and event.index == joystick_finger:
            joystick_finger = -1
            move_touch = Vector2.ZERO
    elif event is InputEventScreenDrag and event.index == joystick_finger:
        move_touch = (event.relative / 45.0).limit_length(1.0)
        aim_dir = Vector3(move_touch.x, 0, move_touch.y).normalized()

func _update_aim(screen_pos: Vector2) -> void:
    if camera == null or player == null:
        return
    var origin := camera.project_ray_origin(screen_pos)
    var direction := camera.project_ray_normal(screen_pos)
    if abs(direction.y) < 0.001:
        return
    var t := -origin.y / direction.y
    var point := origin + direction * t
    var delta := point - player.position
    delta.y = 0
    if delta.length() > 0.1:
        aim_dir = delta.normalized()
        player.rotation.y = atan2(aim_dir.x, aim_dir.z)

func _process(delta: float) -> void:
    if screen != "game" or not match_running:
        return
    match_time += delta
    primary_timer = maxf(0.0, primary_timer - delta)
    dash_timer = maxf(0.0, dash_timer - delta)
    ult_time = maxf(0.0, ult_time - delta)
    for i in range(3):
        cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
    if held_primary and primary_timer <= 0:
        _primary_attack()
    var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
    if move_touch.length() > 0:
        move = move_touch
    var move3 := Vector3(move.x, 0, move.y)
    var speed := SPEED[selected] * (1.3 if ult_time > 0 else 1.0)
    if move3.length() > 0.1:
        player.position += move3.normalized() * speed * delta
        player.position.x = clampf(player.position.x, -16.5, 16.5)
        player.position.z = clampf(player.position.z, -16.5, 16.5)
        if joystick_finger == -1 and move_touch == Vector2.ZERO:
            player.rotation.y = atan2(move3.x, move3.z)
    _tick_enemies(delta)
    _tick_projectiles(delta)
    _update_hud()
    if mode == "Soul Striker" and match_time > 3 and int(match_time) % 18 == 0:
        _spawn_pickup()

func _tick_enemies(delta: float) -> void:
    for enemy in enemies.duplicate():
        if not is_instance_valid(enemy):
            continue
        var stunned: float = enemy_stun.get(enemy, 0.0)
        if stunned > 0:
            enemy_stun[enemy] = stunned - delta
            continue
        var poison: float = enemy_poison.get(enemy, 0.0)
        if poison > 0:
            enemy_poison[enemy] = maxf(0.0, poison - delta)
            enemy_hp[enemy] = float(enemy_hp.get(enemy, 0.0)) - 20.0 * delta
        var diff := player.position - enemy.position
        diff.y = 0
        var dist := diff.length()
        if dist > 5.0:
            enemy.position += diff.normalized() * 2.7 * delta
        elif dist > 2.0 and rng.randf() < delta * 0.8:
            enemy.position -= diff.normalized() * 1.2 * delta
        if dist < 2.2 and rng.randf() < delta * 0.5:
            player_hp -= 120
            _toast("Soul Eater struck you!")
        if float(enemy_hp.get(enemy, 0.0)) <= 0:
            enemy.queue_free()
            enemies.erase(enemy)
            enemy_hp.erase(enemy)
            enemy_max_hp.erase(enemy)
            enemy_stun.erase(enemy)
            enemy_poison.erase(enemy)
            _add_ult(1.0)
            if mode == "Training":
                _respawn_training_bot()
            else:
                _toast("Demon defeated!")
    if player_hp <= 0:
        _toast("You were defeated — respawning")
        player_hp = HP[selected]
        player.position = Vector3(0, 0, 8)

func _respawn_training_bot() -> void:
    var bot := _make_hero_visual(Vector3(rng.randf_range(-8, 8), 0, -9), rng.randi_range(0, 3), false)
    bot.name = "Soul Eater"
    enemies.append(bot)
    enemy_hp[bot] = 5500.0
    enemy_max_hp[bot] = 5500.0
    enemy_stun[bot] = 0.0
    enemy_poison[bot] = 0.0

func _primary_attack() -> void:
    if screen != "game" or not match_running or primary_timer > 0:
        return
    primary_timer = 0.5 if selected == 0 else (0.3 if selected == 1 and ult_time > 0 else (0.8 if selected == 1 else (0.6 if selected == 2 else 1.25)))
    if mode == "Soul Striker":
        _hit_nearby(3.0, 200, false)
        return
    var range := [9.0, 5.0, 12.0, 12.0][selected]
    var damage := [375.0, 525.0, 400.0, 700.0][selected]
    if ult_time > 0:
        damage *= 1.1 if selected == 1 else 1.4
    if selected == 1:
        _hit_cone(range, 180, damage, true)
    elif selected == 2:
        _hit_cone(5.0, 360, damage, false)
        if player.position.distance_to(_nearest_enemy_position()) < 6.0:
            player_hp = minf(HP[selected], player_hp + 300)
    else:
        _fire_projectile(range, damage, selected == 3)
    _add_ult(1.0)

func _hit_cone(range_value: float, angle: float, damage: float, poison: bool) -> void:
    for enemy in enemies:
        var d: Vector3 = enemy.position - player.position
        d.y = 0
        var dist := d.length()
        if dist <= range_value and (angle >= 360 or aim_dir.dot(d.normalized()) >= cos(deg_to_rad(angle * 0.5))):
            _damage_enemy(enemy, damage)
            if poison:
                enemy_poison[enemy] = 3.0

func _fire_projectile(range_value: float, damage: float, homing: bool) -> void:
    var orb := _mesh(SphereMesh.new(), HERO_COLORS[selected], player.position + Vector3(0, 1.2, 0) + aim_dir * 1.1, Vector3(0.34, 0.34, 0.34))
    add_child(orb)
    projectiles.append({"node": orb, "dir": aim_dir, "speed": 19.0, "range": range_value, "travel": 0.0, "damage": damage, "homing": homing})

func _tick_projectiles(delta: float) -> void:
    for shot in projectiles.duplicate():
        var node: Node3D = shot.node
        if not is_instance_valid(node):
            projectiles.erase(shot)
            continue
        var dir: Vector3 = shot.dir
        if shot.homing and not enemies.is_empty():
            var target := _nearest_enemy_position()
            var toward := target - node.position
            toward.y = 0
            if toward.length() > 0.1:
                dir = dir.lerp(toward.normalized(), delta * 1.5).normalized()
        var step := float(shot.speed) * delta
        node.position += dir * step
        shot.travel += step
        var hit := false
        for enemy in enemies:
            if node.position.distance_to(enemy.position + Vector3(0, 1, 0)) < 1.0:
                _damage_enemy(enemy, float(shot.damage))
                if selected == 1:
                    enemy_poison[enemy] = 3.0
                hit = true
                break
        if hit or shot.travel >= shot.range:
            node.queue_free()
            projectiles.erase(shot)

func _use_skill(which: int) -> void:
    if screen != "game" or cooldowns[which] > 0:
        return
    if which == 0:
        if selected == 0:
            cooldowns[0] = 8.0 if ult_time <= 0 else 0.5
            for enemy in enemies:
                var d := enemy.position - player.position
                d.y = 0
                if d.length() <= 5 and aim_dir.dot(d.normalized()) > 0.65:
                    for n in range(4): _damage_enemy(enemy, 600 * (1.4 if ult_time > 0 else 1.0))
                    enemy.position += aim_dir * 1.3
                    break
            _add_ult(2.5)
        elif selected == 1:
            cooldowns[0] = 7.0 if ult_time <= 0 else 0.5
            _fire_projectile(8.0, 800.0, true)
            _add_ult(1.8)
        elif selected == 2:
            cooldowns[0] = 4.0
            player_hp = minf(HP[selected], player_hp + 924)
            _toast("Support pulse: +924 HP")
            _add_ult(2.0)
        else:
            cooldowns[0] = 3.5
            _hit_cone(8, 360, 900, false)
            _toast("Radiant dash!")
            _add_ult(1.6)
    else:
        if selected == 0:
            cooldowns[1] = 15.0 if ult_time <= 0 else 1.0
            _hit_cone(3.0, 75, 2300 * (1.4 if ult_time > 0 else 1.0), false)
            for enemy in enemies:
                if enemy.position.distance_to(player.position) < 3.0: enemy_stun[enemy] = 2.0
            _add_ult(4.0)
        elif selected == 1:
            cooldowns[1] = 20.0
            _hit_cone(7.0, 35, 900, false)
            for enemy in enemies:
                if enemy.position.distance_to(player.position) < 7.0 and aim_dir.dot((enemy.position-player.position).normalized()) > 0.65:
                    enemy_stun[enemy] = 4.0
                    _damage_enemy(enemy, 3600)
                    player_hp = minf(HP[selected], player_hp + 1080)
            _add_ult(4.0)
        elif selected == 2:
            cooldowns[1] = 1.0
            _switch_chichi_mode()
            _add_ult(0.0)
        else:
            cooldowns[1] = 17.5
            _fire_projectile(9.0, 2950.0, true)
            _add_ult(2.7)

func _switch_chichi_mode() -> void:
    _hit_cone(3.0, 360, 500, false)
    _toast("Chichi switches stance!")

func _use_ultimate() -> void:
    if ult_charge < 100:
        _toast("Ultimate charge: %d%%" % int(ult_charge))
        return
    ult_charge = 0
    ult_time = 7.5 if selected == 0 else 5.0
    if selected == 3:
        _hit_cone(24, 360, 5400, false)
        _toast("DRACO — celestial dragon impact!")
    elif selected == 1:
        for enemy in enemies:
            if enemy.position.distance_to(player.position) < 14:
                _damage_enemy(enemy, 4000)
                enemy_stun[enemy] = 0.5
        _toast("MIYUKI — Soulstorm unleashed!")
    elif selected == 2:
        for enemy in enemies:
            enemy_stun[enemy] = 1.0
        _toast("CHICHI — spirit guardians (prototype)")
    else:
        _toast("AKIMITSU — purple flame awakening!")

func _dash() -> void:
    if screen != "game" or dash_timer > 0:
        return
    dash_timer = 5.0
    player.position += aim_dir * 4.2
    player.position.x = clampf(player.position.x, -16, 16)
    player.position.z = clampf(player.position.z, -16, 16)

func _damage_enemy(enemy: Node3D, damage: float) -> void:
    if enemy_hp.has(enemy):
        enemy_hp[enemy] = float(enemy_hp[enemy]) - damage
        _add_ult(0.25)
        var flash := _mesh(SphereMesh.new(), Color(1, 0.8, 0.4, 0.7), enemy.position + Vector3(0, 1.2, 0), Vector3(0.6, 0.6, 0.6))
        add_child(flash)
        var tween := create_tween()
        tween.tween_property(flash, "scale", Vector3(1.7, 1.7, 1.7), 0.15)
        tween.tween_callback(flash.queue_free)

func _hit_nearby(radius: float, damage: float, _pull: bool) -> void:
    for enemy in enemies:
        if enemy.position.distance_to(player.position) < radius:
            _damage_enemy(enemy, damage)

func _nearest_enemy_position() -> Vector3:
    if enemies.is_empty(): return player.position + aim_dir * 5
    var nearest: Node3D = enemies[0]
    for e in enemies:
        if e.position.distance_to(player.position) < nearest.position.distance_to(player.position): nearest = e
    return nearest.position

func _add_ult(amount: float) -> void:
    ult_charge = minf(100.0, ult_charge + amount)

func _update_hud() -> void:
    hp_label.text = "%s  HP %d / %d" % [HEROES[selected], int(player_hp), int(HP[selected])]
    charge_label.text = "ULT %d%%   |   Q %.1fs   E %.1fs   DASH %.1fs" % [int(ult_charge), cooldowns[0], cooldowns[1], dash_timer]
    if mode == "Soul Striker":
        status_label.text = "SOUL STRIKER   %d  —  %d   •   Aim at the core and strike!" % [score[0], score[1]]

func _toast(text: String) -> void:
    if toast_label != null and is_instance_valid(toast_label):
        toast_label.queue_free()
    toast_label = _label(ui, text, Vector2(400, 90), Vector2(480, 45), 20, Color("#ffe39a"))
    var tween := create_tween()
    tween.tween_interval(2.4)
    tween.tween_callback(toast_label.queue_free)

func _spawn_pickup() -> void:
    var pickup := _mesh(SphereMesh.new(), Color("#f5da6e"), Vector3(rng.randf_range(-12, 12), 0.7, rng.randf_range(-12, 12)), Vector3(0.5, 0.5, 0.5))
    add_child(pickup)

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_SIZE_CHANGED and ui != null:
        pass

func _input(event: InputEvent) -> void:
    if screen == "game" and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        _update_aim(event.position)
