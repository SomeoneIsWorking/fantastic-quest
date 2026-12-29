-- The hero's looks: FFA's own, that at twice the fineness with a finer eye in his side views, Pip (love/assets/hero_pip.lua), the costumes
-- (love/render/hero_costumes.lua) and those of voxels (love/render/hero_voxels.lua). A look is a pose set as love/assets/player.lua decodes it, so steps, weapons
-- and hits know nothing of it; it also has `turns`, how he looks between two of his four ways, standing or spinning. What is not him, a Moogle or a chocobo, is
-- the same in all.
local Costumes = require("love.assets.hero_costumes")
local HeroCostumes = require("love.render.hero_costumes")
local HeroTurns = require("love.assets.hero_turns")
local HeroPip = require("love.assets.hero_pip")
local HeroVoxels = require("love.render.hero_voxels")
local SpriteGeometry = require("love.render.sprite_geometry")

local HeroLooks = {}

local WIDTH, HEIGHT = 16, 16
local EAST, WEST, NORTH, SOUTH = 1, 2, 3, 4
local LIGHT, DARK = 1, 3
-- The poses that are steps, by where the pose set has them; the others are `special`.
local STEPS = { stand = 0, walk = 4 }
-- FFA's pictures that serve two poses.
local SAME = { swing_70 = { west = { "walk", "west" } }, swing_90 = { west = { "swing_50", "west" }, north = { "swing_50", "north" }, south = { "swing_50", "south" } },
    hurt = { north = { "hurt", "west" }, south = { "hurt", "west" } }, down = { north = { "down", "west" }, south = { "down", "west" } } }

