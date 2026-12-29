-- Which way between two of his four the hero is shown: the one he walks or strikes (love/app/diagonal_walk.lua), for a moment while he turns, and all through a spin, where the sword stops at eight places
-- and FFA's hero at four. Only his picture turns (`simulation.turning`, love/render/player.lua): the rules keep to the four ways.
local Attack = require("love.game.attack")

local HeroTurn = {}
HeroTurn.__index = HeroTurn

-- How many ticks each way between shows.
HeroTurn.QUARTER, HeroTurn.HALF = 3, 2
-- The sword goes round against the clock. It is between two ways in this pose, and on one in the other.
local NEXT = { east = "north", north = "west", west = "south", south = "east" }
local BETWEEN_POSE = "swing_90"
-- Right round he goes by the side that shows most of him.
local OPPOSITE = { east = { "west", "south" }, west = { "east", "south" }, north = { "south", "west" }, south = { "north", "west" } }

local function between(one, other)
    if one == "north" or one == "south" then return one .. other end
    return other .. one
end

function HeroTurn.new() return setmetatable({ queue = {}, left = 0 }, HeroTurn) end

function HeroTurn:_turn(from, to)
    local over = OPPOSITE[from]
    if over[1] == to then
        self.queue, self.left = { between(from, over[2]), between(to, over[2]) }, HeroTurn.HALF
    else self.queue, self.left = { between(from, to) }, HeroTurn.QUARTER end
end

local function spun(self, simulation)
    local way = simulation.attack_facing
    if not way then return nil end
    if simulation.attack_pose ~= BETWEEN_POSE then
        self.at = way
        return nil
    end
    self.at = self.at or way
    return between(self.at, NEXT[self.at])
end

-- Every tick, a script's too.
function HeroTurn:tick(app)
    local simulation = app.simulation
    if app.attack and app.attack.state == Attack.SPINNING then
        simulation.turning, self.queue = spun(self, simulation), {}
        self.way = simulation.attack_facing or simulation.facing
        return
    end
    self.at = nil
    local way = simulation.facing
    if simulation.attack_pose and not simulation.diagonal or simulation.script_pose or simulation.hurt_pose or simulation.form ~= "normal" or not OPPOSITE[way] then
        self.way, self.queue, simulation.turning = way, {}, nil
        return
    end
    if simulation.diagonal then
        self.way, self.queue, simulation.turning = way, {}, simulation.diagonal
        return
    end
    if self.way and OPPOSITE[self.way] and way ~= self.way then self:_turn(self.way, way)
    elseif self.queue[1] then
        self.left = self.left - 1
        if self.left <= 0 then
            table.remove(self.queue, 1)
            self.left = HeroTurn.HALF
        end
    end
    self.way, simulation.turning = way, self.queue[1]
end

return HeroTurn
