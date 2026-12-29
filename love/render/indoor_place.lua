-- Where a sprite is drawn beside a wall. FFA lets its 16 px objects stand 8 px inside a wall's tile and draws them over it; in a
-- hand-designed room the wall has a body, which would hide that half. There the sprite is drawn against the wall instead.
local MapArt = require("love.assets.map_art")
local Doorway = require("love.render.doorway")

local IndoorPlace = {}

local ROOM_WIDTH, ROOM_DEPTH = 10, 8
local HALF = 0.5
-- The ground the low near wall of a room hides behind it, seen by the camera.
local HIDDEN = 0.32
-- What hangs on a far wall comes this far out of it.
local CLEAR = Doorway.BEFORE
local SIDE = 0.5625 -- half a sprite and a pixel of air
local CLOSE = HALF -- the hero has none, which would move him by a pixel at each wall
-- Kit pieces (love/world/kit_tiles.lua) as tall as a sprite.
local TALL = { wall = true, shut = true, pillar = true, statue = true, obelisk = true, boulder = true, bigleaf = true,
    outcrop = true, idol = true, orb = true }

local WALLS = { wall = true, shut = true }

local function stands(stage, art, column, row, kinds)
    local kit = stage.kit
    if not kit then
        local area = stage:area_at(column, row)
        return not area or area.kind ~= "walk"
    end
    local tiles = MapArt.room(art, kit.x, kit.z)
    local x, z = column - kit.x * ROOM_WIDTH, row - kit.z * ROOM_DEPTH
    if not tiles or x < 0 or x >= ROOM_WIDTH or z < 0 or z >= ROOM_DEPTH then return false end
    return (kinds or TALL)[kit.tiles[tiles[z * ROOM_WIDTH + x + 1]]] or false
end

-- How far a sprite with its feet on `row` moves aside.
local function aside(stands_at, x, row, side)
    local reach = side and side - 1 / 64 or SIDE
    side = side or SIDE
    local left, right = math.floor(x - reach), math.ceil(x + reach) - 1
    if left == right then return 0 end
    local west, east = stands_at(left, row), stands_at(right, row)
    -- With a wall behind it across its whole width it stands in the row before that.
    if west and east then west, east = stands_at(left, row + 1), stands_at(right, row + 1) end
    if west == east then return 0 end
    return west and left + 1 + side - x or right - side - x
end

-- The x to draw at, where `stands_at(column, row)` tells the walls. From one row to the next, a doorway in the wall say, it changes
-- over half a cell. `way` is the hero's, "along" a row or "across" rows: along one only his own row's walls push him, not the end of the wall he
-- passes before, and in neither is he pushed out of a column he stands in whole.
function IndoorPlace.beside(stands_at, position, way)
    if way then
        local function push(row)
            local by = aside(stands_at, position.x, row, CLOSE)
            return math.abs(by) <= CLOSE and by or 0
        end
        local own = math.ceil(position.z - 1 / 64) - 1
        if way == "along" then return position.x + push(own) end
        local feet = position.z - 0.25
        local edge = math.floor(feet + HALF)
        local below = math.max(0, math.min(1, (feet - edge) / HALF + HALF))
        return position.x + (1 - below) * push(edge - 1) + below * push(edge)
    end
    local feet = position.z - 0.25
    local edge = math.floor(feet + HALF)
    local below = math.max(0, math.min(1, (feet - edge) / HALF + HALF))
    local x = position.x
    return x + (1 - below) * aside(stands_at, x, edge - 1) + below * aside(stands_at, x, edge)
end

-- How much of a sprite at `x` has a wall in `row`, from 0 to 1, whole from a half on.
local function walled(stage, art, x, row, kinds)
    local column = math.floor(x - HALF)
    local east = x - HALF - column
    return math.max(stands(stage, art, column, row, kinds or WALLS) and math.min(1, 2 * (1 - east)) or 0,
        east > 0 and stands(stage, art, column + 1, row, kinds or WALLS) and math.min(1, 2 * east) or 0)
end

-- Where a sprite is drawn in a room, or on its way out of it (love/render/doorway.lua): beside its walls, clear of the near one, which hides a strip of floor, and of the far one's
-- dressing, which would hide the sprite.
function IndoorPlace.position(stage, art, position, way)
    local x = IndoorPlace.beside(function(column, row) return stands(stage, art, column, row) end, position, way)
    local line, behind = math.ceil(position.z - 1 / 64), math.floor(position.z - CLEAR)
    local back, forth = math.max(0, HIDDEN - (line - position.z)), behind + 1 + CLEAR - position.z
    local shift, out = walled(stage, art, x, line), walled(stage, art, x, behind)
    local passing = Doorway.passing(stage, art, x, position)
    if passing then
        passing.y = position.y
        return passing
    end
    -- It stays in its room, whose stage ends at the doorways' lines: beyond them there is nothing to stand on.
    local west, far = math.floor(position.x / ROOM_WIDTH) * ROOM_WIDTH, math.floor(position.z / ROOM_DEPTH) * ROOM_DEPTH
    return { x = math.max(west, math.min(west + ROOM_WIDTH - 1 / 64, x)), y = position.y,
        z = math.max(far, math.min(far + ROOM_DEPTH - 1 / 64, position.z - back * shift + forth * out)) }
end

return IndoorPlace
