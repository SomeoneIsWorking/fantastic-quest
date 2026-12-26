-- The title page: the logo (title_logo.lua) on paper in the interface's four colours, the choices and two lines at the foot.

local NativeMenuRender = require("love.render.native_menu")
local Logo = require("love.render.title_logo")
local Window = require("love.render.ffa_window")

local TitlePage = {}
TitlePage.__index = TitlePage

-- The shade of each letter in the logo's rows.
local SHADES = { [" "] = 0, ["."] = 1, ["o"] = 2, ["#"] = 3 }

function TitlePage.new()
    return setmetatable({ image = nil, ramp = nil }, TitlePage)
end

-- The shade of a pixel of the logo, both counted from 0.
function TitlePage.shade(x, y)
    return SHADES[Logo[y + 1]:sub(x + 1, x + 1)]
end

-- The page in FFA's pixels, 160 x 144 as its screen: logo above, the choices below it, two lines at the foot.
local LOGO_TOP, CHOICES, LINE, TILE = 4, 82, 13, 8
local NOTE, HINT = 20, 10 -- up from the foot

-- Where the page's top and left lie and how large one of its pixels is, whole so that every pixel is as large as the next.
function TitlePage.metrics(screen_width, screen_height)
    local scale = math.max(1, math.floor(math.min(screen_width / 160, screen_height / 144)))
    return { scale = scale, left = math.floor((screen_width - 160 * scale) / 2), top = math.floor((screen_height - 144 * scale) / 2) }
end

-- Uploads the logo, point filtered, its paper left clear; made again when the colours change.
function TitlePage:_ensure_image(ramp)
    if self.image and self.ramp == ramp then return end
    self:release()
    local data = love.image.newImageData(#Logo[1], #Logo)
    data:mapPixel(function(x, y)
        local shade = TitlePage.shade(x, y)
        local colour = ramp[shade + 1]
        return colour[1], colour[2], colour[3], shade == 0 and 0 or 1
    end)
    self.image, self.ramp = love.graphics.newImage(data), ramp
    self.image:setFilter("nearest", "nearest")
end

-- What `view` (love/game/title_screen.lua) offers, under the logo. `font` has the colours of `ramp`.
function TitlePage:draw(view, screen_width, screen_height, font, ramp)
    self:_ensure_image(ramp)
    local page = TitlePage.metrics(screen_width, screen_height)
    local scale, middle = page.scale, screen_width / 2
    local paper, ink = ramp[1], ramp[4]
    love.graphics.clear(paper[1], paper[2], paper[3], 1)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(self.image, page.left, page.top + LOGO_TOP * scale, 0, scale, scale)
    local longest = 0
    for _, option in ipairs(view.options) do longest = math.max(longest, #option.label) end
    local left = math.floor(middle - longest * TILE * scale / 2)
    for index, option in ipairs(view.options) do
        local y = page.top + (CHOICES + (index - 1) * LINE) * scale
        love.graphics.setColor(1, 1, 1, 1)
        assert(font:draw_text(option.label, left, y, scale))
        if option.selected then
            Window.pointer(font, left - 1.75 * TILE * scale, y, scale)
        end
    end
    -- The lines at the foot are half as large as the choices. A refusal has words FFA's letters may lack.
    local refused = view.message ~= nil and view.message ~= ""
    love.graphics.setColor(ink[1], ink[2], ink[3], refused and 1 or 0.7)
    local size = love.graphics.getFont():getHeight()
    local small = math.max(1, math.floor(scale / 2))
    for up, text in pairs({ [NOTE] = refused and view.message or view.note, [HINT] = NativeMenuRender.hint(view.hint) }) do
        local y = page.top + (144 - up) * scale
        if not font:draw_text(text, math.floor(middle - #text * TILE * small / 2), math.floor(y + (HINT * scale - TILE * small) / 2), small) then
            love.graphics.printf(text, 0, math.floor(y + (HINT * scale - size) / 2), screen_width, "center")
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function TitlePage:release()
    if self.image then self.image:release() end
    self.image, self.ramp = nil, nil
end

return TitlePage
