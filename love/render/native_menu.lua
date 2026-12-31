-- The menus: the game's own, the shop's, the options and the title's list, in one of FFA's windows and its letters. `message` is a
-- refusal or result, `note` is standing state, and `hint` is what the current phase accepts; each is drawn only when its owner
-- supplies it, so a screen with a refusal does not lose its controls. `options` may be the part of a longer list that starts after its
-- `first` of `count` lines, and has a scrollbar then. On the glass `actions` stand in place of the hint, as buttons in the window's foot.
local BoundButtonsRender = require("love.render.bound_buttons")
local ButtonNames = require("love.button_names")
local Prompts = require("love.render.prompts")
local ThingArt = require("love.render.thing_art")
local TouchControlsRender = require("love.render.touch_controls")
local TouchPlate = require("love.render.touch_plate")
local Window = require("love.render.ffa_window")

local NativeMenuRender = {}

local DEFAULT_HINT = "Z SELECT   X CLOSE"
-- The least the window holds, that it does not jump from page to page, and the most letters a line of the screen has.
local COLUMNS, LINES, MOST = 36, 7, 44
-- With pages: the names stand at the left, the open one's list from here on, beside a line; and the lines there is room for.
local PAGED, LIST, PAGED_LINES = 44, 10.5, 8
-- Lines of choices stand one and a half letters apart.
local PITCH = 1.5
-- The window as fingers need it: its rows, where the lines begin and how far apart they stand, with pages and without, and the buttons.
local TOUCH = { rows = 22, paged = { 1.5, 1.8 }, plain = { 3.25, 1.55 }, top = 18, height = 3.25, least = 3.25, holding = 5.5, gap = 0.5 }

-- A hint as the hand at play (`hand`, love/button_names.lua) knows its buttons.
function NativeMenuRender.hint(text) return ButtonNames.say(text, NativeMenuRender.hand) end

-- A line's own button is drawn as a cap before its value.
local function cap_letters(option) return option.cap and #option.cap + 1.5 or 0 end
local function value_of(option)
    return option.value and ButtonNames.place(option.value, NativeMenuRender.hand)
end

local function picture_of(option)
    local thing = option.thing or option
    return ThingArt.has(thing) and thing or nil
end

-- Where the list begins and how far apart its lines stand.
local function lines_at(view)
    if view.actions then
        local touch = view.pages and TOUCH.paged or TOUCH.plain
        return touch[1], touch[2]
    end
    return view.pages and 2 or 3.5, PITCH
end

