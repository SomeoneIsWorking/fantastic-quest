-- The bug report through the shipping frame in the hidden engine: plays some seconds with the recorder on, opens the form, writes, saves, and leaves a
-- picture of the form. tools/report_trial.py runs it and looks at what was saved. With FFA_TRIAL_COST=on or off it only plays, with or without the
-- recorder, for counting what that costs.
local PlayRecorder = require("love.app.play_recorder")
local RenderCapture = require("love.app.render_capture")

local Trial = {}
Trial.__index = Trial
local PLAYED = 4 * 60

-- Hidden frames come as fast as they can, and here each counts for a sixtieth of a second.
function Trial.from_arguments()
    love.timer.getDelta = function() return 1 / 60 end
    return setmetatable({ frames = 0 }, Trial)
end

function Trial:stage()
    local file = assert(io.open(os.getenv("FFA_TRIAL_ROM"), "rb"))
    local rom = file:read("*a")
    file:close()
    local app = RenderCapture.scene("bound-play")(rom)
    app.settings = require("love.app.settings").load(require("love.app.settings").memory_store("colour_mode colour\nhud minimal\n"))
    app.play_recorder = PlayRecorder.new(function() return os.getenv("FFA_TRIAL_COST") ~= "off" end, true)
    app.bug_report.recorder = app.play_recorder
    self.app = app
    return app
end

function Trial:update()
    local app, report = self.app, self.app.bug_report
    self.frames = self.frames + 1
    if self.frames == 2 then app.input:keypressed("right") end
    if self.frames == PLAYED / 2 then app.input:keyreleased("right") app.input:keypressed("left") end
    app:update(1 / 60)
    if app.play_recorder.recorder and not report:is_open() then
        local tone = love.sound.newSoundData(546, 32768, 16, 1)
        for index = 0, 545 do tone:setSample(index, 0.2 * math.sin(index * math.pi * 2 * 6 / 546)) end
        app.play_recorder.recorder:addSound(tone)
    end
    if os.getenv("FFA_TRIAL_COST") then
        if self.frames == 5 * PLAYED then love.event.quit(0) end
        return
    end
    if self.frames == PLAYED then
        app:keypressed("f8")
        assert(report:is_open() and report.form.clip, "no recording")
        app:textinput("The hero walks against the vine and nothing happens. Günaydın!")
    end
    if self.frames == PLAYED + 60 then
        love.graphics.captureScreenshot(function(image) self.shot = image end)
    end
    if self.shot then
        local out = assert(io.open(os.getenv("FFA_TRIAL_PICTURE"), "wb"))
        out:write(self.shot:encode("png"):getString())
        out:close()
        self.shot = nil
        assert(report:save(), report.form.message)
        print("saved " .. love.filesystem.getSaveDirectory() .. "/" .. report.form.saved .. (" %.2f s"):format(report.form.clip:getDuration()))
        report:close()
        love.event.quit(0)
    end
end

function Trial:after_draw() end

return Trial
