extends Streetscape
## Compact sites inside the bends are reserved before frontage fills the edges.
func build() -> void:
	frontage(town.pavement_color, 0.41)
	match board.level:
		8:
			zone(-10,-11,11,11,Color("#d5b689"),1)
			for side in [-1,1]:
				stalls("FruitHall",point(3.0,side*3.0),PI if side>0 else 0,Color("#c8493b") if side>0 else Color("#209788"))
				stalls("FlowerHall",point(-3.6,side*2.1),PI if side>0 else 0,Color("#e8a435"))
				stalls("ProduceRow",point(-5.55,side*2.1),PI if side>0 else 0,Color("#53a379"))
				stalls("Bakers",point(5,side*3.0),PI if side>0 else 0,Color("#e8882e"))
				path(point(-7,side*3.4),point(-1.4,side*3.4),0.68)
			extend_frontage("shops",40)
		9:
			# Twin reflecting ponds flank the lower carriageway.
			for side in [-1,1]:
				basin("Mirror", point(side*7,0),Vector2(3.7,5.8))
				trees(point(side*9.8,-4.4),point(side*9.8,4.4),6,0.93)
				for row in range(3):
					for col in range(2):
						var lot := point(side*(7.8+col*3.6),-side*(10.8+row*3.6))
						building("Offices",lot,Vector2(2.88,2.84),1.54+row*0.54,0,Color("#83bcc3"),Color("#4b6a82"),"hall")
				terraces("SkyGarden",point(side*6.3,8.9),Vector2(4.4,3.0),PI,0.42)
				paved_court("ReflectingCourt",point(side*6.3,12.1),Vector2(4.25,2.46),PI,Color("#d7c4a9"),Color("#b6a593"))
				basin("UpperPool",point(side*6.3,15.1),Vector2(4.2,2.5))
			extend_frontage("city",42)
		10:
			for row in range(4):
				var z := 2.2 + row*1.55
				path(point(1.35,z),point(9,z),0.45,Color("#d7bb72"))
				for col in range(5):
					var x := 2.1+col*1.48
					tree(point(x,z-0.43),0.84)
			for side in [-1,1]:
				var house := point(side*5,-side*6)
				building("PackingBarn",house,Vector2(4.2,3.15),1.61,0,Color("#c24e36"),Color("#734435"),"shed")
				stalls("FarmStand",house+Vector3.BACK*2.63,0,Color("#ffa338"))
				garden_yard("KitchenGarden",house+Vector3.RIGHT*4.42,Vector2(3.8,4.7),0)
				terraces("RaisedBeds",house-Vector3.BACK*3.78,Vector2(4.4,2.8),0,0.22)
			extend_frontage("farm",29)
		11:
			basin("LilyPond",point(2.45,0),Vector2(1.9,3.4))
			for side in [-1,1]:
				terraces("CanalGarden",point(3.4,side*6.0),Vector2(3.3,2.1),0,0.45)
				trees(point(5.9,side*2.8),point(8,side*2.8),3,0.78,true)
			for side in [-1,1]:
				suburban_house("LakeHouse",point(10.2,side*9.4),0,Color("#edd4aa"),Color("#cb5b40"),1.31,1)
				basin("MillPond",point(13.2,side*5.8),Vector2(4.24,3.8))
			extend_frontage("homes",35)
	_outskirts()
	# Vary the canopy with the slope of each grove. Keep the regular
	# spacing for cultivated trees inside the orchard only.
	for x in range(-28,29,3):
		for z in range(-29,30,3):
			var at := point(x+1.12*sin(z*1.81+x),z+0.95*cos(x*5.7-z))
			if town._visible_scenery(at):
				var scale_value := 0.78+0.19*sin(x+z*1.42)
				tree(at,scale_value,board.level==11)
				if board.level==11 and cos(x-z)>0:
					tree(at+Vector3(0.76,0,0.71),0.60,true)

