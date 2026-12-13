extends Resource
## Rung coordinates are the source of truth for planted hands and boots.

const STEPS := 5
const MOUNT := 0.42
const STEP_TIME := 0.39
const TOP_OUT := 0.62
const DURATION := MOUNT + STEPS * STEP_TIME + TOP_OUT

var rail_slide := false
var torso_offset := Vector2.ZERO

@export var spacing := 23.0
@export var first_rung_offset := 21.0
@export var center_x := 561.0
@export var ground := 521.0
@export var platform := 304.0
var root := Vector2.ZERO
var tilt := 0.0
var points: Array[Vector2] = []
var anchors: Array[Vector2] = []
var planted: Array[bool] = []

@export var landing_x := 560.0
var cursor := 0.0
var direction := 1
var playing := false

# Geometry is in world pixels; rates are independent of frame rate.
var upper_landing_x := INF  # Defaults to the same approach as the lower landing.
@export var rail_half_width := 18.0
@export var climb_speed := 23.0 / STEP_TIME
@export var slide_speed := 217.0 / 0.77
@export var grip_time := 0.19
@export var settle_time := 0.20

func step_count() -> int:
    return maxi(1, floori((ground-platform-first_rung_offset)/spacing)-3)

func duration() -> float:
    if rail_slide:
        return grip_time + (ground-platform)/slide_speed + settle_time
    return MOUNT + step_count()*spacing/climb_speed + TOP_OUT

static func closest_route(ladders: Array, start: float, destination: float) -> float:
    var best := float(ladders[0])
    for x: float in ladders:
        var distance := absf(start-x) + absf(destination-x)
        var previous := absf(start-best) + absf(destination-best)
        if distance < previous or (is_equal_approx(distance,previous) and absf(start-x)<absf(start-best)):
            best = x
    return best

func begin(travel_direction: int) -> void:
    torso_offset = Vector2.ZERO
    direction = travel_direction
    rail_slide = direction < 0
    seek(0.0)
    playing = true

func seek(seconds: float) -> void:
    cursor = clampf(seconds,0.0,duration())
    if rail_slide:
        sample_slide(cursor)
    else:
        sample(cursor)

func advance(delta: float) -> void:
    if playing:
        seek(cursor + delta)
        playing = cursor < duration()

func rung(index: int, side: int, inset: float) -> Vector2:
    var height := platform if index < 0 else minf(ground, platform + first_rung_offset + spacing * index)
    return Vector2(center_x + side * inset, height)

func sample(seconds: float) -> void:
    var steps := step_count()
    var step_time := spacing / climb_speed
    var climb_time := clampf(seconds - MOUNT, 0.0, steps * step_time)
    var coordinate := climb_time / step_time
    var step_index := mini(floori(coordinate), steps - 1)
    var phase := coordinate - step_index
    var swap := step_index % 2 == 1
    var hand := 1 if swap else 0
    var boot := 2 if swap else 3
    var low := steps - step_index
    var foot_low := low + 3
    var side := -1 if swap else 1
    var from: Array[Vector2] = [
        rung(low if not swap else low - 1, 1, 13),
        rung(low if swap else low - 1, -1, 13),
        rung(foot_low if swap else foot_low - 1, 1, 11),
        rung(foot_low if not swap else foot_low - 1, -1, 11),
    ]
    var to := from.duplicate()
    to[hand] = rung(low - 2, side, 13)
    to[boot] = rung(foot_low - 2, -side, 11)
    var hand_phase := smoothstep(0.04, 0.64, phase)
    var boot_phase := smoothstep(0.29, 0.93, phase)
    points.assign(from)
    anchors.assign(from)
    planted.assign([true, true, true, true])
    swing(hand, from[hand], to[hand], hand_phase, side * 5.0)
    swing(boot, from[boot], to[boot], boot_phase, -side * 5.5)
    var weight := smoothstep(0.12, 0.86, phase)
    root = Vector2(center_x + side * sin(phase * PI) * 1.8,
        maxf(platform, minf(ground, rung(steps+3, 0, 0).y + 2.0) - spacing * (step_index + weight)))
    tilt = side * sin(phase * PI) * 0.075

    if seconds < MOUNT:
        var t := smoothstep(0, MOUNT, seconds)
        var standing := Vector2(landing_x, ground)
        var pose: Array[Vector2] = [
            standing + Vector2(3,-32), standing + Vector2(-10,-33),
            standing + Vector2(7,0), standing + Vector2(-7,0),
        ]
        root = standing.lerp(root, t)
        for index in points.size():
            var delay := 0.0 if index < 2 else 0.19
            var reach := smoothstep(delay, 1.0, t)
            points[index] = pose[index].lerp(points[index], reach)
            planted[index] = is_equal_approx(reach, 1.0)
    elif seconds > MOUNT + steps * step_time:
        var t := clampf((seconds - MOUNT - steps * step_time) / TOP_OUT, 0.0, 1.0)
        var standing := Vector2(upper_landing_x if is_finite(upper_landing_x) else landing_x, platform)
        var pose: Array[Vector2] = [
            standing + Vector2(3,-32), standing + Vector2(-10,-33),
            standing + Vector2(7,0), standing + Vector2(-7,0),
        ]
        root = root.lerp(standing, smoothstep(0.04, 0.91, t))
        for index in points.size():
            var release := smoothstep(0.27 if index < 2 else 0.02, 0.92, t)
            points[index] = points[index].lerp(pose[index], release)
            if index >= 2:
                points[index].x += sin(release * PI) * (8.0 if index == 2 else -5.0)
            planted[index] = is_zero_approx(release)
        tilt = 0.13 * sin(PI * t)

func swing(index: int, from: Vector2, to: Vector2, phase: float, clearance: float) -> void:
    points[index] = from.lerp(to, phase)
    points[index].x += clearance * sin(PI * phase)
    var arrived := is_equal_approx(phase, 1.0)
    planted[index] = is_zero_approx(phase) or arrived
    anchors[index] = to if arrived else from

func sample_slide(seconds: float) -> void:
    var bottom := duration() - settle_time
    var grab := smoothstep(0, grip_time, seconds)
    var fall := smoothstep(grip_time, bottom, seconds)
    var release := smoothstep(bottom, duration(), seconds)
    var hold := grab * (1.0-release)
    var squash := sin(release*PI)
    var start := upper_landing_x if is_finite(upper_landing_x) else landing_x
    root = Vector2(lerpf(lerpf(start,center_x,grab),landing_x,release),lerpf(platform + minf(40.0, (ground-platform)*0.25)*grab, ground, fall))
    torso_offset.y = 3*sin(grab*PI) + 5*squash
    var speed_weight := sin(PI * fall)
    tilt = (-0.09 - 0.045 * speed_weight) * hold + 0.08 * squash
    torso_offset.y -= 1.8 * speed_weight
    points.resize(4)
    for i in 2:
        var side := 1 if i == 0 else -1
        var rest := Vector2(3 if i == 0 else -10,-32 if i == 0 else -33)
        var grip := Vector2(rail_half_width*side,-67 if i == 0 else -58)
        var contact := Vector2(center_x + grip.x, maxf(platform, root.y + grip.y))
        points[i] = (root + rest + Vector2(0,4*squash)).lerp(contact,hold)
        var boot := Vector2(7*side,0)
        var tucked := Vector2(12*side,-8 if i == 0 else -15)
        tucked += Vector2(side * 1.5, -3.0) * speed_weight
        points[i+2] = root + boot.lerp(tucked,hold)
    anchors.assign(points)
    planted.assign([false,false,release >= 0.99,release >= 0.99])
