-- A way out through a room's far wall, as whoever walks it is seen. Its dark is painted on the wall, not dug into it: a figure stays
-- before the wall, climbs the picture as its steps lead away, and the arch hides what of it has passed under.
local MapArt = require("love.assets.map_art")
local Kit = require("love.render.kit")
local KitDoors = require("love.render.kit_doors")
local Projection = require("love.render.projection")
local StageFurniture = require("love.render.stage_furniture")

local Doorway = {}

local ROOM_WIDTH, ROOM_DEPTH = 10, 8
-- Kinds of the far row of a dungeon room that lead out (love/render/kit_doors.lua).
local AWAY = { open = true, rail = true, ice = true }
-- How far out of the wall a figure is drawn, and the dark itself.
Doorway.BEFORE, Doorway.DARK = 0.34, 0.12
-- A step inside shows as this much of one, so that some of the figure is still seen on the line between the rooms.
local PACE = 0.5
-- The figure keeps this near the opening's middle; it is there after the first part of the way in.
local NARROW, GATHERED = 0.5, 0.4
local SLOPE = Projection.FORWARD[2] / Projection.FORWARD[3]
local PIXEL = 1 / 16
local HEIGHT = 16

-- The far row of a room of either design, and what leads out in a column of it: the opening's middle and its arch.
local function opening(stage, art, column)
    local kit = stage.kit
    if not kit then
        for _, thing in ipairs(stage.things or {}) do
            if thing.kind == "shutter" and column >= thing.x and column < thing.x + thing.width then
                return thing.z, thing.x + thing.width / 2, StageFurniture.ARCH
            end
        end
        return nil
    end
    local tiles, x, far = MapArt.room(art, kit.x, kit.z), column - kit.x * ROOM_WIDTH, kit.z * ROOM_DEPTH
    local kind = tiles and x >= 0 and x < ROOM_WIDTH and kit.tiles[tiles[x + 1]]
    if not AWAY[kind] then return nil end
    local rough = kit.look and Kit.ROUGH[kit.look.wall]
    if x == 4 or x == 5 then return far, kit.x * ROOM_WIDTH + 5, rough and KitDoors.MOUTH or StageFurniture.ARCH end
    return far, column + 0.5, KitDoors.MOUTH
end

-- Where a figure at `position`, drawn at `x`, is seen on its way through: its place before the wall, how far up the picture, and the
-- arch over it. Nil for who stands in no doorway.
function Doorway.passing(stage, art, x, position)
    local far, middle, arch = opening(stage, art, math.floor(x))
    local depth = far and far + 1 + Doorway.BEFORE - position.z or 0
    if depth <= 0 or position.z < far then return nil end
    depth = depth * PACE
    local reach = math.max(0, arch.half - NARROW)
    local gathered = math.max(middle - reach, math.min(middle + reach, x))
    return { x = x + (gathered - x) * math.min(1, depth / GATHERED), z = far + 1 + Doorway.BEFORE, rise = depth * SLOPE,
        doorway = { middle = middle, arch = arch, lift = (Doorway.BEFORE - Doorway.DARK) * SLOPE } }
end

-- The figures in the order they are drawn: those in a doorway first, the farthest in before the others.
function Doorway.order(figures)
    local inside, order = {}, {}
    for _, figure in ipairs(figures) do if figure.anchor.doorway then inside[#inside + 1] = figure end end
    if #inside == 0 then return figures end
    for index, figure in ipairs(inside) do order[index] = { figure = figure, at = index } end
    table.sort(order, function(a, b)
        local one, other = a.figure.anchor.y, b.figure.anchor.y
        return one > other or one == other and a.at < b.at
    end)
    for index, entry in ipairs(order) do order[index] = entry.figure end
    for _, figure in ipairs(figures) do if not figure.anchor.doorway then order[#order + 1] = figure end end
    return order
end

-- The part of a pose at `anchor` that the arch leaves to be seen.
local seen = setmetatable({}, { __mode = "k" })
function Doorway.under(pose, anchor)
    local doorway = anchor.doorway
    if not doorway or not pose then return pose end
    local tops, key = {}, {}
    for column = 0, HEIGHT - 1 do
        local off = anchor.x + (column + 0.5) * PIXEL - 0.5 - doorway.middle
        local rows = (StageFurniture.crown(doorway.arch, off) + doorway.lift - anchor.y) / Projection.UPRIGHT / PIXEL
        tops[column] = math.max(0, math.min(HEIGHT, HEIGHT - math.floor(rows + 0.5)))
        key[column + 1] = tops[column]
    end
    local name, cut = table.concat(key, " "), seen[pose]
    if not cut or cut.name ~= name then
        cut = { name = name, pose = { tiles = pose.tiles, fine = pose.fine, attr = pose.attr, tops = tops } }
        seen[pose] = cut
    end
    return cut.pose
end

return Doorway
