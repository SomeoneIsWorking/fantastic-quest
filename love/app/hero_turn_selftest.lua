-- The hero turns by the ways between his four, and goes all the way round in a spin.
local Attack = require("love.game.attack")
local HeroTurn = require("love.app.hero_turn")
local PlayerRender = require("love.render.player")

local Selftest = {}

function Selftest.run()
    local simulation = { facing = "south", form = "normal" }
    local app, turn = { simulation = simulation, attack = { state = 0 } }, HeroTurn.new()
    local function shown(ticks)
        local ways = {}
        for _ = 1, ticks do
            turn:tick(app)
            if simulation.turning ~= ways[#ways] then ways[#ways + 1] = simulation.turning end
        end
        return table.concat(ways, " ")
    end
    assert(shown(3) == "" and not simulation.turning, "who stands still does not turn")
    simulation.facing = "west"
    assert(shown(HeroTurn.QUARTER) == "southwest" and simulation.turning, "a quarter turn goes by one way between")
    assert(shown(1) == "" and not simulation.turning, "and is over soon")
    simulation.facing = "east"
    assert(shown(8) == "southwest southeast" and not simulation.turning, "right round goes by the front")
    simulation.facing, simulation.hurt_pose = "north", "hurt"
    assert(shown(2) == "", "a hit does not turn him")
    simulation.hurt_pose = nil

    app.attack.state = Attack.SPINNING
    local ways = {}
    for _, way in ipairs({ "east", "north", "west", "south" }) do
        for _, pose in ipairs({ "swing_50", "swing_90" }) do
            simulation.attack_facing, simulation.attack_pose = way, pose
            turn:tick(app)
            ways[#ways + 1] = simulation.turning or way
        end
    end
    assert(table.concat(ways, " ") == "east northeast north northwest west southwest south southeast", "a spin shows " .. table.concat(ways, " "))

    local between = {}
    local set = { poses = {}, special = { swing_90 = { poses = { "a", "b", "c", "d" } } }, turns = { stand = {}, spin = { southeast = between } } }
    local player = { facing = "south", attack_pose = "swing_90", attack_facing = "south", turning = "southeast" }
    assert(PlayerRender.pose(set, player) == between, "the picture between two ways is not drawn")
    player.script_pose = "swing_90"
    assert(PlayerRender.pose(set, player) ~= between, "a script's pose is not turned")
    return true
end

return Selftest
