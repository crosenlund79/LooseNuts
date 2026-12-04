class_name CustomerQueue
extends RefCounted
## Customer arrivals and the outside queue, as pure logic.
##
## Cars wait in a single first-in-first-out lane.  The front car is admitted to
## the intake only when the intake is physically clear and the previous intake
## car has been collected by a mechanic, so cars never overlap and the queue
## cannot deadlock (it only ever moves forward).

var first_delay := 2.0
var interval := 26.0
var max_waiting := 3

var waiting: Array[int] = []
var intake_id := -1
var _timer := 0.0
var _next_id := 1


func _init(cfg: RoundConfig = null) -> void:
	if cfg:
		first_delay = cfg.first_arrival_delay
		interval = cfg.arrival_interval
		max_waiting = cfg.max_waiting
	reset()


func reset() -> void:
	waiting.clear()
	intake_id = -1
	_timer = first_delay


## Advances the arrival timer.  Returns the id of a newly arrived car, or -1.
## When the queue is full (or the spawn point is occupied) the arrival waits.
func update(dt: float, spawn_clear := true) -> int:
	_timer -= dt
	if _timer > 0.0:
		return -1
	_timer = 0.0
	if waiting.size() >= max_waiting or not spawn_clear:
		return -1
	var id := _next_id
	_next_id += 1
	waiting.append(id)
	_timer = interval
	return id


## Moves the front car to the intake when allowed.  Returns its id, or -1.
func try_admit(intake_clear: bool) -> int:
	if intake_id != -1 or not intake_clear or waiting.is_empty():
		return -1
	intake_id = waiting.pop_front()
	return intake_id


## Position in the outside queue (0 = front), or -1 if not waiting.
func slot_of(id: int) -> int:
	return waiting.find(id)


## A mechanic has taken over the intake car; the next car may follow once the
## intake area is clear.
func notify_collected(id: int) -> void:
	if intake_id == id:
		intake_id = -1


func remove(id: int) -> void:
	waiting.erase(id)
	if intake_id == id:
		intake_id = -1
