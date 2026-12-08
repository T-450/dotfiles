--!nonstrict
-- dotfiles/solid: the whole bar is one object, a wireframe Platonic solid wrapped around an analog
-- clock, after the classic plates of polyhedra nested in their duals (hidden edges dashed). It is
-- always slowly alive: the solid turns, each nested dual turns the other way and breathes on its
-- own phase. Three states, blended with eased animations:
--   rest     CPU load picks the solid (tetrahedron .. dodecahedron; a change draws the new one in),
--            memory nests its duals, and an urgent workspace or a low battery turns it to the
--            palette's signal color
--   island   by default it sits at the center of a square island: the time left of it, the date
--            right, the workspaces as isometric tiles at the far left (scroll to change), and one
--            solid per metric (CPU, memory, disk, network, temperature, battery when there is
--            one) whose edges light up like a gauge, split evenly on both sides; a click folds the
--            island into the object alone for a few seconds (a second click unfolds it)
--   media    while a player plays, it becomes a stella octangula (two tetrahedra) whose vertices
--            and a ring of spectrum bars around the clock move with the sound
-- Frames are SVG (librsvg) written to the runtime dir (tmpfs), 30 a second.
-- Plain Lua 5.1 syntax on purpose: Luau runs it, and luajit can test it outside the shell.

local PHI = (1 + math.sqrt(5)) / 2
local U = 2 -- SVG units per logical pixel
local H = 40 -- the object's height in px; the island adds 1 px each way, its slab side 3 (the bar is 50)
local VH = H * U
local MODULE_W = 86 -- px per metric module: solid, gap, value, room before the next
local ISO_PITCH = math.atan(1 / math.sqrt(2)) -- the isometric view: 35.26 degrees down
local NEST_SCALE, NEST_TWIST = 0.6, 0.45
local SPIN = 2 * math.pi / 90000 -- radians per ms: one slow turn in 90 s
local BREATH = 2 * math.pi / 5200 -- the nested duals breathe once in 5.2 s
local OPEN_MS, HOLD_MS, CLOSE_MS = 650, 6000, 500
local SHAPE_MS, SWEEP_MS, MUSIC_MS = 900, 600, 500
local FRAME_MS = 33
local TAU = 2 * math.pi

-- Maths ------------------------------------------------------------------------------------

local function clamp(x, a, b)
	if x < a then
		return a
	elseif x > b then
		return b
	end
	return x
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function easeOut(t)
	return 1 - (1 - t) ^ 3
end

local function easeInOut(t)
	if t < 0.5 then
		return 4 * t * t * t
	end
	return 1 - (-2 * t + 2) ^ 3 / 2
end

-- math.atan2 is not in every Lua: one that works everywhere
local function angle(x, y)
	if x > 0 then
		return math.atan(y / x)
	elseif x < 0 then
		return math.atan(y / x) + (y >= 0 and math.pi or -math.pi)
	end
	return y >= 0 and math.pi / 2 or -math.pi / 2
end

local function f(n)
	return string.format("%.2f", n)
end

-- Geometry ---------------------------------------------------------------------------------

local function dist(a, b)
	return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
end

