--!optimize 2
-- Hard-banded energy around a weapon, grown from the silhouette of the weapon itself:
-- flames that lick along the blade, spikes of ice, drops of blood, smoke, rays of the sun.
-- Every halo is a flip-book of a few flat drawings, baked once per weapon.
--
--   local form = Halo.form(drawing, hand, class)      the silhouette, measured once
--   Halo.draw(shape, form, style, frame, colours)     one drawing of the flip-book
--
-- A drawing is two crossed plates, one along the width of the weapon (X) and one along its
-- thickness (Z), so the energy surrounds it from every side. The weapon hides their middle.

local Halo = {}

local v2, v3 = Vector2.new, Vector3.new
local sin, pi, clamp, floor = math.sin, math.pi, math.clamp, math.floor
local FINE = 0.05 -- studs between the samples of the silhouette
local COARSE = 0.1 -- and between the corners of the drawing
local MARGIN = 1.7 -- room around the weapon

-- Measuring and drawing are spread over several frames, so the game never stops for them.
local sliceEnd = 0
local function breathe()
	if os.clock() > sliceEnd then
		task.wait()
		sliceEnd = os.clock() + 0.006
	end
end

---------------------------------------------------------------- how much energy each stretch of the weapon carries
-- None where the hands are; `y` in weapon space.
local MASK = {
	Warrior = function(y)
		return clamp((y - 0.25) / 0.8, 0, 1)
	end,
	Mage = function(y)
		return y > 0 and clamp((y - 0.5) / 2.2, 0, 1) or clamp((-y - 0.6) / 1.5, 0, 0.45)
	end,
	Archer = function(y)
		return clamp((math.abs(y) - 0.35) / 0.8, 0, 1)
	end,
	Tank = function(y)
		return clamp((y - 0.9) / 1.9, 0, 1)
	end,
	Shield = function()
		return 0.8
	end,
}

