-- The hero's looks: vanilla is FFA's own, Reimagined differs from it only round the eye of the side faces, at half a pixel, and the others have
-- every pose of their own, in each colouring.
local HeroLooks = require("love.render.hero_looks")
local Settings = require("love.app.settings")
local HeroPortrait = require("love.render.hero_portrait")
local SpriteGeometry = require("love.render.sprite_geometry")
local StatusPalette = require("love.render.status_palette")

local Selftest = {}

local SPECIAL = { "hurt", "down", "minecart", "swing_40", "swing_50", "swing_60", "swing_70", "swing_90" }
-- The most of a face that may differ, in FFA's pixels.
local FACE = 5

-- A pose whose pixels are all the shade the test does not write, so that every change shows.
local function blank()
    local pose = { tiles = { {}, {} }, attr = 0 }
    for _, column in ipairs(pose.tiles) do for index = 1, 128 do column[index] = 4 end end
    return pose
end

local function set_of()
    local set = { poses = {}, special = {}, forms = {}, palette = {} }
    for index = 1, 16 do set.poses[index] = blank() end
    for _, name in ipairs(SPECIAL) do
        set.special[name] = { poses = { blank(), blank(), blank(), blank() } }
    end
    return set
end

-- `mended` are the pixels that every look has filled, which do not count.
local function changed(pose, mended)
    local count, least, most = 0, 16, 0
    SpriteGeometry.each_pixel(pose, function(x, y, number, size)
        if number ~= 4 and not (mended and mended[x .. " " .. y]) then count, least, most = count + size * size, math.min(least, x), math.max(most, x) end
    end)
    return count, least, most
end

function Selftest.run()
    local set = set_of()
    assert(HeroLooks.poses(set, "vanilla").poses[4] == set.poses[4], "vanilla is the ROM's own")
    local mine = HeroLooks.poses(set, "reimagined")
    assert(HeroLooks.poses(set, "reimagined") == mine, "a look is made once")
    assert(mine.forms == set.forms, "a chocobo is no hero")
    local function each(look, visit)
        for index = 1, 8 do visit("step " .. index, look.poses[index], (index - 1) % 4) end
        for _, name in ipairs(SPECIAL) do for way = 0, 3 do visit(name, look.special[name].poses[way + 1], way) end end
    end
    local holes, filled = {}, 0
    each(HeroLooks.poses(set, "vanilla"), function(name, pose, way)
        local mended, count = {}, 0
        SpriteGeometry.each_pixel(pose, function(x, y, number) if number ~= 4 then mended[x .. " " .. y], count = true, count + 1 end end)
        assert(count <= 2, name .. ": vanilla is FFA's own but for its holes")
        holes[name .. way], filled = mended, filled + count
    end)
    assert(filled == 12, "the holes in his head are filled in each of their pictures")
    each(mine, function(name, pose, way)
        local count, least, most = changed(pose, holes[name .. way])
        if way > 1 then assert(count == 0, name .. ": front and back stay") return end
        assert(count <= FACE and (count == 0 or most - least < 5), name .. " changes in the face alone")
    end)
    assert(changed(mine.poses[1]) > 0 and changed(mine.poses[6]) > 0, "the side views change")
    for index = 9, 16 do assert(mine.poses[index] == set.poses[index], "a Moogle has no look") end
    local west, sums = mine.poses[2], {}
    for place, pose in ipairs({ mine.poses[1], west }) do
        sums[place] = {}
        SpriteGeometry.each_pixel(pose, function(x, y, number, size) if number ~= 4 then sums[place][x .. " " .. y .. " " .. size] = true end end)
    end
    for key in pairs(sums[2]) do
        local x, y, size = key:match("(%S+) (%S+) (%S+)")
        assert(sums[1][16 - x - size .. " " .. y .. " " .. size], "east is west turned over at " .. key)
    end
    each(set, function(name, pose) assert(changed(pose) == 0, name .. ": the ROM's own pose is not touched") end)

    local later = HeroLooks.poses(set, "pip")
    each(later, function(name, pose) assert(pose.own, name .. " is drawn for Pip") end)
    local ramp = { { 1, 1, 1 }, { 0.7, 0.7, 0.7 }, { 0.4, 0.4, 0.4 }, { 0, 0, 0 } }
    local base = StatusPalette.base_colors(ramp)
    assert(HeroLooks.colors(set.poses[1], base, true) == base, "FFA's poses keep their colours")
    local function kinds(colors)
        local met, count = {}, 0
        SpriteGeometry.each_pixel(later.poses[4], function(_, _, number)
            local ink = colors[number + 1]
            local key = table.concat({ ink[1], ink[2], ink[3] }, " ")
            if not met[key] then met[key], count = true, count + 1 end
        end)
        return count
    end
    assert(kinds(HeroLooks.colors(later.poses[4], base, true)) > 3, "Pip has more colours")
    assert(kinds(HeroLooks.colors(later.poses[4], base, false)) == 3, "and FFA's three in the Game Boy's shades")
    assert(kinds(HeroLooks.colors(later.poses[4], StatusPalette.colors(ramp, { 3, 3, 3, 2 }), false)) == 2, "in the dark he is dark")
    each(HeroLooks.poses(set, "voxel"), function(name, pose)
        local colors, count, high = HeroLooks.colors(pose, base, true), 0, 0
        SpriteGeometry.each_pixel(pose, function(x, y, number)
            count, high = count + 1, math.max(high, 16 - y)
            assert(colors[number + 1] and x > -4 and x < 20 and y <= 17, name .. " reaches out of its place")
        end)
        assert(count > 300 and high > 7 and high < 24, name .. " has no body of voxels")
        local vertices = SpriteGeometry.build(pose, colors)
        assert(#vertices > 0 and #vertices % 6 == 0 and #SpriteGeometry.outline(pose) > 0, name .. " cannot be drawn")
        for _, vertex in ipairs(vertices) do assert(vertex[2] >= -1e-6, name .. " reaches under the ground") end
    end)
    for _, kind in ipairs({ "stand", "spin" }) do
        for _, way in ipairs({ "southwest", "southeast", "northwest", "northeast" }) do
            assert(#SpriteGeometry.outline(HeroLooks.poses(set, "voxel").turns[kind][way]) > 0, "no voxels to the " .. way)
        end
    end
    for _, look in ipairs(Settings.CHOICES.hero) do assert(look == "voxel" or look == "blocky" or not HeroLooks.poses(set, look).turns, look .. " turns flat") end
    for _, costume in ipairs({ "knight", "ninja", "chocobo" }) do
        each(HeroLooks.poses(set, costume), function(name, pose) assert(pose.own, name .. " is not dressed as " .. costume) end)
    end
    assert(HeroLooks.poses(set, "voxel").poses[9] == set.poses[9], "a Moogle has no voxels")
    assert(HeroPortrait.place(888, 1280, 3) == 912 and HeroPortrait.place(888, 960, 3) == nil, "he stands beside the menu only where there is room")
    return true
end

return Selftest
