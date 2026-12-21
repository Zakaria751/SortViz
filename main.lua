local UI         = require("src.ui")
local Algorithms = require("src.algorithms")
local Sorter     = require("src.sorter")
local FileIO     = require("src.fileio")

local MAX_BARS     = 30    -- more than this and the numbers do not fit above the bars
local DEFAULT_SIZE = 15    -- size of the random array shown when the program starts

local state = {
    arr            = {},        -- numbers currently drawn
    original       = {},        -- copy before sorting (used by Reset)
    source         = "random",  -- where the numbers came from: random / typed
    minV           = 0,
    maxV           = 1,
    algoIndex      = 1,
    sorter         = nil,
    running        = false,
    stepsPerSecond = 2,
    accumulator    = 0,
    message        = "",
    results        = {},
}

local buttons, algoButtons = {}, {}
local playButton, speedSlider, inputBox, sizeBox
local fonts = {}

local BARS = { x = 40, y = 205, w = 1020, h = 280 }

local COLORS = {
    bg      = { 0.09, 0.10, 0.13 },
    bar     = { 0.35, 0.60, 0.95 },
    compare = { 1.00, 0.82, 0.25 },
    swap    = { 0.95, 0.35, 0.35 },
    pivot   = { 0.75, 0.45, 0.95 },
    sorted  = { 0.35, 0.85, 0.50 },
    text    = { 0.92, 0.93, 0.95 },
    muted   = { 0.60, 0.63, 0.70 },
}

local function copyArray(t)
    local c = {}
    for i = 1, #t do c[i] = t[i] end
    return c
end

local function setMessage(msg)
    state.message = msg
end

local function currentAlgo()
    return Algorithms.list[state.algoIndex]
end

local function setArray(arr, source)
    state.original = copyArray(arr)
    state.arr      = copyArray(arr)
    state.source   = source
    state.minV, state.maxV = math.huge, -math.huge
    for _, v in ipairs(arr) do
        if v < state.minV then state.minV = v end
        if v > state.maxV then state.maxV = v end
    end
    state.sorter  = nil
    state.running = false
end

-- returns an error message if the array has a bad size, nil if it is fine
local function checkSize(arr)
    if #arr < 2 then return "Error: enter at least 2 numbers" end
    if #arr > MAX_BARS then return "Error: maximum " .. MAX_BARS .. " numbers" end
    return nil
end

-- slider position (0..1) -> 0.5 .. 30 steps per second
local function speedFromT(t) return 0.5 * 60 ^ t end

local function randomArray(size)
    local arr = {}
    for i = 1, size do
        arr[i] = love.math.random(1, 99)
    end
    setArray(arr, "random")
    setMessage("Generated " .. size .. " random numbers")
end

-- Reads the size the user typed in the Size box, checks it, then makes the random array
local function randomFromSizeBox()
    local size = tonumber(sizeBox.text)
    if not size or size ~= math.floor(size) then
        setMessage("Error: type the array size in the Size box (a whole number from 2 to " .. MAX_BARS .. ")")
        return
    end
    if size < 2 or size > MAX_BARS then
        setMessage("Error: size must be from 2 to " .. MAX_BARS)
        return
    end
    sizeBox.focused = false
    randomArray(size)
end

