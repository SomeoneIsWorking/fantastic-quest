-- Whoever is in a bed has the head on its pillow and shows nothing below the cover, and gets there without a jump.
local BedPlace = require("love.render.bed_place")
local CameraLean = require("love.app.camera_lean")
local Projection = require("love.render.projection")
local StageFurniture = require("love.render.stage_furniture")

local Selftest = {}

local DROP = Projection.FORWARD[2] / Projection.FORWARD[3]

-- How far down the picture a point is, in cells of the floor.
local function down(point) return point.z - point.y / DROP end

function Selftest.run()
    -- A bed whose head is at (3, 5), on a floor one high, and one standing on that floor or on the bed's blanket.
    local stage = { things = { { kind = "bed", x = 3, z = 5, y = 1 }, { kind = "bedfoot", x = 3, z = 6, y = 1 } } }
    local function at(x, z) return BedPlace.lie(stage, nil, { x = x, z = z }, { x = x, y = 1, z = z }) end
    for _, place in ipairs({ { 3.5, 7 }, { 2.9, 6.5 }, { 4, 6.5 }, { 3.5, 5.9 } }) do
        assert((at(place[1], place[2]).abed or 0) == 0, string.format("%.1f, %.1f is beside the bed", place[1], place[2]))
    end
    local function walk(x0, z0, x1, z1)
        local last
        for step = 0, 32 do
            local x, z = x0 + (x1 - x0) * step / 32, z0 + (z1 - z0) * step / 32
            local anchor = at(x, z)
            if last then
                assert(math.abs(anchor.x - last.x) < 0.25 and math.abs(down(anchor) - down(last)) < 0.25, string.format("a jump at %.2f, %.2f", x, z))
            end
            last = anchor
        end
        return last
    end
    local bed = StageFurniture.BED
    for _, lying in ipairs({ walk(3.5, 7.5, 3.5, 6), walk(2.5, 6.5, 3.5, 6.5), walk(4.5, 6.4, 3.5, 6.4) }) do
        assert(lying.abed == 1, "all the way in")
        local columns = { {}, {} }
        for _, pixels in ipairs(columns) do for pixel = 1, 128 do pixels[pixel] = 1 end end
        local pose = BedPlace.under({ tiles = columns, attr = 0 }, lying)
        local shown = 0
        for column = 0, 15 do shown = math.max(shown, pose.bottoms[column]) end
        local neck = down({ z = lying.z, y = lying.y + (16 - shown) / 16 * Projection.UPRIGHT })
        local fold = down({ z = 5 + bed.cover, y = 1 + bed.high })
        assert(neck >= fold - 1e-6 and neck < fold + 0.1, "the cover begins under the chin")
        assert(BedPlace.sleeper({ facing = "north", walking = true, turning = "northwest" }, lying).facing == "south", "a sleeper lies on his back")
    end
    -- However the camera leans, the head stays on the pillow: neither slides over the other by more than a pixel of FFA's.
    local sleeper, focus = at(3.5, 6.4), { x = 3.5, y = 1, z = 6 }
    local function apart(yaw, pitch)
        local seen = Projection.new(focus, 1600, 1000, 100, nil, { yaw = yaw, pitch = pitch })
        local figure = setmetatable({ width = seen.width, height = seen.height, matrix = seen:reclined(sleeper, BedPlace.LEANS).matrix }, Projection)
        local x, y = figure:screen({ x = sleeper.x, y = sleeper.y + 12.5 / 16 * Projection.UPRIGHT, z = sleeper.z })
        local pillow_x, pillow_y = seen:screen({ x = 3.5, y = 1.65, z = 5.4 })
        return (x - pillow_x) / seen.scale, (y - pillow_y) / seen.scale
    end
    local rest_x, rest_y = apart(0, 0)
    for _, yaw in ipairs({ -CameraLean.YAW, 0, CameraLean.YAW }) do
        for _, pitch in ipairs({ -CameraLean.PITCH, 0, CameraLean.PITCH }) do
            local x, y = apart(yaw, pitch)
            assert(math.abs(x - rest_x) < 1 / 16 and math.abs(y - rest_y) < 1 / 16, "the head slides off the pillow as the camera leans")
        end
    end
    assert(not BedPlace.rests({ jump_height = 4 }) and not BedPlace.rests({ attack_pose = "swing" }) and BedPlace.rests({}), "nobody lies down in a leap or a blow")
    return true
end

return Selftest
