local BUTTON_WIDTH = 160
local BUTTON_HEIGHT = 48
local TOP_MARGIN = 12
local PRESS_DURATION = 0.2
local SHAKE_DISTANCE = 6
local SHAKE_CYCLES = 3

local normalColor = {1, 1, 56 / 255, 1}
local pressedColor = {146 / 255, 1, 56 / 255, 1}
local pressTime = PRESS_DURATION

local function buttonBounds()
    local windowWidth = love.graphics.getWidth()
    local safeX, safeY, safeWidth = 0, 0, windowWidth
    if love.window.getSafeArea then
        safeX, safeY, safeWidth = love.window.getSafeArea()
    end

    local width = math.min(BUTTON_WIDTH, math.max(1, safeWidth - 2 * TOP_MARGIN))
    local x = safeX + (safeWidth - width) / 2
    return x, safeY + TOP_MARGIN, width, BUTTON_HEIGHT
end

local function pressButton(x, y)
    local left, top, width, height = buttonBounds()
    if x >= left and x <= left + width and y >= top and y <= top + height then
        pressTime = 0
    end
end

function love.load()
    local gray = 243 / 255
    love.graphics.setBackgroundColor(gray, gray, gray)
end

function love.update(dt)
    pressTime = math.min(PRESS_DURATION, pressTime + dt)
end

function love.draw()
    local x, y, width, height = buttonBounds()
    if pressTime < PRESS_DURATION then
        local progress = pressTime / PRESS_DURATION
        local offset = SHAKE_DISTANCE * (1 - progress) * math.sin(2 * math.pi * SHAKE_CYCLES * progress)
        x = x + offset
        love.graphics.setColor(pressedColor)
    else
        love.graphics.setColor(normalColor)
    end
    love.graphics.rectangle("fill", x, y, width, height, 8, 8)
end

function love.mousepressed(x, y, button, isTouch)
    if button == 1 and not isTouch then
        pressButton(x, y)
    end
end

function love.touchpressed(_, x, y)
    pressButton(x, y)
end
