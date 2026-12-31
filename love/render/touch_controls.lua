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

-- In play a wheel's button is a small wheel: three of what it chooses between, each on a plate of its own, and its word.
local WHEELS = {
    a = { word = "WEAPON", { kind = "equipment", icon = "SWORD" }, { kind = "equipment", icon = "AXE" }, { kind = "equipment", icon = "SICKLE" } },
    d = { word = "MAGIC", { kind = "spell", id = 5 }, { kind = "spell", id = 6 }, { kind = "spell", id = 1 } },
}
-- In the button's radii: a small plate's, and how far out it stands.
local SMALL, OUT, WORD = 0.52, 0.56, 0.32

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

local function wheel(things, button, held, font, write)
    for index, thing in ipairs(things) do
        local angle = (index - 1) * 2 * math.pi / #things
        local x, y = button.x + math.sin(angle) * button.size * OUT, button.y - math.cos(angle) * button.size * OUT
        plate(x, y, button.size * SMALL, held, 1)
        local scale = math.max(1, math.floor(button.size * SMALL * 1.3 / ThingArt.SIZE))
        ThingArt.draw(font, thing, math.floor(x - ThingArt.SIZE * scale / 2), math.floor(y - ThingArt.SIZE * scale / 2), scale)
    end
    local letters = math.max(1, math.floor(button.size * WORD / ThingArt.SIZE + 0.5))
    write(things.word, math.floor(button.x - #things.word * ThingArt.SIZE * letters / 2), math.floor(button.y + button.size - ThingArt.SIZE * letters / 2), letters)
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
        local things = bound and WHEELS[button.key]
        if not things then plate(button.x, button.y, button.size, controls.held[button.key], COVERED) end
        ink(INK, 1)
        if button.ring and not things then
            love.graphics.setLineWidth(button.size * 0.12)
            for part = 0, 3 do
                love.graphics.arc("line", "open", button.x, button.y, button.size * 0.76, part * math.pi / 2 + 0.25, (part + 1) * math.pi / 2 - 0.25)
            end
        end
        if entry then BoundButtonsRender.on_glass(entry, button.x, button.y, button.size, bound.font, bound.write)
        elseif things then wheel(things, button, controls.held[button.key], bound.font, bound.write)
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
