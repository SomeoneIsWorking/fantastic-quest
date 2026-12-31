-- Draws the items and spells on buttons of their own (love/game/bound_buttons.lua): plates of FFA's paper one under another in the right upper
-- corner, each with its key or button at its left; on the glass of a phone they are the buttons. Paler is what cannot be used now.
local Prompts = require("love.render.prompts")
local ThingArt = require("love.render.thing_art")
local Window = require("love.render.ffa_window")

local BoundButtonsRender = {}

-- In pixels of FFA's.
local WIDE, HIGH, GAP, EDGE = 60, 21, 3, 4
local LETTER = 8
-- How far from the right edge they reach at most, a long key's name included.
local ROOM = WIDE + EDGE + 4 * LETTER + 5

local function scale_at(height) return math.max(1, math.floor(height / 300 + 0.5)) end
BoundButtonsRender.scale_at = scale_at
function BoundButtonsRender.room(height) return ROOM * scale_at(height) end

local function ink(font, shade, alpha)
    local color = font.atlas.colors[shade]
    love.graphics.setColor(color[1], color[2], color[3], alpha or 1)
end

-- A key's or button's picture: a cap with its name, its left top at (x, y). Answers its width.
function BoundButtonsRender.cap_width(label) return #label * LETTER + 4 end
function BoundButtonsRender.cap(font, label, x, y, scale)
    local wide, high = BoundButtonsRender.cap_width(label) * scale, (LETTER + 4) * scale
    ink(font, 4)
    love.graphics.rectangle("fill", x, y, wide, high, 2 * scale)
    ink(font, 1)
    love.graphics.rectangle("fill", x + scale, y + scale, wide - 2 * scale, high - 3 * scale, scale)
    love.graphics.setColor(1, 1, 1, 1)
    assert(Prompts.text(font, label, x + 2 * scale, y + 1.5 * scale, scale))
end

local function contents(font, entry, middle, top, scale)
    local first = entry.icon and 1 or 0
    local x = middle - (first + #entry.note) * LETTER * scale / 2
    if entry.icon then assert(font:draw_text("[" .. entry.icon .. "]", x, top, scale)) end
    assert(font:draw_text(entry.note, x + first * LETTER * scale, top, scale))
    local name = Window.writable(entry.name)
    assert(font:draw_text(name, middle - #name * LETTER * scale / 2, top + (LETTER + 1) * scale, scale))
end

local function said(font, notice, right, y, scale)
    local text = Window.writable(notice.text)
    local wide = (#text * LETTER + 6) * scale
    ink(font, 4)
    love.graphics.rectangle("fill", right - wide, y, wide, 14 * scale)
    ink(font, 1)
    love.graphics.rectangle("fill", right - wide + scale, y + scale, wide - 2 * scale, 12 * scale)
    love.graphics.setColor(1, 1, 1, 1)
    assert(font:draw_text(text, right - wide + 3 * scale, y + 3 * scale, scale))
end

-- On the glass, in a button's radii: how wide its picture is, and how high its letters.
local PICTURE, COUNT = 1.25, 0.5

-- What a button of the glass has to say, in the same letters, its middle at x.
function BoundButtonsRender.say(notice, x, y, size, write)
    local text, scale = Window.writable(notice.text), math.max(1, math.floor(size * COUNT / LETTER + 0.5))
    write(text, math.floor(x - #text * LETTER * scale / 2), math.floor(y), scale)
end

-- `names` are the four keys' or buttons' names, `right` and `top` the corner, `notice` { text } what one of them has to say.
function BoundButtonsRender.draw(view, names, notice, right, top, height, font)
    local scale = scale_at(height)
    local x, y = right - (WIDE + EDGE) * scale, top + EDGE * scale
    for _, entry in ipairs(view) do
        ink(font, 4)
        love.graphics.rectangle("fill", x, y, WIDE * scale, HIGH * scale, 2 * scale)
        ink(font, 1)
        love.graphics.rectangle("fill", x + scale, y + scale, (WIDE - 2) * scale, (HIGH - 2) * scale, scale)
        contents(font, entry, x + WIDE * scale / 2, y + 2 * scale, scale)
        if not entry.ready then
            ink(font, 1, 0.6)
            love.graphics.rectangle("fill", x + scale, y + scale, (WIDE - 2) * scale, (HIGH - 2) * scale, scale)
        end
        local label = names[entry.index]
        local left = x - (BoundButtonsRender.cap_width(label) + 1) * scale
        BoundButtonsRender.cap(font, label, left, y + 4 * scale, scale)
        y = y + (HIGH + GAP) * scale
    end
    if notice then said(font, notice, right - EDGE * scale, y, scale) end
    love.graphics.setColor(1, 1, 1, 1)
end

-- What stands on a button of the glass at (x, y), `size` its radius: the picture, and how many there are or what a spell costs in the
-- status bar's letters (`write`, love/render/minimal_hud.lua) at its foot.
function BoundButtonsRender.on_glass(entry, x, y, size, font, write)
    local scale = math.max(1, math.floor(size * PICTURE / ThingArt.SIZE))
    if ThingArt.has(entry) then ThingArt.draw(font, entry, math.floor(x - ThingArt.SIZE * scale / 2), math.floor(y - ThingArt.SIZE * scale / 2), scale) end
    if not entry.ready then
        ink(font, 1, 0.65)
        love.graphics.circle("fill", x, y, size * 0.95)
    end
    local letters = math.max(1, math.floor(size * COUNT / LETTER + 0.5))
    local foot = math.floor(y + size - LETTER * letters)
    if entry.kind == "item" then
        local count = entry.note:sub(2)
        write(count, math.floor(x + size - #count * LETTER * letters), foot, letters, not entry.ready)
    elseif entry.kind == "spell" then
        -- Half over the rim, so that it leaves the picture free.
        write(entry.note, math.floor(x - #entry.note * LETTER * letters / 2), foot + math.floor(LETTER * letters / 2), letters, not entry.ready)
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return BoundButtonsRender
