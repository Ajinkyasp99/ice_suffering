class_name Tuning
extends Resource
## Every gameplay number. Edit data/slope_tuning.tres to tune without code changes.

@export_group("Speed")
## The ride rolls off gently at this speed, in m/s, and gathers speed by itself.
@export var roll_speed: float = 5.0
@export var start_seconds: float = 7.0
## Speed after the start. Only the brake goes below the cruising speed, and that slowly grows.
@export var cruise_speed: float = 22.0
@export var cruise_speed_late: float = 32.0
@export var grow_seconds: float = 110.0
## How much of a ride's speed strength reaches the cruising speed.
@export var power_share: float = 0.32
## Extra cruising speed on the blue ice.
@export var ice_speed: float = 2.0
## Speed gained on the way down a hill. It is never lost on the way up.
@export var downhill_pull: float = 5.5
@export var pad_boost: float = 5.5
## Seconds for extra speed to fade back to the cruising speed. Glide makes it last longer.
@export var fade_seconds: float = 2.6
## Below the cruising speed, the ride catches up this fast, in m/s each second.
@export var catch_up: float = 7.0
@export var speed_cap: float = 42.0
## The brake slows the ride down to this speed, in m/s, and never stops it.
@export var brake_speed: float = 11.0
## The most speed that the brake takes, in m/s each second.
@export var brake_push: float = 12.0
## Seconds until the brake grips fully, so that it starts softly and a short touch on landing costs little.
@export var brake_ease: float = 0.3
## Extra speed, in m/s, while the player pushes with the sticks, and how quickly it comes and goes each second.
@export var push_speed: float = 6.0
@export var push_gain: float = 6.0
@export var push_fade: float = 3.0
## One short press gives a push of this many seconds.
@export var push_seconds: float = 0.9

@export_group("Air")
@export var gravity: float = 6.0
## Gravity grows with speed by this power above gravity_speed, so that jumps keep their rhythm.
@export var gravity_speed: float = 23.0
@export var gravity_speed_power: float = 1.6
## Extra gravity while diving, so skilled players can land on a down slope.
@export var dive_gravity: float = 2.4
@export var hop_speed: float = 4.5

@export_group("Jetpack")
@export var jet_seconds: float = 7.0
@export var jet_speed: float = 30.0
## How quickly the speed moves to jet_speed, in m/s each second.
@export var jet_push: float = 7.0
@export var jet_steer_response: float = 0.16

@export_group("Aeroplane")
@export var plane_seconds: float = 11.0
## Well above speed_cap. From high up the snow seems to go by slowly, so a flight has to be much faster than the ride.
@export var plane_speed: float = 62.0
## Metres above the lie of the land.
@export var plane_height: float = 42.0
## The parachute: how fast it flies, and how fast it comes down, also while the player pulls down.
@export var chute_speed: float = 30.0
@export var chute_sink: float = 6.0
@export var chute_fast_sink: float = 13.0
## Side speed that the player can give it, and that the wind takes.
@export var chute_steer: float = 12.0
@export var chute_wind: float = 3.2

@export_group("Balloon")
@export var balloon_seconds: float = 14.0
## As fast as the fastest ride. And with the rider on its ladder, close to the snow: as fast as a usual ride.
@export var balloon_speed: float = 42.0
@export var balloon_low_speed: float = 34.0

@export_group("Flips")
@export var flip_seconds: float = 0.72
## A jump shorter than this has no room for a flip.
@export var flip_seconds_min: float = 0.40
## Speed gained for each flip of the player's own, on landing.
@export var flip_boost: float = 1.2

@export_group("Steering")
@export var side_speed: float = 17.0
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
@export var coins_per_100_m: float = 11.0
@export var coins_per_air_second: float = 1.0
@export var coins_per_flip: float = 2.0
@export var coins_per_close_call: float = 5.0
## For getting away from an avalanche.
@export var coins_per_escape: float = 50.0

@export_group("Camera")
@export var fov_min: float = 62.0
@export var fov_max: float = 82.0
@export var fov_low_speed: float = 12.0
