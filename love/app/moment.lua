-- The very moment of play as a file, for a phone that ends the game while the player is elsewhere (plan 0316). It lies apart from the
-- saves and holds the live session itself (love/live_state.lua): the hero in mid-step, a script half said, a boss half beaten. What
-- every start makes anew is only named in it: the code, what is decoded from the ROM, the screens around the game.
local LiveState = require("love.live_state")

local Moment = {}
Moment.__index = Moment

Moment.PATH, Moment.TRIES = "moment/left.bin", "moment/tries"
-- So often a start may try the same moment: one that ends the game each time must not keep the player out.
Moment.MOST_TRIES = 2
-- After so many frames a start is taken to have worked.
Moment.SETTLED = 600

-- The App's own fields that belong to the start and not to the session.
local APART = {}
for name in ([[filesystem rom_path rom_bytes rom_ready rom_setup hud_font status_hud title_art settings options_menu colours input glass
    play_recorder bug_report save_controller title_screen control camera_lean audio_session world_maps player_poses behavior_table
    projectile_definitions attack_animations item_tables progression_tables error_message moment]]):gmatch("%S+") do APART[name] = true end
-- What a session decodes for itself each time it begins, whole.
local DECODED = { "room_session/npcs", "room_session/scripts_by_map", "room_session/chest_assets", "room_session/spawns/rows", "shop_window/vendors" }
local WHOLE = { "projectile_definitions", "attack_animations", "item_tables", "progression_tables", "behavior_table", "player_poses" }

local function step(at, word)
    if word:sub(1, 1) == "#" then return at[tonumber(word:sub(2))] end
    if word:sub(1, 1) == "^" then return (select(2, debug.getupvalue(at, tonumber(word:sub(2))))) end
    return at[word]
end

-- What a path such as "world_maps/maps/#0/world" leads to.
local function follow(from, path)
    for word in path:gmatch("[^/]+") do
        if from == nil then return nil end
        from = step(from, word)
    end
    return from
end

local function word_of(key)
    if type(key) == "number" then return "#" .. ("%.17g"):format(key) end
    if type(key) == "string" and key ~= "" and not key:find("[/#^]") then return key end
end

local function is_named(value)
    local kind = type(value)
    return kind == "table" or kind == "function" or kind == "userdata" or kind == "thread" or kind == "cdata"
end

-- Names of things, each by the thing it hangs on and the word that leads from there, which takes far less room than whole paths.
local Names = {}
Names.__index = Names

function Names.new() return setmetatable({ from = {}, word = {} }, Names) end
function Names:put(value, path) self.from[value], self.word[value] = false, path end
function Names:has(value) return self.word[value] ~= nil end

function Names:of(value)
    local path, from = self.word[value], self.from[value]
    while from do path, from = self.word[from] .. "/" .. path, self.from[from] end
    return path
end

