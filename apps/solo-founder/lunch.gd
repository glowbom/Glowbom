extends RefCounted
## The same IDs drive the menu, ZIP validation and model selection.
const Config := preload("res://custom_config.gd")
const Motion := preload("res://motion.gd")
const DISHES := [
	"burger", "burrito", "avocado_toast",
	"horiatiki", "souvlaki", "soutzoukakia", "bougatsa",
	"churrasco", "feijoada", "pao_de_queijo",
	"salmon_bagel", "pastrami", "fish_chips", "cucumber_sandwich",
	"swedish_meatballs", "cinnamon_bun", "katsu_sando", "onigiri",
	"chicken_rice", "kaya_toast", "meat_pie", "lamington",
]
const DRINKS := [
	"iced_tea", "lemonade", "cold_brew", "freddo_espresso",
	"guarana", "passion_fruit", "coconut_water",
]
const FORK_BITES := {
	"horiatiki":Color("df4129"), "soutzoukakia":Color("a94721"),
	"feijoada":Color("bb5633"), "churrasco":Color("9a4528"),
	"fish_chips":Color("e9b151"), "swedish_meatballs":Color("95512c"),
	"chicken_rice":Color("edcc97"),
}

# Match the same built-in plate or handheld pose at home, work and the café.
static func uses_fork(id: String, day: int) -> bool:
	if not FORK_BITES.has(id) or Motion.clip("founder.lunch",day-1):
		return false
	var path := dish(id)
	return Config.model(path)==Config.catalog()[path]

static func dish(id: String) -> String:
	return "models/food_" + id + ".json"

static func drink(id: String) -> String:
	return "models/drink_" + id + ".json"

static func serves_drink(models: Dictionary) -> bool:
	# Older packs that supply both the furniture and the meal already
	# provide their own table setting. Respect a hidden cafe as well.
	return models.cafe != "none" and (models.cafe == "" or models.meal == "")
