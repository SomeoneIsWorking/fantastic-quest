-- The hero of voxels (love/assets/hero_voxels.lua) as the figures' owners take him: a pose for each way he looks, whose `faces` are the sides of his
-- cubes the camera can see, solid in the scene, and whose `cells` are the same as pixels, for what asks a sprite for those. The camera looks
-- steeply down and FFA's figures stand upright in its picture, so he is stretched up as they are, and flatter from front to back: on the
-- screen he is a figure of cubes seen from a lower place, face and all.
local Projection = require("love.render.projection")
local Voxels = require("love.assets.hero_voxels")

local HeroVoxels = {}

local WIDTH = Voxels.width
-- How steeply he is seen, and a voxel's size in FFA's pixels.
local SEEN = math.rad(27)
local RISE, FALL = math.cos(SEEN), math.sin(SEEN)
local SIZE = 0.9
-- How far back of the point he stands on his middle is, in voxels, so that his feet, or the cart, come to it in the picture.
local HEELS = { minecart = 6 }
-- A pixel of `cells`.
local PART = 0.5
HeroVoxels.SIZE, HeroVoxels.PART = SIZE, PART
-- What a voxel is in the scene, up and back.
local UP, BACK = SIZE / 16 * RISE * Projection.UPRIGHT, SIZE / 16 * FALL / -Projection.UP[3]

-- Each letter's colour and the shade it has in FFA's four. A cube is lightest above and darkest on the side the light does not reach, and
-- no two beside each other are quite the same.
local LETTERS = { { "h", 0x4a2c30, 3 }, { "k", 0x2c1a20, 3 }, { "s", 0xf6c890, 1 }, { "b", 0xc85c28, 2 }, { "r", 0x8c3c20, 2 }, { "e", 0x1c0e14, 3 }, { "c", 0xfae6b8, 1 } }
local SIDES, KINDS = { before = 1, beside = 0.76, above = 1.12 }, { 0.94, 1, 1.06 }
HeroVoxels.INKS = {}
local INK = {}
local function lit(value, by)
    local made = 0
    for _, place in ipairs({ 0x10000, 0x100, 1 }) do made = made + math.min(255, math.floor(math.floor(value / place) % 0x100 * by + 0.5)) * place end
    return made