-- Uses the numbers the user typed in the text box
local function useTypedNumbers(text)
    local arr = FileIO.parseNumbers(text)
    local err = checkSize(arr)
    if err then setMessage(err) return end
    setArray(arr, "typed")
    inputBox.focused = false
    setMessage("Using your " .. #arr .. " numbers")
end

local function resetArray()
    state.arr     = copyArray(state.original)
    state.sorter  = nil
    state.running = false
    setMessage("Numbers reset to their original order")
end

local function selectAlgorithm(i)
    state.algoIndex = i
    for k, b in ipairs(algoButtons) do b.selected = (k == i) end
    if state.sorter then resetArray() end
    setMessage("Selected " .. Algorithms.list[i].name)
end

-- Called once when the animation finishes: save the result to results.csv
local function onSortFinished()
    local s     = state.sorter
    local bench = Sorter.benchmark(state.original, currentAlgo())
    FileIO.saveResult({
        algorithm   = currentAlgo().name,
        size        = #state.original,
        source      = state.source,
        comparisons = s.comparisons,
        swaps       = s.swaps,
        timeMs      = bench.timeMs,
    })
    state.results = FileIO.loadResults()        -- read the file back to show it
    setMessage("Done! Result saved to results.csv")
end

local function startOrPause()
    if state.sorter == nil or state.sorter.done then
        if state.sorter and state.sorter.done then
            state.arr = copyArray(state.original)   -- run again from the start
        end
        state.sorter      = Sorter.new(state.arr, currentAlgo())
        state.accumulator = 0
        state.running     = true
        setMessage("Sorting with " .. currentAlgo().name .. "...")
    else
        state.running = not state.running
        setMessage(state.running and "Resumed" or "Paused")
    end
end

-- Runs all 4 algorithms on the same numbers and saves their results
local function compareAll()
    for _, algo in ipairs(Algorithms.list) do
        local r = Sorter.benchmark(state.original, algo)
        FileIO.saveResult({
            algorithm   = algo.name,
            size        = #state.original,
            source      = state.source,
            comparisons = r.comparisons,
            swaps       = r.swaps,
            timeMs      = r.timeMs,
        })
    end
    state.results = FileIO.loadResults()
    setMessage("Compared all 4 algorithms on the same numbers (see table below)")
end

function love.load()
    love.math.setRandomSeed(os.time())
    fonts.title  = love.graphics.newFont(22)
    fonts.big    = love.graphics.newFont(18)
    fonts.normal = love.graphics.newFont(14)
    fonts.small  = love.graphics.newFont(12)
    love.graphics.setFont(fonts.normal)

    -- Row 1: algorithms
    for i, algo in ipairs(Algorithms.list) do
        local b = UI.newButton(algo.name, 200 + (i - 1) * 180, 50, 170, 34,
            function() selectAlgorithm(i) end)
        algoButtons[i] = b
        table.insert(buttons, b)
    end
    algoButtons[1].selected = true

    -- Row 2: numbers (the user types them, or chooses a size for a random array)
    inputBox = UI.newTextBox(200, 95, 440, 34, "Type numbers, e.g. 5 3 8 1 9  then Enter", useTypedNumbers)
    table.insert(buttons, UI.newButton("Use Numbers", 650, 95, 130, 34,
        function() useTypedNumbers(inputBox.text) end))

    sizeBox = UI.newTextBox(790, 95, 90, 34, "Size", function() randomFromSizeBox() end)
    table.insert(buttons, UI.newButton("Random Array", 890, 95, 190, 34, randomFromSizeBox))

    -- Row 3: run
    playButton = UI.newButton("Start", 200, 140, 130, 34, startOrPause)
    table.insert(buttons, playButton)
    table.insert(buttons, UI.newButton("Reset", 340, 140, 130, 34, resetArray))
    table.insert(buttons, UI.newButton("Compare All", 920, 140, 160, 34, compareAll))

    local startT = math.log(state.stepsPerSecond / 0.5) / math.log(60)
    speedSlider = UI.newSlider(520, 163, 300, startT,
        function(t) return string.format("Speed: %.1f steps/sec", speedFromT(t)) end,
        function(t) state.stepsPerSecond = speedFromT(t) end)

    randomArray(DEFAULT_SIZE)
    state.results = FileIO.loadResults()
    setMessage("Welcome! Type numbers, or type a size and press Random Array, then press Start.")
end

function love.update(dt)
    speedSlider:update()

    if state.running then
        playButton.label = "Pause"
    elseif state.sorter and not state.sorter.done then
        playButton.label = "Resume"
    else
        playButton.label = "Start"
    end

    -- run as many steps as the speed allows in this frame
    if state.running and state.sorter and not state.sorter.done then
        state.accumulator = state.accumulator + dt * state.stepsPerSecond
        while state.accumulator >= 1 do
            state.accumulator = state.accumulator - 1
            state.sorter:step()
            if state.sorter.done then
                state.running = false
                onSortFinished()
                break
            end
        end
    end
end

local function drawControls()
    love.graphics.setFont(fonts.title)
    love.graphics.setColor(COLORS.text)
    love.graphics.print("SortViz - Sorting Algorithms Visualizer", 20, 10)

    love.graphics.setFont(fonts.normal)
    love.graphics.setColor(COLORS.compare)
    love.graphics.printf(currentAlgo().name .. "   " .. currentAlgo().complexity, 20, 16, 1060, "right")

    love.graphics.setColor(COLORS.muted)
    love.graphics.print("1. Algorithm", 20, 58)
    love.graphics.print("2. Numbers", 20, 103)
    love.graphics.print("3. Run", 20, 148)

    for _, b in ipairs(buttons) do b:draw() end
    inputBox:draw()
    sizeBox:draw()
    speedSlider:draw()
end

local function drawLegend()
    local items = {
        { "Normal", COLORS.bar }, { "Comparing", COLORS.compare }, { "Swapping / Moving", COLORS.swap },
        { "Pivot (Quick Sort)", COLORS.pivot }, { "Sorted", COLORS.sorted },
    }
    local x = BARS.x
    love.graphics.setFont(fonts.small)
    for _, item in ipairs(items) do
        love.graphics.setColor(item[2])
        love.graphics.rectangle("fill", x, 184, 12, 12, 2, 2)
        love.graphics.setColor(COLORS.muted)
        love.graphics.print(item[1], x + 18, 183)
        x = x + 40 + fonts.small:getWidth(item[1])
    end
end

local function drawBars()
    local arr   = state.arr
    local n     = #arr
    local bw    = BARS.w / n
    local range = math.max(state.maxV - state.minV, 1)
    local s     = state.sorter

    love.graphics.setFont(fonts.normal)
    for i = 1, n do
        local h = 20 + (arr[i] - state.minV) / range * (BARS.h - 45)
        local x = BARS.x + (i - 1) * bw + 2
        local y = BARS.y + BARS.h - h

        if s and s.done then
            love.graphics.setColor(COLORS.sorted)
        elseif s and s.pivot == i then
            love.graphics.setColor(COLORS.pivot)
        elseif s and s.highlight[i] == "compare" then
            love.graphics.setColor(COLORS.compare)
        elseif s and s.highlight[i] == "swap" then
            love.graphics.setColor(COLORS.swap)
        else
            love.graphics.setColor(COLORS.bar)
        end
        love.graphics.rectangle("fill", x, y, bw - 4, h, 3, 3)

        -- the number above the bar
        love.graphics.setColor(COLORS.text)
        love.graphics.printf(tostring(arr[i]), x, y - 20, bw - 4, "center")
    end
end

-- The sentence that explains the current step
local function stepText()
    local s = state.sorter
    if s == nil then return "Press Start to begin sorting." end
    if s.done then return "Finished! The numbers are sorted from smallest to largest." end
    if s.action == "" then return "Starting " .. currentAlgo().name .. "..." end
    return "Step " .. s.steps .. ":   " .. s.action
end

local function drawInfo()
    local s = state.sorter

    love.graphics.setFont(fonts.big)
    love.graphics.setColor(COLORS.compare)
    love.graphics.print(stepText(), BARS.x, 493)

    local status = "Ready"
    if s and s.done then status = "Done"
    elseif s and state.running then status = "Sorting"
    elseif s then status = "Paused" end

    love.graphics.setFont(fonts.normal)
    love.graphics.setColor(COLORS.text)
    love.graphics.print(string.format("Comparisons: %d      Swaps: %d      Status: %s      Numbers: %s",
        s and s.comparisons or 0, s and s.swaps or 0, status, state.source), BARS.x, 521)

    love.graphics.setColor(COLORS.sorted)
    love.graphics.print(state.message, BARS.x, 543)
end

local function drawResults()
    local cols    = { 0, 160, 240, 320, 450, 580 }
    local headers = { "Algorithm", "Size", "Numbers", "Comparisons", "Swaps", "Time (ms)" }
    local y = 565

    love.graphics.setFont(fonts.small)
    love.graphics.setColor(COLORS.muted)
    for c, h in ipairs(headers) do love.graphics.print(h, BARS.x + cols[c], y) end
    love.graphics.print("(last 4 results from results.csv)", BARS.x + 700, y)

    love.graphics.setColor(COLORS.text)
    local rows = state.results
    for i = math.max(1, #rows - 3), #rows do
        y = y + 17
        local r = rows[i]
        local values = { r.algorithm, tostring(r.size), r.source, tostring(r.comparisons),
                         tostring(r.swaps), string.format("%.4f", r.timeMs or 0) }
        for c, v in ipairs(values) do love.graphics.print(v, BARS.x + cols[c], y) end
    end
end

function love.draw()
    love.graphics.clear(COLORS.bg[1], COLORS.bg[2], COLORS.bg[3])
    drawControls()
    drawLegend()
    drawBars()
    drawInfo()
    drawResults()
end

function love.mousepressed(mx, my, button)
    -- clicking a box focuses it, clicking anywhere else unfocuses it
    local inInput = inputBox:mousepressed(mx, my, button)
    local inSize  = sizeBox:mousepressed(mx, my, button)
    if inInput or inSize then return end

    for _, b in ipairs(buttons) do
        if b:mousepressed(mx, my, button) then return end
    end
    speedSlider:mousepressed(mx, my, button)
end

function love.mousereleased()
    speedSlider:mousereleased()
end

function love.keypressed(key)
    -- while the user is typing in a box, keys go to that box only
    if inputBox:keypressed(key) then return end
    if sizeBox:keypressed(key) then return end
    if key == "space" then startOrPause() end
    if key == "escape" then love.event.quit() end
end

-- Called by LÖVE for every character the user types
function love.textinput(t)
    inputBox:textinput(t)
    sizeBox:textinput(t)
end