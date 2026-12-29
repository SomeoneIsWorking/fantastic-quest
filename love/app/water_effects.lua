-- What whoever moves through water does to it: a step in a puddle throws drops and leaves a ring, the swimming chocobo has foam at its
-- breast and draws a wake, and rings go out from it while it rests. Watched from the moves and never changing them; kept by the tick, so
-- it stands still when the game does. Drawn by love/render/water_ripples.lua. Places are where the stage draws them, not FFA's.
local PlayerForm = require("love.game.player_form")
local Puddles = require("love.world.puddles")

local WaterEffects = {}
WaterEffects.__index = WaterEffects

-- How long each lasts, in ticks.
WaterEffects.RING, WaterEffects.DROPS, WaterEffects.WAKE = 38, 20, 64
-- A splash for every step of this many cells.
WaterEffects.STRIDE = 0.5
-- A resting swimmer sends out a ring this often.
WaterEffects.REST = 66
-- Further than this in a tick is no swim: a door, a script, the round world's seam.
local JUMP = 0.5

function WaterEffects.new()
    return setmetatable({ clock = 0, rings = {}, drops = {}, wake = {}, feet = setmetatable({}, { __mode = "k" }) }, WaterEffects)
end

local function drawn_at(app, position)
    local stage = app.world:stage_at(position)
    if not stage then return nil end
    local place = stage.indoors and position or stage:lift(position)
    return place and not place.climbing and place or nil, stage
end

-- `inside(x, z)` tells the water from its banks, which a ring does not climb.
function WaterEffects:ring(place, size, inside)
    self.rings[#self.rings + 1] = { x = place.x, y = place.y, z = place.z, born = self.clock, size = size, inside = inside }
end

function WaterEffects:_splash(place, level, large, inside)
    local at = { x = place.x, y = level, z = place.z }
    self:ring(at, large and 0.75 or 0.55, inside)
    self.drops[#self.drops + 1] = { x = at.x, y = at.y, z = at.z, born = self.clock, size = large and 1.5 or 1 }
end

-- One who walks: a splash on the way into a puddle and at every step through it.
function WaterEffects:_walk(app, walker, position, large)
    local seen = self.feet[walker]
    if not seen then seen = { gone = 0 } self.feet[walker] = seen end
    local moved = seen.x and math.abs(position.x - seen.x) + math.abs(position.z - seen.z) or 0
    if moved == 0 and seen.x then return end
    seen.x, seen.z = position.x, position.z
    local place, stage = drawn_at(app, position)
    local level, inside
    if place then level, inside = Puddles.at(stage, place) end
    if not level then seen.wet = false return end
    seen.gone = seen.wet and moved <= JUMP and seen.gone + moved or WaterEffects.STRIDE
    seen.wet = true
    if seen.gone >= WaterEffects.STRIDE then
        seen.gone = seen.gone - WaterEffects.STRIDE
        self:_splash(place, level, large, inside)
    end
end

function WaterEffects:_swim(app)
    local place, stage = drawn_at(app, app.simulation.position)
    local last = self.swimmer
    local function inside(x, z)
        local area = stage:area_at(math.floor(x), math.floor(z))
        return area ~= nil and area.kind == "water"
    end
    if not place or not inside(place.x, place.z - 1 / 32) then self.swimmer = nil return end
    local dx, dz = last and place.x - last.x or 0, last and place.z - last.z or 0
    local length = math.sqrt(dx * dx + dz * dz)
    local now = { x = place.x, y = place.y, z = place.z, way = last and last.way, rested = 0, swims = false, inside = inside }
    if length > 0 and length <= JUMP then
        now.way, now.swims = { dx / length, dz / length }, true
        self.wake[#self.wake + 1] = { x = place.x, y = place.y, z = place.z, way = now.way, born = self.clock, inside = inside }
    elseif length == 0 and last then
        now.rested = last.rested + 1
        if now.rested % WaterEffects.REST == 12 then self:ring(place, 1.05, inside) end
    end
    self.swimmer = now
end

-- After a gameplay tick: who moved through what.
function WaterEffects:tick(app)
    local simulation = app.simulation
    if self.world ~= app.world then self.world, self.rings, self.drops, self.wake, self.swimmer = app.world, {}, {}, {}, nil end
    if simulation.form == PlayerForm.CHOCOBOAT then self:_swim(app) return end
    self.swimmer = nil
    if (simulation.jump_height or 0) == 0 then self:_walk(app, simulation, simulation.position, simulation.form ~= PlayerForm.NORMAL) end
end

local function forget(list, now, life)
    while list[1] and now - list[1].born >= life do table.remove(list, 1) end
end

-- Every tick, a script's too.
function WaterEffects:advance()
    self.clock = self.clock + 1
    forget(self.rings, self.clock, WaterEffects.RING)
    forget(self.drops, self.clock, WaterEffects.DROPS)
    forget(self.wake, self.clock, WaterEffects.WAKE)
end

return WaterEffects
