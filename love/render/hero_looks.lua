-- The hero's three looks: FFA's own, that with the eye of his side views cleared, and the one of 2006 (love/assets/hero_2006.lua). A look is a pose set as
-- love/assets/player.lua decodes it, so steps, weapons and hits know nothing of it. What is not him, a Moogle or a chocobo, is the same in all.
local Hero2006 = require("love.assets.hero_2006")
local SpriteGeometry = require("love.render.sprite_geometry")

local HeroLooks = {}

local WIDTH, HEIGHT = 16, 16
local EAST, WEST, NORTH, SOUTH = 1, 2, 3, 4
local LIGHT, MIDDLE, DARK = 1, 2, 3
-- The poses that are steps, by where the pose set has them; the others are `special`.
local STEPS = { stand = 0, walk = 4 }
-- FFA's pictures that serve two poses.
local SAME = { swing_70 = { west = { "walk", "west" } }, swing_90 = { west = { "swing_50", "west" }, north = { "swing_50", "north" }, south = { "swing_50", "south" } },
    hurt = { north = { "hurt", "west" }, south = { "hurt", "west" } }, down = { north = { "down", "west" }, south = { "down", "west" } } }

-- What the side view facing west changes, as { x, y, shade } from the front of the forehead: the brow ends short of the profile and skin
-- stays open before the eye.
local EYE = { { 2, 2, LIGHT }, { 0, 3, LIGHT }, { 2, 3, DARK }, { 3, 3, LIGHT } }
-- Where the forehead is in each pose that shows it, and what the pose needs besides.
local FACES = {
    stand = { 5, 3 }, walk = { 5, 4 }, swing_50 = { 3, 4, { { 2, 4, LIGHT }, { 3, 4, LIGHT } } }, swing_60 = { 2, 3 }, minecart = { 5, 3 },
    -- His hand is before the cheek.
    swing_40 = { 5, 4, { { 1, 2, LIGHT }, { 3, 3, MIDDLE } } },
}

local function empty()
    local grid = {}
    for index = 0, WIDTH * HEIGHT - 1 do grid[index] = 0 end
    return grid
end

local function grid_of(pose)
    local grid = empty()
    SpriteGeometry.each_pixel(pose, function(x, y, number) grid[y * WIDTH + x] = number end)
    return grid
end

local function turned(grid)
    local over = empty()
    for y = 0, HEIGHT - 1 do for x = 0, WIDTH - 1 do over[y * WIDTH + x] = grid[y * WIDTH + WIDTH - 1 - x] end end
    return over
end

-- `own` marks a picture in inks of its own.
local function pose_of(grid, own)
    local tiles = { {}, {} }
    for y = 0, HEIGHT - 1 do
        for x = 0, WIDTH - 1 do tiles[x < 8 and 1 or 2][y * 8 + x % 8 + 1] = grid[y * WIDTH + x] end
    end
    return { tiles = tiles, attr = 0, own = own }
end

-- The list of a pose set that holds a pose, and how many stand before its first direction.
local function shelf(set, name)
    if STEPS[name] then return set.poses, STEPS[name] end
    return set.special[name].poses, 0
end

local function copied(set)
    local copy = { poses = {}, forms = set.forms, special = {}, palette = set.palette }
    for index, pose in ipairs(set.poses) do copy.poses[index] = pose end
    for name, special in pairs(set.special) do
        copy.special[name] = { poses = {} }
        for index, pose in ipairs(special.poses) do copy.special[name].poses[index] = pose end
    end
    return copy
end

local function reimagined(set)
    local look = copied(set)
    for name, face in pairs(FACES) do
        local poses, first = shelf(look, name)
        local grid = grid_of(poses[first + WEST])
        for _, marks in ipairs({ EYE, face[3] or {} }) do
            for _, mark in ipairs(marks) do grid[(face[2] + mark[2]) * WIDTH + face[1] + mark[1]] = mark[3] end
        end
        poses[first + WEST], poses[first + EAST] = pose_of(grid), pose_of(turned(grid))
    end
    for name, ways in pairs(SAME) do
        if FACES[ways.west and ways.west[1]] then
            local poses, first = shelf(look, ways.west[1])
            look.special[name].poses[WEST], look.special[name].poses[EAST] = poses[first + WEST], poses[first + EAST]
        end
    end
    return look
end

local NUMBERS = {}
for number, ink in ipairs(Hero2006.INKS) do NUMBERS[ink[1]] = number end

local function drawn(text)
    local grid, y = empty(), 0
    for line in text:gmatch("[^\n]+") do
        assert(#line == WIDTH, "a row of the hero has " .. #line .. " pixels")
        for x = 0, WIDTH - 1 do
            local letter = line:sub(x + 1, x + 1)
            grid[y * WIDTH + x] = letter == "." and 0 or assert(NUMBERS[letter], "no ink " .. letter)
        end
        y = y + 1
    end
    assert(y == HEIGHT, "a picture of the hero has " .. y .. " rows")
    return grid
end

local function picture(name, way)
    local other = SAME[name] and SAME[name][way]
    if other then return picture(other[1], other[2]) end
    return drawn(assert(Hero2006.POSES[name] and Hero2006.POSES[name][way], "the hero of 2006 has no picture for " .. name .. " " .. way))
end

local function of_2006(set)
    local look = copied(set)
    local function draw(name)
        local poses, first = shelf(look, name)
        for way, place in pairs({ west = WEST, north = NORTH, south = SOUTH }) do poses[first + place] = pose_of(picture(name, way), true) end
        poses[first + EAST] = pose_of(turned(picture(name, "west")), true)
    end
    for name in pairs(STEPS) do draw(name) end
    for name in pairs(set.special) do draw(name) end
    return look
end

local MAKERS = { vanilla = function(set) return set end, reimagined = reimagined, ["2006"] = of_2006 }
local looks = setmetatable({}, { __mode = "k" })

-- The pose set of a look, made out of FFA's the first time it is asked for.
function HeroLooks.poses(set, name)
    if not (set and set.special) then return set end
    local made = looks[set] or {}
    looks[set] = made
    made[name] = made[name] or assert(MAKERS[name], "no look of the hero is called " .. tostring(name))(set)
    return made[name]
end

-- The colours of a picture in its own inks. `colors` are what FFA's three would have now: with the full `inks` they do not count, and otherwise, in
-- the Game Boy's shades, in the dark or struck, each ink takes the one of its shade.
local inked = setmetatable({}, { __mode = "k" })
function HeroLooks.colors(pose, colors, inks)
    if not (pose and pose.own) then return colors end
    local kinds = inked[colors] or {}
    inked[colors] = kinds
    if not kinds[inks] then
        local own = { colors[1] }
        for number, ink in ipairs(Hero2006.INKS) do
            local value = ink[2]
            own[number + 1] = not inks and colors[ink[3] + 1]
                or { math.floor(value / 0x10000) / 255, math.floor(value / 0x100) % 0x100 / 255, value % 0x100 / 255, 1 }
        end
        kinds[inks] = own
    end
    return kinds[inks]
end

return HeroLooks
