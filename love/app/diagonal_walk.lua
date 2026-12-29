-- The hero walks between his four ways while the pad holds two. FFA's rules know four: doors, floors, what is pushed and what carries him are asked about
-- moves along one line, at the lines of the 8px grid. So a diagonal is two of FFA's strides walked by turns, from a crossing of the grid to the next one
-- across, a little under three moves in two ticks, which is as fast as he goes straight. `simulation.pair` is the one under way, and
-- `simulation.diagonal` the way he then looks, until he goes one of the four again.
local RoomFlow = require("love.app.room_flow")
local RoomTouch = require("love.app.room_touch")

local DiagonalWalk = {}
DiagonalWalk.__index = DiagonalWalk

DiagonalWalk.PACE = math.sqrt(2)
local ACTIONS = { east = { right = true }, west = { left = true }, north = { up = true }, south = { down = true } }
local BACK = { east = { -1, 0 }, west = { 1, 0 }, north = { 0, 1 }, south = { 0, -1 } }

function DiagonalWalk.new() return setmetatable({ owed = 0 }, DiagonalWalk) end

function DiagonalWalk.forget(simulation) simulation.pair, simulation.diagonal = nil, nil end

local function ways(actions)
    return actions.right and "east" or actions.left and "west" or nil, actions.up and "north" or actions.down and "south" or nil
end

local function on_line(position, way)
    return ((way == "east" or way == "west") and position.x or position.z) * 16 % 8 == 0
end

-- What the pad asks for at a crossing: a pair of strides, begun, or the one way that is open. Nothing where FFA's own rules go on.
local function begin(simulation, actions)
    local x, z = ways(actions)
    if not (x and z) then
        if x or z then simulation.diagonal = nil end
        return nil
    end
    if simulation.stride or simulation.slide or not on_line(simulation.position, x) or not on_line(simulation.position, z) then return nil end
    simulation.diagonal = z .. x
    local facing = (simulation.facing == x or simulation.facing == z) and simulation.facing or x
    local across, along = simulation:open_ways(x, z)
    if across and along then
        simulation.pair = { open = { x, z }, turn = 1, done = 0, facing = facing }
        return nil
    end
    return across and ACTIONS[x] or along and ACTIONS[z] or ACTIONS[facing]
end

-- A pair has come to its crossing along the last of its two lines; the tiles are asked for the other one too.
local function ask_crossing(app, last)
    local simulation = app.simulation
    for _, way in ipairs(simulation.pair.done_ways or {}) do
        if way ~= last then
            local step = BACK[way]
            local position = simulation.position
            return RoomTouch.after_move(app, { x = position.x + step[1] / 16, y = position.y, z = position.z + step[2] / 16 })
        end
    end
    return nil
end

-- One tick. `move(actions)` walks one move of FFA's and answers whether anything else took the hero over; `start(touched)` starts what a tile set off.
function DiagonalWalk:tick(app, actions, move, start)
    local simulation = app.simulation
    if not simulation.pair then
        local only = begin(simulation, actions)
        if not simulation.pair then
            self.owed = 0
            return move(only or actions)
        end
    end
    self.owed = self.owed + (#simulation.pair.open > 1 and DiagonalWalk.PACE or 1) * simulation.speed
    while self.owed >= 1 do
        local pair = simulation.pair
        if not pair then
            begin(simulation, actions)
            pair = simulation.pair
            if not pair then break end
        end
        self.owed = self.owed - 1
        pair.turn = pair.turn % #pair.open + 1
        local way, before = pair.open[pair.turn], simulation.position
        simulation.stride = nil
        local taken = move(ACTIONS[way])
        if taken or RoomFlow.script_running(app) or simulation.slide or simulation.pair ~= pair then
            simulation.pair, simulation.stride = nil, nil
            break
        end
        pair.done = pair.done + 1
        simulation.facing = pair.facing
        local at = simulation.position
        local still = at.x == before.x and at.z == before.z
        if still or on_line(at, way) then
            table.remove(pair.open, pair.turn)
            pair.done_ways = pair.done_ways or {}
            if not still then pair.done_ways[#pair.done_ways + 1] = way end
        end
        if #pair.open == 0 then
            local touched = on_line(at, "east") and on_line(at, "south") and ask_crossing(app, way)
            simulation.pair, simulation.stride = nil, nil
            -- Refused halfway, he walks what is left of the stride as FFA has it.
            for _, line in ipairs({ "east", "south" }) do
                if not on_line(at, line) then simulation.stride = line end
            end
            if touched then
                assert(touched.ok, touched.error)
                start(touched)
            end
            if touched and touched.story then break end
        end
    end
end

return DiagonalWalk
