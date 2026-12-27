-- The four ways out of a dungeon room, open or shut as FFA's live door tiles say: an arch in the far wall, gaps in the side walls,
-- and a gate in the near one.
local Paint = require("love.render.kit_paint")
local StageFurniture = require("love.render.stage_furniture")

local KitDoors = {}

local LAYER = Paint.LAYER

-- Both cells of a way out: the first one's column and row, and the step to the second.
local WAYS = { north = { 4, 0, 1, 0 }, south = { 4, 7, 1, 0 }, west = { 0, 3, 0, 1 }, east = { 9, 3, 0, 1 } }

local function dark_floor(self, x0, x1, z0, z1, from, to, along_x)
    for step = 0, 3 do
        local a, b = step / 4, (step + 1) / 4
        local light = from + (to - from) * (step + 0.5) / 4
        if along_x then Paint.lie(self, "earth", 2, { light, light, light }, x0 + (x1 - x0) * a, x0 + (x1 - x0) * b, z0, z1, LAYER * 3)
        else Paint.lie(self, "earth", 2, { light, light, light }, x0, x1, z0 + (z1 - z0) * a, z0 + (z1 - z0) * b, LAYER * 3) end
    end
end

-- The opening of a way through rock, near enough: its stones are ragged.
KitDoors.MOUTH = { half = 0.7, spring = 0.76, rise = 0.9 }

