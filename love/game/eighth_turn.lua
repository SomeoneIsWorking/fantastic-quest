-- An attack turned by an eighth, for a hero who looks between two of FFA's four ways (love/app/diagonal_walk.lua): its records' places go round him by 45 degrees and its
-- pictures are the next of the eight FFA has of every weapon.
local EighthTurn = {}

-- The eight pictures' facing codes against the clock, bit 7 being FFA's own mark of the ways between.
local ROUND = { 0x01, 0x81, 0x04, 0x84, 0x02, 0x82, 0x08, 0x88 }
local PLACE = {}
for index, code in ipairs(ROUND) do PLACE[code] = index end
local WAYS = { east = 1, northeast = 2, north = 3, northwest = 4, west = 5, southwest = 6, south = 7, southeast = 8 }
local HALF = math.sqrt(0.5)

-- 1 against the clock from `facing` to `diagonal`, -1 with it, nil where they do not touch.
function EighthTurn.between(facing, diagonal)
    if not diagonal then return nil end
    local apart = (assert(WAYS[diagonal]) - assert(WAYS[facing])) % 8
    return apart == 1 and 1 or apart == 7 and -1 or nil
end

-- FFA's direction mask of a facing's, turned: the two ways at once.
function EighthTurn.mask(mask, turn)
    if not turn then return mask end
    local code = ROUND[(PLACE[mask] - 1 + turn) % 8 + 1]
    for _, pair in ipairs({ { 0x81, 5 }, { 0x84, 6 }, { 0x82, 10 }, { 0x88, 9 } }) do if pair[1] == code then return pair[2] end end
    return mask
end

local function whole(value) return math.floor(value + 0.5) end

local function selector(value, turn)
    local place = PLACE[value % 0x10 + (value >= 0x80 and 0x80 or 0)]
    if not place then return value end
    return ROUND[(place - 1 + turn) % 8 + 1] + value % 0x80 - value % 0x10
end

local function records(list, turn)
    local made = {}
    for index, record in ipairs(list) do
        local copy = {}
        for key, value in pairs(record) do copy[key] = value end
        local x, y = record.source_x_offset, record.source_y_offset
        -- y goes down, so against the clock is towards less of it.
        copy.source_x_offset, copy.source_y_offset = whole((x + turn * y) * HALF), whole((y - turn * x) * HALF)
        -- What throws has its speed there and no picture.
        if record.flight then copy.flight = records(record.flight, turn) else copy.sprite_selector = selector(record.sprite_selector, turn) end
        made[index] = copy
    end
    return made
end

local turned = setmetatable({}, { __mode = "k" })
function EighthTurn.program(program, turn)
    if not turn then return program end
    local both = turned[program] or {}
    turned[program] = both
    if not both[turn] then
        local copy = {}
        for key, value in pairs(program) do copy[key] = value end
        copy.records = records(program.records, turn)
        both[turn] = copy
    end
    return both[turn]
end

return EighthTurn
