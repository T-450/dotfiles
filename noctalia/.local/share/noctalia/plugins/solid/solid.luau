--!nonstrict
-- dotfiles/solid:solid, the bar's center island. A wireframe Platonic solid wrapped around an
-- analog clock, after the classic plates of polyhedra nested in their duals (hidden edges dashed),
-- with the time on its left and the ISO date over the weekday on its right. The other islands are
-- the workspaces (workspaces.luau) and Noctalia's own status widgets (config.toml).
--   CPU load picks the solid (tetrahedron .. dodecahedron; a change draws the new one in), memory
--   nests its duals behind the dial's glass, an urgent workspace or a low battery turns its edges
--   to the palette's signal color, and while a player plays it becomes a stella octangula (two
--   tetrahedra) whose vertices and a ring of spectrum bars move with the sound.
--   With the `motion` setting on (the default) it is slowly alive: the solid turns once in 90 s
--   and each dual turns against its parent, breathing on its own phase.
-- Frames are SVG (librsvg) in the runtime dir (tmpfs): 30 a second only while something animates
-- (a new shape, the minute hand's sweep, music), 5 a second for the idle turn (it moves under a
-- pixel per frame), one a second with motion off; an unchanged frame is not written.
-- Plain Lua 5.1 syntax on purpose: Luau runs it, and luajit can test it outside the shell.

local P = require("./palette.luau")
local C, SIGNAL, QUIET, EDGE_FROM, EDGE_TO, LABEL = P.C, P.SIGNAL, P.QUIET, P.EDGE_FROM, P.EDGE_TO, P.LABEL

local PHI = (1 + math.sqrt(5)) / 2
local U = 2 -- SVG units per logical pixel
local H = 36 -- the object's size in px; its island (a bar capsule) is 42 tall
local VH = H * U
local GAP = 8 -- px between the object and the text on each side
local SIDE = 80 -- px of text room on each side, the same both ways, so the object is centered
local FONT = "IBM Plex Mono" -- the shell's font (config.toml [shell] font_family)
local ISO_PITCH = math.atan(1 / math.sqrt(2)) -- the isometric view: 35.26 degrees down
local NEST_SCALE, NEST_TWIST = 0.6, 0.45
local SPIN = 2 * math.pi / 90000 -- radians per ms: one slow turn in 90 s
local BREATH = 2 * math.pi / 5200 -- the nested duals breathe once in 5.2 s
local SHAPE_MS, SWEEP_MS, MUSIC_MS = 900, 600, 500
local FAST_MS, IDLE_MS, STILL_MS = 33, 200, 1000
local TAU = 2 * math.pi
local MOTION = noctalia.getConfig("motion") ~= false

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

-- Signals ----------------------------------------------------------------------------------

local stats = { cpu = 0, ram = 0 } -- smoothed
local battery, charging = nil, false
local workspaces = {}
local media = nil -- the playing MPRIS player, or nil
local bands = {} -- spectrum, 0..1 each

local function trim(s)
	return (string.gsub(string.gsub(s, "^%s+", ""), "%s+$", ""))
end

local function sample(alpha)
	local s = noctalia.systemStats()
	if s ~= nil then
		-- smoothed, so the solid does not flicker between two shapes at a threshold
		stats.cpu = lerp(stats.cpu, s.cpu.usagePercent, alpha)
		stats.ram = lerp(stats.ram, s.ram.usagePercent, alpha)
	end
	local cap = noctalia.readFile("/sys/class/power_supply/BAT0/capacity")
	local status = noctalia.readFile("/sys/class/power_supply/BAT0/status") or ""
	battery = cap and tonumber(trim(cap)) or nil
	charging = trim(status) ~= "Discharging"
	local m = noctalia.mediaPlayer and noctalia.mediaPlayer() or nil
	media = (m ~= nil and m.status == "Playing") and m or nil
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
	local output = barWidget.outputName()
	for _, ws in ipairs(workspaces) do
		if ws.is_urgent and (output == nil or ws.output == nil or ws.output == output) then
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

