extends RefCounted
## The same IDs drive the menu, ZIP validation and model selection.
const DISHES := [
	"burger", "burrito", "avocado_toast",
	"horiatiki", "souvlaki", "soutzoukakia", "bougatsa",
	"churrasco", "feijoada", "pao_de_queijo",
]
const DRINKS := [
	"iced_tea", "lemonade", "cold_brew", "freddo_espresso",
	"guarana", "passion_fruit", "coconut_water",
]

static func dish(id: String) -> String:
	return "models/food_" + id + ".json"

static func drink(id: String) -> String:
	return "models/drink_" + id + ".json"

static func serves_drink(models: Dictionary) -> bool:
	# Older packs that supply both the furniture and the meal already
	# provide their own table setting. Respect a hidden cafe as well.
	return models.cafe != "none" and (models.cafe == "" or models.meal == "")
