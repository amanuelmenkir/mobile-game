extends Resource
## Distances are logical pixels, angles are full cone widths, and timings are seconds.

@export_group("Patrol")
@export_range(1.0, 450.0) var patrol_speed := 64.0

@export_group("Investigation")
@export_range(25.0, 500.0) var investigate_range := 162.0
@export_range(15.0, 160.0) var investigate_angle := 76.0
@export_range(0.0, 2.0) var listen_seconds := 0.24
@export_range(1.0, 450.0) var investigate_speed := 215.0

@export_group("Search")
@export_range(25.0, 500.0) var search_range := 166.0
@export_range(15.0, 160.0) var search_angle := 94.0
@export_range(0.1, 30.0) var bell_search_seconds := 13.0
@export_range(0.1, 30.0) var trail_search_seconds := 2.4
@export_range(0.1, 5.0) var search_turn_seconds := 0.95

@export_group("Detection Meter")
@export_range(0.05, 3.0) var detection_threshold := 0.6
## Seconds of accumulated sight removed per second without visibility.
@export_range(0.1, 5.0) var detection_decay_rate := 1.5
@export var pause_to_listen_on_sighting := true
@export var debug_detection := false

@export_group("Confirmed Sighting")
@export_range(25.0, 500.0) var alert_range := 170.0
@export_range(15.0, 160.0) var alert_angle := 78.0
@export_range(0.1, 3.0) var alert_seconds := 0.55
@export_range(25.0, 500.0) var chase_range := 185.0
@export_range(15.0, 160.0) var chase_angle := 84.0
@export_range(0.0, 3.0) var lost_sight_seconds := 0.65

@export_group("Return to Patrol")
@export_range(25.0, 500.0) var return_range := 150.0
@export_range(15.0, 160.0) var return_angle := 44.0
@export_range(1.0, 450.0) var return_speed := 110.0
