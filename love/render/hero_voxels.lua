-- The hero of voxels (love/assets/hero_voxels.lua) as the figures' owners take him: a pose for each way he looks, whose `faces` are what the camera sees of
-- him, and whose `cells` are the same as pixels, for what asks a sprite for those. The camera looks steeply down, and FFA's figures stand upright in its
-- picture; he leans back against it, so that one sees his face and some of the top of his head.
local Projection = require("love.render.projection")
local MODELS = { hero = require("love.assets.hero_voxels"), wrestler = require("love.assets.hero_wrestler") }

local HeroVoxels = {}

local WIDTH = MODELS.hero.width
-- How steeply he is seen, and a voxel's size in FFA's pixels.
local SEEN = math.rad(27)
local RISE, FALL = math.cos(SEEN), math.sin(SEEN)
local SIZE = 0.44
HeroVoxels.SIZE = SIZE
-- How much of his depth he has among what stands round him, all of it before his feet's upright, or the ground would cover him.
local DEPTH = 0.3

-- Each letter's colour from before and from above, and the shade it has in FFA's four. The outline is the last.
local LETTERS = { { "h", 0x3e242a, 0x54323a, 3 }, { "k", 0x28161c, 0x35202a, 3 }, { "s", 0xfacd96, 0xffe0ae, 1 }, { "b", 0xc45a28, 0xe07032, 2 },
    { "r", 0x8c3a1e, 0xa84a26, 2 }, { "e", 0x221016, 0x221016, 3 }, { "c", 0xfae2b4, 0xfff0c8, 1 },
    { "a", 0xf0a078, 0xf8b48c, 2 } }
HeroVoxels.INKS = {}
local BEFORE = {}
for index, letter in ipairs(LETTERS) do
    BEFORE[letter[1]] = 2 * index - 1
    HeroVoxels.INKS[2 * index - 1] = { letter[1], letter[2], letter[4] }
    HeroVoxels.INKS[2 * index] = { letter[1] .. " above", letter[3], letter[4] }
