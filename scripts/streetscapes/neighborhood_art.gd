class_name NeighborhoodArt
extends Streetscape
## Deliberate compositions keyed to the existing road networks.
const BRICK := Color("#bd8169")
const TERRA := Color("#a95e51")
const TEAL := Color("#4f8791")
const SAGE := Color("#778d78")
const OCHRE := Color("#cf9b56")
const GRAVEL := Color("#c0b6a1")

const EDGE_USES := [
	"farm", "homes", "shops", "city", "works", "works", "forest",
	"coast", "shops", "homes", "park", "terminal", "works", "city",
	"forest", "homes", "works", "shops", "homes", "homes", "city"
, "city", "coast", "city", "park", "city", "city", "shops", "city", "shops", "shops", "homes", "city", "works", "city", "coast", "city", "park", "city", "homes", "city", "forest", "forest", "forest", "coast", "shops", "shops", "park", "city", "city", "shops", "coast", "farm", "forest", "park", "forest", "shops", "city", "park", "city", "terminal", "terminal", "city", "coast", "city", "coast", "works", "city", "park"]
const EDGE_LOTS := [15, 21, 22, 28, 18, 20, 20, 19, 23, 18, 20, 19, 21, 20, 19, 22, 18, 20, 20, 21, 24, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22, 22]

const COMPOSITIONS := [
	"farm-gate", "river-suburb", "bakery-square", "tower-quarter",
	"working-quay", "freight-works", "mountain-lodge", "seaside-promenade",
	"clock-boulevard", "stadium-park", "botanical-gardens", "arrivals-court",
	"distribution-viaduct", "parking-quarter", "motorway-verge", "tram-quarter",
	"repair-depot", "service-area", "terraced-viaduct", "maple-homes", "station-forecourt",
	"world-1", "world-2", "world-3", "world-4", "world-5", "world-6", "world-7", "world-8", "world-9", "world-10", "world-11", "world-12", "world-13", "world-14", "world-15", "world-16", "world-17", "world-18", "world-19", "world-20", "world-21", "world-22", "world-23", "world-24", "world-25", "world-26", "world-27", "world-28", "world-29", "world-30", "world-31", "world-32", "world-33", "world-34", "world-35", "world-36", "world-37", "world-38", "world-39", "world-40", "world-41", "world-42", "world-43", "world-44", "world-45", "world-46", "world-47", "world-48"
]

func build() -> void:
	match board.level:
		0: farm()
		1: suburb()
		2: bakery()
		3: downtown()
		4: harbor()
		5: railway()
		6: hilltop()
		7: coastal()
		8: old_town()
		9: stadium()
		10: botanical()
		Traffic.RETURN_ROAD: terminal()
		Traffic.SKYWAY: skyway()
		Traffic.GARAGE: garage()
		Traffic.HIGHWAY: highway()
		Traffic.TRAM: tram()
		Traffic.INCIDENT: incident()
		Traffic.EXPRESS: express()
		Traffic.SPIRAL: spiral()
		Traffic.MAPLE: maple()
		Traffic.STATION: station()
		_: push_error("Missing streetscape for neighborhood %d" % board.level)
	extend_frontage(EDGE_USES[board.level], EDGE_LOTS[board.level])

func terminal() -> void:
	zone(-22, -24, 22, -5.8, GRAVEL)
	zone(-3.8, -3.5, -1.1, 24, Color("#cfc7b0"), 1)
	zone(1.15, -3.4, 3.7, 24, LAWN)
	zone(-24, -5, -6.0, 24, Color("#8eae7e"))
	zone(6.0, -5, 24, 24, Color("#8ea985"))
	frontage(Color("#e1d5b9"), 0.50)
	building("ArrivalsHall", point(-2.42, 3.30), Vector2(5.8, 1.22), 0.68, -PI / 2, Color("#e4dac3"), TEAL, "hall", 0.38)
	basin("RainGarden", point(2.43, 4.2), Vector2(1.28, 6.4))
	lamp("ForecourtLamp", point(2.43, 8.75))
	bed("RainGardenNorth", point(2.42, 0.38), Vector2(1.22, 0.65), SAGE)
	bed("RainGardenSouth", point(2.42, 8.10), Vector2(1.22, 0.66), SAGE)
	path(point(1.35, -2.6), point(1.35, 14), 0.32)
	for side in [-1, 1]:
		var x: float = side * 7.2
		path(point(x, -2.6), point(x, 20), 0.65, GRAVEL)
		trees(point(side * 8.35, -1), point(side * 8.35, 17.5), 8, 0.94)
		wall("ApronWall", point(side * 6.48, 9.4), point(side * 6.48, 20), 0.23)
	building("BaggageHall", point(6.0, -9.1), Vector2(5.4, 2.25), 1.15, 0, WALL, TEAL, "shed", 1.1)
	building("Concourse", point(-7.5, -8.4), Vector2(4.2, 2.20), 0.9, 0, WALL, TEAL, "hall")
	for x in [-9.7, -7.8, -5.9, 5.9, 7.8, 9.7]:
		path(point(x, -12.6), point(x, -10.4), 0.06, Color("#eee5cf"))
	# The apron edge has a staff car park and a long covered service hall.
	parking("StaffParking", point(-11.75, 8.4), Vector2(5.0, 4.0), PI / 2)
	parking("PassengerParking", point(10.6, 9.1), Vector2(6.5, 4.8), PI / 2)
	building("StaffAnnex", point(-11.2, 3.2), Vector2(3.9, 2.00), 0.86, PI / 2, WALL, TEAL,"office", 1.4)
	building("ArrivalsAnnex", point(-2.42, 9.5), Vector2(3.5, 1.18), 0.62, -PI / 2, WALL, TEAL,"hall", 0.38)
	terraces("TerminalBank", point(-11.8, 14.5), Vector2(6.0, 3.7), -PI / 2, 0.26, Color("#91ad80"))
	terraces("ServiceBank", point(11.8, -3.0), Vector2(4.2, 4.0), -PI / 2, 0.28)
	crates("BaggageCarts", point(7.7, -7.3), 0)
	building("ArrivalsServiceWing", point(6.25, -12.25), Vector2(3.55, 2.4), 1.40, 0, WALL, TEAL, "shed", 1.1)
	building("CoachHall", point(7.5, 2.75), Vector2(3.5, 1.95), 1.15, -PI / 2, WALL, TEAL, "hall", 0.9)
	building("StaffCanteen", point(-8.5, 15.25), Vector2(3.5, 1.95), 0.95, PI / 2, WALL, SAGE, "shop", 1.0)

func farm() -> void:
	zone(-24, -24, -1.15, -1.15, Color("#85aa66"))
	zone(1.1, -24, 24, -1.1, Color("#bcbb76"))
	zone(-24, 1.10, -1.1, 24, Color("#b6c47f"))
	zone(1.1, 1.10, 24, 24, Color("#a6bd73"))
	zone(1.55, -5.5, 5.8, -1.08, Color("#c6aa78"), 2)
	zone(-6.8, 1.15, -1.15, 6.5, Color("#d1b585"), 2)
	frontage(Color("#d8c499"), 0.35)
	path(point(3.24, -2.7), point(3.24, -1.08), 0.95, Color("#d8c29a"))
	fence("BarnFenceWest", point(1.6, -1.8), point(2.72, -1.8))
	fence("BarnFenceEast", point(3.82, -1.8), point(6.2, -1.8))
	for x in [-3.0, -5.0, -7.0, -9.0]:
		trees(point(x, -3.2), point(x, -11.3), 5, 0.80)
	for i in range(9):
		var z := 2.0 + i * 0.72
		zone(2.1, z, 19, z + 0.46, Color("#759b55") if i % 2 == 0 else Color("#8aa95e"), 2)
		if i < 6:
			for x in [3.0, 4.25, 5.5, 6.75]:
				bed("Crop", point(x, z + 0.23), Vector2(0.62, 0.34), Color("#a3b86d"), 0.14)
	fence("FieldFence", point(1.77, 1.8), point(1.77, 10.0))
	stalls("ProduceStall", point(-4.35, 2.35), 0, TERRA)
	stalls("BreadStall", point(-4.35, 5.15), PI, OCHRE)
	path(point(-6.15, 3.72), point(-1.08, 3.72), 1.00)
	path(point(-3.05, 3.72), point(-3.05, 1.08), 0.8)
	building("FarmCottage", point(6.8, -4.6), Vector2(2.05, 1.85), 0.95, 0, WALL, TERRA,"house", 2.6)
	trees(point(-9.7, 7.3), point(-9.7, 16), 5, 1.0)
	# Low produce rows and cottages close the foreground around the market yard.
	crates("MarketCrates", point(-6.05, 4.69), 0)
	crates("BarnSupplies", point(5.25, -2.55), 0)
	allotment("KitchenGarden", point(-6.8, 8.2), Vector2(1.95, 2.35), 0, Color("#729c52"))
	building("Farmhouse", point(-3.02, 7.45), Vector2(1.95, 1.9), 0.85, PI, WALL, TERRA,"house", 0.9)
	fence("MarketGardenEdge", point(-8.0, 5.8), point(-8.0, 9.0))
	trees(point(-2.9, -2.75), point(-7.0, -2.75), 3, 0.84)
	allotment("RoadsideOrchardBeds", point(-2.65, -1.95), Vector2(1.65, 0.88), 0, Color("#789c60"))
	zone(-8.0, 5.85, -1.1, 10.4, Color("#b9c189"), 1)
	# The farmhouse and stall court share a working yard across the road.
	building("BarnAnnex", point(3.7, -6.5), Vector2(2.75, 1.75), 1.16, 0, BRICK, SAGE, "shed", 1.0)
	crates("HarvestDelivery", point(-5.9, 2.6), PI / 2)
	visitors("MarketVisitors", point(-3.1, 4.45), PI / 2, 3)
	visitors("MarketVendor", point(-4.3, 3.25), 0, 1)
	allotment("OrchardRows", point(-2.75, -5.25), Vector2(3.6, 2.4), PI / 2, SAGE)
	building("MarketStorage", point(-9.0, 3.75), Vector2(3.4, 2.2), 0.97, 0, BRICK, SAGE, "shed", 0.7)
	allotment("FarmField", point(-7.5, 12.0), Vector2(3.5, 2.45), PI / 2, HEDGE)

