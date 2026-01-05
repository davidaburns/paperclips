class_name BigInteger
extends RefCounted

const BASE: int = 10000
const BASE_DIGITS: int = 4

var digits: Array[int] = []
var negative: bool = false

static func zero() -> BigInteger:
	var bi: BigInteger = BigInteger.new()
	bi.digits.append(0)
	
	return bi
	
static func one() -> BigInteger:
	var bi: BigInteger = BigInteger.new()
	bi.digits.append(1)
	
	return bi
	
static func from_int(value: int) -> BigInteger:
	var bi = BigInteger.new()
	if value < 0:
		bi.negative = true
		value = -value
		
	if value == 0:
		bi.digits.append(0)
	else:
		while value > 0:
			bi.digits.append(value % BASE)
			value /= BASE
				
	return bi
	
static func from_string(s: String) -> BigInteger:
	var bi: BigInteger = BigInteger.new()
	s = s.strip_edges()
	
	if s.is_empty():
		bi.digits.append(0)
		return bi
	
	var start: int = 0
	if s[0] == '-':
		bi.negative = true
		start = 1
	elif s[0] == '+':
		start = 1
		
	while start < s.length() - 1 and s[start] == '0':
		start += 1
		
	s = s.substr(start)
	if s.is_empty() or not s.is_valid_int():
		bi.digits.append(0)
		bi.negative = false
		
		return bi
		
	var i: int = s.length()
	while i > 0:
		var chunk_start: int = max(0, i - BASE_DIGITS)
		var chunk: String = s.substr(chunk_start, i - chunk_start)
		
		bi.digits.append(int(chunk))
		i = chunk_start
		
	bi._normalize()
	return bi
	
func as_int() -> int:
	"""Converts to an integer (MAY OVERFLOW)"""
	var result: int = 0
	var multiplier: int = 1
	
	for d in digits:
		result += d * multiplier
		multiplier *= BASE
		
	return -result if negative else result
	
func as_string() -> String:
	if is_zero():
		return "0"
		
	var result: String = ""
	result += str(digits[-1])
	
	for i in range(digits.size() - 2, -1, -1):
		result += "%04d" % digits[i]
	
	if negative:
		result = "-" + result
		
	return result
	
func as_decimal_string() -> String:
	var result: String = str(digits[-1])
	for i in range(digits.size() -2, -1, -1):
		result += "%04d" % digits[i]
	
	var with_commas = ""
	var length = result.length()
	
	for i in range(length):
		with_commas += result[i]
		var remaining = length - 1 - i
		if remaining > 0 and remaining % 3 == 0:
			with_commas += ","
		
	if negative:
		with_commas = "-" + with_commas
	
	return with_commas
	
func is_zero() -> bool:
	return digits.size() == 1 and digits[0] == 0
	
func equals(other: BigInteger) -> bool:
	return _compare(other) == 0
	
func less_than(other: BigInteger) -> bool:
	return _compare(other) == -1
	
func greater_than(other: BigInteger) -> bool:
	return _compare(other) == 1
	
func add(other: BigInteger) -> BigInteger:
	if negative != other.negative:
		if negative:
			# -a + b = b -a
			return other.sub(self.abs())
		else:
			# a + (-b) = a - b
			return self.sub(other.abs())
	
	# Same signs, add magnitude, keep sign
	var result: BigInteger = BigInteger.new()
	result.negative = self.negative
	
	var carry = 0
	var max_len = maxi(self.digits.size(), other.digits.size())
	for i in range(max_len):
		var a = digits[i] if i < self.digits.size() else 0
		var b = other.digits[i] if i < other.digits.size() else 0
		
		var sum = a + b + carry
		result.digits.append(sum % BASE)
		
		@warning_ignore("integer_division")
		carry = sum / BASE
		
	if carry > 0:
		result.digits.append(carry)
	return result
	
func sub(other: BigInteger) -> BigInteger:
	if negative != other.negative:
		if negative:
			# -a - b = -(a+b)
			var pos_self = self.abs()
			var pos_other = other.abs()
			
			@warning_ignore("confusable_local_declaration")
			var result = pos_self.add(pos_other)
			result.negative = true
			
			return result
		else:
			# a - (-b) = a + b
			var pos_other = other.abs()
			return self.add(pos_other)
	
	var cmp = _compare_abs(other)
	if cmp == 0:
		return BigInteger.zero()
		
	var larger: BigInteger
	var smaller: BigInteger
	var result_negative: bool
	
	if cmp > 0:
		larger = self
		smaller = other
		result_negative = self.negative
	else:
		larger = other
		smaller = self
		result_negative = not self.negative
		
	var result: BigInteger = BigInteger.new()
	result.negative = result_negative
	
	var borrow = 0
	for i in range(larger.digits.size()):
		var a := larger.digits[i]
		var b := smaller.digits[i] if i < smaller.digits.size() else 0
		var diff = a - b - borrow
		
		if diff < 0:
			diff += BASE
			borrow = 1
		else:
			borrow = 0
			
		result.digits.append(diff)
		
	result._normalize()
	return result
	
