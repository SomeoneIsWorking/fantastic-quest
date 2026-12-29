-- The hero beside the row of the options that chooses his look, from the front and from the side, in a window of the menu's own, or in the game menu under
-- the rows; nothing where the screen has no room beside the options.
local HeroLooks = require("love.render.hero_looks")
local SpriteGeometry = require("love.render.sprite_geometry")
local StatusPalette = require("love.render.status_palette")
local Window = require("love.render.ffa_window")

local HeroPortrait = {}

-- The frame in letters, and how many of a letter's pixels one of his is.
local COLUMNS, ROWS, GROWN = 11, 6, 2
local SIDE, FRONT = 1, 3

-- Where the frame stands beside a menu that ends at `right`: its left edge, or nil without room.
function HeroPortrait.place(right, width, scale)
    local wide, gap = COLUMNS * 8 * scale, 8 * scale
    return right + gap + wide <= width and right + gap or nil
end

-- `menu` is the drawn window: where it ends, its top and the size of its letters, and the room it has inside.
function HeroPortrait.draw(poses, scheme, look, menu, width, font)
    if not (poses and menu) then return false end
    local scale, set, spare = menu.scale, HeroLooks.poses(poses, look), menu.spare
    local left, top = spare and spare.right - (COLUMNS - 1) * 8 * scale or HeroPortrait.place(menu.right, width, scale), spare and spare.bottom - (ROWS - 1) * 8 * scale or menu.top
    if not left then return false end
    if not spare then Window.frame(font, left, top, COLUMNS, ROWS, scale) end
    for place, way in ipairs({ FRONT, SIDE }) do
        local pose, size = set.poses[way + 1], scale * GROWN
        local colors = HeroLooks.colors(pose, StatusPalette.base_colors(scheme:sprite_ramp("player")), scheme.mode ~= "gb")
        local x0, y0 = left + (place * 5 - 4) * 8 * scale, top + 8 * scale
        SpriteGeometry.each_pixel(pose, function(x, y, number, part)
            local ink = colors[number + 1]
            love.graphics.setColor(ink[1], ink[2], ink[3], 1)
            love.graphics.rectangle("fill", x0 + x * size, y0 + y * size, size * part, size * part)
        end)
    end
    love.graphics.setColor(1, 1, 1, 1)
    return true
end

return HeroPortrait
