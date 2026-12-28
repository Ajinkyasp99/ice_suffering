class_name Tuning
extends Resource
## Every gameplay number. Edit data/slope_tuning.tres to tune without code changes.

@export_group("Speed")
## The ride rolls off gently at this speed, in m/s, and gathers speed by itself.
@export var roll_speed: float = 5.0
@export var start_seconds: float = 3.5
## Speed after the start. It never drops below the cruising speed, and that slowly grows.
@export var cruise_speed: float = 46.0
@export var cruise_speed_late: float = 62.0
@export var grow_seconds: float = 110.0
## How much of a ride's speed strength reaches the cruising speed.
@export var power_share: float = 0.32
## Extra cruising speed on the blue ice.
@export var ice_speed: float = 4.0
## Speed gained on the way down a hill. It is never lost on the way up.
@export var downhill_pull: float = 11.0
@export var pad_boost: float = 11.0
## Seconds for extra speed to fade back to the cruising speed. Glide makes it last longer.
@export var fade_seconds: float = 2.6
## Below the cruising speed, the ride catches up this fast, in m/s each second.
@export var catch_up: float = 14.0
@export var speed_cap: float = 82.0

@export_group("Air")
@export var gravity: float = 20.0
## Gravity grows with speed by this power above gravity_speed, so that jumps keep their rhythm.
@export var gravity_speed: float = 48.0
@export var gravity_speed_power: float = 1.3
## Extra gravity while diving, so skilled players can land on a down slope.
@export var dive_gravity: float = 2.4
@export var hop_speed: float = 8.5

@export_group("Jetpack")
@export var jet_seconds: float = 7.0
@export var jet_speed: float = 54.0
## How quickly the speed moves to jet_speed, in m/s each second.
@export var jet_push: float = 14.0
@export var jet_steer_response: float = 0.16

@export_group("Flips")
@export var flip_seconds: float = 0.72
## A jump shorter than this has no room for a flip.
@export var flip_seconds_min: float = 0.40
## Speed gained for each flip of the player's own, on landing.
@export var flip_boost: float = 2.5

@export_group("Steering")
@export var side_speed: float = 24.0
## Seconds to reach about two thirds of a new side speed. Ice slides a little and air is a little softer, but all
## must feel like the same ride, because hills switch between them all the time.
@export var steer_response: float = 0.11
@export var ice_steer_response: float = 0.14
@export var air_steer_response: float = 0.16
## Seconds for the push itself to build up, so that a turn starts softly instead of with a jolt.
@export var steer_ease: float = 0.05
## Finger travel for full steering, as a fraction of screen width.
@export var steer_reach: float = 0.17

@export_group("Money")
@export var coins_per_100_m: float = 4.0
@export var coins_per_air_second: float = 1.0
@export var coins_per_flip: float = 2.0
@export var coins_per_close_call: float = 5.0
## For getting away from an avalanche.
@export var coins_per_escape: float = 50.0

@export_group("Camera")
@export var fov_min: float = 62.0
@export var fov_max: float = 82.0
@export var fov_low_speed: float = 25.0
