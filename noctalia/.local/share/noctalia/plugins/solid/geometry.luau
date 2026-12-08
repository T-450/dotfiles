--!nonstrict
-- The bar's geometry, shared by the clock island (solid.luau) and the workspaces (workspaces.luau):
-- the Platonic solids and the stella octangula, built from their vertex templates, seen from the
-- isometric angle, and drawn as SVG wireframes (hidden edges dashed).
-- Plain Lua 5.1 syntax on purpose: Luau runs it, and luajit can test it outside the shell.

local PHI = (1 + math.sqrt(5)) / 2
local U = 2 -- SVG units per logical pixel
local ISO_PITCH = math.atan(1 / math.sqrt(2)) -- the isometric view: 35.26 degrees down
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
-- taken from the unturned solid, so it holds still while the solid turns), lit (0..1: a gauge, the
-- edges in that order lit up to it, the rest in o.dim), dashed (every edge), flat (no edge
-- dashed), front (without
-- the edges deep behind: the silhouette stays, the far side's tangle goes), pulse (vertex index ->
-- radius factor).
local function wireframe(out, shape, cx, cy, r, yaw, o)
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
	if o.draw ~= nil or o.lit ~= nil then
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
		local hidden = (a[3] + b[3]) / 2 < 0
		if p > 0 and not (o.front and (a[3] + b[3]) / 2 < -0.3) then
			local dim = o.lit ~= nil and (k - 0.5) / #edges > o.lit
			line(out, a[1], a[2], lerp(a[1], b[1], p), lerp(a[2], b[2], p), dim and o.dim or o.stroke, width, o.alpha,
				((hidden and not o.flat) or o.dashed) and (' stroke-dasharray="' .. f(1.6 * U) .. " " .. f(1.6 * U) .. '"') or nil)
		end
	end
end

return {
	U = U,
	TAU = TAU,
	clamp = clamp,
	lerp = lerp,
	easeInOut = easeInOut,
	f = f,
	gradient = gradient,
	line = line,
	wireframe = wireframe,
	tetra = tetra,
	cube = cube,
	octa = octa,
	icosa = icosa,
	dodeca = dodeca,
	stella = stella,
	LADDER = LADDER,
}
