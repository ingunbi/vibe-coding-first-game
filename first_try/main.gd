extends Node2D

# 관문 위아래 사이로 통과할 수 있는 높이(픽셀)
const GAP := 200.0

const SPEED := 175.0
const GRAVITY := 900.0
const LIFT := -300.0
const ROUTE := [276, 210, 301, 232, 193, 272, 334, 242]
const X := 193.0
const FIRST := 508.0
const STEP := 332.0
const HALF_WIDTH := 34.0
const BODY := Vector2(24, 15)
enum Mode { TITLE, PLAY, PAUSED, LOST, WON }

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

func sound(key: String) -> void:
    if not muted:
        fx.play(key)

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_SPACE: tap()
            KEY_R: launch()
            KEY_M: muted = not muted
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
    taken.clear()
    sparks.clear()
    trail.clear()
    y = 275.0
    vy = LIFT
    sound("up")

func finish(win: bool, reason: String) -> void:
    mode = Mode.WON if win else Mode.LOST
    ended = t
    message = reason
    best = maxi(best, passed + mail)
    sound("done" if win else "hit")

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
        finish(false, "너무 높이 날았어요")
        return
    if y >= 507 - BODY.y:
        finish(false, "구름바다에 닿았어요")
        return
    for i in range(passed, ROUTE.size()):
        var dx := gate_x(i) - X
        if dx > HALF_WIDTH + BODY.x:
            break
        var dy: float = absf(y - ROUTE[i])
        if dx >= -HALF_WIDTH - BODY.x:
            if dy + BODY.y >= GAP / 2.0:
                finish(false, "%d번 관문에 부딪혔어요" % (i + 1))
                return
            if not taken.has(i) and absf(dx) <= 30.0 and dy <= 35.0:
                taken[i] = true
                mail += 1
                sparks.append(Vector3(gate_x(i), ROUTE[i], t))
                sound("stamp")
        else:
            passed += 1
    if passed == ROUTE.size():
        finish(true, "편지를 모두 모았어요!" if mail == ROUTE.size() else "마지막 관문을 통과했어요!")

func _draw() -> void:
    sky.paint(self, backdrop, t)
    if mode == Mode.TITLE:
        ui.cover(self)
        return
    for i in ROUTE.size():
        var gx := gate_x(i)
        if gx > -45 and gx < 1006:
            ui.gate(self, gx, ROUTE[i], i, taken.has(i))
    ui.wake(self)
    art.plane(self, Vector2(X, y), clampf(vy / 1200, -0.26, 0.39), t)
    ui.hud(self)
    if mode != Mode.PLAY:
        ui.result(self)
