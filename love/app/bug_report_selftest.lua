-- The bug report's form and files with a stand-in for the engine: opened by its key, written in, refused without words, saved with everything
-- it promises, and the text of report.json and README.md.
local BugReport = require("love.app.bug_report")
local BugReportRender = require("love.render.bug_report")
local PlayRecorder = require("love.app.play_recorder")
local ReportText = require("love.game.report_text")

local Selftest = {}

local function engine(files)
    return { keyboard = { hasKeyRepeat = function() return false end, setKeyRepeat = function() end, setTextInput = function() end, isDown = function() return false end },
        system = { getOS = function() return "Linux" end },
        timer = { getFPS = function() return 60 end },
        graphics = { getDimensions = function() return 1280, 720 end, newImage = function(data) return { data = data, release = function() end } end, getRendererInfo = function() return "OpenGL", "4.6" end },
        filesystem = { read = function() return '[project]\nversion = "1.2.3"\n' end, getSaveDirectory = function() return "/home" end, createDirectory = function() return true end,
            write = function(name, data)
                files[#files + 1], files[name] = name, data
                return true
            end } }
end

local function assert_form()
    local files, real, picture = {}, love, PlayRecorder.picture
    love = engine(files)
    PlayRecorder.picture = function() return { encode = function() return "PNG" end } end
    local clip = { getDuration = function() return 12 end, getImage = function() return "JPG" end, save = function(_, path) files.clip = path end }
    local app = { hud_font = {}, glass = { on_pad = false, hand = function() end, controls = {} }, input = { consume_frame = function() end }, settings = { encode = function() return "hud ffa\n" end } }
    local report = BugReport.new(app, function() end, { hold = function() return clip end })
    assert(not report:keypressed("z") and not report:textinput("z") and not report:update(1), "a closed form takes the game's keys")
    assert(report:keypressed("f8") and report:is_open() and report:update(1), "F8 opens nothing")
    report:keypressed("down")
    report:keypressed("down")
    report:keypressed("return")
    assert(report:is_open() and not files[1] and report.form.row == 1 and report.form.message, "a report without words is saved")
    for _, letter in ipairs({ "T", "r", "é", "é", "e" }) do report:textinput(letter) end
    report:keypressed("backspace")
    report:keypressed("backspace")
    report:textinput("e")
    assert(report.form.words == "Trée", report.form.words)
    report:keypressed("return")
    report:keypressed("down")
    report:keypressed("return")
    assert(report.form.saved and files[#files]:match("^bug%-reports/%d+%-%d+%-tr%-+e/report%.json$"), tostring(report.form.message))
    local folder = report.form.saved
    assert(files[folder .. "/screen.png"] == "PNG" and files.clip == "/home/" .. folder .. "/recording.avi" and files[folder .. "/README.md"])
    local json = files[folder .. "/report.json"]
    assert(json:find('"summary": "Trée"', 1, true) and json:find('"recording.avi", "role": "recording"', 1, true) and json:find('{"name": "version", "value": "1.2.3"}', 1, true), json)
    report:keypressed("return")
    assert(not report:is_open(), "the form stays")
    -- Without the recording, and given up with a controller's B.
    app.glass.on_pad = true
    report:open()
    report:textinput("x")
    report:keypressed("down")
    report:keypressed("z")
    assert(report.form.attach == false)
    files.clip = nil
    report:keypressed("m")
    assert(report.form.saved and not files.clip, "a recording the player kept back is saved")
    report:keypressed("x")
    assert(not report:is_open())
    -- On a phone, Enter ends the words and the keyboard makes room for the lines; the next touches send the report.
    local keyboard
    love.system.getOS, love.keyboard.setTextInput = function() return "Android" end, function(on) keyboard = on end
    app.glass.on_pad, app.glass.controls.shown = false, true
    report:open()
    assert(keyboard and report:on_glass(), "no keyboard for the words")
    report:textinput("it broke")
    report:keypressed("return")
    assert(report.form.words == "it broke" and keyboard == false, "Enter leaves the keyboard over the lines")
    local function touch(wanted)
        for y = 0, 720, 4 do
            for x = 0, 1280, 16 do
                if report:rows()[BugReportRender.at(report:rows(), nil, 1280, 720, x, y)] == wanted then return report:touch(x, y) end
            end
        end
        error("no line " .. wanted)
    end
    touch("words")
    assert(keyboard, "a touch on the words brings no keyboard")
    touch("save")
    assert(report.form.saved and not keyboard, "a touch does not send the report")
    touch("back")
    assert(not report:is_open())
    love, PlayRecorder.picture = real, picture
end

local function assert_text()
    local text = ReportText.json({ application = "A", time = 0, summary = 'say "x"', words = "one\ntwo\\\1", facts = {}, attachments = {} })
    assert(text:find('"created": "1970-01-01T00:00:00Z"', 1, true) and text:find([["summary": "say \"x\""]], 1, true) and text:find([["one\ntwo\\\u0001"]], 1, true), text)
    assert(ReportText.summary("  first line \nsecond") == "first line" and ReportText.summary("only") == "only")
    assert(ReportText.folder(0, "Falls | through: the floor!") == "19700101-000000-falls-through-the-floor" and ReportText.folder(0, "???") == "19700101-000000")
end

-- Every part of the form is under a finger somewhere, and on a phone the buttons stay over its keyboard, which takes the lower six tenths.
local function assert_places()
    local rows = { "words", "attach", "save", "cancel" }
    for _, size in ipairs({ { 1280, 720 }, { 2340, 1080 }, { 1080, 2340 } }) do
        local seen, lowest = {}, {}
        for y = 0, size[2], 4 do
            for x = 0, size[1], 8 do
                local row = BugReportRender.at(rows, "glass", size[1], size[2], x, y)
                if row then seen[row], lowest[row] = true, y end
            end
        end
        assert(seen[1] and seen[2] and seen[3] and seen[4])
        assert(lowest[3] < size[2] * 0.4 and lowest[4] < size[2] * 0.4, "the keyboard lies over the buttons")
    end
end

-- A phone's reports reach the folder a computer reads, whole and once.
local function assert_shelf()
    local ReportShelf = require("love.app.report_shelf")
    local shelf, real = os.tmpname(), love
    os.remove(shelf)
    local texts = { ["bug-reports/a/report.json"] = "{}", ["bug-reports/a/README.md"] = "words", ["bug-reports/half/screen.png"] = "P" }
    local lists = { ["bug-reports"] = { "a", "half" }, ["bug-reports/a"] = { "report.json", "README.md" } }
    love = { filesystem = { getDirectoryItems = function(path) return lists[path] end, getInfo = function(path) return texts[path] and {} end, read = function(path) return texts[path] end } }
    local function make(path) os.execute("mkdir -p '" .. path .. "'") end
    assert(ReportShelf.fill("bug-reports", shelf .. "/", make) == 1 and ReportShelf.fill("bug-reports", shelf .. "/", make) == 0, "a report is not shared, or twice")
    local file = assert(io.open(shelf .. "/bug-reports/a/README.md"), "a report is shared without its words")
    assert(file:read("*a") == "words")
    file:close()
    for _, path in ipairs({ "/a/README.md", "/a/report.json", "/a", "" }) do os.remove(shelf .. "/bug-reports" .. path) end
    os.remove(shelf)
    love = real
end

function Selftest.run()
    assert_text()
    assert_shelf()
    assert_places()
    assert_form()
    return true
end

return Selftest
