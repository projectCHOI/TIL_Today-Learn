local ZOOM_END = 0.15
local FLIGHT_TIME = 2.00
local LAND_TIME = ZOOM_END + FLIGHT_TIME
local SHAKE_END = 0.30
local CAMERA_END = 0.45
local PARTICLE_LIFE = 0.35
local HIGHLIGHT_TIME = 0.45
local ROLL_END = LAND_TIME + HIGHLIGHT_TIME
local PEAK_ZOOM = 1.35
local PARTICLE_COUNT = 24
local VIEW_TILT = math.rad(50)
local VIEW_YAW = math.rad(22)
local TAU = 2 * math.pi

local pipLayouts = {
    {{0, 0}},
    {{-1, -1}, {1, 1}},
    {{-1, -1}, {0, 0}, {1, 1}},
    {{-1, -1}, {1, -1}, {-1, 1}, {1, 1}},
    {{-1, -1}, {1, -1}, {0, 0}, {-1, 1}, {1, 1}},
    {{-1, -1}, {1, -1}, {-1, 0}, {1, 0}, {-1, 1}, {1, 1}},
}

-- Each face stores its outward normal and two axes for drawing its pips.
-- Opposite faces sum to seven.
local faces = {
    {n = {0, 0, 1},  u = {1, 0, 0},  v = {0, 1, 0}},
    {n = {1, 0, 0},  u = {0, 0, -1}, v = {0, 1, 0}},
    {n = {0, 1, 0},  u = {1, 0, 0},  v = {0, 0, -1}},
    {n = {0, -1, 0}, u = {1, 0, 0},  v = {0, 0, 1}},
    {n = {-1, 0, 0}, u = {0, 0, 1},  v = {0, 1, 0}},
    {n = {0, 0, -1}, u = {-1, 0, 0}, v = {0, 1, 0}},
}

-- Pitch and yaw that bring each numbered face to the front of the cube.
local restingAngles = {
    {0, 0}, {0, -math.pi / 2}, {math.pi / 2, 0},
    {-math.pi / 2, 0}, {0, math.pi / 2}, {0, math.pi},
}
local corners = {{-0.5, -0.5}, {0.5, -0.5}, {0.5, 0.5}, {-0.5, 0.5}}

local dice = {}
local yellow = {1, 0.87, 0.03}
local roll
local buttonLabel

-- Rasterized "주사위 추가" label so Korean renders without a system font.
local labelPng = [[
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
]]

