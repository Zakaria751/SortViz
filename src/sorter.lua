local Sorter = {}
Sorter.__index = Sorter          

local BENCHMARK_RUNS = 1000      

local function copyArray(t)
    local c = {}
    for i = 1, #t do c[i] = t[i] end
    return c
end

function Sorter.isSorted(arr)
    for i = 2, #arr do
        if arr[i - 1] > arr[i] then return false end
    end
    return true
end

-- pause = coroutine.yield when animating, nil when benchmarking
function Sorter:makeContext(pause)
    local s = self
    local ctx = { arr = s.arr }

    function ctx.greater(i, j)
        s.comparisons = s.comparisons + 1
        local a, b = s.arr[i], s.arr[j]
        if pause then
            s.highlight = { [i] = "compare", [j] = "compare" }
            s.action = "Is " .. a .. " > " .. b .. " ?   " .. (a > b and "Yes" or "No")
            pause()
        end
        return a > b
    end

    function ctx.lessEqualValues(a, b, i, j)
        s.comparisons = s.comparisons + 1
        if pause then
            s.highlight = { [i] = "compare", [j] = "compare" }
            s.action = "Is " .. a .. " <= " .. b .. " ?   " .. (a <= b and "Yes" or "No")
            pause()
        end
        return a <= b
    end

    function ctx.swap(i, j)
        s.swaps = s.swaps + 1
        local a, b = s.arr[i], s.arr[j]
        s.arr[i], s.arr[j] = b, a                      
        if pause then
            s.highlight = { [i] = "swap", [j] = "swap" }
            s.action = "Swapping " .. a .. " and " .. b
            pause()
        end
    end

    function ctx.write(k, v)
        s.swaps = s.swaps + 1
        s.arr[k] = v
        if pause then
            s.highlight = { [k] = "swap" }
            s.action = "Merging: putting " .. v .. " at position " .. k
            pause()
        end
    end

    function ctx.setPivot(i)
        s.pivot = i
    end

    return ctx
end

function Sorter.new(arr, algo)
    local self = setmetatable({}, Sorter)
    self.arr         = arr
    self.algo        = algo
    self.comparisons = 0
    self.swaps       = 0
    self.steps       = 0
    self.highlight   = {}
    self.pivot       = nil
    self.action      = ""
    self.done        = false

    local ctx = self:makeContext(coroutine.yield)
    self.co = coroutine.create(function() algo.fn(ctx) end)
    return self
end

-- Runs the algorithm until its next pause (one comparison or one swap)
function Sorter:step()
    if self.done then return end
    local ok, err = coroutine.resume(self.co)
    if not ok then error(err) end
    self.steps = self.steps + 1
    if coroutine.status(self.co) == "dead" then
        self.done      = true
        self.highlight = {}
        self.pivot     = nil
    end
end

-- Runs the algorithm once on a copy (no animation) and returns its counters
local function runOnce(original, algo)
    local s = setmetatable({
        arr = copyArray(original), comparisons = 0, swaps = 0, highlight = {},
    }, Sorter)
    algo.fn(s:makeContext(nil))
    return s
end


function Sorter.benchmark(original, algo)
    local result = runOnce(original, algo)       -- counters + check it is sorted

    local t0 = love.timer.getTime()
    for _ = 1, BENCHMARK_RUNS do
        runOnce(original, algo)
    end
    local ms = (love.timer.getTime() - t0) * 1000 / BENCHMARK_RUNS

    return {
        comparisons = result.comparisons,
        swaps       = result.swaps,
        timeMs      = ms,
        sorted      = Sorter.isSorted(result.arr),
    }
end

return Sorter