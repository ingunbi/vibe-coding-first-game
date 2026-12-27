extends Node2D

# 첫 관문은 매번 같고, 다음부터는 기둥 사이가 조금씩 달라진다.
const FIRST_GAP := 202
const MIN_GAP := 148
const MAX_GAP := 174
const SPEED := 210.0
const GRAVITY := 1440.0
const LIFT := -408.0
# 초반에는 정해진 순서로 관문을 배치하고, 이후에는 높이를 무작위로 정한다.
const ROUTE := [276, 172, 291]
const X := 193.0
const FIRST := 508.0
const STEP := 308.0
const HALF_WIDTH := 34.0
const BODY := Vector2(24, 15)
enum Mode { TITLE, PLAY, PAUSED, LOST }

const RECORDS := "user://flight_records.cfg"
var records := ConfigFile.new()
var new_best := false
var previous_best := 0
var rng := RandomNumberGenerator.new()
var centers := {}
var gaps := {}
var last_center := 0
var next_index := 0
var mark := 0
var mark_at := -99.0

var sky = preload("res://sky.gd").new()
var art = preload("res://art.gd").new()
var ui = preload("res://display.gd").new()
var fx = preload("res://fx.gd").new()
var mode := Mode.TITLE
var t := 0.0
var distance := 0.0
var backdrop := 0.0
var y := 275.0
var vy := 0.0
var passed := 0
var mail := 0
var best := 0
var taken := {}
var sparks := []
var trail := []
var muted := false
var message := ""
var ended := 0.0

func _ready() -> void:
    fx.setup(self)
    records.load(RECORDS)
    muted = bool(records.get_value("settings", "muted", false))
    best = int(records.get_value("best", "score", records.get_value("best", "2", 0)))
    get_window().title = "하늘 우편배달"
    # PC 창의 가로세로 비율을 유지하고, 작은 화면에서도 제목 표시줄을 남긴다.
    if OS.has_feature("windows") and not OS.has_feature("editor"):
        var win := get_window()
        var area := DisplayServer.screen_get_usable_rect(win.current_screen)
        var fit := mini(80, mini((area.size.y - 76) / 9, (area.size.x - 48) / 16))
        if fit > 0:
            win.size = Vector2i(16, 9) * fit
            win.position = area.position + (area.size - win.size) / 2

func save_record() -> void:
    best = maxi(best, passed + mail)
    records.set_value("best", "score", best)
    if records.save(RECORDS) != OK:
        push_warning("이번 기록을 저장할 수 없습니다.")

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.PLAY:
        mode = Mode.PAUSED

func fill_route() -> void:
    while next_index <= passed + 3:
        if next_index < ROUTE.size():
            last_center = ROUTE[next_index]
        else:
            # 기둥을 빠져나온 뒤 오르내릴 수 있는 거리 안에서 높이를 정한다.
            var up := mini(125, last_center - 165)
            var down := mini(125, 344 - last_center)
            if down < 65 or (up >= 65 and rng.randi_range(0, 1) == 0):
                last_center -= rng.randi_range(65, up)
            else:
                last_center += rng.randi_range(65, down)
        # 관문이 보이기 전에 한 번만 정한다. 높이가 크게 바뀌면 여유를 준다.
        var opening := FIRST_GAP
        if next_index > 0:
            var steep := absi(last_center - int(centers[next_index - 1])) >= 105
            var narrow := int(gaps[next_index - 1]) < 156
            var minimum := 162 if steep or narrow else MIN_GAP
            opening = rng.randi_range(minimum, MAX_GAP)
        gaps[next_index] = opening
        centers[next_index] = last_center
        next_index += 1
    centers.erase(passed - 2)
    gaps.erase(passed - 2)
    taken.erase(passed - 2)

func sound(key: String) -> void:
    if not muted:
        fx.play(key)

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_SPACE: tap()
            KEY_R: launch()
            KEY_F11:
                var win := get_window()
                win.mode = Window.MODE_WINDOWED if win.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
            KEY_M:
                muted = not muted
                records.set_value("settings", "muted", muted)
                records.save(RECORDS)
            KEY_ESCAPE:
                if mode == Mode.PLAY:
                    mode = Mode.PAUSED
                elif mode == Mode.PAUSED:
                    mode = Mode.PLAY
                else:
                    mode = Mode.TITLE
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        tap()
    elif event is InputEventScreenTouch and event.pressed:
        tap()

func tap() -> void:
    if mode == Mode.PLAY:
        vy = LIFT
        sound("up")
    elif mode == Mode.PAUSED:
        mode = Mode.PLAY
    elif mode == Mode.TITLE or t - ended >= 0.32:
        launch()

func launch() -> void:
    mode = Mode.PLAY
    message = ""
    distance = 0.0
    passed = 0
    mail = 0
    previous_best = best
    new_best = false
    mark_at = -99.0
    next_index = 0
    centers.clear()
    gaps.clear()
    taken.clear()
    fill_route()
    sparks.clear()
    trail.clear()
    y = 275.0
    vy = LIFT
    sound("up")

func finish(reason: String) -> void:
    mode = Mode.LOST
    ended = t
    message = reason
    new_best = best > previous_best
    sound("hit")

func gate_x(i: int) -> float:
    return FIRST + STEP * i - distance

func _physics_process(delta: float) -> void:
    queue_redraw()
    if mode == Mode.PAUSED:
        return
    t += delta
    if mode == Mode.TITLE:
        backdrop += delta * 82.0
        return
    if mode != Mode.PLAY:
        return
    distance += SPEED * delta
    backdrop += SPEED * delta
    vy += GRAVITY * delta
    y += vy * delta
    trail.push_front(y)
    if trail.size() > 45:
        trail.pop_back()
    for j in range(sparks.size() - 1, -1, -1):
        if t - sparks[j].z > 0.55:
            sparks.remove_at(j)
    if y <= BODY.y:
        finish("너무 높이 날았어요")
        return
    if y >= 507 - BODY.y:
        finish("구름바다에 닿았어요")
        return
    var before := passed + mail
    for i in range(passed, next_index):
        var dx := gate_x(i) - X
        if dx > HALF_WIDTH + BODY.x:
            break
        var dy: float = absf(y - centers[i])
        if dx >= -HALF_WIDTH - BODY.x:
            if dy + BODY.y >= gaps[i] / 2.0:
                finish("%d번 관문에 부딪혔어요" % (i + 1))
                return
            if not taken.has(i) and absf(dx) <= 30.0 and dy <= 35.0:
                taken[i] = true
                mail += 1
                sparks.append(Vector3(gate_x(i), centers[i], t))
                sound("stamp")
        else:
            passed += 1
            fill_route()
            if passed % 10 == 0:
                mark = passed
                mark_at = t
    if passed + mail != before and passed + mail > best:
        save_record()

func _draw() -> void:
    sky.paint(self, backdrop, t)
    if mode == Mode.TITLE:
        ui.cover(self)
        return
    for i in range(maxi(0, passed - 1), next_index):
        var gx := gate_x(i)
        if gx > -45 and gx < 1006:
            ui.gate(self, gx, centers[i], gaps[i], i, taken.has(i))
    ui.wake(self)
    art.plane(self, Vector2(X, y), clampf(vy / 1200, -0.26, 0.39), t)
    ui.hud(self)
    if mode != Mode.PLAY:
        ui.result(self)
