-- The bug report from inside the game (plan 0304): F8, or its line on the menu's SYSTEM page. The game stands still, the form plays the last seconds
-- (love/app/play_recorder.lua) and takes the player's words, and the report is a folder in `bug-reports` beside the saves that the project
-- family's inbox tool reads: words, picture, state of the game and, unless the player says no, the recording. Nothing is sent anywhere.
local BugReportRender = require("love.render.bug_report")
local PlayRecorder = require("love.app.play_recorder")
local ReportShelf = require("love.app.report_shelf")
local ReportText = require("love.game.report_text")
local SaveCodec = require("love.game.save_codec")

local BugReport = {}
BugReport.__index = BugReport
BugReport.KEY, BugReport.FOLDER = "f8", "bug-reports"
local LONGEST = 2000

-- `draw` draws the game's frame, `recorder` is the PlayRecorder.
function BugReport.new(app, draw, recorder)
    return setmetatable({ app = app, draw_game = draw, recorder = recorder }, BugReport)
end

local function on_phone()
    local system = love.system.getOS()
    return system == "Android" or system == "iOS"
end

function BugReport:is_open() return self.form ~= nil end

-- `again` after the game was gone: its last seconds went with it, and the picture says what there is to say.
function BugReport:open(again)
    local app = self.app
    if self.form or not app.hud_font then return end
    local clip = not again and self.recorder:hold() or nil
    local picture = PlayRecorder.picture(self.draw_game)
    self.form = { words = "", row = 1, clip = clip, attach = clip ~= nil, at = 0, picture = picture, shown = love.graphics.newImage(picture), state = self:_state(), facts = self:_facts() }
    self.repeats = love.keyboard.hasKeyRepeat()
    love.keyboard.setKeyRepeat(true)
    love.keyboard.setTextInput(true)
    local sound = clip and love.audio and clip:getSound()
    if sound then
        self.form.sound = love.audio.newSource(sound, "static")
        self.form.sound:play()
    end
end

function BugReport:close()
    if self.form.sound then self.form.sound:stop() end
    self.form = nil
    love.keyboard.setKeyRepeat(self.repeats)
    -- A phone's keyboard goes with the form; a computer's keys go on giving letters.
    if on_phone() then love.keyboard.setTextInput(false) end
    self.app.input:consume_frame()
end

-- Goes to a line. A phone's keyboard lies over the line below the words, so it is there only while those are written.
function BugReport:_go(row)
    self.form.row = row
    if on_phone() then love.keyboard.setTextInput(not self.form.saved and self:rows()[row] == "words") end
end

-- Whether a phone's own keyboard may be writing: what it types is no sign that the hand has left the glass.
function BugReport:on_glass() return self.form ~= nil and self.app.glass.controls.shown == true end

-- The game as a save, where one could be made now.
function BugReport:_state()
    if not self.app.simulation then return nil end
    local captured, kept = pcall(function() return self.app.save_controller.capture() end)
    if not captured or not kept.ok then return nil end
    local encoded = SaveCodec.encode(kept.snapshot, 1)
    return encoded.ok and encoded.bytes or nil
end

