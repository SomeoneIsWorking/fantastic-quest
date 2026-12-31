-- The small picture of an item, a spell or a weapon where it must be told at a glance: on the buttons of a phone and in the menu. FFA has one
-- bottle for all potions and one orb for all its spell stones, and none for a spell, so the bottles and orbs take the colour of what they do and
-- the spells have drawings of our own in the same eight by eight pixels. In the Game Boy's shades all keep those.
local ThingArt = {}

local SIZE = 8
ThingArt.SIZE = SIZE

-- Whether the picture has colours; the frame sets it before it draws.
ThingArt.coloured = true

-- 1 is the lightest of a drawing's three colours, 0 is clear.
local SPELLS = {
    [0] = { "00033000", "00322300", "33322333", "32211223", "03211230", "03222230", "32233223", "33300333" }, -- a star, for all of them
    [1] = { "03300330", "32233223", "31222223", "32222223", "03222230", "00322300", "00033000", "00000000" }, -- Cure, a heart
    [2] = { "00333300", "00312300", "33312333", "31112223", "32222223", "33322333", "00322300", "00333300" }, -- Heal, a cross
    [3] = { "03333330", "31111113", "31311313", "31133113", "31133113", "31311313", "03333330", "03300000" }, -- Mute, a word struck out
    [4] = { "00333300", "03123000", "31230000", "32230000", "32230003", "32223333", "03222230", "00333300" }, -- Slep, the moon
    [5] = { "00030000", "00330030", "03323030", "03223330", "33212233", "32211223", "32111123", "03311330" }, -- Fire
    [6] = { "00033000", "03033030", "00322300", "33211233", "33211233", "00322300", "03033030", "00033000" }, -- Ice
    [7] = { "00033330", "00311300", "03123000", "31222330", "03332230", "00032300", "00323000", "00330000" }, -- Lit
    [8] = { "00000102", "00003020", "00030001", "03333000", "33133300", "31333300", "33333300", "03333000" }, -- Nuke, a bomb
}
local BOTTLE = { "00333300", "00311300", "00311300", "03111130", "31222213", "32221223", "32222223", "03333330" }
local INK = { 0.12, 0.1, 0.17 }
local RED, GREEN, VIOLET, INDIGO = { { 1, 0.72, 0.7 }, { 0.9, 0.2, 0.22 }, { 0.5, 0.06, 0.12 } }, { { 0.75, 0.95, 0.6 }, { 0.25, 0.7, 0.3 }, { 0.07, 0.36, 0.16 } },
    { { 0.93, 0.85, 1 }, { 0.62, 0.36, 0.82 }, { 0.32, 0.14, 0.5 } }, { { 0.8, 0.85, 1 }, { 0.42, 0.46, 0.86 }, { 0.17, 0.18, 0.48 } }
local FLAME, FROST, BOLT, BOMB = { { 1, 0.9, 0.4 }, { 1, 0.55, 0.12 }, { 0.78, 0.17, 0.08 } }, { { 0.92, 1, 1 }, { 0.45, 0.8, 0.97 }, { 0.1, 0.42, 0.72 } },
    { { 1, 0.98, 0.65 }, { 1, 0.82, 0.15 }, { 0.6, 0.4, 0.02 } }, { { 1, 0.95, 0.6 }, { 1, 0.5, 0.1 }, INK }
local SPELL_COLOURS = { [0] = BOLT, RED, GREEN, VIOLET, INDIGO, FLAME, FROST, BOLT, BOMB }

