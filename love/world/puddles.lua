-- The shallow water one walks through: the marsh's pools (`pool` in a stage) and the puddles on a dungeon's floor (`puddle` in a
-- dungeon's room). love/render/stage_marsh.lua and love/render/kit_dressing.lua draw them, love/app/water_effects.lua asks who is in one.
local Puddles = {}

-- Half of what a dungeon's puddle covers of its cell. The hero is hardly narrower, so it counts from its rim on.
local WIDE, LONG = 0.5, 0.42

-- How far a pool reaches at an angle, as a part of its size: no pool is an ellipse.
function Puddles.outline(pool, angle)
    local salt = pool.x * 1.7 + pool.z * 2.3
    return 0.86 + 0.1 * math.sin(2 * angle + salt) + 0.07 * math.sin(3 * angle + salt * 1.9) + 0.03 * math.sin(7 * angle + salt)
end

local function within(pool, x, z, margin)
    local dx, dz = (x - pool.x) / (pool.width + margin), (z - pool.z) / (pool.length + margin)
    local away = dx * dx + dz * dz
    return away < 1 and math.sqrt(away) < Puddles.outline(pool, math.atan2(dz, dx))
end

-- The pool of a stage that a point lies in, or within `margin` of.
function Puddles.pool(stage, x, z, margin)
    for _, pool in ipairs(stage.pools) do
        if within(pool, x, z, margin) then return pool end
    end
    return nil
end

-- How high the shallow water stands at a drawn place of the stage and what tells its surface from the dry ground round it, or nil.
function Puddles.at(stage, place)
    local pool = stage.pools and Puddles.pool(stage, place.x, place.z, 0)
    if pool then
        if math.abs(pool.y - place.y) >= 0.5 then return nil end
        return pool.y, function(x, z) return within(pool, x, z, 0) end
    end
    for _, thing in ipairs(stage.kit and stage.kit.dressing or {}) do
        if thing.kind == "puddle" then
            local middle_x, middle_z = stage.x0 + thing.x + 0.5, stage.z0 + thing.z + 0.5
            local function inside(x, z)
                local dx, dz = (x - middle_x) / WIDE, (z - middle_z) / LONG
                return dx * dx + dz * dz < 1
            end
            if inside(place.x, place.z) then return place.y, inside end
        end
    end
    return nil
end

return Puddles
