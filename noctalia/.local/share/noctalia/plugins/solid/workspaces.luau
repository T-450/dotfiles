--!nonstrict
-- dotfiles/solid:workspaces, the bar's left island: a slot for each workspace of this bar's
-- output that niri keeps (the named ones, config.kdl) or that is in use, each its own solid from
-- the clock island's ladder (1 tetrahedron, 2 cube, 3 octahedron, 4 icosahedron, 5 dodecahedron,
-- further ones the stella octangula), each in its own hue. The others rest small, without their
-- far edges: in their hue with windows, dashed in the quiet color when empty, signal when urgent;
-- the active one stands full size in its hue's gradient. Switching plays the move between: the
-- new one grows, turns and draws its edges in, the old one plays the same frames back.
-- Click a slot to go there; scroll for the next or previous one.
-- Each slot is an image in a row the shell lays out (so each is its own click target). The images
-- cannot be watched, so every frame is its own file, written the first time it shows (the palette
-- only changes with a restart; the shell keeps 128 decoded images, more than these); an animation
-- is a walk through the paths, 30 a second, and nothing ticks at rest.
-- Plain Lua 5.1 syntax on purpose: Luau runs it, and luajit can test it outside the shell.

local P = require("./palette.luau")
local G = require("./geometry.luau")
local SIGNAL, QUIET, EDGE_TO = P.SIGNAL, P.QUIET, P.EDGE_TO
local U = G.U

local W, H = 24, 30 -- px per slot
local REST, FULL = 6, 10.5 -- px: a resting solid's radius, the active one's
local FRAMES = 10 -- the move between, at 30 a second: a third of a second
local FRAME_MS, REST_MS = 33, 60000
local SHAPES = { G.tetra, G.cube, G.octa, G.icosa, G.dodeca, G.stella }

-- The active one lands on the isometric corner view; a resting one is turned back from it, but
-- not to the next corner view, where the front edges of a tetrahedron or a cube are only a Y.
local ACTIVE_YAW, TURN = math.pi / 4, math.pi / 2 - 0.45
local REST_YAW = ACTIVE_YAW - TURN

-- each workspace's own hue (palette.luau), the bar's ambiance while it is active
local function hue(s)
	return P.hue(P.WORKSPACE[s])
end

local function frame(body, s)
	local cx, cy = W / 2 * U, H / 2 * U
	local defs = {}
	G.gradient(defs, "g", cx - FULL * U, cy - FULL * U, cx + FULL * U, cy + FULL * U, hue(s), P.mix(hue(s), EDGE_TO, 0.5))
	return '<svg xmlns="http://www.w3.org/2000/svg" width="' .. W * U .. '" height="' .. H * U .. '" viewBox="0 0 '
		.. W * U .. " " .. H * U .. '" fill="none"><defs>' .. defs[1] .. "</defs>" .. body .. "</svg>"
end

local function draw(s, o, r, yaw)
	local out = {}
	o.width, o.dim = U, QUIET
	G.wireframe(out, SHAPES[s], W / 2 * U, H / 2 * U, r * U, yaw, o)
	return table.concat(out)
end

-- t: 0 resting (as a workspace with windows, in its hue) .. 1 active. The resting solid fades as the active
-- one grows out of it, turning onto the corner view and drawing its edges in clockwise.
local function between(s, t)
	local e = G.easeInOut(t)
	local r = G.lerp(REST, FULL, e)
	local yaw = REST_YAW + e * TURN
	return draw(s, { stroke = hue(s), alpha = 1 - e, front = true }, r, yaw)
		.. draw(s, { stroke = "url(#g)", alpha = math.min(1, e * 1.5), draw = e }, r, yaw)
end

-- A slot's look, by name: its resting states, the active ones, or frame k of the move between.
local function body(s, name)
	if name == "empty" then
		return draw(s, { stroke = QUIET, alpha = 1, dashed = true, front = true }, REST, REST_YAW)
	elseif name == "used" then
		return between(s, 0)
	elseif name == "urgent" then
		return draw(s, { stroke = SIGNAL, alpha = 1, front = true }, REST, REST_YAW)
	elseif name == "active-urgent" then
		return draw(s, { stroke = SIGNAL, alpha = 1 }, FULL, ACTIVE_YAW)
	end
	return between(s, name / FRAMES)
end