local function layout()
    local width, height = love.graphics.getDimensions()
    local safeX, safeY = 0, 0
    if love.window.getSafeArea then
        safeX, safeY, width, height = love.window.getSafeArea()
    end

    local buttonWidth = math.min(170, math.max(1, width - 24))
    local buttonHeight = 48
    local buttonY = safeY + 12
    local boardY = buttonY + buttonHeight + 12
    local boardHeight = math.max(1, safeY + height - boardY - 12)
    local columns = math.max(1, math.min(#dice, math.ceil(math.sqrt(#dice * width / boardHeight))))
    local rows = math.max(1, math.ceil(#dice / columns))
    local cellWidth, cellHeight = width / columns, boardHeight / rows
    local originalSize = math.min(260, math.min(width, height) * 0.33) * 0.5
    return {
        columns = columns, cellWidth = cellWidth, cellHeight = cellHeight,
        size = math.min(originalSize, cellWidth * 0.49, cellHeight * 0.44),
        boardX = safeX, boardY = boardY,
        buttonX = safeX + (width - buttonWidth) / 2,
        buttonY = buttonY, buttonWidth = buttonWidth, buttonHeight = buttonHeight,
    }
end

local function dieCenter(board, index)
    local row = math.floor((index - 1) / board.columns)
    local column = (index - 1) % board.columns
    local rowCount = math.min(board.columns, #dice - row * board.columns)
    local x = (board.columns - rowCount) * board.cellWidth / 2 + (column + 0.5) * board.cellWidth
    return board.boardX + x, board.boardY + (row + 0.5) * board.cellHeight
end

local function easeOutCubic(progress)
    return 1 - (1 - progress)^3
end

local function cameraPose(animation)
    if not animation then
        return 1, 0, 0
    end

    local elapsed = animation.elapsed
    if elapsed < ZOOM_END then
        return 1 + (PEAK_ZOOM - 1) * easeOutCubic(elapsed / ZOOM_END), 0, 0
    end
    if elapsed >= CAMERA_END then
        return 1, 0, 0
    end

    local progress = (elapsed - ZOOM_END) / (CAMERA_END - ZOOM_END)
    local scale = 1 + (PEAK_ZOOM - 1) * (1 - easeOutCubic(progress))
    local shakeProgress = math.min(1, (elapsed - ZOOM_END) / (SHAKE_END - ZOOM_END))
    local amplitude = 5 * (1 - shakeProgress)
    local phase = shakeProgress * math.pi * 8
    return scale, amplitude * math.cos(phase), amplitude * math.sin(phase)
end

local function diePose(size, die, animation)
    local start = restingAngles[die.face]
    if not animation or animation.elapsed < ZOOM_END or animation.landed then
        return 0, start[1], start[2]
    end

    local progress = (animation.elapsed - ZOOM_END) / FLIGHT_TIME
    local finish = restingAngles[animation.result]
    -- A parabolic flight with eased multi-axis rotation into the final face.
    local offset = -4 * size * progress * (1 - progress)
    local spin = 1 - (1 - progress)^2
    local pitch = start[1] + (finish[1] - start[1] + 3 * TAU) * spin
    local yaw = start[2] + (finish[2] - start[2] + 2 * TAU) * spin
    return offset, pitch, yaw
end

local function projection(pitch, yaw)
    local cp, sp = math.cos(pitch), math.sin(pitch)
    local cy, sy = math.cos(yaw), math.sin(yaw)
    local cv, sv = math.cos(VIEW_YAW), math.sin(VIEW_YAW)
    local ct, st = math.cos(VIEW_TILT), math.sin(VIEW_TILT)
    return function(a)
        local x, y, z = a[1], a[2], a[3]
        y, z = y * cp - z * sp, y * sp + z * cp
        x, z = x * cy + z * sy, -x * sy + z * cy
        x, z = x * cv + z * sv, -x * sv + z * cv
        return x, y * ct - z * st, y * st + z * ct
    end
end

local function visibleFaces(size, pitch, yaw)
    local project = projection(pitch, yaw)
    local visible = {}
    for number, side in ipairs(faces) do
        local nx, ny, depth = project(side.n)
        if depth > 1e-7 then
            local ux, uy = project(side.u)
            local vx, vy = project(side.v)
            local projected = {
                number = number, shade = 0.62 + 0.38 * depth,
                x = nx * size / 2, y = ny * size / 2,
                ux = ux * size, uy = uy * size,
                vx = vx * size, vy = vy * size,
                polygon = {},
            }
            for _, corner in ipairs(corners) do
                local polygon = projected.polygon
                polygon[#polygon + 1] = projected.x + projected.ux * corner[1] + projected.vx * corner[2]
                polygon[#polygon + 1] = projected.y + projected.uy * corner[1] + projected.vy * corner[2]
            end
            visible[#visible + 1] = projected
        end
    end
    return visible
end

local function containsPoint(polygon, x, y)
    -- Visible faces project to consistently ordered convex quadrilaterals.
    for index = 1, #polygon, 2 do
        local nextIndex = (index + 1) % #polygon + 1
        local ax, ay = polygon[index], polygon[index + 1]
        local bx, by = polygon[nextIndex], polygon[nextIndex + 1]
        if (bx - ax) * (y - ay) - (by - ay) * (x - ax) < -1e-7 then
            return false
        end
    end
    return true
end

local function dieContains(board, index, screenX, screenY, animation)
    local centerX, centerY = dieCenter(board, index)
    local scale, shakeX, shakeY = cameraPose(animation)
    local offset, pitch, yaw = diePose(board.size, dice[index], animation)
    local x = (screenX - centerX - shakeX) / scale
    local y = (screenY - centerY - shakeY) / scale - offset
    for _, side in ipairs(visibleFaces(board.size, pitch, yaw)) do
        if containsPoint(side.polygon, x, y) then
            return true
        end
    end
    return false
end

local function handlePress(x, y)
    local board = layout()
    if x >= board.buttonX and x <= board.buttonX + board.buttonWidth
        and y >= board.buttonY and y <= board.buttonY + board.buttonHeight then
        dice[#dice + 1] = {face = 1, color = yellow}
        return
    end
    if roll then
        return
    end

    for index = #dice, 1, -1 do
        if dieContains(board, index, x, y) then
            roll = {index = index, elapsed = 0, result = love.math.random(1, 6), landed = false}
            return
        end
    end
end

local function makeBurst()
    local particles = {}
    for index = 1, PARTICLE_COUNT do
        local angle = (index - 1) * 2 * math.pi / PARTICLE_COUNT
        particles[index] = {
            x = math.cos(angle),
            y = math.sin(angle),
            speed = 1.9 + love.math.random() * 1.7,
            radius = 0.012 + love.math.random() * 0.017,
        }
    end
    return particles
end

local function drawBurst(size, animation)
    if not animation or not animation.particles then
        return
    end

    local time = animation.elapsed - ZOOM_END
    local progress = time / PARTICLE_LIFE
    if progress >= 1 then
        return
    end

    -- Velocity decreases linearly to zero over the particle lifetime.
    local distanceFactor = time * (1 - progress / 2)
    for index, particle in ipairs(animation.particles) do
        if index % 2 == 0 then
            love.graphics.setColor(0.14, 0.65, 0.60, 1 - progress)
        else
            love.graphics.setColor(1, 1, 1, 1 - progress)
        end
        local distance = size * (0.22 + particle.speed * distanceFactor)
        local radius = size * particle.radius * (1 - progress * 0.65)
        love.graphics.circle("fill", particle.x * distance, particle.y * distance, radius)
    end
end

local function pipPolygon(side, x, y, radius)
    local points = {}
    for index = 0, 15 do
        local angle = index * TAU / 16
        local u, v = x + radius * math.cos(angle), y + radius * math.sin(angle)
        points[#points + 1] = side.x + side.ux * u + side.vx * v
        points[#points + 1] = side.y + side.uy * u + side.vy * v
    end
    return points
end

local function drawShadow(size, offset)
    local height = math.min(1, -offset / size)
    local spread = 1 + 0.4 * height
    for ring = 4, 1, -1 do
        local softness = 1 + ring * 0.12
        love.graphics.setColor(0.18, 0.12, 0.09, (0.085 - ring * 0.008) * (1 - 0.60 * height))
        love.graphics.ellipse("fill", 0, size * 0.72,
            size * 0.54 * softness * spread, size * 0.12 * softness * spread)
    end
end

local function drawDie(size, offset, pitch, yaw, die, animation)
    love.graphics.push("all")
    love.graphics.translate(0, offset)

    local highlight, pulse = 0, 1
    if animation and animation.landed then
        local progress = (animation.elapsed - LAND_TIME) / HIGHLIGHT_TIME
        highlight = (1 - progress)^2
        pulse = 1 + 0.30 * highlight * math.sin(3 * math.pi * progress)^2
    end

    local visible = visibleFaces(size, pitch, yaw)
    for _, side in ipairs(visible) do
        local shade = side.shade
        love.graphics.setColor(die.color[1] * shade, die.color[2] * shade, die.color[3] * shade)
        love.graphics.polygon("fill", side.polygon)

        for _, pip in ipairs(pipLayouts[side.number]) do
            local x, y = pip[1] * 0.24, pip[2] * 0.24
            local radius = 0.073
            if side.number == die.face and highlight > 0 then
                radius = radius * pulse
                love.graphics.setColor(1, 1, 1, highlight * 0.30)
                love.graphics.polygon("fill", pipPolygon(side, x, y, radius + 0.035))
                love.graphics.setColor(1, 1, 1, highlight)
                love.graphics.setLineWidth(math.max(1, size * 0.016))
                love.graphics.polygon("line", pipPolygon(side, x, y, radius + 0.013))
            end
            love.graphics.setColor(0, 0, 0)
            love.graphics.polygon("fill", pipPolygon(side, x, y, radius))
        end
    end

    love.graphics.setColor(0, 0, 0)
    love.graphics.setLineWidth(math.max(1, size * 0.022))
    for _, side in ipairs(visible) do
        love.graphics.polygon("line", side.polygon)
    end
    love.graphics.pop()
end

function love.load()
    love.window.setTitle("Dice Game")
    love.graphics.setBackgroundColor(1, 1, 1)
    local bytes = love.data.decode("string", "base64", (labelPng:gsub("%s", "")))
    buttonLabel = love.graphics.newImage(love.filesystem.newFileData(bytes, "label.png"))
end

function love.mousepressed(x, y, button, isTouch)
    if button == 1 and not isTouch then
        handlePress(x, y)
    end
end

function love.touchpressed(_, x, y)
    handlePress(x, y)
end

function love.update(dt)
    if not roll then
        return
    end

    roll.elapsed = roll.elapsed + dt
    if roll.elapsed >= ZOOM_END and not roll.particles then
        roll.particles = makeBurst()
    end
    if roll.elapsed >= LAND_TIME and not roll.landed then
        dice[roll.index].face = roll.result
        roll.landed = true
    end
    if roll.elapsed >= ROLL_END then
        roll = nil
    end
end

local function drawDieAt(board, index, animation)
    local die = dice[index]
    local centerX, centerY = dieCenter(board, index)
    local scale, shakeX, shakeY = cameraPose(animation)
    local size = board.size
    love.graphics.push("all")
    love.graphics.translate(centerX + shakeX, centerY + shakeY)
    love.graphics.scale(scale, scale)
    local offset, pitch, yaw = diePose(size, die, animation)
    drawShadow(size, offset)
    drawDie(size, offset, pitch, yaw, die, animation)
    drawBurst(size, animation)
    love.graphics.pop()
end

function love.draw()
    local board = layout()
    for index = 1, #dice do
        if not roll or index ~= roll.index then
            drawDieAt(board, index)
        end
    end
    if roll then
        drawDieAt(board, roll.index, roll)
    end

    love.graphics.setColor(1, 0.87, 0.03)
    love.graphics.rectangle("fill", board.buttonX, board.buttonY, board.buttonWidth, board.buttonHeight, 10, 10)
    love.graphics.setColor(1, 1, 1)
    local scale = math.min(0.42, (board.buttonWidth - 8) / buttonLabel:getWidth())
    local labelX = board.buttonX + (board.buttonWidth - buttonLabel:getWidth() * scale) / 2
    local labelY = board.buttonY + (board.buttonHeight - buttonLabel:getHeight() * scale) / 2
    love.graphics.draw(buttonLabel, labelX, labelY, 0, scale, scale)
end