func spiral() -> void:
	zone(-24, -24, 24, -8.1, Color("#91a78a"))
	zone(-24, -8.1, 24, -2.5, Color("#a9bc92"))
	zone(-24, -2.5, 24, 5.8, Color("#c7bfa7"))
	zone(-24, 5.8, 24, 24, Color("#9bab8d"))
	zone(-2.8, -1.3, 2.9, 4.6, Color("#d3c5a7"), 2)
	zone(-12, -1.3, -5.2, 4.6, Color("#c9c4a9"), 2)
	zone(5.2, -1.3, 15, 4.6, Color("#c9c4a9"), 2)
	frontage(Color("#d8ceb4"), 0.52)
	terraces("RearHillside", point(0, -15.2), Vector2(8.8, 4.5), 0, 0.46, Color("#879e7e"))
	terraces("EastHillside", point(11.2, -10.4), Vector2(4.5, 4.0), 0, 0.38)
	terraces("ForegroundHillside", point(-13.2, 12.8), Vector2(6.4, 4.3), -PI / 2, 0.28)
	terraces("LowerGarden", point(-6.8, 18.0), Vector2(3.0, 3.8), 0, 0.24)
	# Low garden courts leave sightlines to both levels open.
	for x in [-8.0, 0.0, 8.0]:
		zone(x - 2.1, -0.95, x + 2.1, 4.45, Color("#91ac86"), 3)
		path(point(x - 2.1, 1.7), point(x + 2.1, 1.7), 0.57)
		path(point(x, -1.1), point(x, 4.6), 0.60)
		for z in [-0.2, 3.55]:
			bed("CourtPlanter", point(x - 1.05, z), Vector2(1.5, 0.85), HEDGE)
			bed("CourtPlanter", point(x + 1.05, z), Vector2(1.5, 0.85), SAGE)
	# Stone-faced planting strips follow the actual bend. The outer strips
	# rise higher, so the hillside is visible even under snow.
	var road := board.roads[0]
	for band in range(3):
		var offset := 1.90 + band * 1.12
		var last := Vector3.ZERO
		for i in range(20):
			var progress := lerpf(road.clearances[1], road.stops[2], i / 19.0)
			var at := board.world(0, progress)
			var normal := board.heading_at(0, progress).cross(Vector3.UP).normalized()
			var spot := at - normal * offset
			spot.y = 0
			if i > 0 and spot.z < -3.95 and last.z < -3.95:
				bank_piece(last, spot, 0.94, 0.25 + band * 0.29, [Color("#87a07a"), Color("#a5b991"), Color("#789775")][band])
			last = spot
	# Terraced gardens continue beyond the front and rear of the viaduct.
	for z in [8.1, 11.6, 15.0]:
		for x in [-0.1, 7.6, -8.1]:
			zone(x - 2.45, z - 1.0, x + 2.45, z + 1.0, Color("#aec09a"), 2)
			bed("TerraceHedge", point(x, z - 0.75), Vector2(4.5, 0.34), HEDGE, 0.22)
	trees(point(-9.5, 7.8), point(-9.5, 19), 6, 0.9, true)
	trees(point(10, 7.8), point(10, 19), 6, 0.9, true)
	trees(point(-7.6, -15.3), point(9.0, -15.3), 8, 1.0, true)
	building("HillPavilion", point(9.5, -5.7), Vector2(4.4, 1.55), 0.87, 0, WALL, TEAL,"hall", 1.15)
	# Raised stone-and-grass terraces sit beyond the actual rising road.
	basin("TerraceReflectingPool", point(0.0, 1.8), Vector2(1.5, 2.1))
	building("TerracePavilion", point(0.0, 9.5), Vector2(3.5, 1.5), 0.92, PI, WALL, TEAL,"hall", 1.6)
	building("HillCafe", point(12.0, -3.9), Vector2(3.0, 1.40), 0.83, PI, WALL, TEAL,"hall", 0.5)
	building("TerraceHomes", point(-8.0, 0.9), Vector2(2.9, 1.4), 0.78, 0, WALL, SAGE,"terrace", 1.2)
	building("LowerCourtHall", point(-8.2, 1.7), Vector2(3.5, 1.45), 0.90, PI, WALL, TEAL,"hall", 1.2)
	terraces("LowStoneGarden", point(7.6, 9.3), Vector2(3.6, 3.4), 0, 0.21)
	trees(point(-11.8, -8.0), point(-11.8, -2.0), 4, 0.85, true)
	building("UpperHillsideRow", point(13.45, -14.2), Vector2(4.8, 2.6), 1.32, 0, WALL, TERRA, "terrace", 1.1)
	building("UpperTerraceWing", point(11.25, -17.75), Vector2(3.6, 2.4), 1.45, 0, BRICK, TERRA, "terrace", 1.0)
	building("EastGardenPavilion", point(11.0, 2.25), Vector2(3.5, 1.95), 1.10, PI, WALL, TEAL, "hall", 0.8)
	building("LowerTerraceWing", point(-1.0, 17.25), Vector2(3.5, 2.4), 0.95, PI / 2, WALL, SAGE, "terrace", 1.0)
	trees(point(-17.25, 9.0), point(-17.25, 12.1), 3, 1.35, true)

func skyway() -> void:
	zone(-24, -24, 24, -9.6, GRAVEL)
	zone(-24, -7.45, 24, -1.1, Color("#bfc7b8"))
	zone(-24, 1.1, 24, 24, Color("#a5b498"))
	zone(1.3, 1.1, 17, 18, Color("#bdc2b8"), 1)
	frontage(Color("#d4d5c1"), 0.46)
	for z in [4.0, 8.0, 12.0]:
		building("DistributionBay", point(5.2, z), Vector2(3.4, 2.72), 1.22, -PI / 2, Color("#d2c6ae"), TEAL,"shed", 1.35)
	path(point(2.45, 1.2), point(2.45, 19), 1.20, GRAVEL)
	zone(-8.3, -7.25, -1.5, -1.22, Color("#a8b99a"), 2)
	for x in [-6.6, -4.5]:
		bed("Courtyard", point(x, -4.0), Vector2(1.35, 4.0), HEDGE, 0.20)
	trees(point(10.2, 1.8), point(10.2, 17.5), 8, 0.94)
	building("NorthDepot", point(5.6, -12.5), Vector2(5.0, 2.65), 1.70, 0, WALL, SAGE,"shed", 1.45)
	for x in [-10.5, -7.8, -5.1]:
		building("Office", point(x, 4.9), Vector2(2.35, 2.00), 0.90, PI, WALL, TEAL,"office", 1.9)
		wall("ServiceYardEdge", point(x - 0.95, 6.2), point(x + 0.95, 6.2), 0.25)
	trees(point(-11.6, -6.4), point(-11.6, -1.8), 3, 0.86)
	shipping_yard("ContainerCourt", point(-9.0, -4.3), 0)
	shipping_yard("LogisticsYard", point(7.8, -4.4), 0)
	parking("WarehouseParking", point(-7.7, 9.5), Vector2(5.3, 3.5), PI / 2)
	building("FreightWarehouse", point(-12.6, 10.4), Vector2(4.1, 2.8), 1.15, PI / 2, BRICK, SAGE,"shed", 1.65)
	terraces("ViaductEmbankment", point(12.9, -13.4), Vector2(7.2, 5.2), 0, 0.35, SAGE)
	trees(point(-9.7, 14.0), point(-2.7, 14.0), 5, 0.88)
	building("SouthFreightHall", point(-9.2, 16.0), Vector2(6.5, 2.8), 1.35, PI, WALL, TEAL, "shed", 1.3)
	visitors("DistributionWorkers", point(3.25, 4.0), PI / 2, 2)
	building("OuterDistributionHall", point(-3.75, -13.75), Vector2(3.6, 2.4), 1.44, 0, BRICK, SAGE, "shed", 1.0)
	building("DepotWorkshop", point(9.5, 4.0), Vector2(3.6, 2.4), 1.24, PI, WALL, TEAL, "shed", 0.9)
	parking("DepotVisitorCourt", point(-16.0, 6.0), Vector2(3.6, 2.5), 0)
	building("OuterFreightWing", point(-3.75, 16.0), Vector2(3.6, 2.4), 0.95, PI, BRICK, TEAL, "shed", 0.8)

