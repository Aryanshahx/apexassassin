class_name ScreenUtil
## Viewport helpers for edge-to-edge phones, tablets, and windowed mobile apps.

# Convert screen-pixel safe area to window-local viewport coordinates. With
# canvas_items + expand, the viewport fills the window, including on tablets.
# Exposed separately so offset windows/notches can be tested without a device.
static func map_safe_rect(view: Rect2, window: Rect2, display_safe: Rect2) -> Rect2:
	if view.size.x <= 0.0 or view.size.y <= 0.0 or window.size.x <= 0.0 or window.size.y <= 0.0:
		return view
	if display_safe.size.x <= 0.0 or display_safe.size.y <= 0.0:
		return view
	var inner := display_safe.intersection(window)
	if not inner.has_area():
		return view
	var ratio := view.size / window.size
	var mapped := Rect2(view.position + (inner.position - window.position) * ratio, inner.size * ratio)
	return mapped.intersection(view)

static func safe_rect(vp: Viewport) -> Rect2:
	var view := vp.get_visible_rect()
	if not OS.has_feature("mobile"):
		return view
	var window := Rect2(Vector2(DisplayServer.window_get_position()), Vector2(DisplayServer.window_get_size()))
	var safe := Rect2(DisplayServer.get_display_safe_area())
	return map_safe_rect(view, window, safe)

# Fit a popup container, including its minimum-size children, into its safe
# area. It remains unchanged at normal sizes and scales only on short/narrow
# windows where a container's minimum size would otherwise exceed the screen.
static func fit_container(control: Control, area: Rect2) -> void:
	var minimum := control.get_combined_minimum_size()
	var size := area.size.max(Vector2.ONE)
	var factor := minf(1.0, minf(size.x / maxf(1.0, minimum.x), size.y / maxf(1.0, minimum.y)))
	factor = maxf(0.001, factor)
	control.position = area.position
	control.scale = Vector2.ONE * factor
	control.size = size / factor

# Some devices change insets without changing viewport size, for example when
# system bars appear or the app resumes. A low-frequency timer only relayouts
# when the computed safe rectangle has actually changed. Desktop/headless keeps
# its existing behavior. The optional provider is for deterministic tests only.
static func watch(owner: Node, callback: Callable, test_provider: Callable = Callable()) -> Timer:
	if not OS.has_feature("mobile") and not test_provider.is_valid():
		return null
	var read_rect := test_provider if test_provider.is_valid() else func() -> Rect2: return safe_rect(owner.get_viewport())
	var last: Array[Rect2] = [read_rect.call()]
	var timer := Timer.new()
	timer.name = "SafeAreaRefresh"
	timer.wait_time = 0.5
	timer.autostart = true
	timer.process_mode = Node.PROCESS_MODE_ALWAYS
	timer.timeout.connect(func():
		if not is_instance_valid(owner) or not owner.is_inside_tree() or not callback.is_valid():
			return
		var current: Rect2 = read_rect.call()
		if not current.is_equal_approx(last[0]):
			last[0] = current
			callback.call())
	owner.add_child(timer)
	return timer
