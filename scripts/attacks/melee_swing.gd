class_name MeleeSwing
extends Resource
## The settings for one swing of a melee combo.

@export var damage: float = 10.0
## Seconds from starting the swing until it hits.
@export var windup: float = 0.1
## Seconds after the hit before the swing is over.
@export var recovery: float = 0.2
## How far the swing reaches from the attacker's center, in metres.
@export var reach: float = 2.5
## Width of the swing in degrees, centered on the facing direction.
@export_range(10.0, 360.0) var arc: float = 120.0
## Looks only: whether the blade goes from right to left, and how thick its slice is.
@export var right_to_left: bool = true
@export var slice_strength: float = 1.0
@export var sound: AudioStream
