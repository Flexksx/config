local comms = "11"
local music = "12"

hl.workspace_rule({ workspace = comms, persistent = true, default_name = "\u{f075} Comms" })
hl.window_rule({
	match = { initial_class = "^(org\\.telegram\\.desktop|discord)$" },
	workspace = comms .. " silent",
})

hl.bind("SUPER + bracketright", hl.dsp.focus({ workspace = comms, on_current_monitor = true }))
hl.bind("SUPER + SHIFT + bracketright", hl.dsp.window.move({ workspace = comms, follow = false }))

hl.on("hyprland.start", function()
	hl.exec_cmd("Telegram", { workspace = comms .. " silent" })
end)

hl.workspace_rule({ workspace = music, persistent = true, default_name = "\u{f001} Music" })
hl.window_rule({ match = { initial_class = "^spotify$" }, workspace = music .. " silent" })

hl.bind("SUPER + P", hl.dsp.focus({ workspace = music, on_current_monitor = true }))
hl.bind("SUPER + SHIFT + P", hl.dsp.window.move({ workspace = music, follow = false }))

hl.on("hyprland.start", function()
	hl.exec_cmd("spotify", { workspace = music .. " silent" })
end)
