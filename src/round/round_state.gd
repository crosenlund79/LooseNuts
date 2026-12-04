class_name RoundState
extends RefCounted
## Shared round timer, score and star rating.  Pure logic, no nodes.

var config: RoundConfig
var time_left := 0.0
var score := 0
var delivered := 0
var running := false
var ended := false


func _init(cfg: RoundConfig) -> void:
	config = cfg


func start() -> void:
	time_left = config.duration
	score = 0
	delivered = 0
	running = true
	ended = false


## Advances the timer.  Returns true on the frame the round ends.
func tick(dt: float) -> bool:
	if not running:
		return false
	time_left = maxf(0.0, time_left - dt)
	if time_left <= 0.0:
		running = false
		ended = true
		return true
	return false


## Awards points for a delivered car.  Points are given at most once per job,
## only for completed jobs and only while the round is running.
func award_delivery(job: ServiceJob) -> int:
	if not running or not job.mark_delivered():
		return 0
	score += config.points_per_delivery
	delivered += 1
	return config.points_per_delivery


func stars() -> int:
	return stars_for(score, config.star_thresholds)


static func stars_for(points: int, thresholds: PackedInt32Array) -> int:
	var n := 0
	for t in thresholds:
		if points >= t:
			n += 1
	return n
