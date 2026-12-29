-- The menus: the game's own, the shop's, the options and the title's list, in one of FFA's windows and its letters. `message` is a
-- refusal or result, `note` is standing state, and `hint` is what the current phase accepts; each is drawn only when its owner
-- supplies it, so a screen with a refusal does not lose its controls. `options` may be the part of a longer list that starts after its
-- `first` of `count` lines, and has a scrollbar then.
local BoundButtonsRender = require("love.render.bound_buttons")
local Window = require("love.render.ffa_window")

local NativeMenuRender = {}

local DEFAULT_HINT = "Z SELECT   X CLOSE"
-- The least the window holds, that it does not jump from page to page, and the most letters a line of the screen has.
local COLUMNS, LINES, MOST = 36, 7, 44
-- With pages: the names stand at the left, the open one's list from here on, beside a line; and the lines there is room for.
local PAGED, LIST, PAGED_LINES = 44, 10.5, 8
-- Lines of choices stand one and a half letters apart.
local PITCH = 1.5

-- A hint as the hand at play knows it: the keys, or the buttons on the glass (`on_glass`).
function NativeMenuRender.hint(text)
    if not NativeMenuRender.on_glass then return text end
    text = text:gsub("C SET TO C KEY", "BAG SET TO BAG"):gsub("V KEY", "SPARK")
    return (text:gsub("%f[%w]Z%f[%W]", "A"):gsub("%f[%w]X%f[%W]", "B"):gsub("%f[%w]M%f[%W]", "MENU"):gsub("ARROWS", "PAD"):gsub("%f[%w]ESC%f[%W]", "GEAR"))
end

-- The button an item or a spell is on.
local BUTTONS = { ["C key"] = "bag", ["V key"] = "spark" }
-- A line's own button is drawn as a cap before its value.
local function cap_letters(option) return option.cap and #option.cap + 1.5 or 0 end
local function value_of(option)
    return option.value and NativeMenuRender.on_glass and BUTTONS[option.value] or option.value
end

-- What the window holds: its size in letters and every text's place in it. Pure, for the test.
function NativeMenuRender.layout(view)
    local columns, icons, from, over = view.pages and PAGED or COLUMNS, false, view.pages and LIST or 0, view.pages and 2 or 3.5
    for _, option in ipairs(view.options) do icons = icons or option.icon ~= nil end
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
            local row = over + (index - 1) * PITCH
            texts[#texts + 1] = { text = page, x = 3, y = row }
            if index == view.page then
                underline = { x = 3, y = row, letters = #page }
                if view.at_tabs then pointer = { x = 1.75, y = row } end
            end
        end
        rule = { x = LIST + 0.25, y = over - 0.25, height = PAGED_LINES * PITCH }
    else centred(Window.writable(view.heading or view.page_title), 1.25) end
    local drawings, caps = {}, {}
    for index, option in ipairs(view.options) do
        local row = over + (index - 1) * PITCH
        if option.selected then pointer = { x = from + 1.75, y = row } end
        if option.icon then drawings[#drawings + 1] = { icon = option.icon, x = from + 3.5, y = row } end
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
        local tall = #view.options * PITCH - 0.5
        scrollbar = { x = columns - 1.75, y = over, width = 0.5, height = tall, thumb = over + tall * view.first / view.count,
            thumb_height = tall * #view.options / view.count }
    end
    local row = over + math.max(view.pages and PAGED_LINES or LINES, #view.options) * PITCH + 0.5
    -- Beside pages the hint keeps its place, whatever is said over it.
    local hint_row = view.pages and row + 2.5 or row
    for index, footer in ipairs({ view.message or "", view.note or "", NativeMenuRender.hint(view.hint or DEFAULT_HINT), view.hint_more or "" }) do
        if index == 3 then row = math.max(row, hint_row) end
        if footer ~= "" then
            for _, line in ipairs(Window.wrap(footer, inner)) do centred(line, row) row = row + 1.25 end
        end
    end
    return { columns = columns, rows = math.ceil(row + 0.75), texts = texts, underline = underline, pointer = pointer, icons = drawings, caps = caps, scrollbar = scrollbar, rule = rule }
end

-- Where the window stands: its left and top and the size of a letter, in pixels.
local function place(view, layout, width, height)
    local scale = math.max(1, math.floor(math.min(width / (MOST * 8), height / (20 * 8))))
    local size = 8 * scale
    -- `at_side` leaves the picture beside the window in view.
    return view.at_side and size or math.floor((width - layout.columns * size) / 2), math.floor((height - layout.rows * size) / 2), scale
end

-- What is under a point of the screen: "page" or "line" and its number, or nil.
function NativeMenuRender.at(view, width, height, x, y)
    local layout = NativeMenuRender.layout(view)
    local left, top, scale = place(view, layout, width, height)
    local column, over = (x - left) / (8 * scale), view.pages and 2 or 3.5
    local index = math.floor(((y - top) / (8 * scale) - over + (PITCH - 1) / 2) / PITCH) + 1
    if column < 0 or column >= layout.columns or index < 1 then return nil end
    if view.pages and column < LIST then
        if index <= #view.pages then return "page", index end
    elseif index <= #view.options then return "line", index end
end

-- Answers where the window ends, its top and the size of its letters, and with pages the corner of the room under a short list (`spare`).
function NativeMenuRender.draw(view, width, height, font)
    if not view.open then return end
    assert(font, "a menu requires decoded FFA font tiles")
    local layout = NativeMenuRender.layout(view)
    local left, top, scale = place(view, layout, width, height)
    local size = 8 * scale
    local wide, high = layout.columns * size, layout.rows * size
    Window.frame(font, left, top, layout.columns, layout.rows, scale)
    for _, text in ipairs(layout.texts) do
        assert(font:draw_text(text.text, math.floor(left + text.x * size), math.floor(top + text.y * size), scale))
    end
    for _, drawing in ipairs(layout.icons) do
        assert(font:draw_text("[" .. drawing.icon .. "]", math.floor(left + drawing.x * size), math.floor(top + drawing.y * size), scale))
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
    local line, pointer, rule = layout.underline, layout.pointer, layout.rule
    if rule then Window.rule(font, left + rule.x * size, top + rule.y * size, rule.height * size, scale) end
    if line then Window.underline(font, left + line.x * size, top + line.y * size, line.letters, scale) end
    if pointer then Window.pointer(font, left + pointer.x * size, top + pointer.y * size, scale) end
    local spare = view.pages and { right = left + wide - 1.5 * size, bottom = top + (2 + PAGED_LINES * PITCH - 0.5) * size } or nil
    return { right = left + wide, top = top, scale = scale, spare = spare }
end

return NativeMenuRender