func highway() -> void:
	zone(-24, -24, 24, -10.1, Color("#b7c0ab"))
	zone(-24, -7.9, -1.15, 24, Color("#a3b98e"))
	zone(1.1, -7.9, 24, 24, Color("#a3b39a"))
	frontage(Color("#cfd2b9"), 0.30)
	# A long tapered drainage strip fills the land between the through road and ramp.
	var poly := PackedVector2Array([Vector2(-4.68, 19), Vector2(-4.68, 5.0), Vector2(-3.68, 2.9), Vector2(-2.0, 1.2), Vector2(-1.55, 19)])
	town._flat_patch(poly, 0.018, Color("#7f9f87"))
	basin("DrainagePond", point(-2.85, 9.8), Vector2(1.72, 7.4))
	path(point(-4.1, 5.3), point(-4.1, 22), 0.36, Color("#b8c6a4"))
	trees(point(-8.6, 6), point(-8.6, 22), 7, 1.0, true)
	trees(point(5.7, -7.3), point(5.7, 20), 11, 0.88, true)
	wall("SoundWallNorth", point(3.8, -7.1), point(3.8, 0.0), 0.70, Color("#a8afa5"))
	wall("SoundWallSouth", point(3.8, 0.55), point(3.8, 22), 0.70, Color("#a8afa5"))
	for i in range(5):
		var z := 5.0 + i * 2.4
		zone(6.5, z, 23, z + 1.3, Color("#b1bf98"), 2)
	building("MaintenanceDepot", point(5.0, -12.0), Vector2(5, 2.3), 1.18, 0, WALL, TEAL,"shed", 1.15)
	trees(point(-11, -5.4), point(-4.7, -5.4), 4, 0.9, true)
	# The grass verge continues as an engineered cut, with stepped retaining
	# banks and a compact maintenance yard away from the ramp.
	terraces("MotorwayCut", point(-13.3, 6.5), Vector2(8.0, 4.2), -PI / 2, 0.48, Color("#94ae85"))
	terraces("WestCut", point(-13.3, 15.5), Vector2(7.2, 4.2), -PI / 2, 0.46, Color("#94ae85"))
	terraces("EastCut", point(10.0, 4.8), Vector2(10.0, 4.6), 0, 0.52, Color("#91a982"))
	parking("DepotParking", point(-5.6, -12.7), Vector2(5.0, 3.5), 0)
	shipping_yard("MaintenanceSupplies", point(-4.0, -5.1), 0)
	trees(point(-16.6, 2.2), point(-16.6, 19), 8, 0.9, true)
	shipping_yard("VergeSupplies", point(7.1, -15.6), 0)
	for data in [Vector3(-10.8, 0, 5.5), Vector3(-9.7, 0, 7.9), Vector3(-10.1, 0, 10.0), Vector3(-6.8, 0, 15.6)]:
		tree(data, 1.25, true)
	building("MaintenanceWing", point(10.5, -11.75), Vector2(3.5, 2.3), 1.38, 0, WALL, SAGE, "shed", 1.2)
	terraces("WestWoodedCut", point(-17.5, 5.5), Vector2(3.6, 2.5), 0, 0.40, HEDGE)
	trees(point(-9.25, 12.6), point(-9.25, 16.0), 3, 1.25, true)

func garage() -> void:
	zone(-24, -24, 24, -5.3, GRAVEL)
	zone(-24, -3.1, 24, 2.7, Color("#c3c2ac"))
	zone(-24, 4.9, 24, 24, Color("#aeb79e"))
	frontage(Color("#ddd5c1"), 0.48)
	# The existing garage remains the only source of the scheduled waves.
	zone(-15, 0.8, -1.1, 2.7, Color("#b9c1bd"), 2)
	zone(-14, 5.1, -1.1, 8.4, Color("#b9c1bd"), 2)
	for x in range(-12, -2):
		path(point(x, 6.0), point(x, 7.5), 0.06, Color("#eee4c7"))
	path(point(-12, 7.5), point(-3, 7.5), 0.06, Color("#eee4c7"))
	building("ParkingOffice", point(4.7, -1.0), Vector2(5.1, 2.3), 1.24, 0, WALL, TEAL,"office", 1.6)
	building("StairTower", point(-9.5, -0.6), Vector2(1.65, 1.75), 1.38, 0, Color("#bbc4bd"), TEAL,"office", 1.6)
	building("TicketHall", point(-4.1, -1.15), Vector2(3.3, 2.12), 0.83, 0, WALL, TEAL,"hall", 1.85)
	for x in [3.0, 6.0, 9.0]:
		bed("OfficePlanter", point(x, 1.65), Vector2(2.25, 0.52), HEDGE)
	trees(point(3.2, 8.2), point(18, 8.2), 7, 0.85)
	homes("RearResidences", point(3.3, -7.2), point(13.4, -7.2), 5, 0, WALL, SAGE, 1.05)
	parking("OverflowParking", point(-7.0, 11.0), Vector2(6.8, 3.6), 0)
	building("ParkingServices", point(-4.0, 8.85), Vector2(2.75, 1.7), 0.80, PI, WALL, TEAL,"office", 1.0)
	building("RearOffice", point(6.4, -11.0), Vector2(5.9, 2.1), 1.75, 0, WALL, TEAL,"office")
	paved_court("OfficeForecourt", point(4.2, 6.3), Vector2(5.3, 1.65), 0, GRAVEL, STONE)
	trees(point(-12.7, -1.8), point(-12.7, -8.4), 4, 0.78)
	building("SouthParkingAnnex", point(-4.4, 14.2), Vector2(4.3, 2.0), 1.1, PI, Color("#bbc4bd"), SAGE, "office", 1.1)
	visitors("GarageCustomers", point(3.7, 0.7), 0, 2)
	building("RearOfficeWing", point(7.75, -13.75), Vector2(3.6, 2.4), 1.45, 0, WALL, TEAL, "office", 1.0)
	parking("SouthGarageCourt", point(-13.5, 10.5), Vector2(3.6, 2.5), 0)
	building("GarageServicesHall", point(-8.25, 15.0), Vector2(3.5, 1.95), 0.95, PI / 2, WALL, SAGE, "shop", 0.9)

func tram() -> void:
	zone(-24, -24, 24, -5.0, Color("#9eb68f"))
	zone(-24, -3.0, 24, 2.9, Color("#bdc4a3"))
	zone(-24, 5.1, 24, 24, Color("#91b485"))
	zone(-24, -4.72, 24, -3.28, Color("#b4a48c"), 3)
	frontage(Color("#dbcdb4"), 0.44)
	zone(-2.38, -3.05, 2.38, 0.5, Color("#d0c1a5"), 2)
	building("TramShelter", point(0, -2.05), Vector2(3.0, 0.83), 0.65, PI, WALL, TEAL,"hall", 0.34)
	path(point(-2.35, -2.85), point(2.35, -2.85), 0.44, Color("#e1d3b2"))
	homes("PlatformHouses", point(-8.0, -1.1), point(-18.2, -1.1), 5, 0, WALL, TERRA, 0.93)
	homes("EastHouses", point(7.0, -1.1), point(17.2, -1.1), 5, 0, WALL, TERRA, 1.02)
	homes("GardenHouses", point(-1.47, 8.0), point(1.47, 8.0), 2, PI, WALL, TEAL, 0.85)
	trees(point(-1.6, 0.8), point(1.6, 0.8), 3, 0.8)
	trees(point(-8, 7.1), point(-17, 7.1), 5, 0.9)
	trees(point(8, 7.1), point(17, 7.1), 5, 0.9)
	for x in [-7.0, 7.0]:
		wall("TrackWall", point(x, -5.05), point(x * 2.75, -5.05), 0.28, BRICK)
	homes("SouthGardenRow", point(-8.1, 9.1), point(-18.2, 9.1), 5, PI, WALL, TEAL)
	homes("NorthStationRow", point(0.1, -7.6), point(0.1, -13.8), 3, PI / 2, WALL, TERRA)
	zone(-13.4, 10.7, -5.0, 17.2, Color("#afc39a"), 2)
	for x in [-11.9, -9.5, -7.1]:
		allotment("Allotment", point(x, 13.3), Vector2(1.74, 3.5), 0, Color("#789c60"))
	trees(point(-2.1, 9.0), point(-2.1, 17.5), 5, 0.73)
	paved_court("StationCourt", point(8.0, -6.25), Vector2(5.0, 2.25), 0, GRAVEL, STONE)
	building("StationTerrace", point(9.8, -8.7), Vector2(5.3, 2.4), 1.42, 0, BRICK, TERRA, "terrace", 1.0)
	visitors("TramPassengers", point(0, -0.93), 0, 4)
	building("TramNorthRow", point(8.75, -14.75), Vector2(3.55, 2.4), 1.4, 0, BRICK, TERRA, "terrace", 1.1)
	building("TramSouthRow", point(7.5, 7.0), Vector2(3.55, 2.4), 1.35, PI, WALL, SAGE, "terrace", 0.8)
	garden_yard("AllotmentExtension", point(-6.75, 17.75), Vector2(3.6, 2.5), 0)

