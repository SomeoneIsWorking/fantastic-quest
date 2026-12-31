-- The hand on the glass of a phone or tablet: joins the touches LÖVE reports and the buttons on the screen (love/app/touch_controls.lua) to
-- the app, whose keys they press as a hand at the keyboard does.
local BoundButtons = require("love.game.bound_buttons")
local ButtonNames = require("love.button_names")
local Input = require("love.input")
local TouchControls = require("love.app.touch_controls")
local TouchPanel = require("love.app.touch_panel")

local Glass = {}
Glass.__index = Glass

function Glass.new(app)
    local sink = { press = function(key) app:keypressed(key) end, release = function(key) app.input:keyreleased(key) end }
    local controls = TouchControls.new(love ~= nil and love._os == "Android")
    return setmetatable({ app = app, sink = sink, controls = controls, panel = TouchPanel.new(app, controls, sink) }, Glass)
end

-- Whether a window or a talk has the buttons, rather than the hero.
function Glass:in_menus() return TouchPanel.open(self.app) ~= nil end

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

-- The item buttons to show in play: those that hold something.
function Glass:bound()
    local app, shown = self.app, {}
    if not app.inventory then return shown end
    for index = 1, #Input.BOUND do
        if BoundButtons.at(app.inventory, index) then shown[#shown + 1] = index end
    end
    return shown
end

-- The buttons' places, and the width of the screen they lie on.
function Glass:layout()
    local width, height = love.graphics.getDimensions()
    local x, y, wide, high = love.window.getSafeArea()
    return TouchControls.layout(width, height, { x = x, y = y, width = wide, height = high }, self.density or love.window.getNativeDPIScale(), self:bound()), width
end

function Glass:pressed(id, x, y)
    if not self.app.rom_ready then return self.app.rom_setup:open_picker() end
    if self.app.bug_report:touch(x, y) then return end
    if self.controls.shown and self.panel:pressed(id, x, y) then return end
    local layout, width = self:layout()
    self.controls:pressed(id, x, y, layout, width, self.sink)
end

function Glass:moved(id, x, y)
    if not self.app.rom_ready then return end
    self.panel:moved(id, x, y)
    if self.controls:steers(id) then self.controls:moved(id, x, y, (self:layout()), self.sink) end
end

function Glass:released(id)
    self.panel:released(id)
    self.controls:released(id, self.sink)
end

-- The fingers on the glass are gone, whether or not anything said so.
function Glass:let_go()
    self.panel:let_go()
    self.controls:let_go(self.sink)
end

-- Another hand plays.
function Glass:rest()
    self.panel:let_go()
    self.controls:rest(self.sink)
end

return Glass
