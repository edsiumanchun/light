extends Node2D

const CHARGE_SECONDS := 0.42
const BURST_SECONDS := 1.55
const BEAM_END := 1.25
const GUST_END := 1.90
const ERUPTION_END := 3.15
const CINEMATIC_DURATION := ERUPTION_END + 0.65
const CINEMATIC_IMPACT := GUST_END
const GROUND_FLASH_END := 0.48
const RING_CLOSED := 1.34
const RING_RELEASE := 1.78
const TARGET_CENTER := Vector2(0.0, -61.0)
const WIND_COLOR := Color("#76f1ff")
const GOLD_COLOR := Color("#ffda88")

var elapsed := 0.0
var holy_light := false
var cinematic := false
var caster_feet := Vector2.ZERO
var streaks: Array[Vector4] = []
var light: PointLight2D
var ground_debris: Node2D

func _ready() -> void:
	z_index = 12
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = additive
	if holy_light and cinematic:
		ground_debris = Node2D.new()
		ground_debris.position = caster_feet
		ground_debris.draw.connect(_draw_ground_debris)
		add_child(ground_debris)

	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE, Color(1.0, 0.9, 0.7, 0.0)])
	var glow := GradientTexture2D.new()
	glow.width = 256
	glow.height = 256
	glow.gradient = gradient
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	light = PointLight2D.new()
	light.texture = glow
	light.texture_scale = 1.8
	light.color = Color("#ffe3ad")
	light.energy = 0.0
	add_child(light)

	var random := RandomNumberGenerator.new()
	random.randomize()
	for index in range(128):
		streaks.append(Vector4(
			random.randf_range(-1.35, 1.35), random.randf_range(160.0, 580.0),
			random.randf_range(0.0, 0.32), random.randf_range(0.8, 3.3)
		))

func play(time_scale := 1.0) -> Tween:
	var tween := create_tween()
	var duration := (CINEMATIC_DURATION if cinematic else ERUPTION_END) if holy_light else CHARGE_SECONDS + BURST_SECONDS
	tween.tween_method(_set_elapsed, 0.0, duration, duration * time_scale)
	tween.tween_callback(queue_free)
	return tween

func _set_elapsed(value: float) -> void:
	elapsed = value
	var burst := elapsed - CHARGE_SECONDS
	light.energy = pow(elapsed / CHARGE_SECONDS, 2.0) * 0.85 if burst < 0.0 else 1.5 * exp(-burst * 4.5)
	if holy_light:
		if cinematic and elapsed < CINEMATIC_IMPACT:
			light.position = caster_feet if elapsed < GROUND_FLASH_END else TARGET_CENTER
			light.energy = 0.6 if elapsed < GROUND_FLASH_END else 0.23
		elif cinematic:
			light.position = Vector2.ZERO
			light.energy = 2.1 * exp(-(elapsed - CINEMATIC_IMPACT) * 3.2)
		elif elapsed < BEAM_END:
			light.energy = 1.4 * (1.0 - elapsed / BEAM_END)
		else:
			light.energy = 0.0 if elapsed < GUST_END else 2.1 * exp(-(elapsed - GUST_END) * 3.2)
	queue_redraw()
	if ground_debris != null:
		ground_debris.queue_redraw()

