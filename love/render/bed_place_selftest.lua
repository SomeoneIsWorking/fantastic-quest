-- Whoever is in a bed has the head on its pillow and shows nothing below the cover, and gets there without a jump.
local BedPlace = require("love.render.bed_place")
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
        assert(lying.bed.x == 3 and lying.bed.y == 1 and lying.bed.z == 5, "the cover rises in another bed")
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
    -- The cover lies the higher over someone the farther in they are, and not beyond the bed.
    local low
    for _, much in ipairs({ 0.5, 1 }) do
        local top = 0
        local builder = { metatiles = setmetatable({}, { __index = function() return { 0, 1, 2, 3 } end }), light = function() return { 1, 1, 1 } end,
            vertex = function(_, _, x, y, z)
                assert(x > 3.1 and x < 3.9 and z > 5.1 and z < 6.9, string.format("the cover reaches %.2f, %.2f", x, z))
                top = math.max(top, y)
            end }
        StageFurniture.lying(builder, { x = 3, y = 1, z = 5 }, much, {})
        assert(top > (low or 1.5), "nobody is seen under the cover")
        low = top
    end
    assert(not BedPlace.rests({ jump_height = 4 }) and not BedPlace.rests({ attack_pose = "swing" }) and BedPlace.rests({}), "nobody lies down in a leap or a blow")
    return true
end

return Selftest
