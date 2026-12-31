-- The hand on the glass of a phone or tablet: joins the touches LÖVE reports and the buttons on the screen (love/app/touch_controls.lua) to
-- the app, whose keys they press as a hand at the keyboard does.
local BoundButtons = require("love.game.bound_buttons")
local ButtonNames = require("love.button_names")
local Input = require("love.input")
local NativeMenu = require("love.game.native_menu")
local NameEntryRender = require("love.render.name_entry")
local NativeMenuRender = require("love.render.native_menu")
local TouchControls = require("love.app.touch_controls")

local Glass = {}
Glass.__index = Glass

function Glass.new(app)
    local sink = { press = function(key) app:keypressed(key) end, release = function(key) app.input:keyreleased(key) end }
    return setmetatable({ app = app, sink = sink, controls = TouchControls.new(love ~= nil and love._os == "Android") }, Glass)
end

-- Whether a window or a talk has the buttons, rather than the hero.
function Glass:in_menus()
    local app = self.app
    return not app.simulation or app.options_menu:is_open() or app.player_menu:is_open() or app.level_up:is_active() or app.name_entry ~= nil
        or app.message_controller:is_active() or app.shop_window:view().open == true
end

-- Whether the menu shows the items.
function Glass:over_items()
    local menu = self.app.player_menu
    return menu ~= nil and menu:is_open() and menu.page == NativeMenu.ITEMS and not menu.at_tabs
end

-- The hand that plays, as love/button_names.lua knows it: nil at the keyboard, a controller's kind, or the glass. main.lua keeps `on_pad`, and
-- `pad_type`, LÖVE's name of the controller's type.
function Glass:hand()
    return self.controls.shown and ButtonNames.GLASS or self.on_pad and ButtonNames.kind(self.pad_type) or nil
end

function Glass:at_pad(joystick)
    self.on_pad, self.pad_type = true, joystick and joystick:getGamepadType() or nil
end

-- What the four item buttons are called for the hand that plays; on the glass they bear their numbers.
function Glass:bound_names()
    if self.controls.shown then return { "1", "2", "3", "4" } end
    local hand = self:hand()
    return self.app.input:bound_names(hand and function(button) return ButtonNames.of_pad(button, hand) end)
end

-- The item buttons to show: all where the menu can put something on them, in play those that hold something.
function Glass:bound()
    local app, shown = self.app, {}
    local menu = app.player_menu
    local all = menu ~= nil and menu:bindable() and not app.options_menu:is_open()
    if not all and (self:in_menus() or not app.inventory) then return shown end
    for index = 1, #Input.BOUND do
        if all or BoundButtons.at(app.inventory, index) then shown[#shown + 1] = index end
    end
    return shown
end

-- The buttons' places, and the width of the screen they lie on.
function Glass:layout()
    local width, height = love.graphics.getDimensions()
    local x, y, wide, high = love.window.getSafeArea()
    return TouchControls.layout(width, height, { x = x, y = y, width = wide, height = high }, love.window.getNativeDPIScale(), self:in_menus(), self:over_items(), self:bound()), width
end

-- A finger on the game's menu or the options opens a page or puts the hand on a line, and where the hand is it chooses. False beside them.
function Glass:touch_menu(x, y)
    local app = self.app
    local options, menu = app.options_menu:is_open(), app.player_menu ~= nil and app.player_menu:is_open()
    if not options and not menu then return false end
    local inventory, view = app.inventory, nil
    if options then view = app.options_menu:view(app.settings)
    else view = app.player_menu:view(inventory.item_definitions, inventory.spell_definitions, inventory.equipment_definitions) end
    local width, height = love.graphics.getDimensions()
    local what, number = NativeMenuRender.at(view, width, height, x, y)
    if not what then return false end
    local there = false
    if what == "page" then there = app.player_menu:touch_page(number)
    elseif options then there = app.options_menu:touch_line(number, app.settings)
    else there = app.player_menu:touch_line(number) end
    if there then
        self.sink.press("z")
        self.sink.release("z")
    end
    return true
end

function Glass:pressed(id, x, y)
    if not self.app.rom_ready then return self.app.rom_setup:open_picker() end
    if self.app.bug_report:touch(x, y) then return end
    local entry = self.controls.shown and self.app.name_entry
    if entry then
        local width, height = love.graphics.getDimensions()
        local column, row = NameEntryRender.at(entry:view(), width, height, x, y)
        if column then return entry:tap(column, row) end
    end
    local layout, width = self:layout()
    local beside = not TouchControls.button_at(x, y, layout) and not TouchControls.on_pad(x, y, layout)
    if self.controls.shown and beside and self:touch_menu(x, y) then return end
    self.controls:pressed(id, x, y, layout, width, self.sink)
end

function Glass:moved(id, x, y)
    if self.app.rom_ready then self.controls:moved(id, x, y, self:layout(), self.sink) end
end

function Glass:released(id) self.controls:released(id, self.sink) end

-- The fingers on the glass are gone, whether or not anything said so.
function Glass:let_go() self.controls:let_go(self.sink) end

-- Another hand plays.
function Glass:rest() self.controls:rest(self.sink) end

return Glass