func _draw() -> void:
	if holy_light:
		_draw_holy_light()
		return
	var burst := elapsed - CHARGE_SECONDS
	var charge := clampf(elapsed / CHARGE_SECONDS, 0.0, 1.0)
	var pulse := charge if burst < 0.0 else exp(-burst * 4.3)
	# Soft falloff around a tight white-gold center, even on unlit sprites.
	for layer in range(8, 0, -1):
		draw_circle(Vector2.ZERO, layer * (5.0 + pulse * 6.0), _tint(GOLD_COLOR, pulse * 0.07), true, -1.0, true)
	draw_circle(Vector2.ZERO, 3.0 + pulse * 11.0, _tint(Color.WHITE, pulse), true, -1.0, true)
	if burst < 0.0:
		draw_arc(Vector2.ZERO, lerpf(82.0, 21.0, charge), 0.0, TAU, 48, _tint(GOLD_COLOR, charge * 0.75), 3.0, true)
		for index in range(4):
			var angle := index * TAU / 4.0 + elapsed * 11.0
			var radius := lerpf(46.0, 13.0, charge)
			draw_arc(Vector2.ZERO, radius, angle, angle + 0.85, 12, _tint(WIND_COLOR, charge * 0.7), 2.0, true)
		return

	if burst < 0.46:
		var impact := burst / 0.46
		var reach := lerpf(75.0, 490.0, ease(minf(impact * 3.0, 1.0), 0.6))
		var flare := (1.0 - impact) * (1.0 - impact)
		for layer in range(3, 0, -1):
			var width := layer * 18.0 * flare
			draw_colored_polygon(PackedVector2Array([
				Vector2(-18.0, 0.0), Vector2(reach * 0.24, -width),
				Vector2(reach, 0.0), Vector2(reach * 0.24, width),
			]), _tint(Color.WHITE if layer == 1 else GOLD_COLOR, flare * 0.64))

	for index in range(5):
		var wave := (burst - index * 0.09) / 0.70
		if wave < 0.0 or wave >= 1.0:
			continue
		var radius := 12.0 + 165.0 * ease(wave, 0.6)
		draw_set_transform(Vector2(radius * 0.87, 0.0), 0.0, Vector2(0.30, 1.0))
		draw_arc(Vector2.ZERO, radius, -2.0, 2.0, 36, _tint(WIND_COLOR, (1.0 - wave) * 0.75), 3.0, true)
		draw_set_transform(Vector2.ZERO)

	for index in range(8):
		var travel := clampf(burst / 0.98, 0.0, 1.0)
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for step in range(22):
			var trail := 1.0 - step / 21.0
			var distance := maxf(0.0, ease(travel, 0.65) - trail * 0.44) * (170.0 + index * 16.0)
			var phase := index * TAU / 8.0 + distance * 0.032 - burst * 7.0
			var y := sin(phase) * minf(distance * 0.55, 43.0)
			points.append(Vector2(distance, y))
			colors.append(_tint(WIND_COLOR, sin(trail * PI) * (1.0 - travel) * 0.72))
		draw_polyline_colors(points, colors, 2.5, true)

	for index in range(streaks.size()):
		var streak := streaks[index]
		var age := burst - streak.z
		if age < 0.0 or age >= 0.90:
			continue
		var direction := Vector2.from_angle(streak.x)
		var distance := streak.y * (1.0 - exp(-age * 2.8)) * 0.8
		var head := direction * distance
		head.y += sin(distance * 0.07 + index) * minf(distance * 0.2, 9.0)
		var opacity := (1.0 - age / 0.90) * minf(age * 25.0, 1.0)
		var color := GOLD_COLOR if index % 4 == 0 else WIND_COLOR
		draw_line(head - direction * (6.0 + streak.w * 7.0), head, _tint(color, opacity), streak.w, true)
		draw_circle(head, streak.w * 0.75, _tint(Color.WHITE, opacity), true, -1.0, true)

func _draw_holy_light() -> void:
	if cinematic and elapsed < CINEMATIC_IMPACT:
		_draw_cinematic_charge()
		return
	if elapsed < BEAM_END:
		var remaining := 1.0 - elapsed / BEAM_END
		_draw_light_column((108.0 if cinematic else 88.0) * smoothstep(0.0, 1.0, remaining), 690.0, remaining)
		return
	if elapsed < GUST_END:
		for index in range(42):
			var streak := streaks[index]
			var age := (elapsed - BEAM_END - streak.z * 0.8) / 0.39
			if age < 0.0 or age >= 1.0:
				continue
			var head := Vector2(lerpf(-230.0, 420.0, age), -32.0 - float(index % 13) * 17.0)
			head.y -= sin(age * PI) * (18.0 + streak.w * 9.0)
			draw_line(head - Vector2(22.0 + streak.w * 18.0, 9.0), head,
				_tint(WIND_COLOR, sin(age * PI) * 0.60), streak.w, true)
		return
	var progress := (elapsed - GUST_END) / (ERUPTION_END - GUST_END)
	var fade := 1.0 - smoothstep(0.28, 1.0, progress)
	_draw_light_column((126.0 if cinematic else 76.0) * fade, 690.0 * minf(progress * 5.0, 1.0), fade)
	if cinematic:
		_draw_lotus_release()
	for index in range(streaks.size()):
		var streak := streaks[index]
		var age := elapsed - GUST_END - streak.z
		if age < 0.0 or age >= 0.85:
			continue
		var head := Vector2(streak.x * (10.0 + age * 90.0), -age * streak.y * 1.5)
		draw_line(head + Vector2(0.0, 8.0 + streak.w * 12.0), head,
			_tint(GOLD_COLOR, sin(age / 0.85 * PI) * fade), streak.w, true)

func _draw_cinematic_charge() -> void:
	if elapsed < GROUND_FLASH_END:
		_draw_ground_flash()
		return
	if elapsed >= RING_CLOSED and elapsed < RING_RELEASE:
		draw_circle(TARGET_CENTER, 10.0, _tint(WIND_COLOR, 0.33), true, -1.0, true)
		draw_circle(TARGET_CENTER, 3.5, Color.WHITE, true, -1.0, true)
		return
	var expanding := elapsed >= RING_RELEASE
	var progress := inverse_lerp(RING_RELEASE, CINEMATIC_IMPACT, elapsed) if expanding else inverse_lerp(GROUND_FLASH_END, RING_CLOSED, elapsed)
	var radius := lerpf(77.0, 3.5, smoothstep(0.0, 1.0, progress))
	if expanding:
		var view := get_viewport_rect()
		var to_local_space := get_global_transform_with_canvas().affine_inverse()
		var edge := 0.0
		for corner: Vector2 in [view.position, Vector2(view.end.x, view.position.y), view.end, Vector2(view.position.x, view.end.y)]:
			edge = maxf(edge, TARGET_CENTER.distance_to(to_local_space * corner))
		radius = lerpf(3.5, edge + 28.0, 1.0 - pow(1.0 - progress, 2.4))
	var opacity := 1.0 - progress * 0.62 if expanding else smoothstep(0.0, 0.12, progress)
	draw_arc(TARGET_CENTER, radius, 0.0, TAU, 96, _tint(WIND_COLOR, opacity * 0.30), 11.0, true)
	draw_arc(TARGET_CENTER, radius, 0.0, TAU, 96, _tint(Color.WHITE, opacity), 3.0, true)

