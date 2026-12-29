-- Who is before whom, by where their feet stand. A figure is a flat sheet through its feet, and a tree or a post beside it a body with
-- depth, so the two would run through each other. In depth a thing is therefore a sheet too: upright on a line across its foot, and
-- flat on the ground before that line. Its vertices keep their place in the picture, and the sun's shadows know nothing of it; only how
-- far off they count as changes. The upright sheets lie between the lines of FFA's pixels and the figures on them, so none ever
-- crosses another: who stands south of the line is wholly before the thing, everyone else wholly behind it.
local Projection = require("love.render.projection")

local StandingDepth = {}

-- The slot of a vertex of the land (love/render/stage_geometry.lua) for how far south of its place it counts.
StandingDepth.SLOT = 10
-- The next slot is a vertex's height, no more than that of the highest one that counts as lying on the ground. The camera may lean, and a
-- steeper one meets the ground nearer to the thing: the shader (love/render/world_mesh_gpu.lua) moves the flat part by that, or it would sink
-- under the floor, and the upright part with it, or the layers of one top would run through each other where the sheet folds.
StandingDepth.LAID = 11
-- The line of what fills a cell, from the cell's north edge: who stands in its row is before it, who is a row behind it is far enough
-- off for his outline to show (love/render/sprite_gpu.lua).
StandingDepth.LINE = 5 / 16
-- What is no higher over the ground than this lies on it and is stepped on.
local FLAT = 0.06
local LINES = 16
-- A sheet keeps a little of its thing's depth, so that its near side still hides its far one.
local AIR, THICK, SHARE = 1 / 512, 1 / 32 - 1 / 256, 1 / 32
-- The part that lies flat clears what is painted on the ground under the thing, by less than a pixel of a figure's feet.
local LIFT = 0.04 + THICK
-- How much higher a point is that lies one unit farther south at the same place of the picture.
local DROP = Projection.FORWARD[2] / Projection.FORWARD[3]

local function between(a, b, part)
    local vertex = {}
    for slot = 1, StandingDepth.SLOT - 1 do vertex[slot] = a[slot] + (b[slot] - a[slot]) * part end
    return vertex
end

-- Cuts a triangle where the sheet folds, `side` telling how far a vertex is on one side of the fold.
local function folded(vertices, at, side)
    local corners, sides = { vertices[at], vertices[at + 1], vertices[at + 2] }, {}
    for corner = 1, 3 do sides[corner] = side(corners[corner]) end
    if math.min(sides[1], sides[2], sides[3]) >= -1e-6 or math.max(sides[1], sides[2], sides[3]) <= 1e-6 then return end
    local parts = { {}, {} }
    for corner = 1, 3 do
        local after = corner % 3 + 1
        local here, there = sides[corner], sides[after]
        if here >= 0 then table.insert(parts[1], corners[corner]) end
        if here <= 0 then table.insert(parts[2], corners[corner]) end
        if here * there < 0 then
            local cut = between(corners[corner], corners[after], here / (here - there))
            table.insert(parts[1], cut)
            table.insert(parts[2], cut)
        end
    end
    local first = true
    for _, part in ipairs(parts) do
        for corner = 2, #part - 1 do
            local to = first and at or #vertices + 1
            first = false
            vertices[to], vertices[to + 1], vertices[to + 2] = part[1], part[corner], part[corner + 1]
        end
    end
end

-- Makes one thing of the triangles from vertex `first` on, which stands on `ground` and has its foot at `line`.
function StandingDepth.stand(vertices, first, ground, line)
    line = math.ceil(line * LINES - 1 / 256) / LINES - AIR
    local function lies(at)
        return math.max(vertices[at][2], vertices[at + 1][2], vertices[at + 2][2]) <= ground + FLAT
    end
    local near, far = -math.huge, math.huge
    local function fold(vertex) return vertex[3] - line - math.max(0, vertex[2] - ground) / DROP + LIFT end
    for at = first, #vertices, 3 do
        if not lies(at) then
            folded(vertices, at, fold)
            for corner = at, at + 2 do near, far = math.max(near, vertices[corner][3]), math.min(far, vertices[corner][3]) end
        end
    end
    local share = near > far and math.min(SHARE, THICK / (near - far)) or SHARE
    local laid = 0
    for at = first, #vertices, 3 do
        if not lies(at) then
            for corner = at, at + 2 do
                local vertex = vertices[corner]
                local y, z = vertex[2], vertex[3]
                local high = math.max(0, y - ground)
                local upright, flat = line - z, -high / DROP + LIFT
                vertex[StandingDepth.SLOT] = math.max(upright, flat) - (near - z) * share
                vertex[StandingDepth.LAID] = high
                if flat >= upright - 1e-6 then laid = math.max(laid, high) end
            end
        end
    end
    for at = first, #vertices do
        local high = vertices[at][StandingDepth.LAID]
        if high then vertices[at][StandingDepth.LAID] = math.min(high, laid) end
    end
end

-- A figure's anchor on the next pixel line toward the camera, at the same place of the picture. What a figure holds lies `over` it.
function StandingDepth.settle(anchor)
    local over = anchor.over or 0
    local line = math.ceil((anchor.z - over) * LINES - 1 / 256) / LINES + over
    if line == anchor.z then return anchor end
    local settled = {}
    for key, value in pairs(anchor) do settled[key] = value end
    settled.y, settled.z = anchor.y + (line - anchor.z) * DROP, line
    return settled
end

return StandingDepth
