-- What a flyer crosses (collision mode 3, checkTileCollision .air 00:1933): all FFA's tiles leave open to it, so ground, water, trees
-- and rock. It comes into a room only over ground or water. It answers the walk's own queries, as the water does
-- (love/world/water.lua). A shot (mode 2, 00:194C) flies the same way over what FFA leaves open to shots.
local Air = {}
Air.__index = Air

local FLIES, SHOOTS = 0x400, 0x100
local TILE = 8

function Air.new(terrain, water)
    return setmetatable({ terrain = terrain, water = water, bit = FLIES }, Air)
end

-- Its probe is the one 8px tile at its middle (00:0925-0934), and what stands on the ground stops it.
function Air.shots(terrain, water)
    local self = Air.new(terrain, water)
    self.bit, self.point, self.grounded = SHOOTS, true, true
    return self
end

-- Both columns of the object's lower 8px row are open to FFA's flyers; `afloat` asks for ground or water below them too.
function Air:_open(position, afloat)
    local stage = self.terrain:stage_at(position)
    if not stage then return false end
    local x, y = position.x * 16, position.z * 16
    local first, last, row = math.floor((x - TILE) / TILE), math.ceil((x + TILE) / TILE) - 1, math.ceil(y / TILE) - 1
    if self.point then first, last, row = math.floor(x / TILE), math.floor(x / TILE), math.floor(y / TILE) - 1 end
    for tile_x = first, last do
        local at = { x = (tile_x + 0.5) / 2, z = position.z }
        local word = self.water:word(tile_x, row)
        if not word or math.floor(word / self.bit) % 2 == 0
            or afloat and not self.terrain:ground_at(at) and not select(2, stage:water_at(math.floor(at.x), math.ceil(at.z) - 1)) then
            return false
        end
    end
    -- Where no ground is near, nothing says how high it is.
    return afloat or stage:lift(position) ~= nil or stage:over(position) ~= nil
end

function Air:floor_at(position)
    return self.terrain:ground_at(position) or self.water:floor_at(position)
end

function Air:ground_at(position)
    return self.terrain:ground_at(position) or self:_open(position, true) and self:floor_at(position) or nil
end

-- Over what nobody stands on a flyer keeps the height it has.
function Air:floor_for_step(from, destination)
    local floor = self.terrain:floor_for_step(from, destination)
    if floor or not self:_open(destination) then return floor end
    local level = self.terrain:ground_at(destination)
    if level then return level end
    local _, water = self.terrain:stage_at(destination):water_at(math.floor(destination.x), math.ceil(destination.z) - 1)
    local height = water and self.water:floor_at(destination) or from.y or self:floor_at(from)
    return math.max(from.y or height, height)
end

return Air
