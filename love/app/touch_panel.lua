-- The menus under a finger (plan 0317). A window needs no direction pad and no buttons of play over it: its names and lines are touched themselves, a
-- long list is pushed, and what else can be done stands in the window as buttons (`actions`, which each menu's rules name and
-- love/render/native_menu.lua places). A talk goes on wherever it is touched.
local Diorama = require("love.render.diorama")
local LevelUp = require("love.game.level_up")
local LevelUpRender = require("love.render.level_up")
local MessageRender = require("love.render.message")
local NameEntryRender = require("love.render.name_entry")
local NativeMenuRender = require("love.render.native_menu")
local TitleArtRender = require("love.render.title_art")

local TouchPanel = {}
TouchPanel.__index = TouchPanel

-- `controls` (love/app/touch_controls.lua) holds the keys, `sink` takes them.
function TouchPanel.new(app, controls, sink)
    return setmetatable({ app = app, controls = controls, sink = sink, fingers = {} }, TouchPanel)
end

-- Which window has the buttons, the one on top first; nil while they are the hero's.
function TouchPanel.open(app)
    if app.options_menu:is_open() then return "options" end
    if app.name_entry then return "names" end
    if not app.simulation then return "title" end
    if app.shop_window:view().open then return "shop" end
    if app.message_controller:is_active() then return "talk" end
    if app.level_up and app.level_up:is_active() then return "level" end
    if app.player_menu and app.player_menu:is_open() then return "menu" end
    if app.map_overview then return "map" end
    return nil
end

-- The menus' rules under one name each, `push`, `touch` and `actions`, and what they show.
local function seen(app, view, owner, settings)
    if app.glass.controls.shown and view.open then view.actions = owner:actions(settings) end
    return view, owner
end

function TouchPanel.options(app) return seen(app, app.options_menu:view(app.settings), app.options_menu, app.settings) end

function TouchPanel.menu(app)
    local menu, inventory = app.player_menu, app.inventory
    local view = seen(app, menu:view(inventory.item_definitions, inventory.spell_definitions, inventory.equipment_definitions), menu)
    local asks = view.actions and menu:asks()
    if asks then view.message = asks[1] end
    return view, menu
end

function TouchPanel.shop(app) return seen(app, app.shop_window:view(), app.shop_window) end
function TouchPanel.title(app) return seen(app, app.title_screen:view(), app.title_screen) end

local LISTS = { options = TouchPanel.options, menu = TouchPanel.menu, shop = TouchPanel.shop, title = TouchPanel.title }

-- What lies under a point: { what, number, key }, empty beside everything; nil when no window is open. `high` is a line's height.
function TouchPanel:_under(x, y)
    local app, width, height = self.app, love.graphics.getDimensions()
    local open = TouchPanel.open(app)
    if not open then return nil end
    if LISTS[open] then
        local view = LISTS[open](app)
        local render = open == "title" and view.art and TitleArtRender or NativeMenuRender
        local what, number, high = render.at(view, width, height, x, y)
        return { open = open, what = what, number = number, high = high, long = view.count and view.count > #view.options,
            key = what == "action" and view.actions[number].key or nil }
    end
    if open == "names" then
        if NameEntryRender.on_erase(width, height, x, y) then return { open = open, key = "x" } end
        local column, row = NameEntryRender.at(app.name_entry:view(), width, height, x, y)
        return { open = open, what = column and "letter", column = column, row = row }
    end
    local index
    if open == "talk" then
        local view = app.message_controller:view()
        if not view.choice then return { open = open, key = "z" } end
        index = MessageRender.at(view, width, height, Diorama.hero_height(), x, y)
    elseif open == "level" then
        local phase = app.level_up.phase
        if phase ~= LevelUp.SELECT and phase ~= LevelUp.CONFIRM then return { open = open, key = "z" } end
        index = LevelUpRender.at(phase == LevelUp.CONFIRM, width, height, x, y)
    else return { open = open, key = "z" } end
    return { open = open, what = index and "answer", number = index }
end

function TouchPanel:_press(key)
    self.sink.press(key)
    self.sink.release(key)
end

function TouchPanel:_tap(place)
    local app, chosen = self.app, false
    if place.what == "letter" then return app.name_entry:tap(place.column, place.row) end
    if place.what == "answer" then chosen = (place.open == "talk" and app.message_controller or app.level_up):point(place.number)
    elseif place.what == "page" then chosen = app.player_menu:touch_page(place.number)
    elseif place.what == "line" then
        local _, owner = LISTS[place.open](app)
        chosen = owner:touch_line(place.number, app.settings)
    end
    if chosen then self:_press("z") end
end

-- A finger comes down. False when no window is open. A button is held as long as the finger; the rest is taken when it lifts, that a push of a list touches nothing.
function TouchPanel:pressed(id, x, y)
    local place = self:_under(x, y)
    if not place then return false end
    if place.key then self.controls:hold(id, place.key, self.sink)
    else self.fingers[id] = { x = x, y = y, place = place } end
    return true
end

function TouchPanel:moved(id, _, y)
    local finger = self.fingers[id]
    if not finger then return end
    local place = finger.place
    if not place.long or place.what ~= "line" or TouchPanel.open(self.app) ~= place.open then return end
    local far = (finger.y - y) / place.high
    local lines = far > 0 and math.floor(far) or math.ceil(far)
    if lines == 0 then return end
    finger.y, finger.pushed = finger.y - lines * place.high, true
    local _, owner = LISTS[place.open](self.app)
    owner:push(lines, self.app.settings)
end

function TouchPanel:released(id)
    local finger = self.fingers[id]
    if not finger then return end
    self.fingers[id] = nil
    if finger.pushed then return end
    -- What stood there may have gone in the meantime.
    local now, place = self:_under(finger.x, finger.y), finger.place
    if now and now.open == place.open and now.what == place.what and now.number == place.number and now.row == place.row and now.column == place.column then self:_tap(now) end
end

function TouchPanel:let_go() self.fingers = {} end

return TouchPanel