-- Frames are written the first time they are shown, not all at start: the dodecahedron's alone
-- would take a load past the shell's CPU budget.
local dir = nil
do
	local runtime = noctalia.getenv("XDG_RUNTIME_DIR")
	dir = runtime ~= nil and noctalia.mkdirAll(runtime .. "/noctalia-solid") and (runtime .. "/noctalia-solid")
		or noctalia.pluginDataDir()
	for _, old in ipairs({ "active", "used", "empty", "urgent", "active-urgent" }) do -- the earlier version's slots
		noctalia.removeFile(dir .. "/ws-" .. old .. ".svg")
	end
end
local written = {}

local function path(s, name)
	local key = s .. "-" .. name
	if written[key] == nil then
		local file = dir .. "/ws-" .. key .. ".svg"
		noctalia.writeFile(file, frame(body(s, name), s))
		written[key] = file
	end
	return written[key]
end

local workspaces = {}
local phase = {} -- workspace id -> 0 resting .. 1 active, as shown

-- Workspaces of this bar's output that niri keeps or that are in use, in niri's order: not the
-- empty one niri always adds at the end.
local function mine()
	local output = barWidget.outputName()
	local list = {}
	for _, ws in ipairs(workspaces) do
		local shown = ws.name ~= nil or ws.is_active or ws.is_urgent or ws.active_window_id ~= nil
		if shown and (output == nil or ws.output == nil or ws.output == output) then
			list[#list + 1] = ws
		end
	end
	table.sort(list, function(a, b)
		return a.idx < b.idx
	end)
	return list
end

local function pathOf(ws)
	local s = math.min(ws.idx, #SHAPES)
	local t = phase[ws.id] or (ws.is_active and 1 or 0)
	if ws.is_urgent then
		return path(s, ws.is_active and "active-urgent" or "urgent")
	elseif t <= 0 then
		return path(s, ws.active_window_id ~= nil and "used" or "empty")
	end
	return path(s, math.max(1, math.floor(t * FRAMES + 0.5))) -- frame FRAMES is the active look
end

local function go(ws)
	return function()
		noctalia.runAsync({ "niri", "msg", "action", "focus-workspace", tostring(ws.idx) })
	end
end

local shown = ""

local function render()
	local list = mine()
	local key = {}
	for _, ws in ipairs(list) do
		key[#key + 1] = ws.id .. "=" .. pathOf(ws)
	end
	key = table.concat(key, ",")
	if key == shown then
		return
	end
	shown = key
	local slots = {}
	for _, ws in ipairs(list) do
		slots[#slots + 1] = ui.image({
			key = "ws" .. ws.id,
			path = pathOf(ws),
			width = W,
			height = H,
			onClick = go(ws),
			tooltip = "workspace " .. ws.idx,
		})
	end
	barWidget.render(ui.row({ gap = 0, align = "center" }, slots))
end

-- Steps every slot one frame toward its state; true while one is still moving.
local function step()
	local moving = false
	for _, ws in ipairs(workspaces) do
		local target = ws.is_active and 1 or 0
		local t = phase[ws.id]
		if t == nil then
			phase[ws.id] = target -- a workspace seen for the first time takes its state at once
		elseif t ~= target then
			t = target > t and math.min(target, t + 1 / FRAMES) or math.max(target, t - 1 / FRAMES)
			phase[ws.id] = t
			moving = moving or t ~= target
		end
	end
	return moving
end

function update()
	local moving = step()
	render()
	noctalia.setUpdateInterval(moving and FRAME_MS or REST_MS)
end

function onScroll(axis, steps)
	if axis ~= "vertical" or steps == 0 then
		return
	end
	noctalia.runAsync({ "niri", "msg", "action", steps > 0 and "focus-workspace-down" or "focus-workspace-up" })
end

local function find(id)
	for _, ws in ipairs(workspaces) do
		if ws.id == id then
			return ws
		end
	end
end

noctalia.compositor.subscribe(nil, function(event, data)
	if event == "WorkspacesChanged" then
		workspaces = data.workspaces
	elseif event == "WorkspaceActivated" then
		local target = find(data.id)
		for _, ws in ipairs(workspaces) do
			if target ~= nil and ws.output == target.output then
				ws.is_active = ws.id == data.id
			end
		end
	elseif event == "WorkspaceUrgencyChanged" then
		local ws = find(data.id)
		if ws ~= nil then
			ws.is_urgent = data.urgent
		end
	elseif event == "reset" then
		workspaces = {} -- the compositor's fresh snapshot follows
	elseif event == "WorkspaceActiveWindowChanged" then
		local ws = find(data.workspace_id)
		if ws ~= nil then
			ws.active_window_id = data.active_window_id
		end
	else
		return
	end
	update() -- start the move now, not at the next tick
end)