---------------------------------------------------------------- silhouettes
-- Distance (studs) from every sample to the weapon seen along one axis.
local function silhouette(shapes, across, open, hollow)
	local low, high = v2(math.huge, math.huge), v2(-math.huge, -math.huge)
	for _, shape in ipairs(shapes) do
		for _, p in ipairs(shape.points) do
			local q = v2(p[across], p.Y)
			low, high = low:Min(q), high:Max(q)
		end
	end
	low -= v2(MARGIN, MARGIN)
	local width, height = math.ceil((high.X + MARGIN - low.X) / FINE) + 1, math.ceil((high.Y + MARGIN - low.Y) / FINE) + 1
	local count = width * height
	local solid = table.create(count, false)
	for _, shape in ipairs(shapes) do
		for _, face in ipairs(shape.faces) do
			local a, b, c = shape.points[face[1]], shape.points[face[2]], shape.points[face[3]]
			local ax, ay = (a[across] - low.X) / FINE, (a.Y - low.Y) / FINE
			local bx, by = (b[across] - low.X) / FINE, (b.Y - low.Y) / FINE
			local cx, cy = (c[across] - low.X) / FINE, (c.Y - low.Y) / FINE
			local area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
			if math.abs(area) > 1e-6 then
				for y = math.ceil(math.min(ay, by, cy)), floor(math.max(ay, by, cy)) do
					for x = math.ceil(math.min(ax, bx, cx)), floor(math.max(ax, bx, cx)) do
						local u = ((x - ax) * (cy - ay) - (y - ay) * (cx - ax)) / area
						local w = ((bx - ax) * (y - ay) - (by - ay) * (x - ax)) / area
						if u >= -0.01 and w >= -0.01 and u + w <= 1.01 then
							solid[y * width + x + 1] = true
						end
					end
				end
			end
		end
	end

	-- offsets to the nearest covered sample, swept forth and back
	local function distances(inside)
		local ox, oy = table.create(count, 999), table.create(count, 999)
		for i = 1, count do
			if solid[i] == inside then
				ox[i], oy[i] = 0, 0
			end
		end
		local function look(i, j, dx, dy)
			local x, y = ox[j] + dx, oy[j] + dy
			if x * x + y * y < ox[i] * ox[i] + oy[i] * oy[i] then
				ox[i], oy[i] = x, y
			end
		end
		for y = 1, height - 2 do
			for x = 1, width - 2 do
				local i = y * width + x + 1
				look(i, i - 1, 1, 0)
				look(i, i - width, 0, 1)
				look(i, i - width - 1, 1, 1)
				look(i, i - width + 1, 1, 1)
			end
			for x = width - 2, 1, -1 do
				look(y * width + x + 1, y * width + x + 2, 1, 0)
			end
		end
		for y = height - 2, 1, -1 do
			for x = width - 2, 1, -1 do
				local i = y * width + x + 1
				look(i, i + 1, 1, 0)
				look(i, i + width, 0, 1)
				look(i, i + width + 1, 1, 1)
				look(i, i + width - 1, 1, 1)
			end
			for x = 1, width - 2 do
				look(y * width + x + 1, y * width + x, 1, 0)
			end
		end
		breathe()
		local list = table.create(count, 0)
		for i = 1, count do
			list[i] = math.sqrt(ox[i] * ox[i] + oy[i] * oy[i]) * FINE
		end
		return list
	end

	if open then -- strings and shafts carry no energy: whatever is thinner than this goes
		local depth = distances(false)
		for i = 1, count do
			solid[i] = depth[i] > open
		end
		local away = distances(true)
		for i = 1, count do
			solid[i] = away[i] <= open
		end
	end
	if hollow then
		-- cages and rings count as full, and the energy stays at their rim: what cannot be
		-- reached from outside through gaps wider than twice `hollow` belongs to the weapon
		local far = distances(true)
		local reached, list = table.create(count, false), { 1 }
		reached[1] = true
		while #list > 0 do
			local i = table.remove(list)
			local x = (i - 1) % width
			for _, j in ipairs({ x > 0 and i - 1 or i, x < width - 1 and i + 1 or i, i - width, i + width }) do
				if j >= 1 and j <= count and not reached[j] and far[j] > hollow then
					reached[j] = true
					table.insert(list, j)
				end
			end
		end
		local own = solid
		solid = reached
		local out = distances(true)
		for i = 1, count do
			reached[i] = own[i] or out[i] > hollow + FINE
		end
	end
	return { across = across, low = low, width = width, height = height, solid = solid, far = distances(true), deep = hollow and distances(false) }
end

-- Rows of { low, high } across the weapon, one per 0.1 stud.
local function extents(plate)
	local rows = {}
	for row = 0, floor((plate.height - 1) / 2) do
		local from, to
		for x = 0, plate.width - 1 do
			if plate.solid[row * 2 * plate.width + x + 1] then
				from = from or x
				to = x
			end
		end
		rows[row] = from and { plate.low.X + from * FINE, plate.low.X + to * FINE } or false
	end
	return rows
end

