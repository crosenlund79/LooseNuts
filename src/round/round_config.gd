class_name RoundConfig
extends Resource
## Tunable values for one round of "The Oil Change".  The defaults are the
## provisional playtest values; edit `res://config/round_config.tres` to rebalance.

@export_group("Round and scoring")
@export var duration := 300.0
@export var points_per_delivery := 100
## Score needed for one, two and three stars.
@export var star_thresholds := PackedInt32Array([200, 400, 600])

@export_group("Customers")
@export var first_arrival_delay := 2.0
@export var arrival_interval := 26.0
## Cars that can wait outside at once (the intake car is not counted).
@export var max_waiting := 3

@export_group("Service")
@export var diagnose_time := 2.5
@export var oil_change_time := 4.0
@export var lift_travel_time := 2.2
## Chance (0..1) that an oil change spills oil on the floor.
@export_range(0.0, 1.0) var spill_chance := 0.35
@export var max_spills := 8

@export_group("Randomness")
## 0 = a different random sequence every round.
@export var rng_seed := 0
