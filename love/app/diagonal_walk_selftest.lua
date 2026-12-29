-- Through the shipping App: with two ways held the hero walks between them, from crossing to crossing of the 8px grid, as fast as he goes straight; at a wall he goes on
-- along the open way, and what he strikes with goes the way he looks.
local Activation = require("love.app.room_story_activation_selftest")
local App = require("love.app")
local EighthTurn = require("love.game.eighth_turn")

local Selftest = {}

local KEYS = { right = "right", left = "left", up = "up", down = "down" }

function Selftest.run(filesystem, rom)
    local app = Activation.new_session(filesystem, rom)
    local simulation = app.simulation
    local function put(x, z)
        local place = { x = x, z = z }
        place.y = assert(app.world:ground_at(place), "no ground at the test's place")
        assert(simulation:place(place))
        simulation.facing, simulation.diagonal, simulation.pair = "south", nil, nil
    end
    local function hold(keys, ticks, each)
        for _, key in ipairs(keys) do app.input:keypressed(KEYS[key]) end
        for _ = 1, ticks do
            app:update(App.FIXED_STEP_SECONDS)
            if each then each() end
        end
        for _, key in ipairs(keys) do app.input:keyreleased(KEYS[key]) end
    end
    local start = { x = simulation.position.x, z = simulation.position.z }
    local open
    for _, way in ipairs({ { "right", "down", "east", "south" }, { "left", "down", "west", "south" }, { "right", "up", "east", "north" }, { "left", "up", "west", "north" } }) do
        put(math.floor(start.x * 2) / 2, math.floor(start.z * 2) / 2)
        local across, along = simulation:open_ways(way[3], way[4])
        if across and along then open = way break end
    end
    assert(open, "no way between two is open at the start")
    local from = simulation.position
    hold({ open[1], open[2] }, 12)
    local to, diagonal = simulation.position, open[4] .. open[3]
    local dx, dz = math.abs(to.x - from.x) * 16, math.abs(to.z - from.z) * 16
    assert(dx > 6 and dz > 6 and math.abs(dx - dz) <= 8, string.format("he went %g by %g", dx, dz))
    assert(simulation.diagonal == diagonal and simulation.turning == diagonal, "he looks " .. tostring(simulation.turning))
    for _ = 1, 20 do app:update(App.FIXED_STEP_SECONDS) end
    assert(simulation:on_crossing() and not simulation.pair and not simulation.stride, "he does not come to stand on the grid")
    assert(simulation.diagonal == diagonal, "standing he looks elsewhere")
    hold({ open[1] }, 2)
    assert(simulation.diagonal == nil, "one way alone is one of the four")

    -- Everywhere he may go he ends on the grid, whatever he meets.
    put(from.x, from.z)
    for turn = 1, 24 do
        local keys = ({ { "right", "down" }, { "right", "up" }, { "left", "up" }, { "left", "down" } })[turn % 4 + 1]
        hold(keys, 9 + turn * 3 % 7)
        for _ = 1, 14 do app:update(App.FIXED_STEP_SECONDS) end
        assert(simulation:on_crossing() or simulation.slide, "turn " .. turn .. " leaves him between the lines")
    end

    assert(EighthTurn.between("east", "northeast") == 1 and EighthTurn.between("east", "southeast") == -1 and EighthTurn.between("south", "southeast") == 1)
    assert(EighthTurn.between("west", "northeast") == nil and EighthTurn.between("west", nil) == nil)
    assert(EighthTurn.mask(1, 1) == 5 and EighthTurn.mask(8, 1) == 9 and EighthTurn.mask(8, -1) == 10 and EighthTurn.mask(2, nil) == 2)
    local program = { records = { { control = 0x50, sprite_selector = 0x11, source_x_offset = 16, source_y_offset = 0 },
        { control = 0x40, sprite_selector = 0x91, source_x_offset = 11, source_y_offset = -11 } } }
    local turned = EighthTurn.program(program, 1).records
    assert(turned[1].sprite_selector == 0x91 and turned[1].source_x_offset == 11 and turned[1].source_y_offset == -11, "east turns to the northeast")
    assert(turned[2].sprite_selector == 0x14 and turned[2].source_x_offset == 0 and turned[2].source_y_offset == -16, "and that to the north")
    assert(EighthTurn.program(program, 1).records == turned and program.records[1].source_x_offset == 16, "a program is turned once, and beside FFA's")
    return true
end

return Selftest
