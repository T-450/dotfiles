--!nonstrict
-- dotfiles/solid:solid, the bar's center island. A wireframe Platonic solid wrapped around an
-- analog clock, after the classic plates of polyhedra nested in their duals (hidden edges dashed),
-- the time on its left and the ISO date over the weekday on its right, flanked by the system as
-- geometry: CPU, MEM and DISK to the left, NET, TEMP and BAT to the right, each a small solid in
-- its own hue turning on its own, whose edges light clockwise with the value (the warning color
-- and a rule past 75%, signal past 90% or under a low battery). The clock's solid takes the
-- active workspace's hue: the bar's ambiance follows the workspace. A click folds the modules into the clock for 6 s; a second click opens them at
-- once. The other islands are the workspaces (workspaces.luau) and Noctalia's own status widgets.
--   CPU load picks the solid (tetrahedron .. dodecahedron; a change draws the new one in), memory
--   nests its duals behind the dial's glass, an urgent workspace or a low battery turns its edges
--   to the palette's signal color, and while a player plays it becomes a stella octangula (two
--   tetrahedra) whose vertices and a ring of spectrum bars move with the sound.
--   With the `motion` setting on (the default) it is slowly alive: the solid turns once in 90 s
--   and each dual turns against its parent, breathing on its own phase.
-- Frames are SVG (librsvg) in the runtime dir (tmpfs): 30 a second only while something animates
-- (a new shape, the minute hand's sweep, music, the fold), 5 a second for the idle turn (it moves under a
-- pixel per frame), one a second with motion off; an unchanged frame is not written.
-- Plain Lua 5.1 syntax on purpose: Luau runs it, and luajit can test it outside the shell.

local P = require("./palette.luau")
local C, SIGNAL, QUIET, EDGE_FROM, EDGE_TO, LABEL = P.C, P.SIGNAL, P.QUIET, P.EDGE_FROM, P.EDGE_TO, P.LABEL