func incident() -> void:
	zone(-24, -24, -1.1, 4, Color("#aeb6a0"))
	zone(1.1, -24, 5.3, 4, GRAVEL)
	zone(7.5, -24, 24, 4, Color("#b2baad"))
	zone(-24, 6.1, 24, 24, Color("#bbbba3"))
	frontage(Color("#d8ccb5"), 0.50)
	zone(1.15, -6.1, 5.25, 1.8, Color("#c5bdab"), 2)
	building("TowDepot", point(3.4, -5.7), Vector2(2.8, 1.90), 1.02, 0, BRICK, TEAL,"shed", 1.3)
	building("RepairBay", point(3.6, 0.65), Vector2(2.7, 2.0), 0.98, PI, WALL, TEAL,"shed", 1.10)
	fence("TowYardSide", point(5.04, -4.4), point(5.04, 1.85), Color("#8a9189"))
	building("Workshops", point(10.3, -0.9), Vector2(5.2, 2.6), 1.28, -PI / 2, BRICK, SAGE,"shed", 1.25)
	building("PartsWarehouse", point(3.6, 9.2), Vector2(2.8, 2.35), 0.96, PI, WALL, TEAL,"shed", 1.55)
	trees(point(-5.5, -7.6), point(-5.5, 2.9), 5, 0.90)
	for z in [-7.5, -4.6, -1.7, 1.2]:
		zone(-18, z, -6.6, z + 1.65, Color("#a4b497"), 2)
	homes("WorkerHouses", point(-3.9, 8.1), point(-14.2, 8.1), 5, PI, WALL, TERRA, 0.88)
	shipping_yard("PartsStorage", point(3.1, -9.7), 0)
	shipping_yard("PartsStorageEast", point(10.35, -5.2), 0)
	parking("WorkshopParking", point(-6.2, 12.3), Vector2(6.0, 3.6), 0)
	building("PartsCounter", point(-4.3, 13.6), Vector2(2.9, 1.65), 0.88, PI / 2, BRICK, SAGE,"shed", 1.2)
	fence("DepotGate", point(5.05, -8.4), point(5.05, -6.65), Color("#818c86"))
	trees(point(-12.5, 11.8), point(-12.5, 19.2), 4, 0.9)
	building("PartsDepotWing", point(12.3, -8.5), Vector2(5.4, 2.6), 1.32, 0, BRICK, SAGE, "shed", 1.1)
	building("SouthRepairShops", point(-4.2, 16.8), Vector2(5.0, 2.3), 1.12, PI, BRICK, TEAL, "shed", 1.2)
	crates("PartsPallets", point(-7.2, 15.0), 0)
	fence("RearServiceFence", point(-9.0, 15.2), point(-9.0, 19.4), Color("#89918a"))
	building("RepairOuterAnnex", point(10.5, -11.75), Vector2(3.6, 2.4), 1.4, 0, BRICK, SAGE, "shed", 0.85)
	building("EastMachineHall", point(10.25, 8.25), Vector2(3.6, 2.4), 1.35, PI, WALL, TEAL, "shed", 1.2)
	shipping_yard("PartsDeliveryCourt", point(-11.5, 11.25), 0)

func express() -> void:
	zone(-24, -24, -1.1, 3.9, Color("#91aa88"))
	zone(1.1, -24, 24, 3.9, Color("#bfc5ae"))
	zone(-24, 6.1, 24, 24, Color("#9eaf92"))
	zone(1.1, -5.5, 5.85, 3.9, Color("#cfbfaa"), 2)
	frontage(Color("#dcd2b5"), 0.42)
	building("ServiceHall", point(3.56, 0.65), Vector2(3.25, 1.72), 1.0, 0, WALL, TEAL,"shop", 1.8)
	fuel_station(point(3.6, -2.35), 0, OCHRE)
	for x in [2.6, 4.6]:
		bed("ServiceIsland", point(x, 2.5), Vector2(0.75, 0.56), HEDGE)
	trees(point(-4.5, -21), point(-4.5, 3.0), 11, 0.9, true)
	trees(point(9.8, -19.0), point(9.8, -8.6), 5, 0.9, true)
	wall("ServiceWall", point(8.65, -4.9), point(8.65, 3.2), 0.38, SAGE)
	building("DistributionOffice", point(12.5, -3.45), Vector2(5.5, 2.4), 1.34, PI, WALL, SAGE,"office", 1.45)
	for x in [-11, -7, -3]:
		zone(x - 1.6, 8.0, x + 1.6, 17, Color("#aebd92"), 2)
		trees(point(x, 9.0), point(x, 17), 4, 0.82, true)
	parking("ServicesParking", point(3.6, 3.20), Vector2(3.1, 0.86), 0)
	parking("RestArea", point(-7.5, 13.0), Vector2(5.7, 3.4), 0)
	terraces("RestAreaBank", point(-10.0, -2.6), Vector2(6.1, 4.5), PI / 2, 0.33)
	building("TravelLodge", point(12.3, -15.2), Vector2(5.9, 2.3), 1.5, 0, WALL, TEAL,"office", 1.2)
	shipping_yard("ServiceDeliveryYard", point(11.0, 0.0), 0)
	trees(point(-8.5, -10.5), point(-8.5, -3.4), 5, 0.82, true)
	building("RoadsideDiner", point(-5.8, -10.2), Vector2(3.5, 2.0), 1.12, PI / 2, WALL, TERRA, "shop", 0.8)
	building("RoadsideLodgeWing", point(3.25, -13.0), Vector2(3.6, 2.4), 1.35, 0, WALL, TEAL, "terrace", 1.0)
	building("RestCafe", point(-11.25, 2.25), Vector2(3.5, 1.95), 0.95, PI, WALL, TERRA, "shop", 0.8)
	parking("RestCourtyard", point(-3.0, 10.5), Vector2(3.6, 2.5), PI / 2)
	garden_yard("RestPatio", point(-8.25, 16.5), Vector2(3.6, 2.5), 0, 1)

func suburb() -> void:
	for side in [-1, 1]:
		zone(-24 if side < 0 else 1.1, -24, -1.1 if side < 0 else 24, 24, Color("#94b983"))
		zone(-24, side * 1.22 if side > 0 else - 2.1, 24, side * 2.1 if side > 0 else - 1.22, Color("#b8c9a1"), 2)
	frontage(Color("#d9d6bd"), 0.48)
	for side in [-1, 1]:
		path_strip_river(side)
		for z in [-6.2, 6.2]:
			var yaw := 0.0 if z < 0 else PI
			homes("RiversideHomes", point(side * 2.9, z), point(side * 16.0, z), 5, yaw, WALL, TEAL if side > 0 else TERRA, 0.92)
		homes("GardenHomes", point(side * 4.8, 10.6), point(side * 18.0, 10.6), 5, PI, WALL, SAGE)
		for x in [3.0, 6.3, 9.5, 12.8, 16.0]:
			garden_yard("RearYard", point(side * x, -8.82), Vector2(2.65, 2.65), 0, roundi(x) % 2)
		homes("RearCottages", point(side * 3.0, -12.0), point(side * 16.2, -12.0), 5, PI, WALL, SAGE, 0.94)
		trees(point(side * 2.5, -14.4), point(side * 15.5, -14.4), 4, 1.16)
	zone(-5.15, 5.1, -1.1, 8.35, Color("#c7cda4"), 2)
	path(point(-3.45, 5.1), point(-3.45, 4.53), 0.88)
	fence("PlayCourtWest", point(-5.14, 5.2), point(-5.14, 8.3))
	basin("BackyardPool", point(4.9, 8.35), Vector2(1.75, 1.22))
	visitors("PlaygroundVisitors", point(-5.65, 5.60), 0, 2)
	for x in [7.0, 10.1, 13.2]:
		zone(x - 1.25, 7.7, x + 1.25, 10.0, Color("#a6c68e"), 2)
		bed("GardenHedge", point(x, 9.85), Vector2(2.4, 0.34), HEDGE)
	# Backyard pools, planted gardens and driveways complete the house rows.
	for x in [-10.7, -8.3, -5.9]:
		zone(x - 1.05, 11.65, x + 1.05, 14.0, Color("#a5c68a"), 2)
		allotment("BackGarden", point(x, 12.75), Vector2(1.45, 1.65), 0, HEDGE)
	basin("GardenSwimmingPool", point(-8.3, 15.9), Vector2(2.0, 1.25))
	fence("PoolBackFence", point(-9.5, 16.8), point(-7.05, 16.8))
	fence("PoolSideFence", point(-7.03, 15.1), point(-7.03, 16.8))
	trees(point(-12.5, 14.6), point(-5.1, 14.6), 4, 0.88)
	bed("RiversideHedge", point(-1.7, 8.0), Vector2(0.34, 2.2), HEDGE)
	building("GardenLaneHome", point(-3.5, 14.25), Vector2(3.2, 2.15), 1.10, PI / 2, WALL, TERRA, "house", 0.7)
	garden_yard("RearPoolGarden", point(-10.75, 17.0), Vector2(2.6, 2.15), PI / 2, 1)

func path_strip_river(side: int) -> void:
	var z := town._river_center() + side * 1.75
	path(point(-24, z), point(24, z), 0.45, Color("#dfd1ac"))
	for x in [-11, -7, -3, 3, 7, 11]:
		bed("BankPlanting", point(x, z + side * 0.11), Vector2(1.6, 0.27), HEDGE, 0.17)

