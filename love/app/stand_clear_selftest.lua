-- Through the shipping App on map $00: the hero keeps clear of banks and hut walls, is drawn without a sideways jump on the way
-- over a bridge, and strikes whoever is seen beside him up a ledge (issue 0285).
local Activation = require("love.app.room_story_activation_selftest")
local App = require("love.app")
local AttackEffects = require("love.app.attack_effects")
local Diorama = require("love.render.diorama")
local StageSides = require("love.world.stage_sides")

local Selftest = {}

local function standing(world, x, z)
    local position = { x = x, z = z }
    position.y = assert(world:ground_at(position), string.format("no ground at %.2f, %.2f", x, z))
    return position
end

-- Where the hero stops after holding one way from a place.
local function walk(world, position, step, pixels)
    for _ = 1, pixels do
        local to = { x = position.x + step[1] / 16, y = position.y, z = position.z + step[2] / 16 }
        to.y = world:floor_for_step(position, to)
        if not to.y or world:steps_half_off(position, to) then break end
        position = to
    end
    return position
end

local function assert_banks(world)
    assert(walk(world, standing(world, 54, 52.5), { 0, 1 }, 32).z == 53, "past a river's bend the hero stands half over the water")
    assert(walk(world, standing(world, 54.5, 52.5), { 0, 1 }, 32).z > 54, "the bank itself is closed")
    assert(walk(world, standing(world, 56.5, 90.5), { -1, 0 }, 32).x == 56.5, "the hero walks into a hut's wall")
end

-- Along the footbridge at x 94: from bank to bank the sprite goes with the hero.
local function assert_bridge(world)
    for _, row in ipairs({ 54, 54.5, 55 }) do
        for pixel = -16, 32 do
            local position = standing(world, 94 + pixel / 16, row)
            local _, ground = Diorama.jump_anchors(world, { position = position }, world:stage_at(position), { map = 0 })
            assert(math.abs(ground.x - position.x) < 0.1, "a bridge's end throws the hero aside")
        end
    end
end

local function assert_ledge(app, world)
    local hero, foe = standing(world, 82.5, 45.5), standing(world, 82.5, 43)
    assert(foe.y > hero.y and hero.z - foe.z == 2.5, "the ledge at 82,43 is gone")
    local seen = AttackEffects.seen_position(world, hero, foe)
    assert(seen and hero.z - seen.z < 1.5, "a foe up a ledge is not seen beside the hero")
    assert(not AttackEffects.seen_position(world, hero, standing(world, 82.5, 46)), "a foe on the hero's level is moved")
    app.room_npc_lifecycle:add_empty_chest(foe)
    app.simulation:place(hero)
    app.simulation.facing = "north"
    app.input:keypressed("z")
    for _ = 1, 30 do app:update(App.FIXED_STEP_SECONDS) end
    app.input:keyreleased("z")
    assert(app.attack_runtime.last_hit_target >= 0, "the sword misses who is seen right before it, up a ledge")
end

-- What no walker enters a flyer crosses, and is drawn over.
local function assert_flyers(app, world)
    local air, over = world.media[3], 0
    for z = 48, 58, 0.5 do
        for x = 44, 60, 0.5 do
            local from = { x = x, z = z }
            from.y = world:ground_at(from)
            local to = { x = x, z = z - 0.5 }
            if from.y and not world:floor_for_step(from, to) then
                to.y = air:floor_for_step(from, to)
                if to.y then
                    over = over + 1
                    assert(Diorama.sprite_anchor(world, to, world:stage_at(to)), "a flyer over trees is not drawn")
                end
            end
        end
    end
    assert(over > 20, "trees and rock stop a flyer")
end

function Selftest.run(filesystem, rom)
    local app = Activation.unharmed(Activation.new_session(filesystem, rom))
    Activation.finish_story(app)
    local world = app.world_maps:entry(0).world
    assert_banks(world)
    assert_bridge(world)
    assert_flyers(app, world)
    assert(not StageSides.half_off(world:stage_at({ x = 54, z = 53 }), standing(world, 54, 53)), "a corner cannot be passed")
    assert(require("love.app.room_load").place(app, { map = 0, room_x = 8, room_y = 5, tile_x = 4, tile_y = 9 }).ok)
    Activation.finish_story(app)
    assert_ledge(app, world)
    print("stand clear: no stand half over water or in a hut's wall, bridges without a jump, a blow lands up a ledge")
    return true
end

return Selftest
