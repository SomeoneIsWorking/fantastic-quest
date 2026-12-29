-- The saves on disk, as many as the player likes: each is a number with two files that are written in turn, so that a write which fails leaves the other.
local SaveCodec = require("love.game.save_codec")

local SaveStore = {}
SaveStore.__index = SaveStore

local function failure(message)
    return { ok = false, error = message }
end

local function valid_slot(slot)
    return type(slot) == "number" and slot == math.floor(slot) and slot >= 1
end

local function default_filesystem()
    return {
        create_directory = function(_, path) return love.filesystem.createDirectory(path) end,
        read = function(_, path) return love.filesystem.read(path) end,
        write = function(_, path, bytes) return love.filesystem.write(path, bytes) end,
        exists = function(_, path) return love.filesystem.getInfo(path) ~= nil end,
        list = function(_, path) return love.filesystem.getDirectoryItems(path) end,
        time = function(_, path) return (love.filesystem.getInfo(path) or {}).modtime end,
    }
end

function SaveStore.new(filesystem)
    return setmetatable({ filesystem = filesystem or default_filesystem(), unavailable_error = nil }, SaveStore)
end

function SaveStore.unavailable()
    return setmetatable({ filesystem = nil, unavailable_error = "private save storage requires LÖVE filesystem" }, SaveStore)
end

function SaveStore:_path(slot, revision)
    return string.format("saves/ffa-love-slot-%d-%s.save", slot, revision)
end

function SaveStore:_read_revision(slot, revision)
    local path = self:_path(slot, revision)
    if not self.filesystem:exists(path) then
        return { state = "empty", path = path }
    end
    local bytes, read_error = self.filesystem:read(path)
    if not bytes then
        return { state = "invalid", path = path, error = read_error or "save could not be read" }
    end
    local decoded = SaveCodec.decode(bytes)
    if not decoded.ok then
        return { state = "invalid", path = path, error = decoded.error }
    end
    return { state = "valid", path = path, generation = decoded.generation, snapshot = decoded.snapshot }
end

function SaveStore:_revisions(slot)
    return { self:_read_revision(slot, "a"), self:_read_revision(slot, "b") }
end

function SaveStore:_latest(slot)
    local latest
    local invalid = 0
    local revisions = self:_revisions(slot)
    for _, revision in ipairs(revisions) do
        if revision.state == "valid" and (not latest or revision.generation > latest.generation) then
            latest = revision
        elseif revision.state == "invalid" then
            invalid = invalid + 1
        end
    end
    return latest, invalid, revisions
end

function SaveStore:save(slot, snapshot)
    if self.unavailable_error then
        return failure(self.unavailable_error)
    end
    if not valid_slot(slot) then
        return failure("a save has a whole number from 1 up")
    end
    local latest = self:_latest(slot)
    local generation = latest and latest.generation + 1 or 1
    local revision = latest and (latest.path:sub(-6, -6) == "a" and "b" or "a") or "a"
    local encoded = SaveCodec.encode(snapshot, generation)
    if not encoded.ok then
        return encoded
    end
    local made_directory, directory_error = self.filesystem:create_directory("saves")
    if made_directory == false then
        return failure(directory_error or "save directory could not be created")
    end
    local path = self:_path(slot, revision)
    local written, write_error = self.filesystem:write(path, encoded.bytes)
    if not written then
        return failure(write_error or ("save could not be written: " .. path))
    end
    local verified = self:_read_revision(slot, revision)
    if verified.state ~= "valid" or verified.generation ~= generation then
        return failure("save write verification failed: " .. path)
    end
    return { ok = true, slot = slot, generation = generation, path = path, bytes = #encoded.bytes }
end

function SaveStore:load(slot)
    if self.unavailable_error then
        return failure(self.unavailable_error)
    end
    if not valid_slot(slot) then
        return failure("a save has a whole number from 1 up")
    end
    local latest, invalid = self:_latest(slot)
    if latest then
        return { ok = true, slot = slot, generation = latest.generation, snapshot = latest.snapshot }
    end
    if invalid > 0 then
        return failure(string.format("save %d cannot be read", slot))
    end
    return failure("there is no save " .. slot)
end

function SaveStore:inspect(slot)
    if self.unavailable_error then
        return { ok = false, available = false, state = "unavailable", slot = slot,
            message = self.unavailable_error }
    end
    if not valid_slot(slot) then
        return { ok = false, available = false, state = "invalid", slot = slot,
            message = "a save has a whole number from 1 up" }
    end
    local latest, invalid = self:_latest(slot)
    if latest then
        return { ok = true, available = true, state = "available", slot = slot,
            generation = latest.generation, time = self.filesystem.time and self.filesystem:time(latest.path) or nil, level = latest.snapshot.progression.level,
            hero = latest.snapshot.resume and latest.snapshot.resume.hero or nil, message = "Load save " .. slot }
    end
    if invalid > 0 then
        return { ok = false, available = false, state = "invalid", slot = slot,
            message = "Save " .. slot .. " cannot be read" }
    end
    return { ok = true, available = false, state = "empty", slot = slot,
        message = "There is no save " .. slot }
end

function SaveStore:_numbers()
    local met, numbers = {}, {}
    if self.unavailable_error then return numbers end
    for _, name in ipairs(self.filesystem:list("saves")) do
        local number = tonumber(name:match("^ffa%-love%-slot%-(%d+)%-[ab]%.save$"))
        if number and number >= 1 and not met[number] then met[number], numbers[#numbers + 1] = true, number end
    end
    table.sort(numbers)
    return numbers
end

-- Every save there is as `inspect` answers it, the last written first.
function SaveStore:list()
    local saves = {}
    for index, number in ipairs(self:_numbers()) do saves[index] = self:inspect(number) end
    table.sort(saves, function(one, other)
        local first, second = one.time or 0, other.time or 0
        if first ~= second then return first > second end
        return one.slot > other.slot
    end)
    return saves
end

-- The number a new save takes.
function SaveStore:free()
    local numbers = self:_numbers()
    return (numbers[#numbers] or 0) + 1
end

return SaveStore
