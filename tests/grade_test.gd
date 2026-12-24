extends "res://tests/endurance_test.gd"
## Two long vehicles approaching the elevated Cape Town rotary.
func _initialize() -> void:
	var model := Traffic.new(10300, 24, 2, true)
	model.lanes[0].clear()
	var leading := model._add_vehicle(0, 2, model.roads[0].turn_start)
	var following := model._add_vehicle(0, 2, leading.rear - 0.625)
	var failures := 0
	if curved_overlap(model, leading, following):
		push_error("Separated uphill vans must retain their vertical clearance")
		failures += 1
	following.front = leading.rear + 0.50
	if not curved_overlap(model, leading, following):
		push_error("An actual uphill overlap must still be detected")
		failures += 1
	print("Grade separation: 2 checks, %d failures" % failures)
	quit(int(failures > 0))
