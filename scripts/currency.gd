class_name Currency
extends RefCounted

var cents: int = 0

static func zero() -> Currency:
	return Currency.from_cents(0)

static func from_cents(c: int) -> Currency:
	var result = Currency.new()
	result.cents = c
	
	return result

static func from_string(s: String) -> Currency:
	s = s.strip_edges()
	if s.length() == 0:
		push_error("Currency: Input is empty")
		return Currency.new()
		
	@warning_ignore("shadowed_global_identifier")
	var sign := 1
	if s[0] == "-":
		sign = -1
		s = s.substr(1)
	if s.length() > 0 and s[0] == "$":
		s = s.substr(1)
		
	var parts := s.split(".")
	if parts.size() > 2:
		push_error("Currency: Multiple decimal points")
		return Currency.zero()
		
	@warning_ignore("shadowed_variable")
	var dollars := int(parts[0]) if parts[0] != "" else 0
	
	@warning_ignore("shadowed_variable")
	var cents := 0
	
	if parts.size() == 2:
		var cents_str = parts[1]
		if cents_str.length() == 1:
			cents_str += "0"
		elif cents_str.length() > 2:
			cents_str = cents_str.substr(0, 2)
			
		cents = int(cents_str)
		
	return Currency.from_cents(sign * (dollars * 100 + cents))

func add(other: Currency) -> Currency:
	return Currency.from_cents(cents + other.cents)
	
func sub(other: Currency) -> Currency:
	return Currency.from_cents(cents - other.cents)
	
func is_negative() -> bool:
	return cents < 0
	
func dollars() -> int:
	@warning_ignore("integer_division")
	return absi(cents) / 100

func coins() -> int:
	return absi(cents) % 100
	
func equals(other: Currency) -> bool:
	return cents == other.cents
	
func less_than(other: Currency) -> bool:
	return cents < other.cents
	
func greater_than(other: Currency) -> bool:
	return cents > other.cents
	
func _to_string() -> String:
	@warning_ignore("shadowed_global_identifier")
	var sign := "-" if cents < 0 else ""
	return "%s%d.%02d" % [sign, dollars(), coins()]
