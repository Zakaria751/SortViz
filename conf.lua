-- conf.lua
-- LÖVE reads this file before anything else to configure the window.

function love.conf(t)
    t.identity      = "SortViz"          -- name of the save folder (results.csv and input.txt are written there)
    t.window.title  = "SortViz - Interactive Sorting Algorithms Visualizer"
    t.window.width  = 1100
    t.window.height = 650
    t.window.resizable = false
    t.window.vsync  = 1
end