-- The options menu over the shipping App: before play Escape and the title's own entry open it, its rows change and persist the
-- settings, and the input it takes never reaches what stands behind it.
local App = require("love.app")
local Input = require("love.input")
local OptionsMenu = require("love.app.options_menu")
local Settings = require("love.app.settings")
local TitleScreen = require("love.game.title_screen")

local Selftest = {}

local function press(app, key)
    app:keypressed(key)
    app:update(0)
    app.input:keyreleased(key)
end

function Selftest.run()
    local store, app = Settings.memory_store(nil), App.new()
    app.settings, app.rom_ready = Settings.load(store), true
    app.audio_session = { play_on = function() end }
    app.title_screen:open()

    press(app, "escape")
    assert(app.options_menu:is_open(), "Escape opens the options")
    local met = {}
    local function rows_change()
        for _ = 1, #app.options_menu:rows(app.settings) do
            local row = app.options_menu:rows(app.settings)[app.options_menu.cursor]
            if row.key then
                met[row.key] = true
                local before = app.settings:get(row.key)
                press(app, "right")
                assert(app.settings:get(row.key) ~= before, row.key .. " changes in its row")
                assert(Settings.load(store):get(row.key) == app.settings:get(row.key), row.key .. " persists")
                press(app, "left")
                assert(app.settings:get(row.key) == before, row.key .. " changes back")
                press(app, "z")
                assert(app.settings:get(row.key) ~= before, row.key .. " changes with the button too")
                press(app, "left")
            end
            press(app, "down")
        end
        assert(app.options_menu.cursor == 1, "the cursor wraps round")
        for _, option in ipairs(app.options_menu:view(app.settings).options) do
            assert(type(option.value) == "string", option.label .. " names its value")
        end
    end
    rows_change()
    for index, row in ipairs(OptionsMenu.PAGES.main) do
        if row.page then
            press(app, "left")
            assert(app.options_menu.page == "main", "left opens no page")
            press(app, "z")
            assert(app.options_menu.page == row.page and app.options_menu.cursor == 1, row.label .. " opens its page")
            if row.page == "bar" then
                assert(#app.options_menu:rows(app.settings) == 1, "FFA's own bar always has HP and MP")
                app.settings:toggle("hud")
            end
            rows_change()
            press(app, "x")
            assert(app.options_menu:is_open() and app.options_menu.page == "main" and app.options_menu.cursor == index, "X goes back to the row of the page")
        end
        press(app, "down")
    end
    app.settings:toggle("hud")
    for key in pairs(Settings.DEFAULTS) do assert(met[key] or key == "diorama_base", key .. " stands in no page") end
    assert(app.title_screen.cursor == 1 and not app.title_screen:current_decision(), "the title behind the options takes no input")
    press(app, "x")
    assert(not app.options_menu:is_open(), "X closes the options")

    app.options_menu.page = "controls"
    for _, row in ipairs(app.options_menu:rows(app.settings)) do
        local held = Input.new()
        for word in (row.value or ""):gmatch("%S+") do
            local key = word == "Enter" and "return" or word:lower()
            if #word == 1 or key == "return" then
                held:keypressed(key)
                assert(held.held_buttons ~= 0, row.label .. " names a key the game does not know")
            end
        end
    end
    app.options_menu.page = "main"

    press(app, "up")
    assert(TitleScreen.OPTIONS[app.title_screen.cursor].kind == "options", "the title offers the options last")
    press(app, "z")
    assert(app.options_menu:is_open() and app.title_screen:is_active(), "the title's entry opens the options over it")
    press(app, "escape")
    assert(not app.options_menu:is_open(), "Escape closes the options")
    assert(app.input:consume_frame().newly_pressed_buttons == 0, "no press is left over for the game")

    app.player_menu:open_page(app.player_menu.SYSTEM)
    assert(app.player_menu:handle(Input.A).kind == "options" and app.player_menu:is_open(), "the options are the first of the game menu's system page")
    app:toggle_options()
    press(app, "x")
    assert(app.player_menu:is_open() and app.player_menu.page == app.player_menu.SYSTEM, "X in the options goes back to the menu under them")
    app:toggle_options()
    press(app, "return")
    assert(not app.options_menu:is_open() and not app.player_menu:is_open(), "Enter closes them all")
    return true
end

return Selftest
