-- A newer version as the player meets it: told on the title page, fetched and started from the options, and nothing of it where the game cannot
-- renew itself.
local GameUpdate = require("love.app.game_update")
local Input = require("love.input")
local OptionsMenu = require("love.app.options_menu")
local Settings = require("love.app.settings")

local Selftest = {}

-- An engine whose state the test sets.
local function engine(state)
    local calls = {}
    local function called(name) return function() calls[name] = (calls[name] or 0) + 1 end end
    return { state = state, calls = calls, getUpdate = function() return state end, getOS = function() return "Android" end,
        checkForUpdate = function(_, quiet) calls[quiet and "quiet" or "loud"] = true end,
        prepareUpdate = called("prepare"), restartForUpdate = called("restart"), confirmStarted = called("confirm") }
end

local function open_page(menu, settings)
    menu:show()
    menu.cursor = #menu:rows(settings)
    menu:handle(Input.A, settings)
    assert(menu.page == "version", "the options have no page for new versions")
end

function Selftest.run()
    local settings = Settings.load(Settings.memory_store(nil))
    local source = OptionsMenu.new(GameUpdate.new({}, "/"))
    for _, row in ipairs(source:rows(settings)) do assert(row.page ~= "version", "a copy that cannot renew itself offers to") end
    assert(not source.update:news())

    local state = { step = "idle", version = "1.0.0", fraction = 0 }
    local system = engine(state)
    local update = GameUpdate.new(system, "/")
    update:start(settings)
    assert(system.calls.quiet, "no question at the start")
    settings:toggle("checks_updates")
    system.calls.quiet = nil
    update:start(settings)
    assert(not system.calls.quiet, "asked although it is switched off")

    for _ = 1, 200 do update:drawn() end
    assert(system.calls.confirm == 1, "a version that works does not say so")

    local playing = true
    local menu = OptionsMenu.new(update, function() return playing end)
    open_page(menu, settings)
    menu:handle(Input.A, settings)
    assert(system.calls.loud, "the player's question is not asked")
    state.step, state.newest = "available", "1.1.0"
    assert(update:news():find("1.1.0", 1, true) and menu:view(settings).options[1].label:find("1.1.0", 1, true), "the new version is not told")
    menu:handle(Input.A, settings)
    assert(system.calls.prepare == 1)
    state.refusal = "its folder cannot be written"
    menu:handle(Input.A, settings)
    assert(system.calls.prepare == 1 and menu:view(settings).message:find(state.refusal, 1, true), "a copy that cannot be replaced does not say why")
    state.step, state.refusal = "ready", nil
    menu:handle(Input.A, settings)
    assert(not system.calls.restart and menu:view(settings).message:find("not saved", 1, true), "a game that is not saved goes without a word")
    menu:handle(Input.A, settings)
    assert(system.calls.restart == 1)
    playing = false
    menu:handle(Input.A, settings)
    assert(system.calls.restart == 2, "asked twice with nothing to lose")
    state.step, state.newest, state.returned_from = "idle", nil, "1.1.0"
    assert(update:news():find("1.1.0", 1, true), "a version that was taken back is not told")
    print("new versions: told, fetched and started from the options; a copy without a package has no such page")
    return true
end

return Selftest
