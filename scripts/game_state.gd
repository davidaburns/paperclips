extends Node

# Global
@onready var paperclips: BigInteger = BigInteger.zero()
@onready var logs: Array[String] = []

# Stage 1
@onready var money: Currency = Currency.zero()
@onready var price_per_clip: Currency = Currency.zero()
@onready var marketing_level: int = 1
@onready var demand: float = 1.0