func mult(other: BigInteger) -> BigInteger:
	if self.is_zero() or other.is_zero():
		return BigInteger.zero()
		
	var result: BigInteger = BigInteger.new()
	result.negative = self.negative != other.negative
	result.digits.resize(digits.size() + other.digits.size())
	result.digits.fill(0)
	
	for i in range(digits.size()):
		var carry := 0
		for j in range(other.digits.size()):
			var product: int = digits[i] * other.digits[j] + result.digits[i+j] + carry
			result.digits[i+j] = product % BASE
			
			@warning_ignore("integer_division")
			carry = product / BASE
			
		if carry > 0:
			result.digits[i+other.digits.size()] += carry
			
	result._normalize()
	return result
	
func div(other: BigInteger) -> BigInteger:
	return self.div_mod(other)[0]
	
func mod(other: BigInteger) -> BigInteger:
	return self.div_mod(other)[1]
	
func div_mod(other: BigInteger) -> Array[BigInteger]:
	if other.is_zero():
		push_error("BigInteger: Division by Zero")
		return [BigInteger.zero(), BigInteger.zero()]
	
	var cmp := self._compare_abs(other)
	if cmp < 0:
		return [BigInteger.zero(), self.abs() if not negative else self.negate()]
	if cmp == 0:
		var q := BigInteger.one()
		q.negative = self.negative != other.negative
		
		return [q, BigInteger.zero()]
		
	var quotient := BigInteger.new()
	var remainder := BigInteger.zero()
	
	for i in range(self.digits.size() - 1, -1, -1):
		remainder = remainder.mult(BigInteger.from_int(BASE))
		remainder = remainder.add(BigInteger.from_int(digits[i]))
		
		var lo := 0
		var hi := BASE - 1
		while lo < hi:
			@warning_ignore("integer_division")
			var mid := (lo + hi + 1) / 2
			var test := other.abs().mult(BigInteger.from_int(mid))
			if test._compare_abs(remainder) <= 0:
				lo = mid
			else:
				hi = mid - 1
		
		quotient.digits.insert(0, lo)
		remainder = remainder.sub(other.abs().mult(BigInteger.from_int(lo)))
		
	quotient.negative = self.negative != other.negative
	remainder.negative = self.negative
	
	quotient._normalize()
	remainder._normalize()
	
	return [quotient, remainder]
	
func pow(exponent: BigInteger) -> BigInteger:
	if exponent.negative:
		push_error("BigInteger: Negative exponent not supported")
		return BigInteger.zero()
	if exponent.is_zero():
		return BigInteger.one()
		
	var result := BigInteger.one()
	var base := self.copy()
	var e := exponent.copy()
	var two := BigInteger.from_int(2)
	
	while not e.is_zero():
		if e.digits[0] % 2 == 1:
			result = result.mult(base)
		
		base = base.mult(base)
		e = e.div(two)
		
	return result
	
func pow_mod(exponent: BigInteger, modulus: BigInteger) -> BigInteger:
	if exponent.negative:
		push_error("BigInteger: Negative exponent not supported")
		return BigInteger.zero()
	if modulus.is_zero():
		push_error("BigInteger: Modulus cannot be zero")
		return BigInteger.zero()
		
	var result := BigInteger.one()
	var base := self.copy()
	var e := exponent.copy()
	var two := BigInteger.from_int(2)
	
	while not e.is_zero():
		if e.digits[0] % 2 == 1:
			result = result.mult(base).mod(modulus)
		
		base = base.mult(base).mod(modulus)
		e = e.div(two)
	
	return result
	
func abs() -> BigInteger:
	var result: BigInteger = self.copy()
	result.negative = false
	
	return result
	
func negate() -> BigInteger:
	var result: BigInteger = copy()
	if not is_zero():
		result.negative = not negative
	return result
	
func copy() -> BigInteger:
	var result = BigInteger.new()
	result.digits.assign(self.digits)
	result.negative = self.negative
	
	return result
	
func bits() -> int:
	if self.is_zero():
		return 0
		
	var b := (self.digits.size() -1) * 14
	var top := self.digits[-1]
	while top > 0:
		b += 1
		top >>= 1
		
	return b
	
func shift_left(n: int) -> BigInteger:
	if n <= 0 or self.is_zero():
		return self.copy()
	
	var result = self.copy()
	var two := BigInteger.from_int(2)
	for i in range(n):
		result = result.mult(two)
	
	return result
	