local function line(out, x1, y1, x2, y2, stroke, width, alpha, extra)
	out[#out + 1] = '<line x1="' .. f(x1) .. '" y1="' .. f(y1) .. '" x2="' .. f(x2) .. '" y2="' .. f(y2)
		.. '" stroke="' .. stroke .. '" stroke-width="' .. f(width) .. '" stroke-opacity="' .. f(alpha)
		.. '" stroke-linecap="round"' .. (extra or "") .. "/>"
end

-- One wireframe; every stroke is at least a pixel wide, so anti-aliasing never thins it below its
-- contrast. o: stroke, width, alpha, draw (0..1: edges draw in clockwise from twelve, in an order
-- taken from the unturned solid, so it holds still while the solid turns), pulse (vertex index ->
-- radius factor).
local function drawSolid(out, shape, cx, cy, r, yaw, o)
	if o.alpha <= 0.01 then
		return
	end
	local pts = {}
	for i, v in ipairs(shape.v) do
		local x, y, z = project(v, yaw)
		local k = o.pulse and o.pulse(i) or 1
		pts[i] = { cx + x * r * k, cy - y * r * k, z }
	end
	local edges = shape.e
	if o.draw ~= nil then
		edges = {}
		for k, e in ipairs(shape.e) do
			local ax, ay = project(shape.v[e[1]], 0)
			local bx, by = project(shape.v[e[2]], 0)
			edges[k] = { e[1], e[2], t = (math.pi / 2 - angle((ax + bx) / 2, (ay + by) / 2)) % TAU }
		end
		table.sort(edges, function(a, b)
			return a.t < b.t
		end)
	end
	local width = math.max(o.width, U)
	for k, e in ipairs(edges) do
		local a, b = pts[e[1]], pts[e[2]]
		local p = o.draw == nil and 1 or clamp(o.draw * 1.6 - (k - 1) / #edges * 0.6, 0, 1)
		if p > 0 then
			local hidden = (a[3] + b[3]) / 2 < 0
			line(out, a[1], a[2], lerp(a[1], b[1], p), lerp(a[2], b[2], p), o.stroke, width, o.alpha,
				hidden and (' stroke-dasharray="' .. f(1.6 * U) .. " " .. f(1.6 * U) .. '"') or nil)
		end
	end
end

-- The dial the solid wraps: tinted glass over the duals turning behind it, and 12 ticks.
local function drawDial(out, cx, cy, rad)
	out[#out + 1] = '<circle cx="' .. f(cx) .. '" cy="' .. f(cy) .. '" r="' .. f(rad) .. '" fill="' .. C.BG_SURFACE
		.. '" fill-opacity="0.82" stroke="' .. QUIET .. '" stroke-width="' .. f(U) .. '"/>'
	for i = 0, 11 do
		local a = i / 12 * TAU
		local major = i % 3 == 0
		local r1, r2 = rad * (major and 0.62 or 0.78), rad * 0.9
		line(out, cx + math.sin(a) * r1, cy - math.cos(a) * r1, cx + math.sin(a) * r2, cy - math.cos(a) * r2,
			major and C.FG_TEXT or QUIET, (major and 1.2 or 1) * U, 1)
	end
end

-- The hands, each over a halo in the dial's color so it reads over the duals.
local function drawHands(out, cx, cy, rad, hourA, minuteA)
	local function hand(a, len, width, color)
		local x1, y1 = cx - math.sin(a) * rad * 0.12, cy + math.cos(a) * rad * 0.12
		local x2, y2 = cx + math.sin(a) * len, cy - math.cos(a) * len
		line(out, x1, y1, x2, y2, C.BG_SURFACE, width + 1.6 * U, 1)
		line(out, x1, y1, x2, y2, color, width, 1)
	end
	hand(hourA, rad * 0.5, 1.4 * U, C.FG_TEXT)
	hand(minuteA, rad * 0.8, 1 * U, C.FG_TEXT)
	out[#out + 1] = '<circle cx="' .. f(cx) .. '" cy="' .. f(cy) .. '" r="' .. f(0.9 * U) .. '" fill="' .. EDGE_FROM .. '"/>'
end

-- The spectrum as a ring of bars around the dial.
local function drawSpectrum(out, cx, cy, rad, amount)
	local n = #bands
	if n == 0 or amount <= 0.01 then
		return
	end
	for i = 1, n do
		local a = (i - 0.5) / n * TAU
		local len = (0.6 + clamp(bands[i], 0, 1) * 5) * U * amount
		local r1 = rad + 0.9 * U
		line(out, cx + math.sin(a) * r1, cy - math.cos(a) * r1, cx + math.sin(a) * (r1 + len),
			cy - math.cos(a) * (r1 + len), "url(#g)", U, amount)
	end
end

local function drawObject(out, cx, cy)
	local r = (H / 2 - 1) * U
	local rad = r * 0.5
	local tier = LADDER[shapeTier()]
	local edge = alarm() and "url(#s)" or "url(#g)"
	local music = easeInOut(A.music)
	local yaw = A.yaw
	local shapeDraw = nil
	if A.shapeFrom ~= nil then
		shapeDraw = easeInOut(clamp((A.now - A.shapeFrom) / SHAPE_MS, 0, 1))
		-- the outgoing shape fades while the new one draws in
		drawSolid(out, LADDER[A.prevTier].outer, cx, cy, r, yaw, {
			stroke = edge, width = 1.1 * U, alpha = (1 - music) * (1 - shapeDraw),
		})
	end
	local levels = music < 1 and depth() or 0
	for level = 0, levels - 1 do
		local shape = level % 2 == 0 and tier.outer or tier.dual
		-- alive: each dual turns against its parent and breathes on its own phase
		local dir = level % 2 == 0 and 1 or -1
		local breath = 1 + ((MOTION and level > 0) and 0.06 * math.sin(A.now * BREATH + level * 1.7) or 0)
		drawSolid(out, shape, cx, cy, r * NEST_SCALE ^ level * breath, dir * yaw * (1 + 0.35 * level) + level * NEST_TWIST, {
			stroke = level == 0 and edge or QUIET, width = (level == 0 and 1.1 or 1) * U,
			alpha = 1 - music, draw = shapeDraw,
		})
	end
	drawDial(out, cx, cy, rad)
	drawSolid(out, stella, cx, cy, r * 0.98, yaw * 1.6, {
		stroke = edge, width = 1.1 * U, alpha = music,
		pulse = function(i)
			local b = bands[1 + math.floor((i - 1) / 8 * math.max(#bands, 1))] or 0
			return 0.8 + 0.32 * clamp(b, 0, 1)
		end,
	})
	drawSpectrum(out, cx, cy, rad, music)
	local hourA, minuteA = clockAngles()
	if A.sweepFrom ~= nil then
		local t = easeInOut(clamp((A.now - A.sweepFrom) / SWEEP_MS, 0, 1))
		local from = A.minuteFrom
		if minuteA < from then
			from = from - TAU -- 59 -> 0 sweeps forward
		end
		minuteA = lerp(from, minuteA, t)
	end
	drawHands(out, cx, cy, rad, hourA, minuteA)
end

local function text(out, x, y, size, content, color, anchor, extra)
	out[#out + 1] = '<text x="' .. f(x) .. '" y="' .. f(y) .. '" font-family="' .. FONT .. '" font-size="' .. f(size * U)
		.. '" fill="' .. color .. '" text-anchor="' .. anchor .. '"' .. (extra or "") .. ">" .. content .. "</text>"
end

-- The image: the time | the object | the ISO date over the weekday. The island around it is the
-- bar's capsule, the same as the other islands.
local WIDTH = H + 2 * (GAP + SIDE)

local function svg()
	local W = WIDTH * U
	local cx, cy = W / 2, VH / 2
	local out = {
		'<svg xmlns="http://www.w3.org/2000/svg" width="' .. W .. '" height="' .. VH .. '" viewBox="0 0 ' .. W .. " "
			.. VH .. '" fill="none">',
		"<defs>",
	}
	-- the edges' gradient runs along the isometric x axis, like niri's focus ring
	local dx, dy = math.cos(math.pi / 6) * VH / 2, math.sin(math.pi / 6) * VH / 2
	gradient(out, "g", cx - dx, cy - dy, cx + dx, cy + dy, EDGE_FROM, EDGE_TO)
	gradient(out, "s", cx - dx, cy - dy, cx + dx, cy + dy, SIGNAL, SIGNAL)
	out[#out + 1] = "</defs>"
	drawObject(out, cx, cy)
	local gap = (H / 2 + GAP) * U
	text(out, cx - gap, cy + 7 * U, 20, noctalia.formatTime("%H:%M"), C.FG_TEXT, "end", ' font-weight="bold"')
	text(out, cx + gap, cy - 1 * U, 13, noctalia.formatTime("%Y-%m-%d"), C.FG_TEXT, "start", ' font-weight="bold"')
	text(out, cx + gap, cy + 12 * U, 11, string.upper(noctalia.formatTime("%A")), LABEL, "start",
		' letter-spacing="' .. f(0.5 * U) .. '"')
	out[#out + 1] = "</svg>"
	return table.concat(out, "\n")
end

local function tooltip()
	local lines = {
		noctalia.formatTime("%A %Y-%m-%d  %H:%M"),
		LADDER[shapeTier()].name .. ": CPU " .. math.floor(stats.cpu + 0.5) .. "%",
		depth() .. " nested: memory " .. math.floor(stats.ram + 0.5) .. "%",
	}
	if media ~= nil then
		local who = media.artists and media.artists[1] or media.identity
		lines[#lines + 1] = "playing: " .. (media.title or "") .. ((who and who ~= "") and (" - " .. who) or "")
	end
	lines[#lines + 1] = "click: control center · right click: launcher"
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
	if dir ~= nil then
		for _, old in ipairs({ "solid-0.svg", "solid-1.svg", "solid.svg" }) do -- earlier versions' frames
			noctalia.removeFile(dir .. "/" .. old)
		end
	end
end
local lastTooltip, lastSvg = "", ""

local function draw()
	if dir == nil then
		return
	end
	local frame = svg()
	if frame == lastSvg then
		return
	end
	lastSvg = frame
	-- Noctalia caches an image by its path and reloads it only when a watch fires: one file per
	-- bar (per output), replaced by a rename so the watch never reads it half written
	local path = dir .. "/solid-" .. (barWidget.outputName() or "bar") .. ".svg"
	if noctalia.writeFile(path .. ".tmp", frame) then
		noctalia.renameFile(path .. ".tmp", path)
	end
	barWidget.setImage(path, true, WIDTH, H)
	local tip = tooltip()
	if tip ~= lastTooltip then
		barWidget.setTooltip(tip)
		lastTooltip = tip
	end
end

-- Advances every animation by dt ms; true while one needs the full frame rate.
local function advance(dt)
	if MOTION then
		A.yaw = (A.yaw + dt * SPIN) % (TAU * 20) -- the levels turn at different rates: keep the period long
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
	return A.shapeFrom ~= nil or A.sweepFrom ~= nil or A.music > 0
end

-- Starts the animations a change calls for: a new shape draws in, a new minute sweeps.
local function notice()
	local tier = shapeTier()
	if MOTION and A.lastTier ~= nil and tier ~= A.lastTier then
		A.prevTier, A.shapeFrom = A.lastTier, A.now
	end
	A.lastTier = tier
	local _, _, m = clockAngles()
	if MOTION and A.lastMinute ~= nil and m ~= A.lastMinute then
		A.minuteFrom = A.lastMinute / 60 * TAU
		A.sweepFrom = A.now
	end
	A.lastMinute = m
end

local lastTick = nil
local lastSample = -math.huge

function update()
	A.now = noctalia.nowMs()
	-- a long gap (suspend, a stalled shell) must not jump the animations
	local dt = lastTick and math.min(A.now - lastTick, 250) or 0
	lastTick = A.now
	if A.now - lastSample >= 2000 then
		sample(0.4)
		lastSample = A.now
	end
	notice()
	local busy = advance(dt)
	draw()
	noctalia.setUpdateInterval(busy and FAST_MS or (MOTION and IDLE_MS or STILL_MS))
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
	noctalia.runAsync({ "noctalia", "msg", "panel-toggle", "control-center" })
end

function onRightClick()
	noctalia.runAsync({ "noctalia", "msg", "panel-toggle", "launcher" })
end

noctalia.compositor.subscribe(nil, function(event, data)
	if event == "WorkspacesChanged" then
		workspaces = data.workspaces
	elseif event == "reset" then
		workspaces = {} -- the compositor's fresh snapshot follows
	elseif event == "WorkspaceUrgencyChanged" then
		for _, ws in ipairs(workspaces) do
			if ws.id == data.id then
				ws.is_urgent = data.urgent
			end
		end
	end
end)
