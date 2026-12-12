local BUTTON_WIDTH = 160
local BUTTON_HEIGHT = 48
local TOP_MARGIN = 12
local PRESS_DURATION = 0.2
local SHAKE_DISTANCE = 6
local SHAKE_CYCLES = 3
local MENU_SIZE = 48
local ROW_HEIGHT = 48
local SLIDE_DURATION = 0.18s
local FONT_PATH = "assets/fonts/SLEIGothicOTF.otf"
local MENU_FONT_SIZE = 16

local sidebarOpen = false
local sidebarProgress = 0
local toggles = {false, false, false}
local menuFont

local normalColor = {1, 1, 56 / 255, 1}
local pressedColor = {146 / 255, 1, 56 / 255, 1}
local buttons = {
    {label = "주사위 추가", atBottom = false, pressTime = PRESS_DURATION},
    {label = "주사위 삭제", atBottom = true, pressTime = PRESS_DURATION},
}

local function safeArea()
    if love.window.getSafeArea then
        return love.window.getSafeArea()
    end
    return 0, 0, love.graphics.getDimensions()
end

local function buttonBounds(button)
    local safeX, safeY, safeWidth, safeHeight = safeArea()
    local width = math.min(BUTTON_WIDTH, math.max(1, safeWidth - 2 * (MENU_SIZE + 2 * TOP_MARGIN + SHAKE_DISTANCE)))
    local x = safeX + (safeWidth - width) / 2
    local y = safeY + TOP_MARGIN
    if button.atBottom then
        y = safeY + safeHeight - TOP_MARGIN - BUTTON_HEIGHT
    end
    return x, y, width, BUTTON_HEIGHT
end

local function contains(x, y, left, top, width, height)
    return x >= left and x <= left + width and y >= top and y <= top + height
end

local function sidebarLayout()
    local safeX, safeY, safeWidth = safeArea()
    local width = math.min(280, safeWidth * 0.78)
    local progress = 1 - (1 - sidebarProgress)^3
    local panelRight = (safeX + width) * progress
    return safeX + TOP_MARGIN, safeY + TOP_MARGIN, width - 2 * TOP_MARGIN,
        panelRight, panelRight - safeX - width
end

local function handlePress(x, y)
    local left, top, rowWidth, panelRight, slide = sidebarLayout()
    if sidebarOpen then
        if x > panelRight or contains(x, y, left + slide, top, MENU_SIZE, MENU_SIZE) then
            sidebarOpen = false
            return
        end
        for index = 1, #toggles do
            local rowY = top + MENU_SIZE + 8 + (index - 1) * ROW_HEIGHT
            if contains(x, y, left + slide, rowY, rowWidth, ROW_HEIGHT - 4) then
                toggles[index] = not toggles[index]
                return
            end
        end
        return
    end
    if sidebarProgress > 0 then
        return
    end
    if contains(x, y, left, top, MENU_SIZE, MENU_SIZE) then
        sidebarOpen = true
        return
    end
    for _, button in ipairs(buttons) do
        if contains(x, y, buttonBounds(button)) then
            button.pressTime = 0
            return
        end
    end
end

local function drawMenuIcon(x, y, close)
    local g = love.graphics
    g.setColor(0.91, 0.92, 0.93)
    g.rectangle("fill", x, y, MENU_SIZE, MENU_SIZE, 8, 8)
    g.setColor(0.13, 0.16, 0.20)
    g.setLineWidth(2)
    if close then
        g.line(x + 17, y + 17, x + 31, y + 31)
        g.line(x + 31, y + 17, x + 17, y + 31)
        return
    end
    for offset = 18, 30, 6 do
        g.line(x + 15, y + offset, x + 33, y + offset)
    end
end

local function drawSidebar()
    local g = love.graphics
    local left, top, rowWidth, panelRight, slide = sidebarLayout()
    if sidebarProgress == 0 then
        drawMenuIcon(left, top, false)
        return
    end

    local width, height = g.getDimensions()
    g.setColor(0, 0, 0, 0.42 * sidebarProgress)
    g.rectangle("fill", 0, 0, width, height)
    g.setColor(1, 1, 1)
    g.rectangle("fill", 0, 0, panelRight, height)
    left = left + slide
    drawMenuIcon(left, top, true)

    g.setFont(menuFont)
    for index, enabled in ipairs(toggles) do
        local rowY = top + MENU_SIZE + 8 + (index - 1) * ROW_HEIGHT
        local rowCenter = rowY + (ROW_HEIGHT - 4) / 2
        if enabled then
            g.setColor(0.86, 0.95, 0.82)
        else
            g.setColor(0.93, 0.94, 0.95)
        end
        g.rectangle("fill", left, rowY, rowWidth, ROW_HEIGHT - 4, 8, 8)
        g.setColor(0.13, 0.16, 0.20)
        local textY = rowCenter - menuFont:getHeight() / 2
        g.print("연습" .. index, left + 12, textY)
        g.printf(enabled and "ON" or "OFF", left, textY, rowWidth - 12, "right")
    end
end

function love.load()
    local gray = 243 / 255
    love.graphics.setBackgroundColor(gray, gray, gray)
    menuFont = love.graphics.newFont(FONT_PATH, MENU_FONT_SIZE)
end

function love.update(dt)
    for _, button in ipairs(buttons) do
        button.pressTime = math.min(PRESS_DURATION, button.pressTime + dt)
    end
    local step = dt / SLIDE_DURATION
    if sidebarOpen then
        sidebarProgress = math.min(1, sidebarProgress + step)
    else
        sidebarProgress = math.max(0, sidebarProgress - step)
    end
end

local function drawButton(button)
    local x, y, width, height = buttonBounds(button)
    if button.pressTime < PRESS_DURATION then
        local progress = button.pressTime / PRESS_DURATION
        local offset = SHAKE_DISTANCE * (1 - progress) * math.sin(2 * math.pi * SHAKE_CYCLES * progress)
        x = x + offset
        love.graphics.setColor(pressedColor)
    else
        love.graphics.setColor(normalColor)
    end
    love.graphics.rectangle("fill", x, y, width, height, 8, 8)
    love.graphics.setColor(0.13, 0.16, 0.20)
    love.graphics.setFont(menuFont)
    local textWidth = menuFont:getWidth(button.label)
    local scale = math.min(1, width / math.max(1, textWidth + 16))
    local textX = x + (width - textWidth * scale) / 2
    local textY = y + (height - menuFont:getHeight() * scale) / 2
    love.graphics.print(button.label, textX, textY, 0, scale, scale)
end

function love.draw()
    for _, button in ipairs(buttons) do
        drawButton(button)
    end
    drawSidebar()
end

function love.mousepressed(x, y, button, isTouch)
    if button == 1 and not isTouch then
        handlePress(x, y)
    end
end

function love.touchpressed(_, x, y)
    handlePress(x, y)
end