func bakery() -> void:
	zone(-24, -24, 24, -4.55, Color("#c8b39b"))
	zone(-24, 4.55, 24, 24, Color("#cbba9a"))
	zone(-2.34, -2.34, 2.34, 2.34, Color("#d8c3a0"), 2)
	zone(4.55, -2.34, 24, 2.34, Color("#d4c19e"))
	zone(-24, -2.34, -4.55, 2.34, Color("#cdbb99"))
	frontage(Color("#e2d1b2"), 0.58)
	for i in range(4):
		var x := 5.5 + i * 1.78
		building("BakersRow", point(x, -6.22), Vector2(1.52, 1.87), 1.06 + 0.10 * (i%2), 0, BRICK.lightened(0.09 * i), TERRA,"shop", 0.43)
	building("BakeryOven", point(7.0, -8.85), Vector2(3.65, 1.88), 1.28, 0, BRICK, TERRA,"shed")
	stalls("SquareStall", point(-1.05, -1.1), 0, TERRA)
	stalls("SquareStall", point(1.0, -1.1), 0, OCHRE)
	bed("MarketFlowerBed", point(0.0, 1.2), Vector2(2.0, 0.44), HEDGE)
	for x in [-11, -8, -1, 1]:
		building("LaneTerrace", point(x, 6.1), Vector2(2.0, 1.85), 0.93, PI, WALL, TERRA,"terrace", 0.65)
	trees(point(6.3, 6.0), point(15.5, 6.0), 5, 0.85)
	for i in range(4):
		path(point(-2.25, -2.0 + i * 1.05), point(2.25, -2.0 + i * 1.05), 0.035, Color("#b4a78f"))
	# More of the square is framed by buildings on the other street edges.
	building("BakeryCorner", point(0, -6.65), Vector2(3.3, 2.65), 1.48, 0, BRICK, TERRA,"shop", 1.6)
	building("BakeryAnnex", point(0, -10.1), Vector2(2.95, 1.8), 1.24, 0, WALL, TERRA,"shed")
	building("WestBakeryRow", point(-7.55, -0.15), Vector2(3.65, 2.20), 0.98, PI / 2, WALL, TEAL,"terrace", 1.65)
	building("GardenBakery", point(6.7, -0.7), Vector2(2.65, 1.70), 1.10, -PI / 2, WALL, TERRA,"shop", 1.1)
	paved_court("OutdoorMarketCourt", point(-7.7, 9.6), Vector2(5.4, 3.9), 0, GRAVEL, STONE, 0.68)
	stalls("MarketAwning", point(-7.6, 7.5), 0, TERRA)
	crates("BakerCrates", point(1.1, 1.23), 0)
	trees(point(-10.2, 12.7), point(-5.0, 12.7), 3, 0.87)
	building("RearBakehouse", point(8.8, -12.0), Vector2(5.5, 2.7), 1.45, 0, BRICK, TERRA, "shed", 1.3)
	building("EastPastryRow", point(12.7, 6.8), Vector2(4.6, 1.8), 1.18, PI, WALL, TERRA, "shop", 1.05)
	visitors("SquareCustomers", point(0, 0.22), 0, 3)
	building("BakersTerraceEnd", point(13.75, -9.25), Vector2(3.55, 2.2), 1.48, 0, BRICK, TERRA, "terrace", 1.0)
	building("SouthMarketRow", point(-6.0, 13.5), Vector2(3.5, 2.1), 1.12, PI / 2, WALL, TERRA, "terrace", 0.8)
	stalls("MarketEdgeStall", point(-13.0, 6.5), PI / 2, OCHRE)

func downtown() -> void:
	zone(-24, -24, 24, 24, Color("#b8c2bf"))
	zone(4.55, -24, 24, -4.55, Color("#d0d6cc"), 1)
	zone(-2.34, -2.34, 2.34, 2.34, Color("#dcd7c5"), 2)
	zone(-24, 4.55, 24, 24, Color("#c9cfca"), 1)
	frontage(Color("#e0dfd0"), 0.65)
	for i in range(-4, 5):
		var v := i * 0.55
		path(point(-2.3, v), point(2.3, v), 0.025, Color("#b4bfb4"))
		path(point(v, -2.3), point(v, 2.3), 0.025, Color("#b4bfb4"))
	town._fountain_plaza(Vector3.ZERO)
	for x in [-1.65, 1.65]:
		bed("SquarePlanter", point(x, 0.0), Vector2(0.46, 3.4), HEDGE, 0.23)
	building("TransitEntrance", point(-1.0, 6.25), Vector2(2.35, 1.65), 0.71, PI, WALL, TEAL,"hall", 0.80)
	building("EastConcourse", point(6.4, 0), Vector2(3.60, 2.1), 1.32, -PI / 2, WALL, TEAL,"hall", 0.75)
	building("WestPavilion", point(-6.15, 0), Vector2(3.3, 1.83), 0.76, PI / 2, WALL, TEAL,"hall", 0.75)
	for x in [-11, -8, 5.8, 8.8, 11.8]:
		building("OfficeBlock", point(x, 8.8), Vector2(2.4, 2.0), 0.8, PI, WALL, TEAL,"office", 2.7)
	building("TowerWing", point(14.45, -7.2), Vector2(3.1, 4.2), 3.15, 0, Color("#bdc9c8"), TEAL, "office", 1.0)
	trees(point(-11.5, -5.9), point(-5.3, -5.9), 4, 0.85)
	trees(point(-1.70, 10.0), point(1.70, 10.0), 3, 0.85)
	building("FinancialHall", point(0, -7.1), Vector2(3.65, 2.0), 0.86, 0, Color("#c4cbd0"), TEAL,"hall", 1.2)
	building("OfficePavilion", point(-9.6, 12.0), Vector2(4.85, 3.45), 1.24, PI, WALL, TEAL,"office")
	parking("MunicipalParking", point(-11.5, 6.1), Vector2(5.6, 2.2), 0)
	trees(point(-12.0, 15.0), point(-12.0, 22.0), 4, 0.85)
	trees(point(0, -11.5), point(0, -17.5), 4, 0.86)
	# Long low blocks along the near-side streets restore an urban scale.
	building("WestBlock", point(-9.9, -6.85), Vector2(5.0, 2.45), 1.70, 0, Color("#bbc6c8"), TEAL,"office", 1.1)
	building("WestBlockAnnex", point(-9.8, -10.3), Vector2(5.4, 3.0), 2.54, 0, Color("#bab9a9"), SAGE, "office", 0.7)
	zone(-13.8, 8.0, -4.6, 18.7, Color("#c7d0c8"), 2)
	# Extend the city blocks behind the original tower cluster and fill
	# near-side parcels with low, continuous street walls and roof terraces.
	building("FarCityBlock", point(12.8, -16.7), Vector2(8.2, 4.0), 3.2, 0, Color("#b9c7c6"), SAGE, "office", 1.0)
	building("SouthRoofCourt", point(-12.4, 18.0), Vector2(4.0, 3.05), 2.20, PI, Color("#aabac0"), TEAL, "office", 1.0)
	building("NorthArcadeBlock", point(0, -13.0), Vector2(3.6, 2.4), 1.50, 0, Color("#bcc7c4"), TEAL, "office", 0.95)
	building("MarketStreetBlock", point(10.25, 0.25), Vector2(3.6, 2.4), 1.50, PI, Color("#b8c3c2"), SAGE, "office", 0.8)
	building("SouthArcadeWing", point(-6.0, 16.25), Vector2(3.5, 2.4), 0.95, PI / 2, WALL, TEAL, "terrace", 0.8)
	building("WestArcadeWing", point(-16.5, 7.75), Vector2(3.6, 2.4), 0.95, PI, WALL, SAGE, "office", 1.0)
	building("OuterCityRow", point(-20.25, 14.75), Vector2(3.6, 2.4), 0.95, 0, Color("#b9b8a6"), TEAL, "office", 0.8)

func harbor() -> void:
	var river := town._river_center()
	zone(-24, -24, 24, river - Town.RIVER_HALF, GRAVEL)
	zone(-24, river + Town.RIVER_HALF, 24, 2.35, Color("#c7c5aa"))
	zone(-24, 4.55, 24, 24, Color("#b5c2a5"))
	frontage(Color("#d0c8b1"), 0.44)
	for side in [-1, 1]:
		var z: float = river + side * 1.45
		path(point(-24, z), point(24, z), 0.63, Color("#d5c4a7"))
		for x in [-8, -5, 5, 8, 11]:
			wall("QuayCoping", point(x - 0.95, z), point(x + 0.95, z), 0.24, STONE)
	building("FishAuction", point(4.1, 0.65), Vector2(4.3, 1.65), 1.02, 0, WALL, TEAL,"hall", 1.35)
	building("BoatShed", point(-5.7, 0.65), Vector2(4.30, 1.68), 0.95, 0, BRICK, TEAL,"shed", 1.34)
	for x in [3.0, 6.1, 9.2]:
		building("HarborHouses", point(x, 6.3), Vector2(2.3, 1.8), 0.92, PI, WALL, TEAL,"house", 0.84)
	for x in [-11.0, -8.2]:
		building("PortWarehouse", point(x, -7.8), Vector2(2.4, 2.40), 1.22, 0, BRICK, SAGE,"shed", 1.6)
	trees(point(-2.35, 8.0), point(-12.3, 8.0), 6, 0.84)
	shipping_yard("QuaysideCargo", point(-5.0, -6.5), 0)
	shipping_yard("ContainerStack", point(8.3, -7.2), 0)
	shipping_yard("ForwardCargo", point(-6.9, 7.8), 0)
	building("HarborWorkshop", point(-3.05, 9.5), Vector2(2.65, 2.0), 0.92, PI, WALL, SAGE,"shed", 1.65)
	paved_court("FishLanding", point(3.7, -1.55), Vector2(4.0, 1.2), 0, GRAVEL, STONE)
	crates("FishBoxes", point(6.7, 0.7), 0)
	crates("NetBoxes", point(-3.1, -1.1), 0)
	building("ColdStore", point(9.2, -9.9), Vector2(4.8, 2.1), 1.35, 0, BRICK, TEAL, "shed", 1.0)
	building("NetLoft", point(-8.7, 11.3), Vector2(4.3, 2.0), 1.10, PI, WALL, SAGE, "shed", 1.1)
	fence("NetYardFence", point(-11.5, 10.3), point(-11.5, 12.9), Color("#9b9d89"))
	shipping_yard("ColdStoreApron", point(4.75, -10.25), 0)
	building("NetShedWing", point(-10.75, 6.0), Vector2(3.5, 2.4), 0.94, PI, BRICK, SAGE, "shed", 1.0)

