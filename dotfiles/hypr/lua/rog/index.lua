local home = os.getenv("HOME")
local d = home .. "/config/dotfiles/hypr/lua/rog/"

dofile(d .. "environment.lua")

hl.workspace_rule({ workspace = "10", monitor = "eDP-1", default = true })
