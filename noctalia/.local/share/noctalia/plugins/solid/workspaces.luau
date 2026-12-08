--!nonstrict
-- dotfiles/solid:workspaces, the bar's left island: a slot for each workspace of this bar's
-- output that niri keeps (the named ones, config.kdl) or that is in use, an isometric floor tile, and a solid cube standing on the active one. A tile with windows
-- is filled, an empty one dashed, an urgent one in the palette's signal color (and the cube too,
-- when the urgent one is active). Click a slot to go there; scroll for the next or previous one.
-- The slots are images (SVG, written once per shell start: the palette only changes with a
-- restart) in a row the shell lays out, so each is its own click target.
-- Plain Lua 5.1 syntax on purpose: Luau runs it, and luajit can test it outside the shell.

local P = require("./palette.luau")
local C, SIGNAL, QUIET, EDGE_FROM, EDGE_TO = P.C, P.SIGNAL, P.QUIET, P.EDGE_FROM, P.EDGE_TO

local U = 2 -- SVG units per logical pixel
local W, H = 26, 32 -- px per slot
local HALF = 11 -- px: half the tile's width
local RISE = HALF * math.tan(math.pi / 6) -- half its height: the isometric 30 degrees
local EDGE = 2 * RISE -- the cube's vertical edge, so its faces are true rhombi

local function f(n)
	return string.format("%.2f", n * U)
end

local function poly(points, fill, stroke, extra)
	local d = {}
	for i, p in ipairs(points) do
		d[#d + 1] = (i == 1 and "M" or "L") .. f(p[1]) .. " " .. f(p[2])
	end
	return '<path d="' .. table.concat(d) .. 'Z" fill="' .. fill .. '" stroke="' .. stroke .. '" stroke-width="'
		.. f(1) .. '" stroke-linejoin="round"' .. (extra or "") .. "/>"
end

-- The tile at the slot's foot, and the cube that stands on it.
local cx, floor = W / 2, H - RISE - 1.5
local tile = { { cx, floor - RISE }, { cx + HALF, floor }, { cx, floor + RISE }, { cx - HALF, floor } }

local function cubeFaces(top, left, right)
	local y = floor - EDGE -- the top face's center
	return poly({ { cx, y - RISE }, { cx + HALF, y }, { cx, y + RISE }, { cx - HALF, y } }, top, top)
		.. poly({ { cx - HALF, y }, { cx, y + RISE }, { cx, floor + RISE }, { cx - HALF, floor } }, left, left)
		.. poly({ { cx, y + RISE }, { cx + HALF, y }, { cx + HALF, floor }, { cx, floor + RISE } }, right, right)
end

-- light from the upper left, like the wallpaper and niri's slab sides: top brightest, right darkest
local function cube(color)
	return cubeFaces(color, P.mix(color, C.BG_SURFACE, 0.25), P.mix(color, C.BG_SURFACE, 0.5))
end

local SLOTS = {
	empty = poly(tile, "none", QUIET, ' stroke-dasharray="' .. f(1.6) .. " " .. f(1.6) .. '"'),
	used = poly(tile, QUIET, QUIET),
	urgent = poly(tile, SIGNAL, SIGNAL),
	active = poly(tile, "none", QUIET) .. cubeFaces(EDGE_FROM, EDGE_TO, P.mix(EDGE_TO, C.BG_SURFACE, 0.45)),
	["active-urgent"] = poly(tile, "none", QUIET) .. cube(SIGNAL),
}

local paths = {}
do
	local runtime = noctalia.getenv("XDG_RUNTIME_DIR")
	local dir = runtime ~= nil and noctalia.mkdirAll(runtime .. "/noctalia-solid") and (runtime .. "/noctalia-solid")
		or noctalia.pluginDataDir()
	for name, body in pairs(SLOTS) do
		local path = dir .. "/ws-" .. name .. ".svg"
		noctalia.writeFile(path, '<svg xmlns="http://www.w3.org/2000/svg" width="' .. W * U .. '" height="' .. H * U
			.. '" viewBox="0 0 ' .. W * U .. " " .. H * U .. '" fill="none">' .. body .. "</svg>")
		paths[name] = path
	end
end

local workspaces = {}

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

local function state(ws)
	if ws.is_active then
		return ws.is_urgent and "active-urgent" or "active"
	end
	if ws.is_urgent then
		return "urgent"
	end
	return ws.active_window_id ~= nil and "used" or "empty"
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
		key[#key + 1] = ws.idx .. state(ws) .. (ws.name or "")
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
			path = paths[state(ws)],
			width = W,
			height = H,
			onClick = go(ws),
			tooltip = "workspace " .. ws.idx,
		})
	end
	barWidget.render(ui.row({ gap = 4, align = "center" }, slots))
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
	render()
end)