func railway() -> void:
	zone(-24, -24, 24, -4.3, Color("#a99f88"))
	zone(-24, -2.5, 24, 2.34, Color("#afa995"))
	zone(-24, 4.55, 24, 24, Color("#b0b79b"))
	frontage(Color("#c8bdab"), 0.38)
	for side in [-1, 1]:
		var z: float = -3.45 + side * 1.22
		path(point(-24, z), point(24, z), 0.44, Color("#9a9382"))
		for span in [Vector2(-19, -4.9), Vector2(-1.9, 1.9), Vector2(4.9, 19)]:
			fence("RailFence", point(span.x, z + side * 0.24), point(span.y, z + side * 0.24), Color("#858b7e"))
	building("FreightAnnex", point(-7.5, -6.7), Vector2(4.4, 2.3), 1.22, 0, BRICK, SAGE,"shed", 1.05)
	building("RepairAnnex", point(8.1, 0.0), Vector2(4.55, 2.4), 0.98, PI, BRICK, SAGE,"shed", 1.2)
	for x in [-10.0, -7.0, 6.4, 9.4]:
		zone(x - 1.2, 5.0, x + 1.2, 12.0, Color("#a29e8c"), 2)
		building("WorkersCottages", point(x, 9.0), Vector2(2.1, 1.8), 0.86, PI, WALL, TERRA,"house", 2.3)
	trees(point(-1.75, 6.1), point(1.75, 6.1), 3, 0.77)
	bed("WorkshopYard", point(0, 6.9), Vector2(3.5, 0.45), HEDGE)
	for x in [-10, -7, 6, 9]:
		zone(x - 0.7, -10.1, x + 0.7, -8.9, Color("#8f9384"), 2)
	shipping_yard("DepotLoadingCourt", point(0.0, -6.0), 0)
	shipping_yard("ScrapStorage", point(-8.15, 11.4), 0)
	shipping_yard("FreightContainers", point(9.2, -11.0), 0)
	building("FormerFactory", point(-8.2, 0), Vector2(4.4, 2.40), 1.12, PI, BRICK, TERRA,"shed", 1.2)
	building("SalvageWorkshop", point(-12.8, 8.5), Vector2(3.5, 2.0), 0.90, PI / 2, BRICK, SAGE,"shed", 1.1)
	terraces("SpoilBank", point(-12.4, 13.9), Vector2(5.5, 3.0), PI, 0.24, Color("#a2aa85"))
	building("RailCottages", point(0.0, 8.25), Vector2(2.7, 2.0), 0.88, PI, WALL, TERRA,"terrace", 1.7)
	paved_court("RepairLoadingCourt", point(0.0, -6.2), Vector2(3.65, 2.20), 0, GRAVEL, STONE)
	shipping_yard("OuterFreightYard", point(7.2, -14.0), 0)
	building("MachineShop", point(-7.0, 14.6), Vector2(4.2, 2.1), 1.16, PI, BRICK, TERRA, "shed", 1.4)
	building("RailGoodsHall", point(0, -8.75), Vector2(3.6, 2.4), 1.45, 0, BRICK, TERRA, "shed", 1.2)
	building("WorkerTerrace", point(7.5, 6.5), Vector2(3.6, 2.4), 1.24, PI, WALL, SAGE, "terrace", 0.8)
	shipping_yard("SalvageApron", point(-15.75, 8.0), PI / 2)
	parking("ShopStaffParking", point(-6.75, 17.25), Vector2(3.6, 2.5), PI)

func hilltop() -> void:
	zone(-24, -24, 24, 4.9, Color("#a4bc8c"))
	zone(-24, 4.9, 24, 24, Color("#91ab7b"))
	zone(1.2, -8.2, 7.7, -1.5, Color("#c9c3a0"), 2)
	frontage(Color("#d7ceb0"), 0.48)
	terraces("LodgeHillside", point(5.0, -12.2), Vector2(5.7, 4.0), 0, 0.38)
	terraces("PineHillside", point(-3.4, -9.0), Vector2(3.1, 4.2), -PI / 2, 0.32)
	terraces("LowerHill", point(-5.5, 8.8), Vector2(4.8, 4.8), -PI / 2, 0.32)
	path(point(5.4, -4.95), point(5.4, -1.7), 0.9)
	wall("LodgeTerrace", point(3.25, -8.1), point(7.3, -8.1), 0.32, STONE)
	wall("LodgeGarden", point(7.3, -8.1), point(7.3, -1.9), 0.32, STONE)
	for x in [-10.0, -7.6, -5.2]:
		trees(point(x, -9.1), point(x, 1.5), 6, 1.0, true)
	for x in [3.0, 5.5, 8.0, 10.5]:
		trees(point(x, 7.0), point(x, 16.5), 5, 0.85, true)
	homes("LodgeCabins", point(9.0, 0.4), point(15, 0.4), 3, PI, WALL, SAGE, 0.92)
	for z in [8.1, 10.1, 12.1]:
		zone(-18, z, -2.4, z + 0.8, Color("#a6bd8b"), 2)
	trees(point(-8.5, 7.5), point(-8.5, 18), 6, 0.90, true)
	trees(point(4.2, -9.1), point(9.7, -9.1), 4, 0.85, true)
	homes("LowerCabins", point(-3.5, 12.1), point(-8.6, 12.1), 3, PI, WALL, SAGE)
	basin("LodgePond", point(5.6, 0.0), Vector2(1.8, 2.7))
	trees(point(1.9, 0.4), point(1.9, 1.6), 2, 0.75, true)
	building("LodgeWing", point(9.9, -8.3), Vector2(3.6, 2.1), 1.28, 0, WALL, SAGE, "terrace", 1.0)
	tree(point(-9.9, 11.0), 1.45, true)
	tree(point(-9.0, 12.25), 1.2, true)
	building("LodgeUpperAnnex", point(9.25, -13.0), Vector2(3.5, 2.4), 1.45, PI / 2, WALL, SAGE, "terrace", 0.9)
	building("HillsideCottage", point(-6.25, 13.0), Vector2(3.0, 2.1), 0.95, PI, WALL, TERRA, "house", 0.9)
	garden_yard("LodgeLowerGarden", point(-1.25, 12.0), Vector2(3.5, 2.4), PI / 2, 1)

func coastal() -> void:
	zone(-24, -24, 24, 24, Color("#a3c1ac"))
	zone(-2.32, -2.32, 2.32, 2.32, Color("#d9ccb2"), 2)
	zone(4.55, -4.8, 24, 2.3, Color("#d6c7a8"), 1)
	zone(-24, 4.55, 24, 24, Color("#b2c5a6"), 1)
	frontage(Color("#e8d6b2"), 0.48)
	terraces("DuneWest", point(-10.6, 0.2), Vector2(3.0, 3.2), -PI / 2, 0.27, Color("#b0c1a0"))
	terraces("DuneSouth", point(-11.2, 13.4), Vector2(5.7, 4.5), -PI / 2, 0.24, Color("#b4c49d"))
	basin("BeachCourtPool", point(0, 0), Vector2(2.40, 1.65))
	for z in [-1.6, 1.6]:
		bed("BeachCourtHedge", point(0, z), Vector2(3.2, 0.48), SAGE, 0.20)
	building("SurfPavilion", point(6.7, 0.0), Vector2(3.4, 2.05), 0.95, -PI / 2, WALL, TEAL,"hall", 0.65)
	building("BeachCafe", point(9.3, 0.0), Vector2(2.0, 1.85), 1.02, PI, WALL, TERRA,"shop", 1.85)
	for x in [-3.0, 0, 5.5]:
		building("BeachCottages", point(x, 8.1), Vector2(1.8, 1.85), 0.86, PI, WALL, TEAL,"house", 1.7)
	for x in [-9, -6, 6, 9, 12]:
		bed("CoastalPlanting", point(x, 10.2), Vector2(1.9, 0.48), HEDGE)
	trees(point(-10.5, -6.2), point(-5.6, -6.2), 3, 0.83)
	# The existing beach and surf are preserved. The promenade extends along
	# the same sand edge, staying to the seaward side of the road.
	path(point(7.02, -16.6), point(7.02, -12.5), 0.54, Color("#bf9c75"), 10)
	path(point(7.02, -12.5), point(7.45, -8.8), 0.54, Color("#bf9c75"), 10)
	# Broad dunes frame the road, with low seaside buildings and planted
	# walkways. Existing beach umbrellas remain the visual landmark.
	building("SeasideInn", point(-9.3, 7.8), Vector2(2.7, 1.80), 0.92, PI, WALL, TERRA,"hall", 1.2)
	building("SurfRentals", point(-6.0, 0.0), Vector2(2.77, 1.65), 0.86, PI / 2, WALL, TEAL,"shop", 0.7)
	basin("HotelPool", point(-8.8, 11.1), Vector2(2.3, 1.4))
	trees(point(-13.0, 6.5), point(-13.0, 11.5), 4, 0.86)
	trees(point(-1.2, -10.5), point(1.6, -10.5), 3, 0.86)
	building("BeachHotel", point(10.6, 7.9), Vector2(3.9, 2.4), 1.35, PI, WALL, TEAL,"terrace", 0.9)
	tree(point(-13, 16.8), 1.3)
	building("BeachWestRental", point(0, -13.25), Vector2(3.5, 1.95), 1.25, 0, WALL, TERRA, "shop", 1.0)
	building("BeachHotelAnnex", point(12.5, 2.0), Vector2(3.6, 2.3), 1.45, PI, WALL, TEAL, "terrace", 1.1)
	building("DuneCottages", point(-15.75, 6.75), Vector2(3.6, 2.3), 0.95, PI, WALL, SAGE, "terrace", 0.9)
	building("BeachGuestWing", point(-8.25, 19.0), Vector2(3.5, 2.4), 0.95, PI, WALL, TERRA, "terrace", 1.0)
	garden_yard("CoastalSharedPatio", point(-12.5, 22.0), Vector2(3.5, 2.5), 0, 1)

