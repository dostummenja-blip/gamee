extends Control

## Binds the top-bar HUD (money counter, wanted stars) to
## GameState's signals. Layout is inspired by the general genre
## convention shown in the reference screenshot (stat bars top
## right, currency counter top left) -- built from scratch here
## with placeholder shapes/colors, not copied assets, so there's
## nothing here that reproduces anyone else's specific art,
## icons, or branded UI.

@onready var money_label: Label = $TopBar/MoneyContainer/MoneyLabel
@onready var wanted_stars: HBoxContainer = $TopBar/WantedContainer/StarsBox

const STAR_FILLED: String = "★"
const STAR_EMPTY: String = "☆"
const MAX_WANTED_STARS: int = 5


func _ready() -> void:
	GameState.money_changed.connect(_on_money_changed)
	GameState.wanted_level_changed.connect(_on_wanted_changed)
	# Prime the display with current values in case GameState
	# already had non-default values before this HUD entered the
	# tree (e.g. HUD instanced after gameplay already started).
	_on_money_changed(GameState.money)
	_on_wanted_changed(GameState.wanted_level)


func _on_money_changed(new_amount: int) -> void:
	money_label.text = "₽ %d" % new_amount


func _on_wanted_changed(new_level: int) -> void:
	var stars: String = ""
	for i in range(MAX_WANTED_STARS):
		stars += STAR_FILLED if i < new_level else STAR_EMPTY
	wanted_stars.get_node("StarsLabel").text = stars
