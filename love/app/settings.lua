-- The player's presentation settings, the product's one config owner for them; love/app/options_menu.lua changes them. Persisted as
-- `key=value` lines, which RecompLauncher changes too (recomplauncher.json), in settings.txt in LÖVE's save directory, apart from the game saves.
local Input = require("love.input")

local Settings = {}
Settings.__index = Settings

Settings.PATH = "settings.txt"
Settings.DEFAULTS = { colour_mode = "gb", tilt_shift = true, contact_shadows = true, diorama_base = true, camera_lean = true, ffa_vines = false,
    drawn_fire = false, drawn_spells = false, mana_tree = "ffa", hero = "reimagined", hud = "ffa", hud_vitals_stay = false, hud_experience_stays = false, difficulty = "normal", enemy_returns = true,
    drawn_reach = true, keeps_play = true, checks_updates = true }
-- The settings that are more than a switch, each with its values in the order the menu goes through them.
Settings.CHOICES = { colour_mode = { "gb", "colour" }, mana_tree = { "ffa", "ancient", "hanging" }, hero = { "vanilla", "reimagined", "pip", "voxel", "blocky", "knight", "ninja", "chocobo" }, hud = { "ffa", "minimal" },
    difficulty = { "normal", "expert" } }
-- The four buttons of love/game/bound_buttons.lua: no two of them on one key, nor on one button of a controller, where
-- the first has its own (love/input.lua).
Settings.APART = {}
for _, kind in ipairs({ { "bound_key_", Input.FREE_KEYS, 1 }, { "bound_pad_", Input.FREE_PADS, 2 } }) do
    for index = kind[3], #Input.BOUND do
        local key = kind[1] .. index
        Settings.DEFAULTS[key], Settings.CHOICES[key], Settings.APART[key] = kind[2][index - kind[3] + 1], kind[2], kind[1]
    end
end

local function place_of(key, value)
    for place, choice in ipairs(Settings.CHOICES[key]) do
        if choice == value then return place end
    end
end

local function love_store()
    return {
        read = function(path)
            if not love.filesystem.getInfo(path) then return nil end
            return assert(love.filesystem.read(path))
        end,
        write = function(path, text) return love.filesystem.write(path, text) end,
    }
end

-- A store that keeps settings for this process only: tests, and scene captures that pin a mode.
function Settings.memory_store(text)
    local files = { [Settings.PATH] = text }
    return {
        read = function(path) return files[path] end,
        write = function(path, value)
            files[path] = value
            return true
        end,
    }
end

-- What a choice was called before.
local RENAMED = { hero = { ["2006"] = "pip" } }

-- What a line says, or nil for a value this version does not know.
local function parse_value(key, text)
    text = RENAMED[key] and RENAMED[key][text] or text
    if type(Settings.DEFAULTS[key]) == "boolean" then
        if text == "true" or text == "false" then return text == "true" end
        return nil
    end
    return place_of(key, text) and text or nil
end

-- A store with no settings file yields the defaults. A line this version cannot read is a newer version's: an update that is taken back
-- leaves its settings here, so the game starts without it and writes it back as it was.
function Settings.load(store)
    store = store or ((love and love.filesystem) and love_store() or Settings.memory_store())
    local values, foreign = {}, {}
    for key, value in pairs(Settings.DEFAULTS) do values[key] = value end
    for line in (store.read(Settings.PATH) or ""):gmatch("[^\n]+") do
        -- Up to 0.6.2 a line had a space there.
        local key, text = line:match("^([^%s=]+)%s*[%s=]%s*(%S+)%s*$")
        local value
        if key and Settings.DEFAULTS[key] ~= nil then value = parse_value(key, text) end
        if value ~= nil then values[key] = value else foreign[key or line] = line end
    end
    return setmetatable({ store = store, values = values, foreign = foreign }, Settings)
end

function Settings:get(key)
    local value = self.values[key]
    assert(value ~= nil, "unknown setting " .. tostring(key))
    return value
end

function Settings:encode()
    local keys = {}
    for key in pairs(Settings.DEFAULTS) do keys[#keys + 1] = key end
    table.sort(keys)
    local lines = {}
    for _, key in ipairs(keys) do lines[#lines + 1] = self.foreign[key] or key .. "=" .. tostring(self.values[key]) end
    for key, line in pairs(self.foreign) do
        if Settings.DEFAULTS[key] == nil then lines[#lines + 1] = line end
    end
    return table.concat(lines, "\n") .. "\n"
end

-- Whether another of the settings that keep apart has this value.
function Settings:_taken(key, value)
    for other, kind in pairs(Settings.APART) do
        if other ~= key and kind == Settings.APART[key] and self.values[other] == value then return true end
    end
    return false
end

-- The next value of a setting, or with `back` the one before; it is kept at once.
function Settings:toggle(key, back)
    local value = self:get(key)
    self.foreign[key] = nil
    if type(value) == "boolean" then
        self.values[key] = not value
    else
        local choices = Settings.CHOICES[key]
        repeat
            value = choices[(place_of(key, value) - 1 + (back and -1 or 1)) % #choices + 1]
        until not self:_taken(key, value)
        self.values[key] = value
    end
    assert(self.store.write(Settings.PATH, self:encode()), "could not write " .. Settings.PATH)
    return self.values[key]
end

return Settings
