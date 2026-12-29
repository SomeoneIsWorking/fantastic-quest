-- The saves as the game menu and the title screen list them: whose they are, how far, and when, the last one first. Read from the store when a list
-- opens and after a save, not every frame, since each save is decoded for it.
local NameEntry = require("love.game.name_entry")

local SaveList = {}

local function row_of(save)
    if not save.available then return { slot = save.slot, available = false, message = save.message, label = "Cannot be read" } end
    local this_year = save.time and os.date("%Y", save.time) == os.date("%Y")
    return { slot = save.slot, available = true, message = save.message,
        label = string.format("%-" .. NameEntry.MAX_LENGTH .. "s LV %d", save.hero or NameEntry.GIVEN[NameEntry.HERO], save.level),
        value = save.time and os.date(this_year and "%d %b %H:%M" or "%d %b %Y", save.time) or nil }
end

function SaveList.read(store)
    local rows = {}
    for index, save in ipairs(store:list()) do rows[index] = row_of(save) end
    return rows
end

return SaveList
