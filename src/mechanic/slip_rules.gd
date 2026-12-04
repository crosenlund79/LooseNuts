class_name SlipRules
extends RefCounted
## When a mechanic loses traction in spilled oil.

const SLIP_SPEED := 2.4        # m/s; walking slowly (half stick) through oil is safe
const SLIDE_TIME := 0.55
const FALLEN_TIME := 1.35
const GETUP_TIME := 0.6
const IMMUNE_TIME := 2.4       # after getting up: cannot slip again (no slip-lock)


static func should_slip(in_oil: bool, speed: float, immune_left: float) -> bool:
	return in_oil and speed >= SLIP_SPEED and immune_left <= 0.0


## Total time a slip takes a mechanic out of action.
static func downtime() -> float:
	return SLIDE_TIME + FALLEN_TIME + GETUP_TIME
