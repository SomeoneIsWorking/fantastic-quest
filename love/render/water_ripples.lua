-- Rings, drops, foam and the wake (love/app/water_effects.lua) in pixels of FFA's size on the water's own grid, in the lighter shades of
-- its ramp. What lies on the water is drawn before the figures, the drops after them.
local Projection = require("love.render.projection")
local WaterEffects = require("love.app.water_effects")
local WorldMeshGpu = require("love.render.world_mesh_gpu")

local WaterRipples = {}
WaterRipples.__index = WaterRipples

local MOST = 1600
local GRID = 16
local PIXEL = 1 / GRID
-- Over the water, which lies up to 1/64 over the ground.
local LIFT = 1 / 32

local function scatter(number)
    local value = math.sin(number * 12.9898) * 43758.5453
    return value - math.floor(value)
end

function WaterRipples.new()
    return setmetatable({ vertices = {}, count = 0, flat = 0, taken = {} }, WaterRipples)
end

local CORNERS = { { 0, 0 }, { 1, 0 }, { 1, 1 }, { 0, 0 }, { 1, 1 }, { 0, 1 } }
function WaterRipples:_quad(x, y, z, size, up, color)
    if self.count >= MOST then return end
    for corner, side in ipairs(CORNERS) do
        local index = self.count * 6 + corner
        local vertex = self.vertices[index] or {}
        self.vertices[index] = vertex
        local rise = side[2] * size
        vertex[1], vertex[2], vertex[3] = x + side[1] * size, y + up[2] * rise, z + up[3] * rise
        vertex[4], vertex[5], vertex[6], vertex[7] = color[1], color[2], color[3], 1
    end
    self.count = self.count + 1
end

local LYING = { 0, 0, 1 }
-- One pixel of the water's grid, once; none on the bank.
function WaterRipples:_pixel(of, x, z, color)
    local column, row = math.floor(x * GRID), math.floor(z * GRID)
    local key = column + row * 65536
    if self.taken[key] or not of.inside(x, z) then return end
    self.taken[key] = true
    self:_quad(column / GRID, of.y + LIFT, row / GRID, PIXEL, LYING, color)
end

-- A ring that widens, thins out and is gone.
function WaterRipples:_ring(ring, age, ramp)
    local along = age / WaterEffects.RING
    local radius = ring.size * (0.25 + 0.75 * math.sqrt(along))
    local steps = math.ceil(2 * math.pi * radius * GRID * 1.4)
    local broken = math.max(0, along - 0.45) * 1.8
    for step = 0, steps - 1 do
        local angle = step * 2 * math.pi / steps
        -- It breaks up in arcs, not in dust.
        if scatter(math.floor(angle * 2.6) + ring.born * 0.37) >= broken then
            self:_pixel(ring, ring.x + math.cos(angle) * radius, ring.z + math.sin(angle) * radius, ramp[along < 0.6 and 1 or 2])
        end
    end
end

-- Two lines spreading behind the swimmer, and the churned water between them close by.
function WaterRipples:_wake(point, age, ramp)
    local along = age / WaterEffects.WAKE
    local wide = 0.3 + 0.85 * along
    local across_x, across_z = -point.way[2], point.way[1]
    local whole = along < 0.55 or math.floor(point.born / 3) % (along < 0.8 and 3 or 4) ~= 0 and along < 0.8 or math.floor(point.born / 3) % 3 == 0
    for side = -1, 1, 2 do
        if whole then
            for thick = 0, along < 0.35 and 1 or 0 do
                local out = side * (wide - thick * PIXEL)
                for half = 0, 1 do
                    self:_pixel(point, point.x + across_x * out - point.way[1] * half * PIXEL, point.z + across_z * out - point.way[2] * half * PIXEL,
                        ramp[along < 0.5 and 1 or 2])
                end
            end
        end
    end
    if along < 0.4 then
        for fleck = 1, 2 do
            local own = scatter(point.born * 1.7 + fleck * 5.1)
            if own > along * 2 then
                local out = (scatter(point.born + fleck * 9.3) - 0.5) * 0.5
                self:_pixel(point, point.x + across_x * out, point.z + across_z * out, ramp[1])
            end
        end
    end
end

-- Foam pushed up before the breast.
function WaterRipples:_bow(swimmer, clock, ramp)
    local way = swimmer.way
    for step = -6, 6 do
        local angle = step / 6 * 1.45
        local reach = 0.5 + 0.06 * scatter(step * 3.3 + math.floor(clock / 4) * 7.7)
        local ahead, aside = math.cos(angle) * reach - 0.05, math.sin(angle) * 0.42
        for thick = 0, scatter(step + math.floor(clock / 5) * 2.9) > 0.4 and 1 or 0 do
            local out = ahead - thick * PIXEL
            self:_pixel(swimmer, swimmer.x + way[1] * out - way[2] * aside, swimmer.z + way[2] * out + way[1] * aside, ramp[1])
        end
    end
end

function WaterRipples:_drops(splash, age, ramp)
    for drop = 1, 7 do
        local own = splash.born * 0.71 + drop
        local angle, speed = (drop + scatter(own)) * 2 * math.pi / 7, 0.4 + 0.5 * scatter(own + 3)
        local time, climb = age / 60, (1.7 + 1.1 * scatter(own + 7)) * math.sqrt(splash.size)
        local high = climb * time - 9 * time * time
        if high > 0 then
            local out = 0.12 + speed * splash.size * time * 2
            self:_quad(splash.x + math.cos(angle) * out, splash.y + LIFT + high * Projection.UPRIGHT, splash.z + math.sin(angle) * out, drop % 3 == 1 and 2 * PIXEL or PIXEL, Projection.UP,
                ramp[drop % 3 == 0 and 2 or 1])
        end
    end
end

-- Whose colours the water of a stage has.
function WaterRipples.class(stage)
    if stage.kit then return stage.kit.colours.glass or "lake" end
    return stage.gloom and "sump" or "water"
end

-- `ramp` is the water's.
function WaterRipples:gather(effects, ramp)
    self.count, self.taken = 0, {}
    local clock = effects.clock
    if effects.swimmer and effects.swimmer.swims then self:_bow(effects.swimmer, clock, ramp) end
    for index = #effects.wake, 1, -1 do self:_wake(effects.wake[index], clock - effects.wake[index].born, ramp) end
    for _, ring in ipairs(effects.rings) do self:_ring(ring, clock - ring.born, ramp) end
    self.flat = self.count
    for _, splash in ipairs(effects.drops) do self:_drops(splash, clock - splash.born, ramp) end
    if self.count == 0 then return end
    self.program = self.program or WorldMeshGpu.new()
    self.mesh = self.mesh or love.graphics.newMesh(WorldMeshGpu.vertex_format(), MOST * 6, "triangles", "stream")
    self.mesh:setVertices(self.vertices, 1, self.count * 6)
end

local ORIGIN = { x = 0, y = 0, z = 0 }
function WaterRipples:_draw(first, count, projection)
    if count == 0 then return end
    self.mesh:setDrawRange(first * 6 + 1, count * 6)
    self.program:draw(self.mesh, projection, ORIGIN, "lequal", false)
end

function WaterRipples:lying(projection) self:_draw(0, self.flat, projection) end
function WaterRipples:flying(projection) self:_draw(self.flat, self.count - self.flat, projection) end

function WaterRipples:release()
    if self.mesh then self.mesh:release() end
end

return WaterRipples