-- The buttons' places in the window's foot: from the left, those that leave at the right.
local function place_actions(view, columns, texts)
    local plates, left, right = {}, 1.5, columns - 1.5
    for index, action in ipairs(view.actions or {}) do
        local width = math.max(action.holds and TOUCH.holding or TOUCH.least, action.label and #action.label + 2 or 0)
        if action.beside then
            -- One word under the other.
            local row, longest = TOUCH.top + 0.4, 0
            for word in action.beside:gmatch("%S+") do
                texts[#texts + 1] = { text = word, x = left, y = row }
                row, longest = row + 1.25, math.max(longest, #word)
            end
            left = left + longest + 0.5
        end
        local x = action.leaves and right - width or left
        plates[#plates + 1] = { index = index, label = action.label, sign = action.sign, holds = action.holds, key = action.key, x = x, y = TOUCH.top, width = width, height = TOUCH.height }
        if not action.leaves then left = left + width + TOUCH.gap end
    end
    return plates
end

-- What the window holds: its size in letters and every text's place in it. Pure, for the test.
function NativeMenuRender.layout(view)
    local columns, icons, from = view.pages and PAGED or COLUMNS, false, view.pages and LIST or 0
    local over, pitch = lines_at(view)
    for _, option in ipairs(view.options) do icons = icons or picture_of(option) ~= nil end
    -- FFA's picture of a thing stands before its name; a page that has one keeps all its names in line.
    local start = from + (icons and 5 or 3)
    for _, option in ipairs(view.options) do
        columns = math.max(columns, math.ceil(#option.label + (option.value and #value_of(option) + 2 or 0) + cap_letters(option) + start + 2))
    end
    columns = math.min(columns, MOST)
    local inner, texts, underline, pointer, rule = columns - 4, {}, nil, nil, nil
    local function centred(text, row) texts[#texts + 1] = { text = text, x = (columns - #text) / 2, y = row } end
    if view.pages then
        -- All pages by name, a line under the open one.
        for index, page in ipairs(view.pages) do
            local row = over + (index - 1) * pitch
            texts[#texts + 1] = { text = page, x = 3, y = row }
            if index == view.page then
                underline = { x = 3, y = row, letters = #page }
                if view.at_tabs then pointer = { x = 1.75, y = row } end
            end
        end
        rule = { x = LIST + 0.25, y = over - 0.25, height = PAGED_LINES * pitch }
    else centred(Window.writable(view.heading or view.page_title), 1.25) end
    local drawings, caps = {}, {}
    for index, option in ipairs(view.options) do
        local row = over + (index - 1) * pitch
        if option.selected then pointer = { x = from + 1.75, y = row } end
        if picture_of(option) then drawings[#drawings + 1] = { thing = picture_of(option), x = from + 3.5, y = row } end
        texts[#texts + 1] = { text = Window.writable(option.label), x = start, y = row }
        if option.cap then
            caps[#caps + 1] = { label = option.cap, x = columns - 1.5 - cap_letters(option) - (option.value and #value_of(option) + 1 or 0), y = row }
        end
        if option.value then
            texts[#texts + 1] = { text = Window.writable(value_of(option)), x = columns - 2 - #value_of(option), y = row }
        end
    end
    local scrollbar
    if view.count and view.count > #view.options then
        -- Between the lines' end and the frame, as tall as the lines.
        local tall = #view.options * pitch - 0.5
        scrollbar = { x = columns - 1.75, y = over, width = 0.5, height = tall, thumb = over + tall * view.first / view.count,
            thumb_height = tall * #view.options / view.count }
    end
    local row = over + math.max(view.pages and PAGED_LINES or LINES, #view.options) * pitch + (view.actions and 0 or 0.5)
    -- Beside pages the hint keeps its place, whatever is said over it.
    local hint_row = view.pages and row + 2.5 or row
    local footers = { NativeMenuRender.hint(view.message or ""), view.note or "", view.actions and "" or NativeMenuRender.hint(view.hint or DEFAULT_HINT), not view.actions and view.hint_more or "" }
    if view.actions then
        -- What is said ends over the buttons, however long it is.
        local lines = 0
        for _, footer in ipairs(footers) do if footer ~= "" then lines = lines + #Window.wrap(footer, inner) end end
        row = math.min(row, TOUCH.top - 0.5 - lines * 1.25)
    end
    for index, footer in ipairs(footers) do
        if index == 3 then row = math.max(row, hint_row) end
        if footer ~= "" then
            for _, line in ipairs(Window.wrap(footer, inner)) do
                -- Over the buttons it begins under the list's names, unless it is too long for that.
                if view.actions and view.pages then texts[#texts + 1] = { text = line, x = math.max(2, math.min(start, columns - 2 - #line)), y = row } else centred(line, row) end
                row = row + 1.25
            end
        end
    end
    local plates = place_actions(view, columns, texts)
    return { columns = columns, rows = view.actions and TOUCH.rows or math.ceil(row + 0.75), plates = plates, texts = texts, underline = underline, pointer = pointer, icons = drawings, caps = caps, scrollbar = scrollbar, rule = rule }
end

-- Where the window stands: its left and top and the size of a letter, in pixels.
local function place(view, layout, width, height)
    local scale = math.max(1, math.floor(math.min(width / (MOST * 8), height / ((view.actions and TOUCH.rows or 20) * 8))))
    local size = 8 * scale
    -- `at_side` leaves the picture beside the window in view.
    return view.at_side and size or math.floor((width - layout.columns * size) / 2), math.floor((height - layout.rows * size) / 2), scale
end

-- What is under a point of the screen: "page", "line" or "action", its number and how high a line is, in pixels; or nil. A button is reached to the
-- window's edge and half way to the next.
function NativeMenuRender.at(view, width, height, x, y)
    local layout = NativeMenuRender.layout(view)
    local left, top, scale = place(view, layout, width, height)
    local column, over, pitch = (x - left) / (8 * scale), lines_at(view)
    local row = (y - top) / (8 * scale)
    for _, plate in ipairs(layout.plates) do
        if row >= plate.y - TOUCH.gap and row < layout.rows + 1 and column >= plate.x - TOUCH.gap / 2 and column < plate.x + plate.width + TOUCH.gap / 2 then
            return "action", plate.index, pitch * 8 * scale
        end
    end
    local index = math.floor((row - over + (pitch - 1) / 2) / pitch) + 1
    if column < 0 or column >= layout.columns or index < 1 then return nil end
    if view.pages and column < LIST then
        if index <= #view.pages then return "page", index, pitch * 8 * scale end
    elseif index <= #view.options then return "line", index, pitch * 8 * scale end
end

-- Answers where the window ends, its top and the size of its letters, and with pages the corner of the room under a short list (`spare`).
-- `held` are the keys under fingers.
function NativeMenuRender.draw(view, width, height, font, held)
    if not view.open then return end
    assert(font, "a menu requires decoded FFA font tiles")
    local layout = NativeMenuRender.layout(view)
    local left, top, scale = place(view, layout, width, height)
    local size = 8 * scale
    local over, pitch = lines_at(view)
    local wide, high = layout.columns * size, layout.rows * size
    Window.frame(font, left, top, layout.columns, layout.rows, scale)
    for _, text in ipairs(layout.texts) do
        assert(Prompts.text(font, text.text, math.floor(left + text.x * size), math.floor(top + text.y * size), scale))
    end
    for _, drawing in ipairs(layout.icons) do
        ThingArt.draw(font, drawing.thing, math.floor(left + drawing.x * size), math.floor(top + drawing.y * size), scale)
    end
    for _, cap in ipairs(layout.caps) do
        BoundButtonsRender.cap(font, cap.label, math.floor(left + cap.x * size), math.floor(top + cap.y * size) - 1.5 * scale, scale)
    end
    local bar = layout.scrollbar
    if bar then
        local trough, thumb = font.atlas.colors[2], font.atlas.colors[4]
        love.graphics.setColor(trough[1], trough[2], trough[3], 1)
        love.graphics.rectangle("fill", left + bar.x * size, top + bar.y * size, bar.width * size, bar.height * size)
        love.graphics.setColor(thumb[1], thumb[2], thumb[3], 1)
        love.graphics.rectangle("fill", left + bar.x * size, top + bar.thumb * size, bar.width * size, bar.thumb_height * size)
        love.graphics.setColor(1, 1, 1, 1)
    end
    for _, plate in ipairs(layout.plates) do
        TouchPlate.draw(font, plate.label, left + plate.x * size, top + plate.y * size, plate.width * size, plate.height * size, scale, held and held[plate.key], plate.sign, TouchControlsRender.glyph, plate.holds)
    end
    local line, pointer, rule = layout.underline, layout.pointer, layout.rule
    if rule then Window.rule(font, left + rule.x * size, top + rule.y * size, rule.height * size, scale) end
    if line then Window.underline(font, left + line.x * size, top + line.y * size, line.letters, scale) end
    if pointer then Window.pointer(font, left + pointer.x * size, top + pointer.y * size, scale) end
    local spare = view.pages and { right = left + wide - 1.5 * size, bottom = top + (over + PAGED_LINES * pitch - 0.5) * size } or nil
    return { right = left + wide, top = top, scale = scale, spare = spare }
end

return NativeMenuRender
