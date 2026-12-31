-- A released game tries itself: `--self-trial` with a ROM, in an empty save folder. It starts a game without the opening, waits until the world stands, saves
-- and loads, writes a bug report with its recording, and leaves `self-trial.txt` (`ok`, or what went wrong) and `self-trial.png` in the save folder. Every step
-- calls what a button would call and waits for what the game says of itself, so no key is pressed; who starts it sets how long it may take.
local BugReport = require("love.app.bug_report")

local SelfTrial = {}
SelfTrial.__index = SelfTrial
SelfTrial.RESULT, SelfTrial.PICTURE = "self-trial.txt", "self-trial.png"

-- Whether the words the game was started with ask for the whole trial. It needs the recording, which a hidden run otherwise goes without.
function SelfTrial.asked(arguments)
    for _, word in ipairs(arguments or {}) do if word == "--self-trial" then return true end end
    return false
end

-- The next thing to happen, and whether it has.
local function wait_for(what, happened)
    while not happened() do coroutine.yield(what) end
end

local function play(app)
    assert(not app.error_message, app.error_message)
    assert(app.rom_ready, "no ROM: name one with --ffa-rom")
    assert(#app.save_controller.store:list() == 0, "there are saves here; the trial wants an empty folder")
    app.skips_opening = true
    app.title_screen:choose({ kind = "new_game" })
    assert(app.simulation, app.title_screen.message)
    wait_for("the world", function() return not app:resting() end)
    wait_for("the last seconds", function() return app.play_recorder:kept() >= 12 end)

    local saved = app.save_controller:execute("save")
    assert(saved.ok, saved.error)
    local loaded = app.save_controller:execute("load", app.save_controller.store:list()[1].slot)
    assert(loaded.ok, loaded.error)
    wait_for("the loaded world", function() return not app:resting() end)

    local report = app.bug_report
    report:open()
    assert(report:is_open(), "the bug report does not open")
    assert(report.form.clip, "the bug report has no recording")
    assert(report.form.state, "the bug report has no state of the game")
    report:textinput("The game tried itself")
    local pictured = false
    love.graphics.captureScreenshot(function(image)
        image:encode("png", SelfTrial.PICTURE)
        pictured = true
    end)
    wait_for("its picture", function() return pictured end)
    assert(report:save(), report.form.message)
    local folder = report.form.saved
    for _, name in ipairs({ "screen.png", "recording.avi", "state.save", "README.md", "report.json" }) do
        local file = love.filesystem.getInfo(folder .. "/" .. name)
        assert(file and file.size > 0, "the bug report lacks " .. name)
    end
    report:close()
    assert(folder:sub(1, #BugReport.FOLDER) == BugReport.FOLDER and not report:is_open(), "the bug report does not close")
end

-- `--update-trial`: an older package renews itself from what its update.txt names, and the new one, started with the same words, says so.
local function renew(app)
    local update = app.options_menu.update
    local version = assert(update:state(), "this copy cannot renew itself").version
    wait_for("the first pictures", function() return update.pictures == update.WORKS_AFTER end)
    if update:state().returned_from then
        love.filesystem.append("update-trial.txt", version .. " is back: " .. update:state().returned_from .. " did not start\n")
        return
    end
    wait_for("the answer to the question at the start", function() return update:state().step ~= "checking" end)
    if update:state().step ~= "available" then update:act() end
    wait_for("an answer in " .. version, function() return update:state().step ~= "checking" and update:state().step ~= "idle" end)
    local found = update:state()
    if found.step ~= "available" then
        love.filesystem.append("update-trial.txt", version .. " " .. found.step .. " " .. (found.returned_from or "") .. (found.error or "") .. "\n")
        return
    end
    assert(not found.refusal, found.refusal)
    love.filesystem.append("update-trial.txt", version .. " finds " .. found.newest .. "\n")
    update:act()
    wait_for("the new version", function() return update:state().step == "ready" or update:state().step == "failed" end)
    assert(update:state().step == "ready", update:state().error)
    update:act()
    wait_for("the end of " .. version, function() return false end)
end

-- `what` is nil for the whole trial and "update" for the renewal alone.
function SelfTrial.new(app, what)
    return setmetatable({ app = app, steps = coroutine.create(what == "update" and renew or play) }, SelfTrial)
end

-- After each update of the game. What it waits for stands in the result until it is over.
function SelfTrial:update()
    if self.over then return end
    local went, said = coroutine.resume(self.steps, self.app)
    self.over = coroutine.status(self.steps) == "dead"
    local result = self.over and (went and "ok" or "failed: " .. tostring(said)) or "waiting for " .. said
    if result ~= self.result then
        self.result = result
        love.filesystem.write(SelfTrial.RESULT, result .. "\n")
        print("self-trial: " .. result)
    end
    if self.over then love.event.quit(went and 0 or 1) end
end

return SelfTrial