func _draw_ground_flash() -> void:
	var flash := sin(PI * elapsed / GROUND_FLASH_END)
	draw_circle(caster_feet, 32.0 + flash * 16.0, _tint(GOLD_COLOR, flash * 0.15), true, -1.0, true)
	for index in range(42):
		var streak := streaks[index]
		var travel := (elapsed - streak.z * 0.45) / 0.32
		if travel <= 0.0 or travel >= 1.0:
			continue
		var points := PackedVector2Array()
		var phase := float(index) * 2.4
		for segment in range(8):
			var step := maxf(0.0, travel - float(segment) * 0.026)
			var radius := 15.0 + step * 35.0
			points.append(caster_feet + Vector2(sin(phase + step * 5.0) * radius,
				-step * (130.0 + streak.y * 0.24)))
		var color := GOLD_COLOR if index % 3 == 0 else Color.WHITE
		draw_polyline(points, _tint(color, sin(travel * PI) * 0.74), maxf(1.0, streak.w * 0.7), true)

func _draw_ground_debris() -> void:
	for index in range(21):
		var streak := streaks[index]
		var flight := (elapsed - streak.z * 0.34) / (0.36 + streak.w * 0.045)
		if flight <= 0.0 or flight >= 1.0:
			continue
		var x := streak.x * (7.0 + 54.0 * flight)
		var y := -4.0 * flight * (1.0 - flight) * (13.0 + streak.w * 13.0)
		var size := 1.8 + streak.w
		ground_debris.draw_set_transform(Vector2(x, y), float(index) + flight * 5.0)
		var color := Color("#b68251") if index % 3 == 0 else Color("#765239")
		color.a = 1.0 - smoothstep(0.72, 1.0, flight)
		ground_debris.draw_colored_polygon(PackedVector2Array([
			Vector2(-size, size * 0.55), Vector2(-size * 0.55, -size * 0.75),
			Vector2(size * 0.42, -size), Vector2(size, size * 0.12),
			Vector2(size * 0.22, size * 0.71)
		]), color)
	ground_debris.draw_set_transform(Vector2.ZERO)
	var dust := clampf(elapsed / 0.63, 0.0, 1.0)
	if dust > 0.0 and dust < 1.0:
		for index in range(9):
			var point := Vector2(float(index - 4) * (4.5 + dust * 6.0), -4.0 - dust * 8.0)
			ground_debris.draw_circle(point, 3.0 + dust * 7.0,
				_tint(Color("#caa275"), sin(PI * dust) * 0.12), true, -1.0, true)

func _draw_lotus_release() -> void:
	var age := elapsed - GUST_END - 0.52
	if age < 0.0:
		return
	var center := Vector2(0.0, -65.0)
	var bloom := smoothstep(0.0, 0.25, age)
	var opacity := bloom * (1.0 - smoothstep(0.44, 0.95, age))
	if opacity > 0.0:
		for petal in range(-3, 4):
			var tip := Vector2(float(petal) * 14.0, -42.0 + absf(float(petal)) * 8.0) * bloom
			var spread := tip.normalized().orthogonal() * 11.0 * bloom
			var points := PackedVector2Array()
			for step in range(25):
				var t := float(step) / 24.0
				var width := sin(PI * t) * (1.0 if t < 0.5 else -1.0)
				var along := 1.0 - absf(2.0 * t - 1.0)
				points.append(center + tip * along + spread * width)
			draw_polyline(points, _tint(GOLD_COLOR, opacity * 0.84), 1.8, true)
	for index in range(48):
		var spark := streaks[index]
		var travel := (age - 0.28 - spark.z * 0.75) / 1.05
		if travel <= 0.0 or travel >= 1.0:
			continue
		var point := center + Vector2(spark.x * (12.0 + travel * 63.0), -travel * (45.0 + spark.y * 0.17))
		var glow := sin(PI * travel) * 0.9
		draw_circle(point, spark.w * 1.7, _tint(GOLD_COLOR, glow * 0.25), true, -1.0, true)
		draw_circle(point, maxf(1.0, spark.w * 0.55), _tint(Color.WHITE, glow), true, -1.0, true)

func _draw_light_column(width: float, height: float, opacity: float) -> void:
	if width <= 0.0 or height <= 0.0:
		return
	for layer in range(7, 0, -1):
		var half_width := width * layer / 7.0
		draw_rect(Rect2(-half_width, -height, half_width * 2.0, height),
			_tint(Color.WHITE if layer <= 2 else GOLD_COLOR, opacity * (0.32 if layer <= 2 else 0.11)))

func _tint(color: Color, opacity: float) -> Color:
	return Color(color, opacity)
