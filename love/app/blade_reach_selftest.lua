-- A weapon hits where it is drawn, in the shipping App: an enemy at the end of the blade is struck each way, one a pixel past it is not, FFA's setting
-- strikes only what FFA does, a swing strikes once, and no wall or step is struck through.
local Activation = require("love.app.room_story_activation_selftest")
local BladeReach = require("love.app.blade_reach")
local Shared = require("love.app.player_attack_selftest").shared
local SpriteGeometry = require("love.render.sprite_geometry")
local Walkability = require("love.world.walkability")

local Selftest = {}

local WAYS = { east = { 1, 0 }, west = { -1, 0 }, north = { 0, -1 }, south = { 0, 1 } }

-- How often a swing from `home` strikes an enemy so many pixels ahead.
local function blows(app, home, facing, pixels, weapon)
    Shared.stand(app, home, facing)
    app.player_hurt:clear()
    local way = WAYS[facing]
    local enemy = Shared.add_enemy(app, { x = home.x + way[1] * pixels / 16, y = home.y, z = home.z + way[2] * pixels / 16 })
    app.player_combat.weapon_id, app.will_charge.charge = weapon, 0
    local at, count, was = enemy.position, 0, app.attack_runtime.last_hit_damage
    Shared.press(app, "z")
    local before = false
    Shared.run_out(app, 700, function()
        local struck = app.attack_runtime.last_hit_target == enemy.object_id
        if struck and not before then count = count + 1 end
        before = struck
        enemy.behavior_delay = 255
        if not struck then enemy.position = at end
    end)
    return count, enemy, was
end

-- The farthest an enemy is struck at, in pixels.
local function reach(app, home, facing, weapon)
    local far = 0
    for pixels = 18, 48 do if blows(app, home, facing, pixels, weapon) > 0 then far = pixels end end
    return far
end

-- A place of the room with flat open ground for two and a quarter cells each way.
local function clearing(app, near)
    local level = near.y
    local function open(x, z)
        local at = { x = x, y = level, z = z }
        return Walkability.ground_at(app.world, app.prop_collision, at) == level
    end
    for z = 26, 29 do
        for x = 82.5, 87.5, 0.5 do
            local whole = true
            for step = -9, 9 do whole = whole and open(x + step / 4, z) and open(x, z + step / 4) end
            if whole then return { x = x, y = level, z = z } end
        end
    end
end

local function assert_overlap()
    local function pose(x0, x1, y0, y1)
        local tiles = { {}, {} }
        for index = 0, 255 do
            local x, y = index % 16, math.floor(index / 16)
            tiles[x < 8 and 1 or 2][y * 8 + x % 8 + 1] = x >= x0 and x <= x1 and y >= y0 and y <= y1 and 3 or 0
        end
        return { tiles = tiles, attr = 0 }
    end
    local blade, body = pose(0, 15, 4, 11), pose(2, 13, 0, 15)
    assert(BladeReach.overlaps(blade, body, 13, 0) and not BladeReach.overlaps(blade, body, 14, 0), "the last pixel of the blade counts, and no more")
    assert(BladeReach.overlaps(blade, body, 0, 11) and not BladeReach.overlaps(blade, body, 0, 12), "across as well")
end

function Selftest.run(filesystem, rom)
    assert_overlap()
    local app = Activation.new_session(filesystem, rom)
    Activation.finish_story(app)
    local home = { x = 85, z = 28 }
    home.y = assert(app.world:floor_at(home))
    app.simulation.position = { x = home.x, y = home.y, z = home.z }
    Shared.step(app)
    Activation.finish_story(app)
    app.enemy_actor = assert(app.targets[1], "the room has no enemy").actor_id
    home = assert(clearing(app, home), "the room has no clearing")
    local told = {}
    for _, weapon in ipairs({ 1, 2, 3 }) do
        for facing, way in pairs(WAYS) do
            app.settings.values.drawn_reach = false
            local short = reach(app, home, facing, weapon)
            app.settings.values.drawn_reach = true
            local long = reach(app, home, facing, weapon)
            local count, enemy = blows(app, home, facing, long, weapon)
            assert(count == 1, "a swing strikes " .. count .. " times")
            assert(blows(app, home, facing, long + 1, weapon) == 0, "a pixel past the blade is struck")
            assert(long > short, string.format("weapon %d reaches %d pixels %s, FFA's %d", weapon, long, facing, short))
            if weapon == 1 then
                -- The sword is out 16 pixels at most, and its picture ends with the last of its own 16.
                local least, most = 16, -1
                SpriteGeometry.each_pixel(enemy.pose, function(x, y)
                    local along = way[1] ~= 0 and x or y
                    least, most = math.min(least, along), math.max(most, along)
                end)
                local near = (way[1] + way[2] > 0) and least or 15 - most
                assert(long == 16 + 15 - near, string.format("the sword is drawn to %d pixels %s and strikes to %d", 31 - near, facing, long))
            end
            told[#told + 1] = string.format("%d %s %d->%d", weapon, facing, short, long)
        end
    end
    table.sort(told)
    print("blade reach: " .. table.concat(told, ", "))

    -- Behind something solid, and on another level, only FFA's box strikes.
    local east = { x = home.x + 27 / 16, y = home.y, z = home.z }
    local blocks = app.prop_collision
    app.prop_collision = setmetatable({ blocks_step = function(_, at, floor)
        return at.x > home.x + 0.5 and at.x < home.x + 1.2 or blocks ~= nil and blocks:blocks_step(at, floor)
    end }, { __index = blocks })
    assert(blows(app, home, "east", 27, 1) == 0, "the longer reach goes through a wall")
    app.prop_collision = blocks
    assert(blows(app, home, "east", 27, 1) == 1, "without it the enemy is struck")
    assert(east.y == home.y)
    return true
end

return Selftest
