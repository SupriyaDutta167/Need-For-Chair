class_name InputSource
extends Node

## Base interface for any controller feeding ChairInputPacket into ChairController.
## Subclasses: PlayerInputSource, AIInputSource, and future NetworkInputSource.

func get_input_packet(_delta: float) -> ChairInputPacket:
	return ChairInputPacket.new()