func shift_right(n: int) -> BigInteger:
	if n <= 0 or self.is_zero():
		return self.copy()
	
	var result = self.copy()
	var two := BigInteger.from_int(2)
	for i in range(n):
		result = result.div(two)
	
	return result
	
static func gcd(a: BigInteger, b: BigInteger) -> BigInteger:
	var x := a.abs()
	var y := b.abs()
	
	while not y.is_zero():
		var temp := y
		y = x.mod(y)
		x = temp
		
	return x
	
static func lcm(a: BigInteger, b: BigInteger) -> BigInteger:
	if a.is_zero() or b.is_zero():
		return BigInteger.zero()
		
	return a.mult(b).div(BigInteger.gcd(a, b)).abs()
	
static func max(a: BigInteger, b: BigInteger) -> BigInteger:
	return a if a._compare(b) >= 0 else b
	
static func min(a: BigInteger, b: BigInteger) -> BigInteger:
	return a if a._compare(b) <= 0 else b
	
func _to_string() -> String:
	return as_string()
	
func _normalize():
	while digits.size() > 1 and digits[-1] == 0:
		digits.pop_back()
		
	if is_zero():
		negative = false
		
func _compare_abs(other: BigInteger) -> int:
	if digits.size() != other.digits.size():
		return 1 if digits.size() > other.digits.size() else -1
	for i in range(digits.size()-1, -1, -1):
		if digits[i] != other.digits[i]:
			return 1 if digits[i] > other.digits[i] else -1
			
	return 0
	
func _compare(other: BigInteger) -> int:
	if self.negative != other.negative:
		return -1 if negative else 1
		
	var abs_cmp: int = _compare_abs(other)
	return -abs_cmp if negative else abs_cmp
	

#func test_constructors():
	#print("from_int(12345) = ", BigInteger.from_int(12345))
	#print("from_int(-999) = ", BigInteger.from_int(-999))
	#print("from_string('98765432109876543210') = ", BigInteger.from_string("98765432109876543210"))
	#print("from_string('-12345678901234567890')", BigInteger.from_string("-12345678901234567890"))
	#print("from_string('00000123) = ", BigInteger.from_string("00000123"))
	#print("zero() = ", BigInteger.zero())
	#print("one() = ", BigInteger.one())
	#
#func test_arithmetic():
	#var a := BigInteger.from_int(1000)
	#var b := BigInteger.from_int(234)
	#
	#print("1000 + 234 = ", a.add(b))
	#print("1000 - 234 = ", a.sub(b))
	#print("234 - 1000 = ", b.sub(a))
	#print("1000 * 234 = ", a.mult(b))
	#print("234 * 1000 = ", b.mult(a))
	#print("1000 / 234 = ", a.div(b))
	#print("1000 % 234 = ", a.mod(b))
	#
	#var c := BigInteger.from_int(100)
	#var d := BigInteger.from_int(100)
	#print("100 - 100 = ", c.sub(d))
	#
#func test_large_numbers():
	#var a := BigInteger.from_string("123456789012345678901234567890")
	#var b := BigInteger.from_string("987654321098765432109876543210")
	#var c := BigInteger.from_string("1000000000000000000000")
	#var d := BigInteger.from_string("123456789")
	#
	#print("a = ", a)
	#print("b = ", b)
	#print("c = ", c)
	#print("d = ", d)
	#
	#print("a + b = ", a.add(b))
	#print("b - a = ", b.sub(a))
	#print("a * b = ", a.mult(b))
	#print("c / d = ", c.div(d))
	#print("c % d = ", c.mod(d))
	#
#func test_powers():
	#var two := BigInteger.from_int(2)
	#var three := BigInteger.from_int(3)
	#var ten := BigInteger.from_int(10)
	#
	#print("2^10 = ", two.pow(BigInteger.from_int(10)))
	#print("2^32 = ", two.pow(BigInteger.from_int(32)))
	#print("2^64 = ", two.pow(BigInteger.from_int(64)))
	#print("2^128 = ", two.pow(BigInteger.from_int(128)))
	#print("3^50 = ", three.pow(BigInteger.from_int(50)))
	#print("10^30 = ", ten.pow(BigInteger.from_int(30)))
	#print("10^128 = ", ten.pow(BigInteger.from_int(128)))
	#print("3 * 10^55 = ", three.mult(ten.pow(BigInteger.from_int(55))))
	#
