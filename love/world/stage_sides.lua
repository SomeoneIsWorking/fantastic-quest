-- What stands beside, before and behind feet in a hand-designed stage outdoors: rock that rises, water, a bridge. The walk
-- (love/world/terrain.lua) and the drawing (love/render/outdoor_place.lua) ask the same.
local StageSides = {}

local HALF = 0.5
-- What is lower than this over the feet hides nothing.
local LEAST = 0.2
-- How far a bridge's logs may lie over the bank.
local LOG = 0.2
local PIXEL = 1 / 16
local SIDE = HALF + PIXEL -- half a sprite and a pixel of air
local EASE = 4

-- Whether stairs, a vine, a trail or a bridge leads up or down this column of FFA's picture by the sprite's row.
local function way(stage, position, column)
    for row = math.floor(position.z) - 1, math.floor(position.z) + 1 do
        local walked = stage.walk and stage.walk[stage.key(column, row)]
        if walked and (walked.climb or walked.trail or walked.bridge or walked.drawbridge) then return true end
    end
    return false
end

-- Whether a cell holds a bridge laid level from west to east, at the feet's own height or a log's step from it: who walks on or
-- off one is beside it, not beside the water it crosses.
function StageSides.decked(stage, anchor, column, row)
    local deck = stage.decks[stage.key(column, row)]
    return deck ~= nil and math.abs(deck - anchor.y) <= LOG
end

-- How far a cell's rock, ledge or town house rises over the feet. A cell cut along its diagonal is half open, a slope and a way up all.
function StageSides.rises(stage, position, anchor, column, row)
    local storeys = stage.housed[stage.key(column, row)]
    if storeys then return storeys end
    local cell = stage:cell_beyond(column, row)
    local area = cell and not cell.corner and not cell.rises and cell.area
    local high = area and (area.kind == "rock" or area.kind == "walk") and area.level - anchor.y or 0
    return high >= LEAST and not way(stage, position, column) and high or 0
end

-- Whether a cell is water, which feet on the ground are not drawn over.
local function wet(stage, position, anchor, column, row)
    -- Over the edge of the round overworld lies what is walked on there, not the sea drawn past it.
    local cell = stage:cell_beyond(column, row)
    local area = cell and cell.area
    return area ~= nil and area.kind == "water" and not StageSides.decked(stage, anchor, column, row) and not way(stage, position, column)
end

-- How far a sprite over the two columns beside `anchor` stands out of its place in one row: none where both are open. Before a wall
-- across both it stands in the row after, and that one counts.
local aside
function aside(stage, position, anchor, ashore, row, before_wall)
    local west, east = math.floor(anchor.x - SIDE), math.ceil(anchor.x + SIDE) - 1
    if west == east then return 0 end
    local function shut(column)
        return StageSides.rises(stage, position, anchor, column, row) > 0 or ashore and wet(stage, position, anchor, column, row)
    end
    local west_shut, east_shut = shut(west), shut(east)
    if west_shut and east_shut and not before_wall then return aside(stage, position, anchor, ashore, row + 1, true) end
    if west_shut == east_shut then return 0 end
    return west_shut and west + 1 + SIDE - anchor.x or east - SIDE - anchor.x
end

-- How far aside a sprite at `anchor` has to be drawn to stand clear of what is beside it. On the line between two rows it passes a
-- corner, so only what stands in both counts; in between it changes over a quarter of a cell.
function StageSides.clear(stage, position, anchor)
    local ground = stage:area_at(math.floor(anchor.x), math.floor(anchor.z))
    -- A ledge in the ivy hangs high over the shore below it: no water is beside who stands on one.
    local walked = stage.walk and stage.walk[stage.key(math.floor(position.x), math.ceil(position.z - PIXEL / 4) - 1)]
    local ashore = ground ~= nil and ground.kind == "walk" and not (walked and walked.perch)
    local row = math.ceil(anchor.z - PIXEL / 4) - 1
    local own = aside(stage, position, anchor, ashore, row)
    if own == 0 then return 0 end
    local function line(other) return aside(stage, position, anchor, ashore, other) ~= 0 and 1 or 0 end
    local into, left = math.max(0, anchor.z - row) * EASE, math.max(0, row + 1 - anchor.z) * EASE
    local share = 1
    if into < 1 then share = into + (1 - into) * line(row - 1) end
    if left < 1 then share = left + (1 - left) * line(row + 1) end
    return own * share
end

-- Whether the cell of FFA's picture holds a bridge from north to south.
local function bridged(stage, column, row)
    local walked = stage.walk[stage.key(column, row)]
    return walked ~= nil and walked.bridge ~= nil
end

-- Whether someone at `position`, a place of FFA's picture, stands half in a wall or half over the water beside it. FFA lets its
-- objects; here both have a body, and they would have to be drawn half a cell from where they stand.
function StageSides.half_off(stage, position)
    if stage.indoors or not stage.cells then return false end
    local west, east = math.floor(position.x - HALF), math.ceil(position.x + HALF) - 1
    if west == east then return false end
    local row = math.ceil(position.z - PIXEL / 4) - 1
    if bridged(stage, west, row) ~= bridged(stage, east, row) then return true end
    local anchor = stage:lift(position)
    if not anchor or anchor.climbing then return false end
    return math.abs(StageSides.clear(stage, position, anchor)) > PIXEL * 1.5
end

return StageSides