end
for _, letter in ipairs(LETTERS) do
    INK[letter[1]] = {}
    for side, light in pairs(SIDES) do
        INK[letter[1]][side] = {}
        for kind, by in ipairs(KINDS) do
            HeroVoxels.INKS[#HeroVoxels.INKS + 1] = { letter[1] .. " " .. side, lit(letter[2], light * by), letter[3] }
            INK[letter[1]][side][kind] = #HeroVoxels.INKS
        end
    end
end

-- How far he is turned for each way, against the clock from the front. Never quite square to the camera, so that his cubes show two sides.
local TURNS = { south = 14, southwest = 45, west = 74, northwest = 128, north = 166, northeast = -128, east = -74, southeast = -45 }
-- The four upright sides of a cube: the voxel before each, and its two lower corners from the left as one looks at it.
local UPRIGHT = { { 0, -1, { 0, 0 }, { 1, 0 } }, { 1, 0, { 1, 0 }, { 1, 1 } }, { 0, 1, { 1, 1 }, { 0, 1 } }, { -1, 0, { 0, 1 }, { 0, 0 } } }

-- The letters of a pose by layer, depth and column.
local function read(head, name)
    local layers = {}
    for layer, text in ipairs(assert(Voxels.heads[head][name], "the hero of voxels has no pose " .. name)) do
        local plane, z = {}, 0
        for row in (text .. "/"):gmatch("(.-)/") do
            local x = 0
            for count, letter in row:gmatch("(%d*)([^%d])") do
                count = count == "" and 1 or tonumber(count)
                if letter ~= "." then for at = x, x + count - 1 do plane[z * WIDTH + at] = letter end end
                x = x + count
            end
            z = z + 1
        end
        layers[layer] = plane
    end
    return layers
end

-- The faces the camera can see: { ink, four corners }, a corner being { column, height, back } in voxels from the point between his feet.
local function seen(layers, degrees, heels, lies)
    -- The eyes are only on the front of their cubes, e, or in profile on the side of others, p; what else those show is skin.
    local profile = math.abs(degrees) > 60
    local function eyed(ink, front)
        if ink == "p" then return profile and not front and "e" or "s" end
        return ink == "e" and not lies and (profile or not front) and "s" or ink
    end
    local cos, sin, faces = math.cos(math.rad(degrees)), math.sin(math.rad(degrees)), {}
    local function corner(x, y, z)
        x, z = x - WIDTH / 2, z - WIDTH / 2
        return { x * cos + z * sin, y, z * cos - x * sin + heels }
    end
    local shown = {}
    for index, side in ipairs(UPRIGHT) do
        -- Where the side looks, across and back.
        local across, back = side[1] * cos + side[2] * sin, side[2] * cos - side[1] * sin
        if back < -0.05 then shown[index] = (across > 0.5 or back > -0.7) and "beside" or "before" end
    end
    for layer, plane in ipairs(layers) do
        for at, letter in pairs(plane) do
            local x, z, y = at % WIDTH, math.floor(at / WIDTH), layer - 1
            local kind = (x * 7 + y * 5 + z * 11 + x * y) % #KINDS + 1
            for index, light in pairs(shown) do
                local side = UPRIGHT[index]
                local beside_x, beside_z = x + side[1], z + side[2]
                if beside_x < 0 or beside_x >= WIDTH or beside_z < 0 or beside_z >= WIDTH or not plane[beside_z * WIDTH + beside_x] then
                    local a, b = side[3], side[4]
                    local shows = eyed(letter, index % 2 == 1)
                    faces[#faces + 1] = { INK[shows][light][kind], corner(x + a[1], y + 1, z + a[2]), corner(x + b[1], y + 1, z + b[2]),
                        corner(x + b[1], y, z + b[2]), corner(x + a[1], y, z + a[2]) }
                end
            end
            if not (layers[layer + 1] and layers[layer + 1][at]) then
                faces[#faces + 1] = { INK[eyed(letter)].above[kind], corner(x, y + 1, z + 1), corner(x + 1, y + 1, z + 1), corner(x + 1, y + 1, z), corner(x, y + 1, z) }
            end
        end
    end
    return faces
end

-- A corner in the picture, in FFA's pixels, and how far off it is.
local function pictured(corner)
    return 8 + corner[1] * SIZE, 16 - (corner[2] * RISE + corner[3] * FALL) * SIZE, corner[3] * RISE - corner[2] * FALL
end

-- What the camera sees of the faces, in pixels: every one asks which face is nearest at its middle.
local function pixels(faces)
    local nearest, inks = {}, {}
    for _, face in ipairs(faces) do
        local points, left, right, top, bottom, off = {}, math.huge, -math.huge, math.huge, -math.huge, 0
        for index = 1, 4 do
            local x, y, far = pictured(face[index + 1])
            points[index], off = { x / PART, y / PART }, off + far / 4
            left, right, top, bottom = math.min(left, x / PART), math.max(right, x / PART), math.min(top, y / PART), math.max(bottom, y / PART)
        end
        for row = math.floor(top), math.floor(bottom) do
            for column = math.floor(left), math.floor(right) do
                local inside, x, y = true, column + 0.5, row + 0.5
                for index, point in ipairs(points) do
                    local other = points[index % 4 + 1]
                    if (other[1] - point[1]) * (y - point[2]) - (other[2] - point[2]) * (x - point[1]) < -1e-9 then inside = false end
                end
                local key = (row + 64) * 256 + column + 64
                if inside and (not nearest[key] or off < nearest[key]) then nearest[key], inks[key] = off, face[1] end
            end
        end
    end
    local cells = {}
    for key, ink in pairs(inks) do cells[#cells + 1] = { (key % 256 - 64) * PART, (math.floor(key / 256) - 64) * PART, ink } end
    return cells
end

local poses = {}
-- The pose `name` seen from the way he looks, with the round head or the one like a box. He lies the same way whichever that is.
function HeroVoxels.pose(name, way, head)
    way = name == "down" and "south" or way
    head = head or "round"
    local key = head .. " " .. name .. " " .. way
    if not poses[key] then
        local degrees = name == "down" and 0 or assert(TURNS[way], "no way " .. tostring(way))
        local pose = { own = HeroVoxels.INKS, attr = 0 }
        -- Made when it is first drawn.
        poses[key] = setmetatable(pose, { __index = function(_, field)
            if field == "faces" then
                rawset(pose, "faces", seen(read(head, name), degrees, HEELS[name] or 2, name == "down"))
            elseif field == "cells" then
                rawset(pose, "cells", pixels(pose.faces))
            end
            return rawget(pose, field)
        end })
    end
    return poses[key]
end

-- A face's middle in FFA's pixels, and its corners in a figure's own space (love/render/sprite_geometry.lua).
function HeroVoxels.middle(face)
    local x, y = 0, 0
    for index = 2, 5 do
        local at_x, at_y = pictured(face[index])
        x, y = x + at_x / 4, y + at_y / 4
    end
    return x, y
end

-- The faces of a pose without his clothes, whose colours his headband has too: what lies in bed over the cover.
local CLOTHES, BAND = { b = true, k = true, r = true, c = true }, 8.5
function HeroVoxels.undressed(pose)
    local faces = {}
    for _, face in ipairs(pose.faces) do
        local _, y = HeroVoxels.middle(face)
        if y < BAND or not CLOTHES[HeroVoxels.INKS[face[1]][1]:sub(1, 1)] then faces[#faces + 1] = face end
    end
    return faces
end

function HeroVoxels.corners(face)
    local corners = {}
    for index = 1, 4 do
        local corner = face[index + 1]
        corners[index] = { corner[1] * SIZE / 16, corner[2] * UP, -corner[3] * BACK }
    end
    return corners[1], corners[2], corners[3], corners[4]
end

return HeroVoxels
