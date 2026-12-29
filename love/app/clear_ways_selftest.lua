-- Through the shipping App over every outdoor stage: wherever FFA's ground joins two places, the hero who keeps clear of walls and water
-- gets from one to the other too (issue 0306).
local Activation = require("love.app.room_story_activation_selftest")
local StageSides = require("love.world.stage_sides")

local Selftest = {}

local WAYS, STEPS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }, 8
local ROW = 1000

-- The places half a cell apart where feet may stand outdoors.
local function places(world)
    local known, list = {}, {}
    for z = 0, 128, 0.5 do
        for x = 0, 160, 0.5 do
            local place = { x = x, z = z }
            local ok, y = pcall(world.ground_at, world, place)
            local stage = ok and y and world:stage_at(place)
            if stage and not stage.indoors then
                place.y, place.half, place.stage = y, StageSides.half_off(stage, place), stage.name
                known[x * 2 + z * ROW], list[#list + 1] = place, place
            end
        end
    end
    return known, list
end

-- Where half a cell's walk leads, and whether the hero himself may walk it.
local function step(world, known, from, way)
    local at, clear = from, true
    for _ = 1, STEPS do
        local to = { x = at.x + way[1] / 16, y = at.y, z = at.z + way[2] / 16 }
        to.y = world:floor_for_step(at, to)
        if not to.y then return nil end
        clear = clear and not world:steps_half_off(at, to)
        at = world:inside(to)
        if at ~= to and not (clear or from.half) then error(string.format("the hero cannot cross the edge of the world at %.1f, %.1f", from.x, from.z)) end
    end
    return known[at.x * 2 + at.z * ROW], clear
end

-- Numbers every place by the area it lies in, over all steps or only over the hero's own.
local function number(list, field, own)
    local areas = {}
    for _, first in ipairs(list) do
        if not first[field] and not (own and first.half) then
            local area, head = { first }, 1
            areas[#areas + 1], first[field] = area, #areas + 1
            while area[head] do
                for _, edge in ipairs(area[head].edges) do
                    local to = edge.to
                    if not to[field] and (not own or edge.clear and not to.half) then
                        to[field], area[#area + 1] = #areas, to
                    end
                end
                head = head + 1
            end
        end
    end
    return areas
end

function Selftest.run(filesystem, rom)
    local app = Activation.new_session(filesystem, rom)
    local walked = 0
    for _, map in ipairs(app.world_maps.order) do
        local world = app.world_maps:entry(map).world
        local known, list = places(world)
        for _, from in ipairs(list) do
            from.edges = {}
            for _, way in ipairs(WAYS) do
                local to, clear = step(world, known, from, way)
                if to then from.edges[#from.edges + 1] = { to = to, clear = clear } end
            end
        end
        number(list, "land", false)
        local owner = {}
        for index, area in ipairs(number(list, "own", true)) do
            local at = area[1]
            if #area > 1 and owner[at.land] then
                error(string.format("map %02X, %s: the hero cannot come to %.1f, %.1f (%d places)", map, at.stage, at.x, at.z, #area))
            end
            if #area > 1 then owner[at.land] = index end
        end
        walked = walked + #list
    end
    assert(walked > 50000, "no ground was walked")
    print("clear ways: walls and water hold the hero from no place FFA lets him walk to")
    return true
end

return Selftest
