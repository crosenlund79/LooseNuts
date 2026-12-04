class_name ServiceJob
extends RefCounted
## Service progress of one customer car.  Progress belongs to the car, so any
## mechanic can continue any unfinished step.

enum Step { COLLECT, ANALYSIS, LIFT_UP, OIL_CHANGE, LIFT_DOWN, DELIVER, DONE }

var id := 0
var collected := false
var diagnose_progress := 0.0
var diagnosed := false
var oil_progress := 0.0
var oil_changed := false
var delivered := false


func _init(job_id := 0) -> void:
	id = job_id


## Adds diagnosis progress (fraction of the whole task).  Returns true on the
## call that completes it.
func add_diagnose(fraction: float) -> bool:
	if diagnosed:
		return false
	diagnose_progress = minf(1.0, diagnose_progress + fraction)
	if diagnose_progress >= 1.0:
		diagnosed = true
		return true
	return false


## Oil can only be changed once the diagnosis has identified the problem.
func add_oil(fraction: float) -> bool:
	if oil_changed or not diagnosed:
		return false
	oil_progress = minf(1.0, oil_progress + fraction)
	if oil_progress >= 1.0:
		oil_changed = true
		return true
	return false


func is_complete() -> bool:
	return diagnosed and oil_changed


## Marks the job delivered.  Returns true exactly once, and only when complete.
func mark_delivered() -> bool:
	if delivered or not is_complete():
		return false
	delivered = true
	return true


## The next thing a mechanic needs to do with this car.
func next_step(raised: bool) -> Step:
	if delivered:
		return Step.DONE
	if not collected:
		return Step.COLLECT
	if not diagnosed:
		return Step.ANALYSIS
	if not oil_changed:
		return Step.OIL_CHANGE if raised else Step.LIFT_UP
	if raised:
		return Step.LIFT_DOWN
	return Step.DELIVER


## Unfinished service steps, used to explain why the exit gate stays shut.
func missing_steps() -> Array[Step]:
	var out: Array[Step] = []
	if not diagnosed:
		out.append(Step.ANALYSIS)
	if not oil_changed:
		out.append(Step.OIL_CHANGE)
	return out