-- The measured weapon: form.top, form.bottom, form.axis(y) -> middle x, z and
-- form.reach(y) -> how far it goes from there along x and z.
function Halo.form(drawing, hand, class)
	local kind = class == "Tank" and hand == "Left" and "Shield" or class
	local shapes = { drawing.solid[hand], drawing.glow[hand] }
	local open = class == "Archer" and 0.1 or nil
	local hollow = ({ Mage = 0.26, Tank = 0.12, Shield = 0.12 })[kind]
	local plates = { X = silhouette(shapes, "X", open, hollow), Z = silhouette(shapes, "Z", nil, hollow) }
	local rows = { X = extents(plates.X), Z = extents(plates.Z) }
	local bottom, top = math.huge, -math.huge
	local edge = plates.Z.low.X + MARGIN -- a shield curves back: its energy stands where the rim is
	local sumY, sumZ, sumYY, sumYZ, count, sumRim, rims = 0, 0, 0, 0, 0, 0, 0
	for _, shape in ipairs(shapes) do
		for _, p in ipairs(shape.points) do
			bottom, top = math.min(bottom, p.Y), math.max(top, p.Y)
			if math.abs(p.Z) > math.abs(edge) * 0.85 then
				sumRim, rims = sumRim + p.X, rims + 1
			end
			sumY, sumZ, sumYY, sumYZ, count = sumY + p.Y, sumZ + p.Z, sumYY + p.Y * p.Y, sumYZ + p.Y * p.Z, count + 1
		end
	end
	-- staffs lean outwards: a straight line through all the points
	local lean = kind == "Mage" and (count * sumYZ - sumY * sumZ) / (count * sumYY - sumY * sumY) or 0
	local start = kind == "Mage" and (sumZ - lean * sumY) / count or 0

	local function row(axis, y)
		local plate = plates[axis]
		return rows[axis][clamp(math.round((y - plate.low.Y) / COARSE), 0, #rows[axis])]
	end
	local function axis(y)
		if kind == "Archer" then -- the limbs are bent
			local sum, n = 0, 0
			for i = -3, 3 do
				local found = row("X", math.abs(y) + i * 0.1)
				if found and math.abs(y) + i * 0.1 > 0.75 then -- above the arrow
					sum, n = sum + found[1] + found[2], n + 2
				end
			end
			return n > 0 and sum / n or 0.2, 0
		end
		return kind == "Shield" and sumRim / math.max(rims, 1) or 0, start + lean * y
	end
	local function reach(y)
		local x, z = axis(y)
		local wide, deep = 0.12, 0.12
		for i = -4, 4 do -- the widest nearby, so that nothing cuts a corner
			local a, b = row("X", y + i * 0.1), row("Z", y + i * 0.1)
			if a then
				wide = math.max(wide, x - a[1], a[2] - x)
			end
			if b then
				deep = math.max(deep, z - b[1], b[2] - z)
			end
		end
		return wide, deep
	end
	-- where the plates stand: a bent plate would fold, so the limbs of a bow get a straight one each
	local x1, x2 = axis(1.1), axis(top - 0.4)
	local function stand(y)
		if kind == "Archer" then
			return x1 + (x2 - x1) * (math.abs(y) - 1.1) / (top - 1.5), 0
		end
		return axis(y)
	end
	return { kind = kind, plates = plates, stand = stand, top = top, bottom = bottom, axis = axis, reach = reach, mask = MASK[kind], seed = drawing.rank * 97 + #kind }
end

---------------------------------------------------------------- tongues
-- Each kind bends a tongue of energy: at (root), n (away from the weapon), f (the way the
-- energy flows), t (its age, 0..1), size, r (three random numbers of its own).
-- Returns the four points of its curve and the radius along it.
local TONGUE = {}

-- On top of a hammer or a point the energy leaves straight along its way: there the tongues
-- have to be broader and sway to a side, or they look like sticks. Returns 0..1 and the way.
local function top(n, f, r)
	local flat = clamp((n:Dot(f) - 0.5) * 2, 0, 1)
	return flat, v2(-f.Y, f.X) * (flat * (r[3] < 0.5 and 1 or -1) * (0.3 + 0.3 * r[1]))
end

function TONGUE.flame(at, n, f, t, o, r)
	local flat, sway = top(n, f, r)
	local long = o.long * (0.55 + 0.75 * r[1]) * sin(pi * t ^ 0.7) ^ 0.8
	local fat = o.wide * (0.7 + 0.6 * r[2]) * (1 + 0.5 * flat) * sin(pi * t ^ 0.55) ^ 0.7
	local root = at + f * (t * o.travel * (1 - 0.6 * flat)) - n * (0.05 - t * 0.12)
	local lean = 0.62 + r[3] * 0.4
	sway *= long
	return { root, root + (n * 0.62 * lean + f * 0.25) * long + sway, root + (n * 0.62 * lean + f * 0.6) * long + sway * 0.8, root + (n * (0.1 + 0.3 * r[3]) + f * 1.15) * long - sway }, function(s)
		return fat * (0.55 + 1.3 * s) * (1 - s) ^ 1.05
	end
end

function TONGUE.ribbon(at, n, f, t, o, r)
	local flat, sway = top(n, f, r)
	local long = o.long * (0.7 + 0.6 * r[1]) * (1 - 0.35 * flat) * sin(pi * t) ^ 0.7
	local fat = o.wide * (0.7 + 0.6 * r[2]) * (1 + 0.4 * flat) * sin(pi * t) ^ 0.6
	local root = at + f * (t * o.travel * (1 - 0.8 * flat)) - n * 0.05
	sway *= long * 1.5
	return { root, root + (n * 0.75 + f * 0.1) * long + sway, root + (n * 0.1 + f * 0.7) * long - sway, root + (n * 0.85 + f * 1.1) * long + sway }, function(s)
		return fat * (0.75 + 0.7 * s) * (1 - s ^ 1.6)
	end
end

function TONGUE.smoke(at, n, f, t, o, r)
	local flat, sway = top(n, f, r)
	local long = o.long * (0.65 + 0.7 * r[1]) * (1 - 0.35 * flat) * sin(pi * t ^ 0.75) ^ 0.8
	local fat = o.wide * (0.75 + 0.6 * r[2]) * sin(pi * t ^ 0.6) ^ 0.6
	local root = at + f * (t * o.travel * (1 - 0.8 * flat)) - n * 0.08
	sway *= long * 1.8
	local curl = r[3] < 0.6 and 1 or -0.35 -- the thin end rolls in, some blow away
	return { root, root + (n * 1.15 + f * 0.15) * long, root + (n * 0.85 + f * 1.45) * long + sway, root + (n * (0.35 - 0.6 * curl) + f * (1.05 - 0.25 * curl)) * long + sway * 1.2 }, function(s)
		return fat * (0.7 + 0.9 * s) * (1 - s) ^ 0.8 + 0.02 * (1 - s)
	end
end

function TONGUE.spike(at, n, f, _, o, r)
	local long = o.long * (0.35 + 1 * r[1] * r[1])
	local way = (n + f * (0.45 + 0.5 * r[3])).Unit
	local root = at - way * 0.1
	return { root, root + way * long * 0.33, root + way * long * 0.66, root + way * long }, function(s)
		return o.wide * (0.6 + 0.8 * r[1]) * (s < 0.3 and 0.75 + s or 1.05 * (1 - s) / 0.7)
	end
end

function TONGUE.drip(at, n, f, t, o, r)
	local long = o.long * (0.4 + 0.9 * r[1]) * (t < 0.7 and (t / 0.7) ^ 1.4 or 1 - (t - 0.7) / 0.3)
	local fat = o.wide * (0.75 + 0.5 * r[2])
	local way = (f + n * 0.12).Unit
	return { at - n * 0.03, at + way * long * 0.4 + n * 0.05, at + way * long * 0.75 + n * 0.05, at + way * long }, function(s)
		return fat * (s < 0.25 and 0.95 - 1.9 * s or 0.4 + 0.8 * ((s - 0.25) / 0.75) ^ 2)
	end
end

function TONGUE.ray(at, n, f, t, o, r)
	local long = o.long * (r[1] < 0.5 and 0.55 or 1) * (0.86 + 0.24 * sin(t * 2 * pi))
	local way = (n * 1.1 + f * 0.45).Unit
	local root = at - way * 0.1
	return { root, root + way * long * 0.33, root + way * long * 0.66, root + way * long }, function(s)
		return o.wide * (r[1] < 0.5 and 0.8 or 1.1) * (1 - s)
	end
end

local function curve(p, t)
	local k = 1 - t
	return p[1] * (k * k * k) + p[2] * (3 * k * k * t) + p[3] * (3 * k * t * t) + p[4] * (t * t * t)
end

---------------------------------------------------------------- the drawing
-- Closed outlines (Vector2 lists, corners of the field from the low left) of everything
-- deeper than `level`: solid areas run counter-clockwise, their holes clockwise.
local function outlines(field, columns, rows, level)
	local after, at = {}, {}
	for row = 0, rows - 2 do
		for column = 0, columns - 2 do
			local i = row * columns + column + 1
			local a, b, c, d = field[i], field[i + 1], field[i + columns + 1], field[i + columns]
			local ia, ib, ic, id = a > level, b > level, c > level, d > level
			if not (ia == ib and ib == ic and ic == id) then
				local ins, outs = {}, {}
				local function cross(from, to, key, x0, y0, x1, y1, inFrom)
					local t = (level - from) / (to - from)
					at[key] = at[key] or v2(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t)
					table.insert(inFrom and outs or ins, key)
				end
				if ia ~= ib then cross(a, b, 2 * i, column, row, column + 1, row, ia) end
				if ib ~= ic then cross(b, c, 2 * i + 3, column + 1, row, column + 1, row + 1, ib) end
				if ic ~= id then cross(c, d, 2 * (i + columns), column + 1, row + 1, column, row + 1, ic) end
				if id ~= ia then cross(d, a, 2 * i + 1, column, row + 1, column, row, id) end
				if #ins == 1 then
					after[outs[1]] = ins[1]
				else -- a saddle: the middle decides
					local joined = (a + b + c + d) / 4 > level
					if ia == joined then
						after[outs[1]], after[outs[2]] = ins[1], ins[2]
					else
						after[outs[1]], after[outs[2]] = ins[2], ins[1]
					end
				end
			end
		end
	end
	local loops = {}
	for start in pairs(after) do
		local loop, key = {}, start
		while after[key] do
			table.insert(loop, at[key])
			local following = after[key]
			after[key] = nil
			key = following
		end
		table.insert(loops, loop)
	end
	return loops
end

local function area(loop)
	local sum = 0
	for i, a in ipairs(loop) do
		local b = loop[i % #loop + 1]
		sum += a.X * b.Y - b.X * a.Y
	end
	return sum / 2
end

-- Leaves out the points that a straight line already shows.
local function simplify(loop, slack)
	local n = #loop
	local keep = table.create(n, false)
	local far, most = 1, 0
	for i = 2, n do
		local d = (loop[i] - loop[1]).Magnitude
		if d > most then
			far, most = i, d
		end
	end
	keep[1], keep[far] = true, true
	local function split(from, to) -- to may lie past the end
		local a, b = loop[(from - 1) % n + 1], loop[(to - 1) % n + 1]
		local along = b - a
		local long = math.max(along.Magnitude, 1e-6)
		local worst, distance = nil, slack
		for i = from + 1, to - 1 do
			local p = loop[(i - 1) % n + 1] - a
			local off = math.abs(p.X * along.Y - p.Y * along.X) / long
			if off > distance then
				worst, distance = i, off
			end
		end
		if worst then
			keep[(worst - 1) % n + 1] = true
			split(from, worst)
			split(worst, to)
		end
	end
	split(1, far)
	split(far, n + 1)
	local list = {}
	for i = 1, n do
		if keep[i] then
			table.insert(list, loop[i])
		end
	end
	return list
end

local function within(loop, p)
	local inside = false
	local b = loop[#loop]
	for _, a in ipairs(loop) do
		if (a.Y > p.Y) ~= (b.Y > p.Y) and p.X < (b.X - a.X) * (p.Y - a.Y) / (b.Y - a.Y) + a.X then
			inside = not inside
		end
		b = a
	end
	return inside
end

-- Cuts a slit from each hole to the outline around it, giving one closed outline.
local function join(loop, holes)
	for _, hole in ipairs(holes) do
		local best, from, to = math.huge, 1, 1
		for i, p in ipairs(loop) do
			for k, q in ipairs(hole) do
				local d = (p - q).Magnitude
				if d < best then
					best, from, to = d, i, k
				end
			end
		end
		local list = {}
		for i = 1, from do
			table.insert(list, loop[i])
		end
		for k = 0, #hole do
			table.insert(list, hole[(to + k - 1) % #hole + 1])
		end
		for i = from, #loop do
			table.insert(list, loop[i])
		end
		loop = list
	end
	return loop
end

local function triangles(loop, use)
	local index = {}
	for i = 1, #loop do
		index[i] = i
	end
	local function turn(a, b, c)
		return (b.X - a.X) * (c.Y - a.Y) - (b.Y - a.Y) * (c.X - a.X)
	end
	local i, idle = 1, 0
	while #index > 3 do
		local n = #index
		i = (i - 1) % n + 1
		local ia, ib, ic = index[(i - 2) % n + 1], index[i], index[i % n + 1]
		local a, b, c = loop[ia], loop[ib], loop[ic]
		local corner = turn(a, b, c)
		local free = corner > 0
		if free then
			local x0, x1, y0, y1 = math.min(a.X, b.X, c.X), math.max(a.X, b.X, c.X), math.min(a.Y, b.Y, c.Y), math.max(a.Y, b.Y, c.Y)
			for _, other in ipairs(index) do
				local p = loop[other]
				if p.X >= x0 and p.X <= x1 and p.Y >= y0 and p.Y <= y1 and p ~= a and p ~= b and p ~= c and turn(a, b, p) >= 0 and turn(b, c, p) >= 0 and turn(c, a, p) >= 0 then
					free = false
					break
				end
			end
		end
		if free or idle > n or corner == 0 then -- idle: nearly degenerate, drop a corner and go on
			if free then
				use(ia, ib, ic)
			end
			table.remove(index, i)
			idle = 0
			i += 1 -- the next ear elsewhere: fatter triangles
		else
			i += 1
			idle += 1
		end
	end
	use(index[1], index[2], index[3])
end

-- Every colour fills all that is deeper than its line, a hair in front of the one before.
local function paint(shape, field, columns, rows, place, colours)
	for k, band in ipairs(colours) do
		local solid, holes = {}, {}
		for _, loop in ipairs(outlines(field, columns, rows, band[1])) do
			local size = area(loop)
			if math.abs(size) > 1.6 then
				loop = simplify(loop, 0.13)
				if #loop >= 3 then
					table.insert(size > 0 and solid or holes, loop)
				end
			end
		end
		breathe()
		for _, loop in ipairs(solid) do
			local own = {}
			for _, hole in ipairs(holes) do
				if within(loop, hole[1]) then
					table.insert(own, hole)
				end
			end
			loop = join(loop, own)
			for _, side in ipairs(k == 1 and { 1 } or { 1, -1 }) do -- both faces of the plate
				local ids = {}
				for i, p in ipairs(loop) do
					ids[i] = shape:point(place(p, (k - 1) * 0.007 * side))
				end
				own[side] = ids
			end
			triangles(loop, function(a, b, c)
				shape:tri(own[1][a], own[1][b], own[1][c], band[2])
				if k > 1 then
					shape:tri(own[-1][a], own[-1][b], own[-1][c], band[2])
				end
			end)
			breathe()
		end
	end
end

-- Where tongues grow on a plate, spread evenly and always the same for a weapon.
local function roots(form, plate, style, flow)
	local random = Random.new(form.seed + (plate.across == "X" and 0 or 5))
	local far, width = plate.far, plate.width
	local found = {}
	for y = 6, plate.height - 7, 2 do
		for x = 6, width - 7, 2 do
			local i = y * width + x + 1
			if far[i] > 0.03 and far[i] <= 0.11 then
				table.insert(found, { x, y, random:NextNumber() })
			end
		end
	end
	table.sort(found, function(a, b)
		return a[3] < b[3]
	end)
	local list = {}
	for _, spot in ipairs(found) do
		local x, y = spot[1], spot[2]
		local i = y * width + x + 1
		local at = plate.low + v2(x, y) * FINE
		local n = v2(far[i + 4] - far[i - 4], far[i + 4 * width] - far[i - 4 * width])
		local mask = form.mask(at.Y)
		if n.Magnitude > 0.12 and mask > 0.12 then
			n = n.Unit
			local f = flow(at, n)
			local clear = n:Dot(f) > (style.shy or -0.4)
			if form.kind == "Archer" and plate.across == "X" and n.X < -0.3 and math.abs(at.Y) < form.top - 0.5 then
				clear = false -- that side is where his face is
			end
			for _, other in ipairs(list) do
				if (other.at - at).Magnitude < style.gap * (0.75 + 0.5 * spot[3]) then
					clear = false
					break
				end
			end
			if clear then
				table.insert(list, { at = at, n = n, f = f, mask = mask, phase = random:NextNumber(), r = { random:NextNumber(), random:NextNumber(), random:NextNumber() } })
			end
		end
	end
	return list
end

-- style = { kind of tongue, band = reach of the even glow, long, wide, travel, gap between
-- tongues, frames, down = true (flows to the hilt), rough = height of a jagged edge }
-- colours = { { depth from the outside, Color3 }, ... }
function Halo.draw(shape, form, style, frame, colours)
	for _, across in ipairs(form.kind == "Shield" and { "Z" } or { "X", "Z" }) do
		local plate = form.plates[across]
		local thin = across == "Z" and form.kind ~= "Shield" and 0.8 or 1
		-- a hammer head is so thick that its second plate would cut through its faces: only
		-- the tongues above it stay
		local crest = across == "Z" and form.kind == "Tank"
		local function flow(at, n)
			if form.kind == "Shield" then
				return (n * 0.5 + v2(0, style.down and -1 or 1)).Unit
			elseif form.kind == "Archer" and not style.down then -- along both limbs, away from the hand
				return v2(across == "X" and -0.25 or 0, at.Y >= 0 and 1 or -1).Unit
			end
			return v2(0, style.down and -1 or 1)
		end
		local columns, rows = floor((plate.width - 1) / 2) + 1, floor((plate.height - 1) / 2) + 1
		local field = table.create(columns * rows, -1)
		local random = Random.new(form.seed + frame * 31)
		for row = 0, rows - 1 do
			local mask = form.mask(plate.low.Y + row * COARSE)
			for column = 0, columns - 1 do
				local band = crest and 0 or style.band * mask * thin
				if style.rough and band > 0 then
					band += random:NextNumber(-0.5, 1) * style.rough * mask
				end
				local i = row * 2 * plate.width + column * 2 + 1
				field[row * columns + column + 1] = band - plate.far[i] - (plate.deep and math.max(plate.deep[i] - 0.15, 0) * 2 or 0) -- the back of a shield and the inside of a staff head stay free
			end
		end
		if style.kind then
			plate.roots = plate.roots or {}
			local key = style.kind .. style.gap
			plate.roots[key] = plate.roots[key] or roots(form, plate, style, flow)
			for _, root in ipairs(plate.roots[key]) do
				local age = ((frame - 1) / style.frames + root.phase) % 1
				local size = root.mask * thin
				if crest and root.n.Y < 0.4 then
					continue
				end
				local path, radius = TONGUE[style.kind](root.at, root.n, root.f, age, { long = style.long * size, wide = style.wide * (0.4 + 0.6 * size), travel = style.travel or 0 }, root.r)
				local points, fat = {}, {}
				local low, high, most = path[1], path[1], 0
				for k = 0, 7 do
					local s = k / 7
					points[k + 1], fat[k + 1] = (curve(path, s) - plate.low) / COARSE, math.max(radius(s), 0) / COARSE
					low, high, most = low:Min(points[k + 1] * COARSE + plate.low), high:Max(points[k + 1] * COARSE + plate.low), math.max(most, fat[k + 1])
				end
				low, high = (low - plate.low) / COARSE - v2(most + 1, most + 1), (high - plate.low) / COARSE + v2(most + 1, most + 1)
				for row = math.max(1, floor(low.Y)), math.min(rows - 2, math.ceil(high.Y)) do
					for column = math.max(1, floor(low.X)), math.min(columns - 2, math.ceil(high.X)) do
						local best = -math.huge
						for k = 1, 7 do
							local a, b = points[k], points[k + 1]
							local ex, ey, wx, wy = b.X - a.X, b.Y - a.Y, column - a.X, row - a.Y
							local h = clamp((wx * ex + wy * ey) / math.max(ex * ex + ey * ey, 1e-6), 0, 1)
							local dx, dy = wx - ex * h, wy - ey * h
							best = math.max(best, fat[k] + (fat[k + 1] - fat[k]) * h - math.sqrt(dx * dx + dy * dy))
						end
						local i = row * columns + column + 1
						field[i] = math.max(field[i], best * COARSE)
					end
				end
			end
		end
		paint(shape, field, columns, rows, function(p, lift)
			local u, y = plate.low.X + p.X * COARSE, plate.low.Y + p.Y * COARSE
			local x, z = form.stand(y)
			return across == "X" and v3(u, y, z + lift) or v3(x + lift, y, u)
		end, colours)
	end
end

return Halo
