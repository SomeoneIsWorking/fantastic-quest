-- What a player of RecompLauncher would notice: saves missing there, their own touched, a setting of the launcher's page that does nothing.
local Launcher = require("love.app.launcher")
local Settings = require("love.app.settings")

local Selftest = {}

-- A disk of whole paths; the save folder is the one under `appdata`.
local function disk(appdata, contents)
    local files = { contents = contents, appdata = appdata }
    local function whole(path)
        if files.mounted and path:sub(1, #files.at) == files.at then return files.mounted .. path:sub(#files.at + 1) end
        return files.appdata .. "/ffa-love2d/" .. path
    end
    function files.getAppdataDirectory() return files.appdata end
    function files.setAppdataDirectory(path) files.appdata = path end
    function files.mountFullPath(path, at) files.mounted, files.at = path, at return true end
    function files.unmountFullPath() files.mounted = nil return true end
    function files.createDirectory() return true end
    function files.read(path) return contents[whole(path)] end
    function files.write(path, bytes) contents[whole(path)] = bytes return true end
    function files.getDirectoryItems(path)
        local names, folder = {}, whole(path) .. "/"
        for name in pairs(contents) do
            if name:sub(1, #folder) == folder then names[#names + 1] = name:sub(#folder + 1) end
        end
        return names
    end
    function files.getInfo(path) return (contents[whole(path)] or #files.getDirectoryItems(path) > 0) and {} or nil end
    return files
end

local function start(files, words)
    Launcher.on, Launcher.folder, Launcher.usual, Launcher.fills_screen, Launcher.pad = false, nil, nil, false, nil
    Launcher.hear({ takeEnvironmentVariable = function(name)
        local value = words[name]
        words[name] = nil
        return value
    end }, files)
    return Launcher.bring_saves(files)
end

local function launched(more)
    local words = { RECOMPLAUNCHER = "1", RECOMPLAUNCHER_VERSION = "0.95", RECOMPLAUNCHER_DATA = "/launcher", RECOMPLAUNCHER_MODE = "desktop" }
    for name, value in pairs(more or {}) do words[name] = value end
    return words
end

local function check_saves()
    local own = { ["/home/ffa-love2d/saves/1a"] = "one", ["/home/ffa-love2d/saves/2b"] = "two", ["/home/ffa-love2d/settings.txt"] = "hud minimal\n" }
    local files = disk("/home", own)
    assert(start(files, {}) == 0 and files.appdata == "/home", "without the launcher the saves lie elsewhere")
    local words = launched()
    assert(start(files, words) == 2, "the player's saves are missing in the launcher")
    assert(next(words) == nil, "a program the game opens takes itself for the launcher's")
    assert(own["/launcher/ffa-love2d/saves/2b"] == "two" and own["/launcher/ffa-love2d/settings.txt"] == "hud=minimal\n",
        "a save or the settings stayed behind, or the launcher's page cannot read them")
    assert(own["/home/ffa-love2d/saves/1a"] == "one", "the player's own save is gone")

    -- From then on the launcher's folder is its own.
    own["/launcher/ffa-love2d/saves/1a"] = "further"
    files.appdata = "/home"
    assert(start(files, launched()) == 0 and own["/launcher/ffa-love2d/saves/1a"] == "further", "an old save replaces the one played on")
    own["/launcher/ffa-love2d/saves/1a"], own["/launcher/ffa-love2d/saves/2b"], own["/launcher/ffa-love2d/install/rom"] = nil, nil, "rom"
    files.appdata = "/home"
    assert(start(files, launched()) == 0, "saves deleted in the launcher come back")

    -- What was set on the launcher's page before the first start counts.
    local set = { ["/home/ffa-love2d/settings.txt"] = "hud minimal\n", ["/launcher/ffa-love2d/settings.txt"] = "hud=ffa\n" }
    start(disk("/home", set), launched())
    assert(set["/launcher/ffa-love2d/settings.txt"] == "hud=ffa\n", "a setting of the launcher's page is lost")
end

-- Every choice on the launcher's page is one the game knows, and none of a listed setting is missing.
local function check_page()
    local file = assert(io.open("recomplauncher.json", "rb"))
    local text = file:read("*a")
    file:close()
    local offered = {}
    for key, value in text:gmatch('"set": { "([%w_]+)": "([%w_]+)" }') do
        assert(tostring(Settings.load(Settings.memory_store(key .. "=" .. value .. "\n")):get(key)) == value, key .. " cannot be " .. value)
        offered[key] = (offered[key] or 0) + 1
    end
    for key, count in pairs(offered) do assert(count == #(Settings.CHOICES[key] or { true, false }), "the launcher's page lacks a choice of " .. key) end
    for key, value in text:gmatch('"defaults": { "([%w_]+)": "([%w_]+)"') do
        assert(tostring(Settings.DEFAULTS[key]) == value, "the launcher's page shows another " .. key .. " than the game starts with")
    end
    assert(next(offered), "the launcher's page has no settings")
end

function Selftest.run()
    check_saves()
    assert(start(disk("/home", {}), launched({ RECOMPLAUNCHER_MODE = "bigpicture", RECOMPLAUNCHER_PAD = "playstation" })) == 0)
    assert(Launcher.fills_screen and Launcher.pad == "ps5", "big picture mode starts in a window or with another controller's buttons")
    start(disk("/home", {}), {})
    check_page()
    return true
end

return Selftest
