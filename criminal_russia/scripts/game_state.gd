extends Node

## ─────────────────────────────────────────────────────────
## GAME STATE (autoload singleton, see project.godot [autoload])
## Minimal shared state for the HUD to bind against: money and
## wanted level. Deliberately small -- this is scaffolding for
## the systems that don't exist yet (crime, police, economy),
## not those systems themselves. See BUILD_NOTES.md "What's a
## stub vs what's real" for the honest list.
## ─────────────────────────────────────────────────────────

signal money_changed(new_amount: int)
signal wanted_level_changed(new_level: int)

var money: int = 500:
	set(value):
		money = max(0, value)
		money_changed.emit(money)

var wanted_level: int = 0:
	set(value):
		wanted_level = clampi(value, 0, 5)
		wanted_level_changed.emit(wanted_level)


func add_money(amount: int) -> void:
	money += amount


func spend_money(amount: int) -> bool:
	if money >= amount:
		money -= amount
		return true
	return false


func increase_wanted(amount: int = 1) -> void:
	wanted_level += amount


func clear_wanted() -> void:
	wanted_level = 0
