-- The game's newer versions (plan 0298): asks for one at the start, once a day, and fetches it when the player says so. The engine does the
-- work and proves what it fetches (love.system.checkForUpdate and the calls beside it); only a package has them, so a copy run from its source
-- has none of this. The options show it on a page of their own (love/app/options_menu.lua), the title page in the line at its foot.
local Launcher = require("love.app.launcher")

local GameUpdate = {}
GameUpdate.__index = GameUpdate
-- This many pictures in, the game works, and the version before it may go.
GameUpdate.WORKS_AFTER = 50

local AGAIN = "What was not saved is lost. Once more restarts the game."

-- `system` is love.system or a stand-in, `folder` where the day of the last question is kept.
function GameUpdate.new(system, folder)
    return setmetatable({ system = system, folder = folder, pictures = 0 }, GameUpdate)
end

-- RecompLauncher renews what it installed.
function GameUpdate.of_engine()
    return GameUpdate.new(love and not Launcher.on and love.system or nil, love and love.filesystem and love.filesystem.getSaveDirectory())
end

-- What the engine knows, or nil where the game cannot renew itself.
function GameUpdate:state()
    return self.system and self.system.getUpdate and self.system.getUpdate() or nil
end

function GameUpdate:start(settings)
    if self:state() and settings:get("checks_updates") then self.system.checkForUpdate(self.folder, true) end
end

function GameUpdate:drawn()
    if self.pictures == GameUpdate.WORKS_AFTER then return end
    self.pictures = self.pictures + 1
    if self.pictures == GameUpdate.WORKS_AFTER and self:state() then self.system.confirmStarted() end
end

-- The line at the foot of the title page, or nil.
function GameUpdate:news()
    local state = self:state()
    if not state then return nil end
    if state.returned_from then return "VERSION " .. state.returned_from .. " DID NOT START" end
    if state.step == "available" then return "VERSION " .. state.newest .. " IS OUT: SEE OPTIONS" end
    if state.step == "downloading" or state.step == "preparing" then return "GETTING VERSION " .. state.newest end
    if state.step == "ready" then return "VERSION " .. state.newest .. " IS READY: SEE OPTIONS" end
end

-- What the page offers: the words of its line, its value, and what is said under it.
function GameUpdate:offer()
    local state = self:state()
    local step = state.step
    if step == "checking" then return "Looking", "..." end
    if step == "current" then return "Look again", "", "This is the newest version." end
    if step == "available" then
        if state.refusal then return "Version " .. state.newest, "Is out", "Not from here: " .. state.refusal .. "." end
        return "Get version " .. state.newest, "", state.notes and state.notes:match("^[^\n]+")
    end
    if step == "downloading" then return "Getting " .. state.newest, ("%d of 100"):format(math.floor(state.fraction * 100)) end
    if step == "preparing" then return "Trying it out", "..." end
    if step == "ready" then return "Restart into " .. state.newest, "", self.asked and AGAIN or "Saves and settings stay." end
    if step == "failed" then return "Try again", "", "It did not work: " .. (state.error or "no answer") end
    return "Look for a new version", "", state.returned_from and "Version " .. state.returned_from .. " did not start. This one is back." or nil
end

-- The player's word on that line. `playing` asks once more before what is not saved goes.
function GameUpdate:act(playing)
    local state = self:state()
    local step, asked = state.step, self.asked
    self.asked = nil
    if step == "available" or step == "failed" and state.newest then
        if not state.refusal then self.system.prepareUpdate() end
    elseif step == "ready" then
        if playing and not asked then self.asked = true return end
        self.system.restartForUpdate()
        -- Android closes the game itself, once the player said yes to it there.
        if self.system.getOS() ~= "Android" then love.event.quit(0) end
    elseif step == "idle" or step == "current" or step == "failed" then
        self.system.checkForUpdate(self.folder, false)
    end
end

return GameUpdate
