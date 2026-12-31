-- Draws the form of a bug report (love/app/bug_report.lua) over the still picture of the game: the player's words at the left, what the
-- recording shows at the right, the lines to choose below, and over them the buttons that save it and go back, where a phone's keyboard
-- does not reach.
local ButtonNames = require("love.button_names")
local Prompts = require("love.render.prompts")
local TouchPlate = require("love.render.touch_plate")
local StatusPalette = require("love.render.status_palette")
local Window = require("love.render.ffa_window")

local BugReportRender = {}

-- In letters of FFA's: the window, the field of the words, the recording's place and where the lines under them begin.
local COLUMNS, ROWS = 42, 18
local FIELD, SHOWN = { x = 2, y = 4.25, width = 19, height = 9 }, { x = 22, y = 4.25, width = 18, height = 9 }
local LINES, PITCH, LEFT = 14, 1.5, 4
local LABELS = { attach = "Add the last seconds", folder = "Show its folder" }
local PLATES = { save = { label = "Save", x = 32, y = 0.9, width = 8.5, height = 2.8 }, cancel = { label = "Back", x = 1.5, y = 0.9, width = 8.5, height = 2.8 } }
PLATES.back = PLATES.cancel
local fonts = {}

local function place(width, height, hand)
    local scale = math.max(1, math.floor(math.min(width / ((COLUMNS + 1) * 8), height / ((ROWS + 1) * 8))))
    return math.floor((width - COLUMNS * 8 * scale) / 2), hand == ButtonNames.GLASS and 2 * scale or math.floor((height - ROWS * 8 * scale) / 2), scale
end

-- The row at a point of the screen, or nil. A button is reached to the window's edge.
function BugReportRender.at(rows, hand, width, height, x, y)
    local left, top, scale = place(width, height, hand)
    local column, line = (x - left) / (8 * scale), (y - top) / (8 * scale)
    if column < 0 or column > COLUMNS then return nil end
    for index, row in ipairs(rows) do
        local plate = PLATES[row]
        if plate then
            if line < plate.y + plate.height + 0.25 and line >= -1 and column >= plate.x - 1 and column <= plate.x + plate.width + 1 then return index end
        elseif row == "words" then
            if column < FIELD.x + FIELD.width and line >= FIELD.y and line < FIELD.y + FIELD.height then return index end
        elseif math.abs(line - LINES - 0.5) <= PITCH / 2 then return index end
    end
end

local function field(font, box, left, top, size, scale, chosen)
    local ink, light = font.atlas.colors[chosen and 4 or 3], font.atlas.colors[1]
    love.graphics.setColor(ink[1], ink[2], ink[3], 1)
    love.graphics.rectangle("fill", left + box.x * size - scale, top + box.y * size - scale, box.width * size + 2 * scale, box.height * size + 2 * scale)
    love.graphics.setColor(light[1], light[2], light[3], 1)
    love.graphics.rectangle("fill", left + box.x * size, top + box.y * size, box.width * size, box.height * size)
end

-- The words in letters of every language, the last lines of them where there are too many.
local function words(form, font, left, top, size, scale, chosen)
    local points = math.max(12, math.floor(size * 1.15))
    fonts[points] = fonts[points] or love.graphics.newFont(points)
    local letters, ink = fonts[points], font.atlas.colors[4]
    local text = form.words .. (chosen and "|" or "")
    local _, lines = letters:getWrap(text, FIELD.width * size - 6 * scale)
    local room = math.floor((FIELD.height * size - 4 * scale) / letters:getHeight())
    love.graphics.setFont(letters)
    love.graphics.setColor(ink[1], ink[2], ink[3], form.words == "" and 0.6 or 1)
    if form.words == "" then lines = { (chosen and "|" or "") .. "What is wrong?" } end
    for index = math.max(1, #lines - room + 1), #lines do
        love.graphics.print(lines[index], left + FIELD.x * size + 3 * scale, top + FIELD.y * size + 2 * scale + (index - math.max(1, #lines - room + 1)) * letters:getHeight())
    end
end

local function picture(form, font, left, top, size, scale)
    local image, box = form.frame or form.shown, SHOWN
    local fit = math.min(box.width * size / image:getWidth(), box.height * size / image:getHeight())
    local wide, high = image:getWidth() * fit, image:getHeight() * fit
    local x, y = left + box.x * size + (box.width * size - wide) / 2, top + box.y * size + (box.height * size - high) / 2
    local ink = font.atlas.colors[4]
    love.graphics.setColor(ink[1], ink[2], ink[3], 1)
    love.graphics.rectangle("fill", x - scale, y - scale, wide + 2 * scale, high + 2 * scale)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(image, x, y, 0, fit, fit)
    if form.clip then
        love.graphics.setColor(1, 1, 1, 0.8)
        love.graphics.rectangle("fill", x, y + high - scale, wide * math.min(1, form.at / form.clip:getDuration()), scale)
    end
end

function BugReportRender.draw(form, rows, hand, width, height, font, ramp)
    local left, top, scale = place(width, height, hand)
    local size = 8 * scale
    local before = font.atlas.colors
    love.graphics.push("all")
    love.graphics.reset()
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(form.shown, 0, 0, 0, width / form.shown:getWidth(), height / form.shown:getHeight())
    love.graphics.setColor(0, 0, 0, 0.45)
    love.graphics.rectangle("fill", 0, 0, width, height)
    font:set_colors(StatusPalette.base_colors(ramp))
    Window.frame(font, left, top, COLUMNS, ROWS, scale)
    local function write(text, x, y)
        love.graphics.setColor(1, 1, 1, 1)
        assert(Prompts.text(font, Window.writable(text), math.floor(left + x * size), math.floor(top + y * size), scale))
    end
    local function centred(text, y) write(text, (COLUMNS - #text) / 2, y) end
    centred("REPORT A BUG", 1.75)
    local on_words = rows[form.row] == "words"
    field(font, FIELD, left, top, size, scale, on_words)
    words(form, font, left, top, size, scale, on_words)
    picture(form, font, left, top, size, scale)
    for index, row in ipairs(rows) do
        local plate = PLATES[row]
        if plate then
            TouchPlate.draw(font, plate.label, left + plate.x * size, top + plate.y * size, plate.width * size, plate.height * size, scale, index == form.row)
        elseif row ~= "words" then
            local y = LINES
            write(LABELS[row], LEFT, y)
            if row == "attach" then write(form.attach and "Yes" or "No", LEFT + 22, y) end
            if index == form.row then Window.pointer(font, left + (LEFT - 1.25) * size, top + y * size, scale) end
        end
    end
    local hint = hand == nil and on_words and "ENTER DONE   ESC BACK" or hand == nil and "ENTER SELECT   ESC BACK" or ButtonNames.say(form.saved and "X BACK" or "M SAVE   X BACK", hand)
    if hand == ButtonNames.GLASS then hint = "" end
    for index, line in ipairs(form.message and Window.wrap(form.message, COLUMNS - 4) or { hint }) do
        if index <= 2 then centred(line, ROWS - 2.75 + (index - 1) * 1.1) end
    end
    Window.show_hand()
    font:set_colors(before)
    love.graphics.pop()
end

return BugReportRender
