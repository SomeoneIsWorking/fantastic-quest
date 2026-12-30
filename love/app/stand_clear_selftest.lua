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

-- Every way between two rooms, across the whole of its opening and a cell deep on both sides, has a picture of the hero, its doors shut
-- as they are until the room is entered (issue 0289).
local function assert_ways_shown(app)
    local asked = 0
    local function ask(entry, art, position)
        local world = entry.world
        position.y = world:floor_at(position)
        local stage = position.y and world:stage_at(position)
        if not stage or not stage.indoors then return end
        asked = asked + 1
        if not Diorama.jump_anchors(world, { position = position }, stage, art) then
            error(string.format("the picture has no place for the hero on map %02X at %.4f, %.4f", art.map or 0, position.x, position.z))
        end
    end
    for _, map in ipairs(app.world_maps.order) do
        local entry = app.world_maps:entry(map)
        local art = entry.room_art_runtime:current()
        for _, record in pairs(app.room_session.scripts_by_map[map].rooms) do
            local west, far = record.room.x * 10, record.room.z * 8
            if entry.world:has_room(map, record.room) then
                for along = 0, 10 - 1 / 4, 1 / 4 do
                    for deep = 1 / 16, 1, 1 / 8 do
                        ask(entry, art, { x = west + along, z = far + deep })
                        ask(entry, art, { x = west + along, z = far + 8 - deep })
                        if along < 8 then
                            ask(entry, art, { x = west + deep, z = far + along })
                            ask(entry, art, { x = west + 10 - deep, z = far + along })
                        end
                    end
                end
            end
        end
    end
    assert(asked > 10000, "no way between rooms was asked for")
    return asked
end

-- A place without one ends no game: the hero shows where he last had one, and the place is told.
local function assert_never_lost(app)
    local world = app.world
    local at = standing(world, 54, 52.5)
    local stage, art, say = world:stage_at(at), app.room_art_runtime:current(), print
    local seen = Diorama.hero_anchors(world, { position = at }, stage, art)
    local told = 0
    print = function() told = told + 1 end
    for _ = 1, 3 do
        local anchor = Diorama.hero_anchors(world, { position = { x = -400, y = 0, z = 52.5 } }, stage, art)
        assert(anchor and anchor.x == seen.x and anchor.z == seen.z, "the hero is not where he last was seen")
    end
    print = say
    assert(told == 1 and next(Diorama.lost), "a place without a picture is not told once")
    Diorama.lost = {}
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

-- A monster's shot flies out over the water, as in FFA, and is drawn there; one along the ground still does.
local function assert_shots(app, world)
    local shots, kind, crossed = app.projectile_runtime, nil, 0
    for index, definition in pairs(app.projectile_definitions) do
        if definition.collision_flags == 0x62 and (not kind or index < kind) then kind = index end
    end
    for z = 24, 63 do
        for x = 60, 89 do
            local bank, over = { x = x + 0.5, z = z + 0.5 }, { x = x + 1.5, z = z + 0.5 }
            bank.y = world:ground_at(bank)
            if bank.y and not world:ground_at(over) and select(2, world:stage_at(over):water_at(x + 1, z)) then
                shots:clear()
                assert(shots:spawn({ projectile_type = kind, position = bank, direction = 1 }, app.simulation.position).spawned)
                for _ = 1, 40 do assert(shots:tick({ x = 0, y = 0, z = 0 }, 1, {}, true).ok) end
                local shot = shots.projectiles[1]
                if shot and shot.position.x > over.x then
                    crossed = crossed + 1
                    assert(Diorama.sprite_anchor(world, shot.position, world:stage_at(shot.position)), "a shot over water is not drawn")
                end
            end
        end
    end
    shots:clear()
    assert(crossed > 10, "the water's edge stops a monster's shot")
end

function Selftest.run(filesystem, rom)
    local app = Activation.unharmed(Activation.new_session(filesystem, rom))
    Activation.finish_story(app)
    local world = app.world_maps:entry(0).world
    assert_banks(world)
    assert_bridge(world)
    assert_flyers(app, world)
    assert_shots(app, world)
    assert(not StageSides.half_off(world:stage_at({ x = 54, z = 53 }), standing(world, 54, 53)), "a corner cannot be passed")
    assert(require("love.app.room_load").place(app, { map = 0, room_x = 8, room_y = 5, tile_x = 4, tile_y = 9 }).ok)
    Activation.finish_story(app)
    assert_ledge(app, world)
    assert_never_lost(app)
    assert_ways_shown(app)
    print("stand clear: no stand half over water or in a hut's wall, bridges without a jump, a blow lands up a ledge")
    return true
end

return Selftest
