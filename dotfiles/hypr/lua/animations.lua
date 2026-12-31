local spring_response = 0.19
local spring_damping_fraction = 1.0

local function swiftui_spring(name, response, damping_fraction)
	local frequency = 2 * math.pi / response
	return {
		name = name,
		mass = 1,
		stiffness = frequency * frequency,
		damping = 2 * damping_fraction * frequency,
	}
end

local spring = swiftui_spring("spring_default", spring_response, spring_damping_fraction)

local effects = {
	fast_effects = { name = "expressive_fast_effects", duration = 1.5, points = { { 0.31, 0.94 }, { 0.34, 1.00 } } },
	default_effects = { name = "expressive_default_effects", duration = 2, points = { { 0.34, 0.80 }, { 0.34, 1.00 } } },
	slow_effects = { name = "expressive_slow_effects", duration = 3, points = { { 0.34, 0.88 }, { 0.34, 1.00 } } },
}

hl.curve(spring.name, { type = "spring", mass = spring.mass, stiffness = spring.stiffness, damping = spring.damping })

for _, curve in pairs(effects) do
	hl.curve(curve.name, { type = "bezier", points = curve.points })
end

hl.config({ animations = { enabled = true } })

hl.animation({
	leaf = "windows",
	enabled = true,
	speed = effects.default_effects.duration,
	spring = spring.name,
	style = "popin 60%",
})

hl.animation({
	leaf = "border",
	enabled = true,
	speed = effects.slow_effects.duration,
	bezier = effects.slow_effects.name,
})

hl.animation({
	leaf = "fade",
	enabled = true,
	speed = effects.fast_effects.duration,
	bezier = effects.fast_effects.name,
})

hl.animation({
	leaf = "layers",
	enabled = true,
	speed = effects.default_effects.duration,
	spring = spring.name,
	style = "popin 40%",
})

local workspace_animation_style = nil

local function apply_workspace_slide_axis(monitor)
	monitor = monitor or hl.get_active_monitor()
	if not monitor then
		return
	end

	local rotated = monitor.transform % 2 == 1
	local portrait = (monitor.height > monitor.width) ~= rotated
	local style = portrait and "slide" or "slidevert"
	if style == workspace_animation_style then
		return
	end

	workspace_animation_style = style
	hl.animation({
		leaf = "workspaces",
		enabled = true,
		speed = effects.default_effects.duration,
		spring = spring.name,
		style = style,
	})
end

apply_workspace_slide_axis()

hl.on("hyprland.start", apply_workspace_slide_axis)
hl.on("monitor.focused", apply_workspace_slide_axis)
hl.on("monitor.layout_changed", apply_workspace_slide_axis)
hl.layer_rule({
	name = "noctalia-no-anim",
	match = {
		namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$",
	},
	no_anim = true,
})
hl.layer_rule({
	name = "noctalia-blur",
	match = {
		namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$",
	},
	ignore_alpha = 0.5,
	blur = true,
	blur_popups = true,
})
