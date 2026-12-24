extends RefCounted
## Presentation only. The same car ID keeps its silhouette and livery through
## transfers, braking, night lighting and departure. No simulation RNG here.
const TRIM := Color(0,1,0)
const INK := Color("#263744")
const GLASS := Color("#315268")
# One-space silhouette, body, trim, two-space silhouette, body, trim.
const FLEETS := {
	"Barcelona": ["cab","202a32","ffc51b","bus","e74239","f9eddf"],
	"Rio de Janeiro": ["cab","ffd42a","2456a8","bus","fff6db","20aa86"],
	"Tokyo": ["cab","26344a","f4f6e7","bus","83ba53","f9e9ac"],
	"Cape Town": ["wagon","f3edda","4d95ad","shuttle","fff6d9","eda226"],
	"Chicago": ["cab","f59b32","fff4c4","bus","e2e8dc","318fcc"],
	"Melbourne": ["cab","f8c51a","384659","bus","ef823d","fff2d2"],
	"Dunedin": ["wagon","4698a3","ecebd7","bus","eeb12f","216e7c"],
	"Buenos Aires": ["cab","272932","ffcb28","bus","429c86","fff6d8"],
	"Lisbon": ["cab","232f39","45c4ac","bus","ffd34b","333d4a"],
	"Marrakesh": ["cab","e1bd81","a36641","shuttle","f8efda","b94931"],
	"San Francisco": ["cab","ffc941","33495b","bus","b3c4cb","d03127"],
	"Paris": ["cab","384354","f5e9d8","bus","e6eddf","3fc2a5"],
	"Seattle": ["wagon","4b8c7d","e0eee7","bus","386ea2","e8bb41"],
	"Rotterdam": ["wagon","e8e5db","3689a9","bus","bfcbd6","386cab"],
	"Dubai": ["cab","fbe3bd","d83b32","bus","e53f32","f8ebd9"],
	"Mumbai": ["cab","1d2a37","ffc528","double","cd352f","f5c047"],
	"Atlantic Road": ["wagon","bf4142","fff8dd","camper","f5f1df","318da0"],
	"Auckland": ["wagon","3f7b99","e2e0c7","bus","2d649c","56c4be"],
	"La Paz": ["cab","f4e9d1","34956a","shuttle","f3ead6","4583bc"],
	"Chongqing": ["cab","ffbf16","fff7d4","bus","e33b32","f5eaca"],
	"Brusio": ["wagon","c53935","d8e2e2","bus","ffbf2b","d43928"],
	"Sani Pass": ["trail","b4aa76","3c5045","safari","ac9e68","e5dab4"],
	"Nikkō": ["wagon","f7ebd3","ce503a","bus","e9d5af","b13436"],
	"Monte Carlo": ["sport","f2392a","ffffff","shuttle","f4ebdb","c63d34"],
	"Toronto": ["cab","f7802c","409874","bus","d93735","fff4dd"],
	"Dakar": ["cab","ffd038","262c37","shuttle","358bc4","ffbe39"],
	"Bogotá": ["cab","ffd22e","443f40","bus","de3436","ffca44"],
	"Hong Kong": ["cab","dc3134","e6ebeb","double","ffcd4b","bc382d"],
	"Addis Ababa": ["cab","2980c5","f9eee0","shuttle","387ec0","f5f6ee"],
	"Mae Klong": ["wagon","22a474","f5c72e","shuttle","bf433e","f5ba3c"],
	"Port Campbell": ["wagon","2f989f","ecdfb3","camper","fff8e4","ee9243"],
	"Nazca": ["trail","edcf9a","aa5538","shuttle","f8f1dd","cf563d"],
	"Banff": ["trail","28736a","ffd574","camper","fff0d8","357c69"],
	"Kruger": ["trail","a59560","443f31","safari","627b4d","d7be82"],
	"Milford Road": ["trail","327485","c3d6bd","camper","f6fae9","80af51"],
	"Guanajuato": ["cab","509870","fff4d8","shuttle","b83832","f6c448"],
	"New York": ["cab","ffb912","272e37","bus","2c6fa0","ffcb41"],
	"Adelaide": ["wagon","cf5138","ffd454","bus","f7e5c9","dd4438"],
	"Cairo": ["cab","fff6e4","272b30","shuttle","eef0d9","68a2b8"],
	"Lagos": ["cab","ffc825","282b35","shuttle","ffbf14","222630"],
	"Singapore": ["cab","3b8cd9","f7cd45","double","96c83b","31455e"],
	"São Paulo": ["cab","f1ede4","3e9b91","bus","cbd8dc","d34534"],
	"Harderwijk": ["wagon","e49541","30465b","camper","e1e9df","479898"],
	"London": ["cab","222934","474751","double","e13932","f6ead0"],
	"Gibraltar": ["wagon","f9ece0","b5443d","bus","dc4743","ffe7cb"],
	"Springfield": ["sport","23a7b1","fbf2cf","camper","f1d3a1","ae493b"],
	"Kuala Lumpur": ["cab","d74443","fff5dd","bus","3877ae","e34334"],
	"Swindon": ["wagon","386752","e4d7b9","double","358baf","ebc554"],
	"Rome": ["cab", "c46f42", "fcf4df", "bus", "e3bf82", "c46f42"],
	"Agra": ["wagon", "d47441", "fcf4df", "bus", "fff1ce", "d47441"],
	"Petra": ["trail", "b66040", "fcf4df", "camper", "e9ae79", "b66040"],
	"Chichén Itzá": ["trail", "dbad63", "fcf4df", "camper", "428a84", "dbad63"],
	"Machu Picchu": ["trail", "8b9852", "fcf4df", "camper", "b5a57c", "8b9852"],
	"Beijing": ["wagon", "b94428", "fcf4df", "bus", "e4b23b", "b94428"],
	"Sydney": ["wagon", "e7864c", "fcf4df", "shuttle", "4889a4", "e7864c"],
	"Istanbul": ["cab", "ab6141", "fcf4df", "bus", "43a296", "ab6141"],
	"Amsterdam": ["cab", "b75038", "fcf4df", "bus", "527985", "b75038"],
	"Venice": ["cab", "ce794e", "fcf4df", "bus", "56aaa5", "ce794e"],
	"Panama City": ["wagon", "e38b3b", "fcf4df", "bus", "408494", "e38b3b"],
	"Vancouver": ["cab", "459aa8", "fcf4df", "double", "c85a42", "459aa8"],
	"Shanghai": ["cab", "ce4962", "fcf4df", "bus", "51a4b2", "ce4962"],
	"Seoul": ["cab", "337d73", "fcf4df", "bus", "b74b34", "337d73"],
	"Kyoto": ["cab", "b13926", "fcf4df", "bus", "d79167", "b13926"],
	"Bangkok": ["cab", "edb13d", "fcf4df", "bus", "3e9175", "edb13d"],
	"Siem Reap": ["trail", "887954", "fcf4df", "camper", "dcb869", "887954"],
	"Hạ Long": ["wagon", "3e916e", "fcf4df", "shuttle", "ce6f32", "3e916e"],
	"Athens": ["cab", "e6c898", "fcf4df", "bus", "4c91bd", "e6c898"],
	"Berlin": ["cab", "bc9660", "fcf4df", "double", "7998a6", "bc9660"],
	"Prague": ["cab", "bd5736", "fcf4df", "bus", "499684", "bd5736"],
	"Vienna": ["cab", "e3ae61", "fcf4df", "bus", "599286", "e3ae61"],
	"Budapest": ["cab", "b54931", "fcf4df", "bus", "e8c281", "b54931"],
	"Copenhagen": ["cab", "d75234", "fcf4df", "bus", "e6ae3e", "d75234"],
	"Los Angeles": ["sport", "eda142", "fcf4df", "bus", "4e9fba", "eda142"],
	"Las Vegas": ["sport", "e74a90", "fcf4df", "bus", "4a98c7", "e74a90"],
	"Washington DC": ["wagon", "6685ae", "fcf4df", "double", "f4ecd5", "6685ae"],
	"Mexico City": ["cab", "d0943e", "fcf4df", "bus", "6d9c74", "d0943e"],
	"Havana": ["sport", "ed8a75", "fcf4df", "shuttle", "40aaa2", "ed8a75"],
	"New Orleans": ["cab", "66458c", "fcf4df", "bus", "e2a746", "66458c"],
	"Nairobi": ["cab", "bb6e3c", "fcf4df", "bus", "419785", "bb6e3c"],
	"Victoria Falls": ["trail", "ecba53", "fcf4df", "camper", "4aa8b4", "ecba53"],
	"Zanzibar": ["wagon", "d78449", "fcf4df", "shuttle", "4caaa1", "d78449"],
	"Tunis": ["wagon", "316bb7", "fcf4df", "shuttle", "f3efe0", "316bb7"],
	"Luxor": ["trail", "c9904e", "fcf4df", "camper", "f1cc86", "c9904e"],
	"Accra": ["cab", "d14c36", "fcf4df", "bus", "f1b54a", "d14c36"],
	"Reykjavík": ["wagon", "5192af", "fcf4df", "shuttle", "e88553", "5192af"],
	"Grand Canyon": ["trail", "c15533", "fcf4df", "camper", "e89e61", "c15533"],
	"Kathmandu": ["cab", "b5432e", "fcf4df", "bus", "edac40", "b5432e"],
	"Mount Fuji": ["trail", "ea8892", "fcf4df", "camper", "5579ad", "ea8892"],
	"Cappadocia": ["trail", "e6753a", "fcf4df", "camper", "e4b673", "e6753a"],
	"Queenstown": ["trail", "437f86", "fcf4df", "camper", "bbc3bb", "437f86"],
	"Santiago": ["cab", "59abb6", "fcf4df", "bus", "b17958", "59abb6"],
	"Cartagena": ["cab", "e8ab37", "fcf4df", "bus", "e46f55", "e8ab37"],
	"Iguazú": ["trail", "4b944a", "fcf4df", "camper", "49acaf", "4b944a"],
	"Rapa Nui": ["wagon", "937258", "fcf4df", "bus", "4e93ac", "937258"],
	"Lima": ["wagon", "c99160", "fcf4df", "shuttle", "efbc83", "c99160"],
	"Tahiti": ["wagon", "31a7a2", "fcf4df", "shuttle", "f58854", "31a7a2"],
	"Moscow": ["cab", "b74034", "fcf4df", "bus", "4c9669", "b74034"],
	"Abu Dhabi": ["sport", "d4a346", "fcf4df", "bus", "eae8d5", "d4a346"],
	"Bali": ["trail", "b14b32", "fcf4df", "camper", "f0ac38", "b14b32"],
	"Niagara Falls": ["wagon", "348dac", "fcf4df", "bus", "e14644", "348dac"],
}

