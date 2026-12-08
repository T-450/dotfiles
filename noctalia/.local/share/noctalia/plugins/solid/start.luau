--!nonstrict
-- dotfiles/solid:start, "Geometry Architect": the start menu at the head of the workspaces island.
-- The Arch logo's A (a triangle with an arch cut from its base) as a solid in the clock island's
-- language: extruded, drawn as a wireframe over its back face, dashed in the quiet color, in the
-- gradient of the active workspace's hue (the bar's ambiance, as the clock's solid). Hovering turns it to show its depth; a click opens the launcher, a
-- right click the session menu.
-- The frames are images written the first time they show (see workspaces.luau); it ticks only
-- while it turns.
-- Plain Lua 5.1 syntax on purpose: Luau runs it, and luajit can test it outside the shell.

local P = require("./palette.luau")
local G = require("./geometry.luau")
local QUIET, EDGE_TO = P.QUIET, P.EDGE_TO
local U = G.U

local W, H = 30, 30 -- px
local R = 13 -- px: the A's half height
local FRAMES = 8 -- the hover turn, at 30 a second
local FRAME_MS, REST_MS = 33, 60000
local REST_YAW, HOVER_YAW = -0.35, 0.55

-- The A's outline, counterclockwise from the apex, in a unit box (y up): the outer triangle and
-- the arch cut from its base between the two feet.
local OUTLINE = {
	{ 0, 1 },
	{ -0.84, -0.92 },
	{ -0.34, -0.92 },
	{ -0.25, -0.62 },
	{ -0.12, -0.44 },
	{ 0, -0.39 },
	{ 0.12, -0.44 },
	{ 0.25, -0.62 },
	{ 0.34, -0.92 },
	{ 0.84, -0.92 },
}

-- Extruded: the back face, the front face, and depth edges at the A's corners only (the apex,
-- the four feet, the arch's crown), so it reads at 30 px. The back face is drawn quiet, apart.
local DEPTH = 0.28
local CORNERS = { 1, 2, 3, 6, 9, 10 }

local function face(z)
	local v, e = {}, {}
	for i, p in ipairs(OUTLINE) do
		v[i] = { p[1], p[2], z }
		e[i] = { i, i % #OUTLINE + 1 }
	end
	return { v = v, e = e }
end

local back = face(-DEPTH)
local front = face(DEPTH)
do
	local n = #OUTLINE
	for i, p in ipairs(OUTLINE) do
		front.v[n + i] = { p[1], p[2], -DEPTH }
	end
	for _, i in ipairs(CORNERS) do
		front.e[#front.e + 1] = { i, n + i }
	end
end

-- s: the active workspace's slot, whose hue (palette.luau) the A takes, as the clock does
local function frame(yaw, s)
	local cx, cy = W / 2 * U, H / 2 * U
	local out = {}
	local hue = P.hue(P.WORKSPACE[s])
	G.gradient(out, "g", cx - R * U, cy - R * U, cx + R * U, cy + R * U, hue, P.mix(hue, EDGE_TO, 0.5))
	local defs = out[1]
	out = {}
	G.wireframe(out, back, cx, cy + 1 * U, R * U, yaw, { stroke = QUIET, width = U, alpha = 1, dashed = true })
	G.wireframe(out, front, cx, cy + 1 * U, R * U, yaw, { stroke = "url(#g)", width = U, alpha = 1, flat = true })
	return '<svg xmlns="http://www.w3.org/2000/svg" width="' .. W * U .. '" height="' .. H * U .. '" viewBox="0 0 '
		.. W * U .. " " .. H * U .. '" fill="none"><defs>' .. defs .. "</defs>" .. table.concat(out) .. "</svg>"
end

local dir = nil
do
	local runtime = noctalia.getenv("XDG_RUNTIME_DIR")
	dir = runtime ~= nil and noctalia.mkdirAll(runtime .. "/noctalia-solid") and (runtime .. "/noctalia-solid")
		or noctalia.pluginDataDir()
end
local written = {}

-- k: 0 at rest .. FRAMES turned
local function path(k, s)
	local key = s .. "-" .. k
	if written[key] == nil then
		local file = dir .. "/start-" .. key .. ".svg"
		noctalia.writeFile(file, frame(G.lerp(REST_YAW, HOVER_YAW, G.easeInOut(k / FRAMES)), s))
		written[key] = file
	end
	return written[key]
end

local k, target = 0, 0
local slot = 1 -- the active workspace's, as the workspaces widget counts them
local shown = nil
local workspaces = {}

local function render()
	local file = path(k, slot)
	if file == shown then
		return
	end
	shown = file
	barWidget.render(ui.image({
		key = "start",
		path = file,
		width = W,
		height = H,
		tooltip = "Geometry Architect\nclick: launcher · right click: session",
	}))
end

function update()
	if k ~= target then
		k = k + (target > k and 1 or -1)
	end
	render()
	noctalia.setUpdateInterval(k ~= target and FRAME_MS or REST_MS)
end

function onHover(entered)
	target = entered and FRAMES or 0
	update()
end

function onClick()
	noctalia.runAsync({ "noctalia", "msg", "panel-toggle", "launcher" })
end

function onRightClick()
	noctalia.runAsync({ "noctalia", "msg", "panel-toggle", "session" })
end

local function active()
	local output = barWidget.outputName()
	for _, ws in ipairs(workspaces) do
		if ws.is_active and (output == nil or ws.output == nil or ws.output == output) then
			return math.min(ws.idx, #P.WORKSPACE)
		end
	end
	return slot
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
	else
		return
	end
	slot = active()
	render()
end)
