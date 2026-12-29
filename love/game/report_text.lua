-- The text of a bug report in the form all the project family's programs write (format "bug-report/1"): report.json for a program and
-- README.md for a person.
local ReportText = {}

local ESCAPES = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }

local function quoted(text)
    return '"' .. tostring(text):gsub('[%c"\\]', function(letter) return ESCAPES[letter] or ("\\u%04x"):format(letter:byte()) end) .. '"'
end

local function list(items, write)
    local parts = {}
    for index, item in ipairs(items) do parts[index] = write(item) end
    return "[" .. table.concat(parts, ", ") .. "]"
end

-- The words' first line, which says what it is about.
function ReportText.summary(words) return words:match("^%s*([^\n]-)%s*$") or words:match("^%s*([^\n]-)%s*\n") or "" end

-- The name of a report's folder: when, and the first words.
function ReportText.folder(time, summary)
    local slug = summary:lower():gsub("[^%w]+", "-"):gsub("^%-+", ""):sub(1, 40):gsub("%-+$", "")
    return os.date("!%Y%m%d-%H%M%S", time) .. (slug ~= "" and "-" .. slug or "")
end

-- `report` { application, time, summary, words, facts { { name, value } }, attachments { { file, role, label } }, reproduction { summary, steps } or nil }.
function ReportText.json(report)
    local fields = { '"format": "bug-report/1"', '"application": ' .. quoted(report.application), '"created": ' .. quoted(os.date("!%Y-%m-%dT%H:%M:%SZ", report.time)),
        '"summary": ' .. quoted(report.summary), '"description": ' .. quoted(report.words),
        '"facts": ' .. list(report.facts, function(fact) return '{"name": ' .. quoted(fact[1]) .. ', "value": ' .. quoted(fact[2]) .. "}" end),
        '"attachments": ' .. list(report.attachments, function(file)
            return '{"file": ' .. quoted(file[1]) .. ', "role": ' .. quoted(file[2]) .. ', "label": ' .. quoted(file[3]) .. "}"
        end) }
    if report.reproduction then
        fields[#fields + 1] = '"reproduction": {"summary": ' .. quoted(report.reproduction.summary) .. ', "steps": ' .. list(report.reproduction.steps, quoted) .. ', "command": ""}'
    end
    return "{\n  " .. table.concat(fields, ",\n  ") .. "\n}\n"
end

function ReportText.readme(report)
    local lines = { "# " .. report.summary, "", report.application .. ", " .. os.date("!%Y-%m-%dT%H:%M:%SZ", report.time), "", report.words, "", "## Attachments", "" }
    for _, file in ipairs(report.attachments) do
        lines[#lines + 1] = ("- %s[%s](%s)"):format(file[2] == "screenshot" and "!" or "", file[3], file[1])
    end
    if report.reproduction then
        lines[#lines + 1] = "\n## Reproduction\n\n" .. report.reproduction.summary .. "\n"
        for index, step in ipairs(report.reproduction.steps) do lines[#lines + 1] = index .. ". " .. step end
    end
    lines[#lines + 1] = "\n## Facts\n\n| name | value |\n|---|---|"
    for _, fact in ipairs(report.facts) do lines[#lines + 1] = "| " .. fact[1] .. " | " .. tostring(fact[2]):gsub("|", "\\|"):gsub("\n", " ") .. " |" end
    return table.concat(lines, "\n") .. "\n"
end

return ReportText
