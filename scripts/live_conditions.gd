extends Node
## World Tour presentation only. Neither the player's location nor the run seed
## is needed. A request belongs to a single city and can be replaced at any time.
signal changed

const SOURCE := "https://open-meteo.com/en/licence"
const ENDPOINT := "https://api.open-meteo.com/v1/forecast"
const FRESH_SECONDS := 900
const RETRY_SECONDS := 45
const MAX_BYTES := 16384

var board := -1
var loading := false
var _samples := {}
var _retry_after := {}
var _request: HTTPRequest
var _delay := Timer.new()

func _ready() -> void:
	_delay.one_shot = true
	_delay.timeout.connect(_fetch)
	add_child(_delay)

static func url_for(city: int) -> String:
	if not WorldTour.contains(city): return ""
	var point: Vector2 = WorldTour.data(city).location
	return ENDPOINT + "?latitude=%.2f&longitude=%.2f" % [point.y,point.x] + "&current=weather_code,is_day&daily=sunrise,sunset&timezone=auto&timeformat=unixtime&forecast_days=1"

static func preset(code: int) -> int:
	match code:
		0, 1: return TownConditions.Weather.CLEAR
		2, 3: return TownConditions.Weather.OVERCAST
		45, 48: return TownConditions.Weather.FOG
		51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82, 95, 96, 99:
			return TownConditions.Weather.RAIN
		71, 73, 75, 77, 85, 86: return TownConditions.Weather.SNOW
	return -1

static func _integer(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and value == floor(value))

static func decode(body: String, now: int) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(body) != OK: return {}
	var data: Variant = parser.data
	if not data is Dictionary or not data.get("current") is Dictionary or not data.get("daily") is Dictionary:
		return {}
	var current: Dictionary = data.current
	var daily: Dictionary = data.daily
	for key in ["time","is_day","weather_code"]:
		if not _integer(current.get(key)): return {}
	if not _integer(data.get("utc_offset_seconds")) or absf(data.utc_offset_seconds) > 14*3600:
		return {}
	var age := now - int(current.time)
	if age < -60 or age >= FRESH_SECONDS or int(current.is_day) not in [0,1]: return {}
	var weather := preset(int(current.weather_code))
	if weather < 0: return {}
	for key in ["sunrise","sunset"]:
		if not daily.get(key) is Array or daily[key].size() != 1: return {}
		if daily[key][0] != null and not _integer(daily[key][0]): return {}
	# Missing sun events (polar day or night) fall back to the daylight flag.
	var rise := int(daily.sunrise[0]) if daily.sunrise[0] != null else 0
	var setting := int(daily.sunset[0]) if daily.sunset[0] != null else 0
	return {"observed": int(current.time), "offset": int(data.utc_offset_seconds),
		"weather": weather, "daylight": bool(current.is_day), "rise": rise, "setting": setting}

static func light_at(sample: Dictionary, now: int) -> int:
	var rise: int = sample.rise
	var setting: int = sample.setting
	if rise <= 0 or setting <= rise:
		return TownConditions.TimeOfDay.DAY if sample.daylight else TownConditions.TimeOfDay.NIGHT
	if now < rise or now >= setting: return TownConditions.TimeOfDay.NIGHT
	if setting - now <= 3600: return TownConditions.TimeOfDay.SUNSET
	if now - rise < 7200: return TownConditions.TimeOfDay.MORNING
	return TownConditions.TimeOfDay.DAY

static func clock_at(sample: Dictionary, now: int) -> String:
	return Time.get_time_string_from_unix_time(now + int(sample.offset)).left(5)

func sample_for(city: int, now: int) -> Dictionary:
	var sample: Dictionary = _samples.get(city,{})
	if sample.is_empty(): return {}
	var age := now - int(sample.observed)
	if age < -60 or age >= FRESH_SECONDS: return {}
	# The daily sun events belong to the local date of the request.
	if (now + int(sample.offset)) / 86400 != (int(sample.observed) + int(sample.offset)) / 86400:
		return {}
	return sample

func select(city: int, browsing := false) -> void:
	if board != city:
		_cancel()
		board = city
	if not WorldTour.contains(board): return
	if loading:
		if not browsing and not _delay.is_stopped():
			_delay.stop()
			_fetch()
		return
	var now := int(Time.get_unix_time_from_system())
	if not sample_for(board,now).is_empty() or now < int(_retry_after.get(board,0)): return
	loading = true
	if browsing:
		_delay.start(0.45)
	else:
		_fetch()

func _cancel() -> void:
	_delay.stop()
	loading = false
	if _request != null:
		_request.cancel_request()
		_request.queue_free()
		_request = null

func _fetch() -> void:
	_request = HTTPRequest.new()
	_request.timeout = 6.0
	_request.body_size_limit = MAX_BYTES
	add_child(_request)
	_request.request_completed.connect(_done.bind(_request, board), CONNECT_ONE_SHOT)
	if _request.request(url_for(board)) != OK:
		_finish({})

func _done(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray, source: HTTPRequest, city: int) -> void:
	if source != _request or city != board: return
	var sample := {}
	if result == HTTPRequest.RESULT_SUCCESS and status == 200 and body.size() <= MAX_BYTES:
		sample = decode(body.get_string_from_utf8(), int(Time.get_unix_time_from_system()))
	_finish(sample)

func _finish(sample: Dictionary) -> void:
	if _request != null:
		_request.queue_free()
		_request = null
	loading = false
	if not sample.is_empty():
		_samples[board] = sample
		_retry_after.erase(board)
	else:
		_retry_after[board] = int(Time.get_unix_time_from_system()) + RETRY_SECONDS
	changed.emit()
