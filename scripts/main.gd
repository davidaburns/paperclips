extends Node2D

@onready 
var paper_clips_label: Label = $Label

@onready
var paper_clips_count: BigInteger = BigInteger.zero()

func _ready() -> void:
	paper_clips_label.text = paper_clips_count.as_string()

func _process(delta: float) -> void:
	add_paperclips(BigInteger.from_int(int(delta * 10000 * Time.get_ticks_msec())))
	
func add_paperclips(amount: BigInteger):
	paper_clips_count = paper_clips_count.add(amount)
	if Engine.get_frames_drawn() % 3 == 0:
		paper_clips_label.text = "Paperclips %s" % paper_clips_count.as_decimal_string()
