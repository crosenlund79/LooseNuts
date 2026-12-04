class_name InputFrame
extends RefCounted
## One player's controls for one frame (device independent).

var move := Vector2.ZERO        # stick / keys, x right, y down (screen space)
var interact := false           # held
var pickup := false             # held
var throttle := 0.0             # 0..1
var brake := 0.0                # 0..1 (brake, then reverse)
var confirm := false            # held: start / restart
# edge flags, filled in by PlayerInput
var interact_pressed := false
var pickup_pressed := false
var confirm_pressed := false


func copy_held_from(o: InputFrame) -> void:
	move = o.move
	interact = o.interact
	pickup = o.pickup
	throttle = o.throttle
	brake = o.brake
	confirm = o.confirm