local U = 2 -- SVG units per logical pixel (geometry.luau's)
local H = 32 -- the object's size in px; its island (a bar capsule) is 36 tall
local VH = H * U
local GAP = 6 -- px between the object and the text on each side
local SIDE = 78 -- px of text room on each side (the date), so the object is centered
local SPACE = 8 -- px between the clock's text and the first module
local MODULE_W = 68 -- px per module: its solid, the value and label, the room to the next
local MODULE = 22 -- px: a module's solid
local OPEN_MS, HOLD_MS, CLOSE_MS = 650, 6000, 500
local FONT = "Lilex Nerd Font" -- the shell's font (config.toml [shell] font_family), the terminal's too
local NEST_SCALE, NEST_TWIST = 0.6, 0.45
local SPIN = 2 * math.pi / 90000 -- radians per ms: one slow turn in 90 s
local BREATH = 2 * math.pi / 5200 -- the nested duals breathe once in 5.2 s
local SHAPE_MS, SWEEP_MS, MUSIC_MS = 900, 600, 500
local FAST_MS, IDLE_MS, STILL_MS = 33, 200, 1000
local TAU = 2 * math.pi
local MOTION = noctalia.getConfig("motion") ~= false

local G = require("./geometry.luau")
local clamp, lerp, easeInOut, f, gradient, line = G.clamp, G.lerp, G.easeInOut, G.f, G.gradient, G.line
local tetra, cube, octa, stella, LADDER = G.tetra, G.cube, G.octa, G.stella, G.LADDER

-- The clock island's wireframes: past a gauge's value its edges turn quiet.
local function drawSolid(out, shape, cx, cy, r, yaw, o)
	o.dim = QUIET
	G.wireframe(out, shape, cx, cy, r, yaw, o)
end

-- Signals ----------------------------------------------------------------------------------

local stats = { cpu = 0, ram = 0, netBytes = 0, net = 0 } -- smoothed (disk, temp when known)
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
		stats.netBytes = lerp(stats.netBytes, s.net.rxBytesPerSec + s.net.txBytesPerSec, alpha)
		-- 1 KB/s .. 100 MB/s on a log scale
		stats.net = clamp((math.log(math.max(stats.netBytes, 1)) / math.log(10) - 3) / 5, 0, 1) * 100
		if s.cpu.tempC ~= nil then
			stats.temp = lerp(stats.temp or s.cpu.tempC, s.cpu.tempC, alpha)
		end
	end
	local d = noctalia.diskStats and noctalia.diskStats("/") or nil
	if d ~= nil then
		stats.disk = d.usagePercent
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

-- The ambiance: the active workspace's hue, which the clock's solid takes on.
local function ambient()
	local output = barWidget.outputName()
	for _, ws in ipairs(workspaces) do
		if ws.is_active and (output == nil or ws.output == nil or ws.output == output) then
			return P.hue(P.WORKSPACE[math.min(ws.idx, #P.WORKSPACE)])
		end
	end
	return EDGE_FROM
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
	compose = 1, -- 0 folded (the clock alone) .. 1 the modules out (the default)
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
	out[#out + 1] = '<circle cx="' .. f(cx) .. '" cy="' .. f(cy) .. '" r="' .. f(0.9 * U) .. '" fill="' .. ambient() .. '"/>'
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

local function text(out, x, y, size, content, color, anchor, alpha, extra)
	out[#out + 1] = '<text x="' .. f(x) .. '" y="' .. f(y) .. '" font-family="' .. FONT .. '" font-size="' .. f(size * U)
		.. '" fill="' .. color .. '" fill-opacity="' .. f(alpha) .. '" text-anchor="' .. anchor .. '"' .. (extra or "")
		.. ">" .. content .. "</text>"
end

local function percent(x)
	return string.format("%d%%", math.floor(x + 0.5))
end

-- The modules, left half first (outward from the clock), then the right half.
local function metrics()
	local kb = stats.netBytes / 1024
	local list = {
		{ label = "CPU", shape = LADDER[4].outer, value = stats.cpu, text = percent(stats.cpu) },
		{ label = "MEM", shape = LADDER[5].outer, value = stats.ram, text = percent(stats.ram) },
		{ label = "DISK", shape = cube, value = stats.disk or 0, text = stats.disk and percent(stats.disk) or "-" },
		{ label = "NET", shape = octa, value = stats.net,
			text = kb < 1000 and string.format("%dK", math.floor(kb + 0.5)) or string.format("%.1fM", kb / 1024) },
		{ label = "TEMP", shape = tetra, value = clamp(stats.temp or 0, 0, 100),
			text = stats.temp and string.format("%d°", math.floor(stats.temp + 0.5)) or "-" },
	}
	if battery ~= nil then
		list[#list + 1] = { label = charging and "BAT+" or "BAT", shape = stella, value = battery,
			text = percent(battery), low = battery <= 15 and not charging }
	end
	-- each module in its own hue; past 75% the warning color, past 90% (or a low battery) signal
	for _, m in ipairs(list) do
		local role = P.MODULE[m.label == "BAT+" and "BAT" or m.label]
		local gauge = m.shape ~= stella
		m.warn = m.low or (gauge and m.value >= 90)
		m.high = gauge and m.value >= 75
		m.color = m.warn and SIGNAL or (m.high and P.WARN or (m.label == "BAT+" and P.CHARGE or P.hue(role)))
		m.ink = P.ink(role)
	end
	return list
end

local CLOCK_HALF = H / 2 + GAP + SIDE -- px: the clock alone, center to edge
local MODULES_HALF = SPACE + 3 * MODULE_W -- px: what the modules add to each half

-- The modules at t (0 folded .. 1 out): placed outward from the clock and scaled by t, so they
-- grow out of it and fold back in; a half with fewer modules spreads them over the same width.
local function drawModules(out, cx, cy, t)
	local list = metrics()
	local left = 3
	for i, m in ipairs(list) do
		local side = i <= left and -1 or 1
		local k = i <= left and (i - 1) or (i - left - 1)
		local count = i <= left and left or (#list - left)
		local slot = 3 * MODULE_W / count
		local x0 = cx + side * (CLOCK_HALF + SPACE + k * slot) * U * t -- the module's inner edge
		local lt = easeInOut(clamp(t * 1.3 - k * 0.1, 0, 1))
		if lt > 0.01 then
			-- the solid nearest the clock, the numbers outward of it: the left half mirrors the right
			local sx = x0 + side * (MODULE / 2) * U
			drawSolid(out, m.shape, sx, cy, (MODULE / 2) * U * lerp(0.4, 1, lt),
				(MOTION and A.yaw or math.pi / 4) * (i % 2 == 0 and -1 or 1) + i * 0.7, {
					stroke = m.color, width = U, alpha = lt,
					lit = clamp(m.value / 100, 0, 1),
				})
			local tx = side < 0 and (sx - (MODULE / 2 + 5) * U) or (sx + (MODULE / 2 + 5) * U)
			local anchor = side < 0 and "end" or "start"
			text(out, tx, cy + 2 * U, 14, m.text, C.FG_TEXT, anchor, lt, ' font-weight="bold"')
			text(out, tx, cy + 13 * U, 9, m.label, m.ink, anchor, lt, ' letter-spacing="' .. f(0.5 * U) .. '"')
			if m.high or m.warn then
				-- a rule over the label in the state's color: a line color, too faint for small text
				-- on some palettes
				local w = 18 * U
				out[#out + 1] = '<rect x="' .. f(side < 0 and tx - w or tx) .. '" y="' .. f(cy + 4.5 * U) .. '" width="'
					.. f(w) .. '" height="' .. f(1.5 * U) .. '" fill="' .. m.color .. '" fill-opacity="' .. f(lt) .. '"/>'
			end
		end
	end
end

-- The island's width now, in px: the clock folded, the modules out on both sides.
local function widthPx()
	return 2 * math.floor(CLOCK_HALF + MODULES_HALF * easeInOut(A.compose) + 0.5)
end

-- The image: the modules | the time | the object | the ISO date over the weekday | the modules.
-- The island around it is the bar's capsule, the same as the other islands.
local function svg(width)
	local W = width * U
	local cx, cy = W / 2, VH / 2
	local out = {
		'<svg xmlns="http://www.w3.org/2000/svg" width="' .. W .. '" height="' .. VH .. '" viewBox="0 0 ' .. W .. " "
			.. VH .. '" fill="none">',
		"<defs>",
	}
	-- the edges' gradient runs along the isometric x axis, like niri's focus ring
	local dx, dy = math.cos(math.pi / 6) * VH / 2, math.sin(math.pi / 6) * VH / 2
	local hue = ambient()
	gradient(out, "g", cx - dx, cy - dy, cx + dx, cy + dy, hue, P.mix(hue, EDGE_TO, 0.5))
	gradient(out, "s", cx - dx, cy - dy, cx + dx, cy + dy, SIGNAL, SIGNAL)
	out[#out + 1] = "</defs>"
	drawObject(out, cx, cy)
	local gap = (H / 2 + GAP) * U
	text(out, cx - gap, cy + 8 * U, 22, noctalia.formatTime("%H:%M"), C.FG_TEXT, "end", 1, ' font-weight="bold"')
	text(out, cx + gap, cy - 1 * U, 13, noctalia.formatTime("%Y-%m-%d"), C.FG_TEXT, "start", 1, ' font-weight="bold"')
	text(out, cx + gap, cy + 12 * U, 11, string.upper(noctalia.formatTime("%A")), LABEL, "start", 1,
		' letter-spacing="' .. f(0.5 * U) .. '"')
	drawModules(out, cx, cy, easeInOut(A.compose))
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
	lines[#lines + 1] = "click: fold the modules · middle: control center · right: launcher"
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
	local width = widthPx()
	local frame = svg(width)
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
	barWidget.setImage(path, true, width, H)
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
	return A.shapeFrom ~= nil or A.sweepFrom ~= nil or A.music > 0 or A.compose ~= A.composeTarget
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
	A.now = noctalia.nowMs()
	if A.composeTarget == 0 then
		A.composeTarget = 1 -- a second click opens them at once
	else
		A.composeTarget, A.composeUntil = 0, A.now + CLOSE_MS + HOLD_MS
	end
	noctalia.setUpdateInterval(FAST_MS)
end

function onMiddleClick()
	noctalia.runAsync({ "noctalia", "msg", "panel-toggle", "control-center" })
end

function onRightClick()
	noctalia.runAsync({ "noctalia", "msg", "panel-toggle", "launcher" })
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
		end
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
