-- The buttons on a phone's or tablet's glass: a direction pad under the left thumb and the game's own buttons round the attack button
-- under the right one. A finger presses the key its button stands for (love/input.lua), so the game never knows of it. They come with
-- the first touch and step aside for a keyboard or a controller. While a window is open they are gone, and the window itself is touched
-- (love/app/touch_panel.lua). love/render/touch_controls.lua draws them.
local TouchControls = {}
TouchControls.__index = TouchControls

-- The attack button stands in the corner and the others round it in two arcs, as a thumb swings: `arc` is which, `turn` how far from the left
-- to the top in degrees, `size` a radius in units. A button's own place never changes, whatever the others hold.
local CORNER = { x = 1.9, y = 2.1 }
local ARCS, SIZE = { 2.6, 4.8 }, 0.9
TouchControls.BUTTONS = {
    { key = "z", glyph = "sword", size = 1.25 },
    { key = "v", glyph = "spark", arc = 1, turn = 45 },
    { key = "s", glyph = "pick", arc = 1, turn = 90 },
    { key = "a", glyph = "sword", ring = true, arc = 2, turn = 67.5 },
    { key = "d", glyph = "spark", ring = true, arc = 2, turn = 90 },
}
-- Those that hold an item or a spell (love/game/bound_buttons.lua), the first beside the attack button.
local BOUND = { { arc = 1, turn = 0 }, { arc = 2, turn = 0 }, { arc = 2, turn = 22.5 }, { arc = 2, turn = 45 } }
-- The units the pad and the arcs take side by side.
local ACROSS = 13.2
local PAD = 2.3
-- A finger is thicker than a button's edge.
local REACH = 1.2
-- How far from the pad's middle a thumb must be, in units, and how far off a straight way it still goes diagonally.
local STILL, DIAGONAL = 0.45, 0.48

function TouchControls.new(shown)
    return setmetatable({ shown = shown or false, fingers = {}, held = {} }, TouchControls)
end

-- `bound` lists the numbers of the item buttons to show. Every button's place in a frame of this size, inside `safe` { x, y, width, height }; `dpi` is how many pixels a hundred-and-sixtieth of an inch is.
function TouchControls.layout(width, height, safe, dpi, bound)
    safe = safe or { x = 0, y = 0, width = width, height = height }
    local unit = math.min(34 * dpi, safe.height * 0.085, safe.width / ACROSS)
    local right, bottom = safe.x + safe.width, safe.y + safe.height
    local layout = { unit = unit, buttons = {}, pad = { x = safe.x + 3 * unit, y = bottom - 2.9 * unit, size = PAD * unit } }
    -- Between the pad and the arcs.
    layout.middle = (layout.pad.x + layout.pad.size + right - (CORNER.x + ARCS[2] + SIZE) * unit) / 2
    local function add(button, x, y)
        layout.buttons[#layout.buttons + 1] = { key = button.key, glyph = button.glyph, ring = button.ring, bound = button.bound, x = x, y = y, size = (button.size or SIZE) * unit }
    end
    local function add_round(button, place)
        local far, turn = (ARCS[place.arc] or 0) * unit, math.rad(place.turn or 0)
        add(button, right - CORNER.x * unit - far * math.cos(turn), bottom - CORNER.y * unit - far * math.sin(turn))
    end
    for _, button in ipairs(TouchControls.BUTTONS) do add_round(button, button) end
    for _, index in ipairs(bound or {}) do add_round({ key = "bound" .. index, bound = index }, BOUND[index]) end
    add({ key = "m", glyph = "menu", size = 0.65 }, right - unit, safe.y + unit)
    add({ key = "escape", glyph = "gear", size = 0.65 }, safe.x + unit, safe.y + unit)
    return layout
end

-- The keys of the directions a thumb at (dx, dy) from the middle means.
function TouchControls.ways(dx, dy, unit)
    local far, ways = math.sqrt(dx * dx + dy * dy), {}
    if far < STILL * unit then return ways end
    if math.abs(dx) > math.abs(dy) * DIAGONAL then ways[dx > 0 and "right" or "left"] = true end
    if math.abs(dy) > math.abs(dx) * DIAGONAL then ways[dy > 0 and "down" or "up"] = true end
    return ways
end

-- Two fingers may hold one key: it is let go with the last.
function TouchControls:_hold(key, sink)
    self.held[key] = (self.held[key] or 0) + 1
    if self.held[key] == 1 then sink.press(key) end
end

function TouchControls:_let_go(key, sink)
    self.held[key] = self.held[key] - 1
    if self.held[key] == 0 then
        self.held[key] = nil
        sink.release(key)
    end
end

function TouchControls:_steer(finger, x, y, unit, sink)
    local ways = TouchControls.ways(x - finger.x, y - finger.y, unit)
    for key in pairs(finger.ways) do if not ways[key] then self:_let_go(key, sink) end end
    for key in pairs(ways) do if not finger.ways[key] then self:_hold(key, sink) end end
    finger.ways = ways
end

-- The button under a finger, if any.
function TouchControls.button_at(x, y, layout)
    local nearest, best = nil, REACH
    for _, button in ipairs(layout.buttons) do
        local off = math.sqrt((x - button.x) ^ 2 + (y - button.y) ^ 2) / button.size
        if off < best then nearest, best = button, off end
    end
    return nearest
end

function TouchControls.on_pad(x, y, layout)
    return math.sqrt((x - layout.pad.x) ^ 2 + (y - layout.pad.y) ^ 2) < layout.pad.size * REACH
end

-- A finger holds a key until it lifts.
function TouchControls:hold(id, key, sink)
    self.fingers[id] = { key = key }
    self:_hold(key, sink)
end

-- `sink` has press(key) and release(key). The touch that brings the buttons back presses none.
function TouchControls:pressed(id, x, y, layout, width, sink)
    if not self.shown then
        self.shown = true
        return
    end
    local nearest = TouchControls.button_at(x, y, layout)
    if nearest then
        self:hold(id, nearest.key, sink)
        return
    end
    local pad = layout.pad
    if TouchControls.on_pad(x, y, layout) then
        self.fingers[id] = { ways = {}, x = pad.x, y = pad.y }
    elseif x < width * 0.45 then
        -- Beside the pad, the pad is where the thumb comes down.
        self.fingers[id] = { ways = {}, x = x, y = y, away = true }
    else return end
    self:_steer(self.fingers[id], x, y, layout.unit, sink)
end

-- Whether a finger is on the pad.
function TouchControls:steers(id) return self.fingers[id] ~= nil and self.fingers[id].ways ~= nil end

function TouchControls:moved(id, x, y, layout, sink)
    local finger = self.fingers[id]
    if finger and finger.ways then self:_steer(finger, x, y, layout.unit, sink) end
end

function TouchControls:released(id, sink)
    local finger = self.fingers[id]
    if not finger then return end
    self.fingers[id] = nil
    if finger.key then self:_let_go(finger.key, sink) end
    for key in pairs(finger.ways or {}) do self:_let_go(key, sink) end
end

function TouchControls:let_go(sink)
    for id in pairs(self.fingers) do self:released(id, sink) end
end

-- Another hand plays: the fingers' keys are let go and the buttons leave.
function TouchControls:rest(sink)
    if not self.shown then return end
    self:let_go(sink)
    self.shown = false
end

-- Where the pad stands now: under the thumb that came down beside it.
function TouchControls:pad(layout)
    for _, finger in pairs(self.fingers) do
        if finger.away then return { x = finger.x, y = finger.y, size = layout.pad.size } end
    end
    return layout.pad
end

return TouchControls
