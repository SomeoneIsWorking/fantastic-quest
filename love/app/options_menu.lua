-- The options menu: pages with one row per presentation setting, changed on the spot, so the game behind it shows the choice at once.
-- The game menu has it as one of its pages (love/game/native_menu.lua); the title screen opens it by itself, and so does Escape where that menu cannot open. While it
-- is open the game stands still. love/app/settings.lua keeps the values, love/render/native_menu.lua draws the panel.
local ButtonNames = require("love.button_names")
local GameUpdate = require("love.app.game_update")
local Input = require("love.input")
local ListWindow = require("love.game.list_window")

local OptionsMenu = {}
OptionsMenu.__index = OptionsMenu

-- A row changes the setting `key`, opens the page `page` or only says a `value`. One that `needs` a value of another setting is there only with it.
-- Those of the `renewal` are there where the game can renew itself; what they say is love/app/game_update.lua's.
OptionsMenu.PAGES = {
    main = { heading = "OPTIONS",
        { key = "difficulty", label = "Difficulty", names = { normal = "Normal", expert = "Expert" } },
        { key = "enemy_returns", label = "Enemies", names = { [false] = "As in FFA", [true] = "Come back" } },
        { key = "drawn_reach", label = "Weapons hit", names = { [false] = "As in FFA", [true] = "As drawn" } },
        { page = "bar", label = "Status bar" },
        { page = "picture", label = "Picture" },
        { page = "world", label = "World" },
        { page = "controls", label = "Controls" },
        { key = "keeps_play", label = "Last seconds for bug reports" },
        { page = "version", label = "New versions", renewal = "page" },
    },
    version = { heading = "NEW VERSIONS",
        { renewal = "offer" },
        { key = "checks_updates", label = "Look at the start" },
        { renewal = "this", label = "This version", value = "" },
    },
    -- love/input.lua's keys.
    controls = { heading = "CONTROLS",
        { label = "Save and load", value = "Escape" },
        { label = "Menu", value = "Enter or M" },
        { label = "Walk", value = "Arrows" },
        { label = "Attack, talk", value = "Z" },
        { label = "Back", value = "X" },
        { label = "Use the item", value = "C" },
        { label = "Cast", value = "V" },
        { label = "Swing the Mattock", value = "S" },
        { label = "Weapon wheel", value = "Hold A" },
        { label = "Magic wheel", value = "Hold D" },
        { label = "Report a bug", value = "F8" },
    },
    bar = { heading = "STATUS BAR",
        { key = "hud", label = "Style", names = { ffa = "FFA's own", minimal = "Minimal" } },
        { key = "hud_vitals_stay", label = "HP and MP", names = { [false] = "Hide when idle", [true] = "Always shown" }, needs = { "hud", "minimal" } },
        { key = "hud_experience_stays", label = "Experience", names = { [false] = "Hide when idle", [true] = "Always shown" }, needs = { "hud", "minimal" } },
    },
    picture = { heading = "PICTURE",
        { key = "colour_mode", label = "Colours", names = { gb = "Game Boy", colour = "Full colour" } },
        { key = "hero", label = "Hero", names = { vanilla = "Vanilla", reimagined = "Reimagined", pip = "Pip", voxel = "Voxel", blocky = "Blocky",
            knight = "Knight", ninja = "Ninja", chocobo = "Chocobo suit" } },
        { key = "tilt_shift", label = "Miniature blur" },
        { key = "contact_shadows", label = "Shadows" },
        { key = "camera_lean", label = "Camera leans" },
    },
    world = { heading = "WORLD",
        { key = "ffa_vines", label = "Vines", names = { [false] = "Twining", [true] = "FFA's own" } },
        { key = "drawn_fire", label = "Fire", names = { [false] = "Burning", [true] = "Drawn" } },
        { key = "drawn_spells", label = "Spells", names = { [false] = "Light", [true] = "FFA's own" } },
        { key = "mana_tree", label = "Mana Tree", names = { ffa = "FFA's own", ancient = "Ancient", hanging = "Hanging" } },
    },
}
local CAPITALS = {}
for _, key in ipairs(Input.FREE_KEYS) do CAPITALS[key] = key:upper() end
for index = 1, #Input.BOUND do
    local rows = OptionsMenu.PAGES.controls
    rows[#rows + 1] = { key = "bound_key_" .. index, label = "Item button " .. index, names = CAPITALS }
end
for index = 1, #Input.BOUND do
    local rows = OptionsMenu.PAGES.controls
    rows[#rows + 1] = { key = "bound_pad_" .. index, label = "Item button " .. index .. ", pad", pad = true }
end
-- The rows the window shows at once.
OptionsMenu.SHOWN = 8
-- The kind of the controller at hand, which gives its buttons their names (love/app/frame_view.lua sets it).
OptionsMenu.pad_kind = "xbox"
local SWITCH = { [true] = "On", [false] = "Off" }
local HINT, PAGE_HINT, READ_HINT, ACT_HINT = "ARROWS CHANGE   X BACK", "Z OPEN   X BACK", "ARROWS MOVE   X BACK", "Z SELECT   X BACK"

-- `update` is a GameUpdate, `playing()` whether a game is going on.
function OptionsMenu.new(update, playing)
    return setmetatable({ open = false, page = "main", cursor = 1, first = 0, update = update or GameUpdate.new(), playing = playing }, OptionsMenu)
end

function OptionsMenu:is_open()
    return self.open
end

function OptionsMenu:toggle()
    self.open, self.page, self.cursor = not self.open, "main", 1
end

function OptionsMenu:show() self.open, self.page, self.cursor = true, "main", 1 end

-- The open page's rows that are there under these settings.
function OptionsMenu:rows(settings)
    local rows = {}
    for _, row in ipairs(OptionsMenu.PAGES[self.page]) do
        if (not row.needs or settings:get(row.needs[1]) == row.needs[2]) and (row.renewal ~= "page" or self.update:state()) then rows[#rows + 1] = row end
    end
    return rows
end

-- Out of a page to the row that opened it, and from the first one out of the menu.
function OptionsMenu:back()
    if self.page == "main" then self.open = false return end
    for index, row in ipairs(OptionsMenu.PAGES.main) do
        if row.page == self.page then self.cursor = index end
    end
    self.page = "main"
end

-- The row with the hand.
function OptionsMenu:row(settings) return self:rows(settings)[self.cursor] end

function OptionsMenu:handle(newly_pressed, settings)
    local rows = self:rows(settings)
    local row, left = rows[self.cursor], Input.pressed(newly_pressed, Input.LEFT)
    if Input.pressed(newly_pressed, Input.MENU) then
        self.open = false
    elseif Input.pressed(newly_pressed, Input.B) then
        self:back()
    elseif Input.pressed(newly_pressed, Input.UP) then
        self.cursor = (self.cursor - 2) % #rows + 1
    elseif Input.pressed(newly_pressed, Input.DOWN) then
        self.cursor = self.cursor % #rows + 1
    elseif Input.pressed(newly_pressed, Input.A) or left or Input.pressed(newly_pressed, Input.RIGHT) then
        if row.key then settings:toggle(row.key, left)
        elseif row.page and not left then self.page, self.cursor = row.page, 1
        elseif row.renewal == "offer" and Input.pressed(newly_pressed, Input.A) then self.update:act(self.playing and self.playing()) end
    end
end

-- How many rows stand above the shown ones.
function OptionsMenu:_first(count)
    self.first = ListWindow.first(self.first, self.cursor, OptionsMenu.SHOWN, count)
    return self.first
end

-- A finger on a line puts the hand there. Answers whether the line does something: opens its page or changes its setting.
function OptionsMenu:touch_line(line, settings)
    local rows = self:rows(settings)
    local place = self:_first(#rows) + line
    local row = rows[place]
    if not row then return false end
    self.cursor = place
    return row.key ~= nil or row.page ~= nil or row.renewal == "offer"
end

-- A finger pushes the list on.
function OptionsMenu:push(lines, settings)
    local count = #self:rows(settings)
    self.first, self.cursor = ListWindow.push(self:_first(count), self.cursor, OptionsMenu.SHOWN, count, lines)
end

-- The buttons a finger has besides the lines: a choice of more than two goes both ways.
function OptionsMenu:actions(settings)
    local row, actions, choices = self:row(settings), {}, 0
    for _ in pairs(row.names or {}) do choices = choices + 1 end
    if row.key and (choices > 2 or row.pad) then actions = { { label = "Previous", key = "left" }, { label = "Next", key = "right" } } end
    actions[#actions + 1] = self.page == "main" and { label = "Close", key = "m", leaves = true } or { label = "Back", key = "x", leaves = true }
    return actions
end

-- A row's words, its value and what is said under the list.
function OptionsMenu:_words(row, settings)
    if row.renewal == "offer" then return self.update:offer() end
    if row.renewal == "this" then return row.label, self.update:state().version end
    if row.pad then return row.label, ButtonNames.of_pad(settings:get(row.key), OptionsMenu.pad_kind) end
    return row.label, row.value or row.key and (row.names or SWITCH)[settings:get(row.key)] or "..."
end

function OptionsMenu:view(settings)
    local rows, options = self:rows(settings), {}
    local first = self:_first(#rows)
    for index = first + 1, math.min(first + OptionsMenu.SHOWN, #rows) do
        local label, value = self:_words(rows[index], settings)
        options[#options + 1] = { label = label, value = value, selected = index == self.cursor }
    end
    local at = rows[self.cursor]
    return { open = self.open, heading = OptionsMenu.PAGES[self.page].heading, options = options, first = first, count = #rows, shows = at.key,
        message = at.renewal == "offer" and select(3, self.update:offer()) or nil,
        hint = at.page and PAGE_HINT or at.renewal == "offer" and ACT_HINT or at.value and READ_HINT or HINT, at_side = true }
end

return OptionsMenu
