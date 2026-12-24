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
}

static func vehicle(city: String, units: int, id: int) -> Array:
	var fleet: Array = FLEETS[city]
	if units==1 and id%3!=1:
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
