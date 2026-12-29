-- Puts a costume (love/assets/hero_costumes.lua) on FFA's hero: his own steps and swings below the neck in its colours, and its head where his is.
local HeroCostumes = {}

local WIDTH, HEIGHT = 16, 16
local LIGHT, DARK = 1, 3
-- How far each pose's head is from where the standing one's is, by the way it looks; without an entry it is there.
local MOVED = {
    walk = { west = { 0, 1 } },
    swing_40 = { west = { 0, 1 }, north = { 0, 1 } },
    swing_50 = { west = { -2, 1 }, south = { 0, 1 } },
    swing_60 = { west = { -3, 0 }, south = { 0, 2 } },
    swing_70 = { west = { 0, 1 }, north = { 0, 1 }, south = { 0, 1 } },
    swing_90 = { west = { -2, 1 }, south = { 0, 1 } },
}
-- He is hurt with his face to the front and lies on his back whichever way he looked.
local HURT = { 2, 1 }

local function rows(text)
    local list = {}
    for line in text:gmatch("[^\n]+") do
        assert(#line == WIDTH, "a row of a costume has " .. #line .. " pixels")
        list[#list + 1] = line
    end
    return list
end

-- What of FFA's picture is his head, asked of the pixel's place in the standing one: all above the shoulders but the shield beside it, and the chin.
local function was_head(way, x, y)
    if y > 8 then return false end
    local from, to = way == "west" and 3 or 2, 13
    if way == "northwest" or way == "southwest" then from, to = 1, 14 end
    if y >= 7 then from, to = 4, way == "west" and 9 or 10 end
    return x >= from and x <= to
end

-- `grid` is FFA's picture of the pose, one number a pixel, row by row; answers it dressed, in the costume's inks.
function HeroCostumes.dress(costume, name, way, grid)
    local numbers, body = {}, {}
    for number, ink in ipairs(costume.inks) do numbers[ink[1]] = number end
    for shade = LIGHT, DARK do body[shade] = numbers[costume.body[shade]] end
    local shift = name == "hurt" and HURT or MOVED[name] and MOVED[name][way] or { 0, 0 }
    local looks = (name == "hurt" or name == "down") and "south" or way
    local dressed = {}
    for index = 0, WIDTH * HEIGHT - 1 do
        local x, y = index % WIDTH - shift[1], math.floor(index / WIDTH) - shift[2]
        -- Lying, the top of his head is to the left.
        if name == "down" then x, y = 14 - math.floor(index / WIDTH), index % WIDTH end
        dressed[index] = was_head(looks, x, y) and 0 or body[grid[index]] or 0
    end
    for y, line in ipairs(rows(assert(costume[looks], "a costume has no head for the " .. looks))) do
        for x = 0, WIDTH - 1 do
            local letter = line:sub(x + 1, x + 1)
            if letter ~= "." then
                local at_x, at_y = x + shift[1], y - 1 + shift[2]
                if name == "down" then at_x, at_y = y - 1, 14 - x end
                if at_x >= 0 and at_x < WIDTH and at_y >= 0 and at_y < HEIGHT then
                    dressed[at_y * WIDTH + at_x] = assert(numbers[letter], "no ink " .. letter)
                end
            end
        end
    end
    return dressed
end

return HeroCostumes
