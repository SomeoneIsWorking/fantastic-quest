-- Every monster's shot and blow goes the way its picture points: out of the front of whoever makes it.
local Selftest = {}

local NpcProjectile = require("love.game.npc_projectile")
local ProjectileAssets = require("love.assets.projectile")
local ProjectileRuntime = require("love.game.projectile_runtime")

local FAR = { x = 90, y = 0, z = 90 }
local WAYS = { [1] = { 1, 0, 0 }, [2] = { -1, 0, 1 }, [4] = { 0, -1, 2 }, [8] = { 0, 1, 3 } }

-- Rooms of 10 by 8 units on level ground, 16 pixels to the unit.
local function flat_world()
    return { source_pixel_position = function(_, position)
        return { x = position.x % 10 * 16, y = position.z % 8 * 16 }
    end }
end

local function runtime(definitions)
    local shots = ProjectileRuntime.new()
    shots:configure(definitions, flat_world(), {}, {}, nil)
    return shots
end

local function assert_ahead(definitions)
    for kind, definition in pairs(definitions) do
        local path = NpcProjectile.path(definition)
        for direction, way in pairs(WAYS) do
            if path ~= "free" then
                local start = { x = 5, y = 0, z = 4 }
                -- Who swings a weapon has turned since the swing began; a shot in the air keeps its way.
                local shot = assert(NpcProjectile.create(definition, start, path == "melee" and 1 or direction, 7))
                shot.movement_delay = 1
                assert(shot:tick(function() return 0 end, FAR, { ok = true, active = true, position = start, direction = direction }).ok)
                local ahead = (shot.position.x - start.x) * way[1] + (shot.position.z - start.z) * way[2]
                local behind = definition.pattern.records[1].vector.x < 0
                assert(ahead ~= 0 and (ahead < 0) == behind, string.format("shot $%02x goes backwards, facing %d", kind, direction))
                assert(ProjectileRuntime.pose(shot) == (definition.poses[0][way[3]] or nil),
                    string.format("shot $%02x points another way than it goes, facing %d", kind, direction))
            end
        end
    end
end

local function assert_aimed(definitions)
    local shots, kind = runtime(definitions), nil
    for index, definition in pairs(definitions) do
        if NpcProjectile.path(definition) == "free" and (not kind or index < kind) then kind = index end
    end
    for _, from in ipairs({ { x = 5, y = 0, z = 4 }, { x = 5, y = 0, z = 8 } }) do
        for _, way in pairs(WAYS) do
            local target = { x = from.x + way[1] * 3, y = 0, z = from.z + way[2] * 3 }
            local shot = assert(shots:spawn({ projectile_type = kind, position = from, direction = 1 }, target)).projectile
            for _ = 1, 20 do assert(shot:tick(function() return 0 end, FAR, {}).ok) end
            assert((shot.position.x - from.x) * way[1] + (shot.position.z - from.z) * way[2] > 0.25,
                string.format("a shot aimed at the hero from row %d goes away from the hero", from.z))
            shots:clear()
        end
    end
end

function Selftest.run(_, rom)
    local definitions = assert(ProjectileAssets.decode_definitions(rom)).definitions
    assert_ahead(definitions)
    assert_aimed(definitions)
    print("monsters' shots: every one flies the way it points, and an aimed one comes at the hero")
    return true
end

return Selftest