-- A way on through living rock: a ragged mouth, dark inside, with stones round it.
local function mouth(self, x, z, role, narrow)
    narrow = narrow or 1
    local light = self:light(x + 1, 1, z + 1.4)
    for ring, look in ipairs({ { role, 2, 0.86, 1.92 }, { role, 1, 0.8, 1.84 }, { role, 3, 0.7, 1.7 } }) do
        local points = { { x + 1 - look[3] * narrow, 0, z + 1.16 + ring * LAYER }, { x + 1 + look[3] * narrow, 0, z + 1.16 + ring * LAYER } }
        for step = 1, 7 do
            local angle = step * math.pi / 8
            local out = 0.9 + 0.14 * Paint.chance(x, step, 95)
            points[#points + 1] = { x + 1 + math.cos(angle) * look[3] * narrow * out * 1.04, look[4] * 0.45 + math.sin(angle) * look[4] * 0.55 * out, z + 1.16 + ring * LAYER }
        end
        Paint.polygon(self, role, look[2], ring == 3 and { 0.08, 0.08, 0.1 } or light, points)
    end
    StageFurniture.passage(function(...) Paint.plate(self, "earth", 2, ...) end, light, x + 1, 0.6 * narrow, z + 1.16 + LAYER * 3.5)
    for _, side in ipairs({ -1, 1 }) do
        Paint.boulder(self, role, x + 1 + side * 0.84 * narrow, 0, z + 1.2, 0.2, 0.36, x + side, { 2, 1, 0 })
        Paint.boulder(self, role, x + 1 + side * (0.84 * narrow - 0.22), 0, z + 1.26, 0.11, 0.14, x + side * 3, { 2, 1, 0 })
    end
end

-- A mine's track runs out through the far wall in a tunnel of its own, one cell wide and framed in timber.
local function tunnel(self, x, z, role)
    mouth(self, x - 0.5, z, role, 0.56)
    local light = self:light(x + 0.5, 1, z + 1.5)
    local function beam(x0, x1, y0, y1, out)
        Paint.plate(self, "wood", 3, light, x0, y0, x1, y1, z + 1.24 + out); Paint.plate(self, "wood", 2, light, x0 + 0.02, y0 + 0.02, x1 - 0.02, y1 - 0.02, z + 1.24 + out + LAYER)
        Paint.plate(self, "wood", 1, light, x0 + 0.02, y1 - 0.06, x1 - 0.02, y1 - 0.02, z + 1.24 + out + LAYER * 2)
    end
    beam(x - 0.02, x + 0.16, 0, 1.6, 0); beam(x + 0.84, x + 1.02, 0, 1.6, 0); beam(x - 0.18, x + 1.18, 1.52, 1.76, 0.05)
end

function KitDoors.north(self, open, rough)
    local x, z = self.x0 + 4, self.z0
    if open and rough then return mouth(self, x, z, rough) end
    StageFurniture.shutter(self, { x = x, y = 0, z = z, width = 2 }, open)
    if open then
        -- Daylight's end on the threshold.
        Paint.lie(self, "earth", 2, self:light(x + 1, 0, z + 1.2), x + 0.3, x + 1.7, z + 1, z + 1.14, LAYER * 2)
    end
end

-- A gate in the near wall, seen over: two leaves of planks between posts.
function KitDoors.south(self, open)
    local x0, x1, z = self.x0 + 4, self.x0 + 6, self.z0 + 7
    for _, x in ipairs({ x0, x1 }) do Paint.box(self, "trim", x - 0.13, x + 0.13, -0.22, 0.78, z + 0.3, z + 0.72, 1, 2) end
    if open then
        dark_floor(self, x0 + 0.13, x1 - 0.13, z + 0.72, z + 1, 0.8, 0.5, false)
        return
    end
    for leaf = 0, 1 do
        local a, b = x0 + 0.13 + leaf * 0.87, x0 + 1 + leaf * 0.87
        for plank = 0, 2 do
            local wide = (b - a) / 3
            Paint.box(self, "wood", a + plank * wide, a + (plank + 1) * wide, 0, 0.68 + 0.05 * (leaf == 0 and plank or 2 - plank), z + 0.44, z + 0.6, 1, 2, 0.02)
        end
        local light = self:light((a + b) / 2, 0.5, z + 1)
        for _, y in ipairs({ 0.14, 0.44 }) do
            Paint.plate(self, "iron", 3, light, a + 0.02, y, b - 0.02, y + 0.12, z + 0.63)
            Paint.plate(self, "iron", 2, light, a + 0.02, y + 0.05, b - 0.02, y + 0.1, z + 0.63 + LAYER)
        end
    end
end

-- A door in a side wall, seen as FFA shows it: from above and laid back, foot to the room and arched head to the outside, two leaves of
-- planks that run into the wall, iron across them and a ring on each. It rises only a little, for what is high here shows farther north.
local LEAF, RISE, ARCHED = 0.9, 0.2, 0.42
-- Of the opening's two cells, what the wall south of it leaves to be seen.
local SEEN = 1.36
local function side(self, x, inward, open)
    local z0, z1 = self.z0 + 3, self.z0 + 5
    local outer = inward > 0 and x or x + 1
    local function at(depth) return outer + inward * depth end
    if open then
        dark_floor(self, math.min(at(0), at(0.5)), math.max(at(0), at(0.5)), z0, z1, inward > 0 and 0.5 or 1, inward > 0 and 1 or 0.5, true)
        return
    end
    local middle, light = z0 + SEEN / 2, self:light(at(1.4), 0.7, (z0 + z1) / 2)
    -- A place on the door: `off` its middle along the wall, `up` it from foot (0) to head (1).
    local function point(off, up, lift) return { at(0.97 - LEAF * up), 0.03 + RISE * up + lift * LAYER, middle + off * SEEN / 2 } end
    local function flat(role, shade, points)
        if inward > 0 then
            local turned = {}
            for index = #points, 1, -1 do turned[#turned + 1] = points[index] end
            points = turned
        end
        Paint.polygon(self, role, shade, light, points)
    end
    -- How far up the leaf goes at `off`, where the arch is `half` wide and `high`.
    local function crown(off, half, high)
        local part = math.min(1, math.abs(off) / half)
        return high - ARCHED + ARCHED * math.sqrt(1 - part * part)
    end
    local function strip(role, shade, from, to, low, half, high, lift)
        flat(role, shade, { point(from, low, lift), point(to, low, lift), point(to, crown(to, half, high), lift), point(from, crown(from, half, high), lift) })
    end
    local x0, x1 = math.min(at(0), at(1)), math.max(at(0), at(1))
    Paint.lie(self, "wall", 3, light, x0, x1, z0, z1, LAYER * 3)
    -- The stones of the arch round the leaves.
    for stone = 0, 15 do
        local from = -0.98 + stone * 1.96 / 16
        strip("trim", 3, from, from + 1.96 / 16, 0, 0.98, 1.04, 1); strip("trim", stone % 2 == 0 and 1 or 2, from + 0.012, from + 1.96 / 16 - 0.012, 0, 0.95, 1.01, 2)
    end
    for plank = 0, 5 do
        local wide = 1.64 / 6
        local from = -0.82 + plank * wide
        strip("wood", 3, from, from + wide, 0, 0.84, 0.88, 3); strip("wood", 2, from + 0.02, from + wide - 0.02, 0.02, 0.84, 0.85, 4)
        strip("wood", 1, from + 0.02, from + 0.08, 0.02, 0.84, 0.85, 5)
    end
    for _, up in ipairs({ 0.14, 0.5 }) do
        local reach = up > 0.4 and 0.76 or 0.8
        for ring, look in ipairs({ { 3, 0 }, { 2, 0.025 } }) do
            flat("iron", look[1], { point(-reach, up + look[2], 5 + ring), point(reach, up + look[2], 5 + ring), point(reach, up + 0.12 - look[2], 5 + ring), point(-reach, up + 0.12 - look[2], 5 + ring) })
        end
    end
    strip("iron", 3, -0.02, 0.02, 0, 0.84, 0.86, 8)
    for _, off in ipairs({ -0.2, 0.2 }) do
        local ring = point(off, 0.36, 9)
        Paint.disc(self, "gold", 3, light, ring[1], ring[2], ring[3], 0.085, 10); Paint.disc(self, "gold", 0, light, ring[1], ring[2] + LAYER, ring[3], 0.06, 10); Paint.disc(self, "wood", 3, light, ring[1], ring[2] + LAYER * 2, ring[3], 0.03, 8)
    end
end

function KitDoors.west(self, open) side(self, self.x0, 1, open) end
function KitDoors.east(self, open) side(self, self.x0 + 9, -1, open) end

function KitDoors.draw(self, rough)
    for x = 1, 8 do if rough and self:kind(x, 0) == "rail" then tunnel(self, self.x0 + x, self.z0, rough) end end
    for way, at in pairs(WAYS) do
        local first, second = self:kind(at[1], at[2]), self:kind(at[1] + at[3], at[2] + at[4])
        -- A track or a frozen river that runs out through the far wall leaves a way through it.
        if way == "north" and first ~= "wall" and first ~= "shut" then first, second = "open", "open" end
        if first == second and (first == "open" or first == "shut") then KitDoors[way](self, first == "open", rough) end
    end
end

return KitDoors
