-- What the game menu (love/game/native_menu.lua) shows besides the bag: the saves, the options and whether someone is with the hero.
local Follower = require("love.app.follower")
local OptionsMenu = require("love.app.options_menu")
local SaveList = require("love.game.save_list")

local MenuSeams = {}

function MenuSeams.of(app)
    return { options = OptionsMenu.new(app.options_menu.update, function() return true end), settings = function() return app.settings end, saves = function() return SaveList.read(app.save_controller.store) end,
        companion = function() return Follower.current(app) ~= nil end }
end

return MenuSeams