end
HeroVoxels.INKS[#HeroVoxels.INKS + 1] = { "outline", 0x1c0e14, 3 }
local OUTLINE = #HeroVoxels.INKS

-- Where a voxel of his is in the picture of each way he looks: its column, and how far back.
local WAYS = {
    south = function(x, z) return x, z end,
    north = function(x, z) return WIDTH + 1 - x, WIDTH + 1 - z end,
    west = function(x, z) return z, WIDTH + 1 - x end,
    east = function(x, z) return WIDTH + 1 - z, x end,
}
-- For the ways between, how far he turns from the front.
local BETWEEN = { southwest = math.rad(45), northwest = math.rad(135), northeast = math.rad(-135), southeast = math.rad(-45) }

-- The ink of the nearest voxel with one: turned, what was inside can come to the light.
local function skin_near(plane, x, z)
    for reach = 1, 3 do
        for dz = -reach, reach do
            for dx = -reach, reach do
                local ink = x + dx >= 1 and x + dx <= WIDTH and plane[(z + dz - 1) * WIDTH + x + dx]
                if ink and ink > 0 then return ink end
            end
        end
    end
    return -1
end

-- A layer turned by an angle: each voxel of the picture asks the one it comes from, so that no gap is left.
local function turned_plane(plane, angle)
    local cos, sin, middle, over = math.cos(angle), math.sin(angle), (WIDTH + 1) / 2, {}
    for back = 1, WIDTH do
        for column = 1, WIDTH do
            local u, v = column - middle, back - middle
            local x, z = math.floor(u * cos - v * sin + middle + 0.5), math.floor(u * sin + v * cos + middle + 0.5)
            if x >= 1 and x <= WIDTH and z >= 1 and z <= WIDTH then
                local ink = plane[(z - 1) * WIDTH + x]
                over[(back - 1) * WIDTH + column] = ink == -1 and skin_near(plane, x, z) or ink
            end
        end
    end
    return over
end

-- The voxels of a pose turned to a way: ink numbers by layer, depth and column, with -1 for the inside.
local function turned(model, name, way)
    local angle = BETWEEN[way]
    local place, grid = assert(WAYS[angle and "south" or way], "no way " .. tostring(way)), {}
    for layer, text in ipairs(assert(MODELS[model].poses[name], "the hero of voxels has no pose " .. name)) do
        local plane, z = {}, 0
        for row in (text .. "/"):gmatch("(.-)/") do
            z = z + 1
            local x = 0
            for count, letter in row:gmatch("(%d*)([^%d])") do
                count = count == "" and 1 or tonumber(count)
                if letter ~= "." then
                    for at = x + 1, x + count do
                        local column, back = place(at, z)
                        plane[(back - 1) * WIDTH + column] = BEFORE[letter] or -1
                    end
                end
                x = x + count
            end
        end
        grid[layer] = angle and turned_plane(plane, angle) or plane
    end
    return grid
end

-- What is seen of them: { column, columns, layer, back, whether from above, ink }, a run of like ones as one.
local function seen(grid)
    local faces = {}
    for layer, plane in ipairs(grid) do
        for back = 1, WIDTH do
            for _, above in ipairs({ false, true }) do
                local run
                for column = 1, WIDTH do
                    local at = (back - 1) * WIDTH + column
                    local ink, covered = plane[at], nil
                    if ink then
                        if above then covered = grid[layer + 1] and grid[layer + 1][at] else covered = back > 1 and plane[at - WIDTH] end
                    end
                    local number = ink and ink > 0 and not covered and (above and ink + 1 or ink) or nil
                    if number and run and run[6] == number then
                        run[2] = run[2] + 1
                    else
                        run = number and { column, 1, layer, back, above, number } or nil
                        faces[#faces + 1] = run
                    end
                end
            end
        end
    end
    return faces
end

-- The lower and upper edge of a face in the picture and how far off each is, all in voxels. He stands on the line his lowest edge comes to.
local function edges(face)
    local low, back = face[3] - 1, face[4] - 1
    if face[5] then
        return (low + 1) * RISE + back * FALL, (low + 1) * RISE + (back + 1) * FALL, back * RISE - (low + 1) * FALL, (back + 1) * RISE - (low + 1) * FALL
    end
    return low * RISE + back * FALL, (low + 1) * RISE + back * FALL, back * RISE - low * FALL, back * RISE - (low + 1) * FALL
end

local function pictured(faces)
    local ground, farthest = math.huge, -math.huge
    for _, face in ipairs(faces) do
        local low, _, near, far = edges(face)
        ground, farthest = math.min(ground, low), math.max(farthest, near, far)
    end
    local cells, nearest, quads = {}, {}, {}
    for _, face in ipairs(faces) do
        local low, high, near, far = edges(face)
        low, high = low - ground, high - ground
        local column = face[1] - 1 - WIDTH / 2
        quads[#quads + 1] = { column, column + face[2], low, high, near - farthest, far - farthest, face[6] }
        for row = math.ceil(low - 0.5), math.ceil(high - 0.5) - 1 do
            for at = face[1], face[1] + face[2] - 1 do
                local key = row * 256 + at
                if not nearest[key] or near < nearest[key] then nearest[key], cells[key] = near, face[6] end
            end
        end
    end
    -- The line round him, half under him, so that no gap is left between.
    local line = {}
    for key in pairs(cells) do
        for _, step in ipairs({ 1, -1, 256, -256 }) do
            if not cells[key + step] then line[key + step], line[key] = true, true end
        end
    end
    for key in pairs(line) do
        local row, at = math.floor(key / 256), key % 256
        if row >= 0 then quads[#quads + 1] = { at - 1 - WIDTH / 2, at - WIDTH / 2, row, row + 1, 0, 0, OUTLINE } end
        if not cells[key] and row >= 0 then cells[key] = OUTLINE end
    end
    local pixels = {}
    for key, ink in pairs(cells) do
        pixels[#pixels + 1] = { 8 + (key % 256 - 1 - WIDTH / 2) * SIZE, 16 - (math.floor(key / 256) + 1) * SIZE, ink }
    end
    return quads, pixels
end

local poses = {}
-- The pose `name` of a model seen from the way he looks. He lies the same way whichever that is.
function HeroVoxels.pose(model, name, way)
    way = name == "down" and "south" or way
    local key = model .. " " .. name .. " " .. way
    if not poses[key] then
        local pose = { own = HeroVoxels.INKS, attr = 0 }
        -- Made when it is first drawn.
        poses[key] = setmetatable(pose, { __index = function(_, field)
            if field ~= "faces" and field ~= "cells" then return nil end
            local faces, cells = pictured(seen(turned(model, name, way)))
            rawset(pose, "faces", faces)
            rawset(pose, "cells", cells)
            return rawget(pose, field)
        end })
    end
    return poses[key]
end

-- The corners of a face in a figure's own space (love/render/sprite_geometry.lua).
function HeroVoxels.corners(face)
    local function corner(column, height, far)
        local back = far * SIZE / 16 * DEPTH
        return { column * SIZE / 16 + Projection.FORWARD[1] * back, height * SIZE / 16 * Projection.UPRIGHT + Projection.FORWARD[2] * back,
            Projection.FORWARD[3] * back }
    end
    return corner(face[1], face[4], face[6]), corner(face[2], face[4], face[6]), corner(face[2], face[3], face[5]), corner(face[1], face[3], face[5])
end

return HeroVoxels
