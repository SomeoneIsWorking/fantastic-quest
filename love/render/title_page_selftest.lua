-- The title page keeps its logo whole, in whole pixels and clear of the choices.
local Logo = require("love.render.title_logo")
local TitlePage = require("love.render.title_page")

local Selftest = {}

function Selftest.run()
    assert(#Logo > 0 and #Logo <= 82 - 4 - 4, "the logo stands in the choices")
    local seen = {}
    for y, row in ipairs(Logo) do
        assert(#row == 160, "row " .. y .. " of the logo is not as wide as the page")
        for x = 0, #row - 1 do
            local shade = assert(TitlePage.shade(x, y - 1), "row " .. y .. " of the logo has a letter without a shade")
            seen[shade] = true
        end
    end
    for shade = 0, 3 do assert(seen[shade], "the logo lacks shade " .. shade) end
    for _, size in ipairs({ { 800, 450, 3 }, { 1280, 720, 5 }, { 1920, 1080, 7 }, { 1080, 2340, 6 }, { 160, 144, 1 }, { 100, 100, 1 } }) do
        assert(TitlePage.metrics(size[1], size[2]).scale == size[3], "the title page has another size")
    end
    return true
end

return Selftest
