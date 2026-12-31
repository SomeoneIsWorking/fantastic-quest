-- Draws the buttons on the glass (love/app/touch_controls.lua): FFA's paper seen through, dark rimmed, each with a sign of what it does.
local BoundButtonsRender = require("love.render.bound_buttons")
local ThingArt = require("love.render.thing_art")

local TouchControlsRender = {}

local PAPER, INK, HELD = { 0.97, 0.95, 0.86 }, { 0.1, 0.09, 0.15 }, { 1, 0.72, 0.2 }
-- How far the world is covered by the pad and by the buttons, whose pictures must be made out.
local THROUGH, COVERED = 0.4, 0.8

-- Signs in a square from -1 to 1: lists of convex polygons.
local GLYPHS = {
    sword = { { 0.72, -0.86, 0.86, -0.72, -0.12, 0.34, -0.34, 0.12 }, { -0.52, 0.02, -0.02, 0.52, -0.14, 0.64, -0.64, 0.14 }, { -0.44, 0.3, -0.3, 0.44, -0.7, 0.84, -0.84, 0.7 } },
    spark = { { 0, -0.9, 0.2, -0.2, -0.2, -0.2 }, { 0.9, 0, 0.2, 0.2, 0.2, -0.2 }, { 0, 0.9, -0.2, 0.2, 0.2, 0.2 }, { -0.9, 0, -0.2, -0.2, -0.2, 0.2 }, { -0.2, -0.2, 0.2, -0.2, 0.2, 0.2, -0.2, 0.2 } },
    pick = { { -0.72, 0.62, 0.28, -0.4, 0.42, -0.26, -0.58, 0.76 }, { -0.5, -0.66, 0.1, -0.72, 0.36, -0.3, 0.2, -0.3 }, { 0.1, -0.72, 0.72, -0.1, 0.3, -0.36 }, { 0.72, -0.1, 0.66, 0.5, 0.3, -0.2, 0.3, -0.36 } },
    menu = { { -0.6, -0.5, 0.6, -0.5, 0.6, -0.26, -0.6, -0.26 }, { -0.6, -0.12, 0.6, -0.12, 0.6, 0.12, -0.6, 0.12 }, { -0.6, 0.26, 0.6, 0.26, 0.6, 0.5, -0.6, 0.5 } },
}
-- A gear: a ring of teeth round a disc.
GLYPHS.gear = {}
for tooth = 0, 7 do
    local angle, points = tooth * math.pi / 4, {}
    for _, corner in ipairs({ { 0.34, -0.2 }, { 0.78, -0.13 }, { 0.78, 0.13 }, { 0.34, 0.2 } }) do
        points[#points + 1] = corner[1] * math.cos(angle) - corner[2] * math.sin(angle)
        points[#points + 1] = corner[1] * math.sin(angle) + corner[2] * math.cos(angle)
    end
    GLYPHS.gear[tooth + 1] = points
end

-- In play the other buttons have FFA's pictures: the Mattock, and in the wheels' rings a sword and a star.
local SIGNS = { s = { kind = "item", id = 62, icon = "MATT" }, a = { kind = "equipment", icon = "SWORD" }, d = { kind = "spell", id = 0 } }

local function ink(color, alpha) love.graphics.setColor(color[1], color[2], color[3], alpha) end

local function glyph(name, x, y, size)
    for _, polygon in ipairs(GLYPHS[name]) do
        local points = {}
        for index = 1, #polygon, 2 do points[index], points[index + 1] = x + polygon[index] * size, y + polygon[index + 1] * size end
        love.graphics.polygon("fill", points)
    end
    if name == "gear" then love.graphics.setLineWidth(size * 0.3) love.graphics.circle("line", x, y, size * 0.42) end
end

TouchControlsRender.glyph = glyph

local function plate(x, y, size, held, covered)
    ink(held and HELD or PAPER, covered)
    love.graphics.circle("fill", x, y, size)
    love.graphics.setLineWidth(math.max(1.5, size * 0.07))
    ink(INK, 0.8)
    love.graphics.circle("line", x, y, size)
end

-- `bound` { view, notice, font, write, equipped } is what the item buttons hold and what the hero has in hand, and the letters for it.
function TouchControlsRender.draw(controls, layout, bound)
    if not controls.shown then return end
    for _, button in ipairs(layout.buttons) do
        local entry
        if not button.ring then
            for _, thing in ipairs(bound and bound.equipped or {}) do if thing.key == button.key then entry = thing end end
            for _, thing in ipairs(button.bound and bound.view or {}) do if thing.index == button.bound then entry = thing end end
        end
        plate(button.x, button.y, button.size, controls.held[button.key], COVERED)
        ink(INK, 1)
        if button.ring then
            love.graphics.setLineWidth(button.size * 0.12)
            for part = 0, 3 do
                love.graphics.arc("line", "open", button.x, button.y, button.size * 0.76, part * math.pi / 2 + 0.25, (part + 1) * math.pi / 2 - 0.25)
            end
        end
        if entry then BoundButtonsRender.on_glass(entry, button.x, button.y, button.size, bound.font, bound.write)
        elseif bound and SIGNS[button.key] then
            local scale = math.max(1, math.floor(button.size * (button.ring and 0.85 or 1.25) / ThingArt.SIZE))
            ThingArt.draw(bound.font, SIGNS[button.key], math.floor(button.x - ThingArt.SIZE * scale / 2), math.floor(button.y - ThingArt.SIZE * scale / 2), scale)
        elseif button.glyph then
            glyph(button.glyph, button.x, button.y, button.size * (button.ring and 0.42 or 0.58))
        end
    end
    if bound and bound.notice then BoundButtonsRender.say(bound.notice, layout.middle, layout.pad.y + layout.unit, layout.unit, bound.write) end
    local pad = controls:pad(layout)
    plate(pad.x, pad.y, pad.size, false, THROUGH)
    for _, way in ipairs({ { "right", 1, 0 }, { "down", 0, 1 }, { "left", -1, 0 }, { "up", 0, -1 } }) do
        local x, y, size = way[2], way[3], pad.size
        local held = controls.held[way[1]]
        ink(held and HELD or INK, held and 1 or 0.7)
        love.graphics.polygon("fill", pad.x + x * size * 0.86, pad.y + y * size * 0.86,
            pad.x + x * size * 0.52 - y * size * 0.26, pad.y + y * size * 0.52 + x * size * 0.26,
            pad.x + x * size * 0.52 + y * size * 0.26, pad.y + y * size * 0.52 - x * size * 0.26)
    end
    love.graphics.setLineWidth(1)
    love.graphics.setColor(1, 1, 1, 1)
end

return TouchControlsRender
