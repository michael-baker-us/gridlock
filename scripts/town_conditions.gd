class_name TownConditions
extends RefCounted
## Presentation presets. Seeded choices never consume the traffic RNG.
enum TimeOfDay { AUTO, MORNING, DAY, SUNSET, NIGHT }
enum Weather { AUTO, CLEAR, OVERCAST, RAIN, SNOW, FOG }
enum Surface { SCENERY, ASPHALT, MARKING, WATER, WINDOW, LAMP, HEADLIGHT, TAILLIGHT, DISPLAY, BEACON, TERRACOTTA, PAVING, GROUND, FOLIAGE, SAND, UPLIT }

const TIME_NAMES := ["Auto", "Morning", "Day", "Sunset", "Night"]
const WEATHER_NAMES := ["Auto", "Clear", "Overcast", "Rain", "Snow", "Fog"]
const TIME_WEIGHTS := [TimeOfDay.MORNING, TimeOfDay.DAY, TimeOfDay.DAY, TimeOfDay.SUNSET, TimeOfDay.NIGHT]
const WEATHER_WEIGHTS := [Weather.CLEAR, Weather.CLEAR, Weather.CLEAR, Weather.OVERCAST, Weather.RAIN, Weather.SNOW, Weather.FOG]

static func time_for(choice: int, seed_value: int) -> int:
	if choice != TimeOfDay.AUTO:
		return choice
	var random := RandomNumberGenerator.new()
	random.seed = seed_value ^ 0x14b75a
	return TIME_WEIGHTS[random.randi_range(0, TIME_WEIGHTS.size() - 1)]

static func weather_for(choice: int, seed_value: int) -> int:
	if choice != Weather.AUTO:
		return choice
	var random := RandomNumberGenerator.new()
	random.seed = seed_value ^ 0x6389b1
	return WEATHER_WEIGHTS[random.randi_range(0, WEATHER_WEIGHTS.size() - 1)]

static func lighting(time_of_day: int, weather: int) -> Dictionary:
	var ambient := Color("#bdd6ff")
	var sun := Color("#fff3dd")
	var fill := 0.46
	var energy := 1.45
	var angle := Vector3(-43, 54, 0)
	var lamps := 0.0
	match time_of_day:
		TimeOfDay.MORNING:
			ambient = Color("#d1e1f7")
			sun = Color("#ffd1a3")
			fill = 0.68
			energy = 1.23
			angle = Vector3(-34, -82, 0)
		TimeOfDay.SUNSET:
			ambient = Color("#b5c5ee")
			sun = Color("#ffa96b")
			fill = 0.67
			energy = 1.23
			angle = Vector3(-29, 61, 0)
			lamps = 0.42
		TimeOfDay.NIGHT:
			ambient = Color("#b4cef5")
			sun = Color("#91b7ed")
			fill = 0.47
			energy = 0.34
			angle = Vector3(-55, 42, 0)
			lamps = 1.0
	if weather != Weather.CLEAR:
		var cloud := Color("#d1e0ed")
		if time_of_day == TimeOfDay.NIGHT:
			cloud = Color("#abc4e7")
		ambient = ambient.lerp(cloud, 0.62)
		sun = sun.lerp(cloud, 0.73)
		fill = maxf(fill, 0.76 if time_of_day != TimeOfDay.NIGHT else 0.50)
		energy *= 0.62 if weather == Weather.OVERCAST or weather == Weather.SNOW else 0.47
		if weather == Weather.RAIN or weather == Weather.FOG:
			lamps = maxf(lamps, 0.22)
	return {"ambient": ambient, "sun": sun, "fill": fill, "energy": energy, "angle": angle, "lamps": lamps}