-- Names `root` and all it leads to that has no name yet; into functions only with `closures`.
function Names:put_all(root, path, closures)
    if not is_named(root) or self:has(root) then return end
    self:put(root, path)
    local queue, head = { root }, 1
    while queue[head] do
        local at = queue[head]
        head = head + 1
        local function add(word, value)
            if not word or not is_named(value) or self:has(value) then return end
            self.from[value], self.word[value] = at, word
            queue[#queue + 1] = value
        end
        if type(at) == "table" then
            for key, value in next, at do add(word_of(key), value) end
        elseif type(at) == "function" and closures and debug.getinfo(at, "S").what ~= "C" then
            for index = 1, 255 do
                local name, value = debug.getupvalue(at, index)
                if not name then break end
                add("^" .. index, value)
            end
        end
    end
end

-- Names what `whole` holds, one step deep.
function Names:put_fields(whole, path)
    for name, value in pairs(whole) do if is_named(value) and not self:has(value) then self:put(value, path .. "/" .. word_of(name)) end end
end

-- `storage` has read, write (whole or not at all) and remove; `version` is the running game's.
function Moment.new(app, version, storage)
    local self = setmetatable({ app = app, version = version, storage = storage, code = Names.new(), known = {} }, Moment)
    -- The engine calls the game, so its own code leads to the App and through it to the session, which is not code.
    self.code:put(app, "app:")
    self:_name_code()
    return self
end

-- The modules loaded since the last time, before a session can hide in one of them.
function Moment:_name_code()
    for name, module in pairs(package.loaded) do
        if not self.known[name] then
            self.known[name] = true
            self.code:put_all(module, "code:" .. name:gsub("/", "."), name:match("^love%.") ~= nil)
        end
    end
end

-- The names of this session's decoded data, and of the world as every start has it.
function Moment:_names()
    local app = self.app
    if self.named_for == app.room_session then return self.names end
    local names = Names.new()
    names:put(app, "app:")
    for _, path in ipairs(WHOLE) do if app[path] then names:put_all(app[path], "app:" .. path) end end
    for _, path in ipairs(DECODED) do
        local value = follow(app, path)
        if value then names:put_all(value, "app:" .. path) end
    end
    for name in pairs(APART) do if app[name] and not names:has(app[name]) then names:put(app[name], "app:" .. name) end end
    names:put(app.options_menu.update, "app:options_menu/update")
    for map, entry in pairs(app.world_maps.maps) do
        local path = "app:world_maps/maps/#" .. map
        names:put(entry, path)
        names:put_fields(entry, path)
        for index, stage in ipairs(entry.world.stages or {}) do
            names:put(stage, path .. "/world/stages/#" .. index)
            names:put_fields(stage.pools or {}, path .. "/world/stages/#" .. index .. "/pools")
        end
        for _, part in ipairs({ "collision", "room_art_runtime/base" }) do
            local whole = follow(entry, part)
            if whole then
                names:put(whole, path .. "/" .. part)
                names:put_fields(whole, path .. "/" .. part)
                names:put_fields(whole.rooms or {}, path .. "/" .. part .. "/rooms")
            end
        end
    end
    self.names, self.named_for = names, app.room_session
    return names
end

-- What play changes in the world of the map the hero is on.
local function world_state(app)
    local entry = app.world_maps:entry(app.world_map)
    local state = { map = app.world_map, closed = entry.world.closed, fallen = {}, art = nil }
    for index, stage in ipairs(entry.world.stages or {}) do state.fallen[index] = stage.fallen end
    local art = entry.room_art_runtime
    if art then state.art = { rooms = art.rooms, view = art.view, version = art.version, mutations = art.mutations } end
    return state
end

local function put_world(app, state)
    local entry = app.world_maps:entry(state.map)
    entry.world.closed = state.closed
    for index, stage in ipairs(entry.world.stages or {}) do stage.fallen = state.fallen[index] end
    for name, value in pairs(state.art or {}) do entry.room_art_runtime[name] = value end
end

-- The session as bytes, or nil and what stood in the way. Buttons that are down now are nobody's when the player comes back.
function Moment:bytes()
    local app = self.app
    self:_name_code()
    local names, code = self:_names(), self.code
    local fields = {}
    for name, value in pairs(app) do if not APART[name] then fields[name] = value end end
    local options = app.options_menu
    local bytes, problem = LiveState.write({ fields = fields, world = world_state(app),
        options = { open = options.open, page = options.page, cursor = options.cursor },
        sound = app.audio_session:place(), report = app.bug_report:is_open() and app.bug_report.form.words or nil }, function(value) return names:of(value) or code:of(value) end)
    if not bytes then return nil, problem end
    return self.version .. "\n" .. #bytes .. "\n" .. bytes
end

-- The file of the running game, in the folder of its saves. It is written beside the last one and then takes its place.
function Moment.of_engine(app)
    local files = love.filesystem
    local folder = files.getSaveDirectory() .. "/"
    local version = (files.read("pyproject.toml") or ""):match('\nversion = "([^"]+)"') or "?"
    return Moment.new(app, version, {
        read = function(_, path) return files.getInfo(path) and files.read(path) or nil end,
        write = function(_, path, bytes)
            files.createDirectory(path:match("^(.*)/"))
            local written, problem = files.write(path .. ".new", bytes)
            if not written then return nil, problem end
            return os.rename(folder .. path .. ".new", folder .. path)
        end,
        remove = function(_, path) files.remove(path) end })
end

-- Called as the player leaves: the moment is on disk when this returns. With no game going on there is none to keep.
function Moment:keep()
    if self.over then return false end
    if not self.app.simulation then return self:forget() end
    local bytes, problem = self:bytes()
    if not bytes then
        self:forget()
        return nil, problem
    end
    self.storage:remove(Moment.TRIES)
    return self.storage:write(Moment.PATH, bytes)
end

function Moment:forget()
    self.storage:remove(Moment.PATH)
    self.storage:remove(Moment.TRIES)
end

-- The player has quit from the game's own menu: the next start is an ordinary one.
function Moment:quit()
    self.over = true
    self:forget()
end

-- One step of play. A moment taken up is done with once play has gone on from it for a while.
function Moment:played()
    if not self.fresh then return end
    self.fresh = self.fresh - 1
    if self.fresh > 0 then return end
    self.fresh = nil
    self:forget()
end

-- Puts the session from the bytes into an App that has a fresh one.
function Moment:_put(bytes)
    local app = self.app
    local state = LiveState.read(bytes, function(name)
        local from, path = name:match("^(%a+):(.*)$")
        if from == "app" then return follow(app, path) end
        local module, rest = path:match("^([^/]+)/?(.*)$")
        return follow(package.loaded[module] or require(module), rest)
    end)
    for name in pairs(app) do if not APART[name] then app[name] = nil end end
    for name, value in pairs(state.fields) do app[name] = value end
    put_world(app, state.world)
    app.title_screen.active, app.title_screen.decision = false, nil
    for name, value in pairs(state.options) do app.options_menu[name] = value end
    app.audio_session:go_to(state.sound)
    app.bug_report.unfinished = state.report
end

-- At the start: goes back to the moment the player left, if there is one of this very version. `begin()` starts a fresh session,
-- `drop()` ends one that could not be filled. The saves are never touched.
function Moment:take(begin, drop)
    local file = self.storage:read(Moment.PATH)
    if not file then return false end
    local version, length, at = file:match("^([^\n]*)\n(%d+)\n()")
    local tries = tonumber(self.storage:read(Moment.TRIES) or 0) or Moment.MOST_TRIES
    if version ~= self.version or #file - at + 1 ~= tonumber(length) or tries >= Moment.MOST_TRIES then
        self:forget()
        return false
    end
    self.storage:write(Moment.TRIES, tostring(tries + 1))
    local begun, problem = pcall(function()
        assert(begin())
        self:_put(file:sub(at))
    end)
    if begun then
        self.fresh = Moment.SETTLED
        return true
    end
    drop()
    self:forget()
    return false, problem
end

return Moment
