local BUTTON_WIDTH = 160
local BUTTON_HEIGHT = 48
local TOP_MARGIN = 12
local PRESS_DURATION = 0.2
local SHAKE_DISTANCE = 6
local SHAKE_CYCLES = 3
local MENU_SIZE = 48
local ROW_HEIGHT = 48
local SLIDE_DURATION = 0.18

local sidebarOpen = false
local sidebarProgress = 0
local toggles = {false, false, false}
local practiceLabel
local menuFont

-- Transparent "연습" label, embedded for mobile devices without a Korean font.
local practiceLabelPng = [[
iVBORw0KGgoAAAANSUhEUgAAAEYAAAAmCAYAAAB52u3eAAADPklEQVR42u2YW4hNURjH/2scd5k0eCDh0YNEPCiKXIrkAQ/u5FYa
MhMhD+QRD0YRD0ShRiIeRLxICYk05RJDJkZuw0yUkTE/D1Y6lr33OWfvfc4+Z5x/7Ze113fZ//193/rWJ5VRRi4whTIErJa03Vne
Yoy5GIPuvZJ6py11GGNqS+IPAJv5F0ti0v3V0fsDiPTTK7IwWglsAq4Cr4DvwDvgDrATGJkw4QMl9XWWU5KG5NPoWqCFYHyzBJkk
IgZY4+NXdb5IOUBuOBZETj6IAfoCjT7+NAH94yZlI4XBkgg+VgCnM+g/B6TiImUQ8MXDyANgPTAZWAycSYoYoB9Qn6WNC0BlHMTs
9lBeD/Tw2Luq0MQAc4AXHrq+AsuBNo93r4B5kU4q4L6jtAWoCth/ycOR18Az5/kYlhhgqI3WBh+CfwJz7d6Z9rj2wiNgAzAsV1JS
QKej7GQGmYUeDsyOUnxt/agFjtsU7gyIui+uHmA+0JohWhuAE9avVKY+ZpBHN/wkA59e74dFSWdjTKek6ZJWShoT0KHfkTTWGHPa
kT9n5W4EmBktaYWkWcaYjkzEEOLaYMI0jllgX8C7+5JWSZpkjGn0IbdJ0lRJSy2BYez8CcFuNl/TcSqDzKK4UylN5q7d1wk8Bo4C
E0PWzvHAEeBh2jc25KLgnuP8J9t2++2/7NNcPXae9yGIGQfMiOW4/Vtvf2AaMD4XoV0eH3AW6Omxd11SDV4SlzK/Bq8BqAamAMss
WbE3eMB+ksFh9xbqFq0PwHZJBz2q+MH/ZVBV4VPRD0mqy1FXnaQK4wNJW0qJmFRAL1ELPJK0R9KAAB1vJG11e4kIaJR0PQEunuZa
cyqBGuAa0Ay0A8+B8/Yy2SfpCV5BIyYtctpsmtQV2jmgu6QdbkSFiU5gm6ReaUuvjTHHSnLmawdRLi6HtP/Z0XMrUsRYpaMlDXaW
bxpj2rvqqZTtdGunpAXO2ghJTQn4PArYH0Kudz6IKSYMl1RTLBETB+ol3Y50RBZhKkWGMaZZUnNJd75FjismBCS1dnViyhFTqjXm
JRCHDyPsGDJbTACuhbDTr6sf11X6PSgvp1Ixp9JbOw7IBzrKv6GM0scvRTYUr00h/u8AAAAASUVORK5CYII=
]]

local normalColor = {1, 1, 56 / 255, 1}
local pressedColor = {146 / 255, 1, 56 / 255, 1}
local pressTime = PRESS_DURATION

local function safeArea()
    if love.window.getSafeArea then
        return love.window.getSafeArea()
    end
    return 0, 0, love.graphics.getDimensions()
end

local function buttonBounds()
    local safeX, safeY, safeWidth = safeArea()
    local width = math.min(BUTTON_WIDTH, math.max(1, safeWidth - 2 * (MENU_SIZE + 2 * TOP_MARGIN + SHAKE_DISTANCE)))
    local x = safeX + (safeWidth - width) / 2
    return x, safeY + TOP_MARGIN, width, BUTTON_HEIGHT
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
    if contains(x, y, buttonBounds()) then
        pressTime = 0
    end
end

local function drawMenuIcon(x, y, close)
    local g = love.graphics
    g.setColor(0.91, 0.92, 0.93)
    g.rectangle("fill", x, y, MENU_SIZE, MENU_SIZE, 8, 8)
    g.setColor(0.13, 0.16, 0.20)