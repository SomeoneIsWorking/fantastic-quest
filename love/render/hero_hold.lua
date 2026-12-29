-- The hero moved aside by a wall stays there. FFA lets him walk half in one, so a wall's body pushes his picture clear of it
-- (love/render/outdoor_place.lua, love/render/indoor_place.lua); at the wall's end he walks on from where he is seen and does not go back.
-- What is kept is how far his picture stands from his place, a few pixels at most; half a cell becomes his place itself (love/app/stand_aside.lua).
local HeroHold = {}

-- He is moved, and comes back where he has to, no faster than so many times what he walks.
local PUSHED, BACK = 2.25, 1
local MOST, LEVEL, AIR = 0.625, 0.05, 0.13
-- Farther than this in one picture is no walk.
local LEAP = 0.5

local kept

local function toward(from, to, most) return from + math.max(-most, math.min(most, to - from)) end

local function plain(anchor, ground)
    return not anchor.doorway and not anchor.climbing and not anchor.flying and not anchor.abed and not ground.climbing and not ground.flying
end

-- `anchors(position, way)` answers the sprite's anchor and its ground in the picture, `bare(position)` the place before any wall is asked.
function HeroHold.anchors(world, player, stage, anchors, bare)
    local at, nudged = player.position, player.nudged or { x = 0, z = 0 }
    local same = kept and kept.world == world and kept.stage == stage and kept.player == player
    local moved_x = same and math.abs(at.x - kept.at_x - nudged.x + kept.nudged_x) or 0
    local moved_z = same and math.abs(at.z - kept.at_z - nudged.z + kept.nudged_z) or 0
    local way = moved_x > moved_z and "along" or moved_z > 0 and "across" or same and kept.way or "across"
    local anchor, ground = anchors(at, way)
    if not anchor then
        kept = nil
        return nil
    end
    local own = bare(at)
    local wanted = own and { x = ground.x - own.x, z = ground.z - own.z } or { x = 0, z = 0 }
    local walked, x, z = 0, wanted.x, wanted.z
    if same then
        local by_x, by_z = nudged.x - kept.nudged_x, nudged.z - kept.nudged_z
        walked = moved_x + moved_z
        if walked <= LEAP then x, z = kept.x - by_x, kept.z - by_z else same = false end
    end
    local held = false
    if same and own and world.ground_at and plain(anchor, ground) and (player.jump_height or 0) == 0 then
        local function stands(there)
            there.y = world:ground_at(there)
            local base = there.y and math.abs(there.y - at.y) < LEVEL and bare(there)
            local seen, foot = nil, nil
            if base then seen, foot = anchors(there, way) end
            if seen and plain(seen, foot) then return foot.x - base.x, foot.z - base.z end
        end
        local push_x, push_z = stands({ x = at.x + x, z = at.z + z })
        -- In depth a wall says how far off he stands, not how far on: what it asks at his own row counts, and what he has stays while nothing is there.
        local _, own_z = stands({ x = at.x + x, z = at.z })
        if push_x and own_z then
            -- Between two walls the air a sprite has beside each would throw him to and fro.
            if push_x * x < 0 and math.abs(push_x) <= AIR then push_x = 0 end
            local most, to = walked * PUSHED, z
            if own_z * z < 0 then to = own_z elseif math.abs(own_z) > math.abs(z) then to = own_z elseif push_z * z < 0 then to = z + push_z end
            x = math.max(-MOST, math.min(MOST, toward(x, x + push_x, most)))
            z = toward(z, to, most)
            held = true
        end
    end
    if same and not held then x, z = toward(x, wanted.x, walked * BACK), toward(z, wanted.z, walked * BACK) end
    kept = { world = world, stage = stage, player = player, way = way, at_x = at.x, at_z = at.z, nudged_x = nudged.x, nudged_z = nudged.z, x = x, z = z }
    if not own then return anchor, ground end
    local by_x, by_z = x - wanted.x, z - wanted.z
    if by_x == 0 and by_z == 0 and not ground.place then return anchor, ground end
    local function moved(place)
        local copy = {}
        for key, value in pairs(place) do copy[key] = value end
        copy.x, copy.z, copy.place = place.x + by_x, place.z + by_z, nil
        return copy
    end
    local foot = moved(ground)
    return anchor == ground and foot or moved(anchor), foot
end

return HeroHold
