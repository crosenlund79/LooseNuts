class_name DeviceAssigner
extends RefCounted
## Gives each player their own physical controller.  Controllers are handed
## out in connection order (first controller -> player 1, second -> player 2)
## and survive unplug/replug: a reconnected pad returns to a free player.
## Players without a controller keep their keyboard fallback.

var players: Array[PlayerInput] = []


func _init(player_inputs: Array[PlayerInput]) -> void:
	players = player_inputs


## Assigns all currently connected pads (call at start).
func assign_all(connected: Array) -> void:
	for p in players:
		if p.joy_device >= 0 and not connected.has(p.joy_device):
			p.joy_device = -1
	for d in connected:
		connect_device(d)


func connect_device(device: int) -> int:
	for p in players:
		if p.joy_device == device:
			return p.player
	for p in players:
		if p.joy_device < 0:
			p.joy_device = device
			return p.player
	return -1


func disconnect_device(device: int) -> void:
	for p in players:
		if p.joy_device == device:
			p.joy_device = -1
