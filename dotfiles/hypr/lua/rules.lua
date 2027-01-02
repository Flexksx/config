local layer_rules = {
	{ match = { namespace = "notch" }, no_anim = true },
	{ match = { namespace = "grim" }, no_anim = true },
	{ match = { namespace = "grimshot" }, no_anim = true },
	{ match = { namespace = "slurp" }, no_anim = true },
	{ match = { namespace = "selection" }, no_anim = true },
	{ match = { namespace = "hyprexpo" }, no_anim = true },
	{ match = { namespace = "wlogout" }, no_anim = true },
}

local window_rules = {
	{ match = { class = "^(org\\.telegram\\.desktop)$", title = "^(Media viewer)$" }, float = true },
	{ match = { class = "^(imv)$" }, float = true },
	{ match = { class = "^(mpv)$" }, float = true },
	{ match = { class = "^(org\\.gnome\\.Calculator)$" }, float = true },
	{ match = { title = "^(overskride)$" }, float = true },
	{ match = { title = "^(Open Files)$" }, float = true },
	{ match = { class = "^(com\\.github\\.tenderowl\\.frog)$" }, float = true },
	{ match = { class = "^(org\\.pulseaudio\\.pavucontrol)$" }, float = true },
	{ match = { class = "^jetbrains-", float = true }, no_initial_focus = true },
	{ match = { class = "^jetbrains-", float = true, title = "^$" }, stay_focused = true },
	{ match = { float = true }, border_size = 0 },
}

local function apply_rules(rules, fn)
	for _, rule in ipairs(rules) do
		fn(rule)
	end
end

apply_rules(layer_rules, hl.layer_rule)
apply_rules(window_rules, hl.window_rule)

hl.layer_rule({
	name = "noctalia",
	match = {
		namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$",
	},
	no_anim = true,
	ignore_alpha = 0.5,
	blur = true,
	blur_popups = true,
})
