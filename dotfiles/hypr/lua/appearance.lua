local home = os.getenv("HOME")
local colors = dofile(home .. "/config/dotfiles/matugen/out/hyprland_colors.lua")

if hl.plugin.dynamic_cursors then
	hl.config({ plugin = { dynamic_cursors = { mode = "none", shake = { enabled = true } } } })
end

hl.config({
	general = {
		gaps_in = 6,
		gaps_out = 12,
		border_size = 1,
		col = {
			active_border = {
				colors = { colors.window_border_active_top, colors.window_border_active_bottom },
				angle = 90,
			},
			inactive_border = colors.window_border_inactive,
		},
		resize_on_border = true,
		hover_icon_on_border = true,
		allow_tearing = false,
	},
	decoration = {
		rounding = 16,
		rounding_power = 4,
		shadow = {
			enabled = true,
			range = 50,
			render_power = 2,
			offset = "0 18",
			color = colors.shadow_color,
			color_inactive = "rgba(00000028)",
		},
		blur = {
			enabled = true,
			xray = true,
			new_optimizations = true,
			passes = 2,
			size = 3,
			noise = 0.02,
			contrast = 1.0,
			brightness = 0.8,
			vibrancy = 0.1696,
			vibrancy_darkness = 0.0,
		},
		motion_blur = {
			enabled = false,
		},
	},
	misc = {
		font_family = "SF Pro Text",
	},
})