-- What Reimagined changes in the side view facing west, where a pixel of FFA's is four: { x, y, its quarters } from the front of the forehead, in rows, each
-- a shade, or false where it stays. The brow is half a pixel thin and ends short of the profile, and the eye hangs from it as in the front view.
local ALL, UPPER = { LIGHT, LIGHT, LIGHT, LIGHT }, { LIGHT, LIGHT, false, false }
local FRONT, BACK = { 0, 3, { LIGHT, DARK, LIGHT, LIGHT } }, { 2, 3, { DARK, LIGHT, LIGHT, LIGHT } }
local EYE = { FRONT, BACK }
-- Where something stands right below the eye, half a pixel of skin parts them.
local function above(last)
    local marks = { FRONT, BACK }
    for x = 0, last do marks[#marks + 1] = { x, 4, UPPER } end
    return marks
end
-- Where the forehead is in each pose that shows it, and what changes there.
local FACES = {
    stand = { 5, 3, EYE }, walk = { 5, 4, EYE }, swing_50 = { 3, 4, above(3) }, swing_60 = { 2, 3, EYE }, minecart = { 5, 3, above(4) },
    swing_40 = { 5, 4, { FRONT, BACK, { 1, 2, ALL }, { 2, 4, ALL } } },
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

-- The quarters of a picture's split pixels, turned over.
local function turned_fine(fine)
    local over = {}
    for index, quarters in pairs(fine) do
        over[index + WIDTH - 1 - 2 * (index % WIDTH)] = { quarters[2], quarters[1], quarters[4], quarters[3] }
    end
    return over
end

-- `own` are the inks of a picture that has its own.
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

local PIP, FFA = {}, { ["+"] = 1, o = 2, ["#"] = 3 }
for number, ink in ipairs(HeroPip.INKS) do PIP[ink[1]] = number end

local function drawn(text, numbers)
    local grid, y = empty(), 0
    for line in text:gmatch("[^\n]+") do
        assert(#line == WIDTH, "a row of the hero has " .. #line .. " pixels")
        for x = 0, WIDTH - 1 do
            local letter = line:sub(x + 1, x + 1)
            grid[y * WIDTH + x] = letter == "." and 0 or assert(numbers[letter], "no ink " .. letter)
        end
        y = y + 1
    end
    assert(y == HEIGHT, "a picture of the hero has " .. y .. " rows")
    return grid
end

local function picture(name, way)
    local other = SAME[name] and SAME[name][way]
    if other then return picture(other[1], other[2]) end
    return drawn(assert(HeroPip.POSES[name] and HeroPip.POSES[name][way], "Pip has no picture for " .. name .. " " .. way), PIP)
end

-- The other step of a hero drawn between two ways: his feet change over.
local FEET = 3
local function stepped(grid)
    local made, first, last = {}, WIDTH, 0
    for index = 0, WIDTH * HEIGHT - 1 do
        made[index] = grid[index]
        if index >= (HEIGHT - FEET) * WIDTH and grid[index] ~= 0 then first, last = math.min(first, index % WIDTH), math.max(last, index % WIDTH) end
    end
    local same = true
    for y = HEIGHT - FEET, HEIGHT - 1 do
        for x = first, last do
            made[y * WIDTH + x] = grid[y * WIDTH + first + last - x]
            same = same and made[y * WIDTH + x] == grid[y * WIDTH + x]
        end
    end
    -- Two feet alike: one is lifted.
    if same then
        for x = first, math.floor((first + last) / 2) do
            made[(HEIGHT - 2) * WIDTH + x], made[(HEIGHT - 1) * WIDTH + x] = grid[(HEIGHT - 1) * WIDTH + x], 0
        end
    end
    return made
end

-- The four ways between, out of what `western(kind, way)` answers for the two western ones: a grid and its inks.
local function turns(western)
    local all = {}
    for _, kind in ipairs({ "stand", "walk", "spin" }) do
        all[kind] = {}
        for way, over in pairs({ southwest = "southeast", northwest = "northeast" }) do
            local grid, inks = western(kind == "walk" and "stand" or kind, way)
            if kind == "walk" then grid = stepped(grid) end
            all[kind][way], all[kind][over] = pose_of(grid, inks), pose_of(turned(grid), inks)
        end
    end
    return all
end

local function ffa_turns() return turns(function(kind, way) return drawn(HeroTurns[kind][way], FFA) end) end

local function pip(set)
    local look = copied(set)
    local function draw(name)
        local poses, first = shelf(look, name)
        for way, place in pairs({ west = WEST, north = NORTH, south = SOUTH }) do poses[first + place] = pose_of(picture(name, way), HeroPip.INKS) end
        poses[first + EAST] = pose_of(turned(picture(name, "west")), HeroPip.INKS)
    end
    for name in pairs(STEPS) do draw(name) end
    for name in pairs(set.special) do draw(name) end
    look.turns = turns(function(_, way) return drawn(HeroTurns.pip[way], PIP), HeroPip.INKS end)
    return look
end

local function dressed(costume)
    return function(set)
        local look = copied(set)
        local function dress(name)
            local poses, first = shelf(look, name)
            for way, place in pairs({ west = WEST, north = NORTH, south = SOUTH }) do
                local grid = HeroCostumes.dress(costume, name, way, grid_of(poses[first + place]))
                poses[first + place] = pose_of(grid, costume.inks)
                if place == WEST then poses[first + EAST] = pose_of(turned(grid), costume.inks) end
            end
        end
        for name in pairs(STEPS) do dress(name) end
        for name in pairs(set.special) do dress(name) end
        look.turns = turns(function(kind, way)
            return HeroCostumes.dress(costume, kind, way, drawn(HeroTurns[kind][way], FFA)), costume.inks
        end)
        return look
    end
end

local function voxel(set)
    local look = copied(set)
    local function put(name)
        local poses, first = shelf(look, name)
        for way, place in pairs({ east = EAST, west = WEST, north = NORTH, south = SOUTH }) do poses[first + place] = HeroVoxels.pose(name, way) end
    end
    for name in pairs(STEPS) do put(name) end
    for name in pairs(set.special) do put(name) end
    look.turns = {}
    for kind, name in pairs({ stand = "stand", walk = "walk", spin = "swing_50" }) do
        look.turns[kind] = {}
        for _, way in ipairs({ "southwest", "southeast", "northwest", "northeast" }) do look.turns[kind][way] = HeroVoxels.pose(name, way) end
    end
    return look
end

local function reimagined(set)
    local look = copied(set)
    for name, face in pairs(FACES) do
        local poses, first = shelf(look, name)
        local grid = grid_of(poses[first + WEST])
        local fine = {}
        for _, mark in ipairs(face[3]) do
            local index, quarters = (face[2] + mark[2]) * WIDTH + face[1] + mark[1], {}
            for quarter = 1, 4 do quarters[quarter] = mark[3][quarter] or grid[index] end
            fine[index] = quarters
            -- A gap of FFA's drawing that is filled.
            if grid[index] == 0 then grid[index] = LIGHT end
        end
        local west, east = pose_of(grid), pose_of(turned(grid))
        west.fine, east.fine = fine, turned_fine(fine)
        poses[first + WEST], poses[first + EAST] = west, east
    end
    for name, ways in pairs(SAME) do
        if FACES[ways.west and ways.west[1]] then
            local poses, first = shelf(look, ways.west[1])
            look.special[name].poses[WEST], look.special[name].poses[EAST] = poses[first + WEST], poses[first + EAST]
        end
    end
    look.turns = ffa_turns()
    return look
end

local function vanilla(set)
    local look = copied(set)
    look.turns = ffa_turns()
    return look
end

local MAKERS = { voxel = voxel, vanilla = vanilla, reimagined = reimagined, pip = pip, knight = dressed(Costumes.knight), ninja = dressed(Costumes.ninja),
    chocobo = dressed(Costumes.chocobo) }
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
    local by_own = inked[colors] or {}
    inked[colors] = by_own
    local kinds = by_own[pose.own] or {}
    by_own[pose.own] = kinds
    if not kinds[inks] then
        local own = { colors[1] }
        for number, ink in ipairs(pose.own) do
            local value = ink[2]
            own[number + 1] = not inks and colors[ink[3] + 1]
                or { math.floor(value / 0x10000) / 255, math.floor(value / 0x100) % 0x100 / 255, value % 0x100 / 255, 1 }
        end
        kinds[inks] = own
    end
    return kinds[inks]
end

return HeroLooks