func old_town() -> void:
	zone(-24, -24, 24, 24, Color("#c8b7a0"))
	zone(3.1, -6.6, 8.4, -2.0, Color("#d4c4a9"), 2)
	frontage(Color("#e0ceb0"), 0.55)
	# The boulevard turns nine degrees from the neighbouring cross streets.
	var angle := deg_to_rad(9.0)
	for i in range(4):
		building("HistoricTerrace", point(5.8 + i * 2.15, 2.25 + i * 0.34), Vector2(1.63, 1.8), 1.12, PI + angle, WALL.lightened(0.035 * i), TERRA,"terrace", 0.58)
	for i in range(4):
		building("WestTerrace", point(-5.2 - i * 2.12, -2.6 - i * 0.33), Vector2(1.63, 1.7), 0.94, angle, WALL, SAGE,"terrace", 0.55)
	stalls("ClockMarket", point(8.1, -3.2), PI, TERRA)
	path(point(5.6, -3.3), point(5.6, -0.05), 0.62)
	for i in range(5):
		path(point(3.5, -5.9 + i * 0.7), point(8.3, -5.9 + i * 0.7), 0.029, Color("#b3a28b"))
	homes("SouthernLane", point(-5.2, 10.0), point(-14.0, 8.6), 5, PI + angle, WALL, TERRA, 0.88)
	trees(point(6.5, 8.4), point(14, 9.6), 4, 0.88)
	trees(point(-8.0, -11.8), point(0, -10.5), 4, 0.88)
	# The tilted lane is framed with coherent runs of masonry and paved courts.
	building("ClockSideTerrace", point(5.4, -10.9), Vector2(3.65, 2.5), 1.29, angle, WALL, TERRA,"terrace", 1.4)
	building("NorthTerrace", point(0.0, -11.3), Vector2(3.30, 2.20), 1.16, angle, WALL, SAGE,"terrace", 2.0)
	building("WestCourtyard", point(-7.5, 4.4), Vector2(4.3, 1.7), 0.96, PI + angle, WALL, TERRA,"terrace", 1.60)
	paved_court("OldTownSquare", point(-10.4, 12.6), Vector2(6.0, 3.5), PI + angle, GRAVEL, STONE)
	building("SquareTerrace", point(-8.8, 15.6), Vector2(5.1, 1.8), 1.10, PI + angle, WALL, TERRA,"terrace")
	building("CobbledLane", point(-11.8, 10.8), Vector2(2.0, 1.7), 0.85, angle, WALL, SAGE,"shop", 1.2)
	trees(point(-13.5, 12.7), point(-13.5, 17.6), 3, 0.88)
	building("EastBoulevardHouse", point(4.05, 3.55), Vector2(2.8, 1.65), 0.91, PI + angle, WALL, TERRA,"terrace", 0.6)
	building("NorthBoulevardHouse", point(-2.45, -3.7), Vector2(2.7, 1.6), 0.92, angle, WALL, TERRA,"terrace", 0.70)
	building("ClockCourtRow", point(9.8, -5.8), Vector2(3.0, 1.7), 1.02, angle, BRICK, TERRA,"terrace", 0.70)
	zone(-13.0, 10.0, -5.5, 17.0, Color("#d3c5ae"), 1)
	building("NorthClockTerrace", point(7.65, -12.25), Vector2(4.4, 2.35), 1.56, angle, BRICK, TERRA, "terrace", 1.0)
	building("ClockBoulevardRow", point(-1.75, -10.0), Vector2(3.35, 2.20), 1.34, 0, BRICK, TERRA, "terrace", 1.3)
	building("EastCornerShops", point(3.0, 3.5), Vector2(2.45, 1.5), 1.28, PI, WALL, SAGE, "shop", 0.8)
	building("WestLaneRow", point(-13.75, 5.5), Vector2(3.55, 2.4), 0.95, PI, BRICK, TERRA, "terrace", 0.9)
	building("OuterMerchantRow", point(-16.75, 12.25), Vector2(3.5, 2.4), 0.95, 0, BRICK, TERRA, "terrace", 0.8)

func stadium() -> void:
	zone(-24, -24, 24, 24, Color("#a4be8f"))
	zone(3.4, -4.4, 13.1, 4.4, Color("#c9cbb5"), 1)
	zone(-13, -4.4, -3.35, 4.35, Color("#92b184"), 1)
	frontage(Color("#dfd5b5"), 0.48)
	# Entrance is on the near side of the bowl, in line with its stair.
	path(point(3.4, 0), point(1.78, 0), 0.88)
	bed("StadiumPlanting", point(3.0, 1.67), Vector2(0.48, 1.52), HEDGE)
	bed("StadiumPlanting", point(3.0, -1.67), Vector2(0.48, 1.52), HEDGE)
	visitors("StadiumVisitors", point(2.95, 0.0), PI / 2, 2)
	zone(-8.8, -1.05, -5.6, 1.05, Color("#80a96f"), 2)
	for i in range(4):
		zone(-8.8 + i * 0.80, -1.05, -8.0 + i * 0.8, 1.05, Color("#9ab77d"), 3)
	path(point(-7.2, -1.05), point(-7.2, -0.55), 0.035, Color("#e4e4cb"))
	var goal := site("TrainingGoal", point(-8.68, 0.0), Vector2(0.31, 1.11), 0.58)
	if goal:
		for z in [-0.46, 0.46]:
			town.box(goal, Vector3(0, 0.27, z), Vector3(0.05, 0.54, 0.05), WALL)
		town.box(goal, Vector3(0, 0.54, 0), Vector3(0.05, 0.05, 0.97), WALL)
	fence("PracticeFence", point(-9.3, -1.8), point(-9.3, 1.8))
	building("Clubhouse", point(-10.65, 0.0), Vector2(3.2, 1.75), 1.05, PI / 2, WALL, TEAL, "hall", 0.55)
	building("SportsClubhouse", point(4.0, 9.2), Vector2(4.5, 2.2), 1.22, PI, WALL, TEAL, "hall", 1.1)
	building("ClubTerrace", point(7.1, -8.7), Vector2(4.6, 2.1), 1.42, 0, BRICK, TERRA, "terrace", 1.56)
	building("ClubCorner", point(11.2, -8.9), Vector2(2.8, 2.4), 1.06, 0, WALL, SAGE, "shop", 1.45)
	homes("ParkwayHouses", point(-5.8, 9.0), point(-15.0, 9.0), 4, PI, WALL, TERRA, 0.98)
	parking("VisitorParking", point(-8.2, 12.0), Vector2(6.2, 3.4), 0)
	garden_yard("ClubGarden", point(-13.0, 11.8), Vector2(2.2, 2.4), 0, 1)
	trees(point(-11.8, -4.2), point(-11.8, 4.2), 4, 0.97)
	trees(point(-10.8, 15.2), point(-4.8, 15.2), 3, 1.0)
	building("NorthClubRow", point(6.25, -13.75), Vector2(3.6, 2.4), 1.35, 0, WALL, TERRA, "terrace", 1.0)
	building("SportsEquipmentShop", point(-1.25, -8.5), Vector2(3.5, 1.95), 1.12, 0, WALL, TEAL, "shop", 1.0)
	garden_yard("TrainingClubGarden", point(-11.75, 3.5), Vector2(2.6, 2.0), 0, 1)
	building("VisitorTerrace", point(-6.5, 15.25), Vector2(3.55, 2.4), 0.95, PI, WALL, SAGE, "terrace", 1.0)

