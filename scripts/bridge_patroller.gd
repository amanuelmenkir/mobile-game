extends RefCounted
## One-dimensional sentry. The caller supplies visibility after checking floor and cover.
enum State { PATROL, IDLE, SUSPICIOUS, INVESTIGATING, ALERT, BLOCKING }
var state := State.PATROL
var x := 1540.0
var facing := -1
var patrol := Vector2(1440,1620)
var disturbance := 0.0
var wait := 0.0
var alarm := 0.0
var destination := 1440.0
var returning := false

func investigate(source: float) -> void:
    state = State.INVESTIGATING
    disturbance = source
    wait = 7.0
    alarm = 0.0
    returning = false

func move(target: float, speed: float, dt: float) -> void:
    if absf(target-x) > 1:
        facing = 1 if target > x else -1
    x = move_toward(x,target,speed*dt)

func advance(dt: float, thief: float, exposed: bool) -> bool:
    var gap := absf(thief-x)
    if exposed and gap <= 32:
        return true
    var sees := exposed and gap < 225 and (thief-x)*facing > 0
    if sees or (exposed and gap < 81):
        alarm += dt
        if gap < 81:
            state = State.BLOCKING
            move(thief,108,dt)
        elif alarm > 0.60:
            state = State.ALERT
            move(thief,159,dt)
        else:
            state = State.SUSPICIOUS
        return false
    alarm = 0.0
    if state in [State.BLOCKING,State.ALERT,State.SUSPICIOUS]:
        state = State.INVESTIGATING if wait > 0 and disturbance > 0 else State.PATROL
    match state:
        State.INVESTIGATING:
            if returning:
                move(patrol.x,132,dt)
                if x == patrol.x:
                    state = State.PATROL
                    disturbance = 0
                    destination = patrol.y
            elif absf(x-disturbance) > 1:
                move(disturbance,175,dt)
            else:
                wait -= dt
                if wait <= 0:
                    returning = true
        State.PATROL:
            move(destination,53,dt)
            if x == destination:
                state = State.IDLE
                wait = 1.1
                destination = patrol.y if destination == patrol.x else patrol.x
        State.IDLE:
            wait -= dt
            if wait <= 0:
                state = State.PATROL
    return false
