-- FFA's naming screen in its two windows, windowData.namingScreenTop 02:5CCC and namingScreenBottom 02:5CD6: the name so far and our OK
-- above, the letters and what the buttons do below. FFA shows six of the nine rows and scrolls; here all stand closer, so that a finger
-- finds every letter.
local NativeMenuRender = require("love.render.native_menu")
local ButtonNames = require("love.button_names")
local Prompts = require("love.render.prompts")
local TouchPlate = require("love.render.touch_plate")
local Window = require("love.render.ffa_window")

local NameEntryRender = {}

local TOP = { x = 0, y = 0, width_delta = 19, height_delta = 3 }
local BOTTOM = { x = 0, y = 4, width_delta = 19, height_delta = 13 }
local FIRST = 0.9
-- Where the name begins and the OK's plate stands in the upper window, in letters.
local NAME = 5.25
-- Under the letters on the glass, in place of the hint; the letters stand closer for it.
local ERASE = { x = 6, y = 11.2, width = 8, height = 2.1, text = "Erase" }
local function on_glass() return NativeMenuRender.hand == ButtonNames.GLASS end
local function pitch() return on_glass() and 1.13 or 1.22 end
local OK = { x = 15.75, y = 0.75, width = 3, height = 2, text = "OK" }

local function draw_text(font, record, metrics, text, column, row)
    local x, y = Window.position(record, metrics, column, row)
    local drawn, draw_error = Prompts.text(font, text, x, y, metrics.scale)
    assert(drawn, draw_error)
end

-- The column and row of the letter at a point of the screen, row -1 for the OK; nil beside them.
function NameEntryRender.at(view, width, height, x, y)
    local metrics = Window.metrics(width, height)
    local tile = 8 * metrics.scale
    local left, top = Window.position(TOP, metrics, OK.x, OK.y)
    if x >= left - tile and x < left + (OK.width + 1) * tile and y >= top - tile and y < top + (OK.height + 0.5) * tile then return 0, -1 end
    local PITCH = pitch()
    left, top = Window.position(BOTTOM, metrics, 1.5, FIRST - (PITCH - 1) / 2)
    local column, row = math.floor((x - left) / (2 * tile)), math.floor((y - top) / (PITCH * tile))
    if column >= 0 and column < view.columns and row >= 0 and row < view.rows then return column, row end
    return nil
end

-- Whether a finger is on the button that rubs a letter out.
function NameEntryRender.on_erase(width, height, x, y)
    local metrics = Window.metrics(width, height)
    local left, top = Window.position(BOTTOM, metrics, ERASE.x, ERASE.y)
    return x >= left and x < left + ERASE.width * 8 * metrics.scale and y >= top
end

function NameEntryRender.draw(view, width, height, font, held)
    if not view then return end
    local PITCH = pitch()
    assert(font, "the naming screen requires decoded FFA font tiles")
    local metrics = Window.metrics(width, height)
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", 0, 0, width, height)
    for _, record in ipairs({ TOP, BOTTOM }) do
        local drawn, draw_error = Window.draw(font, record, 0, record.height_delta + 1, metrics)
        assert(drawn, draw_error)
    end
    draw_text(font, TOP, metrics, view.label, 0.75, OK.y + 0.5)
    draw_text(font, TOP, metrics, view.name, NAME, OK.y + 0.5)
    draw_text(font, TOP, metrics, ("_"):rep(view.most), NAME, OK.y + 1.5)
    local scale = metrics.scale
    local x, y = Window.position(TOP, metrics, OK.x, OK.y)
    love.graphics.setColor(0.1, 0.13, 0.13, 1)
    love.graphics.setLineWidth(scale)
    love.graphics.rectangle("line", x, y, OK.width * 8 * scale, OK.height * 8 * scale, 3 * scale)
    draw_text(font, TOP, metrics, OK.text, OK.x + 0.5, OK.y + 0.5)
    for row = 0, view.rows - 1 do
        for column = 0, view.columns - 1 do
            draw_text(font, BOTTOM, metrics, view.letters[row * view.columns + column + 1], 2 + column * 2, FIRST + row * PITCH)
        end
    end
    if on_glass() then
        x, y = Window.position(BOTTOM, metrics, ERASE.x, ERASE.y)
        TouchPlate.draw(font, ERASE.text, x, y, ERASE.width * 8 * scale, ERASE.height * 8 * scale, scale, held and held.x)
    else
        local hint = NativeMenuRender.hint(view.hint)
        draw_text(font, BOTTOM, metrics, hint, (BOTTOM.width_delta + 1 - #hint) / 2, BOTTOM.height_delta - 1)
    end
    if view.row < 0 then x, y = Window.position(TOP, metrics, OK.x - 1.25, OK.y + 0.5)
    else x, y = Window.position(BOTTOM, metrics, 1 + view.column * 2, FIRST + view.row * PITCH) end
    Window.pointer(font, x, y, scale)
end

return NameEntryRender
