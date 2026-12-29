-- Breaks a message's lines anew where a long name makes one wider than the window: what no longer fits goes on in the next line, and a line too many waits for
-- a button and starts the window again. FFA's own breaks stay wherever they can.
local MessageFit = {}

MessageFit.COLUMNS, MessageFit.LINES = 18, 3

-- A control between the letters is one byte here, its number in `held`.
local MARK = "\1(%d+)\2"

local function width(text) return #text:gsub(MARK, ""):gsub("%[[%w]+%]", "*") end
local function indent_of(line) return line:gsub(MARK, ""):match("^ *") end
local function bare(line) return (line:gsub("^ +", "")) end
-- Whether a line begins what somebody says.
local function speaks(line) return line:gsub(MARK, ""):match("^[%w]+:") ~= nil end

-- The part of a line that fits and the rest of it, parted at a space.
local function parted(line)
    local last
    for place in line:gmatch("() ") do
        if place > #indent_of(line) and width(line:sub(1, place - 1)) <= MessageFit.COLUMNS and width(line:sub(1, place - 1)) > 0 then last = place end
    end
    if last then return line:sub(1, last - 1):gsub(" +$", ""), bare(line:sub(last)) end
    -- One word longer than a line.
    local cut = #line
    while width(line:sub(1, cut)) > MessageFit.COLUMNS do cut = cut - 1 end
    return line:sub(1, cut), line:sub(cut + 1)
end

local function fitted(page)
    local lines, made, over = {}, {}, nil
    for line in (page .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
    for index, line in ipairs(lines) do
        if over then line, over = indent_of(line) .. over .. " " .. bare(line), nil end
        while width(line) > MessageFit.COLUMNS do
            local first, rest = parted(line)
            made[#made + 1] = first
            local next_line = lines[index + 1]
            if next_line and width(bare(next_line)) > 0 and not speaks(next_line) then
                over, line = rest, nil
                break
            end
            line = ((speaks(line) or indent_of(line) ~= "") and " " or "") .. rest
        end
        if line then made[#made + 1] = line end
    end
    return made
end

function MessageFit.steps(steps)
    local made, page, held = {}, "", {}
    local function add(text)
        if text == "" then return end
        if made[#made] and made[#made].kind == "text" then made[#made].text = made[#made].text .. text
        else made[#made + 1] = { kind = "text", text = text } end
    end
    local function put(line)
        local from = 1
        for before, number, after in line:gmatch("()\1(%d+)\2()") do
            add(line:sub(from, before - 1))
            made[#made + 1], from = held[tonumber(number)], after
        end
        add(line:sub(from))
    end
    local function finish()
        for index, line in ipairs(fitted(page)) do
            if index > 1 and (index - 1) % MessageFit.LINES == 0 then
                if not made[#made] or made[#made].kind ~= "wait" then made[#made + 1] = { kind = "wait" } end
                made[#made + 1] = { kind = "clear" }
            elseif index > 1 then add("\n") end
            put(line)
        end
        page, held = "", {}
    end
    for _, step in ipairs(steps) do
        if step.kind == "text" then page = page .. step.text
        elseif step.kind == "clear" or step.kind == "close" then
            finish()
            made[#made + 1] = step
        else
            held[#held + 1] = step
            page = page .. "\1" .. #held .. "\2"
        end
    end
    finish()
    return made
end

return MessageFit
