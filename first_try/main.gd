extends Node2D

# 관문의 위아래 기둥 사이 거리와 초당 이동 거리 (픽셀)
const GAP := 280.0
const SPEED := 175.0
const GRAVITY := 900.0
const LIFT := -300.0
# 초반에는 정해진 순서로 관문을 배치하고, 이후에는 높이를 무작위로 정한다.
const ROUTE := [276, 210, 301, 232, 193, 272, 334, 242]
const X := 193.0
const FIRST := 508.0
const STEP := 332.0
const HALF_WIDTH := 34.0
const BODY := Vector2(24, 15)
enum Mode { TITLE, PLAY, PAUSED, LOST }

const RECORDS := "user://flight_records.cfg"
var records := ConfigFile.new()
var new_best := false
var previous_best := 0
var rng := RandomNumberGenerator.new()
var centers := {}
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
            # 연달아 나오는 두 관문의 중심 높이 차이를 80픽셀 이내로 제한한다.
            var lo := maxi(193, last_center - 80)
            var hi := mini(334, last_center + 80)
            var h := rng.randi_range(lo, hi)
            if absi(h - last_center) < 26:
                h = hi if last_center < 264 else lo
            last_center = h
        centers[next_index] = last_center
        next_index += 1
    centers.erase(passed - 2)
    taken.erase(passed - 2)

func sound(key: String) -> void:
    if not muted:
        fx.play(key)

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_SPACE: tap()
            KEY_R: launch()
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
            if dy + BODY.y >= GAP / 2.0:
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
            ui.gate(self, gx, centers[i], i, taken.has(i))
    ui.wake(self)
    art.plane(self, Vector2(X, y), clampf(vy / 1200, -0.26, 0.39), t)
    ui.hud(self)
    if mode != Mode.PLAY:
        ui.result(self)
