extends Node

signal money_changed(new_balance: int, delta: int)
signal transaction_recorded(label: String, amount: int)
signal market_updated(weather: String)

const BASE_PRICES := {
	"bun":2,
	"patty": 4,
	"potato": 2,
	"coffee_beans": 3,
}

const WEATHERS := ["clear", "rainy", "foggy"]

var money: int = 250
var daily_revenue: int = 0
var daily_expenses: int = 0 
var daily_transactions: Array[Dictionary] = []

var weather: String = "clear"
var current_prices: Dictionary = {}
var demand_counts: Dictionary = {}

func _ready() -> void:
	current_prices = BASE_PRICES.duplicate()

func add_money(amount: int, reason: String = "Sale") -> void:
	if amount <= 0:
		return
	money += amount
	daily_revenue += amount
	_log_tx(reason, amount)
	money_changed.emit(money, amount)

func spend_money(amount: int, reason: String = "Purchase") -> bool:
	if amount <= 0:
		return true
	if money < amount:
		return false
	money -= amount
	daily_expenses += amount
	_log_tx(reason, -amount)
	money_changed.emit(money, -amount)
	return true

func record_demand(ingredient_id: String, qty: int = 1) -> void:
	demand_counts[ingredient_id] = int(demand_counts.get(ingredient_id, 0)) + qty
	
func get_price(id: String) -> int:
	return int(current_prices.get(id, BASE_PRICES.get(id, 2)))

func get_price_trend(id: String) -> String:
	var cur := get_price(id)
	var base := int(BASE_PRICES.get(id, cur))
	if cur > base:
		return "↑"
	elif cur < base:
		return "↓"
	return ""
	
func get_bulk_price(id: String, qty: int) -> int:
	var unit := float(get_price(id))
	var discount := 1.0
	if qty >= 10:
		discount = 0.7
	elif qty >= 5:
		discount = 0.9
	return maxi(1, int(round(unit * qty * discount)))

func get_spawn_interval() -> float:
	var base := 6
	var star_mult := clampf(1.3 - (Rating.stars * 0.14), 0.55, 1.25)
	var rush_mult := 0.72 if (GameClock.hour >= 19 and GameClock.hour < 22) else 1.0
	var weather_mult := 1
	if weather == "rainy":
		weather_mult = 1.22
	elif weather == "foggy":
		weather_mult = 0.9
	return clampf(base * star_mult * rush_mult * weather_mult, 2.2, 9.0)

func roll_next_day_market() -> void:
	weather = WEATHERS.pick_random()
	for id in BASE_PRICES.keys():
		var base := float(BASE_PRICES[id])
		var used := int(demand_counts.get(id, 0))
		var demand_shift := clampf((used - 3) * 0.08, -0.25, 0.55)
		var noise := randf_range(-0.15, 0.15)
		var next_price := int(round(base * (1 + demand_shift + noise)))
		current_prices[id] = clampi(next_price, 1, int(base * 2))
	demand_counts.clear()
	market_updated.emit(weather)

func get_daily_profit() -> int:
	return daily_revenue - daily_expenses

func reset_daily_stats() -> void:
	daily_revenue = 0
	daily_expenses = 0
	daily_transactions.clear()

func _log_tx(label: String, amount: int) -> void:
	daily_transactions.append({"Label": label, "amount": amount})
	transaction_recorded.emit(label, amount)
