--!nonstrict
-- dotfiles/solid: the whole bar is one wireframe Platonic solid, after the classic plates of
-- polyhedra nested in their duals (white edges on black, hidden edges dashed). The object is
-- the readout:
--   CPU load        which solid: tetrahedron, cube, octahedron, icosahedron, dodecahedron
--   memory          how deep it nests: each level is the dual inside, smaller and turned
--   the clock       it turns once an hour about its vertical axis (a minute hand)
--   workspaces      its front vertices, left to right; the focused one lit in the accent
--   attention       an urgent workspace or a low battery turns its edges to the signal color
-- The numbers are in the tooltip. Click: control center; right click: launcher.
-- Colors are the palette's (~/.config/theme/colors.sh), so `theme set` restyles it.

local PHI = (1 + math.sqrt(5)) / 2
local VIEW = 64 -- SVG units, drawn at PX logical pixels
local PX = 30
local ISO_PITCH = math.atan(1 / math.sqrt(2)) -- the isometric view: 35.26 degrees down
local NEST_SCALE = 0.6
local NEST_TWIST = 0.45 -- radians each nested level turns against its parent

-- Geometry ------------------------------------------------------------------------------

type Vec = { number }
type Solid = { v: { Vec }, e: { { number } } }

local function dist(a: Vec, b: Vec): number
	return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
end

-- Every sign combination of each template point, without the duplicates zeros make.
local function expand(templates: { Vec }): { Vec }
	local out, seen = {}, {}
	for _, t in templates do
		for sx = -1, 1, 2 do
			for sy = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local p = { t[1] * sx + 0, t[2] * sy + 0, t[3] * sz + 0 }
					local key = string.format("%.4f %.4f %.4f", p[1], p[2], p[3])
					if not seen[key] then
						seen[key] = true
						table.insert(out, p)
					end
				end
			end
		end
	end
	return out
end

-- Scaled to a unit circumradius; the edges join the nearest vertex pairs.
local function solid(points: { Vec }): Solid
	local r = 0
	for _, p in points do
		r = math.max(r, math.sqrt(p[1] ^ 2 + p[2] ^ 2 + p[3] ^ 2))
	end
	local v = {}
	for i, p in points do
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
				table.insert(e, { i, j })
			end
		end
	end
	return { v = v, e = e }
end

