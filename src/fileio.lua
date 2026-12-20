local FileIO = {}

FileIO.INPUT_FILE   = "input.txt"
FileIO.RESULTS_FILE = "results.csv"
FileIO.MAX_NUMBERS  = 300

local CSV_HEADER = "date,algorithm,size,source,comparisons,swaps_writes,time_ms\n"

-- Extracts every number from a text using Lua string patterns
function FileIO.parseNumbers(text)
    local arr = {}
    for token in text:gmatch("%-?%d+%.?%d*") do
        arr[#arr + 1] = tonumber(token)
    end
    return arr
end

local function validate(arr)
    if #arr < 2 then
        return nil, "the file must contain at least 2 numbers"
    end
    if #arr > FileIO.MAX_NUMBERS then
        return nil, "the file has " .. #arr .. " numbers (max " .. FileIO.MAX_NUMBERS .. ")"
    end
    return arr
end

function FileIO.loadArray(path)
    if not love.filesystem.getInfo(path) then
        return nil, "file not found: " .. path
    end
    local content, err = love.filesystem.read(path)
    if not content then return nil, err end
    return validate(FileIO.parseNumbers(content))
end

-- Saves the numbers the user typed into input.txt
function FileIO.saveInput(text)
    return love.filesystem.write(FileIO.INPUT_FILE, text)
end

-- Reads a .txt file dragged onto the window
function FileIO.loadDroppedFile(file)
    local ok = file:open("r")
    if not ok then return nil, "could not open the dropped file" end
    local content = file:read()
    file:close()
    return validate(FileIO.parseNumbers(content or ""))
end

-- Appends one line to results.csv (creates it with a header first)
function FileIO.saveResult(r)
    if not love.filesystem.getInfo(FileIO.RESULTS_FILE) then
        local ok, err = love.filesystem.write(FileIO.RESULTS_FILE, CSV_HEADER)
        if not ok then return false, err end
    end
    local line = string.format("%s,%s,%d,%s,%d,%d,%.3f\n",
        os.date("%Y-%m-%d %H:%M:%S"), r.algorithm, r.size, r.source,
        r.comparisons, r.swaps, r.timeMs)
    return love.filesystem.append(FileIO.RESULTS_FILE, line)
end

-- Reads results.csv back into a list of tables (skips the header)
function FileIO.loadResults()
    local rows = {}
    if not love.filesystem.getInfo(FileIO.RESULTS_FILE) then return rows end

    local first = true
    for line in love.filesystem.lines(FileIO.RESULTS_FILE) do
        if first then
            first = false
        else
            local date, algo, size, source, comps, swaps, ms =
                line:match("^([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*),([^,]*)")
            if date then
                rows[#rows + 1] = {
                    date = date, algorithm = algo, size = tonumber(size), source = source,
                    comparisons = tonumber(comps), swaps = tonumber(swaps), timeMs = tonumber(ms),
                }
            end
        end
    end
    return rows
end

return FileIO