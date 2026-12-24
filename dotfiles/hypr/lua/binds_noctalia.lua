local mod = "SUPER"

local noctalia_binds = {
	{ "I", "noctalia msg panel-toggle session" },
	{ "M", "noctalia msg session lock" },
}
for _, bind in ipairs(noctalia_binds) do
	hl.bind(mod .. " + " .. bind[1], hl.dsp.exec_cmd(bind[2]))
end