-- FFA's bottle has its shadow and its liquid in one colour, so with colours it is drawn anew; its orb has the body in 2 and the rim in 3.
local function bottle(liquid) return { liquid[1], liquid[2], INK, drawn = true } end
local function orb(body) return { body[1], body[2], INK } end
local function plain(r, g, b) return { { r + (1 - r) * 0.7, g + (1 - g) * 0.7, b + (1 - b) * 0.7 }, { r, g, b }, { r * 0.5, g * 0.5, b * 0.5 } } end
local ITEM_COLOURS = {
    [9] = bottle(plain(0.95, 0.45, 0.45)), [10] = bottle(plain(0.8, 0.08, 0.12)), -- Cure, X-Cure
    [11] = bottle(plain(0.4, 0.7, 1)), [12] = bottle(plain(0.1, 0.25, 0.85)), -- Ether, X-Ether
    [13] = bottle(plain(1, 0.75, 0.1)), [14] = bottle(plain(0.25, 0.7, 0.3)), -- Elixir, Pure
    [15] = bottle(plain(0.2, 0.75, 0.75)), [16] = bottle(plain(0.62, 0.5, 0.36)), -- Eyedrp, Soft
    [17] = bottle(plain(1, 0.55, 0.8)), [18] = bottle(plain(0.6, 0.35, 0.8)), -- Moogle, Unicorn
    [19] = orb(VIOLET), [20] = orb(INDIGO), -- Silence, Pillow
    [23] = orb(plain(1, 0.6, 0.2)), [24] = orb(plain(0.88, 0.2, 0.1)), -- Flame, Blaze
    [25] = orb(plain(0.2, 0.5, 0.9)), [26] = orb(plain(0.5, 0.82, 0.97)), -- Blizrd, Frost
    [27] = orb(plain(1, 0.85, 0.2)), [28] = orb(plain(0.85, 0.62, 0.05)), -- Litblt, Thundr
    [29] = { { 1, 0.78, 0.82 }, { 0.93, 0.36, 0.48 }, { 0.6, 0.08, 0.24 } }, -- Candy
    [62] = { { 0.78, 0.52, 0.3 }, { 0.6, 0.63, 0.7 }, INK }, -- Mattok
}

local images, tables = {}, {}

-- One table stays one picture of the font (love/render/ffa_ui_atlas.lua).
local function font_colours(id, colours)
    tables[id] = tables[id] or { { 1, 1, 1 }, colours[1], colours[2], colours[3] }
    return tables[id]
end

local function image_of(drawing, colours)
    images[drawing] = images[drawing] or setmetatable({}, { __mode = "k" })
    if images[drawing][colours] then return images[drawing][colours] end
    local data = love.image.newImageData(SIZE, SIZE)
    for y, row in ipairs(drawing) do
        for x = 1, SIZE do
            local colour = colours[tonumber(row:sub(x, x))]
            if colour then data:setPixel(x - 1, y - 1, colour[1], colour[2], colour[3], 1) end
        end
    end
    local image = love.graphics.newImage(data)
    image:setFilter("nearest", "nearest")
    images[drawing][colours] = image
    return image
end

local ramps = setmetatable({}, { __mode = "k" })
local function shades_of(ramp)
    ramps[ramp] = ramps[ramp] or { ramp[2], ramp[3], ramp[4] }
    return ramps[ramp]
end

-- Whether there is a picture of a `thing` { kind = "item", "spell" or "equipment", id, icon }, `icon` being FFA's.
function ThingArt.has(thing) return thing.icon ~= nil or thing.kind == "spell" and SPELLS[thing.id] ~= nil end

-- Its picture with the left top at (x, y), each of its pixels `scale` wide.
function ThingArt.draw(font, thing, x, y, scale)
    local before = font.atlas.colors
    love.graphics.setColor(1, 1, 1, 1)
    local colours = ThingArt.coloured and (thing.kind == "item" and ITEM_COLOURS or thing.kind == "spell" and SPELL_COLOURS or {})[thing.id]
    local drawing = thing.kind == "spell" and SPELLS[thing.id] or colours and colours.drawn and BOTTLE
    if drawing then
        love.graphics.draw(image_of(drawing, colours or shades_of(before)), x, y, 0, scale, scale)
        return
    end
    if colours then font:set_colors(font_colours(thing.id, colours)) end
    assert(font:draw_text("[" .. thing.icon .. "]", x, y, scale))
    if colours then font:set_colors(before) end
end

return ThingArt