func _outskirts() -> void:
	# Continue the street grids well beyond the two portrait corners.
	for side in [-1,1]:
		if board.level==11:
			_lake(point(side*16.45,-side*18.1))
		for row in 5:
			for col in 5:
				var x: float = side*(7.5+col*4.4)
				var z: float = -side*(8.2+row*4.9)
				var at := point(x,z)
				if not town._visible_scenery(at): continue
				var variant := posmod(5*row+col,4)
				match board.level:
					8:
						if (row+col)%3==0:
							garden_yard("MarketSquare",at,Vector2(3.72,3.76),0,1)
						else:
							var walls: Color = [Color("#e8ac58"),Color("#d97350"),Color("#78b8b0"),Color("#f4c48a")][variant]
							building("MarketQuarter",at,Vector2(3.29,3.37),1.64+variant*0.3,0,walls,Color("#af5343"),"shop")
					9:
						if col==2:
							basin("CampusCanal",at,Vector2(3.12,4.72))
						elif variant==1:
							garden_yard("CampusCourt",at,Vector2(4,4.55),0,1)
						else:
							building("CampusTower",at,Vector2(3.59,3.71),2.04+0.88*variant,0,Color("#8ebaba") if variant==0 else Color("#d4bf9a"),Color("#476a87"),"hall")
					10:
						if variant==2:
							building("FruitStore",at,Vector2(3.03,2.24),1.26,0,Color("#cb5942"),Color("#764342"),"shed")
						else:
							_grove(at,variant)
					11:
						if variant==0 or variant==3:
							suburban_house("Pines",at,0,Color("#f3ce95"),Color("#b44c39") if variant==0 else Color("#455268"),1.39,variant)

func _grove(at: Vector3, variant: int) -> void:
	var plot := site("Orchard",at,Vector2(3.98,4.54),1.35)
	if not plot: return
	town.box(plot,Vector3(0,0.02,0),Vector3(3.98,0.04,4.54),Color("#b4b660"))
	for x in [-1.25,0.0,1.25]:
		town.box(plot,Vector3(x,0.05,0),Vector3(0.78,0.065,4.28),Color("#a38b54"))
		for z in [-1.44,0.0,1.44]:
			var crown := Vector3(x,0.83,z)
			town.box(plot,crown-Vector3.UP*0.44,Vector3(0.13,0.72,0.13),SOIL)
			town._ellipsoid(plot,crown,Vector3(1.09,0.98,1.04),Color("#64a24b") if variant==1 else Color("#438558"))
			town.box(plot,crown+Vector3(0,0.4,0.22),Vector3(0.21,0.2,0.21),Color("#ffc038") if variant==1 else Color("#ef5732"))

func _lake(at: Vector3) -> void:
	var shore := site("PineLake",at,Vector2(11.4,13.9),1.2)
	if not shore: return
	var rim := PackedVector2Array()
	for i in 24:
		var a := i*TAU/24
		var reach := 1.0+0.09*sin(a*3)+0.06*cos(a*5)
		rim.append(Vector2(cos(a)*4.32,sin(a)*5.74)*reach)
	for layer in 2:
		var patch := town._flat_patch(rim,0.045+0.014*layer,WATER if layer else Color("#dac493"))
		patch.reparent(shore,false)
		if layer==0: patch.scale=Vector3(1.07,1,1.06)
		else: patch.set_meta("weather_surface",TownConditions.Surface.WATER)
	for edge in [2,5,8,13,18,20]:
		var bank := Vector3(rim[edge].x,0.15,rim[edge].y)
		town._ellipsoid(shore,bank,Vector3(0.94,0.42,0.54),Color("#a59d80"))
		for j in 3:
			town.box(shore,bank+Vector3(j*0.13,0.13,0.19),Vector3(0.08,0.38+0.17*j,0.07),HEDGE)
	for i in 9:
		town.box(shore,Vector3(5.42-i*0.33,0.14,0),Vector3(0.30,0.14,1.14),Color("#c88c59"))
	for edge in [-1,1]:
		town.box(shore,Vector3(2.8,0.24,0.48*edge),Vector3(0.14,0.45,0.14),SOIL)
	town.box(shore,Vector3(3.14,0.17,0.96),Vector3(1.86,0.23,0.60),Color("#e54c33"))
	town.box(shore,Vector3(3.14,0.28,0.96),Vector3(1.55,0.09,0.43),WALK)
