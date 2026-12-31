-- On a phone the saved bug reports lie where only the game may look. A copy goes to the app's folder on the shared storage, where a computer
-- fetches it with `adb pull`. A report that is there is not copied again, so the ones of an older version follow at the next start.
local RomSetup = require("love.app.rom_setup")

local ReportShelf = {}

local function make_folder(path)
    local ffi = require("ffi")
    pcall(ffi.cdef, "int mkdir(const char *path, unsigned int mode);")
    ffi.C.mkdir(path, 511) -- one that is there already is as good
end

-- Copies `folder`'s reports, folders of files, to `shelf`. `make` creates a folder. Answers how many were copied.
function ReportShelf.fill(folder, shelf, make)
    local files, copied = love.filesystem, 0
    for _, report in ipairs(files.getDirectoryItems(folder)) do
        local from, to = folder .. "/" .. report, shelf .. folder .. "/" .. report
        local there = io.open(to .. "/report.json", "rb")
        if there then there:close()
        elseif files.getInfo(from .. "/report.json") then
            make(shelf .. folder)
            make(to)
            local names, whole = files.getDirectoryItems(from), true
            -- report.json is last: without it a report is not whole.
            table.sort(names, function(one, other) return one ~= "report.json" and (other == "report.json" or one < other) end)
            for _, name in ipairs(names) do
                local file, data = whole and io.open(to .. "/" .. name, "wb"), files.read(from .. "/" .. name)
                whole = file and data and file:write(data) and file:close() and true or false
            end
            if whole then copied = copied + 1 end
        end
    end
    return copied
end

function ReportShelf.share(folder)
    if love.system.getOS() ~= "Android" then return end
    local shelf = RomSetup.handed_folder(love.filesystem.getSaveDirectory())
    if not shelf then return end
    local ran, problem = pcall(ReportShelf.fill, folder, shelf, make_folder)
    if not ran then print("the bug reports could not be shared: " .. tostring(problem)) end
end

return ReportShelf
