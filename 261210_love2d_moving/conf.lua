function love.conf(t)
    t.window.width = 960
    t.window.height = 540
    -- Also permits portrait/landscape rotation on Android LÖVE 11.4+.
    t.window.resizable = true
    t.window.minwidth = 240
    t.window.minheight = 240
    t.window.highdpi = true
end
