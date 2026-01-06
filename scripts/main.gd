extends Node2D

@onready var paperclips_label: Label = $PaperclipsLbl
@onready var available_funds_label: Label = $AvailableFundsLbl
@onready var unsold_inventory_label: Label = $UnsoldInventoryLbl

func _ready() -> void:
	var initial_amount: BigInteger = BigInteger.zero()
	var initial_currency: Currency = Currency.zero()
	
	add_paperclips(initial_amount)
	add_unsold_inventory(initial_amount)
	add_funds(initial_currency)
	

func _process(delta: float) -> void:
	pass

func _on_make_paperclip_btn_pressed():
	var amount: BigInteger = BigInteger.one()
	add_paperclips(amount)
	add_unsold_inventory(amount)
	
func add_paperclips(amount: BigInteger):
	GameState.paperclips = GameState.paperclips.add(amount)
	paperclips_label.text = "Paperclips %s" % GameState.paperclips.as_decimal_string()

func add_unsold_inventory(amount: BigInteger):
	GameState.unsold_paperclips = GameState.unsold_paperclips.add(amount)
	unsold_inventory_label.text = "Unsold Inventory: %s" % GameState.unsold_paperclips.to_string()
	
func add_funds(amount: Currency):
	GameState.money = GameState.money.add(amount)
	available_funds_label.text = "Available Funds: $%s" % GameState.money.to_string()
	