static func vehicle(city: String, units: int, id: int, local_service := false) -> Array:
	var fleet: Array = FLEETS[city]
	if units==1 and id%3!=1 and not local_service:
		return []
	return fleet.slice(0,3) if units==1 else fleet.slice(3,6)

static func build(town: Town, rig: Node3D, style: String, length: float) -> void:
	var paint := Town.BODY_SLOT
	var long := length>1
	var h := 0.73 if long else 0.62
	if style=="sport": h=0.51
	if style=="double": h=0.99
	var depth := length*0.94 if long else length*(0.62 if style in ["cab","sport"] else 0.84)
	var z := 0.0 if long else 0.038
	# Window ribbon, door posts and roof, with a recessed upper deck.
	var layers := 2 if style=="double" else 1
	var tier := (h-0.39)/layers
	for i in range(layers):
		var y := 0.39+i*tier
		town.box(rig,Vector3(0,y+tier*0.5,z),Vector3(0.57,tier,depth),GLASS)
		for j in range(4 if long else 2):
			var post := z + depth*((j+0.5)/(4.0 if long else 2.0)-0.5)
			town.box(rig,Vector3(0,y+tier*0.5,post),Vector3(0.59,tier,0.044),paint)
		town.box(rig,Vector3(0,y+tier,z),Vector3(0.61,0.055,depth),paint)
	var roof := TRIM if style in ["cab","safari","shuttle"] else paint
	town.box(rig,Vector3(0,h+0.015,z),Vector3(0.61,0.06,depth),roof)
	for side in [-1,1]:
		town.box(rig,Vector3(0.333*side,0.33,0),Vector3(0.008,0.085,length*0.92),TRIM)
	match style:
		"cab":
			town.box(rig,Vector3(0,h+0.095,0.04),Vector3(0.29,0.105,0.13),Color("#ffec99"))
		"wagon","trail","camper":
			for x in [-0.21,0.21]:
				town.box(rig,Vector3(x,h+0.065,z),Vector3(0.06,0.045,depth*0.88),INK)
			town.box(rig,Vector3(0,h+0.11,z),Vector3(0.48,0.095,depth*0.62),TRIM)
			if style=="camper":
				town.box(rig,Vector3(0,0.66,-0.6),Vector3(0.64,0.25,0.38),paint)
		"sport":
			for x in [-0.09,0.09]:
				town.box(rig,Vector3(x,h+0.049,z),Vector3(0.052,0.01,depth),TRIM)
			town.box(rig,Vector3(0,0.50,0.29),Vector3(0.63,0.05,0.08),INK)
		"safari":
			for j in range(3):
				town.box(rig,Vector3(0,h+0.052,(j-1)*0.49),Vector3(0.48,0.025,0.32),INK)
		"bus","double":
			town.box(rig,Vector3(0,h+0.065,0.31),Vector3(0.42,0.07,0.66),TRIM)
			town.box(rig,Vector3(0,h-0.09,-depth*0.501),Vector3(0.36,0.096,0.025),Color("#ffdb72"))
