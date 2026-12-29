-- How whoever stands on the foot of a bed is seen: in it, the head on the pillow and the rest under the cover. FFA draws them standing on
-- the blanket. Where they stand stays as it is; the picture alone slides up the bed the farther in they are.
local MapArt = require("love.assets.map_art")
local Projection = require("love.render.projection")
local StageFurniture = require("love.render.stage_furniture")

local BedPlace = {}

local ROOM_WIDTH, ROOM_DEPTH = 10, 8
local DROP = Projection.FORWARD[2] / Projection.FORWARD[3]
local HEIGHT, PIXEL = 16, 1 / 16
-- All the way in this far from the bed's sides and its end.
local IN = 0.4
-- The rows of a figure facing the viewer that show over the cover, with the chin's columns one lower.
local HEAD, CHIN_FROM, CHIN_TO = 7, 5, 10
-- The head lies this far east of the middle of its picture.
local ASIDE = PIXEL
-- How far back a sleeper leans, 1 being flat: a head has some thickness. And how far south of the cover's fold, along the line of sight, the
-- neck is, which lifts the head clear of the pillow.
BedPlace.LEANS = 0.85
local CLEAR = PIXEL

-- The bed whose foot is in a cell: the row of the foot and the floor under it.
local function bed_at(stage, art, column, row)
    local kit = stage.kit
    if not kit then
        for _, thing in ipairs(stage.things or {}) do
            if thing.kind == "bedfoot" and thing.x == column and thing.z == row then return thing.y end
        end
        return nil
    end
    local x, z = column - kit.x * ROOM_WIDTH, row - kit.z * ROOM_DEPTH
    local tiles = MapArt.room(art, kit.x, kit.z)
    if not tiles or x < 0 or x >= ROOM_WIDTH or z < 1 or z >= ROOM_DEPTH then return nil end
    return kit.tiles[tiles[z * ROOM_WIDTH + x + 1]] == "bedfoot" and kit.tiles[tiles[(z - 1) * ROOM_WIDTH + x + 1]] == "bed" and 0 or nil
end

-- Nobody lies down in a leap or a blow.
function BedPlace.rests(item) return (item.jump_height or 0) == 0 and not item.attack_pose and (item.form or "normal") == "normal" end

-- `player` as he looks at `anchor`: on his back once he is more in the bed than out of it.
function BedPlace.sleeper(player, anchor)
    if (anchor.abed or 0) < 0.5 then return player end
    return setmetatable({ facing = "south", attack_facing = false, walking = false, script_pose = false, hurt_pose = false, turning = false }, { __index = player })
end

-- `anchor`, moved into the bed at `position`, or itself where there is none. `anchor.abed` is how far in, from 0 to 1,
-- which is 0 beside one as well, for a bed's post hides nobody.
function BedPlace.lie(stage, art, position, anchor)
    local column, row = math.floor(position.x), math.floor(position.z)
    local floor = bed_at(stage, art, column, row)
    if not floor then
        if not bed_at(stage, art, math.floor(position.x - 0.5), row) and not bed_at(stage, art, math.floor(position.x + 0.5), row) then return anchor end
        local beside = { abed = 0 }
        for key, value in pairs(anchor) do beside[key] = value end
        return beside
    end
    local across, up = position.x - column, row + 1 - position.z
    local abed = math.max(0, math.min(1, math.min(across, 1 - across) / IN, up / IN))
    abed = abed * abed * (3 - 2 * abed)
    -- The figure leans back round its feet (Projection:reclined), which are where its neck comes to the fold of the cover.
    local bed, neck = StageFurniture.BED, (HEIGHT - HEAD) * PIXEL * Projection.UPRIGHT
    local lies_y = floor + bed.high + CLEAR * DROP - neck * (1 - BedPlace.LEANS)
    local lies_z = row - 1 + bed.cover + CLEAR + neck * BedPlace.LEANS / DROP
    local y, z = anchor.y + (lies_y - anchor.y) * abed, anchor.z + (lies_z - anchor.z) * abed
    -- On the way in it is before all of the bed, at the same place of the picture.
    local before = (row + 1 - z) * (1 - abed)
    return { x = anchor.x + (column + 0.5 - ASIDE - anchor.x) * abed, y = y + before * DROP, z = z + before, abed = abed }
end

-- What of a pose shows over the cover.
local seen = setmetatable({}, { __mode = "k" })
function BedPlace.under(pose, anchor)
    if not anchor.abed or anchor.abed == 0 or not pose then return pose end
    local hidden = math.floor((HEIGHT - HEAD) * anchor.abed + 0.5)
    local cuts = seen[pose] or {}
    seen[pose] = cuts
    if not cuts[hidden] then
        local bottoms = {}
        for column = 0, HEIGHT - 1 do bottoms[column] = HEIGHT - hidden + (column >= CHIN_FROM and column <= CHIN_TO and 1 or 0) end
        cuts[hidden] = setmetatable({ bottoms = bottoms }, { __index = pose })
    end
    return cuts[hidden]
end

return BedPlace