func botanical() -> void:
	zone(-24, -24, 24, 24, Color("#a4bfa4"))
	zone(2.5, -8.9, 12, -1.0, Color("#bfc8ab"), 1)
	zone(-13, 1.4, -3.0, 8.8, Color("#b5c8a2"), 1)
	frontage(Color("#e0d6b8"), 0.50)
	terraces("ArboretumBank", point(-11.5, -6.2), Vector2(5.2, 4.25), PI / 2, 0.32)
	terraces("GardenTerrace", point(-11.0, 15.3), Vector2(6.0, 3.75), PI, 0.27)
	basin("ReflectingPool", point(8.8, -3.9), Vector2(1.55, 4.1))
	path(point(6.0, -2.35), point(6.0, -0.93), 0.95)
	lamp("GardenLamp", point(5.1, -1.65))
	path(point(7.7, -6.3), point(7.7, -1.2), 0.62)
	building("GardenPergola", point(11.0, -4.5), Vector2(3.4, 1.0), 0.78, -PI / 2, WALL, SAGE,"hall", 0.72)
	for x in [-7.0, -9.5, -12.0]:
		for z in [2.8, 6.7]:
			bed("BotanicalBed", point(x, z), Vector2(1.80, 2.7), HEDGE if z < 5 else Color("#88a978"), 0.23)
		path(point(x - 1.2, 1.5), point(x - 1.2, 8.3), 0.48)
	trees(point(-11.5, -6.9), point(-3.6, -6.9), 5, 0.92, true)
	trees(point(9.7, 3.0), point(9.7, 8.0), 4, 0.95, true)
	trees(point(-11.2, 12.5), point(6.2, 12.5), 8, 0.84)
	# The far side of the curving parkway becomes a continuous formal garden.
	for z in [-6.15, -2.1, 4.0, 7.8]:
		allotment("FormalPlantings", point(7.0 if z>0 else - 6.3, z), Vector2(3.6, 2.3), 0, Color("#8bb17a"))
	basin("UpperGardenPond", point(8.8, -14.2), Vector2(3.7, 2.5))
	building("GardenTeaHouse", point(8.3, 6.4), Vector2(3.1, 1.6), 0.94, PI, WALL, SAGE,"hall", 1.6)
	trees(point(-7.5, 14.0), point(-4.4, 14.0), 3, 0.90)
	trees(point(4.2, 13.6), point(11.0, 13.6), 4, 0.90)
	visitors("GardenGuests", point(7.15, -1.6), PI / 2, 2)
	tree(point(-9.4, 17.6), 1.45)
	building("BotanicalGallery", point(-2.25, -13.0), Vector2(3.5, 1.95), 1.18, 0, WALL, SAGE, "hall", 1.0)
	garden_yard("EastFormalGarden", point(3.75, 4.5), Vector2(3.6, 2.5), PI / 2, 1)
	allotment("SouthPlantNursery", point(-16.0, 6.5), Vector2(3.6, 2.5), 0, SAGE)
	garden_yard("LowerArboretum", point(-6.25, 16.5), Vector2(3.6, 2.5), PI / 2)
	trees(point(-13.0, 19.8), point(-9.0, 20.5), 3, 1.23)

func maple() -> void:
	for side in [-1, 1]:
		for end in [-1, 1]:
			var x := float(side)
			var z := float(end)
			zone(x * 2.2 if side > 0 else -24, z * 2.2 if end > 0 else -24, 24 if side > 0 else -2.2, 24 if end > 0 else -2.2, Color("#98bd80"))
			path(point(x * 2.2, z * 2.2), point(x * 2.2, z * 16), 0.55)
			path(point(x * 2.2, z * 2.2), point(x * 16, z * 2.2), 0.55)
	building("MapleGrocer", point(4.1, -4.4), Vector2(2.6, 2.2), 1.05, 0, WALL, TEAL, "shop", 0.9)
	building("MapleCottage", point(-4.4, -4.4), Vector2(2.3, 2.1), 0.88, 0, WALL, TERRA, "house", 0.9)
	building("RowCottage", point(4.5, -8.0), Vector2(2.3, 2.55), 0.92, PI / 2, WALL, OCHRE, "house")
	building("CornerCottage", point(-8.0, -4.4), Vector2(2.6, 2.1), 1.0, 0, WALL, SAGE, "house")
	for side in [-1, 1]:
		bed("CornerGarden", point(side * 3.3, 3.3), Vector2(1.6, 1.3), Color("#d2a06c"))
		trees(point(side * 6.1, 4.2), point(side * 6.1, 15.8), 5, 0.8)
		trees(point(side * 3.0, -9.8), point(side * 3.0, -18), 4, 0.85)
		path(point(side * 3.2, 4.4), point(side * 3.2, 15.3), 0.52)
		for z in [5.2, 8.0, 10.8]:
			bed("MapleFlowerbed", point(side * 4.6, z), Vector2(1.35, 0.84), Color("#c98775"), 0.17)
		wall("GardenBoundary", point(side * 5.55, 4.5), point(side * 5.55, 13.0), 0.24)
		zone(side * 3.5 if side > 0 else -5.3, 4.4, 5.3 if side > 0 else -3.5, 13.0, Color("#b3c595"), 1)
	trees(point(6.6, -3.0), point(15.7, -3.0), 5, 0.80)
	# Two front gardens and a short row of rear houses occupy the previous
	# blank grass while the wide two-way approaches remain entirely open.
	building("MapleCornerStore", point(7.55, -4.65), Vector2(2.85, 2.15), 1.14, 0, BRICK, SAGE, "shop", 1.0)
	building("MapleGardenCottage", point(-7.0, 7.4), Vector2(2.4, 2.1), 1.0, PI / 2, WALL, SAGE, "house", 0.7)
	building("MapleRearHouse", point(-9.75, 10.15), Vector2(2.6, 2.2), 1.0, PI, WALL, TERRA, "house", 0.75)
	garden_yard("MapleSharedGarden", point(-7.1, 10.1), Vector2(2.4, 2.7), 0, 1)
	building("MapleNorthHomes", point(6.25, -12.0), Vector2(3.5, 2.4), 1.38, 0, WALL, TERRA, "terrace", 0.9)
	building("MapleSideRow", point(-9.0, 3.75), Vector2(3.55, 2.4), 0.95, PI, WALL, SAGE, "terrace", 0.9)
	garden_yard("MapleBackGarden", point(-7.75, 13.5), Vector2(3.6, 2.5), 0)

func station() -> void:
	zone(-24, -24, 3.0, -1.8, Color("#c7c1b0"))
	zone(6.3, -24, 24, -1.8, LAWN)
	zone(-24, 1.8, -6.4, 24, LAWN)
	zone(-2.8, 1.8, 3.2, 24, Color("#b4c99f"))
	zone(6.3, 1.8, 24, 24, LAWN)
	path(point(-21, -2.3), point(3.0, -2.3), 0.95, WALK)
	path(point(-21, 2.4), point(-6.4, 2.4), 0.65, WALK)
	building("StationHall", point(-4.6, -5.1), Vector2(5.3, 2.3), 1.4, 0, WALL, TEAL, "hall", 1.4)
	building("TicketOffice", point(-10.4, -4.9), Vector2(3.0, 2.3), 0.85, 0, BRICK, TERRA, "shop", 1.25)
	bed("StationGarden", point(0.0, -3.1), Vector2(3.0, 1.25), SAGE)
	parking("StationParking", point(-13.4, -9.8), Vector2(6, 3.5), 0)
	building("StationCafe", point(9.1, -4.6), Vector2(3.1, 2.0), 0.95, 0, WALL, OCHRE, "shop")
	for x in [-8.1, -1.0, 9.0]:
		trees(point(x, 4.2), point(x, 15.4), 5, 0.90)
	basin("ForecourtPool", point(0.0, 4.6), Vector2(2.5, 2.0))
	path(point(-2.5, 2.6), point(2.8, 2.6), 0.68, WALK)
	path(point(2.5, 2.6), point(2.5, 13.5), 0.55, WALK)
	zone(-2.65, 3.3, 2.5, 8.1, Color("#c7c4ac"), 1)
	for x in [-1.9, 1.9]:
		bed("ForecourtPlanter", point(x, 6.5), Vector2(0.8, 1.2), SAGE)
	building("StationHotel", point(9.4, -8.7), Vector2(3.9, 2.5), 1.45, 0, WALL, TERRA, "hall", 1.6)
	trees(point(7.3, -11.5), point(7.3, -20), 4, 0.9)
	trees(point(-8.1, -8.5), point(2.4, -8.5), 5, 0.82)
	building("StationHotelWing", point(12.2, -12.8), Vector2(5.8, 2.8), 2.0, 0, WALL, TERRA, "office", 1.3)
	building("StationSouthTerrace", point(-11.7, 12.9), Vector2(5.4, 2.75), 1.28, PI, BRICK, TEAL, "terrace", 1.4)
	parking("StationOverflow", point(-12.8, 9.25), Vector2(4.5, 2.4), 0)
	building("StationNorthAnnex", point(-0.25, -11.75), Vector2(3.5, 1.95), 1.35, 0, WALL, TEAL, "hall", 1.1)
	building("StationCornerHotel", point(7.25, 4.75), Vector2(3.6, 2.4), 1.45, PI / 2, BRICK, TERRA, "terrace", 0.9)
	building("StationSouthArcade", point(-8.5, 16.75), Vector2(3.5, 1.95), 0.95, PI, WALL, TEAL, "shop", 1.0)
	building("StationWestAnnex", point(-14.25, 6.25), Vector2(3.6, 2.4), 0.95, PI, WALL, SAGE, "office", 0.8)
