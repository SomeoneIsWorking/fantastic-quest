-- Live tables and functions as bytes, and back: shared ones stay shared, and a function made during play keeps what it
-- closed over. What `name_of` has a name for is only named, and `named` finds it again when it is read. Only the build that
-- wrote the bytes may read them, for they hold its own code.
local LiveState = {}

-- A text of this length may have a name, as the ROM does.
LiveState.LONG = 4096

local concat, format, floor = table.concat, string.format, math.floor

-- Every value is one letter and what it needs:
--   T F Z      true, false, nil
--   i.. n..    a whole number, any other number, each up to a ";"
--   s<n>:..    n bytes
--   @<n>;      the object with that number
-- and an object, in the order of the numbers:
--   t <metatable> { <key> <value> } .     a table
--   f <code> { <upvalue> } .              a function, each upvalue as u<cell>; , the first use of a cell followed by its value
--   = <name>                              one that is only named
-- An object is written once all before it are, so a table's content can name one that comes later.

local function number_word(value)
    if value ~= value then return "n0/0;" end
    if value == math.huge then return "n1/0;" end
    if value == -math.huge then return "n-1/0;" end
    if value == floor(value) and value > -2 ^ 53 and value < 2 ^ 53 then return format("i%d;", value) end
    return format("n%.17g;", value)
end

-- Answers the bytes, or nil and the place of what cannot be written (an engine's object, for one).
function LiveState.write(root, name_of)
    local out, count = {}, 0
    local numbers, objects, places = {}, {}, {}
    local cells, cell_count = {}, 0
    local problem
    local function put(text) count = count + 1 out[count] = text end
    local at -- the object being written
    local function value(it, key)
        local kind = type(it)
        if kind == "number" then return put(number_word(it)) end
        if kind == "string" and not (#it >= LiveState.LONG and name_of(it)) then return put(format("s%d:", #it)), put(it) end
        if kind == "boolean" then return put(it and "T" or "F") end
        if kind == "nil" then return put("Z") end
        local number = numbers[it]
        if not number then
            number = #objects + 1
            numbers[it], objects[number], places[number] = number, it, { from = at, key = key }
        end
        put(format("@%d;", number))
    end
    local function place(number)
        local words = {}
        while number and places[number] do
            table.insert(words, 1, tostring(places[number].key))
            number = places[number].from
        end
        return concat(words, ".")
    end
    value(root, "root")
    local index = 1
    while objects[index] do
        local it, kind = objects[index], type(objects[index])
        at = index
        local name = index > 1 and name_of(it) or nil
        if name then
            put("=") value(name)
        elseif kind == "table" then
            put("t") value(debug.getmetatable(it), "metatable")
            for key, held in next, it do value(key, "key") value(held, key) end
            put(".")
        elseif kind == "function" and debug.getinfo(it, "S").what ~= "C" then
            put("f") value(string.dump(it))
            for up = 1, 255 do
                local up_name, held = debug.getupvalue(it, up)
                if not up_name then break end
                local id = debug.upvalueid(it, up)
                local known = cells[id]
                if not known then
                    cell_count = cell_count + 1
                    cells[id], known = cell_count, cell_count
                    put(format("u%d;", known)) value(held, up_name)
                else put(format("u%d;", known)) end
            end
            put(".")
        else
            problem = format("%s at %s", kind, place(index))
            break
        end
        index = index + 1
    end
    if problem then return nil, problem end
    return concat(out), nil, #objects
end

local function reader(bytes, named)
    local self = { at = 1 }
    local objects, filled = {}, {}
    local cells = {}
    local function upto(mark)
        local stop = assert(bytes:find(mark, self.at, true), "the bytes end too early")
        local word = bytes:sub(self.at, stop - 1)
        self.at = stop + 1
        return word
    end
    local function letter()
        local it = bytes:sub(self.at, self.at)
        self.at = self.at + 1
        return it
    end
    -- An object that is only spoken of so far is a number; the tables are made before anything is filled.
    local function value()
        local kind = letter()
        if kind == "i" then return tonumber(upto(";")) end
        if kind == "s" then
            local length = tonumber(upto(":"))
            local it = bytes:sub(self.at, self.at + length - 1)
            assert(#it == length, "the bytes end too early")
            self.at = self.at + length
            return it
        end
        if kind == "T" then return true end
        if kind == "F" then return false end
        if kind == "Z" then return nil end
        if kind == "@" then
            local number = tonumber(upto(";"))
            return filled.now and objects[number] or number, number
        end
        if kind == "n" then
            local word = upto(";")
            if word == "0/0" then return 0 / 0 elseif word == "1/0" then return math.huge elseif word == "-1/0" then return -math.huge end
            return assert(tonumber(word), "no such number")
        end
        error("no value begins with " .. format("%q", kind))
    end
    -- Goes over all objects: first to make each, then to fill it.
    function self.pass(fill)
        self.at, filled.now = 1, fill
        local root, index = value(), 0
        while self.at <= #bytes do
            index = index + 1
            local kind = letter()
            if kind == "=" then
                local name = value()
                if not fill then
                    local it = named(name)
                    assert(it ~= nil, "nothing here is called " .. tostring(name))
                    objects[index] = it
                end
            elseif kind == "t" then
                if not fill then objects[index] = {} end
                local it, metatable = objects[index], value()
                while bytes:sub(self.at, self.at) ~= "." do
                    local key, held = value(), value()
                    if fill then rawset(it, key, held) end
                end
                self.at = self.at + 1
                if fill and metatable then debug.setmetatable(it, metatable) end
            elseif kind == "f" then
                local code = value()
                if not fill then objects[index] = assert(loadstring(code)) end
                local it, up = objects[index], 0
                while bytes:sub(self.at, self.at) ~= "." do
                    assert(letter() == "u", "a function's upvalue is missing")
                    local cell = tonumber(upto(";"))
                    up = up + 1
                    local first = cells[cell]
                    if not first or first[1] == index then
                        cells[cell] = { index, up }
                        local held = value()
                        if fill then debug.setupvalue(it, up, held) end
                    elseif fill then debug.upvaluejoin(it, up, objects[first[1]], first[2]) end
                end
                self.at = self.at + 1
            else error("no object begins with " .. format("%q", kind)) end
        end
        return root
    end
    return self
end

-- Answers what was written, or raises; `named(name)` answers what had that name.
function LiveState.read(bytes, named)
    local read = reader(bytes, named)
    read.pass(false)
    return read.pass(true)
end

return LiveState