local tetra = solid({ { 1, 1, 1 }, { 1, -1, -1 }, { -1, 1, -1 }, { -1, -1, 1 } })
local tetraDual = solid({ { -1, -1, -1 }, { -1, 1, 1 }, { 1, -1, 1 }, { 1, 1, -1 } })
local cube = solid(expand({ { 1, 1, 1 } }))
local octa = solid(expand({ { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }))
local icosa = solid(expand({ { 0, 1, PHI }, { 1, PHI, 0 }, { PHI, 0, 1 } }))
local dodeca = solid(expand({ { 1, 1, 1 }, { 0, 1 / PHI, PHI }, { 1 / PHI, PHI, 0 }, { PHI, 0, 1 / PHI } }))

-- The load ladder, fewest faces first, each with the dual it nests.
local LADDER = {
	{ name = "tetrahedron", outer = tetra, dual = tetraDual },
	{ name = "cube", outer = cube, dual = octa },
	{ name = "octahedron", outer = octa, dual = cube },
	{ name = "icosahedron", outer = icosa, dual = dodeca },
	{ name = "dodecahedron", outer = dodeca, dual = icosa },
}

-- Rotate about the vertical axis by yaw, then tip toward the viewer by the iso pitch; +z faces us.
local function project(p: Vec, yaw: number): (number, number, number)
	local cy, sy, cp, sp = math.cos(yaw), math.sin(yaw), math.cos(ISO_PITCH), math.sin(ISO_PITCH)
	local x = p[1] * cy + p[3] * sy
	local z = -p[1] * sy + p[3] * cy
	local y = p[2] * cp - z * sp
	z = p[2] * sp + z * cp
	return x, y, z
end

-- Signals ---------------------------------------------------------------------------------

local colors: { [string]: string } = {}
local function loadColors()
	local text = noctalia.readFile(noctalia.expandPath("~/.config/theme/colors.sh")) or ""
	for key, hex in string.gmatch(text, 'THEME_([%u_]+)="(#%x+)"') do
		colors[key] = hex
	end
end
loadColors()

local function color(key: string, fallback: string): string
	return colors[key] or fallback
end

local cpu, ram = 0, 0 -- smoothed percentages
local battery: number?, charging = nil, false
local workspaces: { any } = {}

local function readBattery()
	local cap = noctalia.readFile("/sys/class/power_supply/BAT0/capacity")
	local status = noctalia.readFile("/sys/class/power_supply/BAT0/status") or ""
	battery = cap and tonumber(noctalia.string.trim(cap)) or nil
	charging = noctalia.string.trim(status) ~= "Discharging"
end

local function sampleStats()
	local s = noctalia.systemStats()
	if s == nil then
		return
	end
	-- smoothed, so the solid does not flicker between two shapes at a threshold
	cpu += (s.cpu.usagePercent - cpu) * 0.3
	ram += (s.ram.usagePercent - ram) * 0.3
end

-- Workspaces of this bar's output, in niri's order.
local function myWorkspaces(): { any }
	local output = barWidget.outputName()
	local mine = {}
	for _, ws in workspaces do
		if output == nil or ws.output == nil or ws.output == output then
			table.insert(mine, ws)
		end
	end
	table.sort(mine, function(a, b)
		return a.idx < b.idx
	end)
	return mine
end

local refresh: (() -> ())? = nil -- set below, once draw() exists

noctalia.compositor.subscribe(nil, function(event: string, data: any)
	if event == "WorkspacesChanged" then
		workspaces = data.workspaces
	elseif event == "WorkspaceActivated" then
		local output
		for _, ws in workspaces do
			if ws.id == data.id then
				output = ws.output
			end
		end
		for _, ws in workspaces do
			if ws.output == output then
				ws.is_active = ws.id == data.id
			end
			if data.focused then
				ws.is_focused = ws.id == data.id
			end
		end
	elseif event == "WorkspaceUrgencyChanged" then
		for _, ws in workspaces do
			if ws.id == data.id then
				ws.is_urgent = data.urgent
			end
		end
	elseif event == "reset" then
		workspaces = {}
	end
	if refresh ~= nil then
		refresh()
	end
end)

-- Drawing ---------------------------------------------------------------------------------

local function tierOf(percent: number, steps: { number }): number
	local t = 1
	for i, bound in steps do
		if percent >= bound then
			t = i + 1
		end
	end
	return t
end

local function shapeTier(): number
	return tierOf(cpu, { 15, 35, 55, 75 })
end

local function depth(): number
	return tierOf(ram, { 40, 60, 80 })
end

local function alarm(): boolean
	for _, ws in myWorkspaces() do
		if ws.is_urgent then
			return true
		end
	end
	return battery ~= nil and battery <= 15 and not charging
end

local function fmt(n: number): string
	return string.format("%.2f", n)
end

local function svg(yaw: number): string
	local tier = LADDER[shapeTier()]
	local edge = alarm() and color("SIGNAL", "#e2231a") or color("ACCENT", "#a8c7fa")
	local quiet = color("FG_MUTED", "#808080")
	local c, r = VIEW / 2, VIEW * 0.45
	local out = {
		`<svg xmlns="http://www.w3.org/2000/svg" width="{VIEW}" height="{VIEW}" viewBox="0 0 {VIEW} {VIEW}" `
			.. `fill="none" stroke-linecap="round">`,
	}
	local outerPoints = {}
	for level = 0, depth() - 1 do
		local shape = level % 2 == 0 and tier.outer or tier.dual
		local scale = r * NEST_SCALE ^ level
		local turn = yaw + level * NEST_TWIST
		local pts = {}
		for i, v in shape.v do
			local x, y, z = project(v, turn)
			pts[i] = { c + x * scale, c - y * scale, z }
		end
		if level == 0 then
			outerPoints = pts
		end
		local stroke = level == 0 and edge or quiet
		local width = level == 0 and 2.2 or 1.4
		for _, e in shape.e do
			local a, b = pts[e[1]], pts[e[2]]
			local hidden = (a[3] + b[3]) / 2 < 0
			table.insert(
				out,
				`<line x1="{fmt(a[1])}" y1="{fmt(a[2])}" x2="{fmt(b[1])}" y2="{fmt(b[2])}" stroke="{stroke}" `
					.. `stroke-width="{width}"`
					.. (hidden and ` stroke-dasharray="2.5 3" stroke-opacity="0.45"/>` or `/>`)
			)
		end
	end
	-- workspaces: the front vertices of the outer solid, left to right
	-- (all of its vertices when there are more workspaces than front ones: a tetrahedron shows three)
	local mine = myWorkspaces()
	local front = {}
	for _, p in outerPoints do
		if p[3] >= 0 then
			table.insert(front, p)
		end
	end
	if #mine > #front then
		front = table.clone(outerPoints)
	end
	table.sort(front, function(a, b)
		return a[1] < b[1]
	end)
	for i, ws in mine do
		local p = front[i]
		if p == nil then
			break
		end
		local fill = ws.is_urgent and color("SIGNAL", "#e2231a")
			or ws.is_active and color("ACCENT", "#a8c7fa")
			or quiet
		local size = ws.is_active and 4.2 or 2.4
		table.insert(out, `<circle cx="{fmt(p[1])}" cy="{fmt(p[2])}" r="{size}" fill="{fill}"/>`)
	end
	table.insert(out, "</svg>")
	return table.concat(out, "\n")
end

local function tooltip(): string
	local lines = {
		noctalia.formatTime("%A %Y-%m-%d  %H:%M"),
		`{LADDER[shapeTier()].name}: CPU {math.floor(cpu + 0.5)}%, depth {depth()}: memory {math.floor(ram + 0.5)}%`,
	}
	local mine = myWorkspaces()
	for i, ws in mine do
		if ws.is_active then
			table.insert(lines, `workspace {i} of {#mine}`)
		end
	end
	if battery ~= nil then
		table.insert(lines, `battery {battery}%{charging and " (charging)" or ""}`)
	end
	return table.concat(lines, "\n")
end

-- Frames ----------------------------------------------------------------------------------

local dataDir = noctalia.pluginDataDir()
local frame = 0
local spinFrom: number? = nil -- nowMs when a shape change started its quarter turn
local lastKey = ""
local SPIN_MS = 450

local function hourAngle(): number
	local minute = tonumber(noctalia.formatTime("%M")) or 0
	local second = tonumber(noctalia.formatTime("%S")) or 0
	return math.pi / 4 + (minute * 60 + second) / 3600 * 2 * math.pi
end

local function draw()
	if dataDir == nil then
		return
	end
	local yaw = hourAngle()
	if spinFrom ~= nil then
		local t = math.min(1, (noctalia.nowMs() - spinFrom) / SPIN_MS)
		yaw += (1 - (1 - t) ^ 3) * math.pi / 2 -- ease out: the new shape settles into place
		if t >= 1 then
			spinFrom = nil
		end
	end
	-- two files in turn: the image never reads one half written
	frame = 1 - frame
	local path = `{dataDir}/solid-{frame}.svg`
	noctalia.writeFile(path, svg(yaw))
	barWidget.setImage(path, false, PX, PX)
	barWidget.setTooltip(tooltip())
end

local lastShape, lastView = "", ""

-- Redraws when what the solid shows changed: a new shape or depth turns it a quarter first.
refresh = function()
	local shape = `{shapeTier()} {depth()}`
	local mine = myWorkspaces()
	local active = 0
	for i, ws in mine do
		if ws.is_active then
			active = i
		end
	end
	local view = `{shape} {alarm()} {#mine} {active} {noctalia.formatTime("%M")}`
	if lastShape ~= "" and shape ~= lastShape then
		spinFrom = noctalia.nowMs()
	end
	lastShape = shape
	if view ~= lastView or spinFrom ~= nil then
		lastView = view
		draw()
	end
end

-- Every 2 s at rest (the stats sample rate); 30 frames a second only while it turns.
function update()
	if spinFrom == nil then
		sampleStats()
		readBattery()
	end
	refresh()
	noctalia.setUpdateInterval(spinFrom ~= nil and 33 or 2000)
end

function onClick()
	noctalia.runAsync({ "noctalia", "msg", "panel-toggle", "control-center" })
end

function onRightClick()
	noctalia.runAsync({ "noctalia", "msg", "panel-toggle", "launcher" })
end
