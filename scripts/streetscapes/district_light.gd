extends RefCounted
## One small world-space mask, built alongside the static scenery. Red stores
## near-ground mass, green and blue store warm and cool light sources.
## Alpha is the height of the solid skyline, normalized to HEIGHT.
const SIZE := 256
const HEIGHT := 8.0
const SPAN := 48.0
const SCALE := SIZE / SPAN
const Surface := TownConditions.Surface

var pixels := PackedByteArray()

func _init() -> void:
	pixels.resize(SIZE * SIZE * 4)

func stamp(bounds: AABB, pose: Transform3D, kind: int, tint: Color) -> void:
	var world := pose * bounds
	var skyline := 0
	var channel := 0
	var intensity := 0.0
	var spread := 0.0
	match kind:
		Surface.LAMP, Surface.BEACON:
			channel = 1
			intensity = 1.0
			spread = 0.36
		Surface.DISPLAY:
			channel = 2 if tint.b > tint.g or tint.b > tint.r else 1
			intensity = 1.0
			spread = 0.54
		Surface.WINDOW:
			if world.position.y > 2.4: return
			channel = 1
			intensity = 0.45
			spread = 0.15
		Surface.SCENERY, Surface.FOLIAGE, Surface.TERRACOTTA, Surface.UPLIT:
			if world.size.y < 0.20 or world.end.y < 0.32: return
			if maxf(world.size.x,world.size.z) > 9.0: return
			skyline = roundi(clampf(world.end.y / HEIGHT,0,1)*255)
			if world.position.y > 1.15: channel = -1
			intensity = minf(1.0, world.size.y*0.62) * (0.6 if world.position.y > 0.5 else 1.0)
		_: return
	var half := Vector2(world.size.x,world.size.z)*0.5 + Vector2.ONE * spread
	var center := Vector2(world.get_center().x,world.get_center().z)
	var first := ((center-half)*SCALE + Vector2.ONE*SIZE*0.5).floor().max(Vector2.ZERO)
	var end := ((center+half)*SCALE + Vector2.ONE*SIZE*0.5).ceil().min(Vector2.ONE*SIZE)
	var amount := roundi(intensity*255)
	# Keep rotated buildings in their lots. Small details need just one stamp.
	var rotated := skyline > 0 and half.length_squared() > 0.8 and absf(pose.basis.x.z*pose.basis.x.x) > 0.02
	var inverse := pose.affine_inverse() if rotated else Transform3D.IDENTITY
	for y in range(int(first.y),int(end.y)):
		for x in range(int(first.x),int(end.x)):
			if rotated:
				var local := inverse * Vector3((x+0.5-SIZE*0.5)/SCALE,world.get_center().y,(y+0.5-SIZE*0.5)/SCALE)
				if not bounds.has_point(local): continue
			var i := (y * SIZE + x) * 4
			if skyline > 0: pixels[i+3] = maxi(pixels[i+3],skyline)
			if channel >= 0: pixels[i+channel] = maxi(pixels[i+channel],amount)

func texture() -> ImageTexture:
	var mask := Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_RGBA8,pixels)
	mask.generate_mipmaps()
	return ImageTexture.create_from_image(mask)
