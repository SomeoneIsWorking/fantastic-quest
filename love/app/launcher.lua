-- Started by RecompLauncher (plan 0323, `recomplauncher.json`), the game fits in: what it writes goes to the folder the launcher names, the launcher
-- renews it, big picture mode fills the screen, and the first pictures of buttons are those of the controller at hand.
local Launcher = { on = false, folder = nil, usual = nil, fills_screen = false, pad = nil }
Launcher.IDENTITY = "ffa-love2d"
Launcher.SETTINGS = "settings.txt"
-- LÖVE's names of a controller of the kinds the launcher tells apart.
local PADS = { xbox = "xboxone", playstation = "ps5" }
local OWN = "players-own"

-- Called by conf.lua, before the save folder is settled. The words are taken, so that no program the game opens finds them.
function Launcher.hear(system, files)
    local function word(name) return system.takeEnvironmentVariable("RECOMPLAUNCHER" .. name) end
    Launcher.on = word("") == "1"
    local folder, mode, pad = word("_DATA"), word("_MODE"), word("_PAD")
    word("_VERSION")
    if not Launcher.on then return end
    Launcher.fills_screen, Launcher.pad = mode == "bigpicture", PADS[pad]
    if folder and folder ~= "" then
        Launcher.folder, Launcher.usual = folder, files.getAppdataDirectory() .. "/" .. Launcher.IDENTITY
        files.setAppdataDirectory(folder)
    end
end

-- The launcher's folder starts from a copy of the saves and settings the player already has, once: before a ROM was ever kept there. The originals
-- are only read. Answers how many saves came along.
function Launcher.bring_saves(files)
    if not Launcher.folder or files.getInfo("install") or #files.getDirectoryItems("saves") > 0 then return 0 end
    if not files.mountFullPath(Launcher.usual, OWN, "read") then return 0 end
    local found = {}
    for _, name in ipairs(files.getDirectoryItems(OWN .. "/saves")) do found["saves/" .. name] = assert(files.read(OWN .. "/saves/" .. name)) end
    local settings = not files.getInfo(Launcher.SETTINGS) and files.read(OWN .. "/" .. Launcher.SETTINGS)
    files.unmountFullPath(Launcher.usual)
    local count = 0
    if next(found) then assert(files.createDirectory("saves")) end
    for path, bytes in pairs(found) do
        assert(files.write(path, bytes))
        count = count + 1
    end
    -- The launcher reads only the lines with `=`; up to 0.6.2 they had a space.
    if settings then assert(files.write(Launcher.SETTINGS, (settings:gsub("([^%s=]+) +([^%s=]+)", "%1=%2")))) end
    return count
end

return Launcher