-- Every sign combination of each template point, without the duplicates zeros make.
local function expand(templates)
	local out, seen = {}, {}
	for _, t in ipairs(templates) do
		for sx = -1, 1, 2 do
			for sy = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local p = { t[1] * sx + 0, t[2] * sy + 0, t[3] * sz + 0 }
					local key = string.format("%.4f %.4f %.4f", p[1], p[2], p[3])
					if not seen[key] then
						seen[key] = true
						out[#out + 1] = p
					end
				end
			end
		end
	end
	return out
end

-- Scaled to a unit circumradius; the edges join the nearest vertex pairs.
local function solid(points)
	local r = 0
	for _, p in ipairs(points) do
		r = math.max(r, math.sqrt(p[1] ^ 2 + p[2] ^ 2 + p[3] ^ 2))
	end
	local v = {}
	for i, p in ipairs(points) do
		v[i] = { p[1] / r, p[2] / r, p[3] / r }
	end
	local nearest = math.huge
	for i = 1, #v do
		for j = i + 1, #v do
			nearest = math.min(nearest, dist(v[i], v[j]))
		end
	end
	local e = {}
	for i = 1, #v do
		for j = i + 1, #v do
			if dist(v[i], v[j]) < nearest * 1.01 then
				e[#e + 1] = { i, j }
			end
		end
	end
	return { v = v, e = e }
end

-- Two solids drawn as one (a compound): vertices and edges side by side.
local function compound(a, b)
	local v, e = {}, {}
	for i, p in ipairs(a.v) do
		v[i] = p
	end
	for i, p in ipairs(b.v) do
		v[#a.v + i] = p
	end
	for _, x in ipairs(a.e) do
		e[#e + 1] = x
	end
	for _, x in ipairs(b.e) do
		e[#e + 1] = { x[1] + #a.v, x[2] + #a.v }
	end
	return { v = v, e = e }
end

local tetra = solid({ { 1, 1, 1 }, { 1, -1, -1 }, { -1, 1, -1 }, { -1, -1, 1 } })
local tetraDual = solid({ { -1, -1, -1 }, { -1, 1, 1 }, { 1, -1, 1 }, { 1, 1, -1 } })
local cube = solid(expand({ { 1, 1, 1 } }))
local octa = solid(expand({ { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }))
local icosa = solid(expand({ { 0, 1, PHI }, { 1, PHI, 0 }, { PHI, 0, 1 } }))
local dodeca = solid(expand({ { 1, 1, 1 }, { 0, 1 / PHI, PHI }, { 1 / PHI, PHI, 0 }, { PHI, 0, 1 / PHI } }))
local stella = compound(tetra, tetraDual)

-- The load ladder, fewest faces first, each with the dual it nests.
local LADDER = {
	{ name = "tetrahedron", outer = tetra, dual = tetraDual },
	{ name = "cube", outer = cube, dual = octa },
	{ name = "octahedron", outer = octa, dual = cube },
	{ name = "icosahedron", outer = icosa, dual = dodeca },
	{ name = "dodecahedron", outer = dodeca, dual = icosa },
}

-- Rotate about the vertical axis by yaw, then tip toward the viewer by the iso pitch; +z faces us.
local function project(p, yaw)
	local cy, sy, cp, sp = math.cos(yaw), math.sin(yaw), math.cos(ISO_PITCH), math.sin(ISO_PITCH)
	local x = p[1] * cy + p[3] * sy
	local z = -p[1] * sy + p[3] * cy
	local y = p[2] * cp - z * sp
	z = p[2] * sp + z * cp
	return x, y, z
end

-- Palette ----------------------------------------------------------------------------------

-- Every color comes from the palette (theme writes colors.sh); a missing one draws in the text color.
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

-- WCAG contrast, so every line holds 3:1 and every word 4.5:1 on the bar (surface: bg_desktop)
-- and on the dial (bg_surface), whichever palette is active.
local function luminance(hex)
	if type(hex) ~= "string" or not string.match(hex, "^#%x%x%x%x%x%x") then
		return nil
	end
	local sum = 0
	for i, w in ipairs({ 0.2126, 0.7152, 0.0722 }) do
		local c = tonumber(string.sub(hex, 2 * i, 2 * i + 1), 16) / 255
		c = c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
		sum = sum + w * c
	end
	return sum
end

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

-- signal is optional in a palette (theme falls back to error), and an older colors.sh lacks it
local SIGNAL = rawget(C, "SIGNAL") or C.ERROR
local QUIET = legible(3, "FG_MUTED", "FG_SECONDARY", "FG_TEXT") -- back, nested and unlit edges
local EDGE_TO = legible(3, "BADGE", "ACCENT", "FG_TEXT") -- the edges' gradient: accent to this
local EDGE_FROM = legible(3, "ACCENT", "FG_TEXT")
local LABEL = legible(4.5, "FG_SECONDARY", "FG_TEXT") -- the small labels under the values

-- the island's slab side: accent sunk 60% into the desktop, as niri's window shadow
local function mix(a, b, amount)
	if luminance(a) == nil or luminance(b) == nil then
		return b
	end
	local out = "#"
	for i = 0, 2 do
		local x = tonumber(string.sub(a, 2 + 2 * i, 3 + 2 * i), 16)
		local y = tonumber(string.sub(b, 2 + 2 * i, 3 + 2 * i), 16)
		out = out .. string.format("%02x", math.floor(x + (y - x) * amount + 0.5))
	end
	return out
end
local SLAB_SIDE = mix(C.ACCENT, C.BG_DESKTOP, 0.6)

-- Signals ----------------------------------------------------------------------------------

local stats = { cpu = 0, ram = 0, disk = 0, net = 0, netBytes = 0, temp = nil } -- smoothed
local battery, charging = nil, false
local workspaces = {}
local media = nil -- the playing MPRIS player, or nil
local bands = {} -- spectrum, 0..1 each
local hasDisk = noctalia.diskStats ~= nil

local function trim(s)
	return (string.gsub(string.gsub(s, "^%s+", ""), "%s+$", ""))
end

local function readBattery()
	local cap = noctalia.readFile("/sys/class/power_supply/BAT0/capacity")
	local status = noctalia.readFile("/sys/class/power_supply/BAT0/status") or ""
	battery = cap and tonumber(trim(cap)) or nil
	charging = trim(status) ~= "Discharging"
end

local function sample(alpha)
	local s = noctalia.systemStats()
	if s ~= nil then
		-- smoothed, so the solid does not flicker between two shapes at a threshold
		stats.cpu = lerp(stats.cpu, s.cpu.usagePercent, alpha)
		stats.ram = lerp(stats.ram, s.ram.usagePercent, alpha)
		local bytes = s.net.rxBytesPerSec + s.net.txBytesPerSec
		stats.netBytes = lerp(stats.netBytes, bytes, alpha)
		-- 1 KB/s .. 100 MB/s on a log scale
		stats.net = clamp((math.log(math.max(stats.netBytes, 1)) / math.log(10) - 3) / 5, 0, 1) * 100
		if s.cpu.tempC ~= nil then
			stats.temp = lerp(stats.temp or s.cpu.tempC, s.cpu.tempC, alpha)
		end
	end
	if hasDisk then
		local d = noctalia.diskStats("/")
		if d ~= nil then
			stats.disk = d.usagePercent
		end
	end
	readBattery()
	local m = noctalia.mediaPlayer and noctalia.mediaPlayer() or nil
	media = (m ~= nil and m.status == "Playing") and m or nil
end

-- Workspaces of this bar's output, in niri's order.
local function myWorkspaces()
	local output = barWidget.outputName()
	local mine = {}
	for _, ws in ipairs(workspaces) do
		if output == nil or ws.output == nil or ws.output == output then
			mine[#mine + 1] = ws
		end
	end
	table.sort(mine, function(a, b)
		return a.idx < b.idx
	end)
	return mine
end

local function tierOf(percent, steps)
	local t = 1
	for i, bound in ipairs(steps) do
		if percent >= bound then
			t = i + 1
		end
	end
	return t
end

local function shapeTier()
	return tierOf(stats.cpu, { 15, 35, 55, 75 })
end

local function depth()
	return tierOf(stats.ram, { 40, 60, 80 })
end

local function alarm()
	for _, ws in ipairs(myWorkspaces()) do
		if ws.is_urgent then
			return true
		end
	end
	return battery ~= nil and battery <= 15 and not charging
end

-- Clock: hour and minute hands as angles (0 = twelve, clockwise), and the minute.
local function clockAngles()
	local h = tonumber(noctalia.formatTime("%H")) or 0
	local m = tonumber(noctalia.formatTime("%M")) or 0
	return ((h % 12) + m / 60) / 12 * TAU, m / 60 * TAU, m
end

-- Animation state ------------------------------------------------------------------------

local A = {
	now = 0,
	yaw = math.pi / 4, -- the solid's own slow turn, from the isometric corner view
	compose = 1, -- 0 folded .. 1 the row (the default)
	composeTarget = 1,
	composeUntil = 0,
	music = 0, -- 0 clock .. 1 star
	shapeFrom = nil, -- nowMs a new shape started drawing in
	prevTier = nil, -- the shape fading out meanwhile
	sweepFrom = nil, -- nowMs the minute hand started sweeping
	minuteFrom = 0, -- the angle it sweeps from
	lastMinute = nil,
	lastTier = nil,
}

-- Drawing ------------------------------------------------------------------------------------

local function gradient(out, id, x1, y1, x2, y2, from, to)
	out[#out + 1] = '<linearGradient id="' .. id .. '" gradientUnits="userSpaceOnUse" x1="' .. f(x1)
		.. '" y1="' .. f(y1) .. '" x2="' .. f(x2) .. '" y2="' .. f(y2) .. '"><stop offset="0" stop-color="'
		.. from .. '"/><stop offset="1" stop-color="' .. to .. '"/></linearGradient>'
end

-- One wireframe. o: stroke, width, alpha, draw (0..1 edges drawing in, clockwise), lit (0..1
-- gauge: edges clockwise from twelve, the rest dim), pulse (vertex index -> radius factor).
local function drawSolid(out, shape, cx, cy, r, yaw, o)
	local pts = {}
	for i, v in ipairs(shape.v) do
		local x, y, z = project(v, yaw)
		local k = o.pulse and o.pulse(i) or 1
		pts[i] = { cx + x * r * k, cy - y * r * k, z }
	end
	local order = {}
	for k, e in ipairs(shape.e) do
		local a, b = pts[e[1]], pts[e[2]]
		local mx, my = (a[1] + b[1]) / 2 - cx, (a[2] + b[2]) / 2 - cy
		order[k] = { e = e, t = (math.pi / 2 - angle(mx, -my)) % TAU }
	end
	if o.lit ~= nil or o.draw ~= nil then
		table.sort(order, function(a, b)
			return a.t < b.t
		end)
	end
	local n = #order
	for k, it in ipairs(order) do
		local a, b = pts[it.e[1]], pts[it.e[2]]
		local hidden = (a[3] + b[3]) / 2 < 0
		local p = 1
		if o.draw ~= nil then
			p = clamp(o.draw * 1.6 - (k - 1) / n * 0.6, 0, 1)
		end
		if p > 0 then
			local stroke, width, alpha = o.stroke, o.width, o.alpha or 1
			if o.lit ~= nil and (k - 0.5) / n > o.lit then
				stroke, width = QUIET, o.width * 0.7
			end
			if alpha > 0.01 then
				local bx, by = lerp(a[1], b[1], p), lerp(a[2], b[2], p)
				out[#out + 1] = '<line x1="' .. f(a[1]) .. '" y1="' .. f(a[2]) .. '" x2="' .. f(bx) .. '" y2="' .. f(by)
					.. '" stroke="' .. stroke .. '" stroke-width="' .. f(width) .. '" stroke-opacity="' .. f(alpha) .. '"'
					.. (hidden and (' stroke-dasharray="' .. f(1.6 * U) .. " " .. f(1.6 * U) .. '"') or "")
					.. ' stroke-linecap="round"/>'
			end
		end
	end
	return pts
end

-- The dial the solid wraps: a disc that hides the outer edges behind it, and 12 ticks.
local function drawDial(out, cx, cy, rad, alpha)
	out[#out + 1] = '<circle cx="' .. f(cx) .. '" cy="' .. f(cy) .. '" r="' .. f(rad) .. '" fill="' .. C.BG_SURFACE
		.. '" fill-opacity="' .. f(0.82 * alpha) .. '" stroke="' .. QUIET .. '" stroke-opacity="'
		.. f(alpha) .. '" stroke-width="' .. f(0.5 * U) .. '"/>'
	for i = 0, 11 do
		local a = i / 12 * TAU
		local major = i % 3 == 0
		local r1, r2 = rad * (major and 0.66 or 0.8), rad * 0.9
		out[#out + 1] = '<line x1="' .. f(cx + math.sin(a) * r1) .. '" y1="' .. f(cy - math.cos(a) * r1) .. '" x2="'
			.. f(cx + math.sin(a) * r2) .. '" y2="' .. f(cy - math.cos(a) * r2) .. '" stroke="'
			.. (major and C.FG_TEXT or QUIET) .. '" stroke-opacity="' .. f(alpha) .. '" stroke-width="'
			.. f((major and 0.7 or 0.45) * U) .. '" stroke-linecap="round"/>'
	end
end

-- The hands, over everything inside the dial.
local function drawHands(out, cx, cy, rad, hourA, minuteA, alpha)
	local function hand(a, len, width, color)
		-- a halo in the dial's color first, so the hands read over the duals turning inside
		out[#out + 1] = '<line x1="' .. f(cx - math.sin(a) * rad * 0.12) .. '" y1="' .. f(cy + math.cos(a) * rad * 0.12)
			.. '" x2="' .. f(cx + math.sin(a) * len) .. '" y2="' .. f(cy - math.cos(a) * len) .. '" stroke="'
			.. C.BG_SURFACE .. '" stroke-opacity="' .. f(alpha) .. '" stroke-width="' .. f(width + 1.6 * U)
			.. '" stroke-linecap="round"/>'
		out[#out + 1] = '<line x1="' .. f(cx - math.sin(a) * rad * 0.12) .. '" y1="' .. f(cy + math.cos(a) * rad * 0.12)
			.. '" x2="' .. f(cx + math.sin(a) * len) .. '" y2="' .. f(cy - math.cos(a) * len) .. '" stroke="' .. color
			.. '" stroke-opacity="' .. f(alpha) .. '" stroke-width="' .. f(width) .. '" stroke-linecap="round"/>'
	end
	hand(hourA, rad * 0.5, 1.3 * U, C.FG_TEXT)
	hand(minuteA, rad * 0.8, 0.9 * U, C.FG_TEXT)
	out[#out + 1] = '<circle cx="' .. f(cx) .. '" cy="' .. f(cy) .. '" r="' .. f(0.8 * U) .. '" fill="' .. C.ACCENT
		.. '" fill-opacity="' .. f(alpha) .. '"/>'
end

-- The spectrum as a ring of bars around the dial.
local function drawSpectrum(out, cx, cy, rad, amount)
	local n = #bands
	if n == 0 or amount <= 0.01 then
		return
	end
	for i = 1, n do
		local a = (i - 0.5) / n * TAU
		local len = (0.6 + clamp(bands[i], 0, 1) * 6.5) * U * amount
		local r1 = rad + 0.9 * U
		out[#out + 1] = '<line x1="' .. f(cx + math.sin(a) * r1) .. '" y1="' .. f(cy - math.cos(a) * r1) .. '" x2="'
			.. f(cx + math.sin(a) * (r1 + len)) .. '" y2="' .. f(cy - math.cos(a) * (r1 + len))
			.. '" stroke="url(#g)" stroke-width="' .. f(0.8 * U) .. '" stroke-linecap="round" stroke-opacity="'
			.. f(amount) .. '"/>'
	end
end

-- The object at rest (and its media form), centered at cx; scale shrinks it as it unfolds.
local function drawObject(out, cx, cy, scale, alpha)
	if alpha <= 0.01 then
		return
	end
	local r = (H / 2 - 1) * U * scale
	local rad = r * 0.5
	local tier = LADDER[shapeTier()]
	local edge = alarm() and "url(#s)" or "url(#g)"
	local music = easeInOut(A.music)
	local yaw = A.yaw
	local shapeDraw = nil
	if A.shapeFrom ~= nil then
		shapeDraw = easeInOut(clamp((A.now - A.shapeFrom) / SHAPE_MS, 0, 1))
	end
	-- the outgoing shape fades while the new one draws in, clockwise
	if shapeDraw ~= nil and A.prevTier ~= nil then
		drawSolid(out, LADDER[A.prevTier].outer, cx, cy, r, yaw, {
			stroke = edge, width = 1.1 * U, alpha = alpha * (1 - music) * (1 - shapeDraw),
		})
	end
	local levels = music < 1 and depth() or 0
	for level = 0, levels - 1 do
		local shape = level % 2 == 0 and tier.outer or tier.dual
		-- alive: each dual turns against its parent and breathes on its own phase
		local dir = level % 2 == 0 and 1 or -1
		local breath = 1 + (level > 0 and 0.06 * math.sin(A.now * BREATH + level * 1.7) or 0)
		drawSolid(out, shape, cx, cy, r * NEST_SCALE ^ level * breath, dir * yaw * (1 + 0.35 * level) + level * NEST_TWIST, {
			stroke = level == 0 and edge or QUIET,
			width = (level == 0 and 1.1 or 0.5) * U,
			alpha = alpha * (1 - music),
			draw = shapeDraw,
		})
	end
	drawDial(out, cx, cy, rad, alpha) -- tinted glass: the duals turn faintly behind it
	if music > 0 then
		drawSolid(out, stella, cx, cy, r * 0.98, yaw * 1.6, {
			stroke = edge,
			width = 1.1 * U,
			alpha = alpha * music,
			pulse = function(i)
				local n = math.max(#bands, 1)
				local b = bands[1 + math.floor((i - 1) / 8 * n)] or 0
				return 0.8 + 0.32 * clamp(b, 0, 1)
			end,
		})
	end
	drawSpectrum(out, cx, cy, rad, music * alpha)
	local hourA, minuteA = clockAngles()
	if A.sweepFrom ~= nil then
		local t = easeInOut(clamp((A.now - A.sweepFrom) / SWEEP_MS, 0, 1))
		local from = A.minuteFrom
		if minuteA < from then
			from = from - TAU -- 59 -> 0 sweeps forward
		end
		minuteA = lerp(from, minuteA, t)
	end
	drawHands(out, cx, cy, rad, hourA, minuteA, alpha)

end

-- The island: a slab sized to the row, the clock object at its exact center, the time to its left,
-- the date to its right, the metrics split evenly in equal slots on both sides, margins at both
-- ends and a hard slab side like niri's windows (offset down right, accent sunk into the desktop).
local CLOCK_TEXT = 60 -- px each side of the object: the time left, the date right
local MARGIN = 14 -- px between the island's edge and the outermost module
local SIDE_X, SIDE_Y = 4, 3 -- px: the slab side, as niri's window shadow

local function metrics()
	local mine = myWorkspaces()
	local active = 0
	for i, ws in ipairs(mine) do
		if ws.is_active then
			active = i
		end
	end
	local list = {
		{ workspaces = mine, label = "WS", value = 0, text = active .. "/" .. #mine },
		{ label = "CPU", shape = icosa, value = stats.cpu, text = string.format("%d%%", math.floor(stats.cpu + 0.5)) },
		{ label = "MEM", shape = dodeca, value = stats.ram, text = string.format("%d%%", math.floor(stats.ram + 0.5)) },
	}
	if hasDisk then
		list[#list + 1] = { label = "DISK", shape = cube, value = stats.disk,
			text = string.format("%d%%", math.floor(stats.disk + 0.5)) }
	end
	local kb = stats.netBytes / 1024
	local net = kb < 1000 and string.format("%dK", math.floor(kb + 0.5)) or string.format("%.1fM", kb / 1024)
	list[#list + 1] = { label = "NET", shape = octa, value = stats.net, text = net }
	if stats.temp ~= nil then
		list[#list + 1] = { label = "TEMP", shape = tetra, value = clamp(stats.temp, 0, 100),
			text = string.format("%d°", math.floor(stats.temp + 0.5)) }
	end
	if battery ~= nil then
		list[#list + 1] = { label = charging and "BAT+" or "BAT", shape = stella, value = battery,
			text = string.format("%d%%", battery), low = battery <= 15 and not charging }
	end
	return list
end

-- The workspaces as isometric tiles (a cube's top face) in a box H wide, left to right, in two
-- rows past two: the active one filled, one with windows outlined, an empty one dashed, an urgent one in
-- signal.
local function drawTiles(out, list, cx, cy, alpha)
	local n = math.max(#list, 1)
	local cols = n <= 2 and n or math.ceil(n / 2) -- two rows past two: the tiles stay large
	local rows = math.ceil(n / cols)
	local cell = math.min(H / cols, H / rows / 0.7) * U
	local w, h = cell * 0.44, cell * 0.44 * math.tan(math.pi / 6)
	for i, ws in ipairs(list) do
		local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
		local x = cx + (col - (cols - 1) / 2) * cell
		local y = cy + (row - (rows - 1) / 2) * cell * 0.7
		local d = "M" .. f(x) .. " " .. f(y - h) .. "L" .. f(x + w) .. " " .. f(y) .. "L" .. f(x) .. " " .. f(y + h)
			.. "L" .. f(x - w) .. " " .. f(y) .. "Z"
		local color = ws.is_urgent and SIGNAL or (ws.is_active and EDGE_FROM or (ws.active_window_id and C.FG_TEXT or QUIET))
		local fill = (ws.is_active or ws.is_urgent) and color or "none"
		out[#out + 1] = '<path d="' .. d .. '" fill="' .. fill .. '" stroke="' .. color .. '" stroke-width="'
			.. f(0.9 * U) .. '" stroke-linejoin="round" stroke-opacity="' .. f(alpha) .. '" fill-opacity="' .. f(alpha) .. '"'
			.. ((ws.active_window_id or ws.is_active) and "" or (' stroke-dasharray="' .. f(1.2 * U) .. " " .. f(1.2 * U) .. '"'))
			.. "/>"
	end
end

-- px from the clock's center to the island's edge, unfolded: the wider half, so both are equal.
local function halfWidth(n)
	return H / 2 + CLOCK_TEXT + math.ceil(n / 2) * MODULE_W + MARGIN
end

local function text(out, x, y, size, content, color, alpha, anchor, extra)
	out[#out + 1] = '<text x="' .. f(x) .. '" y="' .. f(y) .. '" font-family="Terminess Nerd Font" font-size="'
		.. f(size * U) .. '" fill="' .. color .. '" fill-opacity="' .. f(alpha) .. '" text-anchor="' .. anchor .. '"'
		.. (extra or "") .. ">" .. content .. "</text>"
end

local function label(out, x, m, alpha, warn, anchor)
	text(out, x, VH / 2 + 2 * U, 17, m.text, C.FG_TEXT, alpha, anchor, ' font-weight="bold"')
	text(out, x, VH / 2 + 14 * U, 10, m.label, LABEL, alpha, anchor, ' letter-spacing="' .. f(1.2 * U) .. '"')
	if warn then
		-- a rule under the value: signal is a line color, too faint for small text on some palettes
		local w = 20 * U
		out[#out + 1] = '<rect x="' .. f(anchor == "end" and x - w or x) .. '" y="' .. f(VH / 2 + 4.5 * U)
			.. '" width="' .. f(w) .. '" height="' .. f(1.5 * U) .. '" fill="' .. SIGNAL .. '" fill-opacity="'
			.. f(alpha) .. '"/>'
	end
end

-- t: 0 folded (the object alone) .. 1 the island. Everything is placed from the center outward and
-- scaled by t, so the row grows out of the object and folds back into it.
local function drawRow(out, cx, t)
	local list = metrics()
	local ta = clamp((t - 0.75) / 0.25, 0, 1)
	drawObject(out, cx, VH / 2, 1, 1)
	local gap = (H / 2 + 6) * U
	label(out, cx - gap, { text = noctalia.formatTime("%H:%M"), label = string.upper(noctalia.formatTime("%a")) },
		ta, false, "end")
	label(out, cx + gap, { text = noctalia.formatTime("%m-%d"), label = noctalia.formatTime("%Y") }, ta, false, "start")
	local left = math.floor(#list / 2)
	for i, m in ipairs(list) do
		-- the left half counts outward from the clock too, so the two halves mirror
		local side = i <= left and -1 or 1
		local k = i <= left and (left - i) or (i - left - 1)
		local count = i <= left and left or (#list - left)
		local slot = (math.ceil(#list / 2) * MODULE_W) / count -- equal halves even with an odd count
		local offset = H / 2 + CLOCK_TEXT + (k + 0.5) * slot -- px, the module's center
		local mx = cx + side * offset * U * t
		local lt = easeOut(clamp(t * 1.25 - k * 0.08, 0, 1))
		if lt > 0.01 then
			local warn = m.low or (m.label ~= "BAT" and m.label ~= "BAT+" and m.value >= 90)
			-- shape left, numbers right, the pair centered on the module
			local sx = mx - (MODULE_W / 2 - H / 2) * U
			if m.workspaces then
				drawTiles(out, m.workspaces, sx, VH / 2, lt)
			else
				drawSolid(out, m.shape, sx, VH / 2, (H / 2 - 2) * U * lerp(0.4, 1, lt),
				A.yaw * (i % 2 == 0 and -1 or 1) + i * 0.7, {
					stroke = warn and "url(#s)" or "url(#g)", width = 0.9 * U, alpha = lt,
					lit = clamp(m.value / 100, 0, 1),
				})
			end
			label(out, sx + gap, m, ta, warn, "start")
		end
	end
end

-- The island's size now, in px: the object plus margins folded, the whole row unfolded.
local function islandPx()
	local t = easeInOut(A.compose)
	local half = lerp(H / 2 + MARGIN / 2, halfWidth(#metrics()), t)
	return math.floor(2 * half + 0.5), H + 2
end

local function svg(iw, ih)
	-- the image is the island plus the slab side on every edge, so the island stays centered in the bar
	local W, VHI = (iw + 2 * SIDE_X) * U, (ih + 2 * SIDE_Y) * U
	local out = {
		'<svg xmlns="http://www.w3.org/2000/svg" width="' .. W .. '" height="' .. VHI .. '" viewBox="0 0 ' .. W .. " "
			.. VHI .. '" fill="none">',
		"<defs>",
	}
	local cx = W / 2
	local dx, dy = math.cos(math.pi / 6) * VH / 2, math.sin(math.pi / 6) * VH / 2
	gradient(out, "g", cx - dx, VH / 2 - dy, cx + dx, VH / 2 + dy, EDGE_FROM, EDGE_TO)
	gradient(out, "s", cx - dx, VH / 2 - dy, cx + dx, VH / 2 + dy, SIGNAL, SIGNAL)
	out[#out + 1] = "</defs>"
	local x0, y0, w, h = SIDE_X * U, SIDE_Y * U, iw * U, ih * U
	out[#out + 1] = '<rect x="' .. f(x0 + SIDE_X * U) .. '" y="' .. f(y0 + SIDE_Y * U) .. '" width="' .. f(w)
		.. '" height="' .. f(h) .. '" fill="' .. SLAB_SIDE .. '"/>'
	out[#out + 1] = '<rect x="' .. f(x0 + 0.5 * U) .. '" y="' .. f(y0 + 0.5 * U) .. '" width="' .. f(w - U)
		.. '" height="' .. f(h - U) .. '" fill="' .. C.BG_DESKTOP .. '" stroke="' .. QUIET .. '" stroke-width="'
		.. f(U) .. '"/>'
	-- the row draws around the image's vertical center
	out[#out + 1] = '<g transform="translate(0 ' .. f((VHI - VH) / 2) .. ')">'
	drawRow(out, cx, easeInOut(A.compose))
	out[#out + 1] = "</g></svg>"
	return table.concat(out, "\n")
end

local function tooltip()
	local lines = {
		noctalia.formatTime("%A %Y-%m-%d  %H:%M"),
		LADDER[shapeTier()].name .. ": CPU " .. math.floor(stats.cpu + 0.5) .. "%, depth " .. depth() .. ": memory "
			.. math.floor(stats.ram + 0.5) .. "%",
	}
	local mine = myWorkspaces()
	for i, ws in ipairs(mine) do
		if ws.is_active then
			lines[#lines + 1] = "workspace " .. i .. " of " .. #mine
		end
	end
	if battery ~= nil then
		lines[#lines + 1] = "battery " .. battery .. "%" .. (charging and " (charging)" or "")
	end
	if media ~= nil then
		local who = media.artists and media.artists[1] or media.identity
		lines[#lines + 1] = "playing: " .. (media.title or "") .. ((who and who ~= "") and (" - " .. who) or "")
	end
	lines[#lines + 1] = "click: fold · scroll: workspaces · middle: control center · right: launcher"
	return table.concat(lines, "\n")
end

-- Frames -------------------------------------------------------------------------------------

local dir = nil
do
	local runtime = noctalia.getenv("XDG_RUNTIME_DIR")
	if runtime ~= nil and noctalia.mkdirAll(runtime .. "/noctalia-solid") then
		dir = runtime .. "/noctalia-solid" -- tmpfs: frames never touch the disk
	else
		dir = noctalia.pluginDataDir()
	end
end
local lastTooltip = ""

local function draw()
	if dir == nil then
		return
	end
	local iw, ih = islandPx()
	-- Noctalia caches an image by its path and reloads it only when a watch fires: one file,
	-- replaced by a rename so the watch never reads it half written
	local path = dir .. "/solid.svg"
	if noctalia.writeFile(path .. ".tmp", svg(iw, ih)) then
		noctalia.renameFile(path .. ".tmp", path)
	end
	barWidget.setImage(path, true, iw + 2 * SIDE_X, ih + 2 * SIDE_Y)
	local tip = tooltip()
	if tip ~= lastTooltip then
		barWidget.setTooltip(tip)
		lastTooltip = tip
	end
end

-- Advances every animation by dt ms.
local function advance(dt)
	A.yaw = (A.yaw + dt * SPIN) % (TAU * 20) -- the levels turn at different rates: keep the period long
	if A.composeTarget == 0 and A.now >= A.composeUntil then
		A.composeTarget = 1
	end
	if A.compose ~= A.composeTarget then
		local step = dt / (A.composeTarget == 1 and OPEN_MS or CLOSE_MS)
		A.compose = A.composeTarget == 1 and math.min(1, A.compose + step) or math.max(0, A.compose - step)
	end
	local musicTarget = media ~= nil and 1 or 0
	if A.music ~= musicTarget then
		local step = dt / MUSIC_MS
		A.music = musicTarget == 1 and math.min(1, A.music + step) or math.max(0, A.music - step)
	end
	if A.shapeFrom ~= nil and A.now - A.shapeFrom >= SHAPE_MS then
		A.shapeFrom, A.prevTier = nil, nil
	end
	if A.sweepFrom ~= nil and A.now - A.sweepFrom >= SWEEP_MS then
		A.sweepFrom = nil
	end
end

-- Starts the animations a change calls for: a new shape draws in, a new minute sweeps.
local function notice()
	local tier = shapeTier()
	if A.lastTier ~= nil and tier ~= A.lastTier then
		A.prevTier, A.shapeFrom = A.lastTier, A.now
	end
	A.lastTier = tier
	local _, _, m = clockAngles()
	if A.lastMinute ~= nil and m ~= A.lastMinute then
		A.minuteFrom = A.lastMinute / 60 * TAU
		A.sweepFrom = A.now
	end
	A.lastMinute = m
end

local lastTick = nil
local lastSample = -math.huge

local function tick()
	A.now = noctalia.nowMs()
	-- a long gap (suspend, a stalled shell) must not jump the animations
	local dt = lastTick and math.min(A.now - lastTick, 100) or 0
	lastTick = A.now
	if A.now - lastSample >= 1000 then
		sample(0.4)
		lastSample = A.now
	end
	notice()
	advance(dt)
	draw()
end

function update()
	noctalia.setUpdateInterval(FRAME_MS)
	tick()
end

function onAudioSpectrum(valuesCsv, stateCsv)
	local active = string.sub(stateCsv or "", 1, 1) == "1"
	local i = 0
	for v in string.gmatch(valuesCsv or "", "[^,]+") do
		i = i + 1
		local value = active and (tonumber(v) or 0) or 0
		local old = bands[i] or 0
		-- fast attack, slow release: bars jump with a beat and settle
		bands[i] = value > old and value or lerp(old, value, 0.25)
	end
end

function onClick()
	A.now = noctalia.nowMs()
	if A.composeTarget == 0 then
		A.composeTarget = 1 -- a second click unfolds it at once
	else
		A.composeTarget, A.composeUntil = 0, A.now + CLOSE_MS + HOLD_MS
	end
end

function onRightClick()
	noctalia.runAsync({ "noctalia", "msg", "panel-toggle", "launcher" })
end

-- The tiles are drawn, not widgets, so scrolling picks the workspace: down the next, up the last.
function onScroll(axis, steps)
	if axis ~= "vertical" or steps == 0 then
		return
	end
	noctalia.runAsync({ "niri", "msg", "action", steps > 0 and "focus-workspace-down" or "focus-workspace-up" })
end

function onMiddleClick()
	noctalia.runAsync({ "noctalia", "msg", "panel-toggle", "control-center" })
end

noctalia.compositor.subscribe(nil, function(event, data)
	if event == "WorkspacesChanged" then
		workspaces = data.workspaces
	elseif event == "WorkspaceActivated" then
		local output
		for _, ws in ipairs(workspaces) do
			if ws.id == data.id then
				output = ws.output
			end
		end
		for _, ws in ipairs(workspaces) do
			if ws.output == output then
				ws.is_active = ws.id == data.id
			end
			if data.focused then
				ws.is_focused = ws.id == data.id
			end
		end
	elseif event == "WorkspaceUrgencyChanged" then
		for _, ws in ipairs(workspaces) do
			if ws.id == data.id then
				ws.is_urgent = data.urgent
			end
		end
	end
end)
