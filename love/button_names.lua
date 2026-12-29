-- What the buttons are called for the hand that plays: the keyboard's letters, a controller's own marks (an Xbox one's letters, a
-- PlayStation one's shapes, a Nintendo one's letters, which lie the other way about) or the buttons on the glass of a phone.
local Input = require("love.input")

local ButtonNames = {}

-- A PlayStation controller's shapes are one character each, which love/render/prompts.lua draws.
ButtonNames.SIGNS = { cross = "\1", circle = "\2", square = "\3", triangle = "\4" }
ButtonNames.IS_SIGN = "[\1-\4]"
ButtonNames.GLASS = "glass"

local SIGNS = ButtonNames.SIGNS
local XBOX = { a = "A", b = "B", x = "X", y = "Y", start = "START", back = "BACK", leftshoulder = "LB", rightshoulder = "RB", triggerleft = "LT",
    triggerright = "RT", leftstick = "LS", rightstick = "RS", paddle1 = "P1", paddle2 = "P2", paddle3 = "P3", paddle4 = "P4", misc1 = "MISC" }
local function like(names) return setmetatable(names, { __index = XBOX }) end
local PADS = {
    xbox = XBOX,
    playstation = like({ a = SIGNS.cross, b = SIGNS.circle, x = SIGNS.square, y = SIGNS.triangle, start = "OPTIONS", back = "CREATE", leftshoulder = "L1",
        rightshoulder = "R1", triggerleft = "L2", triggerright = "R2", leftstick = "L3", rightstick = "R3" }),
    nintendo = like({ a = "B", b = "A", x = "Y", y = "X", start = "PLUS", back = "MINUS", leftshoulder = "L", rightshoulder = "R", triggerleft = "ZL", triggerright = "ZR" }),
}
-- LÖVE's names of the controllers that are not marked as an Xbox one is.
local KINDS = { ps3 = "playstation", ps4 = "playstation", ps5 = "playstation", switchpro = "nintendo", joyconleft = "nintendo", joyconright = "nintendo", joyconpair = "nintendo" }
-- The controller's button each key stands for, and what the glass calls it.
local BUTTONS = {}
for button, key in pairs(Input.PAD_KEYS) do BUTTONS[key] = button end
local ON_GLASS = { Z = "A", X = "B", C = "BAG", V = "SPARK", M = "MENU", ARROWS = "PAD", ESC = "GEAR" }
local KEYS = { ESC = "escape" }

-- The kind of a controller, from LÖVE's name of its type.
function ButtonNames.kind(gamepad_type) return KINDS[gamepad_type] or "xbox" end

-- A controller's own name for one of its buttons.
function ButtonNames.of_pad(button, kind) return PADS[kind or "xbox"][button] end

-- What to press for a key of the game's: `hand` is nil at the keyboard, or a controller's kind.
function ButtonNames.of_key(key, hand)
    return hand and BUTTONS[key] and PADS[hand] and PADS[hand][BUTTONS[key]] or key:upper()
end

-- A sentence that names keys, for the hand that plays.
function ButtonNames.say(text, hand)
    if not hand then return text end
    text = text:gsub("%f[%w]([CV]) KEY%f[%W]", hand == ButtonNames.GLASS and "%1" or "%1 BUTTON")
    return (text:gsub("%f[%w]%u+%f[%W]", function(word)
        if hand == ButtonNames.GLASS then return ON_GLASS[word] end
        if word == "ARROWS" then return "PAD" end
        return ON_GLASS[word] and ButtonNames.of_key(KEYS[word] or word:lower(), hand)
    end))
end

-- What the menu writes beside the thing on a button: "C key", "V key" or anything else, which stays.
function ButtonNames.place(text, hand)
    local key = hand and text:match("^([CV]) key$")
    if not key then return text end
    return hand == ButtonNames.GLASS and ON_GLASS[key]:lower() or ButtonNames.of_key(key:lower(), hand) .. " button"
end

return ButtonNames
