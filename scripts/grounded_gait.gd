extends RefCounted
## The cels describe one full left/right stride. Within each half, its support
## foot retreats exactly as far as the actor advances in the world.
var phase := 0.25
var stride := 0.0
var direction := 1

func reset() -> void:
    phase = 0.25
    stride = 0.0

func advance(displacement: float, facing: int, next_stride: float) -> void:
    if stride > 0.0:
        if direction != facing:
            phase = fposmod(1.0 - phase, 1.0)
        if not is_equal_approx(stride, next_stride):
            var half := floorf(phase * 2.0) * 0.5
            var contact_x := support_x(phase, stride)
            phase = half + clampf(0.25 - contact_x / next_stride, 0.0, 0.499999)
    else:
        # The idle near boot is roughly five pixels in front of the actor anchor.
        phase = 0.25 - 5.0 / next_stride
    direction = facing
    stride = next_stride
    phase = fposmod(phase + displacement * facing / stride, 1.0)

static func support_x(value: float, distance: float) -> float:
    return (0.25 - fposmod(value, 0.5)) * distance

func plant_correction(cel_phase: float) -> float:
    return direction * (support_x(phase, stride) - support_x(cel_phase, stride))
