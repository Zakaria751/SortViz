
local Algorithms = {}

-- 1) Bubble Sort - O(n^2)
function Algorithms.bubble(ctx)
    local n = #ctx.arr
    for i = 1, n - 1 do
        local swapped = false
        for j = 1, n - i do
            if ctx.greater(j, j + 1) then
                ctx.swap(j, j + 1)
                swapped = true
            end
        end
        if not swapped then break end      -- already sorted -> stop early
    end
end

-- 2) Insertion Sort - O(n^2)
function Algorithms.insertion(ctx)
    local n = #ctx.arr
    for i = 2, n do
        local j = i
        while j > 1 and ctx.greater(j - 1, j) do
            ctx.swap(j - 1, j)
            j = j - 1
        end
    end
end

-- 3) Merge Sort - O(n log n), divide and conquer
local function merge(ctx, l, m, r)
    local arr = ctx.arr
    local left, right = {}, {}
    for i = l, m     do left[#left + 1]   = arr[i] end
    for i = m + 1, r do right[#right + 1] = arr[i] end

    local i, j, k = 1, 1, l
    while i <= #left and j <= #right do
        if ctx.lessEqualValues(left[i], right[j], k, m + j) then
            ctx.write(k, left[i]);  i = i + 1
        else
            ctx.write(k, right[j]); j = j + 1
        end
        k = k + 1
    end
    while i <= #left  do ctx.write(k, left[i]);  i = i + 1; k = k + 1 end
    while j <= #right do ctx.write(k, right[j]); j = j + 1; k = k + 1 end
end

local function mergeSort(ctx, l, r)
    if l >= r then return end
    local m = math.floor((l + r) / 2)
    mergeSort(ctx, l, m)
    mergeSort(ctx, m + 1, r)
    merge(ctx, l, m, r)
end

function Algorithms.merge(ctx)
    mergeSort(ctx, 1, #ctx.arr)
end

-- 4) Quick Sort - O(n log n) average (Lomuto partition, last element = pivot)
local function partition(ctx, lo, hi)
    ctx.setPivot(hi)
    local i = lo - 1
    for j = lo, hi - 1 do
        if not ctx.greater(j, hi) then          -- arr[j] <= pivot
            i = i + 1
            if i ~= j then ctx.swap(i, j) end
        end
    end
    if i + 1 ~= hi then ctx.swap(i + 1, hi) end
    ctx.setPivot(nil)
    return i + 1
end

local function quickSort(ctx, lo, hi)
    if lo < hi then
        local p = partition(ctx, lo, hi)
        quickSort(ctx, lo, p - 1)
        quickSort(ctx, p + 1, hi)
    end
end

function Algorithms.quick(ctx)
    quickSort(ctx, 1, #ctx.arr)
end

-- List used by the GUI
Algorithms.list = {
    { name = "Bubble Sort",    fn = Algorithms.bubble,    complexity = "O(n^2)" },
    { name = "Insertion Sort", fn = Algorithms.insertion, complexity = "O(n^2)" },
    { name = "Merge Sort",     fn = Algorithms.merge,     complexity = "O(n log n)" },
    { name = "Quick Sort",     fn = Algorithms.quick,     complexity = "O(n log n) avg" },
}

return Algorithms