function BugReport:_facts()
    local app, facts = self.app, {}
    local function add(name, value) if value ~= nil then facts[#facts + 1] = { name, tostring(value) } end end
    add("version", (love.filesystem.read("pyproject.toml") or ""):match('\nversion = "([^"]+)"'))
    add("system", love.system.getOS())
    add("graphics", table.concat({ love.graphics.getRendererInfo() }, ", "))
    add("screen", ("%d x %d"):format(love.graphics.getDimensions()))
    add("pictures a second", love.timer.getFPS())
    add("played with", app.glass:hand() or "keyboard")
    if app.simulation then
        local at = app.simulation.position
        add("map", ("%02X"):format(app.world_map))
        add("position", ("%.3f, %.3f, %.3f, facing %s"):format(at.x, at.y, at.z, app.simulation.facing))
        add("HP", app.player_vitals.current_hp .. " of " .. app.player_vitals.max_hp)
        add("MP", app.player_mana.current_mana .. " of " .. app.player_mana.max_mana)
        add("level", app.progression.level)
    end
    add("settings", (app.settings:encode():gsub("\n", "; ")))
    return facts
end

function BugReport:save()
    local form = self.form
    local words = form.words:match("^%s*(.-)%s*$")
    if words == "" then
        form.message = "Say in a few words what is wrong."
        self:_go(1)
        return false
    end
    local time, summary = os.time(), ReportText.summary(words)
    local folder = BugReport.FOLDER .. "/" .. ReportText.folder(time, summary)
    local report = { application = "Fantastic Quest", time = time, summary = summary, words = words, facts = form.facts, attachments = { { "screen.png", "screenshot", "What was on the screen" } } }
    -- What cannot be written is said in the form, whatever the cause; report.json is last, so half a report is none.
    local saved, problem = pcall(function()
        local function write(name, data) assert(love.filesystem.write(folder .. "/" .. name, data)) end
        assert(love.filesystem.createDirectory(folder), "the folder could not be made")
        write("screen.png", form.picture:encode("png"))
        if form.clip and form.attach then
            form.clip:save(love.filesystem.getSaveDirectory() .. "/" .. folder .. "/recording.avi")
            report.attachments[2] = { "recording.avi", "recording", ("The last %.0f seconds"):format(form.clip:getDuration()) }
        end
        if form.state then
            write("state.save", form.state)
            report.attachments[#report.attachments + 1] = { "state.save", "reproduction", "The game at that moment, as a save" }
            report.reproduction = { summary = "Load the save", steps = { "Copy state.save to saves/ffa-love-slot-99-a.save in the game's folder", "Load it from the title or the menu" } }
        end
        write("README.md", ReportText.readme(report))
        write("report.json", ReportText.json(report))
    end)
    if not saved then
        form.message = "Not saved: " .. tostring(problem)
        return false
    end
    ReportShelf.share(BugReport.FOLDER)
    form.saved, form.message = folder, "Saved. Thank you!"
    self:_go(1)
    return true
end

function BugReport:rows()
    local form = self.form
    if form.saved then
        return on_phone() and { "back" } or { "back", "folder" }
    end
    return form.clip and { "words", "attach", "save", "cancel" } or { "words", "save", "cancel" }
end

function BugReport:_choose(row)
    if row == "words" then self:_go(2)
    elseif row == "attach" then self.form.attach = not self.form.attach
    elseif row == "save" then self:save()
    elseif row == "folder" then love.system.openURL("file://" .. love.filesystem.getSaveDirectory() .. "/" .. self.form.saved)
    else self:close() end
end

-- The first byte of the last letter of a UTF-8 text.
local function last_letter(text)
    local at = #text
    while at > 1 and text:byte(at) >= 0x80 and text:byte(at) < 0xC0 do at = at - 1 end
    return at
end

local PAD = { z = "return", x = "escape", m = "save" }
-- Whether the form took the key. A controller's buttons come as the game's keys, its B goes back and its Start saves.
function BugReport:keypressed(key)
    if not self.form then
        if key ~= BugReport.KEY then return false end
        self:open()
        return true
    end
    local form, rows = self.form, self:rows()
    if self.app.glass.on_pad then key = PAD[key] or key end
    local row = rows[form.row]
    if key == "escape" then self:close()
    elseif key == "save" then
        if not form.saved then self:save() end
    elseif key == "up" then self:_go((form.row - 2) % #rows + 1)
    elseif key == "down" or key == "tab" then self:_go(form.row % #rows + 1)
    elseif key == "return" or key == "kpenter" then
        if row == "words" and love.keyboard.isDown("lctrl", "rctrl") then self:save() else self:_choose(row) end
    elseif row == "words" and key == "backspace" then
        form.words = form.words:sub(1, last_letter(form.words) - 1)
    elseif row == "attach" and (key == "left" or key == "right" or key == "space") then self:_choose(row) end
    return true
end

function BugReport:textinput(text)
    local form = self.form
    if not form then return false end
    if not form.saved and self:rows()[form.row] == "words" and #form.words + #text <= LONGEST then form.words, form.message = form.words .. text, nil end
    return true
end

-- A finger or the mouse on a line chooses it, and on the words brings a phone's keyboard back.
function BugReport:touch(x, y)
    if not self.form then return false end
    local width, height = love.graphics.getDimensions()
    local index = BugReportRender.at(self:rows(), self.app.glass:hand(), width, height, x, y)
    if index then
        self:_go(index)
        local row = self:rows()[index]
        if row ~= "words" then self:_choose(row) end
    end
    return true
end

-- Whether the form holds the game; the recording goes round and round meanwhile.
function BugReport:update(seconds)
    -- Its picture is of the game, which must have been drawn: only a first drawing tells what the world still waits for.
    local drawn = self.unfinished_waits
    self.unfinished_waits = self.unfinished ~= nil
    if self.unfinished and drawn and not self.app:resting() then
        local words = self.unfinished
        self.unfinished = nil
        self:open(true)
        self.form.words = words
    end
    local form = self.form
    if not form then return false end
    if form.clip then
        form.at = form.at + seconds
        if form.at >= form.clip:getDuration() + 0.5 then
            form.at = 0
            if form.sound then
                form.sound:stop()
                form.sound:play()
            end
        end
        local data = form.clip:getImage(form.at)
        if data then
            if form.frame then form.frame:release() end
            form.frame = love.graphics.newImage(data)
        end
    end
    return true
end

function BugReport:draw()
    local width, height = love.graphics.getDimensions()
    BugReportRender.draw(self.form, self:rows(), self.app.glass:hand(), width, height, self.app.hud_font, self.app:colour_scheme():hud_ramp())
end

return BugReport
