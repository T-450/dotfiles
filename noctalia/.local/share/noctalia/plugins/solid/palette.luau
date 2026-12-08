--!nonstrict
-- The bar's colors, shared by the solid and the workspaces: every one from the active palette
-- (theme writes ~/.config/theme/colors.sh), each picked by WCAG contrast so lines hold 3:1 and words
-- 4.5:1 on the islands (surface_container: bg_surface) and on the clear strip over bg_desktop.

-- a missing color draws in the text color
local C = setmetatable({}, {
	__index = function()
		return "currentColor"
	end,
})
do
	local text = noctalia.readFile(noctalia.expandPath("~/.config/theme/colors.sh")) or ""
	for key, hex in string.gmatch(text, 'THEME_([%u_]+)="(#%x+)"') do
		C[key] = hex
	end
end

local function channels(hex)
	if type(hex) ~= "string" or not string.match(hex, "^#%x%x%x%x%x%x") then
		return nil
	end
	return {
		tonumber(string.sub(hex, 2, 3), 16),
		tonumber(string.sub(hex, 4, 5), 16),
		tonumber(string.sub(hex, 6, 7), 16),
	}
end

local function luminance(hex)
	local c = channels(hex)
	if c == nil then
		return nil
	end
	local sum = 0
	for i, w in ipairs({ 0.2126, 0.7152, 0.0722 }) do
		local x = c[i] / 255
		x = x <= 0.04045 and x / 12.92 or ((x + 0.055) / 1.055) ^ 2.4
		sum = sum + w * x
	end
	return sum
end

-- the worse of the two backgrounds the bar's marks sit on
local function contrast(hex)
	local l = luminance(hex)
	if l == nil then
		return 0
	end
	local worst = math.huge
	for _, bg in ipairs({ C.BG_DESKTOP, C.BG_SURFACE }) do
		local b = luminance(bg)
		if b ~= nil then
			worst = math.min(worst, (math.max(l, b) + 0.05) / (math.min(l, b) + 0.05))
		end
	end
	return worst
end

-- The first role that reaches the ratio; the last one is the safe floor.
local function legible(ratio, ...)
	local roles = { ... }
	for _, role in ipairs(roles) do
		if contrast(C[role]) >= ratio then
			return C[role]
		end
	end
	return C[roles[#roles]]
end

-- a blended toward b by amount (0 = a), as theme's mix filter
local function mix(a, b, amount)
	local x, y = channels(a), channels(b)
	if x == nil or y == nil then
		return a
	end
	local out = "#"
	for i = 1, 3 do
		out = out .. string.format("%02x", math.floor(x[i] + (y[i] - x[i]) * amount + 0.5))
	end
	return out
end

-- A hue for lines (3:1, else the accent) and for small text (4.5:1, else the secondary text).
local function hue(role)
	return legible(3, role, "ACCENT", "FG_TEXT")
end

local function ink(role)
	return legible(4.5, role, "FG_SECONDARY", "FG_TEXT")
end

return {
	C = C,
	hue = hue,
	ink = ink,
	-- each module and each workspace owns a hue, so a glance finds it by color
	MODULE = { CPU = "VP_CYAN", MEM = "VP_MAGENTA", DISK = "BADGE", NET = "LINK", TEMP = "VP_ORANGE", BAT = "VP_GREEN" },
	WORKSPACE = { "ACCENT", "VP_CYAN", "VP_MAGENTA", "VP_GREEN", "VP_ORANGE", "BADGE" },
	WARN = hue("WARNING"), -- a module past 75%
	CHARGE = hue("SUCCESS"), -- the battery while it charges,
	contrast = contrast,
	mix = mix,
	-- signal is optional in a palette (theme falls back to error), and an older colors.sh lacks it
	SIGNAL = rawget(C, "SIGNAL") or C.ERROR,
	QUIET = legible(3, "FG_MUTED", "FG_SECONDARY", "FG_TEXT"), -- hidden and nested edges, empty slots
	EDGE_FROM = legible(3, "ACCENT", "FG_TEXT"), -- the edges' gradient and the active cube
	EDGE_TO = legible(3, "BADGE", "ACCENT", "FG_TEXT"),
	LABEL = legible(4.5, "FG_SECONDARY", "FG_TEXT"), -- small text
}
