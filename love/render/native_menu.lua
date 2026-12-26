-- The menus: the game's own, the shop's, the options and the title's list, in one of FFA's windows and its letters. `message` is a
-- refusal or result, `note` is standing state, and `hint` is what the current phase accepts; each is drawn only when its owner
-- supplies it, so a screen with a refusal does not lose its controls. `options` may be the part of a longer list that starts after its
-- `first` of `count` lines, and has a scrollbar then.
local Window = require("love.render.ffa_window")

local NativeMenuRender = {}

local DEFAULT_HINT = "Z SELECT   X CLOSE"
-- The least the window holds, that it does not jump from page to page, and the most letters a line of the screen has.
local COLUMNS, LINES, MOST = 36, 6, 46
-- With page names, which leave room between them.
local PAGED = 40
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
local function value_of(option)
    return option.value and NativeMenuRender.on_glass and BUTTONS[option.value] or option.value
end

-- What the window holds: its size in letters and every text's place in it. Pure, for the test.
function NativeMenuRender.layout(view)
    local columns, icons = view.pages and PAGED or COLUMNS, false
    for _, option in ipairs(view.options) do icons = icons or option.icon ~= nil end
    -- FFA's picture of a thing stands before its name; a page that has one keeps all its names in line.
    local start = icons and 5 or 3
    for _, option in ipairs(view.options) do
        columns = math.max(columns, math.ceil(#option.label + (option.value and #value_of(option) + 2 or 0) + start + 2))
    end
    columns = math.min(columns, MOST)
    local inner, texts, underline, pointer = columns - 4, {}, nil, nil
    local function centred(text, row) texts[#texts + 1] = { text = text, x = (columns - #text) / 2, y = row } end
    if view.pages then
        -- All pages by name, a line under the open one.
        local letters = 0
        for _, page in ipairs(view.pages) do letters = letters + #page end
        local gap, x = (inner - letters) / #view.pages, 2
        for index, page in ipairs(view.pages) do
            texts[#texts + 1] = { text = page, x = x + gap / 2, y = 1.25 }
            if index == view.page then underline = { x = x + gap / 2, y = 1.25, letters = #page } end
            x = x + gap + #page
        end
    else centred(Window.writable(view.heading or view.page_title), 1.25) end
    local drawings = {}
    for index, option in ipairs(view.options) do
        local row = 3.5 + (index - 1) * PITCH
        if option.selected then pointer = { x = 1.75, y = row } end
        if option.icon then drawings[#drawings + 1] = { icon = option.icon, x = 3.5, y = row } end
        texts[#texts + 1] = { text = Window.writable(option.label), x = start, y = row }
        if option.value then
            texts[#texts + 1] = { text = Window.writable(value_of(option)), x = columns - 2 - #value_of(option), y = row }
        end
    end
    local scrollbar
    if view.count and view.count > #view.options then
        -- Between the lines' end and the frame, as tall as the lines.
        local tall = #view.options * PITCH - 0.5
        scrollbar = { x = columns - 1.75, y = 3.5, width = 0.5, height = tall, thumb = 3.5 + tall * view.first / view.count,
            thumb_height = tall * #view.options / view.count }
    end
    local row = 3.5 + math.max(LINES, #view.options) * PITCH + 0.5
    for _, footer in ipairs({ view.message or "", view.note or "", NativeMenuRender.hint(view.hint or DEFAULT_HINT) }) do
        if footer ~= "" then
            for _, line in ipairs(Window.wrap(footer, inner)) do centred(line, row) row = row + 1.25 end
        end
    end
    return { columns = columns, rows = math.ceil(row + 0.75), texts = texts, underline = underline, pointer = pointer, icons = drawings, scrollbar = scrollbar }
end

function NativeMenuRender.draw(view, width, height, font)
    if not view.open then return end
    assert(font, "a menu requires decoded FFA font tiles")
    local layout = NativeMenuRender.layout(view)
    local scale = math.max(1, math.floor(math.min(width / (MOST * 8), height / (20 * 8))))
    local size = 8 * scale
    local wide, high = layout.columns * size, layout.rows * size
    -- `at_side` leaves the picture beside the window in view.
    local left, top = view.at_side and size or math.floor((width - wide) / 2), math.floor((height - high) / 2)
    Window.frame(font, left, top, layout.columns, layout.rows, scale)
    for _, text in ipairs(layout.texts) do
        assert(font:draw_text(text.text, math.floor(left + text.x * size), math.floor(top + text.y * size), scale))
    end
    for _, drawing in ipairs(layout.icons) do
        assert(font:draw_text("[" .. drawing.icon .. "]", math.floor(left + drawing.x * size), math.floor(top + drawing.y * size), scale))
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
    local line, pointer = layout.underline, layout.pointer
    if line then Window.underline(font, left + line.x * size, top + line.y * size, line.letters, scale) end
    if pointer then Window.pointer(font, left + pointer.x * size, top + pointer.y * size, scale) end
end

return NativeMenuRender
