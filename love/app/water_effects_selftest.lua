-- Through the shipping App: a walk through a marsh pool splashes and one beside it does not, a swim leaves a wake that goes, a rest sends out rings.
local Activation = require("love.app.room_story_activation_selftest")
local WaterEffects = require("love.app.water_effects")

local Selftest = {}

local function put(app, x, z)
    local position = { x = x, z = z }
    position.y = assert(app.simulation:surface():floor_at(position), "nothing to stand on")
    assert(app.simulation:place(position))
end

local function hold(app, key, ticks)
    if key then app.input:keypressed(key) end
    for _ = 1, ticks do app:update(app.FIXED_STEP_SECONDS) end
    if key then app.input:keyreleased(key) end
end

function Selftest.run(filesystem, rom)
    local app = Activation.unharmed(Activation.new_session(filesystem, rom))
    Activation.finish_story(app)
    assert(require("love.app.room_load").place(app, { map = 0, room_x = 11, room_y = 9, tile_x = 6, tile_y = 6 }).ok)
    Activation.finish_story(app)
    put(app, 115, 79)
    hold(app, "right", 8)
    local water = app.water_effects
    assert(#water.rings == 0 and #water.drops == 0, "dry ground splashes")
    put(app, 119, 77)
    hold(app, "right", 24)
    assert(#water.rings >= 2 and #water.drops >= 1, "a pool does not splash")
    local ring = water.rings[1]
    assert(ring.inside(ring.x, ring.z) and not ring.inside(ring.x, ring.z + 4), "a ring knows no bank")
    hold(app, nil, WaterEffects.RING + 2)
    assert(#water.rings == 0 and #water.drops == 0, "a splash without a step, or one that stays")

    app.simulation.form = "chocoboat"
    put(app, 70.5, 71)
    hold(app, "up", 20)
    assert(#water.wake > 10 and water.swimmer.swims and water.swimmer.way[2] == -1, "a swim leaves no wake")
    hold(app, nil, WaterEffects.WAKE + 10)
    assert(#water.wake == 0 and not water.swimmer.swims, "a wake stays")
    local ringed = false
    for _ = 1, WaterEffects.REST do
        hold(app, nil, 1)
        ringed = ringed or #water.rings > 0
    end
    assert(ringed, "no ring goes out from who rests on the water")
    print("water effects: splashes in pools, a wake behind the swimmer, rings round one at rest")
    return true
end

return Selftest
