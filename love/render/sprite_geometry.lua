local HeroVoxels = require("love.render.hero_voxels")
local MeshGeometry = require("love.render.mesh_geometry")
local Projection = require("love.render.projection")
local StatusPalette = require("love.render.status_palette")

local SpriteGeometry = {}
local OAM_X_FLIP, OAM_Y_FLIP = 0x20, 0x40
local WIDTH, HEIGHT = 16, 16

local function has_flag(attributes, flag)
    return math.floor((attributes or 0) / flag) % 2 == 1
end

-- A source pixel is 1/16 of a world unit on screen. The billboard stands upright through its feet and is
-- taller by the camera's pitch, so FFA's pixels stay square on screen while the figure is in front of a
-- wall behind its feet from foot to head.
local function world_offset(pixel_x, pixel_y, width, height)
    return { (pixel_x - width * 0.5) / 16, (height - pixel_y) / 16 * Projection.UPRIGHT, 0 }
end

local function append_pixel(vertices, x, y, width, height, color, size)
    size = size or 1
    local top_left = world_offset(x, y, width, height)
    local top_right = world_offset(x + size, y, width, height)
    local bottom_right = world_offset(x + size, y + size, width, height)
    local bottom_left = world_offset(x, y + size, width, height)
    MeshGeometry.quad(vertices, top_left, top_right, bottom_right, bottom_left, color)
end

-- Every inked pixel of a pose, as visit(x, y, colour number, its size). A sprite is its two 8x16 OAM columns, left then right
-- (love/assets/tile_2bpp.lua obj16_pair); a flip turns each column over in its own place, and FFA's rows already name
-- them in flipped order. `pose.tops` are the first rows left to be seen of each column, where something hides the rest, and
-- `pose.bottoms` the first rows that are not. `pose.fine` splits a pixel in four, by y * 16 + x: its quarters' numbers in rows, as seen.
-- A pose of voxels (love/render/hero_voxels.lua) has `cells` instead.
local function each_pixel(pose, visit)
    if pose.cells then
        for _, cell in ipairs(pose.cells) do
            local column = math.max(0, math.min(WIDTH - 1, math.floor(cell[1])))
            if (not pose.tops or cell[2] >= pose.tops[column]) and (not pose.bottoms or cell[2] < pose.bottoms[column]) then
                visit(cell[1], cell[2], cell[3], HeroVoxels.SIZE)
            end
        end
        return
    end
    assert(#pose.tiles == 2 and #pose.tiles[1] == 128 and #pose.tiles[2] == 128, "a sprite is two 8x16 columns")
    local flip_x, flip_y = has_flag(pose.attr, OAM_X_FLIP), has_flag(pose.attr, OAM_Y_FLIP)
    for column, pixels in ipairs(pose.tiles) do
        for pixel_index, color_index in ipairs(pixels) do
            if color_index ~= 0 then
                local x, y = (pixel_index - 1) % 8, math.floor((pixel_index - 1) / 8)
                if flip_x then x = 7 - x end
                if flip_y then y = HEIGHT - 1 - y end
                x = (column - 1) * 8 + x
                if (not pose.tops or y >= pose.tops[x]) and (not pose.bottoms or y < pose.bottoms[x]) then
                    local quarters = pose.fine and pose.fine[y * WIDTH + x]
                    if quarters then
                        for quarter, number in ipairs(quarters) do
                            if number ~= 0 then visit(x + (quarter - 1) % 2 / 2, y + math.floor((quarter - 1) / 2) / 2, number, 0.5) end
                        end
                    else
                        visit(x, y, color_index, 1)
                    end
                end
            end
        end
    end
end
SpriteGeometry.each_pixel = each_pixel

-- `colors` is the OBJ surface's shade-resolved colour table (love/render/status_palette.lua). Nil
-- resolves to the Game Boy ramp's base.
function SpriteGeometry.build(pose, colors)
    local vertices = {}
    if pose.faces then
        for _, face in ipairs(pose.faces) do
            local x, y = 8 + (face[1] + face[2]) / 2 * HeroVoxels.SIZE, 16 - (face[3] + face[4]) / 2 * HeroVoxels.SIZE
            local column = math.max(0, math.min(WIDTH - 1, math.floor(x)))
            if (not pose.tops or y >= pose.tops[column]) and (not pose.bottoms or y < pose.bottoms[column]) then
                local a, b, c, d = HeroVoxels.corners(face)
                MeshGeometry.quad(vertices, a, b, c, d, assert(StatusPalette.resolve(colors, face[7])))
            end
        end
        return vertices
    end
    each_pixel(pose, function(x, y, color_index, size)
        local color, color_error = StatusPalette.resolve(colors, color_index)
        assert(color, color_error)
        append_pixel(vertices, x, y, WIDTH, HEIGHT, color, size)
    end)
    return vertices
end

-- A pose's outline alone: the figure's own edge pixels, light, and a dark line round them, so that it reads on pale ground and
-- on dark. Gaps inside the figure get none.
local LIGHT, DARK = { 1, 1, 1 }, { 0.09, 0.06, 0.08 }
function SpriteGeometry.outline(pose)
    local filled, outside = {}, {}
    each_pixel(pose, function(x, y) filled[math.floor(y) * 64 + math.floor(x)] = true end)
    local open = { { -2, -2 } }
    while #open > 0 do
        local at = table.remove(open)
        local x, y = at[1], at[2]
        local key = y * 64 + x
        if x >= -2 and x <= WIDTH + 1 and y >= -2 and y <= HEIGHT + 1 and not filled[key] and not outside[key] then
            outside[key] = true
            for _, step in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do open[#open + 1] = { x + step[1], y + step[2] } end
        end
    end
    local vertices = {}
    local function beside(set, key) return set[key - 1] or set[key + 1] or set[key - 64] or set[key + 64] end
    for y = -1, HEIGHT do
        for x = -1, WIDTH do
            local key = y * 64 + x
            if filled[key] and beside(outside, key) then
                append_pixel(vertices, x, y, WIDTH, HEIGHT, LIGHT)
            elseif outside[key] and beside(filled, key) then
                append_pixel(vertices, x, y, WIDTH, HEIGHT, DARK)
            end
        end
    end
    return vertices
end

return SpriteGeometry