#func test_modular_arithmetic():
	#var base := BigInteger.from_int(2)
	#var big_base := BigInteger.from_string("123456789012345678901234567890")
	#var mod := BigInteger.from_int(1000000007)
	#var big_mod := BigInteger.from_string("999999999999999999999999999999")
	#
	#print("base = ", base)
	#print("mod = ", mod)
	#print("big_base = ", big_base)
	#print("big_mod = ", big_mod)
	#
	#print("2^10 mod 1000000007 = ", base.pow_mod(BigInteger.from_int(10), mod))
	#print("2^32 mod 1000000007 = ", base.pow_mod(BigInteger.from_int(32), mod))
	#print("2^64 mod 1000000007 = ", base.pow_mod(BigInteger.from_int(64), mod))
	#print("2^1000 mod 1000000007 = ", base.pow_mod(BigInteger.from_int(1000), mod))
	#
	#print("123456789012345678901234567890^100 mod 999999999999999999999999999999 = ", big_base.pow_mod(BigInteger.from_int(100), big_mod))
	#
#func test_comparison():
	#var a := BigInteger.from_int(100)
	#var b := BigInteger.from_int(200)
	#var c := BigInteger.from_int(100)
	#var d := BigInteger.from_int(-50)
	#
	#print("100 < 200 = ", a.less_than(b))
	#print("200 < 100 = ", b.less_than(a))
	#print("100 == 100 = ", a.equals(c))
	#print("100 == 200 = ", a.equals(b))
	#print("200 > 100 = ", b.greater_than(a))
	#print("-50 < 100 = ", d.less_than(a))
	#print("100 > -50 = ", a.greater_than(d))
	#
	#var big1 := BigInteger.from_string("99999999999999999999")
	#var big2 := BigInteger.from_string("100000000000000000000")
	#print("99999999999999999999 < 100000000000000000000 = ", big1.less_than(big2))
	#
#func test_gcd_lcm():
	#var a := BigInteger.from_int(48)
	#var b := BigInteger.from_int(18)
	#print("GCD(48, 18) = ", BigInteger.gcd(a, b))
	#print("LCM(48, 18) = ", BigInteger.lcm(a, b))
	#
	#var c := BigInteger.from_int(17)
	#var d := BigInteger.from_int(13)
	#print("GCD(17, 13) = ", BigInteger.gcd(c, d))
	#print("LCM(17, 13) = ", BigInteger.lcm(c, d))
	#
	#var e := BigInteger.from_int(100)
	#var f := BigInteger.from_int(25)
	#print("GCD(100, 25) = ", BigInteger.gcd(e, f))
	#print("LCM(100, 25) = ", BigInteger.lcm(e, f))
	#
	#var big1 := BigInteger.from_string("123456789012345678901234567890")
	#var big2 := BigInteger.from_string("98765432109876543210")
	#print("GCD(123456789012345678901234567890, 98765432109876543210) = ", BigInteger.gcd(big1, big2))
	#print("LCM(123456789012345678901234567890, 98765432109876543210) = ", BigInteger.lcm(big1, big2))
	#
#func test_factorial():
	#print("0! = ", factorial(0))
	#print("1! = ", factorial(1))
	#print("5! = ", factorial(5))
	#print("10! = ", factorial(10))
	#print("20! = ", factorial(20))
	#print("50! = ", factorial(50))
	#print("100! = ", factorial(100))
	#
#func test_negative_numbers():
	#var pos := BigInteger.from_int(100)
	#var neg := BigInteger.from_int(-30)
	#
	#print("100 + (-30) = ", pos.add(neg))
	#print("(-30) + 100 = ", neg.add(pos))
	#print("100 - (-30) = ", pos.sub(neg))
	#print("-30 - 100 = ", neg.sub(pos))
	#print("100 * (-30) = ", pos.mult(neg))
	#print("-30 * 100 = ", neg.mult(pos))
	#print("-30 * -30 = ", neg.mult(neg))
	#print("100 / (-30) = ", pos.div(neg))
	#print("-30 / 100 = ", neg.div(pos))
	#print("negate(100) = ", pos.negate())
	#print("negate(-30) = ", neg.negate())
	#print("abs(-30) = ", neg.abs())
	#
	#
#func test_edge_cases():
	#var zero := BigInteger.zero()
	#var one := BigInteger.one()
	#var big := BigInteger.from_string("999999999999999999999")
	#var small := BigInteger.from_int(5)
	#var large := BigInteger.from_int(100)
	#
	#print("0 + 999999999999999999999 = ", zero.add(big))
	#print("999999999999999999999 - 0 = ", big.sub(zero))
	#print("0 * 999999999999999999999 = ", zero.mult(big))
	#print("0 / 999999999999999999999 = ", zero.div(big))
	#print("1 * 999999999999999999999 = ", one.mult(big))
	#
	#print("is_zero(0) = ", zero.is_zero())
	#print("is_zero(1) = ", one.is_zero())
	#
	#print("5 / 100 = ", small.div(large))
	#print("5 % 100 = ", small.mod(large))
	#
#func factorial(n: int) -> BigInteger:
	#if n <= 1:
		#return BigInteger.one()
	#
	#var result := BigInteger.one()
	#for i in range(2, n+1):
		#result = result.mult(BigInteger.from_int(i))
	#
	#return result
