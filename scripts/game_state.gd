extends Node

# Global
@onready var paperclips: BigInteger = BigInteger.zero()
@onready var wire: BigInteger = BigInteger.from_int(1000)
@onready var logs: Array[String] = []

# Stage 1
@onready var money: Currency = Currency.zero()
@onready var unsold_paperclips: BigInteger = BigInteger.zero()
@onready var price_per_clip: Currency = Currency.zero()
@onready var marketing_level: int = 1
@onready var marketing_level_upgrade_cost: Currency = Currency.from_string("100.00")
@onready var public_demand: float = 1.0
