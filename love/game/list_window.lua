-- The part of a long list that a window shows: it goes along only as far as the hand needs, and a finger may push it.
local ListWindow = {}

-- How many lines stand above the shown ones, when `first` did so far and the hand is on `cursor`.
function ListWindow.first(first, cursor, shown, count)
    first = math.min(math.max(first, cursor - shown), cursor - 1)
    return math.max(0, math.min(first, count - shown))
end

-- The list pushed on by some lines. Answers the lines above and where the hand is: it stays in view.
function ListWindow.push(first, cursor, shown, count, lines)
    first = math.max(0, math.min(first + lines, count - shown))
    return first, math.max(first + 1, math.min(cursor, first + shown, math.max(count, 1)))
end

return ListWindow
