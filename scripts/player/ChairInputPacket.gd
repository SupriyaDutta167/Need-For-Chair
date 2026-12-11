class_name ChairInputPacket
extends RefCounted

## Normalized control input frame consumed by ChairController.
## Shared identically by local keyboard/touch/gyro, AI drivers, and future Phase 2 network players.

var throttle: float = 0.0      # 0.0 .. 1.0
var brake: float = 0.0         # 0.0 .. 1.0 (also triggers reverse when stopped)
var steer: float = 0.0         # -1.0 (right) .. +1.0 (left) around +Y up
var drift: bool = false
var boost: bool = false
var jump: bool = false
var use_powerup: bool = false
