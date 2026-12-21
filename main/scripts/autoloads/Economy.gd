extends Node

signal money_changed(new_balance: int, delta: int)
signal transaction_recorded(label: String, amount: int)

var money: int = 250

var daily_revenue: int = 0
var daily_expenses: int = 0 
var daily_transactions: Array[Dictionary] = []

func add_money(amount: int, reason: String = "Sale") -> void:
	if amount <= 0:
		return
	money += amount
	daily_revenue += amount
	_log_tx(reason, amount)
	money_changed.emit(money, amount)

func spend_money(amount: int, reason: String = "Expense") -> bool:
	if amount <= 0 or money < amount:
		return false
	money -= amount
	daily_expenses += amount
	_log_tx(reason, -amount)
	money_changed.emit(money, -amount)
	return true

func get_daily_profit() -> int:
	return daily_revenue - daily_expenses

func reset_daily_stats() -> void:
	daily_revenue = 0
	daily_expenses = 0
	daily_transactions.clear()

func _log_tx(label: String, amount: int) -> void:
	daily_transactions.append({"Label": label, "amount": amount})
	transaction_recorded.emit(label, amount)
